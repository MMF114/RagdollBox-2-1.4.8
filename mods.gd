class_name Mods
extends RefCounted

class Events extends RefCounted:
	signal changed


const API =  10
const MAX_DEPTH =  8
const HOME =  "user://mods"
const MANIFEST =  "mod.json"
const STATE =  "state.cfg"
const MAX_BYTES =  500 * 1024 * 1024
const JSON_MAX =  4 * 1024 * 1024
const POLL_EVERY =  1.0

static var events =  Events.new()
static var packs: Array[ModPack] = []
static var dev =  false
static var _order =  PackedStringArray()
static var _off =  PackedStringArray()
static var _stamp =  0
static var _checking =  false
static var _poll_t =  0.0
static var _loaded =  false
static var session_on =  false
static var session_dirs =  PackedStringArray()
static var session_packs: Array[ModPack] = []


static func root() -> String:
	var env =  OS.get_environment("RDB2_MODS_DIR")
	return env if env != "" else HOME


static func ensure_loaded() -> void :
	if not _loaded:
		refresh()


static func official() -> bool:
	if NetLobby.official_key != "" or OS.get_environment("RDB2_OFFICIAL_KEY") != "":
		return true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--official-key="):
			return true
	return false


static func refresh() -> void :
	_loaded = true
	_read_state()
	var found: Array[ModPack] = []
	if not official():
		found = _scan()
	packs = found
	_settings_cache.clear()
	_links(packs)
	session_packs.clear()
	if session_on:
		for d in session_dirs:
			var sp =  load_dir(d)
			_check(sp)
			sp.enabled = true
			session_packs.append(sp)
		_links(session_packs)
	ModScripts.verify(active())
	ModContent.rebuild(active())
	ModScripts.use(active())
	_stamp = disk_stamp(root())
	events.changed.emit()


static func begin_session(dirs: PackedStringArray) -> void :
	session_on = true
	session_dirs = dirs
	refresh()


static func end_session() -> void :
	if not session_on:
		return
	session_on = false
	session_dirs = PackedStringArray()
	refresh()


static func active() -> Array[ModPack]:
	var out: Array[ModPack] = []
	if session_on:
		for p in session_packs:
			if p.ok() and p.blocked == "":
				out.append(p)
		return tree_order(out)
	for p in packs:
		if p.enabled and p.ok() and p.blocked == "":
			out.append(p)
	return tree_order(out)


static func tree_order(list: Array[ModPack]) -> Array[ModPack]:
	var ids =  {}
	for p in list:
		ids[p.id] = p
	var out: Array[ModPack] = []
	var done =  {}
	for p in list:
		if p.parent == "" or not ids.has(p.parent):
			_emit_tree(p, list, out, done)
	for p in list:
		if not done.has(p.id):
			out.append(p)
	return out


static func _emit_tree(p: ModPack, list: Array[ModPack], out: Array[ModPack], done: Dictionary) -> void :
	if done.has(p.id) or out.size() > 4096:
		return
	done[p.id] = true
	out.append(p)
	for c in list:
		if c.parent == p.id:
			_emit_tree(c, list, out, done)


static func root_of(p: ModPack) -> ModPack:
	var cur =  p
	var guard =  0
	while cur != null and cur.parent != "" and guard < MAX_DEPTH + 2:
		var up =  find(cur.parent)
		if up == null:
			break
		cur = up
		guard += 1
	return cur


static func _parents(list: Array[ModPack]) -> void :
	var by =  {}
	for p in list:
		if not by.has(p.id):
			by[p.id] = p
		p.depth = 0
		p.blocked = ""
		p.layers = []
	for p in list:
		if p.parent == "":
			continue
		var seen =  {p.id: true}
		var cur =  p
		var d =  0
		while cur.parent != "":
			var up: ModPack = by.get(cur.parent)
			if up == null:
				if cur == p and p.ok():
					p.error(Lang.t("需要安装父模组「%s」") % cur.parent)
				break
			if seen.has(up.id) or d >= MAX_DEPTH:
				if p.ok():
					p.error(Lang.t("父模组形成循环或层数超过 %d 层") % MAX_DEPTH)
				break
			seen[up.id] = true
			d += 1
			cur = up
		p.depth = d
	_inherit(list)


static func _inherit(list: Array[ModPack]) -> void :
	var by =  {}
	for p in list:
		if not by.has(p.id):
			by[p.id] = p
	var sorted =  list.duplicate()
	sorted.sort_custom( func(a: ModPack, b: ModPack) -> bool: return a.depth < b.depth)
	for p: ModPack in sorted:
		if p.parent == "" or not by.has(p.parent):
			continue
		var up: ModPack = by[p.parent]
		if not up.ok():
			if p.ok():
				p.error(Lang.t("父模组「%s」存在错误") % up.label())
		elif not up.enabled or up.blocked != "":
			p.blocked = Lang.t("父模组「%s」未启用") % up.label()


static func _layer(list: Array[ModPack]) -> void :
	for p in list:
		p.layers = []
	for p in tree_order(list.filter( func(x: ModPack) -> bool: return x.ok() and x.enabled and x.blocked == "")):
		if p.parent == "":
			continue
		var top =  p
		var guard =  0
		while top.parent != "" and guard <= MAX_DEPTH:
			var up: ModPack = null
			for q in list:
				if q.id == top.parent:
					up = q
			if up == null:
				break
			top = up
			guard += 1
		if top != p:
			top.layers.append(p)


static func find(id: String) -> ModPack:
	if session_on:
		for p in session_packs:
			if p.id == id:
				return p
	for p in packs:
		if p.id == id:
			return p
	return null


static func set_enabled(id: String, on: bool) -> void :
	var i =  _off.find(id)
	if on and i >= 0:
		_off.remove_at(i)
	elif not on and i < 0:
		_off.append(id)
	_write_state()
	refresh()


static func move(id: String, step: int) -> void :
	var ids =  PackedStringArray()
	for p in packs:
		ids.append(p.id)
	var i =  ids.find(id)
	var j =  clampi(i + step, 0, ids.size() - 1)
	if i < 0 or i == j:
		return
	ids.remove_at(i)
	ids.insert(j, id)
	_order = ids
	_write_state()
	refresh()


static func poll(dt: float) -> void :
	if not dev:
		return
	_poll_t += dt
	if _poll_t < POLL_EVERY:
		return
	_poll_t = 0.0
	check_disk( func(changed: bool) -> void :
		if changed:
			refresh())


static func check_disk(cb: Callable) -> void :
	if _checking:
		return
	_checking = true
	var want =  _stamp
	var base =  root()
	var id =  [-1]
	id[0] = WorkerThreadPool.add_task( func() -> void :
		var now =  disk_stamp(base)
		( func() -> void :
			WorkerThreadPool.wait_for_task_completion(id[0])
			_checking = false
			cb.call(now != want and want == _stamp)).call_deferred(), true)


static func disk_stamp(base: String) -> int:
	var d =  DirAccess.open(base)
	if d == null:
		return 0
	var dirs =  PackedStringArray()
	for sub in d.get_directories():
		if FileAccess.file_exists(base.path_join(sub).path_join(MANIFEST)):
			dirs.append(base.path_join(sub))
	var h =  dirs.size()
	for dir in dirs:
		var all =  PackedStringArray()
		_walk(dir, "", "", all)
		all.sort()
		for rel in all:
			var file =  dir.path_join(rel)
			h = hash([h, rel, FileAccess.get_modified_time(file), FileAccess.get_size(file)])
	return h


static func read_json(pack: ModPack, rel: String) -> Variant:
	var file =  pack.path(rel)
	if file == "":
		pack.error(Lang.t("路径不合法：%s") % rel)
		return null
	if not FileAccess.file_exists(file):
		pack.error(Lang.t("未找到文件：%s") % rel)
		return null
	var f =  FileAccess.open(file, FileAccess.READ)
	if f == null or f.get_length() > JSON_MAX:
		pack.error(Lang.t("无法打开文件或文件过大：%s") % rel)
		return null
	var j =  JSON.new()
	if j.parse(f.get_as_text()) != OK:
		pack.error("%s:%d %s" % [rel, j.get_error_line(), j.get_error_message()])
		return null
	return j.data


static func files(pack: ModPack, sub: String, ext: String) -> PackedStringArray:
	var out =  PackedStringArray()
	var base =  pack.path(sub) if sub != "" else pack.dir
	if base == "" or not DirAccess.dir_exists_absolute(base):
		return out
	_walk(base, sub, ext, out)
	out.sort()
	return out


static func size_of(pack: ModPack) -> int:
	var all =  PackedStringArray()
	_walk(pack.dir, "", "", all)
	var total =  0
	for rel in all:
		var f =  FileAccess.open(pack.dir.path_join(rel), FileAccess.READ)
		if f != null:
			total += f.get_length()
	return total


static func _walk(abs_dir: String, rel: String, ext: String, out: PackedStringArray) -> void :
	var d =  DirAccess.open(abs_dir)
	if d == null:
		return
	d.include_hidden = OS.get_name() != "Windows"
	for f in d.get_files():
		if ext == "" or f.get_extension().to_lower() == ext:
			out.append(rel.path_join(f) if rel != "" else f)
	for sub in d.get_directories():
		_walk(abs_dir.path_join(sub), rel.path_join(sub) if rel != "" else sub, ext, out)


static func _scan() -> Array[ModPack]:
	var found =  _scan_quiet()
	var seen =  {}
	for p in found:
		_check(p)
		if seen.has(p.id):
			p.error(Lang.t("与「%s」的 id 重复") % (seen[p.id] as ModPack).label())
		else:
			seen[p.id] = p
		p.enabled = not _off.has(p.id)
	found.sort_custom( func(a: ModPack, b: ModPack) -> bool:
		var ia =  _order.find(a.id)
		var ib =  _order.find(b.id)
		if ia < 0:
			ia = 1 << 20
		if ib < 0:
			ib = 1 << 20
		return ia < ib if ia != ib else a.id < b.id)
	return found


static func _scan_quiet() -> Array[ModPack]:
	var out: Array[ModPack] = []
	var base =  root()
	var d =  DirAccess.open(base)
	if d == null:
		return out
	for sub in d.get_directories():
		var dir =  base.path_join(sub)
		if not FileAccess.file_exists(dir.path_join(MANIFEST)):
			continue
		out.append(load_dir(dir))
	return out


static func load_dir(dir: String) -> ModPack:
	var p =  ModPack.new()
	p.dir = dir
	p.id = dir.get_file()
	var m: Variant = read_json(p, MANIFEST)
	if m is Dictionary:
		p.manifest = m
		p.id = str(p.manifest.get("id", dir.get_file()))
		p.name = str(p.manifest.get("name", p.id))
		p.version = str(p.manifest.get("version", "1"))
		p.author = str(p.manifest.get("author", ""))
		p.description = str(p.manifest.get("description", ""))
		p.api = int(p.manifest.get("api", API))
		p.slug = str(p.manifest.get("workshop", ""))
		p.parent = str(p.manifest.get("parent", "")).strip_edges()
	elif p.ok():
		p.error(Lang.t("mod.json 不是一个对象"))
	p.thumb = _thumb_of(p)
	return p


static func _thumb_of(p: ModPack) -> String:
	var names =  [str(p.manifest.get("thumb", ""))] if p.manifest.has("thumb") else []
	names.append_array(["thumb.png", "thumb.jpg", "thumb.jpeg", "thumb.webp"])
	for n: String in names:
		var f =  p.path(n)
		if f != "" and FileAccess.file_exists(f):
			return f
	return ""


static func _check(p: ModPack) -> void :
	if not p.ok():
		return
	var re =  RegEx.create_from_string("^[a-z0-9_]{2,40}$")
	if re.search(p.id) == null:
		p.error(Lang.t("id 只能包含小写字母、数字和下划线，长度 2-40 个字符"))
	if p.api > API:
		p.error(Lang.t("需要更新游戏（模组接口版本 %d，当前游戏 %d）") % [p.api, API])
	if size_of(p) > MAX_BYTES:
		p.warn(Lang.t("超过 %d MB，无法上传到创意工坊") % (MAX_BYTES >> 20))


static func _read_state() -> void :
	var c =  ConfigFile.new()
	_order = PackedStringArray()
	_off = PackedStringArray()
	if c.load(root().path_join(STATE)) != OK:
		return
	_order = PackedStringArray(c.get_value("mods", "order", PackedStringArray()))
	_off = PackedStringArray(c.get_value("mods", "off", PackedStringArray()))
	dev = bool(c.get_value("mods", "dev", false))


static func _write_state() -> void :
	DirAccess.make_dir_recursive_absolute(root())
	var c =  ConfigFile.new()
	c.set_value("mods", "order", _order)
	c.set_value("mods", "off", _off)
	c.set_value("mods", "dev", dev)
	c.save(root().path_join(STATE))


static func set_dev(on: bool) -> void :
	dev = on
	_write_state()
	if ModScripts.live():
		ModScripts.keys_changed()



const SETTING_TYPES =  ["toggle", "slider", "list", "text"]
const PACK_EXT =  "rdbmod"
const TEMPLATE_MAIN =  "rdb.on(\"start\", function()\n  print(\"hello from \" .. rdb.id)\nend)\n\nrdb.key(\"H\", \"你好\", function(player)\n  rdb.hud(\"你好，\" .. rdb.name(player), 2)\n  rdb.fx(\"%s_spark\", rdb.aim(player).pos)\nend)\n"
const TEMPLATE_FX =  "{\n  \"particles\": [\n    {\"texture\": \"@star\", \"count\": 40, \"life\": [0.4, 0.9], \"speed\": [2, 6], \"gravity\": -6, \"size\": [0.12, 0.0], \"color\": [\"#ffffff\", \"#ffd36b\", \"#ff7a2a00\"], \"glow\": 6, \"trail\": 0.03}\n  ],\n  \"light\": {\"color\": \"#ffb050\", \"energy\": 5, \"range\": 5, \"time\": 0.25}\n}\n"

static var _settings_cache =  {}


static func settings_of(p: ModPack) -> Array:
	var out =  []
	var raw: Variant = p.manifest.get("settings", [])
	if not raw is Array:
		return out
	for s: Variant in raw:
		if s is Dictionary and str((s as Dictionary).get("key", "")) != "" and SETTING_TYPES.has(str((s as Dictionary).get("type", "toggle"))):
			out.append(s)
	return out


static func _settings_file(p: ModPack) -> String:
	return root().path_join("_settings").path_join(p.id + ".json")


static func _values(p: ModPack) -> Dictionary:
	if _settings_cache.has(p.id):
		return _settings_cache[p.id]
	var d =  {}
	var f =  FileAccess.open(_settings_file(p), FileAccess.READ)
	if f != null and f.get_length() < JSON_MAX:
		var v: Variant = JSON.parse_string(f.get_as_text())
		if v is Dictionary:
			d = v
	_settings_cache[p.id] = d
	return d


static func _spec(p: ModPack, key: String) -> Dictionary:
	for s: Dictionary in settings_of(p):
		if str(s.key) == key:
			return s
	return {}


static func setting_owner(p: ModPack, key: String) -> ModPack:
	if not _spec(p, key).is_empty():
		return p
	for l: Variant in p.layers:
		if not _spec(l as ModPack, key).is_empty():
			return l
	return null


static func setting(p: ModPack, key: String) -> Variant:
	var s =  _spec(p, key)
	if s.is_empty():
		var o =  setting_owner(p, key)
		return setting(o, key) if o != null and o != p else null
	var v: Variant = _values(p).get(key, s.get("default"))
	return _coerce(s, v)


static func _coerce(s: Dictionary, v: Variant) -> Variant:
	match str(s.get("type", "toggle")):
		"toggle":
			return bool(v) if v != null else false
		"slider":
			var lo =  float(s.get("min", 0.0))
			var hi =  float(s.get("max", 1.0))
			var x =  clampf(float(v) if v is float or v is int else lo, lo, hi)
			var step =  float(s.get("step", 0.0))
			if step > 0.0:
				x = lo + roundf((x - lo) / step) * step
			return int(x) if step >= 1.0 and is_equal_approx(step, roundf(step)) else x
		"list":
			var opts: Array = s.get("options", []) if s.get("options", []) is Array else []
			var t =  str(v) if v != null else ""
			return t if opts.has(t) or opts.is_empty() else str(opts[0])
		_:
			return str(v if v != null else "").left(200)


static func settings_values(p: ModPack) -> Dictionary:
	var out =  {}
	for l: Variant in p.layers:
		for s: Dictionary in settings_of(l as ModPack):
			out[str(s.key)] = setting(l as ModPack, str(s.key))
	for s: Dictionary in settings_of(p):
		out[str(s.key)] = setting(p, str(s.key))
	return out


static func set_setting(p: ModPack, key: String, value: Variant) -> void :
	var s =  _spec(p, key)
	if s.is_empty():
		var o =  setting_owner(p, key)
		if o != null and o != p:
			set_setting(o, key, value)
		return
	var d =  _values(p)
	d[key] = _coerce(s, value)
	DirAccess.make_dir_recursive_absolute(_settings_file(p).get_base_dir())
	var f =  FileAccess.open(_settings_file(p), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d, "  "))
	var top =  root_of(p)
	ModScripts.setting_changed(top.id if top != null else p.id, key, d[key])


static func version_at_least(have: String, want: String) -> bool:
	var a =  have.split(".")
	var b =  want.split(".")
	for i in maxi(a.size(), b.size()):
		var x =  int(a[i]) if i < a.size() else 0
		var y =  int(b[i]) if i < b.size() else 0
		if x != y:
			return x > y
	return true


static func _links(list: Array[ModPack]) -> void :
	_parents(list)
	var on =  {}
	for p in list:
		if p.enabled and p.ok():
			on[p.id] = p
	for p in list:
		if not p.enabled or not p.ok():
			continue
		var req: Variant = p.manifest.get("requires", [])
		var need =  {}
		if req is Array:
			for r: Variant in req:
				need[str(r)] = ""
		elif req is Dictionary:
			for k: Variant in req:
				need[str(k)] = str((req as Dictionary)[k])
		for id: String in need:
			var other: ModPack = on.get(id)
			if other == null:
				p.error(Lang.t("需要安装并启用模组「%s」") % id)
			elif str(need[id]) != "" and not version_at_least(other.version, str(need[id])):
				p.error(Lang.t("需要模组「%s」%s 或更高版本（当前 %s）") % [id, need[id], other.version])
		var bad: Variant = p.manifest.get("conflicts", [])
		for c: Variant in (bad as Array) if bad is Array else []:
			if on.has(str(c)) and str(c) != p.id:
				p.error(Lang.t("与模组「%s」冲突，只能启用其中一个") % (on[str(c)] as ModPack).label())
	var changed =  true
	var guard =  0
	while changed and guard < 8:
		changed = false
		guard += 1
		for p in list:
			if not p.ok() or not p.enabled:
				continue
			var req: Variant = p.manifest.get("requires", [])
			var ids: Array = (req as Array) if req is Array else ((req as Dictionary).keys() if req is Dictionary else [])
			for id: Variant in ids:
				var other =  find(str(id))
				if other != null and not other.ok() and p.ok():
					p.error(Lang.t("依赖的模组「%s」存在错误") % other.label())
					changed = true
	var pos =  {}
	for i in list.size():
		pos[list[i].id] = i
	for p in list:
		var req: Variant = p.manifest.get("requires", [])
		var ids: Array = (req as Array) if req is Array else ((req as Dictionary).keys() if req is Dictionary else [])
		for id: Variant in ids:
			if pos.has(str(id)) and int(pos[str(id)]) > int(pos[p.id]):
				p.warn(Lang.t("「%s」在此模组之后加载，覆盖顺序可能有误，请将其移到上方") % str(id))
	_inherit(list)
	_layer(list)


static func create(id: String, title: String) -> Variant:
	var re =  RegEx.create_from_string("^[a-z0-9_]{2,40}$")
	if re.search(id) == null:
		return Lang.t("id 只能包含小写字母、数字和下划线，长度 2-40 个字符")
	var dir =  root().path_join(id)
	if DirAccess.dir_exists_absolute(dir):
		return Lang.t("模组文件夹「%s」已存在") % id
	DirAccess.make_dir_recursive_absolute(dir.path_join("scripts"))
	DirAccess.make_dir_recursive_absolute(dir.path_join("fx"))
	var manifest =  {"id": id, "name": title if title != "" else id, "version": "1.0", "author": Net.local_name, 
		"api": API, "description": ""}
	var files =  {MANIFEST: JSON.stringify(manifest, "  ") + "\n", "scripts/main.lua": TEMPLATE_MAIN % id, 
		"fx/%s_spark.json" % id: TEMPLATE_FX}
	for rel: String in files:
		var f =  FileAccess.open(dir.path_join(rel), FileAccess.WRITE)
		if f == null:
			return Lang.t("无法写入 %s") % dir
		f.store_string(files[rel])
	refresh()
	return find(id)


static func pack_mod(p: ModPack) -> Variant:
	var all =  PackedStringArray()
	_walk(p.dir, "", "", all)
	all.sort()
	var total =  0
	for rel in all:
		total += FileAccess.get_size(p.dir.path_join(rel))
	if total > MAX_BYTES:
		return Lang.t("超过 %d MB，无法打包") % (MAX_BYTES >> 20)
	var out_dir =  root().path_join("_packed")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out =  out_dir.path_join("%s-%s.%s" % [p.id, p.version.validate_filename(), PACK_EXT])
	var zip =  ZIPPacker.new()
	if zip.open(out) != OK:
		return Lang.t("无法写入 %s") % out
	for rel in all:
		if rel.get_file().begins_with("."):
			continue
		zip.start_file(p.id + "/" + rel)
		zip.write_file(FileAccess.get_file_as_bytes(p.dir.path_join(rel)))
		zip.close_file()
	zip.close()
	return out


const BUNDLE_EXT =  "rdbpack"
const BUNDLE_MAX =  32


static func family(p: ModPack) -> Array[ModPack]:
	var all: Array[ModPack] = []
	for q in packs:
		if q.ok():
			all.append(q)
	var out: Array[ModPack] = []
	var done =  {}
	_emit_tree(p, all, out, done)
	return out


static func pack_bundle(p: ModPack) -> Variant:
	var list =  family(p)
	if list.size() < 2:
		return Lang.t("这个模组没有子模组，用「打包」即可")
	if list.size() > BUNDLE_MAX:
		return Lang.t("整合包最多 %d 个模组") % BUNDLE_MAX
	var rows =  []
	var files =  PackedStringArray()
	for q in list:
		var r: Variant = pack_mod(q)
		if not (r is String and FileAccess.file_exists(str(r))):
			return "%s: %s" % [q.label(), str(r)]
		files.append(str(r))
		rows.append({"id": q.id, "version": q.version, "hash": ModSync.content_hash(q.dir), "file": str(r).get_file()})
	var out =  root().path_join("_packed").path_join("%s-pack-%s.%s" % [p.id, p.version.validate_filename(), BUNDLE_EXT])
	var zip =  ZIPPacker.new()
	if zip.open(out) != OK:
		return Lang.t("无法写入 %s") % out
	var head =  {"format": 1, "name": p.manifest.get("name", p.id), "description": p.manifest.get("description", ""), "mods": rows}
	zip.start_file("pack.json")
	zip.write_file(JSON.stringify(head, "\t").to_utf8_buffer())
	zip.close_file()
	for f in files:
		zip.start_file(f.get_file())
		zip.write_file(FileAccess.get_file_as_bytes(f))
		zip.close_file()
	zip.close()
	return out


const IMPORT_DIR =  "_import"


static func import_file(path: String) -> Dictionary:
	var shown =  MapCatalog.source_name(path)
	if shown == "":
		shown = path.uri_decode().get_file()
	var bytes =  FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return {"error": Lang.t("无法读取 %s") % shown}
	if bytes.size() > MAX_BYTES:
		return {"error": Lang.t("%s 超过 %d MB") % [shown, MAX_BYTES >> 20]}
	var tmp =  root().path_join(IMPORT_DIR).path_join("pending")
	ModSync._wipe(tmp)
	var err =  ModSync.install("", "", bytes, tmp)
	if err != "":
		ModSync._wipe(tmp)
		return {"error": Lang.t("%s：%s") % [shown, err]}
	if not FileAccess.file_exists(tmp.path_join(MANIFEST)):
		ModSync._wipe(tmp)
		return {"error": Lang.t("%s 不是 RagdollBox 2 模组") % shown}
	var p =  load_dir(tmp)
	if p.ok() and not p.manifest.has("id"):
		var stem =  shown.get_basename()
		if stem.ends_with("-" + p.version.validate_filename()):
			stem = stem.left(stem.length() - p.version.validate_filename().length() - 1)
		p.id = stem.to_lower()
	_check(p)
	if p.ok() and p.id.begins_with("_"):
		p.error(Lang.t("id 只能包含小写字母、数字和下划线，长度 2-40 个字符"))
	if not p.ok():
		ModSync._wipe(tmp)
		return {"error": Lang.t("%s：%s") % [shown, p.errors[0]]}
	var old: ModPack = null
	for q in packs:
		if q.id == p.id:
			old = q
	if old == null and DirAccess.dir_exists_absolute(root().path_join(p.id)):
		old = load_dir(root().path_join(p.id))
	return {"dir": tmp, "id": p.id, "name": ModContent.text(p.manifest.get("name", p.id)), "version": p.version, "replaces": old}


static func finish_import(r: Dictionary) -> ModPack:
	var id =  str(r.id)
	var old: ModPack = r.get("replaces")
	if old != null and old.dir.get_base_dir() == root():
		ModSync._wipe(old.dir)
	var target =  root().path_join(id)
	ModSync._wipe(target)
	if DirAccess.rename_absolute(str(r.dir), target) != OK:
		ModSync._wipe(str(r.dir))
		return null
	_read_state()
	var i =  _off.find(id)
	if i >= 0:
		_off.remove_at(i)
		_write_state()
	refresh()
	return find(id)


static func delete(id: String) -> bool:
	var dir =  ""
	for p in packs:
		if p.id == id:
			dir = p.dir
	if dir == "":
		dir = root().path_join(id)
	if id == "" or id.begins_with("_") or dir.get_base_dir() != root() or not DirAccess.dir_exists_absolute(dir):
		return false
	ModSync._wipe(dir)
	if DirAccess.dir_exists_absolute(dir):
		return false
	_read_state()
	var i =  _off.find(id)
	if i >= 0:
		_off.remove_at(i)
	i = _order.find(id)
	if i >= 0:
		_order.remove_at(i)
	_write_state()
	ModSync.forget(id)
	Workshop.forget_mod(id)
	refresh()
	return true


static func cancel_import(r: Dictionary) -> void :
	var dir =  str(r.get("dir", ""))
	if dir.begins_with(root().path_join(IMPORT_DIR)):
		ModSync._wipe(dir)
