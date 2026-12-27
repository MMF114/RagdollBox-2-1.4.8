class_name NetMaps
extends RefCounted

const CACHE_DIR =  "user://map_cache"
const KEEP =  40
const CHUNK =  7000
const PACKED_MAX =  32 * 1024 * 1024
const RAW_MAX =  64 * 1024 * 1024
const COVER =  Vector2i(320, 180)
const COVER_QUALITY =  0.8

static var _hashes =  {}
static var _covers =  {}
static var _waiting =  {}
static var _uploaded =  {}


static func pack(map: Dictionary) -> Dictionary:
	var raw =  var_to_bytes(map)
	return {"hash": digest(raw), "raw": raw.size(), "packed": raw.compress(FileAccess.COMPRESSION_ZSTD)}


static func unpack(packed: PackedByteArray, raw_size: int, want: String) -> Variant:
	if raw_size <= 0 or raw_size > RAW_MAX:
		return null
	var raw =  packed.decompress(raw_size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != raw_size or digest(raw) != want:
		return null
	var map: Variant = bytes_to_var(raw)
	return map if map is Dictionary else null


static func digest(raw: PackedByteArray) -> String:
	var ctx =  HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	return ctx.finish().hex_encode().left(32)


static func strip(map: Dictionary) -> Dictionary:
	var m =  map.duplicate()
	m.erase("thumb")
	return m


static func entry_hash(e: Dictionary) -> String:
	var key =  str(e.get("file", "")) + "|" + str(e.get("id", ""))
	if not _hashes.has(key):
		_hashes[key] = MapCatalog.net_hash(e, func(m: Dictionary) -> String: return digest(var_to_bytes(strip(m))))
	return _hashes[key]


static func builtin(id: String) -> bool:
	for e in MapCatalog.BUILTIN:
		if str(e.id) == id:
			return true
	return false


static func local_entry(h: String) -> Dictionary:
	for e in MapCatalog.entries():
		if entry_hash(e) == h:
			return e
	return {}


static func find_local(h: String, id: String) -> Variant:
	var e =  MapCatalog.find(id)
	if not e.is_empty() and entry_hash(e) == h:
		return strip(MapCatalog.read(e))
	var cached: Variant = _read_cache(h)
	if cached != null:
		return cached
	var other =  local_entry(h)
	if not other.is_empty():
		return strip(MapCatalog.read(other))
	return null


static func known(h: String) -> bool:
	return h == "" or (valid_hash(h) and (FileAccess.file_exists(_cache_path(h)) or not local_entry(h).is_empty()))


static func cached_map(h: String) -> Variant:
	return _read_cache(h)


static func valid_hash(h: String) -> bool:
	if h == "":
		return true
	if h.length() != 32:
		return false
	for c in h:
		if not "0123456789abcdef".contains(c):
			return false
	return true


static func _cache_path(h: String) -> String:
	return CACHE_DIR.path_join(h + ".map")


static func _read_cache(h: String) -> Variant:
	if h == "" or not valid_hash(h):
		return null
	var path =  _cache_path(h)
	if not FileAccess.file_exists(path):
		return null
	var f =  FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 4:
		return null
	var raw_size =  f.get_32()
	var packed =  f.get_buffer(f.get_length() - 4)
	f.close()
	var map: Variant = unpack(packed, raw_size, h)
	if map == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return map


static func save_cache(h: String, packed: PackedByteArray, raw_size: int) -> void :
	if h == "" or not valid_hash(h):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	var f =  FileAccess.open(_cache_path(h), FileAccess.WRITE)
	if f == null:
		return
	f.store_32(raw_size)
	f.store_buffer(packed)
	f.close()
	_trim()


static func _trim() -> void :
	var dir =  ProjectSettings.globalize_path(CACHE_DIR)
	var files: Array = []
	for name in DirAccess.get_files_at(dir):
		if name.ends_with(".map"):
			var p =  dir.path_join(name)
			files.append([FileAccess.get_modified_time(p), p])
	if files.size() <= KEEP:
		return
	files.sort_custom( func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	for i in files.size() - KEEP:
		DirAccess.remove_absolute(str(files[i][1]))
		DirAccess.remove_absolute(str(files[i][1]).get_basename() + ".jpg")


static func size_text(bytes: int) -> String:
	if bytes >= 1024 * 1024:
		return "%.1f MB" % (bytes / 1048576.0)
	return "%d KB" % maxi(1, ceili(bytes / 1024.0))


static func cover(h: String, owner: Node, done: Callable) -> void :
	if h == "" or h.length() > 64 or not h.is_valid_hex_number():
		return
	if _covers.has(h):
		if _covers[h] != null:
			done.call(_covers[h])
		return
	var path =  CACHE_DIR.path_join(h + ".jpg")
	if FileAccess.file_exists(path):
		var img =  Image.new()
		if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			_covers[h] = ImageTexture.create_from_image(img)
			done.call(_covers[h])
			return
	if _waiting.has(h):
		(_waiting[h] as Array).append(done)
		return
	if not NetNews.service_on("lobby"):
		return
	_waiting[h] = [done]
	var http =  HTTPRequest.new()
	http.timeout = 8.0
	owner.add_child(http)
	http.request_completed.connect( func(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void :
		http.queue_free()
		var calls: Array = _waiting.get(h, [])
		_waiting.erase(h)
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			if result == HTTPRequest.RESULT_SUCCESS:
				_covers[h] = null
			return
		var img =  Image.new()
		var err =  img.load_png_from_buffer(body) if body.slice(0, 4) == PackedByteArray([137, 80, 78, 71])\
		else img.load_jpg_from_buffer(body)
		if err != OK:
			_covers[h] = null
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
		var jpg =  img.save_jpg_to_buffer(COVER_QUALITY)
		var f =  FileAccess.open(path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(jpg)
		_covers[h] = ImageTexture.create_from_image(img)
		for c in calls:
			if (c as Callable).is_valid():
				(c as Callable).call(_covers[h]))
	if http.request(NetNews.api() + "/rdb2/cover?h=" + h) != OK:
		http.queue_free()
		_waiting.erase(h)


static func upload_cover(owner: Node, h: String, entry: Dictionary, map: Dictionary) -> void :
	if h == "" or _uploaded.has(h):
		return
	_uploaded[h] = true
	var img =  _cover_image(entry)
	if img == null and DisplayServer.get_name() != "headless":
		img = await _plan_image(owner, map)
	if img == null or not is_instance_valid(owner):
		return
	var jpg =  img.save_jpg_to_buffer(COVER_QUALITY)
	var http =  HTTPRequest.new()
	http.timeout = 10.0
	owner.add_child(http)
	http.request_completed.connect( func(_r: int, _c: int, _hd: PackedStringArray, _b: PackedByteArray) -> void :
		http.queue_free())
	if http.request_raw(NetNews.api() + "/rdb2/cover?h=" + h, ["content-type: image/jpeg"], HTTPClient.METHOD_POST, jpg) != OK:
		http.queue_free()


static func _cover_image(entry: Dictionary) -> Image:
	var tex =  MapCatalog.thumbnail(entry) if not entry.is_empty() else null
	if tex == null:
		return null
	var img =  tex.get_image()
	if img == null or img.is_empty():
		return null
	return fit(img)


static func fit(img: Image) -> Image:
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	var k =  maxf(float(COVER.x) / img.get_width(), float(COVER.y) / img.get_height())
	var w =  maxi(COVER.x, roundi(img.get_width() * k))
	var hh =  maxi(COVER.y, roundi(img.get_height() * k))
	img.resize(w, hh, Image.INTERPOLATE_BILINEAR)
	return img.get_region(Rect2i((w - COVER.x) / 2, (hh - COVER.y) / 2, COVER.x, COVER.y))


static func _plan_image(owner: Node, map: Dictionary) -> Image:
	var vp =  SubViewport.new()
	vp.size = COVER
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bg =  ColorRect.new()
	bg.color = Color(0.05, 0.055, 0.065)
	bg.size = Vector2(COVER)
	vp.add_child(bg)
	var plan =  MapPlan.new()
	plan.size = Vector2(COVER)
	vp.add_child(plan)
	plan.map = map
	owner.add_child(vp)
	for i in 3:
		await owner.get_tree().process_frame
		if not is_instance_valid(vp):
			return null
	var img =  vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGB8)
	return img
