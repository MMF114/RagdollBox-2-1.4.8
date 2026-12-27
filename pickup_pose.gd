class_name PickupPose
extends SkeletonModifier3D

const CHAIN =  ["Hips", "Spine", "Spine1", "Spine2"]
const BEND =  [0.6, 0.16, 0.13, 0.11]
const SIDE =  [0.16, 0.28, 0.28, 0.28]
const TWIST =  [0.16, 0.28, 0.28, 0.28]
const LEGS =  [["RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"], ["LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase"]]
const ARMS =  [["RightShoulder", "RightArm"], ["LeftShoulder", "LeftArm"]]
const BEND_HIGH =  0.75
const BEND_LOW =  1.58
const BEND_FAR =  1.25
const FAR_FROM =  0.5
const FAR_SPAN =  0.5
const FAR_SHIFT =  0.2
const STEP_FAR =  0.2
const DROP_HIGH =  0.03
const DROP_LOW =  0.5
const DROP_POW =  1.2
const HIP_MIN =  0.38
const TWIST_K =  0.34
const SIDE_K =  0.24
const TURN_MAX =  0.35
const BEAR_FROM =  0.1
const BEAR_FULL =  0.25
const BACK_PER_BEND =  0.11
const BACK_PER_DROP =  0.1
const LOW_TOP =  0.95
const STEP_FROM =  0.3
const STEP_FULL =  0.75
const STEP_FRONT =  0.15
const STEP_BACK =  0.2
const STEP_WIDE =  0.03
const STEP_LIFT =  0.05
const HEEL =  deg_to_rad(42.0)
const HEEL_FRONT =  deg_to_rad(6.0)
const KNEE_OUT =  0.22
const ARM_HANG =  0.8
const SOLVE_STEPS =  8
const EFFORT_TAU =  0.07
const GOAL_TAU =  0.06
const STRETCH =  0.97
const SQUAT_PITCH =  0.5

var target =  Vector3.ZERO
var weight =  0.0
var arm =  1
var reach =  0.5
var stance =  0.0
var limit =  1.0
var need =  0.0
var effort =  0.0
var short =  0.0
var free_arms: Array[float] = [0.0, 0.0]
var both =  false

var _fresh =  true
var _goal =  Vector3.ZERO
var _n =  -1
var _b =  {}
var _par =  {}


func begin() -> void :
	_fresh = true
	effort = 0.0
	need = 0.0
	short = 0.0
	active = true


func end() -> void :
	weight = 0.0
	stance = 0.0
	effort = 0.0
	both = false
	active = false


func _resolve(skel: Skeleton3D) -> void :
	_n = skel.get_bone_count()
	_b.clear()
	_par.clear()
	for i in _n:
		_b[skel.get_bone_name(i).trim_prefix("mixamorig_")] = i
		_par[i] = skel.get_bone_parent(i)


func _read(skel: Skeleton3D) -> Dictionary:
	var g =  {}
	for nm: String in CHAIN:
		g[nm] = skel.get_bone_global_pose(int(_b[nm]))
	for leg in LEGS:
		for nm: String in leg:
			g[nm] = skel.get_bone_global_pose(int(_b[nm]))
	for a in ARMS:
		for nm: String in a:
			g[nm] = skel.get_bone_global_pose(int(_b[nm]))
	var hips_parent: int = _par[int(_b["Hips"])]
	g["_root"] = skel.get_bone_global_pose(hips_parent) if hips_parent >= 0 else Transform3D.IDENTITY
	return g


func _process_modification_with_delta(delta: float) -> void :
	var skel =  get_skeleton()
	if skel == null or weight <= 0.0:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	var u =  maxf(skel.global_transform.basis.get_scale().y, 0.0001)
	var g =  _read(skel)
	var seen =  skel.global_transform.affine_inverse() * target
	_goal = seen if _fresh else _goal.lerp(seen, 1.0 - exp( - clampf(delta, 0.0, 0.1) / GOAL_TAU))
	var goal =  _goal
	_solve_effort(g, goal, u)
	if _fresh:
		_fresh = false
		effort = need
	else:
		effort = lerpf(effort, need, 1.0 - exp( - clampf(delta, 0.0, 0.1) / EFFORT_TAU))
	var e =  effort * weight
	if e <= 0.0001:
		return
	_apply(skel, g, _params(g, goal, u, e), u)


func _params(g: Dictionary, goal: Vector3, u: float, e: float) -> Dictionary:
	var hips: Transform3D = g["Hips"]
	var ty =  goal.y * u
	var low =  clampf(1.0 - ty / LOW_TOP, 0.0, 1.0)
	var s =  0.0 if both else (1.0 if arm == 1 else -1.0)
	var flat =  Vector2(goal.x - hips.origin.x, goal.z - hips.origin.z)
	var far =  clampf((flat.length() * u - FAR_FROM) / FAR_SPAN, 0.0, 1.0)
	var bend =  e * lerpf(lerpf(BEND_HIGH, BEND_FAR, far), BEND_LOW, low)
	var room =  maxf(0.0, hips.origin.y * u - HIP_MIN)
	var drop =  minf(pow(e, DROP_POW) * lerpf(DROP_HIGH, DROP_LOW, low), room)
	var bearing =  0.0
	if flat.length() * u > BEAR_FROM:
		bearing = clampf(atan2(flat.x, flat.y), - TURN_MAX, TURN_MAX) * smoothstep(BEAR_FROM, BEAR_FULL, flat.length() * u)
	return {
		"bend": bend, "drop": drop / u, "low": low, 
		"twist": e * (bearing - TWIST_K * s), 
		"side": - e * SIDE_K * low * s, 
		"back": ((BACK_PER_BEND * sin(bend) + BACK_PER_DROP * drop) * (1.0 - far) - FAR_SHIFT * far * e) / u, 
		"e": e, "far": far, 
	}


func _chain(g: Dictionary, p: Dictionary) -> Dictionary:
	var out =  {}
	var hips: Transform3D = g["Hips"]
	var acc =  Basis.IDENTITY
	var prev_raw =  hips.origin
	var prev_new =  hips.origin + Vector3(0.0, - float(p.drop), - float(p.back))
	var prev_acc =  Basis.IDENTITY
	for k in CHAIN.size():
		var raw: Transform3D = g[CHAIN[k]]
		var l =  Basis(Vector3.UP, float(p.twist) * TWIST[k]) * Basis(Vector3.BACK, float(p.side) * SIDE[k])\
		* Basis(Vector3.RIGHT, float(p.bend) * BEND[k])
		var at =  prev_new if k == 0 else prev_new + prev_acc * (raw.origin - prev_raw)
		acc = acc * l
		out[CHAIN[k]] = Transform3D(acc * raw.basis.orthonormalized(), at)
		prev_raw = raw.origin
		prev_new = at
		prev_acc = acc
	out["_acc"] = acc
	out["_top"] = prev_new
	out["_top_raw"] = prev_raw
	return out


func _shoulder(g: Dictionary, p: Dictionary) -> Vector3:
	var c =  _chain(g, p)
	var up: Transform3D = g[ARMS[arm][1]]
	var at =  up.origin
	if both:
		at = ((g[ARMS[0][1]] as Transform3D).origin + (g[ARMS[1][1]] as Transform3D).origin) * 0.5
	return (c["_top"] as Vector3) + (c["_acc"] as Basis) * (at - (c["_top_raw"] as Vector3))


func _solve_effort(g: Dictionary, goal: Vector3, u: float) -> void :
	var r =  reach * STRETCH / u
	if _shoulder(g, _params(g, goal, u, 0.0)).distance_to(goal) <= r:
		need = 0.0
		short = 0.0
		return
	var far =  _shoulder(g, _params(g, goal, u, limit)).distance_to(goal)
	if far > r:
		need = limit
		short = (far - r) * u
		return
	short = 0.0
	var lo =  0.0
	var hi =  limit
	for i in SOLVE_STEPS:
		var mid =  (lo + hi) * 0.5
		if _shoulder(g, _params(g, goal, u, mid)).distance_to(goal) > r:
			lo = mid
		else:
			hi = mid
	need = hi


func _apply(skel: Skeleton3D, g: Dictionary, p: Dictionary, u: float) -> void :
	var out =  _chain(g, p)
	var hips_raw: Transform3D = g["Hips"]
	var hips: Transform3D = out["Hips"]
	var hip_acc =  hips.basis * hips_raw.basis.orthonormalized().inverse()
	var s =  1.0 if arm == 1 else -1.0
	var lunge =  maxf(float(p.low), float(p.far))
	var split =  stance * smoothstep(STEP_FROM, STEP_FULL, float(p.e) * lerpf(0.6, 1.0, lunge)) * lunge
	for i in 2:
		var leg: Array = LEGS[i]
		var up: Transform3D = g[leg[0]]
		var kn: Transform3D = g[leg[1]]
		var ft: Transform3D = g[leg[2]]
		var toe: Transform3D = g[leg[3]]
		var rear =  i == arm
		var own =  clampf(split * 2.0 - (1.0 if rear else 0.0), 0.0, 1.0)
		var out_x =  1.0 if i == 1 else -1.0
		var shift =  Vector3(out_x * STEP_WIDE, 0.0, - STEP_BACK if rear else STEP_FRONT + STEP_FAR * float(p.far)) * (own / u)
		shift.y = 4.0 * own * (1.0 - own) * STEP_LIFT / u
		var heel =  (HEEL if rear else HEEL_FRONT) * own
		var ball =  toe.origin + shift
		var roll =  Basis(Vector3.RIGHT, heel)
		var foot =  ball + roll * (ft.origin - toe.origin)
		var h =  hips.origin + hip_acc * (up.origin - hips_raw.origin)
		var l1 =  up.origin.distance_to(kn.origin)
		var l2 =  kn.origin.distance_to(ft.origin)
		var line =  foot - h
		var d =  clampf(line.length(), absf(l1 - l2) + 0.0001, (l1 + l2) * 0.9995)
		var dir =  line.normalized()
		var pole =  Vector3(out_x * KNEE_OUT * minf(1.0, float(p.drop) * u / 0.2), 0.0, 1.0)
		var bent =  kn.origin - up.origin.lerp(ft.origin, l1 / maxf(l1 + l2, 0.0001))
		var keep =  clampf(1.0 - float(p.e) * 3.0, 0.0, 1.0)
		if bent.length_squared() > 1e-08 and keep > 0.0:
			pole = pole.lerp(bent.normalized(), keep)
		pole -= dir * pole.dot(dir)
		if pole.length_squared() < 1e-08:
			pole = Vector3.BACK - dir * dir.z
		pole = pole.normalized()
		var a =  (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var knee =  h + dir * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var ankle =  h + dir * d
		out[leg[0]] = Transform3D(_swing(kn.origin - up.origin, knee - h) * up.basis.orthonormalized(), h)
		out[leg[1]] = Transform3D(_swing(ft.origin - kn.origin, ankle - knee) * kn.basis.orthonormalized(), knee)
		out[leg[2]] = Transform3D(roll * ft.basis.orthonormalized(), ankle)
		out[leg[3]] = Transform3D(toe.basis.orthonormalized(), ball)
	var local_h =  (g["_root"] as Transform3D).affine_inverse() * hips
	var hips_i: int = _b["Hips"]
	skel.set_bone_pose_rotation(hips_i, Quaternion(local_h.basis.orthonormalized()))
	skel.set_bone_pose_position(hips_i, local_h.origin)
	_set_rot(skel, "Spine", hips, out["Spine"])
	_set_rot(skel, "Spine1", out["Spine"], out["Spine1"])
	_set_rot(skel, "Spine2", out["Spine1"], out["Spine2"])
	for leg in LEGS:
		_set_rot(skel, leg[0], hips, out[leg[0]])
		_set_rot(skel, leg[1], out[leg[0]], out[leg[1]])
		_set_rot(skel, leg[2], out[leg[1]], out[leg[2]])
		_set_rot(skel, leg[3], out[leg[2]], out[leg[3]])
	var acc: Basis = out["_acc"]
	for i in 2:
		var a: Array = ARMS[i]
		var sh: Basis = acc * (g[a[0]] as Transform3D).basis.orthonormalized()
		var raw: Basis = (g[a[1]] as Transform3D).basis.orthonormalized()
		var carried =  Quaternion((sh.inverse() * acc * raw).orthonormalized())
		var hung =  Quaternion((sh.inverse() * raw).orthonormalized())
		skel.set_bone_pose_rotation(int(_b[a[1]]), carried.slerp(hung, ARM_HANG))


func _set_rot(skel: Skeleton3D, nm: String, parent: Transform3D, child: Transform3D) -> void :
	var local =  parent.basis.orthonormalized().inverse() * child.basis.orthonormalized()
	skel.set_bone_pose_rotation(int(_b[nm]), Quaternion(local.orthonormalized()))


static func _swing(from: Vector3, to: Vector3) -> Basis:
	var a =  from.normalized()
	var b =  to.normalized()
	var axis =  a.cross(b)
	if axis.length_squared() < 1e-10:
		return Basis.IDENTITY
	return Basis(axis.normalized(), a.angle_to(b))
