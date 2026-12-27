class_name CarDoorMotion
extends CarMotion

const FRONT_GAP =  0.46
const FRONT_KEEP =  Vector2(0.36, 0.6)
const FRONT_S =  Vector2(0.5, 0.88)
const BACK_GAP =  0.36
const BACK_KEEP =  Vector2(0.27, 0.52)
const BACK_LAG =  Vector2(8.0, 26.0)
const BACK_LAG_GUN =  Vector2(3.0, 11.0)
const BACK_GAP_GUN =  0.3
const OPEN_REACH =  0.54
const OPEN_PHI =  Vector2(13.0, 21.0)
const SILL_KEEP =  0.22
const YAW_SLACK =  34.0
const ARMED_TURN =  30.0
const FOOT_OFF =  0.09
const FOOT_TIME =  0.24
const CLOSE_TIME =  0.56
const CLOSE_POW =  1.7
const LET_ANGLE =  25.0
const PUSH_LET =  30.0
const IN_S =  0.3
const IN_TIME =  0.5
const IN_POW =  1.7
const EDGE_S =  0.97
const STEPS =  14

var touch_at =  0.0
var let_at =  INF
var shut_at =  0.0
var armed =  false
var carry =  false
var root_local =  Transform3D.IDENTITY


static func panel_seat(car: Vehicle, n: String) -> String:
	return String((car.panels[n] as Dictionary).get("seat", ""))


static func build(car: Vehicle, n: String, opening: bool, av: PlayerAvatar, root: Transform3D, has_gun: bool, carrying =  false) -> CarDoorMotion:
	if CarLidMotion.lid(car, n):
		return CarLidMotion.build_lid(car, n, opening, av, root, has_gun, carrying)
	var m =  CarDoorMotion.new()
	var seat =  panel_seat(car, n)
	m._setup(car, seat)
	m._seat_world = car.global_transform * seat_frame(car, seat)
	m.root_local = seat_frame(car, seat)
	m.armed = has_gun
	m._start_at(av, root)
	m._k_static = car.panel_k(n)
	m.drives_door = true
	m.fade_in = 0.2
	if opening:
		m.kind = Kind.OPEN_OUT
		m._build_open()
	else:
		m.kind = Kind.CLOSE_OUT
		m._build_close()
	m._bake()
	return m


static func close_in(car: Vehicle, seat: String, av: PlayerAvatar) -> CarDoorMotion:
	var m =  CarDoorMotion.new()
	m.kind = Kind.CLOSE_IN
	m._setup(car, seat)
	m._seat_world = car.global_transform * seat_frame(car, seat)
	m._read_seated(av)
	m._k_static = car.panel_k(m.door)
	m.door_mode = Door.OPEN
	m.drives_door = true
	m._build_close_in()
	m._bake()
	return m


static func stand(car: Vehicle, n: String, opening: bool, at_car: Vector3, has_gun =  false) -> Vector3:
	if CarLidMotion.lid(car, n):
		var f =  CarLidMotion.stand_lid(car, n, opening, at_car)
		return Vector3(f.origin.x, at_car.y, f.origin.z)
	var m =  CarDoorMotion.new()
	m.armed = has_gun
	m._setup(car, panel_seat(car, n))
	var c =  m._from_car(at_car)
	var k =  car.panel_k(n)
	var out =  m._open_spot(c, k) if opening else m._close_spot(c, k)
	return seat_frame(car, m._seat_name) * m._canon(Vector3(out.x, c.y, out.z))


func _inv_smooth(s: float) -> float:
	return 0.5 - sin(asin(clampf(1.0 - 2.0 * s, -1.0, 1.0)) / 3.0)


func _h2() -> Vector2:
	return Vector2((a.hinge as Vector3).x, (a.hinge as Vector3).z)


func _angle(k: float) -> float:
	return smoothstep(0.0, 1.0, clampf(k, 0.0, 1.0)) * absf(_open)


func _along(th: float) -> Vector2:
	return Vector2(sin(th), - cos(th))


func _normal(th: float) -> Vector2:
	return Vector2(cos(th), sin(th))


func _open_spot(c: Vector3, k: float) -> Vector3:
	var hp =  door_point(k, _pt_handle()[0])
	var rel =  Vector2(c.x, c.z) - _h2()
	var r =  maxf(rel.length(), _len + ARC_CLEAR)
	var phi =  clampf(atan2(rel.x, - rel.y), OPEN_PHI.x * DEG, OPEN_PHI.y * DEG)
	var p =  _h2() + _along(phi) * r
	if p.distance_to(Vector2(hp.x, hp.z)) > OPEN_REACH:
		p = _h2() + _along(phi) * (_len + ARC_CLEAR)
	p.x = maxf(p.x, float(a.sill_out) + SILL_KEEP)
	return Vector3(p.x, c.y, p.y)


func front_of(c: Vector3, k: float) -> bool:
	return (Vector2(c.x, c.z) - _h2()).dot(_normal(_angle(k))) > 0.0


func _close_spot(c: Vector3, k: float) -> Vector3:
	var th =  _angle(k)
	var rel =  Vector2(c.x, c.z) - _h2()
	var dir =  _along(th)
	if front_of(c, k):
		var n =  _normal(th)
		var u =  rel.dot(dir)
		var d =  rel.dot(n)
		var u1 =  clampf(u, FRONT_S.x * _len, FRONT_S.y * _len)
		var d1 =  d if d >= FRONT_KEEP.x and d <= FRONT_KEEP.y else FRONT_GAP
		var p =  _h2() + dir * u1 + n * d1
		return Vector3(p.x, c.y, p.y)
	var r =  rel.length()
	var phi =  atan2(rel.x, - rel.y)
	var lag =  BACK_LAG_GUN if armed else BACK_LAG
	var lo =  maxf(th - lag.y * DEG, 0.25)
	var hi =  maxf(th - lag.x * DEG, lo)
	var gap =  BACK_GAP_GUN if armed else BACK_GAP
	var r1 =  r if r >= _len + BACK_KEEP.x and r <= _len + (gap if armed else BACK_KEEP.y) else _len + gap
	var p =  _h2() + _along(clampf(phi, lo, hi)) * r1
	p.x = maxf(p.x, float(a.sill_out) + SILL_KEEP + 0.08)
	return Vector3(p.x, c.y, p.y)


func _start_at(av: PlayerAvatar, root: Transform3D) -> void :
	var keep =  av.global_transform
	av.global_transform = _car.global_transform * root
	_start_standing(av)
	av.global_transform = keep


func _face(want: float) -> float:
	var now =  float(_cur("yaw", 0.0))
	var d =  angle_difference(want * DEG, now * DEG) / DEG
	var y =  want + clampf(d, - YAW_SLACK, YAW_SLACK)
	var turn =  angle_difference(now * DEG, y * DEG) / DEG
	return now + (clampf(turn, - ARMED_TURN, ARMED_TURN) if armed else turn)


func _turn_to(want: float) -> float:
	var y =  _face(want)
	var h: Vector3 = _cur("hips", Vector3.ZERO)
	var goal =  _stance(h, y, float(a.g))
	var off =  [0.0, 0.0]
	for j in 2:
		off[j] = (_cur(SEAT_FEET[j], goal[j]) as Vector3).distance_to(goal[j])
	var t =  0.02
	for j in ([0, 1] if float(off[0]) > float(off[1]) else [1, 0]):
		if float(off[j]) < FOOT_OFF:
			continue
		var nm: String = SEAT_FEET[j]
		var p0: Vector3 = _cur(nm, goal[j])
		var y0 =  float(_cur(nm + "_yaw", y))
		var te =  t + FOOT_TIME
		_k(nm, t, p0, true)
		_k(nm, lerpf(t, te, 0.5), p0.lerp(goal[j], 0.5) + Vector3.UP * (0.03 + 0.12 * minf(float(off[j]), 0.4)))
		_k(nm, te, goal[j], true)
		_k(nm + "_yaw", t, y0, true)
		_k(nm + "_yaw", te, y0 + angle_difference(y0 * DEG, y * DEG) / DEG, true)
		_k(nm + "_pitch", t, 0.0, true)
		_k(nm + "_pitch", lerpf(t, te, 0.4), -8.0)
		_k(nm + "_pitch", te, 0.0, true)
		var kn =  "k" + nm.substr(1)
		_k(kn, te, _yaw_dir(y))
		t = te + 0.02
	_k("yaw", 0.34, y)
	return 0.26


func _build_open() -> void :
	var k0 =  _k_static
	var h: Vector3 = _cur("hips", Vector3.ZERO)
	var o =  Vector3(h.x, 0.0, h.z)
	var hp =  door_point(k0, _pt_handle()[0])
	var yaw_h =  atan2(hp.x - o.x, hp.z - o.z) / DEG
	var t =  _turn_to(yaw_h - 24.0)
	var left =  1 if mirror else 0
	var j =  left if armed else 0
	var tg =  _open_pull(t, 0.0, o, k0, j, not armed)
	_w(j, tg + 0.56, 0.7)
	_w(j, tg + 0.98, 0.0)
	if not armed:
		_w(1, tg + 0.62, 0.6)
		_w(1, tg + 1.0, 0.0)
	var oh =  Vector3(o.x, float(a.g) + H_STAND, o.z)
	_k("hips", tg + 0.8, oh)
	_gaze(tg + 0.4, hp, 0.6)
	_gaze(tg + 0.8, hp, 0.0)
	touch_at = tg - 0.04
	let_at = tg + 0.5
	free_at = let_at
	T = tg + 1.04
	fade_out = tg + 0.7


func _drive_shut(t0: float, span: float, k0: float, p: float) -> void :
	var s0 =  smoothstep(0.0, 1.0, k0)
	_k("door", t0, k0, true)
	for i in range(1, STEPS + 1):
		var u =  float(i) / STEPS
		_k("door", t0 + span * u, _inv_smooth(s0 * (1.0 - pow(u, p))) if i < STEPS else 0.0, i == STEPS)


func _when(t0: float, span: float, k0: float, p: float, left_deg: float) -> float:
	var th0 =  _angle(k0)
	if th0 <= left_deg * DEG:
		return t0 + span * 0.8
	return t0 + span * pow(1.0 - left_deg * DEG / th0, 1.0 / p)


func _build_close() -> void :
	var k0 =  _k_static
	var h: Vector3 = _cur("hips", Vector3.ZERO)
	if front_of(h, k0):
		_close_push(k0, h)
	else:
		_close_swing(k0, h)


func _close_swing(k0: float, h: Vector3) -> void :
	var th =  _angle(k0)
	var mid =  _h2() + _along(th * 0.62) * _len * 0.95
	var t =  _turn_to(atan2(mid.x - h.x, mid.y - h.z) / DEG)
	var left =  1 if mirror else 0
	var j =  left if armed else 0
	var sg =  1.0 if j == 0 else -1.0
	var o =  Vector3(h.x, float(a.g) + H_STAND, h.z)
	var yaw =  float(_cur("yaw", 0.0))
	var lat =  _lat(yaw)
	var fwd =  _yaw_dir(yaw)
	var edge =  [Vector3(_handle.x + _side * 0.032, _handle.y + 0.13, EDGE_S * _len), Vector3(_side * 0.12, 0.1, -1.0), 
		Vector3(_side, 0.15, 0.1)]
	var tr =  maxf(0.04, t - 0.24)
	var tg =  t + 0.16
	var span =  CLOSE_TIME * lerpf(0.55, 1.0, th / absf(_open))
	var t_shut =  tg + span
	var t_let =  _when(tg, span, k0, CLOSE_POW, LET_ANGLE)
	_attach(j, tr, t_shut, edge)
	_d(j, tr, 0.0)
	_d(j, tg - 0.02, 1.0)
	_w(j, tr, 0.0)
	_w(j, tg, 1.0)
	_w(j, t_let, 1.0)
	_w(j, t_let + 0.44, 0.0)
	_d(j, t_let, 1.0)
	_d(j, t_let + 0.3, 0.0)
	var round_at =  [door_point(k0, (edge[0] as Vector3) + Vector3(_side * 0.07, 0.04, 0.2)), _door_dir(k0, edge[1]), _door_dir(k0, edge[2])]
	_hand_pos(j, tr, round_at)
	var follow: Vector3 = o + fwd * 0.42 - lat * 0.3 + Vector3.UP * 0.14
	var nm =  "ho" if j == 0 else "hi"
	_k(nm, t_let, follow)
	_k(nm + "_f", t_let, (fwd - lat * 0.8).normalized())
	_k(nm + "_b", t_let, (lat + Vector3.UP * 0.4).normalized())
	_k("po" if j == 0 else "pi", tr, Vector3(0.7 * sg, -1.0, -0.3))
	var gp =  door_point(k0, edge[0])
	_gaze(0.0, gp, 0.0)
	_gaze(tr, gp, 0.9)
	var close_at =  door_point(0.0, edge[0])
	_gaze(tg + span * 0.75, close_at, 0.9)
	_gaze(t_shut + 0.1, close_at, 0.7)
	_gaze(t_shut + 0.4, close_at, 0.0)
	_k("hips", t, o + lat * 0.05 + Vector3(0.0, -0.035, 0.0))
	_k("hips", tg, o + lat * 0.07 + fwd * 0.02 + Vector3(0.0, -0.05, 0.0))
	_k("hips", tg + span * 0.5, o + fwd * 0.07 + Vector3(0.0, -0.06, 0.0))
	_k("hips", t_let + 0.05, o - lat * 0.07 + fwd * 0.1 + Vector3(0.0, -0.05, 0.0))
	_k("hips", t_shut + 0.42, o)
	_body(t, {"twist": 12.0, "lean": -3.0, "flex": 5.0, "pitch": 2.0})
	_body(tg, {"twist": 18.0, "lean": -5.0, "flex": 9.0, "pitch": 3.0})
	_body(tg + span * 0.5, {"twist": 2.0, "lean": 0.0, "flex": 11.0, "pitch": 4.0})
	_body(t_let + 0.05, {"twist": -20.0, "lean": 4.0, "flex": 13.0, "pitch": 5.0})
	_upright(t_shut + 0.42, false)
	_swing_other(j, tg, t_let, o, lat, fwd)
	_finish(tg, t_let, t_shut)


func _close_push(k0: float, h: Vector3) -> void :
	var th =  _angle(k0)
	var rel =  Vector2(h.x, h.z) - _h2()
	var u =  clampf(rel.dot(_along(th)), 0.55 * _len, 0.88 * _len)
	var n =  _normal(th)
	var at =  _h2() + _along(th) * u
	var t =  _turn_to(atan2(at.x - h.x, at.y - h.z) / DEG)
	var left =  1 if mirror else 0
	var j =  left if armed else 1
	var sg =  1.0 if j == 0 else -1.0
	var o =  Vector3(h.x, float(a.g) + H_STAND, h.z)
	var yaw =  float(_cur("yaw", 0.0))
	var lat =  _lat(yaw)
	var fwd =  _yaw_dir(yaw)
	var palm =  [Vector3(_handle.x + _side * 0.04, _handle.y + 0.16, u), Vector3(0.0, 1.0, 0.15), Vector3(_side, 0.25, 0.0)]
	var tr =  maxf(0.04, t - 0.24)
	var tg =  t + 0.16
	var span =  CLOSE_TIME * lerpf(0.55, 1.0, th / absf(_open))
	var t_shut =  tg + span
	var t_let =  _when(tg, span, k0, CLOSE_POW, PUSH_LET)
	var pr =  PackedInt32Array([j]) if armed else PackedInt32Array([1, 0])
	for i in pr.size():
		var q =  pr[i]
		var pt =  palm.duplicate()
		if i == 1:
			pt[0] = (palm[0] as Vector3) + Vector3(0.0, 0.02, -0.26)
		_attach(q, tr, t_shut, pt)
		_d(q, tr, 1.0)
		_w(q, tr, 0.0)
		_w(q, tg + 0.03 * i, 1.0)
		_w(q, t_let - 0.04 * i, 1.0)
		_w(q, t_let + 0.45, 0.0)
		_d(q, t_let, 1.0)
		_d(q, t_let + 0.32, 0.0)
		var nm =  "ho" if q == 0 else "hi"
		var s2 =  1.0 if q == 0 else -1.0
		_k(nm, t_let, o + fwd * 0.55 + lat * (0.14 * s2) + Vector3.UP * 0.2)
		_k(nm + "_f", t_let, (fwd + Vector3.UP * 0.8).normalized())
		_k(nm + "_b", t_let, (Vector3.UP - fwd).normalized())
		_k("po" if q == 0 else "pi", tr, (lat * (0.7 * s2) + Vector3.DOWN).normalized())
	var gp =  door_point(k0, palm[0])
	_gaze(0.0, gp, 0.0)
	_gaze(tr, gp, 0.9)
	_gaze(t_let, door_point(0.3, palm[0]), 0.9)
	_gaze(t_shut + 0.1, door_point(0.0, palm[0]), 0.6)
	_gaze(t_shut + 0.4, door_point(0.0, palm[0]), 0.0)
	_k("hips", t, o - fwd * 0.03 + Vector3(0.0, -0.04, 0.0))
	_k("hips", tg, o + fwd * 0.01 + Vector3(0.0, -0.06, 0.0))
	_k("hips", t_let, o + fwd * 0.17 + Vector3(0.0, -0.075, 0.0))
	_k("hips", t_let + 0.14, o + fwd * 0.18 + Vector3(0.0, -0.07, 0.0))
	_k("hips", t_shut + 0.5, o)
	_body(t, {"flex": 4.0, "pitch": 2.0, "twist": -3.0 * sg, "lean": 0.0})
	_body(tg, {"flex": 6.0, "pitch": 4.0, "twist": -5.0 * sg, "lean": 0.0})
	_body(t_let, {"flex": 16.0, "pitch": 11.0, "twist": -13.0 * sg if armed else 6.0, "lean": 0.0})
	_body(t_let + 0.14, {"flex": 15.0, "pitch": 10.0, "twist": -12.0 * sg if armed else 7.0})
	_upright(t_shut + 0.5, false)
	_finish(tg, t_let, t_shut)


func _swing_other(j: int, tg: float, t_let: float, o: Vector3, lat: Vector3, fwd: Vector3) -> void :
	if armed:
		return
	_k("swing", tg, 0.1 if j == 0 else -0.1)
	_k("swing", t_let + 0.05, -0.3 if j == 0 else 0.3)
	_k("swing", t_let + 0.5, 0.0)


func _finish(tg: float, t_let: float, t_shut: float) -> void :
	_drive_shut(tg - 0.02, t_shut - tg + 0.02, _k_static, CLOSE_POW)
	touch_at = tg - 0.04
	let_at = t_let
	shut_at = t_shut
	free_at = t_let + 0.1
	T = maxf(t_shut + 0.44, t_let + 0.5)
	fade_out = T - 0.34


func _build_close_in() -> void :
	_start_seated()
	var k0 =  _k_static
	var hs: Vector3 = _sp.hips
	var pull =  _pt_inner(IN_S, -0.1)
	pull[1] = Vector3(0.0, 0.25, -1.0)
	var p0 =  door_point(k0, pull[0])
	var sh =  hs + Vector3(0.21, 0.45, -0.1)
	var away =  p0 - sh
	var need =  clampf((Vector2(away.x, away.z).length() - 0.46) / 0.46, 0.0, 1.0)
	var tg =  0.34 + 0.06 * need
	var span =  IN_TIME * lerpf(0.6, 1.0, _angle(k0) / absf(_open))
	var t_shut =  tg + span
	fade_in = 0.18
	_attach(0, 0.0, t_shut + 0.12, pull)
	_d(0, 0.0, 0.0)
	_d(0, tg, 1.0)
	_d(0, t_shut + 0.05, 1.0)
	_d(0, t_shut + 0.42, 0.0)
	var rest: Array = _rest_hand(0)
	_hand_pos(0, tg, rest)
	_hand_pos(0, t_shut + 0.42, rest, true)
	_w(0, t_shut + 0.42, 1.0)
	_k("po", 0.0, Vector3(1.0, -0.9, 0.1))
	_k("po", tg, Vector3(0.5, -1.0, -0.2))
	_k("po", t_shut, Vector3(0.6, -1.0, -0.3))
	_k("po", t_shut + 0.3, Vector3(1.0, -1.0, 0.3))
	_gaze(0.0, p0, 0.0)
	_gaze(0.14, p0, 0.9)
	_gaze(tg + span * 0.6, door_point(0.4, pull[0]), 0.8)
	_gaze(t_shut + 0.1, hs + Vector3(0.6, 0.6, 2.0), 0.4)
	_gaze(t_shut + 0.4, hs + Vector3(0.0, 0.75, 4.0), 0.0)
	var pt =  float(_sp.pitch)
	var fx =  float(_sp.flex)
	_k("hips", 0.1, hs + Vector3(-0.004, 0.004, 0.0) * need)
	_k("hips", tg, hs + Vector3(0.055, 0.0, 0.045) * need)
	_k("hips", tg + span * 0.35, hs + Vector3(0.04, 0.0, 0.04) * need)
	_k("hips", t_shut, hs + Vector3(0.0, 0.004, 0.01))
	_k("hips", t_shut + 0.34, hs, true)
	_k("pitch", tg, pt + 11.0 * need)
	_k("pitch", tg + span * 0.4, pt + 11.0 * need)
	_k("pitch", t_shut, pt + 1.0)
	_k("pitch", t_shut + 0.34, pt, true)
	_k("roll", tg, -9.0 * need)
	_k("roll", tg + span * 0.4, -6.0 * need)
	_k("roll", t_shut, 1.0)
	_k("roll", t_shut + 0.34, 0.0, true)
	_k("flex", 0.1, fx + 3.0 * need)
	_k("flex", tg, fx + 20.0 * need)
	_k("flex", tg + span * 0.45, fx + 22.0 * need)
	_k("flex", t_shut, fx + 6.0)
	_k("flex", t_shut + 0.34, fx, true)
	_k("lean", tg, -25.0 * need)
	_k("lean", tg + span * 0.4, -12.0 * need)
	_k("lean", t_shut, 5.0)
	_k("lean", t_shut + 0.16, 3.0)
	_k("lean", t_shut + 0.34, 0.0, true)
	_k("twist", 0.1, 2.0)
	_k("twist", tg, 2.0 - 10.0 * need)
	_k("twist", tg + span * 0.5, 10.0)
	_k("twist", t_shut, 12.0)
	_k("twist", t_shut + 0.34, 0.0, true)
	_drive_shut(tg, span, k0, IN_POW)
	touch_at = tg
	let_at = t_shut + 0.05
	shut_at = t_shut
	free_at = t_shut
	T = t_shut + 0.5
	fade_out = t_shut + 0.28
