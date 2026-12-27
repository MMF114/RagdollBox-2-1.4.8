class_name NetVehicle
extends NetEntity

const KEEPALIVE =  60
const HISTORY =  48
const REST_EVERY =  6
const F_CONTROLLED =  1
const F_BRAKE =  2
const F_LIGHTS =  4
const F_HORN =  8
const F_HAND =  16
const F_FROZEN =  32
const F_WHEELS =  64
const F_SEATS =  128
const V_SCALE =  100.0
const W_SCALE =  1000.0
const BLEND_TIME =  0.45
const BUMP_DV =  1.5
const SPIN_USE =  0.9
const HERMITE_DV =  3.0

var car: Vehicle
var log: Array[PackedByteArray] = []
var engine_rec =  PackedByteArray()
var _last =  PackedByteArray()
var _enc =  PackedByteArray()
var _enc_tick =  -1
var _rest_t =  0
var _samples: Array = []
var _blend =  0.0
var _blend_xf =  Transform3D.IDENTITY
var _blend_v =  Vector3.ZERO
var _blend_w =  Vector3.ZERO
var _shown_xf =  Transform3D.IDENTITY
var _bump_tick =  -1
var _lights_seen =  -1
var proxy =  false
var rest_ticks =  0


func _init(v: Vehicle) -> void :
	car = v
	node = v


func make_replica() -> void :
	car.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	car.freeze = true
	car.net_role = Vehicle.NetRole.REPLICA
	car.set_meta("net_replica", true)


func predicting() -> bool:
	return car.net_role == Vehicle.NetRole.PREDICT


func weight() -> float:
	return 0.3 if car.sleeping else 1.6


func _encoded() -> PackedByteArray:
	if _enc_tick != Net.tick:
		_enc = _encode()
		_enc_tick = Net.tick
	return _enc


func needs_send(tick: int) -> bool:
	if Net.ragdoll_every() > 1 and not Net.ragdoll_turn(id) and not car.sleeping and car.driver_node() == null:
		return false
	if car.sleeping and tail == 0 and tick - sent_tick < KEEPALIVE:
		_rest_t += 1
		if _rest_t < REST_EVERY:
			return false
	_rest_t = 0
	if _encoded() != _last:
		tail = TAIL
		return true
	if tail > 0:
		tail -= 1
		return true
	rest_tick = tick
	return tick - sent_tick >= KEEPALIVE


func write_state(w: NetWriter) -> void :
	var data =  _encoded()
	var gap =  resume_gap()
	_last = data
	w.u8(gap)
	w.raw(data)


static func write_vec(w: NetWriter, v: Vector3, scale: float) -> void :
	w.s16(roundi(v.x * scale))
	w.s16(roundi(v.y * scale))
	w.s16(roundi(v.z * scale))


static func read_vec(r: NetReader, scale: float) -> Vector3:
	var x =  r.s16()
	var y =  r.s16()
	var z =  r.s16()
	return Vector3(x, y, z) / scale


func _spinning() -> bool:
	for wh in car.wheels:
		if wh.broken:
			continue
		if wh.skid > 0.01 or wh.use > SPIN_USE or ( not wh.grounded and absf(wh.omega) > 0.5):
			return true
	return false


func _encode() -> PackedByteArray:
	var c =  car
	var w =  NetWriter.new()
	var xf =  c.global_transform
	w.pos(xf.origin)
	w.quat(xf.basis.get_rotation_quaternion())
	write_vec(w, c.linear_velocity, V_SCALE)
	write_vec(w, c.angular_velocity, W_SCALE)
	var spin =  _spinning()
	var rows =  seat_rows(c)
	var f =  0
	if c.controlled:
		f |= F_CONTROLLED
	if c.brake > 0.1:
		f |= F_BRAKE
	if c.lights:
		f |= F_LIGHTS
	if c.horn:
		f |= F_HORN
	if c.handbrake:
		f |= F_HAND
	if c.freeze:
		f |= F_FROZEN
	if spin:
		f |= F_WHEELS
	if not rows.is_empty():
		f |= F_SEATS
	w.u8(f)
	w.s8(c.gear)
	w.u8(clampi(roundi(c.rpm / 40.0), 0, 255))
	w.u8(clampi(roundi(c.throttle * 255.0), 0, 255))
	w.s8(roundi(c.steer * 127.0))
	if spin:
		for wh in c.wheels:
			w.s16(clampi(roundi(wh.omega * 10.0), -32768, 32767))
			w.u8(clampi(roundi(wh.skid * 255.0), 0, 255))
			w.u8(clampi(roundi(wh.use * 100.0), 0, 255))
			w.u8(clampi(roundi(wh.slide_v * 10.0), 0, 255))
	for n in c.panels:
		w.u8(clampi(roundi(c.panel_k(n) * 255.0), 0, 255))
	if not rows.is_empty():
		var mask =  0
		for i in Vehicle.SEAT_ORDER.size():
			if rows.has(i):
				mask |= 1 << i
		w.u8(mask)
		for i in Vehicle.SEAT_ORDER.size():
			if not rows.has(i):
				continue
			var row: Array = rows[i]
			w.u16(int(row[0]))
			w.u8(int(row[1]))
			w.u8(int(row[2]))
			w.u16(int(row[3]))
			if _moving_phase(int(row[1])):
				PlayerSeat.write_motion(w, row[4])
	return w.bytes()


static func _moving_phase(ph: int) -> bool:
	return ph == PlayerSeat.Phase.ENTER or ph == PlayerSeat.Phase.EXIT or ph == PlayerSeat.Phase.BAIL\
	or ph == PlayerSeat.Phase.SWITCH or ph == PlayerSeat.Phase.DOOR


static func seat_rows(c: Vehicle) -> Dictionary:
	var out =  {}
	for i in Vehicle.SEAT_ORDER.size():
		var s: String = Vehicle.SEAT_ORDER[i]
		var o: Variant = c.occupants.get(s)
		if o == null or not is_instance_valid(o) or not (o is Player):
			continue
		var p =  o as Player
		if p.seat == null or p.seat.seat != s:
			continue
		var ent =  Net.entity_of(p)
		if ent == 0:
			continue
		out[i] = [ent, int(p.seat.phase), p.seat.net_flags(), clampi(roundi(p.seat.t * Net.TICK_RATE), 0, 65535), 
			p.seat.net_motion() if _moving_phase(int(p.seat.phase)) else {}]
	return out


func read_state(tick: int, r: NetReader) -> void :
	var gap =  r.u8()
	var s =  {}
	s.pos = r.pos()
	s.q = r.quat()
	s.v = read_vec(r, V_SCALE)
	s.w = read_vec(r, W_SCALE)
	s.flags = r.u8()
	s.gear = r.s8()
	s.rpm = r.u8() * 40.0
	s.thr = r.u8() / 255.0
	s.steer = r.s8() / 127.0
	var f =  int(s.flags)
	if f & F_WHEELS:
		var wl: Array = []
		for i in car.wheels.size():
			wl.append([r.s16() / 10.0, r.u8() / 255.0, r.u8() / 100.0, r.u8() / 10.0])
		s.wheels = wl
	var pk =  PackedFloat32Array()
	for n in car.panels:
		pk.append(r.u8() / 255.0)
	s.panels = pk
	var rows =  {}
	if f & F_SEATS:
		var mask =  r.u8()
		for i in Vehicle.SEAT_ORDER.size():
			if mask & (1 << i):
				var row =  [r.u16(), r.u8(), r.u8(), r.u16()]
				row.append(PlayerSeat.read_motion(r) if _moving_phase(int(row[1])) else {})
				rows[i] = row
	s.seats = rows
	if not r.ok:
		return
	var i =  _samples.size()
	while i > 0 and int(_samples[i - 1][0]) > tick:
		i -= 1
	if i > 0 and int(_samples[i - 1][0]) == tick:
		return
	if gap > 0 and i > 0:
		var hold =  tick - gap
		if hold > int(_samples[i - 1][0]):
			_samples.insert(i, [hold, _samples[i - 1][1]])
			i += 1
	_samples.insert(i, [tick, s])
	while _samples.size() > HISTORY:
		_samples.pop_front()


func newest() -> Dictionary:
	return _samples[-1][1] if not _samples.is_empty() else {}


func newest_tick() -> int:
	return int(_samples[-1][0]) if not _samples.is_empty() else -1


func present(t: float) -> void :
	if _samples.is_empty() or not alive():
		return
	var a: Dictionary
	var b: Dictionary
	var ta =  0.0
	var tb =  0.0
	var k =  0.0
	if t <= float(_samples[0][0]):
		a = _samples[0][1]
		b = a
	elif t >= float(_samples[-1][0]):
		a = _samples[-1][1]
		b = a
	else:
		var j =  1
		while float(_samples[j][0]) < t:
			j += 1
		a = _samples[j - 1][1]
		b = _samples[j][1]
		ta = float(_samples[j - 1][0])
		tb = float(_samples[j][0])
		k = (t - ta) / maxf(tb - ta, 1e-06)
		_bump(a, b, int(tb), tb - ta)
	_flags(a, b, k)
	_seats(a, b, k)
	if predicting():
		return
	var xf =  _pose(a, b, k, (tb - ta) / Net.TICK_RATE)
	car.net_v = (a.v as Vector3).lerp(b.v, k)
	car.net_w = (a.w as Vector3).lerp(b.w, k)
	if _blend > 0.0:
		var dt =  car.get_process_delta_time()
		_blend_xf = _advance(_blend_xf, _blend_v, _blend_w, dt)
		_blend = maxf(_blend - dt, 0.0)
		var q =  smoothstep(0.0, 1.0, 1.0 - _blend / BLEND_TIME)
		xf = _blend_xf.interpolate_with(xf, q)
	if xf != _shown_xf or car.net_spin or car.net_v.length_squared() > 1e-06:
		car.net_moved = true
	_shown_xf = xf
	car.global_transform = xf
	car.steer = lerpf(a.steer, b.steer, k)
	car.rpm = lerpf(a.rpm, b.rpm, k)
	car.throttle = lerpf(a.thr, b.thr, k)
	car.gear = int(a.gear)
	var wl: Variant = a.get("wheels")
	car.net_spin = wl != null
	if wl != null:
		var wb: Array = b.get("wheels", wl)
		for i in mini(car.wheels.size(), (wl as Array).size()):
			var x: Array = wl[i]
			var y: Array = wb[i]
			var wh =  car.wheels[i]
			wh.omega = lerpf(x[0], y[0], k)
			wh.skid = lerpf(x[1], y[1], k)
			wh.use = lerpf(x[2], y[2], k)
			wh.slide_v = lerpf(x[3], y[3], k)


func pose_at(t: float) -> Transform3D:
	if _samples.is_empty():
		return car.global_transform
	if t <= float(_samples[0][0]):
		return _pose(_samples[0][1], _samples[0][1], 0.0, 0.0)
	if t >= float(_samples[-1][0]):
		return _pose(_samples[-1][1], _samples[-1][1], 0.0, 0.0)
	var j =  1
	while float(_samples[j][0]) < t:
		j += 1
	var ta =  float(_samples[j - 1][0])
	var tb =  float(_samples[j][0])
	return _pose(_samples[j - 1][1], _samples[j][1], (t - ta) / maxf(tb - ta, 1e-06), (tb - ta) / Net.TICK_RATE)


func _pose(a: Dictionary, b: Dictionary, k: float, h: float) -> Transform3D:
	var qa: Quaternion = a.q
	var qb: Quaternion = b.q
	var q =  qa.slerp(qb, k)
	if k <= 0.0 or h <= 0.0:
		return Transform3D(Basis(qa), a.pos)
	var com =  car.center_of_mass
	var pa: Vector3 = a.pos
	var pb: Vector3 = b.pos
	if (a.v as Vector3).distance_to(b.v) > HERMITE_DV:
		return Transform3D(Basis(q), pa.lerp(pb, k))
	var va: Vector3 = (a.v as Vector3) + (a.w as Vector3).cross(pa - Transform3D(Basis(qa), pa) * com)
	var vb: Vector3 = (b.v as Vector3) + (b.w as Vector3).cross(pb - Transform3D(Basis(qb), pb) * com)
	var k2 =  k * k
	var k3 =  k2 * k
	var p =  pa * (2.0 * k3 - 3.0 * k2 + 1.0) + va * h * (k3 - 2.0 * k2 + k) + pb * (-2.0 * k3 + 3.0 * k2)\
	+ vb * h * (k3 - k2)
	return Transform3D(Basis(q), p)


static func _advance(xf: Transform3D, v: Vector3, w: Vector3, dt: float) -> Transform3D:
	var rot =  Basis(w.normalized(), w.length() * dt) if w.length_squared() > 1e-10 else Basis()
	return Transform3D(rot * xf.basis, xf.origin + v * dt)


func _flags(a: Dictionary, b: Dictionary, k: float) -> void :
	var f =  int(a.flags)
	var lit =  f & F_LIGHTS != 0
	if int(lit) != _lights_seen:
		_lights_seen = int(lit)
		if car.lights != lit:
			car.set_lights(lit)
	var pa: PackedFloat32Array = a.panels
	var pb: PackedFloat32Array = b.panels
	var i =  0
	for n in car.panels:
		if i < pa.size():
			car.net_panel(n, lerpf(pa[i], pb[i] if i < pb.size() else pa[i], k))
		i += 1
	if predicting():
		return
	car.controlled = f & F_CONTROLLED != 0
	car.brake = 1.0 if f & F_BRAKE else 0.0
	car.horn = f & F_HORN != 0
	car.handbrake = f & F_HAND != 0


func _seats(a: Dictionary, b: Dictionary, k: float) -> void :
	var rows: Dictionary = a.seats
	var next: Dictionary = b.seats
	var want =  {}
	for i in rows:
		var row: Array = rows[i]
		var e =  Net.entities.get(int(row[0])) as NetPlayer
		if e == null or not e.alive() or e.owner_id == Net.local_id():
			continue
		var p =  e.player
		var at =  float(row[3]) / Net.TICK_RATE
		var nr: Variant = next.get(i)
		if nr != null and int((nr as Array)[0]) == int(row[0]) and int((nr as Array)[1]) == int(row[1]):
			at = lerpf(at, float((nr as Array)[3]) / Net.TICK_RATE, k)
		var s: String = Vehicle.SEAT_ORDER[int(i)]
		want[p.get_instance_id()] = true
		if p.seat != null and p.seat.car != car:
			p.seat.follow_done(p.global_position)
		if p.seat == null:
			p.net_enter_vehicle(car, s)
		elif p.seat.seat != s:
			p.seat.net_switch(s)
		p.seat.follow(int(row[1]), at, int(row[2]), row[4])
	for s in car.occupants.keys():
		var o: Variant = car.occupants[s]
		if o == null or not is_instance_valid(o) or not (o is Player):
			continue
		var p =  o as Player
		if p.role != Player.Role.PUPPET or want.has(p.get_instance_id()):
			continue
		if p.seat != null and p.seat.car == car:
			p.seat.follow_done(p.global_position)


func _bump(a: Dictionary, b: Dictionary, tick: int, gap: float) -> void :
	if tick <= _bump_tick or gap <= 0.0:
		return
	_bump_tick = tick
	var dv =  (b.v as Vector3) - (a.v as Vector3) - Vector3.DOWN * 9.8 * gap / Net.TICK_RATE
	var per =  dv.length() / maxf(gap, 1.0)
	if per < BUMP_DV:
		return
	car.net_bump(per)


func begin_predict() -> void :
	var s =  newest()
	if not s.is_empty():
		car.global_transform = Transform3D(Basis(s.q as Quaternion), s.pos)
	car.net_role = Vehicle.NetRole.PREDICT
	car.freeze = false
	if not s.is_empty():
		car.linear_velocity = s.v
		car.angular_velocity = s.w
	car.sleeping = false
	_blend = 0.0


func begin_proxy() -> void :
	begin_predict()
	proxy = true
	rest_ticks = 0


func end_proxy() -> void :
	proxy = false
	end_predict()


func end_predict() -> void :
	proxy = false
	if not predicting():
		return
	_blend_xf = car.global_transform
	_blend_v = car.linear_velocity
	_blend_w = car.angular_velocity
	_blend = BLEND_TIME
	car.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	car.freeze = true
	car.net_role = Vehicle.NetRole.REPLICA
	car.controlled = false
	car.net_moved = true


func release() -> void :
	for s in car.occupants.keys():
		var o: Variant = car.occupants[s]
		if o != null and is_instance_valid(o) and o is Player and (o as Player).seat != null:
			(o as Player).seat.follow_done((o as Player).global_position)
	super.release()
