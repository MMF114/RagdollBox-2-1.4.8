class_name ToolDragFX
extends Node3D

const BEAM_SHADER =  preload("res://resources/fx/shaders/tool_drag_beam.gdshader")
const ORB_SHADER =  preload("res://resources/fx/shaders/tool_drag_orb.gdshader")
const SEGMENTS =  48
const FADE_IN =  0.06
const FADE_OUT =  0.14
const BEND =  0.45
const BEND_MAX =  12.0
const HUM_DB =  -15.0
const HUM_PITCH =  0.92
const HUM_PITCH_LOAD =  0.3
const SPARK_EVERY =  0.07
const LIGHT_ENERGY =  1.1

var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _orb: MeshInstance3D
var _orb_mat: ShaderMaterial
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _alpha =  0.0
var _end =  Vector3.ZERO
var _spark_t =  0.0


func _ready() -> void :
	top_level = true
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = BEAM_SHADER
	_beam_mat.set_shader_parameter("core_color", ToolFX.CORE[ToolFX.DRAG])
	_beam_mat.set_shader_parameter("glow_color", ToolFX.GLOW[ToolFX.DRAG])
	_beam = MeshInstance3D.new()
	_beam.name = "Beam"
	_beam.mesh = _strip()
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)
	_orb_mat = ShaderMaterial.new()
	_orb_mat.shader = ORB_SHADER
	_orb_mat.set_shader_parameter("tint", ToolFX.GLOW[ToolFX.DRAG].lerp(ToolFX.CORE[ToolFX.DRAG], 0.3))
	var q =  QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	_orb = MeshInstance3D.new()
	_orb.name = "Orb"
	_orb.mesh = q
	_orb.material_override = _orb_mat
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.custom_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.6))
	_orb.visible = false
	add_child(_orb)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.shadow_enabled = false
	_light.light_color = ToolFX.LIGHT[ToolFX.DRAG]
	_light.omni_range = 2.2
	_light.omni_attenuation = 1.6
	_light.visible = false
	add_child(_light)
	_hum = AudioStreamPlayer3D.new()
	_hum.name = "Hum"
	_hum.bus = Audio.bus_of("tool")
	var r: Dictionary = Sfx.RANGES["tool"]
	_hum.unit_size = float(r.unit_size)
	_hum.max_distance = float(r.max_distance)
	_hum.max_db = 0.0
	_hum.volume_db = -80.0
	var path =  Sfx.DIR + "tool_drag_loop.wav"
	if ResourceLoader.exists(path) and not Sfx.silent and not Net.dedicated:
		var wav =  (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(roundi(wav.get_length() * wav.mix_rate) - 1, 1)
		_hum.stream = wav
	add_child(_hum)


func tick(dt: float, from: Vector3, aim: Vector3, to: Variant, strain: float) -> void :
	var on =  to != null
	if on:
		_end = to as Vector3
	_alpha = move_toward(_alpha, 1.0 if on else 0.0, dt / (FADE_IN if on else FADE_OUT))
	var shown =  _alpha > 0.001
	_beam.visible = shown
	_orb.visible = shown
	_light.visible = shown
	if _hum.stream != null:
		if shown and not _hum.playing:
			_hum.play()
		elif not shown and _hum.playing:
			_hum.stop()
		_hum.global_position = from
		_hum.volume_db = HUM_DB + linear_to_db(maxf(_alpha, 0.0001))
		_hum.pitch_scale = HUM_PITCH + HUM_PITCH_LOAD * strain
	if not shown:
		return
	var span =  from.distance_to(_end)
	var mid =  from + aim.normalized() * minf(span * BEND, BEND_MAX)
	_beam_mat.set_shader_parameter("p0", from)
	_beam_mat.set_shader_parameter("p1", mid)
	_beam_mat.set_shader_parameter("p2", _end)
	_beam_mat.set_shader_parameter("alpha", _alpha)
	_beam_mat.set_shader_parameter("strain", strain)
	_beam.custom_aabb = AABB(from, Vector3.ZERO).expand(mid).expand(_end).grow(0.5)
	_beam.global_transform = Transform3D.IDENTITY
	_orb.global_position = _end
	_orb_mat.set_shader_parameter("alpha", _alpha)
	_orb_mat.set_shader_parameter("strain", strain)
	_light.global_position = _end - (_end - from).normalized() * 0.15
	_light.light_energy = LIGHT_ENERGY * _alpha * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.03))
	if not on:
		return
	_spark_t -= dt
	if _spark_t <= 0.0:
		_spark_t = SPARK_EVERY * randf_range(0.6, 1.4)
		var wfx =  WeaponFX.of(self)
		var v =  FXParticles.jitter(Vector3.UP, 1.2) * randf_range(0.6, 2.2 + strain * 2.0)
		FXParticles.emit(wfx.sparks, Transform3D(Basis.IDENTITY, _end), v, Color(1, 1, 1, randf_range(0.35, 0.8)), 
			Color(randf_range(0.06, 0.16), randf_range(0.0004, 0.0008), randf(), 0.0), ToolFX.EMIT)


static func _strip() -> Mesh:
	var verts =  PackedVector3Array()
	var uvs =  PackedVector2Array()
	var idx =  PackedInt32Array()
	for i in range(SEGMENTS + 1):
		var y =  float(i) / float(SEGMENTS)
		verts.append(Vector3(0, y, 0))
		verts.append(Vector3(1, y, 0))
		uvs.append(Vector2(0, y))
		uvs.append(Vector2(1, y))
		if i < SEGMENTS:
			var b =  i * 2
			idx.append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3])
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
