class_name FlowTest
extends Node

const TAG =  "RDB2_FLOW"
const LOG =  "user://flow_test.log"
const GAME_SCENE =  "res://scenes/main.tscn"
const MENU_SCENE =  "res://scenes/main_menu.tscn"
const LOAD_WAIT =  150.0
const MENU_WAIT =  90.0
const STEP_WAIT =  300.0
const BENCH_MAP =  "meadow"
const PLAY_MAP =  "test"
const HOST_MAP =  "default"
const BENCH_SETTINGS =  {"preset": 2, "blood": 1, "detailed": 6, "live": 8}
const BENCH_GUNS =  [["AK47"], ["Glock17"], ["M870"], ["MP7"], ["M16"], ["AK47"]]
const BRAWL_NPCS =  12
const BRAWL_SECS =  40.0
const IDLE_SECS =  8.0
const TOUR_SECS =  8.0
const GUNS =  ["AK47", "M16", "AUG", "SVD", "M870", "MP7", "MAC10", "RPK", "M249", "MP5K", "M32A1", "Crossbow", "Crowbar", 
	"Glock17", "ColtPython", "DesertEagle", "Beretta92FS", "M1911", "Knife", "Dagger", "Machete", "Hatchet", "Kukri", "PipeWrench", "BaseballBat", "Sledgehammer"]
const PAGES =  ["_settings", "_weapons", "_look", "_online", "_news", "_links", "_self_check", "_workshop"]
const PROPS =  ["crate", "table", "tv", "lamp", "barrel", "explbarrel"]
const SPAWN_NPCS =  ["npc", "npc_police", "npc_thug", "npc_militia", "npc_zombie"]
const ERR_CAP =  25

static var _running =  false


class Mark extends Node:
	var t =  0

	func _physics_process(_d: float) -> void :
		t = Time.get_ticks_usec()

	func _process(_d: float) -> void :
		t = Time.get_ticks_usec()


var _file: FileAccess
var _t0 =  0
var _layer: CanvasLayer
var _label: Label
var _step =  ""
var _gen =  0
var _done_gen =  -1
var _seg =  ""
var _seg_t0 =  0
var _dts =  PackedFloat32Array()
var _phys =  PackedFloat32Array()
var _proc =  PackedFloat32Array()
var _rcpu =  0.0
var _rgpu =  0.0
var _rn =  0
var _draws =  0
var _err_at =  0
var _last_frame =  0
var _sec_t =  0
var _sec_n =  0
var _sec_worst =  0.0
var _vram_peak =  0.0
var _summary: PackedStringArray = []
var _m0: Mark
var _m1: Mark
var _q0: Mark
var _q1: Mark
var _recommended: Dictionary = {}
var _yaw_spin =  0.0
var _aim_node: Node3D
var _aim_lift =  1.25
var _rss_peak =  0.0
var _proc_ok =  true
var _loading =  false


static func wanted() -> bool:
	return OS.has_feature("flow_test") or OS.get_environment("RDB2_FLOW_TEST") == "1"


static func begin(tree: SceneTree) -> void :
	if _running:
		return
	_running = true
	OS.set_environment("RDB2_STATS", "0")
	OS.set_environment("RDB2_PROFILE", "0")
	var t =  FlowTest.new()
	t.name = "FlowTest"
	tree.root.add_child.call_deferred(t)


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	_file = FileAccess.open(LOG, FileAccess.WRITE)
	_m0 = _mark(-1000000)
	_m1 = _mark(1000000)
	_q0 = _mark(-1000000)
	_q1 = _mark(1000000)
	_m0.set_process(false)
	_m1.set_process(false)
	_q0.set_physics_process(false)
	_q1.set_physics_process(false)
	get_tree().physics_frame.connect(_on_tick)
	get_tree().process_frame.connect(_on_frame)
	_layer = CanvasLayer.new()
	_layer.layer = 128
	add_child(_layer)
	_label = Label.new()
	_label.position = Vector2(6.0, 4.0)
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(1.0, 1.0, 0.6))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_label)
	_err_at = ErrorLog.errors + ErrorLog.warnings
	_last_frame = Time.get_ticks_usec()
	_sec_t = _last_frame
	_run()


func _mark(prio: int) -> Mark:
	var m =  Mark.new()
	m.process_mode = Node.PROCESS_MODE_ALWAYS
	m.process_physics_priority = prio
	m.process_priority = prio
	add_child(m)
	return m


func _log(text: String) -> void :
	var line =  "%s %7.2f %s" % [TAG, (Time.get_ticks_msec() - _t0) / 1000.0, text]
	print(line)
	if _file != null:
		_file.store_line(line)
		_file.flush()


func _wait(seconds: float) -> void :
	await get_tree().create_timer(seconds, true, false, true).timeout


func _on_tick() -> void :
	if _m1.t > _m0.t and _m0.t > 0:
		_phys.append((_m1.t - _m0.t) / 1000.0)
	_m0.t = 0


func _on_frame() -> void :
	var now =  Time.get_ticks_usec()
	var dt =  (now - _last_frame) / 1000.0
	_last_frame = now
	if _seg != "":
		_dts.append(dt)
		if _q1.t > _q0.t and _q0.t > 0:
			_proc.append((_q1.t - _q0.t) / 1000.0)
		var vp =  get_tree().root.get_viewport_rid()
		var c =  RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		if c > 0.0:
			_rcpu += c
			_rgpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			_rn += 1
		_draws = maxi(_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_q0.t = 0
	_sec_n += 1
	_sec_worst = maxf(_sec_worst, dt)
	if _yaw_spin != 0.0:
		var p =  _player()
		if p != null:
			p.yaw += _yaw_spin * dt / 1000.0
	if is_instance_valid(_aim_node):
		_aim_at(_aim_node.global_position + Vector3.UP * _aim_lift)
	if now - _sec_t >= 1000000:
		var secs =  (now - _sec_t) / 1000000.0
		var fps =  _sec_n / secs
		var vram =  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
		_vram_peak = maxf(_vram_peak, vram)
		var rss =  _proc_kb("/proc/self/status", "VmRSS") / 1024.0
		_rss_peak = maxf(_rss_peak, rss)
		_log("sec %s fps=%.1f worst=%.1f rss=%.0f vram=%.0f avail=%.0f hwm=%.0f" % [_seg if _seg != "" else _step, fps, 
			_sec_worst, rss, vram, _proc_kb("/proc/meminfo", "MemAvailable") / 1024.0, 
			_proc_kb("/proc/self/status", "VmHWM") / 1024.0])
		_label.text = "FLOW %s  %s  fps %.0f  worst %.0f ms" % [_step, _seg, fps, _sec_worst]
		_sec_t = now
		_sec_n = 0
		_sec_worst = 0.0


func _begin(label: String) -> void :
	_end()
	_seg = label
	_seg_t0 = Time.get_ticks_usec()
	_dts = PackedFloat32Array()
	_phys = PackedFloat32Array()
	_proc = PackedFloat32Array()
	_rcpu = 0.0
	_rgpu = 0.0
	_rn = 0
	_draws = 0
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)


func _end() -> void :
	if _seg == "":
		return
	var label =  _seg
	_seg = ""
	var n =  _dts.size()
	if n < 2:
		return
	var secs =  (Time.get_ticks_usec() - _seg_t0) / 1000000.0
	var s =  _dts.duplicate()
	s.sort()
	var ph =  _phys.duplicate()
	ph.sort()
	var pr =  _proc.duplicate()
	pr.sort()
	var line =  "seg %s secs=%.1f frames=%d fps=%.1f p50=%.1f p95=%.1f p99=%.1f max=%.1f low1=%.1f phys=%.2f phys95=%.2f ticks=%.1f proc=%.2f proc95=%.2f rcpu=%.2f gpu=%.2f draws=%d mem=%.0f peak=%.0f vram=%.0f avail=%.0f" % [
		label, secs, n, n / maxf(secs, 0.001), _pct(s, 0.5), _pct(s, 0.95), _pct(s, 0.99), s[n - 1], 
		1000.0 / maxf(_pct(s, 0.99), 0.001), _avg(ph), _pct(ph, 0.95), ph.size() / maxf(secs, 0.001), 
		_avg(pr), _pct(pr, 0.95), _rcpu / maxf(_rn, 1), _rgpu / maxf(_rn, 1), _draws, 
		_proc_kb("/proc/self/status", "VmRSS") / 1024.0, _proc_kb("/proc/self/status", "VmHWM") / 1024.0, 
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 
		_proc_kb("/proc/meminfo", "MemAvailable") / 1024.0]
	_log(line)
	_summary.append(line)


func _proc_kb(path: String, key: String) -> float:
	if not _proc_ok or _loading:
		return -1.0
	var f: FileAccess = null
	if OS.has_feature("android"):
		f = FileAccess.open("user://" + "../".repeat(10) + path.trim_prefix("/"), FileAccess.READ)
	else:
		f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		_proc_ok = false
		return -1.0
	var guard =  0
	while not f.eof_reached() and guard < 200:
		guard += 1
		var line =  f.get_line()
		if line.begins_with(key + ":"):
			return float(line.substr(key.length() + 1).strip_edges().split(" ")[0])
	return -1.0


func _pct(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	return a[clampi(int(round(q * (a.size() - 1))), 0, a.size() - 1)]


func _avg(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var t =  0.0
	for v in a:
		t += v
	return t / a.size()


func _errors(where: String) -> void :
	var total =  ErrorLog.errors + ErrorLog.warnings
	var fresh =  total - _err_at
	_err_at = total
	if fresh <= 0:
		return
	var lines =  ErrorLog.lines()
	var from =  maxi(0, lines.size() - mini(fresh, ERR_CAP))
	_log("errors %s new=%d total_err=%d total_warn=%d" % [where, fresh, ErrorLog.errors, ErrorLog.warnings])
	for i in range(from, lines.size()):
		_log("err %s | %s" % [where, lines[i].replace("\n", " ").left(400)])


func _step_run(label: String, fn: Callable, limit: float = STEP_WAIT) -> bool:
	_step = label
	_gen += 1
	var gen =  _gen
	_log("step %s begin" % label)
	var t0 =  Time.get_ticks_msec()
	_begin(label)
	_runner(fn, gen)
	var waited =  0.0
	while _done_gen != gen and waited < limit:
		await _wait(0.25)
		waited += 0.25
	_end()
	_loading = false
	_yaw_spin = 0.0
	_aim_node = null
	_release_inputs()
	var ok =  _done_gen == gen
	_log("step %s %s %.1f s" % [label, "ok" if ok else "TIMEOUT", (Time.get_ticks_msec() - t0) / 1000.0])
	_errors(label)
	return ok


func _runner(fn: Callable, gen: int) -> void :
	await fn.call()
	_done_gen = gen


func _run() -> void :
	_info()
	await _step_run("boot", _boot, 60.0)
	await _step_run("first_run", _first_run, 180.0)
	for e in MapCatalog.entries():
		if bool(e.get("builtin", false)):
			await _step_run("map_" + str(e.id), _tour.bind(e), 600.0 if str(e.id) == PLAY_MAP else 200.0)
	await _step_run("menu_idle", _menu_idle, 40.0)
	await _step_run("menu_pages", _menu_pages, 90.0)
	await _step_run("bench", _bench, 400.0)
	await _step_run("host", _host, 220.0)
	await _step_run("final_menu", _final_menu, 120.0)
	_log("summary begin")
	for line in _summary:
		_log("sum " + line.substr(4))
	_log("summary end errors=%d warnings=%d rss_peak=%.0f hwm=%.0f vram_peak=%.0f" % [ErrorLog.errors, 
		ErrorLog.warnings, _rss_peak, _proc_kb("/proc/self/status", "VmHWM") / 1024.0, _vram_peak])
	_log("done")
	await _wait(2.0)
	if _file != null:
		_file.close()
	get_tree().quit(0)


func _info() -> void :
	var mem =  OS.get_memory_info()
	_log("start model=%s brand=%s os=%s %s version=%s build=%s" % [OS.get_model_name(), 
		OS.get_distribution_name(), OS.get_name(), OS.get_version(), 
		str(ProjectSettings.get_setting("application/config/version", "?")), NetBuild.label()])
	_log("cpu=%s cores=%d ram_mb=%.0f avail_mb=%.0f meminfo_total=%.0f meminfo_avail=%.0f engine=%s" % [
		OS.get_processor_name(), OS.get_processor_count(), float(mem.get("physical", -1)) / 1048576.0, 
		float(mem.get("available", -1)) / 1048576.0, _proc_kb("/proc/meminfo", "MemTotal") / 1024.0, 
		_proc_kb("/proc/meminfo", "MemAvailable") / 1024.0, Engine.get_version_info().string])
	_log("gpu=%s vendor=%s api=%s type=%d" % [RenderingServer.get_video_adapter_name(), 
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version(), 
		int(RenderingServer.get_video_adapter_type())])
	_log("render method=%s driver=%s screen=%s window=%s hz=%.0f dpi=%d" % [
		RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(), 
		str(DisplayServer.screen_get_size()), str(DisplayServer.window_get_size()), 
		DisplayServer.screen_get_refresh_rate(), DisplayServer.screen_get_dpi()])
	var have: Array[String] = []
	var miss: Array[String] = []
	for cls in ["LuaVM", "RagdollCore", "NpcCore", "NavCore", "NpcMotor", "DollImpactsCore", "BloodGrid", "BloodRunsCore", 
			"BloodPuddleCore", "BloodLandCore", "BloodDropsCore", "VoxelCore", "GoreCore", "NetCore", "HeadLookNative", 
			"ArmIKNative", "FootGroundNative", "DirBlendNative", "TurnFeetNative"]:
		(have if ClassDB.class_exists(cls) else miss).append(cls)
	_log("native on=%s bundled=%s loaded=%d/%d missing=%s" % [Native.on, Native.bundled if Native.bundled != "" else "-", 
		have.size(), have.size() + miss.size(), ",".join(miss) if not miss.is_empty() else "-"])
	_log("compat gl=%s reason=%s fallback=%s body_floor=%d blast_safe=%s blast_lite=%s" % [CompatGuard.running_gl, 
		CompatGuard.gl_reason, CompatGuard.gl_fallback, CompatGuard.body_floor, CompatGuard.blast_safe, 
		CompatGuard.blast_lite])
	for line in ErrorLog.last_run():
		_log("last_run | " + line.replace("\n", " ").left(300))


func _scene() -> Node:
	return get_tree().current_scene


func _menu() -> Node:
	var s =  _scene()
	return s if s != null and s.scene_file_path == MENU_SCENE else null


func _main() -> Node:
	var s =  _scene()
	return s if s != null and s.scene_file_path == GAME_SCENE else null


func _player() -> Player:
	var m =  _main()
	if m == null:
		return null
	var p =  m.get("player") as Player
	return p if p != null and p.is_inside_tree() else null


func _touch(id: StringName, on: bool) -> void :
	var m =  _main()
	if m != null and m.has_method("_on_touch_button"):
		m.call("_on_touch_button", id, on)


func _tap(id: StringName, hold: float = 0.12) -> void :
	_touch(id, true)
	await _wait(hold)
	_touch(id, false)


func _release_inputs() -> void :
	TouchInput.move = Vector2.ZERO
	TouchInput.run = false
	TouchInput.jump = false
	TouchInput.crouch = false
	TouchInput.grab = false
	var p =  _player()
	if p != null and p.weapon != null:
		p.weapon.trigger = false
		p.weapon.ads = false


func _menu_ready() -> Node:
	var waited =  0.0
	while waited < MENU_WAIT:
		var m =  _menu()
		if m != null and m.get("_maps") != null and m.is_node_ready():
			return m
		await _wait(0.5)
		waited += 0.5
	_log("menu not ready after %.0f s" % waited)
	return null


func _game_ready(old_id: int) -> Node:
	var waited =  0.0
	var t0 =  Time.get_ticks_msec()
	while waited < LOAD_WAIT:
		await _wait(0.25)
		waited += 0.25
		var m =  _main()
		if m != null and m.get_instance_id() != old_id and _player() != null and BodyWarm.running == 0:
			_log("load %.2f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
			await _gore_notice(m)
			return m
	_log("load FAILED after %.0f s scene=%s" % [waited, _scene().scene_file_path if _scene() != null else "none"])
	return null


func _gore_notice(m: Node) -> void :
	var notice =  m.get("_notice") as Node
	if notice == null or not is_instance_valid(notice) or not notice.has_method("blocking") or not bool(notice.call("blocking")):
		return
	_log("gore notice shown")
	await _wait(1.0)
	var b =  _button(notice, "我已阅读，确认并同意")
	if b != null:
		b.pressed.emit()
	else:
		_log("gore notice button missing")
	await _wait(1.0)


func _button(root: Node, text: String) -> Button:
	if root == null:
		return null
	for n in root.find_children("*", "Button", true, false):
		var b =  n as Button
		if b != null and b.text == text and b.is_visible_in_tree():
			return b
	return null


func _press(root: Node, text: String, limit: float = 8.0) -> bool:
	var waited =  0.0
	while waited < limit:
		var b =  _button(root, text)
		var busy =  false
		if root != null and "_busy" in root:
			busy = bool(root.get("_busy"))
		if b != null and not b.disabled and not busy:
			b.pressed.emit()
			_log("press %s" % text)
			await _wait(1.2)
			return true
		await _wait(0.25)
		waited += 0.25
	_log("press %s MISSING" % text)
	return false


func _load(entry: Dictionary) -> Node:
	MapCatalog.selected = str(entry.id)
	var old =  _scene()
	var old_id =  old.get_instance_id() if old != null else 0
	var menu =  _menu()
	_log("map %s loading" % entry.id)
	_loading = true
	if menu != null and menu.has_method("_on_start") and menu.get("_maps") != null:
		menu.call("_on_start")
		await _wait(1.5)
		var maps =  menu.get("_maps") as Node
		if maps != null and maps.has_signal("start"):
			maps.emit_signal("start", entry)
		else:
			LoadingScreen.to_scene(get_tree(), GAME_SCENE, MapCatalog.thumbnail(entry), str(entry.name))
	else:
		LoadingScreen.to_scene(get_tree(), GAME_SCENE, MapCatalog.thumbnail(entry), str(entry.name))
	var m =  await _game_ready(old_id)
	_loading = false
	return m


func _to_menu() -> Node:
	if _menu() != null:
		return await _menu_ready()
	var m =  _main()
	var old_id =  _scene().get_instance_id() if _scene() != null else 0
	_loading = true
	if m != null:
		m.call("_open_pause")
		await _wait(1.0)
		var pause =  m.get("_pause") as Node
		if pause != null and pause.has_method("_on_main_menu"):
			pause.call("_on_main_menu")
		else:
			get_tree().paused = false
			LoadingScreen.to_scene(get_tree(), MENU_SCENE)
	var waited =  0.0
	while waited < LOAD_WAIT:
		await _wait(0.5)
		waited += 0.5
		var s =  _scene()
		if s != null and s.get_instance_id() != old_id and s.scene_file_path == MENU_SCENE:
			break
	var menu =  await _menu_ready()
	_loading = false
	return menu


func _settings_line(tag: String) -> void :
	_log("settings %s preset=%d scale=%.2f max_fps=%d vsync=%s blood=%d detailed=%d live=%d physics_hz=%d" % [tag, 
		Graphics.preset_of(), float(GameSettings.render_scale), int(GameSettings.max_fps), str(GameSettings.vsync), 
		BloodFX.preset_of(), int(GameSettings.detailed_dolls), 
		int(GameSettings.live_dolls), int(GameSettings.physics_hz)])


func _boot() -> void :
	var waited =  0.0
	while BodyShaderCheck.result == BodyShaderCheck.Result.PENDING and waited < 30.0:
		await _wait(0.5)
		waited += 0.5
	_log("body_check result=%s tier=%d failed=%s after=%.1f" % [BodyShaderCheck.Result.keys()[BodyShaderCheck.result], 
		BodyShaderCheck.tier, ",".join(BodyShaderCheck.failed), waited])
	_log("float_filter half=%s" % str(BloodTile.half))
	_settings_line("boot")


func _first_run() -> void :
	var menu =  await _menu_ready()
	if menu == null:
		return
	var prompt =  menu.find_child("LanguagePrompt", true, false)
	if prompt != null:
		_log("language prompt shown")
		await _wait(1.5)
		var ok =  prompt.get("_confirm") as Button
		var old_id =  menu.get_instance_id()
		if ok != null:
			ok.pressed.emit()
		else:
			Lang.choose("zh")
			get_tree().reload_current_scene()
		var waited =  0.0
		while waited < 30.0:
			await _wait(0.5)
			waited += 0.5
			if _menu() != null and _menu().get_instance_id() != old_id:
				break
		menu = await _menu_ready()
		if menu == null:
			return
		await _wait(1.0)
	_log("lang=%s" % TranslationServer.get_locale())
	var fr =  menu.find_child("FirstRun", true, false)
	if fr == null:
		_log("first run not shown")
		return
	var waited =  0.0
	while waited < 90.0 and is_instance_valid(fr) and fr.get("_edit") == null:
		await _wait(1.2)
		waited += 1.2
		if is_instance_valid(fr):
			fr.call("_skip")
	_log("first run name step after %.1f s" % waited)
	var edit =  fr.get("_edit") as LineEdit if is_instance_valid(fr) else null
	if edit != null:
		edit.text = "FlowTest"
		edit.text_changed.emit("FlowTest")
		await _wait(0.5)
		var ok =  fr.find_child("Confirm", true, false) as BaseButton
		if ok != null:
			ok.pressed.emit()
			_log("press Confirm")
	waited = 0.0
	while waited < 60.0 and is_instance_valid(fr):
		await _wait(1.2)
		waited += 1.2
		if is_instance_valid(fr):
			fr.call("_skip")
	_log("first run closed after %.1f s, device_bench result=%s" % [waited, JSON.stringify(DeviceBench.last)])
	_recommended = DeviceBench.last.duplicate()
	await _wait(1.0)
	_settings_line("recommended")


func _menu_idle() -> void :
	await _menu_ready()
	await _wait(2.0)
	_begin("menu_idle.measure")
	await _wait(IDLE_SECS)
	await _sky_ab("menu_idle")


func _find_env() -> Environment:
	var s =  _scene()
	if s == null:
		return null
	for n in s.find_children("*", "WorldEnvironment", true, false):
		var we =  n as WorldEnvironment
		if we != null and we.environment != null:
			return we.environment
	return null


func _inline(code: String, depth: int = 0) -> String:
	if depth > 4:
		return code
	var out =  PackedStringArray()
	for line in code.split("\n"):
		var t =  line.strip_edges()
		if t.begins_with("#include"):
			var path =  t.get_slice("\"", 1)
			var inc =  load(path) as ShaderInclude
			if inc != null:
				out.append(_inline(inc.code, depth + 1))
				continue
		out.append(line)
	return "\n".join(out)


func _sky_ab(prefix: String) -> void :
	var env =  _find_env()
	if env == null or env.sky == null:
		_log("sky_ab %s no sky" % prefix)
		return
	var sky =  env.sky
	var orig =  sky.sky_material
	var rig =  _scene().find_child("SkyRig", true, false)
	_log("sky_ab %s material=%s mode=%d radiance=%d" % [prefix, orig.get_class() if orig != null else "none", 
		int(sky.process_mode), int(sky.radiance_size)])
	var sm =  orig as ShaderMaterial
	if sm != null and sm.shader != null:
		var code =  _inline(sm.shader.code)
		var rx =  RegEx.create_from_string("\\bTIME\\b")
		var uses_time =  rx.search(code) != null
		var lines =  code.split("\n")
		for i in lines.size():
			if lines[i].strip_edges().begins_with("shader_type"):
				lines[i] = lines[i] + "\nuniform float flow_time = 0.0;"
				break
		var st =  Shader.new()
		st.code = rx.sub("\n".join(lines), "flow_time", true)
		var m2 =  sm.duplicate() as ShaderMaterial
		m2.shader = st
		if rig != null:
			rig.set_process(false)
		sky.sky_material = m2
		await _wait(2.5)
		_begin(prefix + ".sky_static")
		await _wait(6.0)
		_end()
		sky.sky_material = orig
		if rig != null:
			rig.set_process(true)
		_log("sky_ab %s static done uses_time=%s" % [prefix, str(uses_time)])
	var proc =  ProceduralSkyMaterial.new()
	proc.sky_top_color = Color(0.38, 0.52, 0.72)
	proc.sky_horizon_color = Color(0.66, 0.7, 0.74)
	proc.ground_bottom_color = Color(0.34, 0.35, 0.36)
	proc.ground_horizon_color = Color(0.62, 0.63, 0.64)
	sky.sky_material = proc
	await _wait(2.5)
	_begin(prefix + ".sky_proc")
	await _wait(6.0)
	_end()
	sky.sky_material = orig
	await _wait(2.0)
	_begin(prefix + ".sky_back")
	await _wait(4.0)
	_end()


func _menu_pages() -> void :
	var menu =  await _menu_ready()
	if menu == null:
		return
	for key in PAGES:
		menu = _menu()
		if menu == null:
			return
		var page =  menu.get(key) as Control
		if page == null or not page.has_method("open"):
			_log("page %s n/a" % key)
			continue
		var front =  menu.get("_front") as Control
		if front != null:
			front.hide()
		_begin("page%s" % key)
		page.call("open")
		await _wait(2.5)
		if page.has_method("_report"):
			for line in str(page.call("_report")).split("\n"):
				if line.strip_edges() != "":
					_log("selfcheck | " + line.left(300))
		if page.has_method("close"):
			page.call("close")
		await _wait(1.0)
		_log("page %s ok" % key)
	if menu != null and menu.get("_front") != null:
		(menu.get("_front") as Control).show()


func _uncap() -> void :
	Engine.max_fps = 0


func _bench() -> void :
	await _menu_ready()
	DeviceBench.apply(BENCH_SETTINGS, get_tree())
	Cheats.set_wish("god", true)
	Cheats.set_wish("ignored", true)
	_settings_line("bench")
	var m =  await _load(MapCatalog.find(BENCH_MAP))
	if m == null:
		return
	var p =  _player()
	_uncap()
	var nav: NavWorld = null
	var waited =  0.0
	while waited < 60.0:
		await _wait(0.5)
		waited += 0.5
		if nav == null:
			nav = NavWorld.of(m)
		if nav != null and nav.is_inside_tree() and nav.tiles_live() > 0 and not nav.busy():
			break
	_log("nav ready after %.1f s tiles=%d" % [waited, nav.tiles_live() if nav != null else -1])
	await _wait(3.0)
	_uncap()
	p.pitch = -0.08
	_begin("bench.idle")
	await _wait(IDLE_SECS)
	await _sky_ab("bench.idle")
	var npcs =  _brawl(m, p)
	_log("brawl spawned %d" % npcs.size())
	_begin("bench.brawl_start")
	await _wait(5.0)
	_begin("bench.brawl")
	var fighting_max =  0
	var t =  0.0
	while t < BRAWL_SECS:
		await _wait(1.0)
		t += 1.0
		fighting_max = maxi(fighting_max, _fighting(npcs))
	_end()
	_log("brawl fighting_max=%d down=%d alive=%d" % [fighting_max, _down(npcs), _alive(npcs)])
	for n in npcs:
		if is_instance_valid(n):
			n.queue_free()
	m.call("clear_blood")
	await _wait(2.0)
	for r in 2:
		p = _player()
		if p == null:
			break
		p.pitch = -0.2
		var dolls =  _fresh_dolls(m, p, 3)
		await _wait(2.5)
		_begin("bench.blast%d" % r)
		FragGrenade.launch(p, Transform3D(Basis.IDENTITY, _ahead(p, 2.2, 0.0)), Vector3(0.0, -0.5, 0.0))
		await _wait(6.0)
		_end()
		for d in dolls:
			if is_instance_valid(d):
				d.queue_free()
		m.call("clear_blood")
		await _wait(1.5)
	Cheats.set_wish("ignored", false)
	if not _recommended.is_empty():
		DeviceBench.apply(_recommended, get_tree())
	else:
		Graphics.apply(get_tree())
	_settings_line("restored")
	await _to_menu()


func _brawl(m: Node, p: Player) -> Array[Npc]:
	var out: Array[Npc] = []
	var holder =  m.get("_dolls") as Node3D
	if holder == null:
		return out
	var fwd =  Vector3( - sin(p.yaw), 0.0, - cos(p.yaw))
	var right =  Vector3(cos(p.yaw), 0.0, - sin(p.yaw))
	var centre =  p.global_position + fwd * 14.0
	var space =  p.get_world_3d().direct_space_state
	var half =  BRAWL_NPCS / 2
	for i in BRAWL_NPCS:
		var side =  0 if i < half else 1
		var k =  i if side == 0 else i - half
		var at =  centre + right * ((k - (half - 1) * 0.5) * 1.6) + fwd * (-5.0 if side == 0 else 5.0)
		var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 30.0)
		q.exclude = p.self_rids()
		var hit =  space.intersect_ray(q)
		var n =  Npc.new()
		n.name = "Bench%d" % i
		n.profile = NpcProfile.with_loadout("thug" if side == 0 else "militia", BENCH_GUNS[k % BENCH_GUNS.size()])
		holder.add_child(n)
		n.global_position = hit.position if not hit.is_empty() else at
		var face =  fwd if side == 0 else - fwd
		n.rotation.y = atan2( - face.x, - face.z)
		out.append(n)
	return out


func _fighting(npcs: Array[Npc]) -> int:
	var c =  0
	for n in npcs:
		if is_instance_valid(n) and n.brain != null and n.brain.mode == NpcBrain.Mode.COMBAT:
			c += 1
	return c


func _down(npcs: Array[Npc]) -> int:
	var c =  0
	for n in npcs:
		if is_instance_valid(n) and n.ragdoll != null and n.ragdoll.is_any_dynamic():
			c += 1
	return c


func _alive(npcs: Array[Npc]) -> int:
	var c =  0
	for n in npcs:
		if is_instance_valid(n) and n.bleeding != null and not n.bleeding.dead:
			c += 1
	return c


func _ahead(p: Player, dist: float, side: float) -> Vector3:
	var fwd =  Vector3( - sin(p.yaw), 0.0, - cos(p.yaw))
	var right =  Vector3(cos(p.yaw), 0.0, - sin(p.yaw))
	var space =  p.get_world_3d().direct_space_state
	var chest =  p.global_position + Vector3.UP * 0.5
	var want =  chest + fwd * dist + right * side
	var q =  PhysicsRayQueryParameters3D.create(chest, want)
	q.exclude = p.self_rids()
	var hit =  space.intersect_ray(q)
	if not hit.is_empty():
		want = (hit.position as Vector3) - (want - chest).normalized() * 0.5
	q = PhysicsRayQueryParameters3D.create(want + Vector3.UP * 1.0, want + Vector3.DOWN * 6.0)
	q.exclude = p.self_rids()
	hit = space.intersect_ray(q)
	if not hit.is_empty():
		return (hit.position as Vector3) + Vector3.UP * 0.3
	return want


func _aim_at(target: Vector3) -> void :
	var p =  _player()
	if p == null or p.camera == null:
		return
	var d =  target - p.camera.global_position
	var h =  Vector2(d.x, d.z).length()
	if h < 0.05:
		return
	p.yaw = atan2( - d.x, - d.z)
	p.pitch = atan2(d.y, h)


func _tour(entry: Dictionary) -> void :
	await _to_menu()
	var m =  await _load(entry)
	if m == null:
		return
	await _wait(3.0)
	var p =  _player()
	if p == null:
		return
	p.pitch = -0.05
	_begin("map.%s.look" % entry.id)
	_yaw_spin = 0.8
	await _wait(TOUR_SECS * 0.6)
	_yaw_spin = 0.0
	_begin("map.%s.walk" % entry.id)
	TouchInput.move = Vector2(0.0, 1.0)
	await _wait(TOUR_SECS * 0.4)
	TouchInput.move = Vector2.ZERO
	_end()
	if str(entry.id) == PLAY_MAP:
		await _play(m)
	m = _main()
	if m != null:
		m.call("_open_pause")
		await _wait(1.0)
		if m.has_method("_resume"):
			m.call("_resume")
		await _wait(0.5)


func _slot_of(p: Player, key: int) -> int:
	return p.weapon_keys.find(key)


func _arm(p: Player, id: String) -> bool:
	if not Loadout.PRIMARY.has(id) and not Loadout.SECONDARY.has(id) and not Loadout.SPECIAL.has(id):
		return false
	Loadout.carry(id)
	p.call("rearm", Loadout.weapon_slots())
	await _wait(0.4)
	var key =  2 if Loadout.PRIMARY.has(id) else (3 if Loadout.SECONDARY.has(id) else 4)
	var slot =  _slot_of(p, key)
	if slot < 0:
		return false
	if p.weapon == null or p.weapon != p.weapons[slot] or not p.weapon.equipped:
		p.select_weapon(slot)
	await _wait(1.6)
	return true


func _fresh_dolls(m: Node, p: Player, count: int) -> Array:
	var out: Array = []
	var base =  p.yaw
	for k in count:
		p.yaw = base + (k - (count - 1) * 0.5) * 0.45
		var d: Node = m.call("spawn_doll_for", p)
		if d != null:
			out.append(d)
	p.yaw = base
	return out


func _play(m: Node) -> void :
	var p =  _player()
	if p == null:
		return
	m.call("set_cheat", "god", true)
	_begin("play.move")
	TouchInput.move = Vector2(0.0, 1.0)
	await _wait(1.5)
	TouchInput.run = true
	await _wait(2.0)
	TouchInput.jump = true
	await _wait(0.3)
	TouchInput.jump = false
	await _wait(1.0)
	TouchInput.crouch = true
	await _wait(1.0)
	TouchInput.crouch = false
	TouchInput.run = false
	TouchInput.crouch = true
	await _wait(1.2)
	TouchInput.crouch = false
	TouchInput.move = Vector2.ZERO
	await _wait(0.5)
	TouchInput.prone_tap = true
	await _wait(2.5)
	TouchInput.move = Vector2(0.0, 1.0)
	await _wait(1.5)
	TouchInput.move = Vector2.ZERO
	TouchInput.prone_tap = true
	await _wait(2.0)
	_log("move state=%s down=%s" % [str(p.call("anim_state")), str(p.is_down())])
	_begin("play.fly")
	await _tap(&"fly")
	await _wait(0.5)
	TouchInput.jump = true
	await _wait(1.0)
	TouchInput.jump = false
	TouchInput.move = Vector2(0.0, 1.0)
	await _wait(1.5)
	TouchInput.move = Vector2.ZERO
	await _tap(&"fly")
	await _wait(2.5)
	m.call("respawn_player")
	await _wait(2.0)
	p = _player()
	if p == null:
		return
	p.pitch = -0.1
	var dolls =  _fresh_dolls(m, p, 2)
	await _wait(2.0)
	var n =  0
	for id in GUNS:
		p = _player()
		if p == null:
			return
		if n % 4 == 0:
			for d in dolls:
				if is_instance_valid(d):
					d.queue_free()
			m.call("clear_blood")
			await _wait(0.3)
			p.pitch = -0.1
			dolls = _fresh_dolls(m, p, 2)
			await _wait(1.5)
		_begin("play.gun.%s" % id)
		if not await _arm(p, id):
			_log("gun %s n/a" % id)
			continue
		n += 1
		var target: Node3D = null
		for d in dolls:
			if is_instance_valid(d):
				target = d
				break
		_aim_node = target
		_aim_lift = 1.25
		await _wait(0.2)
		var ammo0 =  int(p.weapon.get("ammo")) if p.weapon != null and "ammo" in p.weapon else -1
		_touch(&"fire", true)
		await _wait(1.3)
		_touch(&"fire", false)
		var ammo1 =  int(p.weapon.get("ammo")) if p.weapon != null and "ammo" in p.weapon else -1
		await _wait(0.3)
		_touch(&"ads", true)
		await _wait(0.6)
		_touch(&"fire", true)
		await _wait(0.4)
		_touch(&"fire", false)
		await _wait(0.4)
		_touch(&"ads", false)
		_aim_node = null
		_touch(&"reload", true)
		_touch(&"reload", false)
		await _wait(2.6)
		await _tap(&"inspect")
		await _wait(1.2)
		_log("gun %s ok weapon=%s ammo=%d->%d" % [id, p.weapon.def.id if p.weapon != null and p.weapon.def != null else "none", 
			ammo0, ammo1])
		_errors("gun_" + id)
	for d in dolls:
		if is_instance_valid(d):
			d.queue_free()
	m.call("clear_blood")
	Loadout.carry("AK47")
	Loadout.carry("Glock17")
	p = _player()
	if p == null:
		return
	_begin("play.grenade")
	p.pitch = -0.1
	dolls = _fresh_dolls(m, p, 3)
	await _wait(2.0)
	if await _arm(p, "Grenade"):
		p.pitch = 0.15
		_touch(&"fire", true)
		await _wait(0.6)
		_touch(&"fire", false)
		await _wait(5.0)
	p = _player()
	if p == null:
		return
	FragGrenade.launch(p, Transform3D(Basis.IDENTITY, _ahead(p, 2.2, 0.0)), Vector3(0.0, -0.5, 0.0))
	_begin("play.blast")
	await _wait(6.0)
	for id in ["Bandage", "Painkiller"]:
		p = _player()
		if p == null:
			return
		_begin("play.med.%s" % id)
		if await _arm(p, id):
			_touch(&"fire", true)
			await _wait(0.3)
			_touch(&"fire", false)
			await _wait(4.0)
			_log("med %s ok" % id)
	Loadout.carry("Grenade")
	p = _player()
	if p == null:
		return
	p.call("rearm", Loadout.weapon_slots())
	await _wait(1.0)
	await _spawn_stuff(m)
	await _possess(m)
	await _states(m)
	await _ui(m)
	p = _player()
	if p != null and p.has_method("drop_weapon"):
		_begin("play.drop")
		await _arm(p, "AK47")
		await _tap(&"drop")
		await _wait(2.5)
		p.call("rearm", Loadout.weapon_slots())
		await _wait(1.0)
	_begin("play.clear")
	m.call("clear_blood")
	await _wait(2.0)


func _spawn_stuff(m: Node) -> void :
	var p =  _player()
	if p == null:
		return
	_begin("play.toolgun")
	var tslot =  _slot_of(p, Loadout.TOOL_KEY)
	if tslot < 0:
		_log("toolgun n/a")
		return
	p.select_weapon(tslot)
	await _wait(1.8)
	var tool =  p.tool_gun()
	if p.weapon != tool:
		_log("toolgun not in hand (%s), selecting again" % (p.weapon.def.id if p.weapon != null and p.weapon.def != null else "none"))
		p.select_tool_gun()
		await _wait(2.0)
	_log("toolgun hand=%s equipped=%s" % [str(p.weapon == tool), str(tool.equipped) if tool != null else "?"])
	if tool != null and tool.has_method("set_mode"):
		tool.call("set_mode", 0)
	var base =  p.yaw
	var ids: Array[String] = []
	for id in PROPS:
		ids.append(id)
	for id in SPAWN_NPCS:
		ids.append(id)
	var placed =  0
	for i in ids.size():
		var id =  ids[i]
		if not SpawnCatalog.ids().has(id):
			_log("spawn %s n/a" % id)
			continue
		SpawnCatalog.selected = id
		p.yaw = base + (i - ids.size() * 0.5) * 0.22
		p.pitch = -0.35
		await _wait(0.5)
		var before =  _spawned_count(m)
		_touch(&"ads", true)
		await _wait(0.15)
		_touch(&"ads", false)
		await _wait(1.1)
		if _spawned_count(m) == before and tool != null:
			var cam =  p.camera
			tool.perform(ToolFX.SPAWN, id, cam.global_position, - cam.global_basis.z)
			await _wait(1.1)
			_log("spawn %s via perform, count %d -> %d" % [id, before, _spawned_count(m)])
		else:
			_log("spawn %s via touch, count %d -> %d" % [id, before, _spawned_count(m)])
		placed += 1
	p.yaw = base
	_log("spawned %d items" % placed)
	_begin("play.npcs")
	await _wait(8.0)
	var barrel: Node3D = null
	if _scene() != null:
		for c in _scene().find_children("*", "", true, false):
			if c is MapProp and (c as MapProp).kind == "explbarrel":
				barrel = c
	p = _player()
	if p == null:
		return
	if barrel != null and await _arm(p, "AK47"):
		_begin("play.barrel")
		_aim_node = barrel
		_aim_lift = 0.4
		_touch(&"fire", true)
		await _wait(2.0)
		_touch(&"fire", false)
		_aim_node = null
		await _wait(5.0)
	_log("barrel %s" % ("shot" if barrel != null else "missing"))


func _spawned_count(m: Node) -> int:
	var c =  0
	for holder_name in ["Spawned", "Dolls"]:
		var h =  m.get_node_or_null(holder_name)
		if h != null:
			c += h.get_child_count()
	return c


func _possess(m: Node) -> void :
	var pos =  m.get("_possess") as Node
	if pos == null or not pos.has_method("begin"):
		_log("possess n/a")
		return
	var target: Npc = null
	var holder =  m.get("_dolls") as Node
	if holder != null:
		for c in holder.get_children():
			if c is Npc and (c as Npc).bleeding != null and not (c as Npc).bleeding.dead:
				target = c
				break
	if target == null:
		_log("possess no npc")
		return
	_begin("play.possess")
	pos.call("begin", target)
	await _wait(1.5)
	TouchInput.move = Vector2(0.0, 1.0)
	await _wait(2.5)
	TouchInput.move = Vector2.ZERO
	if pos.has_method("touch_button"):
		pos.call("touch_button", &"fire", true)
		await _wait(0.8)
		pos.call("touch_button", &"fire", false)
	await _wait(1.5)
	pos.call("end")
	await _wait(1.5)
	_log("possess ok")


func _states(m: Node) -> void :
	_begin("play.knock")
	await _tap(&"knock_down")
	await _wait(3.0)
	await _tap(&"knock_down")
	await _wait(3.0)
	await _tap(&"knock_out")
	await _wait(4.0)
	await _tap(&"respawn")
	await _wait(2.5)
	if m.has_method("time_controls") and bool(m.call("time_controls")):
		_begin("play.slow")
		await _tap(&"slow")
		await _wait(2.0)
		var guard =  0
		while int(m.call("slow_gear")) != 0 and guard < 4:
			await _tap(&"slow")
			guard += 1
		_begin("play.freeze")
		await _tap(&"time_stop")
		await _wait(2.0)
		await _tap(&"time_stop")
		await _wait(1.0)
	_log("states ok")


func _ui(m: Node) -> void :
	_begin("play.ui")
	await _tap(&"spawn_menu")
	await _wait(2.0)
	await _tap(&"spawn_menu")
	await _wait(1.0)
	m.call("_open_pause")
	await _wait(1.0)
	var pause =  m.get("_pause") as Node
	if pause != null and pause.has_method("_on_settings"):
		pause.call("_on_settings")
		await _wait(2.5)
	if pause != null and pause.has_method("_on_self_check"):
		pause.call("close")
		pause.call("open")
		pause.call("_on_self_check")
		await _wait(2.0)
	m.call("_resume")
	await _wait(1.0)
	_log("ui ok")


func _host() -> void :
	await _to_menu()
	NetLobby.public_room = false
	NetRelay.server = "none"
	Net.wants_host = true
	var m =  await _load(MapCatalog.find(HOST_MAP))
	if m == null:
		Net.wants_host = false
		return
	_log("host active=%s host=%s mode=%d port=%d err=%s" % [Net.active(), Net.is_host(), int(Net.mode), Net.port, 
		Net.last_error])
	await _wait(2.0)
	var p =  _player()
	if p != null:
		p.pitch = -0.1
		var dolls =  _fresh_dolls(m, p, 1)
		await _wait(1.5)
		if await _arm(p, "AK47") and not dolls.is_empty():
			_aim_node = dolls[0]
			_aim_lift = 1.25
			_touch(&"fire", true)
			await _wait(1.5)
			_touch(&"fire", false)
			_aim_node = null
	_begin("host.idle")
	await _wait(8.0)
	_end()
	await _to_menu()
	if Net.active():
		Net.leave("")
	_log("host left active=%s" % Net.active())


func _final_menu() -> void :
	await _to_menu()
	await _wait(2.0)
	_begin("final_menu.idle")
	await _wait(5.0)
