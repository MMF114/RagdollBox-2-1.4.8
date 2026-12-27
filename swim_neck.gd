class_name SwimNeck
extends SkeletonModifier3D

const EXTEND =  deg_to_rad(65.0)
const FLEX =  deg_to_rad(50.0)
const TURN =  deg_to_rad(70.0)
const TILT =  deg_to_rad(35.0)
const NECK_SHARE =  0.38

var swim: SwimPose

var _n =  -1
var _chest =  -1
var _neck =  -1
var _head =  -1
var _rest =  {}


func _resolve(skel: Skeleton3D) -> void :
	_n = skel.get_bone_count()
	_chest = -1
	_neck = -1
	_head = -1
	_rest.clear()
	for i in _n:
		match skel.get_bone_name(i).trim_prefix("mixamorig_"):
			"Spine2": _chest = i
			"Neck": _neck = i
			"Head": _head = i
	for idx in [_chest, _neck, _head]:
		if idx < 0:
			continue
		var q =  Quaternion.IDENTITY
		var i: int = idx
		while i >= 0:
			q = skel.get_bone_rest(i).basis.get_rotation_quaternion() * q
			i = skel.get_bone_parent(i)
		_rest[idx] = q


func _process_modification() -> void :
	if swim == null:
		return
	var w =  swim.weight()
	if w <= 0.0:
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	if _chest < 0 or _neck < 0 or _head < 0:
		return
	var chest_d =  skel.get_bone_global_pose(_chest).basis.get_rotation_quaternion() * (_rest[_chest] as Quaternion).inverse()
	var head_d =  skel.get_bone_global_pose(_head).basis.get_rotation_quaternion() * (_rest[_head] as Quaternion).inverse()
	var rel =  (chest_d.inverse() * head_d).normalized()
	var e =  Basis(rel).get_euler(EULER_ORDER_XYZ)
	var c =  Vector3(clampf(e.x, - EXTEND, FLEX), clampf(e.y, - TURN, TURN), clampf(e.z, - TILT, TILT))
	if c.is_equal_approx(e):
		return
	var rel_c =  Basis.from_euler(c, EULER_ORDER_XYZ).get_rotation_quaternion()
	var neck_g =  chest_d * Quaternion.IDENTITY.slerp(rel_c, NECK_SHARE) * (_rest[_neck] as Quaternion)
	var head_g =  chest_d * rel_c * (_rest[_head] as Quaternion)
	var neck_parent =  skel.get_bone_global_pose(skel.get_bone_parent(_neck)).basis.get_rotation_quaternion()
	var neck_l =  (neck_parent.inverse() * neck_g).normalized()
	var head_l =  (neck_g.inverse() * head_g).normalized()
	skel.set_bone_pose_rotation(_neck, skel.get_bone_pose_rotation(_neck).slerp(neck_l, w))
	skel.set_bone_pose_rotation(_head, skel.get_bone_pose_rotation(_head).slerp(head_l, w))
