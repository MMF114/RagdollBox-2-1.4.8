class_name WaterLens
extends CanvasLayer

const SHADER =  preload("res://resources/fx/shaders/water_lens.gdshader")
const DROPS =  preload("res://resources/fx/textures/water_lens_drops.png")
const RUNOFF =  1.8
const SHEET =  0.55
const DUNK =  0.35
const LENS =  0.25

var view: WaterView
var _rect: ColorRect
var _mat: ShaderMaterial
var _t =  0.0
var _wet =  0.0
var _sheet =  1.0
var _dunk =  0.0
var _was_under =  false


func _ready() -> void :
	layer = 79
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("drops_tex", DROPS)
	_mat.set_shader_parameter("flow_tex", WaterBody.WAVE_TEX)
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)


func _process(dt: float) -> void :
	_t += dt
	var cam =  get_viewport().get_camera_3d() if get_viewport() != null else null
	var w: WaterBody = view.body if view != null and is_instance_valid(view) else null
	var lens_under =  false
	if cam != null and w != null:
		lens_under = cam.global_position.y - LENS < w.surface_y()
	var fully =  cam != null and w != null and cam.global_position.y + LENS < w.surface_y()
	if _was_under and cam != null and w != null and cam.global_position.y > w.surface_y() + 0.02:
		_was_under = false
		if bool(GameSettings.fx.get("water_runoff", true)):
			_wet = 1.0
			_sheet = 0.0
	elif fully:
		if not _was_under and WaterView.extras_on():
			_dunk = 1.0
		_was_under = true
		_wet = 0.0
		_sheet = 1.0
	if w == null:
		_was_under = false
	_wet = maxf(0.0, _wet - dt / RUNOFF)
	_sheet = minf(1.0, _sheet + dt / SHEET)
	_dunk = maxf(0.0, _dunk - dt / DUNK)
	var on =  lens_under or _wet > 0.0 or _sheet < 1.0 or _dunk > 0.0
	_rect.visible = on
	if not on or cam == null:
		return
	var b =  cam.global_basis.orthonormalized()
	var size =  get_viewport().get_visible_rect().size
	var tan_y =  tan(deg_to_rad(cam.fov) * 0.5)
	var tan_x =  tan_y * size.x / maxf(size.y, 1.0)
	if cam.keep_aspect == Camera3D.KEEP_WIDTH:
		tan_x = tan(deg_to_rad(cam.fov) * 0.5)
		tan_y = tan_x * size.y / maxf(size.x, 1.0)
	_mat.set_shader_parameter("fx_time", _t)
	_mat.set_shader_parameter("under", 1.0 if lens_under and WaterView.extras_on() else 0.0)
	_mat.set_shader_parameter("surface_y", w.surface_y() if w != null else -1000000.0)
	_mat.set_shader_parameter("cam_pos", cam.global_position)
	_mat.set_shader_parameter("cam_right", b.x)
	_mat.set_shader_parameter("cam_up", b.y)
	_mat.set_shader_parameter("cam_fwd", - b.z)
	_mat.set_shader_parameter("tan_half", Vector2(tan_x, tan_y))
	_mat.set_shader_parameter("lens", LENS)
	_mat.set_shader_parameter("wet", _wet)
	_mat.set_shader_parameter("sheet", _sheet * (2.0 - _sheet))
	_mat.set_shader_parameter("dunk", _dunk * _dunk)
	_mat.set_shader_parameter("px", Vector2(1.0 / maxf(size.x, 1.0), 1.0 / maxf(size.y, 1.0)))
