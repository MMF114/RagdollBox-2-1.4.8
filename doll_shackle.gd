class_name DollShackle
extends Node

const TAU_HOLD =  0.08
const BRACE_AXES =  1.2
const REBUILD =  0.05
const TURN_TOP =  3.0

var part: DollPart
var pull =  0.0
var grip =  Vector3.ZERO

var _joint: Generic6DOFJoint3D
var _basis =  Basis.IDENTITY


func _init(target: DollPart, basis: Basis, at =  Vector3.ZERO) -> void :
	part = target
	grip = at
	_basis = basis.orthonormalized()
	name = "Shackle"


func _ready() -> void :
	_build()
	part.ragdoll.nail(part.part_name, true)


func _build() -> void :
	if _joint != null:
		_joint.node_b = NodePath()
		_joint.queue_free()
	_joint = Generic6DOFJoint3D.new()
	_joint.name = "Joint"
	for axis in 3:
		var flag =  [_joint.set_flag_x, _joint.set_flag_y, _joint.set_flag_z][axis] as Callable
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_MOTOR, true)
	_joint.top_level = true
	add_child(_joint)
	_joint.global_transform = Transform3D(_basis, point())
	_joint.node_b = _joint.get_path_to(part)


func _exit_tree() -> void :
	if _joint != null:
		_joint.node_b = NodePath()
	if is_instance_valid(part) and part.ragdoll != null:
		part.ragdoll.nail(part.part_name, false)


func alive() -> bool:
	return is_instance_valid(part) and part.is_inside_tree() and part.ragdoll != null\
	and not part.ragdoll.gone_parts.has(part.part_name) and part.ragdoll.is_dynamic(part.part_name)


func point() -> Vector3:
	return part.global_transform * grip


func on_trunk() -> bool:
	return part.ragdoll.is_attached(part.part_name)


func drive(basis: Basis, v: Vector3, limit: Vector3) -> void :
	var b =  basis.orthonormalized()
	if _basis.get_rotation_quaternion().angle_to(b.get_rotation_quaternion()) > REBUILD:
		_basis = b
		_build()
	part.sleeping = false
	for axis in 3:
		var param =  [_joint.set_param_x, _joint.set_param_y, _joint.set_param_z][axis] as Callable
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT, limit[axis])
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY, v[axis])
	pull = limit.x
	part.ragdoll.stir()
	part.ragdoll.brace(part.part_name, limit.x * BRACE_AXES)


static func turn(part: DollPart, basis: Basis, accel: float, dt: float) -> void :
	var q =  (basis.orthonormalized() * part.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	var a =  q.get_angle()
	var want =  Vector3.ZERO
	if a > 0.0001:
		want = (q.get_axis() * (a if a <= PI else a - TAU) / TAU_HOLD).limit_length(TURN_TOP)
	part.angular_velocity += (want - part.angular_velocity).limit_length(accel * dt)


static func toward(err: Vector3, top: float) -> Vector3:
	return (err / TAU_HOLD).limit_length(top)
