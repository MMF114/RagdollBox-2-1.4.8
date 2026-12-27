class_name FaceTest
extends Node

const TAG =  "RDB2_FACE_TEST"
const LOG =  "user://face_test.log"
const GAME_SCENE =  "res://scenes/main.tscn"
const MAP =  "test"
const MENU_WAIT =  400.0
const LOAD_WAIT =  900.0
const SETTLE =  5.0
const HOLD =  20.0
const SCREEN_LINES =  34
const SCREEN_FONT =  15
const SHEET_ZOOM =  3
const DOLLS =  18
const DOLL_STEP =  1.4
const DOLL_SETTLE =  2.5
const PROBE_SIZE =  256
const PROBE_VIEW =  0.32
const PROBE_FILL =  8
const PROBE_CAP =  720
const PROBE_AFTER_MISS =  3
const SHOT_SIZE =  128
const SHOT_BACK =  0.6
const SHEET_CELL =  64
const SHEET_COLS =  6
const CHUNK =  900
const MID =  Vector3(0.0, 0.012, 0.14)
const EYES =  [Vector3(0.08, 0.012, 0.14), Vector3(-0.08, 0.012, 0.14)]
const SKIN =  Color(0.25, 0.18, 0.12)
const IRIS_AT =  Vector3(0.069, 0.011, 0.14)
const IRIS_A =  Vector4(0.05, 0.6, 0.05, 1.0)
const IRIS_B =  Vector4(0.6, 0.05, 0.05, 1.0)
const VAR_SIZE =  192
const VAR_VIEW =  0.75
const VAR_CAP =  45.0
const VAR_ERROR_GRACE =  10.0
const VAR_STEADY =  5
const BEAT_MS =  5000
const STALL_DUMP_MS =  15000
const STALL_REPEAT_MS =  120000
const VARIANTS =  [
	["bare", "", ""], 
	["face", "body_part_simple", "LK_FACE_ONLY"], 
	["hair_only", "body_part_simple", "LK_HEAD_ONLY LK_NO_DRESS LK_NO_ZB FE_NO_FACE"], 
	["hair", "body_part_simple", "LK_HEAD_ONLY LK_NO_DRESS LK_NO_ZB"], 
	["head_lite", "body_part_simple", "LK_HEAD_ONLY LK_NO_ZB LK_NO_BEARD"], 
	["rest_lite", "body_part_simple", "LK_BODY_ONLY LK_NO_ZB LK_NO_SUITS"], 
	["head_nozb", "body_part_simple", "LK_HEAD_ONLY LK_NO_ZB"], 
	["rest_nosuit", "body_part_simple", "LK_BODY_ONLY LK_NO_SUITS"], 
	["rest_nozb", "body_part_simple", "LK_BODY_ONLY LK_NO_ZB"], 
	["head", "body_part_simple", "LK_HEAD_ONLY"], 
	["rest", "body_part_simple", "LK_BODY_ONLY"], 
	["simple_lite", "body_part_simple", "LK_NO_ZB LK_NO_SUITS"], 
	["intact_lite", "body_part", "BODY_INTACT LK_NO_ZB LK_NO_SUITS"], 
	["full_lite", "body_part", "LK_NO_ZB LK_NO_SUITS"], 
	["simple", "body_part_simple", ""], 
	["intact", "body_part", "BODY_INTACT"], 
	["full", "body_part", ""], 
]

static var _running =  false
static var _orig: Array[String] = []

var _file: FileAccess
var _t0 =  0
var _seen =  0
var _screen: PackedStringArray = []
var _label: Label
var _layer: CanvasLayer
var _sheet: Image
var _beat: Thread
var _beat_on =  true


static func wanted() -> bool:
	return OS.has_feature("face_test") or OS.get_environment("RDB2_FACE_TEST") == "1"


static func begin(tree: SceneTree) -> void :
	if _running:
		return
	_running = true
	if not Lang.chosen():
		Lang.choose("zh")
	GameSettings.onboarded = true
	GameSettings.gore_ack = true
	GameSettings.save()
	_hold_check()
	var t =  FaceTest.new()
	t.name = "FaceTest"
	tree.root.add_child.call_deferred(t)


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	_file = FileAccess.open(LOG, FileAccess.WRITE)
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	var shade =  ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.45)
	shade.size = Vector2(760.0, 4000.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(shade)
	_label = Label.new()
	_label.position = Vector2(8.0, 8.0)
	_label.add_theme_font_size_override("font_size", SCREEN_FONT)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_label)
	_run()


func _log(text: String) -> void :
	var line =  "%s %7.2f %s" % [TAG, (Time.get_ticks_msec() - _t0) / 1000.0, text]
	print(line)
	if _file != null:
		_file.store_line(line)
		_file.flush()
	if text.begins_with("img ") and not text.contains(" begin ") and not text.ends_with(" end"):
		return
	_screen.append(text)
	if _screen.size() > SCREEN_LINES:
		_screen.remove_at(0)
	if _label != null:
		_label.text = """
""".join(_screen)


func _show_sheet() -> void :
	if _sheet == null:
		return
	var view =  TextureRect.new()
	view.texture = ImageTexture.create_from_image(_sheet)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.size = Vector2(_sheet.get_size() * SHEET_ZOOM)
	view.position = Vector2(770.0, 8.0)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(view)


func _wait(seconds: float) -> void :
	await get_tree().create_timer(seconds, true, false, true).timeout


func _frames(n: int) -> void :
	for i in n:
		await RenderingServer.frame_post_draw


func _run() -> void :
	_log("start model=%s os=%s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()])
	_log("gpu=%s vendor=%s api=%s" % [RenderingServer.get_video_adapter_name(), 
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version()])
	_log("render method=%s driver=%s build=%s" % [RenderingServer.get_current_rendering_method(), 
		RenderingServer.get_current_rendering_driver_name(), NetBuild.label()])
	_log("compat gl=%s reason=%s body_floor=%d" % [CompatGuard.running_gl, CompatGuard.gl_reason, 
		CompatGuard.body_floor])
	_beat = Thread.new()
	_beat.start(_beat_loop)
	await _variants()
	_errors("variants")
	_release_check()
	var waited =  0.0
	while BodyShaderCheck.result == BodyShaderCheck.Result.PENDING and waited < MENU_WAIT:
		await _wait(0.5)
		waited += 0.5
	_log("body_check result=%s tier=%d split=%s failed=%s" % [BodyShaderCheck.Result.keys()[BodyShaderCheck.result], 
		BodyShaderCheck.tier, VoxelMesh.split_head, ",".join(BodyShaderCheck.failed)])
	_errors("boot")
	await _probe()
	_errors("probe")
	await _game()
	_errors("game")
	_flip()
	_log("done, quitting in %d s" % int(HOLD))
	_show_sheet()
	await _wait(HOLD)
	_beat_on = false
	_beat.wait_to_finish()
	if _file != null:
		_file.close()
	get_tree().quit(0)


static func _hold_check() -> void :
	_orig = [VoxelMesh.BODY_SHADER.code, VoxelMesh.INTACT_SHADER.code, VoxelMesh.HEAD_SHADER.code]
	BodyShaderCheck._started = true
	BodyShaderCheck.apply_tier(BodyShaderCheck.TIERS.size() - 1)


func _release_check() -> void :
	BodyShaderCheck.swap_code(VoxelMesh.BODY_SHADER, _orig[0])
	BodyShaderCheck.swap_code(VoxelMesh.INTACT_SHADER, _orig[1])
	BodyShaderCheck.swap_code(VoxelMesh.HEAD_SHADER, _orig[2])
	BodyShaderCheck.tier = 0
	VoxelMesh.set_split_head(false)
	BodyShaderCheck.serial += 1
	BodyShaderCheck._started = false
	_log("body_check released")
	BodyShaderCheck.run(get_tree())


func _beat_loop() -> void :
	var next =  Time.get_ticks_msec()
	var last_frames =  -1
	var still_since =  Time.get_ticks_msec()
	var dump_at =  0
	while _beat_on:
		OS.delay_msec(100)
		if Time.get_ticks_msec() < next:
			continue
		next += BEAT_MS
		var frames =  Engine.get_frames_drawn()
		print("%s %7.2f beat frames=%d tier=%d pfails=%d avail=%.0f rss=%.0f" % [TAG, 
			(Time.get_ticks_msec() - _t0) / 1000.0, frames, BodyShaderCheck.tier, 
			ErrorLog.pipeline_fails, _proc_kb("/proc/meminfo", "MemAvailable") / 1024.0, 
			_proc_kb("/proc/self/status", "VmRSS") / 1024.0])
		var now =  Time.get_ticks_msec()
		if frames != last_frames:
			last_frames = frames
			still_since = now
			dump_at = 0
		elif now - still_since >= STALL_DUMP_MS and now >= dump_at:
			dump_at = now + STALL_REPEAT_MS
			_threads((now - still_since) / 1000.0)


func _threads(stalled: float) -> void :
	var base =  "/proc/self/task"
	if OS.has_feature("android"):
		base = "user://" + "../".repeat(10) + base.trim_prefix("/")
	var d =  DirAccess.open(base)
	if d == null:
		print("%s %7.2f threads unreadable" % [TAG, (Time.get_ticks_msec() - _t0) / 1000.0])
		return
	var t =  (Time.get_ticks_msec() - _t0) / 1000.0
	for tid in d.get_directories():
		var stat =  _proc_line(base + "/" + tid + "/stat")
		var close =  stat.rfind(")")
		var name =  stat.substr(stat.find("(") + 1, close - stat.find("(") - 1) if close > 0 else "?"
		var f =  stat.substr(close + 2).split(" ") if close > 0 else PackedStringArray()
		var state =  f[0] if f.size() > 0 else "?"
		var cpu =  (f[11].to_int() + f[12].to_int()) if f.size() > 12 else -1
		var sc =  _proc_line(base + "/" + tid + "/syscall").split(" ")[0]
		print("%s %7.2f thread stalled=%.0f tid=%s name=%s state=%s cpu=%d syscall=%s wchan=%s" % [TAG, t, stalled, 
			tid, name, state, cpu, sc, _proc_line(base + "/" + tid + "/wchan")])


static func _proc_line(path: String) -> String:
	var f =  FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "-"
	return f.get_line().strip_edges()


static func _proc_kb(path: String, key: String) -> float:
	var f: FileAccess = null
	if OS.has_feature("android"):
		f = FileAccess.open("user://" + "../".repeat(10) + path.trim_prefix("/"), FileAccess.READ)
	else:
		f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1.0
	var guard =  0
	while not f.eof_reached() and guard < 200:
		guard += 1
		var line =  f.get_line()
		if line.begins_with(key + ":"):
			return float(line.substr(key.length() + 1).strip_edges().split(" ")[0])
	return -1.0


func _flip() -> void :
	if not OS.has_feature("mobile"):
		return
	if CompatGuard.running_gl:
		DirAccess.remove_absolute(CompatGuard.GL_MARK)
		_log("next loop vulkan")
		return
	var f =  FileAccess.open(CompatGuard.GL_MARK, FileAccess.WRITE)
	if f != null:
		f.store_string("face_test")
		f.close()
	_log("next loop gl")


func _errors(label: String) -> void :
	var total =  ErrorLog.errors + ErrorLog.warnings
	var fresh =  total - _seen
	_seen = total
	var lines =  ErrorLog.lines()
	var from =  maxi(0, lines.size() - fresh)
	_log("errors %s total=%d new=%d" % [label, total, fresh])
	var counts =  {}
	var order: Array[String] = []
	for i in range(from, lines.size()):
		var bits =  lines[i].replace("\n", " | ").split(" ", false, 2)
		var key =  bits[0] + " " + bits[2] if bits.size() == 3 else lines[i]
		if not counts.has(key):
			order.append(key)
			counts[key] = 0
		counts[key] += 1
	for key in order:
		_log("err %s x%d %s" % [label, counts[key], key])


static func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.55 + c.b * 0.15


static func _judge(img: Image, mid: Vector2, eyes: Array, floor_lum: float) -> Dictionary:
	var out =  {"ok": false, "mid": -1.0, "eye": -1.0, "why": ""}
	if img == null:
		out.why = "no image"
		return out
	var rect =  Rect2i(Vector2i.ZERO, img.get_size())
	var m =  Vector2i(mid.round())
	if not rect.has_point(m):
		out.why = "off"
		return out
	var mc =  img.get_pixelv(m)
	out.mid = _lum(mc)
	var best =  INF
	for e in eyes:
		var p =  Vector2i((e as Vector2).round())
		best = minf(best, _lum(img.get_pixelv(p)) if rect.has_point(p) else 0.0)
	out.eye = best
	if mc.a < 0.5:
		out.why = "no head"
	elif best < maxf(floor_lum, out.mid * 1.6):
		out.why = "no face"
	else:
		out.ok = true
	return out


static func _variant_code(inc: String, defines: String) -> String:
	if inc == "":
		return BodyShaderCheck.BARE_SHADER.code
	var out =  "shader_type spatial;\nrender_mode cull_disabled;\n#include \"res://resources/fx/shaders/gl_color.gdshaderinc\"\n"
	for d in defines.split(" ", false):
		out += "#define %s\n" % d
	return out + "#include \"res://resources/fx/shaders/%s.gdshaderinc\"\n" % inc


func _var_px(x: float, y: float) -> Vector2i:
	return Vector2i(int(x / VAR_VIEW * VAR_SIZE + VAR_SIZE * 0.5), int( - y / VAR_VIEW * VAR_SIZE + VAR_SIZE * 0.5))


func _variants() -> void :
	var look: Dictionary = Appearance.DEFAULT
	var skin =  SKIN.srgb_to_linear()
	var top =  (look["top_color"] as Color).srgb_to_linear()
	var pants =  (look["pants_color"] as Color).srgb_to_linear()
	var hair =  Color(0.08, 0.05, 0.03).srgb_to_linear()
	var head_spec: Dictionary = DollGeometry.PARTS["head"]
	var chest_spec: Dictionary = DollGeometry.PARTS["chestU"]
	var head_size: Vector3 = head_spec.size
	var chest_size: Vector3 = chest_spec.size
	var head_x =  head_size.x * 0.5 + 0.01
	var chest_x =  - chest_size.x * 0.5 - 0.01
	var head_mesh =  VoxelMesh.build(head_size, head_spec.voxels, SKIN, 7)
	var chest_mesh =  VoxelMesh.build(chest_size, chest_spec.voxels, look["top_color"], 3)
	_log("variants start count=%d" % VARIANTS.size())
	for v in VARIANTS:
		var vname: String = v[0]
		_log("var %s begin defines=%s" % [vname, v[2]])
		var shader =  Shader.new()
		shader.code = _variant_code(v[1], v[2])
		var vp =  SubViewport.new()
		vp.size = Vector2i(VAR_SIZE, VAR_SIZE)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var cam =  Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = VAR_VIEW
		cam.position = Vector3(0.0, 0.0, 1.0)
		vp.add_child(cam)
		cam.current = true
		var sun =  DirectionalLight3D.new()
		sun.shadow_enabled = true
		vp.add_child(sun)
		var omni =  OmniLight3D.new()
		omni.position = Vector3(0.0, 0.0, 0.6)
		omni.omni_range = 3.0
		omni.light_energy = 0.5
		omni.shadow_enabled = true
		vp.add_child(omni)
		var decal =  Decal.new()
		decal.size = Vector3(1.0, 1.0, 1.0)
		decal.texture_albedo = load(BodyShaderCheck.DECAL_TEX)
		decal.albedo_mix = 0.0
		vp.add_child(decal)
		var head =  MeshInstance3D.new()
		head.mesh = head_mesh
		var hm =  ShaderMaterial.new()
		hm.shader = shader
		hm.set_shader_parameter(&"lk_skin", Vector4(skin.r, skin.g, skin.b, 6.0))
		hm.set_shader_parameter(&"lk_base", Vector4(skin.r, skin.g, skin.b, 0.0))
		hm.set_shader_parameter(&"lk_top", Vector4(top.r, top.g, top.b, 1.0))
		hm.set_shader_parameter(&"lk_hair", Vector4(hair.r, hair.g, hair.b, 2.0 + 16.0))
		hm.set_shader_parameter(&"fe_iris", Vector4(0.05, 0.2, 0.6, 1.0))
		head.material_override = hm
		head.position = Vector3(head_x, 0.0, - head_size.z * 0.5)
		vp.add_child(head)
		var chest =  MeshInstance3D.new()
		chest.mesh = chest_mesh
		var cm =  ShaderMaterial.new()
		cm.shader = shader
		cm.set_shader_parameter(&"lk_skin", Vector4(skin.r, skin.g, skin.b, 4.0))
		cm.set_shader_parameter(&"lk_base", Vector4(top.r, top.g, top.b, 0.0))
		cm.set_shader_parameter(&"lk_top", Vector4(top.r, top.g, top.b, 1.0))
		cm.set_shader_parameter(&"lk_pants", Vector4(pants.r, pants.g, pants.b, 0.0))
		cm.set_shader_parameter(&"lk_hair", Vector4(hair.r, hair.g, hair.b, 2.0 + 16.0))
		chest.material_override = cm
		chest.position = Vector3(chest_x, 0.0, - chest_size.z * 0.5)
		vp.add_child(chest)
		var fails0 =  ErrorLog.pipeline_fails
		var t0 =  Time.get_ticks_msec()
		var head_at =  -1
		var chest_at =  -1
		var err_at =  -1
		var steady =  0
		var frames =  0
		var img: Image = null
		while true:
			await RenderingServer.frame_post_draw
			frames += 1
			var now =  Time.get_ticks_msec() - t0
			if err_at < 0 and ErrorLog.pipeline_fails > fails0:
				err_at = now
			img = vp.get_texture().get_image()
			if img == null:
				continue
			var hd =  img.get_pixelv(_var_px(head_x, 0.012)).a > 0.5
			var cd =  img.get_pixelv(_var_px(chest_x, 0.0)).a > 0.5
			if hd and head_at < 0:
				head_at = now
			if cd and chest_at < 0:
				chest_at = now
			steady = steady + 1 if hd and cd else 0
			if steady >= VAR_STEADY:
				break
			if err_at >= 0 and now - err_at > int(VAR_ERROR_GRACE * 1000.0):
				break
			if now > int(VAR_CAP * 1000.0):
				break
		var face =  false
		var eye =  -1.0
		var brow =  -1.0
		if img != null:
			brow = _lum(img.get_pixelv(_var_px(head_x, 0.012)))
			eye = _lum(img.get_pixelv(_var_px(head_x + 0.08, 0.012)))
			face = head_at >= 0 and eye >= maxf(0.08, brow * 1.6)
		var errs =  ErrorLog.pipeline_fails - fails0
		_log("var %s head=%d chest=%d face=%s eye=%.3f brow=%.3f errs=%d err_at=%d frames=%d ms=%d" % [vname, 
			head_at, chest_at, face, eye, brow, errs, err_at, frames, Time.get_ticks_msec() - t0])
		if img != null:
			img.convert(Image.FORMAT_RGBA8)
			_image("var_" + vname, img)
		vp.queue_free()
		await _frames(2)
		await BodyShaderCheck.drain_compiles()
		_log("var %s drained late_errs=%d" % [vname, ErrorLog.pipeline_fails - fails0 - errs])
		_errors("var_" + vname)
	_log("variants end")


func _probe_px(p: Vector3) -> Vector2:
	return Vector2(p.x / PROBE_VIEW * PROBE_SIZE + PROBE_SIZE * 0.5, - p.y / PROBE_VIEW * PROBE_SIZE + PROBE_SIZE * 0.5)


func _probe() -> void :
	var vp =  SubViewport.new()
	vp.size = Vector2i(PROBE_SIZE, PROBE_SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam =  Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = PROBE_VIEW
	cam.position = Vector3(0.0, 0.0, 1.0)
	vp.add_child(cam)
	cam.current = true
	vp.add_child(DirectionalLight3D.new())
	var spec: Dictionary = DollGeometry.PARTS["head"]
	var head_mesh =  VoxelMesh.build(spec.size, spec.voxels, SKIN, 7)
	var head_mat =  ShaderMaterial.new()
	head_mat.shader = VoxelMesh.shader_for(true, false)
	var fill_mesh =  VoxelMesh.build(Vector3.ONE * 0.03, Vector3i(2, 2, 2), SKIN, 1)
	var fill_mat =  ShaderMaterial.new()
	fill_mat.shader = VoxelMesh.shader_for(false, false)
	var skin =  SKIN.srgb_to_linear()
	var mid =  _probe_px(MID - Vector3(0.0, 0.0, 0.14))
	var eyes =  []
	for e in EYES:
		eyes.append(_probe_px((e as Vector3) - Vector3(0.0, 0.0, 0.14)))
	var count =  0
	var miss_at =  -1
	var last_ok =  true
	var prev: MeshInstance3D = null
	var iris_px =  Vector2i(_probe_px(IRIS_AT - Vector3(0.0, 0.0, 0.14)).round())
	var steps =  0
	var errors0 =  ErrorLog.errors
	var full_at =  -1
	var t0 =  Time.get_ticks_msec()
	_log("probe start head_shader=%s fill_shader=%s" % [head_mat.shader.resource_path, fill_mat.shader.resource_path])
	while count < PROBE_CAP:
		if prev != null:
			prev.position = Vector3(0.0, 100.0, 0.0)
		var head =  MeshInstance3D.new()
		head.mesh = head_mesh
		var hm =  head_mat.duplicate() as ShaderMaterial
		head.material_override = hm
		head.position = Vector3(0.0, 0.0, -0.14)
		hm.set_shader_parameter(&"lk_skin", Vector4(skin.r, skin.g, skin.b, 6.0))
		hm.set_shader_parameter(&"lk_base", Vector4(skin.r, skin.g, skin.b, 1.0))
		hm.set_shader_parameter(&"lk_hair", Vector4(0.02, 0.015, 0.01, 0.0))
		var green =  steps % 2 == 0
		steps += 1
		hm.set_shader_parameter(&"fe_iris", IRIS_A if green else IRIS_B)
		vp.add_child(head)
		count += 1
		await _frames(3)
		var img =  vp.get_texture().get_image()
		var r =  _judge(img, mid, eyes, 0.05)
		var ic =  img.get_pixelv(iris_px) if img != null else Color.BLACK
		var own =  ic.g - ic.r > 0.1 if green else ic.r - ic.g > 0.1
		if r.ok and not own:
			r.ok = false
			r.why = "wrong iris"
		if full_at < 0 and ErrorLog.errors > errors0:
			full_at = count
			_log("probe engine errors start at instances=%d" % count)
		if r.ok != last_ok or count == 1 or count % 72 == 1:
			_log("probe instances=%d face=%s why=%s eye=%.3f mid=%.3f iris=%s want=%s" % [count, r.ok, r.why, 
				r.eye, r.mid, ic.to_html(false), "green" if green else "red"])
		if count == 1:
			_image("probe_first", img)
		if not r.ok and miss_at < 0:
			miss_at = count
			_image("probe_miss", img)
		last_ok = r.ok
		if miss_at >= 0 and count >= miss_at + PROBE_AFTER_MISS * (PROBE_FILL + 1):
			break
		for i in PROBE_FILL:
			var f =  MeshInstance3D.new()
			f.mesh = fill_mesh
			f.material_override = fill_mat
			f.position = Vector3(0.0, 100.0, 0.0)
			vp.add_child(f)
			count += 1
		prev = head
	_log("probe end instances=%d first_miss=%d errors_from=%d ms=%d" % [count, miss_at, full_at, 
		Time.get_ticks_msec() - t0])
	vp.queue_free()
	await _frames(2)


func _load(id: String) -> Node:
	MapCatalog.selected = id
	var entry =  MapCatalog.current()
	var old =  get_tree().current_scene
	var old_id =  old.get_instance_id() if old != null else 0
	LoadingScreen.to_scene(get_tree(), GAME_SCENE, MapCatalog.thumbnail(entry), str(entry.name))
	var waited =  0.0
	while waited < LOAD_WAIT:
		await _wait(0.5)
		waited += 0.5
		var main =  get_tree().current_scene
		if main != null and main.get_instance_id() != old_id and main.scene_file_path == GAME_SCENE\
		and main.get("player") is Player and (main.get("player") as Player).is_inside_tree()\
		and BodyWarm.running == 0:
			_log("game %s ready after %.1f s" % [id, waited])
			return main
	return null


func _lk_count() -> int:
	var n =  0
	for node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var mat =  (node as GeometryInstance3D).material_override as ShaderMaterial
		if mat != null and mat.get_shader_parameter(&"lk_skin") != null:
			n += 1
	return n


func _shoot(vp: SubViewport, cam: Camera3D, head: MeshInstance3D) -> Dictionary:
	var t =  head.global_transform
	cam.global_position = t * (MID + Vector3(0.0, 0.0, SHOT_BACK))
	cam.look_at(t * MID, t.basis.y.normalized())
	await _frames(3)
	var img =  vp.get_texture().get_image()
	var eyes =  []
	for e in EYES:
		eyes.append(cam.unproject_position(t * (e as Vector3)))
	var r =  _judge(img, cam.unproject_position(t * MID), eyes, 0.02)
	r["img"] = img
	return r


func _game() -> void :
	_log("game %s loading" % MAP)
	var main =  await _load(MAP)
	if main == null:
		_log("game %s did not load" % MAP)
		return
	var player =  main.get("player") as Player
	await _wait(SETTLE)
	_log("game lk_instances=%d before dolls" % _lk_count())
	var vp =  SubViewport.new()
	vp.size = Vector2i(SHOT_SIZE, SHOT_SIZE)
	vp.world_3d = player.get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam =  Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.05
	vp.add_child(cam)
	cam.current = true
	var rows =  ceili(float(DOLLS) / SHEET_COLS)
	var sheet =  Image.create_empty(SHEET_COLS * SHEET_CELL, rows * SHEET_CELL, false, Image.FORMAT_RGBA8)
	var base =  player.global_position
	var right =  Vector3(cos(player.yaw), 0.0, - sin(player.yaw))
	var look: Dictionary = Appearance.DEFAULT.duplicate(true)
	look["skin_color"] = SKIN
	var first_miss =  -1
	var last_img: Image = null
	for i in DOLLS:
		if not is_instance_valid(player):
			_log("game player gone")
			break
		player.global_position = base + right * DOLL_STEP * i
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame
		await get_tree().physics_frame
		var doll =  main.call("spawn_doll_for", player) as TrainingDummy
		if doll == null:
			_log("doll %d no room" % i)
			continue
		doll.avatar.set_appearance(look)
		await _wait(DOLL_SETTLE)
		var head =  doll.avatar.part("head")
		if head == null:
			_log("doll %d no head" % i)
			continue
		var r: Dictionary = await _shoot(vp, cam, head)
		var facing =  head.global_basis.z.normalized().dot((cam.global_position - head.global_position).normalized())
		_log("doll %d face=%s why=%s eye=%.3f mid=%.3f facing=%.2f down=%s lk_instances=%d" % [i, r.ok, r.why, 
			r.eye, r.mid, facing, doll.is_down(), _lk_count()])
		var img =  r.img as Image
		if img != null:
			img.convert(Image.FORMAT_RGBA8)
			last_img = img
			if i == 0:
				_image("doll_first", img)
			if not r.ok and first_miss < 0:
				first_miss = i
				_image("doll_miss", img)
			var cell =  img.duplicate() as Image
			cell.resize(SHEET_CELL, SHEET_CELL, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), 
				Vector2i((i % SHEET_COLS) * SHEET_CELL, floori(float(i) / SHEET_COLS) * SHEET_CELL))
	if last_img != null:
		_image("doll_last", last_img)
	_image("doll_sheet", sheet)
	_sheet = sheet
	_log("game end first_miss=%d" % first_miss)
	vp.queue_free()


func _image(label: String, img: Image) -> void :
	if img == null:
		return
	var png =  img.save_png_to_buffer()
	var data =  Marshalls.raw_to_base64(png)
	var parts =  ceili(float(data.length()) / CHUNK)
	_log("img %s begin %dx%d bytes=%d parts=%d" % [label, img.get_width(), img.get_height(), png.size(), parts])
	for i in parts:
		_log("img %s %d %s" % [label, i, data.substr(i * CHUNK, CHUNK)])
	_log("img %s end" % label)
