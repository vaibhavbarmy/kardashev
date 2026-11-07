extends Control

const ThemeKit := preload("res://scripts/ui/ThemeKit.gd")


func _ready() -> void:
	theme = ThemeKit.theme()
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = ConfigRoot.color("void")
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(80, 80)
	box.custom_minimum_size = Vector2(720, 0)
	add_child(box)
	box.add_child(ThemeKit.title(I18n.t("egg.choir.title")))
	box.add_child(ThemeKit.label(I18n.t("egg.choir.body")))
	var btn := ThemeKit.button(I18n.t("common.hub"))
	btn.pressed.connect(func() -> void:
		var eggs: Array = SaveStore.data.get("eggs", [])
		if not eggs.has("galaxy_choir"):
			eggs.append("galaxy_choir")
		SaveStore.data["eggs"] = eggs
		SaveStore.save_game()
		App.go_hub()
	)
	box.add_child(btn)


func _draw() -> void:
	for i in 40:
		var x := 80.0 + float(i) * 28.0
		var y := 420.0 + sin(float(i) * 0.35) * 40.0
		draw_circle(Vector2(x, y), 3.0, ConfigRoot.color("neptune").lightened(0.2))
