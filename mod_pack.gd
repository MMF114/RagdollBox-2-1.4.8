class_name ModPack
extends RefCounted

var id =  ""
var name =  ""
var version =  ""
var author =  ""
var description =  ""
var api =  0
var dir =  ""
var enabled =  true
var slug =  ""
var thumb =  ""
var manifest =  {}
var parent =  ""
var depth =  0
var blocked =  ""
var layers: Array = []
var errors =  PackedStringArray()
var warnings =  PackedStringArray()
var content_summary =  {}


func path(rel: String) -> String:
	var clean =  rel.strip_edges().replace("\\", "/")
	if clean == "" or clean.begins_with("/") or clean.contains(":") or clean.split("/").has(".."):
		return ""
	var own =  dir.path_join(clean)
	if layers.is_empty() or FileAccess.file_exists(own.get_slice("?", 0)):
		return own
	for l: Variant in layers:
		var f: String = (l as ModPack).dir.path_join(clean)
		if FileAccess.file_exists(f.get_slice("?", 0)):
			return f
	return own


func error(text: String) -> void :
	errors.append(text)
	push_warning("Mod %s: %s" % [id, text])


func warn(text: String) -> void :
	warnings.append(text)


func ok() -> bool:
	return errors.is_empty()


func label() -> String:
	var n: Variant = manifest.get("name", name)
	var t =  ModContent.text(n) if n is Dictionary else str(n)
	return t if t != "" else id
