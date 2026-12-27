class_name DollEdgeGrab
extends RefCounted

const SIDES =  ["L", "R"]
const PROBE_EVERY =  4
const DIRS =  12
const RADII =  [0.2, 0.4, 0.6, 0.8]
const PROBE_UP =  0.9
const PROBE_DOWN =  0.9
const TOP_Y =  0.7
const DROP =  0.35
const SAME_TOP =  0.1
const BISECT =  3
const ABOVE_CHEST =  0.9
const OUTSIDE =  -0.15
const PALM_UP =  0.04
const PALM_IN =  0.05
const SPREAD =  0.15
const MIN_PROP_KG =  15.0
const RISING =  1.0
const WEAK =  0.25
const ARM_STRENGTH =  1.0
const FOLLOW_TAU =  0.05
const STICK_FAR =  0.35
const STICK_FULL =  0.1
const STICK_FORCE =  150.0
const REACH_GIVE_UP =  1.2
const STRETCH =  0.95
const OVER_REACH =  1.3
const CATCH =  0.1
const GRIP_MVC =  450.0
const GRIP_PEAK =  3.6
const HOLD_TAU =  0.05
const HOLD_SPEED =  3.0
const SLIP =  0.15
const SLIP_T =  0.1
const COOL_REACH =  0.6
const COOL_SLIP =  0.5
const COOL_TIRED =  3.0
const LAND_T =  0.25
const GRAVITY =  9.81

const EVENTS_MAX =  64

var ctrl: RagdollController
var rd: Ragdoll
var hands: Dictionary = {}
var events: Array = []
var _frame =  0
var _cool =  {"L": 0.0, "R": 0.0}
var _ground_t =  0.0


func _init(controller: RagdollController) -> void :
	ctrl = controller
	rd = controller.ragdoll


func holding() -> int:
	var n =  0
	for side in hands:
		if (hands[side] as Dictionary).phase == "hold":
			n += 1
	return n


func busy() -> bool:
	return not hands.is_empty()


func tick(dt: float) -> void :
	_frame += 1
	for side in _cool:
		_cool[side] = maxf(0.0, float(_cool[side]) - dt)
	if not _able():
		release_all("")
		_ground_t = 0.0
		return
	var air =  ctrl._lowest_part_y() - ctrl._ground_y() > RagdollController.AIR_CLEARANCE
	if air:
		_ground_t = 0.0
	else:
		_ground_t += dt
		if _ground_t >= LAND_T:
			release_all("landed")
			return
	for side in hands.keys():
		if not _arm_ok(side) or not _edge_valid(hands[side]):
			_release(side, "lost", COOL_SLIP)
	var rising =  rd.body("pelvis").linear_velocity.y > RISING
	if air and not rising and _frame % PROBE_EVERY == 0 and (_free_side() or _reaching()):
		_choose(_probe())
	for side in hands.keys():
		_drive(side, dt)


func release_all(why: String) -> void :
	for side in hands.keys():
		_release(side, why, 0.0)


func _able() -> bool:
	if rd.replica or ctrl.dead or ctrl.state != RagdollController.State.DYNAMIC or ctrl._takeoff != null:
		return false
	return ctrl.vigor >= WEAK and not rd.held()


func _arm_ok(side: String) -> bool:
	if rd.limbs != null and not rd.limbs.arm_ok(side):
		return false
	var b =  rd.bleeding
	return b == null or not (b.bone_broken.has("uarm" + side) or b.bone_broken.has("farm" + side))


func _reaching() -> bool:
	for side in hands:
		if (hands[side] as Dictionary).phase == "reach":
			return true
	return false


func _free_side() -> bool:
	for side in SIDES:
		if not hands.has(side) and float(_cool[side]) <= 0.0 and _arm_ok(side):
			return true
	return false


func _probe() -> Array:
	var chest =  rd.body("chestU").global_position
	var space =  rd.get_world_3d().direct_space_state
	var skip =  rd.rids()
	var centre =  _down(space, skip, chest)
	var found =  []
	for k in DIRS:
		var ang =  TAU * float(k) / float(DIRS)
		var dir =  Vector3(sin(ang), 0.0, cos(ang))
		var prev: Dictionary = centre
		var prev_at =  chest
		for r in RADII:
			var at: Vector3 = chest + dir * float(r)
			var hit =  _down(space, skip, at)
			var e =  _edge_between(space, skip, prev, prev_at, hit, at)
			if not e.is_empty():
				found.append(e)
			prev = hit
			prev_at = at
	var out =  []
	for e in found:
		var lip: Vector3 = e.at
		var o: Vector3 = e.out
		if chest.y < lip.y + ABOVE_CHEST and (chest - lip).dot(o) > OUTSIDE:
			out.append(e)
	return out


func _down(space: PhysicsDirectSpaceState3D, skip: Array[RID], at: Vector3) -> Dictionary:
	var q =  PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + PROBE_UP, at.z), Vector3(at.x, at.y - PROBE_DOWN, at.z))
	q.collision_mask = 1
	var ex =  skip.duplicate()
	for i in 4:
		q.exclude = ex
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return {}
		if _solid(hit.collider):
			hit["top"] = (hit.normal as Vector3).y >= TOP_Y
			return hit
		ex.append(hit.rid)
	return {}


static func _solid(c: Object) -> bool:
	if c is DollPart or c is CharacterBody3D:
		return false
	if c is StaticBody3D:
		return true
	var rb =  c as RigidBody3D
	return rb != null and rb.mass >= MIN_PROP_KG


func _edge_between(space: PhysicsDirectSpaceState3D, skip: Array[RID], a: Dictionary, a_at: Vector3, 
		b: Dictionary, b_at: Vector3) -> Dictionary:
	var top_a =  not a.is_empty() and bool(a.top)
	var top_b =  not b.is_empty() and bool(b.top)
	var on: Dictionary
	var on_at: Vector3
	var off_at: Vector3
	if top_a and _drops(a, b):
		on = a
		on_at = a_at
		off_at = b_at
	elif top_b and _drops(b, a):
		on = b
		on_at = b_at
		off_at = a_at
	else:
		return {}
	var y: float = (on.position as Vector3).y
	for i in BISECT:
		var mid =  (on_at + off_at) * 0.5
		var hit =  _down(space, skip, mid)
		if not hit.is_empty() and bool(hit.top) and absf((hit.position as Vector3).y - y) < SAME_TOP:
			on_at = mid
			on = hit
		else:
			off_at = mid
	var o =  off_at - on_at
	o.y = 0.0
	if o.length_squared() < 1e-06:
		return {}
	o = o.normalized()
	var lip =  Vector3(on_at.x, (on.position as Vector3).y, on_at.z) + o * on_at.distance_to(off_at) * 0.5
	return {"at": lip, "out": o, "n": (on.normal as Vector3).normalized(), "body": on.collider}


static func _drops(top: Dictionary, other: Dictionary) -> bool:
	if other.is_empty():
		return true
	return (other.position as Vector3).y < (top.position as Vector3).y - DROP


func _choose(edges: Array) -> void :
	if edges.is_empty():
		return
	for side in SIDES:
		var was: Dictionary = hands.get(side, {})
		if ( not was.is_empty() and was.phase != "reach") or float(_cool[side]) > 0.0 or not _arm_ok(side):
			continue
		var s =  rd.joint_position("uarm" + side)
		var reach =  ctrl.injury.reach._arm_len(side)
		var best =  {}
		var best_d =  INF
		for e in edges:
			var c =  _palm(e, s)
			var d =  s.distance_to(c)
			if d <= reach * OVER_REACH and d < best_d:
				best_d = d
				best = e
		if best.is_empty():
			continue
		var c =  _palm(best, s)
		var body: Node3D = best.body
		var inv =  body.global_transform.affine_inverse()
		if not was.is_empty():
			was.body = body
			was.local = inv * c
			was.n_local = (inv.basis * (best.n as Vector3)).normalized()
			continue
		hands[side] = {"phase": "reach", "t": 0.0, "body": body, "local": inv * c, 
			"n_local": (inv.basis * (best.n as Vector3)).normalized(), "rel": {}, "slip_t": 0.0, "effort": 0.0}
		_note(["reach", side])


func _palm(e: Dictionary, shoulder: Vector3) -> Vector3:
	var lip: Vector3 = e.at
	var o: Vector3 = e.out
	var n: Vector3 = e.n
	var along =  n.cross(o).normalized()
	var slide =  clampf((shoulder - lip).dot(along), - SPREAD, SPREAD)
	return lip + along * slide + n * PALM_UP - o * PALM_IN


func _edge_valid(h: Dictionary) -> bool:
	var body: Object = h.body
	if not is_instance_valid(body) or not (body as Node).is_inside_tree():
		return false
	return not (body is RigidBody3D and (body as Node).is_queued_for_deletion())


func _target(h: Dictionary) -> Vector3:
	return (h.body as Node3D).global_transform * (h.local as Vector3)


func _normal(h: Dictionary) -> Vector3:
	return ((h.body as Node3D).global_basis * (h.n_local as Vector3)).normalized()


func _drive(side: String, dt: float) -> void :
	var h: Dictionary = hands[side]
	h.t = float(h.t) + dt
	var hand =  rd.body("hand" + side)
	var c =  _target(h)
	_aim_arm(side, h, c, dt)
	if h.phase == "reach":
		var dist =  hand.global_position.distance_to(c)
		if dist <= CATCH:
			_catch(side, h)
			return
		if float(h.t) >= REACH_GIVE_UP:
			_release(side, "missed", COOL_REACH)
			return
		if dist < STICK_FAR:
			var k =  clampf((STICK_FAR - dist) / (STICK_FAR - STICK_FULL), 0.0, 1.0)
			hand.apply_central_impulse((c - hand.global_position) / dist * STICK_FORCE * k * dt)
		return
	_hold(side, h, hand, c, dt)


func _aim_arm(side: String, h: Dictionary, c: Vector3, dt: float) -> void :
	var reach =  ctrl.injury.reach
	var sol: Dictionary = reach._solve(side, c, _normal(h), "")
	if sol.is_empty():
		var s0 =  rd.joint_position("uarm" + side)
		sol = reach._solve(side, s0 + (c - s0).limit_length(reach._arm_len(side) * STRETCH), _normal(h), "")
	var rel: Dictionary = h.rel
	var follow =  1.0 - exp( - dt / FOLLOW_TAU)
	var s =  ARM_STRENGTH * ctrl.vigor
	for part in DollReach.arm(side):
		if sol.has(part):
			var want: Quaternion = sol[part]
			rel[part] = (rel[part] as Quaternion).slerp(want, follow) if rel.has(part) else\
			(rd.pose_override[part] as Quaternion if rd.pose_override.has(part) else ctrl._rel(part)).slerp(want, follow)
		if rel.has(part):
			rd.pose_override[part] = rel[part]
		rd.strength[part] = s
		rd.response[part] = Ragdoll.MUSCLE_RESPONSE


func _catch(side: String, h: Dictionary) -> void :
	var hand =  rd.body("hand" + side)
	var j =  Generic6DOFJoint3D.new()
	j.name = "EdgeGrip" + side
	for axis in 3:
		var flag =  [j.set_flag_x, j.set_flag_y, j.set_flag_z][axis] as Callable
		var param =  [j.set_param_x, j.set_param_y, j.set_param_z][axis] as Callable
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_MOTOR, true)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, _grip_limit())
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, 0.0)
	j.top_level = true
	rd.add_child(j)
	j.global_transform = Transform3D(Basis.IDENTITY, hand.global_position)
	var body: Node3D = h.body
	var moving =  body is RigidBody3D and not (body as RigidBody3D).freeze
	if moving:
		j.node_a = j.get_path_to(body)
		h.frame = body.global_basis.orthonormalized().inverse()
	j.node_b = j.get_path_to(hand)
	h.joint = j
	h.moving = moving
	h.phase = "hold"
	h.t = 0.0
	_note(["catch", side])


func _grip_limit() -> float:
	return GRIP_PEAK * GRIP_MVC * ctrl.vigor


func _hold(side: String, h: Dictionary, hand: DollPart, c: Vector3, dt: float) -> void :
	var j: Generic6DOFJoint3D = h.joint
	var gap =  c - hand.global_position
	var v =  (gap / HOLD_TAU).limit_length(HOLD_SPEED)
	if bool(h.moving):
		var frame: Basis = (h.body as Node3D).global_basis.orthonormalized() * (h.frame as Basis)
		v = frame.inverse() * v
	var limit =  _grip_limit()
	for axis in 3:
		var param =  [j.set_param_x, j.set_param_y, j.set_param_z][axis] as Callable
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, limit)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v[axis])
	h.slip_t = float(h.slip_t) + dt if gap.length() > SLIP else 0.0
	if float(h.slip_t) >= SLIP_T:
		_release(side, "slipped", COOL_SLIP)
		return
	var load =  rd.mass_total * GRAVITY / float(maxi(holding(), 1))
	h.effort = float(h.effort) + dt / endurance(load / maxf(GRIP_MVC * ctrl.vigor, 1.0))
	if float(h.effort) >= 1.0:
		_release(side, "tired", COOL_TIRED)


static func endurance(f: float) -> float:
	if f <= 0.0:
		return INF
	if f < 0.4:
		return 20.5 * exp(-6.8 * f) * 60.0
	if f <= 1.0:
		return 0.9 * (-1.5 + 2.1 / f - 0.6 / (f * f) + 0.1 / (f * f * f)) * 60.0
	return endurance(1.0) / f


func _release(side: String, why: String, cool: float) -> void :
	if not hands.has(side):
		return
	var h: Dictionary = hands[side]
	hands.erase(side)
	var j: Generic6DOFJoint3D = h.get("joint")
	if j != null and is_instance_valid(j):
		j.node_a = NodePath()
		j.node_b = NodePath()
		j.queue_free()
	for part in DollReach.arm(side):
		rd.pose_override.erase(part)
	_cool[side] = maxf(float(_cool[side]), cool)
	if why != "":
		_note([why, side])


func _note(e: Array) -> void :
	events.append(e)
	if events.size() > EVENTS_MAX:
		events.pop_front()
