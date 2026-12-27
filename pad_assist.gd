class_name PadAssist
extends RefCounted

const SCAN =  0.1
const RANGE =  70.0
const CONE =  0.14
const BODY =  0.34
const EDGE =  deg_to_rad(0.7)
const EDGE_MAX =  deg_to_rad(5.0)
const SLOW =  0.5
const FOLLOW =  0.42
const FOLLOW_MAX =  1.6

var target: Node3D

var _t =  0.0
var _last =  Vector2.ZERO
var _tracking =  false


func apply(p: Player, d: Vector2, dt: float) -> Vector2:
	if not GameSettings.pad_assist or not (p.weapon is FPWeapon) or not p.weapon.equipped or p.is_down() or p.seat != null:
		_drop()
		return d
	_t -= dt
	if _t <= 0.0:
		_t = SCAN
		var found =  _scan(p)
		if found != target:
			target = found
			_tracking = false
	if target == null or not is_instance_valid(target) or Bodies.dead(target):
		_drop()
		return d
	var cam =  p.view_camera()
	if cam == null:
		return d
	var from =  cam.global_position
	var to =  Bodies.chest(target) - from
	var dist =  maxf(to.length(), 0.5)
	var want =  Vector2(atan2( - to.x, - to.z), asin(clampf(to.y / dist, -1.0, 1.0)))
	var off =  Vector2(angle_difference(p.yaw, want.x) * cos(want.y), want.y - p.pitch)
	var reach =  minf(atan(BODY / dist) + EDGE, EDGE_MAX)
	var near =  off.length()
	if near > reach * 2.2:
		_tracking = false
		return d
	var k =  1.0 - smoothstep(reach * 0.9, reach * 2.2, near)
	var out =  d * (1.0 - SLOW * k)
	if _tracking and (Gamepad.move.length() > 0.15 or d != Vector2.ZERO):
		var lim =  FOLLOW_MAX * dt
		out.x -= clampf(angle_difference(_last.x, want.x), - lim, lim) * FOLLOW * k
		out.y -= clampf(want.y - _last.y, - lim, lim) * FOLLOW * k
	_last = want
	_tracking = true
	return out


func _drop() -> void :
	target = null
	_tracking = false


func _scan(p: Player) -> Node3D:
	var cam =  p.view_camera()
	if cam == null:
		return null
	var from =  cam.global_position
	var fwd =  - cam.global_basis.z
	var best: Node3D = null
	var best_a =  CONE
	for n in _bodies(p):
		if n == p or Bodies.dead(n) or Bodies.surrendered(n):
			continue
		var to =  Bodies.chest(n) - from
		var dist =  to.length()
		if dist < 1.0 or dist > RANGE:
			continue
		var a =  fwd.angle_to(to) - atan(BODY / dist)
		if a < best_a and _sees(p, n, from, from + to):
			best_a = a
			best = n
	return best


func _bodies(p: Player) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for r in DollLod.ragdolls:
		if not is_instance_valid(r) or not r.is_inside_tree():
			continue
		var n =  r.get_parent() as Node3D
		if n == null or n == p or not (n is Player or n is TrainingDummy) or NpcSquads.allied(p, n):
			continue
		out.append(n)
	return out


func _sees(p: Player, n: Node3D, from: Vector3, to: Vector3) -> bool:
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	var skip =  p.self_rids().duplicate()
	skip.append_array(Bodies.sight_skip(n))
	q.exclude = skip
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
