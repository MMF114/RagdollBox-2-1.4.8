class_name Workshop
extends RefCounted

const SITE =  "https://mods.riftcrown.com"
const INDEX =  "user://workshop/installed.json"
const IMG_DIR =  "user://workshop/img"
const TIMEOUT =  15.0
const DL_DIR =  "user://workshop/dl"
const DL_STALL =  30.0
const DL_CHUNK =  4 << 20
const IMG_MAX_BYTES =  8 * 1024 * 1024
const IMG_CACHE_MAX =  64 * 1024 * 1024
const IMG_EDGE =  960
const IMG_JOBS =  4
const TAGS =  ["竞技", "生存", "搞怪", "剧情", "跑酷", "射击场", "城市", "室内", "大型", "小型"]
const MOD_TAGS =  ["武器", "道具", "玩法", "特效", "界面", "NPC", "外观", "载具", "工具", "整合"]
const SORTS =  ["hot", "new", "downloads"]

static var _index =  {}
static var _parts =  {}
static var _index_read =  false
static var _textures =  {}
static var _waiting =  {}
static var _queue: Array = []
static var _jobs =  0


static func site() -> String:
	var env =  OS.get_environment("RDB2_WORKSHOP").strip_edges()
	return (env if env != "" else SITE).trim_suffix("/")


static func _fetch(owner: Node, path: String, timeout: float, limit: int, cb: Callable, auth =  false) -> HTTPRequest:
	var h =  HTTPRequest.new()
	h.timeout = timeout
	h.download_chunk_size = 1 << 20
	h.body_size_limit = limit
	owner.add_child(h)
	h.request_completed.connect( func(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void :
		h.queue_free()
		cb.call(result == HTTPRequest.RESULT_SUCCESS and code == 200, body, code))
	if h.request(site() + path, WorkshopSocial.headers() if auth else PackedStringArray()) != OK:
		h.queue_free()
		cb.call(false, PackedByteArray(), 0)
		return null
	return h


static func download(owner: Node, slug: String, cb: Callable) -> HTTPRequest:
	DirAccess.make_dir_recursive_absolute(DL_DIR)
	_sweep_parts()
	var file =  DL_DIR.path_join("%s.part" % slug.validate_filename())
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	var h =  HTTPRequest.new()
	h.timeout = 0.0
	h.download_chunk_size = DL_CHUNK
	h.body_size_limit = -1
	h.download_file = file
	owner.add_child(h)
	_parts[file] = h
	var state =  {"got": -1, "idle": 0.0, "done": false, "tick": Time.get_ticks_msec()}
	var watch =  Timer.new()
	var finish =  func(ok: bool, code: int) -> void :
		if bool(state.done):
			return
		state.done = true
		watch.stop()
		if ok:
			cb.call(true, file, code, h)
			return
		_parts.erase(file)
		h.queue_free()
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
		cb.call(false, file, code, null)
	watch.wait_time = 1.0
	h.add_child(watch)
	watch.timeout.connect( func() -> void :
		var now =  Time.get_ticks_msec()
		var step =  minf((now - int(state.tick)) / 1000.0, 2.0)
		state.tick = now
		var got =  h.get_downloaded_bytes()
		if got != int(state.got):
			state.got = got
			state.idle = 0.0
			return
		state.idle = float(state.idle) + step
		if float(state.idle) >= DL_STALL:
			h.cancel_request()
			finish.call(false, -1))
	h.request_completed.connect( func(result: int, code: int, _hd: PackedStringArray, _body: PackedByteArray) -> void :
		finish.call(result == HTTPRequest.RESULT_SUCCESS and code == 200, code))
	if h.request(site() + "/d/" + slug.uri_encode()) != OK:
		finish.call(false, 0)
		return null
	watch.start()
	return h


static func download_error(code: int) -> String:
	if code == -1:
		return Lang.t("下载中断：%d 秒没有收到数据") % int(DL_STALL)
	return Lang.t("下载失败 (%d)") % code if code > 0 else Lang.t("无法连接创意工坊")


static func release(req: HTTPRequest, part: String) -> void :
	if FileAccess.file_exists(part):
		DirAccess.remove_absolute(part)
	_parts.erase(part)
	if is_instance_valid(req):
		req.queue_free()


static func _sweep_parts() -> void :
	for name in DirAccess.get_files_at(DL_DIR):
		var path =  DL_DIR.path_join(name)
		if is_instance_valid(_parts.get(path)):
			continue
		_parts.erase(path)
		DirAccess.remove_absolute(path)


static func _json(owner: Node, path: String, cb: Callable) -> HTTPRequest:
	return _fetch(owner, path, TIMEOUT, 4 * 1024 * 1024, func(ok: bool, body: PackedByteArray, _code: int) -> void :
		var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if ok else null
		cb.call(data if data is Dictionary and bool((data as Dictionary).get("ok", false)) else {}), true)


static func list(owner: Node, sort: String, query: String, tag: String, page: int, cb: Callable, kind =  "map") -> HTTPRequest:
	var path =  "/api/mods?sort=%s&page=%d&kind=%s" % [sort.uri_encode(), page, kind]
	if query != "":
		path += "&q=" + query.uri_encode()
	if tag != "":
		path += "&tag=" + tag.uri_encode()
	return _json(owner, path, func(data: Dictionary) -> void :
		cb.call(data if data.get("mods") is Array else {}))


static func detail(owner: Node, slug: String, cb: Callable) -> HTTPRequest:
	return _json(owner, "/api/mod?slug=" + slug.uri_encode(), func(data: Dictionary) -> void :
		cb.call(data.mod if data.get("mod") is Dictionary else {}))


static func install(owner: Node, mod: Dictionary, cb: Callable) -> HTTPRequest:
	var slug =  str(mod.get("slug", ""))
	return download(owner, slug, func(ok: bool, part: String, code: int, req: HTTPRequest) -> void :
		if not ok:
			cb.call({"error": download_error(code)})
			return
		var task =  [-1]
		task[0] = WorkerThreadPool.add_task( func() -> void :
			var good =  not MapCatalog.parse(FileAccess.get_file_as_string(part)).is_empty()
			( func() -> void :
				WorkerThreadPool.wait_for_task_completion(task[0])
				var r =  _save(mod, part) if good else {"error": Lang.t("%s 不是 RagdollBox 地图") % str(mod.get("title", "")).strip_edges()}
				release(req, part)
				if is_instance_valid(owner):
					cb.call(r)).call_deferred(), true))


static func _save(mod: Dictionary, part: String) -> Dictionary:
	var title =  str(mod.get("title", "")).strip_edges()
	_read_index()
	var slug =  str(mod.slug)
	var old: Dictionary = _index.get(slug, {})
	var dir =  MapCatalog.user_dir()
	var file =  str(old.get("file", ""))
	if file == "" or not FileAccess.file_exists(dir.path_join(file)):
		file = _free_name(dir, _stem(title))
	var target =  dir.path_join(file)
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)
	var err =  DirAccess.rename_absolute(ProjectSettings.globalize_path(part), target)
	if err != OK:
		err = DirAccess.copy_absolute(ProjectSettings.globalize_path(part), target)
	if err != OK:
		return {"error": Lang.t("无法写入地图文件夹 (%d)") % err}
	_index[slug] = {
		"file": file, 
		"slug": slug, 
		"title": title, 
		"author": str(mod.get("author", "")), 
		"version": int(mod.get("version", 1)), 
		"summary": str(mod.get("summary", "")), 
		"tags": mod.get("tags", []) if mod.get("tags") is Array else [], 
		"cover": str(mod.get("cover", "")), 
		"thumb": str(mod.get("thumb", "")), 
		"objects": int(mod.get("objects", 0)), 
		"size": int(mod.get("size", 0)), 
		"at": int(Time.get_unix_time_from_system()), 
	}
	_write_index()
	MapCatalog.refresh()
	return {"id": "user:" + file, "name": title, "slug": slug}


static func install_mod(owner: Node, mod: Dictionary, cb: Callable, replace =  false) -> HTTPRequest:
	var slug =  str(mod.get("slug", ""))
	var id =  str(mod.get("modId", ""))
	_read_index()
	var dir =  Mods.root().path_join(id)
	if id == "" or (DirAccess.dir_exists_absolute(dir) and not replace and _owner_of(id) == ""):
		cb.call({"error": Lang.t("已存在名为「%s」的模组（非创意工坊安装），请先重命名或删除") % id})
		return null
	return download(owner, slug, func(ok: bool, part: String, code: int, req: HTTPRequest) -> void :
		if not ok:
			cb.call({"error": download_error(code)})
			return
		ModSync.install_zip_async(id, str(mod.get("hash", "")), part, dir, func(err: String) -> void :
			release(req, part)
			if err == "":
				_record_mod(mod)
				Mods.refresh()
			if is_instance_valid(owner):
				cb.call({"error": err} if err != "" else {"name": str(mod.get("title", id)), "slug": slug})))


static func pack_ids(pack: Dictionary) -> PackedStringArray:
	var out =  PackedStringArray()
	var raw: Variant = pack.get("packMods", pack.get("mods", []))
	for x: Variant in (raw as Array) if raw is Array else []:
		if str(x) != "" and not out.has(str(x)):
			out.append(str(x))
	return out


static func install_pack(owner: Node, pack: Dictionary, cb: Callable) -> HTTPRequest:
	var ids =  pack_ids(pack)
	if ids.is_empty():
		cb.call({"error": Lang.t("整合包里没有模组")})
		return null
	return _json(owner, "/api/mods/resolve?ids=" + ",".join(ids).uri_encode(), func(data: Dictionary) -> void :
		var found: Dictionary = data.get("mods", {}) if data.get("mods") is Dictionary else {}
		var rows: Array = []
		for id in ids:
			if not found.has(id) or not found[id] is Dictionary:
				cb.call({"error": Lang.t("整合包里的模组「%s」在创意工坊中不存在") % id})
				return
			rows.append(found[id])
		_pack_step(owner, pack, rows, 0, cb))


static func _pack_step(owner: Node, pack: Dictionary, rows: Array, i: int, cb: Callable) -> void :
	if i >= rows.size():
		_record_pack(pack)
		Mods.refresh()
		cb.call({"name": str(pack.get("title", "")), "slug": str(pack.get("slug", ""))})
		return
	var m: Dictionary = (rows[i] as Dictionary).duplicate()
	m.kind = "mod"
	var p =  local_mod(m)
	if p != null and ModSync.content_hash(p.dir) == str(m.get("hash", "")):
		if installed(str(m.get("slug", ""))).is_empty():
			_record_mod(m)
		_pack_step(owner, pack, rows, i + 1, cb)
		return
	var owned =  _owner_of(str(m.get("modId", ""))) != ""
	if p != null and not owned:
		cb.call({"error": Lang.t("已存在名为「%s」的模组（非创意工坊安装），请先重命名或删除") % str(m.get("modId", ""))})
		return
	install_mod(owner, m, func(r: Dictionary) -> void :
		if r.has("error"):
			cb.call(r)
			return
		_pack_step(owner, pack, rows, i + 1, cb), owned)


static func _record_pack(pack: Dictionary) -> void :
	_read_index()
	var slug =  str(pack.get("slug", ""))
	_index[slug] = {"kind": "pack", "slug": slug, "title": str(pack.get("title", "")), "author": str(pack.get("author", "")), 
		"version": int(pack.get("version", 1)), "mods": Array(pack_ids(pack)), "summary": str(pack.get("summary", "")), 
		"cover": str(pack.get("cover", "")), "thumb": str(pack.get("thumb", "")), "objects": int(pack.get("objects", 0)), 
		"size": int(pack.get("size", 0)), "at": int(Time.get_unix_time_from_system())}
	_write_index()


static func _record_mod(mod: Dictionary) -> void :
	var slug =  str(mod.get("slug", ""))
	var id =  str(mod.get("modId", ""))
	_read_index()
	for s in _index.keys():
		if str(s) != slug and str((_index[s] as Dictionary).get("kind", "")) == "mod" and str((_index[s] as Dictionary).get("dir", "")) == id:
			_index.erase(s)
	_index[slug] = {"kind": "mod", "dir": id, "slug": slug, "title": str(mod.get("title", "")), 
		"author": str(mod.get("author", "")), "version": int(mod.get("version", 1)), "modId": id, 
		"modVersion": str(mod.get("modVersion", "")), "hash": str(mod.get("hash", "")), 
		"summary": str(mod.get("summary", "")), "tags": mod.get("tags", []) if mod.get("tags") is Array else [], 
		"cover": str(mod.get("cover", "")), "thumb": str(mod.get("thumb", "")), "objects": int(mod.get("objects", 0)), 
		"size": int(mod.get("size", 0)), "at": int(Time.get_unix_time_from_system())}
	_write_index()
	ModSync.mark_workshop(id, str(mod.get("hash", "")))


static func _owner_of(id: String) -> String:
	_read_index()
	for s in _index:
		var row: Dictionary = _index[s]
		if str(row.get("kind", "")) == "mod" and str(row.get("dir", "")) == id:
			return str(s)
	return ""


static func local_mod(mod: Dictionary) -> ModPack:
	if str(mod.get("kind", "map")) != "mod":
		return null
	var id =  str(mod.get("modId", ""))
	if id == "":
		return null
	Mods.ensure_loaded()
	for p in Mods.packs:
		if p.id == id and p.dir.get_base_dir() == Mods.root():
			return p
	return null


static func have(mod: Dictionary) -> bool:
	return not installed(str(mod.get("slug", ""))).is_empty() or local_mod(mod) != null


static func adopt(mod: Dictionary) -> bool:
	if not installed(str(mod.get("slug", ""))).is_empty():
		return false
	var p =  local_mod(mod)
	var h =  str(mod.get("hash", ""))
	if p == null or h == "" or ModSync.content_hash(p.dir) != h:
		return false
	_record_mod(mod)
	return true


static func forget_mod(id: String) -> void :
	_read_index()
	var hit =  false
	for s in _index.keys():
		var row: Dictionary = _index[s]
		if str(row.get("kind", "")) == "mod" and str(row.get("dir", "")) == id:
			_index.erase(s)
			hit = true
	if hit:
		_write_index()


static func uninstall(slug: String) -> void :
	_read_index()
	var row: Dictionary = _index.get(slug, {})
	if row.is_empty():
		return
	if str(row.get("kind", "")) == "mod":
		_index.erase(slug)
		_write_index()
		if not Mods.delete(str(row.get("dir", ""))):
			Mods.refresh()
		return
	if str(row.get("kind", "")) == "pack":
		_index.erase(slug)
		_write_index()
		for id: Variant in (row.get("mods", []) as Array) if row.get("mods") is Array else []:
			var owner_slug =  _owner_of(str(id))
			if owner_slug != "":
				uninstall(owner_slug)
		Mods.refresh()
		return
	var path =  MapCatalog.user_dir().path_join(str(row.get("file", "")))
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	_index.erase(slug)
	_write_index()
	MapCatalog.refresh()


static func installed(slug: String) -> Dictionary:
	_read_index()
	var row: Dictionary = _index.get(slug, {})
	if row.is_empty():
		return {}
	if str(row.get("kind", "")) == "mod":
		return row if FileAccess.file_exists(Mods.root().path_join(str(row.get("dir", "_none"))).path_join(Mods.MANIFEST)) else {}
	if str(row.get("kind", "")) == "pack":
		for id: Variant in (row.get("mods", []) as Array) if row.get("mods") is Array else []:
			if not FileAccess.file_exists(Mods.root().path_join(str(id)).path_join(Mods.MANIFEST)):
				return {}
		return row
	if not FileAccess.file_exists(MapCatalog.user_dir().path_join(str(row.get("file", "")))):
		return {}
	return row


static func installed_list(kind =  "map") -> Array[Dictionary]:
	_read_index()
	var out: Array[Dictionary] = []
	for slug in _index:
		var row =  installed(str(slug))
		if not row.is_empty() and str(row.get("kind", "map")) == kind:
			out.append(row)
	out.sort_custom( func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("at", 0)) > int(b.get("at", 0)))
	return out


static func by_file(file: String) -> Dictionary:
	_read_index()
	for slug in _index:
		var row: Dictionary = _index[slug]
		if str(row.get("file", "")) == file:
			return row
	return {}


static func outdated(mod: Dictionary) -> bool:
	var row =  installed(str(mod.get("slug", "")))
	if not row.is_empty():
		return int(mod.get("version", 0)) > int(row.get("version", 0))
	var p =  local_mod(mod)
	var want =  str(mod.get("modVersion", ""))
	return p != null and want != "" and not Mods.version_at_least(p.version, want)


static func entry_id(slug: String) -> String:
	var row =  installed(slug)
	return "user:" + str(row.file) if not row.is_empty() else ""


static func _stem(title: String) -> String:
	var stem =  title
	for c in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
		stem = stem.replace(c, "_")
	stem = stem.strip_edges().left(MapCatalog.NAME_MAX)
	return stem if stem != "" else "map"


static func _free_name(dir: String, stem: String) -> String:
	var name =  stem + ".rbmap"
	var n =  2
	while FileAccess.file_exists(dir.path_join(name)):
		name = "%s (%d).rbmap" % [stem, n]
		n += 1
	return name


static func _read_index() -> void :
	if _index_read:
		return
	_index_read = true
	var path =  index_path()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	_index = {}
	if data is Dictionary:
		for slug in data:
			if data[slug] is Dictionary:
				_index[str(slug)] = data[slug]


static func index_path() -> String:
	var env =  OS.get_environment("RDB2_WORKSHOP_INDEX")
	return env if env != "" else INDEX


static func _write_index() -> void :
	var path =  index_path()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f =  FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_index, "\t"))


static func image(owner: Node, path: String, cb: Callable) -> void :
	if path == "":
		return
	if _textures.has(path):
		cb.call(_textures[path])
		return
	if _waiting.has(path):
		(_waiting[path] as Array).append(cb)
		return
	var file =  _img_file(path)
	if FileAccess.file_exists(file):
		_waiting[path] = [cb]
		_decode_async(path, FileAccess.get_file_as_bytes(file), false)
		return
	if not owner.is_inside_tree():
		owner.tree_entered.connect( func() -> void : image(owner, path, cb), CONNECT_ONE_SHOT)
		return
	_waiting[path] = [cb]
	_queue.append([owner, path])
	_pump()


static func forget() -> void :
	_textures.clear()


static func prune_cache() -> void :
	var dir =  DirAccess.open(IMG_DIR)
	if dir == null:
		return
	var files: Array = []
	var total =  0
	for f in dir.get_files():
		var p =  IMG_DIR.path_join(f)
		var size =  FileAccess.get_size(p)
		total += size
		files.append([FileAccess.get_modified_time(p), p, size])
	if total <= IMG_CACHE_MAX:
		return
	files.sort_custom( func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	for e in files:
		if total <= IMG_CACHE_MAX / 2:
			break
		DirAccess.remove_absolute(str(e[1]))
		total -= int(e[2])


static func _img_file(path: String) -> String:
	return IMG_DIR.path_join(path.md5_text() + ".img")


static func _pump() -> void :
	while _jobs < IMG_JOBS and not _queue.is_empty():
		var job: Array = _queue.pop_front()
		var owner: Node = job[0] if is_instance_valid(job[0]) else null
		var path =  str(job[1])
		if owner == null or not owner.is_inside_tree():
			_finish(path, null)
			continue
		_jobs += 1
		var done =  [false]
		var h =  _fetch(owner, path, TIMEOUT, IMG_MAX_BYTES, func(ok: bool, body: PackedByteArray, _code: int) -> void :
			if done[0]:
				return
			done[0] = true
			_jobs -= 1
			if ok:
				_decode_async(path, body, true)
			else:
				_finish(path, null)
			_pump())
		if h != null:
			h.tree_exiting.connect( func() -> void :
				if done[0]:
					return
				done[0] = true
				_jobs -= 1
				_finish(path, null)
				_pump.call_deferred())


static func _decode_async(path: String, bytes: PackedByteArray, store: bool) -> void :
	var task =  [-1]
	var land =  func(img: Image) -> void :
		if task[0] >= 0:
			WorkerThreadPool.wait_for_task_completion(task[0])
		if img == null:
			_finish(path, null)
			return
		if store:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(IMG_DIR))
			var f =  FileAccess.open(_img_file(path), FileAccess.WRITE)
			if f != null:
				f.store_buffer(bytes)
		_finish(path, ImageTexture.create_from_image(img))
	task[0] = WorkerThreadPool.add_task( func() -> void :
		land.call_deferred(_decode(bytes)))


static func _decode(bytes: PackedByteArray) -> Image:
	if bytes.size() < 12:
		return null
	var img =  Image.new()
	var err =  ERR_FILE_UNRECOGNIZED
	if bytes[0] == 137 and bytes[1] == 80:
		err = img.load_png_from_buffer(bytes)
	elif bytes[0] == 255 and bytes[1] == 216:
		err = img.load_jpg_from_buffer(bytes)
	elif bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = img.load_webp_from_buffer(bytes)
	if err != OK or img.is_empty():
		return null
	if img.get_width() > IMG_EDGE:
		img.resize(IMG_EDGE, maxi(1, roundi(img.get_height() * float(IMG_EDGE) / img.get_width())), Image.INTERPOLATE_BILINEAR)
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	return img


static func _finish(path: String, tex: Texture2D) -> void :
	if tex != null:
		_textures[path] = tex
	var cbs: Array = _waiting.get(path, [])
	_waiting.erase(path)
	for cb in cbs:
		if (cb as Callable).is_valid():
			(cb as Callable).call(tex)
