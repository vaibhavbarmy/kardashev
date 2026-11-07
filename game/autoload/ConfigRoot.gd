extends Node
## One seam for every designer-owned file. Unknown keys are ignored.
## Missing required keys fail boot with a kid-safe string, not a dump.

signal loaded
signal boot_failed(message: String)

var ready_ok: bool = false
var error_message: String = ""
var files: Dictionary = {}
var collections: Dictionary = {}

const REQUIRED_FILES: Array[String] = [
	"app.json",
	"render.json",
	"theme.json",
	"locales.json",
	"gates.json",
	"scoring.json",
	"multiplayer.json",
	"cosmetics.json",
	"audio.json",
	"buddy.json",
	"story.json",
	"emotes.json",
	"assets_manifest.json",
	"presentations/goodie.json",
	"presentations/reality.json",
]


func _ready() -> void:
	reload()


func reload() -> bool:
	ready_ok = false
	error_message = ""
	files.clear()
	collections.clear()
	var root := _config_dir()
	if root.is_empty():
		_fail("boot.missing_config")
		return false
	for rel in REQUIRED_FILES:
		if not _load_file(root, rel):
			return false
	_load_dir(root, "presentations")
	_load_dir(root, "topics")
	_load_dir(root, "stations")
	_load_dir(root, "games")
	_load_dir(root, "knowledge")
	_load_dir(root, "guardrails")
	_load_dir(root, "eggs")
	_load_i18n(root)
	if not _cross_check():
		return false
	ready_ok = true
	if "--headless" in OS.get_cmdline_args() or "--verify" in OS.get_cmdline_user_args():
		print("CONFIG_ROOT_OK files=", files.size())
	loaded.emit()
	return true


func file(rel: String) -> Dictionary:
	return files.get(rel, {}) as Dictionary


func collection(name: String) -> Dictionary:
	return collections.get(name, {}) as Dictionary


func item(name: String, id: String) -> Dictionary:
	var pack: Dictionary = collection(name)
	return pack.get(id, {}) as Dictionary


func color(token: String, fallback: Color = Color(1, 1, 1)) -> Color:
	var colors: Dictionary = file("theme.json").get("colors", {})
	if not colors.has(token):
		return fallback
	return Color.html(str(colors[token]))


func flag(name: String) -> bool:
	var flags: Dictionary = file("app.json").get("feature_flags", {})
	return bool(flags.get(name, false))


func get_path_value(rel: String, dotted: String, default_value: Variant = null) -> Variant:
	var cursor: Variant = file(rel)
	for part in dotted.split("."):
		if typeof(cursor) != TYPE_DICTIONARY or not (cursor as Dictionary).has(part):
			return default_value
		cursor = (cursor as Dictionary)[part]
	return cursor


func _config_dir() -> String:
	var candidates: Array[String] = []
	var project_abs := ProjectSettings.globalize_path("res://")
	candidates.append(project_abs.path_join("config"))
	candidates.append(project_abs.path_join("../config"))
	if OS.has_feature("editor"):
		candidates.append(project_abs.path_join("../../config"))
	for candidate in candidates:
		if FileAccess.file_exists(candidate.path_join("app.json")):
			return candidate
	if FileAccess.file_exists("res://config/app.json"):
		return "res://config"
	return ""


func _load_file(root: String, rel: String) -> bool:
	var path := root.path_join(rel) if not root.begins_with("res://") else root.path_join(rel)
	var text := _read_text(path)
	if text.is_empty():
		_fail("boot.missing_config")
		return false
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_fail("boot.missing_config")
		return false
	var data: Dictionary = parsed
	if not data.has("schema_version"):
		_fail("boot.missing_config")
		return false
	files[rel] = data
	return true


func _load_dir(root: String, name: String) -> void:
	var bucket: Dictionary = {}
	var dir_path := root.path_join(name)
	var names := _list_json(dir_path)
	for file_name in names:
		var text := _read_text(dir_path.path_join(file_name))
		var parsed: Variant = JSON.parse_string(text)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = parsed
		var id := str(data.get("id", file_name.get_basename()))
		bucket[id] = data
	collections[name] = bucket


func _load_i18n(root: String) -> void:
	var locales: Dictionary = {}
	var i18n_root := root.path_join("i18n")
	for locale in ["en", "hi", "zh", "ar"]:
		var pack: Dictionary = {}
		var locale_dir := i18n_root.path_join(locale)
		for file_name in _list_json(locale_dir):
			var parsed: Variant = JSON.parse_string(_read_text(locale_dir.path_join(file_name)))
			if typeof(parsed) != TYPE_DICTIONARY:
				continue
			var strings: Dictionary = (parsed as Dictionary).get("strings", {})
			for key in strings.keys():
				pack[str(key)] = str(strings[key])
		locales[locale] = pack
	collections["i18n"] = locales


func _cross_check() -> bool:
	var scoring: Dictionary = file("scoring.json")
	if not scoring.has("k_formula") or not scoring.has("weights"):
		_fail("boot.missing_config")
		return false
	var formula: Dictionary = scoring.get("k_formula", {})
	if float(formula.get("start_k", 0.0)) != 0.73 or float(formula.get("target_k", 0.0)) != 1.0:
		_fail("boot.missing_config")
		return false
	return true


func _list_json(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	if dir_path.begins_with("res://"):
		var dir := DirAccess.open(dir_path)
		if dir == null:
			return out
		dir.list_dir_begin()
		var entry := dir.get_next()
		while entry != "":
			if not dir.current_is_dir() and entry.ends_with(".json"):
				out.append(entry)
			entry = dir.get_next()
		dir.list_dir_end()
		return out
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for entry in dir.get_files():
		if entry.ends_with(".json"):
			out.append(entry)
	return out


func _read_text(path: String) -> String:
	if path.begins_with("res://"):
		return FileAccess.get_file_as_string(path)
	var access := FileAccess.open(path, FileAccess.READ)
	if access == null:
		return ""
	return access.get_as_text()


func _fail(i18n_key: String) -> void:
	var fallback := str(file("app.json").get("kid_safe_boot_error", "Ask a grown-up to check the game files."))
	error_message = fallback
	if i18n_key == "boot.missing_config":
		error_message = fallback
	boot_failed.emit(error_message)
	push_warning("ConfigRoot failed: %s" % error_message)
