class_name CarShift
extends CarMotion

const CROSS =  1.36
const SLIDE =  1.02
const TAIL =  0.2
const FLOOR =  0.35
const SEAT_TOP =  Vector3(0.315, 1.12, -0.25)
const CROSS_HIP =  Vector3(0.0, 0.84, -0.17)

var from_seat =  ""
var to_seat =  ""
var arms_out =  false

var _out =  Transform3D.IDENTITY
var _sd =  1.0


static func reachable(from: String, to: String) -> bool:
	return from != to and VehicleDef.rear_seat(from) == VehicleDef.rear_seat(to)


static func build(car: Vehicle, from: String, to: String, av: PlayerAvatar) -> CarShift:
	var m =  CarShift.new()
	m.kind = Kind.SHIFT
	m._car = car
	m.from_seat = from
	m.to_seat = to
	m._seat_name = to
	var centre =  Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	m._inv_seat = centre.affine_inverse()
	m._seat_world = car.global_transform * centre
	m.mirror = car.seat_local(from).origin.x > 0.0
	m._out = seat_frame(car, to).affine_inverse() * centre
	var p =  m._pose_of(av, from)
	var q =  m._pose_of(av, to)
	av.seat_pose.use(VehicleDef.rear_seat(from))
	m.arms_out = to == "driver"
	m._plan(p, q)
	m._bake()
	return m


func frame(t: float) -> Dictionary:
	return CarMotion.reframe( super.frame(t), _out)


func _pose_of(av: PlayerAvatar, seat: String) -> Dictionary:
	_rear = VehicleDef.rear_seat(seat)
	_driver = seat == "driver"
	_grips.clear()
	_read_seated(av)
	var off =  _from_car(_car.seat_local(seat).origin)
	var out =  _sp.duplicate()
	for nm in ["hips", "fo", "fi"]:
		out[nm] = (_sp[nm] as Vector3) + off
	var hands: Array = []
	for j in 2:
		if _driver and _grips.size() == 2:
			hands.append(_grips[j])
		else:
			var l: Array = _lap[j]
			hands.append([(l[0] as Vector3) + off, l[1], l[2]])
	out.hands = hands
	out.rear = _rear
	out.off = off
	out.side = 1.0 if off.x > 0.0 else -1.0
	return out


func _p(nm: String, t: float, v: Variant, hold =  false) -> void :
	_key(nm, t, v, hold)


func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * _sd, y, z)


func _limb(prefix: String, outer: bool) -> String:
	return prefix + ("o" if outer == (_sd > 0.0) else "i")


func _foot(outer: bool, t: float, p: Vector3, yaw: float, pitch: float, hold =  false) -> void :
	var nm =  _limb("f", outer)
	_p(nm, t, p, hold)
	_p(nm + "_yaw", t, yaw, hold)
	_p(nm + "_pitch", t, pitch, hold)


func _hand(outer: bool, t: float, h: Array, hold =  false) -> void :
	var nm =  _limb("h", outer)
	_p(nm, t, h[0], hold)
	_p(nm + "_f", t, h[1], hold)
	_p(nm + "_b", t, h[2], hold)
	_p(nm + "_w", t, 1.0, hold)


func _pole(outer: bool, t: float, v: Vector3) -> void :
	_p(_limb("p", outer), t, v)


func _knee(outer: bool, t: float, v: Vector3) -> void :
	_p(_limb("k", outer), t, v.normalized())


func _turn(nm: String, t: float, v: float, hold =  false) -> void :
	_p(nm, t, v * _sd, hold)


func _hand_of(p: Dictionary, outer: bool) -> Array:
	var first =  outer == (_sd > 0.0)
	return (p.hands as Array)[0 if first else 1]


func _foot_of(p: Dictionary, outer: bool) -> Array:
	var nm =  _limb("f", outer)
	return [p[nm], float(p[nm + "_yaw"]), float(p[nm + "_pitch"])]


func _plan(p: Dictionary, q: Dictionary) -> void :
	fade_in = 0.18
	_sd = float(p.side)
	_seated(p)
	var d =  SLIDE if bool(p.rear) else CROSS
	if bool(p.rear):
		_slide(p, q)
	else:
		_cross(p, q)
	_key("hips", d, q.hips, true)
	_key("yaw", d, 0.0, true)
	_key("pitch", d, q.pitch, true)
	_key("flex", d, q.flex, true)
	for nm in ["roll", "lean", "twist"]:
		_key(nm, d, 0.0, true)
	for outer in [true, false]:
		_hand(outer, d, _hand_of(q, outer), true)
	T = d + TAIL
	fade_out = d
	_settle(q, T)


func _settle(q: Dictionary, t: float) -> void :
	_key("hips", t, q.hips, true)
	_key("yaw", t, 0.0, true)
	_key("pitch", t, q.pitch, true)
	_key("flex", t, q.flex, true)
	for nm in ["roll", "lean", "twist", "gz_w"]:
		_key(nm, t, 0.0, true)
	for nm in ["fo", "fi"]:
		_key(nm, t, q[nm], true)


func _seated(p: Dictionary) -> void :
	_p("hips", 0.0, p.hips, true)
	_p("yaw", 0.0, 0.0, true)
	_p("pitch", 0.0, p.pitch, true)
	_p("flex", 0.0, p.flex, true)
	for nm in ["roll", "lean", "twist", "head", "head_yaw", "head_roll", "swing", "ho_d", "hi_d", "gz_w"]:
		_p(nm, 0.0, 0.0, true)
	for outer in [true, false]:
		var f =  _foot_of(p, outer)
		_foot(outer, 0.0, f[0], f[1], f[2], true)
		_hand(outer, 0.0, _hand_of(p, outer), true)
		_knee(outer, 0.0, KNEE_UP)


func _cross(p: Dictionary, q: Dictionary) -> void :
	var h0: Vector3 = p.hips
	var h1: Vector3 = q.hips
	var mid =  (h0.x + h1.x) * 0.5
	var ox =  absf(h0.x - mid)
	var fy =  FLOOR + ANKLE
	var at =  func(x: float, y: float, z: float) -> Vector3: return Vector3(mid, 0.0, 0.0) + _v(x, y, z)
	_p("hips", 0.14, h0 + _v(-0.02, 0.012, 0.025))
	_p("hips", 0.34, at.call(ox - 0.15, h0.y + 0.085, h0.z - 0.02))
	_p("hips", 0.52, at.call(0.2, CROSS_HIP.y - 0.02, -0.06))
	_p("hips", 0.7, at.call(0.0, CROSS_HIP.y, CROSS_HIP.z))
	_p("hips", 0.88, at.call(-0.2, CROSS_HIP.y - 0.02, -0.06))
	_p("hips", 1.06, at.call(0.15 - ox, h1.y + 0.08, h1.z - 0.02))
	_turn("yaw", 0.3, -12.0)
	_turn("yaw", 0.6, -7.0)
	_turn("yaw", 0.95, 9.0)
	_p("pitch", 0.16, float(p.pitch) + 12.0)
	_p("pitch", 0.45, 4.0)
	_p("pitch", 0.7, 6.0)
	_p("pitch", 1.0, 2.0)
	_p("flex", 0.16, float(p.flex) + 16.0)
	_p("flex", 0.45, 29.0)
	_p("flex", 0.7, 34.0)
	_p("flex", 1.0, 26.0)
	_turn("lean", 0.2, 5.0)
	_turn("lean", 0.46, 10.0)
	_turn("lean", 0.8, 0.0)
	_turn("lean", 1.05, -7.0)
	_turn("twist", 0.2, -8.0)
	_turn("twist", 0.6, 4.0)
	_turn("twist", 1.0, 6.0)
	var i0: Array = _foot_of(p, false)
	var i1: Array = _foot_of(q, false)
	var o0: Array = _foot_of(p, true)
	var o1: Array = _foot_of(q, true)
	var near: Vector3 = at.call(0.235, fy, 0.5)
	var far: Vector3 = at.call(-0.235, fy, 0.5)
	_foot(false, 0.06, i0[0], i0[1], i0[2], true)
	_foot(false, 0.17, at.call(0.26, fy + 0.22, 0.56), -2.0 * _sd, 4.0)
	_foot(false, 0.29, at.call(0.06, 0.96, 0.46), -6.0 * _sd, 10.0)
	_foot(false, 0.38, at.call(-0.13, 0.95, 0.45), -6.0 * _sd, 8.0)
	_foot(false, 0.48, at.call(-0.23, fy + 0.2, 0.49), -4.0 * _sd, 2.0)
	_foot(false, 0.55, far, -6.0 * _sd, 0.0, true)
	_foot(false, 0.82, far, -6.0 * _sd, 0.0, true)
	_foot(false, 0.94, (far + (i1[0] as Vector3)) * 0.5 + Vector3(0.0, 0.07, 0.0), -3.0 * _sd, 2.0)
	_foot(false, 1.06, i1[0], i1[1], i1[2], true)
	_knee(false, 0.18, _v(0.0, 1.0, 0.2))
	_knee(false, 0.36, _v(0.1, 1.0, 0.0))
	_knee(false, 0.56, _v(-0.35, 0.9, 0.4))
	_knee(false, 0.8, _v(-0.3, 0.9, 0.4))
	_knee(false, 1.06, KNEE_UP)
	_foot(true, 0.22, o0[0], o0[1], o0[2], true)
	_foot(true, 0.32, (near + (o0[0] as Vector3)) * 0.5 + Vector3(0.0, 0.06, 0.0), 2.0 * _sd, 0.0)
	_foot(true, 0.42, near, 6.0 * _sd, 0.0, true)
	_foot(true, 0.74, near, 6.0 * _sd, 0.0, true)
	_foot(true, 0.83, at.call(0.2, fy + 0.26, 0.47), 6.0 * _sd, 4.0)
	_foot(true, 0.93, at.call(0.06, 0.96, 0.45), 6.0 * _sd, 10.0)
	_foot(true, 1.02, at.call(-0.13, 0.95, 0.46), 4.0 * _sd, 8.0)
	_foot(true, 1.13, at.call(-0.28, fy + 0.2, 0.58), 2.0 * _sd, 4.0)
	_foot(true, 1.25, o1[0], o1[1], o1[2], true)
	_knee(true, 0.42, _v(0.35, 0.9, 0.4))
	_knee(true, 0.74, _v(0.35, 0.9, 0.35))
	_knee(true, 0.92, _v(-0.1, 1.0, 0.0))
	_knee(true, 1.25, KNEE_UP)
	var far_top =  [at.call( - SEAT_TOP.x, SEAT_TOP.y, SEAT_TOP.z), _v(-0.35, -0.1, -0.9).normalized(), Vector3(0.0, 1.0, -0.1)]
	var own_top =  [at.call(SEAT_TOP.x, SEAT_TOP.y, SEAT_TOP.z), _v(0.35, -0.1, -0.9).normalized(), Vector3(0.0, 1.0, -0.1)]
	var h_in: Array = _hand_of(q, false)
	var h_out: Array = _hand_of(q, true)
	_hand(false, 0.08, _hand_of(p, false))
	_hand(false, 0.34, far_top)
	_hand(false, 0.58, far_top)
	_hand(false, 0.84, [at.call(-0.62, 0.98, 0.26), _v(0.1, -0.3, 1.0).normalized(), Vector3(0.0, 1.0, 0.3)])
	_hand(false, 1.16, h_in)
	_pole(false, 0.0, _v(-1.0, -1.0, 0.3))
	_pole(false, 0.34, _v(-1.0, -0.8, 0.0))
	_pole(false, 0.58, _v(-1.0, -0.8, -0.3))
	_pole(false, 1.16, _v(-1.0, -1.0, 0.0))
	_hand(true, 0.2, _hand_of(p, true))
	_hand(true, 0.46, own_top)
	_hand(true, 0.8, own_top)
	_hand(true, 1.12, [(h_out[0] as Vector3) + _v(0.12, 0.02, -0.06), h_out[1], h_out[2]])
	_pole(true, 0.0, _v(1.0, -1.0, 0.3))
	_pole(true, 0.46, _v(1.0, -0.7, -0.2))
	_pole(true, 0.8, _v(0.3, -0.7, -0.9))
	_pole(true, 1.0, _v(0.3, -0.7, -0.9))
	_pole(true, 1.3, _v(1.0, -1.0, 0.1))


func _slide(p: Dictionary, q: Dictionary) -> void :
	var h0: Vector3 = p.hips
	var h1: Vector3 = q.hips
	var mid =  (h0.x + h1.x) * 0.5
	var at =  func(x: float, y: float, z: float) -> Vector3: return Vector3(mid, 0.0, 0.0) + _v(x, y, z)
	_p("hips", 0.1, h0 + _v(-0.01, 0.006, 0.035))
	_p("hips", 0.3, h0.lerp(h1, 0.26) + Vector3(0.0, 0.07, 0.07))
	_p("hips", 0.46, h0.lerp(h1, 0.5) + Vector3(0.0, 0.04, 0.06))
	_p("hips", 0.64, h0.lerp(h1, 0.76) + Vector3(0.0, 0.065, 0.06))
	_p("hips", 0.84, h1 + Vector3(0.0, 0.01, 0.02))
	_turn("yaw", 0.28, -9.0)
	_turn("yaw", 0.62, -3.0)
	_p("pitch", 0.18, float(p.pitch) + 13.0)
	_p("pitch", 0.6, float(p.pitch) + 13.0)
	_p("flex", 0.18, float(p.flex) + 24.0)
	_p("flex", 0.6, float(p.flex) + 24.0)
	_turn("lean", 0.24, 9.0)
	_turn("lean", 0.6, 2.0)
	_turn("lean", 0.84, -4.0)
	_turn("twist", 0.24, -7.0)
	_turn("twist", 0.65, 3.0)
	var fi0: Array = _foot_of(p, false)
	var fi1: Array = _foot_of(q, false)
	var fo0: Array = _foot_of(p, true)
	var fo1: Array = _foot_of(q, true)
	var lift =  Vector3(0.0, 0.1, -0.02)
	var mid_i =  (fi0[0] as Vector3).lerp(fi1[0], 0.46)
	var mid_o =  (fo0[0] as Vector3).lerp(fo1[0], 0.5)
	_foot(false, 0.05, fi0[0], fi0[1], fi0[2], true)
	_foot(false, 0.17, (fi0[0] as Vector3).lerp(mid_i, 0.5) + lift, 0.0, -4.0)
	_foot(false, 0.28, mid_i, 0.0, fi0[2], true)
	_foot(false, 0.5, mid_i, 0.0, fi0[2], true)
	_foot(false, 0.62, mid_i.lerp(fi1[0], 0.5) + lift, 0.0, -4.0)
	_foot(false, 0.73, fi1[0], fi1[1], fi1[2], true)
	_foot(true, 0.28, fo0[0], fo0[1], fo0[2], true)
	_foot(true, 0.39, (fo0[0] as Vector3).lerp(mid_o, 0.5) + lift, 0.0, -4.0)
	_foot(true, 0.5, mid_o, 0.0, fo0[2], true)
	_foot(true, 0.7, mid_o, 0.0, fo0[2], true)
	_foot(true, 0.81, mid_o.lerp(fo1[0], 0.5) + lift, 0.0, -4.0)
	_foot(true, 0.92, fo1[0], fo1[1], fo1[2], true)
	for outer in [true, false]:
		_knee(outer, 0.5, KNEE_UP)
	var down =  [Vector3(0.0, -0.25, 1.0), Vector3(0.0, 1.0, 0.25)]
	var pull =  [at.call(-0.31, 1.1, -0.35), _v(-0.1, -0.2, 1.0).normalized(), Vector3(0.0, 1.0, 0.2)]
	_hand(true, 0.04, _hand_of(p, true))
	_hand(true, 0.17, [h0 + _v(0.21, -0.01, 0.06), down[0], down[1]])
	_hand(true, 0.4, [h0 + _v(0.15, 0.0, 0.06), down[0], down[1]])
	_hand(true, 0.66, [h1 + _v(0.3, 0.06, 0.18), down[0], down[1]])
	_hand(false, 0.04, _hand_of(p, false))
	_hand(false, 0.26, pull)
	_hand(false, 0.6, pull)
	_hand(false, 0.82, [h1 + _v(-0.2, 0.04, 0.2), down[0], down[1]])
	_pole(true, 0.0, _v(1.0, -0.8, -0.3))
	_pole(false, 0.0, _v(-1.0, -0.8, 0.0))
