class_name PlayerLean
extends RefCounted

const BEND =  deg_to_rad(34.0)
const HEAD_SHARE =  0.3
const REACH =  0.22
const COVER_RANGE =  1.0
const PEEK_MIN =  2.0
const PEEK_PAST =  1.0
const HEAD_RADIUS =  0.12
const STEPS =  [0.25, 0.4, 0.55, 0.7, 0.85, 1.0]
const SPRING_W =  12.0
const SPRING_VMAX =  5.0
const MAX_SKIPS =  4

var amount =  0.0

var _v =  0.0
var _side =  0.0
var _ray =  PhysicsRayQueryParameters3D.new()
var _q =  PhysicsShapeQueryParameters3D.new()
var _space: PhysicsDirectSpaceState3D
var _exclude: Array[RID] = []


func _init() -> void :
	var s =  SphereShape3D.new()
	s.radius = HEAD_RADIUS
	_q.shape = s
	_q.collision_mask = 1
	_q.margin = 0.004
	_ray.collision_mask = 1


func reset() -> void :
	amount = 0.0
	_v = 0.0
	_side = 0.0


func bend() -> float:
	return amount * BEND


func roll() -> float:
	return - amount * BEND * HEAD_SHARE


func update(dt: float, p: Player, eye: Vector3, yaw: float, pitch: float, want: bool) -> void :
	var target =  0.0
	if p.mod_lean_on and p.prone == Player.Prone.NONE and not p.is_down() and not p.swimming and p.seat == null:
		target = _forced(p, eye, yaw, p.mod_lean)
	elif want:
		target = _target(p, eye, yaw, pitch)
	if target != 0.0:
		_side = signf(target)
	var a =  SPRING_W * SPRING_W * (target - amount) - 2.0 * SPRING_W * _v
	_v = clampf(_v + a * dt, - SPRING_VMAX, SPRING_VMAX)
	amount = clampf(amount + _v * dt, -1.0, 1.0)
	if target == 0.0 and absf(amount) < 0.001 and absf(_v) < 0.01:
		amount = 0.0
		_v = 0.0
		_side = 0.0


func _forced(p: Player, eye: Vector3, yaw: float, k: float) -> float:
	if is_zero_approx(k):
		return 0.0
	_space = p.get_world_3d().direct_space_state
	_exclude = p.self_rids()
	var right =  Vector3(cos(yaw), 0.0, - sin(yaw))
	var s =  signf(k)
	var eye0 =  eye - right * amount * REACH
	return s * minf(absf(k), _sweep(eye0, eye0 + right * s * REACH))


func _target(p: Player, eye: Vector3, yaw: float, pitch: float) -> float:
	_space = p.get_world_3d().direct_space_state
	_exclude = p.self_rids()
	var w =  p.weapon as FPWeapon
	var right =  Vector3(cos(yaw), 0.0, - sin(yaw))
	var view =  - Basis.from_euler(Vector3(pitch, yaw, 0.0)).z
	var eye0 =  eye - right * amount * REACH
	var center =  _ray_dist(eye0, view, COVER_RANGE)
	if center >= COVER_RANGE and (w == null or w.ads_fits_at(eye0, pitch, yaw, 0.0)):
		return 0.0
	var reach =  maxf(PEEK_MIN, center + PEEK_PAST)
	var found =  {}
	for s: float in [1.0, -1.0]:
		var room =  _sweep(eye0, eye0 + right * s * REACH)
		for f: float in STEPS:
			if f > room:
				break
			var at =  eye0 + right * s * REACH * f
			if _ray_dist(at, view, reach) < reach:
				continue
			if w != null and not w.ads_fits_at(at, pitch, yaw, - s * f * BEND * HEAD_SHARE):
				continue
			found[s] = f
			break
	if found.is_empty():
		return 0.0
	if found.has(_side):
		return _side * float(found[_side])
	if found.size() == 2:
		return float(found[1.0]) if float(found[1.0]) <= float(found[-1.0]) else - float(found[-1.0])
	var only: float = found.keys()[0]
	return only * float(found[only])


func _ray_dist(from: Vector3, dir: Vector3, reach: float) -> float:
	var ex =  _exclude.duplicate()
	_ray.from = from
	_ray.to = from + dir * reach
	_ray.exclude = ex
	for i in MAX_SKIPS:
		var hit =  _space.intersect_ray(_ray)
		if hit.is_empty():
			return reach
		if WeaponObstruction.blocks(hit.collider):
			return from.distance_to(hit.position)
		ex.append(hit.rid)
		_ray.exclude = ex
	return reach


func _sweep(from: Vector3, to: Vector3) -> float:
	var ex =  _exclude.duplicate()
	_q.exclude = ex
	_q.motion = to - from
	for i in MAX_SKIPS:
		_q.transform = Transform3D(Basis.IDENTITY, from)
		var r =  _space.cast_motion(_q)
		if r.size() < 2 or r[0] >= 1.0:
			return 1.0
		_q.transform = Transform3D(Basis.IDENTITY, from + (to - from) * r[1])
		var info =  _space.get_rest_info(_q)
		if info.is_empty() or WeaponObstruction.blocks(instance_from_id(int(info.collider_id))):
			return r[0]
		ex.append(info.rid)
		_q.exclude = ex
	return 1.0
