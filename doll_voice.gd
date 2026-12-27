class_name DollVoice
extends Node

const PAIN =  "voice_pain"
const PAIN_BIG =  "voice_pain_big"
const SCREAM =  "voice_scream"
const AGONY =  "voice_agony"
const FALL =  "voice_fall"
const LAND =  "voice_land"
const EFFORT =  "voice_effort"
const MOAN =  "voice_moan"
const COUGH =  "voice_cough"
const PANIC =  "voice_panic"
const GASP =  "voice_gasp"
const BEG =  "voice_beg"
const ATTACK =  "voice_attack"
const RAGE =  "voice_rage"
const FLINCH =  "voice_flinch"
const STRUGGLE =  "voice_struggle"
const HURT_BREATH =  "voice_hurt_breath"
const GURGLE =  "voice_gurgle"
const COUGH_BLOOD =  "voice_cough_blood"
const DROWN =  "voice_drown"
const Z_MOAN =  "zombie_moan"
const Z_GROWL =  "zombie_growl"
const Z_ATTACK =  "zombie_attack"

const PRI =  {
	MOAN: 1, BEG: 1, COUGH: 1, EFFORT: 1, ATTACK: 1, "doll_whimper": 1, 
	HURT_BREATH: 1, GURGLE: 1, COUGH_BLOOD: 1, Z_MOAN: 1, Z_ATTACK: 1, 
	GASP: 2, LAND: 2, PAIN: 2, RAGE: 2, FLINCH: 2, STRUGGLE: 2, DROWN: 2, Z_GROWL: 2, 
	PAIN_BIG: 3, PANIC: 3, 
	SCREAM: 4, FALL: 4, AGONY: 4, 
}
const REACH =  {SCREAM: "shout", AGONY: "shout", FALL: "shout", PANIC: "shout", RAGE: "shout", PAIN_BIG: "shout"}
const VoiceEnvData =  preload("res://scripts/audio/voice_env_data.gd")
const MOOD =  {
	PAIN: DollFace.Mood.PAIN, PAIN_BIG: DollFace.Mood.PAIN, SCREAM: DollFace.Mood.PAIN, AGONY: DollFace.Mood.PAIN, FLINCH: DollFace.Mood.PAIN, 
	STRUGGLE: DollFace.Mood.PAIN, LAND: DollFace.Mood.PAIN, EFFORT: DollFace.Mood.PAIN, MOAN: DollFace.Mood.PAIN, 
	"doll_whimper": DollFace.Mood.PAIN, GURGLE: DollFace.Mood.PAIN, COUGH: DollFace.Mood.PAIN, 
	COUGH_BLOOD: DollFace.Mood.PAIN, DROWN: DollFace.Mood.PAIN, 
	"voice_retch": DollFace.Mood.PAIN, HURT_BREATH: DollFace.Mood.PAIN, 
	PANIC: DollFace.Mood.FEAR, GASP: DollFace.Mood.FEAR, BEG: DollFace.Mood.FEAR, FALL: DollFace.Mood.FEAR, 
	RAGE: DollFace.Mood.FURY, ATTACK: DollFace.Mood.FURY, Z_GROWL: DollFace.Mood.FURY, Z_ATTACK: DollFace.Mood.FURY, 
	Z_MOAN: DollFace.Mood.NONE, 
}
const GAPE =  {
	SCREAM: 1.0, AGONY: 1.0, FALL: 1.0, PANIC: 1.0, RAGE: 1.0, PAIN_BIG: 1.0, Z_GROWL: 1.0, DROWN: 1.0, 
	PAIN: 0.75, FLINCH: 0.75, STRUGGLE: 0.75, ATTACK: 0.75, "voice_retch": 0.75, GURGLE: 0.75, COUGH: 0.75, 
	COUGH_BLOOD: 0.75, Z_ATTACK: 0.75, GASP: 0.75, 
	MOAN: 0.45, "doll_whimper": 0.45, BEG: 0.45, HURT_BREATH: 0.45, EFFORT: 0.45, LAND: 0.45, Z_MOAN: 0.45, 
}
const REMOTE_NEAR =  0.4
const HUSH =  "voice__hush"

const ACHE_TAU =  0.4
const ACHE_PAIN =  0.04
const HIT_FLOOR =  0.04
const BIG_HIT =  0.3
const BRUISE_K =  5.0
const PAIN_GAP =  1.0
const SCREAM_GAP =  2.5
const QUIET_DB =  -6.0
const FALL_SPEED =  7.0
const FALL_CLEAR =  2.0
const FALL_END_SPEED =  2.0
const FALL_END_CLEAR =  0.3
const FALL_AGAIN =  1.0
const LAND_SPEED =  2.5
const LAND_STOP =  0.8
const LAND_GAP =  1.5
const LAND_AFTER_PAIN =  0.5
const EFFORT_HEALTHY =  0.4
const MOAN_FIRST =  Vector2(1.5, 3.0)
const MOAN_GAP =  Vector2(4.0, 9.0)
const MOAN_GAP_DYING =  Vector2(2.5, 6.0)
const MOAN_STILL =  1.0
const WEAK_DB =  -10.0
const WAKE_DELAY =  0.3
const COUGH_FOR =  40.0
const COUGH_FIRST =  Vector2(2.0, 5.0)
const COUGH_GAP =  Vector2(6.0, 14.0)
const COUGH_DB =  -8.0
const PANIC_DELAY =  Vector2(0.15, 0.6)
const PANIC_CALM =  0.8
const PANIC_CROWD =  0.25
const GASP_DELAY =  Vector2(0.1, 0.3)
const STARTLE_GAP =  3.0
const RAGE_DELAY =  Vector2(0.1, 0.4)
const BEG_FIRST =  Vector2(0.5, 1.2)
const BEG_GAP =  Vector2(2.5, 6.0)
const ATTACK_CHANCE =  Vector2(0.3, 0.6)
const FALLBACK_BUSY =  1.0
const ZOMBIE_PITCH =  0.82
const ZOMBIE_SAYS =  {
	MOAN: MOAN, RAGE: RAGE, PAIN_BIG: PAIN_BIG, ATTACK: ATTACK, PAIN: PAIN_BIG, SCREAM: RAGE, AGONY: RAGE, EFFORT: MOAN, 
	"doll_whimper": MOAN, FLINCH: PAIN_BIG, 
}
const ZOMBIE_OWN =  {MOAN: Z_MOAN, RAGE: Z_GROWL, ATTACK: Z_ATTACK, PAIN_BIG: Z_ATTACK}
const LIGHT_HIT =  0.1
const CLOSE_DELAY =  Vector2(0.05, 0.2)
const CLOSE_DB =  -3.0
const STRUGGLE_FIRST =  Vector2(0.4, 0.9)
const STRUGGLE_GAP =  Vector2(0.9, 2.0)
const HURT_BREATH_FIRST =  Vector2(1.0, 3.0)
const HURT_BREATH_GAP =  Vector2(3.5, 7.0)
const LUNG_GURGLE =  0.3
const DROWN_AIR =  0.15
const DROWN_GAP =  Vector2(1.0, 2.2)
const SURFACE_AIR =  0.7
const MIX =  {SCREAM: [AGONY, 0.3], PAIN: [FLINCH, 0.5], LAND: [FLINCH, 0.4], EFFORT: [STRUGGLE, 0.5], MOAN: [HURT_BREATH, 0.3]}
const FLEE_BREATH_FIRST =  Vector2(1.0, 2.5)
const FLEE_BREATH_GAP =  Vector2(2.0, 4.5)
const EVAC_BREATH_GAP =  Vector2(3.5, 7.0)
const FLEE_BREATH_DB =  -2.0
const EVAC_BREATH_DB =  -6.0
const NECK_GAP =  Vector2(0.05, 0.35)
const NECK_PAUSE =  Vector2(1.0, 2.5)
const NECK_PAUSE_CHANCE =  0.2
const NECK_LIMP_DB =  -6.0
const ZOMBIE_PAIN_DB =  -4.0
const ZOMBIE_GROAN =  Vector2(4.0, 10.0)
const ZOMBIE_GROWL =  Vector2(2.0, 4.0)
const ZOMBIE_GROWL_DB =  -5.0
const ZOMBIE_IDLE_DB =  -3.0
const ZOMBIE_ATTACK_CHANCE =  0.5
const AGONY_PRIOR =  0.2
const CUT_TAU =  0.8
const FOLLOW_CHANCE =  Vector2(0.3, 0.65)
const FOLLOW_GAP =  Vector2(0.08, 0.3)
const FOLLOW_WAIT =  1.6
const BLAST_FOLLOW =  0.6
const GROUND_CRY =  0.4
const GROUND_CRY_BLEED =  0.6
const GROUND_SCREAM =  0.35
const GROUND_CRY_DYING =  0.15
const CRY_VIGOR =  0.3

var ragdoll: Ragdoll
var ctrl: RagdollController
var npc: Npc
var body: Node3D

var _t =  0.0
var _sid =  -1
var _sid_reach =  "voice"
var _host: Node3D
var _pri =  0
var _cur =  ""
var _busy_until =  - INF

var _ache =  0.0
var _frame_hit =  0.0
var _frame_big =  false
var _frame_blast =  false
var _frame_wound =  false
var _cut =  0.0
var _frame_cut =  0.0
var _bones =  0
var _maimed =  false
var _pain_t =  - INF
var _scream_t =  - INF

var _falling =  false
var _fall_end_t =  - INF
var _fall_check =  0
var _vy_last =  0.0
var _land_t =  - INF

var _was_state =  -1
var _was_dead =  false
var _vigor_last =  1.0
var _moaning =  false
var _moan_wait =  0.0
var _wake_due =  -1.0
var _lung =  0.0
var _cough_until =  - INF
var _cough_wait =  0.0
var _due: Array = []

var _npc_seen =  false
var _flees =  0
var _shocks =  0
var _car_scares =  0
var _grabbed =  0
var _engages =  0
var _swings =  0
var _duck =  0.0
var _startle_t =  - INF
var _beg_wait =  -1.0
var zombie =  false
var prefix =  ""
var _groan_wait =  0.0
var _close =  false
var _struggle_wait =  -1.0
var _breath_wait =  -1.0
var _was_under =  false
var _drown_wait =  0.0
var _neck_wait =  -1.0


static func attach(r: Ragdoll, c: RagdollController, owner_node: Node) -> DollVoice:
	var v =  DollVoice.new()
	v.name = "Voice"
	v.ragdoll = r
	v.ctrl = c
	v.npc = owner_node as Npc
	v.body = owner_node as Node3D
	r.add_child(v)
	return v


static func of(r: Ragdoll) -> DollVoice:
	if r == null:
		return null
	return r.get_node_or_null(^"Voice") as DollVoice


func _ready() -> void :
	ragdoll.hit.connect(_on_hit)
	ragdoll.exploded.connect(_on_blast)
	if ragdoll.bleeding != null:
		ragdoll.bleeding.took.connect(_on_took)
	if ragdoll.limbs != null:
		ragdoll.limbs.maimed.connect(_on_maimed)


func say(id: String, db: float) -> bool:
	if not Net.authority() or ctrl == null or ctrl.dead or ctrl.getup_on_request:
		return false
	return _say(id, db)


func _on_hit(_part: String, _pos: Vector3, _dir: Vector3, _impulse: float) -> void :
	_ache += HIT_FLOOR
	_frame_hit = maxf(_frame_hit, HIT_FLOOR)


func _on_took(_part: String, amount: float, kind: int) -> void :
	if kind == DollBleeding.Hit.BLAST:
		_frame_big = true
		_frame_blast = true
	var a =  amount * (BRUISE_K if kind == DollBleeding.Hit.BRUISE else 1.0)
	_ache += a
	_frame_hit = maxf(_frame_hit, a)
	if kind != DollBleeding.Hit.BRUISE:
		_frame_cut += amount
		_frame_wound = true


func _on_blast(_ex: Explosion) -> void :
	_frame_big = true
	_frame_blast = true


func _on_maimed(_part: String, _kind: int) -> void :
	_maimed = true



func _physics_process(dt: float) -> void :
	if ctrl == null or not Net.authority():
		_clear_frame()
		return
	_t += dt
	_ache *= exp( - dt / ACHE_TAU)
	_cut *= exp( - dt / CUT_TAU)
	var b =  ragdoll.bleeding
	var dead =  ctrl.dead or (b != null and b.dead)
	if dead != _was_dead:
		_was_dead = dead
		if dead:
			_on_death(b)
		else:
			_revive()
	if dead:
		_clear_frame()
		_was_state = ctrl.state
		return
	if ctrl.getup_on_request:
		_clear_frame()
		_due.clear()
		_was_state = ctrl.state
		_vigor_last = ctrl.vigor
		return
	var awake =  ctrl.state != RagdollController.State.LIMP
	if awake:
		_tick_due()
		_tick_hurt()
	else:
		_due.clear()
		_clear_frame()
		_struggle_wait = -1.0
		_breath_wait = -1.0
		_bones = _bone_count()
	_tick_state(awake)
	_tick_neck(dt, awake)
	if awake:
		_tick_fall()
		_tick_land()
		_tick_moan(dt)
		_tick_cough(dt)
		_tick_struggle(dt)
		_tick_hurt_breath(dt)
		_tick_drown(dt)
		if npc != null:
			_tick_npc(dt)
	_was_state = ctrl.state
	_vigor_last = ctrl.vigor


func _clear_frame() -> void :
	_frame_hit = 0.0
	_frame_big = false
	_frame_blast = false
	_frame_wound = false
	_frame_cut = 0.0
	_maimed = false


func _vigor() -> float:
	return clampf(ctrl.vigor, 0.0, 1.0)


func _tick_hurt() -> void :
	var hit =  _frame_hit
	var big =  _frame_big or hit >= BIG_HIT
	var blast =  _frame_blast
	var wound =  _frame_wound
	var maimed =  _maimed
	var prior =  _cut
	_cut += _frame_cut
	var cut =  _frame_cut
	_clear_frame()
	var v =  _vigor()
	var bones =  _bone_count()
	var broke =  bones > _bones
	_bones = bones
	if maimed or broke:
		if _say(_agony(), 0.0):
			_scream_t = _t
			_pain_t = _t
		return
	if _crushed():
		if _t - _scream_t >= SCREAM_GAP and _say(_agony(), 0.0):
			_scream_t = _t
			_pain_t = _t
		return
	if hit <= 0.0 and not big:
		return
	var hurt =  _vigor_last < RagdollController.WOUNDED
	var down =  ctrl.state == RagdollController.State.DYNAMIC
	if not zombie and wound and cut >= LIGHT_HIT and (prior >= AGONY_PRIOR or (big and hurt)) and _t - _scream_t >= SCREAM_GAP and v >= CRY_VIGOR:
		if _say(SCREAM, _cry_db(v)):
			_scream_t = _t
			_pain_t = _t
		return
	if _t - _pain_t < PAIN_GAP:
		return
	if big or ( not zombie and wound and (hurt or down) and hit >= LIGHT_HIT):
		if _say(PAIN_BIG, _cry_db(v)):
			_pain_t = _t
			if wound or blast:
				_follow(v, BLAST_FOLLOW if blast else (FOLLOW_CHANCE.y if hurt else FOLLOW_CHANCE.x))
	elif _ache >= ACHE_PAIN:
		if _say(PAIN if hit >= LIGHT_HIT else FLINCH, lerpf(QUIET_DB, 0.0, v)):
			_pain_t = _t
			if wound and hit >= LIGHT_HIT:
				_follow(v, FOLLOW_CHANCE.x)


func _follow(v: float, chance: float) -> void :
	if zombie or v < CRY_VIGOR or randf() >= chance or _t - _scream_t < SCREAM_GAP:
		return
	_scream_t = _t
	_after(SCREAM, _cry_db(v))


func _agony() -> String:
	return AGONY if Sfx.stream(AGONY) != null else SCREAM


func _cry_db(v: float) -> float:
	return lerpf(WEAK_DB, 0.0, clampf((v - DollReach.WEAK) / (RagdollController.CRITICAL - DollReach.WEAK), 0.0, 1.0))


func _bone_count() -> int:
	var b =  ragdoll.bleeding
	return b.bone_broken.size() if b != null else 0


func _bleeding_hard() -> bool:
	var b =  ragdoll.bleeding
	if b == null:
		return false
	for w in b.wounds:
		if float(w.get("arterial", 0.0)) > 0.0:
			return true
	return false


func _crushed() -> bool:
	var c =  ragdoll.get_node_or_null(^"Crush") as DollCrush
	return c != null and not c._held.is_empty()


func _tick_state(awake: bool) -> void :
	var s =  ctrl.state
	if s != _was_state and _was_state != -1:
		if s == RagdollController.State.GETUP and awake:
			if ctrl.vigor < RagdollController.WOUNDED or randf() < EFFORT_HEALTHY:
				_say(EFFORT, lerpf(QUIET_DB, 0.0, _vigor()))
		if _was_state == RagdollController.State.LIMP and awake:
			_wake_due = _t + WAKE_DELAY
	if _wake_due >= 0.0 and _t >= _wake_due:
		_wake_due = -1.0
		if awake:
			_say(MOAN, lerpf(WEAK_DB, 0.0, _vigor()))


func _tick_fall() -> void :
	var vy =  ragdoll.body("pelvis").linear_velocity.y
	var dynamic =  ctrl.state == RagdollController.State.DYNAMIC
	if _falling:
		_fall_check += 1
		var ended =  vy > - FALL_END_SPEED or not dynamic
		if not ended and _fall_check % 3 == 0:
			ended = ctrl._lowest_part_y() - ctrl._ground_y() < FALL_END_CLEAR
		if ended:
			_falling = false
			_fall_end_t = _t
			if _cur == FALL:
				_hush()
		return
	if not dynamic or vy > - FALL_SPEED or _t - _fall_end_t < FALL_AGAIN:
		return
	if ctrl.dying or ctrl.vigor < RagdollController.CRITICAL or ragdoll.held():
		return
	if ctrl._lowest_part_y() - ctrl._ground_y() < FALL_CLEAR:
		return
	_falling = true
	_fall_check = 0
	_say(FALL, 0.0)


func _tick_land() -> void :
	var vy =  ragdoll.body("pelvis").linear_velocity.y
	var landed =  _vy_last < - LAND_SPEED and vy > - LAND_STOP and ctrl.state == RagdollController.State.DYNAMIC
	_vy_last = vy
	if not landed or _falling or ragdoll.held():
		return
	if _t - _land_t < LAND_GAP or _t - _pain_t < LAND_AFTER_PAIN:
		return
	if _say(LAND, lerpf(QUIET_DB, 0.0, _vigor())):
		_land_t = _t


func _tick_moan(dt: float) -> void :
	var hurt =  ctrl.vigor < RagdollController.WOUNDED or ctrl.dying
	var down =  ctrl.state == RagdollController.State.DYNAMIC and not _falling
	if not hurt or not down or _whimpering():
		_moaning = false
		return
	if ragdoll.body("pelvis").linear_velocity.length() > MOAN_STILL:
		return
	if not _moaning:
		_moaning = true
		_moan_wait = randf_range(MOAN_FIRST.x, MOAN_FIRST.y)
	_moan_wait -= dt
	if _moan_wait > 0.0:
		return
	var v =  _vigor()
	var gap =  MOAN_GAP_DYING if ctrl.dying else MOAN_GAP
	_moan_wait = randf_range(gap.x, gap.y) / maxf(v, 0.35)
	if v < DollReach.WEAK:
		return
	if not zombie and v >= CRY_VIGOR:
		var cry =  GROUND_CRY_DYING if ctrl.dying else (GROUND_CRY_BLEED if _bleeding_hard() else GROUND_CRY)
		if randf() < cry:
			if not ctrl.dying and randf() < GROUND_SCREAM and _t - _scream_t >= SCREAM_GAP:
				if _say(SCREAM, _cry_db(v)):
					_scream_t = _t
				return
			_say(PAIN_BIG, _cry_db(v) + (QUIET_DB if ctrl.dying else 0.0))
			return
	_say(MOAN, lerpf(WEAK_DB, 0.0, v))


func _whimpering() -> bool:
	return ctrl.injury != null and ctrl.injury._neck_t >= 0.0


func _tick_cough(dt: float) -> void :
	var b =  ragdoll.bleeding
	if b != null:
		var lung =  float(b.organ_damage.get("lung_r", 0.0)) + float(b.organ_damage.get("lung_l", 0.0))
		if lung > _lung:
			if _t >= _cough_until:
				_cough_wait = randf_range(COUGH_FIRST.x, COUGH_FIRST.y)
			_cough_until = _t + COUGH_FOR
		_lung = lung
	if _t >= _cough_until:
		return
	_cough_wait -= dt
	if _cough_wait > 0.0:
		return
	_cough_wait = randf_range(COUGH_GAP.x, COUGH_GAP.y)
	var v =  _vigor()
	if v < DollReach.WEAK:
		return
	var id =  GURGLE if randf() < LUNG_GURGLE else COUGH_BLOOD
	if Sfx.stream(id) == null:
		id = COUGH
	_say(id, lerpf(COUGH_DB, 0.0, v))


func _held() -> bool:
	if ragdoll.held():
		return true
	if body == null:
		return false
	if ZombieHold.held(body) or ChokeHold.struggling(body):
		return true
	var g =  ZombieGrapple.of(body)
	return g != null and g.victim == body


func _tick_struggle(dt: float) -> void :
	if zombie or not _held():
		_struggle_wait = -1.0
		return
	if _struggle_wait < 0.0:
		_struggle_wait = randf_range(STRUGGLE_FIRST.x, STRUGGLE_FIRST.y)
	_struggle_wait -= dt
	if _struggle_wait > 0.0:
		return
	_struggle_wait = randf_range(STRUGGLE_GAP.x, STRUGGLE_GAP.y)
	var v =  _vigor()
	if v < DollReach.WEAK:
		return
	_say(STRUGGLE, lerpf(QUIET_DB, 0.0, v))


func _tick_hurt_breath(dt: float) -> void :
	var up =  ctrl.state == RagdollController.State.ANIMATED
	if zombie or not up or ctrl.vigor >= RagdollController.WOUNDED or _whimpering():
		_breath_wait = -1.0
		return
	if _breath_wait < 0.0:
		_breath_wait = randf_range(HURT_BREATH_FIRST.x, HURT_BREATH_FIRST.y)
	_breath_wait -= dt
	if _breath_wait > 0.0:
		return
	var v =  _vigor()
	_breath_wait = randf_range(HURT_BREATH_GAP.x, HURT_BREATH_GAP.y) / maxf(v, 0.35)
	if v < DollReach.WEAK:
		return
	_say(HURT_BREATH, lerpf(WEAK_DB, 0.0, v))


func _tick_neck(dt: float, awake: bool) -> void :
	if zombie or not _neck_bleeding() or Sfx.stream(GURGLE) == null:
		_neck_wait = -1.0
		return
	if _speaking():
		_neck_wait = -1.0
		return
	if _neck_wait < 0.0:
		var gap =  NECK_PAUSE if randf() < NECK_PAUSE_CHANCE else NECK_GAP
		_neck_wait = randf_range(gap.x, gap.y)
	_neck_wait -= dt
	if _neck_wait > 0.0:
		return
	_neck_wait = -1.0
	_say(GURGLE, lerpf(WEAK_DB, 0.0, _vigor()) + (0.0 if awake else NECK_LIMP_DB))


func _tick_drown(dt: float) -> void :
	var td =  body as TrainingDummy
	var br: DollBreath = td.breath if td != null else null
	if br == null or zombie:
		_was_under = false
		return
	var under =  br.under
	if _was_under and not under and br.air < SURFACE_AIR:
		_drown_wait = randf_range(DROWN_GAP.x, DROWN_GAP.y)
		_say(DROWN, 0.0)
	_was_under = under
	if not under or (br.air > DROWN_AIR and br.asphyxia <= 0.0):
		return
	_drown_wait -= dt
	if _drown_wait > 0.0:
		return
	_drown_wait = randf_range(DROWN_GAP.x, DROWN_GAP.y)
	_say(DROWN, 0.0)


func _on_death(_b: DollBleeding) -> void :
	_hush()
	_falling = false
	_moaning = false
	_due.clear()
	_beg_wait = -1.0


func reborn() -> void :
	_revive()
	_was_dead = false
	_was_state = ctrl.state if ctrl != null else -1
	_wake_due = -1.0
	_vigor_last = 1.0
	_pain_t = - INF
	_scream_t = - INF
	_startle_t = - INF
	_land_t = - INF
	_fall_end_t = - INF
	_vy_last = 0.0
	_moan_wait = 0.0
	_beg_wait = -1.0
	_npc_seen = false


func _revive() -> void :
	_hush()
	_ache = 0.0
	_cut = 0.0
	_bones = _bone_count()
	_lung = 0.0
	_cough_until = - INF
	_moaning = false
	_falling = false
	_due.clear()
	_clear_frame()


func _later(delay: float, id: String, db: float) -> void :
	_due.append([_t + delay, id, db])


func _after(id: String, db: float) -> void :
	_due.append([_t + randf_range(FOLLOW_GAP.x, FOLLOW_GAP.y), id, db, _t + FOLLOW_WAIT])


func _tick_due() -> void :
	if _due.is_empty():
		return
	var keep: Array = []
	for d in _due:
		if d.size() > 3:
			if _t > float(d[3]):
				continue
			if _speaking():
				d[0] = _t + randf_range(FOLLOW_GAP.x, FOLLOW_GAP.y)
				keep.append(d)
				continue
		if _t < float(d[0]):
			keep.append(d)
			continue
		var id: String = d[1]
		if id == PANIC and not Sfx.spaced(PANIC, PANIC_CROWD):
			continue
		_say(id, float(d[2]))
	_due = keep


func _tick_npc(dt: float) -> void :
	var br =  npc.brain
	if br == null:
		return
	var melee: NpcMelee = br.combat.melee if br.combat != null else null
	if not _npc_seen:
		_npc_seen = true
		_flees = br.flees
		_shocks = br.shocks
		_car_scares = br.car_scares
		_grabbed = br.grabbed
		_engages = br.engages
		_swings = melee.swings if melee != null else 0
		_duck = br._duck_wait
		return
	var p =  npc.profile
	if zombie:
		_tick_zombie(dt, br, melee)
		return
	if br.flees != _flees:
		if br.flees > _flees and not br.corpse and randf() < 1.0 - (p.bravery if p != null else 0.0) * PANIC_CALM:
			_later(randf_range(PANIC_DELAY.x, PANIC_DELAY.y), PANIC, 0.0)
		_flees = br.flees
	if br.shocks != _shocks:
		if br.shocks > _shocks:
			_later(randf_range(GASP_DELAY.x, GASP_DELAY.y), GASP, 0.0)
		_shocks = br.shocks
	if br.grabbed != _grabbed:
		if br.grabbed > _grabbed:
			_say(SCREAM, 0.0)
		_grabbed = br.grabbed
	if br.car_scares != _car_scares:
		if br.car_scares > _car_scares and _t - _startle_t >= STARTLE_GAP and randf() < 0.6:
			_startle_t = _t
			_later(randf_range(GASP_DELAY.x, GASP_DELAY.y), GASP, 0.0)
		_car_scares = br.car_scares
	var duck: float = br._duck_wait
	if duck > _duck + 0.5 and _t - _startle_t >= STARTLE_GAP:
		_startle_t = _t
		_later(randf_range(GASP_DELAY.x, GASP_DELAY.y), FLINCH, 0.0)
	_duck = duck
	var close =  br.mode == NpcBrain.Mode.SURRENDER and br.yielder != null and br.yielder.close
	if close and not _close:
		_later(randf_range(CLOSE_DELAY.x, CLOSE_DELAY.y), FLINCH, CLOSE_DB)
	_close = close
	if br.engages != _engages:
		if br.engages > _engages and p != null and randf() < p.aggression * (1.0 - p.discipline):
			_later(randf_range(RAGE_DELAY.x, RAGE_DELAY.y), RAGE, 0.0)
		_engages = br.engages
	if melee != null and melee.swings != _swings:
		var keen =  p.aggression if p != null else 0.5
		if melee.swings > _swings and randf() < lerpf(ATTACK_CHANCE.x, ATTACK_CHANCE.y, keen):
			_say(ATTACK, 0.0)
		_swings = melee.swings
	var scared =  br.mode == NpcBrain.Mode.SURRENDER or br.cowering
	var evac =  br.mode == NpcBrain.Mode.EVACUATE
	if not scared and not evac and br.mode != NpcBrain.Mode.FLEE:
		_beg_wait = -1.0
		return
	if _beg_wait < 0.0:
		var first =  BEG_FIRST if scared else FLEE_BREATH_FIRST
		_beg_wait = randf_range(first.x, first.y)
	_beg_wait -= dt
	if _beg_wait <= 0.0:
		var gap =  BEG_GAP if scared else (EVAC_BREATH_GAP if evac else FLEE_BREATH_GAP)
		_beg_wait = randf_range(gap.x, gap.y)
		_say(BEG, 0.0 if scared else (EVAC_BREATH_DB if evac else FLEE_BREATH_DB))


func _tick_zombie(dt: float, br: NpcBrain, melee: NpcMelee) -> void :
	if br.engages != _engages:
		if br.engages > _engages:
			_later(randf_range(RAGE_DELAY.x, RAGE_DELAY.y), RAGE, 0.0)
			_groan_wait = randf_range(ZOMBIE_GROWL.x, ZOMBIE_GROWL.y)
		_engages = br.engages
	if melee != null and melee.swings != _swings:
		if melee.swings > _swings and randf() < ZOMBIE_ATTACK_CHANCE:
			_say(ATTACK, 0.0)
		_swings = melee.swings
	_groan_wait -= dt
	if _groan_wait > 0.0:
		return
	var fighting =  br.mode == NpcBrain.Mode.COMBAT
	var gap =  ZOMBIE_GROWL if fighting else ZOMBIE_GROAN
	_groan_wait = randf_range(gap.x, gap.y)
	if fighting:
		_say(RAGE, ZOMBIE_GROWL_DB)
	else:
		_say(MOAN, ZOMBIE_IDLE_DB)


func _speaking() -> bool:
	if _sid >= 0:
		return Sfx.playing(_host, _sid_reach, _sid)
	return _t < _busy_until


func _hush() -> void :
	if _cur != "" and Net.is_host() and ragdoll != null and ragdoll.is_inside_tree():
		NetItems.sound(ragdoll, Vector3.ZERO, HUSH, 0.0, "voice", 1.0, -1, true)
	if _sid >= 0:
		Sfx.hush(_host, _sid_reach, _sid)
	var f =  _face()
	if f != null:
		f.silence()
	_sid = -1
	_busy_until = - INF
	_pri = 0
	_cur = ""


func _say(id: String, db: float) -> bool:
	if body != null and id != STRUGGLE and id != HUSH and ChokeHold.gagged(body):
		return false
	var asked =  id
	var pitch =  1.0
	var pri =  int(PRI.get(id, 1))
	if zombie:
		if not ZOMBIE_SAYS.has(id):
			return false
		if id == PAIN or id == FLINCH:
			db += ZOMBIE_PAIN_DB
		id = ZOMBIE_SAYS[id]
		pri = int(PRI.get(id, 1))
		var own: String = ZOMBIE_OWN.get(id, "")
		if own != "" and Sfx.stream(own) != null:
			id = own
		else:
			pitch = ZOMBIE_PITCH
	elif id != GURGLE and _neck_bleeding() and Sfx.stream(GURGLE) != null:
		id = GURGLE
	elif MIX.has(id):
		var mix: Array = MIX[id]
		if randf() < float(mix[1]) and Sfx.stream(str(mix[0])) != null:
			id = str(mix[0])
	var base =  id
	if prefix != "":
		var own =  prefix + "_" + id.trim_prefix("voice_").trim_prefix("doll_")
		if Sfx.stream(own) != null:
			id = own
	if not ragdoll.is_attached("head"):
		return false
	var head =  ragdoll.body("head")
	if head == null or not head.is_inside_tree():
		return false
	if _speaking():
		if pri <= _pri:
			return false
		_hush()
	var reach: String = "voice" if base == GURGLE else (REACH.get(base, "voice") if zombie else REACH.get(base, REACH.get(asked, "voice")))
	var which =  Sfx.pick(id)
	var sid =  Sfx.play_at(head, id, db, reach, pitch, which)
	mouth(_face(), id, base, which, pitch)
	_sid = sid
	_sid_reach = reach
	_host = head
	_pri = pri
	_cur = id
	_busy_until = _t + FALLBACK_BUSY if sid < 0 else - INF
	NetItems.sound(ragdoll, head.global_position, id, db, reach, pitch, which, true)
	return true


func _face() -> DollFace:
	if ctrl == null or ctrl.avatar == null:
		return null
	return ctrl.avatar.face


func _neck_bleeding() -> bool:
	var b =  ragdoll.bleeding
	if b == null:
		return false
	for w in b.wounds:
		if str(w.part) == "neck":
			return true
	return false


static var _envs: Dictionary = {}


static func env_of(id: String, which: int) -> PackedByteArray:
	if which < 0 or Sfx.modded(id):
		return PackedByteArray()
	var key =  "%s_%02d" % [id, which + 1]
	if _envs.has(key):
		return _envs[key]
	var e =  PackedByteArray()
	if VoiceEnvData.ENV.has(key):
		e = Marshalls.base64_to_raw(str(VoiceEnvData.ENV[key]))
	_envs[key] = e
	return e


static func is_voice(id: String) -> bool:
	return id.begins_with("voice_") or GAPE.has(id)


static func mouth(face: DollFace, id: String, base: String, which: int, pitch: float) -> void :
	if face == null or which < 0:
		return
	var s =  Sfx.stream(id)
	if s == null or which >= s.streams_count:
		return
	var one =  s.get_stream(which)
	var secs =  (one.get_length() if one != null else 1.0) / maxf(pitch, 0.1)
	face.speak(env_of(id, which), float(VoiceEnvData.HZ), secs, float(GAPE.get(base, 0.7)), 
		int(MOOD.get(base, DollFace.Mood.PAIN)), pitch)


static func utter(rd: Ragdoll, id: String, db: float, reach: String, pitch =  1.0) -> void :
	if rd == null or not rd.is_attached("head"):
		return
	var head =  rd.body("head")
	if head == null or not head.is_inside_tree():
		return
	var which =  Sfx.pick(id)
	Sfx.play_at(head, id, db, reach, pitch, which)
	mouth(rd.avatar.face if rd.avatar != null else null, id, id, which, pitch)
	NetItems.sound(rd, head.global_position, id, db, reach, pitch, which, true)


static func _remote_hush(rd: Ragdoll) -> void :
	var head =  rd.body("head") if rd.is_attached("head") else null
	if head != null and head.has_meta(&"voice_sid"):
		var row: Array = head.get_meta(&"voice_sid")
		Sfx.hush(head, str(row[0]), int(row[1]))
		head.remove_meta(&"voice_sid")
	if rd.avatar != null and rd.avatar.face != null:
		rd.avatar.face.silence()


static func _base_of(id: String) -> String:
	for k: String in GAPE:
		if id.ends_with(k.trim_prefix("voice_")) and not GAPE.has(id):
			return k
	return id


static func remote(from: Node, at: Vector3, id: String, db: float, reach: String, pitch: float, which =  -1, ent =  0) -> void :
	var own: Ragdoll = null
	var e: NetEntity = Net.entities.get(ent) if ent != 0 else null
	if e != null and e.alive():
		own = Bodies.ragdoll_of(e.node)
	if id == HUSH:
		if own != null:
			_remote_hush(own)
		return
	var s =  Sfx.stream(id)
	if which < 0 or s == null or which >= s.streams_count:
		which = Sfx.pick(id)
	if own != null and own.is_attached("head"):
		var head =  own.body("head")
		if head != null and head.is_inside_tree():
			var sid =  Sfx.play_at(head, id, db, reach, pitch, which)
			if sid >= 0:
				head.set_meta(&"voice_sid", [reach, sid])
			mouth(own.avatar.face if own.avatar != null else null, id, _base_of(id), which, pitch)
			return
	Sfx.play_point(from, at, id, db, reach, pitch, which)
	if from == null or not from.is_inside_tree():
		return
	var best: Ragdoll = null
	var near =  REMOTE_NEAR
	var tree =  from.get_tree()
	for n in tree.get_nodes_in_group(ModApi.DOLLS) + tree.get_nodes_in_group(Explosion.LISTENERS):
		var rd =  Bodies.ragdoll_of(n)
		if rd == null or rd.avatar == null or not rd.is_attached("head"):
			continue
		var head =  rd.body("head")
		if head == null or not head.is_inside_tree():
			continue
		var d =  head.global_position.distance_to(at)
		if d < near:
			near = d
			best = rd
	if best != null:
		var base =  id
		for k: String in GAPE:
			if id.ends_with(k.trim_prefix("voice_")) and not GAPE.has(id):
				base = k
				break
		mouth(best.avatar.face, id, base, which, pitch)
