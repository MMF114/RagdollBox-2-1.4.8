extends SkeletonModifier3D

const SIDES =  ["Left", "Right"]
const SPINE =  ["Spine", "Spine1", "Spine2"]
const SPINE_KEEP =  [0.55, 0.2, 0.0]
const LEAN_SHARE =  [0.45, 0.8, 1.0]
const STEP_DIST =  0.15
const STEP_YAW =  45.0
const STEP_TIME =  Vector2(0.42, 0.26)
const SETTLE_TIME =  0.5
const SETTLE_ERR =  0.6
const SETTLE_WAIT =  0.6
const OVERLAP =  0.45
const PIVOT =  0.3
const STEP_SPIN =  280.0
const TRIG_AHEAD =  0.1
const TRIG_MIN =  0.8
const LIFT =  0.018
const PEEL =  4.0
const MAX_YAW =  70.0
const POLAR_MAX =  60.0
const MAX_DIST =  0.32
const JUMP_DIST =  0.5
const JUMP_YAW =  100.0
const RELEASE =  0.3
const CARRY =  0.07
const HIP_FOLLOW =  0.55
const HIP_LAG =  0.05
const HIP_MAX =  55.0
const KNEE_FOLLOW =  0.5
const KNEE_REF =  0.03
const SHIFT =  0.008
const DIP =  0.003
const ROLL =  0.5
const BODY_SMOOTH =  0.03
const HEAD_HOLD =  0.65
const LEAD_T =  0.2
const LEAD_MAX =  30.0
const LEAD_TAU =  0.12
const DRAG_RATE =  120.0
const RATE_TAU =  0.06
const CALM_RATE =  15.0
const ARM_LAG =  0.05
const ARM_MAX =  9.0
const ARM_FREQ =  9.0
const ARM_DAMP =  0.55

var engaged =  false
var active_ms =  -100000
var weight =  0.0
var stepping =  -1
var steps_taken =  0

var _ok =  false
var _tried =  false
var _hips =  -1
var _neck =  -1
var _spine: Array[int] = []
var _legs: Array[Dictionary] = []
var _arms: Array[Dictionary] = []

var _planted =  false
var _releasing =  false
var _pp: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _py: Array[float] = [0.0, 0.0]
var _carry_lift: Array[float] = [0.0, 0.0]
var _carry_peel: Array[float] = [0.0, 0.0]
var _s_on: Array[bool] = [false, false]
var _s_fresh: Array[bool] = [true, true]
var _s_u: Array[float] = [0.0, 0.0]
var _s_len: Array[float] = [0.3, 0.3]
var _s_lift: Array[float] = [LIFT, LIFT]
var _s_from_p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _s_from_y: Array[float] = [0.0, 0.0]
var _s_dy: Array[float] = [0.0, 0.0]
var _s_da: Array[float] = [0.0, 0.0]
var _last =  -1
var _since =  10.0
var _calm =  0.0
var _rate =  0.0
var _have_prev =  false
var _prev_origin =  Vector3.ZERO
var _prev_yaw =  0.0
var _hip_off =  0.0
var _lead =  0.0
var _arm =  0.0
var _arm_v =  0.0

var _o_pos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _o_yaw: Array[float] = [0.0, 0.0]
var _o_lift: Array[float] = [0.0, 0.0]
var _o_peel: Array[float] = [0.0, 0.0]
var _o_twist =  0.0
var _o_shift =  Vector3.ZERO
var _o_roll =  0.0
var _o_arm =  0.0
var _c_pos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _c_yaw: Array[float] = [0.0, 0.0]
var _c_lift: Array[float] = [0.0, 0.0]
var _c_peel: Array[float] = [0.0, 0.0]
var _c_twist =  0.0
var _c_shift =  Vector3.ZERO
var _c_roll =  0.0
var _c_arm =  0.0


func _bone(skel: Skeleton3D, n: String) -> int:
	return skel.find_bone("mixamorig_" + n)


func _setup(skel: Skeleton3D) -> void :
	_tried = true
	_hips = _bone(skel, "Hips")
	_neck = _bone(skel, "Neck")
	_spine.clear()
	for n in SPINE:
		_spine.append(_bone(skel, n))
	_legs.clear()
	_arms.clear()
	for s in SIDES:
		_legs.append({"hip": _bone(skel, s + "UpLeg"), "knee": _bone(skel, s + "Leg"), "foot": _bone(skel, s + "Foot"), 
			"toe": _bone(skel, s + "ToeBase")})
		_arms.append({"upper": _bone(skel, s + "Arm"), "hand": _bone(skel, s + "Hand")})
	_ok = _hips >= 0 and not _spine.has(-1)
	for leg in _legs:
		for key in leg:
			if int(leg[key]) < 0:
				_ok = false


static func _heading(v: Vector3) -> float:
	return atan2(v.x, v.z)


static func _yaw_of(b: Basis) -> float:
	return _heading(b * Vector3.UP)


static func _smoother(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


static func _bump(x: float) -> float:
	if x <= 0.0 or x >= 1.0:
		return 0.0
	return sin(PI * x)


static func _frame(d: Vector3, h: Vector3) -> Basis:
	var y =  d.normalized()
	var x =  (h - y * h.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


static func _unwrap(prev: float, raw: float) -> float:
	return prev + wrapf(raw - wrapf(prev, - PI, PI), - PI, PI)


static func _polar_gap(c: Vector3, a: Vector3, b: Vector3) -> float:
	return wrapf(atan2(b.x - c.x, b.z - c.z) - atan2(a.x - c.x, a.z - c.z), - PI, PI)


static func _arc(c: Vector3, a: Vector3, b: Vector3, s: float, gap: float) -> Vector3:
	var lin =  a.lerp(b, s)
	var ra =  Vector2(a.x - c.x, a.z - c.z)
	var rb =  Vector2(b.x - c.x, b.z - c.z)
	var ka =  smoothstep(0.03, 0.07, minf(ra.length(), rb.length())) * (1.0 - smoothstep(PI * 0.5, PI * 0.83, absf(gap)))
	if ka <= 0.0:
		return lin
	var ang =  atan2(ra.x, ra.y) + gap * s
	var r =  lerpf(ra.length(), rb.length(), s)
	return lin.lerp(Vector3(c.x + sin(ang) * r, lin.y, c.z + cos(ang) * r), ka)


func _process_modification_with_delta(delta: float) -> void :
	var skel =  get_skeleton()
	if skel == null:
		return
	if not _tried:
		_setup(skel)
	if not _ok:
		return
	var manual =  skel.modifier_callback_mode_process == Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var dt =  (delta if manual else get_process_delta_time()) if is_inside_tree() else 1.0 / 60.0
	var g =  skel.global_transform
	var heading =  _heading(g.basis * Vector3.BACK)
	var dyaw =  0.0
	var jumped =  false
	if _have_prev:
		dyaw = wrapf(heading - _prev_yaw, - PI, PI)
		jumped = g.origin.distance_to(_prev_origin) > JUMP_DIST or absf(dyaw) > deg_to_rad(JUMP_YAW)
	_have_prev = true
	_prev_origin = g.origin
	_prev_yaw = heading
	if jumped:
		dyaw = 0.0
	if dt > 0.0:
		_rate = lerpf(_rate, dyaw / dt, 1.0 - exp( - dt / RATE_TAU))
	var want =  engaged and Time.get_ticks_msec() - active_ms < 150
	if not want and weight <= 0.0:
		return
	var home: Array[Transform3D] = []
	var toe: Array[Vector3] = []
	for i in 2:
		home.append(skel.get_bone_global_pose(int(_legs[i]["foot"])))
		toe.append(skel.get_bone_global_pose(int(_legs[i]["toe"])).origin)
	if want:
		_hold(g, home, toe, dt, dyaw, jumped)
	else:
		_let_go(dt)
		if weight <= 0.0:
			return
	_pose(skel, home, toe)


func _hold(g: Transform3D, home: Array[Transform3D], toe: Array[Vector3], dt: float, dyaw: float, jumped: bool) -> void :
	var gi =  g.affine_inverse()
	var hw: Array[Vector3] = []
	var hy: Array[float] = []
	for i in 2:
		hw.append(g * home[i].origin)
		hy.append(_yaw_of(g.basis * home[i].basis))
	if not _planted or jumped:
		for i in 2:
			_pp[i] = hw[i]
			_py[i] = hy[i]
			_carry_lift[i] = 0.0
			_carry_peel[i] = 0.0
		_hip_off = 0.0
		_lead = 0.0
		_arm = 0.0
		_arm_v = 0.0
		_o_shift = Vector3.ZERO
		_o_roll = 0.0
		_stop_steps()
		_planted = true
		dyaw = 0.0
	elif _releasing:
		var w =  smoothstep(0.0, 1.0, weight)
		for i in 2:
			_pp[i] = g * (home[i].origin + _c_pos[i] * w)
			_py[i] = hy[i] + _c_yaw[i] * w
			_carry_lift[i] = _c_lift[i] * w
			_carry_peel[i] = _c_peel[i] * w
		_hip_off = _c_twist * w
		_arm = _c_arm * w
		_arm_v = 0.0
		_o_shift = _c_shift * w
		_o_roll = _c_roll * w
		_stop_steps()
		dyaw = 0.0
	_releasing = false
	weight = 1.0
	_since += dt
	_calm = _calm + dt if absf(_rate) < deg_to_rad(CALM_RATE) else 0.0
	_lead = lerpf(_lead, clampf(_rate * LEAD_T, - deg_to_rad(LEAD_MAX), deg_to_rad(LEAD_MAX)), 1.0 - exp( - dt / LEAD_TAU))
	var lead =  _lead
	var drag =  absf(dyaw) + deg_to_rad(DRAG_RATE) * dt
	var err: Array[float] = [0.0, 0.0]
	var errp: Array[float] = [0.0, 0.0]
	var turn_deg: Array[float] = [0.0, 0.0]
	for i in 2:
		if not _s_on[i]:
			_pivot(i, g, home[i], toe[i], hy[i], dyaw * PIVOT)
			_limit(i, g, home[i], toe[i], hw[i], hy[i], drag)
		var d =  Vector2(_pp[i].x - hw[i].x, _pp[i].z - hw[i].z).length() / STEP_DIST
		var y =  wrapf(_py[i] - hy[i], - PI, PI)
		err[i] = maxf(d, rad_to_deg(absf(y)) / STEP_YAW)
		errp[i] = maxf(d, rad_to_deg(absf(y - _rate * TRIG_AHEAD)) / STEP_YAW)
		turn_deg[i] = rad_to_deg(absf(y - lead))
	_pick(err, errp, turn_deg)
	var lift: Array[float] = [0.0, 0.0]
	var peel: Array[float] = [0.0, 0.0]
	var shift =  Vector3.ZERO
	var roll =  0.0
	var c =  g.origin
	var mid =  (home[0].origin + home[1].origin) * 0.5
	var newest =  -1
	for i in 2:
		if not _s_on[i]:
			continue
		var rel =  hw[i] - c
		rel.y = 0.0
		var tgt =  c + rel.rotated(Vector3.UP, lead)
		var tyaw =  hy[i] + lead
		var dy_raw =  wrapf(tyaw - _s_from_y[i], - PI, PI)
		var da_raw =  _polar_gap(c, _s_from_p[i], tgt)
		if _s_fresh[i]:
			_s_dy[i] = dy_raw
			_s_da[i] = da_raw
			_s_fresh[i] = false
		else:
			_s_dy[i] = _unwrap(_s_dy[i], dy_raw)
			_s_da[i] = _unwrap(_s_da[i], da_raw)
		_s_len[i] = maxf(_s_len[i], absf(_s_dy[i]) / deg_to_rad(STEP_SPIN))
		_s_u[i] = minf(1.0, _s_u[i] + dt / _s_len[i])
		var u =  _s_u[i]
		var amt =  _s_lift[i] / LIFT
		_pp[i] = _arc(c, _s_from_p[i], tgt, smoothstep(0.0, 1.0, (u - 0.03) / 0.9), _s_da[i])
		_py[i] = _s_from_y[i] + _s_dy[i] * smoothstep(0.0, 1.0, u / 0.9)
		lift[i] = _s_lift[i] * _bump((u - 0.03) / 0.85)
		peel[i] = deg_to_rad(PEEL) * amt * smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.55, 0.92, u))
		var stance =  gi * Vector3(_pp[1 - i].x, hw[1 - i].y, _pp[1 - i].z) - mid
		stance.y = 0.0
		var sway =  sin(PI * u) * amt
		if stance.length() > 0.01:
			shift += stance.normalized() * SHIFT * sway
		shift += Vector3.DOWN * DIP * sway
		roll += (-1.0 if i == 0 else 1.0) * deg_to_rad(ROLL) * sway
		if newest < 0 or u < _s_u[newest]:
			newest = i
		if u >= 1.0:
			_pp[i] = tgt
			_py[i] = tyaw
			_s_on[i] = false
			_last = i
			_since = 0.0
			steps_taken += 1
	stepping = newest if newest >= 0 and _s_on[newest] else (0 if _s_on[0] else (1 if _s_on[1] else -1))
	var keep =  exp( - dt / CARRY)
	for i in 2:
		var off =  gi * Vector3(_pp[i].x, hw[i].y, _pp[i].z) - home[i].origin
		off.y = 0.0
		_o_pos[i] = off
		_o_yaw[i] = wrapf(_py[i] - hy[i], - PI, PI)
		_o_lift[i] = lift[i] + _carry_lift[i]
		_o_peel[i] = peel[i] + _carry_peel[i]
		_carry_lift[i] *= keep
		_carry_peel[i] *= keep
	_hip_off -= dyaw
	var hip_want =  (_o_yaw[0] + _o_yaw[1]) * 0.5 * HIP_FOLLOW
	_hip_off = clampf(lerpf(_hip_off, hip_want, 1.0 - exp( - dt / HIP_LAG)), - deg_to_rad(HIP_MAX), deg_to_rad(HIP_MAX))
	_o_twist = _hip_off
	var ks =  1.0 - exp( - dt / BODY_SMOOTH)
	_o_shift = _o_shift.lerp(shift, ks)
	_o_roll = lerpf(_o_roll, roll, ks)
	var arm_want =  clampf( - _rate * ARM_LAG, - deg_to_rad(ARM_MAX), deg_to_rad(ARM_MAX))
	_arm_v += (ARM_FREQ * ARM_FREQ * (arm_want - _arm) - 2.0 * ARM_DAMP * ARM_FREQ * _arm_v) * dt
	_arm += _arm_v * dt
	_o_arm = _arm


func _stop_steps() -> void :
	for i in 2:
		_s_on[i] = false
	stepping = -1


func _pick(err: Array[float], errp: Array[float], turn_deg: Array[float]) -> void :
	if _s_on[0] and _s_on[1]:
		return
	var busy =  0 if _s_on[0] else (1 if _s_on[1] else -1)
	if busy >= 0 and _s_u[busy] < OVERLAP:
		return
	var turning =  absf(_rate) > deg_to_rad(CALM_RATE)
	var due: Array[bool] = [false, false]
	for i in 2:
		due[i] = not _s_on[i] and (err[i] > 1.0 or (err[i] > TRIG_MIN and errp[i] > 1.0))
	var pick =  -1
	var settle =  false
	if due[0] and due[1]:
		if _last >= 0 and _since < 0.6:
			pick = 1 - _last
		elif turning:
			pick = 0 if _rate > 0.0 else 1
		else:
			pick = 0 if errp[0] >= errp[1] else 1
	elif due[0]:
		pick = 0
	elif due[1]:
		pick = 1
	elif busy < 0 and _calm > SETTLE_WAIT:
		var big =  0 if err[0] >= err[1] else 1
		if err[big] > SETTLE_ERR:
			pick = big
			settle = true
	if pick < 0:
		return
	var k =  clampf(maxf((errp[pick] - 1.0) / 1.5, absf(_rate) / TAU), 0.0, 1.0)
	_s_len[pick] = maxf(SETTLE_TIME if settle else lerpf(STEP_TIME.x, STEP_TIME.y, k), turn_deg[pick] / STEP_SPIN)
	_s_lift[pick] = LIFT * (0.6 if settle else lerpf(0.8, 1.0, k))
	_s_on[pick] = true
	_s_u[pick] = 0.0
	_s_fresh[pick] = true
	_s_from_p[pick] = _pp[pick]
	_s_from_y[pick] = _py[pick]


func _pivot(i: int, g: Transform3D, home: Transform3D, toe: Vector3, hy: float, delta: float) -> void :
	if absf(delta) < 1e-06:
		return
	var bo =  g.basis * (toe - home.origin)
	bo.y = 0.0
	var dy =  wrapf(_py[i] - hy, - PI, PI)
	var ball =  _pp[i] + bo.rotated(Vector3.UP, dy)
	_py[i] += delta
	_pp[i] = ball - bo.rotated(Vector3.UP, dy + delta)


func _limit(i: int, g: Transform3D, home: Transform3D, toe: Vector3, hw: Vector3, hy: float, drag: float) -> void :
	var c =  g.origin
	var rp =  Vector2(_pp[i].x - c.x, _pp[i].z - c.z)
	var rh =  Vector2(hw.x - c.x, hw.z - c.z)
	if rp.length() > 0.07 and rh.length() > 0.07:
		var da =  wrapf(atan2(rp.x, rp.y) - atan2(rh.x, rh.y), - PI, PI)
		var lp =  deg_to_rad(POLAR_MAX)
		if absf(da) > lp:
			var fix =  clampf(clampf(da, - lp, lp) - da, - drag, drag)
			var rel =  Vector3(rp.x, 0.0, rp.y).rotated(Vector3.UP, fix)
			_pp[i] = Vector3(c.x + rel.x, _pp[i].y, c.z + rel.z)
			_py[i] += fix
	var lim =  deg_to_rad(MAX_YAW)
	var dy =  wrapf(_py[i] - hy, - PI, PI)
	if absf(dy) > lim:
		var bo =  g.basis * (toe - home.origin)
		bo.y = 0.0
		var ny =  dy + clampf(clampf(dy, - lim, lim) - dy, - drag, drag)
		var ball =  _pp[i] + bo.rotated(Vector3.UP, dy)
		_pp[i] = ball - bo.rotated(Vector3.UP, ny)
		_py[i] = hy + ny
	var d =  Vector3(_pp[i].x - hw.x, 0.0, _pp[i].z - hw.z)
	if d.length() > MAX_DIST:
		var pull =  minf(d.length() - MAX_DIST, drag * 0.5 + 0.004)
		_pp[i] -= d.normalized() * pull


func _let_go(dt: float) -> void :
	if not _releasing:
		_releasing = true
		_stop_steps()
		_c_pos.assign(_o_pos)
		_c_yaw.assign(_o_yaw)
		_c_lift.assign(_o_lift)
		_c_peel.assign(_o_peel)
		_c_twist = _o_twist
		_c_shift = _o_shift
		_c_roll = _o_roll
		_c_arm = _o_arm
	weight = maxf(0.0, weight - dt / RELEASE)
	var w =  smoothstep(0.0, 1.0, weight)
	for i in 2:
		_o_pos[i] = _c_pos[i] * w
		_o_yaw[i] = _c_yaw[i] * w
		_o_lift[i] = _c_lift[i] * w
		_o_peel[i] = _c_peel[i] * w
	_o_twist = _c_twist * w
	_o_shift = _c_shift * w
	_o_roll = _c_roll * w
	_o_arm = _c_arm * w
	if weight <= 0.0:
		_planted = false
		_releasing = false
		_hip_off = 0.0
		_arm = 0.0
		_arm_v = 0.0
		for i in 2:
			_carry_lift[i] = 0.0
			_carry_peel[i] = 0.0


func _set_rot(skel: Skeleton3D, b: int, basis_g: Basis) -> void :
	var par =  skel.get_bone_parent(b)
	var pb =  skel.get_bone_global_pose(par).basis if par >= 0 else Basis()
	skel.set_bone_pose_rotation(b, (pb.inverse() * basis_g).get_rotation_quaternion())


func _pose(skel: Skeleton3D, home: Array[Transform3D], toe: Array[Vector3]) -> void :
	var hips_g =  skel.get_bone_global_pose(_hips)
	var sp_g: Array[Transform3D] = []
	for b in _spine:
		sp_g.append(skel.get_bone_global_pose(b))
	var neck_y =  skel.get_bone_global_pose(_neck).origin.y if _neck >= 0 else sp_g[0].origin.y + 0.45
	var twist =  Basis(Vector3.UP, _o_twist)
	var d =  Basis(twist * Vector3.BACK, _o_roll) * twist
	var dq =  d.get_rotation_quaternion()
	var hips_new =  Transform3D(d * hips_g.basis, hips_g.origin + _o_shift)
	var hp =  skel.get_bone_parent(_hips)
	var hl =  skel.get_bone_global_pose(hp).affine_inverse() * hips_new if hp >= 0 else hips_new
	skel.set_bone_pose_position(_hips, hl.origin)
	skel.set_bone_pose_rotation(_hips, hl.basis.get_rotation_quaternion())
	var lean =  Quaternion()
	var dh =  Vector3(_o_shift.x, 0.0, _o_shift.z)
	if dh.length() > 0.0001:
		var ang =  atan2(dh.length() * HEAD_HOLD, maxf(0.2, neck_y - sp_g[0].origin.y))
		lean = Quaternion(Vector3.UP.cross( - dh.normalized()).normalized(), ang)
	for k in _spine.size():
		var lk =  Quaternion().slerp(lean, float(LEAN_SHARE[k]))
		var tk =  Quaternion().slerp(dq, float(SPINE_KEEP[k]))
		_set_rot(skel, _spine[k], Basis(lk) * Basis(tk) * sp_g[k].basis)
	if absf(_o_arm) > 0.0001:
		for arm in _arms:
			var ub: int = arm["upper"]
			var hb: int = arm["hand"]
			if ub < 0 or hb < 0:
				continue
			var ug =  skel.get_bone_global_pose(ub)
			var hand =  skel.get_bone_global_pose(hb).origin
			var dir =  hand - ug.origin
			var tan =  Vector3.UP.cross(Vector3(hand.x, 0.0, hand.z))
			if dir.length() < 0.05 or tan.length() < 0.02:
				continue
			var ax =  dir.normalized().cross(tan.normalized())
			if ax.length() < 0.1:
				continue
			_set_rot(skel, ub, Basis(ax.normalized(), _o_arm) * ug.basis)
	for i in 2:
		var yb =  Basis(Vector3.UP, _o_yaw[i])
		var tb =  yb * home[i].basis
		var to =  home[i].origin + _o_pos[i]
		var peel =  _o_peel[i]
		var pa =  Vector3.ZERO
		if absf(peel) > 0.0001:
			var ball =  to + yb * (toe[i] - home[i].origin)
			var fw =  ball - to
			fw.y = 0.0
			if fw.length() > 0.01:
				pa = Vector3.UP.cross(fw.normalized()).normalized()
				var rp =  Basis(pa, peel)
				to = ball + rp * (to - ball)
				tb = rp * tb
		to.y += _o_lift[i]
		var flat =  1.0 - clampf(_o_lift[i] / 0.015, 0.0, 1.0)
		_leg(skel, i, Transform3D(tb, to), peel * flat, pa)


func _leg(skel: Skeleton3D, i: int, foot_t: Transform3D, toe_fix: float, pa: Vector3) -> void :
	var hb: int = _legs[i]["hip"]
	var kb: int = _legs[i]["knee"]
	var fb: int = _legs[i]["foot"]
	var tb: int = _legs[i]["toe"]
	var hip_g =  skel.get_bone_global_pose(hb)
	var knee_g =  skel.get_bone_global_pose(kb)
	var foot_g =  skel.get_bone_global_pose(fb)
	var hip =  hip_g.origin
	var knee =  knee_g.origin
	var ankle0 =  foot_g.origin
	var l1 =  hip.distance_to(knee)
	var l2 =  knee.distance_to(ankle0)
	var u0 =  (ankle0 - hip).normalized()
	var w_meas =  (knee - hip) - u0 * (knee - hip).dot(u0)
	var twist =  Basis(Vector3.UP, _o_twist)
	var toes =  foot_g.basis * Vector3.UP
	toes.y = 0.0
	var w_ref =  twist * Vector3.BACK * 0.6 + twist * Vector3(0.12 if i == 0 else -0.12, 0.0, 0.0)
	if toes.length() > 0.01:
		w_ref += toes.normalized() * 0.4
	w_ref = (w_ref - u0 * w_ref.dot(u0)).normalized()
	var w0 =  (w_meas + w_ref * KNEE_REF).normalized()
	var h0 =  w0.cross(u0).normalized()
	var ankle =  foot_t.origin
	var v =  ankle - hip
	var dist =  clampf(v.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.9995)
	var u1 =  v.normalized()
	var w1 =  Basis(Quaternion(u0, u1)) * w0
	var tw =  wrapf(_yaw_of(foot_t.basis) - _yaw_of(foot_g.basis), - PI, PI) * KNEE_FOLLOW
	if absf(tw) > 1e-05:
		w1 = w1.rotated(u1, tw)
	w1 = (w1 - u1 * w1.dot(u1)).normalized()
	var along =  (l1 * l1 + dist * dist - l2 * l2) / (2.0 * dist)
	var up =  sqrt(maxf(0.0, l1 * l1 - along * along))
	var knee1 =  hip + u1 * along + w1 * up
	var reach =  knee1 + (ankle - knee1).normalized() * l2
	var h1 =  w1.cross(u1).normalized()
	var thigh_new =  _frame(knee1 - hip, h1) * _frame(knee - hip, h0).transposed() * hip_g.basis
	var shin_new =  _frame(reach - knee1, h1) * _frame(ankle0 - knee, h0).transposed() * knee_g.basis
	_set_rot(skel, hb, thigh_new)
	_set_rot(skel, kb, shin_new)
	_set_rot(skel, fb, foot_t.basis)
	if absf(toe_fix) > 0.0001 and pa != Vector3.ZERO:
		var tg =  skel.get_bone_global_pose(tb)
		_set_rot(skel, tb, Basis(pa, - toe_fix) * tg.basis)
