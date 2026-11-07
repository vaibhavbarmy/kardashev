extends Control

const ThemeKit := preload("res://scripts/ui/ThemeKit.gd")

var _items: Array = []
var _index: int = 0
var _attempts: int = 1
var _root: VBoxContainer


func _ready() -> void:
	theme = ThemeKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = ConfigRoot.color("void")
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_root = VBoxContainer.new()
	_root.custom_minimum_size = Vector2(640, 0)
	_root.add_theme_constant_override("separation", 12)
	center.add_child(_root)
	var station: Dictionary = ConfigRoot.item("stations", App.pending_station)
	var set_id := str(station.get("knowledge_set", App.pending_station))
	var pack: Dictionary = ConfigRoot.item("knowledge", set_id)
	var bloom := int(SaveStore.data.get("bloom", 2))
	for item in pack.get("items", []):
		if int(item.get("bloom", 1)) <= bloom + 1:
			_items.append(item)
	if _items.is_empty():
		_award_and_leave(true)
		return
	_render()


func _render() -> void:
	for child in _root.get_children():
		child.queue_free()
	if _index >= _items.size():
		_award_and_leave(true)
		return
	var item: Dictionary = _items[_index]
	_root.add_child(ThemeKit.muted(I18n.t("common.knowledge")))
	_root.add_child(ThemeKit.title(I18n.t(str(item.get("prompt_i18n")))))
	_root.add_child(ThemeKit.muted(I18n.t(str(item.get("hint_i18n")))))
	for choice in item.get("choices", []):
		var btn := ThemeKit.button(I18n.t(str(choice.get("i18n"))))
		var correct := bool(choice.get("correct", false))
		btn.pressed.connect(func() -> void: _choose(correct, item))
		_root.add_child(btn)


func _choose(correct: bool, item: Dictionary) -> void:
	if correct:
		Sfx.play("align")
		_index += 1
		_render()
	else:
		Sfx.play("fail_rust")
		_attempts += 1
		_root.add_child(ThemeKit.label(I18n.t(str(item.get("misconception"))), 14, "mars_rust"))


func _award_and_leave(ok: bool) -> void:
	if ok:
		SaveStore.data["knowledge_clears"] = int(SaveStore.data.get("knowledge_clears", 0)) + 1
		Score.record("knowledge_%s" % App.pending_station, {
			"attempts": _attempts,
			"cleared": true,
			"force": false,
			"correctness": 1.0,
			"few_attempts": 1.0 if _attempts == 1 else 0.0,
			"k_aligned": 0.4,
		})
		SaveStore.save_game()
	var eggs := App.maybe_unlock_eggs()
	if not eggs.is_empty():
		App.go_egg(eggs[0])
		return
	App.go_hub()
