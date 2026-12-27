class_name HandReach
extends RefCounted

enum {IDLE, OUT, DWELL, BACK, HOLD}

const OUT_TIME =  0.24
const OUT_MIN =  0.35
const DWELL_TIME =  0.07
const BACK_TIME =  0.32
const BACK_HURRY =  0.16
const TRUNK_TAIL =  0.12
const SKEW =  1.25
const TURN_LEAD =  0.8
const WEIGHT_IN =  0.25
const REACH_K =  0.92
const FAR_EXTRA =  0.035
const FAR_FROM =  0.05
const FAR_FULL =  0.45
const FAR_TAU =  0.1
const TIP =  0.07
const WRIST =  0.068
const NEAR =  0.22
const PRESS =  0.012
const PRESS_TAIL =  0.05
const ARC =  0.035
const ARC_BACK =  -0.7
const ARC_TAU =  0.08
const ARC_STEEP =  0.15
const ARC_LEVEL =  0.45
const WRIST_UP =  deg_to_rad(10.0)
const POLE =  Vector3(-0.5, -0.8, 0.25)
const TWIST =  -0.15
const CLAV_FWD =  0.25
const CLAV_UP =  0.1
const RETARGET_TAU =  0.06
const STALE_MS =  250
const HOLD_OUT =  0.3
const HOLD_MIN =  0.55
const SWAP_TIME =  0.2
const SWAP_LIFT =  0.035
const HOLD_LEAN =  0.32
const LEAN_FROM =  -0.03
const LEAN_FULL =  0.12
const REACH_MISS =  0.3
const REACH_WAIT =  0.35

var _phase =  IDLE
var _pt =  0.0
var _len =  0.0
var _s0 =  0.0
var _r0 =  0.0
var _b0 =  0.0
var _touched =  false
var _at =  Vector3.ZERO
var _aim =  Vector3.ZERO
var _far =  0.0
var _far_want =  -1.0
var _arc_side =  1.0
var _applied =  false
var _last_ms =  0
var _arm =  1
var _grip =  Callable()
var _was_grip =  Transform3D.IDENTITY
var _swap =  1.0
var _swap_len =  SWAP_TIME
var _last_grip =  Transform3D.IDENTITY
var _has_grip =  false
var _frozen =  false
var _lean_added =  0.0
var _lean_left =  0.0
var _leans =  true
var _q_last =  Quaternion.IDENTITY


static func _mj(u: float) -> float:
	var x =  clampf(u, 0.0, 1.0)
	return x * x * x * (10.0 + x * (-15.0 + 6.0 * x))


static func _skew(u: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), SKEW)


func active() -> bool:
	return _phase != IDLE


func holding() -> bool:
	return _phase == HOLD and _swap >= 1.0


func gripping() -> bool:
	return _grip.is_valid() and _phase != BACK and _phase != IDLE


func arm() -> int:
	return _arm


static func hand_ok(p: Player, arm_i: int) -> bool:
	return p.trigger_hand() if arm_i == 0 else p.support_hand()


static func reaches(p: Player, arms: Array, at: Vector3) -> bool:
	if p.avatar == null:
		return false
	for a in arms:
		var hand =  p.avatar.part("handR" if int(a) == 1 else "handL")
		if hand == null or hand.global_position.distance_to(at) > REACH_MISS:
			return false
	return true


static func can_play(p: Player) -> bool:
	if p == null or p.avatar == null or p.avatar.arm_ik == null or p.is_down():
		return false
	if not (p.trigger_hand() and p.support_hand()) or p.toss.active():
		return false
	var w =  p.weapon
	if w != null and w.equipped:
		w.cancel_inspect()
		if w.clip != "":
			return false
	return true


static func can_hold(p: Player, arm_i: int) -> bool:
	if p == null or p.avatar == null or p.avatar.arm_ik == null or p.is_down():
		return false
	if not hand_ok(p, arm_i) or p.toss.active():
		return false
	var w =  p.weapon
	if w != null and w.equipped:
		w.cancel_inspect()
		if w.clip != "":
			return false
	return true


func begin(p: Player, at: Vector3) -> float:
	if not can_play(p):
		return -1.0
	if _grip.is_valid() or _arm != 1:
		stop(p.avatar.arm_ik)
	var s =  _s()
	var r =  _r()
	var b =  _b()
	_at = at
	_far_want = -1.0
	if _phase == IDLE:
		_aim = at
		_arc_side = 1.0
		_applied = false
	if _phase == OUT:
		return (_len - _pt) / maxf(p.handling_rate(), 0.1)
	_s0 = s
	_r0 = r
	_b0 = b
	_phase = OUT
	_pt = 0.0
	_len = OUT_TIME * maxf(OUT_MIN, 1.0 - s)
	_touched = false
	return _len / maxf(p.handling_rate(), 0.1)


func hold(p: Player, grip: Callable, arm_i: int, out =  HOLD_OUT, leans =  true) -> float:
	if not grip.is_valid():
		return -1.0
	if leans and not can_hold(p, arm_i):
		return -1.0
	if not leans and (p == null or p.avatar == null or p.avatar.arm_ik == null or p.is_down() or not hand_ok(p, arm_i)):
		return -1.0
	if _phase != IDLE and (_arm != arm_i or not _grip.is_valid()):
		stop(p.avatar.arm_ik)
	_leans = leans
	if _grip.is_valid() and (_phase == OUT or _phase == HOLD):
		_was_grip = _cur_grip()
		_grip = grip
		_swap = 0.0
		_swap_len = SWAP_TIME if leans else maxf(SWAP_TIME, out)
		_frozen = false
		return (SWAP_TIME if _phase == HOLD else _len - _pt) / maxf(p.handling_rate(), 0.1)
	var s =  _s()
	var r =  _r()
	var b =  _b()
	var carry_on =  not leans and _phase == BACK and _grip.is_valid() and _has_grip
	_was_grip = _last_grip
	_arm = arm_i
	_grip = grip
	_swap = 0.0 if carry_on else 1.0
	_swap_len = maxf(SWAP_TIME, out)
	_frozen = false
	_has_grip = false
	var xf: Transform3D = grip.call()
	_at = xf.origin
	_far_want = -1.0
	if _phase == IDLE:
		_aim = _at
		_arc_side = 1.0
		_applied = false
	_s0 = s
	_r0 = r
	_b0 = b
	_phase = OUT
	_pt = 0.0
	_len = out * (maxf(HOLD_MIN, 1.0 - s) if leans else 1.0)
	_touched = false
	return _len / maxf(p.handling_rate(), 0.1)


func let_go(hurry =  false) -> void :
	if not _grip.is_valid() or _phase == IDLE or _phase == BACK:
		return
	if _has_grip:
		_last_grip = _cur_grip()
	_frozen = true
	_back(BACK_HURRY if hurry else BACK_TIME)


func stop(ik: SkeletonModifier3D) -> void :
	_phase = IDLE
	_applied = false
	_grip = Callable()
	_frozen = false
	_has_grip = false
	_swap = 1.0
	_arm = 1
	if ik != null:
		ik.reach_twist = 0.0
		ik.reach_clav = Vector2.ZERO
		ik.set(&"reach_soft", Vector2.ZERO)
		if _lean_added != 0.0 and is_equal_approx(float(ik.body_lean), _lean_left):
			ik.body_lean = float(ik.body_lean) - _lean_added
	_lean_added = 0.0


func _cur_grip() -> Transform3D:
	if _frozen or not _grip.is_valid():
		return _last_grip
	var xf: Transform3D = _grip.call()
	if _swap < 1.0:
		var k =  _mj(_swap)
		var mid =  _was_grip.interpolate_with(xf, k)
		mid.origin += _was_grip.basis.y.normalized().lerp(xf.basis.y.normalized(), k) * (SWAP_LIFT * 4.0 * k * (1.0 - k))
		xf = mid
	_last_grip = xf
	_has_grip = true
	return xf


func _s() -> float:
	match _phase:
		OUT:
			return lerpf(_s0, 1.0, _mj(_skew(_pt / _len)))
		DWELL, HOLD:
			return 1.0
		BACK:
			return _s0 * (1.0 - _mj(_pt / _len))
	return 0.0


func _r() -> float:
	match _phase:
		OUT:
			return lerpf(_r0, 1.0, _mj(_skew(_pt / (_len * TURN_LEAD))))
		DWELL, HOLD:
			return 1.0
		BACK:
			return _r0 * (1.0 - _mj(_pt / (_len * TURN_LEAD)))
	return 0.0


func _b() -> float:
	match _phase:
		OUT:
			return lerpf(_b0, 1.0, _mj(_pt / _len))
		DWELL, HOLD:
			return 1.0
		BACK:
			return _b0 * (1.0 - _mj(_pt / (_len + TRUNK_TAIL)))
	return 0.0


func _press() -> float:
	if not _touched or _grip.is_valid():
		return 0.0
	var c =  _pt if _phase == DWELL else (DWELL_TIME + _pt if _phase == BACK else -1.0)
	var span =  DWELL_TIME + PRESS_TAIL
	if c < 0.0 or c > span:
		return 0.0
	var k =  sin(PI * c / span)
	return PRESS * k * k


func _back(span: float) -> void :
	_s0 = _s()
	_r0 = _r()
	_b0 = _b()
	_phase = BACK
	_pt = 0.0
	_len = span


func _advance(step: float, busy: bool) -> void :
	if busy and (_leans or not _grip.is_valid()) and (_phase == OUT or _phase == DWELL or _phase == HOLD):
		if _grip.is_valid():
			let_go(true)
		else:
			_back(BACK_HURRY)
	_pt += step
	if _swap < 1.0:
		_swap = minf(1.0, _swap + step / _swap_len)
	if _phase == OUT and _pt >= _len:
		_pt -= _len
		_touched = true
		if _grip.is_valid():
			_phase = HOLD
		else:
			_phase = DWELL
	if _phase == DWELL and _pt >= DWELL_TIME:
		var rest =  _pt - DWELL_TIME
		_back(BACK_TIME)
		_pt = rest
	if _phase == BACK and _pt >= _len + TRUNK_TAIL:
		_phase = IDLE


func apply(dt: float, p: Player) -> void :
	if _phase == IDLE:
		return
	var ik: SkeletonModifier3D = p.avatar.arm_ik if p.avatar != null else null
	var now =  Time.get_ticks_msec()
	if _applied and now - _last_ms > STALE_MS:
		stop(ik)
		return
	var hands_ok =  hand_ok(p, _arm) if _grip.is_valid() else (p.trigger_hand() and p.support_hand())
	if ik == null or p.is_down() or not hands_ok:
		stop(ik)
		return
	_last_ms = now
	var w =  p.weapon
	var busy =  w != null and w.equipped and w.clip != ""
	if _applied:
		_advance(dt * p.handling_rate(), busy)
	if _phase == IDLE:
		stop(ik)
		return

	var a =  _arm
	var o =  1 - a
	var was_on =  ik.active
	if not was_on:
		ik.active = true
		ik.arm_weight = 0.0
		ik.twist_weight = 0.0
		ik.recoil_lean = 0.0
		ik.recoil_twist = 0.0
	var k_arm =  clampf(ik.arm_weight, 0.0, 1.0)
	var k_o: float = k_arm * ik.arm_weights[o]
	var k_a: float = k_arm * ik.arm_weights[a]
	var home: Transform3D = ik.hand_sockets[a]
	var home_pole: Vector3 = ik.pole_dirs[a]
	if k_a < 0.999:
		home = ik.animated_socket(a).interpolate_with(ik.hand_sockets[a], k_a)
		home_pole = ik.animated_pole(a).lerp(ik.pole_dirs[a], k_a)

	var gripped =  Transform3D.IDENTITY
	if _grip.is_valid():
		gripped = _cur_grip()
		_at = gripped.origin
		_aim = _at
	else:
		_aim = _aim.lerp(_at, 1.0 - exp( - dt / RETARGET_TAU))
	var shoulder: Vector3 = ik.shoulder_world[a] if _applied and ik.shoulder_world[a] != Vector3.ZERO\
	else ik.animated_shoulder(a)
	var face =  p.avatar.global_basis.z
	var body =  Basis(Vector3.UP, atan2( - face.x, - face.z))
	if _grip.is_valid():
		var wr =  gripped.origin + gripped.basis.z.normalized() * WRIST
		var over_g: float = (ik.animated_shoulder(a) as Vector3).distance_to(wr) - ik.arm_reach[a] * REACH_K
		_far_want = smoothstep(LEAN_FROM, LEAN_FULL, over_g)
		if not _applied:
			_far = _far_want
	elif _far_want < 0.0:
		var over: float = shoulder.distance_to(_at) - (ik.arm_reach[a] * REACH_K + WRIST + TIP)
		_far_want = smoothstep(FAR_FROM, FAR_FULL, over)
		if not _applied:
			_far = _far_want
	_far = lerpf(_far, _far_want, 1.0 - exp( - dt / FAR_TAU))

	var side =  -1.0 if a == 1 else 1.0
	var pole =  (body * Vector3(POLE.x * - side, POLE.y, POLE.z)).normalized()
	var touch: Transform3D
	var fingers: Vector3
	if _grip.is_valid():
		touch = Transform3D(gripped.basis.orthonormalized(), gripped.origin)
		fingers = - touch.basis.z
	else:
		var to =  _aim - shoulder
		var dist =  to.length()
		var d =  to / dist if dist > 0.0001 else body * Vector3.FORWARD
		var reach_r: float = ik.arm_reach[a] * REACH_K + FAR_EXTRA * _far
		var wrist =  shoulder + d * clampf(dist - TIP - WRIST, NEAR, reach_r)
		var pole_perp =  pole - d * pole.dot(d)
		if pole_perp.length() < 0.2:
			var alt =  body * Vector3.BACK
			pole_perp = alt - d * alt.dot(d)
		pole_perp = pole_perp.normalized()
		var palm =  pole_perp.cross(d).normalized()
		var back =  - palm
		fingers = d * cos(WRIST_UP) + back * sin(WRIST_UP)
		var top =  back * cos(WRIST_UP) - d * sin(WRIST_UP)
		var z =  - fingers
		touch = Transform3D(Basis(top.cross(z), top, z).orthonormalized(), wrist + fingers * WRIST)

	var s =  _s()
	var r =  _r()
	var b =  _b()
	_arc_side = lerpf(_arc_side, ARC_BACK if _phase == BACK else 1.0, 1.0 - exp( - dt / ARC_TAU))
	var path =  touch.origin - home.origin
	var up =  Vector3.UP
	if path.length_squared() > 1e-06:
		var pd =  path.normalized()
		up = up - pd * up.dot(pd)
		var flat =  up.length()
		up = up / flat * smoothstep(ARC_STEEP, ARC_LEVEL, flat) if flat > 0.0001 else Vector3.ZERO
	var pos =  home.origin.lerp(touch.origin, s) + up * (ARC * 4.0 * s * (1.0 - s) * _arc_side) + fingers * _press()
	var qh =  Quaternion(home.basis.orthonormalized())
	var qt =  Quaternion(touch.basis)
	if qh.dot(qt) < 0.0:
		qt = - qt
	var q =  qh.slerpni(qt, r)
	if _applied:
		var q2 =  qh.slerpni( - qt, r)
		if absf(q2.dot(_q_last)) > absf(q.dot(_q_last)):
			q = q2
	_q_last = q
	ik.hand_sockets[a] = Transform3D(Basis(q), pos)
	var pl =  home_pole.lerp(pole, s)
	ik.pole_dirs[a] = pl.normalized() if pl.length_squared() > 1e-06 else pole
	if k_arm < 0.999:
		ik.arm_weight = 1.0
		ik.arm_weights[o] = k_o
	ik.arm_weights[a] = lerpf(k_a, 1.0, _mj(s / WEIGHT_IN))
	ik.reach_twist = TWIST * - side * _far * b
	ik.reach_clav = Vector2(CLAV_FWD, CLAV_UP) * (_far * b) if a == 1 else Vector2.ZERO
	var soft =  _mj(s / WEIGHT_IN)
	ik.set(&"reach_soft", Vector2(soft, 0.0) if a == 0 else Vector2(0.0, soft))
	var lean =  HOLD_LEAN * _far * b if _grip.is_valid() and _leans else 0.0
	var base =  float(ik.body_lean)
	if is_equal_approx(base, _lean_left):
		base -= _lean_added
	_lean_added = lean
	_lean_left = base + lean
	ik.body_lean = _lean_left
	_applied = true
