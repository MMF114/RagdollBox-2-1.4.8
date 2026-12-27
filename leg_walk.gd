class_name LegWalk
extends SkeletonModifier3D

const HIPS =  "mixamorig_Hips"
const UPLEGS =  ["mixamorig_LeftUpLeg", "mixamorig_RightUpLeg"]
const LOWER =  [
	"mixamorig_LeftLeg", "mixamorig_LeftFoot", "mixamorig_LeftToeBase", 
	"mixamorig_RightLeg", "mixamorig_RightFoot", "mixamorig_RightToeBase", 
]

var clip: Animation
var time: float = 0.0
var weight: float = 0.0
var prev_clip: Animation
var prev_time: float = 0.0
var mix: float = 1.0

var _tracks: Dictionary = {}


func _process_modification() -> void :
	var skel =  get_skeleton()
	if skel == null or clip == null or weight <= 0.0:
		return
	var map =  _map(skel, clip)
	var hips: int = map["hips"]
	if hips < 0 or not map["rot"].has(hips):
		return
	var w =  clampf(weight, 0.0, 1.0)
	var t =  clampf(time, 0.0, clip.length)
	var rot: Dictionary = map["rot"]
	var k =  clampf(mix, 0.0, 1.0)
	var pm: Dictionary = {}
	var pt =  0.0
	if prev_clip != null and k < 1.0:
		pm = _map(skel, prev_clip)
		pt = clampf(prev_time, 0.0, prev_clip.length)
		if not (pm["rot"] as Dictionary).has(hips):
			pm = {}
	var hips_now =  skel.get_bone_pose_rotation(hips)
	var hips_walk =  clip.rotation_track_interpolate(rot[hips], t)
	if not pm.is_empty():
		hips_walk = prev_clip.rotation_track_interpolate(pm["rot"][hips], pt).slerp(hips_walk, k)
	var turn =  hips_now.inverse() * hips_walk
	for idx in rot:
		if idx == hips:
			continue
		var q =  clip.rotation_track_interpolate(rot[idx], t)
		if not pm.is_empty() and (pm["rot"] as Dictionary).has(idx):
			q = prev_clip.rotation_track_interpolate(pm["rot"][idx], pt).slerp(q, k)
		if map["uplegs"].has(idx):
			q = turn * q
		skel.set_bone_pose_rotation(idx, skel.get_bone_pose_rotation(idx).slerp(q.normalized(), w))
	if map["pos"] >= 0:
		var now =  skel.get_bone_pose_position(hips)
		var p =  clip.position_track_interpolate(map["pos"], t)
		if not pm.is_empty() and int(pm["pos"]) >= 0:
			p = prev_clip.position_track_interpolate(pm["pos"], pt).lerp(p, k)
		if p.y > now.y:
			skel.set_bone_pose_position(hips, Vector3(now.x, lerpf(now.y, p.y, w), now.z))


func _map(skel: Skeleton3D, a: Animation) -> Dictionary:
	if _tracks.has(a):
		return _tracks[a]
	var rot =  {}
	var uplegs =  {}
	var pos =  -1
	var hips =  skel.find_bone(HIPS)
	for tr in range(a.get_track_count()):
		var path =  a.track_get_path(tr)
		if path.get_subname_count() == 0:
			continue
		var bone =  path.get_subname(0)
		var idx =  skel.find_bone(bone)
		if idx < 0:
			continue
		var wanted: bool = bone == HIPS or UPLEGS.has(bone) or LOWER.has(bone)
		if not wanted:
			continue
		match a.track_get_type(tr):
			Animation.TYPE_ROTATION_3D:
				rot[idx] = tr
				if UPLEGS.has(bone):
					uplegs[idx] = true
			Animation.TYPE_POSITION_3D:
				if idx == hips:
					pos = tr
	var out =  {"rot": rot, "uplegs": uplegs, "pos": pos, "hips": hips}
	_tracks[a] = out
	return out
