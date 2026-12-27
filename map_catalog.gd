










class_name MapCatalog
extends RefCounted

const TEST =  "test"
const USER_DIR =  "user://maps"
const CFG =  "user://map.cfg"
const THUMBS =  "res://resources/maps/thumbs/"

const BUILTIN =  [
	{"id": "town", "name": "小镇", "file": "res://resources/maps/town.rbmap", 
		"desc": "围墙圈起的小镇。砖铺主街东西贯穿，两侧是成排的平房和小院，东头的大门通往镇外的公路。"}, 
	{"id": "mall", "name": "商场", "file": "res://resources/maps/mall.rbmap", 
		"desc": "两层的购物中心。东西两端是超市和百货，中庭玻璃天窗下有喷泉，北面是停车场，南面是后勤通道和卸货场。"}, 
	{"id": "proto", "name": "原型竞技场", "file": "res://resources/maps/proto.rbmap", 
		"desc": "低多边形的原型竞技场。两队出生区在东西两端，北面是绕着碉堡的室外长线，中路两道坡上中央高台，南面是隔成小房间的厂房。"}, 
	{"id": "meadow", "name": "草地", "file": "res://resources/maps/meadow.rbmap", 
		"desc": "开阔的草原，一条土路和一段木栅栏穿过其间，四周散落着树木、灌木和岩石。"}, 
	{"id": "default", "name": "中央", "file": "res://resources/maps/default.rbmap", 
		"desc": "围墙环绕的场地，中间是一座可以沿坡道登顶的高塔，旁边有几间小屋，外圈一条环形道路。"}, 
]
const EXTENSIONS =  ["rbmap", "json"]
const NAME_MAX =  40
const FALLBACK =  "default"
const EDITOR_DEFAULT_NAME =  "自定义地图"
const CARD_DIR =  "user://map_cache/catalog"
const CARD_VERSION =  1

static var selected =  ""
static var _data =  {}
static var _loaded_choice =  false
static var _cards =  {}
static var _fresh =  {}
static var _files =  PackedStringArray()
static var _files_ok =  false



static func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in BUILTIN:
		var d: Dictionary = (e as Dictionary).duplicate()
		d.builtin = true
		d.thumb = THUMBS + "%s.png" % d.id
		out.append(d)
	for path in _user_files():
		var d =  {"id": "user:" + path.get_file(), "file": path, "builtin": false, 
			"name": path.get_file().get_basename(), "thumb": ""}
		var card =  _card(d)
		if not bool(card.get("ok", false)):
			continue
		var n =  str(card.get("name", ""))
		if n != "" and n != EDITOR_DEFAULT_NAME:
			d.name = n.left(NAME_MAX)
		var ws =  Workshop.by_file(path.get_file())
		if not ws.is_empty():
			d.workshop = str(ws.get("slug", ""))
			var t =  str(ws.get("title", "")).strip_edges()
			if t != "":
				d.name = t.left(NAME_MAX)
		out.append(d)
	return out


static func description(entry: Dictionary) -> String:
	if bool(entry.get("builtin", false)):
		return Lang.t(str(entry.get("desc", "")))
	if entry.has("workshop"):
		var ws =  Workshop.by_file(str(entry.get("file", "")).get_file())
		var summary =  str(ws.get("summary", "")).strip_edges()
		if summary != "":
			return summary
	return str(_card(entry).get("desc", ""))


static func plan(entry: Dictionary) -> Dictionary:
	var c =  _card(entry)
	return c.get("plan", {}) if c.get("plan") is Dictionary else {}


static func summary(entry: Dictionary) -> Dictionary:
	var c =  _card(entry)
	return c.sum if c.get("sum") is Dictionary else MapBuilder.summarize({})


static func net_hash(entry: Dictionary, make: Callable) -> String:
	var c =  _card(entry)
	if c.is_empty():
		return str(make.call(read(entry)))
	if not c.has("hash"):
		c.hash = str(make.call(read(entry)))
		_save_card(str(entry.get("file", "")), c)
	return str(c.hash)


static func _card(entry: Dictionary) -> Dictionary:
	var path =  str(entry.get("file", ""))
	if path == "":
		return {}
	var have: Dictionary = _cards.get(path, {})
	if _fresh.has(path) and not have.is_empty():
		return have
	var st =  [FileAccess.get_modified_time(path), FileAccess.get_size(path)]
	_fresh[path] = true
	if not have.is_empty() and have.get("stamp") == st:
		return have
	var disk =  _card_file(path)
	if disk != "" and FileAccess.file_exists(disk):
		var v: Variant = bytes_to_var(FileAccess.get_file_as_bytes(disk))
		if v is Dictionary and int((v as Dictionary).get("v", 0)) == CARD_VERSION\
		and str((v as Dictionary).get("engine", "")) == _engine() and (v as Dictionary).get("stamp") == st:
			_cards[path] = v
			return v
	var map =  read(entry)
	var sum =  MapBuilder.summarize(map)
	var desc =  ""
	for k in ["description", "summary", "desc"]:
		desc = str(map.get(k, "")).strip_edges()
		if desc != "":
			break
	var card =  {"v": CARD_VERSION, "engine": _engine(), "stamp": st, "ok": not map.is_empty(), 
		"name": str(map.get("name", "")).strip_edges(), "desc": desc, "sum": sum, 
		"plan": MapPlan.plan_of(map, sum), "thumb": _thumb_bytes(map)}
	_cards[path] = card
	_save_card(path, card)
	_trim(path)
	return card


static func _card_file(path: String) -> String:
	return CARD_DIR.path_join(path.md5_text() + ".bin") if path.begins_with(USER_DIR) else ""


static func _save_card(path: String, card: Dictionary) -> void :
	var disk =  _card_file(path)
	if disk == "":
		return
	DirAccess.make_dir_recursive_absolute(CARD_DIR)
	var f =  FileAccess.open(disk, FileAccess.WRITE)
	if f != null:
		f.store_buffer(var_to_bytes(card))


static func _trim(path: String) -> void :
	if path.begins_with(USER_DIR):
		_data.erase(path)


static func _engine() -> String:
	return str(Engine.get_version_info().get("string", ""))


static func _thumb_bytes(map: Dictionary) -> Dictionary:
	var url =  str(map.get("thumb", ""))
	var comma =  url.find(",")
	if not url.begins_with("data:image/") or comma < 0:
		return {}
	var head =  url.left(comma)
	return {"jpg": head.contains("jpeg") or head.contains("jpg"), "bytes": Marshalls.base64_to_raw(url.substr(comma + 1))}


static func kind_name(entry: Dictionary) -> String:
	if bool(entry.get("builtin", false)):
		return "内置"
	return "工坊" if entry.has("workshop") else "自定义"


static func find(id: String) -> Dictionary:
	if id.begins_with("res://") and FileAccess.file_exists(id):
		return {"id": id, "file": id, "builtin": false, "name": id.get_file().get_basename(), "thumb": ""}
	if id == TEST:
		return {"id": TEST, "name": "测试场", "builtin": true, "thumb": ""}
	for e in entries():
		if e.id == id:
			return e
	return {}




static func current() -> Dictionary:
	if selected == "" and not _loaded_choice:
		_loaded_choice = true
		var cfg =  ConfigFile.new()
		if cfg.load(CFG) == OK:
			selected = str(cfg.get_value("map", "id", ""))
			if selected == TEST or find(selected).is_empty():
				selected = ""
	var e =  find(selected) if selected != "" else {}
	return e if not e.is_empty() else find(FALLBACK)


static func choose(id: String) -> void :
	selected = id
	var cfg =  ConfigFile.new()
	cfg.set_value("map", "id", id)
	cfg.save(CFG)




static func read(entry: Dictionary) -> Dictionary:
	var path =  str(entry.get("file", ""))
	if path == "":
		return {}
	if _data.has(path):
		return _data[path]
	var map =  parse(FileAccess.get_file_as_string(path))
	if map.is_empty():
		push_warning("MapCatalog: %s is not a RagdollBox map" % path)
	_data[path] = map
	return map





static func thumbnail(entry: Dictionary) -> Texture2D:
	var path =  str(entry.get("thumb", ""))
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	var shot: Dictionary = _card(entry).get("thumb", {})
	var bytes: PackedByteArray = shot.get("bytes", PackedByteArray())
	if bytes.is_empty():
		return null
	var key =  "thumb|" + str(entry.get("file", ""))
	if _data.has(key):
		return _data[key]
	var img =  Image.new()
	var err =  img.load_jpg_from_buffer(bytes) if bool(shot.get("jpg", false)) else img.load_png_from_buffer(bytes)
	var t: Texture2D = ImageTexture.create_from_image(img) if err == OK else null
	_data[key] = t
	return t



static func user_dir() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(USER_DIR))
	return ProjectSettings.globalize_path(USER_DIR)



static func refresh() -> void :
	_fresh.clear()
	_files_ok = false
	for k in _data.keys():
		if str(k).contains(USER_DIR):
			_data.erase(k)


static func parse(text: String) -> Dictionary:
	var parsed = JSON.parse_string(text) if text != "" else null
	if parsed is Dictionary and str(parsed.get("format", "")) == "RagdollBoxMap" and (parsed.get("objects") is Array or parsed.get("props") is Array):
		return parsed
	return {}


static func import_file(path: String) -> Dictionary:
	var source =  source_name(path)
	var shown =  source if source != "" else path.uri_decode().get_file()
	var text =  FileAccess.get_file_as_string(path)
	if text == "":
		return {"error": Lang.t("无法读取 %s") % shown}
	var map =  parse(text)
	if map.is_empty():
		return {"error": Lang.t("%s 不是 RagdollBox 地图") % shown}
	var dir =  user_dir()
	var stem =  _file_stem(source, map)
	var target =  dir.path_join(stem + ".rbmap")
	var n =  2
	while FileAccess.file_exists(target):
		if FileAccess.get_file_as_string(target) == text:
			refresh()
			return {"id": "user:" + target.get_file(), "name": stem, "same": true}
		target = dir.path_join("%s (%d).rbmap" % [stem, n])
		n += 1
	var f =  FileAccess.open(target, FileAccess.WRITE)
	if f == null:
		return {"error": Lang.t("无法写入地图文件夹 (%d)") % FileAccess.get_open_error()}
	f.store_string(text)
	f.close()
	refresh()
	return {"id": "user:" + target.get_file(), "name": stem}


static func source_name(path: String) -> String:
	if not path.begins_with("content://"):
		return path.get_file()
	var name =  path.uri_decode().get_file()
	name = name.substr(name.rfind(":") + 1)
	return name if name.contains(".") else ""


static func _file_stem(path: String, map: Dictionary) -> String:
	var stem =  path.get_file()
	for ext in EXTENSIONS:
		if stem.to_lower().ends_with("." + ext):
			stem = stem.substr(0, stem.length() - ext.length() - 1)
	stem = stem.replace(".rbmap", "").strip_edges()
	var own =  str(map.get("name", "")).strip_edges()
	if (stem == "" or stem.begins_with("custom-map")) and own != "" and own != EDITOR_DEFAULT_NAME:
		stem = own
	for c in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
		stem = stem.replace(c, "_")
	return stem.left(NAME_MAX) if stem != "" else "map"


static func _user_files() -> PackedStringArray:
	if _files_ok:
		return _files
	var out =  PackedStringArray()
	var dir =  DirAccess.open(USER_DIR)
	if dir != null:
		for f in dir.get_files():
			if EXTENSIONS.has(f.get_extension().to_lower()):
				out.append(USER_DIR + "/" + f)
		out.sort()
	_files = out
	_files_ok = true
	return out
