extends Node
## Local-first save. Server snapshot is added when social is on.

const SAVE_PATH := "user://steward.json"

var data: Dictionary = {}


func _ready() -> void:
	load_game()


func default_data() -> Dictionary:
	var scoring: Dictionary = ConfigRoot.file("scoring.json")
	var formula: Dictionary = scoring.get("k_formula", {})
	var start_k := float(formula.get("start_k", 0.73))
	return {
		"schema_version": "1.0.0",
		"presentation": str(ConfigRoot.file("app.json").get("default_presentation", "goodie")),
		"topic_ids": [],
		"social": "solo",
		"buddy": "offline",
		"locale": "en",
		"under_13": true,
		"display_name": "",
		"gates_done": false,
		"reduced_motion": false,
		"difficulty": "normal",
		"bloom": 2,
		"clean_wins": 0,
		"fail_streak": 0,
		"stations_cleared": [],
		"knowledge_clears": 0,
		"eggs": [],
		"cosmetics": [],
		"share_code": "",
		"scores": [],
		"ledger": {
			"power_watts": _power_from_k(start_k),
			"meters": {
				"energy": 0.28,
				"peace": 0.62,
				"fair_share": 0.48,
				"habitat": 0.55,
				"health": 0.58,
				"kinship": 0.5,
			},
			"locks": [],
		},
	}


func load_game() -> void:
	data = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	_merge(data, parsed as Dictionary)


func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))


func snapshot() -> Dictionary:
	return data.duplicate(true)


func _merge(dst: Dictionary, src: Dictionary) -> void:
	for key in src.keys():
		if dst.has(key) and typeof(dst[key]) == TYPE_DICTIONARY and typeof(src[key]) == TYPE_DICTIONARY:
			_merge(dst[key], src[key])
		else:
			dst[key] = src[key]


func _power_from_k(k: float) -> float:
	return pow(10.0, 6.0 + 10.0 * k)
