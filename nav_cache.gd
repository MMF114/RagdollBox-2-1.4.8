class_name NavCache
extends RefCounted

const VERSION =  1
const DIR =  "user://navcache/"
const SHIPPED =  "res://resources/nav/"
const EXT =  ".nav"
const KEEP =  48
const SAVE_EVERY =  20.0
const FILL_JOBS =  1
const FILL_MAX =  16384

enum Mode{OFF, SHIPPED_ONLY, FULL, BUILD}

static var mode =  -1
static var fast_fill =  false


static func get_mode() -> int:
	if mode < 0:
		var env =  OS.get_environment("RDB2_NAV_CACHE")
		if env == "0":
			mode = Mode.OFF
		elif env == "1":
			mode = Mode.FULL
		elif env == "build":
			mode = Mode.BUILD
		else:
			mode = Mode.SHIPPED_ONLY if BackgroundRun.active() else Mode.FULL
	return mode


static func writes() -> bool:
	return get_mode() == Mode.FULL or get_mode() == Mode.BUILD


static func key_of(geo: PackedByteArray, extra: Array) -> String:
	var ctx =  HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(geo)
	ctx.update(var_to_bytes(extra))
	return ctx.finish().hex_encode().substr(0, 32)


static func geo_digest(v: PackedFloat32Array, idx: PackedInt32Array) -> PackedByteArray:
	var ctx =  HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(v.to_byte_array())
	ctx.update(idx.to_byte_array())
	return ctx.finish()


static func path_for(key: String) -> String:
	return (SHIPPED if get_mode() == Mode.BUILD else DIR) + key + EXT


static func read(key: String, out: Dictionary) -> void :
	var dirs: Array = [SHIPPED, DIR] if get_mode() == Mode.FULL else [SHIPPED]
	for dir in dirs:
		var path: String = str(dir) + key + EXT
		if not FileAccess.file_exists(path):
			continue
		var f =  FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if f == null:
			continue
		var raw: Variant = f.get_var()
		f.close()
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw
		if int(d.get("v", -1)) != VERSION or str(d.get("key", "")) != key:
			continue
		out.tiles = d.get("tiles", {})
		out.flips = d.get("flips", PackedInt32Array())
		out.path = path
		return


static func mesh(verts: PackedVector3Array, polys: Array) -> NavigationMesh:
	var nm =  NavWorld.new_mesh()
	nm.set_vertices(verts)
	nm.set("polygons", polys)
	return nm


static func write(path: String, data: Dictionary) -> void :
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp =  path + ".tmp"
	var f =  FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_var(data)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	DirAccess.rename_absolute(tmp, path)
	if path.begins_with(DIR):
		_prune()


static func _prune() -> void :
	var files: Array = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(EXT):
			files.append([FileAccess.get_modified_time(DIR + f), DIR + f])
	if files.size() <= KEEP:
		return
	files.sort_custom( func(a, b): return int(a[0]) > int(b[0]))
	for i in range(KEEP, files.size()):
		DirAccess.remove_absolute(str(files[i][1]))
