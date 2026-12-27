class_name CarLidMotion
extends CarDoorMotion

const STAND_OFF =  0.36
const OPEN_X =  0.5
const SIDE_OFF =  0.4
const CLOSE_OFF =  0.3
const PULL_FRONT_K =  0.2
const SIDE_S =  0.7
const GRIP_X =  0.22
const LIFT_H =  1.62
const PUSH_H =  1.8
const LIFT_TIME =  0.46
const PUSH_TIME =  0.18
const RISE_TIME =  0.42
const PULL_K =  0.42
const PULL_TIME =  0.42
const PRESS_K =  0.1
const PRESS_TIME =  0.22
const DROP_TIME =  0.16

var _axis =  Vector3.RIGHT
var _tip =  -1.0
var _half_w =  0.9
var _lip =  -0.12
var _lid_top =  0.03


static func lid(car: Vehicle, n: String) -> bool:
	return car.panels.has(n) and not bool(car.panels[n].door)


static func build_lid(car: Vehicle, n: String, opening: bool, av: PlayerAvatar, root: Transform3D, has_gun: bool, carrying =  false) -> CarLidMotion:
	var m =  CarLidMotion.new()
	m._lid(car, n, Transform3D.IDENTITY)
	var face =  m._spot(car, opening, root.origin)
	m._lid(car, n, Transform3D(face.basis, root.origin))
	m.armed = has_gun or carrying
	m.carry = carrying
	m._start_at(av, root)
	m._k_static = car.panel_k(n)
	m.drives_door = true
	m.fade_in = 0.2
	if opening:
		m.kind = Kind.OPEN_OUT
		m._build_lift()
	else:
		m.kind = Kind.CLOSE_OUT
		m._build_press()
	m._bake()
	return m


func _one() -> int:
	return (0 if mirror else 1) if carry else (1 if mirror else 0)


static func stand_lid(car: Vehicle, n: String, opening: bool, at_car: Vector3) -> Transform3D:
	var m =  CarLidMotion.new()
	m._lid(car, n, Transform3D.IDENTITY)
	return m._spot(car, opening, at_car)


func _lid(car: Vehicle, n: String, root: Transform3D) -> void :
	_car = car
	door = n
	var p: Dictionary = car.panels[n]
	_hinge = p.hinge
	_open = float(p.open)
	_axis = (p.axis as Vector3).normalized()
	var h: Vector3 = p.handle
	_tip = signf(h.z) if absf(h.z) > 0.01 else -1.0
	_len = absf(h.z)
	_lip = h.y
	var box: AABB = p.aabb
	_half_w = minf( - box.position.x, box.end.x)
	_lid_top = box.end.y
	root_local = root
	_inv_seat = root.affine_inverse()
	_seat_world = car.global_transform * root
	var left =  root.basis * Vector3.RIGHT
	mirror = left.z * _tip < 0.0 if absf(left.z) > 0.3 else false


func _door_xf(k: float) -> Transform3D:
	return Transform3D(Basis(_axis, smoothstep(0.0, 1.0, clampf(k, 0.0, 1.0)) * _open), _hinge)


func _edge_k(h: float) -> float:
	var lo =  0.0
	var hi =  1.0
	for i in 24:
		var mid =  (lo + hi) * 0.5
		if (_door_xf(mid) * Vector3(0.0, _lip, _tip * _len)).y < h:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


func _spot(car: Vehicle, opening: bool, c: Vector3) -> Transform3D:
	var b =  car.bounds_local()
	if opening:
		var end =  b.position.z if _tip < 0.0 else b.end.z
		var at =  Vector3(clampf(c.x, - OPEN_X, OPEN_X), c.y, end + _tip * STAND_OFF)
		var face =  Vector3(0.0, 0.0, - _tip)
		return Transform3D(Basis.looking_at( - face, Vector3.UP), at)
	var end2 =  b.position.z if _tip < 0.0 else b.end.z
	var front =  Vector3(clampf(c.x, - OPEN_X, OPEN_X), c.y, end2 + _tip * CLOSE_OFF)
	var side =  -1.0 if c.x < 0.0 else 1.0
	var g =  _door_xf(car.panel_k(door)) * Vector3(side * _half_w, _lid_top, _tip * _len * SIDE_S)
	var at2 =  Vector3(side * (_half_w + SIDE_OFF + 0.08), c.y, g.z)
	var w =  car.half_width()
	at2.x = side * maxf(absf(at2.x), w - 0.12)
	var flat =  Vector2(c.x, c.z)
	if flat.distance_to(Vector2(front.x, front.z)) <= flat.distance_to(Vector2(at2.x, at2.z)):
		return Transform3D(Basis.looking_at(Vector3(0.0, 0.0, _tip), Vector3.UP), front)
	return Transform3D(Basis.looking_at(Vector3(side, 0.0, 0.0), Vector3.UP), at2)


func _grip_under(x: float) -> Array:
	return [Vector3(x, _lip - 0.02, _tip * (_len - 0.03)), Vector3(0.0, 0.45, - _tip).normalized(), Vector3(0.0, -1.0, 0.15 * _tip).normalized()]


func _grip_top(x: float, s: float) -> Array:
	return [Vector3(x, _lid_top + 0.035, _tip * _len * s), Vector3( - signf(x) * 0.35, 0.0, _tip).normalized(), Vector3(0.0, 1.0, 0.0)]


func _build_lift() -> void :
	var k0 =  _k_static
	var t =  _turn_to(0.0)
	var h: Vector3 = _cur("hips", Vector3.ZERO)
	var o =  Vector3(h.x, float(a.g) + H_STAND, h.z)
	var yaw =  float(_cur("yaw", 0.0))
	var fwd =  _yaw_dir(yaw)
	var tr =  maxf(0.04, t - 0.22)
	var tg =  t + 0.16
	var k_lift =  maxf(k0, _edge_k(float(a.g) + LIFT_H))
	var k_push =  maxf(k_lift, _edge_k(float(a.g) + PUSH_H))
	var t_lift =  tg + LIFT_TIME
	var t_let =  t_lift + PUSH_TIME
	var left =  _one()
	var hands =  PackedInt32Array([left]) if armed else PackedInt32Array([0, 1])
	var px =  root_local.origin.x
	var dirx =  root_local.basis.x.x
	var cx =  px
	for j in hands:
		var sx =  (1.0 if j == 0 else -1.0) * (-1.0 if mirror else 1.0)
		var g =  _grip_under(px + (0.0 if armed else GRIP_X * sx * dirx))
		_attach(j, tr, t_let + 0.1, g)
		_d(j, tr, 0.0)
		_d(j, tg - 0.03, 1.0)
		_d(j, t_let, 1.0)
		_d(j, t_let + 0.3, 0.0)
		_w(j, tr, 0.0)
		_w(j, tg, 1.0)
		_w(j, t_let + 0.02, 1.0)
		_w(j, t_let + 0.46, 0.0)
		_hand_pos(j, tr, [door_point(k0, (g[0] as Vector3) + Vector3(0.0, -0.08, - _tip * 0.1)), _door_dir(k0, g[1]), _door_dir(k0, g[2])])
		var up =  o + fwd * 0.42 + _lat(yaw) * (0.2 * (1.0 if j == 0 else -1.0)) + Vector3.UP * 0.62
		_k("ho" if j == 0 else "hi", t_let + 0.12, up)
		_k(("ho" if j == 0 else "hi") + "_f", t_let + 0.12, (Vector3.UP + fwd * 0.4).normalized())
		_k(("ho" if j == 0 else "hi") + "_b", t_let + 0.12, - fwd)
		_k("po" if j == 0 else "pi", tr, (_lat(yaw) * (0.8 if j == 0 else -0.8) + Vector3.DOWN).normalized())
		_k("po" if j == 0 else "pi", t_let, (_lat(yaw) * (1.0 if j == 0 else -1.0) + Vector3.DOWN * 0.3 - fwd * 0.4).normalized())
	_k("hips", t, o + Vector3(0.0, -0.03, 0.0))
	_k("hips", tg, o + fwd * 0.02 + Vector3(0.0, -0.11, 0.0))
	_k("hips", tg + LIFT_TIME * 0.5, o + fwd * 0.05 + Vector3(0.0, -0.06, 0.0))
	_k("hips", t_lift, o + fwd * 0.1 + Vector3(0.0, -0.01, 0.0))
	_k("hips", t_let, o + fwd * 0.13 + Vector3(0.0, 0.0, 0.0))
	_k("hips", t_let + RISE_TIME, o, true)
	_body(t, {"flex": 10.0, "pitch": 6.0, "twist": 0.0, "lean": 0.0})
	_body(tg, {"flex": 24.0, "pitch": 18.0})
	_body(tg + LIFT_TIME * 0.5, {"flex": 14.0, "pitch": 10.0})
	_body(t_lift, {"flex": 2.0, "pitch": 2.0})
	_body(t_let, {"flex": -4.0, "pitch": -2.0})
	_upright(t_let + RISE_TIME, false)
	var e0 =  door_point(k0, Vector3(cx, _lip, _tip * _len))
	_gaze(0.0, e0, 0.0)
	_gaze(tr, e0, 0.9)
	_gaze(t_lift, door_point(k_lift, Vector3(cx, _lip, _tip * _len)), 0.7)
	_gaze(t_let + RISE_TIME, door_point(1.0, Vector3(cx, _lip, _tip * _len * 0.6)), 0.0)
	_k("door", tg - 0.02, k0, true)
	_k("door", tg + LIFT_TIME * 0.5, lerpf(k0, k_lift, 0.42))
	_k("door", t_lift, k_lift)
	_k("door", t_let, k_push)
	_k("door", t_let + RISE_TIME, 1.0, true)
	touch_at = tg - 0.04
	let_at = t_let
	shut_at = t_let + RISE_TIME
	free_at = t_let + 0.08
	T = t_let + maxf(RISE_TIME, 0.5) + 0.08
	fade_out = T - 0.34


func _build_press() -> void :
	if absf((root_local.basis * Vector3.BACK).z) > 0.7:
		_build_pull()
		return
	var k0 =  _k_static
	var t =  _turn_to(0.0)
	var h: Vector3 = _cur("hips", Vector3.ZERO)
	var o =  Vector3(h.x, float(a.g) + H_STAND, h.z)
	var yaw =  float(_cur("yaw", 0.0))
	var fwd =  _yaw_dir(yaw)
	var lat =  _lat(yaw)
	var tr =  maxf(0.04, t - 0.22)
	var tg =  t + 0.16
	var side =  -1.0 if root_local.origin.x < 0.0 else 1.0
	var k_pull =  minf(k0, PULL_K)
	var k_press =  minf(k_pull, PRESS_K)
	var t_pull =  tg + PULL_TIME * lerpf(0.6, 1.0, k0)
	var t_press =  t_pull + PRESS_TIME
	var t_shut =  t_press + DROP_TIME
	var j =  _one() if armed else 0
	var tip_g =  _grip_top(side * (_half_w - 0.07), SIDE_S + 0.12)
	_attach(j, tr, t_press + 0.06, tip_g)
	_d(j, tr, 0.0)
	_d(j, tg - 0.03, 1.0)
	_d(j, t_press, 1.0)
	_d(j, t_press + 0.1, 0.0)
	_hand_pos(j, t_press + 0.02, [door_point(k_press, (tip_g[0] as Vector3) + Vector3(0.0, 0.03, 0.0)), _door_dir(k_press, tip_g[1]), _door_dir(k_press, tip_g[2])], true)
	_w(j, tr, 0.0)
	_w(j, tg, 1.0)
	_w(j, t_press + 0.02, 1.0)
	_w(j, t_press + 0.46, 0.0)
	_hand_pos(j, tr, [door_point(k0, (tip_g[0] as Vector3) + Vector3(0.0, 0.1, 0.0)), _door_dir(k0, tip_g[1]), _door_dir(k0, tip_g[2])])
	_k("po" if j == 0 else "pi", tr, (lat * (0.7 if j == 0 else -0.7) + Vector3.DOWN * 0.6 - fwd * 0.3).normalized())
	if not armed:
		var o2 =  1 - j
		var mid_g =  _grip_top(side * (_half_w - 0.1), SIDE_S - 0.25)
		var t_on =  lerpf(tg, t_pull, 0.55)
		_attach(o2, t_on - 0.2, t_press + 0.06, mid_g)
		_d(o2, t_on - 0.22, 0.0)
		_d(o2, t_on, 1.0)
		_d(o2, t_press, 1.0)
		_d(o2, t_press + 0.1, 0.0)
		_hand_pos(o2, t_press + 0.02, [door_point(k_press, (mid_g[0] as Vector3) + Vector3(0.0, 0.03, 0.0)), _door_dir(k_press, mid_g[1]), _door_dir(k_press, mid_g[2])], true)
		_w(o2, t_on - 0.24, 0.0)
		_w(o2, t_on - 0.04, 1.0)
		_w(o2, t_press + 0.02, 1.0)
		_w(o2, t_press + 0.46, 0.0)
		_hand_pos(o2, t_on - 0.24, [door_point(lerpf(k0, k_pull, 0.4), (mid_g[0] as Vector3) + Vector3(0.0, 0.12, 0.0)), _door_dir(k0, mid_g[1]), _door_dir(k0, mid_g[2])])
		_k("po" if o2 == 0 else "pi", t_on - 0.24, (lat * (0.7 if o2 == 0 else -0.7) + Vector3.DOWN * 0.6 - fwd * 0.3).normalized())
	_k("hips", t, o + Vector3(0.0, -0.01, 0.0))
	_k("hips", tg, o + fwd * 0.03 + Vector3(0.0, 0.0, 0.0))
	_k("hips", t_pull, o + fwd * 0.07 + Vector3(0.0, -0.07, 0.0))
	_k("hips", t_press, o + fwd * 0.1 + Vector3(0.0, -0.1, 0.0))
	_k("hips", t_shut + 0.42, o, true)
	_body(t, {"flex": 2.0, "pitch": 0.0, "twist": 0.0, "lean": 0.0})
	_body(tg, {"flex": -2.0, "pitch": -3.0})
	_body(t_pull, {"flex": 18.0, "pitch": 9.0})
	_body(t_press, {"flex": 22.0, "pitch": 14.0})
	_body(t_press + 0.12, {"flex": 20.0, "pitch": 12.0})
	_upright(t_shut + 0.42, false)
	var gp =  door_point(k0, tip_g[0])
	_gaze(0.0, gp, 0.0)
	_gaze(tr, gp, 0.9)
	_gaze(t_press, door_point(0.0, tip_g[0]), 0.8)
	_gaze(t_shut + 0.42, door_point(0.0, tip_g[0]), 0.0)
	_k("door", tg - 0.02, k0, true)
	_k("door", t_pull, k_pull)
	_k("door", t_press, k_press)
	_k("door", t_shut, 0.0, true)
	touch_at = tg - 0.04
	let_at = t_press
	shut_at = t_shut
	free_at = t_press + 0.1
	T = maxf(t_shut + 0.44, t_press + 0.52)
	fade_out = T - 0.34


func _build_pull() -> void :
	var k0 =  _k_static
	var t =  _turn_to(0.0)
	var h: Vector3 = _cur("hips", Vector3.ZERO)
	var o =  Vector3(h.x, float(a.g) + H_STAND, h.z)
	var yaw =  float(_cur("yaw", 0.0))
	var fwd =  _yaw_dir(yaw)
	var lat =  _lat(yaw)
	var tr =  maxf(0.04, t - 0.24)
	var tg =  t + 0.16
	var k_pull =  minf(k0, PULL_FRONT_K)
	var k_press =  minf(k_pull, PRESS_K * 0.5)
	var t_pull =  tg + PULL_TIME * lerpf(0.7, 1.0, k0)
	var t_press =  t_pull + PRESS_TIME * 0.7
	var t_shut =  t_press + DROP_TIME
	var px =  root_local.origin.x
	var dirx =  root_local.basis.x.x
	var left =  _one()
	var hands =  PackedInt32Array([left]) if armed else PackedInt32Array([0, 1])
	for j in hands:
		var sx =  (1.0 if j == 0 else -1.0) * (-1.0 if mirror else 1.0)
		var g =  _grip_top(px + (0.0 if armed else GRIP_X * sx * dirx), 0.96)
		g[1] = Vector3( - signf(px + GRIP_X * sx * dirx) * 0.15, -0.25, - _tip).normalized()
		_attach(j, tr, t_press + 0.06, g)
		_d(j, tr, 0.0)
		_d(j, tg - 0.03, 1.0)
		_d(j, t_press, 1.0)
		_d(j, t_press + 0.1, 0.0)
		_hand_pos(j, t_press + 0.02, [door_point(k_press, (g[0] as Vector3) + Vector3(0.0, 0.03, 0.0)), _door_dir(k_press, g[1]), _door_dir(k_press, g[2])], true)
		_w(j, tr, 0.0)
		_w(j, tg, 1.0)
		_w(j, t_press + 0.02, 1.0)
		_w(j, t_press + 0.46, 0.0)
		_hand_pos(j, tr, [door_point(k0, (g[0] as Vector3) + Vector3(0.0, 0.04, _tip * 0.12)), _door_dir(k0, g[1]), _door_dir(k0, g[2])])
		var s2 =  1.0 if j == 0 else -1.0
		_k("po" if j == 0 else "pi", tr, (lat * (0.8 * s2) + Vector3.DOWN * 0.5 - fwd * 0.2).normalized())
		_k("po" if j == 0 else "pi", t_pull, (lat * (0.9 * s2) + Vector3.DOWN * 0.6 - fwd * 0.4).normalized())
	_k("hips", t, o + fwd * 0.06 + Vector3(0.0, -0.01, 0.0))
	_k("hips", tg, o + fwd * 0.16 + Vector3(0.0, 0.0, 0.0))
	_k("hips", lerpf(tg, t_pull, 0.55), o - fwd * 0.04 + Vector3(0.0, -0.02, 0.0))
	_k("hips", t_pull, o + fwd * 0.04 + Vector3(0.0, -0.07, 0.0))
	_k("hips", t_press, o + fwd * 0.04 + Vector3(0.0, -0.09, 0.0))
	_k("hips", t_shut + 0.42, o, true)
	_body(t, {"flex": 8.0, "pitch": 6.0, "twist": 0.0, "lean": 0.0})
	_body(tg, {"flex": 12.0, "pitch": 12.0})
	_body(lerpf(tg, t_pull, 0.55), {"flex": 2.0, "pitch": -2.0})
	_body(t_pull, {"flex": 24.0, "pitch": 14.0})
	_body(t_press, {"flex": 30.0, "pitch": 18.0})
	_body(t_press + 0.12, {"flex": 26.0, "pitch": 15.0})
	_upright(t_shut + 0.42, false)
	var gp =  door_point(k0, Vector3(px, _lip, _tip * _len))
	_gaze(0.0, gp, 0.0)
	_gaze(tr, gp, 0.9)
	_gaze(t_press, door_point(0.0, Vector3(px, _lip, _tip * _len)), 0.8)
	_gaze(t_shut + 0.42, door_point(0.0, Vector3(px, _lip, _tip * _len)), 0.0)
	_k("door", tg - 0.02, k0, true)
	_k("door", lerpf(tg, t_pull, 0.5), lerpf(k0, k_pull, 0.4))
	_k("door", t_pull, k_pull)
	_k("door", t_press, k_press)
	_k("door", t_shut, 0.0, true)
	touch_at = tg - 0.04
	let_at = t_press
	shut_at = t_shut
	free_at = t_press + 0.1
	T = maxf(t_shut + 0.44, t_press + 0.52)
	fade_out = T - 0.34
