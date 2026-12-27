
























class_name DollInjury
extends RefCounted










const GUT_FLEX =  14.0
const GUT_HIP =  10.0
const GUT_NECK =  12.0
const GUT_KNEE =  20.0

const GUT_SIDE =  6.0



const GUT_ON =  Vector2(0.08, 0.65)
const GUT_PERIOD =  2.0
const GUT_FADE =  1.0



const GUT_NO_STEP =  0.7

const GUT_VARY =  0.15



const PAIN_FLEX =  5.0
const PAIN_SIDE =  2.5
const PAIN_TWIST =  2.5
const PAIN_ON =  0.2
const PAIN_OFF =  1.5


const GUT_PARTS =  ["waist", "chestL", "pelvis"]


const FROM_BEHIND =  0.3
const WHIMPER =  "doll_whimper"

var ctrl: RagdollController
var rd: Ragdoll


var posture =  DollPosture.new()

var reach: DollReach

var _t =  0.0


var _gut_t =  -1.0
var _gut_k =  1.0
var _gut_side =  0.0

var _pain_t =  -1.0
var _pain_side =  0.0



var _leg_weak: Dictionary = {"L": 0.0, "R": 0.0}
var _leg_due: Dictionary = {}
var _leg_giving: Dictionary = {}

var _spine_done =  false

var _wound_rolls =  0
var _neck_due =  -1.0
var _neck_t =  -1.0
var _neck_stand =  0.0
var _neck_w: Dictionary = {}
var _neck_rate0 =  0.0
var _neck_down =  false
var _neck_rolls =  0
var _whimper_wait =  0.0


func _init(controller: RagdollController) -> void :
	ctrl = controller
	rd = controller.ragdoll
	reach = DollReach.new(self)


func _p() -> RagdollProfile:
	return ctrl.profile


func _bleeding() -> DollBleeding:
	return rd.bleeding





func on_hit(part: String, pos: Vector3, dir: Vector3, impulse: float) -> void :
	if ctrl.dead:
		return
	var p =  _p()
	if p.leg_collapse and (part.begins_with("thigh") or part.begins_with("shin") or part.begins_with("foot")):
		var side =  part.right(1)
		if not _leg_due.has(side):
			_leg_due[side] = [_t + randf_range(p.leg_collapse_delay.x, p.leg_collapse_delay.y), impulse]
	var pelvis =  rd.body("pelvis")
	var hurt_side =  clampf((pelvis.global_transform.affine_inverse() * pos).x / 0.17, -1.0, 1.0)
	_pain_t = 0.0
	_pain_side = hurt_side
	reach.on_hit()
	if part == "neck" and _neck_on():
		_neck_due = _t
	if p.gut_bend and _in_gut(part, pos, dir):


		_gut_t = 0.0
		_gut_k = randf_range(1.0 - GUT_VARY, 1.0 + GUT_VARY) * clampf(0.85 + impulse / 80.0, 0.9, 1.15)
		_gut_side = hurt_side







func wants_body(part: String, pos: Vector3, dir: Vector3) -> bool:
	return (_p().gut_bend and _in_gut(part, pos, dir)) or (part == "neck" and _neck_on())



func _in_gut(part: String, pos: Vector3, dir: Vector3) -> bool:
	if not part in GUT_PARTS:
		return false
	var body =  rd.body(part)
	var local =  body.global_transform.affine_inverse() * pos
	if part == "chestL" and local.y > 0.0:
		return false
	if part == "pelvis" and local.y < 0.0:
		return false
	var front =  body.global_basis.z.normalized()
	return dir.normalized().dot(front) < FROM_BEHIND



func folding() -> bool:
	return _gut_t >= 0.0 and _gut_t < GUT_PERIOD + GUT_FADE


func can_stand() -> bool:
	if _neck_t >= 0.0:
		return false
	var p =  _p()
	var b =  _bleeding()
	if b == null:
		return true
	if p.spine_paralysis and b.spine_cut:
		return false
	if (p.leg_collapse or (b.tough and not (rd.get_parent() is Player))) and broken_legs() >= 2:
		return false
	if rd.limbs != null and not rd.limbs.legs_ok():
		return false
	return true


func leg_broken() -> bool:
	return _broken_leg() != ""


func broken_legs() -> int:
	var b =  _bleeding()
	if b == null:
		return 0
	var n =  0
	for side in ["L", "R"]:
		if b.bone_broken.has("thigh" + side) or b.bone_broken.has("shin" + side):
			n += 1
	return n


func on_death() -> void :

	reach.drop_all()
	_gut_t = -1.0
	_pain_t = -1.0
	_neck_due = -1.0
	_neck_end()
	posture.clear()


func reset() -> void :
	reach.drop_all()
	_leg_weak = {"L": 0.0, "R": 0.0}
	_leg_due.clear()
	_leg_giving.clear()
	_gut_t = -1.0
	_pain_t = -1.0
	_spine_done = false
	_neck_due = -1.0
	_neck_end()
	posture.clear()




func tick(dt: float) -> void :
	_t += dt
	if ctrl.dead:
		return
	_tick_spine()
	_tick_legs(dt)
	_tick_neck(dt)
	reach.tick(dt)
	_tick_roll()
	_tick_posture(dt)




func _tick_posture(dt: float) -> void :
	var fold =  0.0
	if _gut_t >= 0.0:
		_gut_t += dt
		if not _p().gut_bend or _gut_t >= GUT_PERIOD + GUT_FADE:
			_gut_t = -1.0
		elif _gut_t < GUT_ON.y:
			fold = smoothstep(GUT_ON.x, GUT_ON.y, _gut_t)
		elif _gut_t < GUT_PERIOD:
			fold = 1.0
		else:
			fold = 1.0 - smoothstep(GUT_PERIOD, GUT_PERIOD + GUT_FADE, _gut_t)
		fold *= _gut_k
	var pain =  0.0
	if _pain_t >= 0.0:
		_pain_t += dt
		if _pain_t < PAIN_ON:
			pain = smoothstep(0.0, PAIN_ON, _pain_t)
		elif _pain_t < PAIN_ON + PAIN_OFF:
			pain = 1.0 - smoothstep(PAIN_ON, PAIN_ON + PAIN_OFF, _pain_t)
		else:
			_pain_t = -1.0



	if not (folding() or reach.busy()):
		pain = 0.0
	var nk =  _neck_k()
	posture.flex = GUT_FLEX * fold + PAIN_FLEX * pain + _p().neck_flex * nk
	posture.hip = GUT_HIP * fold
	posture.neck = GUT_NECK * fold + _p().neck_chin * nk
	posture.knee = GUT_KNEE * fold + _p().neck_knee * nk
	posture.side = GUT_SIDE * fold * _gut_side + PAIN_SIDE * pain * _pain_side
	posture.twist = PAIN_TWIST * pain * _pain_side
	posture.no_step = maxf(0.0, GUT_NO_STEP - _gut_t) if _gut_t >= 0.0 else 0.0
	posture.look = reach.look
	posture.look_k = reach.look_k
	posture.hold = folding() or neck_holding() or _neck_due >= 0.0





func neck_holding() -> bool:
	return _neck_t >= 0.0


func neck_down() -> bool:
	return _neck_t >= 0.0 and _neck_down


func _neck_on() -> bool:
	return _p().neck_clutch and _p().clutch_wound and not ctrl.getup_on_request


func _neck_k() -> float:
	if _neck_t < 0.0:
		return 0.0
	return smoothstep(0.0, maxf(_neck_stand, 0.01), _neck_t)


func _neck_wound(b: DollBleeding) -> Dictionary:
	var best: Dictionary = {}
	if b == null:
		return best
	for w in b.wounds:
		if w.part == "neck" and (best.is_empty() or float(w.rate) > float(best.rate)):
			best = w
	return best


func _neck_end() -> void :
	_neck_t = -1.0
	_neck_w = {}
	_neck_rate0 = 0.0
	_neck_down = false


func _tick_neck(dt: float) -> void :
	var p =  _p()
	var b =  _bleeding()
	if _neck_due >= 0.0:
		var w =  _neck_wound(b)
		if not w.is_empty() and _neck_on():
			_neck_due = -1.0
			if _neck_t < 0.0:
				_neck_t = 0.0
				_neck_stand = randf_range(p.neck_stand_time.x, p.neck_stand_time.y)
				_neck_down = false
				_neck_rolls = 0
				_whimper_wait = randf_range(p.neck_whimper_gap.x, p.neck_whimper_gap.y)
			_neck_w = w
			_neck_rate0 = maxf(_neck_rate0, float(w.rate))
		elif _t - _neck_due > 0.5:
			_neck_due = -1.0
	if _neck_t < 0.0:
		return
	if not _neck_on() or b == null:
		_neck_end()
		return
	if not b.wounds.has(_neck_w):
		var w =  _neck_wound(b)
		if w.is_empty():
			_neck_end()
			return
		_neck_w = w
	if float(_neck_w.rate) < _neck_rate0 * p.neck_until:
		_neck_end()
		return
	_neck_t += dt
	if ctrl._stagger_body != null:
		if _neck_t >= _neck_stand and not ctrl._giving_way:
			ctrl._giving_way = true
			ctrl._give_way_t = 0.0
		var weak =  p.neck_leg_weak * _neck_k()
		for part in RagdollController.LEGS:
			rd.strength[part] = float(rd.strength[part]) * (1.0 - weak)
	elif ctrl.state == RagdollController.State.ANIMATED:
		if not ctrl.lying and _neck_t >= _neck_stand:
			ctrl._collapse()
	elif ctrl.state == RagdollController.State.DYNAMIC:
		_neck_down = true
		_neck_roll()
		_whimper(dt)


func _neck_roll() -> void :
	var p =  _p()
	if _neck_rolls >= p.neck_rolls or ctrl._supine() or ctrl._settle < p.neck_roll_after\
	or ctrl.vigor < DollReach.WEAK:
		return
	var spine =  rd.body("chestU").global_position - rd.body("pelvis").global_position
	var side =  Vector3.UP.cross(spine)
	side.y = 0.0
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * (1.0 if randf() < 0.5 else -1.0)
	if ctrl.roll(side * RagdollController.TURN_OVER_SPEED + Vector3.UP * RagdollController.TURN_OVER_LIFT, 1.0):
		_neck_rolls += 1


func _tick_roll() -> void :
	var p =  _p()
	if ctrl.state == RagdollController.State.ANIMATED:
		_wound_rolls = 0
		return
	if ctrl.state != RagdollController.State.DYNAMIC or ctrl._stagger_body != null or not p.clutch_wound\
	or ctrl.getup_on_request or reach.busy() or _neck_t >= 0.0 or _wound_rolls >= p.neck_rolls\
	or ctrl._settle < p.neck_roll_after or ctrl.vigor < DollReach.WEAK or ctrl._supine():
		return
	var b =  _bleeding()
	if b == null:
		return
	var worst: Dictionary = {}
	for w in b.wounds:
		if float(w.rate) > float(worst.get("rate", 0.0)) and rd.is_attached(str(w.part)):
			worst = w
	if worst.is_empty() or not reach.buried(worst):
		return
	var spine =  rd.body("chestU").global_position - rd.body("pelvis").global_position
	var side =  Vector3.UP.cross(spine)
	side.y = 0.0
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * (1.0 if randf() < 0.5 else -1.0)
	if ctrl.roll(side * RagdollController.TURN_OVER_SPEED + Vector3.UP * RagdollController.TURN_OVER_LIFT, 1.0):
		_wound_rolls += 1


func _whimper(dt: float) -> void :
	_whimper_wait -= dt
	if _whimper_wait > 0.0:
		return
	var v =  clampf(ctrl.vigor, 0.0, 1.0)
	var gap =  _p().neck_whimper_gap
	_whimper_wait = randf_range(gap.x, gap.y) / maxf(v, 0.35)
	if v < DollReach.WEAK or not rd.is_attached("head"):
		return
	var db =  lerpf(-10.0, 0.0, v)
	var voice =  DollVoice.of(rd)
	if voice != null:
		if not voice.say(WHIMPER, db):
			return
	else:
		DollVoice.utter(rd, DollVoice.GURGLE if Sfx.stream(DollVoice.GURGLE) != null else WHIMPER, db, "voice")
	if ctrl.avatar.face != null:
		ctrl.avatar.face.hurt(1.2)




func _tick_spine() -> void :
	var b =  _bleeding()
	if b == null or not _p().spine_paralysis or not b.spine_cut:
		return
	if not _spine_done:
		_spine_done = true
		if ctrl.state == RagdollController.State.ANIMATED\
		or ctrl.state == RagdollController.State.GETUP or ctrl._stagger_body != null:

			ctrl._end_stagger()
			ctrl._go_dynamic()
	if ctrl.state == RagdollController.State.DYNAMIC:
		for part in RagdollController.LEGS:
			rd.strength[part] = 0.0

		for part in _below(b.spine_level):
			rd.strength[part] = float(rd.strength[part]) * 0.2


static func _below(level: String) -> Array:
	match level:
		"chestU":
			return ["chestL", "waist"]
		"chestL":
			return ["waist"]
	return []




func _broken_leg() -> String:
	var b =  _bleeding()
	if b == null:
		return ""
	for side in ["L", "R"]:
		if b.bone_broken.has("thigh" + side) or b.bone_broken.has("shin" + side):
			return side
	return ""


func _tick_legs(dt: float) -> void :
	var p =  _p()
	if not p.leg_collapse:
		_leg_due.clear()
		_leg_giving.clear()
		return
	var b =  _bleeding()
	for side in ["L", "R"]:
		var broken =  b != null and (b.bone_broken.has("thigh" + side) or b.bone_broken.has("shin" + side))
		var floor_k =  p.leg_broken_weak if broken else 0.0

		_leg_weak[side] = maxf(floor_k, float(_leg_weak[side]) - dt * p.leg_flesh_weak / p.leg_flesh_heal)
	for side in _leg_due.keys():
		var due: Array = _leg_due[side]
		if _t < float(due[0]):
			continue
		_leg_due.erase(side)
		var broken =  b != null and (b.bone_broken.has("thigh" + side) or b.bone_broken.has("shin" + side))
		var weak =  p.leg_broken_weak if broken else clampf(p.leg_flesh_weak * clampf(float(due[1]) / 12.0, 0.7, 1.4), 0.2, 0.8)
		_leg_weak[side] = maxf(float(_leg_weak[side]), weak)
		_give_way(side, broken)
	for side in _leg_giving.keys():
		_leg_giving[side] = float(_leg_giving[side]) - dt
		if float(_leg_giving[side]) <= 0.0:
			_leg_giving.erase(side)
			if ctrl.state == RagdollController.State.ANIMATED and not ctrl.lying and _broken_leg() == side:

				ctrl._go_dynamic()
		elif not ctrl._unpin.is_empty():

			for part in _leg(side):
				ctrl._unpin[part] = 1.0
				ctrl._slack[part] = 1.0

	if ctrl.state != RagdollController.State.LIMP:
		for side in ["L", "R"]:
			var w =  float(_leg_weak[side])
			if w <= 0.0:
				continue
			for part in _leg(side):
				rd.strength[part] = float(rd.strength[part]) * (1.0 - w)






func _give_way(side: String, broken: bool) -> void :
	var p =  _p()
	if ctrl.lying:
		return
	match ctrl.state:
		RagdollController.State.ANIMATED, RagdollController.State.GETUP:
			if not p.hit_react:
				if broken:
					ctrl._go_dynamic()
				return
			if ctrl.state == RagdollController.State.GETUP and broken:
				ctrl._go_dynamic()
				return
			ctrl._react_begin()
			for part in _leg(side):
				ctrl._unpin[part] = 1.0
				ctrl._slack[part] = 1.0
			ctrl._unpin["pelvis"] = maxf(float(ctrl._unpin["pelvis"]), 0.85 if broken else 0.7)
			ctrl._unpin["waist"] = maxf(float(ctrl._unpin["waist"]), 0.5 if broken else 0.45)
			ctrl._apply_react_hold()

			var fwd =  ctrl.avatar.global_basis.z
			fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
			rd.push("shin" + side, rd.joint_position("shin" + side), fwd * (14.0 if broken else 12.0))
			_leg_giving[side] = p.leg_collapse_time * (1.6 if broken else 1.0)


static func _leg(side: String) -> Array:
	return ["thigh" + side, "shin" + side, "foot" + side]
