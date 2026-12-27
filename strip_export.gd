@tool
extends EditorExportPlugin

const NOTE_KEYS =  ["note", "notes", "_note", "_notes", "comment", "comments", "_comment", "_comments", "remark", "remarks"]
const NEVER_SHIP =  ["res://_video/"]

var stripped_shaders =  0
var stripped_json =  0
var left_out =  0


func _get_name() -> String:
	return "RDB2StripComments"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void :
	stripped_shaders = 0
	stripped_json = 0
	left_out = 0


func _export_end() -> void :
	print("RDB2 stripped comments: %d shaders, %d json; left out %d files" % [stripped_shaders, stripped_json, left_out])


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void :
	for dir: String in NEVER_SHIP:
		if path.begins_with(dir):
			skip()
			left_out += 1
			return
	var ext =  path.get_extension().to_lower()
	if ext == "gdshader" or ext == "gdshaderinc":
		var src =  FileAccess.get_file_as_string(path)
		var out =  strip_c(src)
		if out != src:
			skip()
			add_file(path, out.to_utf8_buffer(), false)
			stripped_shaders += 1
	elif ext == "json":
		var text =  FileAccess.get_file_as_string(path)
		if not has_note_key(text):
			return
		var data: Variant = JSON.parse_string(text)
		if data == null or not drop_notes(data):
			return
		skip()
		add_file(path, JSON.stringify(data, "", false, true).to_utf8_buffer(), false)
		stripped_json += 1


static func has_note_key(text: String) -> bool:
	for k: String in NOTE_KEYS:
		if text.contains("\"%s\"" % k):
			return true
	return false


static func drop_notes(v: Variant) -> bool:
	var hit =  false
	if v is Dictionary:
		var d: Dictionary = v
		for k in d.keys():
			var val: Variant = d[k]
			if k is String and String(k).to_lower() in NOTE_KEYS and _is_text(val):
				d.erase(k)
				hit = true
			elif drop_notes(val):
				hit = true
	elif v is Array:
		for item: Variant in v:
			if drop_notes(item):
				hit = true
	return hit


static func _is_text(v: Variant) -> bool:
	if v is String:
		return true
	if v is Array:
		for item: Variant in v:
			if not item is String:
				return false
		return true
	return false


static func strip_c(src: String) -> String:
	var parts =  PackedStringArray()
	var n =  src.length()
	var i =  0
	var keep =  0
	while i < n:
		var ch =  src[i]
		if ch == "\"":
			var q =  src.find("\"", i + 1)
			var nl =  src.find("\n", i + 1)
			i = n if q < 0 else (q + 1 if nl < 0 or q < nl else nl)
			continue
		if ch == "/" and i + 1 < n and src[i + 1] == "/":
			parts.append(src.substr(keep, i - keep))
			var e =  src.find("\n", i)
			i = n if e < 0 else e
			keep = i
			continue
		if ch == "/" and i + 1 < n and src[i + 1] == "*":
			parts.append(src.substr(keep, i - keep))
			var e =  src.find("*/", i + 2)
			var stop =  n if e < 0 else e + 2
			var lines =  src.substr(i, stop - i).count("\n")
			parts.append("\n".repeat(lines) if lines > 0 else " ")
			i = stop
			keep = i
			continue
		i += 1
	parts.append(src.substr(keep))
	return "".join(parts)
