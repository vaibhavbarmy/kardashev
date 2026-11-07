extends Node2D
## Inverted Missile Command. Convert, do not kill.

var _cfg: Dictionary = {}
var _diff: Dictionary = {}
var _warheads: Array[Dictionary] = []
var _moons: Array[Dictionary] = []
var _wave: int = 0
var _converting: int = -1
var _hold: float = 0.0
var _converted: int = 0
var _misses: int = 0
var _attempts: int = 1
var _done: bool = false
var _spawn_cd: float = 0.6
var _hud: Label


func _ready() -> void:
	_cfg = ConfigRoot.item("games", "peace_protocol")
	_diff = _cfg.get("difficulty", {}).get(str(SaveStore.data.get("difficulty", "normal")), {})
	if _diff.is_empty():
		_diff = _cfg.get("difficulty", {}).get("normal", {})
	_hud = Label.new()
	_hud.position = Vector2(24, 16)
	_hud.add_theme_color_override("font_color", ConfigRoot.color("earth_teal"))
	_hud.add_theme_font_size_override("font_size", 18)
	_hud.text = I18n.t("peace.hint")
	add_child(_hud)
	var back := Button.new()
	back.text = I18n.t("common.hub")
	back.position = Vector2(24, 680)
	back.pressed.connect(App.go_hub)
	add_child(back)
	_spawn_wave()


func _spawn_wave() -> void:
	_wave += 1
	var count := int(_diff.get("warheads_per_wave", 4))
	for i in count:
		_warheads.append({
			"pos": Vector2(160.0 + float(i) * (900.0 / float(count)), -30.0 - float(i) * 40.0),
			"alive": true,
			"kind": "spark",
		})


func _process(delta: float) -> void:
	if _done:
		return
	var speed := float(_diff.get("fall_speed", 58))
	var noise := float(_diff.get("physics_noise", 0.0))
	for warhead in _warheads:
		if not bool(warhead["alive"]):
			continue
		var pos: Vector2 = warhead["pos"]
		pos.y += speed * delta
		pos.x += sin(pos.y * 0.03) * noise * 40.0
		warhead["pos"] = pos
		if pos.y >= 640.0:
			warhead["alive"] = false
			_misses += 1
			Sfx.play("fail_rust")
			if _misses >= 3:
				_finish(false, false)
	for moon in _moons:
		var mpos: Vector2 = moon["pos"]
		mpos.y = clampf(mpos.y - 8.0 * delta, 80.0, 400.0)
		moon["pos"] = mpos
		for warhead in _warheads:
			if bool(warhead["alive"]) and mpos.distance_to(warhead["pos"]) < 36.0:
				_convert_index(_warheads.find(warhead), true)
	if _converting >= 0 and _converting < _warheads.size() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_hold += delta
		if _hold >= float(_diff.get("convert_hold_sec", 0.7)):
			_convert_index(_converting, false)
			_converting = -1
			_hold = 0.0
	else:
		if _converting >= 0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_converting = -1
			_hold = 0.0
	if _alive_count() == 0 and _wave < int(_diff.get("waves", 4)):
		_spawn_cd -= delta
		if _spawn_cd <= 0.0:
			_spawn_cd = 0.6
			_spawn_wave()
	elif _alive_count() == 0 and _wave >= int(_diff.get("waves", 4)):
		_finish(true, false)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("detonate"):
		_finish(false, true)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var idx := _hit(get_global_mouse_position())
		if idx >= 0:
			_converting = idx
			_hold = 0.0


func _convert_index(idx: int, assist: bool) -> void:
	if idx < 0 or idx >= _warheads.size():
		return
	var warhead: Dictionary = _warheads[idx]
	if not bool(warhead["alive"]):
		return
	warhead["alive"] = false
	_converted += 1
	_moons.append({"pos": warhead["pos"]})
	if not assist:
		Sfx.play("align")


func _hit(pos: Vector2) -> int:
	for i in _warheads.size():
		if bool(_warheads[i]["alive"]) and pos.distance_to(_warheads[i]["pos"]) <= 24.0:
			return i
	return -1


func _alive_count() -> int:
	var n := 0
	for warhead in _warheads:
		if bool(warhead["alive"]):
			n += 1
	return n


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), ConfigRoot.color("void"))
	draw_line(Vector2(0, 650), Vector2(1280, 650), ConfigRoot.color("earth_land"), 4.0)
	for warhead in _warheads:
		if bool(warhead["alive"]):
			draw_circle(warhead["pos"], 10.0, ConfigRoot.color("mars_rust"))
	for moon in _moons:
		draw_circle(moon["pos"], 8.0, ConfigRoot.color("moon"))
		draw_arc(moon["pos"], 14.0, 0.0, TAU, 16, ConfigRoot.color("earth_teal"), 1.5)
	if _converting >= 0 and _converting < _warheads.size() and bool(_warheads[_converting]["alive"]):
		var t := _hold / maxf(float(_diff.get("convert_hold_sec", 0.7)), 0.05)
		draw_arc(_warheads[_converting]["pos"], 20.0, 0.0, TAU * t, 24, ConfigRoot.color("solar_gold"), 3.0)


func _finish(cleared: bool, force: bool) -> void:
	if _done:
		return
	_done = true
	_hud.text = I18n.t("peace.fail_detonate" if force else ("peace.done" if cleared else "peace.fail_ground"))
	call_deferred("_commit", cleared, force)


func _commit(cleared: bool, force: bool) -> void:
	App.finish_station("peace_protocol", cleared, force, _attempts, {"converted": _converted})
