class_name ClutchLean
extends SkeletonModifier3D

const SPRING =  9.0
const CHAIN =  ["Hips", "Spine", "Spine1", "Spine2"]
const BEND =  [0.3, 0.25, 0.25, 0.2]
const CURL =  [-0.3, 0.45, 0.45, 0.4]
const SIDE =  [0.0, 0.35, 0.35, 0.3]
const TWIST =  [0.0, 0.3, 0.35, 0.35]
const NECK_BACK =  0.35
const BACK_PER_BEND =  0.14
const LEGS =  [["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"]]
const ARMS =  [["LeftShoulder", "LeftArm"], ["RightShoulder", "RightArm"]]
const ARM_HANG =  0.85

var want =  Vector4.ZERO
var flinch =  Vector4.ZERO
var curl =  0.0

var _curl =  0.0
var _x =  Vector4.ZERO
var _v =  Vector4.ZERO
var _n =  -1
var _b =  {}
var _par =  {}


func weight() -> float:
	return absf(_x.x)


func busy() -> bool:
	return want != Vector4.ZERO or flinch != Vector4.ZERO or not _x.is_zero_approx()


func cut() -> void :
	want = Vector4.ZERO
	flinch = Vector4.ZERO
	_x = Vector4.ZERO
	_v = Vector4.ZERO


func _process_modification_with_delta(delta: float) -> void :
	var dt =  clampf(delta, 0.0, 0.05)
	if dt > 0.0:
		var aim =  want if want != Vector4.ZERO else flinch
		var a =  _v - (_x - aim) * SPRING * SPRING * dt
		_v = (a) / (1.0 + 2.0 * SPRING * dt)
		_x += _v * dt
		if aim == Vector4.ZERO and _x.length() < 0.001 and _v.length() < 0.01:
			_x = Vector4.ZERO
			_v = Vector4.ZERO
	if want != Vector4.ZERO:
		_curl = curl if _x.is_zero_approx() else move_toward(_curl, curl, dt * 3.0)
	elif flinch != Vector4.ZERO and _x.is_zero_approx():
		_curl = 0.0
	if _x == Vector4.ZERO:
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if _n != skel.get_bone_count():
		_resolve(skel)
	var g =  read(skel)
	var out =  solve(g, _x, unit(skel), _curl)
	_write(skel, g, out)


static func unit(skel: Skeleton3D) -> float:
	return maxf(skel.global_transform.basis.get_scale().y, 0.0001)


func _resolve(skel: Skeleton3D) -> void :
	_n = skel.get_bone_count()
	_b.clear()
	_par.clear()
	for i in _n:
		_b[skel.get_bone_name(i).trim_prefix("mixamorig_")] = i
	for i in _n:
		_par[i] = skel.get_bone_parent(i)


func _names() -> Array:
	var out: Array = CHAIN + ["Neck"]
	for leg in LEGS:
		out.append_array(leg)
	for a in ARMS:
		out.append_array(a)
	return out


func read(skel: Skeleton3D) -> Dictionary:
	if _n != skel.get_bone_count():
		_resolve(skel)
	var g =  {}
	for nm in _names():
		var i: int = _b[nm]
		g[nm] = skel.get_bone_global_pose(i)
		if not g.has("_root") and int(_par[i]) >= 0 and nm == "Hips":
			g["_root"] = skel.get_bone_global_pose(int(_par[i]))
	return g


func solve(g: Dictionary, x: Vector4, u: float, c =  0.0) -> Dictionary:
	var out =  {}
	var acc =  Basis.IDENTITY
	var hips: Transform3D = g["Hips"]
	var drop =  x.w / u
	var back =  BACK_PER_BEND * sin(x.x) * (1.0 - c * 0.6) / u
	var origin =  hips.origin + Vector3(0.0, - drop, - back)
	var prev_raw =  hips.origin
	var prev_new =  origin
	var prev_acc =  Basis.IDENTITY
	for k in CHAIN.size():
		var nm: String = CHAIN[k]
		var raw: Transform3D = g[nm]
		var l =  Basis(Vector3.UP, x.z * TWIST[k]) * Basis(Vector3.BACK, - x.y * SIDE[k])\
		* Basis(Vector3.RIGHT, x.x * lerpf(BEND[k], CURL[k], c))
		var p =  origin if k == 0 else prev_new + prev_acc * (raw.origin - prev_raw)
		acc = acc * l
		out[nm] = Transform3D(acc * raw.basis.orthonormalized(), p)
		prev_raw = raw.origin
		prev_new = p
		prev_acc = acc
	var neck: Transform3D = g["Neck"]
	var nl =  Basis(Vector3.RIGHT, - x.x * NECK_BACK)
	out["Neck"] = Transform3D(acc * nl * neck.basis.orthonormalized(), 
		prev_new + acc * (neck.origin - prev_raw))
	var hip_acc =  Basis(Vector3.UP, x.z * TWIST[0]) * Basis(Vector3.BACK, - x.y * SIDE[0])\
	* Basis(Vector3.RIGHT, x.x * lerpf(BEND[0], CURL[0], c))
	for leg in LEGS:
		var up: Transform3D = g[leg[0]]
		var kn: Transform3D = g[leg[1]]
		var ft: Transform3D = g[leg[2]]
		var h =  origin + hip_acc * (up.origin - hips.origin)
		var l1 =  up.origin.distance_to(kn.origin)
		var l2 =  kn.origin.distance_to(ft.origin)
		var f =  ft.origin
		var d =  clampf(h.distance_to(f), absf(l1 - l2) + 0.0001, (l1 + l2) * 0.9999)
		var dir =  (f - h).normalized()
		var bent =  kn.origin - up.origin.lerp(ft.origin, l1 / maxf(l1 + l2, 0.0001))
		var fwd =  Vector3.BACK
		var pole =  fwd.lerp(bent.normalized(), clampf(bent.length() / (0.15 * l1), 0.0, 1.0))\
		if bent.length_squared() > 1e-08 else fwd
		pole -= dir * pole.dot(dir)
		if pole.length_squared() < 1e-08:
			pole = fwd - dir * fwd.dot(dir)
		pole = pole.normalized()
		var a =  (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var knee =  h + dir * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var r_up =  _swing(kn.origin - up.origin, knee - h)
		var r_kn =  _swing(ft.origin - kn.origin, f - knee)
		out[leg[0]] = Transform3D(r_up * up.basis.orthonormalized(), h)
		out[leg[1]] = Transform3D(r_kn * kn.basis.orthonormalized(), knee)
		out[leg[2]] = Transform3D(ft.basis.orthonormalized(), f)
	return out


func _write(skel: Skeleton3D, g: Dictionary, out: Dictionary) -> void :
	var hips_i: int = _b["Hips"]
	var root: Transform3D = g.get("_root", Transform3D.IDENTITY)
	var hips: Transform3D = out["Hips"]
	var local_h =  root.affine_inverse() * hips
	skel.set_bone_pose_rotation(hips_i, Quaternion(local_h.basis.orthonormalized()))
	skel.set_bone_pose_position(hips_i, local_h.origin)
	var parents =  {"Spine": "Hips", "Spine1": "Spine", "Spine2": "Spine1", "Neck": "Spine2"}
	for nm in parents:
		_set_rot(skel, nm, out[parents[nm]], out[nm])
	for leg in LEGS:
		_set_rot(skel, leg[0], hips, out[leg[0]])
		_set_rot(skel, leg[1], out[leg[0]], out[leg[1]])
		_set_rot(skel, leg[2], out[leg[1]], out[leg[2]])
	var acc: Basis = (out["Spine2"] as Transform3D).basis.orthonormalized() * (g["Spine2"] as Transform3D).basis.orthonormalized().inverse()
	for a in ARMS:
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
