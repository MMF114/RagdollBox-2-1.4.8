class_name NetNames
extends Node

const PATH =  "/rdb2/name"
const TIMEOUT =  25.0
const NAME_MAX =  24
const ROOM_MAX =  32
const ASKS_PER_IP =  4
const ASK_WINDOW_MS =  600000

static var current: NetNames
static var _verdicts =  {}
static var _asked =  {}
static var _ip_asks =  {}

var _flying =  {}


func _ready() -> void :
	current = self
	if Net.is_host():
		for key in _asked.keys():
			_ask(str(_asked[key]))


func _exit_tree() -> void :
	if current == self:
		current = null
	_asked.clear()


static func shown(text: String, fallback: String, max_length: int = NAME_MAX, asker =  "") -> String:
	var t =  text.strip_edges()
	if t == "" or not Moderation.check(t, max_length):
		return fallback
	var key =  t.to_lower()
	if _verdicts.has(key):
		return t if bool(_verdicts[key]) else fallback
	if not _asked.has(key):
		if asker != "" and not _asker_ok(asker):
			return fallback
		_asked[key] = t
		if is_instance_valid(current) and Net.is_host():
			current._ask(t)
	return fallback


static func _asker_ok(ip: String) -> bool:
	var now =  Time.get_ticks_msec()
	for k in _ip_asks.keys():
		if now - int((_ip_asks[k] as Array)[0]) > ASK_WINDOW_MS:
			_ip_asks.erase(k)
	var w: Array = _ip_asks.get(ip, [now, 0])
	if int(w[1]) >= ASKS_PER_IP:
		return false
	w[1] = int(w[1]) + 1
	_ip_asks[ip] = w
	return true


func _ask(t: String) -> void :
	var key =  t.to_lower()
	if _flying.has(key) or _verdicts.has(key):
		return
	var req =  HTTPRequest.new()
	req.timeout = TIMEOUT
	add_child(req)
	_flying[key] = req
	req.request_completed.connect( func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void :
		var ok =  true
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var d: Variant = JSON.parse_string(body.get_string_from_utf8())
			if d is Dictionary and (d as Dictionary).has("ok"):
				ok = bool(d.ok)
		_done(key, ok))
	if req.request(NetLobby.URL + PATH, ["content-type: application/json"], HTTPClient.METHOD_POST, 
			JSON.stringify({"name": t})) != OK:
		_done(key, true)


func _done(key: String, ok: bool) -> void :
	var req: HTTPRequest = _flying.get(key)
	_flying.erase(key)
	if is_instance_valid(req):
		req.queue_free()
	_verdicts[key] = ok
	_asked.erase(key)
	_apply()


func _apply() -> void :
	if not Net.is_host():
		return
	var changed =  false
	for id in Net.peers:
		var p: Dictionary = Net.peers[id]
		if not p.has("want"):
			continue
		var ip =  str(p.get("ip", ""))
		var n =  shown(str(p.want), str(p.alias), NAME_MAX, "" if Net._loopback(ip) else ip)
		if n != str(p.get("name", "")):
			p.name = n
			if RoomRules.members.has(id):
				RoomRules.members[id].name = n
			changed = true
	if changed:
		Net._broadcast_peers()
	Net.broadcast_rules()
