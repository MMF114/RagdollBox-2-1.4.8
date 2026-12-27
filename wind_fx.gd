class_name WindFX
extends Node3D

const SHADER =  preload("res://resources/fx/shaders/sandbox_wind.gdshader")
const STREAKS =  64
const FADE =  0.15
const LOOP_DB =  -8.0
const SILENT_DB =  -50.0

var _mat: ShaderMaterial
var _mmi: MultiMeshInstance3D
var _loop: AudioStreamPlayer3D
var _k =  0.0
var _flow =  1.0


func _ready() -> void :
	top_level = true
	var quad =  QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"reach", ToolSandbox.WIND_RANGE)
	quad.material = _mat
	var mm =  MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = STREAKS
	for i in STREAKS:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf_range(0.9, 1.7), randf(), randf()))
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Streaks"
	_mmi.multimesh = mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var r =  ToolSandbox.WIND_RANGE
	_mmi.custom_aabb = AABB(Vector3( - r * 0.5, - r * 0.5, - r - 2.0), Vector3(r, r, r + 3.0))
	_mmi.visible = false
	add_child(_mmi)
	_loop = AudioStreamPlayer3D.new()
	_loop.name = "Loop"
	_loop.bus = Audio.bus_of("tool")
	_loop.unit_size = 6.0
	_loop.max_distance = 60.0
	_loop.max_db = 0.0
	_loop.volume_db = SILENT_DB
	var path =  Sfx.DIR + "sbx_wind_loop.wav"
	if ResourceLoader.exists(path) and not Sfx.silent:
		var wav =  (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(roundi(wav.get_length() * wav.mix_rate) - 1, 1)
		_loop.stream = wav
	add_child(_loop)


func tick(dt: float, mode: int, origin: Vector3, aim: Vector3) -> void :
	_k = move_toward(_k, 1.0 if mode != 0 else 0.0, dt / FADE)
	var on =  _k > 0.0
	_mmi.visible = on
	if mode != 0:
		_flow = 1.0 if mode == 1 else -1.0
	if on and aim.length_squared() > 0.5 and origin.is_finite():
		global_transform = Transform3D(Basis.looking_at(aim, Vector3.RIGHT if absf(aim.y) > 0.99 else Vector3.UP), origin)
		_mat.set_shader_parameter(&"strength", _k)
		_mat.set_shader_parameter(&"flow", _flow)
	if _loop.stream == null:
		return
	if on:
		if not _loop.playing:
			_loop.play()
		_loop.volume_db = lerpf(SILENT_DB, LOOP_DB, _k)
		_loop.pitch_scale = 1.0 if _flow > 0.0 else 0.84
	elif _loop.playing:
		_loop.stop()
