extends Node2D
## Draw constellation links across a moving terminator. Physics + timing.

var _cfg: Dictionary = {}
var _diff: Dictionary = {}
var _sources: Array[Dictionary] = []
var _cities: Array[Dictionary] = []
var _links: Array[Dictionary] = []
var _selected: int = -1
var _terminator_x: float = 280.0
var _attempts: int = 1
var _redraws: int = 0
var _done: bool = false
var _hud: Label
var _hint: Label


func _ready() -> void:
	_cfg = ConfigRoot.item("games", "insolation_weave")
	_diff = _cfg.get("difficulty", {}).get(str(SaveStore.data.get("difficulty", "normal")), {})
	if _diff.is_empty():
		_diff = _cfg.get("difficulty", {}).get("normal", {})
	_place()
	_hud = Label.new()
	_hud.position = Vector2(24, 16)
	_hud.add_theme_font_size_override("font_size", 20)
	_hud.add_theme_color_override("font_color", ConfigRoot.color("solar_gold"))
	add_child(_hud)
	_hint = Label.new()
	_hint.position = Vector2(24, 48)
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", ConfigRoot.color("text_muted"))
	_hint.text = I18n.t("weave.hint")
	add_child(_hint)
	var back := Button.new()
	back.text = I18n.t("common.hub")
	back.position = Vector2(24, 680)
	back.pressed.connect(App.go_hub)
	add_child(back)


func _place() -> void:
	var source_count := int(_diff.get("source_count", 4))
	var catalog: Array = _cfg.get("sources", [])
	for i in source_count:
		var spec: Dictionary = catalog[i % catalog.size()]
		_sources.append({
			"id": spec.get("id"),
			"day_only": bool(spec.get("day_only", false)),
			"pos": Vector2(140.0 + float(i % 2) * 70.0, 140.0 + float(i) * 90.0),
			"alive": true,
			"linked": false,
		})
	var city_count := int(_diff.get("city_count", 3))
	for i in city_count:
		_cities.append({
			"id": "city_%d" % i,
			"pos": Vector2(860.0 + float(i % 2) * 80.0, 160.0 + float(i) * 110.0),
			"linked": false,
		})
	_terminator_x = 360.0


func _process(delta: float) -> void:
	if _done:
		return
	var speed := float(_diff.get("terminator_degrees_per_sec", 3.4))
	_terminator_x += speed * 4.2 * delta
	for source in _sources:
		if bool(source.get("day_only")) and bool(source.get("alive")) and not bool(source.get("linked")):
			if _terminator_x > float((source["pos"] as Vector2).x) + 12.0:
				source["alive"] = false
	_hud.text = I18n.t("weave.link", {"n": _links.size(), "need": int(_diff.get("required_links", 4))})
	if _terminator_x > 1180.0:
		_finish(false, false)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local := get_global_mouse_position()
		var src := _hit_source(local)
		if src >= 0:
			_selected = src
			return
		var city := _hit_city(local)
		if city >= 0 and _selected >= 0:
			_try_link(_selected, city)
			_selected = -1


func _try_link(src_i: int, city_i: int) -> void:
	var source: Dictionary = _sources[src_i]
	var city: Dictionary = _cities[city_i]
	if not bool(source.get("alive")):
		return
	var a: Vector2 = source["pos"]
	var b: Vector2 = city["pos"]
	var crosses := minf(a.x, b.x) < _terminator_x and maxf(a.x, b.x) > _terminator_x
	if not crosses:
		_redraws += 1
		_attempts += 1
		Sfx.play("fail_rust")
		return
	if bool(source.get("linked")) or bool(city.get("linked")):
		_redraws += 1
		return
	source["linked"] = true
	city["linked"] = true
	_links.append({"a": a, "b": b})
	Sfx.play("align")
	if _links.size() >= int(_diff.get("required_links", 4)):
		_finish(true, false)


func _hit_source(pos: Vector2) -> int:
	for i in _sources.size():
		if pos.distance_to(_sources[i]["pos"]) <= 22.0:
			return i
	return -1


func _hit_city(pos: Vector2) -> int:
	for i in _cities.size():
		if pos.distance_to(_cities[i]["pos"]) <= 22.0:
			return i
	return -1


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), ConfigRoot.color("void"))
	draw_line(Vector2(_terminator_x, 0), Vector2(_terminator_x, 720), ConfigRoot.color("solar_gold"), 3.0)
	draw_circle(Vector2(_terminator_x, 360), 8.0, ConfigRoot.color("solar_gold"))
	for link in _links:
		draw_line(link["a"], link["b"], ConfigRoot.color("earth_teal"), 3.0)
	if _selected >= 0:
		draw_line(_sources[_selected]["pos"], get_global_mouse_position(), ConfigRoot.color("solar_gold_dim"), 2.0)
	for source in _sources:
		var color := ConfigRoot.color("solar_gold") if bool(source["alive"]) else ConfigRoot.color("mars_rust")
		if bool(source["linked"]):
			color = ConfigRoot.color("earth_teal")
		draw_circle(source["pos"], 16.0, color)
	for city in _cities:
		var color := ConfigRoot.color("earth") if not bool(city["linked"]) else ConfigRoot.color("earth_teal")
		draw_circle(city["pos"], 16.0, color)
		draw_arc(city["pos"], 22.0, 0.0, TAU, 24, ConfigRoot.color("earth_teal_dim"), 2.0)


func _finish(cleared: bool, force: bool) -> void:
	if _done:
		return
	_done = true
	_hint.text = I18n.t("weave.done" if cleared else "weave.fail")
	call_deferred("_commit", cleared, force)


func _commit(cleared: bool, force: bool) -> void:
	App.finish_station("insolation_weave", cleared, force, _attempts, {"redraws": _redraws})
