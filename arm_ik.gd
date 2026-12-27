















class_name ArmIK
extends SkeletonModifier3D


const TORSO_TWIST =  -0.42
const TORSO_TWIST_SHARE =  [
	["mixamorig_Spine", 0.22], 
	["mixamorig_Spine1", 0.4], 
	["mixamorig_Spine2", 0.38], 
]



const CHAINS =  [
	{"upper": "mixamorig_RightArm", "fore": "mixamorig_RightForeArm", "hand": "mixamorig_RightHand", "part": "handL"}, 
	{"upper": "mixamorig_LeftArm", "fore": "mixamorig_LeftForeArm", "hand": "mixamorig_LeftHand", "part": "handR"}, 
]



const BOX_FROM_SOCKET =  Basis(Vector3.RIGHT, PI / 2.0)


var hand_sockets: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]

var pole_dirs: Array[Vector3] = [Vector3(1, -1, 0), Vector3(-1, -1, 0)]

var arm_weight: float = 0.0


var arm_weights: Array[float] = [1.0, 1.0]
var twist_weight: float = 0.0


var recoil_lean: float = 0.0
var recoil_twist: float = 0.0
var body_hips: float = 0.0
var body_twist: float = 0.0
var body_lean: float = 0.0
var body_side: float = 0.0
var clav_fwd: Array[float] = [0.0, 0.0]
var clav_up: Array[float] = [0.0, 0.0]
var head_steady: float = 0.0
var lean: float = 0.0
var lean_head: float = 0.0
var reach_twist: float = 0.0
var reach_clav =  Vector2.ZERO
var reach_soft =  Vector2.ZERO


var shoulder_world: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var arm_reach: Array[float] = [0.5143, 0.5143]

var shortfall: Array[float] = [0.0, 0.0]



const REST_BEND_TOWARD =  Vector3(0, 0, 1)



const POLE_DEGENERATE =  0.35
const NECK_FLAT =  0.1
const NECK_UPRIGHT =  0.3
const SOFT_FROM =  0.85

var _idx: Array = []
var _twist_idx: Array = []
var _hips_idx =  -1
var _upleg_idx: Array[int] = []
var _clav_idx: Array[int] = []
var _neck_idx =  -1
var _hand_from_socket: Array[Transform3D] = []

var _upper_in_frame: Array[Quaternion] = []
var _fore_in_frame: Array[Quaternion] = []
var _resolved =  false


func _resolve(skel: Skeleton3D) -> bool:
	if _resolved:
		return not _idx.is_empty()
	_resolved = true
	for c in CHAINS:
		var u =  skel.find_bone(c.upper)
		var f =  skel.find_bone(c.fore)
		var h =  skel.find_bone(c.hand)
		if u < 0 or f < 0 or h < 0:
			push_warning("ArmIK: missing bones for %s" % c.upper)
			_idx.clear()
			return false
		_idx.append([skel.get_bone_parent(u), u, f, h])
		var ru =  skel.get_bone_global_rest(u)
		var rf =  skel.get_bone_global_rest(f)
		var rh =  skel.get_bone_global_rest(h)
		var du =  rf.origin - ru.origin
		var df =  rh.origin - rf.origin
		_upper_in_frame.append(_bend_frame(du, du.cross(REST_BEND_TOWARD)).inverse() * ru.basis.get_rotation_quaternion())
		_fore_in_frame.append(_bend_frame(df, df.cross(REST_BEND_TOWARD)).inverse() * rf.basis.get_rotation_quaternion())

		_hand_from_socket.append(hand_from_socket(c.part))
	for entry in TORSO_TWIST_SHARE:
		var i =  skel.find_bone(entry[0])
		if i >= 0:
			_twist_idx.append([i, entry[1]])
	_hips_idx = skel.find_bone("mixamorig_Hips")
	for b in ["mixamorig_RightUpLeg", "mixamorig_LeftUpLeg"]:
		var i =  skel.find_bone(b)
		if i >= 0:
			_upleg_idx.append(i)
	for b in ["mixamorig_RightShoulder", "mixamorig_LeftShoulder"]:
		_clav_idx.append(skel.find_bone(b))
	_neck_idx = skel.find_bone("mixamorig_Neck")
	return true


static func hand_from_socket(part: String) -> Transform3D:
	var spec: Dictionary = DollGeometry.PARTS[part]
	var part_local =  Transform3D(Basis(spec.bone_basis), spec.bone_offset)
	return Transform3D(BOX_FROM_SOCKET, Vector3.ZERO) * part_local.affine_inverse()


static func socket_frames() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for c in CHAINS:
		out.append(hand_from_socket(c.part))
	return out


func _process_modification() -> void :
	var skel =  get_skeleton()
	if skel == null or not _resolve(skel):
		return
	var steady =  head_steady > 0.001 and _neck_idx >= 0
	var neck_g =  Quaternion.IDENTITY
	if steady:
		neck_g = _global_rot(skel, _neck_idx)
	if twist_weight > 0.001:
		for entry in _twist_idx:
			var q =  skel.get_bone_pose_rotation(entry[0])
			skel.set_bone_pose_rotation(entry[0], q * Quaternion(Vector3.UP, TORSO_TWIST * entry[1] * twist_weight))
	if absf(recoil_lean) > 1e-05 or absf(recoil_twist) > 1e-05:



		for entry in _twist_idx:
			var q =  skel.get_bone_pose_rotation(entry[0])
			skel.set_bone_pose_rotation(entry[0], q * Quaternion(Vector3.RIGHT, - recoil_lean * entry[1])
				* Quaternion(Vector3.UP, - recoil_twist * entry[1]))
	_apply_body(skel)
	_apply_lean(skel)
	if steady:
		var now =  _global_rot(skel, _neck_idx)
		_set_global_rot(skel, _neck_idx, now.slerp(neck_g, clampf(head_steady, 0.0, 1.0)))
	if arm_weight <= 0.001:
		return
	var inv =  skel.global_transform.affine_inverse()
	for i in range(CHAINS.size()):
		_solve(skel, inv, i)


func _solve(skel: Skeleton3D, inv: Transform3D, i: int) -> void :
	var parent: int = _idx[i][0]
	var up: int = _idx[i][1]
	var fore: int = _idx[i][2]
	var hand: int = _idx[i][3]

	var gp_parent =  skel.get_bone_global_pose(parent)

	var s =  skel.get_bone_global_pose(up).origin
	var e =  skel.get_bone_global_pose(fore).origin
	var l1 =  s.distance_to(e)
	var l2 =  e.distance_to(skel.get_bone_global_pose(hand).origin)
	shoulder_world[i] = skel.global_transform * s
	arm_reach[i] = (l1 + l2) * skel.global_transform.basis.get_scale().x

	var target =  inv * (hand_sockets[i] * _hand_from_socket[i])
	var d =  target.origin - s
	var dist =  d.length()
	if dist < 0.0001:
		return
	var dir =  d / dist


	var lim =  (l1 + l2) * 0.9995
	var dist_c =  clampf(dist, absf(l1 - l2) + 0.01, lim)
	shortfall[i] = maxf(0.0, dist - dist_c) * skel.global_transform.basis.get_scale().x
	var soft_k =  clampf(reach_soft.x if i == 0 else reach_soft.y, 0.0, 1.0)
	if soft_k > 0.0 and dist > lim * SOFT_FROM:
		var r0 =  lim * SOFT_FROM
		var span =  lim - r0
		dist_c = lerpf(dist_c, r0 + span * tanh((dist - r0) / span), soft_k)



	var pole =  (inv.basis * pole_dirs[i]).normalized()
	var along =  pole.dot(dir)
	pole -= dir * along






	var near_axis =  1.0 - smoothstep(0.0, POLE_DEGENERATE, pole.length())
	if near_axis > 0.0:
		var limit =  - REST_BEND_TOWARD * along
		pole += (limit - dir * limit.dot(dir)) * near_axis
	if pole.length_squared() < 1e-08:
		return
	pole = pole.normalized()
	var cos_a =  clampf((l1 * l1 + dist_c * dist_c - l2 * l2) / (2.0 * l1 * dist_c), -1.0, 1.0)
	var elbow =  s + dir * (cos_a * l1) + pole * (sqrt(1.0 - cos_a * cos_a) * l1)
	var wrist =  s + dir * dist_c







	var hinge =  pole.cross(dir)
	var up_g =  _bend_frame(elbow - s, hinge) * _upper_in_frame[i]
	var fore_g =  _bend_frame(wrist - elbow, hinge) * _fore_in_frame[i]
	var hand_g =  target.basis.get_rotation_quaternion()

	var up_l =  gp_parent.basis.get_rotation_quaternion().inverse() * up_g
	var fore_l =  up_g.inverse() * fore_g
	var hand_l =  fore_g.inverse() * hand_g

	var k =  clampf(arm_weight * arm_weights[i], 0.0, 1.0)
	if k <= 0.001:
		return
	skel.set_bone_pose_rotation(up, skel.get_bone_pose_rotation(up).slerp(up_l.normalized(), k))
	skel.set_bone_pose_rotation(fore, skel.get_bone_pose_rotation(fore).slerp(fore_l.normalized(), k))
	skel.set_bone_pose_rotation(hand, skel.get_bone_pose_rotation(hand).slerp(hand_l.normalized(), k))


func _apply_lean(skel: Skeleton3D) -> void :
	if absf(lean) < 1e-05 or _neck_idx < 0:
		return
	var neck_g =  _global_rot(skel, _neck_idx)
	for entry in _twist_idx:
		var share: float = entry[1]
		_set_global_rot(skel, entry[0], Quaternion(Vector3.BACK, lean * share) * _global_rot(skel, entry[0]))
	_set_global_rot(skel, _neck_idx, Quaternion(Vector3.BACK, lean * lean_head) * neck_g)


func _to_neck(skel: Skeleton3D, i: int) -> Vector3:
	if _neck_idx < 0:
		return Vector3.UP
	var line =  skel.get_bone_global_pose(_neck_idx).origin - skel.get_bone_global_pose(i).origin
	if line.length_squared() < 1e-06:
		return Vector3.UP
	var n =  line.normalized()
	var k =  smoothstep(NECK_FLAT, NECK_UPRIGHT, n.y)
	if k >= 1.0:
		return n
	return Vector3.UP.lerp(n, k).normalized()


func _apply_body(skel: Skeleton3D) -> void :
	if absf(body_hips) > 1e-05 and _hips_idx >= 0:
		var legs: Array[Quaternion] = []
		for i in _upleg_idx:
			legs.append(_global_rot(skel, i))
		_set_global_rot(skel, _hips_idx, Quaternion(_to_neck(skel, _hips_idx), body_hips) * _global_rot(skel, _hips_idx))
		for k in _upleg_idx.size():
			_set_global_rot(skel, _upleg_idx[k], legs[k])
	var twist =  body_twist + reach_twist
	if absf(twist) + absf(body_lean) + absf(body_side) > 1e-05:
		for entry in _twist_idx:
			var share: float = entry[1]
			var r =  (Quaternion(_to_neck(skel, entry[0]), twist * share) * Quaternion(Vector3.RIGHT, body_lean * share)
				* Quaternion(Vector3.BACK, body_side * share))
			_set_global_rot(skel, entry[0], r * _global_rot(skel, entry[0]))
	for k in _clav_idx.size():
		var i =  _clav_idx[k]
		var c_fwd =  clav_fwd[k] + (reach_clav.x if k == 1 else 0.0)
		var c_up =  clav_up[k] + (reach_clav.y if k == 1 else 0.0)
		if i < 0 or absf(c_fwd) + absf(c_up) < 1e-05:
			continue
		var arm: int = _idx[k][1] if _idx.size() > k else -1
		if arm < 0:
			continue
		var d =  skel.get_bone_global_pose(arm).origin - skel.get_bone_global_pose(i).origin
		d.y = 0.0
		if d.length_squared() < 1e-08:
			continue
		d = d.normalized()
		var fwd_sign =  1.0 if d.x < 0.0 else -1.0
		var r =  Quaternion(Vector3.UP, c_fwd * fwd_sign) * Quaternion(d.cross(Vector3.UP).normalized(), c_up)
		_set_global_rot(skel, i, r * _global_rot(skel, i))


static func _global_rot(skel: Skeleton3D, i: int) -> Quaternion:
	return skel.get_bone_global_pose(i).basis.get_rotation_quaternion()


static func _set_global_rot(skel: Skeleton3D, i: int, g: Quaternion) -> void :
	var p =  skel.get_bone_parent(i)
	var pg =  _global_rot(skel, p) if p >= 0 else Quaternion.IDENTITY
	skel.set_bone_pose_rotation(i, (pg.inverse() * g).normalized())





func animated_socket(i: int) -> Transform3D:
	var skel =  get_skeleton()
	if skel == null or not _resolve(skel):
		return hand_sockets[i]
	var s =  skel.global_transform * skel.get_bone_global_pose(_idx[i][3]) * _hand_from_socket[i].affine_inverse()
	return Transform3D(s.basis.orthonormalized(), s.origin)


func animated_shoulder(i: int) -> Vector3:
	var skel =  get_skeleton()
	if skel == null or not _resolve(skel):
		return shoulder_world[i]
	return skel.global_transform * skel.get_bone_global_pose(_idx[i][1]).origin



func animated_pole(i: int) -> Vector3:
	var skel =  get_skeleton()
	if skel == null or not _resolve(skel):
		return pole_dirs[i]
	var s =  skel.get_bone_global_pose(_idx[i][1]).origin
	var e =  skel.get_bone_global_pose(_idx[i][2]).origin
	var line =  (skel.get_bone_global_pose(_idx[i][3]).origin - s).normalized()
	var off =  (e - s) - line * line.dot(e - s)
	if off.length_squared() < 1e-08:
		return pole_dirs[i]
	return (skel.global_transform.basis * off).normalized()





static func _bend_frame(bone_dir: Vector3, hinge: Vector3) -> Quaternion:
	var y =  bone_dir.normalized()
	var x =  (hinge - y * hinge.dot(y)).normalized()
	return Basis(x, y, x.cross(y)).get_rotation_quaternion()
