class_name ItemToss
extends RefCounted

enum {IDLE, WIND, THROW}

const WIND_TIME =  0.16
const THROW_TIME =  0.2
const FOLLOW_TIME =  0.3
const BODY_TIME =  0.45
const RELEASE_AT =  0.6
const PITCH_MIN =  -0.6
const PITCH_MAX =  0.35
const GATHER =  Vector3(-0.04, 0.05, 0.06)
const GATHER_PITCH =  0.12
const AIM =  Vector3(-0.15, 0.1, -1.0)
const OUT_K =  0.95
const MIN_TRAVEL =  0.3
const OUT_PITCH =  -0.05
const REACH_K =  0.97
const WRIST =  0.068
const LEFT_FROM =  0.95
const LEFT_TO =  1.03
const POLE =  Vector3(0.35, -1.0, 0.1)
const SPEED_MAX =  9.0
const SPIN_MAX =  20.0

var item: FPItem
var released =  false
var _phase =  IDLE
var _t =  0.0
var _auth =  false
var _captured =  false
var _doomed =  false
var _s0 =  Transform3D.IDENTITY
var _g_in_hand =  Transform3D.IDENTITY
var _l_in_hand =  Transform3D.IDENTITY
var _k1 =  1.0
var _let =  1.0
var _l_hold =  Transform3D.IDENTITY
var _l_k =  0.0
var _prev =  Transform3D.IDENTITY
var _prev_ok =  false
var _body =  {}
var _fov =  0.0


static func _mj(u: float) -> float:
	var x =  clampf(u, 0.0, 1.0)
	return x * x * x * (10.0 + x * (-15.0 + 6.0 * x))


static func can_toss(p: Player, w: FPItem) -> bool:
	if FpsRules.on:
		return false
	if p == null or w == null or w != p.weapon or not Inventory.droppable(w):
		return false
	if p.is_down() or not p.trigger_hand() or p.avatar == null or p.avatar.arm_ik == null:
		return false
	if p.toss.active() or p.reach.active() or p.pickup.active():
		return false
	return w.equipped and w.equip_progress() >= 1.0 and w.clip == ""


func active() -> bool:
	return _phase != IDLE


func holding() -> bool:
	return _phase != IDLE and not released


func holds(w: FPItem) -> bool:
	return holding() and item == w


func doom() -> void :
	_doomed = true


func begin(p: Player, w: FPItem, auth: bool, force =  false) -> bool:
	if FpsRules.on:
		return false
	if force:
		if p == null or w == null or w != p.weapon or not Inventory.droppable(w) or p.is_down() or active():
			return false
		if p.avatar == null or p.avatar.arm_ik == null:
			return false
	elif not can_toss(p, w):
		return false
	item = w
	_auth = auth
	_phase = WIND
	_t = 0.0
	released = false
	_captured = false
	_doomed = false
	_prev_ok = false
	_let = 1.0
	w.cancel_inspect()
	if w.clip != "":
		w.clip = ""
	w.trigger = false
	w.ads = false
	return true


func stop(p: Player) -> void :
	var doomed =  _doomed and not released and is_instance_valid(item)
	var w =  item
	_phase = IDLE
	item = null
	_doomed = false
	if doomed and p != null:
		p.take_out(w)


static func _hold(p: Player) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(clampf(p.pitch, PITCH_MIN, PITCH_MAX), p.yaw, 0.0)), p.camera.global_position)


func _hand(shoulder: Vector3, reach: float) -> Transform3D:
	var u_wind =  _mj(_t / WIND_TIME)
	var u_throw =  _mj((_t - WIND_TIME) / THROW_TIME)
	var dir =  AIM.normalized()
	var r =  reach * OUT_K
	var gather =  _s0.origin + GATHER
	var out_len =  _travel(gather - shoulder, dir, r)
	if out_len < MIN_TRAVEL:
		gather -= dir * (MIN_TRAVEL - out_len)
		out_len = _travel(gather - shoulder, dir, r)
	var out =  gather + dir * out_len
	var pos =  _s0.origin.lerp(gather, u_wind).lerp(out, u_throw)
	var pitch =  lerpf(lerpf(0.0, GATHER_PITCH, u_wind), OUT_PITCH, u_throw)
	var h =  Transform3D(Basis(Vector3.RIGHT, pitch) * _s0.basis, pos)
	var wrist =  h * Vector3(0.0, 0.0, WRIST)
	var off =  wrist - shoulder
	var limit =  reach * REACH_K
	if off.length() > limit:
		h.origin -= off - off.normalized() * limit
	return h


static func _travel(rel: Vector3, dir: Vector3, r: float) -> float:
	var b =  rel.dot(dir)
	return maxf(0.0, - b + sqrt(maxf(0.0, b * b - rel.length_squared() + r * r)))


func apply(dt: float, p: Player) -> void :
	if _phase == IDLE:
		return
	var ik: SkeletonModifier3D = p.avatar.arm_ik if p.avatar != null else null
	if ik == null or p.is_down() or p.camera == null:
		stop(p)
		return
	if not released and ( not is_instance_valid(item) or p.weapon != item):
		stop(p)
		return
	if _captured:
		_t += dt * maxf(p.handling_rate(), 0.1)
	var hold =  _hold(p)
	var inv =  hold.affine_inverse()
	if not _captured:
		_captured = true
		_s0 = inv * ik.hand_sockets[0]
		_g_in_hand = ik.hand_sockets[0].affine_inverse() * item.global_transform
		_l_in_hand = ik.hand_sockets[0].affine_inverse() * ik.hand_sockets[1]
		_k1 = clampf(ik.arm_weight, 0.0, 1.0) * ik.arm_weights[1]
	var shoulder_r: Vector3 = ik.shoulder_world[0] if ik.shoulder_world[0] != Vector3.ZERO else ik.animated_shoulder(0)
	var hand_h =  _hand(inv * shoulder_r, ik.arm_reach[0])
	var hand =  hold * hand_h
	var pole =  (hold.basis * POLE).normalized()

	if not released:
		var g =  hand * _g_in_hand
		item.global_transform = g
		ik.hand_sockets[0] = hand
		ik.pole_dirs[0] = ik.pole_dirs[0].lerp(pole, _mj(_t / WIND_TIME)).normalized()
		ik.arm_weights[0] = 1.0
		var left =  hand * _l_in_hand
		var shoulder_l: Vector3 = ik.shoulder_world[1] if ik.shoulder_world[1] != Vector3.ZERO else ik.animated_shoulder(1)
		var need =  (left * Vector3(0.0, 0.0, WRIST)).distance_to(shoulder_l) / maxf(ik.arm_reach[1], 0.01)
		_let = minf(_let, 1.0 - smoothstep(LEFT_FROM, LEFT_TO, need))
		ik.hand_sockets[1] = left
		ik.arm_weights[1] = _k1 * _let
		ik.twist_weight *= _let
		_l_hold = inv * left
		_l_k = _k1 * _let
		item.trigger = false
		item.ads = false
		if item.clip != "":
			item.clip = ""
		if (_t - WIND_TIME) / THROW_TIME >= RELEASE_AT:
			_release(p, g, dt)
		else:
			_prev = g
			_prev_ok = true
		return

	var since =  _t - WIND_TIME - THROW_TIME * RELEASE_AT
	if since >= maxf(FOLLOW_TIME, BODY_TIME):
		_phase = IDLE
		item = null
		return
	var w =  1.0 - _mj(since / FOLLOW_TIME)
	var k_arm =  clampf(ik.arm_weight, 0.0, 1.0) if ik.active else 0.0
	var k0: float = k_arm * ik.arm_weights[0]
	var k1: float = k_arm * ik.arm_weights[1]
	var home: Transform3D = ik.hand_sockets[0]
	var home_pole: Vector3 = ik.pole_dirs[0]
	if k0 < 0.999:
		home = ik.animated_socket(0).interpolate_with(ik.hand_sockets[0], k0)
		home_pole = ik.animated_pole(0).lerp(ik.pole_dirs[0], k0)
	var home_l: Transform3D = ik.hand_sockets[1]
	if k1 < 0.999:
		home_l = ik.animated_socket(1).interpolate_with(ik.hand_sockets[1], k1)
	ik.hand_sockets[0] = home.interpolate_with(hand, w)
	var pl =  home_pole.lerp(pole, w)
	ik.pole_dirs[0] = pl.normalized() if pl.length_squared() > 1e-06 else pole
	var wl =  _l_k * w
	ik.hand_sockets[1] = home_l.interpolate_with(hold * _l_hold, clampf(wl, 0.0, 1.0))
	ik.arm_weight = 1.0
	ik.arm_weights[0] = lerpf(k0, 1.0, w)
	ik.arm_weights[1] = lerpf(k1, 1.0, wl)
	var wb =  1.0 - _mj(since / BODY_TIME)
	ik.twist_weight = lerpf(ik.twist_weight, float(_body.get("twist", ik.twist_weight)), wb)
	if p.weapon is FPMelee:
		ik.head_steady = lerpf(ik.head_steady, float(_body.get("steady", 0.0)), wb)
		ik.body_hips = lerpf(ik.body_hips, float(_body.get("hips", 0.0)), wb)
		ik.body_twist = lerpf(ik.body_twist, float(_body.get("body_twist", 0.0)), wb)
		ik.body_lean = lerpf(ik.body_lean, float(_body.get("lean", 0.0)), wb)
		ik.body_side = lerpf(ik.body_side, float(_body.get("side", 0.0)), wb)
		var cf: Array = _body.get("clav_fwd", [0.0, 0.0])
		var cu: Array = _body.get("clav_up", [0.0, 0.0])
		for i in 2:
			ik.clav_fwd[i] = lerpf(ik.clav_fwd[i], float(cf[i]), wb)
			ik.clav_up[i] = lerpf(ik.clav_up[i], float(cu[i]), wb)
	if _fov > 0.0 and p.camera != null:
		p.camera.fov = lerpf(p.camera.fov, _fov, w)


func _release(p: Player, g: Transform3D, dt: float) -> void :
	var v =  Vector3.ZERO
	var spin =  Vector3.ZERO
	if _prev_ok and dt > 0.0001:
		v = (g.origin - _prev.origin) / dt
		var dq =  Quaternion(g.basis.orthonormalized()) * Quaternion(_prev.basis.orthonormalized()).inverse()
		if dq.w < 0.0:
			dq = - dq
		var angle =  dq.get_angle()
		if angle > 1e-05:
			spin = dq.get_axis().normalized() * (angle / dt)
	v = v.limit_length(SPEED_MAX)
	spin = spin.limit_length(SPIN_MAX)
	var ik =  p.avatar.arm_ik
	_body = {"twist": ik.twist_weight, "steady": ik.head_steady, "hips": ik.body_hips, "body_twist": ik.body_twist, 
		"lean": ik.body_lean, "side": ik.body_side, "clav_fwd": ik.clav_fwd.duplicate(), "clav_up": ik.clav_up.duplicate()}
	_fov = p.camera.fov if p.camera != null else 0.0
	var w =  item
	released = true
	_phase = THROW
	p.toss_released(w, g, v, spin, _auth)
	ik.twist_weight = float(_body.twist)
	ik.head_steady = float(_body.steady)
	ik.body_hips = float(_body.hips)
	ik.body_twist = float(_body.body_twist)
	ik.body_lean = float(_body.lean)
	ik.body_side = float(_body.side)
	ik.clav_fwd = (_body.clav_fwd as Array).duplicate()
	ik.clav_up = (_body.clav_up as Array).duplicate()
