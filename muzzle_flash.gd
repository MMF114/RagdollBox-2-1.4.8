


class_name MuzzleFlash
extends Node3D

const SHADER =  preload("res://resources/fx/shaders/muzzle_flame.gdshader")

const MAX_JETS =  6
const REF_RATIO =  0.45
const LIGHT_GAIN =  0.15
const GROWN =  2.03
const LIGHT_FAR =  70.0
const HAZE_FROM =  3.0
const HAZE_MAX =  12.0
const HAZE_COOL =  2.5

const STYLES =  {
	&"rifle": {"len": 1.0, "sharp": 5.5, "ragged": 1.0, "core": 1.0, "gain": 1.0, "show": 1.0, 
		"jets": 3, "jet_len": Vector2(0.25, 0.55), "jet_tilt": 58.0, "jet_sharp": 6.0, "roll": -1.0}, 
	&"hider": {"len": 0.8, "sharp": 7.0, "ragged": 0.8, "core": 1.0, "gain": 1.0, "show": 1.0, 
		"jets": 5, "jet_len": Vector2(0.5, 0.78), "jet_tilt": 66.0, "jet_sharp": 16.0, "roll": -1.0}, 
	&"brake": {"len": 0.75, "sharp": 5.0, "ragged": 0.9, "core": 1.0, "gain": 1.0, "show": 1.0, 
		"jets": 2, "jet_len": Vector2(0.95, 1.25), "jet_tilt": 82.0, "jet_sharp": 7.0, "roll": 0.0, "side_smoke": true}, 
	&"pistol": {"len": 1.0, "sharp": 4.2, "ragged": 1.0, "core": 0.9, "gain": 1.0, "show": 1.0, 
		"jets": 1, "jet_len": Vector2(0.28, 0.5), "jet_tilt": 62.0, "jet_sharp": 5.0, "roll": 90.0}, 
	&"shotgun": {"len": 1.0, "sharp": 2.3, "ragged": 1.25, "core": 0.85, "gain": 1.0, "show": 1.0, 
		"jets": 0, "jet_len": Vector2.ZERO, "jet_tilt": 60.0, "jet_sharp": 8.0, "roll": -1.0}, 
	&"suppressed": {"len": 1.0, "sharp": 3.0, "ragged": 0.6, "core": 0.45, "gain": 0.4, "show": 0.4, 
		"jets": 0, "jet_len": Vector2.ZERO, "jet_tilt": 60.0, "jet_sharp": 8.0, "roll": -1.0}, 
	&"launcher": {"len": 1.0, "sharp": 2.0, "ragged": 1.0, "core": 0.5, "gain": 0.5, "show": 1.0, 
		"jets": 0, "jet_len": Vector2.ZERO, "jet_tilt": 60.0, "jet_sharp": 8.0, "roll": -1.0}, 
}

const BY_ID =  {
	"M16": &"hider", "AUG": &"hider", "SVD": &"hider", "MP7": &"hider", 
	"AWM": &"brake", 
	"Glock17": &"pistol", "Beretta92FS": &"pistol", "M1911": &"pistol", "DesertEagle": &"pistol", "ColtPython": &"pistol", 
	"ASVal": &"suppressed", "M32A1": &"launcher", 
}
const BY_PART =  {"flash": &"hider", "brake": &"brake", "suppressor": &"suppressed"}

static var _noise: ImageTexture3D
static var _cube: BoxMesh



var duration =  0.04
var light_energy =  5.0
var flame_energy =  1.8

var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _light: OmniLight3D
var _style: Dictionary = STYLES[&"rifle"]
var _length =  0.2
var _sharp =  5.0
var _age =  1.0
var _energy =  1.0
var _lit =  false
var _warm =  3
var _jets =  PackedVector4Array()
var _heat =  0.0
var _last_pos =  Vector3.INF
var _vel =  Vector3.ZERO


static func style_of(id: String, stats: Dictionary, part_kind: String = "") -> StringName:
	var named =  StringName(str(stats.get("flash_style", "")))
	if STYLES.has(named):
		return named
	if BY_PART.has(part_kind):
		return BY_PART[part_kind]
	if str(stats.get("fire_reach", "")) == "suppressed":
		return &"suppressed"
	if int(stats.get("pellets", 1)) > 1:
		return &"shotgun"
	return BY_ID.get(id, &"rifle")


static func _noise_tex() -> ImageTexture3D:
	if _noise == null:
		var n =  FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.seed = 7
		n.frequency = 0.11
		n.fractal_octaves = 2
		var slices =  n.get_seamless_image_3d(32, 32, 32, false, 0.3, true)
		_noise = ImageTexture3D.new()
		_noise.create(slices[0].get_format(), 32, 32, 32, false, slices)
	return _noise


func build(length: float, width: float, style: StringName = &"rifle") -> void :
	_style = STYLES.get(style, STYLES[&"rifle"])
	_length = length * float(_style.len)
	_sharp = clampf(float(_style.sharp) * pow(REF_RATIO * length / maxf(width, 0.001), 1.2), 1.2, 16.0)
	_jets.resize(MAX_JETS)

	if _cube == null:
		_cube = BoxMesh.new()
		_cube.size = Vector3.ONE * 2.0
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("noise", _noise_tex())
	_mat.set_shader_parameter("age", 1.0)
	_mat.set_shader_parameter("core", float(_style.core))
	_mat.set_shader_parameter("ragged", float(_style.ragged))
	_mat.set_shader_parameter("jet_sharp", float(_style.jet_sharp))

	_mesh = MeshInstance3D.new()
	_mesh.name = "Flame"
	_mesh.mesh = _cube
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.extra_cull_margin = 2.0
	add_child(_mesh)

	_light = OmniLight3D.new()
	_light.name = "FlashLight"
	_light.light_color = Color(1.0, 0.72, 0.42)
	_light.omni_attenuation = 0.6
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 0.0, - _length * 0.6)
	_light.visible = false
	add_child(_light)



func fire(dim: float = 1.0) -> void :
	_heat = minf(HAZE_MAX, _heat + 1.0)
	_smoke()
	if randf() > float(_style.show):
		stop()
		return
	_age = 0.0
	_warm = 0
	_energy = dim * randf_range(0.75, 1.2)
	var size =  randf_range(0.78, 1.22) * (1.3 if randf() < 0.12 else 1.0)
	var reach =  _length * size
	var count =  int(_style.jets)
	var span: Vector2 = _style.jet_len
	var tilt =  deg_to_rad(float(_style.jet_tilt))
	var fixed =  float(_style.roll) >= 0.0
	var roll =  deg_to_rad(float(_style.roll)) if fixed else randf() * TAU
	var ahead =  reach * GROWN * 0.5
	var bound =  ahead * 1.05
	for i in count:
		var a =  roll + TAU * float(i) / float(count) + (0.0 if fixed else randf_range(-0.3, 0.3))
		var t =  tilt + randf_range(-0.12, 0.12)
		var w =  randf_range(span.x, span.y)
		var dir =  Vector3(cos(a) * sin(t), sin(a) * sin(t), - cos(t))
		_jets[i] = Vector4(dir.x, dir.y, dir.z, w)
		var r =  ahead * w
		bound = maxf(bound, (dir * r + Vector3(0.0, 0.0, ahead)).length() + r)
	var sharp =  _sharp * randf_range(0.85, 1.2)
	_mat.set_shader_parameter("seed", randf() * 31.0)
	_mat.set_shader_parameter("energy", flame_energy * float(_style.gain) * _energy)
	_mat.set_shader_parameter("reach", reach)
	_mat.set_shader_parameter("sharp", sharp)
	_mat.set_shader_parameter("lobe_wide", pow(sharp / (sharp + 1.0), sharp * 0.5) / sqrt(sharp + 1.0))
	_mat.set_shader_parameter("jets", _jets)
	_mat.set_shader_parameter("jet_count", count)
	_mat.set_shader_parameter("bound", bound)
	_mat.set_shader_parameter("bound_ahead", ahead)
	_mat.set_shader_parameter("age", 0.0)
	_mesh.visible = true
	var cam =  get_viewport().get_camera_3d() if is_inside_tree() else null
	_lit = cam == null or cam.global_position.distance_squared_to(global_position) < LIGHT_FAR * LIGHT_FAR
	_light.omni_range = 4.0 + 0.6 * light_energy


func _smoke() -> void :
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var hazy =  _heat > HAZE_FROM and randf() < 0.55
	var side: bool = _style.get("side_smoke", false)
	if not hazy and not side:
		return
	var fx =  WeaponFX.of(self)
	var xf =  global_transform.orthonormalized()
	if WeaponFX._wet(xf.origin):
		return
	var fwd =  - xf.basis.z
	if hazy:
		var k =  (_heat - HAZE_FROM) / (HAZE_MAX - HAZE_FROM)
		var v =  fwd * randf_range(0.25, 0.8) + FXParticles.unit() * 0.12 + Vector3(0.0, 0.1, 0.0) + _vel * 0.6
		FXParticles.emit(fx.puffs, Transform3D(Basis.IDENTITY, xf.origin + fwd * randf_range(0.05, 0.3)), v, 
			Color(0.78, 0.77, 0.75, randf_range(0.05, 0.09) * (0.6 + 0.4 * k)), 
			Color(randf_range(1.5, 2.3), 0.035, randf_range(0.16, 0.26), randf()), WeaponFX.EMIT)
	if side:
		for s: float in [-1.0, 1.0]:
			var dir =  (xf.basis.x * s + fwd * 0.15).normalized()
			FXParticles.emit(fx.puffs, Transform3D(Basis.IDENTITY, xf.origin + dir * 0.04), dir * randf_range(2.0, 3.5) + _vel, 
				Color(0.8, 0.79, 0.77, randf_range(0.1, 0.16)), 
				Color(randf_range(0.45, 0.8), 0.03, randf_range(0.1, 0.16), randf()), WeaponFX.EMIT)


func stop() -> void :
	if _age >= 1.0 and not _light.visible and not _mesh.visible:
		return
	_age = 1.0
	_warm = 0
	_light.visible = false
	_mesh.visible = false


func tick(dt: float) -> void :
	if dt > 0.0:
		var at =  global_position
		if _last_pos != Vector3.INF:
			_vel = _vel.lerp((at - _last_pos) / dt, 0.15)
		_last_pos = at
		_heat = maxf(0.0, _heat - dt * HAZE_COOL)
	if _age >= 1.0:
		if _warm > 0:
			_warm -= 1
		elif _mesh.visible or _light.visible:
			_light.visible = false
			_mesh.visible = false
		return
	var fade =  (1.0 - _age) * (1.0 - _age)
	_mat.set_shader_parameter("age", _age)
	_light.visible = _lit
	_light.light_energy = light_energy * LIGHT_GAIN * _energy * fade
	_age = minf(1.0, _age + dt / duration)
