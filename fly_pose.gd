class_name FlyPose
extends SkeletonModifier3D

const EYE_IN_HEAD =  Vector3(0.0, 0.152, 0.145)
const SWAY_PERIOD =  2.8
const SPRING =  6.5
const FADE =  0.35
const POSES =  {
	"hover": {
		"pitch": 4.0, "roll": 0.0, "yaw": 0.0, 
		"thorax": 2.0, "thorax_roll": 0.0, "thorax_yaw": 0.0, "sway": 1.0, 
		"legs": [Vector4(10.0, 3.0, 18.0, 5.0), Vector4(28.0, 4.0, 50.0, 8.0)], 
		"arms": [Vector4(8.0, 14.0, 22.0, 6.0), Vector4(6.0, 12.0, 26.0, 6.0)], 
	}, 
	"forward": {
		"pitch": 50.0, "roll": 0.0, "yaw": 0.0, 
		"thorax": 18.0, "thorax_roll": 0.0, "thorax_yaw": 0.0, "sway": 0.6, 
		"legs": [Vector4(-6.0, 4.0, 12.0, 40.0), Vector4(2.0, 3.0, 32.0, 35.0)], 
		"arms": [Vector4(-28.0, 18.0, 12.0, 10.0), Vector4(-26.0, 16.0, 16.0, 10.0)], 
	}, 
	"fast": {
		"pitch": 76.0, "roll": 0.0, "yaw": 0.0, 
		"thorax": 32.0, "thorax_roll": 0.0, "thorax_yaw": 0.0, "sway": 0.35, 
		"legs": [Vector4(-8.0, 2.0, 4.0, 55.0), Vector4(-4.0, 2.0, 14.0, 50.0)], 
		"arms": [Vector4(-40.0, 10.0, 6.0, 14.0), Vector4(-38.0, 10.0, 8.0, 14.0)], 
	}, 
	"back": {
		"pitch": -16.0, "roll": 0.0, "yaw": 0.0, 
		"thorax": -6.0, "thorax_roll": 0.0, "thorax_yaw": 0.0, "sway": 0.8, 
		"legs": [Vector4(30.0, 6.0, 40.0, 10.0), Vector4(42.0, 6.0, 58.0, 10.0)], 
		"arms": [Vector4(30.0, 30.0, 35.0, 8.0), Vector4(28.0, 28.0, 40.0, 8.0)], 
	}, 
	"right": {
		"pitch": 6.0, "roll": 20.0, "yaw": -6.0, 
		"thorax": 3.0, "thorax_roll": 8.0, "thorax_yaw": -3.0, "sway": 0.7, 
		"legs": [Vector4(6.0, 14.0, 22.0, 15.0), Vector4(14.0, -2.0, 38.0, 12.0)], 
		"arms": [Vector4(4.0, 40.0, 25.0, 8.0), Vector4(10.0, 22.0, 30.0, 8.0)], 
	}, 
	"up": {
		"pitch": -4.0, "roll": 0.0, "yaw": 0.0, 
		"thorax": -4.0, "thorax_roll": 0.0, "thorax_yaw": 0.0, "sway": 0.5, 
		"legs": [Vector4(0.0, 1.0, 4.0, 45.0), Vector4(2.0, 1.0, 10.0, 42.0)], 
		"arms": [Vector4(-12.0, 6.0, 8.0, 10.0), Vector4(-12.0, 6.0, 10.0, 10.0)], 
	}, 
	"down": {
		"pitch": 8.0, "roll": 0.0, "yaw": 0.0, 
		"thorax": 6.0, "thorax_roll": 0.0, "thorax_yaw": 0.0, "sway": 0.7, 
		"legs": [Vector4(30.0, 7.0, 55.0, 10.0), Vector4(42.0, 7.0, 75.0, 10.0)], 
		"arms": [Vector4(5.0, 55.0, 25.0, 6.0), Vector4(5.0, 52.0, 28.0, 6.0)], 
	}, 
}
const MOVES =  ["forward", "fast", "back", "right", "left", "up", "down"]
const SWAY_PITCH =  2.5
const SWAY_ROLL =  1.8
const SWAY_THORAX =  1.2
const SWAY_LAG =  0.6
const SWAY_LEG =  4.0
const SWAY_KNEE =  6.0
const SWAY_FOOT =  4.0
const SWAY_ARM =  3.0
const SWAY_ELBOW =  5.0

var on =  false
var forward =  0.0
var side =  0.0
var up =  0.0

var _fade =  0.0
var _x =  PackedFloat32Array()
var _v =  PackedFloat32Array()
var _phase =  0.0
var _poses =  {}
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
	var want =  target()
	if was <= 0.0:
		_x = want
		_v.fill(0.0)
	else:
		_step(want, dt)
	_phase = fposmod(_phase + dt * TAU / SWAY_PERIOD, TAU)
	_pose(_x, _phase)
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


func snap() -> void :
	var skel =  get_skeleton()
	if skel == null:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	_fade = 1.0 if on else 0.0
	_x = target()
	_v.fill(0.0)


func hover_clip(skel: Skeleton3D, prefix: String) -> Animation:
	if _n != skel.get_bone_count():
		_resolve(skel)
	var x =  (_poses["hover"] as PackedFloat32Array).duplicate()
	x[6] = 0.0
	_pose(x, 0.0)
	var anim =  Animation.new()
	anim.length = 0.5
	anim.loop_mode = Animation.LOOP_LINEAR
	for i in _n:
		var tr =  anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, prefix + skel.get_bone_name(i))
		var local: Basis = _g[i] if _par[i] < 0 else _g[_par[i]].inverse() * _g[i]
		anim.rotation_track_insert_key(tr, 0.0, local.orthonormalized().get_rotation_quaternion())
		if _par[i] < 0:
			var tp =  anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(tp, prefix + skel.get_bone_name(i))
			anim.position_track_insert_key(tp, 0.0, _p[i])
	anim.set_meta("root_speed", 0.0)
	return anim


func target() -> PackedFloat32Array:
	var full: float = Player.FLY_SPEED
	var go =  clampf(forward / full, 0.0, 1.0)
	var fast =  clampf((forward - full) / (Player.FLY_RUN - full), 0.0, 1.0)
	var w =  PackedFloat32Array([
		go * (1.0 - fast), go * fast, clampf( - forward / full, 0.0, 1.0), 
		clampf(side / full, 0.0, 1.0), clampf( - side / full, 0.0, 1.0), 
		clampf(up / full, 0.0, 1.0), clampf( - up / full, 0.0, 1.0), 
	])
	var total =  0.0
	for k in w:
		total += k
	var scale =  1.0 / total if total > 1.0 else 1.0
	var hover: PackedFloat32Array = _poses["hover"]
	var out =  hover.duplicate()
	for m in MOVES.size():
		var wm =  w[m] * scale
		if wm <= 0.0:
			continue
		var pm: PackedFloat32Array = _poses[MOVES[m]]
		for i in out.size():
			out[i] += (pm[i] - hover[i]) * wm
	return out


func _step(want: PackedFloat32Array, dt: float) -> void :
	var k =  SPRING * SPRING
	var c =  2.0 * SPRING
	for i in _x.size():
		_v[i] += (k * (want[i] - _x[i]) - c * _v[i]) * dt
		_x[i] += _v[i] * dt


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
	_poses.clear()
	for nm in POSES:
		_poses[nm] = _flat(POSES[nm])
	var right: Dictionary = (POSES["right"] as Dictionary).duplicate(true)
	for k in ["roll", "yaw", "thorax_roll", "thorax_yaw"]:
		right[k] = - float(right[k])
	right.legs = [right.legs[1], right.legs[0]]
	right.arms = [right.arms[1], right.arms[0]]
	_poses["left"] = _flat(right)
	_x = (_poses["hover"] as PackedFloat32Array).duplicate()
	_v.resize(_x.size())
	_v.fill(0.0)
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


static func _flat(s: Dictionary) -> PackedFloat32Array:
	var out =  PackedFloat32Array([s.pitch, s.roll, s.yaw, s.thorax, s.thorax_roll, s.thorax_yaw, s.sway])
	for v in s.legs + s.arms:
		out.append_array(PackedFloat32Array([v.x, v.y, v.z, v.w]))
	return out


func _pose(x: PackedFloat32Array, w: float) -> void :
	var amp =  x[6]
	var rp =  _turn(x[2], x[1] + amp * SWAY_ROLL * cos(w), x[0] + amp * SWAY_PITCH * sin(w))
	var rt =  _turn(x[5], x[4] + amp * SWAY_THORAX * 0.6 * cos(w - SWAY_LAG), 
		x[3] + amp * SWAY_THORAX * sin(w - SWAY_LAG))
	var qp =  Quaternion(rp)
	var qt =  Quaternion(rt)
	var spine =  Basis(qp.slerp(qt, 0.33))
	var spine1 =  Basis(qp.slerp(qt, 0.67))
	for i in _n:
		if _par[i] < 0:
			_g[i] = rp * _rest_g[i].basis
		elif _trunk.has(i):
			match _trunk[i]:
				"Spine": _g[i] = spine * _rest_g[i].basis
				"Spine1": _g[i] = spine1 * _rest_g[i].basis
				"Neck", "Head": _g[i] = _rest_g[i].basis
				_: _g[i] = rt * _rest_g[i].basis
		else:
			_g[i] = _g[_par[i]] * _rest_l[i].basis
	for side in 2:
		var sgn =  1.0 if side == 0 else -1.0
		var chain: Dictionary = _limbs[side]
		var l =  Vector4(x[7 + side * 4], x[8 + side * 4], x[9 + side * 4], x[10 + side * 4])
		var a =  Vector4(x[15 + side * 4], x[16 + side * 4], x[17 + side * 4], x[18 + side * 4])
		a.y += amp * SWAY_ARM * sin(w + 1.0)
		a.z += amp * SWAY_ELBOW * sin(w + 1.4 + side * PI)
		var ra =  rt * Basis(Vector3.BACK, sgn * deg_to_rad(a.y)) * Basis(Vector3.RIGHT, - deg_to_rad(a.x))
		var rf =  ra * Basis(Vector3.RIGHT, - deg_to_rad(a.z))
		var rh =  rf * Basis(Vector3.RIGHT, - deg_to_rad(a.w))
		l.x += amp * SWAY_LEG * sgn * sin(w)
		l.z += amp * SWAY_KNEE * sgn * sin(w - 0.5)
		l.w += amp * SWAY_FOOT * sin(w + 0.8 + side * PI)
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


static func _turn(yaw: float, roll: float, pitch: float) -> Basis:
	return (Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(roll))
		* Basis(Vector3.RIGHT, deg_to_rad(pitch)))
