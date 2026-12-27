class_name NetLobby
extends Node

const URL =  "http://" + NetRelay.DEFAULT_SERVER + ":26017"
const EVERY =  10.0
const LAN_PORT =  26014
const LAN_WAIT =  0.6
const ASK =  "RDB2?"
const ANSWER =  "RDB2!"
const DESC_MAX =  60

static var room_name =  ""
static var room_desc =  ""
static var public_room =  true
static var official_key =  ""
static var room_id =  ""
static var closed =  false
static var current: NetLobby

var _http: HTTPRequest
var _t =  EVERY
var _busy =  false
var _lan: PacketPeerUDP
var _was_public =  true


func _ready() -> void :
	current = self
	_was_public = public_room
	if room_id == "":
		room_id = "%08x%08x" % [randi(), randi()]
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	add_child(_http)
	_http.request_completed.connect( func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void : _busy = false)
	if public_room and not Net.map_builtin and not closed:
		NetMaps.upload_cover(self, Net.map_hash, MapCatalog.find(Net.map_id), Net.map_data)
	if public_room and not Net.dedicated:
		_lan = PacketPeerUDP.new()
		_lan.set_broadcast_enabled(true)
		if _lan.bind(LAN_PORT, "0.0.0.0") != OK:
			_lan = null


func _exit_tree() -> void :
	if _lan != null:
		_lan.close()


func announce_soon() -> void :
	_t = EVERY


func _process(dt: float) -> void :
	if not Net.is_host():
		return
	if _was_public != public_room:
		_was_public = public_room
		if not public_room and not _busy:
			_send(true)
		if public_room and _lan == null and not Net.dedicated:
			_lan = PacketPeerUDP.new()
			_lan.set_broadcast_enabled(true)
			if _lan.bind(LAN_PORT, "0.0.0.0") != OK:
				_lan = null
		_t = EVERY
	if not public_room:
		return
	_answer_lan()
	_t += dt
	if _t < EVERY or _busy:
		return
	_t = 0.0
	_send(false)


func _answer_lan() -> void :
	if _lan == null:
		return
	while _lan.get_available_packet_count() > 0:
		if _lan.get_packet().get_string_from_utf8() != ASK or not _private(_lan.get_packet_ip()):
			continue
		_lan.set_dest_address(_lan.get_packet_ip(), _lan.get_packet_port())
		_lan.put_packet((ANSWER + JSON.stringify(_room())).to_utf8_buffer())


func _send(gone: bool) -> void :
	if closed:
		return
	_busy = true
	if _http.request(NetNews.api() + "/rdb2/announce", ["content-type: application/json"], HTTPClient.METHOD_POST, 
			JSON.stringify(_payload(gone))) != OK:
		_busy = false


static func _room() -> Dictionary:
	var n =  Net.peers.size() - (1 if Net.dedicated else 0)
	var shown =  NetNames.shown(room_name, "", NetNames.ROOM_MAX) if room_name != "" else str(Net.peers.get(1, {}).get("name", ""))
	return {"name": shown, "port": Net.port, "players": n, 
		"max": Net.max_players, "map": str(Net.map_data.get("name", Net.map_id)), "ver": NetBuild.id(), 
		"id": room_id, "locked": RoomRules.locked, "mh": Net.map_hash, "mb": Net.map_builtin, "msz": Net.map_size, 
		"mode": ("fps" if Match.fps() else "match") if Match.on else "sandbox", "kind": Match.kind() if Match.on else 0, 
		"desc": room_desc.strip_edges() if Moderation.check(room_desc, DESC_MAX) else ""}


static func _payload(gone: bool) -> Dictionary:
	var p =  _room()
	p.merge({"key": official_key, "closed": gone, "lan": local_ipv4().slice(0, 4)})
	return p


static func find(owner: Node, done: Callable) -> void :
	var got =  {"left": 2, "net": [], "you": "", "ok": false, "lan": []}
	if closed:
		got["left"] = 1
	var part =  func() -> void :
		got["left"] -= 1
		done.call(_merge(got["net"], str(got["you"]), got["lan"]), bool(got["ok"]), int(got["left"]) == 0)
	var scan =  LanScan.new()
	scan.done = func(rooms: Array) -> void :
		got["lan"] = rooms
		part.call()
	owner.add_child(scan)
	if closed:
		return
	_fetch(owner, func(rooms: Array, you: String, ok: bool) -> void :
		got["net"] = rooms
		got["you"] = you
		got["ok"] = ok
		part.call())


static func _fetch(owner: Node, done: Callable) -> void :
	var h =  HTTPRequest.new()
	h.timeout = 8.0
	owner.add_child(h)
	h.request_completed.connect( func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void :
		h.queue_free()
		var data: Variant = null
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			data = JSON.parse_string(body.get_string_from_utf8())
		if data is Dictionary and bool(data.get("off", false)):
			closed = true
			done.call([], str(data.get("you", "")), false)
		elif data is Dictionary and data.get("rooms") is Array:
			closed = false
			done.call(data.rooms, str(data.get("you", "")), true)
		else:
			done.call([], "", false))
	if h.request(NetNews.api() + "/rdb2/list") != OK:
		h.queue_free()
		done.call([], "", false)


static func _merge(net: Array, you: String, lan: Array) -> Array:
	var out: Array = []
	var ids =  {}
	for r in lan:
		out.append(r)
		ids[str(r.get("id", ""))] = true
	for r in net:
		if not r is Dictionary:
			continue
		var room: Dictionary = r.duplicate()
		var id =  str(room.get("id", ""))
		if id != "" and ids.has(id):
			continue
		var inside: Variant = room.get("lan")
		if inside is Array and not (inside as Array).is_empty():
			room["ip"] = _nearest(inside)
			room["local"] = true
		elif _same_site(str(room.get("ip", "")), you) and _on_lan(room, lan):
			continue
		out.append(room)
	out.sort_custom( func(a: Dictionary, b: Dictionary) -> bool:
		var ra =  _rank(a)
		var rb =  _rank(b)
		return ra > rb if ra != rb else int(a.get("players", 0)) > int(b.get("players", 0)))
	return out


static func _rank(r: Dictionary) -> int:
	return 2 if bool(r.get("official", false)) else (1 if bool(r.get("local", false)) else 0)


static func _on_lan(room: Dictionary, lan: Array) -> bool:
	for r in lan:
		if int(r.get("port", 0)) == int(room.get("port", -1)) and str(r.get("name", "")) == str(room.get("name", "")):
			return true
	return false


static func _nearest(addrs: Array) -> String:
	var mine =  local_ipv4()
	for a in addrs:
		var s =  str(a)
		for m in mine:
			if m.substr(0, m.rfind(".")) == s.substr(0, s.rfind(".")):
				return s
	return str(addrs[0])


static func _same_site(a: String, b: String) -> bool:
	if a == "" or b == "":
		return false
	if a.contains(":") and b.contains(":"):
		return _prefix64(a) == _prefix64(b)
	return a == b


static func _prefix64(a: String) -> String:
	var halves =  a.to_lower().split("::")
	var head =  halves[0].split(":", false)
	var tail =  halves[1].split(":", false) if halves.size() > 1 else PackedStringArray()
	var groups: Array = Array(head)
	for _i in maxi(8 - head.size() - tail.size(), 0):
		groups.append("0")
	groups.append_array(Array(tail))
	var out: Array[String] = []
	for g in groups.slice(0, 4):
		out.append("%x" % str(g).hex_to_int())
	return ":".join(out)


static func _private(ip: String) -> bool:
	var o =  ip.split(".")
	if o.size() != 4:
		return false
	var a =  int(o[0])
	var b =  int(o[1])
	return a == 10 or a == 127 or a == 26 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b < 32) or (a == 169 and b == 254) or (a == 100 and b >= 64 and b < 128)


static func local_ipv4() -> Array[String]:
	var out: Array[String] = []
	for a in IP.get_local_addresses():
		if not a.contains(":") and not a.begins_with("127.") and not a.begins_with("169.254.") and a != "0.0.0.0":
			out.append(a)
	return out


static func lan_targets() -> Array[String]:
	var out: Array[String] = ["255.255.255.255", "127.0.0.1"]
	for a in local_ipv4():
		var b =  a.substr(0, a.rfind(".")) + ".255"
		if not out.has(b):
			out.append(b)
	return out


class LanScan extends Node:
	var done: Callable
	var _udp =  PacketPeerUDP.new()
	var _t0 =  0
	var _asks =  0
	var _rooms =  {}

	func _ready() -> void :
		_t0 = Time.get_ticks_msec()
		_udp.set_broadcast_enabled(true)
		if _udp.bind(0, "0.0.0.0") != OK:
			_finish()

	func _process(_dt: float) -> void :
		var t =  (Time.get_ticks_msec() - _t0) / 1000.0
		if _asks < 3 and t >= _asks * 0.2:
			_asks += 1
			for to in NetLobby.lan_targets():
				_udp.set_dest_address(to, NetLobby.LAN_PORT)
				_udp.put_packet(NetLobby.ASK.to_utf8_buffer())
		while _udp.get_available_packet_count() > 0:
			var text =  _udp.get_packet().get_string_from_utf8()
			var ip =  _udp.get_packet_ip()
			if not text.begins_with(NetLobby.ANSWER):
				continue
			var r: Variant = JSON.parse_string(text.substr(NetLobby.ANSWER.length()))
			if r is Dictionary:
				var key =  str(r.get("id", ip))
				if not _rooms.has(key):
					r["ip"] = ip
					r["local"] = true
					_rooms[key] = r
		if t >= NetLobby.LAN_WAIT:
			_finish()

	func _finish() -> void :
		set_process(false)
		_udp.close()
		done.call(_rooms.values())
		queue_free()
