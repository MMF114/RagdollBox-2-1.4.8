class_name NpcMelee
extends RefCounted

enum Phase{CLOSE, FIGHT, RECOVER, FINISH}
enum Recover{BACK, CIRCLE, HOLD}
enum Foot{APPROACH, PROBE, ENTER, EXCHANGE, EXIT, COVER}
enum Style{PRESSURE, OUTBOX, COUNTER, WILD}

const RUN_BEYOND =  5.0
const DIRECT_WITHIN =  6.0
const APPROACH =  Vector2(0.7, 2.3)
const BRAKE =  2.2
const DRIFT =  0.7
const BACK_SPEED =  1.4
const CIRCLE_SPEED =  1.0
const TOO_CLOSE =  0.55
const PROBE_EVERY =  1.0 / 20.0
const PROBE_RADIUS =  0.1
const PROBE_MARGIN =  0.05
const FACE_CONE =  deg_to_rad(30.0)
const RECOVER_TIME =  Vector2(0.15, 0.55)
const CHAIN_ON =  Vector2(0.6, 0.95)
const CHAIN_FADE =  0.08
const COMFORT =  0.1
const STUN_TIME =  0.3
const NOTICE_WINDOW =  0.14
const REACT =  Vector2(0.2, 0.08)
const EARLY_GUARD =  0.3
const DEFEND_CHANCE =  Vector2(0.35, 0.9)
const BLOCK_HOLD =  Vector2(0.35, 0.6)
const GUARD_UP =  1.6
const GUARD_NEAR =  0.9
const READ_MARGIN =  0.4
const GUARD_RISE =  0.15
const HOLD_PAST =  Vector2(0.2, 0.35)
const EARLY_LEAD =  Vector2(0.6, 0.32)
const PERFECT_TRY =  0.8
const PERFECT_LEAD =  Vector2(0.18, 0.29)
const TIMING_ERR =  Vector2(0.12, 0.03)
const RISK_DODGE =  0.9
const CHARGE_HOLD =  1.2
const BLOCK_COUNTER =  1.5
const BRACE =  Vector2(0.1, 0.8)
const BRACE_STYLE =  [0.6, 0.8, 1.0, 0.3]
const BRACE_HOLD =  Vector2(0.6, 1.0)
const BRACE_MARGIN =  0.25
const FLINCH_GUARD =  Vector2(0.5, 0.9)
const FLINCH_OUT =  [0.3, 0.75, 0.5, 0.15]
const RECOVER_COVER =  [0.7, 0.95, 0.85, 0.5]
const RECOVER_COVER_TIME =  Vector2(1.2, 2.2)
const COVER_OUT =  0.8
const DODGE_TIME =  0.3
const DODGE_SPEED =  3.2
const ENEMY_REACH =  1.3
const HEAVY_CHANCE =  Vector2(0.12, 0.35)
const HEAVY_HOLD =  Vector2(0.45, 1.15)
const WEAPON_BLOCK =  0.65
const WAIT_RING =  2.3
const WAIT_SPEED =  1.6
const SPACE =  0.9
const SPACE_PUSH =  1.2
const STALL_SPEED =  0.25
const STALL_TIME =  0.6
const DETOUR_TIME =  2.0
const FINISH_PARTS =  ["chestU", "chestL", "waist", "head", "pelvis"]
const FINISH_GAP =  Vector2(0.15, 0.45)
const FINISH_PITCH =  deg_to_rad(-80.0)
const SQUAT_REACH =  [0.64, 0.72]
const ZOMBIE_KNEEL_REACH =  [0.92, 1.0]
const SQUAT_KNEES =  0.22
const SQUAT_HEELS =  0.42
const SQUAT_WIDTH =  0.4
const SQUAT_EYE =  1.36
const SPOT_DIRS =  16
const SPOT_SNAP =  0.12
const SPOT_EVERY =  0.6
const SPOT_DRIFT =  0.25
const SPOT_ARRIVE =  0.12
const SPOT_FINAL =  0.6
const GUARD_BACK_OFF =  0.3

static var spot_fast =  true
const ZOMBIE_STUN =  0.12
const ZOMBIE_BITE_GAP =  Vector2(0.9, 1.6)
const MAUL_GAP =  Vector2(0.05, 0.5)
const RISING_GAP =  0.65
const RISING_REACH =  0.12
const UP_HOLD =  1.0
const HOLD_BITE_GAP =  Vector2(1.2, 2.0)
const ZOMBIE_RECOVER =  Vector2(0.12, 0.3)
const ZOMBIE_RUN_GAP =  1.5
const ZOMBIE_RUN_AT =  1.6
const ZOMBIE_BRAKE =  3.2
const ZOMBIE_FOLLOW =  4.0
const ZOMBIE_FINAL =  4.0
const STYLE_NAMES =  ["压迫", "游走", "反击", "乱打"]
const TEMPO =  [Vector2(0.2, 0.55), Vector2(0.5, 1.2), Vector2(0.6, 1.4), Vector2(0.1, 0.35)]
const COMBO =  [Vector2i(2, 4), Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 5)]
const STAY =  [0.45, 0.2, 0.35, 0.5]
const EDGE =  [0.2, 0.45, 0.35, 0.15]
const FACE_LEAD =  0.25
const AIM_LEAD =  0.12
const RETREAT =  0.9
const RETREAT_PRESS =  3.0
const BEAT =  [Vector2(0.3, 0.7), Vector2(0.35, 0.8), Vector2(0.45, 1.0), Vector2(0.2, 0.55)]
const LATERAL =  [0.45, 0.8, 0.6, 0.5]
const DEFEND =  [0.9, 1.1, 1.35, 0.55]
const COUNTER =  [0.4, 0.5, 0.85, 0.25]
const PRESS_ON =  [0.85, 0.55, 0.7, 0.9]
const COVER_UP =  [0.35, 0.8, 0.6, 0.25]
const RUN_AT =  [3.0, 4.5, 4.0, 2.5]
const ENTER_SPEED =  Vector2(3.2, 4.8)
const ENTER_SIDE =  0.45
const ENTER_MAX =  0.9
const EXIT_BACK =  Vector2(2.6, 3.6)
const EXIT_SIDE =  Vector2(0.6, 1.6)
const EXIT_MAX =  0.65
const EXIT_STUCK =  0.3
const SWAY =  Vector2(-0.25, 0.2)
const SPRING =  2.5
const PROBE_SPEED =  2.4
const STEP_LAT =  Vector2(0.7, 1.3)
const FLIP =  0.4
const FEINT =  0.15
const FEINT_IN =  0.55
const FEINT_TIME =  0.22
const PROBE_MAX =  2.0
const PROBE_FAR =  2.2
const GUARD_WAIT =  Vector2(0.3, 0.8)
const IDLE_MAX =  0.8
const ARC =  deg_to_rad(28.0)
const ARC_SPAN =  3.0
const RUN_STEP =  0.85
const COVER_HITS =  2
const COVER_WINDOW =  1.2
const COVER_TIME =  Vector2(0.6, 1.1)
const COVER_BACK =  2.2
const COVER_SIDE =  1.2
const PRESS_TIME =  1.5
const COUNTER_WINDOW =  0.5
const STAY_GAP =  Vector2(0.12, 0.4)
const TRADE_DRIFT =  [0.45, 0.7, 0.55, 0.3]
const DODGE_SIDE =  [0.8, 0.5, 0.8, 0.8]
const SLIDE_STUCK =  0.4
const SLIDE_MIN =  0.15
const RING_LEAD =  0.35
const RING_SWAY =  0.4
const RING_BEAT =  Vector2(0.6, 1.4)
const RING_FLIP =  0.15
const RING_BEHIND =  0.5
const RUSH =  0.12
const RUSH_RING =  1.6
const RUSH_TIME =  0.4
const STOMP_PICK =  [0.6, 0.35, 0.35, 0.7]
const STOMP_PARTS =  ["chestU", "chestL", "waist", "pelvis", "head"]
const STOMP_HEAD =  [0.35, 0.2, 0.25, 0.45]
const STOMP_GAP =  Vector2(0.1, 0.45)
const FINISH_SLOTS =  4
const STOMP_MOVING =  0.6
const STOMP_ON =  0.06
const STOMP_LOW =  0.55
const STAGGER_CHEST =  0.8
const GUN_CONE =  deg_to_rad(16.0)
const ZIG_RANGE =  28.0
const ZIG_NEAR =  2.6
const ZIG_ANGLE =  Vector2(deg_to_rad(30.0), deg_to_rad(55.0))
const ZIG_LEG =  Vector2(0.35, 0.75)
const ZIG_KEEP =  0.2
const ZIG_SLOW =  8.0
const FAR_BEAT =  [0.35, 0.3, 0.3, 0.4]
const FAR_SWAY =  Vector2(0.6, 1.5)
const SIDE_BURST =  Vector2(2.6, 3.8)
const SIDE_BURST_TIME =  Vector2(0.18, 0.32)
const PIVOT =  [0.45, 0.5, 0.4, 0.35]
const PIVOT_SPEED =  Vector2(2.6, 3.6)
const PIVOT_TIME =  Vector2(0.18, 0.3)
const PIVOT_BACK =  Vector2(-0.6, 0.3)
const WHIFF =  [0.6, 0.7, 0.9, 0.5]
const BAIT =  [0.15, 0.45, 0.4, 0.1]
const BAIT_CLOSING =  1.5
const BAIT_SPEED =  3.0
const BAIT_TIME =  Vector2(0.25, 0.4)
const BAIT_WAIT =  0.15
const BURST_STUCK =  0.12
const BURST_STUCK_SPEED =  0.5
const GUN_DRIFT =  Vector2(1.4, 2.4)
const GUN_FLIP =  Vector2(0.35, 0.8)
const ENTER_ANGLE =  Vector2(0.3, 1.6)
const ENTER_ANGLED =  0.35
const LUNGE_RUN =  4.0
const SWING_DRIFT =  [0.8, 1.0, 0.7, 0.7]
const COMBO_FLIP =  0.4
const EXIT_OUT =  Vector2(0.5, 1.2)
const LUNGE_K =  2.5
const LUNGE_MIN =  1.2
const ZIG_K =  1.1
const ZIG_MIN =  2.5
const PART_RADIUS =  {"pelvis": 0.17, "waist": 0.16, "chestL": 0.19, "chestU": 0.21, "head": 0.14, "neck": 0.07, 
	"thighL": 0.1, "thighR": 0.1, "shinL": 0.08, "shinR": 0.08, "footL": 0.08, "footR": 0.08, 
	"uarmL": 0.06, "uarmR": 0.06, "farmL": 0.06, "farmR": 0.06, "handL": 0.05, "handR": 0.05}

var combat: NpcCombat
var npc: Npc
var phase =  Phase.CLOSE
var swings =  0

var _combo =  0
var _chained =  -1
var _press =  false
var _was_swinging =  false
var _cd =  0.0
var _recover =  Recover.HOLD
var _recover_t =  0.0
var _circle =  1.0
var _stun =  0.0
var _block =  0.0
var _block_at =  -1.0
var _dodge =  0.0
var _hold_t =  0.0
var _hold_started =  false
var _seen_serial =  -1
var _seen_item: FPItem = null
var _in_reach =  false
var _rising =  false
var _up_t =  9.0
var _probe_t =  0.0
var _clock =  0.0
var _part =  ""
var _part_at =  Vector3.INF
var _spot =  Vector3.INF
var _spot_t =  0.0
var _misses =  0
var _finish_target: Node3D = null
var _stall_t =  0.0
var _detour_t =  0.0
var style =  Style.PRESSURE
var foot =  Foot.APPROACH
var entries =  0
var exits =  0
var feints =  0
var covers =  0
var presses =  0
var counters =  0
var _styled =  false
var _side =  1.0
var _foot_t =  0.0
var _wait_t =  0.0
var _beat_t =  0.0
var _sway =  0.0
var _lat =  0.0
var _feint_t =  0.0
var _combo_n =  1
var _combo_done =  false
var _idle_t =  0.0
var _enter_v =  2.4
var _exit_v =  Vector2(1.5, 0.8)
var _cover_len =  0.8
var _press_t =  0.0
var _counter_t =  0.0
var _was_open =  false
var _guard_seen =  false
var _slide_t =  0.0
var _hits: Array[float] = []
var _ring_t =  0.0
var _ring_sway =  0.0
var _rush_t =  0.0
var _stomp_on =  false
var _stomp_rolled =  false
var _stomp_yaw =  0.0
var _carry =  Vector2.ZERO
var _zig_t =  0.0
var _zig_a =  0.0
var _was_threat =  false
var _burst_t =  0.0
var _burst_v =  Vector2.ZERO
var _burst_age =  0.0
var _lat_t =  0.0
var _foe_was_swinging =  false
var _was_closing =  false
var _gun_flip =  0.0
var _gun_drift =  1.8
var _enter_side =  0.45
var _exit_len =  0.5
var _exit_to =  1.5
var zigs =  0
var whiffs =  0
var baits =  0
var pivots =  0
var bursts =  0
var flinch_outs =  0
var reads =  0
var read_blocks =  0
var read_dodges =  0
var blocked_hits =  0
var perfect_hits =  0
var _flinch_t =  0.0
var _block_len =  0.0
var _dodge_back =  false
var _block_seen =  -1.0
var _brace_t =  0.0
var _foe_near =  false
var braces =  0
var _downs_seen =  -1
var recover_covers =  0


const CLOSE_IN =  0.62
const TOO_NEAR =  0.32
const CLOSE_KEEP =  0.35
const CLOSE_STUCK_REACH =  0.45
const CLOSE_STUCK_SPEED =  0.2
const CLOSE_STUCK_TIME =  0.4
const BACK_OFF_SPEED =  1.0
const FINISH_WATCH =  1.5
const CLOSE_OK =  0.8
const CROUCH_WALK_RANGE =  1.0
const CROUCH_WALK_CONE =  deg_to_rad(40.0)
const NEAR_STEP =  1.6
const NEAR_RUN =  1.5
const NEAR_DIRECT =  3.0
const SQUAT_TRY =  0.5
const SHUFFLE_AFTER =  0.9
const SHUFFLE_TIME =  0.35
const SHUFFLE_SPEED =  1.0
const NEAR_TAKEN =  0.7
const NEAR_TAKEN_COST =  1.0
const FINISH_FACE =  deg_to_rad(20.0)
const STOMP_WAIT =  0.6
const STOMP_FACING =  deg_to_rad(25.0)
const TRY_PARTS =  4
const LIMB_PARTS =  ["thighL", "thighR", "uarmL", "uarmR", "shinL", "shinR"]

var _close_t =  0.0
var _miss_t =  0.0
var _shuffle_t =  0.0
var _fin_wait =  0.0
var _near_on =  false
var _near_stuck =  0.0
var _stomp_part =  ""


func _init(owner: NpcCombat) -> void :
	combat = owner
	npc = owner.npc
	_circle = 1.0 if randf() < 0.5 else -1.0


func reset() -> void :
	_downs_seen = npc.downs
	phase = Phase.CLOSE
	foot = Foot.APPROACH
	_foot_t = 0.0
	_combo_done = false
	_press_t = 0.0
	_counter_t = 0.0
	_feint_t = 0.0
	_combo = 0
	_cd = 0.0
	_stun = 0.0
	_block = 0.0
	_block_at = -1.0
	_dodge = 0.0
	_in_reach = false
	_finish_target = null
	_spot = Vector3.INF
	_release_hands()


func _release_hands() -> void :
	npc.combat_crouch = false
	npc.combat_squat = false
	npc.step_want = Vector2.INF
	var h =  npc.hands
	if h == null:
		return
	h.pitch_floor = FPItem.HOLD_PITCH_MIN
	var it =  h.held()
	if it != null:
		it.trigger = false
		if _guards(it):
			it.ads = false
	_press = false
	_hold_t = 0.0


func hurt() -> void :
	var item =  npc.hands.held() if npc.hands != null else null
	if _swinging(item):
		return
	if combat.profile.zombie:
		_stun = ZOMBIE_STUN
		return
	_stun = STUN_TIME * lerpf(1.0, 0.4, combat.profile.aggression)
	_flinch_t = randf_range(FLINCH_GUARD.x, FLINCH_GUARD.y)
	if not _gun_target(combat.target) and foot != Foot.EXIT and foot != Foot.COVER and randf() < float(FLINCH_OUT[style]):
		flinch_outs += 1
		_set_foot(Foot.EXIT)
	_hits.append(_clock)
	while not _hits.is_empty() and _clock - _hits[0] > COVER_WINDOW:
		_hits.remove_at(0)
	if _hits.size() >= COVER_HITS and foot != Foot.COVER and not _gun_target(combat.target)\
	and randf() < COVER_UP[style] * (1.0 - combat.profile.bravery * 0.5):
		_hits.clear()
		_cover()


func reach_of(item: FPItem) -> float:
	if item is FPKnife:
		return (item as FPKnife)._view_reach()
	if item is FPFists:
		return FPFists.PUNCH_REACH
	if item is FPMelee:
		return (item as FPMelee)._view_reach()
	return FPFists.PUNCH_REACH


func cool(dt: float) -> void :
	_cd -= dt


func wants_finish(t: Node3D) -> bool:
	return combat.finishes(t)


func tick(dt: float) -> void :
	_clock += dt
	_cd -= dt
	_stun -= dt
	_dodge -= dt
	_block -= dt
	_probe_t -= dt
	_hold_t -= dt
	_flinch_t -= dt
	_brace_t -= dt
	var t =  combat.target
	var h =  npc.hands
	if h == null or t == null:
		return
	var item =  h.held()
	_up_t = 0.0 if Bodies.getting_up(t) else _up_t + dt
	if _downs_seen != npc.downs:
		var again =  _downs_seen >= 0
		_downs_seen = npc.downs
		if again and not combat.profile.zombie and not _gun_target(t) and not Bodies.down(t) and randf() < float(RECOVER_COVER[style]):
			recover_covers += 1
			_cover()
			_foot_t = 0.0
			_cover_len = randf_range(RECOVER_COVER_TIME.x, RECOVER_COVER_TIME.y)
			if _guards(item):
				_block = _cover_len
			_hits.clear()
	if _press and _hold_t <= 0.0 and item != null and item.trigger and _hold_started:
		item.trigger = false
		_press = false
	npc.mover.ignore = t
	npc.combat_back = false
	npc.combat_back_goal = false
	var zh =  ZombieHold.by(npc)
	if zh != null and zh.kind == ZombieHold.Kind.STAND and zh.victim == t and item != null:
		_hold_bite(t, item)
		return
	if _block > 0.0 and _guards(item) and MeleeGuard.of(h).meter() < GUARD_BACK_OFF:
		_block = 0.0
		if combat.profile.zombie:
			_start_recover(Recover.BACK)
		else:
			_cover()
	if item is FPFists:
		(item as FPFists).hold_bite = false
	var rising =  combat.profile.zombie and t is Player and Bodies.getting_up(t)
	_rising = rising
	var on_ground =  Bodies.down(t) or (Bodies.lying(t) and (combat.profile.zombie or combat.finishes(t)))
	if on_ground and not rising and (combat.profile.zombie or not _upright_down(t)):
		if not combat.profile.zombie and item != null and not NpcSquads.melee_slot(t, npc, FINISH_SLOTS):
			var at0 =  Bodies.feet(t)
			var fl =  Vector2(at0.x - npc.global_position.x, at0.z - npc.global_position.z)
			var d0 =  fl.length()
			npc.combat_face = at0
			npc.look_point = Bodies.head(t)
			_wait(dt, t, at0, d0, fl / d0 if d0 > 0.01 else npc.facing(), item)
			return
		if combat.profile.zombie:
			_finish(dt, t, item)
		else:
			_finish_near(dt, t, item)
		return
	var mr =  ZombieMaul.of(npc)
	if mr != null and mr.kind == ZombieMaul.Kind.KNEEL:
		ZombieMaul.stop(npc)
		_cd = minf(_cd, MAUL_GAP.y)
	if item is FPFists:
		(item as FPFists).bite_down = false
	if phase == Phase.FINISH:
		phase = Phase.CLOSE
		_finish_target = null
		_spot = Vector3.INF
		_stomp_on = false
		_stomp_rolled = false
		_close_t = 0.0
		_miss_t = 0.0
		_shuffle_t = 0.0
		_near_on = false
		if ZombieMaul.active(npc) and not combat.profile.zombie:
			ZombieMaul.stop(npc)
	npc.combat_crouch = false
	npc.combat_squat = false
	h.pitch_floor = FPItem.HOLD_PITCH_MIN
	var at =  Bodies.feet(t)
	if rising:
		var hd =  Bodies.head(t)
		at = Vector3(hd.x, at.y, hd.z)
	var me =  npc.global_position
	var flat =  Vector2(at.x - me.x, at.z - me.z)
	var d =  flat.length()
	var dir =  flat / d if d > 0.01 else npc.facing()
	_carry = Vector2.ZERO
	var lead =  Vector3.ZERO
	if not combat.profile.zombie and not _duel(t):
		var tv =  Bodies.velocity(t)
		var flat_v =  Vector2(tv.x, tv.z)
		_carry = flat_v - dir * minf(flat_v.dot(dir), 0.0)
		var mv =  npc.planar_velocity()
		lead = Vector3(tv.x - mv.x, 0.0, tv.z - mv.y)
	npc.combat_face = at + lead * FACE_LEAD
	npc.look_point = Bodies.head(t)
	h.aim_target = (Bodies.head(t) if rising else Bodies.chest(t)) + lead * AIM_LEAD
	h.aim_tau = lerpf(0.12, 0.06, combat.profile.skill)
	npc.running = false
	if item == null:
		_approach(dt, at, d, dir, 0.9)
		return
	var reach =  reach_of(item)
	if _probe_t <= 0.0:
		_probe_t = PROBE_EVERY
		_in_reach = combat.visible and _reaches(item, h.aim_target, t, reach - PROBE_MARGIN + (RISING_REACH if _rising else 0.0))
	_watch(t, item, d)
	if not NpcSquads.melee_slot(t, npc):
		_wait(dt, t, at, d, dir, item)
		return
	var ready =  h.weapon != null and h.weapon.equip_progress() >= 1.0
	if ready:
		_attack(item, t)
	if combat.profile.zombie:
		_feet(dt, at, d, dir, item, reach)
	else:
		_footwork(dt, t, at, d, dir, item, reach)


func _feet(dt: float, at: Vector3, d: float, dir: Vector2, item: FPItem, reach: float) -> void :
	if phase == Phase.RECOVER:
		_recover_t -= dt
	if _dodge > 0.0:
		_step( - dir * DODGE_SPEED)
		return
	if _swinging(item):
		if d > reach + COMFORT or ( not _in_reach and d > TOO_CLOSE + 0.2):
			_step(dir * (clampf(DRIFT + _lead(dir), DRIFT, npc.run_speed) if combat.profile.zombie else DRIFT))
		else:
			_step(Vector2.ZERO)
		return
	if phase == Phase.RECOVER:
		var v =  Vector2.ZERO
		match _recover:
			Recover.BACK:
				if d < reach + 0.6:
					v = - dir * BACK_SPEED
			Recover.CIRCLE:
				var side =  Vector2( - dir.y, dir.x) * _circle
				v = side * CIRCLE_SPEED + dir * clampf((d - (reach + 0.25)) * 1.5, -0.6, 0.6)
		_step(v)
		if _recover_t <= 0.0:
			phase = Phase.CLOSE
		return
	if _rising and d < RISING_GAP:
		_step( - dir * clampf((RISING_GAP - d) * 3.0, 0.3, 1.0))
		return
	if _in_reach:
		phase = Phase.FIGHT
		var snug =  reach + COMFORT
		if d < TOO_CLOSE:
			_step( - dir * 0.6)
		elif d > snug:
			if combat.profile.zombie:
				var v =  clampf((d - snug) * ZOMBIE_FOLLOW, 0.3, npc.run_speed) + _lead(dir)
				npc.running = v > ZOMBIE_RUN_AT
				_step(dir * minf(v, npc.run_speed))
			else:
				_step(dir * clampf((d - snug) * 3.0, 0.3, 1.0))
		else:
			_step(Vector2.ZERO)
		return
	phase = Phase.CLOSE
	_approach(dt, at, d, dir, reach)


func _approach(dt: float, at: Vector3, d: float, dir: Vector2, reach: float, edge =  0.0) -> void :
	_detour_t -= dt
	if d > reach + 0.5 and d <= DIRECT_WITHIN:
		if npc.planar_velocity().length() < STALL_SPEED and _detour_t <= 0.0:
			_stall_t += dt
			if _stall_t >= STALL_TIME:
				_stall_t = 0.0
				_detour_t = DETOUR_TIME
		else:
			_stall_t = 0.0
	else:
		_stall_t = 0.0
	var zombie =  combat.profile.zombie
	if not zombie and edge > 0.0 and d > ZIG_NEAR and d <= ZIG_RANGE and _detour_t <= 0.0\
	and _gun_target(combat.target) and not npc.nav.crosses_wall(npc.global_position, at):
		_zig(dt, combat.target, d, dir)
		return
	if d > DIRECT_WITHIN or _detour_t > 0.0 or npc.nav.crosses_wall(npc.global_position, at):
		npc.step_want = Vector2.INF
		npc.running = d > (reach + ZOMBIE_RUN_GAP if zombie else (RUN_AT[style] if edge > 0.0 else RUN_BEYOND))
		npc.combat_face = Vector3.INF if npc.running else at
		if npc.mover.status != NpcMover.Status.MOVING or npc.mover.goal.distance_to(at) > 1.0:
			combat._go(at)
		return
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()
	var gap =  maxf(0.0, d - maxf(TOO_CLOSE, reach - 0.1))
	var speed =  clampf(gap * BRAKE, APPROACH.x, APPROACH.y)
	if not zombie and edge > 0.0:
		var g2 =  maxf(0.0, d - edge)
		speed = clampf(g2 * BRAKE, APPROACH.x, npc.run_speed * RUN_STEP)
		if d < RUN_AT[style]:
			speed = minf(speed, APPROACH.y)
		var w =  (dir.rotated(ARC * _side * clampf(g2 / ARC_SPAN, 0.0, 1.0)) * speed + _carry).limit_length(npc.run_speed)
		npc.running = w.length() > 2.4
		_step(w)
		return
	if zombie:
		speed = minf(clampf(gap * ZOMBIE_BRAKE, APPROACH.x, npc.run_speed) + _lead(dir), npc.run_speed)
	if d <= TOO_CLOSE + 0.05:
		speed = 0.0
	npc.running = speed > (ZOMBIE_RUN_AT if zombie else 2.0)
	_step(dir * speed)


func _duel(t: Node3D) -> bool:
	if not (t is Npc):
		return false
	var b =  (t as Npc).brain
	return b != null and b.combat != null and b.combat.target == npc


func _keep(v: Vector2) -> void :
	_step((v + _carry).limit_length(npc.run_speed))


func _lead(dir: Vector2) -> float:
	var t =  combat.target
	if t == null or not is_instance_valid(t):
		return 0.0
	var v =  Bodies.velocity(t)
	return maxf(0.0, Vector2(v.x, v.z).dot(dir))


func _step(v: Vector2) -> void :
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()
	var w =  v + _spacing()
	if combat.profile.zombie:
		w = w.limit_length(npc.run_speed)
	npc.step_want = w
	npc.melee_step = w


func _spacing() -> Vector2:
	var me =  npc.global_position
	var push =  Vector2.ZERO
	for n in Npc.all:
		if n == npc or n == combat.target or not is_instance_valid(n) or not n.is_walking():
			continue
		var off =  Vector2(me.x - n.global_position.x, me.z - n.global_position.z)
		var gap =  off.length()
		if gap < SPACE and gap > 0.01:
			push += off / gap * (SPACE - gap) / SPACE
	return push * SPACE_PUSH


func _reaches(item: FPItem, aim: Vector3, t: Node3D, length: float) -> bool:
	var melee =  item as FPMelee
	if melee == null:
		return false
	var eye =  npc.avatar.eye_position()
	var to =  aim - eye
	if to.length() < 0.05:
		return true
	var info =  melee._cast(eye, to.normalized() * length, PROBE_RADIUS)
	if info.is_empty():
		return false
	return NpcEvents.victim_of(instance_from_id(int(info.collider_id))) == t


func _facing(aim: Vector3, cone: float) -> bool:
	var cam =  npc.hands.camera
	var bore =  - cam.global_basis.z
	return bore.angle_to(aim - cam.global_position) <= cone


func _pulse(item: FPItem, hold =  0.0) -> void :
	if _guards(item):
		item.ads = false
	item.trigger = true
	_press = true
	_hold_t = hold
	_hold_started = hold > 0.0
	swings += 1


static func _guards(item: FPItem) -> bool:
	return item is FPFists or (item is FPMelee and (item as FPMelee).can_block())


func _heavy_hold(item: FPItem) -> float:
	var melee =  item as FPMelee
	if melee == null or melee is FPFists or combat.profile.zombie or not melee.def.has_clip(FPMelee.HEAVY_WIND):
		return 0.0
	if randf() >= lerpf(HEAVY_CHANCE.x, HEAVY_CHANCE.y, combat.profile.aggression):
		return 0.0
	return randf_range(HEAVY_HOLD.x, HEAVY_HOLD.y)


func _attack(item: FPItem, t: Node3D) -> void :
	if _press:
		if _hold_t > 0.0 and item.trigger:
			return
		item.trigger = false
		_press = false
		return
	var swinging =  _swinging(item)
	if _was_swinging and not swinging and phase != Phase.RECOVER:
		_end_combo()
	_was_swinging = swinging
	if _guards(item):
		item.ads = (_block > 0.0 or _guarding(t, item)) and not swinging
	if swinging:
		var melee =  item as FPMelee
		if melee == null or not melee._can_chain or _chained == item.clip_serial:
			return
		_chained = item.clip_serial
		var p =  combat.profile
		var keep =  lerpf(CHAIN_ON.x, CHAIN_ON.y, p.aggression) - CHAIN_FADE * float(_combo)
		if not p.zombie:
			keep = 1.0 if _combo + 1 < _combo_n else 0.0
		if _in_reach and _stun <= 0.0 and not _loose() and _facing(npc.hands.aim_target, FACE_CONE) and randf() < keep:
			_combo += 1
			_pulse(item)
		else:
			_end_combo()
		return
	if phase == Phase.RECOVER or _cd > 0.0 or _stun > 0.0 or _block > 0.0 or _dodge > 0.0 or _loose():
		return
	if not _in_reach or combat._react > 0.0 or not _facing(npc.hands.aim_target, FACE_CONE):
		return
	if not combat.profile.zombie and foot != Foot.ENTER and foot != Foot.EXCHANGE:
		return
	if not combat.profile.zombie and foot == Foot.ENTER:
		_set_foot(Foot.EXCHANGE)
	if not combat.profile.zombie and randf() < COMBO_FLIP:
		_side = - _side
	_combo = 0
	_idle_t = 0.0
	_pulse(item, _heavy_hold(item))


func _loose() -> bool:
	return npc.ragdoll != null and npc.ragdoll.is_any_dynamic() and not npc.controller.reacting()\
	and not npc.controller.clutching_only()


func _end_combo() -> void :
	_combo = 0
	var p =  combat.profile
	if not p.zombie:
		phase = Phase.RECOVER
		_combo_done = true
		return
	if p.zombie:
		phase = Phase.RECOVER
		_recover = Recover.HOLD
		_recover_t = randf_range(ZOMBIE_RECOVER.x, ZOMBIE_RECOVER.y)
		return
	var r =  randf()
	var back =  0.15 + 0.35 * (1.0 - p.aggression)
	var circle =  0.35
	if r < back:
		_start_recover(Recover.BACK)
	elif r < back + circle:
		_start_recover(Recover.CIRCLE)
	else:
		_start_recover(Recover.HOLD)


func _start_recover(kind: int) -> void :
	phase = Phase.RECOVER
	_recover = kind
	var p =  combat.profile
	_recover_t = randf_range(RECOVER_TIME.x, RECOVER_TIME.y) * lerpf(1.4, 0.6, p.aggression)
	if kind == Recover.CIRCLE and randf() < 0.3:
		_circle = - _circle
	if kind == Recover.HOLD and _guards(npc.hands.held()) and randf() < 0.6 * (1.0 - p.aggression) + 0.2:
		_block = _recover_t


func _watch(t: Node3D, item: FPItem, d: float) -> void :
	if combat.profile.zombie:
		_block_at = -1.0
		return
	var h =  npc.hands
	var foe =  Bodies.held(t) as FPMelee
	var g =  MeleeGuard.of(h)
	if g.last_block != _block_seen:
		var fresh =  _block_seen >= 0.0 or g.last_block > 0.0
		_block_seen = g.last_block
		if fresh and not MeleeGuard.locked(h):
			_blocked(g.last_perfect >= g.last_block)
	if _block_at >= 0.0 and _clock >= _block_at:
		_block_at = -1.0
		var busy =  _swinging(item) and not (item as FPMelee)._can_chain
		if not busy and _guards(item) and not MeleeGuard.locked(h):
			_combo = 0
			_cd = 0.0
			_block = _block_len
			read_blocks += 1
	if (_block > 0.0 or _block_at >= 0.0) and foe != null:
		h.aim_target = _guard_aim(t, foe)
	var near =  foe != null and not _swinging(foe) and d <= _foe_reach(t) + BRACE_MARGIN and _faced_by(t)
	if near and not _foe_near and _guards(item) and randf() < lerpf(BRACE.x, BRACE.y, combat.profile.skill) * float(BRACE_STYLE[style]):
		_brace_t = randf_range(BRACE_HOLD.x, BRACE_HOLD.y)
		braces += 1
	_foe_near = near
	if foe == null:
		_seen_item = null
		return
	if foe != _seen_item:
		_seen_item = foe
		_seen_serial = foe.clip_serial
		return
	if foe.clip_serial == _seen_serial:
		return
	_seen_serial = foe.clip_serial
	if not _swinging(foe) or (foe.clip_t > NOTICE_WINDOW and foe.clip != FPMelee.HEAVY_WIND):
		return
	if d > maxf(ENEMY_REACH, _foe_reach(t) + READ_MARGIN) or not _faced_by(t):
		return
	_read(item, foe)


func _read(item: FPItem, foe: FPMelee) -> void :
	var p =  combat.profile
	var up =  _guards(item) and item.ads
	if not up and randf() >= lerpf(DEFEND_CHANCE.x, DEFEND_CHANCE.y, p.skill) * DEFEND[style]:
		return
	reads += 1
	var h =  npc.hands
	var hit_in =  _impact_in(foe)
	var react =  lerpf(REACT.x, REACT.y, p.skill)
	var charging =  foe.clip == FPMelee.HEAVY_WIND
	var risk =  MeleeGuard.risk(h, item, foe) * (MeleeGuard.HEAVY_COST if charging or foe.clip == FPMelee.HEAVY else 1.0)
	var blade_on_arms =  item is FPFists and foe.melee_kind() == "melee"
	var blockable =  _guards(item) and not MeleeGuard.locked(h) and not blade_on_arms and risk < RISK_DODGE
	var late =  not up and hit_in - react < GUARD_RISE
	if not blockable or late:
		read_dodges += 1
		_block_at = -1.0
		_dodge = DODGE_TIME
		_dodge_back = charging or risk >= RISK_DODGE or randf() >= float(DODGE_SIDE[style])
		if not _dodge_back and randf() < 0.3:
			_side = - _side
		_cd = 0.0
		if randf() < COUNTER[style]:
			_counter_t = DODGE_TIME + COUNTER_WINDOW
		return
	var lead =  lerpf(EARLY_LEAD.x, EARLY_LEAD.y, p.skill)
	if not up and not (item is FPFists) and randf() < p.skill * PERFECT_TRY:
		lead = randf_range(PERFECT_LEAD.x, PERFECT_LEAD.y)
	lead += randfn(0.0, lerpf(TIMING_ERR.x, TIMING_ERR.y, p.skill))
	var raise =  react if up or hit_in == INF else maxf(react, hit_in - lead)
	_block_at = _clock + raise
	var past =  randf_range(HOLD_PAST.x, HOLD_PAST.y)
	_block_len = (CHARGE_HOLD if charging or hit_in == INF else maxf(hit_in - raise, 0.0)) + past


static func _impact_in(foe: FPMelee) -> float:
	if foe.clip == "" or foe.def == null or foe.clip == FPMelee.HEAVY_WIND:
		return INF
	for ev in foe.def.clip_events(foe.clip):
		if str(ev.type) == "hit_on" or str(ev.type) == "attack_hit":
			return maxf(0.0, float(ev.t) - foe.clip_t)
	return INF


func _guard_aim(t: Node3D, foe: FPMelee) -> Vector3:
	var seg =  foe.guard_segment()
	return seg[1] if not seg.is_empty() else Bodies.head(t)


func _blocked(perfect: bool) -> void :
	blocked_hits += 1
	if perfect:
		perfect_hits += 1
	if not perfect and randf() >= minf(1.0, float(COUNTER[style]) * BLOCK_COUNTER):
		return
	counters += 1
	_counter_t = COUNTER_WINDOW
	_block = minf(_block, 0.05)
	_block_at = -1.0
	_dodge = 0.0
	_cd = 0.0
	if foot != Foot.ENTER and foot != Foot.EXCHANGE:
		_enter()


func startled() -> void :
	if combat.profile.zombie or _swinging(npc.hands.held() if npc.hands != null else null):
		return
	_block = 0.0
	_block_at = -1.0
	if foot != Foot.EXIT and foot != Foot.COVER and foot != Foot.APPROACH:
		_set_foot(Foot.EXIT)


func disarmed() -> void :
	_block = 0.0
	_block_at = -1.0


static func _swinging(item: FPItem) -> bool:
	return item is FPMelee and item.clip != "" and (item.clip in (item as FPMelee)._attacks()
		or item.clip == FPMelee.HEAVY or item.clip == FPMelee.HEAVY_WIND)


func _faced_by(t: Node3D) -> bool:
	var v =  Bodies.view(t)
	var to =  npc.global_position + Vector3.UP * 1.2 - Bodies.eye(t)
	return v.angle_to(to) < deg_to_rad(50.0)


func _wait(dt: float, t: Node3D, at: Vector3, d: float, dir: Vector2, item: FPItem) -> void :
	phase = Phase.CLOSE
	var ang =  NpcSquads.melee_ring_angle(t, npc)
	var ring =  WAIT_RING
	if not combat.profile.zombie:
		_style_once()
		foot = Foot.APPROACH
		_ring_t -= dt
		_rush_t -= dt
		if _ring_t <= 0.0:
			_ring_t = randf_range(RING_BEAT.x, RING_BEAT.y)
			_ring_sway = randf_range( - RING_SWAY, RING_SWAY)
			var v =  Bodies.view(t)
			var behind =  atan2( - v.x, - v.z)
			var off =  wrapf(behind - ang, - PI, PI)
			if absf(off) > RING_BEHIND and randf() < 0.5:
				_side = signf(off)
			elif randf() < RING_FLIP:
				_side = - _side
			if randf() < RUSH:
				_rush_t = RUSH_TIME
		ang += _side * RING_LEAD
		ring = RUSH_RING if _rush_t > 0.0 else WAIT_RING + _ring_sway
	var spot =  at + Vector3(sin(ang), 0.0, cos(ang)) * ring
	var me =  npc.global_position
	var to =  Vector2(spot.x - me.x, spot.z - me.z)
	if d > DIRECT_WITHIN:
		_approach(dt, at, d, dir, WAIT_RING)
		return
	var v =  to.limit_length(1.0) * WAIT_SPEED if to.length() > (0.3 if combat.profile.zombie else 0.1) else Vector2.ZERO
	_step(v)
	if _guards(item):
		item.ads = d < 3.0
	item.trigger = false


func _finish(dt: float, t: Node3D, item: FPItem) -> void :
	var h =  npc.hands
	phase = Phase.FINISH
	if combat.profile.zombie and Bodies.zombie(t):
		_stand_guard()
		return
	if combat.profile.zombie and ZombieMaul.active(npc):
		if item != null:
			item.trigger = false
		_press = false
		npc.combat_squat = true
		h.pitch_floor = FINISH_PITCH
		_step(Vector2.ZERO)
		return
	_spot_t -= dt
	var rd =  Bodies.ragdoll_of(t)
	if rd == null or item == null:
		_stand_guard()
		return
	if _press:
		item.trigger = false
		_press = false
	if _guards(item):
		item.ads = false
	if item is FPFists:
		if combat.profile.zombie:
			(item as FPFists).bite_down = true
	var need =  _spot == Vector3.INF or not rd.bodies.has(_part) or Vector2(rd.part_position(_part).x - _part_at.x, rd.part_position(_part).z - _part_at.z).length() > SPOT_DRIFT
	if not need and _spot_t <= 0.0:
		_spot_t = SPOT_EVERY
		need = not _spot_still_good(rd)
	if need and not _swinging(item):
		_spot_t = SPOT_EVERY
		_plan_spot(rd)
	if _spot == Vector3.INF:
		_stand_guard()
		h.aim_target = Bodies.chest(t)
		return
	var p =  rd.part_position(_part)
	var me =  npc.global_position
	var to =  Vector2(_spot.x - me.x, _spot.z - me.z)
	h.aim_target = p
	h.aim_tau = 0.08
	npc.look_point = p
	if to.length() > SPOT_ARRIVE:
		npc.combat_squat = false
		h.pitch_floor = FPItem.HOLD_PITCH_MIN
		npc.combat_face = Vector3.INF if to.length() > SPOT_FINAL else p
		if to.length() > SPOT_FINAL:
			npc.step_want = Vector2.INF
			npc.running = combat.profile.zombie or to.length() > RUN_BEYOND
			if npc.mover.status != NpcMover.Status.MOVING or npc.mover.goal.distance_to(_spot) > 0.3:
				if not npc.mover.go(_spot):
					_spot = Vector3.INF
			return
		npc.running = false
		if combat.profile.zombie:
			var tv =  Bodies.velocity(t)
			var w =  to.normalized() * clampf(to.length() * ZOMBIE_FINAL, 0.3, 2.5) + Vector2(tv.x, tv.z)
			w = w.limit_length(npc.run_speed)
			npc.running = w.length() > ZOMBIE_RUN_AT
			_step(w)
			return
		_step(to.normalized() * clampf(to.length() * 3.0, 0.3, 1.0))
		return
	npc.combat_face = p
	_step(Vector2.ZERO)
	var face =  Vector2(p.x - me.x, p.z - me.z)
	if absf(npc.facing().angle_to(face.normalized())) > deg_to_rad(15.0):
		npc.combat_squat = false
		return
	npc.combat_squat = true
	h.pitch_floor = FINISH_PITCH
	if npc.posture != Npc.Posture.SQUAT or npc.avatar.eye_position().y - me.y > SQUAT_EYE:
		return
	if _swinging(item):
		var melee =  item as FPMelee
		if melee == null or not melee._can_chain or _chained == item.clip_serial or _cd > 0.0:
			return
		_chained = item.clip_serial
	elif _cd > 0.0:
		return
	if h.weapon == null or h.weapon.equip_progress() < 1.0 or _loose() or not _facing(p, deg_to_rad(20.0)):
		return
	if not _reaches(item, p, t, reach_of(item)):
		_misses += 1
		if _misses >= 3:
			_misses = 0
			_spot = Vector3.INF
		return
	_misses = 0
	if combat.profile.zombie:
		if not ZombieHold.held(t) and not (t is Player):
			ZombieHold.pin(npc, t)
		if ZombieMaul.start(npc, ZombieMaul.Kind.KNEEL, t, _part):
			_cd = ZombieMaul.length_of(npc) + randf_range(MAUL_GAP.x, MAUL_GAP.y)
			return
		_cd = randf_range(ZOMBIE_BITE_GAP.x, ZOMBIE_BITE_GAP.y)
		if item is FPFists and (item as FPFists).zombie:
			(item as FPFists).bite_down = true
			_pulse(item)
			return
		if ZombieBite.bite(npc, t, p) and combat.brain is ZombieBrain:
			(combat.brain as ZombieBrain).bites += 1
		return
	_cd = randf_range(FINISH_GAP.x, FINISH_GAP.y) * lerpf(1.2, 0.8, combat.profile.aggression)
	_pulse(item)


func _hold_bite(t: Node3D, item: FPItem) -> void :
	var h =  npc.hands
	if _press:
		item.trigger = false
		_press = false
	npc.combat_crouch = false
	npc.combat_squat = false
	h.pitch_floor = FPItem.HOLD_PITCH_MIN
	var at =  Bodies.feet(t)
	var me =  npc.global_position
	var flat =  Vector2(at.x - me.x, at.z - me.z)
	var d =  flat.length()
	var dir =  flat / d if d > 0.01 else npc.facing()
	npc.combat_face = at
	npc.look_point = Bodies.head(t)
	h.aim_target = _shoulder(t)
	h.aim_tau = 0.08
	npc.running = false
	_step(dir * clampf((d - ZombieHold.STAND_GAP) * 3.0, -0.8, 1.2))
	if item is FPFists:
		(item as FPFists).bite_down = false
		(item as FPFists).hold_bite = true
	if _swinging(item) or _cd > 0.0 or h.weapon == null or h.weapon.equip_progress() < 1.0:
		return
	_cd = randf_range(HOLD_BITE_GAP.x, HOLD_BITE_GAP.y)
	_pulse(item)


func _shoulder(t: Node3D) -> Vector3:
	var rd =  Bodies.ragdoll_of(t)
	if rd == null:
		return Bodies.chest(t)
	var eye =  npc.avatar.eye_position()
	var best =  Bodies.chest(t)
	var best_d =  INF
	for part in ["uarmL", "uarmR"]:
		if not rd.bodies.has(part) or not rd.is_attached(part):
			continue
		var p =  rd.part_position(part) + Vector3.UP * 0.08
		var dd =  p.distance_to(eye)
		if dd < best_d:
			best_d = dd
			best = p
	return best


func _stand_guard() -> void :
	npc.combat_squat = false
	npc.hands.pitch_floor = FPItem.HOLD_PITCH_MIN
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()
	npc.step_want = Vector2.ZERO


func _plan_spot(rd: Ragdoll) -> void :
	_spot = Vector3.INF
	var me =  npc.global_position
	var nav =  npc.nav
	if nav == null or not nav.ready_at(me):
		return
	var bodies: Array = []
	for name in rd.bodies:
		var q =  rd.part_position(name)
		bodies.append([q, PART_RADIUS.get(name, 0.12)])
	var best =  INF
	var reaches: Array = ZOMBIE_KNEEL_REACH if combat.profile.zombie else SQUAT_REACH
	var cands: Array = []
	for name in FINISH_PARTS:
		if not rd.bodies.has(name):
			continue
		var p =  rd.part_position(name)
		var bias =  0.0 if name in ["chestU", "chestL"] else 0.3
		for r in reaches:
			for k in SPOT_DIRS:
				var ang =  TAU * float(k) / float(SPOT_DIRS)
				var u =  Vector2(sin(ang), cos(ang))
				var spot =  Vector3(p.x + u.x * r, me.y, p.z + u.y * r)
				if not _clear_footprint(spot, - u, bodies):
					continue
				if not spot_fast:
					var on =  nav.closest(spot)
					if Vector2(on.x - spot.x, on.z - spot.z).length() > SPOT_SNAP:
						continue
					var cost =  Vector2(on.x - me.x, on.z - me.z).length() + bias
					if cost < best:
						best = cost
						_spot = on
						_part = name
						_part_at = p
					continue
				cands.append([Vector2(spot.x - me.x, spot.z - me.z).length() - SPOT_SNAP + bias, cands.size(), spot, name, p, bias])
	if cands.is_empty():
		return
	cands.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1])))
	var best_i =  -1
	for c: Array in cands:
		if float(c[0]) > best:
			break
		var spot: Vector3 = c[2]
		var on =  nav.closest(spot)
		if Vector2(on.x - spot.x, on.z - spot.z).length() > SPOT_SNAP:
			continue
		var cost =  Vector2(on.x - me.x, on.z - me.z).length() + float(c[5])
		if cost < best or (cost == best and int(c[1]) < best_i):
			best = cost
			best_i = int(c[1])
			_spot = on
			_part = c[3]
			_part_at = c[4]


func _spot_still_good(rd: Ragdoll) -> bool:
	var p =  rd.part_position(_part)
	var off =  Vector2(_spot.x - p.x, _spot.z - p.z)
	if off.length() < 0.05:
		return false
	var bodies: Array = []
	for name in rd.bodies:
		bodies.append([rd.part_position(name), PART_RADIUS.get(name, 0.12)])
	return _clear_footprint(_spot, - off.normalized(), bodies)


func _clear_footprint(spot: Vector3, fwd: Vector2, bodies: Array) -> bool:
	var side =  Vector2( - fwd.y, fwd.x)
	for b in bodies:
		var q: Vector3 = b[0]
		var rq: float = b[1]
		var rel =  Vector2(q.x - spot.x, q.z - spot.z)
		var f =  rel.dot(fwd)
		var sd =  absf(rel.dot(side))
		if f < SQUAT_KNEES + rq and f > - SQUAT_HEELS - rq and sd < SQUAT_WIDTH + rq:
			return false
	return true


func _style_once() -> void :
	if _styled:
		return
	_styled = true
	var p =  combat.profile
	var w =  [p.aggression * p.bravery, p.skill * (1.0 - p.aggression * 0.5) * p.discipline, 
		p.skill * p.discipline, (1.0 - p.skill) * (1.0 - p.discipline)]
	var sum =  0.0
	for x: float in w:
		sum += x
	var r =  randf() * sum
	style = Style.WILD
	for i in w.size():
		r -= float(w[i])
		if r <= 0.0:
			style = i as Style
			break
	_side = 1.0 if randf() < 0.5 else -1.0


func style_name() -> String:
	return STYLE_NAMES[style]


func _set_foot(f: int) -> void :
	if f == foot:
		return
	foot = f as Foot
	_foot_t = 0.0
	_idle_t = 0.0
	_slide_t = 0.0
	match foot:
		Foot.PROBE:
			phase = Phase.CLOSE
			_beat_t = 0.0
			_feint_t = 0.0
		Foot.ENTER:
			phase = Phase.CLOSE
			entries += 1
			_burst_t = 0.0
			_enter_v = minf(lerpf(ENTER_SPEED.x, ENTER_SPEED.y, combat.profile.aggression), npc.run_speed)
			_enter_side = randf_range(ENTER_ANGLE.x, ENTER_ANGLE.y) if randf() < ENTER_ANGLED else ENTER_SIDE
			_combo_n = randi_range(COMBO[style].x, COMBO[style].y)
		Foot.EXCHANGE:
			phase = Phase.FIGHT
		Foot.EXIT:
			phase = Phase.RECOVER
			exits += 1
			_burst_t = 0.0
			if randf() < FLIP:
				_side = - _side
			if randf() < PIVOT[style]:
				pivots += 1
				_exit_v = Vector2(randf_range(0.4, 1.0), randf_range(PIVOT_SPEED.x, PIVOT_SPEED.y))
				_exit_len = randf_range(PIVOT_TIME.x, PIVOT_TIME.y) + 0.1
			else:
				_exit_v = Vector2(randf_range(EXIT_BACK.x, EXIT_BACK.y), randf_range(EXIT_SIDE.x, EXIT_SIDE.y))
				_exit_len = EXIT_MAX
			_exit_to = randf_range(EXIT_OUT.x, EXIT_OUT.y)
		Foot.COVER:
			phase = Phase.RECOVER
			covers += 1
			_cover_len = randf_range(COVER_TIME.x, COVER_TIME.y)


func _cover() -> void :
	_set_foot(Foot.COVER)
	_press_t = 0.0
	if _guards(npc.hands.held() if npc.hands != null else null):
		_block = _cover_len


func _tempo() -> float:
	return randf_range(TEMPO[style].x, TEMPO[style].y) * lerpf(1.25, 0.75, combat.profile.aggression)


func _foe_reach(t: Node3D) -> float:
	var it =  Bodies.held(t)
	return reach_of(it) if it is FPMelee else FPFists.PUNCH_REACH


func _foe_swinging(t: Node3D) -> bool:
	return _swinging(Bodies.held(t))


func _guarding(t: Node3D, item: FPItem) -> bool:
	if combat.profile.zombie or not _guards(item) or _gun_target(t) or Bodies.down(t) or (_flinch_t <= 0.0 and _brace_t <= 0.0):
		return false
	var a =  npc.global_position
	var b =  t.global_position
	return Vector2(b.x - a.x, b.z - a.z).length() <= _foe_reach(t) + GUARD_NEAR


func _foe_guarding(t: Node3D) -> bool:
	var it =  Bodies.held(t)
	return it is FPMelee and it.ads and not _swinging(it)


func _foe_open(t: Node3D) -> bool:
	if Bodies.down(t) and _upright_down(t):
		return true
	if t is TrainingDummy:
		var c =  (t as TrainingDummy).controller
		if c != null and c.reacting():
			return true
	var hp: Player = (t as Npc).hands if t is Npc else t as Player
	if hp != null and is_instance_valid(hp) and MeleeGuard.locked(hp):
		return true
	var w =  Bodies.held(t) as FPWeapon
	if w != null and w.is_reloading():
		return true
	if t is Player and (t as Player).weapon != null and not (t as Player).weapon.equipped:
		return true
	return not _faced_by(t)


func _enter() -> void :
	_set_foot(Foot.ENTER)
	_cd = minf(_cd, 0.0)


func _lunge(d: float, dir: Vector2, perp: Vector2) -> void :
	var v =  minf(_enter_v, maxf(LUNGE_MIN, (d - TOO_CLOSE) * LUNGE_K))
	npc.running = v > LUNGE_RUN
	_keep(dir * (v if d > TOO_CLOSE + 0.1 else 0.0) + perp * _side * _enter_side)


func _gun_target(t: Node3D) -> bool:
	return Bodies.held(t) is FPWeapon


func _gun_threat(t: Node3D) -> bool:
	if not _gun_target(t):
		return false
	var w =  Bodies.held(t) as FPWeapon
	if w.is_reloading():
		return false
	var to =  npc.global_position + Vector3.UP * 1.2 - Bodies.eye(t)
	return Bodies.view(t).angle_to(to) < GUN_CONE


func _burst(toward: float, side: float, time: float) -> void :
	_burst_v = Vector2(toward, side)
	_burst_t = time
	_burst_age = 0.0
	bursts += 1


func _bursting(dt: float, dir: Vector2, perp: Vector2) -> bool:
	if _burst_t <= 0.0:
		return false
	_burst_t -= dt
	_burst_age += dt
	if _burst_age > BURST_STUCK and npc.planar_velocity().length() < BURST_STUCK_SPEED:
		_burst_t = 0.0
		_side = - _side
		return false
	var w =  dir * _burst_v.x + perp * _burst_v.y
	npc.running = w.length() > LUNGE_RUN
	_step(w)
	return true


func _zig(dt: float, t: Node3D, d: float, dir: Vector2) -> void :
	_zig_t -= dt
	var threat =  _gun_threat(t)
	if threat and not _was_threat:
		_zig_t = 0.0
	_was_threat = threat
	if _zig_t <= 0.0:
		_zig_t = randf_range(ZIG_LEG.x, ZIG_LEG.y) * clampf(d / ZIG_SLOW, 0.6, 1.0)
		if randf() > ZIG_KEEP:
			_side = - _side
		_zig_a = randf_range(ZIG_ANGLE.x, ZIG_ANGLE.y)
		if threat:
			zigs += 1
	var w =  dir.rotated(_zig_a * _side if threat else 0.0) * minf(npc.run_speed, maxf(ZIG_MIN, d * ZIG_K))
	npc.running = true
	_step(w)


func _footwork(dt: float, t: Node3D, at: Vector3, d: float, dir: Vector2, item: FPItem, reach: float) -> void :
	_style_once()
	_foot_t += dt
	_counter_t -= dt
	_press_t -= dt
	var perp =  Vector2( - dir.y, dir.x)
	if _dodge > 0.0:
		var ds: float = 0.0 if _dodge_back else float(DODGE_SIDE[style])
		_step(( - dir * (1.0 - ds * 0.5) + perp * _side * ds).normalized() * DODGE_SPEED)
		return
	if _swinging(item):
		_idle_t = 0.0
		var sd: Vector2 = Vector2( - dir.y, dir.x) * _side * float(SWING_DRIFT[style])
		if d > reach + COMFORT or ( not _in_reach and d > TOO_CLOSE + 0.2):
			_keep(dir * DRIFT + sd)
		else:
			_keep(sd)
		return
	var gun =  _gun_target(t)
	var pressing =  _up_t < UP_HOLD
	if pressing and (foot == Foot.EXIT or foot == Foot.COVER):
		_set_foot(Foot.EXCHANGE)
	if _combo_done:
		_combo_done = false
		if _press_t > 0.0 or gun or pressing or randf() < STAY[style]:
			_set_foot(Foot.EXCHANGE)
			phase = Phase.FIGHT
			_cd = randf_range(STAY_GAP.x, STAY_GAP.y)
			_combo_n = randi_range(COMBO[style].x, COMBO[style].y)
			if not gun and _press_t <= 0.0 and randf() < PIVOT[style]:
				if randf() < 0.5:
					_side = - _side
				pivots += 1
				var pt =  randf_range(PIVOT_TIME.x, PIVOT_TIME.y)
				_burst(randf_range(PIVOT_BACK.x, PIVOT_BACK.y), _side * randf_range(PIVOT_SPEED.x, PIVOT_SPEED.y), pt)
				_cd = maxf(_cd, pt)
		else:
			_set_foot(Foot.EXIT)
	if _rising and d < RISING_GAP:
		_step( - dir * clampf((RISING_GAP - d) * 3.0, 0.3, 1.0))
		return
	var edge: float = maxf(reach, _foe_reach(t)) + EDGE[style]
	var open =  _foe_open(t)
	if open and not _was_open and foot != Foot.COVER and randf() < PRESS_ON[style]:
		presses += 1
		_press_t = PRESS_TIME
		if foot != Foot.EXCHANGE:
			_enter()
	_was_open = open
	if _counter_t > 0.0 and not _foe_swinging(t) and _block <= 0.0 and d < edge + 0.3\
	and (foot == Foot.PROBE or foot == Foot.EXIT or foot == Foot.COVER):
		_counter_t = 0.0
		counters += 1
		_enter()
	var fs =  _foe_swinging(t)
	if _foe_was_swinging and not fs and _stun <= 0.0 and _block <= 0.0 and d < edge + 1.0\
	and (foot == Foot.PROBE or foot == Foot.EXIT or foot == Foot.COVER or foot == Foot.APPROACH)\
	and randf() < WHIFF[style]:
		whiffs += 1
		_enter()
	_foe_was_swinging = fs
	var tv =  Bodies.velocity(t)
	var closing =  Vector2(tv.x, tv.z).dot( - dir) > BAIT_CLOSING
	if closing and not _was_closing and foot == Foot.PROBE and not gun and _burst_t <= 0.0 and d < edge + 0.5\
	and randf() < BAIT[style]:
		baits += 1
		_burst( - BAIT_SPEED, _side, randf_range(BAIT_TIME.x, BAIT_TIME.y))
		_wait_t = BAIT_WAIT
	_was_closing = closing
	if _bursting(dt, dir, perp):
		return
	match foot:
		Foot.APPROACH:
			if gun and d <= ZIG_NEAR:
				_enter()
			elif not gun and d <= edge + PROBE_FAR * 0.5:
				_set_foot(Foot.PROBE)
				_wait_t = _tempo() * (0.4 if style == Style.PRESSURE or style == Style.WILD else 1.0)
			else:
				phase = Phase.CLOSE
				_approach(dt, at, d, dir, reach, edge)
				return
		Foot.PROBE:
			if d > edge + PROBE_FAR:
				_set_foot(Foot.APPROACH)
				_approach(dt, at, d, dir, reach, edge)
				return
			if gun:
				_enter()
			elif _in_reach and d < reach - 0.05 and _cd <= 0.0 and _stun <= 0.0:
				_set_foot(Foot.EXCHANGE)
				_combo_n = 1 if style == Style.OUTBOX else randi_range(COMBO[style].x, COMBO[style].y)
			else:
				_wait_t -= dt * (RETREAT_PRESS if _carry.dot(dir) > RETREAT else 1.0)
				var guarding =  _foe_guarding(t)
				if guarding and not _guard_seen and style != Style.PRESSURE and style != Style.WILD:
					_wait_t += randf_range(GUARD_WAIT.x, GUARD_WAIT.y)
				_guard_seen = guarding
				if (_wait_t <= 0.0 or _foot_t > PROBE_MAX) and _stun <= 0.0 and not _loose():
					_enter()
				else:
					_probe_step(dt, d, dir, perp, edge)
					return
		Foot.ENTER:
			if _foot_t > ENTER_MAX:
				_set_foot(Foot.PROBE)
				_wait_t = _tempo() * 0.5
				_probe_step(dt, d, dir, perp, edge)
				return
			if not _in_reach:
				_lunge(d, dir, perp)
				return
		Foot.EXIT:
			var stuck =  _foot_t > EXIT_STUCK and npc.planar_velocity().length() < 0.3
			if stuck:
				_set_foot(Foot.EXCHANGE)
				_combo_n = randi_range(COMBO[style].x, COMBO[style].y)
			elif d >= edge + _exit_to or _foot_t > _exit_len:
				_set_foot(Foot.PROBE)
				_wait_t = _tempo()
				_probe_step(dt, d, dir, perp, edge)
				return
			else:
				_step( - dir * _exit_v.x + perp * _side * _exit_v.y)
				return
		Foot.COVER:
			if _foot_t > _cover_len:
				_set_foot(Foot.PROBE)
				_wait_t = _tempo()
				_probe_step(dt, d, dir, perp, edge)
				return
			_step( - dir * (COVER_BACK if d < edge + COVER_OUT else 0.0) + perp * _side * COVER_SIDE)
			return
	if foot == Foot.EXCHANGE:
		phase = Phase.FIGHT
		if not _in_reach and d > reach + COMFORT + 0.3:
			_set_foot(Foot.ENTER)
			_keep(dir * _enter_v)
			return
		_idle_t += dt
		if _idle_t > IDLE_MAX and _press_t <= 0.0 and not pressing:
			_set_foot(Foot.EXIT)
			_step( - dir * _exit_v.x + perp * _side * _exit_v.y)
			return
		var snug =  reach + COMFORT
		var drift: Vector2 = perp * _side * float(TRADE_DRIFT[style])
		if gun:
			_gun_flip -= dt
			if _gun_flip <= 0.0:
				_gun_flip = randf_range(GUN_FLIP.x, GUN_FLIP.y)
				_gun_drift = randf_range(GUN_DRIFT.x, GUN_DRIFT.y)
				if randf() < 0.6:
					_side = - _side
			drift = perp * _side * _gun_drift
		if d < TOO_CLOSE:
			_keep( - dir * 0.6 + drift)
		elif d > snug:
			_keep(dir * clampf((d - snug) * 3.0, 0.3, 1.0) + drift)
		else:
			_keep(drift)
	elif foot == Foot.ENTER:
		if _in_reach:
			_keep(Vector2.ZERO)
		else:
			_lunge(d, dir, perp)
	else:
		_probe_step(dt, d, dir, perp, edge)


func _probe_step(dt: float, d: float, dir: Vector2, perp: Vector2, edge: float) -> void :
	phase = Phase.CLOSE
	_beat_t -= dt
	if _beat_t <= 0.0:
		_beat_t = randf_range(BEAT[style].x, BEAT[style].y)
		if randf() < FLIP:
			_side = - _side
		_sway = randf_range(SWAY.x, SWAY.y)
		if randf() < FAR_BEAT[style]:
			_sway = randf_range(FAR_SWAY.x, FAR_SWAY.y)
		_lat = 0.0
		if randf() < LATERAL[style]:
			_lat = _side * randf_range(SIDE_BURST.x, SIDE_BURST.y)
			_lat_t = randf_range(SIDE_BURST_TIME.x, SIDE_BURST_TIME.y)
		if randf() < FEINT * (0.5 + combat.profile.skill):
			_feint_t = FEINT_TIME
			feints += 1
	_lat_t -= dt
	if _lat_t <= 0.0:
		_lat = 0.0
	var want_d =  edge + _sway
	if _feint_t > 0.0:
		_feint_t -= dt
		want_d = edge - FEINT_IN
	var v =  npc.planar_velocity()
	if absf(_lat) > 0.3 and absf(v.dot(perp)) < SLIDE_MIN:
		_slide_t += dt
		if _slide_t > SLIDE_STUCK:
			_slide_t = 0.0
			_side = - _side
			_lat = - _lat
	else:
		_slide_t = 0.0
	_keep(dir * clampf((d - want_d) * SPRING, - PROBE_SPEED, PROBE_SPEED) + perp * _lat)


func _grounded(t: Node3D, rd: Ragdoll) -> bool:
	if not (Bodies.down(t) or Bodies.lying(t)) or not rd.bodies.has("chestU"):
		return false
	return rd.part_position("chestU").y - npc.global_position.y < STOMP_LOW


func _lands_on(rd: Ragdoll) -> bool:
	var foot =  ZombieMaul.stomp_foot(npc)
	if foot == Vector2.INF:
		return false
	var land =  npc.global_position + Basis(Vector3.UP, npc.yaw) * Vector3(foot.x, 0.0, foot.y)
	for name in rd.bodies:
		if rd.gone_parts.has(name):
			continue
		var q =  rd.part_position(name)
		if Vector2(q.x - land.x, q.z - land.z).length() <= float(PART_RADIUS.get(name, 0.12)) + STOMP_ON:
			_stomp_part = name
			return true
	return false


func _upright_down(t: Node3D) -> bool:
	return not Bodies.dead(t) and Bodies.chest(t).y - Bodies.feet(t).y > STAGGER_CHEST


func _step_raw(v: Vector2) -> void :
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()
	npc.step_want = v


func _finish_near(dt: float, t: Node3D, item: FPItem) -> void :
	var h =  npc.hands
	phase = Phase.FINISH
	var rd =  Bodies.ragdoll_of(t)
	if rd == null or item == null:
		_stand_guard()
		return
	if ZombieMaul.busy(npc):
		var r =  ZombieMaul.of(npc)
		if r != null and r.kind == ZombieMaul.Kind.STOMP:
			item.trigger = false
			_press = false
			npc.combat_squat = false
			h.pitch_floor = FPItem.HOLD_PITCH_MIN
			npc.combat_face = npc.global_position + Vector3( - sin(_stomp_yaw), 0.0, - cos(_stomp_yaw)) * 3.0
			_step_raw(Vector2.ZERO)
			_cd = randf_range(STOMP_GAP.x, STOMP_GAP.y)
			_stomp_rolled = false
			_close_t = 0.0
			_fin_wait = 0.0
			return
	if _press:
		item.trigger = false
		_press = false
	if _guards(item):
		item.ads = false
	var me =  npc.global_position
	var order =  _near_parts(rd, me)
	if order.is_empty():
		_stand_guard()
		return
	var best: String = order[0][1]
	var p =  rd.part_position(best)
	var bd: float = order[0][2]
	h.aim_tau = 0.08
	npc.look_point = p
	var flat =  Vector2(p.x - me.x, p.z - me.z)
	var dir =  flat / maxf(flat.length(), 0.01)
	_fin_wait += dt
	if _fin_wait > FINISH_WATCH and _shuffle_t <= 0.0:
		_fin_wait = 0.0
		_shuffle_t = SHUFFLE_TIME
		_stomp_on = false
		if randf() < 0.5:
			_side = - _side
	if bd < TOO_NEAR:
		var c =  rd.part_position("chestL") if rd.bodies.has("chestL") else p
		var away =  Vector2(me.x - c.x, me.z - c.z)
		away = away / away.length() if away.length() > 0.05 else - npc.facing()
		npc.combat_squat = false
		h.pitch_floor = FPItem.HOLD_PITCH_MIN
		h.aim_target = p
		npc.combat_face = Vector3.INF
		_step_raw(away * BACK_OFF_SPEED)
		return
	if _shuffle_t > 0.0:
		_shuffle_t -= dt
		npc.combat_squat = false
		h.pitch_floor = FPItem.HOLD_PITCH_MIN
		h.aim_target = p
		npc.combat_face = p
		_step_raw(Vector2( - dir.y, dir.x) * _side * SHUFFLE_SPEED)
		return
	if bd <= CLOSE_OK:
		_near_on = true
	elif bd > CLOSE_OK + CLOSE_KEEP:
		_near_on = false
	if not _near_on and bd <= CLOSE_OK + CLOSE_STUCK_REACH and npc.planar_velocity().length() < CLOSE_STUCK_SPEED:
		_near_stuck += dt
		if _near_stuck > CLOSE_STUCK_TIME:
			_near_on = true
	else:
		_near_stuck = 0.0
	if not _near_on and npc.crouch_anim.can_walk() and bd < CLOSE_OK + CROUCH_WALK_RANGE and absf(npc.facing().angle_to(dir)) < CROUCH_WALK_CONE:
		npc.combat_squat = true
		npc.crouch_walk = bd - CLOSE_IN
		npc.combat_face = p
		h.aim_target = p
		h.pitch_floor = FINISH_PITCH
		_step_raw(Vector2.ZERO)
		return
	if not _near_on:
		_close_t = 0.0
		npc.combat_squat = false
		h.pitch_floor = FPItem.HOLD_PITCH_MIN
		h.aim_target = p
		var goal =  p - Vector3(dir.x, 0.0, dir.y) * CLOSE_IN
		goal.y = me.y
		npc.running = bd > NEAR_RUN
		if bd > NEAR_DIRECT or npc.nav.crosses_wall(me, goal):
			npc.combat_face = Vector3.INF
			npc.step_want = Vector2.INF
			if npc.mover.status != NpcMover.Status.MOVING or npc.mover.goal.distance_to(goal) > 0.5:
				combat._go(goal)
			return
		npc.combat_face = p
		_step(dir * clampf((bd - CLOSE_IN) * 3.0, 0.4, npc.run_speed * RUN_STEP if npc.running else NEAR_STEP))
		return
	npc.running = false
	npc.combat_face = p
	_step_raw(Vector2.ZERO)
	_close_t += dt
	if not _stomp_rolled:
		_stomp_rolled = true
		_stomp_on = randf() < STOMP_PICK[style] and ZombieMaul.stomp_foot(npc) != Vector2.INF
	var facing =  absf(npc.facing().angle_to(dir))
	if _stomp_on and npc.posture != Npc.Posture.SQUAT and _grounded(t, rd):
		npc.combat_squat = false
		h.pitch_floor = FPItem.HOLD_PITCH_MIN
		h.aim_target = p
		if _cd <= 0.0 and not _loose() and facing <= STOMP_FACING and npc.planar_velocity().length() < STOMP_MOVING\
		and _lands_on(rd) and ZombieMaul.start(npc, ZombieMaul.Kind.STOMP, t, _stomp_part):
			swings += 1
			_stomp_yaw = npc.yaw
			_fin_wait = 0.0
			return
		if _close_t < STOMP_WAIT:
			return
		_stomp_on = false
	if facing > FINISH_FACE:
		npc.combat_squat = false
		h.aim_target = p
		return
	npc.combat_squat = true
	npc.crouch_walk = bd - CLOSE_IN if npc.crouch_anim.walking() else -1.0
	h.pitch_floor = FINISH_PITCH
	if npc.posture != Npc.Posture.SQUAT and _close_t < SQUAT_TRY:
		h.aim_target = p
		return
	if _swinging(item):
		var melee =  item as FPMelee
		if melee == null or not melee._can_chain or _chained == item.clip_serial or _cd > 0.0:
			return
		_chained = item.clip_serial
	elif _cd > 0.0:
		return
	if h.weapon == null or h.weapon.equip_progress() < 1.0 or _loose():
		return
	var aim =  Vector3.INF
	var reach =  reach_of(item)
	for k in mini(TRY_PARTS, order.size()):
		var q =  rd.part_position(order[k][1])
		if _reaches(item, q, t, reach):
			aim = q
			break
	if aim == Vector3.INF:
		h.aim_target = p
		_miss_t += dt
		if _miss_t > SHUFFLE_AFTER:
			_miss_t = 0.0
			_shuffle_t = SHUFFLE_TIME
			if randf() < 0.5:
				_side = - _side
		return
	_miss_t = 0.0
	h.aim_target = aim
	if not _facing(aim, FINISH_FACE):
		return
	_cd = randf_range(FINISH_GAP.x, FINISH_GAP.y) * lerpf(1.2, 0.8, combat.profile.aggression)
	_stomp_rolled = false
	_fin_wait = 0.0
	_pulse(item)


func _near_parts(rd: Ragdoll, me: Vector3) -> Array:
	var out: Array = []
	for list: Array in [FINISH_PARTS, LIMB_PARTS]:
		for name: String in list:
			if not rd.bodies.has(name) or rd.gone_parts.has(name) or not rd.is_attached(name):
				continue
			var q =  rd.part_position(name)
			var dd =  Vector2(q.x - me.x, q.z - me.z).length()
			var cost =  dd + (0.4 if list == LIMB_PARTS else 0.0)
			for n in Npc.all:
				if n == npc or not is_instance_valid(n) or not n.is_walking():
					continue
				if Vector2(n.global_position.x - q.x, n.global_position.z - q.z).length() < NEAR_TAKEN:
					cost += NEAR_TAKEN_COST
					break
			out.append([cost, name, dd])
		if not out.is_empty():
			break
	out.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out
