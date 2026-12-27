class_name Native

const BUNDLED =  "res://native/bundled/rdb2_native.dll"
const UNPACK_DIR =  "user://native"

static var on =  OS.get_environment("RDB2_NATIVE") != "0"
static var bundled =  _load_bundled() if on else ""
static var motor =  OS.get_environment("RDB2_MOTOR") != "0"
static var blood_grid =  on and OS.get_environment("RDB2_BLOODGRID") != "0"
static var drops =  on and OS.get_environment("RDB2_DROPS") != "0"
static var runs =  on and OS.get_environment("RDB2_RUNS") != "0"
static var runs_core =  runs and OS.get_environment("RDB2_RUNSCORE") != "0"
static var puddle_core =  blood_grid and OS.get_environment("RDB2_PUDDLECORE") != "0"
static var puddle_timed =  OS.get_environment("RDB2_PUDDLE_TIMED") != "0"
static var land_core =  blood_grid and OS.get_environment("RDB2_LANDCORE") != "0"
static var voxels =  on and OS.get_environment("RDB2_VOXELS") != "0"
static var net =  on and OS.get_environment("RDB2_NET") != "0"
static var pose =  on and OS.get_environment("RDB2_POSE") != "0"
static var nav_fast =  on and OS.get_environment("RDB2_NAVFAST") != "0"
static var rag2 =  on and OS.get_environment("RDB2_RAG2") != "0" and ClassDB.class_has_method(&"RagdollCore", &"close")


static func make(cls: StringName) -> Object:
	if not on or not ClassDB.class_exists(cls):
		return null
	return ClassDB.instantiate(cls)


static func _load_bundled() -> String:
	if OS.get_name() != "Windows" or not OS.has_feature("template"):
		return ""
	if ClassDB.class_exists(&"LuaVM") or not FileAccess.file_exists(BUNDLED):
		return ""
	var tag =  FileAccess.get_md5(BUNDLED).left(12)
	if tag == "":
		return ""
	DirAccess.make_dir_recursive_absolute(UNPACK_DIR)
	var lib =  UNPACK_DIR.path_join("rdb2_native_%s.dll" % tag)
	var cfg =  UNPACK_DIR.path_join("rdb2_native_%s.gdextension" % tag)
	if FileAccess.get_md5(lib).left(12) != tag:
		var f =  FileAccess.open(lib, FileAccess.WRITE)
		if f == null:
			push_warning("native: cannot write %s (%s)" % [lib, error_string(FileAccess.get_open_error())])
			return ""
		f.store_buffer(FileAccess.get_file_as_bytes(BUNDLED))
		f.close()
	var c =  FileAccess.open(cfg, FileAccess.WRITE)
	if c == null:
		push_warning("native: cannot write %s" % cfg)
		return ""
	c.store_string("[configuration]\n\nentry_symbol = \"rdb2_native_init\"\ncompatibility_minimum = \"4.7\"\nreloadable = false\n\n[libraries]\n\nwindows = \"%s\"\n" % lib.get_file())
	c.close()
	var status =  GDExtensionManager.load_extension(cfg)
	if status != GDExtensionManager.LOAD_STATUS_OK and status != GDExtensionManager.LOAD_STATUS_ALREADY_LOADED:
		push_warning("native: load_extension %s failed (%d)" % [cfg, status])
		return ""
	if not ClassDB.class_exists(&"LuaVM"):
		push_warning("native: %s loaded without its classes" % lib)
		return ""
	for old in DirAccess.get_files_at(UNPACK_DIR):
		if old.begins_with("rdb2_native_") and not old.contains(tag):
			DirAccess.remove_absolute(UNPACK_DIR.path_join(old))
	return lib
