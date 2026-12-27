





















class_name BloodFX
extends Node3D

const HUSK_FLAT =  0.96
const GROUP =  &"blood_fx"


const CHECK_R =  3

const UPLOAD_GAP =  1.0 / 30.0


const LEVEL_NAMES =  ["低", "中", "高", "极高"]





enum {TYPE_UNITS, TYPE_DECALS, TYPE_MIXED}
const TYPE_NAMES =  ["粒子型", "贴花型", "混合型"]








enum {FLOW_REAL, FLOW_WHOLE, FLOW_STAIN}
const FLOW_NAMES =  ["真实", "完整", "染色"]
const HZ_VALUES =  [15, 20, 30, 60]





const QUALITY =  [
	{"drops": 200, "runs": 64, "specks": 4096, "tiles": 48, "uploads": 4, "spray": 0.5, "view": 35.0}, 
	{"drops": 400, "runs": 128, "specks": 12288, "tiles": 128, "uploads": 8, "spray": 1.0, "view": 60.0}, 
	{"drops": 800, "runs": 224, "specks": 24576, "tiles": 256, "uploads": 12, "spray": 1.6, "view": 90.0}, 
	{"drops": 1400, "runs": 320, "specks": 49152, "tiles": 384, "uploads": 16, "spray": 2.4, "view": 120.0}, 
]



const PRECISION =  [
	{"sub_step": 0.01, "max_sub": 4, "ways": 3, "checks": 960, "puddle_cells": 7500, "puddle_units": 600}, 
	{"sub_step": 0.006, "max_sub": 6, "ways": 3, "checks": 1920, "puddle_cells": 15000, "puddle_units": 1200}, 
	{"sub_step": 0.004, "max_sub": 10, "ways": 5, "checks": 2880, "puddle_cells": 24000, "puddle_units": 1800}, 
	{"sub_step": 0.003, "max_sub": 14, "ways": 5, "checks": 3840, "puddle_cells": 36000, "puddle_units": 2700}, 
]









const PRESET_NAMES =  ["低", "中", "高", "最高"]
const PRESETS: Array[Dictionary] = [
	{"quality": 0, "precision": 0, "hz": 15, "mist": false}, 
	{"quality": 1, "precision": 1, "hz": 30, "mist": true}, 
	{"quality": 2, "precision": 2, "hz": 30, "mist": true}, 
	{"quality": 3, "precision": 3, "hz": 60, "mist": true}, 
]




const FILM_CAPS =  [0, 128, 256, 512, 1024, -1]
const FILM_CAP_NAMES =  ["自动", "32 m²", "64 m²", "128 m²", "256 m²", "无限"]
const TILE_SIDE =  BloodProps.TILE_CELLS + 2 * BloodTile.APRON
const TILE_MB =  6.0 * TILE_SIDE * TILE_SIDE * 4.0 / 1048576.0



const SPECK_RB =  BloodProps.CELL * 0.75
const SIN_BODY =  0.26
const TAIL_LEN =  1.0
const TAIL_W =  0.4
const FRONT_K =  0.4
const CAST_AT =  1.2
const CAST_LIFT =  0.004
const CAST_V =  0.5
const CAST_UP =  0.3
const SCRAPE_REACH =  0.05
const SPLASH_SKIP =  0.03
const SPLASH_REACH =  2.0
const SPLASH_D0 =  0.08
const SPLASH_DK =  0.35
const SPLASH_D_MAX =  0.5
const SPLASH_E_MAX =  1.0 / SIN_BODY
const SPLASH_GAP =  0.1
const SPLASH_HOLD =  1.0
const SPLASH_MM =  0.1
const SPLASH_V =  9.0
const SPLASH_EXT =  Vector2(2.7, 1.8)


const POOL_REACH =  4
const POOL_ML =  0.03


const EVICT_IDLE =  20.0
const FADE_TIME =  2.0

const SPREAD =  0.06




const LAND_BUDGET_US =  600
const CHECK_BUDGET_US =  1000
const PUD_CELL =  1.0
const PUD_AHEAD =  0.5
const LAND_BUDGET_FREE_US =  4000
const MESH_BUDGET_MIN_US =  400
const CHECK_BUDGET_FREE_US =  2500
const FRAME_BUSY_US =  12000
const FRAME_TARGET_US =  5500
const FRAME_FREE_US =  7000







static var repeatable =  false
static var mist_only =  false
const LAND_BUDGET_N =  64

var time =  0.0
var tick =  0
var surfaces: Dictionary = {}
var puddles: Dictionary = {}
var _puddles_on: Dictionary = {}
var _pud_cells: Dictionary = {}
var _pud_rect: Dictionary = {}
var _pud_due: Dictionary = {}
var runs: BloodRuns
var stains: BloodStains
var drops: BloodDrops
var specks: BloodSpecks
var spray: BloodSpray
var on_mesh: BloodMeshStains

var audio =  BloodAudio.new()








var size_k =  1.0
var foot =  1.0
const LOW_DROP_R =  0.008
const LOW_UNIT_CELLS =  1.0
const LOW_DROP_STEP =  1.0 / 30.0
const LOW_FILM_MM =  0.06
var unit_r =  0.0
var lowres =  false
const FREE_RB_MAX =  0.06
var cell_ml =  BloodProps.CELL_ML






var trail_mm =  0.0
var keep_mm =  BloodProps.KEEP_MM
var flow_mode =  FLOW_REAL
var blood_type =  TYPE_MIXED
var mist_on =  true
var sim_hz =  30.0
var quality: Dictionary = QUALITY[1]
var precision: Dictionary = PRECISION[1]
var tile_count =  0
var pin_noise: FastNoiseLite
var spread_noise: FastNoiseLite

var cost_physics =  0
var cost_process =  0

var cost_parts =  Vector3i.ZERO
var cost_bleed =  0

var cost_upload =  0
var uploads =  0


var cost_drops =  0
var cost_specks =  0
var cost_land =  0
var cost_draw =  0
var cost_evict =  0
var cost_mesh =  0
var tiles_built =  0

var _sim_acc =  0.0
var _bleeders: Array = [[], []]
var _drop_acc =  0.0
static var drop_step =  1.0 / 72.0
static var redraw_always =  false
var _ticked =  false
var _bleed_turn =  0

var _since_physics =  0.0
var _alias: Dictionary = {}
var pud_dirty: Dictionary = {}
var gate_dirty: Dictionary = {}
var _awake: Dictionary = {}
var _group_of: Dictionary = {}
var _grow_ids =  PackedInt32Array()
var _grow_at =  -1
var _next_puddle =  1
var _dirty: Dictionary = {}
var _check_queue: Array[BloodSurface] = []
var _check_set: Dictionary = {}
var _taps: Array[Dictionary] = []
var _query: PhysicsRayQueryParameters3D
var _point: PhysicsPointQueryParameters3D
var _exclude: Array[RID] = []

var _exclude_with: Dictionary = {}

var _applied =  []
var _evict_t =  0.0

var _fading: Dictionary = {}


var _landed: Array = []
var _land_core: Object = null
var _land_sids: Dictionary = {}
var _step_core: Object = null
static var shed_native =  OS.get_environment("RDB2_SHEDCORE") != "0"
static var wound_native =  OS.get_environment("RDB2_WOUNDCORE") != "0"
static var check_native =  OS.get_environment("RDB2_CHECKCORE") != "0"
static var grow_native =  OS.get_environment("RDB2_GROWCORE") != "0"
static var thread_on =  OS.get_environment("RDB2_BLOODTHREAD") != "0"
static var in_job =  false
static var main_ops: Array[Callable] = []
static var main_tid =  -1
static var clock_at =  0.0
var _space: Object = null
var _touch_ok =  false
var _threaded =  false
var _job =  -1
var _main_tid =  0
var _pending: Array[Callable] = []
var _splashes: Array[Vector4] = []
var _rng: RandomNumberGenerator = null
var _stepped =  true
var cost_wait =  0
var cost_main =  0
var cost_job =  Vector2i.ZERO
var waits =  0
var cost_sync =  0
var trace_ops =  false
var op_cost =  {}
var surf_wait =  false
var _post_join =  false
var _frame_at =  0
var _frame_gap =  0
var _spent =  0
var _spent_last =  0

static var _edge_noise: NoiseTexture2D
static var _quad: ArrayMesh


const RENDER_LAYER =  11


static func layer(vi: VisualInstance3D) -> void :
	vi.layers = 1 << (RENDER_LAYER - 1)


static func of(n: Node) -> BloodFX:
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as BloodFX
	if fx == null:
		fx = BloodFX.new()
		fx.name = "BloodFX"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


func _init() -> void :
	add_to_group(GROUP)

	add_to_group(Explosion.LISTENERS)


func _exit_tree() -> void :
	_join()
	_unhook()
	if _space != null:
		BloodRng.rng = null
		_space.set_rng(null)
		_space.teardown()
		_space = null
		_threaded = false
	BloodFilmBatch.reset()


func _ready() -> void :

	process_priority = 60
	pin_noise = FastNoiseLite.new()
	pin_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	pin_noise.frequency = 1.0 / 6.0
	pin_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	pin_noise.fractal_octaves = 2
	spread_noise = FastNoiseLite.new()
	spread_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	spread_noise.frequency = 1.0 / 22.0
	spread_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	spread_noise.fractal_octaves = 3
	spread_noise.seed = 7
	_query = PhysicsRayQueryParameters3D.new()
	_point = PhysicsPointQueryParameters3D.new()
	runs = BloodRuns.new(self)
	stains = BloodStains.new(self)
	drops = BloodDrops.new(self, int(quality.drops))
	specks = BloodSpecks.new(self)
	spray = BloodSpray.new(self)
	on_mesh = BloodMeshStains.new(self)
	if Native.land_core and ClassDB.class_exists(&"BloodLandCore"):
		_land_core = ClassDB.instantiate(&"BloodLandCore")
		_land_core.setup(self, specks, audio)
		if drops._core != null and drops._core.has_method(&"set_land"):
			drops._core.set_land(_land_core)
		if ClassDB.class_exists(&"BloodStepCore"):
			_step_core = ClassDB.instantiate(&"BloodStepCore")
			_step_core.setup(self, _land_core, runs, drops, audio, puddles, _alias, _awake, _exclude, _taps, _check_queue, _check_set, 
				pud_dirty, gate_dirty, surfaces)
			_step_core.set_flags(shed_native, BloodTile.pud_fast and BloodPuddle.v3_core_ok() and not BloodFilmBatch.on)
	_configure()
	_main_tid = OS.get_thread_caller_id()
	main_tid = _main_tid
	_warm_up()
	if thread_on:
		set_threaded(true)


func can_thread() -> bool:
	if not ClassDB.class_exists(&"BloodSpace") or _land_core == null or _step_core == null or drops._core == null:
		return false
	if runs.core == null or not BloodPuddle.v3_core_ok() or not Native.blood_grid:
		return false
	return int(ProjectSettings.get_setting_with_override("rendering/driver/threads/thread_model")) == 2\
	or DisplayServer.get_name() == "headless"


func threaded() -> bool:
	return _threaded


static func touch_body(body: Node) -> void :
	if body == null or not is_instance_valid(body) or not body.is_inside_tree():
		return
	var fx =  body.get_tree().get_first_node_in_group(GROUP) as BloodFX
	if fx != null and fx._space != null and fx._touch_ok:
		Callable(fx._space, &"touch").call_deferred(body)


func set_threaded(on: bool) -> bool:
	_join()
	if on and not can_thread():
		on = false
	if on == _threaded:
		return _threaded
	if on:
		_space = ClassDB.instantiate(&"BloodSpace")
		_space.setup(self, get_tree().root, get_world_3d().space)
		_touch_ok = _space.has_method(&"touch")
		if _rng == null:
			_rng = RandomNumberGenerator.new()
			_rng.seed = 1540483477
		BloodRng.rng = _rng
		_space.set_rng(_rng)
		_step_core.set_defer(true)
		BloodFilmBatch.gate_mark()
		process_physics_priority = -1000
		process_priority = -1000
		_post_join = DisplayServer.get_name() != "headless"
		if _post_join and not RenderingServer.frame_post_draw.is_connected(_join):
			RenderingServer.frame_post_draw.connect(_join)
		if not get_tree().physics_frame.is_connected(_join):
			get_tree().physics_frame.connect(_join)
			get_tree().process_frame.connect(_join)
	else:
		BloodRng.rng = null
		_space.set_rng(null)
		_step_core.set_defer(false)
		for e: Array in _step_core.run_sheds(tick, time):
			_shed_now(e[0], e[1], int(e[2]))
		_space.teardown()
		_space = null
		process_physics_priority = 0
		process_priority = 60
		_unhook()
	for key in surfaces:
		(surfaces[key] as BloodSurface).watch_on(_space)
	_threaded = on
	_stepped = false
	return on


func _unhook() -> void :
	if RenderingServer.frame_post_draw.is_connected(_join):
		RenderingServer.frame_post_draw.disconnect(_join)
	var tree =  get_tree()
	if tree != null and tree.physics_frame.is_connected(_join):
		tree.physics_frame.disconnect(_join)
		tree.process_frame.disconnect(_join)


func _mirror_kind(co: Object) -> int:
	if co is CharacterBody3D:
		return -1
	if co is DroppedWeapon and FPWeapon.STATS.has((co as DroppedWeapon).weapon_id):
		return -1
	return _land_kind(co)


func _jobs_ok() -> bool:
	return _threaded and flow_mode != FLOW_STAIN and Waters.bodies.is_empty()


func _held() -> bool:
	return _job >= 0 and OS.get_thread_caller_id() == _main_tid


func settle() -> void :
	if _held():
		_join()


static func later(c: Callable) -> void :
	if in_job:
		if OS.get_thread_caller_id() == main_tid:
			push_error("BloodFX.later on the main thread during a blood job: %s" % c)
		main_ops.append(c)
	else:
		c.call()


func on_main(c: Callable) -> void :
	later(c)


func _launch(c: Callable) -> void :
	clock_at = Sfx.clock()
	_job = WorkerThreadPool.add_task(c, true)
	if EngineDebugger.is_active() and ( not _post_join or not RenderingServer.render_loop_enabled
			or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED):
		_join.call_deferred()


func _join() -> void :
	if _job < 0 or OS.get_thread_caller_id() != _main_tid:
		return
	var t0 =  Time.get_ticks_usec()
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	var t1 =  Time.get_ticks_usec()
	cost_wait += t1 - t0
	if t1 - t0 > 20:
		waits += 1
	while not main_ops.is_empty() or not _pending.is_empty():
		var ops =  main_ops
		main_ops = []
		if trace_ops:
			for c in ops:
				var o0 =  Time.get_ticks_usec()
				c.call()
				var nm =  "%s.%s" % [c.get_object().get_class() if c.get_object() != null else "?", c.get_method()]
				var e: Vector2i = op_cost.get(nm, Vector2i.ZERO)
				op_cost[nm] = e + Vector2i(Time.get_ticks_usec() - o0, 1)
		else:
			for c in ops:
				c.call()
		var pend =  _pending
		_pending = []
		for c in pend:
			if _args_alive(c):
				c.call()
	cost_main += Time.get_ticks_usec() - t1


static func _args_alive(c: Callable) -> bool:
	for a in c.get_bound_arguments():
		if typeof(a) == TYPE_OBJECT and not is_instance_valid(a):
			return false
	return true


func _job_on() -> void :
	in_job = true
	_space.set_job(true)


func _job_off() -> void :
	_space.set_job(false)
	in_job = false





static func set_preset(level: int) -> void :
	var row: Dictionary = PRESETS[clampi(level, 0, PRESETS.size() - 1)]
	GameSettings.blood_quality = int(row.quality)
	GameSettings.blood_precision = int(row.precision)
	GameSettings.blood_hz = int(row.hz)
	GameSettings.blood_mist = bool(row.mist)




static func preset_of() -> int:
	for i in PRESETS.size():
		var row: Dictionary = PRESETS[i]
		if GameSettings.blood_quality != int(row.quality):
			continue
		if GameSettings.blood_precision != int(row.precision):
			continue
		if GameSettings.blood_hz != int(row.hz) or GameSettings.blood_mist != bool(row.mist):
			continue
		return i
	return -1




func _configure() -> void :
	var now =  [GameSettings.blood_size, GameSettings.blood_type, GameSettings.mist_live(), 
		GameSettings.blood_quality, GameSettings.blood_precision, GameSettings.blood_hz, 
		GameSettings.blood_flow(), GameSettings.blood_blob, GameSettings.blood_lowres, GameSettings.blood_on]
	if now == _applied:
		return
	if not GameSettings.blood_on and is_inside_tree() and not _applied.is_empty() and bool(_applied.back()):
		_taps.clear()
		clear_all()
	_applied = now
	var low =  GameSettings.blood_lowres
	var cell =  BloodProps.CELL * BloodProps.LOW_K if low else BloodProps.CELL
	if cell != BloodProps.cell:
		if is_inside_tree():
			_clear_blood()
		BloodProps.cell = cell
		BloodProps.tile_shift = BloodProps.LOW_SHIFT if low else 7
		BloodTile.mask_mm = BloodTile.MASK_MM / BloodProps.low_k()
		BloodTile.h_floor = LOW_FILM_MM if low else 0.0
		BloodPuddle.set_scale(BloodProps.low_k())
	size_k = clampf(GameSettings.blood_size, GameSettings.BLOOD_SIZE_MIN, GameSettings.BLOOD_SIZE_MAX)
	foot = sqrt(size_k)
	cell_ml = BloodProps.cell * BloodProps.cell * 1000.0 / size_k
	lowres = low
	unit_r = BloodProps.cell * LOW_UNIT_CELLS * foot if low else 0.0
	var flow =  clampi(GameSettings.blood_flow(), 0, FLOW_NAMES.size() - 1)



	if (flow == FLOW_STAIN) != (flow_mode == FLOW_STAIN) and is_inside_tree():
		runs.clear()
		stains.clear()
		_drop_puddles()
	flow_mode = flow
	match flow_mode:
		FLOW_WHOLE:
			trail_mm = BloodProps.BODY_MM
		FLOW_STAIN:
			trail_mm = BloodProps.STAIN_MM
		_:
			trail_mm = 0.0
	keep_mm = maxf(BloodProps.KEEP_MM, trail_mm)
	blood_type = clampi(GameSettings.blood_type, 0, TYPE_NAMES.size() - 1)
	mist_on = GameSettings.mist_live()
	drops.set_blob(GameSettings.blood_blob or low, low)
	drops.one_r = LOW_DROP_R if low else 0.0
	quality = QUALITY[clampi(GameSettings.blood_quality, 0, QUALITY.size() - 1)]
	precision = PRECISION[clampi(GameSettings.blood_precision, 0, PRECISION.size() - 1)]
	sim_hz = float(GameSettings.blood_hz) if GameSettings.blood_hz in HZ_VALUES else 30.0
	drops.set_capacity(int(quality.drops))
	runs.set_capacity(int(quality.runs))
	runs.sub_step = float(precision.sub_step) * BloodProps.low_k()
	runs.max_sub = int(precision.max_sub)
	runs.ways = int(precision.ways)
	specks.cap = int(quality.specks)
	specks.set_view(float(quality.view))
	on_mesh.cap = int(quality.specks) / 4
	on_mesh.set_view(float(quality.view))
	for key in surfaces:
		var surf =  surfaces[key] as BloodSurface
		for k in surf.tiles:
			(surf.tiles[k] as BloodTile).set_view(float(quality.view))
	BloodFilmBatch.set_view(float(quality.view))
	_pud_env()
	_sync_step()
	for id in puddles:
		_wake(puddles[id])


func _sync_step() -> void :
	if _step_core == null:
		return
	_step_core.set_state(tick, time, BloodProps.cell, cell_ml, keep_mm, foot, size_k, sim_hz, flow_mode, 
		BloodPuddle.v3 and BloodPuddle.v3_core_ok())
	_step_core.set_runs(runs.core, runs._sids, runs._on_core())
	if drops._core != null:
		_step_core.set_drops(drops._core, drops.one_r, drops.blob)


var _pud_env_obj: Object = null


func _pud_env() -> void :
	if not BloodPuddle.v3_core_ok():
		return
	if _pud_env_obj == null:
		_pud_env_obj = ClassDB.instantiate(&"BloodPuddleV3")
	_pud_env_obj.env(BloodProps.cell, cell_ml, keep_mm, foot, size_k, BloodPuddle.UNIT_AREA)




func _warm_up() -> void :
	var tile =  BloodTile.new(0, 0, 1, 1)
	tile.put(tile.idx(0, 0), 1.0)
	tile.build(self, Transform3D(Basis.IDENTITY, Vector3(0.0, -200.0, 0.0)), 0.0, "warm_up", 0.5, 60.0, 
		Vector2i(1, 1), Vector2(BloodProps.cell, BloodProps.cell))

	var body =  StaticBody3D.new()
	var shape =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = Vector3(0.1, 0.1, 0.1)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = Vector3(0.0, -200.0, 0.0)
	var surf =  BloodSurface.new(self, body, body.get_shape_owners()[0], box, 2)
	surf.refresh(tick)
	specks.add(surf, 0.05, 0.05, 0.0, 0.002, 0.002, 0.05, 0.5, 0.5, false)
	specks.flush()
	var stain =  on_mesh.warm_node()
	add_child(stain)
	stain.global_position = Vector3(0.0, -200.0, 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	tile.free_render()
	body.queue_free()
	stain.queue_free()










func _physics_process(dt: float) -> void :
	if _jobs_ok():
		_physics_threaded(dt)
		return
	if _threaded:
		_join()
		_step_core.set_defer(false)
		for e: Array in _step_core.run_sheds(tick, time):
			_shed_now(e[0], e[1], int(e[2]))
	var t0 =  Time.get_ticks_usec()
	_pud_env()
	tick += 1
	if _land_core != null:
		_land_core.set_clock(tick, time)
	_sync_step()
	_ticked = true
	_since_physics = 0.0
	var sim_dt =  1.0 / sim_hz
	_sim_acc += dt
	var common =  _sim_acc >= sim_dt - 1e-05
	var next =  (0.0 if common else _sim_acc) + dt >= sim_dt - 1e-05
	if common:
		_sim_acc = 0.0
		_step_bleeders(0)
		if next:
			_step_bleeders(1)
		cost_bleed = Time.get_ticks_usec() - t0
	elif next:
		_step_bleeders(1)
		cost_bleed = Time.get_ticks_usec() - t0
	else:
		cost_bleed = 0
	_follow_taps(dt)
	_tick_taps(dt)
	if common:
		_process_checks()
	var t1 =  Time.get_ticks_usec()
	if flow_mode == FLOW_STAIN:
		if common:
			stains.step(sim_dt)
	else:
		runs.step(dt, sim_dt)
	var t2 =  Time.get_ticks_usec()
	if common and flow_mode != FLOW_STAIN:
		_grow_puddles(sim_dt)
	var t3 =  Time.get_ticks_usec()
	cost_physics = t3 - t0
	cost_parts = Vector3i(t1 - t0, t2 - t1, t3 - t2)


func _physics_threaded(dt: float) -> void :
	_join()
	_step_core.set_defer(true)
	var t0 =  Time.get_ticks_usec()
	_pud_env()
	tick += 1
	_land_core.set_clock(tick, time)
	_sync_step()
	_ticked = true
	_since_physics = 0.0
	var sim_dt =  1.0 / sim_hz
	_sim_acc += dt
	var common =  _sim_acc >= sim_dt - 1e-05
	var next =  (0.0 if common else _sim_acc) + dt >= sim_dt - 1e-05
	if common:
		_sim_acc = 0.0
		_step_bleeders(0)
		if next:
			_step_bleeders(1)
	elif next:
		_step_bleeders(1)
	_follow_taps(dt)
	cost_bleed = Time.get_ticks_usec() - t0
	var ts =  Time.get_ticks_usec()
	_space.sync(true)
	cost_sync += Time.get_ticks_usec() - ts
	_stepped = true
	runs.lod_prep(sim_dt)
	cost_physics = Time.get_ticks_usec() - t0
	cost_parts = Vector3i(cost_bleed, 0, 0)
	_launch(_job_tick.bind(dt, sim_dt, common))


func _job_tick(dt: float, sim_dt: float, common: bool) -> void :
	_job_on()
	var t0 =  Time.get_ticks_usec()
	_run_sheds()
	_tick_taps(dt)
	if common:
		_process_checks()
	runs.step(dt, sim_dt)
	if common:
		_grow_puddles(sim_dt)
	cost_job.x = Time.get_ticks_usec() - t0
	_job_off()


func _process_threaded(dt: float, t0: int) -> void :
	time += dt
	_step_core.set_clock(tick, time)
	_land_core.set_clock(tick, time)
	_land_core.set_state(blood_type, foot, size_k, keep_mm, unit_r, BloodProps.cell, cell_ml, not Waters.bodies.is_empty(), 
		float(quality.spray))
	_since_physics += dt
	RenderingServer.global_shader_parameter_set(&"blood_time", time)
	if not spray.later.is_empty():
		spray.run_later()
	_drop_acc += dt
	var drop_dt =  -1.0
	if _drop_acc >= (maxf(drop_step, LOW_DROP_STEP) if lowres else drop_step) - 1e-05:
		drop_dt = _drop_acc
		_drop_acc = 0.0
	var tm =  Time.get_ticks_usec()
	on_mesh.step(maxi(_budget(LAND_BUDGET_US, LAND_BUDGET_FREE_US), MESH_BUDGET_MIN_US))
	on_mesh.flush()
	cost_mesh = Time.get_ticks_usec() - tm
	_spent += cost_mesh
	var redraw =  _ticked or runs.dirty or redraw_always
	_ticked = false
	if _stepped:
		var ts =  Time.get_ticks_usec()
		_space.sync(false)
		cost_sync += Time.get_ticks_usec() - ts
		_stepped = false
	cost_process = Time.get_ticks_usec() - t0
	_launch(_job_frame.bind(dt, drop_dt, redraw, _since_physics))


func _job_frame(dt: float, drop_dt: float, redraw: bool, since: float) -> void :
	_job_on()
	var t0 =  Time.get_ticks_usec()
	if drop_dt >= 0.0:
		drops.step(drop_dt)
		drops.draw()
	drops.set_pending(_drop_acc)
	var tl =  Time.get_ticks_usec()
	_land_queued()
	cost_land = Time.get_ticks_usec() - tl
	cost_drops = Time.get_ticks_usec() - t0
	var tr =  Time.get_ticks_usec()
	if redraw:
		runs.draw(since, 1.0 / sim_hz)
	var td =  Time.get_ticks_usec()
	cost_draw = td - tr
	specks.flush()
	cost_specks = Time.get_ticks_usec() - td
	_evict(dt)
	var t1 =  Time.get_ticks_usec()
	cost_evict = t1 - td - cost_specks
	uploads = _upload()
	cost_upload = Time.get_ticks_usec() - t1
	cost_job.y = Time.get_ticks_usec() - t0
	_job_off()


func _run_sheds() -> void :
	for e: Array in _step_core.run_sheds(tick, time):
		_shed_job(e[0], e[1], int(e[2]))


func _shed_job(from: Vector3, ml: float, own_id: int) -> void :
	var hit: Dictionary = _space.ray(from, from + Vector3(0.0, -6.0, 0.0), own_id)
	if hit.is_empty():
		return
	var cid =  int(hit.collider_id)
	var k: int = _space.kind(cid)
	if k < 0 or (k & 1) != 0:
		later(_shed_now.bind(from, ml, own_id))
		return
	var surf =  surface_job(cid, int(hit.shape), hit.normal)
	if surf == null:
		if surf_wait:
			later(_shed_now.bind(from, ml, own_id))
		return
	if shed_native and surf.grid != null:
		_land_sid(surf)
	if (k & 2) == 0:
		audio.poured(self, hit.position, from.y - hit.position.y, ml)
	surf.refresh(tick)
	var at =  surf.to_face(hit.position)
	at = surf.out_of_hole(at.x, at.y)
	if at.x < 0.0:
		return
	if surf.sin_a < BloodProps.SIN_FLAT:
		pool(surf, at.x, at.y, ml, Vector2.ZERO)
	else:
		runs.spawn(surf, at.x, at.y, ml)


func _shed_now(from: Vector3, ml: float, own_id: int) -> void :
	var own: Object = instance_from_id(own_id) if own_id != 0 else null
	_shed_slow(from, ml, own)


func _process(dt: float) -> void :
	if _threaded:
		_join()
	var t0 =  Time.get_ticks_usec()
	_frame_gap = t0 - _frame_at if _frame_at > 0 else FRAME_BUSY_US
	_frame_at = t0
	_spent_last = _spent
	_spent = 0
	_configure()
	if _jobs_ok():
		_process_threaded(dt, t0)
		return
	time += dt
	if _step_core != null:
		_step_core.set_clock(tick, time)
	if _land_core != null:
		_land_core.set_clock(tick, time)
		_land_core.set_state(blood_type, foot, size_k, keep_mm, unit_r, BloodProps.cell, cell_ml, not Waters.bodies.is_empty(), 
			float(quality.spray))
	_since_physics += dt
	RenderingServer.global_shader_parameter_set(&"blood_time", time)
	var td =  Time.get_ticks_usec()
	if not spray.later.is_empty():
		spray.run_later()
	_drop_acc += dt
	if _drop_acc >= (maxf(drop_step, LOW_DROP_STEP) if lowres else drop_step) - 1e-05:
		drops.step(_drop_acc)
		drops.draw()
		_drop_acc = 0.0
	drops.set_pending(_drop_acc)
	var tl =  Time.get_ticks_usec()
	_land_queued()
	var tm =  Time.get_ticks_usec()
	on_mesh.step(maxi(_budget(LAND_BUDGET_US, LAND_BUDGET_FREE_US) - (tm - tl), MESH_BUDGET_MIN_US))
	cost_mesh = Time.get_ticks_usec() - tm
	_spent += cost_mesh
	cost_land = Time.get_ticks_usec() - tl
	cost_drops = Time.get_ticks_usec() - td
	var tr =  Time.get_ticks_usec()
	if _ticked or runs.dirty or redraw_always:
		_ticked = false
		runs.draw(_since_physics, 1.0 / sim_hz)
	td = Time.get_ticks_usec()
	cost_draw = td - tr
	specks.flush()
	var tf =  Time.get_ticks_usec()
	on_mesh.flush()
	cost_mesh += Time.get_ticks_usec() - tf
	cost_specks = Time.get_ticks_usec() - td
	_evict(dt)
	var t1 =  Time.get_ticks_usec()
	cost_evict = t1 - td - cost_specks
	uploads = _upload()
	cost_upload = Time.get_ticks_usec() - t1
	cost_process = Time.get_ticks_usec() - t0


func add_bleeder(b: Node) -> void :
	(_bleeders[_bleed_turn % 2] as Array).append(b)
	_bleed_turn += 1


func _step_bleeders(g: int) -> void :
	var list: Array = _bleeders[g]
	var i =  0
	while i < list.size():
		var o = list[i]
		if not is_instance_valid(o):
			list.remove_at(i)
			continue
		var b =  o as DollBleeding
		if b.wounds.is_empty():
			b.driven = false
			list.remove_at(i)
			continue
		if b.is_inside_tree():
			b.step_wounds()
		i += 1


func _follow_taps(dt: float) -> void :
	for list: Array in _bleeders:
		for o in list:
			if is_instance_valid(o) and (o as DollBleeding).is_inside_tree():
				(o as DollBleeding).follow_taps(dt)







func add_tap(pos: Vector3, ml_per_s: float, seconds: float, vel =  Vector3(0.0, -0.3, 0.0)) -> Dictionary:
	if _held():
		_join()
	var tap =  {"pos": pos, "vel": vel, "rate": ml_per_s, "left": seconds, "acc": 0.0}
	if not GameSettings.blood_on:
		return tap
	_taps.append(tap)
	return tap






func stain_mode() -> bool:
	return flow_mode == FLOW_STAIN







func shed(from: Vector3, ml: float, own: Object) -> void :
	if ml <= 0.0001 or not GameSettings.blood_on:
		return
	if _held():
		_pending.append(shed.bind(from, ml, own))
		return
	if shed_native and not in_job and _jobs_ok():
		_step_core.queue_shed(from, ml, own if is_instance_valid(own) else null)
		return
	if _step_core != null and shed_native and flow_mode != FLOW_STAIN and Waters.bodies.is_empty()\
	and _step_core.shed(from, ml, own if is_instance_valid(own) else null, tick, time):
		return
	if in_job:
		_shed_job(from, ml, own.get_instance_id() if is_instance_valid(own) else 0)
		return
	_shed_slow(from, ml, own)


func _shed_slow(from: Vector3, ml: float, own: Object) -> void :
	if not Waters.bodies.is_empty() and (WaterBlood.take(from, ml) or WaterBlood.catch_fall(from, from + Vector3(0.0, -6.0, 0.0), ml)):
		return
	var hit =  ray(from, from + Vector3(0.0, -6.0, 0.0), own)
	if hit.is_empty():
		return
	var surf =  surface_for(hit.collider, int(hit.shape), hit.normal)
	if surf == null:
		return
	if _step_core != null and shed_native and surf.grid != null:
		_land_sid(surf)
	if hit.collider is not DollPart:
		audio.poured(self, hit.position, from.y - hit.position.y, ml)
	surf.refresh(tick)
	var at =  surf.to_face(hit.position)
	at = surf.out_of_hole(at.x, at.y)
	if at.x < 0.0:
		return
	if flow_mode == FLOW_STAIN:
		stains.feed(surf, at, ml)
	elif surf.sin_a < BloodProps.SIN_FLAT:
		pool(surf, at.x, at.y, ml, Vector2.ZERO)
	else:
		runs.spawn(surf, at.x, at.y, ml)


func scrape_splash(at: Vector3, into: Vector3, slide: Vector3, size: float, aspect: float, mm: float, 
		own: Object) -> void :
	if _held():
		_pending.append(scrape_splash.bind(at, into, slide, size, aspect, mm, own))
		return
	var f =  _scrape_face(at, into, slide, own)
	if f.is_empty():
		return
	var surf: BloodSurface = f[0]
	var p: Vector2 = f[1]
	var ang: float = f[2]
	var dir =  Vector2.from_angle(ang)
	var side =  dir.orthogonal()
	var r =  size * 0.5 * foot
	var ra =  r * sqrt(aspect)
	var rb =  r / sqrt(aspect)
	specks.add(surf, p.x, p.y, ang + BloodRng.r(-0.1, 0.1), ra * 0.48, rb * 0.48, mm, 
		clampf((aspect - 1.0) * 0.4, 0.0, 0.6), 0.7, false)
	for i in BloodRng.ri(5, 9):
		var o =  Vector2.from_angle(BloodRng.f() * TAU) * BloodRng.r(0.2, 0.55)
		var lp =  dir * (o.x * ra) + side * (o.y * rb)
		var lr =  r * BloodRng.r(0.12, 0.26)
		var ls =  BloodRng.r(1.0, aspect)
		specks.add(surf, p.x + lp.x, p.y + lp.y, (lp.angle() if lp.length_squared() > 1e-10 else ang), 
			lr * ls, lr / sqrt(ls), mm * BloodRng.r(0.6, 1.0), 0.3, 0.4, false)
	for i in BloodRng.ri(12, 22):
		var a =  BloodRng.n(0.0, 1.1) if BloodRng.f() < 0.6 else BloodRng.f() * TAU
		var o =  Vector2.from_angle(a) * BloodRng.r(0.55, 1.05)
		var dp =  dir * (o.x * ra) + side * (o.y * rb)
		var dr =  r * BloodRng.r(0.012, 0.05)
		var ds =  BloodRng.r(1.2, 2.6)
		specks.add(surf, p.x + dp.x, p.y + dp.y, dp.angle(), dr * ds, dr / sqrt(ds), 
			mm * BloodRng.r(0.5, 0.9), 0.5, 0.2, false)


func scrape_patch(at: Vector3, into: Vector3, slide: Vector3, size: float, aspect: float, drops: int, 
		mm: float, own: Object) -> void :
	if _held():
		_pending.append(scrape_patch.bind(at, into, slide, size, aspect, drops, mm, own))
		return
	var f =  _scrape_face(at, into, slide, own)
	if f.is_empty():
		return
	var surf: BloodSurface = f[0]
	var p: Vector2 = f[1]
	var ang: float = f[2]
	var dir =  Vector2.from_angle(ang)
	var side =  dir.orthogonal()
	var r =  size * 0.5 * foot
	var ra =  r * sqrt(aspect)
	var rb =  r / sqrt(aspect)
	for i in drops:
		var o =  Vector2.ZERO if i == 0 else Vector2.from_angle(BloodRng.f() * TAU) * sqrt(BloodRng.f())
		var dp =  dir * (o.x * ra) + side * (o.y * rb)
		var dr =  r * (BloodRng.r(0.22, 0.32) if i == 0 else BloodRng.r(0.07, 0.16))
		var ds =  BloodRng.r(1.0, sqrt(aspect) * 1.3)
		specks.add(surf, p.x + dp.x, p.y + dp.y, ang + BloodRng.r(-0.35, 0.35), dr * ds, dr / sqrt(ds), 
			mm * BloodRng.r(0.7, 1.0), BloodRng.r(0.1, 0.4), BloodRng.r(0.0, 0.3), false)


func wall_splash(at: Vector3, dir: Vector3, size: float, own: Object) -> void :
	if _held():
		_pending.append(wall_splash.bind(at, dir, size, own))
		return
	if not GameSettings.blood_on:
		return
	var d =  dir.normalized()
	var hit =  ray(at + d * SPLASH_SKIP, at + d * SPLASH_REACH, own)
	if hit.is_empty() or hit.collider is DollPart:
		return
	var pos: Vector3 = hit.position
	if not Waters.bodies.is_empty() and Waters.in_water(pos):
		return
	var keep: Array[Vector4] = []
	for sp in _splashes:
		if time - sp.w < SPLASH_HOLD:
			keep.append(sp)
	_splashes = keep
	for sp in _splashes:
		if Vector3(sp.x, sp.y, sp.z).distance_to(pos) < SPLASH_GAP:
			return
	var surf =  surface_for(hit.collider, int(hit.shape), hit.normal)
	if surf == null:
		return
	_splashes.append(Vector4(pos.x, pos.y, pos.z, time))
	surf.refresh(tick)
	var dist =  at.distance_to(pos)
	var tang =  surf.dir_to_face(d)
	var ang =  tang.angle() if tang.length_squared() > 1e-08 else BloodRng.f() * TAU
	var e =  minf(1.0 / maxf(absf(d.dot(hit.normal)), 0.05), SPLASH_E_MAX)
	var r =  minf(SPLASH_D0 + SPLASH_DK * dist, SPLASH_D_MAX) * 0.5 * sqrt(size)
	var ra =  r * e / SPLASH_EXT.x
	var rb =  r / SPLASH_EXT.y
	var p =  surf.to_face(pos)
	get_tree().create_timer(dist / SPLASH_V, false, true).timeout.connect(
		_splash_now.bind(weakref(surf), p, ang, ra, rb))


func _splash_now(w: WeakRef, p: Vector2, ang: float, ra: float, rb: float) -> void :
	var surf: BloodSurface = w.get_ref()
	if surf == null or not is_instance_valid(surf.render_parent):
		return
	specks.add(surf, p.x, p.y, ang, ra, rb, SPLASH_MM, 0.0, 0.0, false, false, true)


func _scrape_face(at: Vector3, into: Vector3, slide: Vector3, own: Object) -> Array:
	if not GameSettings.blood_on:
		return []
	var hit =  ray(at - into * SCRAPE_REACH, at + into * SCRAPE_REACH, own)
	if hit.is_empty():
		return []
	var surf =  surface_for(hit.collider, int(hit.shape), hit.normal)
	if surf == null:
		return []
	surf.refresh(tick)
	var tang =  surf.dir_to_face(slide)
	return [surf, surf.to_face(hit.position), tang.angle() if tang.length_squared() > 1e-08 else BloodRng.f() * TAU]



func fling(pos: Vector3, vel: Vector3, ml: float, from: Object = null, look: int = BloodDrops.BIG) -> void :
	if _held():
		_pending.append(fling.bind(pos, vel, ml, from, look))
		return
	if not GameSettings.blood_on:
		return
	while ml > 0.0001:
		var part =  minf(ml, 0.25)
		drops.emit(pos, vel + BloodRng.unit() * 0.02, part, from, 1, look)
		ml -= part


func fling_id(pos: Vector3, vel: Vector3, ml: float, from_id: int, look: int = BloodDrops.BIG) -> void :
	if not GameSettings.blood_on:
		return
	while ml > 0.0001:
		var part =  minf(ml, 0.25)
		drops.emit_id(pos, vel + BloodRng.unit() * 0.02, part, from_id, 1, look)
		ml -= part





func bullet_hit(pos: Vector3, normal: Vector3, dir: Vector3, power: float, body: Object, pellet =  false) -> void :
	if _held():
		_pending.append(bullet_hit.bind(pos, normal, dir, power, body, pellet))
		return
	if not GameSettings.blood_on:
		if mist_only and not GameSettings.low_gore:
			spray.mist_hit(pos, normal, dir, power, body, pellet)
		return
	spray.bullet_hit(pos, normal, dir, power, body, pellet)


func blade_hit(pos: Vector3, normal: Vector3, dir: Vector3, power: float, body: Object, depth: float, 
		slash: bool) -> void :
	if _held():
		_pending.append(blade_hit.bind(pos, normal, dir, power, body, depth, slash))
		return
	if not GameSettings.blood_on:
		return
	spray.blade_hit(pos, normal, dir, power, body, depth, slash)


func blunt_hit(pos: Vector3, normal: Vector3, dir: Vector3, lac: float, body: Object) -> void :
	if _held():
		_pending.append(blunt_hit.bind(pos, normal, dir, lac, body))
		return
	if not GameSettings.blood_on:
		return
	spray.blunt_hit(pos, normal, dir, lac, body)


func castoff(pos: Vector3, vel: Vector3, ml: float, from: Object = null) -> void :
	if _held():
		_pending.append(castoff.bind(pos, vel, ml, from))
		return
	if not GameSettings.blood_on:
		return
	drops.emit(pos, vel, ml, from)


func on_explosion(ex: Explosion) -> void :
	if _held():
		_pending.append(on_explosion.bind(ex))
		return
	if Net.is_client():
		return
	spray.blast(ex)


func _tick_taps(dt: float) -> void :
	if _step_core != null and check_native and drops._core != null and Waters.bodies.is_empty():
		_step_core.taps_step(dt)
		return
	var i =  0
	while i < _taps.size():
		var tap: Dictionary = _taps[i]
		tap.left -= dt
		if tap.left <= 0.0:
			_taps.remove_at(i)
			continue
		var per =  clampf(float(tap.rate) / 40.0, 0.03, 0.3)
		tap.acc += float(tap.rate) * dt
		while tap.acc >= per:
			tap.acc -= per
			var jitter =  Vector3(BloodRng.r(-0.004, 0.004), BloodRng.r(-0.004, 0.004), BloodRng.r(-0.004, 0.004))
			drops.emit(tap.pos + jitter, (tap.vel as Vector3) + jitter * 20.0, per)
		i += 1














func land(hit: Dictionary, vel: Vector3, ml: float, n: int = 1, flown: float = 0.0, depth =  0) -> void :
	if _held():
		_pending.append(land.bind(hit, vel, ml, n, flown, depth))
		return
	if _land_core != null and _land_core.land(hit, vel, ml, n, flown):
		return
	_land_slow(hit, vel, ml, n, flown, depth)


func _land_slow(hit: Dictionary, vel: Vector3, ml: float, n: int, flown: float, depth: int) -> void :
	if in_job:
		later(_land_later.bind(hit, vel, ml, n, flown, depth))
		return
	if not is_instance_valid(hit.get("collider")):
		return
	if not Waters.bodies.is_empty():
		var hp: Vector3 = hit.position
		var w =  Waters.body_at(hp, 0.0)
		if w != null:
			var top =  Vector3(hp.x, w.surface_y() - 0.05, hp.z)
			w.blood_add(top if vel.y < 0.0 else hp, ml * float(n), false, vel)
			w.drip(top, clampf(0.04 + ml * float(n) * 0.05, 0.0, 0.3))
			return
	if _bloodless(hit.collider):
		var from: Vector3 = hit.position
		var dir =  vel.normalized() if vel.length_squared() > 1e-08 else Vector3.DOWN
		var next =  ray(from, from + dir * BloodMeshStains.PASS)
		if not next.is_empty() and depth < BloodMeshStains.DEPTH_MAX:
			land(next, vel, ml, n, flown + from.distance_to(next.position), depth + 1)
		return
	if BloodMeshStains.wants(hit.collider):
		on_mesh.land(hit, vel, ml, n, flown, depth)
		return
	var surf =  surface_for(hit.collider, int(hit.shape), hit.normal)
	if surf == null:
		on_mesh.land(hit, vel, ml, n, flown, depth)
		return
	surf.refresh(tick)
	var at =  surf.to_face(hit.position)
	var nrm =  surf.world.basis.z
	var speed =  vel.length()
	audio.landed(self, hit.position, hit.collider, speed, ml, n)
	var sin_i =  clampf( - vel.dot(nrm) / maxf(speed, 0.001), 0.1, 1.0)
	var tang =  surf.dir_to_face(vel)
	var ang =  tang.angle() if tang.length_squared() > 1e-08 else BloodRng.f() * TAU


	if _land_core != null and surf.grid != null:
		_land_core.enqueue(_land_sid(surf), at, speed, sin_i, ang, ml, n, flown)
		return
	_landed.append([surf, at, speed, sin_i, ang, ml, n, flown])


func _land_later(hit: Dictionary, vel: Vector3, ml: float, n: int, flown: float, depth: int) -> void :
	var co =  instance_from_id(int(hit.get("collider_id", 0)))
	if co == null:
		return
	var h =  hit.duplicate()
	h.collider = co
	_land_slow(h, vel, ml, n, flown, depth)


func solid_job(p: Vector3, own_id: int) -> bool:
	for r: Dictionary in _space.point(p, own_id, 4):
		var k: int = _space.kind(int(r.collider_id))
		if k >= 0 and (k & 2) != 0:
			continue
		return true
	return false


func _land_sid(surf: BloodSurface) -> int:
	var sid: int = _land_sids.get(surf, -1)
	if sid < 0 and in_job:
		sid = _land_core.add_surface_id(surf, surf._body_id, surf.owner_id, surf.box, surf.size, surf.grid, surf.splash, surf.tiles, surf.face)
		_land_sids[surf] = sid
	elif sid < 0:
		sid = _land_core.add_surface(surf, surf.body, surf.owner_id, surf.box, surf.size, surf.grid, surf.splash, surf.tiles, surf.face)
		_land_sids[surf] = sid
	return sid


func _land_kind(co: Object) -> int:
	var k =  0
	if not (co is CollisionObject3D) or co is CharacterBody3D or co is DroppedWeapon or BloodMeshStains.wants(co):
		k |= 1
	if co is DollPart:
		k |= 2
	return k


func _land_hole(surf: BloodSurface, s: float, t: float, ang: float) -> Vector2:
	return surf.out_of_hole(s, t, Vector2.from_angle(ang))


func _feed_pid(pid: int, ml: float) -> bool:
	var p =  puddle_of(pid)
	if p == null:
		return false
	feed_puddle(p, ml)
	return true


func landed_count() -> int:
	if _held():
		_join()
	return _landed.size() + (_land_core.queued() if _land_core != null else 0)


func _budget(base: int, free: int) -> int:
	return clampi(FRAME_TARGET_US - (_frame_gap - _spent_last), base, free)


func _land_queued() -> void :
	if _land_core != null:
		_spent += _land_core.process(_budget(LAND_BUDGET_US, LAND_BUDGET_FREE_US), repeatable, LAND_BUDGET_N)
		if _landed.is_empty():
			return
	var t0 =  Time.get_ticks_usec()
	var n =  0
	var budget_us =  _budget(LAND_BUDGET_US, LAND_BUDGET_FREE_US)
	while not _landed.is_empty() and (n < LAND_BUDGET_N if repeatable else Time.get_ticks_usec() - t0 < budget_us):
		n += 1
		var q: Array = _landed.pop_front()
		var surf: BloodSurface = q[0]
		if not surf.valid():
			continue
		surf.refresh(tick)

		var at =  surf.out_of_hole((q[1] as Vector2).x, (q[1] as Vector2).y, Vector2.from_angle(q[4]))
		if at.x < 0.0:
			continue
		if int(q[6]) > 1:
			_land_packet(surf, at, q[2], q[3], q[4], q[5], q[6], q[7])
		else:
			_land_drop(surf, at, q[2], q[3], q[4], q[5])
	_spent += Time.get_ticks_usec() - t0





func _land_drop(surf: BloodSurface, at: Vector2, speed: float, sin_i: float, ang: float, ml: float) -> void :
	var units =  blood_type != TYPE_DECALS
	var decals =  blood_type != TYPE_UNITS
	if units:
		var p =  puddle_at(surf, floori(at.x / BloodProps.cell), floori(at.y / BloodProps.cell))
		if p != null:
			feed_puddle(p, ml)
			if decals:
				_crown(surf, at, ml, speed)
			return

	var rb =  BloodProps.drop_radius(ml) * BloodProps.spread_ratio(ml, speed) * foot
	var keep =  ml * sin_i / SIN_BODY if sin_i < SIN_BODY else ml
	var cast =  ml - keep
	if cast <= 0.0001:
		keep = ml
		cast = 0.0
	else:
		rb *= sqrt(keep / ml)
	var ra =  rb / maxf(sin_i, SIN_BODY)
	var spines =  _spines(surf, ml, speed)
	var tail =  _tail(sin_i)

	var ahead =  Vector2.from_angle(ang) * (ra - rb) * 0.6
	var cx =  at.x + ahead.x
	var cy =  at.y + ahead.y
	if cast > 0.0:
		var ca =  cos(ang)
		var sa =  sin(ang)
		var tip =  ra * CAST_AT
		var pos =  surf.world * Vector3(cx + ca * tip, cy + sa * tip, CAST_LIFT)
		var tdir =  surf.world.basis.x * ca + surf.world.basis.y * sa
		var cos_i =  sqrt(maxf(1.0 - sin_i * sin_i, 0.0))
		var vel =  tdir * (speed * cos_i * CAST_V) + surf.world.basis.z * (speed * sin_i * CAST_UP)
		fling(pos, vel, cast)
	if not units:


		specks.add(surf, cx, cy, ang, ra, rb, _speck_mm(keep, ra, rb), tail, spines, false)
	elif not decals:

		if ra > rb * BloodSpecks.FILM_E_MAX:
			var area =  ra * rb
			ra = sqrt(area * BloodSpecks.FILM_E_MAX)
			rb = sqrt(area / BloodSpecks.FILM_E_MAX)
		_stamp_drop(surf, cx, cy, ra, rb, ang, keep, 0.0, sin_i)
		return
	elif rb < SPECK_RB and not _liquid(surf, cx, cy):
		specks.add(surf, cx, cy, ang, ra, rb, _speck_mm(keep, ra, rb), tail, spines, false)
	else:
		_stamp_drop(surf, cx, cy, ra, rb, ang, keep, 0.0, sin_i)
		if spines > 0.0 or tail > 0.0:
			specks.add(surf, cx, cy, ang, ra, rb, minf(_speck_mm(keep, ra, rb), 0.08), tail, spines, true)
	if spines > 0.0:
		_satellites(surf, Vector2(cx, cy), ang, ra, rb, keep, spines, tail)


func _stamp_drop(surf: BloodSurface, cx: float, cy: float, ra: float, rb: float, ang: float, ml: float, 
		tail: float, sin_i: float) -> void :
	if unit_r > 0.0:
		surf.stamp_blob(cx, cy, unit_r, unit_r, ang, ml, 0.45, time)
		return
	if tail <= 0.0 or rb < BloodProps.cell:
		surf.stamp_blob(cx, cy, ra, rb, ang, ml, 0.45, time)
		return
	var reach =  ra * TAIL_LEN * tail * maxf(1.0, sqrt(SIN_BODY / sin_i))
	surf.stamp_shape(cx, cy, ra, rb, ang, ml, 0.15, time, tail, reach, TAIL_W, FRONT_K)






func _land_packet(surf: BloodSurface, at: Vector2, speed: float, sin_i: float, ang: float, ml: float, 
		n: int, flown: float) -> void :
	var units =  blood_type != TYPE_DECALS
	var decals =  blood_type != TYPE_UNITS
	var r =  clampf(flown * SPREAD, 0.004, 0.25)
	var along =  r * (1.0 + 0.8 * (1.0 - sin_i))
	var dir =  Vector2.from_angle(ang)
	var side =  Vector2( - dir.y, dir.x)

	var rb0 =  BloodProps.drop_radius(ml) * BloodProps.spread_ratio(ml, speed) * foot
	var spines =  _spines(surf, ml, speed)

	var wet =  units and not surf.tiles.is_empty()
	for i in n:
		var pt =  at + dir * (BloodRng.n(0.0, 0.55) * along) + side * (BloodRng.n(0.0, 0.55) * r)
		if pt.x < 0.0 or pt.y < 0.0 or pt.x >= surf.size.x or pt.y >= surf.size.y:
			continue
		if surf.hole_at(pt.x, pt.y):
			continue
		if wet or not decals:
			var ci =  floori(pt.x / BloodProps.cell)
			var cj =  floori(pt.y / BloodProps.cell)
			var p =  puddle_at(surf, ci, cj)
			if p != null:
				feed_puddle(p, ml)
				continue
			if not decals or _liquid(surf, pt.x, pt.y):
				surf.add_h(ci, cj, ml / cell_ml, time)
				continue
		var si =  clampf(sin_i + BloodRng.r(-0.08, 0.08), 0.1, 1.0)
		var rb =  rb0 * BloodRng.r(0.85, 1.1)
		var ra =  rb / si
		var ahead =  dir * ((ra - rb) * 0.6)
		specks.add(surf, pt.x + ahead.x, pt.y + ahead.y, ang + BloodRng.r(-0.08, 0.08), ra, rb, 
			_speck_mm(ml, ra, rb), _tail(si), spines, false)




static func _spines(surf: BloodSurface, ml: float, speed: float) -> float:
	var k =  BloodProps.splash_k(ml, speed) / surf.splash
	return clampf(log(k) / log(4.0), 0.0, 1.0) if k > 1.0 else 0.0




static func _tail(sin_i: float) -> float:
	return clampf((0.85 - sin_i) / 0.6, 0.0, 1.0)




func _satellites(surf: BloodSurface, c: Vector2, ang: float, ra: float, rb: float, ml: float, 
		spines: float, tail: float) -> void :
	var count =  _round_rand(spines * spines * 4.0 * sqrt(maxf(ml / BloodProps.DRIP_ML, 0.05))
		* sqrt(float(quality.spray)))
	var dir =  Vector2.from_angle(ang)
	for i in count:
		var d =  dir.rotated(BloodRng.r( - PI, PI) * (1.0 - 0.7 * tail))
		var reach =  BloodRng.r(1.3, 4.0) * lerpf(rb, ra, absf(d.dot(dir)))
		var pt =  c + d * reach
		var sml =  ml * BloodRng.r(0.002, 0.012)
		var srb =  BloodProps.drop_radius(sml) * BloodRng.r(1.6, 2.4) * foot

		var sra =  srb * BloodRng.r(1.3, 2.4)
		specks.add(surf, pt.x, pt.y, d.angle(), sra, srb, _speck_mm(sml, sra, srb), 0.4, 0.0, false)




func _crown(surf: BloodSurface, at: Vector2, ml: float, speed: float) -> void :
	var we =  BloodProps.weber(ml, speed)
	if we < BloodProps.CROWN_WE:
		return
	var s =  clampf((we - BloodProps.CROWN_WE) / (3.0 * BloodProps.CROWN_WE), 0.0, 1.0)
	for i in _round_rand(s * 4.0 * sqrt(float(quality.spray))):
		var d =  Vector2.from_angle(BloodRng.f() * TAU)
		var pt =  at + d * BloodRng.r(0.01, 0.045) * (0.5 + s) * foot
		var ci =  floori(pt.x / BloodProps.cell)
		var cj =  floori(pt.y / BloodProps.cell)
		if not surf.on_face(ci, cj) or puddle_at(surf, ci, cj) != null or _liquid(surf, pt.x, pt.y):
			continue
		var sml =  ml * BloodRng.r(0.002, 0.015)
		var srb =  BloodProps.drop_radius(sml) * BloodRng.r(1.5, 2.2) * foot
		var sra =  srb * BloodRng.r(1.1, 2.0)
		specks.add(surf, pt.x, pt.y, d.angle(), sra, srb, _speck_mm(sml, sra, srb), 0.25, 0.0, false)



func _liquid(surf: BloodSurface, s: float, t: float) -> bool:
	var ci =  floori(s / BloodProps.cell)
	var cj =  floori(t / BloodProps.cell)
	var h =  surf.get_h(ci, cj)
	if h < keep_mm:
		return false
	return time - surf.wet_at(ci, cj) < BloodProps.dry_time(h) * 0.5




func _speck_mm(ml: float, ra: float, rb: float) -> float:
	return clampf(ml * size_k * 1e-06 / (PI * ra * rb) * 1000.0, 0.005, 0.5)


static func _round_rand(x: float) -> int:
	var n =  floori(x)
	return n + (1 if BloodRng.f() < x - n else 0)






func surface_job(cid: int, shape_idx: int, world_normal: Vector3) -> BloodSurface:
	surf_wait = false
	var hf: Array = _space.hit_face(cid, shape_idx, world_normal)
	if hf.is_empty() or int(hf[2]) == 0:
		return null
	return face_job(cid, int(hf[0]), int(hf[1]))


func face_job(cid: int, owner_id: int, face: int) -> BloodSurface:
	var s: BloodSurface = surfaces.get("%d:%d:%d" % [cid, owner_id, face])
	if s != null and s.valid():
		return s
	surf_wait = true
	later(_ensure_face.bind(cid, owner_id, face))
	return null


func _ensure_face(cid: int, owner_id: int, face: int) -> void :
	var co =  instance_from_id(cid) as CollisionObject3D
	if co == null or not co.is_inside_tree():
		return
	var box =  co.shape_owner_get_shape(owner_id, 0) as BoxShape3D
	if box != null:
		surface_of_face(co, owner_id, box, face)


func surface_for(collider: Object, shape_idx: int, world_normal: Vector3) -> BloodSurface:
	if _held():
		_join()
	if not (collider is CollisionObject3D) or collider is CharacterBody3D:
		return null
	var co =  collider as CollisionObject3D
	var owner_id =  co.shape_find_owner(shape_idx)
	var box =  co.shape_owner_get_shape(owner_id, 0) as BoxShape3D
	if box == null:
		return _husk_surface(co, owner_id, world_normal)
	var xf =  co.global_transform * co.shape_owner_get_transform(owner_id)
	var face =  BloodSurface.face_index_of(xf.basis.inverse() * world_normal)
	return surface_of_face(co, owner_id, box, face)


func _husk_surface(co: CollisionObject3D, owner_id: int, world_normal: Vector3) -> BloodSurface:
	var node =  co.shape_owner_get_owner(owner_id) as Node
	if node == null or not node.has_meta("husk"):
		return null
	var husk =  node.get_meta("husk") as CollisionShape3D
	if not is_instance_valid(husk) or husk.get_parent() != co:
		return null
	var xf =  co.global_transform * husk.transform
	var n =  (xf.basis.inverse() * world_normal).normalized()
	var face =  BloodSurface.face_index_of(n)
	if absf(n[face / 2]) < HUSK_FLAT or (node.get_meta("rim") as PackedByteArray)[face] == 0:
		return null
	for id in co.get_shape_owners():
		if co.shape_owner_get_owner(id) == husk:
			return surface_of_face(co, id, husk.shape as BoxShape3D, face)
	return null


func surface_of_face(co: CollisionObject3D, owner_id: int, box: BoxShape3D, face: int) -> BloodSurface:
	if _held():
		_join()
	var key =  "%d:%d:%d" % [co.get_instance_id(), owner_id, face]
	var s: BloodSurface = surfaces.get(key)
	if s == null or not s.valid():
		if s != null:
			s.clear()
		box = co.shape_owner_get_shape(owner_id, 0) as BoxShape3D
		if box == null:
			return null
		s = BloodSurface.new(self, co, owner_id, box, face)
		surfaces[key] = s
	return s







func skin_changed(mesh: Node3D, skin: Array, fresh: Array) -> void :
	if _held():
		_pending.append(skin_changed.bind(mesh, skin, fresh))
		return
	for each in surfaces.values():
		var surf =  each as BloodSurface
		if surf.render_parent != mesh or surf.grafted or not surf.valid():
			continue
		var f =  surf.face
		var mask: PackedByteArray = skin[f] if skin.size() == 6 else PackedByteArray()
		var new_cells: PackedInt32Array = fresh[f] if fresh.size() == 6 else PackedInt32Array()
		surf.set_holes(mask, new_cells)
		if new_cells.is_empty():
			continue
		runs.drop_in_holes(surf)
		specks.cull(surf)


func mark_dirty(tile: BloodTile) -> void :
	_dirty[tile] = true
	tile.touched = time


func mark_check(surf: BloodSurface) -> void :
	if not _check_set.has(surf):
		_check_set[surf] = true
		_check_queue.append(surf)



func clear_all() -> void :
	if _held():
		_join()
	get_tree().call_group(GoreChunks.GROUP, "clear")
	get_tree().call_group(&"machines", "wash")
	DollGuts.clear_loose()
	_clear_blood()


func _clear_blood() -> void :
	for key in surfaces:
		(surfaces[key] as BloodSurface).clear()
	surfaces.clear()
	puddles.clear()
	_puddles_on.clear()
	_pud_cells.clear()
	_pud_rect.clear()
	_pud_due.clear()
	_alias.clear()
	_awake.clear()
	_group_of.clear()
	_dirty.clear()
	_check_queue.clear()
	_check_set.clear()
	_taps.clear()
	_landed.clear()
	if _land_core != null:
		_land_core.reset()
		_land_sids.clear()
	_fading.clear()
	tile_count = 0
	runs.clear()
	stains.clear()
	drops.clear()
	specks.clear()
	on_mesh.clear()
	audio.clear()


func clear_owner(body: CollisionObject3D, owner_id: int) -> void :
	if _held():
		_join()
	var gone =  {}
	for f in 6:
		var surf: BloodSurface = surfaces.get("%d:%d:%d" % [body.get_instance_id(), owner_id, f])
		if surf != null:
			gone[surf] = true
	_drop_surfaces(gone, {})


func clear_bodies(bodies: Array) -> void :
	if _held():
		_join()
	var on =  {}
	for b in bodies:
		on[b] = true
	on_mesh.drop_bodies(on)
	var gone =  {}
	var parents =  {}
	for key in surfaces.keys():
		var surf: BloodSurface = surfaces[key]
		if not on.has(surf.body):
			continue
		gone[surf] = true
		if is_instance_valid(surf.render_parent):
			parents[surf.render_parent.get_instance_id()] = true
	_drop_surfaces(gone, parents)


func _drop_surfaces(gone: Dictionary, parents: Dictionary) -> void :
	for surf: BloodSurface in gone:
		for t in surf.tiles.values():
			_dirty.erase(t)
			_fading.erase(t)
			_group_of.erase(t)
		surf.clear()
		surfaces.erase(surf.key)
		_check_set.erase(surf)
		_check_queue.erase(surf)
	if gone.is_empty():
		return
	_forget_on(gone)
	var kept: Array = []
	for q in _landed:
		if not gone.has(q[0]):
			kept.append(q)
	_landed = kept
	if _land_core != null:
		var sids =  PackedInt32Array()
		for surf in gone:
			if _land_sids.has(surf):
				sids.append(int(_land_sids[surf]))
				_land_sids.erase(surf)
		_land_core.drop_surfaces(sids)
	runs.drop_surfaces(gone)
	stains.drop_surfaces(gone)
	specks.drop_parents(parents)


func stats() -> Dictionary:
	if _held():
		_join()
	var tiles =  0
	for key in surfaces:
		tiles += (surfaces[key] as BloodSurface).tiles.size()
	return {"surfaces": surfaces.size(), "tiles": tiles, "runs": runs.count(), 
		"stains": stains.count(), 
		"drops": drops.count, "specks": specks.count, "mesh_stains": on_mesh.count, "puddles": puddles.size(), 
		"physics_us": cost_physics, "checks/runs/puddles_us": cost_parts, "process_us": cost_process, 
		"upload_us": cost_upload, "uploads": uploads}




func _process_checks() -> void :
	var budget =  ceili(float(precision.checks) / sim_hz)
	if _step_core != null and check_native and ( not BloodPuddle.v3 or BloodPuddle.v3_core_ok()):
		if not _check_queue.is_empty():
			_spent += _step_core.checks(budget, CHECK_BUDGET_US, repeatable)
		return
	var t0 =  Time.get_ticks_usec()
	var budget_us =  CHECK_BUDGET_US
	var spins =  _check_queue.size()
	while budget > 0 and not _check_queue.is_empty() and (repeatable or Time.get_ticks_usec() - t0 < budget_us):
		var surf: BloodSurface = _check_queue[0]
		var k =  runs.lod_of(surf)
		if k > 1 and tick % k != 0:
			if spins <= 0:
				break
			spins -= 1
			_check_queue.pop_front()
			_check_queue.push_back(surf)
			continue
		if surf.valid():
			surf.refresh(tick)
			while budget > 0 and not surf.checks.is_empty() and (repeatable or Time.get_ticks_usec() - t0 < budget_us):
				_check(surf, surf.pop_check())
				budget -= 1
		if not surf.valid() or surf.checks.is_empty():
			_check_queue.pop_front()
			_check_set.erase(surf)
	_spent += Time.get_ticks_usec() - t0




func _check(surf: BloodSurface, c: Vector2i) -> void :
	if surf.pid_at(c.x, c.y) != 0:
		return
	if BloodPuddle.v3 and flow_mode != FLOW_STAIN and surf.sin_a < BloodProps.SIN_FLAT:
		var near =  _v3_puddle(surf, (Vector2(c) + Vector2(0.5, 0.5)) * BloodProps.cell)
		if near != null:
			feed_puddle(near, surf.take(c.x, c.y, CHECK_R, keep_mm))
			return
	if flow_mode == FLOW_STAIN:
		_check_stain(surf, c)
		return



	var here =  (Vector2(c) + Vector2(0.5, 0.5)) * BloodProps.cell
	if surf.sin_a >= BloodProps.SIN_FLAT and surf.gn <= BloodRuns.HANG_GN and runs.feed(surf, here.x, here.y, 0.0, 0.012):
		runs.feed(surf, here.x, here.y, surf.take(c.x, c.y, CHECK_R, keep_mm), 0.012)
		return
	var acc =  surf.accumulation(c.x, c.y, CHECK_R, keep_mm)
	var ml: float = acc.ml
	if ml < 0.002:
		return
	var at: Vector2 = acc.centroid
	if surf.gn > BloodRuns.HANG_GN:

		var taken =  surf.take(c.x, c.y, CHECK_R, keep_mm)
		runs.spawn(surf, at.x, at.y, taken, Vector2.ZERO, BloodRuns.HANGING)
		return
	if surf.sin_a < BloodProps.SIN_FLAT:
		var mm =  BloodProps.PUDDLE_MM * float(surf.props.puddle)
		if float(acc.peak) > mm * 0.9 and ( not BloodPuddle.v3_on(surf) or ml >= BloodPuddle.v3_min_ml(surf, self)):
			_start_puddle(surf, acc.peak_cell)
		return


	var w =  maxf(BloodProps.bead(ml).z, float(acc.width) / foot)
	var dcos =  surf.resistance(at.x, at.y)
	if BloodProps.drive(ml, surf.sin_a) > BloodProps.pinning(w, dcos):
		var taken =  surf.take(c.x, c.y, CHECK_R, keep_mm)
		var out =  _outlet(surf, at, (CHECK_R + 1) * BloodProps.cell)
		if out.is_empty():
			var low: Vector2 = acc.low
			runs.spawn(surf, low.x, low.y, taken)
		else:
			runs.spawn(surf, (out[0] as Vector2).x, (out[0] as Vector2).y, taken, out[1])


func _check_start(surf: BloodSurface, ml: float, cell: Vector2i) -> void :
	if not BloodPuddle.v3_on(surf) or ml >= BloodPuddle.v3_min_ml(surf, self):
		_start_puddle(surf, cell)








func _check_stain(surf: BloodSurface, c: Vector2i) -> void :





	var keep =  keep_mm
	if surf.sin_a < BloodProps.SIN_FLAT:
		keep = maxf(keep, BloodProps.PUDDLE_MM * float(surf.props.puddle))
	var acc =  surf.accumulation(c.x, c.y, CHECK_R, keep)
	if float(acc.ml) < 0.003:
		return
	var at: Vector2 = acc.centroid
	var took =  surf.take(c.x, c.y, CHECK_R, keep)
	if took <= 0.0:
		return
	if surf.gn > BloodRuns.HANG_GN:
		stains.drip(surf, at, took)
	else:
		stains.feed(surf, at, took)







func _outlet(surf: BloodSurface, at: Vector2, radius: float) -> Array:
	var down =  surf.downhill()
	if down == Vector2.ZERO:
		return []
	var best_wet =  0.25
	var best: Array = []
	for i in 9:
		var d =  down.rotated(deg_to_rad(-70.0 + i * 17.5))
		var p =  at + d * radius
		var wet =  surf.wet_k(p.x, p.y) - 0.15 * (1.0 - d.dot(down))
		if wet > best_wet:
			best_wet = wet
			best = [at + d * (radius * 0.6), d]
	return best




func puddle_at(surf: BloodSurface, ci: int, cj: int) -> BloodPuddle:
	var id =  surf.pid_at(ci, cj)
	if id == 0:
		return null
	return puddle_of(id)



func puddle_of(id: int) -> BloodPuddle:
	while _alias.has(id):
		id = _alias[id]
	return puddles.get(id)


func _v3_puddle(surf: BloodSurface, p: Vector2) -> BloodPuddle:
	if surf.has_gates() and surf.gated(floori(p.x / BloodProps.cell), floori(p.y / BloodProps.cell)):
		return null
	if surf.grid != null and BloodPuddle.v3_core_ok():
		var nid: int = surf.grid.pud_find(p, time, PUD_AHEAD, (CHECK_R + 1) * BloodProps.cell)
		return puddles.get(nid) if nid != 0 else null
	if time >= float(_pud_due.get(surf, INF)):
		_pud_due.erase(surf)
		for pd in _puddles_on.get(surf, []):
			_pud_place(pd)
	var cells: Dictionary = _pud_cells.get(surf, {})
	for pd in cells.get(Vector2i(floori(p.x / PUD_CELL), floori(p.y / PUD_CELL)), []):
		var b =  pd as BloodPuddle
		if b.alive and b.v3_covers(p, (CHECK_R + 1) * BloodProps.cell):
			return b
	return null


func _pud_place(b: BloodPuddle) -> void :
	if b.v3c != null:
		b.v3c.place(time, PUD_AHEAD, (CHECK_R + 1) * BloodProps.cell)
		return
	var dt =  maxf(time - b._tk, 0.0)
	var slack =  (CHECK_R + 1) * BloodProps.cell
	var lo =  Vector2(INF, INF)
	var hi =  Vector2( - INF, - INF)
	if b.shape != null and b.v3c == null:
		for c in b.cores:
			var e =  c.outer(maxf(c.r + c.v * dt, 0.0) + maxf(c.v, 0.0) * PUD_AHEAD) + slack
			lo = lo.min(c.centre - Vector2(e, e))
			hi = hi.max(c.centre + Vector2(e, e))
	if b.v3c != null:
		var bb: Vector4 = b.v3c.bounds(time, PUD_AHEAD, slack)
		lo = Vector2(bb.x, bb.y)
		hi = Vector2(bb.z, bb.w)
	var rect =  Rect2i()
	if lo.x <= hi.x:
		var a =  Vector2i(floori(lo.x / PUD_CELL), floori(lo.y / PUD_CELL))
		rect = Rect2i(a, Vector2i(floori(hi.x / PUD_CELL), floori(hi.y / PUD_CELL)) - a + Vector2i.ONE)
	var was: Rect2i = _pud_rect.get(b, Rect2i())
	if was == rect and rect.has_area():
		_pud_due[b.surface] = minf(float(_pud_due.get(b.surface, INF)), time + PUD_AHEAD)
		return
	_pud_drop(b)
	if not rect.has_area():
		return
	_pud_rect[b] = rect
	if not _pud_cells.has(b.surface):
		_pud_cells[b.surface] = {}
	var cells: Dictionary = _pud_cells[b.surface]
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var k =  Vector2i(x, y)
			if not cells.has(k):
				cells[k] = []
			var list: Array = cells[k]
			list.insert(list.bsearch_custom(b, func(u: BloodPuddle, v: BloodPuddle) -> bool: return u.id < v.id), b)
	_pud_due[b.surface] = minf(float(_pud_due.get(b.surface, INF)), time + PUD_AHEAD)


func _pud_drop(b: BloodPuddle) -> void :
	if b.v3c != null:
		b.v3c.unplace()
		return
	var rect: Rect2i = _pud_rect.get(b, Rect2i())
	if not rect.has_area():
		return
	_pud_rect.erase(b)
	var cells: Dictionary = _pud_cells.get(b.surface, {})
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var k =  Vector2i(x, y)
			var list: Array = cells.get(k, [])
			list.erase(b)
			if list.is_empty():
				cells.erase(k)
	if cells.is_empty():
		_pud_cells.erase(b.surface)
		_pud_due.erase(b.surface)


func _start_puddle(surf: BloodSurface, at: Vector2i) -> BloodPuddle:
	var p =  BloodPuddle.new(_next_puddle, surf, at)
	_next_puddle += 1
	puddles[p.id] = p
	if p.v3c != null:
		p.v3c.list()
	else:
		if not _puddles_on.has(surf):
			_puddles_on[surf] = []
		(_puddles_on[surf] as Array).append(p)
	_wake(p)
	p.start(self, time)
	if p.alive:
		_pud_place(p)
	return p


func _unlist_puddle(p: BloodPuddle) -> void :
	if p.v3c != null:
		p.v3c.unlist()
		return
	_pud_drop(p)
	var on: Array = _puddles_on.get(p.surface, [])
	on.erase(p)
	if on.is_empty():
		_puddles_on.erase(p.surface)


func feed_puddle(p: BloodPuddle, ml: float) -> void :
	p.ml += ml
	_wake(p)







func pool(surf: BloodSurface, s: float, t: float, ml: float, away: Vector2) -> void :
	var dir =  away.normalized() if away.length_squared() > 1e-08 else Vector2.ZERO
	var b =  BloodProps.bead(ml) * foot
	var at =  Vector2(s, t) + dir * maxf(b.x, BloodProps.cell * 1.5)
	var ci =  clampi(floori(at.x / BloodProps.cell), 0, surf.nu - 1)
	var cj =  clampi(floori(at.y / BloodProps.cell), 0, surf.nv - 1)
	if BloodPuddle.v3:
		var near =  _v3_puddle(surf, at)
		if near != null:
			feed_puddle(near, ml)
			return
	var best: BloodPuddle = null
	var best_d =  INF




	var tx =  -1
	var ty =  -1
	var tile: BloodTile = null
	for y in range(maxi(cj - POOL_REACH, 0), mini(cj + POOL_REACH, surf.nv - 1) + 1):
		for x in range(maxi(ci - POOL_REACH, 0), mini(ci + POOL_REACH, surf.nu - 1) + 1):
			var id =  0
			if surf.grid != null:
				id = surf.grid.pid_at(x, y)
			else:
				if (x >> surf.ts) != tx or (y >> surf.ts) != ty:
					tx = x >> surf.ts
					ty = y >> surf.ts
					tile = surf.tiles.get(Vector2i(tx, ty))
				if tile == null or tile.pid.is_empty():
					continue
				id = tile.pid[(y - tile.cj0) * tile.w + x - tile.ci0]
			if id == 0:
				continue
			var p =  puddle_of(id)
			if p != null:
				var d =  (x - ci) * (x - ci) + (y - cj) * (y - cj)
				if d < best_d:
					best_d = d
					best = p
	if best != null:
		feed_puddle(best, ml)
		return
	if ml < POOL_ML or (BloodPuddle.v3_on(surf) and ml < BloodPuddle.v3_min_ml(surf, self)):
		surf.stamp_blob(at.x, at.y, b.x * 1.15, b.x * 0.9, dir.angle(), ml, 0.15, time)
		return
	_start_puddle(surf, Vector2i(ci, cj)).ml += ml





func solid_at(p: Vector3, own: CollisionObject3D) -> bool:
	if _held():
		_join()
	if in_job:
		return solid_job(p, own.get_instance_id())
	_point.position = p
	_point.exclude = [own.get_rid()]
	for r in get_world_3d().direct_space_state.intersect_point(_point, 4):
		var c: Object = r.collider
		if c is CharacterBody3D or c is DollPart:
			continue
		return true
	return false






func _drop_puddles() -> void :
	for p in puddles.values():
		var pd =  p as BloodPuddle
		if pd.alive and pd.surface.valid():
			pd.flatten()
	flush_pud()
	for key in surfaces:
		var gs =  surfaces[key] as BloodSurface
		if gs.grid != null and BloodPuddle.v3_core_ok():
			gs.grid.pud_index_clear()
	puddles.clear()
	_puddles_on.clear()
	_pud_cells.clear()
	_pud_rect.clear()
	_pud_due.clear()
	_alias.clear()
	_awake.clear()
	_group_of.clear()
	for key in surfaces:
		var surf =  surfaces[key] as BloodSurface
		if surf.grid != null:
			surf.grid.clear_pids()
			continue
		for k in surf.tiles:
			var tile =  surf.tiles[k] as BloodTile
			if not tile.pid.is_empty():
				tile.pid.fill(0)



func merge_puddles(a: BloodPuddle, b: BloodPuddle) -> void :
	if not a.group.is_empty():
		_unretire(a.group)
	if not b.group.is_empty():
		_unretire(b.group)
	var big =  a if a.cells >= b.cells else b
	var small =  b if big == a else a
	big.absorb(small)
	_alias[small.id] = big.id
	puddles.erase(small.id)
	_unlist_puddle(small)
	_awake.erase(small.id)
	_wake(big)
	_pud_place(big)


func _wake(p: BloodPuddle) -> void :
	_awake[p.id] = p
	p.slept_at = -1.0
	if not p.group.is_empty():
		_unretire(p.group)
	if _step_core != null and _step_core.growing():
		_step_core.grow_wake(p.id)
		return
	if _grow_at < 0 or p.id <= _grow_ids[_grow_at - 1]:
		return
	var at =  _grow_ids.bsearch(p.id)
	if at >= _grow_ids.size() or _grow_ids[at] != p.id:
		_grow_ids.insert(at, p.id)


func _grow_puddles(dt: float) -> void :
	if _awake.is_empty():
		return
	var budget =  ceili(float(precision.puddle_units) / sim_hz)
	if _step_core != null and grow_native:
		_step_core.grow(dt, budget)
		return
	_grow_ids = PackedInt32Array(_awake.keys())
	_grow_ids.sort()
	_grow_at = 0
	while _grow_at < _grow_ids.size():
		var id =  _grow_ids[_grow_at]
		_grow_at += 1
		var pd: BloodPuddle = _awake.get(id)
		if pd == null:
			continue
		if not pd.alive:
			_awake.erase(id)
			continue
		if not pd.surface.valid():
			puddles.erase(id)
			_unlist_puddle(pd)
			_awake.erase(id)
			continue
		pd.surface.refresh(tick)
		budget -= pd.grow(self, dt, maxi(budget, 2))
		if not pd.alive:
			continue
		_pud_place(pd)
		_spill_of(pd)
		if pd.settled():
			_awake.erase(id)
			pd.slept_at = time
	_grow_at = -1
	_grow_ids.clear()
	flush_pud()


func _spill_of(pd: BloodPuddle) -> void :
	var spill =  pd.overflow()
	if spill.is_empty():
		return
	var cell: Vector2i = spill[0]
	var surf =  pd.surface
	var out =  Vector2.ZERO
	if cell.x == 0:
		out.x = -1.0
	elif cell.x == surf.nu - 1:
		out.x = 1.0
	if cell.y == 0:
		out.y = -1.0
	elif cell.y == surf.nv - 1:
		out.y = 1.0
	runs.spill(surf, cell, float(spill[1]), out.normalized())


func flush_pud() -> void :
	for t in pud_dirty:
		var bt =  t as BloodTile
		bt.push_pud()
		if not bt.has_gate() and bt.has_pud():
			var surf: BloodSurface = surfaces.get(bt.surface_key)
			if surf != null and surf.has_gates():
				gate_dirty[bt] = surf
	pud_dirty.clear()
	for t in gate_dirty:
		var gs =  gate_dirty[t] as BloodSurface
		if gs.valid():
			(t as BloodTile).push_gate(gs.gate_bytes(t as BloodTile))
	gate_dirty.clear()






func ray(from: Vector3, to: Vector3, skip: Object = null) -> Dictionary:
	if _held():
		_join()
	if in_job:
		return _space.ray(from, to, skip.get_instance_id() if skip is CollisionObject3D else 0)
	_query.from = from
	_query.to = to
	if skip is CollisionObject3D and is_instance_valid(skip):
		var id =  skip.get_instance_id()
		var ex: Array[RID] = _exclude_with.get(id, [] as Array[RID])
		if ex.is_empty():
			ex = _exclude.duplicate()
			ex.append((skip as CollisionObject3D).get_rid())
			_exclude_with[id] = ex
		_query.exclude = ex
	else:
		_query.exclude = _exclude
	var space =  get_world_3d().direct_space_state
	var hit =  space.intersect_ray(_query)
	if not hit.is_empty() and hit.collider is CharacterBody3D:
		_exclude.append((hit.collider as CharacterBody3D).get_rid())
		_exclude_with.clear()
		return ray(from, to, skip)
	if not hit.is_empty() and _bloodless(hit.collider):
		return ray(from, to, skip)
	return hit


func _bloodless(co: Object) -> bool:
	if not (co is DroppedWeapon) or not is_instance_valid(co):
		return false
	var gun =  co as DroppedWeapon
	if not FPWeapon.STATS.has(gun.weapon_id):
		return false
	var rid =  gun.get_rid()
	if not _exclude.has(rid):
		_exclude.append(rid)
		_exclude_with.clear()
	return true


func _upload() -> int:
	if _dirty.is_empty():
		return 0
	var n =  0
	var most =  int(quality.uploads)
	for tile in _dirty.keys():
		var t =  tile as BloodTile
		if time - t.uploaded_at < UPLOAD_GAP:
			continue
		_dirty.erase(t)


		if not t.upload(time):
			continue
		n += 1
		if n >= most:
			break
	return n








func tile_cap() -> int:
	var cap: int = FILM_CAPS[clampi(GameSettings.blood_film, 0, FILM_CAPS.size() - 1)]
	return int(quality.tiles) if cap == 0 else cap


func _evict(dt: float) -> void :
	for tile in _fading.keys():
		var t =  tile as BloodTile
		if not _fading.has(t):
			continue
		var since: float = _fading[t]
		var g: Dictionary = _group_of.get(t, {})
		if t.touched > since:
			if g.is_empty():
				t.set_fade(1.0)
				_fading.erase(t)
			else:
				_unretire(g)
			continue
		var k =  1.0 - (time - since) / FADE_TIME
		if k > 0.0:
			t.set_fade(k)
			continue
		if not g.is_empty():
			_retire(g)
			continue
		_fading.erase(t)
		_dirty.erase(t)
		var surf: BloodSurface = surfaces.get(t.surface_key)
		if surf != null and surf.valid():
			surf.drop_tile(t)
	_evict_t -= dt
	if _evict_t > 0.0:
		return
	_evict_t = 0.5
	later(on_mesh.purge)
	for key in surfaces.keys():
		var gone =  surfaces[key] as BloodSurface
		if gone.valid():
			continue

		tile_count -= gone.tiles.size()
		for k in gone.tiles:
			_fading.erase(gone.tiles[k])
			_dirty.erase(gone.tiles[k])
			_group_of.erase(gone.tiles[k])
		surfaces.erase(key)
		_forget_on({gone: true})
	var cap =  tile_cap()
	if cap < 0:
		return
	var over =  tile_count - _fading.size() - cap
	if over <= 0:
		return
	var held =  {}
	var owners =  {}
	for p in puddles.values():
		var pd =  p as BloodPuddle
		var quiet =  pd.slept_at >= 0.0 and time - pd.slept_at > EVICT_IDLE and pd.group.is_empty()
		for k in pd.tiles:
			var t: BloodTile = pd.surface.tiles.get(k)
			if t == null:
				continue
			if not quiet:
				held[t] = true
			elif owners.has(t):
				(owners[t] as Array).append(pd)
			else:
				owners[t] = [pd]
	var old: Array[Dictionary] = []
	var seen =  {}
	for key in surfaces:
		var surf =  surfaces[key] as BloodSurface
		for k in surf.tiles:
			var t =  surf.tiles[k] as BloodTile
			if seen.has(t) or _fading.has(t) or held.has(t):
				continue
			if owners.has(t):
				var g =  _gather(t, owners, held, seen)
				if not g.is_empty():
					old.append(g)
			elif time - t.touched > EVICT_IDLE and not _loose_pids(surf, t):
				old.append({"tiles": [t], "puddles": [], "at": t.touched})
	old.sort_custom( func(a: Dictionary, b: Dictionary) -> bool: return float(a.at) < float(b.at))
	for g in old:
		if over <= 0:
			break
		var ts: Array = g.tiles
		over -= ts.size()
		for t in ts:
			_fading[t] = time
		var ps: Array = g.puddles
		if ps.is_empty():
			continue
		for t in ts:
			_group_of[t] = g
		for pd in ps:
			(pd as BloodPuddle).group = g


func _gather(first: BloodTile, owners: Dictionary, held: Dictionary, seen: Dictionary) -> Dictionary:
	var ts: Array = []
	var ps: Array = []
	var at =  - INF
	var ok =  true
	var todo: Array = [first]
	var queued =  {first: true}
	var met =  {}
	while not todo.is_empty():
		var t: BloodTile = todo.pop_back()
		seen[t] = true
		ts.append(t)
		at = maxf(at, t.touched)
		if _fading.has(t) or held.has(t) or time - t.touched <= EVICT_IDLE:
			ok = false
		for p in owners.get(t, []):
			var pd =  p as BloodPuddle
			if met.has(pd):
				continue
			met[pd] = true
			ps.append(pd)
			for k in pd.tiles:
				var nt: BloodTile = pd.surface.tiles.get(k)
				if nt != null and not queued.has(nt):
					queued[nt] = true
					todo.append(nt)
	if not ok:
		return {}
	return {"tiles": ts, "puddles": ps, "at": at}


func _loose_pids(surf: BloodSurface, t: BloodTile) -> bool:
	var k =  Vector2i(t.ti, t.tj)
	if surf.grid != null:
		if not surf.grid.has_pid(k):
			return false
		var ids: PackedInt32Array = (surf.grid.pid_bytes(k) as PackedByteArray).to_int32_array()
		return ids.count(0) < ids.size()
	return not t.pid.is_empty() and t.pid.count(0) < t.pid.size()


func _unretire(g: Dictionary) -> void :
	for t in g.tiles:
		var bt =  t as BloodTile
		if _fading.has(bt):
			_fading.erase(bt)
			bt.set_fade(1.0)
		if is_same(_group_of.get(bt), g):
			_group_of.erase(bt)
	for pd in g.puddles:
		if is_same((pd as BloodPuddle).group, g):
			(pd as BloodPuddle).group = {}


func _retire(g: Dictionary) -> void :
	var gone =  {}
	for p in g.puddles:
		var pd =  p as BloodPuddle
		gone[pd.id] = true
		puddles.erase(pd.id)
		_unlist_puddle(pd)
		_awake.erase(pd.id)
		pd.group = {}
	_forget_aliases(gone)
	for t in g.tiles:
		var bt =  t as BloodTile
		_fading.erase(bt)
		_dirty.erase(bt)
		_group_of.erase(bt)
		var surf: BloodSurface = surfaces.get(bt.surface_key)
		if surf != null and surf.valid():
			surf.drop_tile(bt)


func _forget_on(gone_surfaces: Dictionary) -> void :
	var gone =  {}
	for id in puddles.keys():
		if gone_surfaces.has((puddles[id] as BloodPuddle).surface):
			gone[id] = true
			_unlist_puddle(puddles[id])
			puddles.erase(id)
			_awake.erase(id)
	_forget_aliases(gone)


func _forget_aliases(gone: Dictionary) -> void :
	if gone.is_empty():
		return
	var dead: Array = []
	for id in _alias:
		var to: int = id
		while _alias.has(to):
			to = _alias[to]
		if gone.has(to):
			dead.append(id)
	for id in dead:
		_alias.erase(id)





static func edge_noise() -> NoiseTexture2D:
	if _edge_noise == null:
		var n =  FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.035
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		n.seed = 11
		_edge_noise = NoiseTexture2D.new()
		_edge_noise.width = 256
		_edge_noise.height = 256
		_edge_noise.seamless = true
		_edge_noise.generate_mipmaps = true
		_edge_noise.noise = n
	return _edge_noise



static func unit_quad() -> ArrayMesh:
	if _quad == null:
		var arrays =  []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 2, 3, 1])
		_quad = ArrayMesh.new()
		_quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _quad
