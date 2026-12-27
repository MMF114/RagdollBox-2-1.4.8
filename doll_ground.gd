class_name DollGround
extends RefCounted

const START_AFTER =  0.6
const ARM_TAU =  0.12
const FREE_TAU =  0.07
const ACT_STRENGTH =  Vector2(0.6, 1.25)
const ARM_STRENGTH =  Vector2(0.8, 1.5)
const ARM_RESPONSE =  0.5
const SPINE_RESPONSE =  0.5
const UPPER_KG =  37.0
const SUPPORT_FF =  0.55
const SUPPORT_MAX =  440.0
const SUPPORT_K =  2600.0
const SUPPORT_C =  280.0
const SLIDE_MAX =  200.0
const SLIDE_K =  2200.0
const SLIDE_C =  260.0
const SLICK =  0.3
const GRIP =  1.6
const HIP_LIFT =  140.0
const HEAD_FF =  0.8
const CONTACT =  {"hand": 0.075, "farm": 0.095, "foot": 0.1, "shin": 0.11}
const THREAT_FOR =  12.0
const PAIN_HALF =  6.0
const LOOK_YAW =  70.0
const POSTURE_SWITCH =  0.3
const FATIGUE_LIFT =  0.12
const FATIGUE_ACT =  0.05
const FATIGUE_REST =  0.1
const MIN_E =  {"prop": 0.3, "sit": 0.65, "press": 0.3, "look_back": 0.4, "crawl": 0.4, "scoot": 0.4, "side_prop": 0.35, "shield": 0.15}
const SPINE =  ["waist", "chestL", "chestU"]
const SIDES =  ["L", "R"]
const BELLY =  ["pelvis", "waist", "chestL"]
const UPPER =  ["chestU", "neck", "head"]
const SLIDE_PARTS =  ["pelvis", "waist", "chestL", "chestU", "thighL", "thighR"]

static var on =  true
static var force =  ""
static var tune =  {}

var ctrl: RagdollController
var rd: Ragdoll
var active =  false
var kind =  ""
var intent =  ""
var phase =  ""
var support =  0.0
var slide =  0.0

var _ground =  0.0
var _t =  0.0
var _rng =  RandomNumberGenerator.new()
var _speed =  1.0
var _reach =  1.0
var _hand =  "L"
var _fatigue =  0.0
var _pain =  0.0
var _seen_hit =  -1
var _plan: Array = []
var _ph: Dictionary = {}
var _pt =  0.0
var _len =  1.0
var _from =  {}
var _rel =  {}
var _arm_f =  {}
var _driven: Array = []
var _stiff: Array = []
var _friction: Array = []
var _spots =  {}
var _elbows =  {}
var _ends =  {}
var _starts =  {}
var _glide =  {}
var _hand0 =  {}
var _h0 =  0.0
var _lie_h =  0.0
var _x0 =  Vector3.ZERO
var _dir =  Vector3.FORWARD
var _last =  ""
var _odd =  0.0
var _leaving =  false
var _g =  0.0
var _look_sign =  1.0
var _hold_sag =  0.0
var _chest0 =  Transform3D.IDENTITY
var _pivot0 =  Vector3.ZERO
var _sh0 =  Vector3.ZERO
var _sup_k =  0.0
var _yaw =  0.0


func _init(controller: RagdollController) -> void :
	ctrl = controller
	rd = controller.ragdoll
	_rng.seed = randi()
	_speed = _rng.randf_range(0.85, 1.15)
	_reach = _rng.randf_range(0.9, 1.08)
	_hand = "L" if _rng.randf() < 0.5 else "R"


static func _tv(key: String, v: float) -> float:
	return float(tune.get(key, v))


func owns(air: bool) -> bool:
	return on and _able(air)


func energy() -> float:
	var v =  clampf((ctrl.vigor - RagdollController.SPASM_BELOW) / (1.0 - RagdollController.SPASM_BELOW), 0.0, 1.0)
	return lerpf(0.15, 1.0, v) * (1.0 - 0.7 * ctrl._stun) * (1.0 - 0.5 * _fatigue)


func tick(dt: float, air: bool) -> void :
	if not _able(air):
		stop()
		_ground = 0.0
		return
	_ground += dt
	_pain = _pain * pow(0.5, dt / PAIN_HALF)
	if _ground < START_AFTER:
		_seen_hit = ctrl._hit_tick
		return
	_t += dt
	_g = ctrl._ground_y()
	if not active:
		active = true
		kind = _posture()
		_odd = 0.0
		_plan.clear()
		_ph = {}
	var now =  _posture()
	_odd = _odd + dt if now != kind else 0.0
	var was_leaving =  _leaving
	_leaving = ctrl.wants_up() or (ctrl._prone_wanted and not ctrl.held_down())
	if _leaving and not was_leaving:
		_wind_down()
	if ctrl._hit_tick != _seen_hit:
		_seen_hit = ctrl._hit_tick
		_pain = minf(1.0, _pain + 0.5)
		if not _leaving:
			kind = now
			_begin("flinch")
	elif _odd >= POSTURE_SWITCH:
		kind = now
		_odd = 0.0
		_plan.clear()
		_ph = {}
	if _ph.is_empty() or _pt >= _len:
		if not _next():
			stop()
			return
	_pt += dt
	var lifting =  _ph.has("lift")
	_fatigue = clampf(_fatigue + dt * (FATIGUE_LIFT if lifting else (FATIGUE_ACT if intent != "rest" else - FATIGUE_REST)), 0.0, 1.0)
	_drive(dt)


func _wind_down() -> void :
	if not _plan.is_empty():
		_plan = [_plan.back()]
	if not _ph.get("down", false):
		_len = minf(_len, _pt + 0.25)


func stop() -> void :
	_leaving = false
	if not active:
		return
	active = false
	intent = ""
	phase = ""
	kind = ""
	support = 0.0
	slide = 0.0
	_plan.clear()
	_ph = {}
	for part in _driven:
		rd.pose_override.erase(part)
	_driven.clear()
	_rel.clear()
	_arm_f.clear()
	_spots.clear()
	_elbows.clear()
	_ends.clear()
	_starts.clear()
	_glide.clear()
	_unstiff()
	_unslick()


func _able(air: bool) -> bool:
	if not on or air or ctrl.dead or ctrl.state != RagdollController.State.DYNAMIC or ctrl.getup_on_request:
		return false
	if ctrl._prep or ctrl.seated or ctrl._wet or ctrl._takeoff != null or ctrl._stagger_body != null or rd.held():
		return false
	if ctrl.brace.mode != "":
		return false
	return ctrl.vigor >= RagdollController.SPASM_BELOW


func _posture() -> String:
	var z =  rd.body("chestU").global_basis.z.normalized().y
	if z > 0.45:
		return "back"
	if z < -0.45:
		return "front"
	return "side"




func _wounds() -> Dictionary:
	var out =  {"belly": false, "upper": false, "armL": false, "armR": false, "legL": false, "legR": false, "n": 0}
	var b =  rd.bleeding
	if b == null:
		return out
	for w in b.wounds:
		var part =  str(w.part)
		if part in BELLY:
			out.belly = true
			out.n = int(out.n) + 1
		elif part in UPPER:
			out.upper = true
			out.n = int(out.n) + 1
		elif part.begins_with("uarm") or part.begins_with("farm") or part.begins_with("hand"):
			out["arm" + part.right(1)] = true
		elif part.begins_with("thigh") or part.begins_with("shin") or part.begins_with("foot"):
			out["leg" + part.right(1)] = true
	return out


func _arm_free(side: String, w: Dictionary) -> bool:
	if bool(w["arm" + side]):
		return false
	if not rd.is_attached("hand" + side) or not rd.is_attached("farm" + side) or not rd.is_attached("uarm" + side):
		return false
	if rd.limbs != null and not rd.limbs.arm_ok(side):
		return false
	var h: Dictionary = ctrl.injury.reach.hands.get(side, {})
	return h.is_empty() or str(h.get("phase", "")) == "let_go"


func _free_arms(w: Dictionary) -> Array:
	var out =  []
	for side in SIDES:
		if _arm_free(side, w):
			out.append(side)
	return out


func _threat() -> float:
	if ctrl._hit_dir.length_squared() < 0.01:
		return 0.0
	var age =  float(Engine.get_physics_frames() - ctrl._hit_tick) / float(Engine.physics_ticks_per_second)
	if age > THREAT_FOR:
		return 0.0
	return exp( - age / (THREAT_FOR * 0.5))


func _attacker() -> Vector3:
	var chest =  rd.part_position("chestU")
	var d =  ctrl._hit_dir
	var flat =  Vector3(d.x, 0.0, d.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3.FORWARD
	return chest - flat.normalized() * 4.0 + Vector3.UP * (1.2 - (chest.y - _g))


func _head_dir() -> Vector3:
	var a =  rd.part_position("pelvis")
	var b =  rd.part_position("chestU")
	var d =  Vector3(b.x - a.x, 0.0, b.z - a.z)
	return d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD


func _pick() -> String:
	var w =  _wounds()
	var e =  energy()
	var arms =  _free_arms(w)
	var thr =  _threat()
	var behind =  0.0
	if thr > 0.0:
		var to =  _attacker() - rd.part_position("pelvis")
		to.y = 0.0
		behind = - to.normalized().dot(_head_dir()) if to.length_squared() > 0.0001 else 0.0
	var legs =  int( not bool(w.legL)) + int( not bool(w.legR))
	var opts =  {}
	match kind:
		"back":
			opts["look"] = 0.6 + 1.2 * thr
			opts["knees"] = 0.4 + (2.0 if w.belly else 0.0) + 0.8 * _pain
			opts["writhe"] = 1.4 * _pain * (1.0 if e > 0.25 else 0.3)
			if arms.size() >= 1:
				opts["prop"] = 1.0 + (1.5 if w.upper else 0.0) + 0.8 * thr
				opts["shield"] = 1.6 * thr * thr
			if arms.size() == 2:
				opts["sit"] = 0.25 + (1.2 if w.upper else 0.0)
			if arms.size() >= 1 and legs >= 1 and behind > 0.25:
				opts["scoot"] = 1.6 * thr
		"front":
			opts["turn"] = 0.6
			opts["writhe"] = 1.2 * _pain * (1.0 if e > 0.25 else 0.3)
			if arms.size() >= 1:
				opts["press"] = 1.3
			if arms.size() == 2:
				opts["look_back"] = 1.8 * thr * maxf(behind, 0.2)
				opts["crawl"] = 0.5 + 1.4 * thr * maxf(behind, 0.0)
		_:
			opts["curl"] = 1.0 + (2.0 if w.belly else 0.0) + _pain
			opts["look"] = 0.5 + thr
			opts["stretch"] = 0.6 * _pain
			if arms.size() >= 1:
				opts["side_prop"] = 0.7 + 0.8 * thr
				opts["shield"] = 1.2 * thr * thr
	opts["rest"] = 0.3 + 1.6 * (1.0 - e) + _fatigue
	for k in opts.keys():
		if MIN_E.has(k) and e < float(MIN_E[k]):
			opts.erase(k)
	if force != "":
		if _last == force and _rng.randf() < 0.25:
			return "rest"
		var need =  2 if force in ["sit", "look_back", "crawl"] else (1 if force in ["prop", "press", "scoot", "shield", "side_prop"] else 0)
		return force if arms.size() >= need else "rest"
	if opts.has(_last) and _last != "rest":
		opts[_last] = float(opts[_last]) * 0.35
	var total =  0.0
	for k in opts:
		opts[k] = maxf(float(opts[k]), 0.0)
		total += float(opts[k])
	var r =  _rng.randf() * total
	for k in opts:
		r -= float(opts[k])
		if r <= 0.0:
			return k
	return "rest"


func _react() -> String:
	var w =  _wounds()
	var arms =  _free_arms(w)
	var e =  energy()
	if arms.size() >= 1 and kind != "front" and e >= float(MIN_E.shield) and _threat() > 0.3:
		return "shield"
	if kind == "front" and arms.size() == 2 and e >= float(MIN_E.look_back):
		return "look_back"
	return "curl" if kind == "side" else ("knees" if kind == "back" else "turn")


func _next() -> bool:
	if not _plan.is_empty():
		_enter(_plan.pop_front())
		return true
	if _leaving:
		return false
	var prev =  intent
	if prev == "flinch":
		_begin(_react())
	else:
		_begin(_pick())
	return true


func _begin(what: String) -> void :
	intent = what
	_last = what
	_dir = _head_dir()
	_lie_h = _shoulder_h(kind)
	_plan = _build(what)
	_ph = {}
	_enter(_plan.pop_front())




func _lift_scale() -> float:
	return lerpf(0.6, 1.0, energy()) * _reach


func _prop_h(ls: float) -> float:
	var l =  _arm_upper()
	var o =  _tv("ELBOW_OUT", 0.08)
	var b =  _tv("ELBOW_BACK", 0.09)
	return sqrt(maxf(l * l - o * o - b * b, 0.01)) * lerpf(0.8, 0.97, clampf(ls, 0.0, 1.0)) + 0.045


func _hold_len(span: Vector2) -> float:
	return _rng.randf_range(span.x, span.y) * lerpf(0.6, 1.0, energy())


func _build(what: String) -> Array:
	var w =  _wounds()
	var arms =  _free_arms(w)
	var both =  arms.size() == 2
	var one: String = _hand if arms.has(_hand) else (arms[0] if not arms.is_empty() else _hand)
	var plant =  {}
	for side in (arms if both else [one]):
		plant[side] = true
	var ls =  _lift_scale()
	var thr =  _threat()
	var look =  "attacker" if thr > 0.2 else ("wound" if int(w.n) > 0 else "around")
	var p: Array = []
	match what:
		"rest":
			p.append({"name": "rest", "len": _rng.randf_range(1.0, 2.6) * lerpf(1.6, 1.0, energy()), "look": "around", "look_k": 0.3})
		"flinch":
			p.append({"name": "flinch", "len": 0.3, "add": _curl_add(14.0, 18.0, 30.0, 45.0), "arms_in": true, "fast": true})
			p.append({"name": "ease", "len": 0.35, "add": _curl_add(7.0, 9.0, 15.0, 20.0)})
		"look":
			var lean =  _rng.randf_range(8.0, 14.0)
			var nk =  44.0 if kind == "back" else 14.0
			p.append({"name": "turn", "len": 0.55, "look": look, "pose": _spine_twist(lean), "neck": nk})
			p.append({"name": "hold", "len": _hold_len(Vector2(1.5, 3.0)), "look": look, "pose": _spine_twist(lean), "neck": nk, "life": "breath"})
			p.append({"name": "back", "len": 0.5})
		"knees":
			var legs =  _legs_abs(_rng.randf_range(68.0, 82.0), _rng.randf_range(98.0, 112.0), 6.0, 10.0)
			p.append({"name": "draw", "len": 0.75, "pose": legs, "look": look, "neck": 16.0})
			p.append({"name": "hold", "len": _hold_len(Vector2(3.0, 5.0)), "pose": legs, "look": look, "neck": 16.0, "life": "rock"})
			p.append({"name": "release", "len": 0.8, "add": _legs_add(20.0, 30.0)})
		"writhe":
			p.append({"name": "burst", "len": _rng.randf_range(1.2, 2.5) * lerpf(0.7, 1.0, energy()), "writhe": true})
			p.append({"name": "settle", "len": 0.6})
		"prop":
			p.append_array(_prop_phases(plant, ls, look))
			var tail =  _rng.randf()
			if both and energy() >= float(MIN_E.sit) and (w.upper or tail < 0.25):
				p[p.size() - 1]["len"] = _hold_len(Vector2(0.5, 0.9))
				p.append_array(_sit_phases(arms, ls))
			p.append(_down_phase("down", plant, 0.85))
		"sit":
			p.append_array(_prop_phases(plant, ls, look, false, true))
			if both:
				p.append_array(_sit_phases(arms, ls))
			p.append(_down_phase("down", plant, 0.9))
		"scoot":
			p.append_array(_prop_phases(plant, ls, look, true))
			var n =  2 + int(_rng.randf() < energy())
			for i in n:
				p.append_array(_scoot_phases(plant, ls, w))
			p.append(_down_phase("down", plant, 0.85))
		"shield":
			var side =  _shield_side(arms)
			var both_up =  both and _rng.randf() < 0.45
			var sh =  {side: {"free": "shield"}}
			if both_up:
				sh[_other(side)] = {"free": "shield2"}
			var legs =  _legs_abs(30.0, 55.0, 4.0, 0.0)
			p.append({"name": "raise", "len": 0.25, "arms": sh, "look": "away", "neck": 22.0, "pose": legs, "fast": true})
			p.append({"name": "hold", "len": _hold_len(Vector2(1.5, 3.0)), "arms": sh, "look": "away", "neck": 22.0, "pose": legs})
			p.append({"name": "lower", "len": 0.6})
		"press":
			p.append_array(_press_phases(plant, ls))
			if both and thr > 0.2 and energy() >= float(MIN_E.look_back) and _rng.randf() < 0.6:
				p.append_array(_look_back_phases(plant, ls))
			elif both and energy() >= float(MIN_E.crawl) and _rng.randf() < 0.3:
				p.append_array(_crawl_phases(ls, w))
			p.append(_down_phase("down", plant, 0.8))
		"look_back":
			p.append_array(_press_phases(plant, ls))
			p.append_array(_look_back_phases(plant, ls))
			p.append(_down_phase("down", plant, 0.8))
		"crawl":
			var low =  {"L": true, "R": true}
			p.append({"name": "hands", "len": 0.55, "arms": _plants(low, "press"), "neck": -18.0, "look": "forward"})
			p.append(_crawl_phases(ls, w)[0])
			p.append_array(_crawl_phases(ls, w).slice(1))
			p.append(_down_phase("down", low, 0.6))
		"turn":
			var yaw =  _rng.randf_range(35.0, 60.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			p.append({"name": "lift", "len": 0.4, "neck": -14.0, "yaw": - yaw * 0.6})
			p.append({"name": "turn", "len": 0.9, "neck": -10.0, "yaw": yaw})
			p.append({"name": "hold", "len": _hold_len(Vector2(0.8, 2.0)), "neck": -4.0, "yaw": yaw, "life": "breath"})
			p.append({"name": "back", "len": 0.5})
		"curl":
			var c =  _curl_abs(_rng.randf_range(85.0, 98.0), _rng.randf_range(108.0, 120.0))
			p.append({"name": "in", "len": 0.8, "pose": c, "neck": 26.0, "look": "wound", "look_k": 0.4, "hug": true})
			p.append({"name": "hold", "len": _hold_len(Vector2(3.0, 6.0)), "pose": c, "neck": 26.0, "look": "wound", "look_k": 0.4, "hug": true, "life": "curl"})
			p.append({"name": "out", "len": 0.8, "add": _legs_add(25.0, 35.0)})
		"stretch":
			var o =  _curl_abs(-4.0, 6.0)
			for part in SPINE:
				o[part] = _abs(part, -8.0)
			p.append({"name": "out", "len": 0.5, "pose": o, "neck": -12.0, "fast": true})
			var c2 =  _curl_abs(80.0, 105.0)
			p.append({"name": "in", "len": 0.9, "pose": c2, "neck": 24.0, "hug": true})
			p.append({"name": "hold", "len": _hold_len(Vector2(1.0, 2.0)), "pose": c2, "neck": 24.0, "hug": true, "life": "curl"})
			p.append({"name": "out", "len": 0.7})
		"side_prop":
			var low_side =  _low_side()
			var sp =  {low_side: true}
			var hs =  _prop_h(ls)
			p.append({"name": "elbow", "len": 0.55, "arms": _plants(sp, "side", hs), "look": look, "neck": 10.0, "measure": "low"})
			p.append({"name": "up", "len": 0.85, "arms": _kept(sp, "side", "out"), "lift": hs, "measure": "low", "look": look, "neck": 12.0, 
				"pose": _legs_abs(35.0, 60.0, 0.0, 0.0)})
			p.append({"name": "hold", "len": _hold_len(Vector2(1.5, 3.0)), "arms": _kept(sp, "side"), "lift": hs, "measure": "low", "sag": true, 
				"look": look, "neck": 12.0, "pose": _legs_abs(35.0, 60.0, 0.0, 0.0), "life": "breath"})
			var d =  _down_phase("down", sp, 0.8)
			d["measure"] = "low"
			p.append(d)
	return p


func _prop_phases(plant: Dictionary, ls: float, look: String, scoot =  false, brief =  false) -> Array:
	var spine =  {}
	var up =  {}
	for i in 3:
		spine[SPINE[i]] = _abs(SPINE[i], [4.0, 5.0, 5.0][i])
		up[SPINE[i]] = _abs(SPINE[i], [10.0, 13.0, 13.0][i])
	var legs =  _legs_add(18.0, 30.0) if not scoot else {}
	var h =  _prop_h(ls)
	var out =  []
	out.append({"name": "elbows", "len": 0.6, "arms": _plants(plant, "prop", h), "pose": spine, "add": legs, "look": look, "neck": 18.0})
	out.append({"name": "up", "len": 0.9, "arms": _kept(plant, "prop", "out"), "pose": up, "add": legs, "lift": h, "look": look, "neck": 24.0})
	if not scoot:
		out.append({"name": "hold", "len": _hold_len(Vector2(0.5, 0.9) if brief else Vector2(2.0, 4.0)), "arms": _kept(plant, "prop"), "pose": up, "add": legs, "lift": h, "sag": true, 
			"look": look, "neck": 24.0, "life": "shift"})
	return out


func _sit_phases(arms: Array, ls: float) -> Array:
	var first: String = _hand if arms.has(_hand) else str(arms[0])
	var second =  _other(first)
	var spine =  {}
	for i in 3:
		spine[SPINE[i]] = _abs(SPINE[i], [16.0, 16.0, 12.0][i])
	var legs =  _legs_abs(42.0, 80.0, 5.0, 0.0)
	var h_prop =  _prop_h(ls)
	var h =  0.45 * ls
	var out =  []
	var a1 =  {first: {"plant": "sit", "goal": h}, second: {"plant": "keep", "pole": "prop"}}
	var a2 =  {first: {"plant": "keep", "pole": "sit"}, second: {"plant": "sit", "goal": h}}
	out.append({"name": "hand1", "len": 0.5, "arms": a1, "lift": h_prop, "pose": spine, "add": _legs_add(18.0, 30.0), "look": "attacker", "neck": 18.0})
	out.append({"name": "hand2", "len": 0.5, "arms": a2, "lift": h_prop, "pose": spine, "add": _legs_add(18.0, 30.0), "look": "attacker", "neck": 14.0})
	var keep =  {first: {"plant": "keep", "pole": "sit"}, second: {"plant": "keep", "pole": "sit"}}
	out.append({"name": "sit", "len": 1.0, "arms": keep, "lift": h, "pose": _merge(spine, legs), "look": "attacker", "neck": 10.0})
	out.append({"name": "hold", "len": _hold_len(Vector2(2.0, 3.0)), "arms": keep, "lift": h, "sag": true, "pose": _merge(spine, legs), 
		"look": "attacker", "neck": 10.0, "life": "breath"})
	return out


func _scoot_phases(plant: Dictionary, ls: float, w: Dictionary) -> Array:
	var h =  _prop_h(ls) * 0.92
	var keep =  {}
	var ride =  {}
	for side in plant:
		keep[side] = {"plant": "keep", "pole": "prop"}
		ride[side] = {"plant": "keep", "pole": "prop", "ride": true}
	var spine =  {}
	for i in 3:
		spine[SPINE[i]] = _abs(SPINE[i], [10.0, 12.0, 12.0][i])
	var bent =  {}
	var straight =  {}
	var feet =  []
	for side in SIDES:
		if bool(w["leg" + side]):
			continue
		bent["thigh" + side] = _abs("thigh" + side, 72.0, 6.0)
		bent["shin" + side] = _abs("shin" + side, 112.0)
		bent["foot" + side] = _abs("foot" + side, -12.0)
		straight["thigh" + side] = _abs("thigh" + side, 38.0, 6.0)
		straight["shin" + side] = _abs("shin" + side, 52.0)
		straight["foot" + side] = _abs("foot" + side, 6.0)
		feet.append("foot" + side)
	var out =  []
	out.append({"name": "knee", "len": 0.5, "arms": keep, "lift": h, "pose": _merge(spine, bent), "look": "attacker", "neck": 22.0})
	out.append({"name": "push", "len": 0.7, "arms": ride, "lift": h, "pose": _merge(spine, straight), "look": "attacker", "neck": 22.0, 
		"slide": 0.13 * ls, "slide_on": feet, "hip": _tv("HIP_LIFT", HIP_LIFT), "slick": SLIDE_PARTS + ["farmL", "farmR", "handL", "handR"], "grip": feet})
	return out


func _press_phases(plant: Dictionary, ls: float) -> Array:
	var spine =  {}
	for i in 3:
		spine[SPINE[i]] = _abs(SPINE[i], -8.0)
	var knee =  _hand
	var legs =  {"thigh" + knee: _abs("thigh" + knee, 22.0, 18.0), "shin" + knee: _abs("shin" + knee, 45.0)}
	var h =  _tv("PRESS_H", 0.38) * ls if plant.size() == 2 else 0.3 * ls
	var out =  []
	out.append({"name": "hands", "len": 0.5, "arms": _plants(plant, "press"), "neck": -10.0, "look": "forward"})
	out.append({"name": "up", "len": 1.0, "arms": _kept(plant, "press"), "pose": _merge(spine, legs), "lift": h, "neck": -26.0, "look": "forward"})
	out.append({"name": "hold", "len": _hold_len(Vector2(1.5, 3.0)), "arms": _kept(plant, "press"), "pose": _merge(spine, legs), "lift": h, "sag": true, 
		"neck": -24.0, "look": "forward", "life": "scan"})
	return out


func _look_back_phases(plant: Dictionary, ls: float) -> Array:
	var to =  _attacker() - rd.part_position("chestU")
	var local =  rd.body("chestU").global_basis.orthonormalized().inverse() * to
	_look_sign = signf(local.x) if absf(local.x) > 0.05 else (1.0 if _rng.randf() < 0.5 else -1.0)
	var spine =  {}
	for i in 3:
		spine[SPINE[i]] = _abs(SPINE[i], -7.0, 0.0, 11.0 * _look_sign)
	var h =  0.4 * ls
	var out =  []
	out.append({"name": "twist", "len": 0.6, "arms": _plants(plant, "keep"), "pose": spine, "lift": h, "neck": -14.0, "yaw": 62.0 * _look_sign})
	out.append({"name": "hold", "len": _hold_len(Vector2(1.5, 2.5)), "arms": _plants(plant, "keep"), "pose": spine, "lift": h, "sag": true, 
		"neck": -14.0, "yaw": 66.0 * _look_sign, "life": "breath"})
	out.append({"name": "untwist", "len": 0.5, "arms": _plants(plant, "keep"), "lift": h * 0.9, "neck": -20.0, "look": "forward"})
	return out


func _crawl_phases(ls: float, w: Dictionary) -> Array:
	var out =  []
	var a =  _hand
	var n =  2 + int(_rng.randf() < energy()) + int(_rng.randf() < energy() * 0.5)
	var h =  0.26 * ls
	for i in n:
		var b =  _other(a)
		var knee =  {}
		if not bool(w["leg" + b]):
			knee["thigh" + b] = _abs("thigh" + b, 8.0, 22.0)
			knee["shin" + b] = _abs("shin" + b, 38.0)
		knee["thigh" + a] = _abs("thigh" + a, 0.0, 8.0)
		knee["shin" + a] = _abs("shin" + a, 8.0)
		var pushed =  {}
		if not bool(w["leg" + b]):
			pushed["thigh" + b] = _abs("thigh" + b, 2.0, 14.0)
			pushed["shin" + b] = _abs("shin" + b, 12.0)
		var reach =  {a: {"plant": "reach"}, b: {"plant": "keep", "pole": "press"}}
		var pull =  {a: {"plant": "keep", "pole": "reach"}, b: {"plant": "keep", "pole": "press"}}
		out.append({"name": "reach%d" % i, "len": 0.6, "arms": reach, "pose": knee, "lift": h, "lift_on": [b], "neck": -22.0, "look": "forward"})
		out.append({"name": "pull%d" % i, "len": 0.8, "arms": pull, "pose": pushed, "lift": h, "neck": -22.0, "look": "forward", 
			"slide": 0.16 * ls, "slide_on": ["hand" + a, "shin" + b], "slick": SLIDE_PARTS, "grip": ["hand" + a, "shin" + b]})
		a = b
	return out


func _down_phase(name: String, plant: Dictionary, len: float) -> Dictionary:
	var collapse =  energy() < 0.3
	var arms =  {}
	for side in plant:
		arms[side] = {"plant": "keep", "glide": "back"}
	return {"name": "collapse" if collapse else name, "len": 0.3 if collapse else len, "arms": arms, "lift": -1.0, "down": true, "neck": 6.0}


func _plants(plant: Dictionary, how: String, goal =  -1.0) -> Dictionary:
	var out =  {}
	for side in plant:
		out[side] = {"plant": how, "goal": goal}
	return out


func _kept(plant: Dictionary, pole: String, glide =  "") -> Dictionary:
	var out =  {}
	for side in plant:
		out[side] = {"plant": "keep", "pole": pole, "glide": glide}
	return out


func _shield_side(arms: Array) -> String:
	if arms.size() == 1:
		return str(arms[0])
	var to =  _attacker() - rd.part_position("chestU")
	var best =  str(arms[0])
	var d =  - INF
	for side in arms:
		var s =  rd.joint_position("uarm" + side) - rd.part_position("chestU")
		var k =  s.normalized().dot(to.normalized())
		if k > d:
			d = k
			best = str(side)
	return best


func _low_side() -> String:
	var l =  rd.joint_position("uarmL").y if rd.is_attached("uarmL") else INF
	var r =  rd.joint_position("uarmR").y if rd.is_attached("uarmR") else INF
	return "L" if l <= r else "R"


static func _other(side: String) -> String:
	return "R" if side == "L" else "L"


func _abs(part: String, flex: float, out =  0.0, twist =  0.0) -> Quaternion:
	var q =  ctrl._rest_rel(part) * DollStruggle._flex(part, flex)
	if out != 0.0:
		q = q * DollStruggle._out(part, out)
	if twist != 0.0:
		q = q * DollStruggle._twist(twist)
	return q


func _legs_abs(thigh: float, shin: float, out: float, foot: float) -> Dictionary:
	var d =  {}
	for side in SIDES:
		var lag =  0.0 if side == _hand else -6.0
		d["thigh" + side] = _abs("thigh" + side, thigh + lag, out)
		d["shin" + side] = _abs("shin" + side, shin + lag * 1.4)
		d["foot" + side] = _abs("foot" + side, foot)
	return d


func _legs_add(thigh: float, shin: float) -> Dictionary:
	var d =  {}
	for side in SIDES:
		var lag =  0.0 if side == _hand else -8.0
		d["thigh" + side] = DollStruggle._flex("thigh" + side, thigh + lag)
		d["shin" + side] = DollStruggle._flex("shin" + side, shin + lag * 1.5)
	return d


func _curl_add(spine: float, neck: float, thigh: float, shin: float) -> Dictionary:
	var d =  {}
	for part in SPINE:
		d[part] = DollStruggle._flex(part, spine * 0.33)
	d["neck"] = DollStruggle._flex("neck", neck)
	for side in SIDES:
		d["thigh" + side] = DollStruggle._flex("thigh" + side, thigh)
		d["shin" + side] = DollStruggle._flex("shin" + side, shin)
	return d


func _curl_abs(thigh: float, shin: float) -> Dictionary:
	var d =  _legs_abs(thigh, shin, 4.0, 8.0)
	for i in 3:
		d[SPINE[i]] = _abs(SPINE[i], [16.0, 20.0, 18.0][i])
	return d


func _spine_twist(deg: float) -> Dictionary:
	var to =  _attacker() - rd.part_position("chestU")
	var local =  rd.body("chestU").global_basis.orthonormalized().inverse() * to
	var sgn =  signf(local.x) if absf(local.x) > 0.05 else 1.0
	return {"chestL": _abs("chestL", 4.0, 0.0, deg * 0.4 * sgn), "chestU": _abs("chestU", 6.0, 0.0, deg * 0.6 * sgn)}


static func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out =  a.duplicate()
	for k in b:
		out[k] = b[k]
	return out




func _arm_upper() -> float:
	return (rd.joint_offset("farm" + _hand, "uarm" + _hand) - rd.joint_offset("uarm" + _hand, "uarm" + _hand)).length()


func _forearm() -> float:
	return (rd.joint_offset("hand" + _hand, "farm" + _hand) - rd.joint_offset("farm" + _hand, "farm" + _hand)).length()\
	+ rd.joint_offset("hand" + _hand, "hand" + _hand).length()


func _shoulder(side: String) -> Vector3:
	return rd.body("chestU").global_transform * rd.joint_offset("uarm" + side, "chestU")


func _shoulder_h(how: String) -> float:
	return _shoulder_mid(how).y - _g


func _shoulder_mid(how: String) -> Vector3:
	var l =  _shoulder("L")
	var r =  _shoulder("R")
	if how == "low":
		return l if l.y <= r.y else r
	return (l + r) * 0.5


func _lift_plan(s: float) -> float:
	if not _ph.has("lift"):
		return -1.0
	if _ph.get("down", false):
		return lerpf(_h0, _lie_h, s)
	var goal: float = float(_ph.lift)
	if _ph.get("sag", false):
		return goal - (goal - _lie_h) * _hold_sag * clampf(_pt / maxf(_len, 0.01), 0.0, 1.0)
	return lerpf(_h0, goal, s)


func _slide_plan(s: float) -> float:
	return float(_ph.get("slide", 0.0)) * s


func _planned_chest(s: float) -> Transform3D:
	var now =  rd.body("chestU").global_transform
	var h =  _lift_plan(s)
	if h < 0.0 and not _ph.has("slide"):
		return now
	var xf =  _chest_at(h)
	xf.origin += _dir * _slide_plan(s)
	return xf


func _chest_at(h: float) -> Transform3D:
	var xf =  _chest0
	if h >= 0.0:
		var v =  _sh0 - _pivot0
		var d =  Vector3(v.x, 0.0, v.z)
		d = d.normalized() if d.length_squared() > 0.0001 else _dir
		var axis =  d.cross(Vector3.UP).normalized()
		var arm =  v - axis * v.dot(axis)
		var l =  arm.length()
		if l > 0.05:
			var th0 =  asin(clampf(arm.y / l, -1.0, 1.0))
			var th =  asin(clampf((h + _g - _pivot0.y) / l, -0.3, 0.95))
			var r =  Basis(axis, th - th0)
			xf = Transform3D(r, _pivot0 - r * _pivot0) * xf
	return xf


func _outward(side: String) -> Vector3:
	var d =  _shoulder(side) - rd.part_position("chestU")
	d.y = 0.0
	return d.normalized() if d.length_squared() > 1e-05 else Vector3.RIGHT


func _floor_at(p: Vector3) -> float:
	var q =  PhysicsRayQueryParameters3D.create(Vector3(p.x, _g + 0.6, p.z), Vector3(p.x, _g - 0.8, p.z))
	q.exclude = rd.rids()
	q.collision_mask = 1
	var hit =  rd.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else _g


func _spot(side: String, how: String, goal: float) -> Vector3:
	var s =  _shoulder(side)
	var sp =  Vector3(s.x, 0.0, s.z)
	var out =  _outward(side)
	var head =  _dir
	var at =  sp
	_elbows.erase(side)
	_starts.erase(side)
	_ends.erase(side)
	var end =  _chest_at(goal) * rd.joint_offset("uarm" + side, "chestU") if goal > 0.0 else s
	var ep =  Vector3(end.x, 0.0, end.z)
	match how:
		"press":
			at = sp + head * 0.1 + out * 0.08
		"prop":
			var e =  ep + out * _tv("ELBOW_OUT", 0.08) - head * _tv("ELBOW_BACK", 0.09)
			e.y = _floor_at(e) + 0.045
			var w_end =  e - head * _forearm() * 0.92 - out * 0.02
			w_end.y = _floor_at(w_end) + DollReach.HAND_HALF.z
			var lo =  _arm_upper()
			var r0 =  sqrt(maxf(lo * lo - pow(s.y - e.y, 2.0), 0.01)) * 0.95
			var e0 =  sp + (out * 0.8 - head * 0.6).normalized() * r0
			e0.y = e.y
			_ends[side] = [w_end, e]
			var w0 =  e0 - head * _forearm() * 0.92 - out * 0.02
			w0.y = _floor_at(w0) + DollReach.HAND_HALF.z
			_starts[side] = [w0, e0]
			_elbows[side] = e0
			return w0
		"sit":
			at = ep + out * _tv("SIT_OUT", 0.16) - head * _tv("SIT_BACK", 0.02)
		"reach":
			at = sp + head * 0.42 + out * 0.12
		"side":
			var front =  rd.body("chestU").global_basis.z
			front.y = 0.0
			front = front.normalized() if front.length_squared() > 0.0001 else head
			var e2 =  ep - head * 0.02
			e2.y = _floor_at(e2) + 0.045
			var w2 =  e2 + front * _forearm() * 0.92
			w2.y = _floor_at(w2) + DollReach.HAND_HALF.z
			var lo2 =  _arm_upper()
			var r2 =  sqrt(maxf(lo2 * lo2 - pow(s.y - e2.y, 2.0), 0.01)) * 0.95
			var e3 =  sp + (front * 0.5 - head * 0.85).normalized() * r2
			e3.y = e2.y
			var w3 =  e3 + front * _forearm() * 0.92
			w3.y = _floor_at(w3) + DollReach.HAND_HALF.z
			_ends[side] = [w2, e2]
			_starts[side] = [w3, e3]
			_elbows[side] = e3
			return w3
	at.y = _floor_at(at) + DollReach.HAND_HALF.z
	return at


func _pole(side: String, how: String) -> Vector3:
	var out =  _outward(side)
	var head =  _dir
	match how:
		"press":
			return (out * 0.75 - head * 0.35 + Vector3.UP * 0.3).normalized()
		"prop":
			return (Vector3.DOWN * 0.55 + head * 0.6 + out * 0.3).normalized()
		"sit":
			return (head * 0.85 + out * 0.35).normalized()
		"reach":
			return (out * 0.6 + Vector3.UP * 0.5 - head * 0.2).normalized()
		"side":
			var front =  rd.body("chestU").global_basis.z
			return (Vector3.DOWN * 0.5 - front * 0.4 + head * 0.3).normalized()
	return (out * 0.6 + Vector3.DOWN * 0.4).normalized()


func _palm(side: String) -> Vector3:
	return rd.body("hand" + side).global_transform * Vector3(0.0, - DollReach.HAND_HALF.y * 0.4, 0.0)


func _in_contact(part: String) -> bool:
	if not rd.is_attached(part):
		return false
	var key =  part.left(part.length() - 1)
	var reach: float = CONTACT.get(key, 0.09)
	var p =  rd.joint_position(part) if key == "farm" else rd.part_position(part)
	return p.y - _floor_at(p) <= reach




func _enter(ph: Dictionary) -> void :
	var was =  _ph
	_ph = ph
	phase = str(ph.name)
	_pt = 0.0
	var k =  _speed * lerpf(1.7, 1.0, energy())
	_len = float(ph.len) * (1.0 if ph.get("fast", false) else k)
	_from.clear()
	for part in _driven:
		_from[part] = _rel.get(part, rd.target_rel(part))
	for part in _parts(ph):
		if not _from.has(part):
			_from[part] = rd.pose_override.get(part, ctrl._rel(part))
	_h0 = _shoulder_h(str(ph.get("measure", "mid")))
	_chest0 = rd.body("chestU").global_transform
	_pivot0 = rd.part_position("pelvis")
	_sh0 = _shoulder_mid(str(ph.get("measure", "mid")))
	_hold_sag = 0.0
	if ph.get("sag", false):
		_hold_sag = (1.0 - energy()) * 0.45 + 0.05
	if ph.has("slide"):
		_x0 = rd.part_position("pelvis")
	var arms: Dictionary = ph.get("arms", {})
	var prev_arms: Dictionary = was.get("arms", {})
	if was.has("slide"):
		for side in prev_arms:
			if (prev_arms[side] as Dictionary).get("ride", false) and _spots.has(side):
				_spots[side] = (_spots[side] as Vector3) + _dir * float(was.slide)
	for side in SIDES:
		if not arms.has(side):
			_spots.erase(side)
			_elbows.erase(side)
			continue
		var spec: Dictionary = arms[side]
		if spec.has("plant"):
			var how =  str(spec.plant)
			_glide.erase(side)
			if how == "keep" and _spots.has(side):
				var to =  str(spec.get("glide", ""))
				var src: Dictionary = _ends if to == "out" else (_starts if to == "back" else {})
				if src.has(side) and _elbows.has(side):
					_glide[side] = [_spots[side], _elbows[side]]
					_spots[side] = (src[side] as Array)[0]
					_elbows[side] = (src[side] as Array)[1]
				_hand0[side] = _spots[side]
			else:
				if how == "keep":
					var pv: Dictionary = prev_arms.get(side, {})
					how = str(pv.get("plant", "press")) if str(pv.get("plant", "keep")) != "keep" else str(pv.get("pole", "press"))
				_spots[side] = _spot(side, how, float(spec.get("goal", -1.0)))
				_hand0[side] = _palm(side)
				spec["pole_how"] = how
			if not spec.has("pole_how"):
				var pv2: Dictionary = prev_arms.get(side, {})
				spec["pole_how"] = str(spec.get("pole", pv2.get("pole_how", "press")))
			if spec.has("pole"):
				spec["pole_how"] = str(spec.pole)


func _parts(ph: Dictionary) -> Array:
	var out =  []
	for key in ["pose", "add"]:
		var d: Dictionary = ph.get(key, {})
		for part in d:
			out.append(part)
	var arms: Dictionary = ph.get("arms", {})
	for side in arms:
		out.append_array(["uarm" + side, "farm" + side, "hand" + side])
	if ph.has("neck") or ph.has("look") or ph.has("yaw"):
		out.append_array(["neck", "head"])
	if ph.get("writhe", false):
		out.append_array(DollStruggle.PARTS)
	if ph.get("arms_in", false) or ph.get("hug", false):
		for side in SIDES:
			if not arms.has(side):
				out.append_array(["uarm" + side, "farm" + side])
	return out


static func _ease(x: float) -> float:
	var t =  clampf(x, 0.0, 1.0)
	return t * t * t * (10.0 - 15.0 * t + 6.0 * t * t)


func _drive(dt: float) -> void :
	var e =  energy()
	var s =  _ease(_pt / maxf(_len, 0.01))
	var targets =  {}
	var pose: Dictionary = _ph.get("pose", {})
	for part in pose:
		targets[part] = pose[part]
	var add: Dictionary = _ph.get("add", {})
	for part in add:
		targets[part] = rd.target_rel(part) * (add[part] as Quaternion)
	_head_targets(targets, dt)
	if _ph.get("writhe", false):
		var wp: Dictionary = ctrl.struggle.writhe(_t, lerpf(0.5, 1.0, e), kind != "front")
		for part in wp:
			targets[part] = ctrl._rest_rel(part) * (wp[part] as Quaternion)
	if _ph.get("arms_in", false) or _ph.get("hug", false):
		var arms_spec: Dictionary = _ph.get("arms", {})
		for side in SIDES:
			if arms_spec.has(side):
				continue
			var hug: bool = _ph.get("hug", false)
			targets["uarm" + side] = _abs("uarm" + side, 48.0 if hug else 28.0, -12.0 if hug else 6.0)
			targets["farm" + side] = _abs("farm" + side, 112.0 if hug else 80.0)
	var planted =  _arm_targets(targets, s, dt)
	_life(targets)
	var parts =  {}
	for part in _from:
		parts[part] = true
	for part in targets:
		parts[part] = true
	var touched: Array = []
	var base =  ctrl.profile.live().ground_strength * (1.0 - ctrl._stun) * ctrl.vigor
	for part in parts:
		if not rd.bodies.has(part) or not rd.is_attached(part) or rd.free_parts.has(part):
			continue
		var to: Quaternion = targets.get(part, rd.target_rel(part))
		var from: Quaternion = _from.get(part, to)
		var q =  from.slerp(to, s) if not (part in planted and s >= 1.0) else to
		_rel[part] = q
		rd.pose_override[part] = q
		var strong =  ARM_STRENGTH if part in planted else ACT_STRENGTH
		rd.strength[part] = maxf(base, lerpf(strong.x, strong.y, e) * (1.0 - 0.6 * ctrl._stun))
		touched.append(part)
	for part in _driven:
		if not part in touched:
			rd.pose_override.erase(part)
			_rel.erase(part)
	_driven = touched
	if s >= 1.0:
		for part in _from.keys():
			if not targets.has(part):
				_from.erase(part)
				rd.pose_override.erase(part)
				_rel.erase(part)
				_driven.erase(part)
	_stiffen(planted)
	_support(dt, s, e)
	_slide(dt, s, e)
	_hold_head(dt, e)


func _head_targets(targets: Dictionary, dt: float) -> void :
	if not (_ph.has("neck") or _ph.has("look") or _ph.has("yaw")):
		return
	var pitch: float = float(_ph.get("neck", 0.0))
	var yaw =  0.0
	var mode =  str(_ph.get("look", ""))
	var k: float = float(_ph.get("look_k", 1.0))
	if _ph.has("yaw"):
		yaw = float(_ph.yaw)
	elif mode != "":
		var chest =  rd.body("chestU")
		var at =  Vector3.ZERO
		match mode:
			"attacker", "away":
				at = _attacker()
			"wound":
				at = _wound_at()
			"forward":
				at = chest.global_position + _dir * 2.0
			_:
				var a =  _t * 0.22 + float(_rng.seed % 100)
				at = chest.global_position + Vector3(cos(a), 0.3, sin(a)) * 3.0
		var local =  chest.global_basis.orthonormalized().inverse() * (at - chest.global_position)
		yaw = rad_to_deg(atan2(local.x, local.z)) if kind != "front" else rad_to_deg(atan2(local.x, - local.z)) * 0.5
		if absf(yaw) > 110.0 and signf(yaw) != signf(_yaw) and absf(_yaw) > 5.0:
			yaw = signf(_yaw) * LOOK_YAW
		if mode == "away":
			yaw = - signf(yaw) * 55.0
		elif mode == "wound" and kind == "back":
			pitch = maxf(pitch, 30.0)
		yaw = clampf(yaw, - LOOK_YAW, LOOK_YAW) * k
	_yaw += (yaw - _yaw) * (1.0 - exp( - dt / 0.15))
	yaw = _yaw
	targets["neck"] = _abs("neck", pitch * 0.6, 0.0, yaw * 0.45)
	targets["head"] = _abs("head", pitch * 0.4, 0.0, yaw * 0.55)


func _wound_at() -> Vector3:
	var b =  rd.bleeding
	if b != null:
		for wnd in b.wounds:
			var part =  str(wnd.part)
			if (part in BELLY or part in UPPER) and rd.bodies.has(part):
				return rd.part_position(part)
	return rd.part_position("waist")


func _arm_targets(targets: Dictionary, s: float, dt: float) -> Array:
	var planted: Array = []
	var arms: Dictionary = _ph.get("arms", {})
	if arms.is_empty():
		_arm_f.clear()
		return planted
	var reach =  ctrl.injury.reach
	var w =  _wounds()
	var now =  rd.body("chestU").global_transform
	var plan =  _planned_chest(s)
	var map =  now * plan.affine_inverse()
	var turn =  map.basis.orthonormalized()
	for side in arms:
		if not _arm_free(side, w):
			continue
		var spec: Dictionary = arms[side]
		var sh =  rd.joint_position("uarm" + side)
		var centre =  Vector3.ZERO
		var pole =  Vector3.ZERO
		var n =  Vector3.UP
		var tau =  _tv("ARM_TAU", ARM_TAU)
		if spec.has("plant"):
			if not _spots.has(side):
				continue
			var spot: Vector3 = _spots[side]
			var elbow: Vector3 = _elbows.get(side, Vector3.ZERO)
			if _glide.has(side):
				var g0: Array = _glide[side]
				spot = (g0[0] as Vector3).lerp(spot, s)
				elbow = (g0[1] as Vector3).lerp(elbow, s)
			if spec.get("ride", false):
				spot += _dir * _slide_plan(s)
			var h0: Vector3 = _hand0.get(side, spot)
			if h0.distance_to(spot) > 0.04 and s < 1.0:
				centre = h0.lerp(spot, s) + Vector3.UP * 0.12 * sin(PI * s)
			else:
				centre = spot
			if _elbows.has(side):
				var s_plan =  plan * rd.joint_offset("uarm" + side, "chestU")
				pole = turn * (elbow - (s_plan + centre) * 0.5).normalized()
			else:
				pole = turn * _pole(side, str(spec.get("pole_how", "press")))
			var floor_y =  centre.y
			centre = map * centre
			centre.y = minf(centre.y, floor_y)
			n = turn * n
			planted.append_array(["uarm" + side, "farm" + side, "hand" + side])
		else:
			var head =  rd.part_position("head")
			var face =  rd.body("head").global_basis.z.normalized()
			var to =  (_attacker() - head).normalized()
			var guard =  (face * 0.65 + to * 0.35).normalized()
			var far =  0.24 if str(spec.free) == "shield" else 0.17
			centre = head + guard * far
			n = - to
			pole = (_outward(side) * 0.75 - face * 0.25 + Vector3.DOWN * 0.2).normalized()
			tau = _tv("FREE_TAU", FREE_TAU)
		var arm =  reach._arm_len(side) * 1.02
		var aim =  sh + (centre - sh).limit_length(arm)
		var sol =  reach._solve_pole(side, aim, n, "brace", pole)
		if sol.is_empty():
			continue
		var f =  1.0 - exp( - dt / tau)
		for part in sol:
			var prev: Quaternion = _arm_f.get(part, _rel.get(part, ctrl._rel(part)))
			_arm_f[part] = prev.slerp(sol[part] as Quaternion, f)
			targets[part] = _arm_f[part]
	return planted


func _life(targets: Dictionary) -> void :
	var life =  str(_ph.get("life", ""))
	if life == "":
		return
	var e =  energy()
	var seed =  float(_rng.seed % 1000) * 0.01
	match life:
		"breath":
			var b =  sin(_t * TAU * lerpf(0.75, 0.35, e)) * lerpf(3.0, 1.5, e)
			for part in ["chestL", "chestU"]:
				if targets.has(part):
					targets[part] = (targets[part] as Quaternion) * DollStruggle._flex(part, b * (-1.0 if kind == "front" else 1.0))
		"rock":
			var r =  sin(_t * TAU / 3.2 + seed) * 15.0
			for side in SIDES:
				var key: String = "thigh" + side
				if targets.has(key):
					targets[key] = (targets[key] as Quaternion) * DollStruggle._out(key, r if side == "L" else - r)
		"shift":
			var u =  sin(_t * 1.3 + seed)
			for side in SIDES:
				var key: String = "thigh" + side
				var sk: String = "shin" + side
				var amt =  u * (12.0 if side == "L" else -12.0)
				targets[key] = targets.get(key, rd.target_rel(key)) * DollStruggle._flex(key, amt)
				targets[sk] = targets.get(sk, rd.target_rel(sk)) * DollStruggle._flex(sk, amt * 1.6)
		"curl":
			var c =  (sin(_t * TAU / 2.6 + seed) * 0.5 + 0.5) * 8.0
			for part in SPINE:
				if targets.has(part):
					targets[part] = (targets[part] as Quaternion) * DollStruggle._flex(part, c * 0.5)
			for side in SIDES:
				var key: String = "thigh" + side
				if targets.has(key):
					targets[key] = (targets[key] as Quaternion) * DollStruggle._flex(key, c)
		"scan":
			var y =  sin(_t * 0.9 + seed) * 22.0
			if targets.has("neck"):
				targets["neck"] = (targets["neck"] as Quaternion) * DollStruggle._twist(y * 0.45)
			if targets.has("head"):
				targets["head"] = (targets["head"] as Quaternion) * DollStruggle._twist(y * 0.55)


func _stiffen(planted: Array) -> void :
	var want =  {}
	for part in planted:
		want[part] = Ragdoll.MUSCLE_RESPONSE * _tv("ARM_RESPONSE", ARM_RESPONSE)
	if not planted.is_empty():
		for part in SPINE:
			want[part] = Ragdoll.MUSCLE_RESPONSE * _tv("SPINE_RESPONSE", SPINE_RESPONSE)
	for part in _stiff:
		if not want.has(part):
			rd.response[part] = Ragdoll.MUSCLE_RESPONSE
	_stiff.clear()
	for part in want:
		rd.response[part] = want[part]
		_stiff.append(part)


func _unstiff() -> void :
	for part in _stiff:
		rd.response[part] = Ragdoll.MUSCLE_RESPONSE
	_stiff.clear()


func _support(dt: float, s: float, e: float) -> void :
	support = 0.0
	if not _ph.has("lift"):
		_sup_k = 0.0
		return
	var arms: Dictionary = _ph.get("arms", {})
	var on_parts: Array = []
	var list: Array = _ph.get("lift_on", arms.keys())
	for side in list:
		if not arms.has(side) or not _spots.has(side):
			continue
		var how =  str((arms[side] as Dictionary).get("pole_how", "press"))
		var part: String = ("farm" + side) if how == "prop" or how == "side" else ("hand" + side)
		on_parts.append(part)
	if on_parts.is_empty():
		return
	var touching: Array = []
	for part in on_parts:
		if _in_contact(part):
			touching.append(part)
	_sup_k += (float(touching.size()) / float(on_parts.size()) - _sup_k) * (1.0 - exp( - dt / _tv("SUPPORT_TAU", 0.12)))
	if _sup_k < 0.01:
		return
	var measure =  str(_ph.get("measure", "mid"))
	var h =  _shoulder_h(measure)
	var plan =  _lift_plan(s)
	var cap =  _tv("SUPPORT_MAX", SUPPORT_MAX) * lerpf(0.55, 1.0, e)
	if _ph.get("down", false):
		cap *= 1.0 - s * 0.7
		if str(_ph.name) == "collapse":
			cap *= 1.0 - s
	var chest =  rd.body("chestU")
	var vy =  chest.linear_velocity.y
	var f =  UPPER_KG * 9.8 * _tv("SUPPORT_FF", SUPPORT_FF) + _tv("SUPPORT_K", SUPPORT_K) * (plan - h) - _tv("SUPPORT_C", SUPPORT_C) * vy
	f *= clampf(_sup_k * 3.0, 0.0, 1.0)
	f = clampf(f, 0.0, cap)
	support = f
	chest.apply_central_impulse(Vector3.UP * f * dt)


func _slide(dt: float, s: float, e: float) -> void :
	slide = 0.0
	var slick: Array = _ph.get("slick", [])
	var grip: Array = _ph.get("grip", [])
	var want =  {}
	for part in slick:
		want[part] = _tv("SLICK", SLICK)
	for part in grip:
		want[part] = _tv("GRIP", GRIP)
	for part in _friction:
		if not want.has(part):
			rd.set_friction(part, Ragdoll.FRICTION)
	_friction.clear()
	for part in want:
		if rd.bodies.has(part):
			rd.set_friction(part, float(want[part]))
			_friction.append(part)
	if _ph.has("hip"):
		var feet: Array = _ph.get("slide_on", [])
		var hit: Array = []
		for part in feet:
			if _in_contact(part):
				hit.append(part)
		if not hit.is_empty():
			var fh: float = float(_ph.hip) * lerpf(0.6, 1.0, e) * sin(PI * s)
			rd.body("pelvis").apply_central_impulse(Vector3.UP * fh * dt)
	if not _ph.has("slide"):
		return
	var on_parts: Array = []
	for part in _ph.get("slide_on", []):
		if _in_contact(str(part)):
			on_parts.append(part)
	if on_parts.is_empty():
		return
	var pel =  rd.body("pelvis")
	var done =  (pel.global_position - _x0).dot(_dir)
	var goal =  float(_ph.slide) * s
	var f =  _tv("SLIDE_K", SLIDE_K) * (goal - done) - _tv("SLIDE_C", SLIDE_C) * pel.linear_velocity.dot(_dir)
	f = clampf(f, 0.0, _tv("SLIDE_MAX", SLIDE_MAX) * lerpf(0.6, 1.0, e))
	slide = f
	var shares =  {"pelvis": 0.45, "chestL": 0.3, "chestU": 0.25}
	for part in shares:
		rd.body(part).apply_central_impulse(_dir * f * float(shares[part]) * dt)


func _hold_head(dt: float, e: float) -> void :
	if not (_ph.has("neck") or _ph.has("look") or _ph.has("yaw")):
		return
	if not rd.is_attached("head") or not rd.is_attached("neck"):
		return
	var lean =  1.0 - absf(rd.body("neck").global_basis.y.normalized().y)
	var k =  _tv("HEAD_FF", HEAD_FF) * lerpf(0.5, 1.0, e) * lean * 9.8 * dt
	rd.body("head").apply_central_impulse(Vector3.UP * rd.body("head").mass * k)
	rd.body("neck").apply_central_impulse(Vector3.UP * rd.body("neck").mass * k)


func _unslick() -> void :
	for part in _friction:
		rd.set_friction(part, Ragdoll.FRICTION)
	_friction.clear()
