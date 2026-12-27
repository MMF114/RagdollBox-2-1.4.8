@tool
extends EditorExportPlugin


func _get_name() -> String:
	return "RDB2BuildStamp"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void :
	var id =  NetBuild.compute()
	var keep =  OS.get_environment("RDB2_KEEP_BUILD_ID").to_int()
	if keep > 0:
		print("RDB2 computed id %d, kept as %d" % [id, keep])
		id = keep
	add_file(NetBuild.STAMP, str(id).to_utf8_buffer(), false)
	print("RDB2 build id %d" % id)
