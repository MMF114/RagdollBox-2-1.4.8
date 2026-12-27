class_name NetVehicles
extends Node

const KIND_CAR_PART =  7
enum {LEFT_EXIT, LEFT_BAIL, LEFT_JUMP, LEFT_PLAIN}
enum {D_CRACK = 1, D_SHATTER, D_POP, D_ENGINE, D_BURN, D_EXPLODE, D_DENT, D_OFF, D_LAMP}
enum {PART_DOOR, PART_BUMPER, PART_WHEEL}
const HISTORY =  180
const TOL_POS =  0.003
const TOL_ROT =  0.0015
const TOL_VEL =  0.015
const TOL_SPIN =  0.015
const SNAP_POS =  2.5
const EXCEPT_EVERY =  0.25
const LIGHT_PROP =  0.6
const DRIVE_QUEUE_MAX =  12
const COAST_MAX =  480
const REST_TICKS =  30
const REST_SPEED =  0.05
const HEAVY_TOUCH =  50.0
const PROXY_NEAR =  8.0
const PROXY_FAR =  14.0
const FLOOR_TOUCH =  0.7
const LOG_MAX =  400
static var IDLE =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])

static var current: NetVehicles

var main: Node3D
var corrections =  0
var acks =  0
var err_sum =  0.0
var worst =  0.0
var rot_worst =  0.0
var log: Array = []
var trace: Array = []
var predicted_ticks =  0
var replays =  0
var snaps =  0

var _pred: NetVehicle
var _hist =  {}
var _ctl =  {}
var _fix =  {}
var _last_ack =  0
var _left =  {}
var _coast =  0
var _rest =  0
var _except =  {}
var _proxies: Array[NetVehicle] = []
var proxies_made =  0
var _except_t =  0.0
var _acked =  {}


func setup(game: Node3D) -> void :
	main = game


func _ready() -> void :
	current = self
	process_physics_priority = 45
	Net.factories[KIND_CAR_PART] = _make_part
	if Net.is_host():
		Net.events.peer_ready.connect(_on_peer_ready)
	elif Net.is_client():
		Net.on(Net.Msg.VSEAT, _on_seat)
		Net.on(Net.Msg.VLEFT, _on_left)
		Net.on(Net.Msg.VDMG, _on_damage)


static func entity_of(car: Vehicle) -> NetVehicle:
	if car == null:
		return null
	var e: NetEntity = Net.entities.get(Net.entity_of(car))
	return e as NetVehicle




static func _owner_peer(p: Player) -> int:
	if p == null or p.role != Player.Role.REMOTE:
		return 0
	return p.peer


static func _seq_of(p: Player) -> int:
	if current == null or not is_instance_valid(NetPlayers.current):
		return 0
	return NetPlayers.current.last_seq(p.peer)


static func seat_changed(s: PlayerSeat) -> void :
	if current == null or not Net.is_host():
		return
	var peer =  _owner_peer(s.player)
	if peer == 0 or not s.alive():
		return
	var w =  NetWriter.new(Net.Msg.VSEAT)
	w.u16(Net.entity_of(s.player))
	w.u16(Net.entity_of(s.car))
	w.u8(Vehicle.SEAT_ORDER.find(s.seat))
	w.u8(int(s.phase))
	w.u8(s.net_flags())
	w.u16(clampi(roundi(s.t * Net.TICK_RATE), 0, 65535))
	w.u32(_seq_of(s.player))
	w.pos(s.climb_at)
	PlayerSeat.write_motion(w, s.net_motion())
	Net.send_to(peer, w.bytes(), true)


static func seat_left(p: Player, car: Vehicle, at: Vector3, how: int, v: Vector3) -> void :
	if current == null or not Net.is_host():
		return
	var peer =  _owner_peer(p)
	if peer == 0:
		return
	var w =  NetWriter.new(Net.Msg.VLEFT)
	w.u16(Net.entity_of(p))
	w.u16(Net.entity_of(car) if is_instance_valid(car) else 0)
	w.u8(how)
	w.pos(at)
	NetVehicle.write_vec(w, v, NetVehicle.V_SCALE)
	w.u32(_seq_of(p))
	Net.send_to(peer, w.bytes(), true)


func _local() -> Player:
	return main.get("player") as Player


func _lag_from(seq: int) -> float:
	if not is_instance_valid(NetPlayers.current):
		return 0.0
	return maxf(0.0, float(NetPlayers.current.local_seq() - seq) / Net.TICK_RATE)


func _on_seat(_from: int, r: NetReader) -> void :
	var pid =  r.u16()
	var cid =  r.u16()
	var si =  r.u8()
	var ph =  r.u8()
	var flags =  r.u8()
	var t0 =  float(r.u16()) / Net.TICK_RATE
	var seq =  r.u32()
	var climb =  r.pos()
	var info =  PlayerSeat.read_motion(r)
	if not r.ok or si >= Vehicle.SEAT_ORDER.size():
		return
	var p =  _local()
	var e =  Net.entities.get(cid) as NetVehicle
	if p == null or e == null or not e.alive() or Net.entity_of(p) != pid:
		return
	var s_name: String = Vehicle.SEAT_ORDER[si]
	if p.seat == null or p.seat.car != e.car:
		p.net_enter_vehicle(e.car, s_name)
		if is_instance_valid(NetPlayers.current):
			NetPlayers.current.hold_corrections()
	elif p.seat.seat != s_name:
		p.seat.net_switch(s_name)
	var s =  p.seat
	s.read_flags(flags)
	s.climb_at = climb
	s.enter_phase(ph, info)
	s.t = t0 + _lag_from(seq)


func _on_left(_from: int, r: NetReader) -> void :
	var pid =  r.u16()
	r.u16()
	var how =  r.u8()
	var at =  r.pos()
	NetVehicle.read_vec(r, NetVehicle.V_SCALE)
	r.u32()
	var p =  _local()
	if not r.ok or p == null or Net.entity_of(p) != pid or p.seat == null:
		return
	if how == LEFT_EXIT:
		p.seat.follow_done(at)
	else:
		p.net_leave_vehicle(at)
	if is_instance_valid(NetPlayers.current):
		NetPlayers.current.hold_corrections()




func _physics_process(dt: float) -> void :
	if not Net.is_client():
		return
	var want =  _want_predict()
	if want != _pred:
		if _pred != null and _pred.alive():
			_pred.end_predict()
		_pred = want
		_hist.clear()
		_ctl.clear()
		_fix = {}
		if Net.recording() and trace.size() < 4000:
			trace.append(["pred", Net.playback, _pred != null])
		if _pred != null:
			_proxies.erase(_pred)
			_pred.begin_predict()
		_except_t = 0.0
	_update_proxies()
	_except_t -= dt
	if _except_t <= 0.0:
		_except_t = EXCEPT_EVERY
		_refresh_exceptions()
	if _pred == null:
		return
	predicted_ticks += 1
	if not _fix.is_empty():
		_apply_fix()


func _want_predict() -> NetVehicle:
	var p =  _local()
	var e: NetVehicle = null
	if p != null and p.seat != null and p.seat.alive() and p.seat.driver():
		e = entity_of(p.seat.car)
		_coast = 0
		_rest = 0
	elif _pred != null and _pred.alive() and _pred.car.driver_node() == null and _coast < COAST_MAX and _rest < REST_TICKS:
		e = _pred
		_coast += 1
		var c =  e.car
		if c.linear_velocity.length() < REST_SPEED and c.angular_velocity.length() < REST_SPEED:
			_rest += 1
		else:
			_rest = 0
	if e == null or not e.alive():
		return null
	var s =  e.newest()
	if not s.is_empty() and int(s.flags) & NetVehicle.F_FROZEN:
		return null
	return e


func predicted() -> Vehicle:
	return _pred.car if _pred != null and _pred.alive() else null


func record(seq: int) -> void :
	if _pred == null or not _pred.alive():
		return
	var c =  _pred.car
	var xf =  c.global_transform
	_hist[seq] = [xf, c.linear_velocity, c.angular_velocity, c.pre]
	_ctl[seq] = [c.controls_now(), _blocked(c)]
	_hist.erase(seq - HISTORY)
	_ctl.erase(seq - HISTORY)


static func _blocked(c: Vehicle) -> bool:
	if c.get_contact_count() == 0:
		return false
	var st =  PhysicsServer3D.body_get_direct_state(c.get_rid())
	if st == null:
		return true
	for i in st.get_contact_count():
		var o: Object = st.get_contact_collider_object(i)
		if o is RigidBody3D and not (o as RigidBody3D).freeze and (o as RigidBody3D).mass < HEAVY_TOUCH:
			continue
		if not (o is RigidBody3D) and st.get_contact_local_normal(i).y > FLOOR_TOUCH:
			continue
		return true
	return false


static func _wf(w: NetWriter, v: Vector3) -> void :
	w.f32(v.x)
	w.f32(v.y)
	w.f32(v.z)


static func _rf(r: NetReader) -> Vector3:
	var x =  r.f32()
	var y =  r.f32()
	var z =  r.f32()
	return Vector3(x, y, z)


static func driver_left(car: Vehicle, p: Player) -> void :
	if current == null or not Net.is_host() or p.role != Player.Role.REMOTE:
		return
	current._left[p.peer] = [car, Net.tick]


static func acked_car(p: Player) -> Vehicle:
	var s =  p.seat
	if s != null and s.alive() and s.driver():
		return s.car
	if current == null:
		return null
	var row: Array = current._left.get(p.peer, [])
	if row.is_empty():
		return null
	var c: Vehicle = row[0] if is_instance_valid(row[0]) else null
	if c == null or c.driver_node() != null or Net.tick - int(row[1]) > COAST_MAX or c.sleeping:
		current._left.erase(p.peer)
		return null
	return c


static func write_ack(w: NetWriter, p: Player, fresh: bool) -> void :
	var c =  acked_car(p)
	if not fresh or c == null or not c.authority() or c.freeze:
		w.u8(0)
		return
	var xf =  c.global_transform
	var q =  xf.basis.get_rotation_quaternion()
	w.u8(1)
	w.u16(Net.entity_of(c))
	_wf(w, xf.origin)
	w.f32(q.x)
	w.f32(q.y)
	w.f32(q.z)
	w.f32(q.w)
	_wf(w, c.linear_velocity)
	_wf(w, c.angular_velocity)
	w.u8(c.pre.size())
	for f in c.pre:
		w.f32(f)
	w.u8(1 if c.controlled else 0)


func read_ack(seq: int, r: NetReader) -> void :
	if r.u8() == 0:
		return
	var ent =  r.u16()
	var pos =  _rf(r)
	var q =  Quaternion(r.f32(), r.f32(), r.f32(), r.f32()).normalized()
	var v =  _rf(r)
	var w =  _rf(r)
	var n =  r.u8()
	var pre =  PackedFloat32Array()
	for i in n:
		pre.append(r.f32())
	var steered =  r.u8() == 1
	if not r.ok or _pred == null or not _pred.alive() or ent != _pred.id or seq <= _last_ack:
		return
	_last_ack = seq
	var h: Variant = _hist.get(seq)
	if h == null:
		return
	var hv: Array = h
	for k in _hist.keys():
		if int(k) <= seq:
			_hist.erase(k)
	var hx: Transform3D = hv[0]
	var ep: Vector3 = pos - hx.origin
	var eq: Quaternion = (q * hx.basis.get_rotation_quaternion().inverse()).normalized()
	if eq.w < 0.0:
		eq = - eq
	var ev: Vector3 = v - (hv[1] as Vector3)
	var ew: Vector3 = w - (hv[2] as Vector3)
	var hp: PackedFloat32Array = hv[3]
	var gear_off =  hp.size() > 0 and pre.size() > 0 and int(hp[0]) != int(pre[0])
	acks += 1
	err_sum += ep.length()
	if Net.recording() and trace.size() < 4000:
		var lb =  hx.basis.get_rotation_quaternion().inverse()
		var el: Vector3 = lb * ep
		var evl: Vector3 = lb * ev
		trace.append([seq, snappedf(el.x * 1000.0, 0.01), snappedf(el.y * 1000.0, 0.01), snappedf(el.z * 1000.0, 0.01), 
			snappedf(evl.x, 0.0001), snappedf(evl.y, 0.0001), snappedf(evl.z, 0.0001), snappedf(v.length(), 0.01)])
	if ep.length() <= TOL_POS and eq.get_angle() <= TOL_ROT and ev.length() <= TOL_VEL and ew.length() <= TOL_SPIN\
	and not gear_off:
		return
	corrections += 1
	worst = maxf(worst, ep.length())
	rot_worst = maxf(rot_worst, eq.get_angle())
	if Net.recording() and log.size() < 60:
		log.append([seq, snappedf(ep.length() * 1000.0, 0.1), snappedf(rad_to_deg(eq.get_angle()), 0.01), 
			snappedf(ev.length(), 0.001), snappedf(ew.length(), 0.001), int(pre[0]) if pre.size() > 0 else 0, 
			int(hp[0]) if hp.size() > 0 else 0, snappedf(v.length(), 0.01)])
	_fix = {"seq": seq, "xf": Transform3D(Basis(q), pos), "v": v, "w": w, "pre": pre, "ep": ep, "eq": eq, "ev": ev, "ew": ew, 
		"steered": steered}
	_hist.clear()


func _apply_fix() -> void :
	var f =  _fix
	_fix = {}
	var c =  _pred.car
	var seq =  int(f.seq)
	var now =  NetPlayers.current.local_seq() if is_instance_valid(NetPlayers.current) else seq + 1
	var dt =  1.0 / Net.TICK_RATE
	var replay =  now > seq and now - seq < HISTORY
	for k in range(seq, now):
		if not _ctl.has(k) or bool(_ctl[k][1]):
			replay = false
			break
	if replay:
		var keep =  c.controls_now()
		c.sim_load(f.xf, f.v, f.w, f.pre)
		for k in range(seq, now):
			if k > seq:
				_hist[k] = [c.sim_xf(), c.sim_lv(), c.sim_av(), c.pre_state()]
			c.load_controls(_ctl[k][0] if bool(f.steered) else IDLE)
			c.sim_step(dt)
		c.load_controls(keep)
		c.net_correct(c.sim_xf())
		c.linear_velocity = c.sim_lv()
		c.angular_velocity = c.sim_av()
		replays += 1
	else:
		_snap(c, f.ep, f.eq)
		c.linear_velocity += f.ev as Vector3
		c.angular_velocity += f.ew as Vector3
		snaps += 1
		var pre: PackedFloat32Array = f.pre
		if pre.size() > 0 and c.gear != int(pre[0]):
			c.gear = int(pre[0])
	if (f.ep as Vector3).length() > SNAP_POS:
		c.render_offset = Transform3D.IDENTITY
		c.model.transform = c._model_base


static func _spin(w: Vector3, t: float) -> Quaternion:
	var a =  w.length() * t
	if a < 1e-09:
		return Quaternion.IDENTITY
	return Quaternion(w / w.length(), a)


static func _snap(c: Vehicle, dp: Vector3, dq: Quaternion) -> void :
	var was =  c.global_transform
	var now =  Transform3D(Basis(dq) * was.basis, was.origin + dp)
	var up =  now.basis.y
	for wh in c.wheels:
		if wh.broken:
			continue
		var d: float = (now * wh.hard - was * wh.hard).dot(up)
		wh.comp -= d
		wh.length += d
	c.net_correct(now)


func _sim_cars() -> Array[Vehicle]:
	var out: Array[Vehicle] = []
	if _pred != null and _pred.alive():
		out.append(_pred.car)
	for e in _proxies:
		if e.alive() and e.proxy:
			out.append(e.car)
	return out


func _keep_list(c: Vehicle) -> Array[PhysicsBody3D]:
	var keep: Array[PhysicsBody3D] = []
	for id in Net.entities:
		var e: NetEntity = Net.entities[id]
		if e.node == c or not e.alive():
			continue
		if e is NetPlayer:
			var p =  (e as NetPlayer).player
			if p.role != Player.Role.LOCAL:
				keep.append(p)
		elif e.node is CharacterBody3D:
			keep.append(e.node as CharacterBody3D)
		elif e is NetBody:
			var rb =  (e as NetBody).body
			if not (rb is Vehicle) and rb.mass < c.mass * LIGHT_PROP:
				keep.append(rb)
		var rd =  e.ragdoll_of()
		if rd != null:
			for part in rd.bodies:
				keep.append(rd.bodies[part] as PhysicsBody3D)
	return keep


func _refresh_exceptions() -> void :
	var live =  {}
	for c in _sim_cars():
		var key =  c.get_instance_id()
		live[key] = true
		var keep =  _keep_list(c)
		var row: Array = _except.get(key, [c, []])
		var old: Array = row[1]
		for b in old:
			if is_instance_valid(b) and not keep.has(b):
				c.remove_collision_exception_with(b)
		for b in keep:
			if not old.has(b):
				c.add_collision_exception_with(b)
		_except[key] = [c, keep]
	for key in _except.keys():
		if live.has(key):
			continue
		var row: Array = _except[key]
		if is_instance_valid(row[0]):
			for b in row[1]:
				if is_instance_valid(b):
					(row[0] as Vehicle).remove_collision_exception_with(b)
		_except.erase(key)


func _update_proxies() -> void :
	var car: Vehicle = _pred.car if _pred != null and _pred.alive() else null
	for e in _proxies.duplicate():
		if not e.alive() or not e.proxy or e == _pred:
			_proxies.erase(e)
	for id in Net.entities:
		var e =  Net.entities[id] as NetVehicle
		if e == null or e == _pred or not e.alive():
			continue
		var c =  e.car
		var s =  e.newest()
		var free =  c.driver_node() == null and not ( not s.is_empty() and int(s.flags) & NetVehicle.F_FROZEN)
		if e.proxy:
			if c.linear_velocity.length() < REST_SPEED and c.angular_velocity.length() < REST_SPEED:
				e.rest_ticks += 1
			else:
				e.rest_ticks = 0
			var far =  car == null or c.global_position.distance_to(car.global_position) > PROXY_FAR
			if not free or (far and e.rest_ticks >= REST_TICKS):
				e.end_proxy()
				_proxies.erase(e)
				_except_t = 0.0
		elif free and car != null and c.global_position.distance_to(car.global_position) < PROXY_NEAR:
			e.begin_proxy()
			_proxies.append(e)
			proxies_made += 1
			_except_t = 0.0




static func _dmg(car: Vehicle, kind: int) -> NetWriter:
	var w =  NetWriter.new(Net.Msg.VDMG)
	w.u16(Net.entity_of(car))
	w.u8(kind)
	return w


static func _send(car: Vehicle, w: NetWriter, keep =  true) -> void :
	var bytes =  w.bytes()
	var e =  entity_of(car)
	if e != null and keep:
		e.log.append(bytes)
		while e.log.size() > LOG_MAX:
			e.log.pop_front()
	Net.send_all(bytes, true)


static func live(car: Vehicle) -> bool:
	return current != null and Net.is_host() and car != null and Net.entity_of(car) != 0


static func dent(car: Vehicle, at_local: Vector3, dir_local: Vector3, depth: float, spread: float) -> void :
	if car.dents == null:
		return
	if not live(car):
		car.dents.add(at_local, dir_local, depth, spread)
		return
	var w =  _dmg(car, D_DENT)
	w.pos(at_local)
	NetCombat._write_dir(w, dir_local)
	w.u16(clampi(roundi(depth * 10000.0), 0, 65535))
	w.u16(clampi(roundi(spread * 1000.0), 0, 65535))
	var r =  NetReader.new(w.bytes(), 4)
	var at =  r.pos()
	var d =  NetCombat._read_dir(r)
	var dq =  r.u16() / 10000.0
	var sq =  r.u16() / 1000.0
	car.dents.add(at, d, dq, sq)
	_send(car, w)


static func cracked(car: Vehicle, n: String, q: Vector2, dir: Vector3, size: float, rot: float) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_CRACK)
	w.u8(car.damage.glass.keys().find(n))
	w.s24(roundi(q.x * NetWriter.POS_SCALE))
	w.s24(roundi(q.y * NetWriter.POS_SCALE))
	NetCombat._write_dir(w, car.global_basis.inverse() * dir)
	w.u8(clampi(roundi(size * 100.0), 0, 255))
	w.angle(rot)
	_send(car, w)


static func shattered(car: Vehicle, n: String, push: Vector3, fx_seed: int) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_SHATTER)
	w.u8(car.damage.glass.keys().find(n))
	NetVehicle.write_vec(w, push, NetVehicle.V_SCALE)
	w.u32(fx_seed)
	_send(car, w)


static func lamp(car: Vehicle, i: int) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_LAMP)
	w.u8(i)
	_send(car, w)


static func popped(car: Vehicle, i: int) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_POP)
	w.u8(i)
	_send(car, w)


static func engine(car: Vehicle) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_ENGINE)
	w.u8(clampi(roundi(car.damage.engine * 255.0), 0, 255))
	var e =  entity_of(car)
	if e != null:
		e.engine_rec = w.bytes()
	_send(car, w, false)


static func burning(car: Vehicle) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_BURN)
	w.u16(clampi(roundi(car.damage.burn_t * Net.TICK_RATE), 0, 65535))
	w.u32(Net.tick)
	_send(car, w)


static func exploded(car: Vehicle) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_EXPLODE)
	w.u32(Net.tick)
	_send(car, w)


static func part_off(car: Vehicle, kind: int, index: int, rb: RigidBody3D) -> void :
	if not live(car):
		return
	var w =  _dmg(car, D_OFF)
	w.u8(kind)
	w.u8(index)
	var e =  entity_of(car)
	if e != null:
		e.log.append(w.bytes())
	if rb == null:
		Net.send_all(w.bytes(), true)
		return
	var d =  NetWriter.new()
	d.u16(Net.entity_of(car))
	d.u8(kind)
	d.u8(index)
	d.pos(rb.global_position)
	d.quat(rb.global_basis.get_rotation_quaternion())
	Net.spawn(NetBody.new(rb), KIND_CAR_PART, d.bytes())


func _make_part(_id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var cid =  r.u16()
	var kind =  r.u8()
	var index =  r.u8()
	var at =  r.pos()
	var q =  r.quat()
	var e =  Net.entities.get(cid) as NetVehicle
	if not r.ok or e == null or not e.alive() or e.car.damage == null:
		return null
	var rb =  e.car.damage.net_detach(kind, index, Transform3D(Basis(q), at))
	if rb == null:
		return null
	var nb =  NetBody.new(rb)
	nb.make_replica()
	return nb


func _on_damage(_from: int, r: NetReader) -> void :
	apply_damage(r, Net.catching_up())


static func apply_damage(r: NetReader, quiet: bool) -> void :
	var e =  Net.entities.get(r.u16()) as NetVehicle
	var kind =  r.u8()
	if e == null or not e.alive() or e.car.damage == null:
		return
	var car =  e.car
	var dmg =  car.damage
	var names: Array = dmg.glass.keys()
	match kind:
		D_CRACK:
			var i =  r.u8()
			var qx =  r.s24() / NetWriter.POS_SCALE
			var qy =  r.s24() / NetWriter.POS_SCALE
			var d =  NetCombat._read_dir(r)
			var size =  r.u8() / 100.0
			var rot =  r.angle()
			if r.ok and i < names.size():
				dmg.net_crack(names[i], Vector2(qx, qy), car.global_basis * d, size, rot, quiet)
		D_SHATTER:
			var i =  r.u8()
			var push =  NetVehicle.read_vec(r, NetVehicle.V_SCALE)
			var s =  r.u32()
			if r.ok and i < names.size():
				seed(s)
				dmg.shatter(names[i], push, quiet)
		D_POP:
			var i =  r.u8()
			if r.ok:
				dmg.pop(i, quiet)
		D_ENGINE:
			var v =  r.u8() / 255.0
			if r.ok:
				dmg.net_engine(v)
		D_BURN:
			var left =  r.u16() / float(Net.TICK_RATE)
			var at =  r.u32()
			if r.ok:
				dmg.net_burn(left - maxf(0.0, (Net.playback - float(at)) / Net.TICK_RATE) if not quiet else left)
		D_EXPLODE:
			var at =  r.u32()
			if r.ok:
				dmg.net_explode(maxf(0.0, (Net.playback - float(at)) / Net.TICK_RATE), quiet)
		D_DENT:
			var at =  r.pos()
			var d =  NetCombat._read_dir(r)
			var depth =  r.u16() / 10000.0
			var spread =  r.u16() / 1000.0
			if r.ok and car.dents != null:
				car.dents.add(at, d, depth, spread)
		D_OFF:
			var pk =  r.u8()
			var index =  r.u8()
			if r.ok:
				dmg.net_off(pk, index)
		D_LAMP:
			var i =  r.u8()
			if r.ok:
				dmg.break_lamp(i, Vector3.ZERO, quiet)


func _on_peer_ready(id: int) -> void :
	for eid in Net.entities:
		var e =  Net.entities[eid] as NetVehicle
		if e == null or not e.alive():
			continue
		for bytes in e.log:
			var b: PackedByteArray = bytes
			Net.join_push(id, func() -> PackedByteArray: return b)
		if not e.engine_rec.is_empty():
			var eb: PackedByteArray = e.engine_rec
			Net.join_push(id, func() -> PackedByteArray: return eb)


static func digest(car: Vehicle) -> Dictionary:
	var d =  {"dents": car.dents.dents.size() if car.dents != null else 0}
	if car.damage != null:
		var g =  {}
		var marks =  {}
		for n in car.damage.glass:
			g[n] = int(car.damage.glass[n].state)
			var gp =  car.damage.glass[n].pane as GlassPane
			if gp != null and not gp.history.is_empty():
				marks[n] = gp.history.duplicate()
		d.glass = g
		d.cracks = marks
		d.doors_off = car.damage.doors_off.keys()
		d.parts_off = car.damage.parts_off.keys()
		d.engine = snappedf(car.damage.engine, 0.01)
		d.lamps_out = car.damage.lamps_out
		d.burning = car.burning
		d.exploded = car.damage.exploded
	var wl: Array = []
	for w in car.wheels:
		wl.append([w.popped, w.broken])
	d.wheels = wl
	var dsum =  0.0
	if car.dents != null:
		for e in car.dents.dents:
			dsum += (e[0] as Vector3).length() + float(e[2])
	d.dent_sum = snappedf(dsum, 0.001)
	return d


func status() -> String:
	return "veh: pred %s  acks %d  corr %d  mean %.1f mm  worst %.0f mm" % [str(_pred != null), acks, corrections, 
		err_sum / maxf(acks, 1) * 1000.0, worst * 1000.0]
