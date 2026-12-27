class_name BodyWarm
extends Node3D

const PROBE =  2e-05
const AHEAD =  0.06
const SPACING =  0.004
const REACH =  0.0015
const FRAMES =  3
const GROUPS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), 
	Vector2i(2, 1)]

static var running =  0

var _busy =  false
var _done_serial =  -1
var _mesh: ArrayMesh
var _decal_tex: Texture2D


func _exit_tree() -> void :
	if _busy:
		running = maxi(0, running - 1)
		_busy = false


func _ready() -> void :
	_mesh = VoxelMesh.build(Vector3.ONE * PROBE, Vector3i(1, 1, 1), Color(0.8, 0.6, 0.4), 1)
	_decal_tex = load(BodyShaderCheck.DECAL_TEX)
	_run()


func _process(_dt: float) -> void :
	if not _busy and _done_serial != BodyShaderCheck.serial:
		_run()


func _shaders() -> Array[Shader]:
	var out: Array[Shader] = [VoxelMesh.INTACT_SHADER, VoxelMesh.BODY_SHADER]
	if VoxelMesh.split_head:
		out.append(VoxelMesh.HEAD_SHADER)
	return out


func _run() -> void :
	_busy = true
	running += 1
	var serial =  BodyShaderCheck.serial
	for _i in FRAMES:
		await get_tree().process_frame
	var cam =  get_viewport().get_camera_3d()
	if cam == null:
		_busy = false
		running = maxi(0, running - 1)
		return
	CompatGuard.body_mark(BodyShaderCheck.tier)
	var shaders =  _shaders()
	for g in GROUPS.size():
		cam = get_viewport().get_camera_3d()
		if cam == null:
			break
		var group =  _group(GROUPS[g], shaders, cam)
		for _f in FRAMES:
			await get_tree().process_frame
		group.queue_free()
	await get_tree().create_timer(1.0).timeout
	CompatGuard.body_mark(-1)
	_done_serial = serial
	_busy = false
	running = maxi(0, running - 1)


func _group(spec: Vector2i, shaders: Array[Shader], cam: Camera3D) -> Node3D:
	var root =  Node3D.new()
	add_child(root)
	root.global_transform = cam.global_transform.translated_local(Vector3(0.0, 0.0, - maxf(AHEAD, cam.near * 3.0)))
	for i in shaders.size():
		var mi =  MeshInstance3D.new()
		mi.mesh = _mesh
		var mat =  ShaderMaterial.new()
		mat.shader = shaders[i]
		mi.material_override = mat
		mi.position = Vector3((float(i) - 1.0) * SPACING, 0.0, 0.0)
		root.add_child(mi)
	for l in spec.x:
		var light =  OmniLight3D.new()
		light.omni_range = REACH * float(shaders.size())
		light.light_energy = 0.0
		light.shadow_enabled = l == 0 and not CompatGuard.blast_safe
		light.position = Vector3(0.0, SPACING * 0.25 * float(l), 0.0)
		root.add_child(light)
	if spec.y > 0:
		var decal =  Decal.new()
		decal.size = Vector3.ONE * SPACING * float(shaders.size() + 1)
		decal.texture_albedo = _decal_tex
		decal.albedo_mix = 0.0
		root.add_child(decal)
	return root
