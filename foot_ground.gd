extends SkeletonModifier3D

const SIDES =  ["Left", "Right"]
const REACH_UP =  0.55
const REACH_DOWN =  0.6
const RAISE_MAX =  0.5
const DROP_MAX =  0.36
const FOOT_TAU =  0.05
const HIP_TAU =  0.08
const FADE =  0.15
const EYE_TAU =  0.3
const TILT_MAX =  25.0
const SLOPE_MIN =  0.985
const HANG_MAX =  18.0
const HANG_MIN =  0.015
const LIFTED =  0.03
const PROBE_AHEAD =  0.1
const KNEE_REF =  0.03
const SLOPE_FULL =  0.94
const SLOPE_WIN =  0.4
const SLOPE_TILT =  40.0
const SLOPE_RAISE =  0.9
const SLOPE_DROP =  0.55
const SLOPE_TAU =  0.1
const STRIDE_K =  0.9
const SLOPE_REF =  0.73
const SLOPE_CROUCH =  0.12
const LEAN_DOWN =  10.0
const LEAN_UP =  14.0
const LEAN_TAU =  0.2
const REACH_K =  0.97
const OVERRIDES =  {"SeatPose": "on", "SlidePose": "on", "FlyPose": "on", "ClimbPose": "on", "CarTransit": "weight", "GrapplePose": "weight"}

var engaged =  false
var active_ms =  -100000
var weight =  0.0
var skip =  ""
var bias =  0.0
var lock_weight =  -1.0
var pelvis =  0.0
var pelvis_slow =  0.0
var offsets: Array[float] = [0.0, 0.0]
var hang: Array[float] = [0.0, 0.0]
var stride =  1.0
var slope =  0.0

var _ok =  false
var _tried =  false
var _hips =  -1
var _legs: Array[Dictionary] = []
var _rest: Array[float] = [0.0, 0.0]
var _tilt: Array[Quaternion] = [Quaternion(), Quaternion()]
var _query: PhysicsRayQueryParameters3D
var _base_exclude: Array[RID] = []
var _over: Array[Node] = []
var _over_prop: Array[String] = []
var _hit =  false
var _hit_n =  Vector3.UP
var _prev_floor =  0.0
var _have_floor =  false
var _len: Array[float] = [0.0, 0.0]
var _slope_n =  Vector3.UP
var _pelvis_flat =  0.0
var _lean =  0.0


func _bone(skel: Skeleton3D, n: String) -> int:
	return skel.find_bone("mixamorig_" + n)


func _setup(skel: Skeleton3D) -> void :
	_tried = true
	_hips = _bone(skel, "Hips")
	_legs.clear()
	for s in SIDES:
		_legs.append({"hip": _bone(skel, s + "UpLeg"), "knee": _bone(skel, s + "Leg"), "foot": _bone(skel, s + "Foot"), 
			"toe": _bone(skel, s + "ToeBase")})
	_ok = _hips >= 0
	for leg in _legs:
		for key in leg:
			if int(leg[key]) < 0:
				_ok = false
	if not _ok:
		return
	for i in 2:
		var f: int = _legs[i]["foot"]
		_rest[i] = skel.get_bone_global_rest(f).origin.y
		var hr =  skel.get_bone_global_rest(int(_legs[i]["hip"])).origin
		var kr =  skel.get_bone_global_rest(int(_legs[i]["knee"])).origin
		_len[i] = hr.distance_to(kr) + kr.distance_to(skel.get_bone_global_rest(f).origin)
	_query = PhysicsRayQueryParameters3D.new()
	_query.collision_mask = 1
	for nm in OVERRIDES:
		if nm == skip:
			continue
		var m =  skel.get_node_or_null(NodePath(nm))
		if m != null:
			_over.append(m)
			_over_prop.append(str(OVERRIDES[nm]))
	var n: Node = skel.get_parent()
	for k in 4:
		if n == null:
			break
		if n is CollisionObject3D:
			_base_exclude.append((n as CollisionObject3D).get_rid())
			break
		n = n.get_parent()


func drop() -> float:
	return pelvis * weight


func eye_lift() -> float:
	return (pelvis_slow - pelvis) * weight


func _overridden() -> bool:
	for k in _over.size():
		var m =  _over[k]
		if not is_instance_valid(m):
			continue
		var v: Variant = m.get(_over_prop[k])
		if v is bool and v:
			return true
		if (v is float or v is int) and float(v) > 0.01:
			return true
	return false


func _ground(space: PhysicsDirectSpaceState3D, p: Vector3, floor_y: float, top =  REACH_UP, bottom =  - REACH_DOWN) -> float:
	_hit = false
	_hit_n = Vector3.UP
	_query.from = Vector3(p.x, floor_y + top, p.z)
	_query.to = Vector3(p.x, floor_y + bottom, p.z)
	var ex: Array[RID] = []
	ex.assign(_base_exclude)
	for k in 4:
		_query.exclude = ex
		var hit =  space.intersect_ray(_query)
		if hit.is_empty():
			return 0.0
		var col: Object = hit["collider"]
		if col is CharacterBody3D or (col != null and col.has_meta("surface") and str(col.get_meta("surface")) == "flesh"):
			ex.append(hit["rid"])
			continue
		_hit = true
		var nrm: Vector3 = hit["normal"]
		if nrm.y > 0.5:
			_hit_n = nrm
		var pos: Vector3 = hit["position"]
		return pos.y - floor_y
	return 0.0


static func _frame(d: Vector3, h: Vector3) -> Basis:
	var y =  d.normalized()
	var x =  (h - y * h.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _set_rot(skel: Skeleton3D, b: int, basis_g: Basis) -> void :
	var par =  skel.get_bone_parent(b)
	var pb =  skel.get_bone_global_pose(par).basis if par >= 0 else Basis()
	skel.set_bone_pose_rotation(b, (pb.inverse() * basis_g).get_rotation_quaternion())


func _process_modification_with_delta(delta: float) -> void :
	var skel =  get_skeleton()
	if skel == null:
		return
	if not _tried:
		_setup(skel)
	if not _ok or not is_inside_tree():
		return
	var manual =  skel.modifier_callback_mode_process == Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var dt =  delta if manual else get_process_delta_time()
	var want =  engaged and Time.get_ticks_msec() - active_ms < 150 and not _overridden()
	weight = move_toward(weight, 1.0 if want else 0.0, dt / FADE) if lock_weight < 0.0 else lock_weight
	if weight <= 0.0:
		pelvis = 0.0
		pelvis_slow = 0.0
		_pelvis_flat = 0.0
		_lean = 0.0
		stride = 1.0
		slope = 0.0
		_slope_n = Vector3.UP
		_have_floor = false
		for i in 2:
			offsets[i] = 0.0
			hang[i] = 0.0
			_tilt[i] = Quaternion()
		return
	var space =  skel.get_world_3d().direct_space_state
	var g =  skel.global_transform
	var gi =  g.affine_inverse()
	var up_s =  (gi.basis * Vector3.UP).normalized()
	var floor_y =  g.origin.y
	var dfloor =  floor_y - _prev_floor if _have_floor else 0.0
	if absf(dfloor) > 0.3:
		dfloor = 0.0
	_prev_floor = floor_y
	_have_floor = true
	var kf =  1.0 - exp( - dt / FOOT_TAU)
	_ground(space, g.origin, floor_y)
	var n0 =  _hit_n if _hit else Vector3.UP
	_slope_n = _slope_n.lerp(n0, 1.0 - exp( - dt / SLOPE_TAU)).normalized()
	slope = clampf((SLOPE_MIN - _slope_n.y) / (SLOPE_MIN - SLOPE_FULL), 0.0, 1.0)
	var hips_g =  skel.get_bone_global_pose(_hips)
	stride = 1.0
	var steep =  0.0
	var lean =  0.0
	if slope > 0.0:
		var hn =  Vector3(_slope_n.x, 0.0, _slope_n.z)
		var gdir =  gi.basis * hn
		gdir -= up_s * gdir.dot(up_s)
		var along =  gdir.normalized().dot(Vector3.BACK) if gdir.length() > 0.0001 else 0.0
		var gf =  hn.length() / maxf(_slope_n.y, 0.2) * along
		steep = minf(absf(gf) / SLOPE_REF, 1.0) * slope
		stride = lerpf(1.0, 1.0 / (1.0 + STRIDE_K * absf(gf)), slope * weight)
		lean = deg_to_rad( - LEAN_DOWN if gf > 0.0 else LEAN_UP) * steep
	_lean = lerpf(_lean, lean, 1.0 - exp( - dt / LEAN_TAU))
	var foot0: Array[Transform3D] = []
	var toe0: Array[Vector3] = []
	var low =  0.0
	for i in 2:
		var ft =  skel.get_bone_global_pose(int(_legs[i]["foot"]))
		var tp =  skel.get_bone_global_pose(int(_legs[i]["toe"])).origin
		var lifted =  ft.origin.y - _rest[i] > LIFTED
		if stride < 1.0:
			var dz =  (ft.origin.z - hips_g.origin.z) * (stride - 1.0)
			ft.origin.z += dz
			tp.z += dz
		foot0.append(ft)
		toe0.append(tp)
		var aw =  g * ft.origin
		var bw =  g * tp
		var fwd =  bw - aw
		fwd.y = 0.0
		var probe =  bw
		if lifted and fwd.length() > 0.01:
			probe += fwd.normalized() * PROBE_AHEAD
		var ch =  _plane(aw, g.origin) if slope > 0.0 else 0.0
		var cb =  _plane(probe, g.origin) if slope > 0.0 else 0.0
		var dh =  _ground(space, aw, floor_y, ch + SLOPE_WIN, ch - SLOPE_WIN) if slope > 0.0 else _ground(space, aw, floor_y)
		var heel_hit =  _hit
		var nh =  _hit_n
		var db =  _ground(space, probe, floor_y, cb + SLOPE_WIN, cb - SLOPE_WIN) if slope > 0.0 else _ground(space, probe, floor_y)
		var ball_hit =  _hit
		var nb =  _hit_n
		var off =  0.0
		var want_hang =  0.0
		var want_tilt =  Quaternion()
		if heel_hit or ball_hit:
			var n =  ((nh if heel_hit else Vector3.ZERO) + (nb if ball_hit else Vector3.ZERO)).normalized()
			if n.y < SLOPE_MIN and heel_hit and ball_hit:
				off = dh
				var q =  Quaternion(Vector3.UP, n)
				var ang =  q.get_angle()
				var tmax =  deg_to_rad(lerpf(TILT_MAX, SLOPE_TILT, slope))
				if ang > tmax:
					q = Quaternion().slerp(q, tmax / ang)
				want_tilt = gi.basis.get_rotation_quaternion() * q * g.basis.get_rotation_quaternion()
			else:
				off = maxf(dh if heel_hit else - REACH_DOWN, db if ball_hit else - REACH_DOWN)
				if not lifted and heel_hit and ball_hit and db - dh > HANG_MIN:
					var blen =  Vector2(bw.x - aw.x, bw.z - aw.z).length()
					want_hang = minf(atan2(db - dh, maxf(blen, 0.05)), deg_to_rad(HANG_MAX))
		var held =  off >= - DROP_MAX or (slope > 0.0 and (heel_hit or ball_hit))
		if slope > 0.0 and not heel_hit and not ball_hit:
			off = ch
			held = false
		elif not held:
			off = 0.0
			want_hang = 0.0
		off = minf(off, lerpf(RAISE_MAX, SLOPE_RAISE, slope))
		offsets[i] = lerpf(offsets[i] - dfloor, off, lerpf(kf, 1.0, slope))
		hang[i] = lerpf(hang[i], want_hang, kf)
		_tilt[i] = _tilt[i].slerp(want_tilt, kf)
		if not lifted and held:
			low = minf(low, offsets[i])
	var flat =  maxf(low, - DROP_MAX)
	var target =  flat
	if slope > 0.0:
		var need =  0.0
		for i in 2:
			var hip =  skel.get_bone_global_pose(int(_legs[i]["hip"])).origin
			var v =  hip - (foot0[i].origin + up_s * offsets[i])
			var vy =  v.dot(up_s)
			var vh =  (v - up_s * vy).length()
			var r =  _len[i] * REACH_K
			need = maxf(need, vy - sqrt(maxf(r * r - vh * vh, 0.0)))
		target = lerpf(flat, minf(flat, - clampf(maxf(need, 0.0) + SLOPE_CROUCH * steep, 0.0, SLOPE_DROP)), slope)
	var kh =  1.0 - exp( - dt / HIP_TAU)
	pelvis = lerpf(pelvis, target, kh)
	_pelvis_flat = lerpf(_pelvis_flat, flat, kh)
	pelvis_slow = lerpf(pelvis_slow, _pelvis_flat, 1.0 - exp( - dt / EYE_TAU))
	var hips_b =  Basis(Vector3.RIGHT, _lean * weight) * hips_g.basis if absf(_lean) > 0.0001 else hips_g.basis
	var hips_new =  Transform3D(hips_b, hips_g.origin + up_s * (pelvis + bias) * weight)
	var hp =  skel.get_bone_parent(_hips)
	var hl =  skel.get_bone_global_pose(hp).affine_inverse() * hips_new if hp >= 0 else hips_new
	skel.set_bone_pose_position(_hips, hl.origin)
	for i in 2:
		var lift =  up_s * offsets[i] * weight
		var ankle =  foot0[i].origin + lift
		var ball =  toe0[i] + lift
		var tilt =  Basis(Quaternion().slerp(_tilt[i], weight))
		var basis =  tilt * foot0[i].basis
		ball = ankle + tilt * (ball - ankle)
		var h =  hang[i] * weight
		if h > 0.0001:
			var fw =  ball - ankle
			fw -= up_s * fw.dot(up_s)
			if fw.length() > 0.01:
				var rh =  Basis(fw.normalized().cross(up_s).normalized(), h)
				ankle = ball + rh * (ankle - ball)
				basis = rh * basis
		_leg(skel, i, Transform3D(basis, ankle))


func _plane(w: Vector3, o: Vector3) -> float:
	return - (_slope_n.x * (w.x - o.x) + _slope_n.z * (w.z - o.z)) / maxf(_slope_n.y, 0.2)


func _leg(skel: Skeleton3D, i: int, foot_t: Transform3D) -> void :
	var hb: int = _legs[i]["hip"]
	var kb: int = _legs[i]["knee"]
	var fb: int = _legs[i]["foot"]
	var hip_g =  skel.get_bone_global_pose(hb)
	var knee_g =  skel.get_bone_global_pose(kb)
	var foot_g =  skel.get_bone_global_pose(fb)
	var hip =  hip_g.origin
	var knee =  knee_g.origin
	var ankle0 =  foot_g.origin
	var l1 =  hip.distance_to(knee)
	var l2 =  knee.distance_to(ankle0)
	if l1 < 0.001 or l2 < 0.001:
		return
	var u0 =  (ankle0 - hip).normalized()
	var w_meas =  (knee - hip) - u0 * (knee - hip).dot(u0)
	var toes =  foot_g.basis * Vector3.UP
	toes.y = 0.0
	var w_ref =  Vector3.BACK * 0.5
	if toes.length() > 0.01:
		w_ref += toes.normalized() * 0.5
	w_ref = (w_ref - u0 * w_ref.dot(u0)).normalized()
	var w0 =  (w_meas + w_ref * KNEE_REF).normalized()
	var h0 =  w0.cross(u0).normalized()
	var ankle =  foot_t.origin
	var v =  ankle - hip
	var dist =  clampf(v.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.9995)
	var u1 =  v.normalized()
	var w1 =  Basis(Quaternion(u0, u1)) * w0
	w1 = (w1 - u1 * w1.dot(u1)).normalized()
	var along =  (l1 * l1 + dist * dist - l2 * l2) / (2.0 * dist)
	var up =  sqrt(maxf(0.0, l1 * l1 - along * along))
	var knee1 =  hip + u1 * along + w1 * up
	var reach =  knee1 + (ankle - knee1).normalized() * l2
	var h1 =  w1.cross(u1).normalized()
	_set_rot(skel, hb, _frame(knee1 - hip, h1) * _frame(knee - hip, h0).transposed() * hip_g.basis)
	_set_rot(skel, kb, _frame(reach - knee1, h1) * _frame(ankle0 - knee, h0).transposed() * knee_g.basis)
	_set_rot(skel, fb, foot_t.basis)
