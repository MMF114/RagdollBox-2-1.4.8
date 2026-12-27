class_name DollNail
extends Node

var part: DollPart

var _joint: Generic6DOFJoint3D


static func of(target: DollPart) -> DollNail:
	return target.get_node_or_null("DollNail") as DollNail if target != null else null


func _init(target: DollPart) -> void :
	part = target
	name = "DollNail"


func _ready() -> void :
	_joint = Generic6DOFJoint3D.new()
	_joint.name = "Joint"
	for axis in 3:
		var flag =  [_joint.set_flag_x, _joint.set_flag_y, _joint.set_flag_z][axis] as Callable
		var param =  [_joint.set_param_x, _joint.set_param_y, _joint.set_param_z][axis] as Callable
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
		flag.call(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, 0.0)
		param.call(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, 0.0)
		param.call(Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, 0.0)
		param.call(Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, 0.0)
	_joint.top_level = true
	add_child(_joint)
	_joint.global_transform = part.global_transform.orthonormalized()
	part.linear_velocity = Vector3.ZERO
	part.angular_velocity = Vector3.ZERO
	_joint.node_b = _joint.get_path_to(part)
	part.ragdoll.nail(part.part_name, true)


func _exit_tree() -> void :
	if _joint != null:
		_joint.node_b = NodePath()
	if is_instance_valid(part) and part.ragdoll != null:
		part.ragdoll.nail(part.part_name, false)


func _physics_process(_dt: float) -> void :
	var r =  part.ragdoll
	var p =  part.part_name
	if r.gone_parts.has(p) or not r.is_dynamic(p) or not (r.nails.has(p) or r.free_parts.has(p)):
		queue_free()
