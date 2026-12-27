@tool
extends EditorExportPlugin


func _get_name() -> String:
	return "RDB2NativeBundle"


func _export_begin(features: PackedStringArray, is_debug: bool, _path: String, _flags: int) -> void :
	if not features.has("windows"):
		return
	var arch =  "x86_32" if features.has("x86_32") else "x86_64"
	var lib =  "res://native/bin/rdb2_native.windows.template_%s.%s.dll" % ["debug" if is_debug else "release", arch]
	if not FileAccess.file_exists(lib):
		push_error("RDB2 native bundle: %s missing, this exe will run without C++ (no Lua mods, slow gore)" % lib)
		return
	var bytes =  FileAccess.get_file_as_bytes(lib)
	add_file(Native.BUNDLED, bytes, false)
	print("RDB2 native bundled %s (%d bytes)" % [lib.get_file(), bytes.size()])
