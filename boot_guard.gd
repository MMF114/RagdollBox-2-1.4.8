class_name BootGuard
extends RefCounted

const CFG =  "boot.cfg"
const MARK =  ".rdb2_pc_boot"
const GL_MARK =  ".rdb2_gl"
const GL_FAILED =  ".rdb2_gl_failed"
const VK_PIN =  ".rdb2_vk_pin"
const PHONE_MARKS: PackedStringArray = [".rdb2_vk_boot", ".rdb2_gl_boot"]
const FLAGS: PackedStringArray = ["--render-thread", "--rendering-driver", "--rendering-method"]
const LEVELS =  [
	[], 
	["--render-thread", "safe"], 
	["--render-thread", "safe", "--rendering-driver", "d3d12"], 
	["--render-thread", "safe", "--rendering-driver", "opengl3", "--rendering-method", "gl_compatibility"], 
	["--render-thread", "safe", "--rendering-driver", "opengl3_angle", "--rendering-method", "gl_compatibility"], 
]
const GL_LEVEL =  3
const VK_TOP =  2
const DEFAULT_LOAD_MS =  15000
const RELAUNCH_WINDOW =  120
const CFG_VERSION =  2

static var dir =  "user://"
static var windows =  OS.get_name() == "Windows"
static var level =  0
static var ran =  -1
static var failed_before =  false
static var _armed =  false
static var _done =  false


static func begin(tree: SceneTree) -> bool:
	if OS.has_feature("mobile"):
		for m in PHONE_MARKS:
			if _has(m) and FileAccess.get_file_as_string(_at(m)).strip_edges().to_int() >= 2:
				failed_before = true
		_phone_drew(tree)
		return false
	if not OS.has_feature("template") or DisplayServer.get_name() == "headless" or BackgroundRun.active():
		return false
	var args =  decide(OS.get_cmdline_args())
	if args.is_empty():
		return false
	push_warning("BootGuard: restarting with %s" % " ".join(PackedStringArray(LEVELS[ran])))
	OS.set_restart_on_exit(true, args)
	tree.quit()
	return true


static func _phone_drew(tree: SceneTree) -> void :
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" or not _has(PHONE_MARKS[0]):
		return
	tree.create_timer(0.5).timeout.connect( func() -> void :
		if Engine.get_frames_drawn() >= 3:
			DirAccess.remove_absolute(_at(PHONE_MARKS[0]))
		else:
			_phone_drew(tree))


static func decide(args: PackedStringArray) -> PackedStringArray:
	_armed = true
	_done = false
	failed_before = false
	var cfg =  ConfigFile.new()
	cfg.load(_at(CFG))
	level = clampi(int(cfg.get_value("boot", "level", 0)), 0, LEVELS.size() - 1)
	if int(cfg.get_value("boot", "v", 0)) < CFG_VERSION:
		cfg.set_value("boot", "v", CFG_VERSION)
		cfg.set_value("boot", "level", 0)
		cfg.set_value("boot", "ran", -1)
		cfg.set_value("boot", "failed", false)
		level = 0
		DirAccess.remove_absolute(_at(MARK))
	var now =  int(Time.get_unix_time_from_system())
	var pending =  int(cfg.get_value("boot", "pending", -1))
	var relaunched =  pending >= 0 and absi(now - int(cfg.get_value("boot", "pending_at", 0))) < RELAUNCH_WINDOW
	cfg.set_value("boot", "pending", -1)
	if _flagged(args) or relaunched:
		ran = _match(args) if _flagged(args) else pending
		failed_before = bool(cfg.get_value("boot", "failed", false))
		cfg.set_value("boot", "ran", ran)
		cfg.save(_at(CFG))
		_put_mark()
		return PackedStringArray()
	var last =  int(cfg.get_value("boot", "ran", -1))
	if _has(MARK):
		failed_before = true
		if last == GL_LEVEL and _has(GL_MARK) and level < GL_LEVEL:
			DirAccess.remove_absolute(_at(GL_MARK))
			_put(GL_FAILED, "1")
		elif last >= 0:
			level = maxi(level, last + 1)
	level = _cap(level)
	var pick =  level
	if _has(GL_MARK) and not _has(GL_FAILED):
		pick = maxi(pick, GL_LEVEL)
	cfg.set_value("boot", "level", level)
	cfg.set_value("boot", "ran", pick)
	cfg.set_value("boot", "failed", failed_before)
	cfg.save(_at(CFG))
	ran = pick
	_put_mark()
	var add =  PackedStringArray(LEVELS[pick])
	if add.is_empty():
		return PackedStringArray()
	cfg.set_value("boot", "pending", pick)
	cfg.set_value("boot", "pending_at", now)
	cfg.save(_at(CFG))
	var out =  PackedStringArray(args)
	out.append_array(add)
	return out


static func armed() -> bool:
	return _armed


static func level_name(l: int) -> String:
	return ["", "安全渲染线程", "D3D12", "OpenGL", "ANGLE"][clampi(l, 0, LEVELS.size() - 1)]


static func expected_ms() -> int:
	var cfg =  ConfigFile.new()
	cfg.load(_at(CFG))
	return int(cfg.get_value("boot", "load_ms", DEFAULT_LOAD_MS))


static func threaded() -> bool:
	return not failed_before and level < VK_TOP


static func done(load_ms: int) -> void :
	if _done:
		return
	_done = true
	if _armed:
		DirAccess.remove_absolute(_at(MARK))
	if BackgroundRun.active() and not _armed:
		return
	var cfg =  ConfigFile.new()
	cfg.load(_at(CFG))
	if load_ms > 0:
		cfg.set_value("boot", "load_ms", load_ms)
	cfg.set_value("boot", "failed", false)
	cfg.save(_at(CFG))


static func closed(waited_ms: int) -> void :
	if _armed and not _done and waited_ms < expected_ms() * 2 + 20000:
		DirAccess.remove_absolute(_at(MARK))


static func reset() -> void :
	var cfg =  ConfigFile.new()
	cfg.load(_at(CFG))
	cfg.set_value("boot", "level", 0)
	cfg.save(_at(CFG))
	level = 0


static func _cap(l: int) -> int:
	var top =  LEVELS.size() - 1 if windows else GL_LEVEL
	l = clampi(l, 0, top)
	if _has(VK_PIN):
		l = mini(l, VK_TOP)
	if l == VK_TOP and not windows and not _has(VK_PIN):
		l = GL_LEVEL
	if l == GL_LEVEL and _has(GL_FAILED):
		l = mini(l + 1, top)
	return l


static func _flagged(args: PackedStringArray) -> bool:
	for a in args:
		if a in FLAGS:
			return true
	return false


static func _match(args: PackedStringArray) -> int:
	var mine =  PackedStringArray()
	var take =  0
	for a in args:
		if take > 0:
			mine.append(a)
			take -= 1
		elif a in FLAGS:
			mine.append(a)
			take = 1
	for i in LEVELS.size():
		if _same(mine, PackedStringArray(LEVELS[i])):
			return i
	return -1


static func _same(a: PackedStringArray, b: PackedStringArray) -> bool:
	if a.size() != b.size():
		return false
	var pairs =  {}
	for i in range(0, a.size() - 1, 2):
		pairs[a[i]] = a[i + 1]
	for i in range(0, b.size() - 1, 2):
		if pairs.get(b[i], "") != b[i + 1]:
			return false
	return true


static func _at(name: String) -> String:
	return dir.path_join(name)


static func _has(name: String) -> bool:
	return FileAccess.file_exists(_at(name))


static func _put_mark() -> void :
	_put(MARK, "%d %d" % [ran, Time.get_unix_time_from_system()])


static func _put(name: String, text: String) -> void :
	var f =  FileAccess.open(_at(name), FileAccess.WRITE)
	if f != null:
		f.store_string(text)
