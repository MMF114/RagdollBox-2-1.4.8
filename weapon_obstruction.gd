class_name WeaponObstruction
extends RefCounted

const RADIUS =  0.03
const MARGIN =  0.03
const CLOSE_READY =  0.05
const PULL_MIN =  0.05
const PULL_MAX =  0.15
const ADS_EYE_MIN =  0.04
const EDGE_RANGE =  0.25
const EDGE_REARM =  0.8
const ADS_REARM =  0.02
const ANGLE_MAX =  deg_to_rad(80.0)
const HIGH_PITCH =  deg_to_rad(15.0)
const PULL_W_IN =  22.0
const PULL_W_OUT =  9.0
const PULL_VMAX =  1.2
const TURN_W_IN =  18.0
const TURN_W_OUT =  7.0
const TURN_VMAX_IN =  deg_to_rad(450.0)
const TURN_VMAX_OUT =  deg_to_rad(160.0)
const RELEASE_DELAY =  0.15
const LEAD_TIME =  0.12
const EYE_CLEAR =  0.16
const TURN_AHEAD_MAX =  deg_to_rad(60.0)
const SEARCH_STEPS =  5
const SCAN_STEP =  deg_to_rad(10.0)
const DIG_TOLERANCE =  0.005
const SIDE_KEEP =  deg_to_rad(3.0)
const PROP_MASS =  2.0
const SLACK_HOLD =  0.5
const MAX_SKIPS =  6

var pull =  0.0
var angle =  0.0
var pull_max =  PULL_MAX
var angle_max =  ANGLE_MAX
var aim_slide =  Vector3.ZERO
var ads_fits =  true
var since_contact =  INF

var _pull_v =  0.0
var _edge_dir =  -1
var _tolerating =  false
var _angle_v =  0.0
var _calm_t =  0.0
var _lead =  Vector3.ZERO
var _ahead =  Transform3D.IDENTITY
var _heading =  INF
var _yaw_rate =  0.0
var _muzzle =  Vector3.ZERO
var _bore =  Vector3.FORWARD
var _grip =  Vector3.ZERO
var _grip_bore =  Vector3.ZERO
var _pivot_back =  0.0
var _eye_relief =  0.0
var _side =  -1.0
var _q =  PhysicsShapeQueryParameters3D.new()
var _q_eye =  PhysicsShapeQueryParameters3D.new()
var _space: PhysicsDirectSpaceState3D
var _exclude: Array[RID] = []
var _hold =  Transform3D.IDENTITY
var _shift =  Vector3.ZERO


func _init(fire: Transform3D, grip: Vector3, pivot_back: float, eye_relief: float) -> void :
	_muzzle = fire.origin
	_bore = (fire.basis.orthonormalized() * Vector3.FORWARD).normalized()
	_grip = grip
	_grip_bore = _muzzle + _bore * (grip - _muzzle).dot(_bore)
	_pivot_back = pivot_back
	_eye_relief = eye_relief
	var s =  SphereShape3D.new()
	s.radius = RADIUS
	_q.shape = s
	_q.collision_mask = 1
	_q.margin = 0.004
	var e =  SphereShape3D.new()
	e.radius = EYE_CLEAR
	_q_eye.shape = e
	_q_eye.collision_mask = 1
	_q_eye.margin = 0.004


func reset() -> void :
	pull = 0.0
	angle = 0.0
	aim_slide = Vector3.ZERO
	_edge_dir = -1
	_tolerating = false
	_heading = INF
	_yaw_rate = 0.0
	_pull_v = 0.0
	_angle_v = 0.0
	_calm_t = 0.0
	ads_fits = true
	since_contact = INF


func recent() -> bool:
	return since_contact < SLACK_HOLD or absf(angle) > 0.01


func update(dt: float, space: PhysicsDirectSpaceState3D, exclude: Array[RID], hold: Transform3D, 
		w_fp: Transform3D, shift: Vector3, ads_fp: Transform3D, ads_k: float, wants_ads: bool, 
		view_pitch: float, velocity: Vector3) -> Transform3D:
	_space = space
	_exclude = exclude
	_hold = hold
	_shift = shift
	_lead = Vector3.ZERO
	var lead =  Vector3(velocity.x, 0.0, velocity.z) * LEAD_TIME
	if lead.length_squared() > 0.0001:
		_lead = lead * _sweep(_q_eye, hold.origin, hold.origin + lead)
	var heading =  atan2( - hold.basis.z.x, - hold.basis.z.z)
	if _heading != INF and dt > 0.0:
		_yaw_rate = lerpf(_yaw_rate, angle_difference(_heading, heading) / dt, 0.5)
	_heading = heading
	var ahead =  Basis(Vector3.UP, clampf(_yaw_rate * LEAD_TIME, - TURN_AHEAD_MAX, TURN_AHEAD_MAX))
	_ahead = Transform3D(ahead, hold.origin - ahead * hold.origin)
	var a =  smoothstep(0.0, 1.0, ads_k)
	var cap =  lerpf(_pull_cap(w_fp), _ads_cap(w_fp), a)
	var want_pull =  0.0
	var want_angle =  0.0
	var need =  _need(w_fp, 0.0, 0.0)
	aim_slide = Vector3.ZERO
	if need > 0.0:
		var edge =  _edge_slide(w_fp, EDGE_RANGE if _tolerating else EDGE_RANGE * EDGE_REARM, _edge_dir)
		_tolerating = edge[1] >= 0
		_edge_dir = edge[1]
		if _tolerating:
			aim_slide = edge[0]
		else:
			since_contact = 0.0
			if need <= cap:
				want_pull = need
			else:
				want_pull = cap
				if _need(w_fp, cap, 0.0) > 0.0:
					want_angle = _solve(w_fp, cap, view_pitch)
	else:
		_tolerating = false
		_edge_dir = -1
		since_contact += dt
	if wants_ads:
		_lead = Vector3.ZERO
		_ahead = Transform3D.IDENTITY
		var n =  _need(ads_fp, 0.0, 0.0)
		var edge_room =  EDGE_RANGE if ads_fits else EDGE_RANGE * EDGE_REARM
		ads_fits = n <= _ads_cap(ads_fp) - (0.0 if ads_fits else ADS_REARM) or (n > 0.0 and _edge_slide(ads_fp, edge_room, -1)[1] >= 0)
	else:
		ads_fits = true
	var turn_in =  absf(want_angle) > absf(angle) or signf(want_angle) * signf(angle) < 0.0
	var pull_in =  want_pull > pull
	if turn_in or pull_in:
		_calm_t = 0.0
	else:
		_calm_t += dt
		if _calm_t < RELEASE_DELAY:
			want_angle = angle
			want_pull = pull
	var p =  _follow(pull, _pull_v, want_pull, PULL_W_IN if pull_in else PULL_W_OUT, PULL_VMAX, dt)
	pull = maxf(0.0, p.x)
	_pull_v = p.y
	var a2 =  _follow(angle, _angle_v, want_angle, TURN_W_IN if turn_in else TURN_W_OUT, 
		TURN_VMAX_IN if turn_in else TURN_VMAX_OUT, dt)
	angle = clampf(a2.x, - angle_max, angle_max)
	_angle_v = a2.y
	if absf(angle) < 0.0001 and absf(_angle_v) < 0.001 and want_angle == 0.0:
		angle = 0.0
		_angle_v = 0.0
	if pull < 1e-05 and want_pull == 0.0:
		pull = 0.0
		_pull_v = 0.0
	return offset(w_fp, pull, angle)


func _follow(x: float, v: float, to: float, w: float, vmax: float, dt: float) -> Vector2:
	v = clampf(v + (w * w * (to - x) - 2.0 * w * v) * dt, - vmax, vmax)
	return Vector2(x + v * dt, v)


func offset(w_fp: Transform3D, p: float, turn: float, sl =  Vector3.ZERO) -> Transform3D:
	var b =  w_fp.basis.orthonormalized()
	var fwd =  (b * _bore).normalized()
	var t =  Transform3D(Basis.IDENTITY, sl - fwd * p)
	if turn == 0.0:
		return t
	var pivot =  w_fp * _grip_bore - fwd * p + sl
	if turn < 0.0:
		pivot -= fwd * _pivot_back
	var axis =  (b.x - fwd * fwd.dot(b.x)).normalized()
	var r =  Basis(axis, turn)
	return Transform3D(r, pivot - r * pivot) * t


func _pull_cap(w_fp: Transform3D) -> float:
	return clampf( - (w_fp * _grip).z - CLOSE_READY, minf(PULL_MIN, pull_max), pull_max)


func _ads_cap(w_fp: Transform3D) -> float:
	return minf(_pull_cap(w_fp), maxf(0.0, _eye_relief - ADS_EYE_MIN))


func fits(space: PhysicsDirectSpaceState3D, exclude: Array[RID], hold: Transform3D, ads_fp: Transform3D) -> bool:
	_space = space
	_exclude = exclude
	_hold = hold
	_shift = Vector3.ZERO
	_lead = Vector3.ZERO
	_ahead = Transform3D.IDENTITY
	var n =  _need(ads_fp, 0.0, 0.0)
	return n <= _ads_cap(ads_fp) or _edge_slide(ads_fp, EDGE_RANGE, -1)[1] >= 0


func _solve(w_fp: Transform3D, p: float, view_pitch: float) -> float:
	var first =  _side
	if absf(angle) < SIDE_KEEP:
		first = 1.0 if view_pitch > HIGH_PITCH else -1.0
	var base =  _need(w_fp, p, 0.0)
	for s: float in [first, - first]:
		var t =  _escape(w_fp, p, s, base)
		if t >= 0.0:
			_side = s
			return s * t
	_side = first
	return first * angle_max


func _escape(w_fp: Transform3D, p: float, s: float, base: float) -> float:
	var prev =  base
	var lo =  0.0
	var steps =  ceili(angle_max / SCAN_STEP)
	for i in range(1, steps + 1):
		var t =  minf(angle_max, i * SCAN_STEP)
		var n =  _need(w_fp, p, s * t)
		if n <= 0.0:
			var hi =  t
			for k in SEARCH_STEPS:
				var mid =  (lo + hi) * 0.5
				if _need(w_fp, p, s * mid) > 0.0:
					lo = mid
				else:
					hi = mid
			return hi
		if n > prev + DIG_TOLERANCE:
			return -1.0
		prev = n
		lo = t
	return -1.0


func _edge_slide(w_fp: Transform3D, room: float, prefer: int) -> Array:
	var b =  w_fp.basis.orthonormalized()
	var dirs: Array[Vector3] = [b.x.normalized(), - b.x.normalized(), b.y.normalized(), - b.y.normalized()]
	var order: Array[int] = [0, 1, 2, 3]
	if prefer >= 0:
		order.erase(prefer)
		order.push_front(prefer)
	var best =  Vector3.ZERO
	var best_i =  -1
	for i in order:
		var d =  dirs[i]
		if _need(w_fp, 0.0, 0.0, d * room) > 0.0:
			continue
		var lo =  0.0
		var hi =  room
		for k in SEARCH_STEPS:
			var mid =  (lo + hi) * 0.5
			if _need(w_fp, 0.0, 0.0, d * mid) > 0.0:
				lo = mid
			else:
				hi = mid
		if i == prefer:
			return [d * hi, i]
		if best_i < 0 or hi < best.length():
			best = d * hi
			best_i = i
	return [best, best_i]


func _need(w_fp: Transform3D, p: float, turn: float, sl =  Vector3.ZERO) -> float:
	var w =  Transform3D(Basis.IDENTITY, _lead) * _ahead * _hold * Transform3D(Basis.IDENTITY, _shift) * offset(w_fp, p, turn, sl) * w_fp
	var g =  w * _grip_bore
	var m =  w * _muzzle + (w.basis * _bore).normalized() * MARGIN
	if _sweep(_q, _hold.origin + _lead, g) < 1.0:
		return INF
	return g.distance_to(m) * (1.0 - _sweep(_q, g, m))


func _sweep(q: PhysicsShapeQueryParameters3D, from: Vector3, to: Vector3) -> float:
	var ex =  _exclude.duplicate()
	q.exclude = ex
	q.motion = to - from
	for i in MAX_SKIPS:
		q.transform = Transform3D(Basis.IDENTITY, from)
		var r =  _space.cast_motion(q)
		if r.size() < 2 or r[0] >= 1.0:
			return 1.0
		q.transform = Transform3D(Basis.IDENTITY, from + (to - from) * r[1])
		var info =  _space.get_rest_info(q)
		if info.is_empty() or blocks(instance_from_id(int(info.collider_id))):
			return r[0]
		ex.append(info.rid)
		q.exclude = ex
	return 1.0


static func blocks(obj: Object) -> bool:
	if obj == null or obj is DollPart or obj is CharacterBody3D:
		return false
	var rb =  obj as RigidBody3D
	return rb == null or rb.mass >= PROP_MASS
