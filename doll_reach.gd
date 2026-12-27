


























class_name DollReach
extends RefCounted

const CLUTCHABLE =  ["pelvis", "waist", "chestL", "chestU", "neck", 
	"uarmL", "uarmR", "farmL", "farmR", "head"]

const TWO_HANDS =  ["pelvis", "waist", "chestL", "chestU", "neck"]

const HAND_HALF =  Vector3(0.05, 0.07, 0.04)

const CLEAR =  0.004


const BACK_Z =  -0.35
const UNDER_Y =  -0.45


const ELBOW_MIN =  12.0
const ELBOW_MAX =  140.0
const TWIST_MAX =  75.0
const WRIST_MAX =  55.0

const DELAY =  0.12
const SECOND_AFTER =  0.08


const REACH_BASE =  0.18
const REACH_PER_M =  0.45
const REACH_T =  Vector2(0.25, 0.45)

const PRE =  0.04
const PRESS_T =  0.08



const STICK_FAR =  0.3
const STICK_FULL =  0.1
const STICK_FREQ =  18.0
const STICK_FORCE =  60.0



const STICK_MASS =  0.5

const TORN =  0.08
const TORN_T =  0.15

const LET_GO_T =  0.35

const WEAK =  0.25

const FOLLOW_TAU =  0.05

const THROWN =  2.2

const COMFORT =  0.4



const LOOK_WOUND =  Vector2(0.25, 0.8)
const LOOK_AWAY =  Vector2(0.6, 1.7)
const LOOK_TURN =  0.6

const RETRY_AFTER =  0.6
const NECK_THROWN =  2.5

const TRUNK =  ["pelvis", "waist", "chestL", "chestU"]

const CRADLE_ACROSS =  0.1
const CRADLE_OFF =  0.08

const STAND_STRENGTH =  1.25
const STAND_STICK =  1.5
const MOVE_STRENGTH =  2.0
const MOVE_STICK =  3.0
const MOVE_TORN =  0.14
const MOVE_TORN_T =  0.4
const CRADLE_K =  0.8
const CRADLE_WAIT =  1.2
const CRADLE_SPOTS =  [Vector3(0.0, 0.13, 0.1), Vector3(0.0, 0.0, 0.08), Vector3(-0.08, 0.13, 0.1), 
	Vector3(-0.05, 0.0, 0.08), Vector3(0.0, 0.26, 0.12), Vector3(-0.08, 0.26, 0.12), Vector3(-0.1, 0.0, 0.08)]
const CRADLE_GOOD =  0.0
const GAP_GOOD =  0.03
const CRADLE_FACE =  -0.35
const ROM_OK =  0.03
const ROM_REACH =  0.1
const POLE_STEPS =  12
const CRADLE_NEAR =  0.07
const PATH_CLEAR =  0.05
const TORN_T_CRADLE =  0.4
const SHIFTS =  [Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(-0.025, 0.0), Vector2(0.0, 0.035), 
	Vector2(0.0, -0.035), Vector2(0.025, 0.035), Vector2(-0.025, 0.035), Vector2(0.025, -0.035), 
	Vector2(-0.025, -0.035), Vector2(0.0, 0.06), Vector2(0.0, -0.06)]
const FIT_FOR =  0.3
const FIT_FAIL_FOR =  4.0
const FIT_KEEP =  1.0
const FIT_BUDGET_US =  4000
const SEARCH_FREE =  2
const SEARCH_TICK_US =  1500

static var search_cap =  true
static var _search_tick =  -1
static var _search_n =  0
static var _search_us =  0
const ARM_R =  0.055
const UARM_HITS =  ["waist", "pelvis"]
const FARM_HITS =  ["chestL", "waist", "pelvis"]
const LEAN_TRUNK =  Vector4(1.1, 0.25, 0.12, 0.12)
const LEAN_STEPS =  [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
const LEAN_REACH =  0.92
const DOWN_HOLD =  Vector2(2.5, 4.5)
const APPROACH =  0.1
const ARRIVE_T =  0.6
const IK_WAIT =  0.3

var inj: DollInjury
var ctrl: RagdollController
var rd: Ragdoll


var hands: Dictionary = {}

var look =  Vector3.ZERO
var look_k =  0.0

var stats =  {"starts": 0, "torn": 0}

var _t =  0.0
var _hit_t =  -100.0
var _cool =  {"L": 0.0, "R": 0.0}
var _stacked =  false
var _look_at_wound =  true
var _look_left =  0.0
var _fit_serial =  0
var _fits =  {}
var _gated =  false


func _init(injury: DollInjury) -> void :
	inj = injury
	ctrl = injury.ctrl
	rd = injury.rd


static func arm(side: String) -> Array:
	return ["uarm" + side, "farm" + side, "hand" + side]



func on_hit() -> void :
	_hit_t = _t
	_fit_serial += 1





func would_reach(part: String, pos: Vector3, dir: Vector3) -> bool:
	if not part in CLUTCHABLE or not rd.bodies.has(part):
		return false
	var body =  rd.body(part)
	var local =  body.global_transform.affine_inverse() * pos
	var w =  {"part": part, "local": local, "dir": _face_normal(part, local, body.global_basis.inverse() * - dir)}
	for side in ["L", "R"]:
		if _can_reach(w, side, false):
			return true
	return false



func busy() -> bool:
	for side in hands:
		if (hands[side] as Dictionary).phase != "let_go":
			return true
	return false


func to_feet() -> Array:
	if not ctrl.profile.clutch_wound or ctrl.getup_on_request or ctrl.dead:
		drop_all()
		return []
	for side in hands:
		(hands[side] as Dictionary).anim = true
	return driven_parts()



func drop_all() -> void :
	for side in hands.keys():
		_drop(side)
	_end_stack()
	look_k = 0.0




func tick(dt: float) -> void :
	_t += dt
	for side in _cool:
		_cool[side] = maxf(0.0, float(_cool[side]) - dt)
	var b =  rd.bleeding
	var p =  ctrl.profile
	if b == null or not p.clutch_wound or not _allowed():
		if not hands.is_empty():
			drop_all()
		look_k = 0.0
		_tick_lean()
		return
	_choose(b)
	for side in hands.keys():
		_drive(side, dt)
	_tick_look(dt)
	_tick_lean()


func _tick_lean() -> void :
	var lean: ClutchLean = ctrl.avatar.clutch_lean
	if lean == null:
		return
	var want =  Vector4.ZERO
	if _standing():
		for side in hands:
			var h: Dictionary = hands[side]
			if h.phase != "let_go" and h.has("lean") and absf((h.lean as Vector4).x) > absf(want.x):
				want = h.lean as Vector4
				lean.curl = 1.0
	lean.want = want
	rd.follow_lean = _standing() and lean.busy()


func _lean_fit(w: Dictionary, side: String, stack: bool) -> Vector2:
	var key =  "%s|%s|%s|%s|%s" % [w.part, w.local, w.dir, side, stack]
	var got: Array = _fits.get(key, [])
	if not got.is_empty() and _t - float(got[0]) < FIT_FOR:
		return got[1]
	if not _search_ok():
		return Vector2(-1.0, 0.0)
	var t0 =  Time.get_ticks_usec()
	var fit =  _lean_search(w, side, stack)
	_searched(t0)
	if _fits.size() > 16:
		_fits.clear()
	_fits[key] = [_t, fit]
	return fit


func _lean_search(w: Dictionary, side: String, stack: bool) -> Vector2:
	var lean: ClutchLean = ctrl.avatar.clutch_lean
	var part =  str(w.part)
	if lean == null or not _standing() or not part in TRUNK or not rd.bodies.has(part):
		return Vector2(-1.0, 0.0)
	var pb =  str(DollGeometry.PARTS[part].bone).trim_prefix("mixamorig_")
	var cb =  str(DollGeometry.PARTS["chestU"].bone).trim_prefix("mixamorig_")
	var skel: Skeleton3D = ctrl.avatar.skeleton
	var g =  lean.read(skel)
	if not g.has(pb):
		return Vector2(-1.0, 0.0)
	var sg =  skel.global_transform
	var unit =  ClutchLean.unit(skel)
	var hn: Transform3D = rd._home_n[part]
	var hc: Transform3D = rd._home_n["chestU"]
	var so =  rd.joint_offset("uarm" + side, "chestU")
	var local: Vector3 = w.local
	var lift =  HAND_HALF.z + CLEAR + (HAND_HALF.z * 2.0 + CLEAR if stack else 0.0)
	var reach =  _arm_len(side) * LEAN_REACH
	var sgn =  _lean_sign(g, pb, hn, local)
	for k in LEAN_STEPS:
		var out =  lean.solve(g, _lean_x(float(k), sgn), unit, 1.0)
		var px =  sg * (out[pb] as Transform3D) * hn
		px = Transform3D(px.basis.orthonormalized(), px.origin)
		var cx =  sg * (out[cb] as Transform3D) * hc
		cx = Transform3D(cx.basis.orthonormalized(), cx.origin)
		var c =  px * local + (px.basis * (w.dir as Vector3)).normalized() * lift
		var d =  (cx * so).distance_to(c)
		if d <= reach and d >= 0.12:
			return Vector2(float(k), 0.0)
	return Vector2(-1.0, 0.0)


static func _lean_sign(g: Dictionary, pb: String, hn: Transform3D, local: Vector3) -> float:
	var x =  ((g[pb] as Transform3D) * hn * local).x - (g["Hips"] as Transform3D).origin.x
	return signf(x) if absf(x) > 0.03 else 0.0


func _lean_for(w: Dictionary, k: float) -> Vector4:
	if k <= 0.0:
		return Vector4.ZERO
	var part =  str(w.part)
	var pb =  str(DollGeometry.PARTS[part].bone).trim_prefix("mixamorig_")
	var g =  (ctrl.avatar.clutch_lean as ClutchLean).read(ctrl.avatar.skeleton)
	return _lean_x(k, _lean_sign(g, pb, rd._home_n[part], w.local))


static func _lean_x(k: float, sgn: float) -> Vector4:
	return Vector4(LEAN_TRUNK.x * k, LEAN_TRUNK.y * k * sgn, LEAN_TRUNK.z * k * sgn, LEAN_TRUNK.w * k)


func _allowed() -> bool:
	if ctrl.dead or ctrl._prep:
		return false
	if Bodies.armed_drawn(ctrl.avatar.get_parent()):
		return false
	if (ctrl.state != RagdollController.State.DYNAMIC or ctrl._stagger_body != null) and Bodies.surrendered(ctrl.avatar.get_parent()):
		return false
	if ctrl.state != RagdollController.State.DYNAMIC and not _standing():
		return false
	if ctrl._stagger_body != null and not ctrl.profile.clutch_in_stagger:
		return false
	if ctrl.vigor < WEAK and not busy():
		return false
	if ctrl.brace.catching():
		return false
	if _standing():
		return true
	var speed =  rd.body("pelvis").linear_velocity.length()
	if Engine.get_physics_frames() - ctrl.blast_tick <= 1:
		speed = maxf(speed, ctrl.blast_kick)
	if speed > THROWN * (NECK_THROWN if inj.neck_holding() or (busy() and ctrl._stagger_body == null) else 1.0):
		return false
	return ctrl._lowest_part_y() - ctrl._ground_y() <= RagdollController.AIR_CLEARANCE





func _choose(b: DollBleeding) -> void :
	var fresh: Dictionary = {}
	for w in b.wounds:
		if not (w as Dictionary).has("clutch_seen"):
			w["clutch_seen"] = true
			if fresh.is_empty() or float(w.rate) > float(fresh.rate):
				fresh = w
	for side in hands.keys():
		var h: Dictionary = hands[side]
		if h.phase == "let_go":
			continue
		var w: Dictionary = h.w
		var lead: String = h.get("follows", "")
		if lead != "" and ( not hands.has(lead) or (hands[lead] as Dictionary).phase == "let_go"):
			_let_go(side)
			continue
		var gone =  not b.wounds.has(h.get("of", w))
		var still =  _can_cradle(_hurt_arm(str(w.part)), side) if h.has("cfit") else _can_reach(w, side, h.stack)
		if gone or ctrl.vigor < WEAK or not still:
			_let_go(side)
		elif not fresh.is_empty() and lead == "" and float(fresh.rate) > float(w.rate) * 1.6\
		and _reach_side(fresh) != "":
			_let_go(side)
	_gated = true
	_take_new(b, fresh)
	_gated = false


func _search_ok() -> bool:
	_search_clock()
	return not _gated or not search_cap or _search_n < SEARCH_FREE or _search_us < SEARCH_TICK_US


func _searched(t0: int) -> void :
	_search_clock()
	_search_n += 1
	_search_us += Time.get_ticks_usec() - t0


static func _search_clock() -> void :
	var f =  Engine.get_physics_frames()
	if f != _search_tick:
		_search_tick = f
		_search_n = 0
		_search_us = 0


func _take_new(b: DollBleeding, fresh: Dictionary) -> void :
	if _holding_any():
		_neck_second()
		return

	var target =  fresh
	if target.is_empty() or _reach_side(target) == "":
		target = {}
		for w in b.wounds:
			if not _held(w) and (target.is_empty() or float(w.rate) > float(target.rate))\
			and _reach_side(w) != "":
				target = w
	if _neck_second():
		return
	if target.is_empty() or _held(target) or _holding_any():
		return
	var side =  _reach_side(target)
	if side == "":
		return
	var delay =  maxf(0.0, _hit_t + DELAY - _t)
	_start(side, target, false, delay)
	var other =  "R" if side == "L" else "L"
	if hands.has(other) or float(_cool[other]) > 0.0:
		return
	if target.part in TWO_HANDS and _can_reach(target, other, true):
		_start(other, target, true, delay + SECOND_AFTER)
		(hands[other] as Dictionary).follows = side
		_begin_stack()
	elif target.part == "neck":
		var round_w =  _throat_side(target, other)
		if _can_reach(round_w, other, false):
			_start(other, round_w, false, delay + SECOND_AFTER)
			(hands[other] as Dictionary).follows = side
			(hands[other] as Dictionary).of = target
			_begin_stack()


func _neck_second() -> bool:
	if not inj.neck_holding():
		return false
	var lead =  ""
	for side in hands:
		var h: Dictionary = hands[side]
		if h.phase != "let_go" and str(h.w.part) == "neck" and not h.has("follows"):
			lead = side
	if lead == "":
		return false
	var other =  "R" if lead == "L" else "L"
	if hands.has(other) or float(_cool[other]) > 0.0:
		return true
	var lw: Dictionary = (hands[lead] as Dictionary).w
	if _can_reach(lw, other, true):
		_start(other, lw, true, SECOND_AFTER)
		(hands[other] as Dictionary).follows = lead
		_begin_stack()
		return true
	var round_w =  _throat_side(lw, other)
	if _can_reach(round_w, other, false):
		_start(other, round_w, false, SECOND_AFTER)
		(hands[other] as Dictionary).follows = lead
		(hands[other] as Dictionary).of = lw
		_begin_stack()
	return true


func _held(w: Dictionary) -> bool:
	for side in hands:
		var h: Dictionary = hands[side]
		if h.phase != "let_go" and (h.w == w or h.get("of", {}) == w):
			return true
	return false


func _holding_any() -> bool:
	return busy()


func keeps_down() -> bool:
	if float(_cool.L) > 0.0 or float(_cool.R) > 0.0:
		return true
	for side in hands:
		var h: Dictionary = hands[side]
		if h.phase != "let_go" and not h.has("follows") and float(h.get("held", 0.0)) < float(h.get("down_for", 0.0)):
			return true
	return false


func buried(w: Dictionary) -> bool:
	if not str(w.part) in TRUNK or not rd.bodies.has(str(w.part)):
		return false
	var n_local =  (w.dir as Vector3).normalized()
	if n_local.z < BACK_Z:
		return false
	return (rd.body(str(w.part)).global_basis * n_local).normalized().y < UNDER_Y



func _reach_side(w: Dictionary) -> String:
	var best =  ""
	var best_d =  INF
	for side in ["L", "R"]:
		if float(_cool[side]) > 0.0:
			continue
		if hands.has(side) and (hands[side] as Dictionary).phase != "let_go":
			continue
		if not _can_reach(w, side, false):
			continue
		var d =  absf(rd.joint_position("uarm" + side).distance_to(_point(w)) - COMFORT)
		if d < best_d:
			best_d = d
			best = side
	return best


func _start(side: String, w: Dictionary, stack: bool, delay: float) -> void :
	if hands.has(side):
		_drop(side)
	hands[side] = {"w": w, "stack": stack, "phase": "wait", "t": 0.0, "delay": delay, 
		"T": REACH_T.x, "from": Vector3.ZERO, "rel": {}, "torn": 0.0, "off": 0.0}
	var hurt =  _hurt_arm(str(w.part))
	if hurt != "" and _can_cradle(hurt, side):
		var fit =  _cradle_fit(w, side)
		if not fit.is_empty():
			(hands[side] as Dictionary).cfit = fit
	if _standing():
		(hands[side] as Dictionary).anim = true
		_loosen(arm(side))
		var hd: Dictionary = hands[side]
		var lean =  _lean_for(w, _lean_fit(w, side, stack).x)
		if lean != Vector4.ZERO:
			hd.lean = lean
	(hands[side] as Dictionary).down_for = randf_range(DOWN_HOLD.x, DOWN_HOLD.y)
	stats.starts += 1
	if not hands.has("L" if side == "R" else "R") or not stack:
		_look_at_wound = true
		_look_left = randf_range(LOOK_WOUND.x, LOOK_WOUND.y) + delay



func _let_go(side: String) -> void :
	var h: Dictionary = hands[side]
	if h.phase == "let_go":
		return
	h.phase = "let_go"
	h.t = 0.0
	h.last = {}
	for part in arm(side):
		h.last[part] = rd.pose_override.get(part, rd.target_rel(part))



func _drop(side: String) -> void :
	if not hands.has(side):
		return
	var h: Dictionary = hands[side]
	hands.erase(side)
	if h.stack or h.has("follows") or hands.is_empty():
		_end_stack()
	if ctrl._stagger_body == null and not ctrl.dead:
		for part in arm(side):
			rd.pose_override.erase(part)
		if h.has("cradle"):
			for part in arm(str(h.cradle)):
				rd.pose_override.erase(part)
	if h.has("cradle"):
		_arm_pass(side, str(h.cradle), false)
	if bool(h.get("anim", false)):
		var back: Array = arm(side)
		if h.has("cradle"):
			back = back + arm(str(h.cradle))
		_hand_back(back)




func _drive(side: String, dt: float) -> void :
	var h: Dictionary = hands[side]
	h.t = float(h.t) + dt
	if bool(h.get("anim", false)) and ctrl.state == RagdollController.State.ANIMATED:
		rd.set_pin(arm(side), 0.0)
		if h.has("cradle"):
			rd.set_pin(arm(str(h.cradle)), 0.0)
	var p =  ctrl.profile
	if h.phase == "wait":
		if float(h.t) < float(h.delay):
			return
		if h.has("cfit") and float(h.t) < float(h.delay) + CRADLE_WAIT and not _cradle_ready(h, side):
			var s_wait =  p.clutch_strength * ctrl.vigor * _arm_k(h)
			_cradle(h, side, str((h.w as Dictionary).part), h.rel, 1.0 - exp( - dt / FOLLOW_TAU), s_wait)
			return
		var hand =  rd.body("hand" + side)
		h.from = rd.body("chestU").global_transform.affine_inverse() * hand.global_position
		h.T = clampf(REACH_BASE + REACH_PER_M * hand.global_position.distance_to(_centre(h, PRE)), 
			REACH_T.x, REACH_T.y)
		h.phase = "reach"
		h.t = 0.0
	if h.phase == "let_go":
		var k =  smoothstep(0.0, 1.0, float(h.t) / LET_GO_T)
		for part in arm(side):


			var base: Quaternion = rd.pose_override[part] if (ctrl._stagger_body != null\
			and rd.pose_override.has(part)) else rd.target_rel(part)
			rd.pose_override[part] = (h.last[part] as Quaternion).slerp(base, k)
		if k >= 1.0:
			_drop(side)
		return
	var w: Dictionary = h.w
	var n =  (rd.body(w.part).global_basis * (w.dir as Vector3)).normalized()
	var aim: Vector3
	match h.phase:
		"reach":
			var s =  clampf(float(h.t) / float(h.T), 0.0, 1.0)
			s = s * s * s * (10.0 - 15.0 * s + 6.0 * s * s)
			var from: Vector3 = rd.body("chestU").global_transform * (h.from as Vector3)
			var path =  from.lerp(_centre(h, PRE + APPROACH * (1.0 - s)), s)
			aim = _clear_of_body(path, side, PATH_CLEAR if _hurt_arm(str(w.part)) != "" else 0.0, w)
			if float(h.t) >= float(h.T):
				h.phase = "press"
				h.t = 0.0
		"press":
			aim = _centre(h, PRE).lerp(_centre(h, 0.0), clampf(float(h.t) / PRESS_T, 0.0, 1.0))
			if float(h.t) >= PRESS_T:
				h.phase = "hold"
				h.t = 0.0
		_:
			aim = _centre(h, 0.0)
	var follow =  1.0 - exp( - dt / FOLLOW_TAU)
	var rel: Dictionary = h.rel
	var s_arm =  p.clutch_strength * ctrl.vigor * _arm_k(h)
	var cradled =  _cradle(h, side, str(w.part), rel, follow, s_arm)
	h.aim = aim
	var sol =  _solve(side, aim, n, w.part, _reach_angle(h, side, n))
	if sol.is_empty() and h.has("lean"):
		var s0 =  rd.joint_position("uarm" + side)
		var far =  aim - s0
		for f in [0.9, 0.8, 0.7, 0.6]:
			sol = _solve(side, s0 + far.limit_length(_arm_len(side) * float(f)), n, w.part)
			if not sol.is_empty():
				break
	if sol.is_empty():
		if cradled and h.phase == "reach" and float(h.get("cradle_t", 0.0)) < CRADLE_WAIT:
			h.cradle_t = float(h.get("cradle_t", 0.0)) + dt
			h.t = minf(float(h.t), float(h.T) * 0.5)
			return
		if h.phase == "reach" and float(h.get("wait_ik", 0.0)) < IK_WAIT:
			h.wait_ik = float(h.get("wait_ik", 0.0)) + dt
			h.phase = "wait"
			h.delay = 0.0
			h.t = 0.0
			return
		_let_go(side)
		_cool[side] = RETRY_AFTER
		return
	for part in arm(side):
		var want: Quaternion = sol[part]
		rel[part] = (rel[part] as Quaternion).slerp(want, follow) if rel.has(part) else\
		(rd.pose_override[part] as Quaternion if rd.pose_override.has(part) else ctrl._rel(part)).slerp(want, follow)
		rd.pose_override[part] = rel[part]
		rd.strength[part] = s_arm
		rd.response[part] = Ragdoll.MUSCLE_RESPONSE
	if h.phase == "press" or h.phase == "hold":
		h.held = float(h.get("held", 0.0)) + dt
		_stick(side, h, dt)


func _on_move(h: Dictionary) -> bool:
	return bool(h.get("anim", false)) and ctrl.moving()


func _arm_k(h: Dictionary) -> float:
	if not bool(h.get("anim", false)):
		return 1.0
	return MOVE_STRENGTH if ctrl.moving() else STAND_STRENGTH


func _stick_k(h: Dictionary) -> float:
	if not bool(h.get("anim", false)):
		return 1.0
	return MOVE_STICK if ctrl.moving() else STAND_STICK



func _cradle(h: Dictionary, side: String, part: String, rel: Dictionary, follow: float, s_arm: float) -> bool:
	var hurt =  _hurt_arm(part)
	if not _can_cradle(hurt, side) or not h.has("cfit"):
		return false
	var fit: Dictionary = h.cfit
	var wb =  rd.body("waist").global_basis.orthonormalized()
	var sol2 =  _solve(hurt, _cradle_point(hurt, fit.p as Vector3), wb * (fit.n as Vector3), "cradle", float(fit.a))
	if sol2.is_empty():
		return false
	if not h.has("cradle"):
		if bool(h.get("anim", false)):
			_loosen(arm(hurt))
		_arm_pass(side, hurt, true)
	h.cradle = hurt
	for p in arm(hurt):
		var want2: Quaternion = sol2[p]
		rel[p] = (rel[p] as Quaternion).slerp(want2, follow) if rel.has(p) else\
		(rd.pose_override[p] as Quaternion if rd.pose_override.has(p) else ctrl._rel(p)).slerp(want2, follow)
		rd.pose_override[p] = rel[p]
		rd.strength[p] = s_arm * CRADLE_K
		rd.response[p] = Ragdoll.MUSCLE_RESPONSE
	return true




func _arm_pass(side: String, hurt: String, on: bool) -> void :
	for a in arm(side):
		for b in arm(hurt):
			if not rd.bodies.has(a) or not rd.bodies.has(b):
				continue
			if on:
				rd.body(a).add_collision_exception_with(rd.body(b))
			else:
				rd.body(a).remove_collision_exception_with(rd.body(b))


func _can_cradle(hurt: String, side: String) -> bool:
	if hurt == "" or hurt == side or not rd.is_attached("hand" + hurt):
		return false
	if hands.has(hurt) and (hands[hurt] as Dictionary).phase != "let_go":
		return false
	if rd.body("waist").global_basis.z.normalized().y < UNDER_Y:
		return false
	return rd.limbs == null or rd.limbs.arm_ok(hurt)


func _belly() -> Vector3:
	return _cradle_point("")




func _cradle_point(hurt: String, spot =  Vector3(CRADLE_ACROSS, 0.0, CRADLE_OFF)) -> Vector3:
	var waist =  rd.body("waist")
	var wb =  waist.global_basis.orthonormalized()
	var sx =  0.0
	if hurt != "":
		sx = signf((waist.global_transform.affine_inverse() * rd.joint_position("uarm" + hurt)).x)
	return waist.global_position - wb.x * sx * spot.x + wb.y * spot.y + wb.z * ((DollGeometry.PARTS["waist"].size as Vector3).z * 0.5 + HAND_HALF.z + CLEAR + spot.z)


func _cradle_fit(w: Dictionary, side: String) -> Dictionary:
	var key =  "cfit" + side
	var cached: Variant = w.get(key)
	if cached is Dictionary and _t < float(cached.until) and int(cached.serial) == _fit_serial:
		return cached.fit
	if not _search_ok():
		return {}
	var t0 =  Time.get_ticks_usec()
	var fit =  _find_cradle(w, side)
	_searched(t0)
	w[key] = {"until": _t + (FIT_KEEP if not fit.is_empty() else FIT_FAIL_FOR), "fit": fit, "serial": _fit_serial}
	return fit


func _find_cradle(w: Dictionary, side: String) -> Dictionary:
	var part =  str(w.part)
	var hurt =  _hurt_arm(part)
	var waist =  rd.body("waist")
	var wb =  waist.global_basis.orthonormalized()
	var sx =  signf((waist.global_transform.affine_inverse() * rd.joint_position("uarm" + hurt)).x)
	var cq =  _q(rd.body("chestU").global_basis.orthonormalized())
	var sd =  rd.joint_position("uarm" + side)
	var reach =  _arm_len(side) * 0.94
	var best =  {}
	var best_k =  - INF
	var t0 =  Time.get_ticks_usec()
	for spot in CRADLE_SPOTS:
		if Time.get_ticks_usec() - t0 > FIT_BUDGET_US:
			break
		var at =  _cradle_point(hurt, spot)
		for n in [wb.y, wb.z, wb.x * sx]:
			var ang =  _pole_angle(hurt, at, n, "cradle", ARM_R)
			if is_nan(ang):
				continue
			var sol =  _solve(hurt, at, n, "cradle", ang)
			if sol.is_empty():
				continue
			var xf =  _arm_fk(hurt, cq, sol, part)
			var wn: Vector3 = (xf.basis * (w.dir as Vector3)).normalized()
			var face =  wn.dot(wb.z)
			if face < CRADLE_FACE:
				continue
			var c: Vector3 = xf * (w.local as Vector3) + wn * (HAND_HALF.z + CLEAR)
			var d =  sd.distance_to(c)
			if d > reach or d < 0.12 or _in_trunk(c):
				continue
			var r =  _reach_fit(side, c, wn, part)
			if r.y > ROM_REACH:
				continue
			var k =  face - r.y * 20.0 - maxf(0.0, d - reach * 0.8) * 10.0
			if k <= best_k:
				continue
			best_k = k
			best = {"p": spot, "n": wb.inverse() * n, "a": ang}
			if face >= CRADLE_GOOD and r.y <= ROM_OK:
				return best
	return best


func _cradle_ready(h: Dictionary, side: String) -> bool:
	var hurt =  _hurt_arm(str((h.w as Dictionary).part))
	if not h.has("cradle") or not _can_cradle(hurt, side):
		return false
	var at =  _cradle_point(hurt, (h.cfit as Dictionary).p as Vector3)
	return rd.body("hand" + hurt).global_position.distance_to(at) < CRADLE_NEAR


func _arm_fk(side: String, cq: Quaternion, sol: Dictionary, part: String) -> Transform3D:
	var u =  "uarm" + side
	var f =  "farm" + side
	var qu: Quaternion = cq * (sol[u] as Quaternion)
	var ou =  rd.joint_position(u) - qu * rd.joint_offset(u, u)
	if part == u:
		return Transform3D(Basis(qu), ou)
	var e =  ou + qu * rd.joint_offset(f, u)
	var qf: Quaternion = qu * (sol[f] as Quaternion)
	return Transform3D(Basis(qf), e - qf * rd.joint_offset(f, f))


func _in_trunk(at: Vector3) -> bool:
	for part in TRUNK:
		var body =  rd.body(part)
		var local =  body.global_transform.affine_inverse() * at
		var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5 + Vector3.ONE * HAND_HALF.z
		if absf(local.x) < half.x and absf(local.y) < half.y and absf(local.z) < half.z:
			return true
	return false


func _reach_angle(h: Dictionary, side: String, n: Vector3) -> float:
	var w: Dictionary = h.w
	var part =  str(w.part)
	if _hurt_arm(part) == "":
		return 0.0
	if _t - float(h.get("ra_t", -100.0)) >= FIT_FOR:
		h.ra_t = _t
		var body =  rd.body(part)
		var n_local =  (w.dir as Vector3).normalized()
		var k =  0
		if absf(n_local.y) > absf(n_local[k]):
			k = 1
		if absf(n_local.z) > absf(n_local[k]):
			k = 2
		var a1 =  Vector3.ZERO
		var a2 =  Vector3.ZERO
		a1[(k + 1) % 3] = 1.0
		a2[(k + 2) % 3] = 1.0
		var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
		var lift =  n * (HAND_HALF.z + CLEAR)
		var best =  Vector2(NAN, INF)
		var best_shift =  Vector3.ZERO
		for o in SHIFTS:
			var shift: Vector3 = a1 * float(o.x) + a2 * float(o.y)
			var local: Vector3 = (w.local as Vector3) + shift
			if absf(local[(k + 1) % 3]) > half[(k + 1) % 3] or absf(local[(k + 2) % 3]) > half[(k + 2) % 3]:
				continue
			var c: Vector3 = body.global_transform * local + lift
			if _in_trunk(c):
				continue
			var f =  _reach_fit(side, c, n, part)
			if f.y < best.y - 0.01:
				best = f
				best_shift = shift
			if best.y <= ROM_OK:
				break
		if best.y <= ROM_REACH:
			h.ra = best.x
			h.shift = best_shift
	return float(h.get("ra", 0.0))


func _pole_angle(side: String, centre: Vector3, n: Vector3, part: String, margin =  0.0) -> float:
	var f =  _pole_fit(side, centre, n, part, margin)
	return f.x if f.y <= ROM_REACH else NAN


func _reach_fit(side: String, centre: Vector3, n: Vector3, part: String) -> Vector2:
	var f =  _pole_fit(side, centre, n, part, ARM_R)
	if f.y <= ROM_REACH:
		return f
	f = _pole_fit(side, centre, n, part, 0.0)
	return Vector2(f.x, f.y + ROM_OK) if f.y <= ROM_REACH else f


func _pole_fit(side: String, centre: Vector3, n: Vector3, part: String, margin: float) -> Vector2:
	var best =  Vector2(NAN, INF)
	var best_gap =  - INF
	for i in POLE_STEPS:
		var ang =  TAU / POLE_STEPS * float((i + 1) / 2) * (1.0 if i % 2 == 1 else -1.0)
		var sol =  _solve(side, centre, n, part, ang)
		if sol.is_empty():
			continue
		var gap =  _arm_gap(side, sol, part)
		if gap < margin:
			continue
		var k =  maxf(rd.rom_over("uarm" + side, sol["uarm" + side]), ROM_OK)
		if k < best.y - 0.0001 or (k <= best.y + 0.0001 and gap > best_gap):
			best = Vector2(ang, k)
			best_gap = gap
			if k <= ROM_OK and gap >= margin + GAP_GOOD:
				break
	return best


func _arm_gap(side: String, sol: Dictionary, part =  "") -> float:
	var u =  "uarm" + side
	var f =  "farm" + side
	var hn =  "hand" + side
	var cq =  _q(rd.body("chestU").global_basis.orthonormalized())
	var s =  rd.joint_position(u)
	var qu: Quaternion = cq * (sol[u] as Quaternion)
	var e =  s - qu * rd.joint_offset(u, u) + qu * rd.joint_offset(f, u)
	var qf: Quaternion = qu * (sol[f] as Quaternion)
	var wr =  e - qf * rd.joint_offset(f, f) + qf * rd.joint_offset(hn, f)
	var qh: Quaternion = qf * (sol[hn] as Quaternion)
	var gap =  INF
	var inv =  {}
	for t in [0.5, 1.0]:
		gap = minf(gap, _gap(s.lerp(e, t), UARM_HITS, inv))
	for t in [0.0, 0.5, 1.0]:
		gap = minf(gap, _gap(e.lerp(wr, t), FARM_HITS, inv))
	if part != "" and not part in TRUNK and rd.bodies.has(part) and _hurt_arm(part) == "" and DollGeometry.PARTS.has(part):
		for t in [0.5, 1.0]:
			gap = minf(gap, _gap(s.lerp(e, t), [part], inv))
		for t in [0.0, 0.5]:
			gap = minf(gap, _gap(e.lerp(wr, t), [part], inv))
	return minf(gap, _gap(wr - qh * rd.joint_offset(hn, hn), TRUNK, inv))


func _gap(at: Vector3, parts: Array, inv: Dictionary) -> float:
	var gap =  INF
	for part in parts:
		if not inv.has(part):
			inv[part] = rd.body(part).global_transform.affine_inverse()
		var local: Vector3 = (inv[part] as Transform3D) * at
		var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
		gap = minf(gap, maxf(absf(local.x) - half.x, maxf(absf(local.y) - half.y, absf(local.z) - half.z)))
	return gap




func _standing() -> bool:
	return ctrl.state == RagdollController.State.ANIMATED and not ctrl.getup_on_request


func _loosen(parts: Array) -> void :
	rd.set_dynamic(parts, true)
	rd.set_pin(parts, 0.0)




func _hand_back(parts: Array) -> void :
	if ctrl.dead or ctrl.state == RagdollController.State.DYNAMIC or ctrl.state == RagdollController.State.LIMP\
	or ctrl.reacting():
		return
	for part in parts:
		rd.pose_override.erase(part)
	rd.set_dynamic(parts, false)
	rd.blend_to_animation(parts, RagdollController.REACT_BLEND)



func driven_parts() -> Array:
	var out: Array = []
	for side in hands:
		var h: Dictionary = hands[side]
		if not bool(h.get("anim", false)):
			continue
		out.append_array(arm(side))
		if h.has("cradle"):
			out.append_array(arm(str(h.cradle)))
	return out


static func _hurt_arm(part: String) -> String:
	if part.begins_with("uarm") or part.begins_with("farm"):
		return part.right(1)
	return ""




func _stick(side: String, h: Dictionary, dt: float) -> void :
	var hand =  rd.body("hand" + side)
	var part =  rd.body((h.w as Dictionary).part)
	var c =  _centre(h, 0.0)
	var e =  hand.global_position - c
	var dist =  e.length()
	h.off = dist
	var on_move =  _on_move(h)
	var near =  MOVE_TORN if on_move else TORN
	if dist <= near:
		h.arrived = true
	h.torn = float(h.torn) + dt if dist > near and h.phase == "hold" else 0.0
	var torn_t =  TORN_T_CRADLE if h.has("cradle") else TORN_T
	if on_move:
		torn_t = maxf(torn_t, MOVE_TORN_T)
	if not bool(h.get("arrived", false)):
		torn_t = maxf(torn_t, ARRIVE_T)
	if float(h.torn) > torn_t:
		stats.torn += 1
		_cool[side] = RETRY_AFTER
		_let_go(side)
		return
	var ramp =  clampf((STICK_FAR - dist) / (STICK_FAR - STICK_FULL), 0.0, 1.0)
	if ramp <= 0.0:
		return
	var wp =  str((h.w as Dictionary).part)
	var lin =  part.linear_velocity
	var spin =  part.angular_velocity
	if not rd.is_dynamic(wp):
		lin = rd.anim_velocity(wp)
		spin = rd.anim_spin(wp)
	var v_c =  lin + spin.cross(c - part.global_position)
	var v_rel =  hand.linear_velocity - v_c
	var w =  STICK_FREQ
	var den =  1.0 + 2.0 * w * dt + w * w * dt * dt
	var v_new =  (v_rel - dt * w * w * e) / den
	var j =  ((v_new - v_rel) * STICK_MASS).limit_length(STICK_FORCE * ramp * ctrl.vigor * dt * _stick_k(h))
	hand.apply_central_impulse(j)
	if rd.is_dynamic(str((h.w as Dictionary).part)):
		part.apply_impulse( - j, c - part.global_position)




func _centre(h: Dictionary, out: float) -> Vector3:
	var w: Dictionary = h.w
	var body =  rd.body(w.part)
	var n =  (body.global_basis * (w.dir as Vector3)).normalized()
	var lift =  HAND_HALF.z + CLEAR + out
	if h.stack:
		lift += HAND_HALF.z * 2.0 + CLEAR
	var local: Vector3 = (w.local as Vector3) + (h.get("shift", Vector3.ZERO) as Vector3)
	if w.part == "neck":
		local.y = 0.0
	return body.global_transform * local + n * lift


func _point(w: Dictionary) -> Vector3:
	return rd.body(w.part).global_transform * (w.local as Vector3)





func _clear_of_body(at: Vector3, _side: String, extra =  0.0, w: Dictionary = {}) -> Vector3:
	for part in TRUNK:
		var body =  rd.body(part)
		var inv =  body.global_transform.affine_inverse()
		var local =  inv * at
		var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5\
		+ Vector3.ONE * (HAND_HALF.z + 0.01 + extra)
		if absf(local.x) < half.x and absf(local.y) < half.y and absf(local.z) < half.z:
			local.z = half.z
			at = body.global_transform * local
	if w.is_empty() or str(w.part) in TRUNK or not rd.bodies.has(str(w.part)):
		return at
	var wb =  rd.body(str(w.part))
	var wl =  wb.global_transform.affine_inverse() * at
	var wh: Vector3 = (DollGeometry.PARTS[str(w.part)].size as Vector3) * 0.5 + Vector3.ONE * (HAND_HALF.z + 0.02)
	if absf(wl.x) < wh.x and absf(wl.y) < wh.y and absf(wl.z) < wh.z:
		var dl: Vector3 = (w.dir as Vector3).normalized()
		var k =  0
		if absf(dl.y) > absf(dl[k]):
			k = 1
		if absf(dl.z) > absf(dl[k]):
			k = 2
		wl[k] = signf(dl[k]) * wh[k]
		at = wb.global_transform * wl
	return at




func _tick_look(dt: float) -> void :
	var lead =  ""
	for side in hands:
		var h: Dictionary = hands[side]
		if h.phase != "let_go" and not h.stack and not h.has("follows"):
			lead = side
	if lead == "" or str((hands[lead] as Dictionary).w.part) == "neck":
		look_k = maxf(0.0, look_k - dt / LOOK_TURN)
		return
	_look_left -= dt
	if _look_left <= 0.0:
		_look_at_wound = not _look_at_wound
		var r =  LOOK_WOUND if _look_at_wound else LOOK_AWAY
		_look_left = randf_range(r.x, r.y)
	look = _point((hands[lead] as Dictionary).w)
	var want =  1.0 if _look_at_wound else 0.0
	look_k = move_toward(look_k, want, dt / LOOK_TURN)






static func _face_normal(part: String, local: Vector3, toward: Vector3) -> Vector3:
	var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
	var q =  Vector3(absf(local.x) / half.x, absf(local.y) / half.y, absf(local.z) / half.z)
	var n =  Vector3.ZERO
	if q.x >= q.y and q.x >= q.z:
		n.x = signf(local.x)
	elif q.y >= q.z:
		n.y = signf(local.y)
	else:
		n.z = signf(local.z)
	if n == Vector3.ZERO:
		return toward.normalized()
	return n






func _can_reach(w: Dictionary, side: String, stack: bool) -> bool:
	var part: String = w.part
	if not part in CLUTCHABLE or not rd.bodies.has(part) or not rd.is_attached(part):
		return false
	if rd.limbs != null and not rd.limbs.arm_ok(side):
		return false
	var body =  rd.body(part)
	var n_local =  (w.dir as Vector3).normalized()
	var local: Vector3 = w.local
	var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
	var arm =  part.begins_with("uarm") or part.begins_with("farm")
	if arm and part.ends_with(side):
		return false
	var cradle =  arm and _can_cradle(_hurt_arm(part), side)
	if not arm and (n_local.z < BACK_Z or local.z < -0.35 * half.z):
		return false
	var n =  (body.global_basis * n_local).normalized()


	if ctrl._stagger_body == null and n.y < UNDER_Y and not cradle:
		return false
	var chest =  rd.body("chestU")
	var cx =  chest.global_transform.affine_inverse()
	var s =  rd.joint_position("uarm" + side)
	var at =  body.global_transform * local
	var sx =  (cx * s).x
	var px =  (cx * at).x
	var across =  0.16 if part == "chestU" else (0.1 if part == "neck" else (0.2 if part == "head" else 0.06))
	if stack:
		across += 0.1
	if not arm and signf(sx) != signf(px) and absf(px) > across:
		return false
	var reach =  _arm_len(side)
	var c =  at + n * (HAND_HALF.z + CLEAR + (HAND_HALF.z * 2.0 if stack else 0.0))
	var d =  s.distance_to(c)
	if not cradle and (d > reach * 0.94 or d < 0.12):
		if d < 0.12 or _lean_fit(w, side, stack).x < 0.0:
			return false

	if ctrl._stagger_body == null and not _standing() and s.y < chest.global_position.y - 0.07\
	and absf(chest.global_basis.y.normalized().y) < 0.6:
		return false
	if cradle:
		return not _cradle_fit(w, side).is_empty()
	if arm:
		return not is_nan(_pole_angle(side, c, n, part))
	return true


func _arm_len(side: String) -> float:
	var u =  "uarm" + side
	var f =  "farm" + side
	var h =  "hand" + side
	var l1 =  (rd.joint_offset(f, u) - rd.joint_offset(u, u)).length()
	var l2 =  (rd.joint_offset(h, f) - rd.joint_offset(f, f)).length()
	return l1 + l2 + rd.joint_offset(h, h).length()



func _throat_side(w: Dictionary, side: String) -> Dictionary:
	var neck =  rd.body("neck")
	var half: Vector3 = (DollGeometry.PARTS["neck"].size as Vector3) * 0.5
	var sx =  signf((neck.global_transform.affine_inverse() * rd.joint_position("uarm" + side)).x)
	var local: Vector3 = w.local
	return {"part": "neck", "local": Vector3(sx * half.x, local.y, clampf(local.z, -0.01, half.z * 0.5)), 
		"dir": Vector3(sx, 0.0, 0.0), "rate": w.rate}


func _begin_stack() -> void :
	if _stacked:
		return
	_stacked = true
	for a in ["handL", "farmL"]:
		for c in ["handR", "farmR"]:
			rd.body(a).add_collision_exception_with(rd.body(c))


func _end_stack() -> void :
	if not _stacked:
		return
	_stacked = false
	for a in ["handL", "farmL"]:
		for c in ["handR", "farmR"]:
			rd.body(a).remove_collision_exception_with(rd.body(c))














func _solve(side: String, centre: Vector3, n: Vector3, part: String, ang =  0.0) -> Dictionary:
	var chest =  rd.body("chestU")
	var s =  rd.joint_position("uarm" + side)
	var cb =  chest.global_basis.orthonormalized()
	var lateral =  cb.x * signf((chest.global_transform.affine_inverse() * s).x)
	var pole =  (lateral * 0.8 - cb.y * 0.45 + cb.z * 0.2).normalized()
	if part == "neck" or part == "head":
		pole = (lateral * 0.75 - cb.y * 0.15 + cb.z * 0.55).normalized()
	elif part == "cradle" or part.begins_with("uarm") or part.begins_with("farm"):
		pole = (lateral * 0.45 - cb.y * 0.25 + cb.z * 0.85).normalized()
	if ang != 0.0 and (centre - s).length_squared() > 1e-06:
		pole = Basis((centre - s).normalized(), ang) * pole
	return _solve_pole(side, centre, n, part, pole)


func _solve_pole(side: String, centre: Vector3, n: Vector3, part: String, pole: Vector3) -> Dictionary:
	var u =  "uarm" + side
	var f =  "farm" + side
	var hn =  "hand" + side
	var chest =  rd.body("chestU")
	var s =  rd.joint_position(u)
	var pu_s =  rd.joint_offset(u, u)
	var pu_e =  rd.joint_offset(f, u)
	var pf_e =  rd.joint_offset(f, f)
	var pf_w =  rd.joint_offset(hn, f)
	var ph_w =  rd.joint_offset(hn, hn)
	var l1 =  (pu_e - pu_s).length()
	var l2 =  (pf_w - pf_e).length()
	var cb =  chest.global_basis.orthonormalized()
	var lateral =  cb.x * signf((chest.global_transform.affine_inverse() * s).x)
	var reach =  centre - s
	var fing =  reach - n * reach.dot(n)
	if part == "neck":
		fing -= cb.y * fing.dot(cb.y)
	if fing.length_squared() < 1e-06:
		fing = - cb.y - n * ( - cb.y).dot(n)
	fing = fing.normalized()
	var rh =  _hand_guess(fing, n)
	var rest_h =  ctrl._rest_rel(hn)
	var wrist =  centre
	var ru =  Basis.IDENTITY
	var rf =  Basis.IDENTITY
	for _pass in 3:
		wrist = centre + rh * ph_w
		var d =  s.distance_to(wrist)
		var dmax =  (l1 + l2) * cos(deg_to_rad(ELBOW_MIN) * 0.5)
		var dmin =  sqrt(l1 * l1 + l2 * l2 - 2.0 * l1 * l2 * cos(deg_to_rad(180.0 - ELBOW_MAX)))
		if d > (l1 + l2) * 1.05:
			return {}
		d = clampf(d, dmin, dmax)
		var dirv =  (wrist - s).normalized()
		wrist = s + dirv * d
		var a =  (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var hgt =  sqrt(maxf(l1 * l1 - a * a, 0.0))
		var v =  pole - dirv * pole.dot(dirv)
		if v.length_squared() < 1e-06:
			v = lateral - dirv * lateral.dot(dirv)
		v = v.normalized()
		var e =  s + dirv * a + v * hgt
		var up_dir =  (e - s).normalized()
		var fore_dir =  (wrist - e).normalized()
		var hinge =  up_dir.cross(fore_dir)
		if hinge.length_squared() < 1e-06:
			hinge = - lateral.cross(up_dir)
		hinge = - hinge.normalized()
		ru = _map((pu_e - pu_s).normalized(), Vector3.RIGHT, up_dir, hinge)
		rf = _map((pf_w - pf_e).normalized(), Vector3.RIGHT, fore_dir, hinge)
		var palm =  - n - fore_dir * ( - n).dot(fore_dir)
		if palm.length_squared() > 1e-06:
			palm = palm.normalized()
			var tw =  _signed(rf.z, palm, fore_dir)
			var tw2 =  _signed(rf.z, - palm, fore_dir)
			var twist =  tw if absf(tw) <= absf(tw2) else tw2
			twist = clampf(twist, - deg_to_rad(TWIST_MAX), deg_to_rad(TWIST_MAX))
			rf = Basis(fore_dir, twist) * rf
		var along =  fore_dir - n * fore_dir.dot(n)
		if part == "neck":
			along -= cb.y * along.dot(cb.y)
		along = along.normalized() if along.length_squared() > 1e-06 else fing
		rh = _hand_basis(along, rf * Basis(rest_h))
	return {u: _q(cb).inverse() * _q(ru), f: _q(ru).inverse() * _q(rf), hn: _q(rf).inverse() * _q(rh)}




static func _hand_guess(fing: Vector3, n: Vector3) -> Basis:
	var y =  - fing.normalized()
	var z =  - n - y * ( - n).dot(y)
	if z.length_squared() < 1e-06:
		z = Vector3.FORWARD
	z = z.normalized()
	return Basis(y.cross(z).normalized(), y, z)





static func _hand_basis(fing: Vector3, straight: Basis) -> Basis:
	var cur =  - straight.y.normalized()
	var want =  fing.normalized()
	var axis =  cur.cross(want)
	if axis.length_squared() < 1e-08:
		return straight
	var ang =  minf(cur.angle_to(want), deg_to_rad(WRIST_MAX))
	return Basis(axis.normalized(), ang) * straight




static func _map(a_l: Vector3, b_l: Vector3, a_w: Vector3, b_w: Vector3) -> Basis:
	return _frame(a_w, b_w) * _frame(a_l, b_l).transposed()


static func _frame(a: Vector3, b: Vector3) -> Basis:
	var x =  a.normalized()
	var y =  (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))



static func _signed(from: Vector3, to: Vector3, axis: Vector3) -> float:
	var f =  (from - axis * from.dot(axis)).normalized()
	var t =  (to - axis * to.dot(axis)).normalized()
	return atan2(f.cross(t).dot(axis), f.dot(t))


static func _q(b: Basis) -> Quaternion:
	return Quaternion(b.orthonormalized())
