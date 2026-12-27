class_name GrapplePose
extends SkeletonModifier3D

const MAX_SHIFT =  0.3
const MAX_TURN =  0.7
const MOUTH =  Vector3(0.0, 0.07, 0.15)
const REACH_SHIFT =  0.12
const REACH_TURN =  0.6
const REACH_NECK =  0.45
const FEET =  "GrappleFeet"
const SINK_TAU =  0.1
const SINK_MAX =  0.35
const RISE_SHARE =  0.5
const RISE_SLACK =  0.8
const FootGround =  preload("res://scripts/player/foot_ground.gd")

var weight =  0.0
var layers: Array = []
var partner: Node3D = null
var gap =  0.7
var back =  0.0
var align =  1.0
var keep_head =  false
var share =  0.5
var face =  1.0
var reach_at =  Vector3.INF
var reach_w =  0.0
var ground =  false

var _maps =  {}
var _n =  0
var _neck =  -1
var _head =  -1
var _spine1 =  -1
var _q: Array[Quaternion] = []
var _feet: SkeletonModifier3D = null
var _sink =  0.0
var _legs: Array[PackedInt32Array] = []


func clear() -> void :
	weight = 0.0
	layers = []
	partner = null
	keep_head = false
	share = 0.5
	face = 1.0
	reach_at = Vector3.INF
	reach_w = 0.0
	ground = false


func use_ground() -> void :
	ground = true
	if _feet != null and is_instance_valid(_feet):
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	_feet = skel.get_node_or_null(FEET) as SkeletonModifier3D
	if _feet != null:
		return
	_feet = FootGround.new()
	_feet.name = FEET
	_feet.set("skip", "GrapplePose")
	_attach_feet.call_deferred(skel)


func _attach_feet(skel: Skeleton3D) -> void :
	if not is_instance_valid(skel) or not is_instance_valid(_feet) or _feet.get_parent() != null:
		return
	skel.add_child(_feet)
	skel.move_child(_feet, get_index() + 1)


func _slack(skel: Skeleton3D) -> float:
	if _feet == null or not is_instance_valid(_feet):
		return 0.0
	var offs: Array = _feet.get("offsets")
	var up =  (skel.global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
	var pel =  up * float(_feet.get("pelvis"))
	var out =  INF
	for i in _legs.size():
		var leg =  _legs[i]
		if leg[0] < 0 or leg[1] < 0 or leg[2] < 0 or i >= offs.size():
			return 0.0
		var hip =  skel.get_bone_global_pose(leg[0]).origin
		var knee =  skel.get_bone_global_pose(leg[1]).origin
		var ankle =  skel.get_bone_global_pose(leg[2]).origin
		var reach =  hip.distance_to(knee) + knee.distance_to(ankle)
		out = minf(out, reach - (hip + pel).distance_to(ankle + up * float(offs[i])))
	return maxf(out, 0.0) if out < INF else 0.0


func _sink_to_partner(skel: Skeleton3D, delta: float, slack: float) -> void :
	if _feet == null or not is_instance_valid(_feet) or not _feet.is_inside_tree():
		return
	var w =  clampf(weight, 0.0, 1.0) if ground and not layers.is_empty() else 0.0
	_feet.set("lock_weight", w)
	_feet.set("engaged", w > 0.0)
	var want =  0.0
	if w > 0.0 and partner != null and is_instance_valid(partner) and partner.is_inside_tree():
		var pf =  partner.get_node_or_null(FEET)
		var live =  pf != null and pf.is_inside_tree()
		var mine =  skel.global_position.y + float(_feet.call("drop"))
		var theirs =  partner.global_position.y + (float(pf.call("drop")) if live else 0.0)
		var diff =  theirs - mine
		if diff < 0.0:
			want = clampf(diff + (maxf(float(pf.get("bias")), 0.0) if live else 0.0), - SINK_MAX, 0.0)
		else:
			want = minf(diff * RISE_SHARE, slack * RISE_SLACK)
	var dt =  delta if skel.modifier_callback_mode_process == Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL else get_process_delta_time()
	_sink = lerpf(_sink, want, 1.0 - exp( - dt / SINK_TAU)) if w > 0.0 else 0.0
	_feet.set("bias", _sink)


func _process_modification_with_delta(delta: float) -> void :
	var skel =  get_skeleton()
	if skel == null:
		return
	if weight <= 0.001 or layers.is_empty():
		_sink_to_partner(skel, delta, 0.0)
		return
	if _n != skel.get_bone_count():
		_n = skel.get_bone_count()
		_maps.clear()
		_q.resize(_n)
		_neck = skel.find_bone("mixamorig_Neck")
		_head = skel.find_bone("mixamorig_Head")
		_spine1 = skel.find_bone("mixamorig_Spine1")
		_legs.clear()
		for side in ["Left", "Right"]:
			_legs.append(PackedInt32Array([skel.find_bone("mixamorig_%sUpLeg" % side), skel.find_bone("mixamorig_%sLeg" % side), 
				skel.find_bone("mixamorig_%sFoot" % side)]))
	var hips =  Vector3.ZERO
	var first =  true
	for layer in layers:
		var anim =  layer[0] as Animation
		var lw: float = layer[2]
		if anim == null or (lw <= 0.001 and not first):
			continue
		var m =  _map(anim, skel)
		var at: float = layer[1]
		at = fposmod(at, anim.length) if anim.loop_mode != Animation.LOOP_NONE else clampf(at, 0.0, anim.length)
		var rot: PackedInt32Array = m[0]
		for i in _n:
			var tr =  rot[i]
			if tr < 0:
				if first:
					_q[i] = skel.get_bone_pose_rotation(i)
				continue
			var q =  anim.rotation_track_interpolate(tr, at)
			_q[i] = q if first else _q[i].slerp(q, lw)
		var pt: int = m[1]
		if pt >= 0:
			var p =  anim.position_track_interpolate(pt, at)
			hips = p if first else hips.lerp(p, lw)
		elif first:
			hips = skel.get_bone_pose_position(0)
		first = false
	if first:
		return
	var fix =  _align(skel)
	_q[0] = Quaternion(fix.basis) * _q[0]
	hips = fix * hips
	var neck_g =  Quaternion.IDENTITY
	var head_g =  Quaternion.IDENTITY
	if keep_head and _neck >= 0 and _head >= 0:
		neck_g = skel.get_bone_global_pose(_neck).basis.get_rotation_quaternion()
		head_g = skel.get_bone_global_pose(_head).basis.get_rotation_quaternion()
	var w =  clampf(weight, 0.0, 1.0)
	for i in _n:
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(_q[i], w))
	skel.set_bone_pose_position(0, skel.get_bone_pose_position(0).lerp(hips, w))
	if reach_w > 0.001 and reach_at != Vector3.INF and _spine1 >= 0 and _neck >= 0 and _head >= 0:
		_reach(skel, clampf(reach_w, 0.0, 1.0) * w)
	if keep_head and _neck >= 0 and _head >= 0:
		for pair in [[_neck, neck_g], [_head, head_g]]:
			var idx: int = pair[0]
			var want: Quaternion = pair[1]
			var parent =  skel.get_bone_parent(idx)
			var pq =  skel.get_bone_global_pose(parent).basis.get_rotation_quaternion()
			skel.set_bone_pose_rotation(idx, (pq.inverse() * want).normalized())
	_sink_to_partner(skel, delta, _slack(skel) if ground else 0.0)


func _reach(skel: Skeleton3D, k: float) -> void :
	var to =  skel.global_transform.affine_inverse() * reach_at
	_aim_bone(skel, _spine1, to, REACH_TURN * k, k * 0.65)
	_aim_bone(skel, _neck, to, REACH_NECK * k, k)
	var m =  skel.get_bone_global_pose(_head) * MOUTH
	var d =  to - m
	var shift =  Vector3(d.x, 0.0, d.z).limit_length(REACH_SHIFT) * k
	skel.set_bone_pose_position(0, skel.get_bone_pose_position(0) + shift)


func _aim_bone(skel: Skeleton3D, bone: int, to: Vector3, limit: float, share_k: float) -> void :
	var g =  skel.get_bone_global_pose(bone)
	var m =  skel.get_bone_global_pose(_head) * MOUTH
	var a =  m - g.origin
	var b =  to - g.origin
	if a.length() < 0.02 or b.length() < 0.02:
		return
	var q =  Quaternion(a.normalized(), b.normalized())
	var ang =  q.get_angle()
	if ang < 0.0001:
		return
	var turn =  minf(ang * share_k, limit)
	q = Quaternion(q.get_axis().normalized(), turn)
	var parent =  skel.get_bone_parent(bone)
	var pq =  skel.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	var want =  q * g.basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(bone, (pq.inverse() * want).normalized())


func _map(anim: Animation, skel: Skeleton3D) -> Array:
	var key =  anim.get_instance_id()
	if _maps.has(key):
		return _maps[key]
	var rot =  PackedInt32Array()
	rot.resize(_n)
	rot.fill(-1)
	var pos =  -1
	for t in anim.get_track_count():
		var bone =  skel.find_bone(str(anim.track_get_path(t).get_concatenated_subnames()))
		if bone < 0:
			continue
		match anim.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				rot[bone] = t
			Animation.TYPE_POSITION_3D:
				if bone == 0:
					pos = t
	var m =  [rot, pos]
	_maps[key] = m
	return m


func _align(skel: Skeleton3D) -> Transform3D:
	if align <= 0.0 or partner == null or not is_instance_valid(partner) or not partner.is_inside_tree():
		return Transform3D.IDENTITY
	var me =  skel.global_transform.orthonormalized()
	var other =  partner.global_transform.orthonormalized()
	var flat =  other.origin - me.origin
	flat.y = 0.0
	var d =  flat.length()
	if d < 0.05:
		return Transform3D.IDENTITY
	var axis =  flat / d
	var o =  me.origin + axis * (d - (gap - back)) * share
	o.y = me.origin.y
	var z =  axis * face
	var want =  Transform3D(Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z), o)
	var fix =  me.affine_inverse() * want
	var turn =  clampf(atan2(fix.basis.z.x, fix.basis.z.z), - MAX_TURN, MAX_TURN)
	var shift =  Vector3(fix.origin.x, 0.0, fix.origin.z).limit_length(MAX_SHIFT)
	var k =  clampf(align, 0.0, 1.0)
	return Transform3D(Basis(Vector3.UP, turn * k), shift * k)
