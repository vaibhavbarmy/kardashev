class_name ThemeKit
extends RefCounted
## Builds a Godot Theme from config/theme.json. No color literals in callers.


static func theme() -> Theme:
	var t := Theme.new()
	var body := _font("body")
	var display := _font("display")
	var body_size: int = int(ConfigRoot.get_path_value("theme.json", "type.body_size", 16))
	var title_size: int = int(ConfigRoot.get_path_value("theme.json", "type.title_size", 28))
	t.default_font = body
	t.default_font_size = body_size
	t.set_color("font_color", "Label", ConfigRoot.color("text_primary"))
	t.set_color("font_color", "Button", ConfigRoot.color("text_on_gold"))
	t.set_font("font", "Button", body)
	t.set_font_size("font_size", "Button", body_size)
	t.set_font("font", "Title", display)
	t.set_font_size("font_size", "Title", title_size)
	var btn := StyleBoxFlat.new()
	btn.bg_color = ConfigRoot.color("solar_gold")
	btn.set_corner_radius_all(int(ConfigRoot.get_path_value("theme.json", "radii.button", 6)))
	btn.content_margin_left = 16
	btn.content_margin_right = 16
	btn.content_margin_top = 10
	btn.content_margin_bottom = 10
	t.set_stylebox("normal", "Button", btn)
	var hover := btn.duplicate()
	hover.bg_color = ConfigRoot.color("earth_teal")
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", hover)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = ConfigRoot.color("focus_ring")
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(8)
	t.set_stylebox("focus", "Button", focus)
	var panel := StyleBoxFlat.new()
	panel.bg_color = ConfigRoot.color("panel")
	panel.border_color = ConfigRoot.color("panel_edge")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(int(ConfigRoot.get_path_value("theme.json", "radii.panel", 8)))
	panel.content_margin_left = 16
	panel.content_margin_right = 16
	panel.content_margin_top = 12
	panel.content_margin_bottom = 12
	t.set_stylebox("panel", "PanelContainer", panel)
	return t


static func _font(role: String) -> Font:
	var path := str(ConfigRoot.get_path_value("theme.json", "fonts.%s" % role, ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is Font:
			return loaded as Font
	return ThemeDB.fallback_font


static func label(text: String, size: int = 16, color_token: String = "text_primary") -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", ConfigRoot.color(color_token))
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


static func title(text: String) -> Label:
	var node := label(text, int(ConfigRoot.get_path_value("theme.json", "type.display_size", 36)), "solar_gold")
	var font := _font("display")
	node.add_theme_font_override("font", font)
	return node


static func button(text: String) -> Button:
	var min_px := int(ConfigRoot.get_path_value("render.json", "touch_min_px", 44))
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(min_px * 3, min_px)
	node.focus_mode = Control.FOCUS_ALL
	return node


static func muted(text: String) -> Label:
	return label(text, int(ConfigRoot.get_path_value("theme.json", "type.caption_size", 13)), "text_muted")
