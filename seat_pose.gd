class_name SeatPose
extends SkeletonModifier3D

const FADE_IN =  0.55
const FADE_OUT =  0.45
const ARM_FADE =  0.28
const POSE =  {
	"pelvis": -14.0, "thorax": -20.0, "neck": 0.6, 
	"leg": [86.0, 5.0, 3.0, 36.0, -14.0], 
	"lap": [28.0, 12.0, 62.0, 10.0], 
}
const REAR =  {
	"pelvis": -12.0, "thorax": -17.0, "neck": 0.55, 
	"leg": [80.0, 6.0, 4.0, 30.0, -4.0], 
	"lap": [24.0, 10.0, 68.0, 10.0], 
}
enum Group{LEGS, PELVIS, TRUNK, ARMS}
enum Role{CHILD, ROOT, SPINE, SPINE1, THORAX, NECK, HEAD, LIMB}

var on =  false
var arms =  true
var pose =  POSE.duplicate(true)
var sway =  Vector2.ZERO

var _fade =  0.0
var _arm_k =  1.0
var _n =  0
var _par =  PackedInt32Array()
var _grp =  PackedInt32Array()
var _role =  PackedInt32Array()
var _rest_l: Array[Transform3D] = []
var _rest_g: Array[Transform3D] = []
var _b =  {}
var _g: Array[Basis] = []
var _p: Array[Vector3] = []
var _pelvis =  {}


func _process_modification_with_delta(delta: float) -> void :
	if not on and _fade <= 0.0:
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	var dt =  clampf(delta, 0.0, 0.05)
	_fade = move_toward(_fade, 1.0 if on else 0.0, dt / (FADE_IN if on else FADE_OUT))
	if _fade <= 0.0:
		return
	_arm_k = move_toward(_arm_k, 1.0 if arms else 0.0, dt / ARM_FADE)
	_pose()
	var full =  smoothstep(0.0, 1.0, _fade)
	var arm_w =  full * smoothstep(0.0, 1.0, _arm_k)
	for i in _n:
		var w =  arm_w if _grp[i] == Group.ARMS else full
		if w <= 0.0:
			continue
		var local: Basis = _g[i] if _par[i] < 0 else _g[_par[i]].inverse() * _g[i]
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(
			local.orthonormalized().get_rotation_quaternion(), w))
		if _par[i] < 0:
			skel.set_bone_pose_position(i, skel.get_bone_pose_position(i).lerp(_p[i], w))


func use(rear: bool) -> void :
	pose = (REAR if rear else POSE).duplicate(true)


func weight() -> float:
	return smoothstep(0.0, 1.0, _fade)


func snap(full: bool) -> void :
	_fade = 1.0 if full else 0.0
	if not full:
		_arm_k = 1.0 if arms else 0.0


func sample(skel: Skeleton3D) -> Dictionary:
	if _n != skel.get_bone_count():
		_resolve(skel)
	_pose()
	var out =  {}
	for nm in ["Hips", "LeftFoot", "RightFoot", "Head", "Spine2", "LeftHand", "RightHand", "LeftLeg", "RightLeg"]:
		var i: int = _b[nm]
		out[nm] = Transform3D(_g[i], _p[i])
		out[nm + "_rest"] = _rest_g[i].basis
	return out


func _resolve(skel: Skeleton3D) -> void :
	_n = skel.get_bone_count()
	_par.clear()
	_grp.clear()
	_role.clear()
	_rest_l.clear()
	_rest_g.clear()
	_b.clear()
	for i in _n:
		_par.append(skel.get_bone_parent(i))
		var r =  skel.get_bone_rest(i)
		_rest_l.append(Transform3D(r.basis.orthonormalized(), r.origin))
		_b[skel.get_bone_name(i).trim_prefix("mixamorig_")] = i
	for i in _n:
		_rest_g.append(_rest_g[_par[i]] * _rest_l[i] if _par[i] >= 0 else _rest_l[i])
	_g.resize(_n)
	_p.resize(_n)
	var named =  {}
	var roles =  {"Spine": Role.SPINE, "Spine1": Role.SPINE1, "Spine2": Role.THORAX, "LeftShoulder": Role.THORAX, 
		"RightShoulder": Role.THORAX, "Neck": Role.NECK, "Head": Role.HEAD}
	for nm in roles:
		named[_b[nm]] = [Group.TRUNK, roles[nm]]
	for side in ["Left", "Right"]:
		for part in ["UpLeg", "Leg", "Foot"]:
			named[_b[side + part]] = [Group.LEGS, Role.LIMB]
		for part in ["Arm", "ForeArm", "Hand"]:
			named[_b[side + part]] = [Group.ARMS, Role.LIMB]
	for i in _n:
		if _par[i] < 0:
			_grp.append(Group.PELVIS)
			_role.append(Role.ROOT)
		elif named.has(i):
			_grp.append(int(named[i][0]))
			_role.append(int(named[i][1]))
		else:
			_grp.append(_grp[_par[i]])
			_role.append(Role.CHILD)
	var spec: Dictionary = DollGeometry.PARTS["pelvis"]
	_pelvis = {"bone": _b[str(spec.bone).trim_prefix("mixamorig_")], 
		"local": Transform3D(Basis(spec.bone_basis as Quaternion), spec.bone_offset as Vector3), 
		"half": (spec.size as Vector3) * 0.5}


func _pose() -> void :
	var rp =  _turn(0.0, sway.x * 2.0, pose.pelvis + sway.y)
	var rt =  _turn(0.0, sway.x * 4.0, pose.thorax + sway.y * 1.5)
	var qp =  Quaternion(rp)
	var qt =  Quaternion(rt)
	var spine =  Basis(qp.slerp(qt, 0.33))
	var spine1 =  Basis(qp.slerp(qt, 0.67))
	var neck =  Basis(qt.slerp(Quaternion.IDENTITY, float(pose.neck)))
	for i in _n:
		match _role[i]:
			Role.ROOT: _g[i] = rp * _rest_g[i].basis
			Role.SPINE: _g[i] = spine * _rest_g[i].basis
			Role.SPINE1: _g[i] = spine1 * _rest_g[i].basis
			Role.THORAX: _g[i] = rt * _rest_g[i].basis
			Role.NECK: _g[i] = neck * _rest_g[i].basis
			Role.HEAD: _g[i] = _rest_g[i].basis
	_leg("Left", pose.leg)
	_leg("Right", pose.leg)
	_arm("Left", rt, pose.lap)
	_arm("Right", rt, pose.lap)
	for i in _n:
		if _role[i] == Role.CHILD:
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	for i in _n:
		_p[i] = _rest_g[i].origin if _par[i] < 0 else _p[_par[i]] + _g[_par[i]] * _rest_l[i].origin
	var root =  0
	for i in _n:
		if _par[i] < 0:
			root = i
			break
	var low =  _pelvis_low()
	var shift =  Vector3( - _p[root].x, - low, - _p[root].z)
	for i in _n:
		_p[i] += shift


func _pelvis_low() -> float:
	var i: int = _pelvis.bone
	var xf =  Transform3D(_g[i], _p[i]) * (_pelvis.local as Transform3D)
	var h: Vector3 = _pelvis.half
	var low =  INF
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				low = minf(low, (xf * Vector3(h.x * sx, h.y * sy, h.z * sz)).y)
	return low


func _leg(side: String, l: Array) -> void :
	var sgn =  1.0 if side == "Left" else -1.0
	var rl =  Basis(Vector3.BACK, sgn * deg_to_rad(l[1])) * Basis(Vector3.RIGHT, - deg_to_rad(l[0]))\
	* Basis(Vector3.UP, sgn * deg_to_rad(l[2]))
	var rs =  rl * Basis(Vector3.RIGHT, deg_to_rad(l[3]))
	var rf =  rs * Basis(Vector3.RIGHT, deg_to_rad(l[4]))
	_g[_b[side + "UpLeg"]] = rl * _rest_g[_b[side + "UpLeg"]].basis
	_g[_b[side + "Leg"]] = rs * _rest_g[_b[side + "Leg"]].basis
	_g[_b[side + "Foot"]] = rf * _rest_g[_b[side + "Foot"]].basis


func _arm(side: String, rt: Basis, a: Array) -> void :
	var sgn =  1.0 if side == "Left" else -1.0
	var ra =  rt * Basis(Vector3.BACK, sgn * deg_to_rad(a[1])) * Basis(Vector3.RIGHT, - deg_to_rad(a[0]))
	var rf =  ra * Basis(Vector3.RIGHT, - deg_to_rad(a[2]))
	var rh =  rf * Basis(Vector3.RIGHT, - deg_to_rad(a[3]))
	_g[_b[side + "Arm"]] = ra * _rest_g[_b[side + "Arm"]].basis
	_g[_b[side + "ForeArm"]] = rf * _rest_g[_b[side + "ForeArm"]].basis
	_g[_b[side + "Hand"]] = rh * _rest_g[_b[side + "Hand"]].basis


static func _turn(yaw: float, roll: float, pitch: float) -> Basis:
	return (Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(roll))
		* Basis(Vector3.RIGHT, deg_to_rad(pitch)))
