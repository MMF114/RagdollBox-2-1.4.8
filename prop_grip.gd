class_name PropGrip
extends Node

const FORCE =  3000.0
const TAU =  0.06
const TAU_MAX =  0.26
const MAX_SPEED =  7.0
const MIN_SPEED =  0.7
const LIGHT =  6.0
const SPIN_PER_KG =  3.0
const SPIN_MIN =  0.4
const SPIN_MAX =  80.0
const STRAIN_START =  0.08
const STRAIN_FULL =  0.45
const SLIP_DISTANCE =  1.1
const SLIP_TIME =  0.35
const CARRY_FREE =  12.0
const CARRY_SPAN =  110.0
const CARRY_MIN =  0.4
const CRUSH_CONTACTS =  8

var body: RigidBody3D
var holder: Player
var force =  FORCE
var slips =  true
var arrive =  INF
var strain =  0.0
var separation =  0.0
var mass =  1.0
var crush =  false
var steady =  false
var accel =  INF
var lead =  INF
var aimed =  false

var _local: Vector3
var _joint: Generic6DOFJoint3D
var _slip_t =  0.0
var _tau =  TAU
var _top =  MAX_SPEED
var _could_sleep =  true
var _spin =  0.0
var _turn_max =  0.0
var _skipped: Array[PhysicsBody3D] = []
var _aim =  Vector3.ZERO
var _monitor =  [false, 0]
var _com_rel =  Vector3.ZERO
var _held_id =  0

static var _held =  {}


static func grabbable(n: Object) -> bool:
	var rb =  n as RigidBody3D
	return rb != null and not (rb is DollPart) and not rb.freeze and not rb.has_meta("no_grab")\
	and rb.is_inside_tree() and not rb.is_queued_for_deletion()


static func held(b: Object) -> bool:
	return b != null and _held.has(b.get_instance_id())


static func carry_k(m: float) -> float:
	return clampf(1.0 - maxf(m - CARRY_FREE, 0.0) / CARRY_SPAN, CARRY_MIN, 1.0)


func _init(target: RigidBody3D, point: Vector3, who: Player) -> void :
	body = target
	holder = who
	_local = target.global_transform.affine_inverse() * point
	mass = maxf(target.mass, 0.05)
	var k =  sqrt(maxf(mass / LIGHT, 1.0))
	_tau = minf(TAU * k, TAU_MAX)
	_top = maxf(MAX_SPEED / k, MIN_SPEED)
	_spin = 0.0 if target.has_meta("hinged") else clampf(mass * SPIN_PER_KG, SPIN_MIN, SPIN_MAX)
	name = "PropGrip"


func set_top(v: float) -> void :
	_top = v


func make_strong(force_n: float, top: float, tau: float, spin: float, turn_max: float) -> void :
	force = force_n
	_top = top
	_tau = tau
	_spin = 0.0 if body.has_meta("hinged") else spin
	_turn_max = 0.0 if body.has_meta("hinged") else turn_max
	slips = false


func _ready() -> void :
	if is_instance_valid(body):
		_held_id = body.get_instance_id()
		_held[_held_id] = int(_held.get(_held_id, 0)) + 1
	_joint = Generic6DOFJoint3D.new()
	_joint.name = "Joint"
	for axis in 3:
		var flag =  [_joint.set_flag_x, _joint.set_flag_y, _joint.set_flag_z][axis] as Callable
		var param =  [_joint.set_param_x, _joint.set_param_y, _joint.set_param_z][axis] as Callable
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_MOTOR, true)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_MOTOR, true)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, force)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, 0.0)
		param.call(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_FORCE_LIMIT, _spin)
		param.call(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, 0.0)
	_joint.top_level = true
	add_child(_joint)
	var anchor =  grip_point()
	if steady:
		var com =  _com()
		_com_rel = body.global_basis.orthonormalized().inverse() * (anchor - com)
		anchor = com
	_joint.global_transform = Transform3D(Basis.IDENTITY, anchor)
	_joint.node_b = _joint.get_path_to(body)
	_could_sleep = body.can_sleep
	body.can_sleep = false
	if crush:
		_monitor = [body.contact_monitor, body.max_contacts_reported]
		body.contact_monitor = true
		body.max_contacts_reported = maxi(body.max_contacts_reported, CRUSH_CONTACTS)
	body.sleeping = false
	if is_instance_valid(holder) and not body.has_meta("hinged"):
		_skipped.append(holder)
		for part in holder.ragdoll.bodies.values():
			_skipped.append(part as PhysicsBody3D)
		for b in _skipped:
			body.add_collision_exception_with(b)


func set_force(f: float) -> void :
	force = f
	if _joint == null:
		return
	_joint.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, f)
	_joint.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, f)
	_joint.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, f)

func _exit_tree() -> void :
	let_go()


func let_go() -> void :
	if _held_id != 0:
		var n =  int(_held.get(_held_id, 0)) - 1
		if n <= 0:
			_held.erase(_held_id)
		else:
			_held[_held_id] = n
		_held_id = 0
	if _joint != null:
		_joint.node_b = NodePath()
	if is_instance_valid(body):
		body.can_sleep = _could_sleep
		if crush:
			body.contact_monitor = bool(_monitor[0])
			body.max_contacts_reported = int(_monitor[1])
		for b in _skipped:
			if is_instance_valid(b):
				body.remove_collision_exception_with(b)
	_skipped.clear()


func is_held() -> bool:
	return is_instance_valid(body) and body.is_inside_tree() and not body.freeze\
	and not body.is_queued_for_deletion()


func aim() -> Vector3:
	return _aim


func grip_point() -> Vector3:
	return body.global_transform * _local


func grip_velocity() -> Vector3:
	return body.linear_velocity + body.angular_velocity.cross(grip_point() - body.global_position)


func _com() -> Vector3:
	var st =  PhysicsServer3D.body_get_direct_state(body.get_rid())
	return body.global_position + (st.center_of_mass if st != null else Vector3.ZERO)


func carry_mul() -> float:
	return 1.0 if body.has_meta("hinged") else carry_k(mass)


func drive(hand: Vector3, hand_velocity: Vector3, turn: float, dt: float) -> bool:
	var point =  grip_point()
	var from =  point
	var want =  hand
	if steady:
		from = _com()
		want = hand - body.global_basis.orthonormalized() * _com_rel
	if crush:
		DollCrush.push(body, DollCrush.force(body, from, _aim, force) * DollCrush.boost(from.distance_to(hand)))
	if lead < INF:
		want = from + (want - from).limit_length(lead)
	var pull =  (want - from) / _tau
	if arrive < INF:
		pull = pull.limit_length(sqrt(2.0 * arrive * from.distance_to(want)))
	var v =  (hand_velocity + pull).limit_length(_top)
	if accel < INF:
		var now =  body.linear_velocity if steady else grip_velocity()
		v = (now + (v - now).limit_length(accel * dt)).limit_length(_top)
	_joint.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v.x)
	_joint.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v.y)
	_joint.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v.z)
	_joint.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, turn)
	_aim = v
	aimed = true
	separation = point.distance_to(hand)
	strain = clampf((separation - STRAIN_START) / (STRAIN_FULL - STRAIN_START), 0.0, 1.0)
	_slip_t = _slip_t + dt if separation > SLIP_DISTANCE and slips else 0.0
	return _slip_t < SLIP_TIME


func drive_facing(hand: Vector3, hand_velocity: Vector3, facing: Basis, dt: float) -> bool:
	var q =  (facing.orthonormalized() * body.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	if q.w < 0.0:
		q = - q
	var w =  - (q.get_axis() * q.get_angle() / _tau if q.get_angle() > 0.0001 else Vector3.ZERO).limit_length(_turn_max)
	_joint.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, w.x)
	_joint.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, w.z)
	return drive(hand, hand_velocity, w.y, dt)
