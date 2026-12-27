class_name WaterView
extends Node3D

const SHADERS =  [
	preload("res://resources/fx/shaders/water_view_mul.gdshader"), 
	preload("res://resources/fx/shaders/water_view_fog.gdshader"), 
	preload("res://resources/fx/shaders/water_view_add.gdshader"), 
]
const PRIORITY =  [100, 101, 102]
const ABOVE =  0.6
const DENSITY =  Vector2(0.06, 0.27)
const EXTINCTION =  0.14
const LIGHT_FLOOR =  0.15
const META =  "water_view"
const AMBIENCE =  preload("res://resources/sfx/water_under_amb.wav")
const AMB_DB =  -4.0
const AMB_OFF_DB =  -60.0
const AMB_IN =  0.35
const AMB_OUT =  0.6

static var enabled =  true

var body: WaterBody
var submerged =  false
var depth =  0.0
var _quads: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _clock =  0.0
var _sun: DirectionalLight3D
var _sun_look =  0.0
var lens: WaterLens
var _faded: WaterBody
var _sun_push =  0.0
var _quality =  -1
var _blood_level =  -1
var _mobile =  false
var _amb: AudioStreamPlayer
var _amb_k =  0.0
var _blood_from: WaterBlood
var _blood_none =  false


static func ensure(n: Node) -> WaterView:
	if DisplayServer.get_name() == "headless":
		return null
	var tree =  n.get_tree()
	if tree == null:
		return null
	var scene: Node = tree.current_scene if tree.current_scene != null else tree.root
	if scene.has_meta(META):
		var found = scene.get_meta(META)
		if is_instance_valid(found):
			return found as WaterView
	var wv =  WaterView.new()
	wv.name = "WaterView"
	scene.set_meta(META, wv)
	scene.add_child.call_deferred(wv)
	return wv


static func extras_on() -> bool:
	return bool(GameSettings.fx.get("water_view", true))


static func listener_under(n: Node) -> float:
	var v =  of(n)
	if v == null or not v.submerged:
		return 0.0
	return clampf(v.depth / 0.3, 0.0, 1.0)


static func light_level(n: Node) -> float:
	var v =  of(n)
	return 0.6 if v == null else float(v._sun_state()[1])


static func of(n: Node) -> WaterView:
	var tree =  n.get_tree() if n != null else null
	if tree == null:
		return null
	var scene: Node = tree.current_scene if tree.current_scene != null else tree.root
	var found = scene.get_meta(META) if scene.has_meta(META) else null
	return found as WaterView if is_instance_valid(found) else null


func _ready() -> void :
	var quad =  QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	for i in SHADERS.size():
		var m =  ShaderMaterial.new()
		m.shader = SHADERS[i]
		m.render_priority = PRIORITY[i]
		var mi =  MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.extra_cull_margin = 16384.0
		mi.custom_aabb = AABB(Vector3(-100000.0, -100000.0, -100000.0), Vector3(200000.0, 200000.0, 200000.0))
		mi.visible = false
		add_child(mi)
		_quads.append(mi)
		_mats.append(m)
	WaterFX.of(self)
	if not Net.dedicated:
		_amb = AudioStreamPlayer.new()
		_amb.name = "UnderwaterAmbience"
		_amb.stream = AMBIENCE
		_amb.bus = Audio.bus_of("ambience")
		_amb.volume_db = AMB_OFF_DB
		add_child(_amb)
	lens = WaterLens.new()
	lens.name = "WaterLens"
	lens.view = self
	add_child(lens)
	_mobile = OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	_mats[2].set_shader_parameter("shaft_steps", 0 if _mobile else 8)
	for i in [0, 2]:
		_mats[i].set_shader_parameter("wave_tex", WaterBody.WAVE_TEX)
	_blood_level = WaterBlood.level()
	_mats[1].set_shader_parameter("blood_wisps", WaterBlood.wisps())
	_mats[1].set_shader_parameter("blood_noise", WaterBlood.noise_tex())


func _process(dt: float) -> void :
	_clock += dt
	_ambience(dt)
	var cam =  get_viewport().get_camera_3d() if get_viewport() != null else null
	var w: WaterBody = null
	if cam != null and enabled:
		w = Waters.body_at(cam.global_position, ABOVE)
	body = w
	if GameSettings.water_quality != _quality:
		_quality = GameSettings.water_quality
		for b: WaterBody in Waters.bodies:
			if is_instance_valid(b):
				b.apply_quality(_quality)
	if WaterBlood.level() != _blood_level:
		_blood_level = WaterBlood.level()
		_mats[1].set_shader_parameter("blood_wisps", WaterBlood.wisps())
		for b: WaterBody in Waters.bodies:
			if is_instance_valid(b):
				b.blood_level_changed()
	_sun_push -= dt
	if _sun_push <= 0.0:
		_sun_push = 0.25
		var st =  _sun_state()
		for b: WaterBody in Waters.bodies:
			if is_instance_valid(b) and b.surface_mat != null:
				b.surface_mat.set_shader_parameter("sun_dir", st[0])
				b.surface_mat.set_shader_parameter("sun_level", st[1])
	if _faded != null and is_instance_valid(_faded) and _faded != w:
		_faded.surface_mat.set_shader_parameter("back_fade", 0.0)
		_faded = null
	if w == null:
		submerged = false
		depth = 0.0
		for q in _quads:
			q.visible = false
		return
	var p =  cam.global_position
	submerged = p.y < w.surface_y()
	depth = maxf(0.0, w.surface_y() - p.y)
	if w.surface_mat != null:
		w.surface_mat.set_shader_parameter("back_fade", 1.0 - clampf(depth / WaterLens.LENS, 0.0, 1.0) if submerged else 0.0)
		_faded = w
	global_position = p
	var o =  w.global_position
	var h =  w.half()
	var fp =  Vector4(o.x - h.x, o.z - h.y, o.x + h.x, o.z + h.y)
	var sun =  _sun_state()
	for m in _mats:
		m.set_shader_parameter("surface_y", w.surface_y())
		m.set_shader_parameter("footprint", fp)
		m.set_shader_parameter("round_shape", 1.0 if w.is_round else 0.0)
		m.set_shader_parameter("deep_color", w.deep)
		m.set_shader_parameter("shallow_color", w.shallow)
		m.set_shader_parameter("density", DENSITY.x + DENSITY.y * w.opacity)
		m.set_shader_parameter("extinction", EXTINCTION)
		m.set_shader_parameter("light_floor", LIGHT_FLOOR)
		m.set_shader_parameter("sun_dir", sun[0])
		m.set_shader_parameter("sun_level", sun[1])
		m.set_shader_parameter("clock", _clock)
		m.set_shader_parameter("submerged", 1.0 if submerged else 0.0)
	var extras =  extras_on()
	_mats[0].set_shader_parameter("caustics", WaterBody.CAUSTICS if w.caustics and extras and _quality > 0 else 0.0)
	if w.blood != null and w.blood.active():
		w.blood.push(_mats[1], w.blood != _blood_from)
		_blood_from = w.blood
		_blood_none = false
	elif not _blood_none:
		WaterBlood.push_none(_mats[1])
		_blood_from = null
		_blood_none = true
	for q in _quads:
		q.visible = true
	_quads[2].visible = extras and _quality >= 2 and not _mobile


func _ambience(dt: float) -> void :
	if _amb == null:
		return
	var want =  1.0 if submerged and depth > 0.05 else 0.0
	_amb_k = move_toward(_amb_k, want, dt / (AMB_IN if want > _amb_k else AMB_OUT))
	if _amb_k <= 0.0:
		if _amb.playing:
			_amb.stop()
		return
	if not _amb.playing:
		_amb.play(randf() * AMBIENCE.get_length())
	_amb.volume_db = lerpf(AMB_OFF_DB, AMB_DB, sqrt(_amb_k))


func _sun_state() -> Array:
	_sun_look -= 1.0
	if (_sun == null or not is_instance_valid(_sun)) and _sun_look <= 0.0:
		_sun_look = 120.0
		var scene =  get_tree().current_scene if get_tree() != null else null
		if scene != null:
			for n in scene.find_children("*", "DirectionalLight3D", true, false):
				if (n as DirectionalLight3D).visible:
					_sun = n
					break
	if _sun == null or not is_instance_valid(_sun) or not _sun.visible:
		return [Vector3(0.3, 0.9, 0.2), 0.35]
	var d =  _sun.global_basis.z.normalized()
	var level =  clampf(_sun.light_energy, 0.05, 1.6) * clampf(d.y * 2.0, 0.08, 1.0)
	return [d, clampf(0.25 + level * 0.75, 0.1, 1.4)]
