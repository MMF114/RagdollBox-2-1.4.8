class_name NetAccount
extends Node

const CFG =  "user://account.cfg"
const DOCS =  ["look", "profile", "builds", "name"]
const POLL =  15.0
const FULL_EVERY =  600.0
const RETRY =  90.0
const TIMEOUT =  15.0
const NAME_MAX =  24

enum State{IDLE, BUSY, OK, FAILED}

static var _node: NetAccount
static var state =  State.IDLE
static var synced_at =  0
static var _seen =  ""
static var _sent =  ""
static var _force =  true
static var _next_poll =  0.0
static var _next_full =  0.0
static var _ach_script: Script
static var _ach_looked =  false


static func start() -> void :
	if is_instance_valid(_node) or not NetProfile.enabled():
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_node = NetAccount.new()
	_node.name = "NetAccount"
	_node.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_node)


static func linked() -> String:
	if NetProfile.ticket == "" or not NetProfile.has_key():
		return ""
	return str(NetProfile.info.get("ws", ""))


static func sync_now() -> void :
	_force = true
	_next_poll = 0.0


func _ready() -> void :
	load_state()
	NetProfile.events.changed.connect(_on_profile)


static func load_state() -> void :
	var c =  ConfigFile.new()
	c.load(CFG)
	_seen = str(c.get_value("account", "ws", ""))
	synced_at = int(c.get_value("account", "at", 0))
	_sent = str(c.get_value("account", "sent", ""))


func _on_profile() -> void :
	var ws =  linked()
	if ws != "" and ws != _seen and state != State.BUSY:
		sync_now()


func _process(_dt: float) -> void :
	if state == State.BUSY:
		return
	var now =  Time.get_ticks_msec() / 1000.0
	if now < _next_poll:
		return
	_next_poll = now + POLL
	if linked() == "":
		return
	if now >= _next_full:
		_force = true
	if not _force and _hash(_trigger(snapshot())) == _sent:
		return
	_force = false
	_next_full = now + FULL_EVERY
	_fetch(1)


static func snapshot() -> Dictionary:
	var out =  {}
	var look =  ConfigFile.new()
	if look.load(Appearance.FILE) == OK and look.has_section("look"):
		var d =  {}
		for k in look.get_section_keys("look"):
			d[k] = look.get_value("look", k)
		out["look"] = d
	NetProfile.load_prefs()
	out["profile"] = {"nc": NetProfile.name_color, "cc": NetProfile.chat_color, "fx": NetProfile.chat_fx, 
		"hide": NetProfile.hidden}
	var lo =  ConfigFile.new()
	if lo.load(Loadout.PATH) == OK:
		var d =  {}
		for sec in ["loadout", "builds"]:
			if lo.has_section(sec):
				var part =  {}
				for k in lo.get_section_keys(sec):
					part[k] = str(lo.get_value(sec, k))
				d[sec] = part
		out["builds"] = d
	var net =  ConfigFile.new()
	if net.load(OnlinePanel.PREFS) == OK and net.has_section_key("net", "name"):
		out["name"] = str(net.get_value("net", "name"))
	out["owned"] = Ads.owned_ids()
	out["play"] = Ads.play_state()
	var ach =  _ach()
	if ach != null:
		var v: Variant = ach.call("export_data")
		if v is Dictionary:
			out["ach"] = v
	return out


static func merge(local: Dictionary, server: Dictionary, base: Dictionary, fresh: bool) -> Dictionary:
	var take =  {}
	for k: String in DOCS:
		if not server.has(k):
			continue
		var sh =  _hash(server[k])
		if not local.has(k):
			take[k] = server[k]
			continue
		var lh =  _hash(local[k])
		var bh =  str(base.get(k, ""))
		if sh != lh and (fresh or (lh == bh and sh != bh)):
			take[k] = server[k]
	for k: String in ["owned", "play", "ach"]:
		if server.has(k):
			take[k] = server[k]
	return take


static func apply(take: Dictionary) -> void :
	if take.get("look") is Dictionary:
		var d: Dictionary = take["look"]
		var c =  ConfigFile.new()
		for k in d:
			if Appearance.DEFAULT.has(k):
				c.set_value("look", str(k), d[k])
		c.save(Appearance.FILE)
		Appearance._current = {}
		Appearance.set_current(Appearance.load_from_disk())
	if take.get("profile") is Dictionary:
		var p: Dictionary = take["profile"]
		NetProfile.set_look(int(p.get("nc", 0)), int(p.get("cc", 0)), int(p.get("fx", 0)), int(p.get("hide", 0)))
	if take.get("builds") is Dictionary:
		var b: Dictionary = take["builds"]
		var c =  ConfigFile.new()
		for sec in ["loadout", "builds"]:
			if b.get(sec) is Dictionary:
				var part: Dictionary = b[sec]
				for k in part:
					c.set_value(sec, str(k), str(part[k]))
		c.save(Loadout.PATH)
		Loadout._loaded = false
		Loadout.load_from_disk()
		Loadout.save()
	if take.has("name"):
		var n =  str(take["name"]).strip_edges().left(NAME_MAX)
		if n != "":
			OnlinePanel.store_name(n)
	if take.get("owned") is Array:
		Ads.merge_owned(take["owned"])
	if take.get("play") is Dictionary:
		Ads.merge_play(take["play"])
	if take.get("ach") is Dictionary:
		var ach =  _ach()
		if ach != null:
			ach.call("import_data", take["ach"])


static func _ach() -> Script:
	if not _ach_looked:
		_ach_looked = true
		for g: Dictionary in ProjectSettings.get_global_class_list():
			if str(g.get("class", "")) == "Achievements":
				_ach_script = load(str(g.get("path", ""))) as Script
				break
	return _ach_script


static func _trigger(snap: Dictionary) -> Dictionary:
	var t =  snap.duplicate()
	t.erase("play")
	return t


static func _hash(v: Variant) -> String:
	return JSON.stringify(_sorted(v)).sha256_text().left(24)


static func _sorted(v: Variant) -> Variant:
	if v is Dictionary:
		var keys: Array = (v as Dictionary).keys()
		keys.sort()
		var out =  {}
		for k: Variant in keys:
			out[str(k)] = _sorted((v as Dictionary)[k])
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_sorted(x))
		return out
	if v is Color:
		return (v as Color).to_html(false)
	if v is float and is_finite(v) and float(v) == floorf(v) and absf(v) < 9e+15:
		return int(v)
	return v


static func _base(ws: String) -> Dictionary:
	var c =  ConfigFile.new()
	c.load(CFG)
	var b: Variant = c.get_value("base", ws.sha256_text().left(16), {})
	return b if b is Dictionary else {}


static func _has_base(ws: String) -> bool:
	var c =  ConfigFile.new()
	c.load(CFG)
	return c.has_section_key("base", ws.sha256_text().left(16))


static func _remember(ws: String, final: Dictionary) -> void :
	var b =  {}
	for k: String in DOCS:
		if final.has(k):
			b[k] = _hash(final[k])
	_seen = ws
	_sent = _hash(_trigger(final))
	synced_at = int(Time.get_unix_time_from_system())
	var c =  ConfigFile.new()
	c.load(CFG)
	c.set_value("base", ws.sha256_text().left(16), b)
	c.set_value("account", "ws", ws)
	c.set_value("account", "at", synced_at)
	c.set_value("account", "sent", _sent)
	c.save(CFG)


static func _set_state(s: State) -> void :
	state = s
	NetProfile.events.changed.emit()


static func _fail() -> void :
	_next_full = Time.get_ticks_msec() / 1000.0 + RETRY
	_set_state(State.FAILED)


static func _fetch(tries: int) -> void :
	_set_state(State.BUSY)
	_post("/rdb2/account", {}, func(code: int, d: Dictionary) -> void :
		if code != 200 or not bool(d.get("ok", false)) or not (d.get("data") is Dictionary):
			_fail()
			return
		_merge_and_put(str(d.get("ws", linked())), d["data"], int(d.get("rev", 0)), tries))


static func _merge_and_put(ws: String, server: Dictionary, rev: int, tries: int) -> void :
	var fresh =  not _has_base(ws)
	apply(merge(snapshot(), server, _base(ws), fresh))
	var final =  snapshot()
	if _hash(final) == _hash(server):
		_remember(ws, final)
		_set_state(State.OK)
		return
	_post("/rdb2/account/put", {"data": final, "rev": rev}, func(code: int, d: Dictionary) -> void :
		if code == 200 and bool(d.get("ok", false)):
			_remember(ws, final)
			_set_state(State.OK)
		elif code == 200 and str(d.get("err", "")) == "rev" and d.get("data") is Dictionary and tries > 0:
			_merge_and_put(ws, d["data"], int(d.get("rev", 0)), tries - 1)
		else:
			_fail())


static func _post(path: String, extra: Dictionary, done: Callable) -> void :
	if not is_instance_valid(_node):
		done.call(0, {})
		return
	var body =  {"u": Net.uid(), "k": NetProfile._pub}
	body.merge(extra)
	var h =  HTTPRequest.new()
	h.timeout = TIMEOUT
	_node.add_child(h)
	h.request_completed.connect( func(result: int, code: int, _hd: PackedStringArray, raw: PackedByteArray) -> void :
		var d: Variant = null
		if result == HTTPRequest.RESULT_SUCCESS:
			d = JSON.parse_string(raw.get_string_from_utf8())
		h.queue_free()
		done.call(code if result == HTTPRequest.RESULT_SUCCESS else 0, d if d is Dictionary else {}))
	if h.request(NetNews.api() + path, PackedStringArray(["content-type: application/json"]), HTTPClient.METHOD_POST, 
			JSON.stringify(body)) != OK:
		h.queue_free()
		done.call(0, {})
