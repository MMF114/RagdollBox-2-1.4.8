class_name NetChat
extends Node

signal said(peer: int, who: String, text: String, look: Dictionary)

const MAX_CHARS =  120
const BURST =  4.0
const REFILL =  1.5
const BLOCK_PATH =  "user://blocked.cfg"
const SEEN_LINES =  10
const REPORT_PATH =  "/rdb2/report"
const REPORT_GAP_MS =  300000

static var current: NetChat
static var block_rev =  0
static var _blocked =  {}
static var _blocks_loaded =  false
static var _seen =  {}
static var _reported =  {}

var _bucket =  {}


func _ready() -> void :
	current = self
	if Net.is_host():
		Net.on(Net.Msg.CHAT, _on_request)
		Net.events.peer_left.connect(_on_peer_left)
	elif Net.is_client():
		Net.on(Net.Msg.CHAT, _on_line)


func _exit_tree() -> void :
	if Net.events.peer_left.is_connected(_on_peer_left):
		Net.events.peer_left.disconnect(_on_peer_left)
	if current == self:
		current = null


static func clean(text: String, limit: int = MAX_CHARS) -> String:
	var out =  ""
	for ch in text.left(limit * 4 + 16):
		var c =  ch.unicode_at(0)
		if c < 32 or c == 127 or (c >= 8203 and c <= 8207) or (c >= 8234 and c <= 8238)\
		or (c >= 8294 and c <= 8297):
			continue
		out += ch
	return out.strip_edges().left(limit)


func say(text: String) -> void :
	var t =  clean(text)
	if t == "":
		return
	if Net.is_host():
		_accept(1, t)
	elif Net.is_client():
		var w =  NetWriter.new(Net.Msg.CHAT)
		w.text(t)
		Net.send_server(w.bytes(), true)


static func bid_of(uid: String) -> String:
	return uid.sha256_text().left(16) if uid != "" else ""


static func key_of(peer: int) -> String:
	var m: Dictionary = RoomRules.members.get(peer, {})
	var bid =  bid_of(str(m.get("uid", "")))
	if bid == "":
		bid = str(m.get("bid", ""))
	return bid if bid != "" else "s%d" % peer


static func is_blocked(peer: int) -> bool:
	_load_blocks()
	return peer != Net.local_id() and _blocked.has(key_of(peer))


static func set_blocked(peer: int, on: bool) -> void :
	_load_blocks()
	var key =  key_of(peer)
	if on:
		_blocked[key] = str((RoomRules.members.get(peer, {}) as Dictionary).get("name", ""))
	else:
		_blocked.erase(key)
	block_rev += 1
	var cfg =  ConfigFile.new()
	for k in _blocked:
		if not str(k).begins_with("s"):
			cfg.set_value("blocked", str(k), str(_blocked[k]))
	cfg.save(BLOCK_PATH)


static func _load_blocks() -> void :
	if _blocks_loaded:
		return
	_blocks_loaded = true
	var cfg =  ConfigFile.new()
	if cfg.load(BLOCK_PATH) == OK and cfg.has_section("blocked"):
		for k in cfg.get_section_keys("blocked"):
			_blocked[k] = str(cfg.get_value("blocked", k, ""))


static func _remember(peer: int, t: String) -> void :
	var lines: Array = _seen.get(peer, [])
	lines.append(t)
	if lines.size() > SEEN_LINES:
		lines.pop_front()
	_seen[peer] = lines


static func reported_recently(peer: int) -> bool:
	var key =  key_of(peer)
	return _reported.has(key) and Time.get_ticks_msec() - int(_reported[key]) < REPORT_GAP_MS


static func report(peer: int) -> void :
	var key =  key_of(peer)
	_reported[key] = Time.get_ticks_msec()
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var body =  {"name": clean(str((RoomRules.members.get(peer, {}) as Dictionary).get("name", "")), 24), 
		"bid": "" if key.begins_with("s") else key, "room": NetLobby.room_name.left(48), 
		"lines": (_seen.get(peer, []) as Array).duplicate(), "by": Net.uid(), "build": NetBuild.id()}
	var h =  HTTPRequest.new()
	h.timeout = 20.0
	tree.root.add_child(h)
	h.request_completed.connect( func(_r: int, _c: int, _hd: PackedStringArray, _b: PackedByteArray) -> void :
		h.queue_free())
	if h.request(NetNews.api() + REPORT_PATH, PackedStringArray(["content-type: application/json"]), 
			HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		h.queue_free()


func _on_request(from: int, r: NetReader) -> void :
	var t =  clean(r.text())
	if r.ok:
		_accept(from, t)


func _accept(peer: int, t: String) -> void :
	if t == "" or not RoomRules.allowed(peer, "chat") or not Moderation.check(t, MAX_CHARS) or not _spend(peer):
		return
	var who =  clean(str(Net.peers.get(peer, {}).get("name", "")), 24)
	if not ModScripts.chat(peer, who, t):
		return
	var look =  NetProfile.style_of(Net.peers.get(peer, {}))
	var w =  NetWriter.new(Net.Msg.CHAT)
	w.u32(peer)
	w.text(who)
	w.text(t)
	w.u8(int(look.nc))
	w.u8(int(look.cc))
	w.u8(int(look.fx))
	w.u16(int(look.bd))
	Net.send_all(w.bytes(), true)
	if Net.dedicated:
		print("chat %s: %s" % [who, t])
	else:
		_remember(peer, t)
		said.emit(peer, who, t, look)


func _spend(peer: int) -> bool:
	var now =  Time.get_ticks_msec() / 1000.0
	var b: Array = _bucket.get(peer, [BURST, now])
	var left =  minf(BURST, float(b[0]) + (now - float(b[1])) / REFILL)
	if left < 1.0:
		_bucket[peer] = [left, now]
		return false
	_bucket[peer] = [left - 1.0, now]
	return true


func _on_peer_left(peer: int) -> void :
	_bucket.erase(peer)
	_seen.erase(peer)


func _on_line(_from: int, r: NetReader) -> void :
	var peer =  r.u32()
	var who =  clean(r.text(), 24)
	var t =  clean(r.text())
	var nc =  r.u8()
	var cc =  r.u8()
	var fx =  r.u8()
	var bd =  r.u16()
	var look =  NetProfile.style_of({"nc": nc, "cc": cc, "fx": fx, "bd": bd})
	if r.ok and t != "":
		_remember(peer, t)
		said.emit(peer, who, t, look)
