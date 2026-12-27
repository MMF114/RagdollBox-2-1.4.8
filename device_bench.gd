class_name DeviceBench
extends Node

signal progress(f: float)
signal done(result: Dictionary)

const PATH =  "user://bench.cfg"
const TIER_NAMES =  ["低", "中", "高", "极高"]
const MEASURE_PRESET =  3
const WARM =  0.8
const WARM_SWITCHED =  2.0
const GPU_TIME =  1.6
const GPU_SHARE =  0.6
const GPU_MIN_SAMPLES =  10
const CPU_ITERS =  40000
const CPU_PASSES =  4
const CPU_CHUNK =  1000
const CPU_SLICE_USEC =  6000
const CPU_REF_NS =  92.0
const GPU_REF_MS =  1.5
const GPU_PRESET_MS =  [28.0, 18.0, 11.0, 5.0, 2.5]
const GAME_SCENE =  "res://scenes/main.tscn"
const MENU_LOAD_FORWARD =  2.0
const MENU_LOAD_MOBILE =  4.0
const CPU_TIER_SCORE =  [200, 400, 700]
const MOBILE_PRESET_MAX =  3
const GPU_TIER_OF_PRESET =  [0, 0, 1, 2, 3]
const BLOOD_BY_TIER =  [0, 1, 1, 2]
const DETAILED_BY_TIER =  [4, 6, 8, 12]
const LIVE_BY_TIER =  [6, 8, 12, 16]

static var last: Dictionary = {}

var _phase =  -1
var _t =  0.0
var _warm =  WARM
var _rid: RID
var _gpu =  PackedFloat32Array()
var _cpu_r =  PackedFloat32Array()
var _frames =  PackedFloat32Array()
var _pass =  0
var _iter =  0
var _pass_usec =  0
var _best_usec =  0
var _seed =  0.0
var _saved: Dictionary = {}
var _load =  1.0


func start() -> void :
	_rid = get_viewport().get_viewport_rid()
	_load = _scene_load()
	RenderingServer.viewport_set_measure_render_time(_rid, true)
	_saved = {}
	_warm = WARM
	if Graphics.preset_of() != MEASURE_PRESET:
		_saved = _snapshot()
		Graphics.set_preset(MEASURE_PRESET)
		Graphics.apply(get_tree())
		_warm = WARM_SWITCHED
	_gpu.clear()
	_cpu_r.clear()
	_frames.clear()
	_pass = 0
	_iter = 0
	_pass_usec = 0
	_best_usec = 0
	_t = 0.0
	_phase = 0
	progress.emit(0.0)


func _process(dt: float) -> void :
	match _phase:
		0:
			_t += dt
			if _t >= _warm:
				_t = 0.0
				_phase = 1
		1:
			_t += dt
			_frames.append(dt * 1000.0)
			var g =  RenderingServer.viewport_get_measured_render_time_gpu(_rid)
			if g > 0.0:
				_gpu.append(g)
			var c =  RenderingServer.viewport_get_measured_render_time_cpu(_rid)
			if c > 0.0:
				_cpu_r.append(c)
			progress.emit(GPU_SHARE * clampf(_t / GPU_TIME, 0.0, 1.0))
			if _t >= GPU_TIME:
				_end_gpu()
				_phase = 2
		2:
			_cpu_slice()
			var total =  float((CPU_PASSES + 1) * CPU_ITERS)
			var at =  float(_pass * CPU_ITERS + _iter)
			progress.emit(GPU_SHARE + (1.0 - GPU_SHARE) * clampf(at / total, 0.0, 1.0))
			if _pass > CPU_PASSES:
				_finish()


func _exit_tree() -> void :
	if _phase == 0 or _phase == 1:
		_end_gpu()
	_phase = -1


func _scene_load() -> float:
	var scene =  get_tree().current_scene
	if scene != null and scene.scene_file_path == GAME_SCENE:
		return 1.0
	return MENU_LOAD_FORWARD if RenderingServer.get_current_rendering_method() == "forward_plus" else MENU_LOAD_MOBILE


func _end_gpu() -> void :
	RenderingServer.viewport_set_measure_render_time(_rid, false)
	if not _saved.is_empty():
		_restore(_saved)
		Graphics.apply(get_tree())


func _cpu_slice() -> void :
	var start =  Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < CPU_SLICE_USEC and _pass <= CPU_PASSES:
		var n =  mini(CPU_CHUNK, CPU_ITERS - _iter)
		var t0 =  Time.get_ticks_usec()
		_seed = _work(n, _seed)
		_pass_usec += Time.get_ticks_usec() - t0
		_iter += n
		if _iter >= CPU_ITERS:
			if _pass > 0 and (_best_usec == 0 or _pass_usec < _best_usec):
				_best_usec = _pass_usec
			_pass += 1
			_iter = 0
			_pass_usec = 0


func _finish() -> void :
	_phase = 3
	var cpu_ns =  float(_best_usec) * 1000.0 / float(CPU_ITERS)
	var timed =  _gpu.size() >= GPU_MIN_SAMPLES
	var cost =  0.0
	if timed:
		cost = _median(_gpu)
		if _cpu_r.size() >= GPU_MIN_SAMPLES:
			cost = maxf(cost, _median(_cpu_r))
		cost *= _load
	else:
		cost = _median(_frames)
	var r =  recommend(cpu_ns, OS.get_processor_count(), cost, timed, ram_gb(), OS.has_feature("mobile"))
	last = r
	save_result(r)
	progress.emit(1.0)
	done.emit(r)


static func recommend(cpu_ns: float, cores: int, cost_ms: float, timed: bool, ram: float, 
		mobile: bool) -> Dictionary:
	var cpu_score =  roundi(CPU_REF_NS / maxf(cpu_ns, 0.001) * 1000.0)
	var cpu_tier =  0
	for i in CPU_TIER_SCORE.size():
		if cpu_score >= int(CPU_TIER_SCORE[i]):
			cpu_tier = i + 1
	if cores <= 4:
		cpu_tier = mini(cpu_tier, 1)
	elif cores <= 6:
		cpu_tier = mini(cpu_tier, 2)
	if ram > 0.0 and ram < 3.5:
		cpu_tier = 0
	elif ram > 0.0 and ram < 5.5:
		cpu_tier = mini(cpu_tier, 1)

	var preset =  0
	if timed:
		for i in GPU_PRESET_MS.size():
			if cost_ms <= float(GPU_PRESET_MS[i]):
				preset = i + 1
	else:
		var hz =  DisplayServer.screen_get_refresh_rate()
		if hz <= 0.0:
			hz = 60.0
		if cost_ms <= 1000.0 / hz * 1.15:
			preset = 2 if mobile else 3
		elif cost_ms <= 25.0:
			preset = 1
	if mobile:
		preset = mini(preset, MOBILE_PRESET_MAX)

	var tier =  mini(cpu_tier, int(GPU_TIER_OF_PRESET[preset]))
	return {
		"cpu": cpu_score, 
		"cpu_ns": cpu_ns, 
		"cores": cores, 
		"gpu": roundi(GPU_REF_MS / maxf(cost_ms, 0.001) * 1000.0), 
		"gpu_ms": cost_ms, 
		"timed": timed, 
		"ram": ram, 
		"cpu_tier": cpu_tier, 
		"tier": tier, 
		"preset": preset, 
		"blood": int(BLOOD_BY_TIER[cpu_tier]), 
		"detailed": int(DETAILED_BY_TIER[cpu_tier]), 
		"live": int(LIVE_BY_TIER[cpu_tier]), 
	}


static func apply(r: Dictionary, tree: SceneTree) -> void :
	Graphics.set_preset(int(r.preset))
	BloodFX.set_preset(int(r.blood))
	GameSettings.detailed_dolls = int(r.detailed)
	GameSettings.live_dolls = int(r.live)
	GameSettings.save()
	Graphics.apply(tree)


static func ram_gb() -> float:
	var info =  OS.get_memory_info()
	var b =  float(info.get("physical", -1))
	if b <= 0.0 and OS.has_feature("android"):
		b = _meminfo_total()
	return b / 1073741800.0 if b > 0.0 else 0.0


static func _meminfo_total() -> float:
	var f =  FileAccess.open("user://" + "../".repeat(10) + "proc/meminfo", FileAccess.READ)
	if f == null:
		return -1.0
	var guard =  0
	while not f.eof_reached() and guard < 100:
		guard += 1
		var line =  f.get_line()
		if line.begins_with("MemTotal:"):
			return float(line.substr(9).strip_edges().split(" ")[0]) * 1024.0
	return -1.0


static func save_result(r: Dictionary) -> void :
	var cfg =  ConfigFile.new()
	for k in r:
		cfg.set_value("bench", str(k), r[k])
	cfg.set_value("bench", "time", int(Time.get_unix_time_from_system()))
	cfg.save(PATH)


static func load_result() -> Dictionary:
	if not last.is_empty():
		return last
	var cfg =  ConfigFile.new()
	if cfg.load(PATH) != OK or not cfg.has_section("bench"):
		return {}
	var r: Dictionary = {}
	for k in cfg.get_section_keys("bench"):
		r[k] = cfg.get_value("bench", k)
	last = r
	return r


static func _work(n: int, s: float) -> float:
	var acc =  s
	var v =  Vector3(0.3, 0.7, 1.1)
	var b =  Basis(Vector3(0.0, 1.0, 0.0), 0.013)
	var arr: Array[float] = []
	arr.resize(64)
	arr.fill(0.0)
	var d: Dictionary = {}
	for i in n:
		v = b * v + Vector3(0.001, -0.002, 0.0015)
		acc += v.length() * 0.5 + sin(float(i) * 0.01)
		arr[i & 63] = acc
		if (i & 15) == 0:
			d[i & 255] = acc
			acc = fmod(acc, 1000.0) + float(d.get((i + 7) & 255, 0.0)) * 1e-06 + arr[(i + 3) & 63] * 1e-06
	return acc


static func _median(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var s =  a.duplicate()
	s.sort()
	return s[s.size() >> 1]


static func _snapshot() -> Dictionary:
	return {
		"ao": GameSettings.ao, "ssil": GameSettings.ssil, "shadows": GameSettings.shadows, 
		"aa": GameSettings.aa, "render_scale": GameSettings.render_scale, "glow": GameSettings.glow, 
		"grass_density": GameSettings.grass_density, "grass_range": GameSettings.grass_range, 
		"grass_detail": GameSettings.grass_detail, 
		"tree_detail": GameSettings.tree_detail, "tree_range": GameSettings.tree_range, 
		"clouds_vol": GameSettings.clouds_volumetric, "clouds_quality": GameSettings.clouds_quality, 
		"water": GameSettings.water_quality, "sdfgi": GameSettings.sdfgi, 
	}


static func _restore(s: Dictionary) -> void :
	GameSettings.ao = int(s.ao)
	GameSettings.ssil = bool(s.ssil)
	GameSettings.shadows = int(s.shadows)
	GameSettings.aa = int(s.aa)
	GameSettings.render_scale = float(s.render_scale)
	GameSettings.glow = bool(s.glow)
	GameSettings.grass_density = int(s.grass_density)
	GameSettings.grass_range = int(s.grass_range)
	GameSettings.grass_detail = int(s.grass_detail)
	GameSettings.tree_detail = int(s.tree_detail)
	GameSettings.tree_range = int(s.tree_range)
	GameSettings.clouds_volumetric = bool(s.clouds_vol)
	GameSettings.clouds_quality = int(s.clouds_quality)
	GameSettings.water_quality = int(s.water)
	GameSettings.sdfgi = bool(s.get("sdfgi", false))
