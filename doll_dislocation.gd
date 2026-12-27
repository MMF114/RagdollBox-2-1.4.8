class_name DollDislocation
extends SkeletonModifier3D

var offsets: Dictionary = {}


func _process_modification() -> void :
	var skel =  get_skeleton()
	if skel == null:
		return
	for idx in offsets:
		skel.set_bone_pose_position(idx, skel.get_bone_pose_position(idx) + skel.get_bone_pose_rotation(idx) * (offsets[idx] as Vector3))
