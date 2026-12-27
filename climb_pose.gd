class_name ClimbPose
extends SkeletonModifier3D

const FADE_IN =  0.18
const FADE_OUT =  0.35
const ABORT_OUT =  0.2
const WALL_TOE =  -55.0
const POINT =  18.0
const SHRUG =  16.0
const FINGERS_OUT =  0.15
const REACH_LIFT =  0.12
const REACH_OUT =  0.12
const REACH_TAKE =  0.3
const LOOK_DOWN =  58.0
const LOOK_UP =  55.0
const LOOK_REL =  65.0
const LOOK_YAW =  45.0
const NECK_SHARE =  0.45
const LOOK_AHEAD =  0.25
const WALL_GAP =  0.16
const PUSH_MAX =  0.35
const HEAD_SHARE =  0.85
const ARMED_SHARE =  0.3
const EYE_IN_HEAD =  Vector3(0.0, 0.152, 0.145)
enum Group{LEGS, PELVIS, TRUNK, ARM_L, ARM_R}
enum Role{CHILD, ROOT, SPINE, SPINE1, THORAX, CLAV_L, CLAV_R, NECK, HEAD, LIMB}

var on =  false
var motion: ClimbMotion
var frame =  Transform3D.IDENTITY
var t =  0.0
var t_prev =  0.0
var smooth =  true
var fade_out =  FADE_OUT
var set_tick =  -1
var _hand_in: Array[Vector3] = [Vector3.INF, Vector3.INF]

var _fade =  0.0
var _n =  0
var _par =  PackedInt32Array()
var _grp =  PackedInt32Array()
var _role =  PackedInt32Array()
var _rest_l: Array[Transform3D] = []
var _rest_g: Array[Transform3D] = []
var _b =  {}
var _g: Array[Basis] = []
var _p: Array[Vector3] = []
var _gw =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _root =  -1


func begin(m: ClimbMotion, f: Transform3D, at: float) -> void :
	motion = m
	frame = f
	t = at
	t_prev = at
	on = true
	fade_out = FADE_OUT


func finish(out_time: float = FADE_OUT) -> void :
	on = false
	fade_out = maxf(out_time, 0.01)


func cut() -> void :
	on = false
	_fade = 0.0


func weight() -> float:
	return _fade


func _process_modification_with_delta(delta: float) -> void :
	if motion == null or ( not on and _fade <= 0.0):
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	var dt =  clampf(delta, 0.0, 0.05)
	_fade = move_toward(_fade, 1.0 if on else 0.0, dt / (FADE_IN if on else fade_out))
	if _fade <= 0.0:
		return
	var tt =  t
	if smooth and Engine.get_physics_frames() == set_tick:
		tt = lerpf(t_prev, t, Engine.get_physics_interpolation_fraction())
	var m =  skel.global_transform.affine_inverse() * frame
	var eye_in =  Vector3.INF
	if _b.has("Head"):
		var gp =  skel.get_bone_global_pose(int(_b["Head"]))
		eye_in = gp.origin + gp.basis.orthonormalized() * EYE_IN_HEAD
	var mi =  m.affine_inverse()
	for side in 2:
		var nm =  "LeftHand" if side == 0 else "RightHand"
		_hand_in[side] = mi * skel.get_bone_global_pose(int(_b[nm])).origin if _b.has(nm) else Vector3.INF
	_pose(tt, m)
	var base =  smoothstep(0.0, 1.0, _fade)
	_gw[Group.LEGS] = base
	_gw[Group.PELVIS] = base
	_gw[Group.TRUNK] = base
	for i in _n:
		var w =  _gw[_grp[i]]
		if w <= 0.0:
			continue
		var local: Basis = _g[i] if _par[i] < 0 else _g[_par[i]].inverse() * _g[i]
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(
			local.orthonormalized().get_rotation_quaternion(), w))
		if _par[i] < 0:
			skel.set_bone_pose_position(i, skel.get_bone_pose_position(i).lerp(_p[i], w))
	_keep_off_wall(skel, m, eye_in, base)


func _keep_off_wall(skel: Skeleton3D, m: Transform3D, eye_in: Vector3, w: float) -> void :
	if eye_in == Vector3.INF or _root < 0 or w >= 1.0:
		return
	var hb: int = _b["Head"]
	var mine =  _p[hb] + _g[hb] * EYE_IN_HEAD
	var eye =  m.affine_inverse() * eye_in.lerp(mine, w)
	var push =  minf(maxf(0.0, eye.z - motion.lean * minf(eye.y, 0.0) + WALL_GAP), PUSH_MAX) * (1.0 - smoothstep(-0.02, 0.1, eye.y))
	if push > 0.0:
		skel.set_bone_pose_position(_root, skel.get_bone_pose_position(_root) - m.basis.orthonormalized().z * push)


func _pose(t_now: float, m: Transform3D) -> void :
	var mo =  motion
	var r =  m.basis.orthonormalized()
	var hp =  mo.hips(t_now)
	var pr =  mo.pelvis(t_now)
	var tr =  mo.thorax(t_now)
	var rp =  r * _turn(pr.z, pr.y, pr.x)
	var rt =  r * _turn(tr.z, tr.y, tr.x)
	var qp =  Quaternion(rp.orthonormalized())
	var qt =  Quaternion(rt.orthonormalized())
	var spine =  Basis(qp.slerp(qt, 0.33))
	var spine1 =  Basis(qp.slerp(qt, 0.67))
	var neck =  Basis(qt.slerp(Quaternion(r), 0.4))
	var sh =  deg_to_rad(mo.shrug(t_now) * SHRUG)
	for i in _n:
		match _role[i]:
			Role.ROOT: _g[i] = rp * _rest_g[i].basis
			Role.SPINE: _g[i] = spine * _rest_g[i].basis
			Role.SPINE1: _g[i] = spine1 * _rest_g[i].basis
			Role.THORAX: _g[i] = rt * _rest_g[i].basis
			Role.CLAV_L: _g[i] = rt * Basis(Vector3.BACK, sh) * _rest_g[i].basis
			Role.CLAV_R: _g[i] = rt * Basis(Vector3.BACK, - sh) * _rest_g[i].basis
			Role.NECK, Role.HEAD: _g[i] = neck * _rest_g[i].basis
	for i in _n:
		if _role[i] == Role.CHILD or _role[i] == Role.LIMB:
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	_chain(m * hp)
	_head(t_now, m, r, rt, tr.x)
	if _b.has("Head"):
		var hb: int = _b["Head"]
		var eye =  m.affine_inverse() * (_p[hb] + _g[hb] * EYE_IN_HEAD)
		var push =  minf(maxf(0.0, eye.z - mo.lean * minf(eye.y, 0.0) + WALL_GAP), PUSH_MAX) * (1.0 - smoothstep(-0.02, 0.1, eye.y))
		if push > 0.0:
			hp.z -= push
			_chain(m * hp)
	for side in 2:
		var nm =  "Left" if side == 0 else "Right"
		var f: Array = mo.foot(side, t_now)
		var kind =  int(f[1])
		var next =  int(f[3])
		var up: int = _b[nm + "UpLeg"]
		var lo: int = _b[nm + "Leg"]
		var ft: int = _b[nm + "Foot"]
		var hinge =  _two_bone(up, lo, ft, m * (f[0] as Vector3), r * mo.knee_pole(side, t_now, kind, next), Vector3.BACK)
		var natural =  Basis(hinge, deg_to_rad(POINT)) * _g[lo] * _rest_l[ft].basis
		var k =  1.0
		var contact =  kind
		if kind == ClimbMotion.Foot.SWING:
			contact = next
			k = smoothstep(0.55, 1.0, float(f[2]))
		if contact == ClimbMotion.Foot.FREE or contact == ClimbMotion.Foot.SWING or contact == ClimbMotion.Foot.AIR:
			k = 0.0
		var want =  natural
		match contact:
			ClimbMotion.Foot.GROUND, ClimbMotion.Foot.TOP:
				want = r * _rest_g[ft].basis
			ClimbMotion.Foot.WALL:
				want = r * Basis(Vector3.RIGHT, deg_to_rad(WALL_TOE)) * _rest_g[ft].basis
		_g[ft] = natural.slerp(want, k) if k < 1.0 else want
	for side in 2:
		var nm =  "Left" if side == 0 else "Right"
		var hd: Array = mo.hand(side, t_now)
		var w =  float(hd[1])
		var target: Vector3 = hd[0]
		var ik_w =  w
		if int(hd[4]) == 1 and _hand_in[side] != Vector3.INF:
			var a =  _hand_in[side]
			var plant: Vector3 = hd[5]
			var c =  Vector3(lerpf(a.x, plant.x, 0.5), maxf(plant.y, a.y) + REACH_LIFT, minf(minf(a.z, plant.z) - REACH_OUT, - REACH_OUT))
			var e =  w
			var q =  1.0 - e
			target = q * q * a + 2.0 * e * q * c + e * e * plant
			ik_w = smoothstep(0.0, REACH_TAKE, e)
		_gw[Group.ARM_L + side] = ik_w * smoothstep(0.0, 1.0, _fade)
		if ik_w <= 0.0:
			continue
		var up: int = _b[nm + "Arm"]
		var lo: int = _b[nm + "ForeArm"]
		var hd_i: int = _b[nm + "Hand"]
		_two_bone(up, lo, hd_i, m * target, r * (hd[2] as Vector3), Vector3.FORWARD)
		var sx =  1.0 if side == 0 else -1.0
		var d0 =  (_rest_g[lo].origin - _rest_g[up].origin).normalized()
		var fingers =  r * Vector3(sx * FINGERS_OUT, 0.0, 1.0).normalized()
		var planted =  _frame(fingers, r * Vector3.DOWN) * _frame(d0, Vector3.DOWN).inverse() * _rest_g[hd_i].basis
		var follow =  _g[lo] * _rest_l[hd_i].basis
		_g[hd_i] = follow.slerp(planted, smoothstep(0.0, 1.0, w))
	for i in _n:
		if _role[i] == Role.CHILD:
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	_chain(m * hp)


func _head(t_now: float, m: Transform3D, r: Basis, rt: Basis, thorax_pitch: float) -> void :
	if not _b.has("Head") or not _b.has("Neck"):
		return
	var h: int = _b["Head"]
	var nk: int = _b["Neck"]
	var eye =  m.affine_inverse() * (_p[h] + _g[h] * EYE_IN_HEAD)
	var lk: Array = motion.look(t_now)
	var pa =  _aim(lk[0] as Vector3, eye, thorax_pitch)
	var pb =  _aim(lk[1] as Vector3, eye, thorax_pitch)
	var e =  float(lk[2])
	var pitch =  lerpf(pa.x, pb.x, e)
	var yaw =  lerpf(pa.y, pb.y, e)
	var want =  Quaternion((r * _turn(yaw, 0.0, pitch)).orthonormalized())
	var qt =  Quaternion(rt.orthonormalized())
	_g[nk] = Basis(qt.slerp(want, NECK_SHARE)) * _rest_g[nk].basis
	_g[h] = Basis(want) * _rest_g[h].basis
	for i in _n:
		if _role[i] == Role.CHILD and (_par[i] == h or _par[i] == nk):
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	_chain(_p[_root])


func _aim(target: Vector3, eye: Vector3, thorax_pitch: float) -> Vector2:
	var d =  target - eye
	d.z = maxf(d.z, LOOK_AHEAD)
	var flat =  Vector2(d.x, d.z).length()
	var pitch =  clampf(rad_to_deg(atan2( - d.y, maxf(flat, 0.01))), - LOOK_UP, LOOK_DOWN)
	pitch = clampf(pitch, thorax_pitch - LOOK_REL, thorax_pitch + LOOK_REL)
	return Vector2(pitch, clampf(rad_to_deg(atan2(d.x, d.z)), - LOOK_YAW, LOOK_YAW))


func head_keep() -> float:
	if motion == null:
		return 1.0
	var share =  HEAD_SHARE if motion.hands_on or motion.free_hands else ARMED_SHARE
	return 1.0 - share * smoothstep(0.0, 1.0, _fade)


func _chain(root_at: Vector3) -> void :
	for i in _n:
		if _par[i] < 0:
			_p[i] = root_at if i == _root else _rest_g[i].origin
		else:
			_p[i] = _p[_par[i]] + _g[_par[i]] * _rest_l[i].origin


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
		var rr =  skel.get_bone_rest(i)
		_rest_l.append(Transform3D(rr.basis.orthonormalized(), rr.origin))
		_b[skel.get_bone_name(i).trim_prefix("mixamorig_")] = i
	for i in _n:
		_rest_g.append(_rest_g[_par[i]] * _rest_l[i] if _par[i] >= 0 else _rest_l[i])
	_g.resize(_n)
	_p.resize(_n)
	var named =  {}
	var roles =  {"Spine": Role.SPINE, "Spine1": Role.SPINE1, "Spine2": Role.THORAX, "LeftShoulder": Role.CLAV_L, 
		"RightShoulder": Role.CLAV_R, "Neck": Role.NECK, "Head": Role.HEAD}
	for nm in roles:
		if _b.has(nm):
			named[_b[nm]] = [Group.TRUNK, roles[nm]]
	for side in ["Left", "Right"]:
		for part in ["UpLeg", "Leg", "Foot"]:
			named[_b[side + part]] = [Group.LEGS, Role.LIMB]
		var arm =  Group.ARM_L if side == "Left" else Group.ARM_R
		for part in ["Arm", "ForeArm", "Hand"]:
			named[_b[side + part]] = [arm, Role.LIMB]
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
	var dir =  to.normalized() if to.length_squared() > 1e-10 else Vector3.DOWN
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


static func _turn(yaw: float, roll: float, pitch: float) -> Basis:
	return (Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(roll))
		* Basis(Vector3.RIGHT, deg_to_rad(pitch)))
