class_name DollStruggle
extends RefCounted

const HURT =  0.7
const START_AFTER =  0.5
const LEN =  Vector2(3.0, 6.0)
const BURST =  Vector2(0.9, 2.4)
const REST =  Vector2(1.2, 3.4)
const REST_K =  0.2
const ENVELOPE_TAU =  0.3
const STRENGTH =  1.35
const ROLL_SPIN =  1.6
const SPIN_TAU =  0.2
const PARTS =  ["waist", "chestL", "chestU", "neck", "head", "thighL", "shinL", "footL", "thighR", "shinR", "footR", 
	"uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]
const FAR_DOWN =  ["uarmL", "uarmR", "farmL", "farmR", "handL", "handR", "thighL", "thighR"]

var ctrl: RagdollController
var rd: Ragdoll
var active =  false
var level =  0.0

var _ground =  0.0
var _done =  false
var _left =  0.0
var _burst =  false
var _phase_left =  0.0
var _env =  0.0
var _t =  0.0
var _spin =  0.0
var _seed =  Vector4.ZERO
var _driven: Array = []


func _init(controller: RagdollController) -> void :
	ctrl = controller
	rd = controller.ragdoll


func writhe(t: float, env: float, supine: bool) -> Dictionary:
	if _seed == Vector4.ZERO:
		_seed = Vector4(randf() * TAU, randf() * TAU, randf() * TAU, randf() * TAU)
	var keep_t =  _t
	var keep_env =  _env
	_t = t
	_env = env
	var out =  _supine() if supine else _prone()
	_t = keep_t
	_env = keep_env
	return out


func tick(dt: float, air: bool, supine: bool) -> void :
	if ctrl.ground.owns(air):
		stop()
		_ground = 0.0
		_done = false
		return
	if not _able(air):
		stop()
		_ground = 0.0
		_done = false
		return
	_ground += dt
	if _ground < START_AFTER or _done:
		return
	if not active:
		active = true
		_left = randf_range(LEN.x, LEN.y) * lerpf(1.0, 1.6, _hurt())
		_burst = true
		_phase_left = randf_range(BURST.x, BURST.y)
		_env = 0.0
		_seed = Vector4(randf() * TAU, randf() * TAU, randf() * TAU, randf() * TAU)
	var lasting =  not _can_rise()
	if not lasting:
		_left -= dt
		if _left <= 0.0:
			stop()
			_done = true
			return
	_t += dt
	_phase_left -= dt
	if _phase_left <= 0.0:
		_burst = not _burst
		_phase_left = randf_range(BURST.x, BURST.y) if _burst else randf_range(REST.x, REST.y) * lerpf(1.0, 2.0, 1.0 - ctrl.vigor)
	var want =  1.0 if _burst else REST_K
	_env += (want - _env) * (1.0 - exp( - dt / ENVELOPE_TAU))
	var roll =  absf(rd.body("pelvis").angular_velocity.dot(rd.body("pelvis").global_basis.y.normalized()))
	_spin += (roll - _spin) * (1.0 - exp( - dt / SPIN_TAU))
	var calm =  clampf(1.0 - (_spin - ROLL_SPIN * 0.5) / ROLL_SPIN, 0.0, 1.0)
	level = _env * _hurt() * calm
	var pose =  _supine() if supine else _prone()
	var s =  ctrl.profile.ground_strength * (1.0 - ctrl._stun) * ctrl.vigor * lerpf(1.0, STRENGTH, level)
	_driven.clear()
	for part in pose:
		if not rd.bodies.has(part) or not rd.is_attached(part) or rd.free_parts.has(part):
			continue
		var base =  rd.target_rel(part)
		var want_q: Quaternion = ctrl._rest_rel(part) * (pose[part] as Quaternion)
		rd.pose_override[part] = base.slerp(want_q, clampf(level * 1.4, 0.0, 1.0))
		rd.strength[part] = s
		_driven.append(part)


func stop() -> void :
	if not active:
		return
	active = false
	level = 0.0
	for part in _driven:
		rd.pose_override.erase(part)
	_driven.clear()


func _able(air: bool) -> bool:
	if air or ctrl.dead or ctrl.state != RagdollController.State.DYNAMIC or ctrl.getup_on_request:
		return false
	if ctrl._prep or ctrl.seated or ctrl._wet or ctrl._takeoff != null or ctrl._stagger_body != null or rd.held():
		return false
	if ctrl.dying and ctrl.vigor < RagdollController.SPASM_BELOW:
		return false
	return ctrl.vigor < HURT or not ctrl.injury.can_stand()


func _can_rise() -> bool:
	return not ctrl.dying and ctrl.vigor >= RagdollController.CRITICAL and ctrl.injury.can_stand()


func _hurt() -> float:
	return clampf((HURT - ctrl.vigor) / (HURT - RagdollController.SPASM_BELOW) * 0.6 + 0.4, 0.4, 1.0)\
	* clampf(ctrl.vigor / 0.5, 0.35, 1.0)


func _wave(f: float, p: float) -> float:
	var a =  sin(_t * f + p) * 0.62 + sin(_t * f * 1.73 + p * 2.1) * 0.38
	return 0.5 + 0.5 * a


static func _flex(part: String, deg: float) -> Quaternion:
	var sgn =  -1.0 if part in FAR_DOWN else 1.0
	return Quaternion(Vector3.RIGHT, sgn * deg_to_rad(deg))


static func _out(part: String, deg: float) -> Quaternion:
	return Quaternion(Vector3.BACK, (-1.0 if part.ends_with("L") else 1.0) * deg_to_rad(deg))


static func _twist(deg: float) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(deg))


func _supine() -> Dictionary:
	var f =  lerpf(1.6, 3.4, _env)
	var out =  {}
	var curl =  _wave(f * 0.55, _seed.x)
	for i in 3:
		var bone: String = ["waist", "chestL", "chestU"][i]
		out[bone] = _flex(bone, lerpf(-7.0, 11.0, curl))
	var lift =  _wave(f * 0.7, _seed.y)
	out["neck"] = _flex("neck", lerpf(4.0, 24.0, lift))
	out["head"] = _flex("head", lerpf(0.0, 12.0, lift)) * _twist(lerpf(-14.0, 14.0, _wave(f * 0.4, _seed.z)))
	for side in ["L", "R"]:
		var ph =  _seed.w + (PI if side == "R" else 0.0)
		var u =  _wave(f, ph)
		var t: String = "thigh" + side
		var sh: String = "shin" + side
		out[t] = _flex(t, lerpf(8.0, 62.0, u)) * _out(t, lerpf(4.0, 10.0, u))
		out[sh] = _flex(sh, lerpf(12.0, 105.0, pow(u, 0.8)))
		out["foot" + side] = _flex("foot" + side, lerpf(-5.0, 15.0, u))
		var a =  _wave(f * 0.8, ph + 1.3)
		var ua: String = "uarm" + side
		var fa: String = "farm" + side
		out[ua] = _flex(ua, lerpf(-25.0, 15.0, a)) * _out(ua, lerpf(18.0, 42.0, 1.0 - a))
		out[fa] = _flex(fa, lerpf(25.0, 95.0, a))
		out["hand" + side] = _flex("hand" + side, lerpf(-15.0, 25.0, _wave(f * 1.3, ph + 2.0)))
	return out


func _prone() -> Dictionary:
	var f =  lerpf(1.4, 3.0, _env)
	var out =  {}
	var push =  _wave(f * 0.6, _seed.x)
	for i in 3:
		var bone: String = ["waist", "chestL", "chestU"][i]
		out[bone] = _flex(bone, lerpf(-2.0, -9.0, push))
	out["neck"] = _flex("neck", lerpf(-6.0, -24.0, push))
	out["head"] = _flex("head", lerpf(0.0, -14.0, push)) * _twist(lerpf(-12.0, 12.0, _wave(f * 0.35, _seed.z)))
	for side in ["L", "R"]:
		var ph =  _seed.w + (PI if side == "R" else 0.0)
		var ua: String = "uarm" + side
		var fa: String = "farm" + side
		var arm =  clampf(push + (_wave(f * 0.9, ph) - 0.5) * 0.5, 0.0, 1.0)
		out[ua] = _flex(ua, lerpf(55.0, 80.0, arm)) * _out(ua, lerpf(40.0, 25.0, arm))
		out[fa] = _flex(fa, lerpf(100.0, 25.0, arm))
		out["hand" + side] = _flex("hand" + side, lerpf(-30.0, -50.0, arm))
		var u =  _wave(f * 0.8, ph + 0.7)
		var t: String = "thigh" + side
		var sh: String = "shin" + side
		out[t] = _flex(t, lerpf(0.0, 45.0, u * u)) * _out(t, lerpf(5.0, 14.0, u))
		out[sh] = _flex(sh, lerpf(20.0, 95.0, u))
		out["foot" + side] = _flex("foot" + side, lerpf(-20.0, 5.0, u))
	return out
