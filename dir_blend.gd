extends SkeletonModifier3D

var player: AnimationPlayer
var anchor: Animation
var anchor_name =  ""
var clip: Animation
var time =  0.0
var weight =  0.0

var _maps =  {}


static func steps_at(a: Animation) -> float:
	var st: PackedFloat32Array = a.get_meta("dir_steps", PackedFloat32Array([0.0]))
	return st[0] if st.size() > 0 else 0.0


static func map_time(from: Animation, to: Animation, t: float) -> float:
	if from == null or to == null or from.length <= 0.0 or to.length <= 0.0:
		return 0.0
	var u =  fposmod((t - steps_at(from)) / from.length, 1.0)
	return fposmod(u * to.length + steps_at(to), to.length)


func current_time() -> float:
	if anchor != null and player != null and player.current_animation == anchor_name:
		return map_time(anchor, clip, player.current_animation_position)
	return time


func _map(skel: Skeleton3D, a: Animation) -> Dictionary:
	if _maps.has(a):
		return _maps[a]
	var rot =  {}
	var pos =  {}
	for tr in a.get_track_count():
		var path =  a.track_get_path(tr)
		if path.get_subname_count() == 0:
			continue
		var idx =  skel.find_bone(path.get_subname(0))
		if idx < 0:
			continue
		var kind =  a.track_get_type(tr)
		if kind == Animation.TYPE_ROTATION_3D:
			rot[idx] = tr
		elif kind == Animation.TYPE_POSITION_3D:
			pos[idx] = tr
	var m =  {"rot": rot, "pos": pos}
	_maps[a] = m
	return m


func _process_modification() -> void :
	var skel =  get_skeleton()
	if skel == null or clip == null or weight <= 0.0:
		return
	var m =  _map(skel, clip)
	var w =  clampf(weight, 0.0, 1.0)
	var t =  clampf(current_time(), 0.0, clip.length)
	var rot: Dictionary = m["rot"]
	for idx in rot:
		var bi: int = idx
		var tr: int = rot[idx]
		skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi).slerp(clip.rotation_track_interpolate(tr, t), w))
	var pos: Dictionary = m["pos"]
	for idx in pos:
		var bp: int = idx
		var tp: int = pos[idx]
		skel.set_bone_pose_position(bp, skel.get_bone_pose_position(bp).lerp(clip.position_track_interpolate(tp, t), w))
