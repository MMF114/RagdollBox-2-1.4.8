





















class_name HeadLook
extends SkeletonModifier3D


const LOOK_MAX =  0.85

const NECK_SHARE =  0.38
const YAW_MAX =  1.3

const NECK_BONE =  "mixamorig_Neck"
const HEAD_BONE =  "mixamorig_Head"
const SPINE_BONES =  ["mixamorig_Spine", "mixamorig_Spine1", "mixamorig_Spine2"]
const BEND_SHARE =  [0.3, 0.35, 0.35]
const NECK_FOLLOW =  0.8


var pitch: float = 0.0
var yaw: float = 0.0


var weight: float = 1.0





var anchor: float = 0.0
var bend: float = 0.0
var shift =  Vector3.ZERO

var _spine: Array[int] = []
var _neck_idx: int = -1
var _head_idx: int = -1

var _rest: Dictionary = {}
var _resolved: bool = false


func _resolve() -> void :
	_resolved = true
	var skel =  get_skeleton()
	if skel == null:
		return
	_neck_idx = skel.find_bone(NECK_BONE)
	_head_idx = skel.find_bone(HEAD_BONE)
	if _neck_idx < 0 or _head_idx < 0:
		push_warning("HeadLook: neck/head bone not found on %s" % skel.name)
		return
	for nm in SPINE_BONES:
		_spine.append(skel.find_bone(nm))
	for idx in [_neck_idx, _head_idx]:
		var q =  Quaternion.IDENTITY
		var i: int = idx
		while i >= 0:
			q = skel.get_bone_rest(i).basis.get_rotation_quaternion() * q
			i = skel.get_bone_parent(i)
		_rest[idx] = q


func _process_modification() -> void :
	var skel =  get_skeleton()
	if skel == null:
		return
	if not _resolved:
		_resolve()
	if _neck_idx < 0 or _head_idx < 0 or weight <= 0.004:
		shift = Vector3.ZERO
		return

	var b =  maxf(bend, 0.0) * clampf(weight, 0.0, 1.0)
	var want =  clampf(pitch, - LOOK_MAX, LOOK_MAX)
	var head_want =  clampf(pitch, - LOOK_MAX - b, LOOK_MAX)
	var turn =  clampf(yaw, - YAW_MAX, YAW_MAX)



	var anim_neck =  skel.get_bone_global_pose(_neck_idx).basis.get_rotation_quaternion()
	var anim_head =  skel.get_bone_global_pose(_head_idx).basis.get_rotation_quaternion()
	shift = Vector3.ZERO
	if b > 0.0001 and _spine.size() == SPINE_BONES.size() and not _spine.has(-1):
		var neck_at =  skel.get_bone_global_pose(_neck_idx).origin
		for k in _spine.size():
			var i: int = _spine[k]
			var g =  Quaternion(Vector3.RIGHT, b * float(BEND_SHARE[k])) * skel.get_bone_global_pose(i).basis.get_rotation_quaternion()
			var pg =  skel.get_bone_global_pose(skel.get_bone_parent(i)).basis.get_rotation_quaternion()
			skel.set_bone_pose_rotation(i, (pg.inverse() * g).normalized())
		shift = skel.global_basis * (skel.get_bone_global_pose(_neck_idx).origin - neck_at)

	_aim(skel, _neck_idx, want * NECK_SHARE - b * NECK_FOLLOW, turn * NECK_SHARE, anim_neck)
	_aim(skel, _head_idx, head_want, turn, anim_head)


func _aim(skel: Skeleton3D, idx: int, radians: float, turn: float, animated_g: Quaternion) -> void :
	var parent =  skel.get_bone_parent(idx)
	var parent_g =  skel.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	var base: Quaternion = _rest[idx]
	if anchor > 0.0:
		base = base.slerp(animated_g, clampf(anchor, 0.0, 1.0))


	var target_g =  Quaternion(Vector3.UP, turn) * Quaternion(Vector3.RIGHT, - radians) * base
	var local =  parent_g.inverse() * target_g
	skel.set_bone_pose_rotation(idx, skel.get_bone_pose_rotation(idx).slerp(local.normalized(), clampf(weight, 0.0, 1.0)))
