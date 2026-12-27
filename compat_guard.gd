class_name CompatGuard
extends RefCounted

const PATH =  "user://compat.cfg"
const BOOT_MARK =  "user://.rdb2_vk_boot"
const GL_MARK =  "user://.rdb2_gl"
const GL_BOOT =  "user://.rdb2_gl_boot"
const GL_FAILED =  "user://.rdb2_gl_failed"
const GL_TRY =  "user://.rdb2_gl_try"
const VK_PIN =  "user://.rdb2_vk_pin"
const VK_RETRY =  "user://.rdb2_vk_retry"
const EXIT_PATH =  "user://.rdb2_exit.txt"
const STAMP =  "res://build_id.txt"
const GL_ARGS: PackedStringArray = ["--render-thread", "safe", "--rendering-driver", "opengl3", "--rendering-method", "gl_compatibility"]
const RENDER_FLAGS: PackedStringArray = ["--render-thread", "--rendering-driver", "--rendering-method"]
const BOOT_OK_DELAY =  5.0
const BLAST_WINDOW =  8.0
const LITE_AFTER =  2
const CRASH_EXITS: Array[int] = [4, 5, 7]
const BODY_INCLUDES: PackedStringArray = ["body_part", "body_part_simple", "look", "face", "saw_clip", "gl_color"]

static var blast_safe =  false
static var blast_lite =  false
static var blast_crashes =  0
static var gl_fallback =  false
static var gl_reason =  ""
static var running_gl =  false
static var vk_next =  false
static var body_floor =  0
static var body_crashes =  0
static var body_next =  -1
static var _armed =  false
static var _set_up =  false
static var _blast_open =  0
static var _body_key =  ""


static func setup(tree: SceneTree) -> void :
	if _set_up:
		return
	_set_up = true
	_armed = OS.has_feature("mobile")
	running_gl = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	gl_reason = _read(GL_MARK)
	if gl_reason.begins_with("map"):
		_drop_gl()
	gl_fallback = gl_reason != ""
	if _desktop_relaunch(tree):
		return
	for mark in [BOOT_MARK, GL_BOOT, GL_TRY]:
		if FileAccess.file_exists(mark):
			tree.create_timer(BOOT_OK_DELAY).timeout.connect( func() -> void :
				DirAccess.remove_absolute(mark))
	if not _armed:
		return
	_retry_vulkan()
	var cfg =  ConfigFile.new()
	cfg.load(PATH)
	blast_safe = bool(cfg.get_value("blast", "safe", false))
	blast_crashes = int(cfg.get_value("blast", "crashes", 0))
	if bool(cfg.get_value("blast", "pending", false)):
		blast_safe = true
		blast_crashes += 1
		cfg.set_value("blast", "pending", false)
		cfg.set_value("blast", "safe", true)
		cfg.set_value("blast", "crashes", blast_crashes)
	blast_lite = blast_crashes >= LITE_AFTER
	_body_key = _key()
	if str(cfg.get_value("body", "key", "")) != _body_key:
		cfg.set_value("body", "key", _body_key)
		cfg.set_value("body", "floor", 0)
		cfg.set_value("body", "crashes", 0)
		cfg.set_value("body", "pending", -1)
	body_floor = int(cfg.get_value("body", "floor", 0))
	body_crashes = int(cfg.get_value("body", "crashes", 0))
	var pending =  int(cfg.get_value("body", "pending", -1))
	if pending >= 0 and not _last_exit_crashed():
		cfg.set_value("body", "pending", -1)
		pending = -1
	if pending >= 0:
		body_crashes += 1
		body_floor = maxi(body_floor, pending + 1)
		cfg.set_value("body", "pending", -1)
		cfg.set_value("body", "floor", body_floor)
		cfg.set_value("body", "crashes", body_crashes)
	cfg.save(PATH)


static func _drop_gl() -> void :
	DirAccess.remove_absolute(GL_MARK)
	DirAccess.remove_absolute(GL_BOOT)
	gl_reason = ""
	gl_fallback = false
	vk_next = running_gl


static func _retry_vulkan() -> void :
	if not running_gl or gl_reason == "" or gl_reason == "user":
		return
	var b =  build()
	if _read(VK_RETRY) == b:
		return
	_put(VK_RETRY, b)
	_drop_gl()


static func build() -> String:
	var stamp =  FileAccess.get_file_as_string(STAMP).strip_edges() if FileAccess.file_exists(STAMP) else ""
	return "%s.%s" % [str(ProjectSettings.get_setting("application/config/version", "")), stamp]


static func _last_exit_crashed() -> bool:
	for line in last_exits():
		if line.begins_with("exit "):
			var f =  line.split(" ", false)
			return f.size() < 3 or f[2].to_int() in CRASH_EXITS
	return true


static func _key() -> String:
	var codes =  ""
	for s in [VoxelMesh.BODY_SHADER, VoxelMesh.INTACT_SHADER, VoxelMesh.HEAD_SHADER]:
		var sh: Shader = s
		codes += sh.code
	for n in BODY_INCLUDES:
		var inc =  load("res://resources/fx/shaders/%s.gdshaderinc" % n) as ShaderInclude
		if inc != null:
			codes += inc.code
	return "%x-%s-%s" % [hash(codes), RenderingServer.get_video_adapter_name(), 
		RenderingServer.get_video_adapter_api_version()]


static func gl_chosen() -> bool:
	return FileAccess.file_exists(GL_MARK)


static func choose_renderer(gl: bool, tree: SceneTree) -> void :
	if gl:
		_put(GL_MARK, "user")
		DirAccess.remove_absolute(VK_PIN)
		DirAccess.remove_absolute(GL_FAILED)
		gl_reason = "user"
	else:
		DirAccess.remove_absolute(GL_MARK)
		DirAccess.remove_absolute(GL_BOOT)
		DirAccess.remove_absolute(GL_TRY)
		_put(VK_PIN, "1")
		BootGuard.reset()
		gl_reason = ""
	gl_fallback = gl
	vk_next = not gl and running_gl
	if gl != running_gl:
		restart(tree, gl)


static func restart(tree: SceneTree, gl: bool) -> void :
	GameSettings.save()
	var args =  PackedStringArray()
	if not OS.has_feature("mobile"):
		args = _without_render_flags(OS.get_cmdline_args())
		if gl:
			args.append_array(GL_ARGS)
			_put(GL_TRY, "1")
	OS.set_restart_on_exit(true, args)
	tree.quit()


static func _desktop_relaunch(tree: SceneTree) -> bool:
	if OS.has_feature("mobile") or not OS.has_feature("template") or DisplayServer.get_name() == "headless":
		return false
	if gl_reason == "" or running_gl or BootGuard.armed():
		return false
	if FileAccess.file_exists(GL_TRY):
		DirAccess.remove_absolute(GL_TRY)
		DirAccess.remove_absolute(GL_MARK)
		_put(GL_FAILED, "1")
		gl_reason = ""
		gl_fallback = false
		return false
	for a in OS.get_cmdline_args():
		if a in RENDER_FLAGS:
			return false
	_put(GL_TRY, "1")
	var args =  OS.get_cmdline_args()
	args.append_array(GL_ARGS)
	OS.set_restart_on_exit(true, args)
	tree.quit()
	return true


static func _without_render_flags(args: PackedStringArray) -> PackedStringArray:
	var out =  PackedStringArray()
	var skip =  false
	for a in args:
		if skip:
			skip = false
			continue
		if a in RENDER_FLAGS:
			skip = true
			continue
		out.append(a)
	return out


static func last_exits() -> PackedStringArray:
	if not FileAccess.file_exists(EXIT_PATH):
		return PackedStringArray()
	return FileAccess.get_file_as_string(EXIT_PATH).split("\n", false)


static func _read(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var s =  FileAccess.get_file_as_string(path).strip_edges()
	return s if s != "" else "boot"


static func _put(path: String, text: String) -> void :
	var f =  FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)


static func body_mark(tier: int) -> void :
	if not _armed:
		return
	var cfg =  ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("body", "pending", tier)
	cfg.save(PATH)


static func body_defer(tier: int) -> bool:
	if not _armed:
		return false
	var cfg =  ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("body", "floor", maxi(int(cfg.get_value("body", "floor", 0)), tier))
	cfg.save(PATH)
	body_next = tier
	return true


static func body_lower(tier: int) -> void :
	if not _armed:
		return
	var cfg =  ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("body", "floor", maxi(int(cfg.get_value("body", "floor", 0)), tier))
	cfg.save(PATH)


static func blast_begin(tree: SceneTree) -> void :
	if not _armed:
		return
	_blast_open += 1
	if _blast_open == 1:
		_write({"pending": true})
	tree.create_timer(BLAST_WINDOW).timeout.connect( func() -> void :
		if _blast_open <= 0:
			return
		_blast_open -= 1
		if _blast_open == 0:
			_write({"pending": false}))


static func blast_clear() -> void :
	if not _armed or _blast_open <= 0:
		return
	_blast_open = 0
	_write({"pending": false})


static func _write(values: Dictionary) -> void :
	var cfg =  ConfigFile.new()
	cfg.load(PATH)
	for k in values:
		cfg.set_value("blast", k, values[k])
	cfg.save(PATH)
