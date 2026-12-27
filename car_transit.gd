class_name CarTransit
extends SkeletonModifier3D

const SPINE_SHARE =  [0.3, 0.35, 0.35]
const NECK_SHARE =  0.45
const REACH_K =  0.999
const HANG_WORLD =  0.7
const HANG_OUT =  0.13
const HANG_FWD =  0.06
const ELBOW_BEND =  0.32
const SWING_ELBOW =  0.35

var weight =  0.0
var frame =  {}

var _ok =  false
var _n =  0
var _par =  PackedInt32Array()
var _rest_g: Array[Transform3D] = []
var _rest_l: Array[Transform3D] = []
var _b =  {}
var _g: Array[Basis] = []
var _done =  PackedByteArray()
var _l1 =  [0.0, 0.0]
var _l2 =  [0.0, 0.0]


func _process_modification() -> void :
	if weight <= 0.001 or frame.is_empty():
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if not _ok or _n != skel.get_bone_count():
		_resolve(skel)
	if not _ok:
		return
	_pose()
	var w =  clampf(weight, 0.0, 1.0)
	for i in _n:
		if _done[i] == 0:
			continue
		var local: Basis = _g[i] if _par[i] < 0 else _g[_par[i]].inverse() * _g[i]
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(local.orthonormalized().get_rotation_quaternion(), w))
	var hips: int = _b["Hips"]
	skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips).lerp(frame.hips as Vector3, w))


func _resolve(skel: Skeleton3D) -> void :
	_n = skel.get_bone_count()
	_par.clear()
	_rest_g.clear()
	_rest_l.clear()
	_b.clear()
	for i in _n:
		_par.append(skel.get_bone_parent(i))
		var r =  skel.get_bone_rest(i)
		_rest_l.append(Transform3D(r.basis.orthonormalized(), r.origin))
		_b[skel.get_bone_name(i).trim_prefix("mixamorig_")] = i
	for i in _n:
		_rest_g.append(_rest_g[_par[i]] * _rest_l[i] if _par[i] >= 0 else _rest_l[i])
	_g.resize(_n)
	_done.resize(_n)
	for nm in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", 
			"RightUpLeg", "RightLeg", "RightFoot", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		if not _b.has(nm):
			return
	for k in 2:
		var side =  "Left" if k == 0 else "Right"
		_l1[k] = _rest_g[_b[side + "UpLeg"]].origin.distance_to(_rest_g[_b[side + "Leg"]].origin)
		_l2[k] = _rest_g[_b[side + "Leg"]].origin.distance_to(_rest_g[_b[side + "Foot"]].origin)
	_ok = true


func leg_lengths() -> Vector2:
	return Vector2(_l1[0], _l2[0])


func hip_offset(left: bool) -> Vector3:
	return _rest_g[_b["LeftUpLeg" if left else "RightUpLeg"]].origin - _rest_g[_b["Hips"]].origin


func rest_origin(nm: String) -> Vector3:
	return _rest_g[_b[nm]].origin


static func _rot(flex: float, lean: float, twist: float) -> Basis:
	return Basis(Vector3.UP, twist) * Basis(Vector3.RIGHT, flex) * Basis(Vector3.BACK, lean)


func _put(nm: String, q: Basis) -> void :
	var i: int = _b[nm]
	_g[i] = q * _rest_g[i].basis
	_done[i] = 1


func _pos(nm: String, q_par: Basis, p_par: Vector3, par_nm: String) -> Vector3:
	return p_par + q_par * (_rest_g[_b[nm]].origin - _rest_g[_b[par_nm]].origin)


static func _turn_onto(from: Vector3, to: Vector3) -> Basis:
	var a =  from.normalized()
	var b =  to.normalized()
	var c =  a.cross(b)
	var s =  c.length()
	var d =  a.dot(b)
	if s < 1e-06:
		if d > 0.0:
			return Basis()
		var perp =  a.cross(Vector3.RIGHT if absf(a.x) < 0.9 else Vector3.UP).normalized()
		return Basis(perp, PI)
	return Basis(c / s, atan2(s, d))


func _pose() -> void :
	_done.fill(0)
	var f =  frame
	var hips_q =  Basis(Vector3.UP, float(f.yaw)) * Basis(Vector3.RIGHT, float(f.pitch)) * Basis(Vector3.BACK, float(f.roll))
	_put("Hips", hips_q)
	var flex =  float(f.flex)
	var lean =  float(f.lean)
	var twist =  float(f.twist)
	var q =  hips_q
	var spine_q: Array[Basis] = []
	for k in 3:
		var s: float = SPINE_SHARE[k]
		q = q * _rot(flex * s, lean * s, twist * s)
		spine_q.append(q)
	_put("Spine", spine_q[0])
	_put("Spine1", spine_q[1])
	_put("Spine2", spine_q[2])
	var chest =  spine_q[2]
	var head_q =  Basis(Vector3.UP, float(f.yaw) + twist + float(f.head_yaw)) * Basis(Vector3.RIGHT, float(f.head))\
	* Basis(Vector3.BACK, lean * 0.4 + float(f.roll) + float(f.get("head_roll", 0.0)))
	var neck_q =  Basis(chest.get_rotation_quaternion().slerp(head_q.get_rotation_quaternion(), NECK_SHARE))
	_put("Neck", neck_q)
	_put("Head", head_q)
	for nm in ["LeftShoulder", "RightShoulder"]:
		if _b.has(nm):
			_put(nm, chest)
	var swing =  float(f.get("swing", 0.0))
	_hang("Left", chest, swing)
	_hang("Right", chest, - swing)
	var hp: Vector3 = f.hips
	for k in 2:
		_leg(k, hips_q, hp)
	for i in _n:
		if _done[i] == 0 and _par[i] >= 0 and _done[_par[i]] == 1:
			_g[i] = _g[_par[i]] * _rest_l[i].basis
			_done[i] = 2
	for i in _n:
		if _done[i] == 2:
			_done[i] = 1


func _hang(side: String, chest: Basis, swing: float) -> void :
	var arm =  side + "Arm"
	var fore =  side + "ForeArm"
	var hand =  side + "Hand"
	var r_up =  (_rest_g[_b[fore]].origin - _rest_g[_b[arm]].origin).normalized()
	var r_lo =  (_rest_g[_b[hand]].origin - _rest_g[_b[fore]].origin).normalized()
	var out =  Vector3.RIGHT if side == "Left" else Vector3.LEFT
	var down =  chest * Vector3.DOWN
	var fwd =  chest * Vector3.BACK
	var side_w =  chest * out
	var hang =  (down.lerp(Vector3.DOWN, HANG_WORLD)).normalized()
	hang = (hang + side_w * HANG_OUT + fwd * HANG_FWD).normalized()
	var axis =  (chest * Vector3.LEFT).normalized()
	var up_dir =  Basis(axis, swing) * hang
	var up_q =  _turn_onto(chest * r_up, up_dir) * chest
	_put(arm, up_q)
	var bend =  ELBOW_BEND + maxf(0.0, swing) * SWING_ELBOW
	var lo_dir =  Basis(axis, bend) * up_dir
	var lo_q =  _turn_onto(up_q * r_lo, lo_dir) * up_q
	_put(fore, lo_q)
	_put(hand, lo_q)


static func _frame(d: Vector3, fwd: Vector3) -> Basis:
	var z =  fwd - d * fwd.dot(d)
	if z.length_squared() < 1e-08:
		z = Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.UP
		z = z - d * z.dot(d)
	z = z.normalized()
	return Basis(d.cross(z), d, z)


func _leg(k: int, hips_q: Basis, hp: Vector3) -> void :
	var side =  "Left" if k == 0 else "Right"
	var up_nm =  side + "UpLeg"
	var leg_nm =  side + "Leg"
	var foot_nm =  side + "Foot"
	var hip =  _pos(up_nm, hips_q, hp, "Hips")
	var ankle: Vector3 = (f_get("foot") as Array)[k]
	var pole: Vector3 = (f_get("knee") as Array)[k]
	var l1: float = _l1[k]
	var l2: float = _l2[k]
	var d =  ankle - hip
	var dist =  clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * REACH_K)
	var dir =  d.normalized() if d.length() > 1e-05 else Vector3.DOWN
	var pp =  pole - dir * pole.dot(dir)
	if pp.length_squared() < 1e-08:
		pp = hips_q * Vector3.BACK
		pp -= dir * pp.dot(dir)
	pp = pp.normalized()
	var ca =  clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var knee =  hip + dir * (ca * l1) + pp * (sqrt(1.0 - ca * ca) * l1)
	var wrist =  hip + dir * dist
	var r_up =  (_rest_g[_b[leg_nm]].origin - _rest_g[_b[up_nm]].origin).normalized()
	var r_lo =  (_rest_g[_b[foot_nm]].origin - _rest_g[_b[leg_nm]].origin).normalized()
	var front =  Vector3.BACK
	var n_up =  (knee - hip).normalized()
	var n_lo =  (wrist - knee).normalized()
	_put(up_nm, _frame(n_up, pp) * _frame(r_up, front).transposed())
	_put(leg_nm, _frame(n_lo, pp) * _frame(r_lo, front).transposed())
	var fy: float = (f_get("foot_yaw") as Array)[k]
	var fp: float = (f_get("foot_pitch") as Array)[k]
	_put(foot_nm, Basis(Vector3.UP, fy) * Basis(Vector3.RIGHT, - fp))


func f_get(key: String) -> Variant:
	return frame[key]


func reach_ratio(k: int) -> float:
	if not _ok or frame.is_empty():
		return 0.0
	var side =  "Left" if k == 0 else "Right"
	var hips_q =  Basis(Vector3.UP, float(frame.yaw)) * Basis(Vector3.RIGHT, float(frame.pitch)) * Basis(Vector3.BACK, float(frame.roll))
	var hip =  _pos(side + "UpLeg", hips_q, frame.hips as Vector3, "Hips")
	var ankle: Vector3 = (frame.foot as Array)[k]
	return hip.distance_to(ankle) / (_l1[k] + _l2[k])
