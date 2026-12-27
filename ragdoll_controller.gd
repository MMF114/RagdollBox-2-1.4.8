










































class_name RagdollController
extends Node


signal went_down


signal recovered(root: Transform3D)
signal laid_prone(root: Transform3D)
signal took_off(root: Transform3D)
signal swam(root: Transform3D)
signal sat_up

enum State{ANIMATED, DYNAMIC, GETUP, LIMP}

const GETUP_CUT_TICKS =  30

const GETUP_BACK =  "getup_back"
const GETUP_FRONT =  "getup_front"
const DOWN_BACK =  "down_back"
const DOWN_FRONT =  "down_front"
const AIR =  "air_flail"
const STAND =  "stand"
const HURT_FACE_TIME =  1.5
const EXTREMITIES =  ["handL", "handR", "footL", "footR"]

const AIR_CLEARANCE =  0.35
const RUN_SPEED =  2.5
const MOVE_SPEED =  0.5



const REACT_DONE =  Vector2(0.02, 4.0)
const REACT_OVERTIME =  0.5

const REACT_BLEND =  0.12

const KNOCKOUT_PARTS =  ["pelvis", "chestU", "head"]



const WOUNDED =  0.7
const CRITICAL =  0.45


const GIVE_WAY_TIME =  2.5
const GIVE_WAY_MIN =  0.15

const GETUP_FAIL =  0.7
const GETUP_CLEAR_SPEED =  3.0
const GETUP_CLEAR_LOW =  0.45
const GETUP_LEVEL =  0.08
const GETUP_AHEAD_TIME =  1.2
const GETUP_AHEAD_SAMPLES =  8
const GETUP_CLEAR_MAX =  0.8
const GROUND_REACH =  1.0
const GROUND_STEP =  0.5
const GROUND_UP =  0.9
const GROUND_DOWN =  1.1
const GROUND_FIT =  0.06
const GROUND_MIN =  0.05
const GROUND_MAX =  0.7
const GROUND_LIFT =  0.3
static var ground_fit =  OS.get_environment("RDB2_GETUP_GROUND") != "0"



const DEAD_TONE =  0.04


const DEAD_SETTLE =  1.0




const GIVE_OUT =  {
	"sudden_up": {"legs": [0.0, 0.15], "arms": [0.0, 0.3], "trunk": [0.0, 0.6], "head": [0.0, 0.45]}, 
	"sudden_down": {"legs": [0.0, 0.4], "arms": [0.0, 0.4], "trunk": [0.0, 0.4], "head": [0.0, 0.4]}, 
	"air": {"legs": [0.3, 0.5], "arms": [0.3, 0.5], "trunk": [0.3, 0.5], "head": [0.3, 0.5]}, 
	"fade_up": {"legs": [0.0, 0.3], "arms": [0.0, 0.8], "trunk": [0.0, 1.2], "head": [0.0, 1.0]}, 
	"fade": {"legs": [0.0, 2.0], "arms": [0.0, 2.0], "trunk": [0.0, 2.0], "head": [0.0, 2.0]}, 
}




const FENCING_CHANCE =  0.5
const FENCING_TIME =  Vector2(2.0, 5.0)


const SPASM_BELOW =  0.3
const SPASM_GAP =  Vector2(0.7, 2.2)
const SPASM_LEN =  Vector2(0.12, 0.3)
const SPASM_STRENGTH =  0.35
const SPASM_DEG =  25.0
const SPASM_CHAINS =  [["uarmL", "farmL"], ["uarmR", "farmR"], ["thighL", "shinL"], 
	["thighR", "shinR"], ["neck", "head"]]
const LEGS =  ["thighL", "shinL", "footL", "thighR", "shinR", "footR"]
const ARMS =  ["uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]
const HEAD =  ["neck", "head"]
const ROLL_LOG_RADIUS =  0.15
const ROLL_TUMBLE_RADIUS =  0.5
const TURN_OVER_SPEED =  1.8
const TURN_OVER_LIFT =  1.2
const TURN_OVER_TRIES =  2
const PRONE_CLIP =  "prone_static"
const PRONE_BLEND =  0.4
const TAKEOFF_CLEAR =  0.3
const TAKEOFF_BLEND =  0.3
const SWIM_SETTLE =  0.6
const SWIM_DEPTH =  0.6
const SEAT_UP_MIN =  1.5
const SEAT_UP_STUN =  0.25
const SEAT_UP_BLEND =  0.5
const RISE_BLOCK_MASS =  40.0
const RISE_RADIUS =  0.38
const RISE_HEIGHT =  1.7
const RISE_STEPS =  [0.4, 0.8, 1.2, 1.6, 2.0]
const RISE_DIRS =  12
const RISE_DECEL =  14.0
const RISE_SPEED_MAX =  4.5
const RISE_LIFT =  0.9
const RISE_TRIES =  3
const RISE_WAIT =  3.0
const RISE_GUARD_REACH =  1.8
const RISE_GUARD_SHRINK =  0.01
const RISE_LOOKAHEAD =  2.0
const STANCE_SETTLE =  0.3
const STANCE_KNOCK_TIME =  0.1
const CLUTCH_DOWN_MAX =  8.0
const HURT_HOLD_MAX =  10.0
const REHIT_HOLD =  3.0
const KO_FADE =  {"legs": 0.3, "arms": 0.4, "trunk": 0.6, "head": 0.5}
const FALL_HEIGHT =  0.55
const FALL_TILT =  45.0
const KNOCKED_T =  0.1



static var legacy_kill =  false
static var steady =  false

var profile: RagdollProfile
var ragdoll: Ragdoll
var avatar: PlayerAvatar
var state: int = State.ANIMATED
var dead =  false


var getup_on_request =  false

var _all: Array = []
var blast_kick =  0.0
var blast_tick =  -10
var _poise =  100.0
var swim_recover =  false
var _swim_t =  0.0
var _wet =  false
var drowned_out =  false
var _wet_t =  0.0
var _poise_wait =  0.0
var _t =  0.0
var _stun =  0.0
var _settle =  0.0
var _clip =  ""
var _clip_hold =  0.0
var _prep =  false
var _prep_t =  0.0
var _getup_clip =  ""
var _getup_root =  Transform3D.IDENTITY
var _getup_shift =  0.0
var _getup_len =  0.0
var _wake =  0.0

var _unpin: Dictionary = {}

var _slack: Dictionary = {}
var _react_done_t =  0.0

var _stagger_body: DollStagger
var _modifiers_off =  false
var _head_look_was =  true

var _getup_wanted =  false

var _roll_wait =  0.0
var can_lie: Callable
var crawl_weak =  false
var lying =  false
var _prone_wanted =  false
var _prone_toward =  Vector3.ZERO
var _prone_at =  0.0
var _turn_tries =  0

var vigor =  1.0

var dying =  false

var _giving_way =  false
var _give_way_t =  0.0

var _getup_fail_at =  -1.0

var _give_out: Dictionary = {}
var _dead_t =  0.0

var _fencing: Dictionary = {}
var _fencing_until =  0.0



var injury: DollInjury
var edge: DollEdgeGrab
var struggle: DollStruggle
var brace: DollBrace
var ground: DollGround
var _air_now =  false
var _supine_now =  true

var _spasm: Array = []
var _spasm_left =  0.0
var _spasm_wait =  0.0
var takeoff_facing =  0.0
var _takeoff: DollTakeoff
var _takeoff_root =  Transform3D.IDENTITY
var seated =  false
var _rise_tries =  0
var _rise_wait =  0.0
var _rise_block: Object = null
var _rise_dir =  Vector3.ZERO
var _rise_q: PhysicsShapeQueryParameters3D
var _rise_cap: CapsuleShape3D
var _rise_near: SphereShape3D
var _rise_boxes =  {}
var _rise_prev =  {}
var _fall: DollCollapse
var _stagger_k =  1.0
var _push_sum =  Vector3.ZERO
var _push_frame =  -1
var _hit_dir =  Vector3.ZERO
var _hit_tick =  -1000
var _hold_k =  1.0
var _rehit_until =  0.0


func _init(body_avatar: PlayerAvatar, body_ragdoll: Ragdoll, body_profile: RagdollProfile = null) -> void :
	avatar = body_avatar
	ragdoll = body_ragdoll
	profile = body_profile if body_profile != null else RagdollProfile.new()
	name = "RagdollController"


func _ready() -> void :
	_all = DollGeometry.PARTS.keys()
	injury = DollInjury.new(self)
	edge = DollEdgeGrab.new(self)
	struggle = DollStruggle.new(self)
	brace = DollBrace.new(self)
	ground = DollGround.new(self)
	_poise = profile.live().poise_max
	ragdoll.pin_freq = profile.live().pin_freq


	ragdoll.collide_reactions = profile.live().collide
	ragdoll.collide_impulse_k = profile.live().collide_impulse_k
	ragdoll.collide_min_impulse = profile.live().collide_min_impulse
	ragdoll.collide_mass_max = profile.live().collide_mass_max
	ragdoll.collide_player_mass = profile.live().collide_player_mass
	ragdoll.heavy_mass = profile.live().heavy_mass
	ragdoll.heavy_step_dv = profile.live().heavy_step_dv
	ragdoll.heavy_hit = take_heavy
	ragdoll.hit.connect(_on_hit)
	ragdoll.exploded.connect(take_explosion)
	ragdoll.grip_changed.connect(_on_grip)



func is_down() -> bool:
	return state != State.ANIMATED


func reacting() -> bool:
	return state == State.ANIMATED and not _unpin.is_empty()


func part_loose(part: String) -> float:
	return float(_unpin.get(part, 0.0))


func state_name() -> String:
	var s: String = State.keys()[state]
	if state == State.DYNAMIC:
		s += (" prep" if _prep else "") + " " + _clip
		if _stagger_body != null:
			s += " stagger steps %d%s" % [_stagger_body.steps, 
				(" swing " + _stagger_body.swing) if not _stagger_body.swing.is_empty() else ""]
	elif state == State.LIMP:
		s += " dead" if dead else " %.1fs" % _wake
		if _fall != null:
			s += " fall %s steps %d" % [DollCollapse.Kind.keys()[_fall.kind], _fall.steps()]
	elif state == State.ANIMATED:
		s += " poise %d" % _poise + (" react" if not _unpin.is_empty() else "")
	if dying:
		s += " DYING"
	if not dead and vigor < 1.0:
		s += " vigor %.2f" % vigor
	if ragdoll.held():
		s += " held %s %.2f" % [ragdoll.grip_part, ragdoll.grip_strain]
	return s





func knock_down() -> void :
	if state == State.GETUP:
		Achievements.getup_cut(self)
	_go_dynamic()


func _steady() -> bool:
	return steady and not dead and not dying


func upright() -> bool:
	return state == State.ANIMATED or state == State.GETUP or _stagger_body != null


func trip() -> bool:
	if dead or _steady():
		return false
	if _stagger_body != null:
		_end_stagger()
		_giving_way = false
	elif state == State.ANIMATED or state == State.GETUP:
		if state == State.GETUP:
			Achievements.getup_cut(self)
		_go_dynamic()
	else:
		return false
	_stun = maxf(_stun, profile.live().stun_on_knockdown)
	return true



func knock_out(seconds: float, why: int = DollCollapse.Cause.FAINT, severity =  0.5, may_fall =  true) -> void :
	if dead or _steady():
		return
	if unconscious():
		_wake = seconds
		return
	var fall =  -1
	var d =  []
	var running: DollStagger = null
	var had =  {}
	if may_fall and _can_fall():
		fall = DollCollapse.pick(why, severity, _speed_now(), _stagger_body != null, vigor >= WOUNDED)
		d = _fall_dir()
		running = _stagger_body
		_stagger_body = null
	else:
		had = _strength_now()
	var strength: float = _stagger_k if running != null else vigor
	_go_limp(seconds, false)
	if fall >= 0:
		_begin_fall(fall, why, strength, running, d)
		if why == DollCollapse.Cause.BLOW and fall == DollCollapse.Kind.STIFF and _has_head()\
		and randf() < FENCING_CHANCE:
			_start_fencing()
	else:
		_fade_out(had)


func raise_dead(wake: float) -> void :
	if not dead:
		return
	dead = false
	dying = false
	_giving_way = false
	_getup_fail_at = -1.0
	_give_out.clear()
	_fencing.clear()
	_end_spasm()
	injury.reset()
	ragdoll.pose_override.clear()
	ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)
	if avatar.face != null:
		avatar.face.stare = false
		avatar.face.dead = false
	_go_dynamic(true)
	state = State.LIMP
	_wake = wake


func end_knock_out() -> void :
	if unconscious():
		_wake = 0.0


func set_seated(on: bool) -> void :
	if seated == on:
		return
	seated = on
	if not on and is_down():
		ragdoll.follow_live = false
		_t = 0.0
		_settle = 0.0
		_getup_wanted = false


func can_stand() -> bool:
	return not dead and not dying and vigor >= CRITICAL and injury.can_stand()


func lost_leg() -> void :
	if dead:
		return
	_getup_wanted = false
	match state:
		State.ANIMATED, State.GETUP:
			_go_dynamic()
		State.DYNAMIC:
			if _stagger_body != null:
				_end_stagger()
				_giving_way = false
			_prep = false
			_clip = ""
			_settle = 0.0
	_stun = maxf(_stun, profile.live().stun_on_knockdown)
	if avatar.face != null:
		avatar.face.hurt(HURT_FACE_TIME * 2.0)


func lost_arm() -> void :
	if dead:
		return
	if avatar.face != null:
		avatar.face.hurt(HURT_FACE_TIME * 2.0)
	if state == State.ANIMATED and not lying:
		_stagger(true)


func lost_head() -> void :
	if _fencing.is_empty():
		return
	for p in _fencing:
		_give_out[p] = [float(ragdoll.strength.get(p, 1.0)), _dead_t, float(GIVE_OUT["sudden_up"]["arms"][1])]
	_fencing.clear()
	_fencing_until = 0.0


func _has_head() -> bool:
	return ragdoll.limbs == null or ragdoll.limbs.head_ok()


func unconscious() -> bool:
	return state == State.LIMP and not dead


func gave_out(part: String) -> bool:
	if not dead or _fall != null:
		return false
	var g: Array = _give_out.get(part, [])
	if g.is_empty():
		return true
	return _dead_t >= float(g[1]) + float(g[2])


func wake_left() -> float:
	return maxf(0.0, _wake) if unconscious() else 0.0




func kill(kind: int = DollBleeding.Death.WOUNDS) -> void :
	if dead:
		return
	if legacy_kill:
		dying = false
		_go_limp(0.0, true)
		return
	var was =  state
	var was_dying =  dying
	var weak =  was_dying or vigor < CRITICAL
	var on_feet =  (was == State.ANIMATED or was == State.GETUP) and not lying
	var upright =  on_feet or _stagger_body != null
	var had =  {}
	for p in _all:
		if on_feet:
			had[p] = vigor if weak else 1.0
		elif was == State.ANIMATED or was == State.GETUP:
			had[p] = profile.live().ground_strength * vigor
		else:
			had[p] = float(ragdoll.strength.get(p, 0.0))
	if upright and _stagger_body != null and not weak:
		for p in _all:
			had[p] = maxf(float(had[p]), 0.6)
	var air =  was == State.DYNAMIC and _lowest_part_y() - _ground_y() > AIR_CLEARANCE
	var sudden =  kind == DollBleeding.Death.BRAIN or kind == DollBleeding.Death.CORD\
	or kind == DollBleeding.Death.BLAST or kind == DollBleeding.Death.DECAP\
	or kind == DollBleeding.Death.SPLIT or kind == DollBleeding.Death.STRANGLE
	var brain =  kind == DollBleeding.Death.BRAIN
	var why =  DollCollapse.Cause.BRAIN if brain else DollCollapse.Cause.WOUNDS
	var falling =  _fall != null
	var fall =  -1
	var d =  []
	if not falling and not air and (brain or not sudden) and _can_fall():
		fall = DollCollapse.pick(why, 1.0, _speed_now(), _stagger_body != null, not weak)
		d = _fall_dir()
	dying = false
	_giving_way = false
	_end_spasm()
	injury.on_death()
	if falling or fall >= 0:
		if falling:
			dead = true
			_fall.dead = true
		else:
			var running =  _stagger_body
			_stagger_body = null
			var strength: float = _stagger_k if running != null else (vigor if weak else 1.0)
			_go_limp(0.0, true)
			_begin_fall(fall, why, strength, running, d)
			if brain and not weak and _has_head() and fall != DollCollapse.Kind.STUMBLE\
			and randf() < FENCING_CHANCE:
				_start_fencing()
		if avatar.face != null:
			avatar.face.alive = false
			avatar.face.eyes_closed = not sudden
			avatar.face.stare = sudden
			avatar.face.dead = true
			avatar.face.lid = 0.0
		return
	_go_limp(0.0, true)
	var style =  "fade"
	if air:
		style = "air"
	elif sudden:
		style = "sudden_up" if upright else "sudden_down"
	elif upright:
		style = "fade_up"
	_give_out.clear()
	_dead_t = 0.0
	var plan: Dictionary = GIVE_OUT[style]
	for p in _all:
		var g: Array = plan[_group(p)]
		_give_out[p] = [float(had[p]), float(g[0]), float(g[1])]
		ragdoll.set_strength([p], float(had[p]))
		if p != "pelvis":
			ragdoll.pose_override[p] = _rel(p)
	ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)
	if kind == DollBleeding.Death.BRAIN and not weak and _has_head() and randf() < FENCING_CHANCE:
		_start_fencing()
	if avatar.face != null:

		avatar.face.eyes_closed = not sudden
		avatar.face.stare = sudden
		avatar.face.dead = true
		avatar.face.lid = 0.0





func begin_dying() -> void :
	if dead or dying:
		return
	dying = true
	_getup_wanted = false
	if avatar.face != null:
		avatar.face.hurt(HURT_FACE_TIME)
	match state:
		State.ANIMATED:
			_collapse()
		State.GETUP:
			_go_dynamic()
		State.DYNAMIC:
			if _prep:
				_prep = false
				_clip = ""
			if _stagger_body != null and not _giving_way:

				_giving_way = true
				_give_way_t = 0.0






func request_getup() -> void :
	if dead or state != State.DYNAMIC or _takeoff != null:
		return
	_getup_wanted = true
	_prone_wanted = false






func roll(delta_v: Vector3, cooldown: float) -> bool:
	if dead or state != State.DYNAMIC or _roll_wait > 0.0 or ragdoll.held() or _takeoff != null:
		return false
	if _lowest_part_y() - _ground_y() > AIR_CLEARANCE:
		return false
	if _prep:

		_prep = false
		_getup_wanted = false
		_clip = ""
	_throw(delta_v)
	_roll_wait = cooldown
	_settle = 0.0
	return true


func _throw(delta_v: Vector3) -> void :
	var flat =  Vector3(delta_v.x, 0.0, delta_v.z)
	var omega =  Vector3.ZERO
	if flat.length() >= 0.01:
		var axis =  Vector3.UP.cross(flat).normalized()
		var spine =  ragdoll.body("chestU").global_position - ragdoll.body("pelvis").global_position
		spine.y = 0.0
		omega = axis * flat.length() / ROLL_TUMBLE_RADIUS
		if spine.length() > 0.05:
			spine = spine.normalized()
			var along =  spine * axis.dot(spine)
			omega = (along / ROLL_LOG_RADIUS + (axis - along) / ROLL_TUMBLE_RADIUS) * flat.length()
	var com: Vector3 = ragdoll.center_of_mass()[0]
	for p in _all:
		if not ragdoll.is_dynamic(p) or not ragdoll.is_attached(p):
			continue
		var b =  ragdoll.body(p)
		var st =  PhysicsServer3D.body_get_direct_state(b.get_rid())
		if st == null:
			continue
		st.linear_velocity += delta_v + omega.cross(b.global_position - com)
		st.angular_velocity += omega


func request_prone(toward: Vector3, wait =  0.0) -> void :
	if dead or dying or state != State.DYNAMIC or _takeoff != null or ( not crawl_weak and vigor < CRITICAL):
		return
	_prone_at = minf(_prone_at, _t + wait) if _prone_wanted else _t + wait
	_prone_wanted = true
	_prone_toward = toward
	_turn_tries = 0
	_getup_wanted = false
	if _prep:
		_prep = false
		_clip = ""


func prone_pending() -> bool:
	return _prone_wanted


func request_takeoff(facing: float) -> bool:
	if dead or state != State.DYNAMIC or _takeoff != null:
		return false
	takeoff_facing = facing
	_takeoff = DollTakeoff.new(ragdoll, profile, _floor_y, TAKEOFF_CLEAR + _pelvis_home(_fly_clip()).origin.y)
	_getup_wanted = false
	_prone_wanted = false
	_prep = false
	_end_stagger()
	_clip = _fly_clip()
	avatar.anim.play(_clip, profile.live().clip_blend)
	_live_fly(true)
	return true


func cancel_takeoff() -> void :
	if _takeoff == null:
		return
	_takeoff.release()
	_takeoff = null
	_live_fly(false)
	_clip = ""
	_clip_hold = 0.0
	_settle = 0.0


func taking_off() -> bool:
	return _takeoff != null



func stand_at(root: Transform3D) -> void :
	ragdoll.restore()
	dead = false
	dying = false
	_giving_way = false
	_getup_fail_at = -1.0
	_give_out.clear()
	_fencing.clear()
	_end_spasm()
	injury.reset()
	ragdoll.pose_override.clear()
	if avatar.face != null:
		avatar.face.alive = true
		avatar.face.eyes_closed = false
		avatar.face.stare = false
		avatar.face.dead = false
		avatar.face.lid = 0.0
	_prep = false
	_prone_wanted = false
	lying = false
	ragdoll.set_grip("")
	_drop_fall()
	_end_stagger()
	_end_react(true)
	ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)
	if ragdoll.is_any_dynamic():
		ragdoll.set_dynamic(_all, false)
	ragdoll.blend_to_animation(_all, 0.0)
	avatar.global_transform = root
	ragdoll.rebase_targets()
	avatar.anim.play(STAND, 0.0)
	_set_modifiers(true)
	state = State.ANIMATED
	_poise = profile.live().poise_max
	recovered.emit(root)
	ModScripts.body_event("getup", ragdoll)


func reborn() -> void :
	_stun = 0.0
	_hold_k = 1.0
	_poise_wait = 0.0
	_dead_t = 0.0
	_fencing_until = 0.0
	_wake = 0.0
	_rehit_until = 0.0
	_hit_dir = Vector3.ZERO
	_hit_tick = -1000
	_push_sum = Vector3.ZERO
	_rise_tries = 0
	_rise_wait = 0.0
	_rise_block = null
	_turn_tries = 0
	_roll_wait = 0.0
	blast_kick = 0.0
	drowned_out = false
	vigor = 1.0
	getup_on_request = false




func guarded() -> bool:
	return not dead and ragdoll.bleeding != null and ragdoll.bleeding.immortal and (state == State.ANIMATED or state == State.GETUP)


func _on_hit(part: String, pos: Vector3, dir: Vector3, impulse: float) -> void :
	if guarded():
		return
	_hit_dir = dir
	_hit_tick = Engine.get_physics_frames()
	injury.on_hit(part, pos, dir, impulse)
	if not dead and avatar.face != null:
		avatar.face.hurt(HURT_FACE_TIME)
	if _steady() and (state == State.ANIMATED or state == State.GETUP):
		return
	var push =  dir.normalized() * impulse
	var felt =  impulse * (profile.live().melee_poise_k if ragdoll.blow else 1.0)
	match state:
		State.ANIMATED:
			_poise -= felt * profile.live().poise_per_impulse * float(profile.live().part_poise.get(part, 1.0))
			_poise_wait = profile.live().poise_regen_delay
			if profile.live().natural_balance:
				var nshove =  dir.normalized() * felt * profile.live().stagger_push * float(profile.live().part_react.get(part, 1.0))
				var out =  _balance_out(_pushed(nshove))
				if out > 0.0 and not lying and _stagger(false, felt, dir):
					ragdoll.push(part, pos, nshove * (1.0 - profile.live().stagger_push_spread), part != "head")
					ragdoll.push_body(nshove * profile.live().stagger_push_spread)
					return
				if out > 0.0 and lying:
					_go_dynamic()
					ragdoll.push(part, pos, nshove)
					return
			else:
				var knock =  felt >= profile.live().knockdown_impulse or _poise <= 0.0


				var reeling: bool = _unpin.get("pelvis", 0.0) >= profile.live().stagger_reeling
				if not lying and (knock or felt >= profile.live().stagger_impulse or _poise <= profile.live().stagger_poise or reeling)\
				and _stagger(false, felt, dir):
					var shove =  dir.normalized() * felt * profile.live().stagger_push * float(profile.live().part_react.get(part, 1.0))
					ragdoll.push(part, pos, shove * (1.0 - profile.live().stagger_push_spread), part != "head")
					ragdoll.push_body(shove * profile.live().stagger_push_spread)
					return
				if knock:
					_go_dynamic()
					ragdoll.push(part, pos, push)
					return



			if not lying and not ragdoll.blow and injury.wants_body(part, pos, dir)\
			and (part == "neck" or not moving()) and brace_wounded():
				var shove =  push * float(profile.live().part_react.get(part, 1.0))
				ragdoll.push(part, pos, shove * (1.0 - profile.live().stagger_push_spread), part != "head")
				ragdoll.push_body(shove * profile.live().stagger_push_spread)
				return
			if profile.live().hit_react:
				_react_hit(part, pos, push)
		State.GETUP:



			_poise -= felt * profile.live().poise_per_impulse * float(profile.live().part_poise.get(part, 1.0))
			_poise_wait = profile.live().poise_regen_delay
			var down =  felt >= profile.live().knockdown_impulse or _poise <= 0.0
			if profile.live().natural_balance:
				down = _balance_out(_pushed(dir.normalized() * felt * profile.live().stagger_push * float(profile.live().part_react.get(part, 1.0)))) > 0.0
			if down:
				_go_dynamic()
				ragdoll.push(part, pos, push)
				return
			if profile.live().hit_react:
				_react_hit(part, pos, push)
		State.DYNAMIC:
			if _stagger_body != null and not _stagger_body.airborne():
				var shove =  dir.normalized() * felt * profile.live().stagger_push * profile.live().stagger_hit_push * float(profile.live().part_react.get(part, 1.0))
				ragdoll.push(part, pos, shove * (1.0 - profile.live().stagger_push_spread), part != "head")
				ragdoll.push_body(shove * profile.live().stagger_push_spread)
				_stagger_body.hit(felt, dir)
				_stun = minf(1.0, _stun + impulse * profile.live().stun_per_impulse * profile.live().stagger_hit_stun)
			else:
				ragdoll.push(part, pos, push)
				_stun = minf(1.0, _stun + impulse * profile.live().stun_per_impulse)
			_settle = 0.0
			_prep = false
			_rehit_until = maxf(_rehit_until, _t + REHIT_HOLD * maxf(severity(), 0.3))
		State.LIMP:
			ragdoll.push(part, pos, push)


func _blast_natural(ex: Explosion, v: Vector3) -> bool:
	var k =  v.length() / profile.live().blast_knockdown_speed
	if state == State.ANIMATED or state == State.GETUP:
		_poise -= minf(1.0, k) * profile.live().poise_max * 0.5
		_poise_wait = profile.live().poise_regen_delay
		var out =  _balance_out(_pushed(v * _body_mass()))
		if out <= 0.0 and profile.live().hit_react:
			_react_blast(ex, k)
			return true
		if state == State.ANIMATED and not lying and _stagger(false, k * profile.live().knockdown_impulse, v):
			ragdoll.apply_explosion(ex)
			return true
		return false
	if state == State.DYNAMIC and _stagger_body != null and not _stagger_body.airborne():
		ragdoll.apply_explosion(ex)
		_stagger_body.hit(k * profile.live().knockdown_impulse, v)
		_stun = minf(1.0, _stun + profile.live().stun_on_blast * profile.live().stagger_hit_stun)
		return true
	return false


func _body_mass() -> float:
	var m =  0.0
	for part in ragdoll.bodies:
		if ragdoll.is_attached(part):
			m += (ragdoll.bodies[part] as DollPart).mass
	return maxf(m, 10.0)




func _pushed(shove: Vector3) -> Vector3:
	var f =  Engine.get_physics_frames()
	if f != _push_frame:
		_push_frame = f
		_push_sum = Vector3.ZERO
	_push_sum += shove
	return _push_sum







func _balance_out(shove: Vector3) -> float:
	var cm: Array = ragdoll.center_of_mass()
	var com: Vector3 = cm[0]
	var dv =  Vector3(shove.x, 0.0, shove.z) / _body_mass()
	if not _unpin.is_empty():
		var extra: Vector3 = (cm[1] as Vector3) - ragdoll.anim_velocity("pelvis")
		dv += Vector3(extra.x, 0.0, extra.z)
	var t =  sqrt(maxf(0.4, com.y - _ground_y()) / 9.81)
	var x =  com + dv * t
	var fwd =  ragdoll.body("pelvis").global_basis.z
	fwd = Vector3(fwd.x, 0.0, fwd.z)
	fwd = fwd.normalized() if fwd.length() > 0.2 else Vector3.FORWARD
	var left =  Vector3.UP.cross(fwd)
	var lo =  Vector2(INF, INF)
	var hi =  Vector2( - INF, - INF)
	var m =  profile.live().balance_margin
	for side in ["L", "R"]:
		var c =  ragdoll.body("foot" + side).global_position
		var q =  Vector2(c.dot(left), c.dot(fwd))
		lo = lo.min(q - Vector2(profile.live().stagger_support_side + m, profile.live().stagger_support_back + m))
		hi = hi.max(q + Vector2(profile.live().stagger_support_side + m, profile.live().stagger_support_front + m))
	var p =  Vector2(x.dot(left), x.dot(fwd))
	return maxf(maxf(lo.x - p.x, p.x - hi.x), maxf(lo.y - p.y, p.y - hi.y))


func take_heavy(part: String, pos: Vector3, dv: Vector3) -> bool:
	if dead or ragdoll.held() or guarded() or _steady():
		return false
	var took =  false
	if profile.live().natural_balance:
		var out =  _balance_out(_pushed(dv * _body_mass()))
		match state:
			State.ANIMATED:
				took = not lying and _stagger(true, dv.length() / profile.live().heavy_fall_dv * profile.live().knockdown_impulse, dv)
				if not took and out > 0.0:
					_go_dynamic()
					took = true
			State.GETUP:
				if out > 0.0:
					_go_dynamic()
					took = true
		if took and avatar.face != null:
			avatar.face.hurt(HURT_FACE_TIME)
		return took
	match state:
		State.ANIMATED:
			took = not lying and _stagger(true, dv.length() / profile.live().heavy_fall_dv * profile.live().knockdown_impulse, dv)
			if not took and dv.length() >= profile.live().heavy_fall_dv:
				_go_dynamic()
				took = true
		State.GETUP:
			if dv.length() >= profile.live().heavy_fall_dv:
				_go_dynamic()
				took = true
	if took and avatar.face != null:
		avatar.face.hurt(HURT_FACE_TIME)
	return took




func take_explosion(ex: Explosion) -> void :
	if not ex.claim(self):
		return
	if Match.blast(ragdoll.get_parent(), ex):
		return
	if ragdoll.bleeding != null:
		ragdoll.bleeding.take_blast(ex)
	if guarded():
		return
	if _steady() and (state == State.ANIMATED or state == State.GETUP):
		return
	var pelvis =  ragdoll.body("pelvis")
	var v =  ex.body_velocity(pelvis.global_position, ex.cover(pelvis).k)
	if v.length() <= 0.0:
		return
	blast_kick = v.length()
	blast_tick = Engine.get_physics_frames()
	if profile.live().natural_balance and _blast_natural(ex, v):
		return
	if state == State.ANIMATED or state == State.GETUP:
		if v.length() < profile.live().blast_knockdown_speed:
			_poise -= v.length() / profile.live().blast_knockdown_speed * profile.live().poise_max * 0.5
			_poise_wait = profile.live().poise_regen_delay
			if _poise > 0.0:


				if state == State.ANIMATED and not lying and v.length() >= profile.live().blast_knockdown_speed * 0.5\
				and _stagger(false, v.length() / profile.live().blast_knockdown_speed * profile.live().knockdown_impulse, v):
					ragdoll.apply_explosion(ex)
				elif (state == State.GETUP or lying) and profile.live().hit_react:
					_react_blast(ex, v.length() / profile.live().blast_knockdown_speed)
				return
		if state == State.ANIMATED and not lying and _stagger(false, v.length() / profile.live().blast_knockdown_speed * profile.live().knockdown_impulse, v):
			ragdoll.apply_explosion(ex)
			return
		_go_dynamic()
	elif state == State.DYNAMIC and _stagger_body != null and not _stagger_body.airborne():
		ragdoll.apply_explosion(ex)
		_stagger_body.hit(v.length() / profile.live().blast_knockdown_speed * profile.live().knockdown_impulse, v)
		_stun = minf(1.0, _stun + profile.live().stun_on_blast * profile.live().stagger_hit_stun)
		return
	if _fall != null:
		_finish_fall()
	ragdoll.apply_explosion(ex)
	if state == State.DYNAMIC:
		_stun = maxf(_stun, profile.live().stun_on_blast)
		_settle = 0.0
		_prep = false
	if not dead and avatar.face != null:
		avatar.face.hurt(HURT_FACE_TIME)




func _on_grip(part: String) -> void :
	if part.is_empty():
		return
	match state:
		State.ANIMATED:
			if lying or not _stagger():
				_go_dynamic()
		State.GETUP:
			_go_dynamic()
		State.DYNAMIC:
			_settle = 0.0
			_prep = false




func _go_dynamic(force =  false) -> void :
	if state == State.DYNAMIC:
		return
	if not force and _steady():
		return
	var was =  state
	if was == State.GETUP and Engine.get_physics_frames() - _hit_tick <= GETUP_CUT_TICKS:
		Achievements.getup_cut(self)
	lying = false

	_drop_fall()
	_end_stagger()
	_end_react(false)
	if was == State.ANIMATED:
		ragdoll.match_visuals()

	_getup_wanted = false
	_prone_wanted = false
	_set_modifiers(false)
	ragdoll.set_strength(_all, 0.0)
	ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)
	ragdoll.set_dynamic(_all, true)
	if seated:
		ragdoll.follow_live = true
	state = State.DYNAMIC
	_t = 0.0
	_settle = 0.0
	_prep = false
	_clip = ""
	_clip_hold = 0.0
	_hold_k = randf_range(0.8, 1.2)
	_rehit_until = 0.0
	_stun = maxf(_stun, profile.live().stun_on_knockdown)
	if was == State.ANIMATED:
		went_down.emit()
		ModScripts.body_event("down", ragdoll)


func _go_limp(seconds: float, is_dead: bool) -> void :
	if not is_dead and _steady():
		return
	_go_dynamic(is_dead)
	state = State.LIMP
	dead = dead or is_dead
	_wake = seconds
	_prep = false
	ragdoll.set_strength(_all, 0.0)
	if avatar.face != null:




		avatar.face.alive = false
		avatar.face.eyes_closed = true
		avatar.face.dead = dead




func _set_modifiers(on: bool) -> void :
	if avatar.head_look == null:
		return
	if not on and not _modifiers_off:
		_modifiers_off = true
		_head_look_was = avatar.head_look.active
		avatar.head_look.active = false
		if avatar.arm_ik != null:
			avatar.arm_ik.active = false
		if avatar.leg_walk != null:
			avatar.leg_walk.weight = 0.0
			avatar.leg_walk.active = false
		if avatar.dir_blend != null:
			avatar.dir_blend.set("weight", 0.0)
			avatar.dir_blend.set("clip", null)
		if avatar.fly_pose != null:
			avatar.fly_pose.cut()
			avatar.fly_pose.active = false
		if avatar.slide_pose != null:
			avatar.slide_pose.cut()
			avatar.slide_pose.active = false
		if avatar.clutch_lean != null:
			avatar.clutch_lean.cut()
			ragdoll.follow_lean = false
	elif on and _modifiers_off:
		_modifiers_off = false
		avatar.head_look.active = _head_look_was
		if avatar.leg_walk != null:
			avatar.leg_walk.active = true
		if avatar.fly_pose != null:
			avatar.fly_pose.active = true
		if avatar.slide_pose != null:
			avatar.slide_pose.active = true




func _physics_process(dt: float) -> void :
	if dead and state == State.LIMP and ragdoll.idle and _takeoff == null and _fall == null:
		if not _give_out.is_empty():
			_dead_t += dt
		injury._t += dt
		return
	ragdoll.on_feet = state == State.ANIMATED or state == State.GETUP
	if ragdoll.follow_ground and state != State.GETUP:
		_ground_off()
	ragdoll.reacting = reacting() or clutching_only()
	_roll_wait = maxf(0.0, _roll_wait - dt)
	var b =  ragdoll.bleeding
	vigor = b.vigor() if b != null else 1.0
	ragdoll.stance_enabled = profile.live().stance and profile.live().hit_react
	ragdoll.stance_accel = profile.live().stance_accel
	ragdoll.stance_spin = profile.live().stance_spin
	ragdoll.stance_strength = profile.live().stance_strength * vigor
	ragdoll.stance_freq = profile.live().stance_freq
	if not dead:
		_tick_face()
	if _takeoff != null and (dead or state != State.DYNAMIC):
		cancel_takeoff()
	match state:
		State.ANIMATED:
			_poise_wait -= dt
			if _poise_wait <= 0.0:

				_poise = minf(_poise_max(), _poise + profile.live().poise_regen * dt)
			_tick_react(dt)
			if state == State.ANIMATED:
				_tick_stance(dt)
			if state == State.ANIMATED and not lying and (dying or vigor < CRITICAL):

				_collapse()
		State.DYNAMIC:
			if seated:
				_tick_seated(dt)
			else:
				_tick_dynamic(dt)
		State.GETUP:
			_t += dt


			_tick_react(dt)
			if state == State.GETUP:
				_clear_getup(dt)
			if state == State.GETUP and _rise_hits() and not _rise_slide(dt):
				_go_dynamic()
				_getup_wanted = getup_on_request
			elif state == State.GETUP and _getup_fail_at >= 0.0 and _t >= _getup_fail_at:

				_getup_fail_at = -1.0
				_go_dynamic()
			elif state == State.GETUP and _t >= _getup_len:
				_finish_getup()
		State.LIMP:
			if dead:
				_tick_dead(dt)
			else:
				_tick_out(dt)
				if _fall == null:
					_wake -= dt
				if _wake <= 0.0:
					_drop_fall()
					for p in _give_out:
						ragdoll.pose_override.erase(p)
					_give_out.clear()
					_fencing.clear()
					ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)
					if avatar.face != null:
						avatar.face.alive = true
						avatar.face.eyes_closed = false
					state = State.DYNAMIC
					_t = 0.0
					_stun = 1.0
					_settle = 0.0


	struggle.tick(dt, _air_now, _supine_now)
	ground.tick(dt, _air_now)
	brace.tick(dt, _air_now)
	injury.tick(dt)
	edge.tick(dt)


func _tick_dynamic(dt: float) -> void :
	_t += dt
	_stun = maxf(0.0, _stun - profile.live().stun_recover * dt)
	if _takeoff != null:
		_tick_takeoff(dt)
		return
	var ground_y =  _ground_y()
	_wet_t -= dt
	if _wet_t <= 0.0:
		_wet_t = 0.2
		_wet = not Waters.bodies.is_empty() and _deep_water()
	var air =  _lowest_part_y() - ground_y > AIR_CLEARANCE and not _wet
	var supine =  _supine()
	_air_now = air
	_supine_now = supine
	_rise_wait = maxf(0.0, _rise_wait - dt)
	if swim_recover and _tick_swim(dt):
		return

	if _prep:
		_prep_t += dt
		ragdoll.set_strength(_all, profile.live().prep_strength)
		var fast =  ragdoll.body("pelvis").linear_velocity.length() > profile.live().settle_speed * 3.0
		if air or fast or ragdoll.held():
			_prep = false


		elif (_prep_t >= profile.live().prep_time and ragdoll.pose_error(EXTREMITIES) < profile.live().prep_max_error)\
		or _prep_t >= profile.live().prep_time * 2.0:
			if _rise_clear():
				_start_getup(_floor_y())
			else:
				_prep = false
				_clip = ""
				_settle = 0.0
		return

	if _stagger_body != null and _tick_stagger(dt, air):
		return

	_clip_hold -= dt
	var want =  AIR if air else (DOWN_BACK if supine else DOWN_FRONT)
	if want != _clip and (_clip_hold <= 0.0 or _clip == ""):
		_clip = want
		_clip_hold = profile.live().clip_hold
		if avatar.anim.has_animation(want):
			avatar.anim.play(want, profile.live().clip_blend)

	var s =  (profile.live().air_strength if air else profile.live().ground_strength) * (1.0 - _stun) * vigor
	ragdoll.set_strength(_all, s)
	if dying and not air and vigor < SPASM_BELOW:
		_tick_spasm(dt)
	elif not _spasm.is_empty():
		_end_spasm()

	var pelvis_v =  ragdoll.body("pelvis").linear_velocity.length()
	var chest_v =  ragdoll.body("chestU").linear_velocity.length()
	if not air and pelvis_v < profile.live().settle_speed and chest_v < profile.live().settle_speed * 1.5\
	and not ragdoll.held():
		_settle += dt
	else:
		_settle = 0.0
	if _prone_wanted:
		if dead or dying or ( not crawl_weak and vigor < CRITICAL):
			_prone_wanted = false
		elif not air and _settle >= profile.live().settle_hold and _t >= _prone_at and not ragdoll.held() and not held_down():
			if supine and _turn_tries < TURN_OVER_TRIES:
				_turn_over()
			else:
				_lie_prone(_floor_y())
		return
	if wants_up() and _settle >= profile.live().settle_hold:
		if not _rise_clear():
			_settle = 0.0
			return
		_getup_clip = GETUP_BACK if supine else GETUP_FRONT
		if avatar.anim.has_animation(_getup_clip):
			_prep = true
			_prep_t = 0.0

			avatar.anim.play(_getup_clip, profile.live().clip_blend, 0.0)
			avatar.anim.seek(0.0, false)





func wants_up() -> bool:
	var ready =  _getup_wanted if getup_on_request else (_t >= profile.live().min_down_time\
	and (_t >= profile.live().min_down_time + CLUTCH_DOWN_MAX or not injury.reach.keeps_down()))
	var able =  not dead and not dying and vigor >= CRITICAL and injury.can_stand() and not _wet
	return profile.live().can_get_up and able and ready and not held_down()




func severity() -> float:
	var b =  ragdoll.bleeding
	if b == null:
		return 0.0
	if dying:
		return 1.0
	var holes =  0.0
	for w in b.wounds:
		var part =  str(w.part)
		holes += 0.35 if part in DollGround.BELLY or part in DollGround.UPPER else 0.15
	return clampf(maxf(maxf((1.0 - b.life) / 0.5, (1.0 - vigor) / 0.55), holes), 0.0, 1.0)





func held_down() -> bool:
	if getup_on_request:
		return false
	return _t < maxf(HURT_HOLD_MAX * pow(severity(), 0.8) * _hold_k, _rehit_until)


func _tick_seated(dt: float) -> void :
	_t += dt
	_stun = maxf(0.0, _stun - profile.live().stun_recover * dt)
	ragdoll.set_strength(_all, profile.live().ground_strength * (1.0 - _stun) * vigor)
	if dying and vigor < SPASM_BELOW:
		_tick_spasm(dt)
	elif not _spasm.is_empty():
		_end_spasm()
	var able =  not dead and not dying and vigor >= CRITICAL
	if able and not ragdoll.held() and _stun <= SEAT_UP_STUN and (_t >= SEAT_UP_MIN or _getup_wanted):
		_sit_up()


func _sit_up() -> void :
	_end_spasm()
	ragdoll.set_dynamic(_all, false)
	ragdoll.blend_to_animation(_all, SEAT_UP_BLEND)
	ragdoll.follow_live = false
	_set_modifiers(true)
	state = State.ANIMATED
	_stun = 0.0
	_getup_wanted = false
	sat_up.emit()


func _live_fly(on: bool) -> void :
	ragdoll.follow_live = on
	var fp =  avatar.fly_pose
	if fp == null:
		return
	if on:
		fp.active = true
		fp.on = true
		_feed_fly()
	else:
		fp.cut()
		fp.active = false


func _feed_fly() -> void :
	var fp =  avatar.fly_pose
	if fp == null:
		return
	var v: Vector3 = ragdoll.center_of_mass()[1]
	var b =  Basis(Vector3.UP, takeoff_facing)
	fp.forward = v.dot(b.z)
	fp.side = - v.dot(b.x)
	fp.up = v.y


func _tick_takeoff(dt: float) -> void :
	_feed_fly()
	match _takeoff.tick(dt, vigor):
		DollTakeoff.Result.START_PULL:
			_place_for_pull()
		DollTakeoff.Result.CRASHED:
			cancel_takeoff()
		DollTakeoff.Result.READY:
			_finish_takeoff()


func _fly_clip() -> String:
	return PlayerAvatar.FLY_HOVER if avatar.anim.has_animation(PlayerAvatar.FLY_HOVER) else STAND


func _pelvis_home(clip: String) -> Transform3D:
	var skel =  avatar.skeleton
	var hips =  skel.find_bone(PlayerAvatar.HIPS_BONE)
	var hips0 =  _hips_at(avatar.anim.get_animation(clip), 0.0, skel.get_bone_rest(hips))
	var s =  avatar.global_transform.affine_inverse() * skel.global_transform
	return s * hips0 * ragdoll.home_transform("pelvis")


func _place_for_pull() -> void :
	var a0 =  _pelvis_home(_fly_clip())
	var basis =  Basis(Vector3.UP, takeoff_facing)
	var origin =  ragdoll.body("pelvis").global_position - basis * a0.origin
	origin.y = maxf(origin.y, _floor_y() + TAKEOFF_CLEAR)
	_takeoff_root = Transform3D(basis, origin)
	avatar.global_transform = _takeoff_root
	ragdoll.rebase_targets()


func _deep_water() -> bool:
	var pelvis =  ragdoll.body("pelvis")
	if pelvis == null:
		return false
	var p =  (pelvis as Node3D).global_position
	if Waters.depth_at(p) < SWIM_DEPTH:
		return false
	return Waters.column_at(ragdoll.get_world_3d().direct_space_state, p) >= PlayerSwim.COLUMN_MIN


func in_deep_water() -> bool:
	return _deep_water()


func _tick_swim(dt: float) -> bool:
	if dead or dying or unconscious() or vigor < CRITICAL or ragdoll.held() or _takeoff != null or not _deep_water():
		_swim_t = 0.0
		return false
	_swim_t += dt
	if _swim_t < SWIM_SETTLE:
		return false
	_swim_up()
	return true


func _swim_up() -> void :
	_swim_t = 0.0
	_end_stagger()
	_prep = false
	_getup_wanted = false
	_prone_wanted = false
	var a0 =  _pelvis_home(STAND)
	var p =  ragdoll.body("pelvis").global_transform
	var ph =  Vector2(p.basis.z.x, p.basis.z.z)
	var ah =  Vector2(a0.basis.z.x, a0.basis.z.z)
	var basis =  Basis(Vector3.UP, atan2(ph.x, ph.y) - atan2(ah.x, ah.y))
	var root =  Transform3D(basis, p.origin - basis * a0.origin)
	avatar.global_transform = root
	ragdoll.rebase_targets()
	injury.reach.drop_all()
	ragdoll.set_dynamic(_all, false)
	ragdoll.blend_to_animation(_all, TAKEOFF_BLEND)
	_set_modifiers(true)
	state = State.ANIMATED
	_stun = 0.0
	_poise = _poise_max()
	swam.emit(root)


func _finish_takeoff() -> void :
	_takeoff.release()
	_takeoff = null
	ragdoll.follow_live = false
	injury.reach.drop_all()
	ragdoll.set_dynamic(_all, false)
	ragdoll.blend_to_animation(_all, TAKEOFF_BLEND)
	_set_modifiers(true)
	state = State.ANIMATED
	_stun = 0.0
	_poise = _poise_max()
	took_off.emit(_takeoff_root)


func _turn_over() -> void :
	_turn_tries += 1
	var spine =  ragdoll.body("chestU").global_position - ragdoll.body("pelvis").global_position
	var side =  Vector3.UP.cross(spine)
	side.y = 0.0
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	if side.dot(_prone_toward) < 0.0:
		side = - side
	_throw(side * TURN_OVER_SPEED + Vector3.UP * TURN_OVER_LIFT)
	_roll_wait = maxf(_roll_wait, 0.5)
	_settle = 0.0


func _root_for(clip: String, ground_y: float) -> Transform3D:
	var anim =  avatar.anim.get_animation(clip)
	var skel =  avatar.skeleton
	var hips =  skel.find_bone(PlayerAvatar.HIPS_BONE)
	var hips0 =  _hips_at(anim, 0.0, skel.get_bone_rest(hips))
	var s =  avatar.global_transform.affine_inverse() * skel.global_transform
	var a0: Transform3D = s * hips0 * ragdoll.home_transform("pelvis")
	var p =  ragdoll.body("pelvis").global_transform
	var ph =  Vector2(p.basis.y.x, p.basis.y.z)
	var ah =  Vector2(a0.basis.y.x, a0.basis.y.z)
	if ph.length() < 0.3 or ah.length() < 0.3:
		ph = Vector2(p.basis.z.x, p.basis.z.z)
		ah = Vector2(a0.basis.z.x, a0.basis.z.z)
	var yaw =  atan2(ph.x, ph.y) - atan2(ah.x, ah.y)
	var basis =  Basis(Vector3.UP, yaw)
	var origin =  p.origin - basis * a0.origin
	return Transform3D(basis, Vector3(origin.x, ground_y, origin.z))


func _lie_prone(ground_y: float) -> void :
	_prone_wanted = false
	if not avatar.anim.has_animation(PRONE_CLIP):
		return
	var root =  _root_for(PRONE_CLIP, ground_y)
	if can_lie.is_valid() and not bool(can_lie.call(root)):
		return
	avatar.global_transform = root
	ragdoll.rebase_targets()
	avatar.anim.play(PRONE_CLIP, 0.0, 1.0)
	avatar.anim.seek(0.0, true)
	var keep: Array = injury.reach.to_feet()
	var back: Array = _all.filter( func(p: String) -> bool: return not keep.has(p))
	ragdoll.set_dynamic(back, false)
	ragdoll.blend_to_animation(back, PRONE_BLEND)
	_prep = false
	_getup_wanted = false
	_end_stagger()
	_set_modifiers(true)
	state = State.ANIMATED
	_stun = 0.0
	_poise = _poise_max()
	laid_prone.emit(root)




func _start_getup(ground_y: float) -> void :
	var anim =  avatar.anim.get_animation(_getup_clip)
	var skel =  avatar.skeleton
	var hips =  skel.find_bone(PlayerAvatar.HIPS_BONE)
	var hips0 =  _hips_at(anim, 0.0, skel.get_bone_rest(hips))

	var s =  avatar.global_transform.affine_inverse() * skel.global_transform
	var pelvis_home =  ragdoll.home_transform("pelvis")
	var a0: Transform3D = s * hips0 * pelvis_home
	var p =  ragdoll.body("pelvis").global_transform



	var ph =  Vector2(p.basis.y.x, p.basis.y.z)
	var ah =  Vector2(a0.basis.y.x, a0.basis.y.z)
	if ph.length() < 0.3 or ah.length() < 0.3:
		ph = Vector2(p.basis.z.x, p.basis.z.z)
		ah = Vector2(a0.basis.z.x, a0.basis.z.z)
	var yaw =  atan2(ph.x, ph.y) - atan2(ah.x, ah.y)
	var basis =  Basis(Vector3.UP, yaw)
	var origin =  p.origin - basis * a0.origin
	_getup_root = Transform3D(basis, Vector3(origin.x, ground_y, origin.z))
	_getup_shift = 0.0
	_fit_ground()

	avatar.global_transform = _getup_root
	ragdoll.rebase_targets()
	avatar.anim.play(_getup_clip, 0.0, 1.0)
	_clear_getup_ahead(anim.length)
	avatar.anim.seek(0.0, true)
	_getup_len = anim.length
	_rise_prev.clear()
	ragdoll.set_dynamic(_all, false)
	ragdoll.blend_to_animation(_all, profile.live().getup_blend)
	_prep = false
	_getup_wanted = false
	state = State.GETUP
	_t = 0.0


	_poise = _poise_max()


	_getup_fail_at = -1.0
	var fail =  clampf((WOUNDED - vigor) / (WOUNDED - CRITICAL), 0.0, 1.0) * GETUP_FAIL
	if randf() < fail:
		_getup_fail_at = _getup_len * randf_range(0.35, 0.65)


func _fit_ground() -> void :
	_ground_off()
	if avatar.getup_ground == null or ragdoll.replica or not ground_fit:
		return
	var o =  _getup_root.origin
	var space =  ragdoll.get_world_3d().direct_space_state
	var steps =  roundi(GROUND_REACH / GROUND_STEP)
	var pts: Array[Vector3] = []
	var m =  Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	var rhs =  Vector3.ZERO
	for i in range( - steps, steps + 1):
		for j in range( - steps, steps + 1):
			var dx =  float(i) * GROUND_STEP
			var dz =  float(j) * GROUND_STEP
			var y =  _ground_at(space, Vector3(o.x + dx, o.y, o.z + dz))
			if is_nan(y):
				continue
			var v =  Vector3(1.0, dx, dz)
			var h =  y - o.y
			pts.append(Vector3(dx, h, dz))
			m.x += v * v.x
			m.y += v * v.y
			m.z += v * v.z
			rhs += v * h
	if pts.size() < 8 or absf(m.determinant()) < 1e-06:
		return
	var sol =  m.inverse() * rhs
	var err =  0.0
	for p in pts:
		var e =  p.y - sol.x - sol.y * p.x - sol.z * p.z
		err += e * e
	var grad =  Vector2(sol.y, sol.z)
	if sqrt(err / float(pts.size())) > GROUND_FIT or grad.length() < GROUND_MIN:
		return
	avatar.getup_ground.set_plane(grad.limit_length(GROUND_MAX), Vector2(o.x, o.z), clampf(sol.x, - GROUND_LIFT, GROUND_LIFT))
	ragdoll.follow_ground = true


func _ground_at(space: PhysicsDirectSpaceState3D, at: Vector3) -> float:
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * GROUND_UP, at + Vector3.DOWN * GROUND_DOWN, 1)
	var skip =  ragdoll.rids().duplicate()
	for i in 6:
		q.exclude = skip
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return NAN
		var c: Object = hit.collider
		if c is DollPart or c is CharacterBody3D or heavy(c) or _loose_item(c):
			skip.append(hit.rid)
			continue
		return (hit.position as Vector3).y
	return NAN


func _ground_off() -> void :
	if avatar.getup_ground != null:
		avatar.getup_ground.clear()
	ragdoll.follow_ground = false


func _clear_getup_ahead(length: float) -> void :
	if ragdoll.replica:
		return
	var space =  ragdoll.get_world_3d().direct_space_state
	var mask =  MapOutskirts.mask(avatar.global_position, 1)
	var shift =  Vector3.ZERO
	for k in range(1, GETUP_AHEAD_SAMPLES + 1):
		avatar.anim.seek(minf(length, GETUP_AHEAD_TIME * float(k) / GETUP_AHEAD_SAMPLES), true)
		var at =  ragdoll.pose_targets()
		for part in at:
			var xf: Transform3D = at[part]
			xf.origin += shift
			at[part] = xf
		var d =  ragdoll.pose_push(space, mask, ragdoll.rids(), _getup_root.origin.y + GETUP_CLEAR_LOW, at, RISE_BLOCK_MASS)
		var next =  (shift + d).limit_length(GETUP_CLEAR_MAX)
		if _level_at(next):
			shift = next
	if shift == Vector3.ZERO:
		return
	avatar.global_position += shift
	_getup_root.origin += shift
	_getup_shift = shift.length()


func _level_at(shift: Vector3) -> bool:
	var at =  ragdoll.body("pelvis").global_position + Vector3(shift.x, 0.0, shift.z)
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 2.0, 1, ragdoll.rids())
	var hit =  ragdoll.get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and absf((hit.position as Vector3).y - _getup_root.origin.y) <= GETUP_LEVEL


func _clear_getup(dt: float) -> void :
	if ragdoll.replica or _getup_shift >= GETUP_CLEAR_MAX:
		return
	var at =  avatar.global_position
	var d =  ragdoll.pose_push(ragdoll.get_world_3d().direct_space_state, MapOutskirts.mask(at, 1), ragdoll.rids(), _getup_root.origin.y + GETUP_CLEAR_LOW, {}, RISE_BLOCK_MASS)
	if d == Vector3.ZERO:
		return
	d = d.limit_length(minf(GETUP_CLEAR_SPEED * dt, GETUP_CLEAR_MAX - _getup_shift))
	if not _level_at(d):
		return
	_getup_shift += d.length()
	avatar.global_position = at + d
	_getup_root.origin += d
	ragdoll.shift_targets(d, true)




func _finish_getup() -> void :
	var anim =  avatar.anim.get_animation(_getup_clip)
	var skel =  avatar.skeleton
	var hips =  skel.find_bone(PlayerAvatar.HIPS_BONE)
	var rest =  skel.get_bone_rest(hips)
	var end =  _hips_at(anim, anim.length, rest)
	var s =  avatar.global_transform.affine_inverse() * skel.global_transform
	var travel =  s.basis * Vector3(end.origin.x - rest.origin.x, 0.0, end.origin.z - rest.origin.z)
	var root =  Transform3D(_getup_root.basis, _getup_root.origin + _getup_root.basis * travel)
	if ragdoll.follow_ground and avatar.getup_ground != null:
		root.origin.y += avatar.getup_ground.height(root.origin)
	_ground_off()
	avatar.global_transform = root
	ragdoll.rebase_targets()
	_play_stand()


	var kinematic =  _all.filter( func(p: String) -> bool: return not ragdoll.is_dynamic(p))
	ragdoll.blend_to_animation(kinematic, 0.0)
	_set_modifiers(true)
	state = State.ANIMATED
	_stun = 0.0
	recovered.emit(root)
	ModScripts.body_event("getup", ragdoll)








func _stagger(impact =  false, impulse =  0.0, dir =  Vector3.ZERO) -> bool:
	if not profile.live().stagger or state != State.ANIMATED or _steady():
		return false
	_go_dynamic()
	_stun = 0.0
	_stagger_body = DollStagger.new(ragdoll, profile.live())
	_stagger_body.impact = impact
	if impulse > 0.0:
		_stagger_body.hit(impulse, dir, false)

	_stagger_body.posture = injury.posture
	return true







func brace_wounded() -> bool:
	if _stagger_body != null:
		return true
	return _stagger()


func running() -> bool:
	if state != State.ANIMATED:
		return false
	var v =  ragdoll.anim_velocity("pelvis")
	return Vector2(v.x, v.z).length() >= RUN_SPEED


func moving() -> bool:
	if state != State.ANIMATED:
		return false
	var v =  ragdoll.anim_velocity("pelvis")
	return Vector2(v.x, v.z).length() >= MOVE_SPEED


func clutching_only() -> bool:
	return state == State.ANIMATED and ragdoll.is_any_dynamic() and ragdoll.dynamic_only(injury.reach.driven_parts())




func _tick_stagger(dt: float, air: bool) -> bool:


	var k =  (1.0 - _stun) * vigor
	if _giving_way:
		_give_way_t += dt
		k *= lerpf(1.0, GIVE_WAY_MIN, clampf(_give_way_t / GIVE_WAY_TIME, 0.0, 1.0))
	_stagger_k = k
	var result =  _stagger_body.tick(dt, k, air)
	match result:
		DollStagger.Result.FELL:
			_end_stagger()
			_giving_way = false
			_stun = maxf(_stun, profile.live().stun_on_knockdown)
			return false
		DollStagger.Result.STEADY:

			if not ragdoll.held() and not _giving_way and not dying and vigor >= CRITICAL:
				_stand_from_physics(_floor_y())
	return true



func _end_stagger() -> void :
	if _stagger_body != null:
		_stagger_body.release()
		_stagger_body = null





func _stand_from_physics(ground_y: float) -> void :
	var skel =  avatar.skeleton
	var hips =  skel.find_bone(PlayerAvatar.HIPS_BONE)
	var hips0 =  _hips_at(avatar.anim.get_animation(STAND), 0.0, skel.get_bone_rest(hips))
	var s =  avatar.global_transform.affine_inverse() * skel.global_transform
	var a0: Transform3D = s * hips0 * ragdoll.home_transform("pelvis")
	var p =  ragdoll.body("pelvis").global_transform
	var ph =  Vector2(p.basis.z.x, p.basis.z.z)
	var ah =  Vector2(a0.basis.z.x, a0.basis.z.z)
	var basis =  Basis(Vector3.UP, atan2(ph.x, ph.y) - atan2(ah.x, ah.y))
	var origin =  p.origin - basis * a0.origin
	var root =  Transform3D(basis, Vector3(origin.x, ground_y, origin.z))
	_end_stagger()
	avatar.global_transform = root
	ragdoll.rebase_targets()
	_play_stand()
	var keep: Array = injury.reach.to_feet()
	var back: Array = _all.filter( func(p: String) -> bool: return not keep.has(p))
	ragdoll.set_dynamic(back, false)
	ragdoll.blend_to_animation(back, profile.live().stagger_recover_blend)
	_set_modifiers(true)
	state = State.ANIMATED
	_stun = 0.0
	recovered.emit(root)
	ModScripts.body_event("getup", ragdoll)














func _react_hit(part: String, pos: Vector3, push: Vector3) -> void :
	_react_begin()
	var u =  push.length() * profile.live().unpin_per_impulse
	var u_pin =  u * float(profile.live().part_unpin.get(part, 1.0))
	for p in _all:
		var way =  DollRig.path(part, p)
		var share =  pow(profile.live().unpin_parents, way.x) * pow(profile.live().unpin_children, way.y)
		_slack[p] = minf(1.0, _slack[p] + u * share)
		_unpin[p] = minf(1.0, _unpin[p] + u_pin * maxf(share, profile.live().unpin_body))
	_apply_react_hold()
	ragdoll.push(part, pos, push * profile.live().react_impulse_scale * float(profile.live().part_react.get(part, 1.0)), part != "head")
	ragdoll.limit_motion([part], profile.live().react_max_speed, profile.live().react_max_spin, profile.live().react_max_spin)


	var side =  part.right(1)
	if part.begins_with("thigh") or part.begins_with("shin") or part.begins_with("foot"):
		var fwd =  avatar.global_basis.z
		fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
		var knee =  ragdoll.joint_position("shin" + side)
		ragdoll.push("shin" + side, knee, fwd * push.length() * profile.live().leg_buckle)






func _react_blast(ex: Explosion, k: float) -> void :
	_react_begin()
	var u =  clampf(k, 0.0, 1.0) * profile.live().knockdown_impulse * profile.live().unpin_per_impulse
	for p in _all:
		_slack[p] = minf(1.0, _slack[p] + u)
		_unpin[p] = minf(1.0, _unpin[p] + u)
	_apply_react_hold()
	ragdoll.apply_explosion(ex)
	ragdoll.limit_motion(_all, profile.live().react_max_speed, profile.live().react_max_spin, profile.live().react_max_spin)



func _react_begin() -> void :
	_react_done_t = 0.0
	if not _unpin.is_empty():
		return
	ragdoll.set_dynamic(_all, true)
	for p in _all:
		_unpin[p] = 0.0
		_slack[p] = 0.0


func _apply_react_hold() -> void :
	for p in _unpin:
		ragdoll.set_pin([p], pow(1.0 - _unpin[p], profile.live().pin_pow))
		ragdoll.set_strength([p], lerpf(profile.live().react_strength, profile.live().react_loose_strength, _slack[p]) * vigor)
		ragdoll.set_response([p], Ragdoll.MUSCLE_RESPONSE * lerpf(1.0, profile.live().react_loose_response, _slack[p]))


func _tick_react(dt: float) -> void :
	if _unpin.is_empty():
		return
	var loose =  false
	for p in _unpin:
		_unpin[p] = maxf(0.0, _unpin[p] - profile.live().regain_speed * dt)
		_slack[p] = maxf(0.0, _slack[p] - profile.live().regain_speed * dt)
		loose = loose or _unpin[p] > 0.0
	_apply_react_hold()
	for p in KNOCKOUT_PARTS:
		if ragdoll.target_error(p).x > profile.live().knockout_distance:
			if lying or not _stagger(false, profile.live().stagger_impulse):
				_go_dynamic()
			return
	if loose:
		return
	_react_done_t += dt
	var home =  _react_done_t >= REACT_OVERTIME
	if not home:
		home = true
		for p in _all:
			var err =  ragdoll.target_error(p)
			if err.x > REACT_DONE.x or err.y > REACT_DONE.y:
				home = false
				break
	if home:
		_end_react(true)


var _yield_v =  Vector3.ZERO
var _stance_t =  0.0
var _knock_t =  0.0


func _tick_stance(dt: float) -> void :
	if lying or not _unpin.is_empty() or not ragdoll.stance_active():
		_yield_v = Vector3.ZERO
		_stance_t = 0.0
		return
	_stance_t += dt
	var off =  0.0
	for p in KNOCKOUT_PARTS:
		if ragdoll.in_stance(p):
			off = maxf(off, ragdoll.target_offset(p).length())
	_knock_t = _knock_t + dt if off > profile.live().knockout_distance else 0.0
	if _knock_t > STANCE_KNOCK_TIME or off > profile.live().knockout_distance * 2.0:
		_knock_t = 0.0
		if lying or not _stagger(false, profile.live().stagger_impulse):
			_go_dynamic()
		return
	var root =  avatar.get_parent() as Node3D
	if root == null or root is Player or not ragdoll.in_stance("pelvis"):
		return
	var want =  ragdoll.anim_velocity("pelvis")
	want.y = 0.0
	var e =  ragdoll.target_offset("pelvis")
	e.y = 0.0
	var over =  e.length() - profile.live().stance_yield - want.length() * Ragdoll.DEV_SPEED
	var shift =  Vector3.ZERO
	if over > 0.0:
		shift = e.normalized() * over * minf(1.0, profile.live().stance_yield_rate * dt)
		root.global_position += shift
		ragdoll.shift_targets(shift)
	var pushed =  shift
	if want.length_squared() > 1e-06:
		var dir =  want.normalized()
		pushed += dir * clampf( - shift.dot(dir), 0.0, want.length() * dt)
	_yield_v = _yield_v.lerp(pushed / dt, minf(1.0, dt * 10.0))
	if _stance_t > STANCE_SETTLE and ragdoll.near_movers() and _yield_v.length() > profile.live().stance_stagger_speed and _stagger():
		_yield_v = Vector3.ZERO





func _end_react(hand_back: bool) -> void :
	if _unpin.is_empty():
		return
	_unpin.clear()
	_slack.clear()
	ragdoll.set_pin(_all, 0.0)
	ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)
	if hand_back:
		var keep: Array = injury.reach.driven_parts()
		var back: Array = _all.filter( func(p: String) -> bool: return not keep.has(p))
		ragdoll.set_dynamic(back, false)
		ragdoll.blend_to_animation(back, REACT_BLEND)








func _collapse() -> void :
	if state != State.ANIMATED:
		return
	if _stagger():
		_giving_way = true
		_give_way_t = 0.0
	else:
		_go_dynamic()


func _can_fall() -> bool:
	if dead or seated or lying or ragdoll.held() or _takeoff != null:
		return false
	match state:
		State.LIMP:
			return false
		State.DYNAMIC:
			if _prep or (_stagger_body == null and _t >= KNOCKED_T):
				return false
	if not Waters.bodies.is_empty() and _deep_water():
		return false
	var g =  _ground_y()
	if _lowest_part_y() - g > AIR_CLEARANCE:
		return false
	return ragdoll.body("pelvis").global_position.y - g > FALL_HEIGHT\
	and rad_to_deg(ragdoll.body("chestU").global_basis.y.angle_to(Vector3.UP)) < FALL_TILT


func _move_now() -> Vector3:
	var v: Vector3 = ragdoll.anim_velocity("pelvis") if state == State.ANIMATED else ragdoll.center_of_mass()[1]
	return Vector3(v.x, 0.0, v.z)


func _speed_now() -> float:
	return _move_now().length() if state == State.ANIMATED else 0.0


func _fall_dir() -> Array:
	if Engine.get_physics_frames() - _hit_tick <= DollCollapse.HIT_RECENT:
		var h =  Vector3(_hit_dir.x, 0.0, _hit_dir.z)
		if h.length() > 0.1:
			return [h.normalized(), true]
	var v =  _move_now()
	if v.length() > 0.5:
		return [v.normalized(), false]
	var fwd =  DollCollapse._flat(ragdoll.body("pelvis").global_basis.z)
	var r =  randf()
	if r < 0.45:
		return [fwd, false]
	if r < 0.75:
		return [ - fwd, false]
	return [Vector3.UP.cross(fwd) * (1.0 if randf() < 0.5 else -1.0), false]


func _strength_now() -> Dictionary:
	var had =  {}
	for p in _all:
		match state:
			State.ANIMATED, State.GETUP:
				had[p] = (profile.live().ground_strength if lying else 1.0) * vigor
			_:
				had[p] = maxf(float(ragdoll.strength.get(p, 0.0)), profile.live().ground_strength * (1.0 - _stun) * vigor)
	return had


func _begin_fall(kind: int, why: int, strength: float, running: DollStagger, d: Array) -> void :
	_give_out.clear()
	_dead_t = 0.0
	_fall = DollCollapse.new(self, kind, why, strength, dead, d[0], d[1], running)


func _tick_fall(dt: float) -> void :
	_dead_t += dt
	var air =  _lowest_part_y() - _ground_y() > AIR_CLEARANCE
	if ragdoll.held():
		_finish_fall()
		return
	if not _fall.tick(dt, air):
		_fall.fell()
		_finish_fall()
		return
	if _dead_t < _fencing_until:
		for p in _fencing:
			ragdoll.pose_override[p] = _fencing[p]
			ragdoll.strength[p] = 1.0


func _finish_fall() -> void :
	var plan: Dictionary = _fall.after
	_fall.release()
	_fall = null
	for p in _all:
		if _fencing.has(p):
			ragdoll.pose_override[p] = _fencing[p]
			continue
		var g: Array = plan[_group(p)]
		_give_out[p] = [float(ragdoll.strength.get(p, 0.0)), _dead_t + float(g[0]), float(g[1])]
		if p != "pelvis":
			ragdoll.pose_override[p] = _rel(p)
	ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)


func _drop_fall() -> void :
	if _fall != null:
		_fall.release()
		_fall = null


func _fade_out(had: Dictionary) -> void :
	_give_out.clear()
	_dead_t = 0.0
	for p in _all:
		_give_out[p] = [float(had[p]), 0.0, float(KO_FADE[_group(p)])]
		ragdoll.set_strength([p], float(had[p]))
		if p != "pelvis":
			ragdoll.pose_override[p] = _rel(p)
	ragdoll.set_response(_all, Ragdoll.MUSCLE_RESPONSE)



func _poise_max() -> float:
	return profile.live().poise_max * lerpf(0.4, 1.0, clampf(vigor, 0.0, 1.0))


func _play_stand() -> void :
	avatar.anim.play(STAND, 0.0)
	avatar.anim.seek(0.0, true)




func _tick_face() -> void :
	var face =  avatar.face
	if face == null:
		return
	if face.ctrl == null:
		face.ctrl = self
	face.lid = clampf((0.6 - vigor) / 0.55, 0.0, 0.85) if dying else 0.0




func _tick_dead(dt: float) -> void :
	if _fall != null:
		_tick_fall(dt)
		return
	if _give_out.is_empty():
		return
	_dead_t += dt
	_let_go(dt, DEAD_TONE)


func _tick_out(dt: float) -> void :
	if _fall != null:
		_tick_fall(dt)
	elif not _give_out.is_empty():
		_dead_t += dt
		if _let_go(dt, 0.0):
			for p in _give_out:
				ragdoll.pose_override.erase(p)
			_give_out.clear()


func _let_go(dt: float, floor_tone: float) -> bool:
	var done =  true
	for p in _give_out:
		var g: Array = _give_out[p]
		var k =  clampf((_dead_t - float(g[1])) / maxf(float(g[2]), 0.001), 0.0, 1.0)
		done = done and k >= 1.0
		k = k * k * (3.0 - 2.0 * k)
		ragdoll.strength[p] = lerpf(float(g[0]), floor_tone, k)
	var fencing =  _dead_t < _fencing_until
	if not fencing and not _fencing.is_empty():
		_fencing.clear()

	if done and ragdoll.body("pelvis").linear_velocity.length() < 0.05:
		return done
	var follow =  1.0 - exp( - dt / DEAD_SETTLE)
	for p in ragdoll.pose_override.keys():
		if fencing and _fencing.has(p):
			continue
		ragdoll.pose_override[p] = (ragdoll.pose_override[p] as Quaternion).slerp(_rel(p), follow)
	return done





func _start_fencing() -> void :
	var hold =  randf_range(FENCING_TIME.x, FENCING_TIME.y)
	_fencing_until = hold
	var out =  "L" if randf() < 0.5 else "R"
	var bent =  "R" if out == "L" else "L"


	_fencing = {
		"uarm" + out: Quaternion(Vector3.RIGHT, deg_to_rad(-95.0)) * _rest_rel("uarm" + out), 
		"farm" + out: _rest_rel("farm" + out), 
		"hand" + out: _rest_rel("hand" + out), 
		"uarm" + bent: Quaternion(Vector3.RIGHT, deg_to_rad(-40.0)) * _rest_rel("uarm" + bent), 
		"farm" + bent: Quaternion(Vector3.RIGHT, deg_to_rad(-110.0)) * _rest_rel("farm" + bent), 
		"hand" + bent: _rest_rel("hand" + bent), 
	}
	for p in _fencing:
		ragdoll.pose_override[p] = _fencing[p]
		_give_out[p] = [1.0, hold, 0.5]
		ragdoll.strength[p] = 1.0



func _tick_spasm(dt: float) -> void :
	if not _spasm.is_empty():
		_spasm_left -= dt
		for p in _spasm:
			ragdoll.strength[p] = SPASM_STRENGTH
		if _spasm_left <= 0.0:
			_end_spasm()
		return
	_spasm_wait -= dt
	if _spasm_wait > 0.0:
		return
	_spasm_wait = randf_range(SPASM_GAP.x, SPASM_GAP.y)
	_spasm_left = randf_range(SPASM_LEN.x, SPASM_LEN.y)
	_spasm = (SPASM_CHAINS.pick_random() as Array).duplicate()
	for p in _spasm:
		var axis =  Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		if axis.length_squared() < 0.0001:
			axis = Vector3.RIGHT
		var jerk =  Quaternion(axis.normalized(), deg_to_rad(randf_range(0.4, 1.0) * SPASM_DEG))
		ragdoll.pose_override[p] = _rel(p) * jerk
		ragdoll.strength[p] = SPASM_STRENGTH


func _end_spasm() -> void :
	for p in _spasm:
		ragdoll.pose_override.erase(p)
	_spasm.clear()
	_spasm_left = 0.0




func _rel(part: String) -> Quaternion:
	var parent: String = DollRig.PARENT.get(part, "")
	if parent == "":
		return Quaternion.IDENTITY
	var qp =  Quaternion(ragdoll.body(parent).global_basis.orthonormalized())
	var qc =  Quaternion(ragdoll.body(part).global_basis.orthonormalized())
	return qp.inverse() * qc



func _rest_rel(part: String) -> Quaternion:
	var parent: String = DollRig.PARENT.get(part, "")
	if parent == "":
		return Quaternion.IDENTITY
	return ragdoll.rest_rotation(parent).inverse() * ragdoll.rest_rotation(part)


static func _group(part: String) -> String:
	if part in LEGS:
		return "legs"
	if part in ARMS:
		return "arms"
	if part in HEAD:
		return "head"
	return "trunk"




static func _hips_at(anim: Animation, t: float, rest: Transform3D) -> Transform3D:
	var pos =  rest.origin
	var rot =  rest.basis.get_rotation_quaternion()
	for i in range(anim.get_track_count()):
		if not str(anim.track_get_path(i)).ends_with(":" + PlayerAvatar.HIPS_BONE):
			continue
		match anim.track_get_type(i):
			Animation.TYPE_POSITION_3D:
				pos = anim.position_track_interpolate(i, t)
			Animation.TYPE_ROTATION_3D:
				rot = anim.rotation_track_interpolate(i, t)
	return Transform3D(Basis(rot), pos)


func _ground_y() -> float:
	var from =  ragdoll.body("pelvis").global_position
	var q =  PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.5, from + Vector3.DOWN * 5.0)
	q.exclude = ragdoll.rids()
	q.collision_mask = 1
	var hit =  ragdoll.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else from.y - 5.0


func _floor_y() -> float:
	var from =  ragdoll.body("pelvis").global_position
	var q =  PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.5, from + Vector3.DOWN * 5.0)
	q.collision_mask = 1
	var skip =  ragdoll.rids().duplicate()
	var space =  ragdoll.get_world_3d().direct_space_state
	for i in 8:
		q.exclude = skip
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			break
		var at: Vector3 = hit.position
		if hit.collider is DollPart or (heavy(hit.collider) and at.y > from.y) or _loose_item(hit.collider):
			skip.append(hit.rid)
			continue
		return at.y
	return from.y - 5.0


static func _loose_item(c: Object) -> bool:
	var rb =  c as RigidBody3D
	return rb != null and not rb.freeze and not (rb is Vehicle) and not heavy(rb)


static func heavy(c: Object) -> bool:
	if c == null or not (c is RigidBody3D) or c is DollPart:
		return false
	var rb =  c as RigidBody3D
	return not rb.freeze and rb.mass >= RISE_BLOCK_MASS


func _rise_query() -> PhysicsShapeQueryParameters3D:
	if _rise_q == null:
		_rise_q = PhysicsShapeQueryParameters3D.new()
		_rise_q.collision_mask = 1
		_rise_cap = CapsuleShape3D.new()
		_rise_cap.radius = RISE_RADIUS
		_rise_cap.height = RISE_HEIGHT
		_rise_near = SphereShape3D.new()
		_rise_near.radius = RISE_GUARD_REACH
	_rise_q.exclude = ragdoll.rids()
	return _rise_q


func _heavy_hit(q: PhysicsShapeQueryParameters3D) -> Object:
	for h in ragdoll.get_world_3d().direct_space_state.intersect_shape(q, 8):
		if heavy(h.collider):
			return h.collider
	return null


func _rise_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for part in ["pelvis", "chestU", "head"]:
		if ragdoll.is_attached(part):
			out.append(ragdoll.body(part).global_position)
	return out


func _rise_blocked(points: Array[Vector3], shift: Vector3, ground: float) -> bool:
	var q =  _rise_query()
	q.shape = _rise_cap
	q.motion = Vector3.ZERO
	for p in points:
		q.transform = Transform3D(Basis(), Vector3(p.x + shift.x, ground + RISE_HEIGHT * 0.5 + 0.06, p.z + shift.z))
		if _heavy_hit(q) != null:
			return true
	return false


func _rise_clear() -> bool:
	var pts =  _rise_points()
	if pts.is_empty():
		return true
	var g =  _floor_y()
	if not is_instance_valid(_rise_block):
		_rise_block = null
	if not _rise_blocked(pts, Vector3.ZERO, g) and _rise_block == null:
		_rise_tries = 0
		return true
	if _rise_wait > 0.0:
		return false
	if _rise_tries >= RISE_TRIES or not _rise_escape(pts, g):
		_rise_tries = 0
		_rise_wait = RISE_WAIT
	return false


func _rise_escape(pts: Array[Vector3], g: float) -> bool:
	var space =  ragdoll.get_world_3d().direct_space_state
	var away =  _rise_away(pts)
	for d in RISE_STEPS:
		var best =  Vector3.ZERO
		var best_k =  - INF
		for i in RISE_DIRS:
			var a =  TAU * float(i) / float(RISE_DIRS)
			var dir =  Vector3(sin(a), 0.0, cos(a))
			var k =  dir.dot(away)
			if k <= best_k:
				continue
			var shift =  dir * float(d)
			if _rise_blocked(pts, shift, g):
				continue
			var from: Vector3 = pts[0] + Vector3.UP * 0.05
			var q =  PhysicsRayQueryParameters3D.create(from, from + shift)
			q.collision_mask = 1
			q.exclude = ragdoll.rids()
			var wall =  space.intersect_ray(q)
			if not wall.is_empty() and not heavy(wall.collider) and not (wall.collider is DollPart):
				continue
			best = dir
			best_k = k
		if best_k > - INF:
			var speed =  minf(sqrt(2.0 * RISE_DECEL * float(d)), RISE_SPEED_MAX)
			_throw(best * speed + Vector3.UP * RISE_LIFT)
			_rise_tries += 1
			_rise_block = null
			_roll_wait = maxf(_roll_wait, 0.5)
			return true
	return false


func _rise_away(pts: Array[Vector3]) -> Vector3:
	var q =  _rise_query()
	q.shape = _rise_cap
	q.motion = Vector3.ZERO
	var sum =  Vector3.ZERO
	for p in pts:
		q.transform = Transform3D(Basis(), p + Vector3.UP * (RISE_HEIGHT * 0.5))
		var c =  _heavy_hit(q)
		if c == null:
			continue
		var rest =  ragdoll.get_world_3d().direct_space_state.get_rest_info(q)
		var at: Vector3 = rest.get("point", (c as Node3D).global_position)
		var d =  p - at
		d.y = 0.0
		if d.length() < 0.02:
			d = p - (c as Node3D).global_position
			d.y = 0.0
		sum += d.normalized() if d.length() > 0.001 else Vector3.ZERO
	if _rise_block != null and not pts.is_empty():
		var d =  pts[0] - (_rise_block as Node3D).global_position
		d.y = 0.0
		sum += d.normalized() if d.length() > 0.001 else Vector3.ZERO
	return sum.normalized() if sum.length() > 0.01 else Vector3.ZERO


func _rise_hits() -> bool:
	var q =  _rise_query()
	var pel =  ragdoll.body("pelvis")
	if pel == null:
		return false
	q.shape = _rise_near
	q.motion = Vector3.ZERO
	q.transform = Transform3D(Basis(), pel.global_position)
	if _heavy_hit(q) == null:
		_rise_prev.clear()
		return false
	var hit =  false
	for part in _all:
		if not ragdoll.is_attached(part) or ragdoll.is_dynamic(part):
			continue
		var b =  ragdoll.body(part)
		var cs: CollisionShape3D = null
		if b.get_child_count() > 0:
			cs = b.get_child(0) as CollisionShape3D
		if cs == null or cs.disabled or cs.shape == null:
			continue
		var xf =  b.global_transform * cs.transform
		var was: Variant = _rise_prev.get(part)
		_rise_prev[part] = xf.origin
		if hit or was == null:
			continue
		var step: Vector3 = xf.origin - (was as Vector3)
		if step.length() < 0.004:
			continue
		q.shape = _rise_box(part, cs.shape)
		q.transform = Transform3D(xf.basis, xf.origin + step * RISE_LOOKAHEAD)
		var c =  _heavy_hit(q)
		if c != null:
			hit = true
			_rise_block = c
			_rise_dir = xf.origin - (c as Node3D).global_position
			_rise_dir.y = 0.0
			_rise_dir = _rise_dir.normalized() if _rise_dir.length() > 0.01 else Vector3.ZERO
	if hit:
		_rise_prev.clear()
	return hit


func _rise_slide(dt: float) -> bool:
	if ragdoll.replica or _rise_dir == Vector3.ZERO or _getup_shift >= GETUP_CLEAR_MAX:
		return false
	var d =  _rise_dir * minf(GETUP_CLEAR_SPEED * dt, GETUP_CLEAR_MAX - _getup_shift)
	if not _level_at(d):
		return false
	_getup_shift += d.length()
	avatar.global_position += d
	_getup_root.origin += d
	ragdoll.shift_targets(d, true)
	_rise_prev.clear()
	return true


func _rise_box(part: String, s: Shape3D) -> Shape3D:
	if not (s is BoxShape3D):
		return s
	var size =  ((s as BoxShape3D).size - Vector3.ONE * RISE_GUARD_SHRINK * 2.0).max(Vector3.ONE * 0.02)
	var b: BoxShape3D = _rise_boxes.get(part)
	if b == null:
		b = BoxShape3D.new()
		_rise_boxes[part] = b
	if b.size != size:
		b.size = size
	return b


func _lowest_part_y() -> float:
	var lowest =  INF
	for part in _all:
		if ragdoll.is_attached(part):
			lowest = minf(lowest, ragdoll.body(part).global_position.y)
	return lowest



func _supine() -> bool:
	return ragdoll.body("chestU").global_basis.z.y + ragdoll.body("pelvis").global_basis.z.y > 0.0
