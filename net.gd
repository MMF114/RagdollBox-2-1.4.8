class_name Net
extends Node

enum Mode{OFFLINE, HOST, CLIENT}
enum Msg{HELLO = 1, WELCOME, REJECT, READY, FULL, SNAP, DESPAWN, PING, PONG, PEERS, SPAWN, CMD = 32, ACK, SHOT, FIRE, HIT, HEALTH, DOLL_REQ, 
	MARKS, WOUNDS, DECALS, BLOOD, RESET, ABRADE, CLEAR, BLAST, TEAR, THROW, MELEE, MELEE_FX, TOOL, TOOL_FX, SOUND, WIPE, 
	RULES, ARM, GUARD, CHAT, SEVER, REPORT, NOTICE, LEVEL, LEVEL_CLEAR, MAP_REQ, MAP_PART, MED, RESPAWN, ITEMS, DROP, PROFILE, BOARD, 
	VSEAT, VLEFT, VDMG, LINK, ZOMBIE, ZHOLD, DANCE, LOADOUT, SHOVE, ARMOR, ARMOR_WISH, MATCH, MATCH_WISH, 
	LAMP, LAMP_WISH, REBORN, MOD_KEYS, MOD_KEY, MOD_UI, MOD_DO, MOD_WISH, BOLT, GUNSMITH, GUNSMITH_WISH, ZBITE, SANDBOX, MATCH_MARK, SECRET, SAW, CHOKE, AMMO, CARRY, GUTS, ACH, JOINED}

const PROTOCOL =  125

const DEFAULT_PORT =  26015
const MAX_PLAYERS =  16
const ID_WRAP =  60000
const DEFAULT_PLAYERS =  8
const TICK_RATE =  60
const SNAPSHOT_EVERY =  1
const PACKET_MAX =  1200
const SNAPSHOT_BUDGET =  2100
const CHANNELS =  3
const CH_EVENT =  0
const CH_STATE =  1
const CH_INPUT =  2
const PING_EVERY =  0.5
const INTERP_MIN_MS =  50.0
const INTERP_MAX_MS =  300.0
const CONNECT_TIMEOUT =  8.0
const DIRECT_TIMEOUT =  3.0
const JOIN_BUDGET =  8000
const PEERS_EVERY =  2.0
const HOST_BUDGET =  4
const RATE_MIN =  5.0
const RATE_WINDOW =  3.0
const RATE_STEP =  0.2
const OFFSET_WINDOW =  0.5
const LIGHT_BELOW =  54.0
const LIGHT_HOLD =  10
const RAGDOLL_EVERY_LIGHT =  2
const ENTRY_HEAD =  5
const SNAP_HEAD =  14
const SNAP_EVERY_MAX =  6
const LINK_EVERY =  0.25
const LINK_WINDOW =  15
const LINK_QUEUE_MS =  50.0
const LINK_CLEAR_MS =  30.0
const LINK_LOSS =  0.12
const LINK_HOLD =  1.0
const LINK_DRAIN_MS =  25.0
const LINK_PROBE =  10.0
const LINK_UP_AFTER =  3.0
const LINK_UP_MAX =  60.0
const IDENTITY =  "user://identity.cfg"
const PROFILE_BURST =  5
const PROFILE_WINDOW =  10000
const WISH_LIMITS =  {Msg.LOADOUT: 10, Msg.ARMOR_WISH: 10, Msg.MATCH_WISH: 10, Msg.LAMP_WISH: 10, Msg.GUNSMITH_WISH: 10, 
	Msg.LEVEL: 4, Msg.LEVEL_CLEAR: 2, Msg.CLEAR: 2, Msg.CHAT: 8, Msg.THROW: 4, Msg.DROP: 4, Msg.REPORT: 2, Msg.BOARD: 4, 
	Msg.MOD_KEY: 60, Msg.MOD_WISH: 200}
const HELLO_WAIT_MS =  15000
const READY_WAIT_MS =  600000
const IP_PEERS_MAX =  4
const PASS_TRIES =  5
const PASS_LOCK_MS =  60000
const IP_FULL =  "同一网络连接的玩家过多"
const LOADOUT_TEXT_MAX =  1024
const LOADOUT_PARTS_MAX =  12
const BUILDS_TEXT_MAX =  4096
const BUILDS_MAX =  64

static var events =  NetEvents.new()
static var mode =  Mode.OFFLINE
static var tick =  0
static var local_name =  "玩家"
static var max_players =  DEFAULT_PLAYERS
static var port =  DEFAULT_PORT
static var address =  ""
static var map_id =  ""
static var map_data =  {}
static var map_name =  ""
static var map_hash =  ""
static var mods_waiting =  false
static var no_mods =  false
static var room_password =  ""
static var _pass_fails =  {}
static var join_password =  ""
const NEED_PASS =  "该房间需要密码"
const BAD_PASS =  "密码错误"
static var map_builtin =  true
static var map_size =  0
static var map_got =  0
static var map_waiting =  false
static var map_loading =  false
static var world_ready =  false
static var peers =  {}
static var entities =  {}
static var sim =  NetSim.new()
static var last_error =  ""
static var wants_host =  false
static var dedicated =  false
static var nonce =  ""
static var factories =  {}
static var statics: Array[StaticBody3D] = []

static var rtt_ms =  0.0
static var interp_ms =  100.0
static var playback =  0.0
static var loss =  0.0
static var kbps_in =  0.0
static var kbps_out =  0.0
static var rate =  float(TICK_RATE)
static var light =  false
static var ragdoll_spacing =  1
static var queue_ms =  0.0
static var sent_by_type =  {}

static var _node: Net
static var _peer: ENetMultiplayerPeer
static var _connected =  false
static var _connect_t =  0.0
static var _handlers =  {}
static var _next_id =  1
static var _world_count =  0
static var _world_sum =  0
static var _pending_hello: Array = []
static var _last_seq =  -1
static var _seq_got =  0
static var _seq_lost =  0
static var _newest =  -1
static var _offset =  - INF
static var _jitter =  0.0
static var _starve =  0.0
static var _starving =  false
static var _host_count =  -1
static var _host_sum =  -1
static var _ping_t =  0.0
static var _bytes_in =  0
static var _bytes_out =  0
static var _rate_t =  0.0
static var _record_path =  ""
static var _pending_leave =  ""
static var _have_full =  false
static var _joined =  false
static var _full_tick =  0
static var _record: Array = []
static var _join =  {}
static var join_bytes =  0
static var relay_room =  ""
static var _direct_first =  false
static var _target_address =  ""
static var _target_port =  0
static var _peers_t =  0.0
static var _uid =  ""
static var _clock =  0.0
static var _clock_us =  0
static var _rate_ring: Array = []
static var _rate_ms0 =  -1
static var _owd_base =  -1
static var _owd_ring: Array[float] = []
static var _owd_bucket =  INF
static var _owd_bucket_s =  - INF
static var _link_queue =  INF
static var _link_got =  0
static var _link_lost =  0
static var _link_t =  0.0
static var _queue_now =  0.0
static var _link_every =  255
static var _win_cur =  - INF
static var _win_prev =  - INF
static var _win_s =  0.0
static var _load_us =  0
static var _load_ticks =  0
static var _behind =  0
static var _map_packed =  PackedByteArray()
static var _map_raw =  0
static var _map_buf =  PackedByteArray()


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	process_physics_priority = -100


static func _ensure() -> void :
	if is_instance_valid(_node):
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_node = Net.new()
	_node.name = "Net"
	tree.root.add_child.call_deferred(_node)


static func active() -> bool:
	return mode != Mode.OFFLINE


static func is_host() -> bool:
	return mode == Mode.HOST


static func is_client() -> bool:
	return mode == Mode.CLIENT


static func authority() -> bool:
	return mode != Mode.CLIENT


static func local_id() -> int:
	return _peer.get_unique_id() if _peer != null else 1


static func parse_args(args: PackedStringArray) -> String:
	var want =  ""
	for a in args:
		if a == "--host":
			want = "host"
		elif a.begins_with("--host="):
			want = "host"
			port = int(a.substr(7))
		elif a.begins_with("--join="):
			want = "join"
			_split_address(a.substr(7))
		elif a.begins_with("--netsim="):
			sim.configure(a.substr(9))
		elif a.begins_with("--name="):
			local_name = a.substr(7)
		elif a.begins_with("--players="):
			max_players = clampi(int(a.substr(10)), 2, MAX_PLAYERS)
		elif a.begins_with("--port="):
			port = int(a.substr(7))
		elif a.begins_with("--net-record="):
			_record_path = a.substr(13)
		elif a == "--no-vskip":
			NetPlayers.vert_skip = false
		elif a == "--dedicated":
			want = "host"
			dedicated = true
		elif a.begins_with("--room="):
			NetLobby.room_name = a.substr(7)
		elif a.begins_with("--official-key="):
			NetLobby.official_key = a.substr(15)
		elif a == "--private":
			NetLobby.public_room = false
		elif a.begins_with("--relay-room="):
			relay_room = a.substr(13)
			_direct_first = true
		elif a.begins_with("--relay-join="):
			want = "join"
			relay_room = a.substr(13)
			_direct_first = false
	NetRelay.parse_args(args)
	if NetLobby.official_key == "":
		NetLobby.official_key = OS.get_environment("RDB2_OFFICIAL_KEY")
	if want == "host":
		wants_host = true
	return want


static func _split_address(text: String) -> void :
	var t =  text.strip_edges()
	port = DEFAULT_PORT
	if t.begins_with("["):
		var close =  t.find("]")
		address = t.substr(1, close - 1)
		if close + 2 < t.length() and t[close + 1] == ":":
			port = int(t.substr(close + 2))
	elif t.count(":") == 1:
		address = t.get_slice(":", 0)
		port = int(t.get_slice(":", 1))
	else:
		address = t


static func host(entry_id: String, map: Dictionary) -> Error:
	leave("")
	_peer = ENetMultiplayerPeer.new()
	var err =  _peer.create_server(port, MAX_PLAYERS if dedicated else MAX_PLAYERS - 1, CHANNELS)
	if err != OK:
		_peer = null
		last_error = Lang.t("无法创建房间（端口 %d）") % port
		return err
	_peer.peer_connected.connect( func(id: int) -> void : _on_peer_connected(id))
	_peer.peer_disconnected.connect( func(id: int) -> void : _on_peer_disconnected(id))
	_ensure()
	mode = Mode.HOST
	wants_host = false
	tick = 0
	map_id = entry_id
	map_data = NetMaps.strip(map)
	var packed =  NetMaps.pack(map_data)
	map_hash = str(packed.hash)
	_map_packed = packed.packed
	_map_raw = int(packed.raw)
	map_size = _map_packed.size()
	map_builtin = NetMaps.builtin(entry_id)
	map_name = str(map_data.get("name", entry_id))
	peers = {1: {"name": local_name, "ready": true, "rtt": 0.0}}
	if not dedicated:
		peers[1].want = local_name
		peers[1].alias = "玩家1"
		peers[1].name = NetNames.shown(local_name, "玩家1")
	RoomRules.load_host()
	Match.on = Match.wanted and MatchMaps.has(entry_id) and not dedicated
	Match.wanted = false
	NetProfile.apply_host()
	last_error = ""
	NetLobby.room_id = "%08x%08x" % [randi(), randi()]
	if not dedicated and NetRelay.server != "" and NetRelay.server != "none":
		NetRelay.host_start(NetLobby.room_id)
	Engine.physics_ticks_per_second = TICK_RATE
	Engine.max_physics_steps_per_frame = maxi(GameSettings.physics_budget, HOST_BUDGET)
	_load_us = 0
	_load_ticks = 0
	_behind = 0
	light = OS.has_feature("mobile")
	events.changed.emit()
	events.peers_changed.emit()
	return OK


static func join_room(to: String, at_port: int, room: String) -> Error:
	relay_room = room
	_direct_first = true
	return join(to, at_port)


static func join(to: String = "", at_port: int = 0) -> Error:
	var room =  relay_room
	var direct =  _direct_first
	leave("")
	relay_room = room
	_direct_first = direct
	if to != "":
		address = to
	if at_port > 0:
		port = at_port
	_target_address = address
	_target_port = port
	if relay_room != "" and not _direct_first:
		return _join_relay()
	return _connect(address, port)


static func _join_relay() -> Error:
	var local =  NetRelay.client_start(relay_room)
	if local == 0:
		last_error = Lang.t(NetRelay.error)
		NetRelay.stop()
		return ERR_CANT_CONNECT
	return _connect("127.0.0.1", local)


static func via_relay() -> bool:
	return mode == Mode.CLIENT and NetRelay.active()


static func _connect(to: String, at_port: int) -> Error:
	if _peer != null:
		_peer.close()
	_peer = ENetMultiplayerPeer.new()
	var err =  _peer.create_client(to, at_port, CHANNELS)
	if err != OK:
		_peer = null
		last_error = Lang.t("无法连接 %s:%d") % [_target_address, _target_port]
		return err
	_peer.peer_disconnected.connect( func(id: int) -> void : _on_peer_disconnected(id))
	_ensure()
	mode = Mode.CLIENT
	_connected = false
	_connect_t = 0.0
	tick = 0
	last_error = ""
	Engine.physics_ticks_per_second = TICK_RATE
	events.changed.emit()
	return OK


static func leave(reason: String) -> void :
	if mode == Mode.OFFLINE and _peer == null:
		return
	if _peer != null:
		_peer.close()
	_peer = null
	NetRelay.stop()
	relay_room = ""
	_direct_first = false
	var was =  mode
	mode = Mode.OFFLINE
	mods_waiting = false
	no_mods = false
	ModSync.cancel()
	if was == Mode.CLIENT and not world_ready:
		Mods.end_session()
	peers.clear()
	entities.clear()
	statics.clear()
	_join.clear()
	_handlers.clear()
	factories.clear()
	_pending_hello.clear()
	sim.clear()
	_pending_leave = ""
	_have_full = false
	_joined = false
	world_ready = false
	nonce = ""
	_connected = false
	_newest = -1
	_offset = - INF
	_last_seq = -1
	_seq_got = 0
	_seq_lost = 0
	_starve = 0.0
	_reset_clock()
	light = false
	ragdoll_spacing = 1
	map_data = {}
	map_waiting = false
	map_loading = false
	map_got = 0
	map_size = 0
	_map_buf = PackedByteArray()
	_map_packed = PackedByteArray()
	RoomRules.reset_client()
	Match.reset()
	GameSettings.apply_physics()
	if reason != "":
		last_error = reason
	events.changed.emit()
	if was != Mode.OFFLINE:
		events.ended.emit(reason)


static func on(type: int, handler: Callable) -> void :
	_handlers[type] = handler


static func send_to(id: int, bytes: PackedByteArray, reliable: bool, channel: int = CH_EVENT) -> void :
	if _peer == null:
		return
	if sim.enabled():
		sim.push([0, id, bytes, reliable, channel], reliable)
		return
	_put(id, bytes, reliable, channel)


static func send_all(bytes: PackedByteArray, reliable: bool, channel: int = CH_EVENT) -> void :
	for id in peers:
		if id != 1 and bool(peers[id].ready):
			send_to(id, bytes, reliable, channel)


static func send_server(bytes: PackedByteArray, reliable: bool, channel: int = CH_EVENT) -> void :
	send_to(1, bytes, reliable, channel)


static func _put(id: int, bytes: PackedByteArray, reliable: bool, channel: int) -> void :
	if _peer == null:
		return
	if mode == Mode.HOST and bool(peers.get(id, {}).get("gone", false)):
		return
	_peer.set_target_peer(id)
	_peer.set_transfer_channel(channel)
	_peer.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable
		else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)
	if _peer.put_packet(bytes) == OK:
		_bytes_out += bytes.size() + 28
		var k =  (int(bytes[0]) if not bytes.is_empty() else -1) * (1 if reliable else -1)
		sent_by_type[k] = int(sent_by_type.get(k, 0)) + bytes.size() + 28


static func bind_world(root: Node) -> void :
	entities.clear()
	statics.clear()
	_next_id = 1
	var bodies: Array[RigidBody3D] = []
	_collect(root, bodies)
	for i in statics.size():
		statics[i].set_meta("net_static", i)
	_world_count = bodies.size()
	_world_sum = 0
	for rb in bodies:
		var e: NetEntity = rb.call("net_entity") if rb.has_method("net_entity") else NetBody.new(rb)
		_add(e, _next_free())
		var p =  rb.global_position
		_world_sum = (_world_sum + roundi(p.x * 100.0) * 7 + roundi(p.y * 100.0) * 13 + roundi(p.z * 100.0) * 31) & 2147483647
		if mode == Mode.CLIENT:
			e.call("make_replica")
	world_ready = true
	if mode == Mode.HOST:
		for id in _pending_hello:
			_welcome(id)
		_pending_hello.clear()
	elif mode == Mode.CLIENT:
		if _world_count != _host_count or _world_sum != _host_sum:
			push_warning("Net: world differs from the host's (%d/%d bodies)" % [_world_count, _host_count])
		send_server(NetWriter.new(Msg.READY).bytes(), true)
		NetProfile.send_to_host()


static func _collect(n: Node, out: Array[RigidBody3D]) -> void :
	if n is DollPart or n.has_meta("net_skip"):
		return
	if n is RigidBody3D:
		out.append(n as RigidBody3D)
	elif n is StaticBody3D:
		statics.append(n as StaticBody3D)
	for c in n.get_children():
		_collect(c, out)


static func _next_free() -> int:
	if _next_id > ID_WRAP:
		_next_id = _world_count + 1
	while entities.has(_next_id):
		_next_id += 1
	return _next_id


static func _add(e: NetEntity, id: int) -> void :
	e.id = id
	entities[id] = e
	if is_instance_valid(e.node):
		e.node.set_meta("net_id", id)
	_next_id = maxi(_next_id, id + 1)


static func _no_throttle(id: int) -> void :
	var pp =  _peer.get_peer(id) if _peer != null else null
	if pp != null:
		pp.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


static func _on_peer_connected(id: int) -> void :
	if mode != Mode.HOST:
		return
	_no_throttle(id)
	var pp =  _peer.get_peer(id) if _peer != null else null
	var ip =  pp.get_remote_address() if pp != null else ""
	peers[id] = {"name": "", "ready": false, "rtt": 0.0, "hello": false, "since": Time.get_ticks_msec(), "ip": ip}
	if _ip_peers(ip) > IP_PEERS_MAX:
		_reject(id, IP_FULL)


static func _loopback(ip: String) -> bool:
	return ip == "" or ip == "::1" or ip.begins_with("127.") or ip.begins_with("::ffff:127.")


static func _ip_peers(ip: String) -> int:
	if _loopback(ip):
		return 0
	var n =  0
	for q in peers.values():
		var d =  q as Dictionary
		if str(d.get("ip", "")) == ip and not bool(d.get("gone", false)):
			n += 1
	return n


static func _pass_locked(ip: String, now: int) -> bool:
	if _loopback(ip) or not _pass_fails.has(ip):
		return false
	var w: Array = _pass_fails[ip]
	if now - int(w[0]) > PASS_LOCK_MS:
		_pass_fails.erase(ip)
		return false
	return int(w[1]) >= PASS_TRIES


static func _pass_failed(ip: String, now: int) -> void :
	if _loopback(ip):
		return
	for k in _pass_fails.keys():
		if now - int((_pass_fails[k] as Array)[0]) > PASS_LOCK_MS:
			_pass_fails.erase(k)
	var w: Array = _pass_fails.get(ip, [now, 0])
	w[1] = int(w[1]) + 1
	_pass_fails[ip] = w


static func _on_peer_disconnected(id: int) -> void :
	if mode == Mode.CLIENT:
		if _pending_leave == "":
			_pending_leave = "与房主的连接已断开"
		return
	_join.erase(id)
	if peers.erase(id):
		RoomRules.member_left(id)
		events.peer_left.emit(id)
		_broadcast_peers()
		broadcast_rules()


func _physics_process(_dt: float) -> void :
	if _peer == null:
		return
	_poll()
	if mode == Mode.HOST:
		tick += 1
		_measure_load()
		if world_ready and tick % SNAPSHOT_EVERY == 0:
			_snapshot()
		_pump_join()
		if tick % TICK_RATE == 0:
			_drop_silent()
		_peers_t += _dt
		if _peers_t >= PEERS_EVERY:
			_peers_t = 0.0
			if peers.size() > 1:
				_broadcast_peers()


func _process(dt: float) -> void :
	if _peer == null:
		return
	_poll()
	_rate_t += dt
	if _rate_t >= 1.0:
		kbps_in = _bytes_in * 8.0 / 1000.0 / _rate_t
		kbps_out = _bytes_out * 8.0 / 1000.0 / _rate_t
		_bytes_in = 0
		_bytes_out = 0
		_rate_t = 0.0
		if _seq_got + _seq_lost > 0:
			loss = float(_seq_lost) / float(_seq_got + _seq_lost)
			_seq_got = 0
			_seq_lost = 0
	if mode != Mode.CLIENT:
		return
	if not _connected:
		_connect_t += dt
		var st =  _peer.get_connection_status()
		if st == MultiplayerPeer.CONNECTION_CONNECTED:
			_connected = true
			_no_throttle(1)
			var w =  NetWriter.new(Msg.HELLO)
			w.u16(PROTOCOL)
			w.text(local_name)
			w.text(loadout_text(Loadout.weapon_slots()))
			w.u32(NetBuild.id())
			w.text(uid())
			w.u8(1 if OS.has_feature("mobile") else 0)
			w.text(device())
			w.blob(Appearance.to_bytes(Appearance.current()))
			w.text(join_password)
			w.text(builds_text(Loadout.sent_builds()))
			send_server(w.bytes(), true)
		elif NetRelay.state == NetRelay.State.FAILED:
			leave(Lang.t(NetRelay.error))
		elif _direct_first and relay_room != "" and (st == MultiplayerPeer.CONNECTION_DISCONNECTED or _connect_t > DIRECT_TIMEOUT):
			_direct_first = false
			_connect_t = 0.0
			if _join_relay() != OK:
				leave(last_error)
			_pending_leave = ""
		elif st == MultiplayerPeer.CONNECTION_DISCONNECTED or _connect_t > CONNECT_TIMEOUT:
			leave(Lang.t("无法连接 %s:%d") % [_target_address, _target_port])
		return
	if _pending_leave != "":
		var why =  _pending_leave
		_pending_leave = ""
		leave(why)
		return
	_ping_t += dt
	if _ping_t >= PING_EVERY:
		_ping_t = 0.0
		var p =  NetWriter.new(Msg.PING)
		p.u32(Time.get_ticks_msec() & 4294967295)
		send_server(p.bytes(), false)
	if _have_full:
		_send_link(dt)
	_advance_playback(dt)


static func _poll() -> void :
	NetRelay.pump()
	_peer.poll()
	NetRelay.pump()
	if _pending_leave != "":
		var why =  _pending_leave
		_pending_leave = ""
		leave(why)
		return
	if sim.enabled():
		for item in sim.due():
			var it: Array = item
			if int(it[0]) == 0:
				_put(int(it[1]), it[2], bool(it[3]), int(it[4]))
			else:
				_dispatch(int(it[1]), it[2])
				if _peer == null or _pending_leave != "":
					return
	while _peer != null and _pending_leave == "" and _peer.get_available_packet_count() > 0:
		var from =  _peer.get_packet_peer()
		var reliable =  _peer.get_packet_mode() == MultiplayerPeer.TRANSFER_MODE_RELIABLE
		var pkt =  _peer.get_packet()
		_bytes_in += pkt.size() + 28
		if sim.enabled():
			sim.push([1, from, pkt], reliable)
		else:
			_dispatch(from, pkt)


static func _drop_silent() -> void :
	var now =  Time.get_ticks_msec()
	for id in peers.keys():
		var p: Dictionary = peers[id]
		if int(id) == 1 or bool(p.get("gone", false)) or bool(p.get("ready", false)):
			continue
		if bool(p.get("hello", false)):
			if now - int(p.get("welcomed", now)) < READY_WAIT_MS:
				continue
		elif now - int(p.get("since", now)) < HELLO_WAIT_MS:
			continue
		p.gone = true
		var pp =  _peer.get_peer(int(id)) if _peer != null else null
		if pp != null:
			pp.peer_disconnect_later()


static func _dispatch(from: int, pkt: PackedByteArray) -> void :
	if pkt.is_empty():
		return
	var r =  NetReader.new(pkt)
	var type =  r.u8()
	if mode == Mode.HOST:
		if from == 1 or not peers.has(from):
			return
		match type:
			Msg.HELLO:
				_on_hello(from, r)
			Msg.READY:
				_on_ready(from)
			Msg.MAP_REQ:
				_on_map_req(from)
			Msg.PROFILE:
				_on_profile(from, r)
			Msg.PING:
				var w =  NetWriter.new(Msg.PONG)
				w.u32(r.u32())
				w.u32(tick)
				send_to(from, w.bytes(), false)
			Msg.LINK:
				if bool(peers[from].ready):
					_on_link(from, r)
			_:
				if bool(peers[from].ready) and _handlers.has(type) and _wish_ok(from, type):
					(_handlers[type] as Callable).call(from, r)
	elif mode == Mode.CLIENT:
		match type:
			Msg.WELCOME:
				_on_welcome(r)
			Msg.MAP_PART:
				_on_map_part(r)
			Msg.REJECT:
				_pending_leave = r.text()
			Msg.FULL:
				_on_full(r)
			Msg.JOINED:
				_joined = true
			Msg.SNAP:
				_on_snap(r)
			Msg.DESPAWN:
				_on_despawn(r)
			Msg.SPAWN:
				_on_spawn(r)
			Msg.PONG:
				var sent =  r.u32()
				var now =  Time.get_ticks_msec() & 4294967295
				var sample =  float((now - sent) & 4294967295)
				rtt_ms = sample if rtt_ms <= 0.0 else lerpf(rtt_ms, sample, 0.2)
			Msg.PEERS:
				_on_peers(r)
			Msg.RULES:
				_on_rules(r)
			_:
				if _handlers.has(type):
					(_handlers[type] as Callable).call(1, r)


static func _on_hello(from: int, r: NetReader) -> void :
	if bool(peers[from].get("hello", false)) or bool(peers[from].get("gone", false)):
		return
	var proto =  r.u16()
	var who =  r.text().left(64).strip_edges().left(24)
	var kit_text =  r.text().left(LOADOUT_TEXT_MAX)
	var build =  r.u32()
	var id_text =  r.text().left(40)
	peers[from].mobile = r.u8() == 1
	var dev =  r.text().left(40)
	var look =  r.blob()
	var given =  r.text().left(64)
	var builds_t =  r.text().left(BUILDS_TEXT_MAX)
	if proto != PROTOCOL or not r.ok or build != NetBuild.id():
		_reject(from, "版本不一致，请更新游戏")
		return
	peers[from].loadout = []
	peers[from].dev = dev
	peers[from].look = Appearance.clean(look)
	if RoomRules.is_banned(id_text):
		_reject(from, "你已被禁止进入此房间")
		return
	if dedicated or RoomRules.global_bans:
		var until =  AcBans.until(id_text, dev)
		if until >= 0:
			_reject(from, "你已被永久封禁" if until == 0 else "你已被封禁")
			return
	if RoomRules.locked:
		_reject(from, "房间已锁定")
		return
	var ip =  str(peers[from].get("ip", ""))
	var now =  Time.get_ticks_msec()
	if room_password != "" and (given != room_password or _pass_locked(ip, now)):
		if given != "":
			_pass_failed(ip, now)
		_reject(from, BAD_PASS if given != "" else NEED_PASS)
		return
	var seated =  1 if dedicated else 2
	for q in peers.keys():
		var d: Dictionary = peers[q]
		if int(q) != 1 and int(q) != from and bool(d.get("hello", false)) and not bool(d.get("gone", false)):
			seated += 1
	if seated > max_players:
		_reject(from, "房间已满")
		return
	peers[from].loadout = clean_loadout(parse_loadout(kit_text))
	peers[from].builds = parse_builds(builds_t)
	peers[from].want = who
	peers[from].alias = "玩家%d" % peers.size()
	peers[from].name = NetNames.shown(who, str(peers[from].alias), NetNames.NAME_MAX, "" if _loopback(ip) else ip)
	peers[from].uid = id_text
	peers[from].nonce = Crypto.new().generate_random_bytes(16).hex_encode()
	peers[from].hello = true
	RoomRules.member_joined(from, str(peers[from].name), id_text)
	if world_ready:
		_welcome(from)
	else:
		_pending_hello.append(from)


static func _wish_ok(from: int, type: int) -> bool:
	var cap =  int(WISH_LIMITS.get(type, 0))
	if cap <= 0:
		return true
	var p: Dictionary = peers[from]
	var now =  Time.get_ticks_msec()
	var wins: Dictionary = p.get("wish_win", {})
	var win: Array = wins.get(type, [now, 0])
	if now - int(win[0]) > 1000:
		win = [now, 0]
	win[1] = int(win[1]) + 1
	wins[type] = win
	p.wish_win = wins
	return int(win[1]) <= cap


static func _on_profile(from: int, r: NetReader) -> void :
	var p: Dictionary = peers[from]
	if not bool(p.get("hello", false)):
		return
	var now =  Time.get_ticks_msec()
	var win: Array = p.get("profile_win", [now, 0])
	if now - int(win[0]) > PROFILE_WINDOW:
		win = [now, 0]
	if int(win[1]) >= PROFILE_BURST:
		return
	win[1] = int(win[1]) + 1
	p.profile_win = win
	var nc =  r.u8()
	var cc =  r.u8()
	var fx =  r.u8()
	var hide =  r.u16()
	var ticket =  r.text()
	var pub =  r.text()
	var sig =  r.blob()
	if not r.ok:
		return
	var bits =  NetProfile.verify(ticket, pub, sig, str(p.get("nonce", "")))
	p.nc = NetProfile.allowed_color(nc, bits | NetProfile.AD)
	p.cc = NetProfile.allowed_color(cc, bits | NetProfile.AD)
	p.fx = NetProfile.allowed_fx(fx, bits | NetProfile.AD)
	p.bd = NetProfile.cap(bits & ~ hide & NetProfile.ALL_BITS)
	_broadcast_peers()


static func _reject(id: int, why: String) -> void :
	var w =  NetWriter.new(Msg.REJECT)
	w.text(why)
	send_to(id, w.bytes(), true)
	if peers.has(id):
		peers[id].gone = true
		peers[id].ready = false
	_peer.get_peer(id).peer_disconnect_later()


static func _welcome(id: int) -> void :
	peers[id].welcomed = Time.get_ticks_msec()
	var w =  NetWriter.new(Msg.WELCOME)
	w.u32(tick)
	w.u8(TICK_RATE)
	w.u8(max_players)
	w.text(map_id)
	w.u32(_world_count)
	w.u32(_world_sum)
	w.text(map_name)
	w.text(map_hash)
	w.u32(_map_packed.size())
	w.u32(_map_raw)
	w.boolean(map_builtin)
	w.text(str(peers[id].get("nonce", "")))
	ModSync.write(w, ModSync.host_list())
	send_to(id, w.bytes(), true)


static func _on_map_req(id: int) -> void :
	if not bool(peers[id].get("hello", false)) or bool(peers[id].ready) or bool(peers[id].get("map_sent", false)):
		return
	peers[id].map_sent = true
	var data =  _map_packed
	var at =  0
	while at < data.size():
		var from =  at
		join_push(id, func() -> PackedByteArray:
			var w =  NetWriter.new(Msg.MAP_PART)
			w.u32(from)
			w.blob(data.slice(from, mini(from + NetMaps.CHUNK, data.size())))
			return w.bytes())
		at += NetMaps.CHUNK


static func _on_welcome(r: NetReader) -> void :
	var server_tick =  r.u32()
	r.u8()
	max_players = r.u8()
	map_id = r.text()
	_host_count = r.u32()
	_host_sum = r.u32()
	map_name = r.text()
	map_hash = r.text()
	map_size = r.u32()
	_map_raw = r.u32()
	map_builtin = r.boolean()
	nonce = r.text()
	var mods =  ModSync.read(r)
	if not r.ok or _map_raw > NetMaps.RAW_MAX or map_size > NetMaps.PACKED_MAX or not NetMaps.valid_hash(map_hash):
		_pending_leave = "房主发送的数据不完整"
		return
	tick = server_tick
	if no_mods and not mods.is_empty():
		_pending_leave = "该房间已启用模组"
		return
	if not ModSync.plan(mods):
		if not events.mods_needed.get_connections().is_empty():
			mods_waiting = true
			events.mods_needed.emit()
			return
		_pending_leave = "房主启用了你未安装的模组"
		return
	ModSync.apply()
	_after_mods()


static func mods_ready() -> void :
	if mode != Mode.CLIENT or not mods_waiting:
		return
	mods_waiting = false
	ModSync.apply()
	_after_mods()


static func _after_mods() -> void :
	var local: Variant = NetMaps.find_local(map_hash, map_id)
	if local != null:
		map_data = local
		events.welcomed.emit()
		return
	if not map_builtin and not events.map_needed.get_connections().is_empty():
		map_waiting = true
		events.map_needed.emit()
		return
	request_map()


static func request_map() -> void :
	if mode != Mode.CLIENT or map_loading:
		return
	map_waiting = false
	map_loading = true
	map_got = 0
	_map_buf = PackedByteArray()
	send_server(NetWriter.new(Msg.MAP_REQ).bytes(), true)


static func map_progress() -> float:
	return clampf(float(map_got) / float(maxi(map_size, 1)), 0.0, 1.0)


static func _on_map_part(r: NetReader) -> void :
	var at =  r.u32()
	var part =  r.blob()
	if not map_loading or not r.ok:
		return
	if at != map_got or map_got + part.size() > map_size:
		_pending_leave = "地图下载失败"
		return
	_map_buf.append_array(part)
	map_got += part.size()
	if map_got < map_size:
		return
	map_loading = false
	var map: Variant = NetMaps.unpack(_map_buf, _map_raw, map_hash)
	if map == null:
		_pending_leave = "地图下载失败"
		return
	NetMaps.save_cache(map_hash, _map_buf, _map_raw)
	_map_buf = PackedByteArray()
	map_data = map
	events.welcomed.emit()


static func _on_ready(id: int) -> void :
	if not bool(peers[id].get("hello", false)) or bool(peers[id].ready):
		return
	for e in entities.values():
		if (e as NetEntity).spawn_kind >= 0 and (e as NetEntity).alive():
			send_to(id, _spawn_msg(e as NetEntity), true)
	for gone in range(1, _world_count + 1):
		if not entities.has(gone) or not (entities[gone] as NetEntity).alive():
			var d =  NetWriter.new(Msg.DESPAWN)
			d.u16(gone)
			send_to(id, d.bytes(), true)
	peers[id].ready = true
	broadcast_rules()
	events.peer_ready.emit(id)
	var w =  NetWriter.new(Msg.FULL)
	w.u32(tick)
	var list: Array = entities.values()
	w.u16(list.size())
	for e in list:
		_write_entry(w, e as NetEntity)
	send_to(id, w.bytes(), true)
	join_push(id, func() -> PackedByteArray: return NetWriter.new(Msg.JOINED).bytes())
	_broadcast_peers()


static func catching_up() -> bool:
	return mode == Mode.CLIENT and not (_have_full and _joined)


static func recording() -> bool:
	return _record_path != ""


static func host_tick() -> int:
	return tick if mode != Mode.CLIENT else maxi(_newest, 0)


static func join_push(id: int, producer: Callable) -> void :
	if not _join.has(id):
		_join[id] = []
	(_join[id] as Array).append(producer)


static func joining(id: int) -> bool:
	return _join.has(id)


static func _pump_join() -> void :
	for id in _join.keys():
		var q: Array = _join[id]
		if not peers.has(id):
			_join.erase(id)
			continue
		var spent =  0
		while not q.is_empty() and spent < JOIN_BUDGET:
			var bytes: PackedByteArray = (q.pop_front() as Callable).call()
			if bytes.is_empty():
				continue
			send_to(id, bytes, true)
			spent += bytes.size()
			join_bytes += bytes.size()
		if q.is_empty():
			_join.erase(id)


static func _on_full(r: NetReader) -> void :
	var t =  r.u32()
	var n =  r.u16()
	_read_entries(r, t, n)
	_newest = maxi(_newest, t)
	playback = float(t) - interp_ms / 1000.0 * rate
	_full_tick = t
	_have_full = true


static func _broadcast_peers() -> void :
	var w =  NetWriter.new(Msg.PEERS)
	w.u8(peers.size())
	for id in peers:
		if id != 1 and _peer != null and _peer.get_peer(id) != null:
			peers[id].rtt = _peer.get_peer(id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
		w.u32(id)
		w.text(str(peers[id].name))
		w.u16(roundi(float(peers[id].rtt)))
		var look =  NetProfile.style_of(peers[id])
		w.u8(int(look.nc))
		w.u8(int(look.cc))
		w.u8(int(look.fx))
		w.u16(int(look.bd))
	send_all(w.bytes(), true)
	events.peers_changed.emit()


static func uid() -> String:
	if _uid != "":
		return _uid
	if OS.is_debug_build():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--uid="):
				_uid = a.substr(6)
				return _uid
	var cfg =  ConfigFile.new()
	cfg.load(IDENTITY)
	_uid = str(cfg.get_value("net", "uid", ""))
	if _uid.length() < 16:
		_uid = "%08x%08x%08x" % [randi(), randi(), Time.get_ticks_usec() & 4294967295]
		cfg.set_value("net", "uid", _uid)
		cfg.save(IDENTITY)
	return _uid


static func device() -> String:
	if OS.is_debug_build():
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--dev="):
				return a.substr(6)
	var raw =  OS.get_unique_id()
	if raw == "":
		return ""
	return ("rdb2-device|" + raw).sha256_text().left(32)


static func _rules_msg() -> PackedByteArray:
	var w =  NetWriter.new(Msg.RULES)
	var raw =  var_to_bytes(RoomRules.pack())
	w.blob(raw.compress(FileAccess.COMPRESSION_ZSTD))
	w.u32(raw.size())
	return w.bytes()


static func broadcast_rules() -> void :
	if mode != Mode.HOST:
		return
	RoomRules.serial += 1
	send_all(_rules_msg(), true)
	events.rules_changed.emit()


static func _on_rules(r: NetReader) -> void :
	var packed =  r.blob()
	var raw_size =  r.u32()
	if not r.ok or raw_size > 1024 * 1024:
		return
	var d: Variant = bytes_to_var(packed.decompress(raw_size, FileAccess.COMPRESSION_ZSTD))
	if d is Dictionary:
		RoomRules.unpack(d)
		events.rules_changed.emit()


static func kick(id: int, ban: bool) -> void :
	if mode != Mode.HOST or id == 1 or not peers.has(id) or _peer == null:
		return
	if ban:
		var key =  str(peers[id].get("uid", ""))
		if key != "":
			RoomRules.banned[key] = str(peers[id].get("name", ""))
	_reject(id, "你已被禁止进入此房间" if ban else "你已被房主移出房间")


static func kick_for(id: int, why: String) -> void :
	if mode != Mode.HOST or id == 1 or not peers.has(id) or _peer == null:
		return
	_reject(id, why)


static func peer_rtt(id: int) -> float:
	if id == local_id():
		return 0.0 if mode == Mode.HOST else rtt_ms
	if mode == Mode.HOST and _peer != null and _peer.get_peer(id) != null:
		return float(_peer.get_peer(id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	return float(peers.get(id, {}).get("rtt", 0.0))


static func _on_peers(r: NetReader) -> void :
	var n =  r.u8()
	var got =  {}
	for i in n:
		var id =  r.u32()
		got[id] = {"name": r.text(), "ready": true, "rtt": float(r.u16())}
		got[id].nc = r.u8()
		got[id].cc = r.u8()
		got[id].fx = r.u8()
		got[id].bd = r.u16()
	if r.ok:
		peers = got
		events.peers_changed.emit()


static func _snapshot() -> void :
	var gone: Array[int] = []
	var cand: Array[NetEntity] = []
	var sending =  peers.size() >= 2
	for id in entities:
		var e: NetEntity = entities[id]
		if not e.alive():
			gone.append(id)
		elif sending and e.needs_send(tick):
			e.priority += e.weight()
			cand.append(e)
	for id in gone:
		entities.erase(id)
		var d =  NetWriter.new(Msg.DESPAWN)
		d.u16(id)
		send_all(d.bytes(), true)
	if not sending:
		return
	cand.sort_custom( func(a: NetEntity, b: NetEntity) -> bool: return a.priority > b.priority)
	var spent =  0
	var fresh: Array[NetEntity] = []
	for e in cand:
		var payload =  _payload(e)
		if payload.is_empty():
			continue
		if spent + payload.size() + ENTRY_HEAD > SNAPSHOT_BUDGET:
			break
		spent += payload.size() + ENTRY_HEAD
		e.entry = payload
		e.entry_tick = tick
		e.priority = 0.0
		e.sent_tick = tick
		fresh.append(e)
	var shared: Array[PackedByteArray] = []
	var packed =  false
	for id in peers:
		if id == 1 or not bool(peers[id].ready):
			continue
		var p: Dictionary = peers[id]
		var every =  int(p.get("every", 1))
		var owed: Dictionary = p.get("owed", {})
		if every <= 1 and owed.is_empty():
			if not packed:
				shared = _pack(fresh, ragdoll_every(), 1)
				packed = true
			_send_snap(id, p, shared)
			continue
		for e in fresh:
			owed[e.id] = true
		p.owed = owed
		if tick < int(p.get("next", 0)):
			continue
		p.next = tick + every
		var list: Array[NetEntity] = []
		var used =  0
		for eid in owed.keys():
			var e: NetEntity = entities.get(eid)
			if e == null or e.entry_tick < 0 or tick - e.entry_tick > 255:
				owed.erase(eid)
				continue
			if used + e.entry.size() + ENTRY_HEAD > SNAPSHOT_BUDGET:
				continue
			used += e.entry.size() + ENTRY_HEAD
			list.append(e)
			owed.erase(eid)
		_send_snap(id, p, _pack(list, every + ragdoll_every() - 1, every))


static func _payload(e: NetEntity) -> PackedByteArray:
	var payload =  NetWriter.new()
	e.write_state(payload)
	if payload.size() > 1000:
		push_error("Net: entity %d state is %d bytes" % [e.id, payload.size()])
		return PackedByteArray()
	return payload.bytes()


static func _write_entry(w: NetWriter, e: NetEntity) -> void :
	var payload =  _payload(e)
	if payload.is_empty():
		return
	w.u16(e.id)
	w.u8(0)
	w.u16(payload.size())
	w.raw(payload)


static func _pack(list: Array[NetEntity], spacing: int, every: int) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var body =  NetWriter.new()
	var count =  0
	for e in list:
		var size =  e.entry.size() + ENTRY_HEAD
		if count > 0 and (body.size() + size > PACKET_MAX - SNAP_HEAD or count == 255):
			out.append(_snap_packet(body, count, spacing, every))
			body = NetWriter.new()
			count = 0
		body.u16(e.id)
		body.u8(tick - e.entry_tick)
		body.u16(e.entry.size())
		body.raw(e.entry)
		count += 1
	out.append(_snap_packet(body, count, spacing, every))
	return out


static func _snap_packet(body: NetWriter, count: int, spacing: int, every: int) -> PackedByteArray:
	var w =  NetWriter.new(Msg.SNAP)
	w.u16(0)
	w.u32(tick)
	w.u32(Time.get_ticks_msec() & 4294967295)
	w.u8(spacing)
	w.u8(every)
	w.u8(count)
	w.raw(body.bytes())
	return w.bytes()


static func _send_snap(id: int, p: Dictionary, packets: Array[PackedByteArray]) -> void :
	var seq =  int(p.get("seq", 0))
	for pkt in packets:
		var b =  pkt
		b.encode_u16(1, seq)
		seq = (seq + 1) & 65535
		send_to(id, b, false, CH_STATE)
	p.seq = seq


static func _on_snap(r: NetReader) -> void :
	var seq =  r.u16()
	var t =  r.u32()
	var host_ms =  r.u32()
	var spacing =  r.u8()
	var every =  r.u8()
	var n =  r.u8()
	if not r.ok:
		return
	ragdoll_spacing = clampi(spacing, 1, 8)
	if _last_seq >= 0:
		var gap =  (seq - _last_seq) & 65535
		if gap < 32768:
			_seq_lost += maxi(gap - 1, 0)
			_link_lost += maxi(gap - 1, 0)
			_last_seq = seq
		elif gap > 65504:
			_link_lost = maxi(_link_lost - 1, 0)
	else:
		_last_seq = seq
	_seq_got += 1
	_link_got += 1
	_link_every = mini(_link_every, every)
	_read_entries(r, t, n)
	if t > _newest:
		_newest = t
		_measure_rate(t, host_ms)
	_measure_queue(host_ms)
	var sample =  float(t) - _host_clock()
	var s =  Time.get_ticks_usec() / 1000000.0
	_win_cur = maxf(_win_cur, sample)
	if s - _win_s >= OFFSET_WINDOW:
		_win_prev = _win_cur
		_win_cur = sample
		_win_s = s
	_offset = maxf(_win_prev, _win_cur)
	if _queue_now < LINK_QUEUE_MS:
		_jitter = lerpf(_jitter, (_offset - sample) / rate * 1000.0, 0.05)


static func _measure_rate(t: int, host_ms: int) -> void :
	if _rate_ms0 < 0:
		_rate_ms0 = host_ms
	var s =  float((host_ms - _rate_ms0) & 4294967295) / 1000.0
	if _rate_ring.size() > 1 and s - float(_rate_ring[-2][0]) < RATE_STEP:
		_rate_ring[-1] = [s, float(t)]
	else:
		_rate_ring.append([s, float(t)])
	while _rate_ring.size() > 2 and s - float(_rate_ring[1][0]) >= RATE_WINDOW:
		_rate_ring.pop_front()
	var span =  float(_rate_ring[-1][0]) - float(_rate_ring[0][0])
	if span < RATE_WINDOW * 0.5:
		return
	var seen =  (float(_rate_ring[-1][1]) - float(_rate_ring[0][1])) / span
	rate = clampf(seen, RATE_MIN, float(TICK_RATE))


static func _measure_queue(host_ms: int) -> void :
	var d =  ((Time.get_ticks_msec() & 4294967295) - host_ms) & 4294967295
	if _owd_base < 0:
		_owd_base = d
	var rel =  float(((d - _owd_base + 2147483648) & 4294967295) - 2147483648)
	var s =  Time.get_ticks_msec() / 1000.0
	if s - _owd_bucket_s >= 1.0:
		if _owd_bucket < INF:
			_owd_ring.append(_owd_bucket)
			while _owd_ring.size() > LINK_WINDOW:
				_owd_ring.pop_front()
		_owd_bucket = INF
		_owd_bucket_s = s
	_owd_bucket = minf(_owd_bucket, rel)
	var floor_ms =  _owd_bucket
	for v in _owd_ring:
		floor_ms = minf(floor_ms, v)
	_queue_now = rel - floor_ms
	_link_queue = minf(_link_queue, _queue_now)


static func _send_link(dt: float) -> void :
	_link_t += dt
	if _link_t < LINK_EVERY:
		return
	_link_t = 0.0
	if _link_got + _link_lost == 0 or _link_queue == INF:
		return
	var w =  NetWriter.new(Msg.LINK)
	w.u16(clampi(roundi(_link_queue), 0, 65000))
	w.u8(clampi(roundi(255.0 * _link_lost / float(_link_got + _link_lost)), 0, 255))
	w.u8(_link_every)
	send_server(w.bytes(), false)
	queue_ms = _link_queue
	_link_queue = INF
	_link_every = 255
	_link_got = 0
	_link_lost = 0


static func _on_link(from: int, r: NetReader) -> void :
	var q =  float(r.u16())
	var lost =  float(r.u8()) / 255.0
	var seen =  r.u8()
	if not r.ok:
		return
	var p: Dictionary = peers[from]
	var now =  Time.get_ticks_msec() / 1000.0
	p.link_loss = lerpf(float(p.get("link_loss", 0.0)), lost, 0.3)
	p.link_q = q
	var every =  int(p.get("every", 1))
	var wait =  float(p.get("up_wait", LINK_UP_AFTER))
	var cut =  false
	var was_cutting =  bool(p.get("cutting", false))
	if q > LINK_QUEUE_MS:
		p.calm = 0.0
		var ref =  float(p.get("q_ref", -1.0))
		if seen < every:
			pass
		elif not bool(p.get("cutting", false)):
			cut = true
		elif ref < 0.0:
			p.q_ref = q
		elif q > ref - LINK_DRAIN_MS:
			cut = true
		else:
			p.q_ref = q
	elif float(p.link_loss) > LINK_LOSS:
		p.calm = 0.0
		p.cutting = false
		cut = seen >= every and now - float(p.get("link_at", -1000000000.0)) >= LINK_HOLD
	elif q < LINK_CLEAR_MS and float(p.link_loss) < LINK_LOSS * 0.5:
		p.cutting = false
		p.calm = float(p.get("calm", 0.0)) + LINK_EVERY
		if every > 1 and float(p.calm) >= wait:
			if now - float(p.get("link_at", -1000000000.0)) > LINK_PROBE * 2.0:
				p.up_wait = LINK_UP_AFTER
			every -= 1
			p.calm = 0.0
			p.up_at = now
	else:
		p.cutting = false
		p.calm = 0.0
	if cut and every < SNAP_EVERY_MAX:
		if not was_cutting and now - float(p.get("up_at", -1000000000.0)) < LINK_PROBE:
			p.up_wait = minf(wait * 2.0, LINK_UP_MAX)
		every = mini(every * 2, SNAP_EVERY_MAX)
		p.cutting = true
		p.q_ref = -1.0
		p.link_at = now
	p.every = every


static func _host_clock() -> float:
	var us =  Time.get_ticks_usec()
	if _clock_us > 0:
		_clock += float(us - _clock_us) / 1000000.0 * rate
	_clock_us = us
	return _clock


static func _reset_clock() -> void :
	rate = float(TICK_RATE)
	_clock = 0.0
	_clock_us = 0
	_rate_ring.clear()
	_rate_ms0 = -1
	_owd_base = -1
	_owd_ring.clear()
	_owd_bucket = INF
	_owd_bucket_s = - INF
	_link_queue = INF
	_link_got = 0
	_link_lost = 0
	_link_t = 0.0
	_queue_now = 0.0
	_link_every = 255
	queue_ms = 0.0
	_win_cur = - INF
	_win_prev = - INF
	_win_s = 0.0


static func _measure_load() -> void :
	var us =  Time.get_ticks_usec()
	_load_ticks += 1
	if _load_us == 0:
		_load_us = us
		_load_ticks = 0
		return
	if us - _load_us < 1000000:
		return
	var tps =  _load_ticks * 1000000.0 / float(us - _load_us)
	_load_us = us
	_load_ticks = 0
	if tps < LIGHT_BELOW:
		_behind = LIGHT_HOLD
	else:
		_behind = maxi(_behind - 1, 0)
	light = OS.has_feature("mobile") or _behind > 0


static func ragdoll_every() -> int:
	return RAGDOLL_EVERY_LIGHT if light and mode == Mode.HOST else 1


static func ragdoll_turn(id: int) -> bool:
	return (tick + id) % ragdoll_every() == 0


static func _read_entries(r: NetReader, t: int, n: int) -> void :
	for i in n:
		var id =  r.u16()
		var age =  r.u8()
		var len =  r.u16()
		var at =  r.position()
		if not r.ok:
			return
		var e: NetEntity = entities.get(id)
		if e != null:
			e.read_state(t - age, r)
		r.seek(at + len)


static func spawn(e: NetEntity, kind: int, data: PackedByteArray) -> int:
	e.spawn_kind = kind
	e.spawn_data = data
	_add(e, _next_free())
	send_all(_spawn_msg(e), true)
	return e.id


static func _spawn_msg(e: NetEntity) -> PackedByteArray:
	var w =  NetWriter.new(Msg.SPAWN)
	w.u16(e.id)
	w.u8(e.spawn_kind)
	w.blob(e.spawn_data)
	return w.bytes()


static func _on_spawn(r: NetReader) -> void :
	var id =  r.u16()
	var kind =  r.u8()
	var data =  r.blob()
	if not r.ok or entities.has(id) or not factories.has(kind):
		return
	var e: NetEntity = (factories[kind] as Callable).call(id, data)
	if e != null:
		e.spawn_kind = kind
		e.spawn_data = data
		_add(e, id)


static func entity_of(n: Node) -> int:
	while n != null:
		if n.has_meta("net_id"):
			return int(n.get_meta("net_id"))
		n = n.get_parent()
	return 0


static func loadout_text(slots: Array) -> String:
	var parts: Array[String] = []
	for pair in slots:
		var mods =  Gunsmith.tag_of(pair as Array)
		parts.append("%d:%s%s" % [int(pair[0]), str(pair[1]), ":" + mods if mods != "" else ""])
	return "|".join(parts)


static func builds_text(builds: Dictionary) -> String:
	var parts: Array[String] = []
	for id in builds:
		var b =  Gunsmith.clean(str(id), str(builds[id]))
		if b != "" and parts.size() < BUILDS_MAX:
			parts.append("%s:%s" % [id, b])
	return "|".join(parts)


static func parse_builds(text: String) -> Dictionary:
	var out =  {}
	var parts =  text.left(BUILDS_TEXT_MAX).split("|", false)
	for i in mini(parts.size(), BUILDS_MAX):
		var kv =  parts[i].split(":")
		if kv.size() != 2 or not Gunsmith.can_modify(kv[0]):
			continue
		var b =  Gunsmith.clean(kv[0], kv[1])
		if b != "":
			out[kv[0]] = b
	return out


static func parse_loadout(text: String) -> Array:
	var out =  []
	var parts =  text.left(LOADOUT_TEXT_MAX).split("|", false)
	for i in mini(parts.size(), LOADOUT_PARTS_MAX):
		var kv =  parts[i].split(":")
		var id =  Loadout.retired_id(kv[1]) if kv.size() >= 2 else ""
		if kv.size() >= 2 and kv.size() <= 3 and WeaponDef.known(id) and WeaponDef.load_weapon(id) != null:
			out.append(Gunsmith.tagged([int(kv[0]), id], Gunsmith.clean(id, kv[2]) if kv.size() == 3 else ""))
		if out.size() >= 6:
			break
	return out


static func clean_loadout(slots: Array) -> Array:
	var out =  []
	var seen =  {}
	for pair in slots:
		var key =  int(pair[0])
		var id =  str(pair[1])
		if seen.has(key):
			continue
		var ok =  false
		if key == Loadout.FISTS_KEY:
			ok = id == Loadout.FISTS
		elif key == 2:
			ok = Loadout.PRIMARY.has(id)
		elif key == 3:
			ok = Loadout.SECONDARY.has(id)
		elif key == 4:
			ok = Loadout.SPECIAL.has(id)
		elif key == Loadout.TOOL_KEY:
			ok = id == Loadout.TOOL
		if ok and id != "":
			seen[key] = true
			out.append(pair)
	return out


static func _on_despawn(r: NetReader) -> void :
	var id =  r.u16()
	var e: NetEntity = entities.get(id)
	if e != null:
		entities.erase(id)
		e.release()


static func _advance_playback(dt: float) -> void :
	if not _have_full or _newest < 0 or _offset == - INF:
		return
	var interval_ms =  1000.0 * maxi(SNAPSHOT_EVERY, ragdoll_spacing) / rate
	interp_ms = clampf(interval_ms * 2.0 + _jitter * 2.0 + _starve, INTERP_MIN_MS, INTERP_MAX_MS)
	var target =  minf(_host_clock() + _offset - interp_ms / 1000.0 * rate, float(_newest))
	var err =  target - playback
	if err > rate * 0.25:
		playback = target
	else:
		playback += dt * rate * (1.0 + clampf(err * 0.02, -0.5 if err < - rate * 0.25 else -0.08, 0.08))
	var starved =  playback >= float(_newest)
	playback = minf(playback, float(_newest))
	if starved and not _starving and _queue_now < LINK_QUEUE_MS:
		_starve = minf(_starve + 10.0, 150.0)
	elif not starved:
		_starve = maxf(_starve - dt * 2.0, 0.0)
	_starving = starved
	for e in entities.values():
		(e as NetEntity).present(playback)
	if _record_path != "" and playback >= _full_tick:
		_record_frame()


static func _record_frame() -> void :
	var row: Array = [playback, rtt_ms, interp_ms, loss, kbps_in]
	for id in entities:
		var ent =  entities[id] as NetEntity
		if ent == null or not ent.alive():
			continue
		if ent is NetPlayer:
			var np =  ent as NetPlayer
			if np.owner_id == local_id():
				if is_instance_valid(np.player) and np.player.camera != null:
					var me =  np.player.global_position
					var pl =  np.player
					var lift: float = pl.avatar.foot_ground.call("eye_lift") if pl.avatar != null and pl.avatar.foot_ground != null else 0.0
					row.append([-1, me.x, me.y, me.z, 0.0, 0.0, 0.0, 1.0, me.y, pl.camera.global_position.y, 
						pl.avatar.global_position.y if pl.avatar != null else me.y, pl.net_smooth.y, 1.0 if pl.crouching else 0.0, lift])
				continue
			var at =  np.state.pos
			var node_y =  np.player.global_position.y if is_instance_valid(np.player) else at.y
			var head =  np.player.avatar.part("head") if is_instance_valid(np.player) and np.player.avatar != null else null
			row.append([id, at.x, at.y, at.z, 0.0, 0.0, 0.0, 1.0, node_y, head.global_position.y if head != null else node_y])
			continue
		var xf: Transform3D
		if ent is NetVehicle:
			if (ent as NetVehicle).predicting():
				continue
			xf = (ent as NetVehicle).car.global_transform
		elif ent is NetBody:
			xf = (ent as NetBody).body.global_transform
		elif ent.ragdoll_of() != null:
			xf = ent.ragdoll_of().body("pelvis").global_transform
		else:
			continue
		var q =  xf.basis.get_rotation_quaternion()
		row.append([id, xf.origin.x, xf.origin.y, xf.origin.z, q.x, q.y, q.z, q.w])
	_record.append(row)


func _veh_report() -> Dictionary:
	var nv =  NetVehicles.current
	if not is_instance_valid(nv):
		return {}
	var cars: Dictionary = NetBot.current.cars_seen if is_instance_valid(NetBot.current) else {}
	return {"acks": nv.acks, "corrections": nv.corrections, "err_sum_mm": nv.err_sum * 1000.0, "worst_mm": nv.worst * 1000.0, 
		"rot_worst_deg": rad_to_deg(nv.rot_worst), "log": nv.log, "ticks": nv.predicted_ticks, "trace": nv.trace, "replays": nv.replays, 
		"bot": NetBot.current.car_log if is_instance_valid(NetBot.current) else [], "cars": cars, 
		"soak": NetBot.current.soak_log if is_instance_valid(NetBot.current) else []}


func _bot_down_log() -> Array:
	return NetBot.current.down_log if is_instance_valid(NetBot.current) else []


func _exit_tree() -> void :
	if _record_path != "" and not _record.is_empty():
		var f =  FileAccess.open(_record_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_record))
		var np =  NetPlayers.current
		if is_instance_valid(np):
			var g =  FileAccess.open(_record_path + ".pred.json", FileAccess.WRITE)
			if g != null:
				g.store_string(JSON.stringify({"corrections": np.corrections, "vskip": np.vert_skipped, 
					"worst_mm": np.worst_correction * 1000.0, "acks": np.acks, 
					"err_sum_mm": np.err_sum * 1000.0, "log": np.log, 
					"shots": NetCombat.current.shot_log if is_instance_valid(NetCombat.current) else [], 
					"aim": NetCombat.current.aim_log if is_instance_valid(NetCombat.current) else [], 
					"down": _bot_down_log(), "veh": _veh_report()}))


static func status_line() -> String:
	match mode:
		Mode.HOST:
			return "net: host :%d  %d/%d  out %.0f kbps  entities %d%s" % [
				port, peers.size(), max_players, kbps_out, entities.size(), "  light" if light else ""]
		Mode.CLIENT:
			return "net: client %s:%d%s  rtt %.0f ms  interp %.0f ms  host %.0f Hz  snap %.0f Hz  queue %.0f ms  loss %.1f%%  in %.0f kbps%s" % [
				_target_address, _target_port, " relay" if NetRelay.active() else "", rtt_ms, interp_ms, rate, 
				rate / maxf(ragdoll_spacing, 1), queue_ms, loss * 100.0, kbps_in, 
				("  sim " + sim.describe()) if sim.enabled() else ""]
	return ""
