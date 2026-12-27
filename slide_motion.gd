class_name SlideMotion
extends RefCounted

const G =  9.8
const ENTER_SPEED =  5.0
const DOWNHILL_ENTER =  1.0
const STAND_MAX =  7.5
const END_SPEED =  2.2
const AIR_T =  0.25
const REARM =  0.8
const MAX_SLOPE =  deg_to_rad(70.0)
const MU =  {"concrete": 0.53, "wood": 0.4, "metal": 0.35, "glass": 0.3, "fabric": 0.62}
const RHO =  1.2
const CDA =  0.4
const MASS =  82.8
const STEER_SHARE =  0.3
const HEEL_SHARE =  0.5
const MU_SHOE =  0.8
const STICK =  0.4
const TILT_MAX =  deg_to_rad(60.0)
const GROUND_PROBE =  0.35
const CLIMB_MIN =  0.004
const EDGE_RISE =  0.05
const EDGE_STEP =  0.03
const EDGE_PROBE =  0.06
const EDGE_FLAT =  0.01
const AHEAD =  deg_to_rad(80.0)


static func ahead(flat: Vector2, yaw: float) -> bool:
	var s =  flat.length()
	return s > 0.01 and flat.dot(Vector2( - sin(yaw), - cos(yaw))) >= cos(AHEAD) * s


static func heading(flat: Vector2) -> float:
	return atan2( - flat.x, - flat.y)


static func steer_of(v: Vector3, wish: Vector3) -> float:
	var flat =  Vector2(v.x, v.z)
	if flat.length() < 0.5:
		return 0.0
	flat = flat.normalized()
	return clampf(wish.x * - flat.y + wish.z * flat.x, -1.0, 1.0)


static func after_climb(speed: float, climb: float) -> float:
	return sqrt(maxf(0.0, speed * speed - 2.0 * G * climb))


static func mu_of(surface: String) -> float:
	return float(MU.get(surface, MU[SurfaceFX.DEFAULT]))


static func gravity_along(n: Vector3) -> Vector3:
	var g =  Vector3.DOWN * G
	return g - n * g.dot(n)


static func pull(n: Vector3, mu: float) -> float:
	var c =  clampf(n.y, 0.0, 1.0)
	return G * (sqrt(maxf(0.0, 1.0 - c * c)) - mu * c)


static func downhill_speed(v: Vector3, n: Vector3) -> float:
	var d =  gravity_along(n)
	if d.length_squared() < 1e-06:
		return 0.0
	return v.dot(d.normalized())


static func level_onto(flat: Vector2, n: Vector3) -> Vector3:
	var ny =  maxf(n.y, 0.05)
	return Vector3(flat.x, - (n.x * flat.x + n.z * flat.y) / ny, flat.y)


static func tilt_of(n: Vector3, body_yaw: float) -> Vector2:
	var l =  Basis(Vector3.UP, body_yaw + PI).inverse() * n
	return Vector2(clampf(atan2( - l.z, l.y), - TILT_MAX, TILT_MAX), clampf(atan2( - l.x, l.y), - TILT_MAX, TILT_MAX))


static func drag(speed: float) -> float:
	return 0.5 * RHO * CDA * speed * speed / MASS


static func step(v: Vector3, n: Vector3, wish: Vector3, mu: float, dt: float) -> Vector3:
	var t =  v - n * v.dot(n)
	var load =  G * clampf(n.y, 0.0, 1.0)
	var fric =  mu * load
	var side =  Vector3.ZERO
	var speed =  t.length()
	if speed > 0.01:
		var dir =  t / speed
		var w =  wish - n * wish.dot(n)
		var lat =  w - dir * w.dot(dir)
		var lat_k =  minf(lat.length(), 1.0)
		if lat_k > 0.001:
			side = lat.normalized() * lat_k * STEER_SHARE * mu * load
			fric += lat_k * STEER_SHARE * mu * load
		fric += clampf( - w.dot(dir), 0.0, 1.0) * HEEL_SHARE * maxf(0.0, MU_SHOE - mu) * load
	t += (gravity_along(n) + side) * dt
	var s =  t.length()
	var lose =  (fric + drag(s)) * dt
	if s <= lose:
		return Vector3.ZERO
	return t * ((s - lose) / s)


static func air(flat: Vector2, dt: float) -> Vector2:
	var s =  flat.length()
	if s < 0.0001:
		return flat
	return flat * (maxf(0.0, s - drag(s) * dt) / s)
