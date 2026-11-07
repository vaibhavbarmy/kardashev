extends Node
## Boot is a data tree. No hardcoded if/else chains for new gates.

signal step_changed(node: Dictionary)

var cursor: String = "boot"


func _ready() -> void:
	reset()


func reset() -> void:
	cursor = str(ConfigRoot.file("gates.json").get("root", "boot"))
	step_changed.emit(current())


func current() -> Dictionary:
	for node in ConfigRoot.file("gates.json").get("nodes", []):
		if str(node.get("id", "")) == cursor:
			return node
	return {}


func is_ready() -> bool:
	return bool(SaveStore.data.get("gates_done", false)) or str(current().get("kind", "")) == "done"


func options_for(node: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var source := str(node.get("options_from", ""))
	var presentation := str(SaveStore.data.get("presentation", "goodie"))
	match source:
		"presentations":
			var packs := ConfigRoot.collection("presentations")
			if packs.is_empty():
				for rel in ["presentations/goodie.json", "presentations/reality.json"]:
					var file_pack: Dictionary = ConfigRoot.file(rel)
					if file_pack.is_empty():
						continue
					var file_id := str(file_pack.get("id", rel.get_file().get_basename()))
					var file_row: Dictionary = {
						"id": file_id,
						"i18n": str(file_pack.get("i18n_label", file_id)),
						"blurb": str(file_pack.get("i18n_blurb", "")),
					}
					out.append(file_row)
			for pres_id in packs.keys():
				var pres: Dictionary = ConfigRoot.item("presentations", str(pres_id))
				var pres_row: Dictionary = {
					"id": str(pres_id),
					"i18n": str(pres.get("i18n_label", pres_id)),
					"blurb": str(pres.get("i18n_blurb", "")),
				}
				out.append(pres_row)
		"topics":
			for topic_id in ConfigRoot.collection("topics").keys():
				var topic: Dictionary = ConfigRoot.item("topics", str(topic_id))
				var allowed: Array = topic.get("presentations", [])
				if node.get("filter_by_presentation", false) and not allowed.has(presentation):
					continue
				if str(topic.get("rating", "all_ages")) == "parent_school" and presentation != "reality":
					continue
				var topic_row: Dictionary = {"id": str(topic_id), "i18n": str(topic.get("i18n", topic_id))}
				out.append(topic_row)
		"locales":
			for locale in ConfigRoot.file("locales.json").get("locales", []):
				if typeof(locale) != TYPE_DICTIONARY:
					continue
				var locale_row: Dictionary = {
					"id": str(locale.get("id")),
					"label": str(locale.get("label", locale.get("id"))),
				}
				out.append(locale_row)
		_:
			for option in node.get("options", []):
				if option is Dictionary:
					var opt: Dictionary = option
					var flag_name := str(opt.get("requires_flag", ""))
					if not flag_name.is_empty() and not ConfigRoot.flag(flag_name):
						continue
					if int(opt.get("min_age", 0)) >= 13 and bool(SaveStore.data.get("under_13", true)):
						continue
					out.append(opt)
	return out


func apply_choice(save_key: String, value: Variant) -> void:
	if save_key.is_empty():
		return
	SaveStore.data[save_key] = value
	if save_key == "locale":
		I18n.set_locale(str(value))
	SaveStore.save_game()


func advance() -> Dictionary:
	var node := current()
	var next_id := str(node.get("next", ""))
	if next_id.is_empty() or str(node.get("kind")) == "done":
		SaveStore.data["gates_done"] = true
		SaveStore.save_game()
		cursor = "ready"
		step_changed.emit(current())
		return current()
	cursor = next_id
	step_changed.emit(current())
	return current()


func go_back() -> Dictionary:
	var nodes: Array = ConfigRoot.file("gates.json").get("nodes", [])
	var previous := ""
	for node in nodes:
		if str(node.get("next", "")) == cursor:
			previous = str(node.get("id"))
	if not previous.is_empty():
		cursor = previous
		step_changed.emit(current())
	return current()
