extends Node2D
## Soft-land living cargo. Hard landing is an extinction scare.

var _cfg: Dictionary = {}
var _diff: Dictionary = {}
var _pos: Vector2 = Vector2(640, 80)
var _vel: Vector2 = Vector2.ZERO
var _fuel: float = 80.0
var _cargo_index: int = 0
var _delivered: int = 0
var _attempts: int = 1
var _done: bool = false
var _pads: Array[Dictionary] = []
var _hud: Label


func _ready() -> void:
	_cfg = ConfigRoot.item("games", "kin_ark")
	_diff = _cfg.get("difficulty", {}).get(str(SaveStore.data.get("difficulty", "normal")), {})
	if _diff.is_empty():
		_diff = _cfg.get("difficulty", {}).get("normal", {})
	_fuel = float(_diff.get("fuel", 80))
	var biomes: Array = _cfg.get("biomes", [])
	for i in biomes.size():
		var biome: Dictionary = biomes[i]
		_pads.append({
			"id": str(biome.get("id")),
			"color": ConfigRoot.color(str(biome.get("color_token", "earth_land"))),
			"rect": Rect2(180.0 + float(i) * 320.0, 620.0, 160.0, 28.0),
		})
	_hud = Label.new()
	_hud.position = Vector2(24, 16)
	_hud.add_theme_color_override("font_color", ConfigRoot.color("text_primary"))
	add_child(_hud)
	var back := Button.new()
	back.text = I18n.t("common.hub")
	back.position = Vector2(24, 680)
	back.pressed.connect(App.go_hub)
	add_child(back)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var gravity := float(_diff.get("gravity", 56))
	var thrust := float(_diff.get("thrust", 128))
	var accel := Vector2(0.0, gravity)
	if _fuel > 0.0:
		if Input.is_action_pressed("thrust_up"):
			accel.y -= thrust
			_fuel -= 16.0 * delta
		if Input.is_action_pressed("thrust_left"):
			accel.x -= thrust * 0.7
			_fuel -= 10.0 * delta
		if Input.is_action_pressed("thrust_right"):
			accel.x += thrust * 0.7
			_fuel -= 10.0 * delta
		if Input.is_action_pressed("thrust_down"):
			accel.y += thrust * 0.25
			_fuel -= 6.0 * delta
	_fuel = maxf(_fuel, 0.0)
	_vel += accel * delta
	_vel.x = clampf(_vel.x, -160.0, 160.0)
	_pos += _vel * delta
	_pos.x = clampf(_pos.x, 40.0, 1240.0)
	if _pos.y >= 608.0:
		_land()
	var cargo: Dictionary = _current_cargo()
	_hud.text = "%s\n%s %.0f   %s %.0f" % [
		I18n.t("ark.hint"),
		I18n.t("ark.fuel"),
		_fuel,
		I18n.t("ark.speed"),
		_vel.length(),
	]
	if not cargo.is_empty():
		_hud.text += "   %s → %s" % [str(cargo.get("id")), str(cargo.get("biome"))]
	queue_redraw()


func _current_cargo() -> Dictionary:
	var cargo: Array = _cfg.get("cargo", [])
	if _cargo_index >= cargo.size():
		return {}
	return cargo[_cargo_index]


func _land() -> void:
	var impact := _vel.length()
	var max_impact := float(_diff.get("max_impact", 28))
	var cargo := _current_cargo()
	var pad := _pad_at(_pos)
	_pos.y = 600.0
	_vel = Vector2.ZERO
	if impact > max_impact or pad.is_empty() or str(pad.get("id")) != str(cargo.get("biome")):
		Sfx.play("fail_rust")
		_finish(false, impact > max_impact)
		return
	_delivered += 1
	_cargo_index += 1
	Sfx.play("align")
	_pos = Vector2(640, 80)
	if _delivered >= int(_diff.get("deliveries", 3)) or _cargo_index >= (_cfg.get("cargo", []) as Array).size():
		_finish(true, false)


func _pad_at(pos: Vector2) -> Dictionary:
	for pad in _pads:
		var rect: Rect2 = pad["rect"]
		if pos.x >= rect.position.x and pos.x <= rect.position.x + rect.size.x:
			return pad
	return {}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), ConfigRoot.color("void"))
	draw_rect(Rect2(0, 648, 1280, 72), ConfigRoot.color("void_lift"))
	for pad in _pads:
		draw_rect(pad["rect"], pad["color"])
	var rust := _vel.length() > float(_diff.get("max_impact", 28))
	draw_circle(_pos, 14.0, ConfigRoot.color("mars_rust" if rust else "moon"))
	draw_line(_pos, _pos + Vector2(0, 18), ConfigRoot.color("solar_gold"), 2.0)


func _finish(cleared: bool, force: bool) -> void:
	if _done:
		return
	_done = true
	_hud.text = I18n.t("ark.done" if cleared else "ark.fail")
	call_deferred("_commit", cleared, force)


func _commit(cleared: bool, force: bool) -> void:
	App.finish_station("kin_ark", cleared, force, _attempts, {"delivered": _delivered})
