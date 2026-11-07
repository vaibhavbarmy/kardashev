class_name EarthView
extends Control
## Dawn terminator ring. The signature object of the hub.

var _angle: float = 0.35
var _mat: ShaderMaterial
var _stars: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var star_shader: Shader = load("res://shaders/starfield.gdshader")
	_stars = ShaderMaterial.new()
	_stars.shader = star_shader
	_stars.set_shader_parameter("void_color", ConfigRoot.color("void"))
	_stars.set_shader_parameter("band_color", ConfigRoot.color("milky_band"))
	var reduced := 1.0 if bool(SaveStore.data.get("reduced_motion", false)) else 0.0
	_stars.set_shader_parameter("twinkle", 0.0 if reduced else 1.0)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.material = _stars
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var earth := ColorRect.new()
	earth.name = "EarthDisc"
	earth.set_anchors_preset(Control.PRESET_CENTER)
	earth.offset_left = -180
	earth.offset_top = -180
	earth.offset_right = 180
	earth.offset_bottom = 180
	var earth_shader: Shader = load("res://shaders/earth_terminator.gdshader")
	_mat = ShaderMaterial.new()
	_mat.shader = earth_shader
	_mat.set_shader_parameter("ocean", ConfigRoot.color("earth"))
	_mat.set_shader_parameter("land", ConfigRoot.color("earth_land"))
	_mat.set_shader_parameter("gold", ConfigRoot.color("solar_gold"))
	_mat.set_shader_parameter("reduced", reduced)
	earth.material = _mat
	earth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(earth)


func _process(delta: float) -> void:
	if bool(SaveStore.data.get("reduced_motion", false)):
		return
	_angle += delta * 0.08
	if _mat:
		_mat.set_shader_parameter("angle", _angle)
