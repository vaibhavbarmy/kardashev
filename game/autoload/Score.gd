extends Node
## Points for correctness, few attempts, coordination, K-aligned actions.

signal recorded(entry: Dictionary)


func topic_hash() -> String:
	var ids: Array = SaveStore.data.get("topic_ids", [])
	var copy: Array = ids.duplicate()
	copy.sort()
	return str(copy).sha256_text().substr(0, 12)


func scope_key() -> String:
	return "%s:%s" % [str(SaveStore.data.get("presentation", "goodie")), topic_hash()]


func record(game_id: String, payload: Dictionary) -> Dictionary:
	var scoring: Dictionary = ConfigRoot.file("scoring.json")
	var weights: Dictionary = scoring.get("weights", {})
	var attempts := maxi(int(payload.get("attempts", 1)), 1)
	var curve: Array = scoring.get("attempt_bonus_curve", [])
	var attempt_mult := 0.15
	for row in curve:
		if int(row.get("attempts", 99)) == attempts:
			attempt_mult = float(row.get("multiplier", 0.15))
			break
	var points := 0.0
	points += float(payload.get("correctness", 0.0)) * float(weights.get("correctness", 4.0))
	points += float(payload.get("k_aligned", 0.0)) * float(weights.get("k_aligned_action", 3.0))
	points += float(payload.get("coordination", 0.0)) * float(weights.get("coordination", 2.0))
	points += float(payload.get("few_attempts", 0.0)) * float(weights.get("few_attempts", 2.5)) * attempt_mult
	if bool(payload.get("force", false)):
		points += float(weights.get("force_action", -5.0))
	if scoring.get("points_for_time_on_device", false):
		points += 0.0
	var entry := {
		"game_id": game_id,
		"points": snapped(points, 0.1),
		"scope": scope_key(),
		"force": bool(payload.get("force", false)),
		"cleared": bool(payload.get("cleared", false)),
	}
	var scores: Array = SaveStore.data.get("scores", [])
	scores.append(entry)
	SaveStore.data["scores"] = scores
	_adapt(payload)
	SaveStore.save_game()
	recorded.emit(entry)
	return entry


func _adapt(payload: Dictionary) -> void:
	var adaptive: Dictionary = ConfigRoot.file("scoring.json").get("adaptive", {})
	if bool(payload.get("cleared", false)) and not bool(payload.get("force", false)) and int(payload.get("attempts", 1)) == 1:
		SaveStore.data["clean_wins"] = int(SaveStore.data.get("clean_wins", 0)) + 1
		SaveStore.data["fail_streak"] = 0
	elif bool(payload.get("force", false)) or not bool(payload.get("cleared", false)):
		SaveStore.data["fail_streak"] = int(SaveStore.data.get("fail_streak", 0)) + 1
		SaveStore.data["clean_wins"] = 0
	var bloom := int(SaveStore.data.get("bloom", 2))
	if int(SaveStore.data.get("clean_wins", 0)) >= int(adaptive.get("raise_bloom_after_clean_wins", 2)):
		bloom = mini(bloom + 1, int(adaptive.get("max_bloom", 4)))
		SaveStore.data["clean_wins"] = 0
		var order := ["easy", "normal", "hard"]
		var idx := order.find(str(SaveStore.data.get("difficulty", "normal")))
		if idx >= 0 and idx < order.size() - 1:
			SaveStore.data["difficulty"] = order[idx + 1]
	if int(SaveStore.data.get("fail_streak", 0)) >= int(adaptive.get("lower_after_fails", 2)):
		bloom = maxi(bloom - 1, int(adaptive.get("min_bloom", 1)))
		SaveStore.data["fail_streak"] = 0
		var down := ["easy", "normal", "hard"]
		var d_idx := down.find(str(SaveStore.data.get("difficulty", "normal")))
		if d_idx > 0:
			SaveStore.data["difficulty"] = down[d_idx - 1]
	SaveStore.data["bloom"] = bloom


func scoped_board() -> Array:
	var scope := scope_key()
	var rows: Array = []
	for entry in SaveStore.data.get("scores", []):
		if str(entry.get("scope", "")) == scope:
			rows.append(entry)
	return rows
