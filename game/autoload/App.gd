extends Node
## Scene router. Games stay adapters; this is the only change() caller.

const BOOT := "res://scenes/boot/Boot.tscn"
const HUB := "res://scenes/hub/EarthHub.tscn"
const KNOWLEDGE := "res://scenes/knowledge/KnowledgeChallenge.tscn"
const DYSON := "res://scenes/eggs/DysonDraft.tscn"
const CHOIR := "res://scenes/eggs/GalaxyChoir.tscn"

var pending_station: String = ""
var last_game_id: String = ""


func go_boot() -> void:
	_change(BOOT)


func go_hub() -> void:
	_change(HUB)


func go_station(station_id: String) -> void:
	var station: Dictionary = ConfigRoot.item("stations", station_id)
	if station.is_empty() or not bool(station.get("playable", false)):
		return
	if Ledger.is_locked(station_id):
		return
	pending_station = station_id
	var game: Dictionary = ConfigRoot.item("games", str(station.get("game_id")))
	var scene := str(game.get("scene", ""))
	if scene.is_empty():
		return
	last_game_id = str(game.get("id"))
	_change(scene)


func go_knowledge(station_id: String) -> void:
	pending_station = station_id
	_change(KNOWLEDGE)


func go_egg(egg_id: String) -> void:
	var egg: Dictionary = ConfigRoot.item("eggs", egg_id)
	var scene := str(egg.get("scene", ""))
	if scene.is_empty():
		return
	_change(scene)


func finish_station(game_id: String, cleared: bool, force: bool, attempts: int, extras: Dictionary = {}) -> void:
	var game: Dictionary = ConfigRoot.item("games", game_id)
	Ledger.apply_game_result(game, cleared, force)
	var payload := {
		"attempts": attempts,
		"cleared": cleared,
		"force": force,
		"correctness": 1.0 if cleared and not force else 0.0,
		"k_aligned": 1.0 if cleared and not force else 0.0,
		"few_attempts": 1.0 if attempts <= 2 else 0.0,
	}
	for key in extras.keys():
		payload[key] = extras[key]
	var entry := Score.record(game_id, payload)
	NetSession.submit_score(entry)
	if cleared and not force:
		var cleared_ids: Array = SaveStore.data.get("stations_cleared", [])
		var station_id := str(game.get("station_id", pending_station))
		if not cleared_ids.has(station_id):
			cleared_ids.append(station_id)
		SaveStore.data["stations_cleared"] = cleared_ids
		SaveStore.save_game()
		go_knowledge(station_id)
	else:
		go_hub()


func maybe_unlock_eggs() -> Array[String]:
	var unlocked: Array[String] = []
	for egg_id in ConfigRoot.collection("eggs").keys():
		if _egg_ready(str(egg_id)) and not (SaveStore.data.get("eggs", []) as Array).has(str(egg_id)):
			unlocked.append(str(egg_id))
	return unlocked


func _egg_ready(egg_id: String) -> bool:
	var egg: Dictionary = ConfigRoot.item("eggs", egg_id)
	var rule: Dictionary = egg.get("unlock", {})
	if rule.has("station"):
		var cleared: Array = SaveStore.data.get("stations_cleared", [])
		if not cleared.has(str(rule.get("station"))):
			return false
	if rule.has("min_energy_meter") and Ledger.meter("energy") < float(rule.get("min_energy_meter")):
		return false
	if rule.has("knowledge_clears") and int(SaveStore.data.get("knowledge_clears", 0)) < int(rule.get("knowledge_clears")):
		if not (SaveStore.data.get("stations_cleared", []) as Array).has(str(rule.get("or_station", ""))):
			return false
	return true


func _change(path: String) -> void:
	get_tree().change_scene_to_file(path)
