class_name PlayerVitals
extends Node

signal heartbeat(strength: float)
signal blast_heard(spl_db: float, kpa: float)

const MAG_PER_LIFE =  36.0
const SHOCK_PER_MAG =  1.0 / LIMB_MAG
const SHOCK_HOLD =  0.2
const SHOCK_DECAY =  2.0
const ADRENALINE_PER_MAG =  1.0 / 24.0
const ADRENALINE_DECAY =  1.0 / 40.0
const PAIN_PER_MAG =  0.5
const PAIN_FULL =  30.0
const PAIN_SETTLE =  12.0
const PAIN_FLOOR =  0.4
const PAIN_RESOLVE =  120.0
const PAIN_EASE =  0.01
const FRACTURE_PAIN =  6.0

const GCS_SPAN =  12.0
const KO_BELOW =  1.0 / GCS_SPAN
const WAKE_ABOVE =  5.0 / GCS_SPAN
const GROGGY_BELOW =  6.0 / GCS_SPAN
const CONCUSS_BELOW =  10.0 / GCS_SPAN
const MUFFLE_BELOW =  11.0 / GCS_SPAN
const RECOVER =  1.0 / 15.0
const FALL =  1.5
const KO_HOLD =  3600.0

const HEAD_PER_MAG =  0.2
const HEAD_WOUND_BRAIN =  0.03
const BUMP_HIC =  Vector2(250.0, 1500.0)
const BUMP_MAX =  0.5

const DIZZY_HEAD_SPEED =  10.0
const DIZZY_PER_SPEED =  0.04
const DIZZY_IMPACT =  4.0
const DIZZY_PER_IMPACT =  0.04
const DIZZY_RECOVER =  1.0 / 30.0
const DIZZY_BRAIN_FLOOR =  0.5
const DIZZY_AIR_BELOW =  (PlayerStamina.LOCK_BELOW + PlayerStamina.UNLOCK_ABOVE) * 0.5
const DIZZY_AIR_RATE =  0.3
const DIZZY_AIR_MAX =  0.45
const DIZZY_AIR_FADE =  0.6
const BREATH_BLUR =  0.4
const WIND_PARTS =  ["", "chestU", "chestL", "waist"]

const CONCUSSED =  Vector2(0.15, 0.4)
const CONCUSSED_FADE =  0.005
const BRAIN_SKULL =  0.3
const BRAIN_BLEED_MIN =  0.12
const LUCID =  40.0
const ICP_RATE =  0.04
const ICP_CAP =  1.25
const ICP_CLOUDS =  Vector2(0.6, 1.0)

const HURT_FROM =  0.3
const HURT_MUFFLE =  0.65

const BLOOD_CEIL =  Vector2(0.45, 0.9)
const HYPOXIA =  Vector2(0.92, 0.45)
const ASPHYXIA_DEATH =  28.0
const ASPHYXIA_KO =  8.0 / 28.0
const ASPHYXIA_RECOVER =  0.34

const HR_REST =  72.0
const HR_ADRENALINE =  108.0
const HR_BLOOD =  [[0.0, 72.0], [0.15, 95.0], [0.3, 120.0], [0.4, 140.0], [0.45, 150.0]]
const HR_DYING_FLOOR =  0.3
const HR_EASE =  1.2
const DUB_AT =  0.26

const FLASH_PER_MAG =  4.0 / MAG_PER_LIFE
const FLASH_DECAY =  4.0

const KICK_PER_MAG =  0.0045
const KICK_MAX =  0.07
const KICK_W =  14.0
const KICK_ZETA =  0.6

const SWAY_ROLL =  0.06
const SWAY_PITCH =  0.02
const SWAY_YAW =  0.025

const DRIFT_MIN =  0.08
const DRIFT_RATE =  0.16
const DRIFT_GAP =  Vector2(1.5, 6.0)
const DRIFT_LEN =  Vector2(0.6, 1.6)

const EYE_ORIGIN =  Vector3(0.064, 0.012, 0.145)
const EYE_HIT =  0.035
const EYE_NEAR =  0.07
const EYE_BLOOD_IN =  0.35
const EYE_BLOOD_OUT =  0.04
const EYE_BLOOD_RATE =  0.25
const EYE_SOCKET =  0.02
const EYE_GONE =  0.5
const EYE_POLL =  0.25

const P_REF =  2e-05
const BLAST_BRAIN =  Vector2(100.0, 400.0)
const BLAST_DIZZY =  Vector2(20.0, 150.0)
const BLAST_SHOCK =  100.0

const LIMB_MAG =  18.0

const ANALGESIA_MAX =  0.85
const ANALGESIA_ONSET =  10.0
const ANALGESIA_HOLD =  240.0
const ANALGESIA_FADE =  30.0
var player: Player
var bleeding: DollBleeding
var ctrl: RagdollController
var impacts: DollImpacts

var shock =  0.0
var adrenaline =  0.0
var pain =  0.0
var brain =  0.0
var concussed =  0.0
var icp =  0.0
var dizziness =  0.0
var winded =  0.0
var consciousness =  1.0
var heart_rate =  HR_REST
var beat =  0.0
var flash =  0.0
var hypoxia =  0.0
var asphyxia =  0.0
var choke =  0.0
var eye_damage =  Vector2.ZERO
var eye_blood =  Vector2.ZERO
var eye_lost =  Vector2.ZERO
var analgesia =  0.0

var _shock_hold =  0.0
var _hurts: Array = []
var _fracture_pain =  0.0
var _last_life =  1.0
var _last_bones =  0
var _wounds_before =  0
var _event_i =  0
var _was_out =  false
var _vitals_ko =  false
var _brain_clock =  -1.0
var _herniated =  false
var _beat_phase =  0.0
var _beat_t =  10.0
var _beat_k =  0.0
var _dub_done =  true
var _kick =  Vector2.ZERO
var _kick_v =  Vector2.ZERO
var _t =  0.0
var _eye_poll =  0.0
var _drift_wait =  3.0
var _drift_left =  0.0
var _drift_len =  1.0
var _drift_dir =  Vector2.ZERO
var _analgesic_t =  -1.0


func setup(p: Player, imp: DollImpacts) -> void :
	player = p
	bleeding = p.bleeding
	ctrl = p.ragdoll_ctrl
	impacts = imp
	bleeding.took.connect(_on_took)
	reset()


func reset() -> void :
	shock = 0.0
	adrenaline = 0.0
	pain = 0.0
	brain = 0.0
	concussed = 0.0
	icp = 0.0
	dizziness = 0.0
	winded = 0.0
	consciousness = 1.0
	heart_rate = HR_REST
	beat = 0.0
	flash = 0.0
	hypoxia = 0.0
	asphyxia = 0.0
	eye_damage = Vector2.ZERO
	eye_blood = Vector2.ZERO
	eye_lost = Vector2.ZERO
	_eye_poll = 0.0
	analgesia = 0.0
	_analgesic_t = -1.0
	_shock_hold = 0.0
	_hurts.clear()
	_fracture_pain = 0.0
	_last_life = bleeding.life if bleeding != null else 1.0
	_last_bones = bleeding.bone_broken.size() if bleeding != null else 0
	_wounds_before = bleeding.wounds.size() if bleeding != null else 0
	_event_i = impacts.events.size() if impacts != null else 0
	_was_out = false
	_vitals_ko = false
	_brain_clock = -1.0
	_herniated = false
	_kick = Vector2.ZERO
	_kick_v = Vector2.ZERO
	_drift_left = 0.0
	_drift_wait = randf_range(DRIFT_GAP.x, DRIFT_GAP.y)


func take_painkiller() -> void :
	_analgesic_t = 0.0 if _analgesic_t < 0.0 else minf(_analgesic_t, ANALGESIA_ONSET)


func felt_pain() -> float:
	return pain * (1.0 - analgesia)


func _tick_analgesia(dt: float) -> void :
	if _analgesic_t < 0.0:
		analgesia = 0.0
		return
	_analgesic_t += dt
	var end =  ANALGESIA_ONSET + ANALGESIA_HOLD
	analgesia = ANALGESIA_MAX * smoothstep(0.0, ANALGESIA_ONSET, _analgesic_t) * (1.0 - smoothstep(end, end + ANALGESIA_FADE, _analgesic_t))
	if _analgesic_t > end + ANALGESIA_FADE:
		_analgesic_t = -1.0
		analgesia = 0.0


func brain_level() -> float:
	return clampf(maxf(maxf(brain, icp), concussed), 0.0, 1.0)


func concussion() -> float:
	var c =  maxf(brain_level(), clampf((CONCUSS_BELOW - consciousness) / CONCUSS_BELOW, 0.0, 1.0))
	return clampf(maxf(c, shock), 0.0, 1.0)


func knockout() -> float:
	if bleeding == null:
		return 0.0
	if bleeding.dead or (ctrl != null and ctrl.unconscious()):
		return 1.0
	return clampf(1.0 - smoothstep(KO_BELOW, GROGGY_BELOW, consciousness), 0.0, 1.0)


func dying() -> float:
	if bleeding == null:
		return 0.0
	if bleeding.dead:
		return 1.0
	return bleeding.dying_share()


func breath_blur() -> float:
	if player == null or bleeding == null or bleeding.dead:
		return 0.0
	return player.stamina.breathless() * BREATH_BLUR


func muffle() -> float:
	if knockout() >= 1.0:
		return 1.0
	return maxf(clampf((MUFFLE_BELOW - consciousness) / MUFFLE_BELOW, 0.0, 1.0), hurt_muffle())


func hurt() -> float:
	if bleeding == null:
		return 0.0
	if bleeding.dead:
		return 1.0
	return clampf(maxf(1.0 - bleeding.life, bleeding.lost_fraction() / DollBleeding.LETHAL_LOSS), 0.0, 1.0)


func hurt_muffle() -> float:
	return HURT_MUFFLE * clampf((hurt() - HURT_FROM) / (1.0 - HURT_FROM), 0.0, 1.0)


func pulse() -> float:
	if bleeding == null or bleeding.dead:
		return 0.0
	var k =  clampf((heart_rate - 95.0) / 55.0, 0.0, 1.0) * 0.7
	k = maxf(k, clampf((0.7 - consciousness) / 0.7, 0.0, 1.0) * 0.8)
	k = maxf(k, hypoxia * 0.8)
	return beat * k


func beat_audible() -> float:
	if bleeding == null or bleeding.dead:
		return 0.0
	var k =  clampf((heart_rate - 100.0) / 50.0, 0.0, 1.0) * 0.6
	k = maxf(k, clampf((0.75 - consciousness) / 0.75, 0.0, 1.0))
	k = maxf(k, hypoxia)
	k = maxf(k, dying() * 0.9)
	return clampf(k, 0.0, 1.0)


func view_pitch() -> float:
	return _kick.x + sin(_t * 0.71 + 1.3) * SWAY_PITCH * _sway()


func view_yaw() -> float:
	return _kick.y + sin(_t * 0.53 + 0.4) * SWAY_YAW * _sway()


func view_roll() -> float:
	return (sin(_t * 0.37) * 0.7 + sin(_t * 0.91 + 2.0) * 0.3) * SWAY_ROLL * _sway()


func _sway() -> float:
	if not GameSettings.fx_on("dizziness"):
		return 0.0
	return dizzy_level() * GameSettings.fx_strength


func dizzy_level() -> float:
	return maxf(dizziness, winded)


func aim_drift(dt: float) -> Vector2:
	if not GameSettings.fx_on("aim_sway", false) or bleeding == null or bleeding.dead:
		return Vector2.ZERO
	var k =  maxf(dizzy_level(), brain_level() * DIZZY_BRAIN_FLOOR)
	if k < DRIFT_MIN:
		_drift_left = 0.0
		return Vector2.ZERO
	if _drift_left > 0.0:
		_drift_left -= dt
		var env =  sin(clampf(1.0 - _drift_left / _drift_len, 0.0, 1.0) * PI)
		return _drift_dir * DRIFT_RATE * k * dt * env * 1.6
	_drift_wait -= dt * (0.5 + k)
	if _drift_wait <= 0.0:
		_drift_wait = randf_range(DRIFT_GAP.x, DRIFT_GAP.y)
		_drift_len = randf_range(DRIFT_LEN.x, DRIFT_LEN.y)
		_drift_left = _drift_len
		var a =  randf() * TAU
		_drift_dir = Vector2(sin(a) * 0.45, cos(a)).normalized()
	return Vector2.ZERO


func on_blast(ex: Explosion, ear: Vector3) -> void :
	if bleeding == null or bleeding.dead or bleeding.immortal:
		return
	var kpa =  blast_kpa(ex, ear)
	if kpa <= 0.0:
		return
	var spl =  20.0 * log(kpa * 1000.0 / P_REF) / log(10.0)
	blast_heard.emit(spl, kpa)
	brain = minf(1.0, brain + clampf((kpa - BLAST_BRAIN.x) / BLAST_BRAIN.y, 0.0, 0.5))
	dizziness = minf(1.0, dizziness + clampf((kpa - BLAST_DIZZY.x) / BLAST_DIZZY.y, 0.0, 0.6))
	shock = minf(1.0, shock + clampf(kpa / BLAST_SHOCK, 0.0, 1.0) * 0.5)
	_shock_hold = SHOCK_HOLD
	_kick_v += Vector2(-1.0, randf_range(-0.6, 0.6)) * clampf(kpa / 60.0, 0.0, 1.0) * 1.2


func blast_kpa(ex: Explosion, ear: Vector3) -> float:
	var kpa =  ex.pressure_at(ear)
	if kpa > 0.0 and player != null:
		kpa *= float(ex.cover(player).k)
	return kpa


func _physics_process(dt: float) -> void :
	if bleeding == null:
		return
	_t += dt
	if bleeding.immortal and not bleeding.dead:
		reset()
		return
	if bleeding.life > _last_life + 1e-06:
		reset()
	_last_life = bleeding.life
	_read_bones()
	_read_events()
	_tick_pain(dt)
	_tick_analgesia(dt)
	_tick_brain(dt)
	_tick_dizziness(dt)
	_tick_asphyxia(dt)
	_tick_consciousness(dt)
	_tick_heart(dt)
	_tick_eyes(dt)
	_tick_kick(dt)
	adrenaline = maxf(0.0, adrenaline - ADRENALINE_DECAY * dt)
	if _shock_hold > 0.0:
		_shock_hold -= dt
	else:
		shock = maxf(0.0, shock - SHOCK_DECAY * dt)
	flash = maxf(0.0, flash - FLASH_DECAY * dt)
	var pk =  bleeding.pressure_k()
	hypoxia = clampf((HYPOXIA.x - pk) / (HYPOXIA.x - HYPOXIA.y), 0.0, 1.0)
	hypoxia = maxf(hypoxia, smoothstep(0.0, ASPHYXIA_KO, asphyxia))
	if bleeding.dead:
		hypoxia = 1.0


func _read_bones() -> void :
	var bones =  bleeding.bone_broken.size()
	if bones > _last_bones:
		_fracture_pain += FRACTURE_PAIN * float(bones - _last_bones)
	_last_bones = bones
	_wounds_before = bleeding.wounds.size()


func _on_took(part: String, amount: float, kind: int) -> void :
	if bleeding.dead or amount <= 0.0:
		return
	var m =  amount * MAG_PER_LIFE
	_hurt(m, kind == DollBleeding.Hit.WOUND)
	if part in WIND_PARTS and player != null:
		player.stamina.wind(m)
	if part == "head" and kind == DollBleeding.Hit.WOUND:
		consciousness = maxf(0.0, consciousness - HEAD_PER_MAG * m)
		brain = minf(1.0, brain + HEAD_WOUND_BRAIN * m)
		_check_eyes.call_deferred(_wounds_before)


func limb_lost() -> void :
	if bleeding != null and not bleeding.dead:
		_hurt(LIMB_MAG, true)


func _hurt(m: float, open: bool) -> void :
	shock = minf(1.0, shock + SHOCK_PER_MAG * m)
	_shock_hold = SHOCK_HOLD
	adrenaline = minf(1.0, adrenaline + ADRENALINE_PER_MAG * m)
	flash = minf(1.0, flash + FLASH_PER_MAG * m)
	_hurts.append({"p": PAIN_PER_MAG * m, "age": 0.0, "resolves": not open})
	var k =  minf(KICK_MAX, KICK_PER_MAG * m)
	var a =  randf_range(-0.9, 0.9)
	_kick_v += Vector2( - cos(a), sin(a)) * k * KICK_W


func _read_events() -> void :
	if impacts == null:
		return
	var ev =  impacts.events
	if _event_i > ev.size():
		_event_i = 0
	while _event_i < ev.size():
		var e: Array = ev[_event_i]
		_event_i += 1
		if e.size() < 3 or str(e[1]) != "head":
			continue
		var dv =  float(e[2])
		match str(e[0]):
			"hit":
				var hic =  DollImpacts.head_hic(dv, impacts.head_stop)
				var k =  clampf((hic - BUMP_HIC.x) / (BUMP_HIC.y - BUMP_HIC.x), 0.0, 1.0)
				consciousness = maxf(consciousness - BUMP_MAX * k, minf(consciousness, WAKE_ABOVE))
				dizziness = minf(1.0, dizziness + DIZZY_PER_IMPACT * maxf(0.0, dv - DIZZY_IMPACT))
			"concussion":
				var hic =  DollImpacts.head_hic(dv, impacts.head_stop)
				var k =  clampf((hic - DollImpacts.KNOCK_OUT_HIC.x)
					/ (DollImpacts.KNOCK_OUT_HIC.y - DollImpacts.KNOCK_OUT_HIC.x), 0.0, 1.0)
				concussed = minf(1.0, concussed + lerpf(CONCUSSED.x, CONCUSSED.y, k))
			"skull":
				brain = minf(1.0, brain + BRAIN_SKULL)
			"brain":
				brain = 1.0
			"laceration":
				pass


func _tick_pain(dt: float) -> void :
	var burden =  _fracture_pain
	var keep: Array = []
	for h in _hurts:
		h.age += dt
		var p: float = h.p
		var age: float = h.age
		var v =  lerpf(p, p * PAIN_FLOOR, clampf(age / PAIN_SETTLE, 0.0, 1.0))
		if h.resolves and age > PAIN_SETTLE:
			v *= 1.0 - clampf((age - PAIN_SETTLE) / PAIN_RESOLVE, 0.0, 1.0)
			if age > PAIN_SETTLE + PAIN_RESOLVE:
				continue
		burden += v
		keep.append(h)
	_hurts = keep
	var target =  clampf(burden / PAIN_FULL, 0.0, 1.0)
	if target >= pain:
		pain = target
	else:
		pain = maxf(target, pain - PAIN_EASE * dt)


func _tick_brain(dt: float) -> void :
	concussed = maxf(0.0, concussed - CONCUSSED_FADE * dt)
	if brain < BRAIN_BLEED_MIN or bleeding.dead:
		return
	if _brain_clock < 0.0:
		_brain_clock = 0.0
	_brain_clock += dt
	if _brain_clock < LUCID:
		return
	icp = minf(ICP_CAP * brain, icp + ICP_RATE * brain * dt)
	if icp >= 1.0 and not _herniated and not bleeding.dying:
		_herniated = true
		bleeding.brain_injury(0.0)


func _tick_dizziness(dt: float) -> void :
	var head =  player.ragdoll.body("head") if player != null and player.ragdoll != null else null
	if head != null and player.is_down():
		var v =  (head as RigidBody3D).linear_velocity
		var over =  v.length() - DIZZY_HEAD_SPEED
		if over > 0.0:
			dizziness = minf(1.0, dizziness + DIZZY_PER_SPEED * over * dt)
	var floor_k =  DIZZY_BRAIN_FLOOR * brain_level()
	dizziness = maxf(floor_k, dizziness - DIZZY_RECOVER * dt)
	var air =  player.stamina.air if player != null else 1.0
	var want =  DIZZY_AIR_MAX * clampf((DIZZY_AIR_BELOW - air) / DIZZY_AIR_BELOW, 0.0, 1.0)
	winded = move_toward(winded, want, (DIZZY_AIR_RATE if want > winded else DIZZY_AIR_FADE) * dt)
	if bleeding.dead:
		dizziness = 0.0
		winded = 0.0


func _tick_asphyxia(dt: float) -> void :
	var sw: PlayerSwim = player.swim_ctrl if player != null else null
	var out =  sw != null and sw.under and player.stamina.air <= 0.0 and not player.endless()
	if choke > 0.0 and not bleeding.dead:
		asphyxia = minf(1.0, asphyxia + dt * choke / ASPHYXIA_DEATH)
	elif out and not bleeding.dead:
		asphyxia = minf(1.0, asphyxia + dt / ASPHYXIA_DEATH)
		if asphyxia >= 1.0:
			bleeding.die(DollBleeding.Death.DROWN)
	else:
		asphyxia = maxf(0.0, asphyxia - ASPHYXIA_RECOVER * dt)


func _ceiling() -> float:
	var c =  smoothstep(BLOOD_CEIL.x, BLOOD_CEIL.y, bleeding.pressure_k())
	c = minf(c, 1.0 - felt_pain() * (1.0 - adrenaline))
	c = minf(c, 1.0 - smoothstep(ICP_CLOUDS.x, ICP_CLOUDS.y, icp))
	if bleeding.dying:
		c = minf(c, DollBleeding._curve(DollBleeding.DYING_VIGOR, bleeding.dying_share()))
	c = minf(c, 1.0 - smoothstep(ASPHYXIA_KO * 0.55, ASPHYXIA_KO, asphyxia))
	return clampf(c, 0.0, 1.0)


func _tick_consciousness(dt: float) -> void :
	if bleeding.dead:
		consciousness = 0.0
		_vitals_ko = false
		return
	var out =  ctrl != null and ctrl.unconscious()
	if out and not _was_out and not _vitals_ko:
		consciousness = minf(consciousness, WAKE_ABOVE)
	if not out and _was_out:
		consciousness = maxf(consciousness, WAKE_ABOVE)
	_was_out = out
	var target =  _ceiling()
	if consciousness > target:
		consciousness = move_toward(consciousness, target, FALL * dt)
	else:
		consciousness = move_toward(consciousness, target, RECOVER * dt)
	if ctrl == null or bleeding.dying or ChokeHold.choked(player):
		return
	if not out and consciousness <= KO_BELOW:
		_vitals_ko = true
		ctrl.knock_out(KO_HOLD)
		_was_out = true
	elif out and _vitals_ko and consciousness >= WAKE_ABOVE:
		_vitals_ko = false
		ctrl.end_knock_out()
	elif not out:
		_vitals_ko = false


func _tick_heart(dt: float) -> void :
	if bleeding.dead:
		heart_rate = 0.0
		beat = 0.0
		return
	var want =  maxf(HR_REST + HR_ADRENALINE * adrenaline, 
		DollBleeding._curve(HR_BLOOD, bleeding.lost_fraction()))
	var strength =  1.0
	if bleeding.dying:
		var s =  bleeding.dying_share()
		want *= lerpf(1.0, HR_DYING_FLOOR, s)
		strength = 1.0 - s * 0.8
	heart_rate = lerpf(heart_rate, want, 1.0 - exp( - HR_EASE * dt))
	_beat_phase += heart_rate / 60.0 * dt
	_beat_t += dt
	if _beat_phase >= 1.0:
		_beat_phase -= 1.0
		_beat_t = 0.0
		_beat_k = strength
		_dub_done = false
		heartbeat.emit(strength)
	var lub =  exp( - _beat_t / 0.09)
	var dub =  exp( - maxf(0.0, _beat_t - DUB_AT) / 0.08) * 0.55 if _beat_t >= DUB_AT else 0.0
	beat = clampf((lub + dub) * _beat_k, 0.0, 1.0)


func _check_eyes(from: int) -> void :
	var head =  player.ragdoll.body("head") if player != null else null
	if head == null:
		return
	for i in range(from, bleeding.wounds.size()):
		var w: Dictionary = bleeding.wounds[i]
		if str(w.get("part", "")) != "head":
			continue
		var at: Vector3 = w.get("local", Vector3.ZERO)
		for side in 2:
			var eye =  Vector3(EYE_ORIGIN.x * (1.0 if side == 0 else -1.0), EYE_ORIGIN.y, EYE_ORIGIN.z)
			var d =  at.distance_to(eye)
			if d <= EYE_HIT:
				eye_damage[side] = 1.0
			elif d <= EYE_NEAR:
				eye_damage[side] = maxf(eye_damage[side], lerpf(0.6, 0.2, (d - EYE_HIT) / (EYE_NEAR - EYE_HIT)))


func eye_hurt() -> Vector2:
	if bleeding == null:
		return eye_damage
	return Vector2(maxf(eye_damage.x, 1.0 - bleeding.organ_health("eye_l")), 
		maxf(eye_damage.y, 1.0 - bleeding.organ_health("eye_r")))


func _check_lost() -> void :
	if player == null or player.ragdoll == null or bleeding == null:
		return
	var gore =  DollGore.of(player.ragdoll.body("head"))
	var block: DollVoxels = gore.blocks.get("head") if gore != null else null
	for side in 2:
		if eye_lost[side] >= 1.0:
			continue
		if bleeding.organ_health("eye_l" if side == 0 else "eye_r") <= 0.0 or _socket_empty(block, side):
			eye_lost[side] = 1.0


func _socket_empty(block: DollVoxels, side: int) -> bool:
	if block == null or not block.cut():
		return false
	var c =  Vector3(EYE_ORIGIN.x * (1.0 if side == 0 else -1.0), EYE_ORIGIN.y, EYE_ORIGIN.z - EYE_SOCKET * 1.25) - block.offset
	var half =  block.size * 0.5
	var lo =  Vector3i(floori((c.x - EYE_SOCKET + half.x) / block.vox.x), floori((c.y - EYE_SOCKET + half.y) / block.vox.y), 
		floori((c.z - EYE_SOCKET + half.z) / block.vox.z))
	var hi =  Vector3i(ceili((c.x + EYE_SOCKET + half.x) / block.vox.x), ceili((c.y + EYE_SOCKET + half.y) / block.vox.y), 
		ceili((c.z + EYE_SOCKET + half.z) / block.vox.z))
	var n =  0
	var gone =  0
	for i in range(maxi(lo.x, 0), mini(hi.x, block.dims.x - 1) + 1):
		for j in range(maxi(lo.y, 0), mini(hi.y, block.dims.y - 1) + 1):
			for k in range(maxi(lo.z, 0), mini(hi.z, block.dims.z - 1) + 1):
				if block.centre(i, j, k).distance_to(c) > EYE_SOCKET:
					continue
				n += 1
				if not block.at(i, j, k):
					gone += 1
	return n > 0 and float(gone) / float(n) >= EYE_GONE


func _tick_eyes(dt: float) -> void :
	_eye_poll -= dt
	if _eye_poll <= 0.0:
		_eye_poll = EYE_POLL
		_check_lost()
	var want =  Vector2.ZERO
	if not bleeding.dead and player != null and not player.is_down():
		for w in bleeding.wounds:
			var wd: Dictionary = w
			if str(wd.get("part", "")) != "head":
				continue
			var at: Vector3 = wd.get("local", Vector3.ZERO)
			if at.z < 0.05 or at.y < EYE_ORIGIN.y:
				continue
			var rate =  float(wd.get("rate", 0.0))
			if rate <= 0.0:
				continue
			var k =  clampf(rate * EYE_BLOOD_RATE, 0.0, 1.0)
			if at.x > -0.02:
				want.x = maxf(want.x, k)
			if at.x < 0.02:
				want.y = maxf(want.y, k)
	for side in 2:
		if want[side] > eye_blood[side]:
			eye_blood[side] = move_toward(eye_blood[side], want[side], EYE_BLOOD_IN * dt)
		else:
			eye_blood[side] = move_toward(eye_blood[side], want[side], EYE_BLOOD_OUT * dt)


func _tick_kick(dt: float) -> void :
	var acc =  - _kick * KICK_W * KICK_W - _kick_v * 2.0 * KICK_ZETA * KICK_W
	_kick_v += acc * dt
	_kick += _kick_v * dt
