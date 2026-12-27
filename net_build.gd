@tool
class_name NetBuild
extends RefCounted

const STAMP =  "res://build_id.txt"
const ROOT =  "res://scripts"

static var _id =  -1


static func id() -> int:
	if _id >= 0:
		return _id
	if FileAccess.file_exists(STAMP):
		_id = FileAccess.get_file_as_string(STAMP).strip_edges().to_int()
	if _id <= 0:
		_id = compute()
	return _id


static func label() -> String:
	return "%d.%07X" % [Net.PROTOCOL, id()]


static func compute() -> int:
	var files =  PackedStringArray()
	_walk(ROOT, files)
	if files.is_empty():
		return Net.PROTOCOL
	files.sort()
	var ctx =  HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(str(Net.PROTOCOL).to_utf8_buffer())
	for f in files:
		ctx.update(f.to_utf8_buffer())
		ctx.update(FileAccess.get_file_as_string(f).replace("\r\n", "\n").to_utf8_buffer())
	var h =  ctx.finish()
	return maxi(((h[0] << 22) | (h[1] << 14) | (h[2] << 6) | (h[3] >> 2)) & 1073741823, 1)


static func _walk(dir: String, out: PackedStringArray) -> void :
	var d =  DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		_walk(dir.path_join(sub), out)
