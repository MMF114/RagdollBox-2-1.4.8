class_name NetPlayers
extends Node

const KIND_PLAYER =  1
const CMD_REDUNDANCY =  4
const QUEUE_MAX =  64
const QUEUE_CATCH_UP =  2
const EXTRA_PER_TICK =  4
const EXTRA_FLOOD =  12
const QUEUE_FLOOD =  16
const CMD_BUDGET =  24.0
const TOLERANCE =  0.02
const DOLL_TOLERANCE =  0.15
const DOLL_HOLD =  30
const HISTORY =  128
const TELEPORT =  8.0
const VERT_SLOP =  0.12
const VERT_VY =  3.5
const VERT_PATIENCE =  30
const REFIT_GAP_MS =  600

var main: Node3D
var _refit_at =  {}
var _refit_due =  {}
var _wish_at =  {}
var _wish_due =  false
var corrections =  0
var worst_correction =  0.0
var last_error =  0.0
var acks =  0
var err_sum =  0.0
static var vert_skip =  true
var vert_skipped =  0
var _vert_since =  -1
static var current: NetPlayers
var log: Array = []
var starved =  0
var doubled =  0
var host_ticks =  0

var _root: Node3D
var _local: Player
var _remote =  {}
var _seq =  0
var _sent: Array[NetCmd] = []
var _hist =  {}
var _was_dead =  false
var _revive_pending =  false
var _was_down =  false
var _recover_hold =  0


func setup(game: Node3D, local: Player) -> void :
	main = game
	_local = local


func _ready() -> void :
	current = self
	process_physics_priority = 100
	_root = Node3D.new()
	_root.name = "Players"
	main.add_child(_root)
	Net.factories[KIND_PLAYER] = _make
	Cheats.load_wish()
	if Net.is_host():
		Net.on(Net.Msg.CMD, _on_cmd)
		Net.on(Net.Msg.LEVEL, _on_level_wish)
		Net.on(Net.Msg.LEVEL_CLEAR, _on_level_clear)
		Net.on(Net.Msg.RESPAWN, _on_respawn_wish)
		Net.on(Net.Msg.LOADOUT, _on_loadout_wish)
		Net.on(Net.Msg.SHOVE, Shove.on_request)
		Net.on(Net.Msg.CARRY, PlayerCarry.on_request)
		Net.on(Net.Msg.CHOKE, ChokeHold.on_op)
		NetArmor.setup()
		NetLamp.setup()
		NetGunsmith.setup()
		StuckBolts.setup()
		Net.events.peer_ready.connect(_on_peer_ready)
		Net.events.peer_left.connect(_on_peer_left)
		Net.events.rules_changed.connect(apply_kits)
		if not Net.dedicated:
			Net.spawn(NetPlayer.new(_local, 1), KIND_PLAYER, _spawn_data(1, str(Net.peers.get(1, {}).get("name", "")), 
				Loadout.weapon_slots(), _local.global_position, _local.yaw, Appearance.to_bytes(Appearance.current())))
	elif Net.is_client():
		Net.on(Net.Msg.ACK, _on_ack)
		Net.on(Net.Msg.ARM, _on_arm)
		Net.on(Net.Msg.ZOMBIE, _on_zombie)
		Net.on(Net.Msg.ZHOLD, _on_zhold)
		Net.on(Net.Msg.ZBITE, _on_zbite)
		Net.on(Net.Msg.DANCE, NetDance.on_msg)
		Net.on(Net.Msg.SHOVE, Shove.on_start)
		Net.on(Net.Msg.CHOKE, ChokeHold.on_event)
		Net.on(Net.Msg.LEVEL, _on_level_state)
		Net.on(Net.Msg.LEVEL_CLEAR, _on_level_cleared)
		NetArmor.setup()
		NetLamp.setup()
		NetGunsmith.setup()
		StuckBolts.setup()
		RespawnFX.listen()
		_local.set_health_authority(false)
		_local.ragdoll_ctrl.set_physics_process(false)


static func _spawn_data(owner: int, who: String, loadout: Array, at: Vector3, face: float, 
		look: PackedByteArray) -> PackedByteArray:
	var w =  NetWriter.new()
	w.u32(owner)
	w.text(who)
	w.text(Net.loadout_text(loadout))
	w.pos(at)
	w.angle(face)
	w.blob(look)
	return w.bytes()


static func _look_of(id: int) -> PackedByteArray:
	var look: Variant = Net.peers.get(id, {}).get("look", PackedByteArray())
	return look if look is PackedByteArray else PackedByteArray()


func _spawn_point(rec: Dictionary) -> Vector3:
	var at: Vector3 = main.call("spawn_point", int(rec.slot), int(rec.turn), rec.player)
	rec.turn = int(rec.turn) + 1
	return at


func _free_slot() -> int:
	var used =  {}
	for id in _remote:
		used[int(_remote[id].slot)] = true
	var s =  0 if Net.dedicated else 1
	while used.has(s):
		s += 1
	return s


static func settle(p: Player) -> void :
	p.velocity = Vector3.ZERO
	p._vy = 0.0
	p.move_and_slide()
	p.velocity = Vector3.ZERO


func _on_peer_ready(id: int) -> void :
	var info: Dictionary = Net.peers.get(id, {})
	var p =  Player.new()
	p.role = Player.Role.REMOTE
	p.name = "Remote%d" % id
	p.peer = id
	p.loadout_override = NetGunsmith.dress_kit(id, RoomRules.kit_for(id, info.get("loadout", [])))
	p.look = Appearance.from_bytes(_look_of(id))
	var rec =  {"player": p, "queue": [], "last_seq": 0, "last_cmd": null, "dead_t": 0.0, 
		"own": info.get("loadout", []), "budget": CMD_BUDGET, "clock": 0.0, "ticks": 0, 
		"t0": Time.get_ticks_usec(), "throttled": 0, "popped": 0, "slot": _free_slot(), "turn": 0}
	p.cmd_source = _pop.bind(rec)
	_root.add_child(p)
	var at =  _spawn_point(rec)
	p.global_position = at
	p.yaw = _local.yaw
	settle(p)
	_remote[id] = rec
	var e =  NetPlayer.new(p, id)
	e.peer_name = str(info.get("name", ""))
	Net.spawn(e, KIND_PLAYER, _spawn_data(id, e.peer_name, p.loadout_override, at, p.yaw, _look_of(id)))
	if not Net.dedicated and is_instance_valid(_local) and _local.level_bits != 0:
		Net.join_push(id, _level_of.bind(_local))
	for other in _remote:
		var op: Player = _remote[other].player
		if other != id and is_instance_valid(op) and op.level_bits != 0:
			Net.join_push(id, _level_of.bind(op))
	var holders: Array = [] if Net.dedicated else [_local]
	for other in _remote:
		if other != id:
			holders.append(_remote[other].player)
	for n in Npc.all:
		if is_instance_valid(n) and n.hands != null and not n.hands.dropped_kit.is_empty():
			holders.append(n.hands)
	NetItems.join_items(id, holders)
	var dancers: Array = [] if Net.dedicated else [_local]
	for other in _remote:
		if other != id:
			dancers.append(_remote[other].player)
	NetDance.join(id, dancers)
	NetArmor.join(id)
	NetLamp.join(id)
	NetGunsmith.join(id, dancers)
	StuckBolts.join(id)
	apply_kits()
	ModScripts.joined(id, p)


func _on_peer_left(id: int) -> void :
	Cheats.wishes.erase(id)
	NetGunsmith.forget(id)
	var rec: Dictionary = _remote.get(id, {})
	_remote.erase(id)
	if not rec.is_empty() and is_instance_valid(rec.player):
		var p =  rec.player as Player
		ModScripts.left(id, p)
		if p.carry_ctrl != null:
			p.carry_ctrl.stop()
		if p.seat != null:
			p.leave_vehicle_now(true)
		p.queue_free()


func _make(id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var owner =  r.u32()
	var who =  r.text()
	var loadout =  Net.parse_loadout(r.text())
	var at =  r.pos()
	var face =  r.angle()
	var look =  Appearance.from_bytes(r.blob())
	if owner == Net.local_id():
		_local.global_position = at
		_local.yaw = face
		_local.velocity = Vector3.ZERO
		_local._vy = 0.0
		_local._air_top = - INF
		_local._jump_buf = 0.0
		_local._coyote = 0.0
		_local._jump_was_held = false
		_local._crouch_was = false
		_local._prone_key_was = false
		_local.reset_stance()
		settle(_local)
		_seq = 0
		_sent.clear()
		_hist.clear()
		_local.cmd_sink = _on_local_cmd
		_local.peer = owner
		if not loadout.is_empty():
			_local.rearm(loadout)
		var own =  NetPlayer.new(_local, owner)
		own.peer_name = who
		send_wish()
		NetArmor.send_wish(Loadout.armor)
		return own
	var p =  Player.new()
	p.role = Player.Role.PUPPET
	p.name = "Puppet%d" % id
	p.peer = owner
	p.loadout_override = loadout
	p.look = look
	var e =  NetPlayer.new(p, owner)
	e.peer_name = who
	p.puppet = e.state
	_root.add_child(p)
	p.global_position = at
	p.yaw = face
	p.set_health_authority(false)
	p.ragdoll_ctrl.set_physics_process(false)
	p.vitals.set_physics_process(false)
	p.vitals.set_process(false)
	NetDance.claim(id, p)
	return e


func _on_cmd(from: int, r: NetReader) -> void :
	var rec: Dictionary = _remote.get(from, {})
	if rec.is_empty():
		return
	var n =  r.u8()
	var q: Array = rec.queue
	var newest =  int(rec.last_seq)
	if not q.is_empty():
		newest = (q[-1] as NetCmd).seq
	for i in mini(n, CMD_REDUNDANCY * 2):
		var at =  r.position()
		var seq =  r.u32()
		if not r.ok:
			return
		if seq <= newest:
			r.seek(at + NetCmd.SIZE)
			continue
		r.seek(at)
		var c =  NetCmd.read(r)
		if not r.ok:
			return
		q.append(c)
		newest = c.seq
	while q.size() > QUEUE_MAX:
		q.pop_front()


func _pop(rec: Dictionary) -> NetCmd:
	var q: Array = rec.queue
	if q.is_empty():
		if int(rec.last_seq) > 0:
			starved += 1
			if driving_now(rec.player):
				rec.drive_starved = int(rec.get("drive_starved", 0)) + 1
		return null
	if float(rec.budget) < 1.0:
		return null
	rec.budget = float(rec.budget) - 1.0
	rec.popped = int(rec.popped) + 1
	var c: NetCmd = q.pop_front()
	rec.last_seq = c.seq
	rec.last_cmd = c
	if AcWatch.current != null:
		AcWatch.current.on_cmd(int((rec.player as Player).peer), c, rec.player)
	return c


func _physics_process(dt: float) -> void :
	if Net.is_host():
		_flush_refits()
		_host_tick(dt)
	elif Net.is_client():
		_client_tick()


func _host_tick(dt: float) -> void :
	for id in _remote:
		var rec: Dictionary = _remote[id]
		var p: Player = rec.player
		if not is_instance_valid(p):
			continue
		host_ticks += 1
		if p.is_dead():
			rec.dead_t = float(rec.dead_t) + dt
			if float(rec.dead_t) >= DeathScreen.RESPAWN_AT and not bool(rec.get("hold", false)) and not ZombieInfection.turning(p) and not Match.active():
				rec.dead_t = 0.0
				p.revive(_spawn_point(rec), p.yaw)
				settle(p)
		else:
			rec.dead_t = 0.0
			rec.hold = false
		_accrue(rec)
		var q: Array = rec.queue
		var extra =  0
		var cap =  EXTRA_FLOOD if q.size() > QUEUE_FLOOD else EXTRA_PER_TICK
		var driving =  driving_now(p)
		if driving:
			cap = 0
			rec.drive_qmax = maxi(int(rec.get("drive_qmax", 0)), q.size())
			while q.size() > NetVehicles.DRIVE_QUEUE_MAX:
				var gone: NetCmd = q.pop_front()
				var next: NetCmd = q[0]
				if next.slot < 0:
					next.slot = gone.slot
				rec.throttled = int(rec.throttled) + 1
		while q.size() > QUEUE_CATCH_UP and extra < cap and float(rec.budget) >= 1.0:
			p._physics_process(dt)
			extra += 1
			doubled += 1
		if float(rec.budget) < 1.0 and not driving:
			while q.size() > QUEUE_CATCH_UP:
				var gone: NetCmd = q.pop_front()
				var next: NetCmd = q[0]
				if next.slot < 0:
					next.slot = gone.slot
				rec.throttled = int(rec.throttled) + 1
		if int(rec.last_seq) == 0:
			continue
		var w =  NetWriter.new(Net.Msg.ACK)
		w.u32(int(rec.last_seq))
		_write_move(w, p)
		p.grab.write_net(w)
		ZombieHold.write_ack(w, p)
		ZombieInfection.write_ack(w, p)
		NetVehicles.write_ack(w, p, int(rec.last_seq) != int(rec.get("car_seq", -1)))
		rec.car_seq = int(rec.last_seq)
		Net.send_to(id, w.bytes(), false, Net.CH_INPUT)


static func driving_now(p: Player) -> bool:
	return NetVehicles.acked_car(p) != null


func last_seq(peer: int) -> int:
	var rec: Dictionary = _remote.get(peer, {})
	return int(rec.get("last_seq", 0))


func local_seq() -> int:
	return _seq


func hold_corrections() -> void :
	_hist.clear()
	_recover_hold = maxi(_recover_hold, ceili(Net.interp_ms / 1000.0 * Net.TICK_RATE) + 2)


static func _accrue(rec: Dictionary) -> void :
	rec.ticks = int(rec.ticks) + 1
	var real =  float(Time.get_ticks_usec() - int(rec.t0)) / 1000000.0 * Net.TICK_RATE
	var clock =  maxf(float(rec.ticks), real)
	rec.budget = minf(float(rec.budget) + clock - float(rec.clock), CMD_BUDGET)
	rec.clock = clock


func cmd_report() -> Array:
	var out: Array = []
	for id in _remote:
		var rec: Dictionary = _remote[id]
		out.append([id, int(rec.popped), int(rec.throttled), float(Time.get_ticks_usec() - int(rec.t0)) / 1000000.0, 
			int(rec.get("drive_starved", 0)), int(rec.get("drive_qmax", 0))])
	return out


static func _write_move(w: NetWriter, p: Player) -> void :
	w.pos(p.global_position)
	w.s16(roundi(p.velocity.x * 100.0))
	w.s16(roundi(p.velocity.z * 100.0))
	w.s16(roundi(p._vy * 100.0))
	w.u8((1 if p.crouching else 0) | (p.prone << 1) | (8 if p.sliding else 0) | (16 if p.climb_ctrl.active() else 0))


func _on_local_cmd(c: NetCmd) -> void :
	_seq += 1
	c.seq = _seq
	_sent.append(c.copy())
	while _sent.size() > CMD_REDUNDANCY:
		_sent.pop_front()


func _client_tick() -> void :
	if not is_instance_valid(_local):
		return
	var dead =  _local.bleeding.dead
	if _was_dead and not dead:
		_revive_pending = true
	elif dead:
		_revive_pending = false
	_was_dead = dead
	var down =  _local.is_down()
	if _revive_pending and not down:
		_revive_pending = false
		main.call("net_revived")
	if _was_down and not down:
		_recover_hold = ceili(Net.interp_ms / 1000.0 * Net.TICK_RATE) + 2
	_was_down = down
	_recover_hold = maxi(_recover_hold - 1, 0)
	if _seq == 0:
		return
	if _local.near_other_doll():
		_local.doll_contact_frame = Engine.get_physics_frames()
	_hist[_seq] = [_local.global_position, Vector2(_local.velocity.x, _local.velocity.z), _local._vy, 
		(1 if _local.crouching else 0) | (_local.prone << 1) | (8 if _local.sliding else 0)
		| (16 if _local.climb_ctrl.active() else 0)]
	_hist.erase(_seq - HISTORY)
	if NetVehicles.current != null:
		NetVehicles.current.record(_seq)
	var w =  NetWriter.new(Net.Msg.CMD)
	w.u8(_sent.size())
	for c in _sent:
		c.write(w)
	Net.send_server(w.bytes(), false, Net.CH_INPUT)


func _on_ack(_from: int, r: NetReader) -> void :
	var seq =  r.u32()
	var pos =  r.pos()
	var vx =  r.s16() / 100.0
	var vz =  r.s16() / 100.0
	var vy =  r.s16() / 100.0
	var stance =  r.u8()
	_local.grab.read_net(r)
	ZombieHold.read_ack(r, _local)
	ZombieInfection.read_ack(r, _local)
	if NetVehicles.current != null:
		NetVehicles.current.read_ack(seq, r)
	if _local.is_down() or _recover_hold > 0 or _local.seat != null:
		_hist.clear()
		return
	if not r.ok or not _hist.has(seq):
		return
	var h: Array = _hist[seq]
	var host_climb =  stance & 16 != 0
	if _local.climb_ctrl.active():
		if host_climb or int(h[3]) & 16 == 0:
			return
		_local.climb_ctrl.abort()
	stance &= ~ 16
	h[3] = int(h[3]) & ~ 16
	var err: Vector3 = pos - (h[0] as Vector3)
	last_error = err.length()
	acks += 1
	err_sum += last_error
	for k in _hist.keys():
		if int(k) < seq:
			_hist.erase(k)
	var near_doll =  Engine.get_physics_frames() - _local.doll_contact_frame < DOLL_HOLD
	var now =  Engine.get_physics_frames()
	if absf(err.y) <= TOLERANCE:
		_vert_since = -1
	elif vert_skip and _local.is_on_floor() and absf(err.y) <= VERT_SLOP and absf(vy) < VERT_VY and absf(float(h[2])) < VERT_VY:
		if _vert_since < 0:
			_vert_since = now
		if now - _vert_since < VERT_PATIENCE:
			err.y = 0.0
			vy = float(h[2])
			vert_skipped += 1
	else:
		_vert_since = -1
	if err.length() <= (DOLL_TOLERANCE if near_doll else TOLERANCE) and stance == int(h[3]):
		return
	corrections += 1
	worst_correction = maxf(worst_correction, err.length())
	if log.size() < 40:
		log.append([seq, _seq, snappedf(err.x, 0.001), snappedf(err.y, 0.001), snappedf(err.z, 0.001), 
			stance, int(h[3]), _local.prone, snappedf(vy, 0.01), snappedf(float(h[2]), 0.01)])
	var dv =  Vector2(vx, vz) - (h[1] as Vector2)
	var dvy =  vy - float(h[2])
	_local.global_position += err
	_local.velocity.x += dv.x
	_local.velocity.z += dv.y
	_local._vy += dvy
	if err.length() < TELEPORT:
		_local.net_smooth -= err
	else:
		_local.net_smooth = Vector3.ZERO
	for k in _hist:
		var e: Array = _hist[k]
		e[0] = (e[0] as Vector3) + err
		e[1] = (e[1] as Vector2) + dv
		e[2] = float(e[2]) + dvy
	var crouch =  stance & 1 == 1
	var lying =  (stance >> 1) & 3
	var slide =  stance & 8 != 0
	var slid =  lying == 0 and _local.prone == Player.Prone.NONE and slide != _local.sliding
	if slid:
		_local.net_slide(slide)
	if crouch != _local.crouching and _local.prone == Player.Prone.NONE and lying == 0:
		_local.crouching = crouch
		_local._set_shape(Player.Shape.CROUCH if crouch else Player.Shape.STAND)
		for k in _hist:
			(_hist[k] as Array)[3] = stance
	elif lying == 0 and _local.prone != Player.Prone.NONE:
		_local.reset_stance()
	elif slid:
		for k in _hist:
			(_hist[k] as Array)[3] = stance


func respawn_fallen(void_y: float) -> void :
	for id in _remote:
		var rec: Dictionary = _remote[id]
		var p: Player = rec.player
		if is_instance_valid(p) and p.global_position.y < void_y:
			if MatchHost.current != null and MatchHost.current.fell(int(id)):
				continue
			p.revive(_spawn_point(rec), p.yaw)


func player_of(peer: int) -> Player:
	if peer == 1:
		return _local
	var rec: Dictionary = _remote.get(peer, {})
	return rec.player if not rec.is_empty() and is_instance_valid(rec.player) else null


func remote_count() -> int:
	return _remote.size()


func apply_kits() -> void :
	if not Net.is_host():
		return
	if not Net.dedicated and is_instance_valid(_local):
		_set_bits(1, _local)
		var own =  Loadout.weapon_slots()
		_rearm(1, _local, Cheats.with_tool(Match.kit_slots(own, 1) if Match.active() else own, 
			_local.level_bits & Cheats.TOOL != 0), false, true)
	for id in _remote:
		var rec: Dictionary = _remote[id]
		var p: Player = rec.player
		if not is_instance_valid(p):
			continue
		_set_bits(id, p)
		_rearm(id, p, Cheats.with_tool(RoomRules.kit_for(id, rec.get("own", [])), p.level_bits & Cheats.TOOL != 0), false, true)


func kit_peer(peer: int, force =  false) -> void :
	if not Net.is_host():
		return
	var p =  player_of(peer)
	if p == null:
		return
	var own: Array = Loadout.weapon_slots() if peer == 1 and not Net.dedicated else (_remote.get(peer, {}) as Dictionary).get("own", [])
	var held =  p.weapon
	_rearm(peer, p, Cheats.with_tool(RoomRules.kit_for(peer, own), p.level_bits & Cheats.TOOL != 0), force)
	if p == _local:
		_draw_main(p, held)
	if force:
		NetItems.items_changed(p)


static func _draw_main(p: Player, held: FPItem) -> void :
	if not Match.active() or p.zombie or not (Match.kind() == Match.Kind.GUNGAME or Match.infection()
			or int(Match.settings.get("kit_mode", 0)) == Match.KIT_RANDOM):
		return
	for pair in p.current_slots():
		if str(pair[1]) != Loadout.FISTS:
			p.draw_kit(str(pair[1]), held)
			return


func refit(peer: int, wid: String) -> void :
	var p =  player_of(peer)
	if p == null:
		return
	var own: Array = Loadout.weapon_slots() if peer == 1 else (_remote[peer] as Dictionary).get("own", [])
	var want =  Cheats.with_tool(own if peer == 1 else RoomRules.kit_for(peer, own), p.level_bits & Cheats.TOOL != 0)
	var force =  p.kit_dropped(wid) and want.any( func(s: Array) -> bool: return str(s[1]) == wid)
	_rearm(peer, p, want, force)
	if force:
		NetItems.items_changed(p)


static func send_loadout(wid: String) -> void :
	if not Net.is_client():
		return
	var w =  NetWriter.new(Net.Msg.LOADOUT)
	w.text(Net.loadout_text(Loadout.weapon_slots()))
	w.text(wid)
	w.text(Net.builds_text(Loadout.sent_builds()))
	Net.send_server(w.bytes(), true)


func _on_loadout_wish(from: int, r: NetReader) -> void :
	var own =  Net.clean_loadout(Net.parse_loadout(r.text()))
	var wid =  r.text().left(64)
	var builds =  Net.parse_builds(r.text())
	if not r.ok or own.is_empty() or not _remote.has(from) or not RoomRules.allowed(from, "spawn"):
		return
	(_remote[from] as Dictionary).own = own
	if Net.peers.has(from):
		Net.peers[from].loadout = own
		Net.peers[from].builds = builds
	var p =  player_of(from)
	if p == null or p.is_dead():
		return
	var pick =  wid if SpawnCatalog.is_weapon(wid) else ""
	var now =  Time.get_ticks_msec()
	if now - int(_refit_at.get(from, - REFIT_GAP_MS)) < REFIT_GAP_MS:
		_refit_due[from] = pick
		return
	_refit_at[from] = now
	refit(from, pick)


func _flush_refits() -> void :
	if _wish_due:
		var due =  true
		var now =  Time.get_ticks_msec()
		for peer: int in _wish_at:
			if now - int(_wish_at[peer]) < REFIT_GAP_MS:
				due = false
		if due:
			_wish_due = false
			for peer: int in _wish_at:
				_wish_at[peer] = now
			apply_kits()
	if _refit_due.is_empty():
		return
	var now =  Time.get_ticks_msec()
	for peer: int in _refit_due.keys():
		if now - int(_refit_at.get(peer, 0)) < REFIT_GAP_MS:
			continue
		var pick: String = _refit_due[peer]
		_refit_due.erase(peer)
		_refit_at[peer] = now
		var p =  player_of(peer)
		if _remote.has(peer) and p != null and not p.is_dead():
			refit(peer, pick)


func refresh_spawn(p: Player) -> void :
	var e: NetEntity = Net.entities.get(Net.entity_of(p))
	if e == null:
		return
	var id =  NetGunsmith.peer_of(p)
	e.spawn_data = _spawn_data(id, str(Net.peers.get(id, {}).get("name", "")), p.current_slots(), p.global_position, p.yaw, 
		_look_of(id))


func _rearm(id: int, p: Player, want: Array, force =  false, keep_ammo =  false) -> void :
	want = NetGunsmith.dress_kit(id, want)
	if not force and Net.loadout_text(want) == Net.loadout_text(p.current_slots()):
		return
	p.rearm(want, force, keep_ammo)
	var ent =  Net.entity_of(p)
	var e: NetEntity = Net.entities.get(ent)
	if e == null:
		return
	e.spawn_data = _spawn_data(id, str(Net.peers.get(id, {}).get("name", "")), want, p.global_position, p.yaw, 
		_look_of(id))
	var w =  NetWriter.new(Net.Msg.ARM)
	w.u16(ent)
	w.text(Net.loadout_text(want))
	Net.send_all(w.bytes(), true)


func _set_bits(peer: int, p: Player) -> void :
	var wanted =  Cheats.wish if peer == 1 else int(Cheats.wishes.get(peer, Cheats.DEFAULT))
	var bits =  Cheats.effective(peer, wanted)
	if bits == p.level_bits:
		return
	p.set_level(bits)
	var bytes =  _level_of(p)
	if not bytes.is_empty():
		Net.send_all(bytes, true)


func _level_of(p: Player) -> PackedByteArray:
	if not is_instance_valid(p):
		return PackedByteArray()
	var ent =  Net.entity_of(p)
	if ent == 0:
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.LEVEL)
	w.u16(ent)
	w.u8(p.level_bits)
	return w.bytes()


static func zombie_changed(p: Player) -> void :
	if not Net.is_host() or current == null or not is_instance_valid(p):
		return
	var id =  Net.entity_of(p)
	if id == 0:
		return
	var a: Dictionary = p.avatar.appearance
	var w =  NetWriter.new(Net.Msg.ZOMBIE)
	w.u16(id)
	w.u8(int(a.get("zombie", 0)))
	w.u32(int(a.get("zseed", 0)))
	Net.send_all(w.bytes(), true)
	var e: NetEntity = Net.entities.get(id)
	if e == null or e.spawn_data.is_empty():
		return
	var r =  NetReader.new(e.spawn_data)
	var owner =  r.u32()
	var who =  r.text()
	var kit =  r.text()
	var at =  r.pos()
	var face =  r.angle()
	if not r.ok:
		return
	var sw =  NetWriter.new()
	sw.u32(owner)
	sw.text(who)
	sw.text(kit)
	sw.pos(at)
	sw.angle(face)
	sw.blob(Appearance.to_bytes(a))
	e.spawn_data = sw.bytes()


func _on_zhold(_from: int, r: NetReader) -> void :
	ZombieGrapple.read_net(r)


func _on_zbite(_from: int, r: NetReader) -> void :
	ZombieMaul.read_net(r)


func _on_zombie(_from: int, r: NetReader) -> void :
	var id =  r.u16()
	var stage =  r.u8()
	var zseed =  r.u32()
	if not r.ok:
		return
	var e: NetEntity = Net.entities.get(id)
	var p =  e.node as Player if e != null and is_instance_valid(e.node) else null
	if p != null:
		p.set_zombie(stage, zseed)


static func send_respawn(now: bool) -> void :
	if not Net.is_client():
		return
	var w =  NetWriter.new(Net.Msg.RESPAWN)
	w.u8(1 if now else 0)
	Net.send_server(w.bytes(), true)


func _on_respawn_wish(from: int, r: NetReader) -> void :
	var now =  r.u8()
	var rec: Dictionary = _remote.get(from, {})
	if not r.ok or rec.is_empty():
		return
	var p: Player = rec.player
	if not is_instance_valid(p) or not p.is_dead() or Match.active():
		return
	if now == 0:
		rec.hold = true
		return
	if float(rec.dead_t) < DeathScreen.COOLDOWN or ZombieInfection.turning(p):
		return
	rec.dead_t = 0.0
	rec.hold = false
	p.revive(_spawn_point(rec), p.yaw)
	settle(p)


static func send_wish() -> void :
	if not Net.is_client():
		return
	Cheats.load_wish()
	var w =  NetWriter.new(Net.Msg.LEVEL)
	w.u8(Cheats.wish)
	Net.send_server(w.bytes(), true)


static func send_clear(key: String) -> void :
	var idx =  RoomRules.LEVEL_CLEARS.find(key)
	if idx < 0 or not Net.is_client():
		return
	var w =  NetWriter.new(Net.Msg.LEVEL_CLEAR)
	w.u8(idx)
	Net.send_server(w.bytes(), true)


func _on_level_wish(from: int, r: NetReader) -> void :
	var bits =  r.u8()
	if not r.ok or not _remote.has(from):
		return
	Cheats.wishes[from] = bits & Cheats.all()
	var now =  Time.get_ticks_msec()
	if now - int(_wish_at.get(from, - REFIT_GAP_MS)) < REFIT_GAP_MS:
		_wish_due = true
		return
	_wish_at[from] = now
	apply_kits()


func _on_level_state(_from: int, r: NetReader) -> void :
	var e =  Net.entities.get(r.u16()) as NetPlayer
	var bits =  r.u8()
	if not r.ok or e == null or not e.alive():
		return
	e.player.set_level(bits)


func _on_level_clear(from: int, r: NetReader) -> void :
	var idx =  r.u8()
	if not r.ok or idx >= RoomRules.LEVEL_CLEARS.size():
		return
	var key: String = RoomRules.LEVEL_CLEARS[idx]
	if RoomRules.level_ok(from, key):
		main.call("clear_level", key)


func _on_level_cleared(_from: int, r: NetReader) -> void :
	var idx =  r.u8()
	if r.ok and idx < RoomRules.LEVEL_CLEARS.size() and RoomRules.LEVEL_CLEARS[idx] == "clear_traces":
		main.call("clear_traces_local")


func _on_arm(_from: int, r: NetReader) -> void :
	var ent: NetEntity = Net.entities.get(r.u16())
	var slots =  Net.parse_loadout(r.text())
	if not r.ok or ent == null or not ent.alive():
		return
	if ent is NetDoll:
		var npc =  (ent as NetDoll).doll as Npc
		if npc != null and npc.hands != null and npc.profile != null:
			var ids: Array[String] = []
			for pair: Variant in slots:
				if str((pair as Array)[1]) != Loadout.FISTS:
					ids.append(str((pair as Array)[1]))
			npc.hands.fit(ids)
		return
	var e =  ent as NetPlayer
	if e == null or slots.is_empty():
		return
	var held =  e.player.weapon
	e.player.rearm(slots, true)
	if e.player == _local:
		_draw_main(_local, held)
	if e.player == _local and _local.kit_draw != "":
		_local.draw_kit(_local.kit_draw, held)
		_local.kit_draw = ""
