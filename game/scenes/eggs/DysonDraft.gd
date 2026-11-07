extends Control

const ThemeKit := preload("res://scripts/ui/ThemeKit.gd")


func _ready() -> void:
	theme = ThemeKit.theme()
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = ConfigRoot.color("void")
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -300
	box.offset_right = 300
	box.offset_top = -160
	box.offset_bottom = 160
	add_child(box)
	box.add_child(ThemeKit.title(I18n.t("egg.dyson.title")))
	box.add_child(ThemeKit.label(I18n.t("egg.dyson.body")))
	var btn := ThemeKit.button(I18n.t("common.hub"))
	btn.pressed.connect(func() -> void:
		_mark()
		App.go_hub()
	)
	box.add_child(btn)


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, 26.0, ConfigRoot.color("solar_gold"))
	for i in 18:
		var a := float(i) / 18.0 * TAU
		draw_circle(center + Vector2(cos(a), sin(a)) * 90.0, 4.0, ConfigRoot.color("moon"))


func _mark() -> void:
	var eggs: Array = SaveStore.data.get("eggs", [])
	if not eggs.has("dyson_draft"):
		eggs.append("dyson_draft")
	SaveStore.data["eggs"] = eggs
	SaveStore.save_game()
