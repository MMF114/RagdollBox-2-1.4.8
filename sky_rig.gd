class_name SkyRig
extends Node

const DIR =  "res://resources/world/sky/"
const SHADERS =  {
	"flat": "sky_flat.gdshader", "flat_quarter": "sky_flat_quarter.gdshader", "flat_full": "sky_flat_full.gdshader", 
	"full": "sky_vol_full.gdshader", "half": "sky_vol_half.gdshader", "quarter": "sky_vol_quarter.gdshader", 
}

const GL_SEARCH =  10
const GL_STEPS =  20
const GROUP =  &"sky_rig"
const VIEW_SIZE =  Vector2i(192, 108)
const BASE_KM =  0.05
const STRETCH_M =  250.0
const FOG_LIFT_FROM =  30.0
const QUALITY_NAMES =  ["低", "中", "高", "极高"]
const QUALITY: Array[Dictionary] = [
	{"res": 4, "steps": 64, "light": 3, "search": 16, "lite": 28}, 
	{"res": 2, "steps": 96, "light": 4, "search": 20, "lite": 32}, 
	{"res": 2, "steps": 128, "light": 5, "search": 24, "lite": 40}, 
	{"res": 1, "steps": 160, "light": 6, "search": 24, "lite": 40}, 
]

var material =  ShaderMaterial.new()
var _env: Environment
var _sun: DirectionalLight3D
var _vp: SubViewport
var _view =  ShaderMaterial.new()
var _fog_base =  Vector2.ZERO
var _fog_read =  false
var _last_km =  -1.0
var _last_sun =  Vector3.ZERO

static var _clock =  0.0
static var _clock_frame =  -1


static func altitude_km(y: float) -> float:
	var m =  maxf(y, 0.0)
	return BASE_KM + (m + m * m / STRETCH_M) * 0.001


static func apply_settings(scene: Node) -> void :
	if scene == null or not scene.is_inside_tree():
		return
	for n in scene.get_tree().get_nodes_in_group(GROUP):
		(n as SkyRig).apply()


func setup(env: Environment, sun: DirectionalLight3D) -> SkyRig:
	name = "SkyRig"
	_env = env
	_sun = sun
	var trans =  load(DIR + "transmittance.res")
	var multi =  load(DIR + "multiscatter.res")
	_view.shader = load(DIR + "sky_view.gdshader")
	_view.set_shader_parameter("transmittance_lut", trans)
	_view.set_shader_parameter("multiscatter_lut", multi)
	material.set_shader_parameter("transmittance_lut", trans)
	material.set_shader_parameter("multiscatter_lut", multi)
	material.set_shader_parameter("cloud_noise", load(DIR + "cloud_noise.png"))
	material.set_shader_parameter("cloud_shape", load(DIR + "cloud_map.png"))
	material.set_shader_parameter("cloud_base", load(DIR + "cloud_base3d.png"))
	material.set_shader_parameter("cloud_detail", load(DIR + "cloud_detail3d.png"))
	_vp = SubViewport.new()
	_vp.size = VIEW_SIZE
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect =  ColorRect.new()
	rect.size = Vector2(VIEW_SIZE)
	rect.material = _view
	_vp.add_child(rect)
	add_child(_vp)
	material.set_shader_parameter("sky_view", _vp.get_texture())
	apply()
	return self


func _ready() -> void :
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	material.set_shader_parameter("sky_view", _vp.get_texture())
	_update(true)


func _process(delta: float) -> void :
	var f =  Engine.get_process_frames()
	if f != _clock_frame:
		_clock_frame = f
		_clock += delta
	_update(false)


func apply() -> void :
	var q: Dictionary = QUALITY[clampi(GameSettings.clouds_quality, 0, QUALITY.size() - 1)]
	var gl =  RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var low =  int(q.res) == 4 or OS.has_feature("mobile")
	var key =  "flat_full" if gl else ("flat_quarter" if low else "flat")
	if GameSettings.clouds_volumetric:
		if gl or int(q.res) == 1:
			key = "full"
		elif int(q.res) == 2:
			key = "half"
		else:
			key = "quarter"
	var sh: Shader = load(DIR + str(SHADERS[key]))
	if material.shader != sh:
		material.shader = sh
	material.set_shader_parameter("cloud_steps", int(q.steps))
	material.set_shader_parameter("light_steps", int(q.light))
	var lq: Dictionary = QUALITY[0] if low or gl else q
	material.set_shader_parameter("layer_search", GL_SEARCH if gl else int(lq.search))
	material.set_shader_parameter("layer_steps", GL_STEPS if gl else int(lq.lite))


func _update(force: bool) -> void :
	var vp =  get_viewport()
	var cam =  vp.get_camera_3d() if vp != null else null
	var pos =  cam.global_position if cam != null else Vector3.ZERO
	var km =  altitude_km(pos.y) if GameSettings.sky_parallax else BASE_KM
	var sun_dir =  Vector3(0.5, 0.7, 0.3).normalized()
	if is_instance_valid(_sun):
		sun_dir = _sun.global_transform.basis.z.normalized()
	if force or absf(km - _last_km) > 0.0004 + km * 0.002 or sun_dir.distance_squared_to(_last_sun) > 1e-08:
		_last_km = km
		_last_sun = sun_dir
		_view.set_shader_parameter("view_km", km)
		_view.set_shader_parameter("sun_dir", sun_dir)
		material.set_shader_parameter("view_km", km)
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.global_shader_parameter_set(&"sky_time", _clock)
	RenderingServer.global_shader_parameter_set(&"sky_cam_km", Vector2(pos.x, pos.z) * 0.001 if GameSettings.sky_parallax else Vector2.ZERO)
	_lift_fog(pos.y)


func _lift_fog(y: float) -> void :
	if _env == null or not _env.fog_enabled:
		return
	if not _fog_read:
		_fog_base = Vector2(_env.fog_depth_begin, _env.fog_depth_end)
		_fog_read = true
	var lift =  maxf(y - FOG_LIFT_FROM, 0.0) if GameSettings.sky_parallax else 0.0
	_env.fog_depth_begin = _fog_base.x + lift
	_env.fog_depth_end = _fog_base.y + lift * 2.0
