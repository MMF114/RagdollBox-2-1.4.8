class_name NetRelay
extends RefCounted

enum State{OFF, HOSTING, JOINING, JOINED, FAILED}

const DEFAULT_SERVER =  "38.9.96.165"
const DEFAULT_PORT =  26016
const HOST_REG =  1
const JOIN =  2
const C2H =  3
const H2C =  4
const CLOSE =  5
const PING =  6
const REG_OK =  129
const JOIN_OK =  130
const NEW_SESSION =  131
const PONG =  134
const REG_EVERY =  2.0
const JOIN_EVERY =  0.4
const SESSION_IDLE =  30.0
const MAX_READ =  512

static var server =  DEFAULT_SERVER
static var server_port =  DEFAULT_PORT
static var state =  State.OFF
static var error =  ""
static var local_port =  0
static var registered =  false

static var _link: PacketPeerUDP
static var _local: PacketPeerUDP
static var _room =  PackedByteArray()
static var _secret =  PackedByteArray()
static var _sessions =  {}
static var _seen =  {}
static var _timer =  0.0
static var _last_ms =  0
static var _enet_ip =  ""
static var _enet_port =  0


static func parse_args(args: PackedStringArray) -> void :
	for a in args:
		if a.begins_with("--relay="):
			var t =  a.substr(8)
			server = t.get_slice(":", 0)
			if t.contains(":"):
				server_port = int(t.get_slice(":", 1))


static func active() -> bool:
	return state != State.OFF


static func room_bytes(hex: String) -> PackedByteArray:
	var b =  hex.hex_decode()
	b.resize(8)
	return b


static func _open_link() -> bool:
	_link = PacketPeerUDP.new()
	var ip =  server if server.is_valid_ip_address() else IP.resolve_hostname(server, IP.TYPE_IPV4)
	if ip == "" or _link.connect_to_host(ip, server_port) != OK:
		_link = null
		error = "无法连接中转服务器"
		return false
	return true


static func host_start(room_hex: String) -> void :
	stop()
	_room = room_bytes(room_hex)
	_secret = Crypto.new().generate_random_bytes(8)
	if not _open_link():
		state = State.FAILED
		return
	state = State.HOSTING
	registered = false
	_timer = REG_EVERY
	_last_ms = Time.get_ticks_msec()


static func client_start(room_hex: String) -> int:
	stop()
	_room = room_bytes(room_hex)
	if not _open_link():
		state = State.FAILED
		return 0
	_local = PacketPeerUDP.new()
	if _local.bind(0, "127.0.0.1") != OK:
		stop()
		state = State.FAILED
		error = "无法连接中转服务器"
		return 0
	local_port = _local.get_local_port()
	state = State.JOINING
	_timer = JOIN_EVERY
	_last_ms = Time.get_ticks_msec()
	_enet_ip = ""
	_enet_port = 0
	return local_port


static func stop() -> void :
	if _link != null and state == State.HOSTING:
		for sid in _sessions:
			_send_session(CLOSE, int(sid), PackedByteArray())
	for sock in _sessions.values():
		(sock as PacketPeerUDP).close()
	_sessions.clear()
	_seen.clear()
	if _link != null:
		_link.close()
	if _local != null:
		_local.close()
	_link = null
	_local = null
	state = State.OFF
	registered = false
	local_port = 0
	error = ""


static func pump() -> void :
	if _link == null:
		return
	var now =  Time.get_ticks_msec()
	var dt =  (now - _last_ms) / 1000.0
	_last_ms = now
	if state == State.HOSTING:
		_pump_host(dt)
	elif state == State.JOINING or state == State.JOINED:
		_pump_client(dt)


static func _pump_host(dt: float) -> void :
	_timer += dt
	if _timer >= REG_EVERY:
		_timer = 0.0
		var reg =  PackedByteArray([HOST_REG])
		reg.append_array(_room)
		reg.append_array(_secret)
		_link.put_packet(reg)
		var t =  Time.get_ticks_msec() / 1000.0
		for sid in _seen.keys():
			if t - float(_seen[sid]) > SESSION_IDLE:
				_drop(int(sid))
	var n =  0
	while _link.get_available_packet_count() > 0 and n < MAX_READ:
		n += 1
		var pkt =  _link.get_packet()
		if pkt.is_empty():
			continue
		match pkt[0]:
			H2C:
				if pkt.size() < 5:
					continue
				var sid =  _be32(pkt, 1)
				var sock =  _session(sid)
				if sock != null:
					sock.put_packet(pkt.slice(5))
					_seen[sid] = Time.get_ticks_msec() / 1000.0
			NEW_SESSION:
				if pkt.size() >= 5:
					_session(_be32(pkt, 1))
			CLOSE:
				if pkt.size() >= 5:
					_drop(_be32(pkt, 1))
			REG_OK:
				registered = pkt.size() >= 2 and pkt[1] == 0
	for sid in _sessions:
		var sock =  _sessions[sid] as PacketPeerUDP
		var m =  0
		while sock.get_available_packet_count() > 0 and m < MAX_READ:
			m += 1
			_send_session(H2C, int(sid), sock.get_packet())


static func _session(sid: int) -> PacketPeerUDP:
	if _sessions.has(sid):
		return _sessions[sid]
	if _sessions.size() >= 64:
		return null
	var sock =  PacketPeerUDP.new()
	if sock.bind(0, "127.0.0.1") != OK:
		return null
	sock.set_dest_address("127.0.0.1", Net.port)
	_sessions[sid] = sock
	_seen[sid] = Time.get_ticks_msec() / 1000.0
	return sock


static func _drop(sid: int) -> void :
	var sock =  _sessions.get(sid) as PacketPeerUDP
	if sock != null:
		sock.close()
	_sessions.erase(sid)
	_seen.erase(sid)


static func _send_session(kind: int, sid: int, payload: PackedByteArray) -> void :
	var out =  PackedByteArray([kind, (sid >> 24) & 255, (sid >> 16) & 255, (sid >> 8) & 255, sid & 255])
	out.append_array(payload)
	_link.put_packet(out)


static func _be32(b: PackedByteArray, at: int) -> int:
	return (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3]


static func _pump_client(dt: float) -> void :
	if state == State.JOINING:
		_timer += dt
		if _timer >= JOIN_EVERY:
			_timer = 0.0
			var j =  PackedByteArray([JOIN])
			j.append_array(_room)
			_link.put_packet(j)
	var n =  0
	while _link.get_available_packet_count() > 0 and n < MAX_READ:
		n += 1
		var pkt =  _link.get_packet()
		if pkt.is_empty():
			continue
		match pkt[0]:
			C2H:
				if _enet_port != 0:
					_local.set_dest_address(_enet_ip, _enet_port)
					_local.put_packet(pkt.slice(1))
			JOIN_OK:
				if pkt.size() >= 2 and pkt[1] == 0:
					state = State.JOINED
				elif state == State.JOINING:
					state = State.FAILED
					error = "中转服务器上不存在该房间" if pkt.size() >= 2 and pkt[1] == 1 else "房间已满"
	n = 0
	while _local != null and _local.get_available_packet_count() > 0 and n < MAX_READ:
		n += 1
		var pkt =  _local.get_packet()
		_enet_ip = _local.get_packet_ip()
		_enet_port = _local.get_packet_port()
		if state == State.JOINED:
			var out =  PackedByteArray([C2H])
			out.append_array(pkt)
			_link.put_packet(out)
