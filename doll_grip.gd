













class_name DollGrip
extends Node




const FORCE =  3000.0

const TAU =  0.06

const MAX_SPEED =  7.0

const STRAIN_START =  0.08
const STRAIN_FULL =  0.45

const SLIP_DISTANCE =  1.1
const SLIP_TIME =  0.25
const BRACE_SEP =  0.1
const BRACE_AXES =  1.7

var part: DollPart
var force =  FORCE
var max_speed =  MAX_SPEED
var slips =  true
var arrive =  INF
var assist =  0.0
var chain_mass =  Ragdoll.GRIP_MIN_MASS
var crush =  false

var strain =  0.0

var separation =  0.0

var _local: Vector3
var _joint: Generic6DOFJoint3D
var _slip_t =  0.0
var _helpers: Array[Generic6DOFJoint3D] = []
var _helper_bodies: Array[DollPart] = []
var _aim =  Vector3.ZERO
var _helper_limit =  0.0



func _init(grip_part: DollPart, point: Vector3) -> void :
	part = grip_part
	_local = grip_part.global_transform.affine_inverse() * point
	name = "DollGrip"


func _ready() -> void :
	_joint = _motor(part, grip_point(), force)
	if assist > 0.0 and not part.ragdoll.free_parts.has(part.part_name):
		var r =  part.ragdoll
		var child =  part.part_name
		var link: String = DollRig.PARENT.get(child, "")
		while r.bodies.has(link) and not r.cut_at.has(child):
			var b: DollPart = r.bodies[link]
			_helpers.append(_motor(b, b.global_position, 0.0))
			_helper_bodies.append(b)
			if DollRig.TRUNK.has(link):
				break
			child = link
			link = DollRig.PARENT.get(link, "")
	part.ragdoll.set_grip(part.part_name, chain_mass)


func _motor(body: DollPart, at: Vector3, limit: float) -> Generic6DOFJoint3D:
	var j =  Generic6DOFJoint3D.new()
	j.name = "Joint"
	for axis in 3:
		var flag =  [j.set_flag_x, j.set_flag_y, j.set_flag_z][axis] as Callable
		var param =  [j.set_param_x, j.set_param_y, j.set_param_z][axis] as Callable
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_MOTOR, true)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, limit)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, 0.0)


	j.top_level = true
	add_child(j)
	j.global_transform = Transform3D(Basis.IDENTITY, at)
	j.node_b = j.get_path_to(body)
	return j


func set_force(f: float) -> void :
	force = f
	if _joint == null:
		return
	_joint.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, f)
	_joint.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, f)
	_joint.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, f)

func _keep_helpers() -> void :
	var r =  part.ragdoll
	var root =  r.piece_root(part.part_name)
	for i in range(_helpers.size() - 1, -1, -1):
		var b =  _helper_bodies[i]
		if r.gone_parts.has(b.part_name) or r.piece_root(b.part_name) != root:
			_helpers[i].node_b = NodePath()
			_helpers[i].queue_free()
			_helpers.remove_at(i)
			_helper_bodies.remove_at(i)


func _exit_tree() -> void :
	let_go()


func let_go() -> void :
	if _joint != null:
		_joint.node_b = NodePath()
	for j in _helpers:
		j.node_b = NodePath()
	if is_instance_valid(part) and part.ragdoll.gib_grip == part.part_name:
		part.ragdoll.gib_grip = ""
	elif is_instance_valid(part) and part.ragdoll.grip_part == part.part_name:
		part.ragdoll.set_grip("")



func is_held() -> bool:
	return is_instance_valid(part) and (part.ragdoll.grip_part == part.part_name
		or part.ragdoll.gib_grip == part.part_name) and part.ragdoll.is_dynamic(part.part_name)


func grip_point() -> Vector3:
	return part.global_transform * _local


func grip_velocity() -> Vector3:
	return part.linear_velocity + part.angular_velocity.cross(grip_point() - part.global_position)




func drive(hand: Vector3, hand_velocity: Vector3, dt: float) -> bool:
	_keep_helpers()
	var point =  grip_point()
	if crush:
		var k =  DollCrush.boost(separation)
		var f =  DollCrush.force(part, point, _aim, force) * k
		for b in _helper_bodies:
			f += DollCrush.force(b, b.global_position, _aim, _helper_limit) * k
		DollCrush.push(part, f)
	var pull =  (hand - point) / TAU
	if arrive < INF:
		pull = pull.limit_length(sqrt(2.0 * arrive * point.distance_to(hand)))
	var v =  (hand_velocity + pull).limit_length(max_speed)
	_joint.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v.x)
	_joint.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v.y)
	_joint.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v.z)
	separation = point.distance_to(hand)
	strain = clampf((separation - STRAIN_START) / (STRAIN_FULL - STRAIN_START), 0.0, 1.0)
	_aim = v
	_helper_limit = assist * strain
	for j in _helpers:
		for axis in 3:
			var param =  [j.set_param_x, j.set_param_y, j.set_param_z][axis] as Callable
			param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, assist * strain)
			param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v[axis])
	part.ragdoll.brace(part.part_name, (force * clampf(separation / BRACE_SEP, 0.0, 1.0) + _helper_limit * _helpers.size()) * BRACE_AXES)
	if part.ragdoll.grip_part == part.part_name:
		part.ragdoll.grip_strain = strain
	_slip_t = _slip_t + dt if separation > SLIP_DISTANCE and slips else 0.0
	return _slip_t < SLIP_TIME
