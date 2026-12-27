class_name SlidePose
extends SkeletonModifier3D

const FADE_IN =  0.22
const FADE_OUT =  0.35
const GROUND =  0.0
const LIFE_SPEED =  8.0
const LIFE_MIN =  0.25
const LEAD =  "Right"
const TUCK =  "Left"
const POSE =  {
	"pitch": -66.0, "roll": -12.0, "yaw": 10.0, 
	"thorax": -54.0, "thorax_roll": -4.0, "thorax_yaw": 12.0, 
	"heel": 0.11, "reach": 0.985, "lead_in": 0.03, "toe": -12.0, 
	"knee_out": 0.34, "knee_fwd": 0.2, "foot_x": -0.12, "foot_fwd": 0.42, "point": 35.0, 
	"hand_back": 0.3, "hand_out": 0.16, "hand_reach": 0.94, "fingers_out": 0.45, 
	"free": [0.08, -0.22, 0.44], "free_pole": [0.6, -0.8, -0.2], 
}
const STAGGER =  [Vector2(0.0, 0.6), Vector2(0.08, 0.85), Vector2(0.18, 1.0), Vector2(0.12, 0.95)]
const SETTLE_AT =  0.2
const SETTLE_W =  0.09
const SETTLE_PITCH =  -7.0
const SETTLE_THORAX =  9.0
const SIT_UP =  0.62
const LEAN_FAST =  1.0
const KNEE_UP =  0.065
const FOOT_UP =  0.1
const ANKLE =  0.075
const PALM =  0.035
const JUDDER =  [Vector3(9.3, 0.55, 0.0), Vector3(12.7, 0.35, 1.3), Vector3(16.1, 0.2, 2.9)]
const SWAY_HZ =  0.85
const SWAY =  1.6
const STEER_ROLL =  11.0
const STEER_YAW =  7.0
const STEER_TAU =  0.18
const BUMP_PITCH =  14.0
const BUMP_HZ =  4.2
const BUMP_TAU =  0.16
const HEEL_CHATTER =  0.012
const LOOK_SHARE =  0.6
const LOOK_MAX =  50.0
enum Group{LEGS, PELVIS, TRUNK, ARMS}
enum Role{CHILD, ROOT, SPINE, SPINE1, THORAX, NECK, HEAD, LIMB}

var on =  false
var speed =  0.0
var steer =  0.0
var look =  0.0
var pose =  POSE.duplicate(true)

var _fade =  0.0
var _t =  0.0
var _n =  0
var _par =  PackedInt32Array()
var _grp =  PackedInt32Array()
var _role =  PackedInt32Array()
var _rest_l: Array[Transform3D] = []
var _rest_g: Array[Transform3D] = []
var _b =  {}
var _g: Array[Basis] = []
var _p: Array[Vector3] = []
var _w =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _boxes =  []
var _bump =  0.0
var _bump_t =  10.0
var _steer =  0.0
var _hand_at =  Vector3.ZERO
var _rp =  Basis.IDENTITY
var _root =  -1


func _process_modification_with_delta(delta: float) -> void :
	if not on and _fade <= 0.0:
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	var dt =  clampf(delta, 0.0, 0.05)
	if on and _fade <= 0.0:
		_t = 0.0
	_fade = move_toward(_fade, 1.0 if on else 0.0, dt / (FADE_IN if on else FADE_OUT))
	if _fade <= 0.0:
		return
	_t += dt
	_bump_t += dt
	_steer = lerpf(_steer, clampf(steer, -1.0, 1.0), 1.0 - exp( - dt / STEER_TAU))
	_pose(_t)
	for k in STAGGER.size():
		var s: Vector2 = STAGGER[k]
		_w[k] = smoothstep(0.0, 1.0, clampf((_fade - s.x) / (s.y - s.x), 0.0, 1.0))
	for i in _n:
		var w =  _w[_grp[i]]
		if w <= 0.0:
			continue
		var local: Basis = _g[i] if _par[i] < 0 else _g[_par[i]].inverse() * _g[i]
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(
			local.orthonormalized().get_rotation_quaternion(), w))
		if _par[i] < 0:
			skel.set_bone_pose_position(i, skel.get_bone_pose_position(i).lerp(_p[i], w))


func bump(climb: float) -> void :
	var k =  clampf(climb / 0.2, 0.0, 1.0)
	if k > _bump_left():
		_bump = k
		_bump_t = 0.0


func _bump_left() -> float:
	return _bump * exp( - _bump_t / BUMP_TAU)


func arm_weight() -> float:
	return _w[Group.ARMS] if _fade > 0.0 else 0.0


func cut() -> void :
	on = false
	_fade = 0.0


func weight() -> float:
	return _fade


func hips_frame() -> Transform3D:
	if _root < 0 or _root >= _p.size():
		return Transform3D.IDENTITY
	return Transform3D(_rp, _p[_root])


func lowest(skel: Skeleton3D) -> Dictionary:
	if _n != skel.get_bone_count():
		_resolve(skel)
	_pose(0.0)
	var out =  {}
	for box in _boxes:
		out[box.part] = _box_low(box)
	var h: int = _b["Head"]
	out["eye"] = (_p[h] + _g[h] * PlayerAvatar.EYE_IN_HEAD).y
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
	_root = -1
	for i in _n:
		if _par[i] < 0:
			_grp.append(Group.PELVIS)
			_role.append(Role.ROOT)
			if _root < 0:
				_root = i
		elif named.has(i):
			_grp.append(int(named[i][0]))
			_role.append(int(named[i][1]))
		else:
			_grp.append(_grp[_par[i]])
			_role.append(Role.CHILD)
	_boxes.clear()
	for part in DollGeometry.PARTS:
		var spec: Dictionary = DollGeometry.PARTS[part]
		var bone =  str(spec.bone).trim_prefix("mixamorig_")
		if not _b.has(bone):
			continue
		var i: int = _b[bone]
		_boxes.append({"part": part, "bone": i, "arm": _grp[i] == Group.ARMS, 
			"local": Transform3D(Basis(spec.bone_basis as Quaternion), spec.bone_offset as Vector3), 
			"half": (spec.size as Vector3) * 0.5})


func _box_low(box: Dictionary) -> float:
	var i: int = box.bone
	var xf =  Transform3D(_g[i], _p[i]) * (box.local as Transform3D)
	var h: Vector3 = box.half
	var low =  INF
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				low = minf(low, (xf * Vector3(h.x * sx, h.y * sy, h.z * sz)).y)
	return low


func _pose(t: float) -> void :
	var a =  clampf(speed / LIFE_SPEED, LIFE_MIN, 1.0)
	var jud =  0.0
	var jud_lag =  0.0
	for j in JUDDER:
		var v: Vector3 = j
		jud += v.y * sin(TAU * v.x * t + v.z)
		jud_lag += v.y * sin(TAU * v.x * (t - 0.035) + v.z)
	jud *= a
	jud_lag *= a
	var sway =  a * SWAY * sin(TAU * SWAY_HZ * t + 2.0)
	var lean =  lerpf(SIT_UP, LEAN_FAST, smoothstep(LIFE_MIN, 1.0, a))
	var hit =  exp( - pow((t - SETTLE_AT) / SETTLE_W, 2.0)) if t > 0.0 else 0.0
	var bump =  _bump_left() * sin(TAU * BUMP_HZ * _bump_t) if _bump_t < 1.0 else 0.0
	var bump_lag =  _bump * exp( - maxf(0.0, _bump_t - 0.06) / BUMP_TAU) * sin(TAU * BUMP_HZ * maxf(0.0, _bump_t - 0.06))\
	if _bump_t < 1.0 else 0.0
	var st =  _steer
	var lk =  clampf(rad_to_deg(look) * LOOK_SHARE, - LOOK_MAX, LOOK_MAX)
	var rp =  _turn(pose.yaw + STEER_YAW * st * 0.5, pose.roll + sway + STEER_ROLL * st * 0.6, 
		pose.pitch * lean + jud + SETTLE_PITCH * hit + BUMP_PITCH * bump)
	_rp = rp
	var rt =  _turn(pose.thorax_yaw + STEER_YAW * st, pose.thorax_roll + sway * 0.6 + STEER_ROLL * st, 
		pose.thorax * lean + jud_lag * 0.7 + SETTLE_THORAX * hit - BUMP_PITCH * 0.8 * bump_lag) * Basis(Vector3.UP, deg_to_rad(lk))
	var qp =  Quaternion(rp)
	var qt =  Quaternion(rt)
	var spine =  Basis(qp.slerp(qt, 0.33))
	var spine1 =  Basis(qp.slerp(qt, 0.67))
	var neck =  Basis(qt.slerp(Quaternion.IDENTITY, 0.5))
	for i in _n:
		match _role[i]:
			Role.ROOT: _g[i] = rp * _rest_g[i].basis
			Role.SPINE: _g[i] = spine * _rest_g[i].basis
			Role.SPINE1: _g[i] = spine1 * _rest_g[i].basis
			Role.THORAX: _g[i] = rt * _rest_g[i].basis
			Role.NECK: _g[i] = neck * _rest_g[i].basis
			Role.HEAD: _g[i] = _rest_g[i].basis
	_chain_positions()
	var pelvis_low =  INF
	for box in _boxes:
		if box.part == "pelvis":
			pelvis_low = _box_low(box)
	var gy =  pelvis_low
	var hip_l: Vector3 = _p[_b[TUCK + "UpLeg"]]
	var hip_r: Vector3 = _p[_b[LEAD + "UpLeg"]]
	var mid =  (hip_l + hip_r) * 0.5
	var lead_len =  _len(LEAD + "UpLeg", LEAD + "Leg") + _len(LEAD + "Leg", LEAD + "Foot")
	var heel: float = gy + float(pose.heel) + ANKLE + a * HEEL_CHATTER * sin(TAU * 7.3 * t + 0.4)
	var lead_side: float = hip_r.x - float(pose.lead_in) * signf(hip_r.x - mid.x)
	var drop: float = hip_r.y - heel
	var lead_fwd =  sqrt(maxf(0.0, pow(lead_len * float(pose.reach), 2.0) - drop * drop - pow(lead_side - hip_r.x, 2.0)))
	var lead_foot =  Vector3(lead_side, heel, hip_r.z + lead_fwd)
	_leg_ik(LEAD, lead_foot, Vector3(0.0, 1.0, 0.25), pose.toe)
	var out =  signf(hip_l.x - mid.x)
	var tuck_foot =  Vector3(mid.x + float(pose.foot_x) * out, gy + FOOT_UP, mid.z + float(pose.foot_fwd))
	var knee_at =  Vector3(hip_l.x + float(pose.knee_out) * out, gy + KNEE_UP, hip_l.z + float(pose.knee_fwd))
	_leg_ik(TUCK, tuck_foot, knee_at - (hip_l + tuck_foot) * 0.5, pose.point)
	_chain_positions()
	var low =  INF
	for box in _boxes:
		if not box.arm:
			low = minf(low, _box_low(box))
	var shift =  Vector3(0.0, GROUND - low, 0.0)
	for i in _n:
		_p[i] += shift
	gy += shift.y
	var sh_l: Vector3 = _p[_b[TUCK + "Arm"]]
	var arm_len =  _len(TUCK + "Arm", TUCK + "ForeArm") + _len(TUCK + "ForeArm", TUCK + "Hand")
	var arm_out =  signf(sh_l.x - mid.x)
	var flat =  Vector2(float(pose.hand_out) * arm_out, - float(pose.hand_back)).normalized()
	var h =  sh_l.y - (gy + PALM)
	var r: float = arm_len * float(pose.hand_reach)
	var flat_d =  sqrt(maxf(0.0, r * r - h * h))
	var hand =  Vector3(sh_l.x + flat.x * flat_d, maxf(gy + PALM, sh_l.y - r), sh_l.z + flat.y * flat_d)
	_hand_at = hand
	var fingers =  Vector3(float(pose.fingers_out) * arm_out, 0.0, -1.0).normalized()
	_arm_ik(TUCK, hand, Vector3(arm_out * 0.5, 0.2, -1.0), fingers, Vector3.DOWN)
	var sh_r: Vector3 = _p[_b[LEAD + "Arm"]]
	var free: Array = pose.free
	var fp: Array = pose.free_pole
	var yb =  Basis(Vector3.UP, deg_to_rad(pose.thorax_yaw + STEER_YAW * st + lk))
	var free_at =  sh_r + yb * Vector3(float(free[0]) * - arm_out, float(free[1]), float(free[2]))\
	+ Vector3(0.0, a * 0.015 * sin(TAU * 1.1 * t), a * 0.02 * sin(TAU * 0.9 * t + 1.0))
	var free_pole =  yb * Vector3(float(fp[0]) * - arm_out, float(fp[1]), float(fp[2]))
	_arm_ik(LEAD, free_at, free_pole, Vector3.ZERO, Vector3.ZERO)
	for i in _n:
		if _role[i] == Role.CHILD:
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	_chain_positions()
	for i in _n:
		_p[i] += shift


func _chain_positions() -> void :
	for i in _n:
		_p[i] = _rest_g[i].origin if _par[i] < 0 else _p[_par[i]] + _g[_par[i]] * _rest_l[i].origin


func _len(from: String, to: String) -> float:
	return _rest_g[_b[to]].origin.distance_to(_rest_g[_b[from]].origin)


static func _frame(d: Vector3, p: Vector3) -> Basis:
	var x =  d.normalized()
	var y =  p - x * p.dot(x)
	if y.length_squared() < 1e-08:
		y = Vector3.UP - x * x.y if absf(x.y) < 0.9 else Vector3.BACK - x * x.z
	y = y.normalized()
	return Basis(x, y, x.cross(y))


func _two_bone(up: int, lo: int, end: int, target: Vector3, pole: Vector3, pole0: Vector3) -> Vector3:
	var root: Vector3 = _p[up]
	var la =  _rest_g[lo].origin.distance_to(_rest_g[up].origin)
	var lb =  _rest_g[end].origin.distance_to(_rest_g[lo].origin)
	var to =  target - root
	var c =  clampf(to.length(), absf(la - lb) + 0.001, la + lb - 0.001)
	var dir =  to.normalized()
	var side =  pole - dir * pole.dot(dir)
	side = side.normalized() if side.length_squared() > 1e-08 else _frame(dir, Vector3.BACK).y
	var cos_a =  clampf((la * la + c * c - lb * lb) / (2.0 * la * c), -1.0, 1.0)
	var ang =  acos(cos_a)
	var d_up =  dir * cos(ang) + side * sin(ang)
	var joint =  root + d_up * la
	var d_lo =  (root + dir * c - joint).normalized()
	var hinge =  d_up.cross(side - d_up * side.dot(d_up)).normalized()
	var p_up =  hinge.cross(d_up)
	var p_lo =  hinge.cross(d_lo)
	var d0_up =  (_rest_g[lo].origin - _rest_g[up].origin).normalized()
	var d0_lo =  (_rest_g[end].origin - _rest_g[lo].origin).normalized()
	var h0 =  d0_up.cross(pole0 - d0_up * pole0.dot(d0_up)).normalized()
	_g[up] = _frame(d_up, p_up) * _frame(d0_up, h0.cross(d0_up)).inverse() * _rest_g[up].basis
	_g[lo] = _frame(d_lo, p_lo) * _frame(d0_lo, h0.cross(d0_lo)).inverse() * _rest_g[lo].basis
	_p[lo] = joint
	_p[end] = joint + d_lo * lb
	return hinge


func _leg_ik(side: String, foot: Vector3, pole: Vector3, ankle: float) -> void :
	var up: int = _b[side + "UpLeg"]
	var lo: int = _b[side + "Leg"]
	var ft: int = _b[side + "Foot"]
	var hinge =  _two_bone(up, lo, ft, foot, pole, Vector3.BACK)
	_g[ft] = Basis(hinge, deg_to_rad(ankle)) * _g[lo] * _rest_l[ft].basis


func _arm_ik(side: String, hand: Vector3, pole: Vector3, fingers: Vector3, palm: Vector3) -> void :
	var up: int = _b[side + "Arm"]
	var lo: int = _b[side + "ForeArm"]
	var hd: int = _b[side + "Hand"]
	_two_bone(up, lo, hd, hand, pole, Vector3.FORWARD)
	if fingers == Vector3.ZERO:
		_g[hd] = _g[lo] * _rest_l[hd].basis
		return
	var d0 =  (_rest_g[lo].origin - _rest_g[up].origin).normalized()
	_g[hd] = _frame(fingers, palm) * _frame(d0, Vector3.DOWN).inverse() * _rest_g[hd].basis


static func _turn(yaw: float, roll: float, pitch: float) -> Basis:
	return (Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(roll))
		* Basis(Vector3.RIGHT, deg_to_rad(pitch)))
