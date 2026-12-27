class_name ClimbRun
extends RefCounted

enum End{RUNNING, DONE, ABORT}

const MOVE_ABORT =  0.25
const TILT_ABORT =  0.82
const SPEED_ABORT =  1.5
const SPIN_ABORT =  2.0
const RECHECK =  0.85

var motion =  ClimbMotion.new()
var body: Node3D
var frame =  Transform3D.IDENTITY
var t =  0.0
var t_prev =  0.0
var why =  ""
var _local =  Transform3D.IDENTITY
var _origin0 =  Vector3.ZERO
var _rechecked =  false


static func frame_of(lip: Vector3, dir: Vector3) -> Transform3D:
	var z =  Vector3(dir.x, 0.0, dir.z)
	z = z.normalized() if z.length_squared() > 1e-06 else Vector3.BACK
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), lip)


static func yaw_of(dir: Vector3) -> float:
	return atan2( - dir.x, - dir.z)


func start(plan: Dictionary, center: Vector3, vel: Vector3, from: int, free_hands: bool) -> void :
	frame = frame_of(plan.lip, plan.dir)
	body = plan.body as Node3D
	_local = body.global_transform.affine_inverse() * frame if body != null and body.is_inside_tree() else frame
	_origin0 = frame.origin
	var m =  motion
	m.tier = int(plan.tier)
	m.from = from
	m.rise = float(plan.rise)
	m.back = float(plan.back)
	m.stand_z = float(plan.stand_z)
	m.stand_y = float(plan.stand_y)
	m.wall = bool(plan.wall) and from != ClimbMotion.From.WATER
	m.crouch = bool(plan.crouch)
	m.hand_x = plan.hands
	m.free_hands = free_hands
	m.over = bool(plan.get("over", false))
	m.wall_t = float(plan.get("wall_t", 0.0))
	m.drop = float(plan.get("drop", 0.0))
	m.lean = float(plan.get("lean", 0.0))
	m.hand_y = plan.get("hand_y", Vector2.ZERO)
	var inv =  frame.affine_inverse()
	m.start_hips = inv * (center + Vector3.UP * (ClimbMotion.HIPS - ClimbMotion.CAP))
	m.start_x = 0.0
	if plan.get("side", false):
		m.start_x = clampf(m.start_hips.x, -0.6, 0.6)
		m.back = maxf( - m.start_hips.z, 0.05)
	m.start_hips.x = m.start_x
	m.start_vel = frame.basis.inverse() * vel
	m.build()
	t = m.t0
	t_prev = t
	_rechecked = false
	why = ""


func step(dt: float, space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> int:
	t_prev = t
	if not track():
		return End.ABORT
	t = minf(1.0, t + dt / motion.dur)
	if not _rechecked and t >= RECHECK:
		_rechecked = true
		if not _stand_ok(space, exclude):
			return End.ABORT
	return End.DONE if t >= 1.0 else End.RUNNING


func track() -> bool:
	if body == null:
		return true
	if not is_instance_valid(body) or not body.is_inside_tree() or body.is_queued_for_deletion():
		why = "gone"
		return false
	var rb =  body as RigidBody3D
	if rb != null:
		if PropGrip.held(rb):
			why = "held"
			return false
		if rb.linear_velocity.length() > SPEED_ABORT:
			why = "moving"
			return false
		if rb.angular_velocity.length() > SPIN_ABORT:
			why = "spinning"
			return false
	var f =  body.global_transform * _local
	if f.origin.distance_to(_origin0) > MOVE_ABORT:
		why = "moved"
		return false
	if f.basis.y.normalized().y < TILT_ABORT:
		why = "tilted"
		return false
	frame = frame_of(f.origin, f.basis.z)
	return true


func _stand_ok(space: PhysicsDirectSpaceState3D, exclude: Array[RID]) -> bool:
	var at =  stand_feet()
	if not motion.crouch and ClimbProbe.fits(space, at, false, exclude):
		return true
	if ClimbProbe.fits(space, at, true, exclude):
		motion.crouch = true
		return true
	why = "occupied"
	return false


func capsule() -> Vector3:
	return frame * motion.capsule(t)


func stand_feet() -> Vector3:
	return frame * Vector3(0.0, motion.stand_y, motion.stand_z)


func body_velocity() -> Vector3:
	var rb =  body as RigidBody3D
	return rb.linear_velocity if rb != null and is_instance_valid(rb) else Vector3.ZERO


func yaw() -> float:
	return yaw_of(frame.basis.z)
