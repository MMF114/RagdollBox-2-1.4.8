class_name BodyShaderCheck
extends SubViewport

enum Result{PENDING, FULL, SIMPLE, UNKNOWN, BARE, NONE, SPLIT, FACE, LITE, HAIR}

static var result =  Result.PENDING
static var tier =  0
static var serial =  0
static var failed: PackedStringArray = []

const SIMPLE_SHADER =  preload("res://resources/fx/shaders/body_part_simple.gdshader")
const BARE_SHADER =  preload("res://resources/fx/shaders/body_part_bare.gdshader")
const REST_SHADER =  preload("res://resources/fx/shaders/body_part_rest.gdshader")
const FACE_SHADER =  preload("res://resources/fx/shaders/body_part_face.gdshader")
const REST_LITE_SHADER =  preload("res://resources/fx/shaders/body_part_rest_lite.gdshader")
const HEAD_LITE_SHADER =  preload("res://resources/fx/shaders/body_part_head_lite.gdshader")
const HAIR_SHADER =  preload("res://resources/fx/shaders/body_part_hair.gdshader")
const DECAL_TEX =  "res://resources/fx/textures/scorch_0_albedo.png"
const PATIENCE =  3.0
const ERROR_GRACE =  10.0
const CAP =  60.0
const MIN_FRAMES =  10
const DRAIN_WAIT =  30.0
const HOLD_MS =  500
const SIZE =  128
const VIEW =  0.32
const CAM =  Vector2(0.1, 0.0)
const HEAD_AT =  Vector3(0.13, 0.0, -0.14)
const SCLERA =  Vector2(0.08, 0.012)
const BROW =  Vector2(0.0, 0.012)
const PROBES =  [Vector2(-0.035, 0.08), Vector2(-0.035, 0.0), Vector2(-0.035, -0.08)]
const SKIN =  Color(0.25, 0.18, 0.12)

const TIERS: Array[Dictionary] = [
	{"result": Result.FULL, "split": false}, 
	{"result": Result.SIMPLE, "body": "simple", "split": false}, 
	{"result": Result.SPLIT, "body": "rest", "head": "head", "split": true}, 
	{"result": Result.LITE, "body": "rest_lite", "head": "head_lite", "split": true}, 
	{"result": Result.HAIR, "body": "bare", "head": "hair", "split": true}, 
	{"result": Result.FACE, "body": "bare", "head": "face", "split": true}, 
	{"result": Result.BARE, "body": "bare", "head": "bare", "split": true, "faceless": true}, 
]

static var _started =  false
static var _codes: Dictionary = {}
static var _gate =  Mutex.new()
static var _gate_in =  0
static var _gate_open =  false

var _boxes: Array[MeshInstance3D] = []
var _head: MeshInstance3D


static func run(tree: SceneTree) -> void :
	if _started:
		return
	_started = true
	_grab_codes()
	var floor_tier =  clampi(CompatGuard.body_floor, 0, TIERS.size() - 1)
	if floor_tier > 0:
		apply_tier(floor_tier)
		push_warning("BodyShaderCheck: starting at tier %d (floor saved by an earlier run)" % floor_tier)
	var check =  BodyShaderCheck.new()
	check.name = "BodyShaderCheck"
	tree.root.add_child.call_deferred(check)


static func _grab_codes() -> void :
	if not _codes.is_empty():
		return
	var shaders =  {"simple": SIMPLE_SHADER, "bare": BARE_SHADER, "rest": REST_SHADER, "face": FACE_SHADER, 
		"head": VoxelMesh.HEAD_SHADER, "rest_lite": REST_LITE_SHADER, "head_lite": HEAD_LITE_SHADER, 
		"hair": HAIR_SHADER}
	for k in shaders:
		var s: Shader = shaders[k]
		_codes[k] = s.code


static func apply_tier(t: int) -> void :
	_grab_codes()
	tier = t
	var row: Dictionary = TIERS[t]
	if row.has("body"):
		var code: String = _codes[row.body]
		swap_code(VoxelMesh.BODY_SHADER, code)
		swap_code(VoxelMesh.INTACT_SHADER, code)
	if row.has("head"):
		swap_code(VoxelMesh.HEAD_SHADER, _codes[row.head])
	VoxelMesh.set_split_head(bool(row.split))
	serial += 1


static func drain_compiles() -> void :
	var slots =  _low_slots()
	var start =  Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(DRAIN_WAIT * 1000.0):
		_gate.lock()
		_gate_in = 0
		_gate_open = false
		_gate.unlock()
		var ids: Array[int] = []
		for i in slots:
			ids.append(WorkerThreadPool.add_task(_hold.bind(slots), false, "BodyShaderCheck"))
		var busy =  true
		while busy:
			await RenderingServer.frame_post_draw
			busy = false
			for id in ids:
				if not WorkerThreadPool.is_task_completed(id):
					busy = true
		for id in ids:
			WorkerThreadPool.wait_for_task_completion(id)
		_gate.lock()
		var open =  _gate_open
		_gate.unlock()
		if open:
			return


static func _low_slots() -> int:
	var threads =  int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
	if threads < 0:
		threads = OS.get_processor_count()
	var ratio =  float(ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", 0.3))
	return clampi(int(float(threads) * ratio), 1, maxi(1, threads - 1))


static func _hold(slots: int) -> void :
	_gate.lock()
	_gate_in += 1
	if _gate_in >= slots:
		_gate_open = true
	_gate.unlock()
	var until =  Time.get_ticks_msec() + HOLD_MS
	while Time.get_ticks_msec() < until:
		_gate.lock()
		var open =  _gate_open
		_gate.unlock()
		if open:
			return
		OS.delay_msec(2)
	_gate.lock()
	if not _gate_open:
		_gate_in -= 1
	_gate.unlock()


static func swap_code(shader: Shader, code: String) -> void :
	if shader.code == code:
		return
	if RenderingServer.get_current_rendering_method() == "mobile":
		RenderingServer.shader_set_code(shader.get_rid(), "")
	shader.code = code


func _ready() -> void :
	size = Vector2i(SIZE, SIZE)
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var cam =  Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = VIEW
	cam.position = Vector3(CAM.x, CAM.y, 1.0)
	add_child(cam)
	cam.current = true

	var sun =  DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	var omni =  OmniLight3D.new()
	omni.position = Vector3(CAM.x, CAM.y, 0.6)
	omni.omni_range = 3.0
	omni.light_energy = 0.5
	omni.shadow_enabled = not CompatGuard.blast_safe
	add_child(omni)
	var decal =  Decal.new()
	decal.size = Vector3(1.0, 1.0, 1.0)
	decal.position = Vector3(CAM.x, CAM.y, 0.0)
	decal.texture_albedo = load(DECAL_TEX)
	decal.albedo_mix = 0.0
	add_child(decal)

	var plain =  StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var box =  BoxMesh.new()
	box.size = Vector3.ONE * 0.03
	box.material = plain
	var engine_box =  MeshInstance3D.new()
	engine_box.mesh = box
	add_child(engine_box)
	_boxes.append(engine_box)
	for i in 2:
		var b =  MeshInstance3D.new()
		b.mesh = VoxelMesh.build(Vector3.ONE * 0.03, Vector3i(2, 2, 2), Color(0.8, 0.6, 0.4), 1)
		b.material_override = ShaderMaterial.new()
		add_child(b)
		_boxes.append(b)
	for i in _boxes.size():
		_boxes[i].position = Vector3(PROBES[i].x, PROBES[i].y, 0.05)

	var spec: Dictionary = DollGeometry.PARTS["head"]
	_head = MeshInstance3D.new()
	_head.mesh = VoxelMesh.build(spec.size, spec.voxels, SKIN, 7)
	var head_mat =  ShaderMaterial.new()
	_head.material_override = head_mat
	_head.position = HEAD_AT
	var skin =  SKIN.srgb_to_linear()
	head_mat.set_shader_parameter(&"lk_skin", Vector4(skin.r, skin.g, skin.b, 6.0))
	head_mat.set_shader_parameter(&"lk_base", Vector4(skin.r, skin.g, skin.b, 1.0))
	head_mat.set_shader_parameter(&"lk_hair", Vector4(0.02, 0.015, 0.01, 0.0))
	head_mat.set_shader_parameter(&"fe_iris", Vector4(0.05, 0.2, 0.6, 1.0))
	add_child(_head)

	_watch()


func _dress() -> void :
	(_boxes[1].material_override as ShaderMaterial).shader = VoxelMesh.BODY_SHADER
	(_boxes[2].material_override as ShaderMaterial).shader = VoxelMesh.INTACT_SHADER
	(_head.material_override as ShaderMaterial).shader = VoxelMesh.shader_for(true, false)


static func _px(p: Vector2) -> Vector2i:
	return Vector2i(int((p.x - CAM.x) / VIEW * SIZE + SIZE * 0.5), int((CAM.y - p.y) / VIEW * SIZE + SIZE * 0.5))


static func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.55 + c.b * 0.15


func _watch() -> void :
	var t =  tier
	while true:
		_dress()
		CompatGuard.body_mark(t)
		var faceless =  bool(TIERS[t].get("faceless", false))
		var start =  0
		var frames =  0
		var why =  ""
		var passed =  false
		var fails =  ErrorLog.pipeline_fails
		var failed_at =  -1
		while true:
			await RenderingServer.frame_post_draw
			var now =  Time.get_ticks_msec()
			if frames == 0:
				start = now
			frames += 1
			if failed_at < 0 and ErrorLog.pipeline_fails > fails:
				failed_at = now
			var img =  get_texture().get_image()
			if img == null:
				why = "no image"
			elif img.get_pixelv(_px(PROBES[0])).a < 0.5:
				why = "engine"
			elif img.get_pixelv(_px(PROBES[1])).a < 0.5:
				why = "wounded"
			elif img.get_pixelv(_px(PROBES[2])).a < 0.5:
				why = "intact"
			else:
				var head =  HEAD_AT + Vector3(BROW.x, BROW.y, 0.0)
				var brow =  img.get_pixelv(_px(Vector2(head.x, head.y)))
				var eye =  img.get_pixelv(_px(Vector2(HEAD_AT.x + SCLERA.x, HEAD_AT.y + SCLERA.y)))
				if brow.a < 0.5:
					why = "head"
				elif not faceless and _lum(eye) < maxf(0.08, _lum(brow) * 1.6):
					why = "face"
				else:
					passed = true
			if passed:
				break
			if frames < MIN_FRAMES:
				continue
			if why == "face" and now - start > int(PATIENCE * 1000.0):
				break
			if failed_at >= 0 and now - failed_at > int(ERROR_GRACE * 1000.0):
				break
			if now - start > int(CAP * 1000.0):
				break
		CompatGuard.body_mark(-1)
		if passed:
			result = TIERS[t].result
			break
		if why == "engine" or why == "no image":
			result = Result.UNKNOWN
			break
		failed.append("%d:%s%s" % [t, why, "+err" if failed_at >= 0 else ""])
		if t + 1 >= TIERS.size():
			result = Result.NONE
			push_warning("BodyShaderCheck: no body shader draws on %s (%s): %s" % [
				RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), 
				", ".join(failed)])
			break
		if why == "face" and CompatGuard.body_defer(t + 1):
			result = TIERS[t].result
			push_warning("BodyShaderCheck: tier %d fails (face) on %s (%s); tier %d from the next launch" % [t, 
				RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), t + 1])
			break
		push_warning("BodyShaderCheck: tier %d fails (%s) on %s (%s); trying tier %d" % [t, why, 
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), t + 1])
		CompatGuard.body_lower(t + 1)
		t += 1
		await drain_compiles()
		apply_tier(t)
	queue_free()
