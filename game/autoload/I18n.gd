extends Node
## JSON overlay + locale fallback. Gameplay falls back to EN when chrome-only.

signal locale_changed(locale: String)

var locale: String = "en"


func _ready() -> void:
	locale = str(ConfigRoot.file("app.json").get("default_locale", "en"))


func set_locale(next: String) -> void:
	locale = next
	locale_changed.emit(locale)


func t(key: String, binds: Dictionary = {}) -> String:
	var text := _lookup(locale, key)
	if text.is_empty() and locale != "en":
		text = _lookup("en", key)
	if text.is_empty():
		text = key
	for bind_key in binds.keys():
		text = text.replace("{%s}" % str(bind_key), str(binds[bind_key]))
	return text


func is_rtl() -> bool:
	var locales: Dictionary = ConfigRoot.file("locales.json")
	var rtl: Array = locales.get("rtl", [])
	return rtl.has(locale)


func _lookup(which: String, key: String) -> String:
	var pack: Dictionary = ConfigRoot.collection("i18n").get(which, {})
	return str(pack.get(key, ""))
