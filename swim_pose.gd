class_name SwimPose
extends SkeletonModifier3D

const EYE_IN_HEAD =  Vector3(0.0, 0.152, 0.145)
const FADE =  0.3
const SPRING =  5.0
const SPEED_REF =  2.5
const MOVE_FULL =  0.9
const TREAD_HZ =  1.05
const STROKE_HZ =  Vector2(0.42, 0.62)
const BACK_HZ =  0.8
const UP_HZ =  0.75
const STROKE_SOUND =  [0.42, 0.66]
const STROKE_RING =  0.12
const STROKE_RING_EFFORT =  0.18
const LIMP_ARM =  Vector4(30.0, 18.0, 25.0, 0.0)
const LIMP_LEG =  Vector4(12.0, 6.0, 20.0, 25.0)

const BREAST_SURF_ARMS =  [
	[0.0, Vector4(158.0, 12.0, 10.0, 0.0)], 
	[0.2, Vector4(148.0, 42.0, 18.0, 12.0)], 
	[0.38, Vector4(104.0, 40.0, 84.0, 22.0)], 
	[0.54, Vector4(92.0, 12.0, 122.0, 8.0)], 
	[0.74, Vector4(148.0, 9.0, 46.0, 0.0)], 
]
const BREAST_UNDER_ARMS =  [
	[0.0, Vector4(166.0, 9.0, 6.0, 0.0)], 
	[0.18, Vector4(150.0, 46.0, 16.0, 12.0)], 
	[0.34, Vector4(96.0, 52.0, 70.0, 22.0)], 
	[0.48, Vector4(14.0, 16.0, 12.0, 10.0)], 
	[0.64, Vector4(8.0, 12.0, 8.0, 0.0)], 
	[0.82, Vector4(98.0, 8.0, 112.0, 0.0)], 
]
const FROG_LEGS =  [
	[0.0, Vector4(2.0, 4.0, 6.0, 55.0)], 
	[0.36, Vector4(4.0, 5.0, 10.0, 50.0)], 
	[0.56, Vector4(42.0, 16.0, 112.0, 6.0)], 
	[0.68, Vector4(24.0, 38.0, 58.0, 0.0)], 
	[0.8, Vector4(4.0, 7.0, 10.0, 48.0)], 
]
const UP_ARMS =  [
	[0.0, Vector4(150.0, 34.0, 22.0, 0.0)], 
	[0.38, Vector4(24.0, 42.0, 16.0, 12.0)], 
	[0.58, Vector4(34.0, 22.0, 92.0, 0.0)], 
	[0.84, Vector4(128.0, 28.0, 70.0, 0.0)], 
]

var on =  false
var forward =  0.0
var side =  0.0
var up =  0.0
var under =  false
var power =  PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var exit =  -1.0
var stroke_ext =  -1.0
var sounds =  true

var _fade =  0.0
var _w =  PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0])
var _wv =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _body =  Vector3.ZERO
var _body_v =  Vector3.ZERO
var _under_k =  0.0
var _tread_t =  0.0
var _stroke_t =  0.0
var _back_t =  0.0
var _up_t =  0.0
var _n =  0
var _par =  PackedInt32Array()
var _rest_l: Array[Transform3D] = []
var _rest_g: Array[Transform3D] = []
var _b =  {}
var _eye =  Vector3.ZERO
var _g: Array[Basis] = []
var _p: Array[Vector3] = []
var _trunk =  {}
var _limbs =  []
var _limb_bones =  {}


func _process_modification_with_delta(delta: float) -> void :
	if not on and _fade <= 0.0:
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	var dt =  clampf(delta, 0.0, 0.05)
	var was =  _fade
	_fade = move_toward(_fade, 1.0 if on else 0.0, dt / FADE)
	if _fade <= 0.0:
		return
	_advance(dt, was <= 0.0)
	_pose()
	var w =  _fade * _fade * (3.0 - 2.0 * _fade)
	for i in _n:
		var local: Basis = _g[i] if _par[i] < 0 else _g[_par[i]].inverse() * _g[i]
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(
			local.orthonormalized().get_rotation_quaternion(), w))
		if _par[i] < 0:
			skel.set_bone_pose_position(i, skel.get_bone_pose_position(i).lerp(_p[i], w))


func cut() -> void :
	on = false
	_fade = 0.0


func weight() -> float:
	return _fade * _fade * (3.0 - 2.0 * _fade)


func weights() -> PackedFloat32Array:
	var v =  sqrt(forward * forward + side * side + up * up)
	var move =  clampf(v / MOVE_FULL, 0.0, 1.0)
	var inv =  1.0 / maxf(v, 0.001)
	var fwd =  maxf(forward, 0.0) * inv
	var back =  maxf( - forward, 0.0) * inv
	var lat =  absf(side) * inv
	var rise =  maxf(up, 0.0) * inv
	var sink =  maxf( - up, 0.0) * inv
	var breast =  fwd + sink
	var total =  breast + back + lat + rise
	if total <= 0.0:
		return PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0])
	var k =  move / total
	return PackedFloat32Array([1.0 - move, breast * k, back * k, lat * k, rise * k])


func body_target() -> Vector3:
	var flat =  maxf(absf(forward), 0.3)
	var elev =  rad_to_deg(atan2(up, flat))
	var dive =  lerpf(56.0, clampf(90.0 - elev, 0.0, 170.0), _under_k)
	var w =  _w
	var pitch =  w[0] * 10.0 + w[1] * dive + w[2] * -18.0 + w[3] * 26.0 + w[4] * 6.0
	var roll =  w[3] * 24.0 * signf(side)
	var thorax =  (w[1] * -10.0 * (1.0 - _under_k)) + w[0] * 2.0
	return Vector3(pitch, roll, thorax)


func _advance(dt: float, first: bool) -> void :
	_under_k = move_toward(_under_k, 1.0 if under else 0.0, dt * 2.5)
	var want =  weights()
	var k =  SPRING * SPRING
	var c =  2.0 * SPRING
	for i in want.size():
		if first:
			_w[i] = want[i]
			_wv[i] = 0.0
		else:
			_wv[i] += (k * (want[i] - _w[i]) - c * _wv[i]) * dt
			_w[i] = clampf(_w[i] + _wv[i] * dt, 0.0, 1.0)
	var bt =  body_target()
	if exit >= 0.0:
		var e =  clampf(exit, 0.0, 1.0)
		bt = Vector3(lerpf(32.0, 0.0, smoothstep(0.3, 1.0, e)), 0.0, lerpf(6.0, 0.0, e))
	if first:
		_body = bt
		_body_v = Vector3.ZERO
	else:
		_body_v += (k * (bt - _body) - c * _body_v) * dt
		_body += _body_v * dt
	var v =  sqrt(forward * forward + side * side + up * up)
	var effort =  clampf(v / SPEED_REF, 0.0, 1.6)
	var stroke_was =  _stroke_t
	var tread_was =  _tread_t
	_tread_t = fposmod(_tread_t + dt * TREAD_HZ, 1.0)
	if stroke_ext >= 0.0:
		_stroke_t = stroke_ext
	else:
		_stroke_t = fposmod(_stroke_t + dt * lerpf(STROKE_HZ.x, STROKE_HZ.y, clampf(effort - 0.4, 0.0, 1.0)) * maxf(effort, 0.55), 1.0)
	if sounds and on and _fade > 0.5:
		var quiet =  -9.0 * _under_k
		if v > 0.35:
			for at in STROKE_SOUND:
				if _crossed(stroke_was, _stroke_t, at):
					Sfx.play_at(self, "water_stroke", quiet + lerpf(-6.0, 0.0, clampf(effort, 0.0, 1.0)), "step")
					_stroke_ripple(effort)
		elif _crossed(tread_was, _tread_t, 0.5):
			Sfx.play_at(self, "water_stroke", quiet - 15.0, "step", 0.85)
	_back_t = fposmod(_back_t + dt * BACK_HZ * maxf(effort, 0.6), 1.0)
	_up_t = fposmod(_up_t + dt * UP_HZ * maxf(effort, 0.7), 1.0)


func _stroke_ripple(effort: float) -> void :
	if _under_k > 0.5 or Waters.bodies.is_empty() or _n <= 0:
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	for nm in ["LeftHand", "RightHand"]:
		var at =  skel.global_transform * _p[_b[nm]]
		if WaterSim.covers(Waters.body_at(at, 0.3)):
			continue
		Waters.ripple(at, clampf(STROKE_RING + STROKE_RING_EFFORT * effort, 0.0, 0.4))


static func _crossed(a: float, b: float, at: float) -> bool:
	return (a < at and b >= at) or (b < a and (a < at or b >= at))


static func _cyc(keys: Array, t: float) -> Vector4:
	var n =  keys.size()
	t = fposmod(t, 1.0)
	var i =  n - 1
	for j in n:
		if float(keys[j][0]) > t:
			i = j - 1
			break
	var ia =  (i + n) % n
	var ib =  (i + 1) % n
	var ta: float = float(keys[ia][0]) if i >= 0 else float(keys[ia][0]) - 1.0
	var tb: float = float(keys[ib][0]) if i + 1 < n else float(keys[ib][0]) + 1.0
	var h =  tb - ta
	var s =  (t - ta) / h
	var ma =  _tan(keys, ia) * h
	var mb =  _tan(keys, ib) * h
	var s2 =  s * s
	var s3 =  s2 * s
	var a: Vector4 = keys[ia][1]
	var b: Vector4 = keys[ib][1]
	return (2.0 * s3 - 3.0 * s2 + 1.0) * a + (s3 - 2.0 * s2 + s) * ma + (-2.0 * s3 + 3.0 * s2) * b + (s3 - s2) * mb


static func _tan(keys: Array, k: int) -> Vector4:
	var n =  keys.size()
	var ip =  (k - 1 + n) % n
	var inx =  (k + 1) % n
	var tp: float = float(keys[ip][0]) if k > 0 else float(keys[ip][0]) - 1.0
	var tn: float = float(keys[inx][0]) if k < n - 1 else float(keys[inx][0]) + 1.0
	return ((keys[inx][1] as Vector4) - (keys[ip][1] as Vector4)) / (tn - tp)


func _exit_params(side_i: int) -> Array:
	var e =  clampf(exit, 0.0, 1.0)
	var push =  smoothstep(0.1, 0.65, e)
	var arm =  Vector4(lerpf(68.0, -12.0, push), lerpf(26.0, 14.0, push), lerpf(105.0, 6.0, push), lerpf(-30.0, -60.0, push))
	var knee =  smoothstep(0.45, 0.8, e) * (1.0 - smoothstep(0.85, 1.0, e))
	var lead =  knee if side_i == 0 else knee * 0.25
	var leg =  Vector4(lerpf(10.0, 85.0, lead), 8.0, lerpf(25.0, 110.0, lead), 20.0)
	var settle =  smoothstep(0.82, 1.0, e)
	return [arm.lerp(Vector4(8.0, 10.0, 12.0, 0.0), settle), leg.lerp(Vector4(2.0, 3.0, 4.0, 5.0), settle)]


func _limb_params(side_i: int) -> Array:
	if exit >= 0.0:
		return _exit_params(side_i)
	var sgn =  1.0 if side_i == 0 else -1.0
	var tp =  TAU * _tread_t
	var off =  0.0 if side_i == 0 else PI
	var tread_arm =  Vector4(36.0, 40.0 + 16.0 * sin(tp + off * 0.0), 82.0 + 6.0 * sin(tp + 0.7), 22.0 * cos(tp))
	var tread_leg =  Vector4(54.0 + 10.0 * sin(tp + off), 30.0 + 7.0 * sin(tp + off + 1.6), 
		86.0 + 28.0 * sin(tp + off + 1.1), 18.0 + 18.0 * sin(tp + off + 0.4))
	var arm_breast =  _cyc(BREAST_SURF_ARMS, _stroke_t).lerp(_cyc(BREAST_UNDER_ARMS, _stroke_t), _under_k)
	var leg_breast =  _cyc(FROG_LEGS, _stroke_t)
	var bp =  TAU * _back_t
	var back_arm =  Vector4(52.0 + 22.0 * sin(bp), 30.0 + 10.0 * sin(bp + 1.0), 62.0 + 22.0 * sin(bp + 1.2), 18.0 * cos(bp))
	var back_leg =  Vector4(42.0 + 24.0 * sin(bp + off), 10.0, 62.0 + 34.0 * sin(bp + off + 1.0), 30.0)
	var lead =  sgn * signf(side) if absf(side) > 0.01 else 1.0
	var side_arm =  Vector4(70.0 + 50.0 * lead * sin(tp), 55.0 + 20.0 * sin(tp + 0.8), 40.0 + 30.0 * sin(tp + 1.4), 10.0)
	var side_leg =  Vector4(22.0 + 30.0 * sin(tp + off), 8.0, 42.0 + 38.0 * sin(tp + off + 1.0), 35.0)
	var up_arm =  _cyc(UP_ARMS, _up_t)
	var up_leg =  _cyc(FROG_LEGS, fposmod(_up_t + 0.2, 1.0))
	var w =  _w
	var arm =  tread_arm * w[0] + arm_breast * w[1] + back_arm * w[2] + side_arm * w[3] + up_arm * w[4]
	var leg =  tread_leg * w[0] + leg_breast * w[1] + back_leg * w[2] + side_leg * w[3] + up_leg * w[4]
	var total =  w[0] + w[1] + w[2] + w[3] + w[4]
	if total > 0.001:
		arm /= total
		leg /= total
	var pa: float = power[2 + side_i] if power.size() > 2 + side_i else 1.0
	var pl: float = power[side_i] if power.size() > side_i else 1.0
	arm = LIMP_ARM.lerp(arm, clampf(pa, 0.0, 1.0))
	leg = LIMP_LEG.lerp(leg, clampf(pl, 0.0, 1.0))
	return [arm, leg]


func _pose() -> void :
	var rp =  _turn(0.0, _body.y, _body.x)
	var rt =  _turn(0.0, _body.y * 0.4, _body.x + _body.z)
	var qp =  Quaternion(rp)
	var qt =  Quaternion(rt)
	var spine =  Basis(qp.slerp(qt, 0.33))
	var spine1 =  Basis(qp.slerp(qt, 0.67))
	var neck_k =  clampf(0.15 + 0.55 * _under_k * _w[1], 0.0, 0.7)
	var neck =  Basis(Quaternion().slerp(qt, neck_k))
	for i in _n:
		if _par[i] < 0:
			_g[i] = rp * _rest_g[i].basis
		elif _trunk.has(i):
			match _trunk[i]:
				"Spine": _g[i] = spine * _rest_g[i].basis
				"Spine1": _g[i] = spine1 * _rest_g[i].basis
				"Neck", "Head": _g[i] = neck * _rest_g[i].basis
				_: _g[i] = rt * _rest_g[i].basis
		else:
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	for side_i in 2:
		var sgn =  1.0 if side_i == 0 else -1.0
		var chain: Dictionary = _limbs[side_i]
		var lp: Array = _limb_params(side_i)
		var a: Vector4 = lp[0]
		var l: Vector4 = lp[1]
		var ra =  rt * Basis(Vector3.BACK, sgn * deg_to_rad(a.y)) * Basis(Vector3.RIGHT, - deg_to_rad(a.x))
		var rf =  ra * Basis(Vector3.RIGHT, - deg_to_rad(a.z))
		var rh =  rf * Basis(Vector3.RIGHT, - deg_to_rad(a.w))
		var rl =  rp * Basis(Vector3.BACK, sgn * deg_to_rad(l.y)) * Basis(Vector3.RIGHT, - deg_to_rad(l.x))
		var rs =  rl * Basis(Vector3.RIGHT, deg_to_rad(l.z))
		var rfoot =  rs * Basis(Vector3.RIGHT, deg_to_rad(l.w))
		_g[chain["Arm"]] = ra * _rest_g[chain["Arm"]].basis
		_g[chain["ForeArm"]] = rf * _rest_g[chain["ForeArm"]].basis
		_g[chain["Hand"]] = rh * _rest_g[chain["Hand"]].basis
		_g[chain["UpLeg"]] = rl * _rest_g[chain["UpLeg"]].basis
		_g[chain["Leg"]] = rs * _rest_g[chain["Leg"]].basis
		_g[chain["Foot"]] = rfoot * _rest_g[chain["Foot"]].basis
	for i in _n:
		if _par[i] >= 0 and not _trunk.has(i) and not _limb_bones.has(i):
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	for i in _n:
		_p[i] = _rest_g[i].origin if _par[i] < 0 else _p[_par[i]] + _g[_par[i]] * _rest_l[i].origin
	var h: int = _b["Head"]
	var shift =  _eye - (_p[h] + _g[h] * EYE_IN_HEAD)
	for i in _n:
		_p[i] += shift


func _resolve(skel: Skeleton3D) -> void :
	_n = skel.get_bone_count()
	_par.clear()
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
	var h: int = _b["Head"]
	_eye = _rest_g[h].origin + _rest_g[h].basis * EYE_IN_HEAD
	_g.resize(_n)
	_p.resize(_n)
	_trunk = {}
	for nm in ["Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder", "Neck", "Head"]:
		_trunk[_b[nm]] = nm
	_limbs = []
	_limb_bones = {}
	for side_name in ["Left", "Right"]:
		var chain =  {}
		for part in ["Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"]:
			chain[part] = _b[side_name + part]
			_limb_bones[_b[side_name + part]] = true
		_limbs.append(chain)


static func _turn(yaw: float, roll: float, pitch: float) -> Basis:
	return (Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(roll))
		* Basis(Vector3.RIGHT, deg_to_rad(pitch)))
