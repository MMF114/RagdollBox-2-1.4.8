class_name ModSync
extends RefCounted

const NET_DIR =  "_net"
const LIST_MAX =  64

static var wanted: Array = []
static var plan_dirs =  PackedStringArray()
static var missing: Array = []
static var found =  {}
static var busy: HTTPRequest
static var done_n =  0
static var _cache =  {}


static func net_root() -> String:
	return Mods.root().path_join(NET_DIR)


static func files_of(dir: String) -> PackedStringArray:
	var all =  PackedStringArray()
	Mods._walk(dir, "", "", all)
	var out =  PackedStringArray()
	for rel in all:
		if not rel.get_file().begins_with("."):
			out.append(rel.replace("\\", "/"))
	out.sort()
	return out


static func content_hash(dir: String) -> String:
	var r =  _hash_dir(dir, _cache.get(dir))
	_cache[dir] = r
	return str(r[1])


static func hashes_async(dirs: PackedStringArray, owner: Object, cb: Callable) -> void :
	var known =  _cache.duplicate()
	var id =  [-1]
	id[0] = WorkerThreadPool.add_task( func() -> void :
		var out =  {}
		for dir in dirs:
			out[dir] = _hash_dir(dir, known.get(dir))
		( func() -> void :
			WorkerThreadPool.wait_for_task_completion(id[0])
			for dir: String in out:
				_cache[dir] = out[dir]
			if is_instance_valid(owner):
				cb.call()).call_deferred(), true)


static func _hash_dir(dir: String, hit: Variant) -> Array:
	var files =  files_of(dir)
	var stamp =  files.size()
	for rel in files:
		var f =  dir.path_join(rel)
		stamp = hash([stamp, rel, FileAccess.get_modified_time(f), FileAccess.get_size(f)])
	if hit is Array and int(hit[0]) == stamp:
		return hit
	var lines =  ""
	for rel in files:
		var ctx =  HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		var fa =  FileAccess.open(dir.path_join(rel), FileAccess.READ)
		if fa != null:
			while fa.get_position() < fa.get_length():
				ctx.update(fa.get_buffer(1 << 20))
		lines += rel + "\n" + ctx.finish().hex_encode() + "\n"
	return [stamp, lines.sha256_text()]


static func host_list() -> Array:
	var out =  []
	for p in Mods.active():
		if out.size() >= LIST_MAX:
			break
		out.append([p.id, p.version, content_hash(p.dir), p.label()])
	return out


static func write(w: NetWriter, list: Array) -> void :
	w.u8(list.size())
	for row: Array in list:
		w.text(str(row[0]))
		w.text(str(row[1]))
		w.text(str(row[2]))
		w.text(str(row[3]))


static func read(r: NetReader) -> Array:
	var out =  []
	var n =  r.u8()
	for i in mini(n, LIST_MAX):
		var row =  [r.text(), r.text(), r.text(), r.text()]
		if not r.ok:
			return []
		out.append(row)
	return out


static func _candidates() -> Array:
	var out =  []
	for p in Mods.packs:
		out.append(p.dir)
	var base =  net_root()
	var d =  DirAccess.open(base)
	if d != null:
		for sub in d.get_directories():
			if FileAccess.file_exists(base.path_join(sub).path_join(Mods.MANIFEST)):
				out.append(base.path_join(sub))
	return out


static func _id_of(dir: String) -> String:
	var p =  Mods.load_dir(dir)
	return p.id


static func plan(list: Array) -> bool:
	wanted = list
	plan_dirs = PackedStringArray()
	missing = []
	var dirs =  _candidates()
	for row: Array in list:
		var hit =  ""
		for d: String in dirs:
			if _id_of(d) == str(row[0]) and content_hash(d) == str(row[2]):
				hit = d
				break
		if hit == "":
			missing.append(row)
			plan_dirs.append("")
		else:
			plan_dirs.append(hit)
	return missing.is_empty()


static func apply() -> void :
	var dirs =  PackedStringArray()
	for d in plan_dirs:
		if d != "":
			dirs.append(d)
	Mods.begin_session(dirs)


static func resolve(owner: Node, cb: Callable) -> void :
	var ids =  PackedStringArray()
	for row: Array in missing:
		ids.append(str(row[0]))
	found = {}
	Workshop._json(owner, "/api/mods/resolve?ids=" + ",".join(ids).uri_encode(), func(data: Dictionary) -> void :
		found = data.get("mods", {}) if data.get("mods") is Dictionary else {}
		cb.call())


static func status_of(row: Array) -> Dictionary:
	var m: Dictionary = found.get(str(row[0]), {})
	if m.is_empty():
		return {"ok": false, "why": Lang.t("创意工坊中不存在")}
	if str(m.get("hash", "")) != str(row[2]):
		return {"ok": false, "why": Lang.t("房主的版本与创意工坊不一致（工坊版本 %s）") % str(m.get("modVersion", "?"))}
	return {"ok": true, "size": int(m.get("size", 0)), "title": str(m.get("title", row[3])), "slug": str(m.get("slug", ""))}


static func can_fetch() -> bool:
	for row: Array in missing:
		if not bool(status_of(row).ok):
			return false
	return not missing.is_empty()


static func progress() -> float:
	var total =  0
	var got =  0
	for i in missing.size():
		var s =  status_of(missing[i])
		total += int(s.get("size", 0))
		if i < done_n:
			got += int(s.get("size", 0))
	if is_instance_valid(busy):
		got += busy.get_downloaded_bytes()
	return clampf(float(got) / float(maxi(total, 1)), 0.0, 1.0)


static func download(owner: Node, cb: Callable) -> void :
	done_n = 0
	_next(owner, cb)


static func _next(owner: Node, cb: Callable) -> void :
	if done_n >= missing.size():
		busy = null
		if plan(wanted):
			cb.call("")
		else:
			cb.call(Lang.t("下载的模组与房主的版本不一致"))
		return
	var row: Array = missing[done_n]
	var s =  status_of(row)
	if not bool(s.ok):
		cb.call(Lang.t("%s：%s") % [str(row[3]), str(s.why)])
		return
	var answered =  {"now": false}
	busy = Workshop.download(owner, str(s.slug), func(ok: bool, part: String, code: int, req: HTTPRequest) -> void :
		busy = null
		answered.now = true
		if not ok:
			cb.call(Workshop.download_error(code))
			return
		var err =  install_zip(str(row[0]), str(row[2]), part)
		Workshop.release(req, part)
		if err != "":
			cb.call(Lang.t("%s：%s") % [str(row[3]), err])
			return
		done_n += 1
		_next(owner, cb))
	if busy == null and not bool(answered.now):
		cb.call(Lang.t("无法连接创意工坊"))


static func install(id: String, want_hash: String, zip_bytes: PackedByteArray, target =  "") -> String:
	DirAccess.make_dir_recursive_absolute(net_root())
	var tmp =  net_root().path_join(".download.rdbmod")
	var f =  FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return Lang.t("无法写入模组文件夹")
	f.store_buffer(zip_bytes)
	f.close()
	var err =  install_zip(id, want_hash, tmp, target)
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	return err


static func install_zip(id: String, want_hash: String, zip_path: String, target =  "") -> String:
	var r =  _unpack(id, want_hash, zip_path, target)
	_land(r)
	return str(r[0])


static func install_zip_async(id: String, want_hash: String, zip_path: String, target: String, cb: Callable) -> void :
	var task =  [-1]
	task[0] = WorkerThreadPool.add_task( func() -> void :
		var r =  _unpack(id, want_hash, zip_path, target)
		( func() -> void :
			WorkerThreadPool.wait_for_task_completion(task[0])
			_land(r)
			cb.call(str(r[0]))).call_deferred(), true)


static func _land(r: Array) -> void :
	_cache.erase(str(r[1]))
	if r[2] is Array:
		_cache[str(r[1])] = r[2]


static func _unpack(id: String, want_hash: String, zip_path: String, target: String) -> Array:
	var dir =  target if target != "" else net_root().path_join("%s-%s" % [id, want_hash.left(10)])
	var err =  _extract(dir, zip_path)
	if err != "":
		return [err, dir, null]
	if want_hash == "":
		return ["", dir, null]
	var h =  _hash_dir(dir, null)
	if str(h[1]) != want_hash:
		_wipe(dir)
		return [Lang.t("下载内容与创意工坊记录不一致") if target != "" else Lang.t("下载内容与房主的版本不一致"), dir, null]
	return ["", dir, h]


static func _extract(dir: String, zip_path: String) -> String:
	DirAccess.make_dir_recursive_absolute(net_root())
	var zr =  ZIPReader.new()
	if zr.open(zip_path) != OK:
		return Lang.t("模组文件已损坏")
	var files =  zr.get_files()
	var tops =  {}
	for name in files:
		tops[name.get_slice("/", 0) if name.contains("/") else ""] = true
	var prefix =  ""
	if tops.size() == 1 and not tops.has(""):
		prefix = str(tops.keys()[0]) + "/"
	_wipe(dir)
	for name in files:
		if name.ends_with("/"):
			continue
		var rel =  name.trim_prefix(prefix)
		if rel == "" or rel.begins_with("/") or rel.contains("\\") or rel.contains(":") or rel.split("/").has(".."):
			zr.close()
			_wipe(dir)
			return Lang.t("模组包含不安全的路径")
		var out =  dir.path_join(rel)
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var w =  FileAccess.open(out, FileAccess.WRITE)
		if w == null:
			continue
		w.store_buffer(zr.read_file(name))
		w.close()
	zr.close()
	return ""


static func mark_workshop(id: String, h: String) -> void :
	_read_trust()
	var row: Dictionary = trust.get(id, {}) if trust.get(id) is Dictionary else {}
	row.workshop = h
	trust[id] = row
	_write_trust()


static func forget(id: String) -> void :
	_read_trust()
	if trust.has(id):
		trust.erase(id)
		_write_trust()


static func cancel() -> void :
	if is_instance_valid(busy):
		busy.cancel_request()
		busy.queue_free()
	busy = null


static func _wipe(path: String) -> void :
	var d =  DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_wipe(path.path_join(sub))
	DirAccess.remove_absolute(path)


static var trust =  {}
static var _trust_read =  false
static var checked =  false


static func _trust_file() -> String:
	return Mods.root().path_join("_trust.json")


static func _read_trust() -> void :
	if _trust_read:
		return
	_trust_read = true
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_trust_file())) if FileAccess.file_exists(_trust_file()) else null
	trust = v if v is Dictionary else {}


static func _write_trust() -> void :
	DirAccess.make_dir_recursive_absolute(Mods.root())
	var f =  FileAccess.open(_trust_file(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(trust))


static func trusted(p: ModPack) -> bool:
	if p == null:
		return false
	if p.dir.begins_with(net_root()):
		return true
	_read_trust()
	var row: Variant = trust.get(p.id)
	return row is Dictionary and str((row as Dictionary).get("workshop", "")) == content_hash(p.dir)


static func trust_state(p: ModPack) -> int:
	if p == null:
		return 0
	if p.dir.begins_with(net_root()):
		return 1
	var hit: Variant = _cache.get(p.dir)
	if not (hit is Array):
		return -1
	_read_trust()
	var row: Variant = trust.get(p.id)
	return 1 if row is Dictionary and str((row as Dictionary).get("workshop", "")) == str((hit as Array)[1]) else 0


static func acked(p: ModPack) -> bool:
	_read_trust()
	var row: Variant = trust.get(p.id)
	return row is Dictionary and str((row as Dictionary).get("ok", "")) == content_hash(p.dir)


static func ack(p: ModPack) -> void :
	_read_trust()
	var row: Dictionary = trust.get(p.id, {}) if trust.get(p.id) is Dictionary else {}
	row.ok = content_hash(p.dir)
	trust[p.id] = row
	_write_trust()


static func strangers(list: Array[ModPack]) -> Array[ModPack]:
	var out: Array[ModPack] = []
	for p in list:
		if not trusted(p):
			out.append(p)
	return out


static func has_strangers() -> bool:
	return not strangers(Mods.active()).is_empty()


static func check_trust(owner: Node, list: Array[ModPack], cb: Callable) -> void :
	var ids =  PackedStringArray()
	for p in list:
		if p.ok() and not ids.has(p.id):
			ids.append(p.id)
	if ids.is_empty():
		checked = true
		cb.call()
		return
	_read_trust()
	var dirs =  PackedStringArray()
	for p in list:
		dirs.append(p.dir)
	var h =  Workshop._json(owner, "/api/mods/resolve?ids=" + ",".join(ids).uri_encode(), func(data: Dictionary) -> void :
		hashes_async(dirs, owner, func() -> void :
			if data.is_empty():
				cb.call()
				return
			var got: Dictionary = data.get("mods", {}) if data.get("mods") is Dictionary else {}
			for p in list:
				var m: Variant = got.get(p.id)
				var row: Dictionary = trust.get(p.id, {}) if trust.get(p.id) is Dictionary else {}
				var mine =  str((_cache.get(p.dir, [0, ""]) as Array)[1])
				if m is Dictionary and mine != "" and str((m as Dictionary).get("hash", "")) == mine:
					row.workshop = mine
				else:
					row.erase("workshop")
				trust[p.id] = row
			_write_trust()
			checked = true
			cb.call()))
	if h == null:
		hashes_async(dirs, owner, cb)


static func stranger_dialog(list: Array, after: Callable) -> UIDialog:
	var d =  UIDialog.new("未验证的模组", 620.0)
	d.text("以下模组不是来自创意工坊的审核版本，可能由他人直接发送或经过修改：", 16, UIStyle.TEXT_DIM)
	for p: ModPack in list:
		d.row(ModContent.text(p.manifest.get("name", p.id)), "v" + p.version).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	d.text("模组脚本可以在游戏中显示面板、文字和图片。请勿相信其中要求输入账号密码、付款、扫码、添加好友或下载其他内容的信息。启用这些模组时，联机只能创建带密码的非公开房间。", 16, Color(1.0, 0.75, 0.4))
	d.add_button("确认启用", func() -> void :
		for p: ModPack in list:
			ModSync.ack(p)
		d.dismiss()
		after.call(true), true)
	d.add_button("停用", func() -> void :
		for p: ModPack in list:
			Mods.set_enabled(p.id, false)
		d.dismiss()
		after.call(false))
	return d
