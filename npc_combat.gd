class_name NpcCombat
extends RefCounted

enum Verdict{FIGHT, SURRENDER, FLEE, DEFEND, COWER}

const RANGES =  {
	"pistol": Vector2(8.0, 25.0), "smg": Vector2(12.0, 40.0), "shotgun": Vector2(6.0, 20.0), 
	"rifle": Vector2(18.0, 70.0), "sniper": Vector2(35.0, 120.0), 
}
const PROVOKE_TIME =  20.0
const DECIDE_EVERY =  0.5
const SELECT_EVERY =  0.4
const LOOK_EVERY =  0.1
const TRACK_RANGE =  90.0
const SIGHT =  27.5
const HELP_RANGE =  23.0
const REACT_SIMPLE =  0.25
const REACT_RECOG =  0.15
const REACT_UNSKILLED =  0.6
const REACQUIRE =  0.5
const SWITCH_REACT =  0.35
const HUNT_TIME =  20.0
const QUIET_HOLSTER =  4.0
const SETTLE_START =  3.0
const SETTLE_SLOW =  2.0
const SETTLE_FAST =  0.6
const SETTLE_LOSS =  2.0
const WANDER_UP =  0.6
const ERR_BASE =  0.23
const ERR_PER_M =  0.011
const ERR_SKILL =  Vector2(1.6, 0.5)
const ERR_LONG_GUN =  0.6
const ERR_UNDER_FIRE =  1.6
const ERR_TARGET_SPEED =  0.05
const ERR_OWN_SPEED =  0.08
const ERR_BRACED =  0.8
const ERR_CAP =  deg_to_rad(12.0)
const WANDER_NORM =  1.96
const UNDER_FIRE_TIME =  2.0
const SUPPRESS_EXTRA =  deg_to_rad(4.0)
const SUPPRESS_RESERVE =  0.4
const FIRE_CONE_TIGHT =  deg_to_rad(3.0)
const FIRE_CONE_LOOSE =  deg_to_rad(8.0)
const SETTLED_ENOUGH =  1.5
const BURST =  Vector2i(2, 4)
const SPRAY =  Vector2i(6, 15)
const BURST_GAP =  Vector2(0.25, 0.5)
const AIMED_GAP =  Vector2(0.3, 0.5)
const RAPID_GAP =  Vector2(0.15, 0.25)
const ADS_RANGE =  8.0
const FRIEND_CLEAR =  0.6
const COVER_RING =  Vector2(3.0, 12.0)
const COVER_TRIES =  14
const COVER_HOLD =  2.5
const COVER_GAP =  6.0
const COVER_VIGOR =  0.55
const COVER_RELOAD_WAIT =  6.0
const RELOAD_EARLY =  0.34
const REPOSITION_EVERY =  1.0
const STRAFE_SPEED =  1.1
const STRAFE_GO =  Vector2(0.6, 1.3)
const STRAFE_STAY =  Vector2(1.0, 2.6)
const BACK_SPEED =  1.2
const KITE_RANGE =  10.0
const KITE_SPEED =  4.6
const KITE_SIDE =  0.35
static var kites =  0
const KNEEL_RANGE =  10.0
const WARN_PUSH =  2.5
const WARN_KEEP =  12.0
const WARN_LEAVE =  3.0
const DANGER_TIME =  3.0
const DEFEND_RANGE =  4.0
const GUN_SWAP_RANGE =  4.0
const CHEST =  1.3
const INJURY_LINE =  Vector2(0.85, 0.6)
const SURRENDER_RANGE =  22.0
const YIELD_NEAR =  6.0
const MEEK =  0.75
const HOPELESS =  -0.8
const LOST_TIME =  Vector2(4.0, 14.0)
const LOST_LAW =  10.0
const LOST_HOSTILE =  1.25
const LOST_HURT =  1.3
const LOST_HURT_MEMORY =  10.0
const CHASE_GAP =  3.5
const CHASE_SPEED =  1.0
const CHASE_TIME =  Vector2(5.0, 18.0)
const CHASE_FOE =  1.5
const CHASE_REST =  0.5
const LET_GO_TIME =  Vector2(45.0, 20.0)
const LET_GO_NEAR =  5.0
const STAND_DOWN =  Vector2(3.0, 8.0)
const STAND_DOWN_GAP =  2.5
const COVER_NEUTRAL =  1.5
const COVER_NEUTRAL_LAW =  3.0
const YIELD_WATCH =  8.0
const YIELD_WATCH_LAW =  10.0
const LAW_COVER_RANGE =  4.0
const COVER_NEUTRAL_RANGE =  3.5
const COVER_DRIFT_CHANCE =  0.6
const COVER_DRIFT =  Vector2(0.8, 1.8)
const COVER_PAUSE =  Vector2(0.5, 1.4)
const COVER_DRIFT_SPEED =  0.8
const LOW_MOVE =  0.35
const LOW_MOVE_DISCIPLINE =  0.45
const LOW_SHIFT =  Vector2(0.8, 1.8)
const LOW_RANGE =  6.0
const LOW_NUDGE_CHANCE =  0.45
const LOW_NUDGE =  Vector2(0.5, 1.1)
const LOW_FROM_STAND =  0.35
const LOW_PRESSED =  1.5
const LOW_STUCK =  0.8
const COVER_LOW =  4.5
const COVER_LOW_ARRIVE =  0.25
const COVER_SHIFT =  Vector2(1.0, 2.2)
const COVER_SHIFT_DIST =  Vector2(0.7, 1.3)
const COVER_SHIFT_NEAR =  Vector2(0.35, 0.6)
const FINISH_RANGE =  6.0
const CLOSING_RANGE =  14.0
const CLOSING_SPEED =  1.0
const FLEE_GIVE_UP =  1.5
const OUT_OF_REACH =  3.0
const HURT_MEMORY =  4.0
const SWITCH_MARGIN =  1.3
const VIS_EVERY =  0.4
const YIELD_MEMORY =  180.0
const ZOMBIE_REACT =  0.35
const ZOMBIE_TRACK =  1.8
const ZOMBIE_DIST_K =  0.6
const ZOMBIE_EASY =  1.6
const ZOMBIE_HURT =  1.5
const GUN_UP_PACE =  3.8
const FIRE_MOVE_MAX =  3.0
const RAISED =  0.15
const ENGAGE_MAX =  70.0
const SEARCH_NEAR =  10.0
const SEARCH_GUESS =  1.5
const SEARCH_REFRESH =  2.0
const SEARCH_ERROR =  0.15
const SWEEP_RADIUS =  Vector2(4.0, 14.0)
const SWEEP_GROW =  10.0
const SWEEP_TRIES =  10
const SWEEP_SPACING =  3.0
const SWEEP_ARRIVE =  1.2
const SWEEP_AHEAD =  4.0
const SWEEP_PACE =  1.6
const SWEEP_SLACK =  4.0
const SWEEP_SCAN =  Vector2(1.2, 2.2)
const SWEEP_TURN =  Vector2(0.5, 0.9)
const SWEEP_YAW =  Vector2(deg_to_rad(35.0), deg_to_rad(80.0))
const SWEEP_FAR_COST =  0.6
const SWEEP_HEADING =  1.0
const SWEEP_HIDDEN =  1.2
const SWEEP_SHARED =  1.0
const CONTACT =  2.0
const MELEE_LOST =  0.5
const GO_RETRY =  1.0
const GOAL_SAME =  1.5
const VANTAGE_RING =  Vector2(6.0, 22.0)
const VANTAGE_TRIES =  14
const VANTAGE_KEEP =  3.0
const VANTAGE_EYE =  1.6
const STRAFE_FAST =  2.4
const ADVANCE_SPEED =  2.3
const ADVANCE_DRIFT =  0.8
const PRESSED_STRAFE =  0.35
const STUCK_SPEED =  0.3
const STUCK_TIME =  0.5
const MOVE_BASE =  0.25
const MOVE_AGGRESSION =  0.6
const MOVE_DISCIPLINE =  0.25
const GO_LONGER =  1.6
const STAY_SHORTER =  0.4
const OWN_SPEED_SKILL =  Vector2(1.3, 0.4)
const AIM_PACE =  0.9
const BOUND_TIME =  Vector2(3.0, 5.0)
const BOUND_HOLD =  Vector2(4.0, 8.0)
const BOUND_HOLD_AGGRESSION =  0.7
const BOUND_HOLD_FAR =  0.5
const BOUND_HOLD_PRESSED =  0.75
const BOUND_HOLD_CALM =  1.5
const BOUND_HOLD_SOLO =  1.4
const BOUND_LEAD =  0.3
const BOUND_TRIES =  8
const BOUND_PER_THINK =  2
const BOUND_BUDGET =  4
const BOUND_STRAIGHT =  1.0
const BOUND_SHORT =  0.6
const BOUND_ARRIVE =  2.0
const BOUND_OVER =  0.7
const BOUND_STUCK =  0.6
const BOUND_STUCK_SPEED =  0.6
const BOUND_CLIMB =  2.5
const BOUND_NEAR =  6.0
const BOUND_NEAR_K =  0.6
const BOUND_NEAR_HARD =  0.7
const BOUND_NEAR_COST =  0.3
const BOUND_FAR_SLACK =  10.0
const BOUND_FAR_COST =  0.2
const BOUND_ALLY_GAP =  4.0
const BOUND_SETTLE =  Vector2(0.8, 1.5)
const BOUND_RETRY =  Vector2(0.8, 1.6)
const BOUND_FALLBACK =  2.0
const BOUND_KNEEL =  Vector2(0.3, 0.6)
const BOUND_STOP =  1.0
const BOUND_STOP_SPEED =  1.2
const BOUND_LOST =  0.25
const BOUND_RETRY_K =  0.65
const ADVANCE_ARC =  Vector2(deg_to_rad(10.0), deg_to_rad(40.0))
const FLANK_ARC =  Vector2(deg_to_rad(40.0), deg_to_rad(95.0))
const SHIFT_ARC =  Vector2(deg_to_rad(45.0), deg_to_rad(100.0))
const BOUND_CLOSE_K =  1.5
const KEEP_COST =  0.15
const PASS_COST =  0.4
const ADVANCE_CLOSE_K =  1.3
const ADVANCE_CLOSE_ADD =  2.0
const OFF_SIDE =  0.6
const NO_SHOT =  3.0
const COVER_BONUS =  1.0
const ALLY_NEAR =  2.5
const TEAM_TACTICS =  0.35
const MOVERS_PER =  3
const OVERWATCH_AFTER =  Vector2(0.3, 1.0)
const RUSH_RANGE =  30.0
const RUSH_MIN =  6.0
const RUSH_STOP =  5.0
const RUSH_CHANCE =  Vector2(0.3, 0.6)
const RUSH_CAP =  3.5
const DOWN_RUSH =  1.0
const LEG_PAUSE =  Vector2(0.5, 1.0)
const JUKE_CHANCE =  Vector2(0.25, 0.55)
const JUKE_GAP =  Vector2(1.5, 3.0)
const JUKE_TIME =  Vector2(0.25, 0.45)
const JUKE_SPEED =  Vector2(3.0, 3.8)
const JUKE_DROP =  0.5
const JUKE_RETRY =  Vector2(0.4, 0.8)
const ANGLE_HOLD =  Vector2(2.5, 6.0)
const ANGLE_SOLO =  Vector2(0.6, 2.2)
const ANGLE_NEAR =  2.5
const ANGLE_REACT =  0.5
const SPLIT_OFF =  Vector2(3.0, 6.0)
const SPLIT_FAR =  6.0
const PEEK_EDGE =  0.4
const PEEK_PACE =  1.6
const PEEK_TIME =  1.2
const PEEK_AGAIN =  0.6
const PEEK_STILL =  1.0
const BRIEF_LOSS =  0.4
const CROUCH_EYE =  1.2
const TOP_UP_LOST =  1.0
const PISTOL_SWAP =  12.0
const AIM_TAU =  Vector2(0.16, 0.07)
const LEAD_LAG =  0.045
const LEAD_SKILL =  Vector2(0.35, 1.0)
const LEAD_SENSE =  Vector2(0.35, 0.15)
const LEAD_WOBBLE =  0.25

var npc: Npc
var brain: NpcBrain
var profile: NpcProfile
var melee: NpcMelee
var resolve: NpcResolve
var target: Node3D = null
var _ms_frame =  -1
var _ms =  -1
var _wm_frame =  -1
var _wm =  false
var seen_at =  Vector3.INF
var _sweep_from =  Vector3.INF
var _swept: Array[Vector3] = []
var _scan_t =  0.0
var _scan_turn =  0.0
var _scan_side =  1.0
var _scan_dir =  Vector3.FORWARD
var _scan_face =  Vector3.INF
var visible =  false
var lost_t =  0.0
var warn =  false
var defend =  false
var verdicts =  {}
var last_by: Node3D = null
var switches =  0

var _provokers =  {}
var _settled =  {}
var _yielded =  {}
var _hurt_by =  {}
var _let_go =  {}
var _chase_t =  0.0
var _calm_t =  0.0
var releases =  0
var _violent =  {}
var _vis =  {}
var _foes =  {}
var _betrayed =  {}
var _react =  0.0
var _settle =  0.0
var _look_t =  0.0
var _decide_t =  0.0
var _select_t =  0.0
var _move_t =  0.0
var _fire_gap =  0.0
var _burst_left =  0
var _burst_ammo =  0
var _hit_t =  99.0
var _danger_t =  99.0
var _cover =  Vector3.INF
var _cover_hold =  0.0
var _cover_gap =  0.0
var _cover_reload =  false
var _phase =  Vector4.ZERO
var _quiet =  0.0
var _clock =  0.0
var _pulse =  false
var _neutral_t =  0.0
var _far_t =  0.0
var _flee_t =  0.0
var _saw_yield =  false
var _strafe_t =  0.0
var _strafe =  0.0
var _kneel =  false
var _low =  false
var _cover_low =  false
var _cover_shift_t =  0.0
var _low_stuck =  0.0
var _shooting =  false
var _advance =  false
var _stuck =  0.0
var _seen_vel =  Vector3.ZERO
var _asked =  Vector3.INF
var _go_fail =  0.0
var _search =  Vector3.INF
var _search_t =  0.0
var _vantage =  Vector3.INF
var _vantage_for =  Vector3.INF
var _vantage_t =  - INF
var _ray =  PhysicsRayQueryParameters3D.new()
var _bound =  Vector3.INF
var _bound_t =  0.0
var _bound_len =  0.0
var _bound_slow =  0.0
var _flank =  false
var _hold_t =  -1.0
var _overwatch =  0.0
var _fallback =  0.0
var _side =  1.0
var _pick_i =  -1
var _pick_best =  Vector3.INF
var _pick_cost =  INF
var _pick_flank =  false
var _pick_dir =  Vector2.ZERO
var _pick_sign =  1.0
var _pick_arc =  Vector2.ZERO
var _pick_len =  0.0
var _pick_near =  0.0
var _pick_far =  0.0
var _pick_keep =  0.0
var _rush_t =  0.0
var _rush_goal =  Vector3.INF
var _rush_was =  false
var _down_rush =  false
var _leg_t =  0.0
var _leg_len =  0.0
var _pause_t =  0.0
var _stop_t =  0.0
var _bound_seen =  0.0
var _pick_k =  1.0
var bounds =  0
var flanks =  0
var rushes =  0
var overwatches =  0
var bound_fails =  0
var low_moves =  0
var low_covers =  0
var cover_shifts =  0
var jukes =  0
var _juke_t =  0.0
var _juke_cd =  0.0
var _juke_v =  3.4
var angle_holds =  0
var peeks =  0
var angle_hits =  0
var splits =  0
var _angle_t =  INF
var _angle_at =  Vector3.INF
var _split =  0.0
var _angle_low =  true
var _open_l =  true
var _open_r =  true
var _low_ok =  true
var _peek_t =  0.0
var _track_v =  Vector3.ZERO
var bound_ends: Array[int] = [0, 0, 0, 0, 0]
static var bound_on =  true
static var timing =  false
static var cost_us =  0
static var cost_n =  0
static var cost_max =  0
static var pos_us =  0
static var pos_max =  0
static var _budget_frame =  -1
static var _budget_used =  0


func _init(owner: Npc, owner_brain: NpcBrain) -> void :
	npc = owner
	brain = owner_brain
	profile = owner.profile
	melee = NpcMelee.new(self)
	resolve = NpcResolve.new(self)
	_ray.collision_mask = 1
	_phase = Vector4(randf() * TAU, randf() * TAU, randf() * TAU, randf() * TAU)
	_look_t = randf() * LOOK_EVERY
	_select_t = randf() * SELECT_EVERY
	_side = 1.0 if _phase.x < PI else -1.0


func debug() -> String:
	if target == null:
		return "no target"
	return "tgt=%s down=%s vis=%s react=%.2f neutral=%.1f melee=%s" % [target.name, Bodies.down(target), visible, 
		_react, _neutral_t, NpcMelee.Phase.keys()[melee.phase]]


func hands() -> NpcHands:
	return npc.hands


func provoke(by: Node3D) -> void :
	if by == null or by == npc or not is_instance_valid(by):
		return
	_provokers[by.get_instance_id()] = [by, _clock + PROVOKE_TIME, _clock]


func forget(who: Node3D) -> void :
	var id =  who.get_instance_id()
	for d: Dictionary in [_provokers, _settled, _yielded, _hurt_by, _let_go, _violent, _vis, _foes, _betrayed, verdicts]:
		d.erase(id)
	if resolve != null:
		resolve.forget(id)
	if last_by == who:
		last_by = null
	if melee != null and melee._finish_target == who:
		melee._finish_target = null
	if target != who:
		return
	if brain.mode == NpcBrain.Mode.COMBAT:
		_target_gone()
	else:
		target = null


func provoked_by(by: Node3D) -> bool:
	if by == null:
		return false
	var e: Array = _provokers.get(by.get_instance_id(), [])
	return not e.is_empty() and float(e[1]) > _clock


func yield_to(by: Node3D) -> void :
	if by != null and is_instance_valid(by):
		_yielded[by.get_instance_id()] = _clock


func can_engage(by: Node3D) -> bool:
	if by == null or not is_instance_valid(by) or Bodies.dead(by) or _spared(by):
		return false
	var id =  by.get_instance_id()
	if _held_off(by):
		return false
	if _yielded.has(id):
		if float(_hurt_by.get(id, - INF)) > float(_yielded[id]):
			_yielded.erase(id)
		else:
			return false
	if not _settled.has(id):
		return true
	if Bodies.down(by) or Bodies.surrendered(by):
		return false
	var e: Array = _provokers.get(id, [])
	if not e.is_empty() and float(e[2]) > float(_settled[id]):
		_settled.erase(id)
		return true
	if NpcSquads.hunts(npc, by):
		_settled.erase(id)
		return true
	return false


func _held_off(by: Node3D) -> bool:
	var id =  by.get_instance_id()
	var e: Array = _let_go.get(id, [])
	if e.is_empty() or bool(e[2]):
		return false
	var p: Array = _provokers.get(id, [])
	if _clock >= float(e[1]) or ( not p.is_empty() and float(p[2]) > float(e[0]))\
	or (_clock - float(e[0]) > 1.0 and npc.global_position.distance_to(Bodies.feet(by)) <= LET_GO_NEAR):
		_let_go.erase(id)
		return false
	return true


func senses() -> bool:
	return npc.match_id == 0 and not Match.active() and not (brain is ZombieBrain)


func _perceives(c: Node3D) -> bool:
	return _sees(c) or brain._steps(c, npc.global_position) >= 0.0


func heard(by: Node3D) -> void :
	if by == null or by != target or visible or not senses():
		return
	var at =  Bodies.feet(by)
	if seen_at == Vector3.INF or seen_at.distance_to(at) > GOAL_SAME:
		_search = Vector3.INF
		_scan_t = 0.0
		_scan_face = Vector3.INF
	seen_at = at
	_seen_vel = Bodies.velocity(by)
	lost_t = 0.0


func _mate_sees() -> bool:
	for n in _squad():
		var c =  n.brain.combat
		if c.target == target and c.visible:
			return true
	return false


func on_hit(by: Node3D) -> void :
	_hit_t = 0.0
	if by != null and is_instance_valid(by):
		last_by = by
		_hurt_by[by.get_instance_id()] = _clock
		provoke(by)
		if by == target:
			_danger_t = 0.0
			heard(by)
			if npc.match_id == 0:
				melee.hurt()
		else:
			_select_t = 0.0


func ally_hit(by: Node3D) -> void :
	if by == target:
		_danger_t = 0.0
	else:
		_select_t = 0.0


func notice(by: Node3D) -> void :
	if by != null and by != target:
		_select_t = 0.0


func aiming_at() -> Node3D:
	var h =  hands()
	if h == null or target == null or not visible or h.gun() == null or Bodies.down(target):
		return null
	return target


func wants_melee() -> bool:
	var f =  Engine.get_physics_frames()
	if _wm_frame != f:
		_wm_frame = f
		_wm = target != null and _melee_slot() >= 0 and _choose_slot() == _melee_slot()
	return _wm


func engaged() -> bool:
	return target != null


func decide(by: Node3D, aimed: bool, starting =  false) -> int:
	if profile == null:
		return Verdict.FLEE
	if not can_fight():
		return Verdict.SURRENDER if profile.surrender and aimed else Verdict.FLEE
	if profile.fearless or npc.match_id != 0 or Match.active():
		return Verdict.FIGHT
	if resolve.stands(by, starting):
		return Verdict.FIGHT
	if by == null or not is_instance_valid(by):
		return Verdict.SURRENDER if profile.surrender and aimed else Verdict.FLEE
	var d =  npc.global_position.distance_to(Bodies.feet(by))
	var cornered =  brain.cowering and d <= DEFEND_RANGE
	if profile.surrender and not brain.fear.distrusts(by):
		if aimed:
			return Verdict.SURRENDER
		var hurt =  Bodies.vigor(npc) < INJURY_LINE.x - INJURY_LINE.y * profile.bravery
		if hurt and d <= YIELD_NEAR and (profile.armed() or profile.fighter):
			return Verdict.SURRENDER
		if cornered and Bodies.armed_drawn(by) and profile.bravery + profile.aggression < MEEK\
		and resolve.margin(by) < HOPELESS:
			return Verdict.SURRENDER
	return Verdict.DEFEND if cornered else Verdict.FLEE


func betray(by: Node3D) -> void :
	if by != null and is_instance_valid(by):
		_betrayed[by.get_instance_id()] = by


func betrayed_by(n: Node) -> bool:
	return n != null and _betrayed.has(n.get_instance_id())


func remembers(c: Node) -> bool:
	return c != null and is_instance_valid(c) and _foes.has(c.get_instance_id()) and not Bodies.dead(c)


func sworn(c: Node3D) -> bool:
	if profile == null or not profile.fighter or c == null or not is_instance_valid(c) or c == npc:
		return false
	if c == target and engaged() and not warn:
		return true
	return _foes.has(c.get_instance_id()) or NpcSquads.foes(npc, c)


func fights_back(by: Node3D) -> bool:
	var h =  hands()
	if h == null:
		return false
	for w in h.weapons:
		if w is FPWeapon and w.def != null and h.can_hold(w) and _usable(h, w as FPWeapon):
			return true
	var m =  _melee_slot()
	if m < 0 or h.weapons[m] is FPFists or not (h.weapons[m] is FPMelee):
		return false
	return by == null or not is_instance_valid(by) or not NpcSquads.shows_gun(by)


func violent(by: Node3D) -> void :
	if by != null and is_instance_valid(by):
		_violent[by.get_instance_id()] = _clock


func engage(by: Node3D, as_defence =  false) -> void :
	if by == null or not is_instance_valid(by) or by == npc:
		return
	_settled.erase(by.get_instance_id())
	_let_go.erase(by.get_instance_id())
	resolve.meet(by)
	if target != by:
		var switching =  target != null and is_instance_valid(target)
		_release()
		target = by
		visible = false
		lost_t = 0.0
		_settle = 0.0
		_react = _reaction() * (SWITCH_REACT if switching else 1.0)
		_burst_left = 0
		_cover = Vector3.INF
		_cover_reload = false
		_neutral_t = 0.0
		_far_t = 0.0
		_chase_t = 0.0
		_calm_t = 0.0
		_saw_yield = false
		_search = Vector3.INF
		_asked = Vector3.INF
		_go_fail = 0.0
		_seen_vel = Vector3.ZERO
		_track_v = Vector3.ZERO
		_sweep_from = Vector3.INF
		_swept.clear()
		_scan_t = 0.0
		_scan_face = Vector3.INF
		_open_l = true
		_open_r = true
		_low_ok = true
		_peek_t = 0.0
		_reset_bound(true)
		melee.reset()
		if switching:
			switches += 1
	defend = as_defence
	warn = _should_warn(by)
	seen_at = Bodies.feet(by)
	_decide_t = DECIDE_EVERY
	_select_t = SELECT_EVERY
	_move_t = 0.0
	_quiet = 0.0


func disengage() -> void :
	_release()
	target = null
	visible = false
	warn = false
	defend = false
	_cover = Vector3.INF
	_cover_reload = false
	_kneel = false
	_low = false
	_search = Vector3.INF
	_asked = Vector3.INF
	_sweep_from = Vector3.INF
	_swept.clear()
	_scan_t = 0.0
	_scan_face = Vector3.INF
	_reset_bound()
	melee.reset()
	npc.combat_back = false
	npc.gun_up = false
	npc.combat_pace = 0.0
	npc.combat_face = Vector3.INF
	npc.step_want = Vector2.INF
	npc.combat_crouch = false
	var h =  hands()
	if h != null:
		h.aim_target = Vector3.INF
		if h.weapon != null:
			h.weapon.trigger = false
			h.weapon.ads = false


func _release() -> void :
	if target != null and is_instance_valid(target):
		NpcSquads.release_melee(target, npc)
	var h =  hands()
	if h != null and h.weapon is FPFists:
		h.weapon.ads = false


func _should_warn(by: Node3D) -> bool:
	if profile == null or profile.hostile or defend or NpcSquads.evil(by):
		return false
	return not _dangerous(by)


func _closing() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var me =  npc.global_position
	var at =  Bodies.feet(target)
	var to_me =  Vector3(me.x - at.x, 0.0, me.z - at.z)
	var d =  to_me.length()
	if d < 0.05 or d > CLOSING_RANGE:
		return false
	return Bodies.velocity(target).dot(to_me / d) > CLOSING_SPEED


func _locked_on_me() -> bool:
	if target is Npc:
		var n =  target as Npc
		return n.brain != null and n.brain.mode == NpcBrain.Mode.COMBAT and n.brain.combat.target == npc
	if target is Player:
		return NpcSquads.aiming_at(target, npc) or _closing()
	return false


func _fleeing() -> bool:
	if profile == null or profile.hostile or not (target is Npc) or not is_instance_valid(target) or sworn(target):
		return false
	var n =  target as Npc
	if n.brain == null or not n.brain.fleeing():
		return false
	var me =  npc.global_position
	var at =  n.global_position
	var away =  Vector3(at.x - me.x, 0.0, at.z - me.z)
	return away.length() > 2.0 and Bodies.velocity(n).dot(away.normalized()) > 0.0


func violent_within(by: Node3D, secs: float) -> bool:
	return by != null and is_instance_valid(by) and _clock - float(_violent.get(by.get_instance_id(), - INF)) < secs


func _dangerous(by: Node3D) -> bool:
	if by == null or not is_instance_valid(by):
		return false
	if _danger_t < DANGER_TIME or _hit_t < DANGER_TIME:
		return true
	if _clock - float(_violent.get(by.get_instance_id(), - INF)) < DANGER_TIME:
		return true
	var w =  Bodies.held(by)
	if w is FPWeapon:
		return true
	return NpcSquads.aiming_at(by, npc)


func _reaction() -> float:
	var k =  profile.react if profile != null else 1.0
	if profile != null and profile.zombie:
		return ZOMBIE_REACT * k
	var s =  profile.skill if profile != null else 0.5
	return (REACT_SIMPLE + REACT_RECOG + (1.0 - s) * REACT_UNSKILLED) * k


func _settle_time() -> float:
	var s =  profile.skill if profile != null else 0.5
	return lerpf(SETTLE_SLOW, SETTLE_FAST, s)


func tick(dt: float) -> void :
	_clock += dt
	_hit_t += dt
	_danger_t += dt
	_cover_gap -= dt
	_go_fail -= dt
	resolve.tick(dt)
	if _overwatch > 0.0:
		_overwatch -= dt
	for id in _provokers.keys():
		var e: Array = _provokers[id]
		if float(e[1]) <= _clock or not is_instance_valid(e[0]):
			_provokers.erase(id)
	for id in _settled.keys():
		if not is_instance_valid(instance_from_id(id)):
			_settled.erase(id)
	for id in _yielded.keys():
		if not is_instance_valid(instance_from_id(id)) or _clock - float(_yielded[id]) > YIELD_MEMORY:
			_yielded.erase(id)
	for id in _let_go.keys():
		if not is_instance_valid(instance_from_id(id)) or _clock >= float(_let_go[id][1]):
			_let_go.erase(id)
	for id in _violent.keys():
		if _clock - float(_violent[id]) > DANGER_TIME * 2.0:
			_violent.erase(id)
	for id in _foes.keys():
		var f: Variant = _foes[id]
		if not is_instance_valid(f) or Bodies.dead(f as Node):
			_foes.erase(id)
	for id in _betrayed.keys():
		if not is_instance_valid(_betrayed[id]):
			_betrayed.erase(id)


func idle(dt: float) -> void :
	var h =  hands()
	if h == null or h.weapons.is_empty():
		return
	h.pitch_floor = FPItem.HOLD_PITCH_MIN
	if h.weapon != null and h.weapon is FPWeapon and h.held() != null and not (h.weapon as FPWeapon).is_reloading()\
	and ((h.weapon as FPWeapon).ammo <= 0 or (profile != null and _top_up(h.weapon as FPWeapon))):
		(h.weapon as FPWeapon).reload()
	if h.weapon is FPFists and h.held() != null:
		h.weapon.ads = false
	var fighter =  profile != null and profile.armed() and _gun_slot() >= 0
	if brain.mode == NpcBrain.Mode.SURRENDER:
		h.aim_target = Vector3.INF
		h.holster()
		_quiet = 0.0
		return
	if brain.fleeing():
		h.aim_target = Vector3.INF
		if fighter:
			if h.want_slot < 0:
				h.draw(_gun_slot())
			_quiet = 0.0
		else:
			h.holster()
		return
	if brain.mode == NpcBrain.Mode.ALERT and brain.after_fight > 0.0:
		h.aim_target = Vector3.INF
		_quiet = 0.0
		return
	if brain.mode == NpcBrain.Mode.ALERT and fighter:
		_quiet = 0.0
		if h.want_slot < 0:
			h.draw(_gun_slot())
		h.aim_target = brain.look_at if brain.look_at != Vector3.INF else Vector3.INF
		return
	h.aim_target = Vector3.INF
	if brain.mode == NpcBrain.Mode.CALM and fighter and (brain.seeking or npc.match_id != 0):
		_quiet = 0.0
		if h.want_slot < 0:
			h.draw(_gun_slot())
		return
	if h.want_slot >= 0:
		_quiet += dt
		if _quiet >= QUIET_HOLSTER or brain.mode == NpcBrain.Mode.SHOCK:
			h.holster()
			_quiet = 0.0


func holster_now() -> void :
	var h =  hands()
	if h != null:
		h.aim_target = Vector3.INF
		h.holster()
	_quiet = 0.0


func think(dt: float) -> void :
	if ZombieHold.held(npc) or ChokeHold.busy(npc):
		var hh =  hands()
		if hh != null and hh.weapon != null:
			hh.weapon.trigger = false
		return
	_select_t -= dt
	if _select_t <= 0.0:
		_select_t = SELECT_EVERY
		_select()
	if target == null or not is_instance_valid(target) or Bodies.dead(target) or _spared(target):
		_select()
		if target == null or not is_instance_valid(target) or Bodies.dead(target) or _spared(target):
			_target_gone()
			return
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = LOOK_EVERY
		_look()
	if visible:
		_settle += dt
		lost_t = 0.0
	else:
		lost_t += dt
	if not warn and profile.fighter:
		_foes[target.get_instance_id()] = target
	var downed =  Bodies.down(target)
	var gave_up =  Bodies.surrendered(target)
	if gave_up:
		_saw_yield = true
	elif _saw_yield and not downed and profile != null and not profile.hostile and not sworn(target):
		_saw_yield = false
		_settle_target()
		return
	if downed or gave_up:
		_neutral_t += dt
		if _neutral(dt, downed, gave_up):
			return
	elif _neutral_t > 0.0:
		_neutral_t = 0.0
		_react = maxf(_react, _reaction() * REACQUIRE)
	if not downed and not gave_up and _gives_up(dt):
		_let_target_go()
		return
	_decide_t -= dt
	if _decide_t <= 0.0:
		_decide_t = DECIDE_EVERY
		if not downed and not gave_up and not _recheck():
			return
	if lost_t > _lost_limit():
		if npc.match_id == 0 and not profile.fearless:
			release(target, true)
		_target_gone()
		return
	if warn and (_dangerous(target) or _pushing() or _closing()):
		warn = false
		_react = minf(_react, REACT_SIMPLE)
	if warn and _far_gone(dt):
		_settle_target()
		return
	if _fleeing():
		_flee_t += dt
		if _flee_t >= FLEE_GIVE_UP:
			_settle_target()
			return
	else:
		_flee_t = 0.0
	var h =  hands()
	var slot =  _choose_slot()
	if h != null and slot != h.want_slot:
		h.draw(slot)
	_react -= dt
	var d =  npc.global_position.distance_to(Bodies.feet(target))
	if slot >= 0 and slot == _melee_slot():
		if senses() and not visible and lost_t > MELEE_LOST:
			if h != null and h.weapon != null:
				h.weapon.trigger = false
			npc.combat_face = seen_at if _scan_face == Vector3.INF else _scan_face
			npc.look_point = npc.combat_face + (Vector3.UP * 1.6 if _scan_face == Vector3.INF else Vector3.ZERO)
			_sweep(dt, npc.global_position)
			return
		melee.tick(dt)
		return
	var blind =  seen_at if _scan_face == Vector3.INF else _scan_face
	npc.combat_face = Bodies.feet(target) if visible else blind
	npc.look_point = Bodies.head(target) if visible else (seen_at + Vector3.UP * 1.6 if _scan_face == Vector3.INF else _scan_face)
	if timing:
		var t0 =  Time.get_ticks_usec()
		_gunfight(dt, d)
		var us =  Time.get_ticks_usec() - t0
		cost_us += us
		cost_n += 1
		cost_max = maxi(cost_max, us)
		return
	_gunfight(dt, d)


func _lost_limit() -> float:
	if profile.fearless or profile.zombie or npc.match_id != 0 or Match.active():
		return HUNT_TIME
	var t =  lerpf(LOST_TIME.x, LOST_TIME.y, profile.aggression)
	if profile.law:
		t = maxf(t, LOST_LAW)
	if profile.hostile:
		t *= LOST_HOSTILE
	if _clock - float(_hurt_by.get(target.get_instance_id(), - INF)) < LOST_HURT_MEMORY:
		t *= LOST_HURT
	if NpcSquads.foes(npc, target):
		t *= CHASE_FOE
	return minf(t, HUNT_TIME)


func _gives_up(dt: float) -> bool:
	if profile.fearless or profile.zombie or npc.match_id != 0 or Match.active() or Bodies.zombie(target):
		return false
	var me =  npc.global_position
	var at =  Bodies.feet(target)
	var away =  Vector2(at.x - me.x, at.z - me.z)
	var d =  away.length()
	var v =  Bodies.velocity(target)
	var leaving =  d > CHASE_GAP and Vector2(v.x, v.z).dot(away / maxf(d, 0.01)) > CHASE_SPEED
	if leaving and not has_gun():
		_chase_t += dt
	else:
		_chase_t = maxf(0.0, _chase_t - dt * CHASE_REST)
	var patience =  lerpf(CHASE_TIME.x, CHASE_TIME.y, profile.aggression)
	if profile.hostile:
		patience *= LOST_HOSTILE
	if NpcSquads.foes(npc, target):
		patience *= CHASE_FOE
	if _chase_t > patience:
		return true
	if profile.hostile or NpcSquads.evil(target) or NpcSquads.foes(npc, target):
		return false
	if Bodies.armed_drawn(target) or _dangerous(target) or d < STAND_DOWN_GAP or _closing():
		_calm_t = 0.0
		return false
	_calm_t += dt
	var hold =  lerpf(STAND_DOWN.x, STAND_DOWN.y, profile.aggression)
	if _clock - float(_hurt_by.get(target.get_instance_id(), - INF)) < LOST_HURT_MEMORY:
		hold *= LOST_HURT
	return _calm_t > hold


func _let_target_go() -> void :
	release(target)
	_settle_target()


func release(by: Node3D, lost =  false) -> void :
	if by == null or not is_instance_valid(by):
		return
	releases += 1
	var id =  by.get_instance_id()
	if not lost:
		_foes.erase(id)
	_let_go[id] = [_clock, _clock + lerpf(LET_GO_TIME.x, LET_GO_TIME.y, profile.aggression) * randf_range(0.8, 1.2), lost]


func lost_track(by: Node3D) -> bool:
	return by != null and _let_go.has(by.get_instance_id())


func _neutral(dt: float, downed: bool, gave_up: bool) -> bool:
	var h =  hands()
	var slot =  _choose_slot()
	var close =  slot >= 0 and slot == _melee_slot()
	if h != null and slot != h.want_slot:
		h.draw(slot)
	if close and gave_up and not downed and (profile.hostile or sworn(target)):
		return false
	if close and downed and melee.wants_finish(target):
		npc.look_point = Bodies.head(target)
		_react -= dt
		melee.tick(dt)
		return true
	if not close and _finishes(downed, gave_up):
		return false
	var hold =  COVER_NEUTRAL_LAW if profile.law else COVER_NEUTRAL * lerpf(0.7, 1.5, profile.discipline)
	if gave_up and not downed:
		hold = YIELD_WATCH_LAW if profile.law else YIELD_WATCH
	if downed and not profile.hostile and (Bodies.helpless(target) or NpcSquads.evil(target)):
		hold = 0.0
	if _neutral_t >= hold or _other_threat():
		_settle_target()
		return true
	_cover_neutral(dt)
	return true


func _cover_neutral(dt: float) -> void :
	var h =  hands()
	melee.reset()
	npc.combat_back = false
	npc.running = false
	npc.combat_crouch = false
	var at =  Bodies.feet(target)
	npc.combat_face = at
	npc.look_point = Bodies.head(target)
	var me =  npc.global_position
	var flat =  Vector2(at.x - me.x, at.z - me.z)
	var d =  flat.length()
	var dir =  flat / d if d > 0.01 else npc.facing()
	var v =  Vector2.ZERO
	var keep =  LAW_COVER_RANGE if profile.law else COVER_NEUTRAL_RANGE
	if d > keep + 1.5:
		v = dir * 1.2
	elif d < keep - 1.2:
		v = - dir * 1.0
	else:
		_strafe_t -= dt
		if _strafe_t <= 0.0:
			if _strafe == 0.0 and randf() < COVER_DRIFT_CHANCE:
				_strafe = 1.0 if randf() < 0.5 else -1.0
				_strafe_t = randf_range(COVER_DRIFT.x, COVER_DRIFT.y)
			else:
				_strafe = 0.0
				_strafe_t = randf_range(COVER_PAUSE.x, COVER_PAUSE.y)
		if _strafe != 0.0:
			v = Vector2( - dir.y, dir.x) * _strafe * COVER_DRIFT_SPEED + dir * clampf((d - keep) * 0.5, -0.3, 0.3)
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()
	npc.step_want = v
	if h == null or h.weapon == null:
		return
	h.weapon.trigger = false
	_pulse = false
	_burst_left = 0
	if h.weapon is FPFists:
		h.weapon.ads = false
	if h.gun() != null:
		h.gun().ads = false
		h.aim_target = Bodies.chest(target)
	else:
		h.aim_target = Vector3.INF


func _settle_target() -> void :
	if target != null and is_instance_valid(target):
		_settled[target.get_instance_id()] = _clock
	var was =  target
	_select_t = 0.0
	target = null
	_select()
	if target != null and target != was:
		return
	_target_gone()


func _spared(c: Node3D) -> bool:
	if Match.active() and npc.match_id != 0 and not Match.enemies(npc, c):
		return true
	return Cheats.is_ignored(c) or (profile != null and profile.zombie and Bodies.zombie(c))


func would_attack(c: Node3D) -> bool:
	if c == null or not is_instance_valid(c) or Bodies.dead(c):
		return false
	if not can_engage(c):
		return false
	var downed =  Bodies.down(c)
	var gave_up =  Bodies.surrendered(c)
	if not downed and not gave_up:
		return true
	if profile == null:
		return false
	if sworn(c):
		return true
	if downed:
		if profile.hostile or NpcSquads.evil(c):
			return true
		if Bodies.helpless(c):
			return false
		return not profile.law and provoked_by(c)
	return profile.hostile and not profile.law


func finishes(c: Node3D) -> bool:
	if profile == null or c == null or Bodies.dead(c):
		return false
	if sworn(c):
		return true
	if Bodies.down(c):
		if profile.hostile or NpcSquads.evil(c):
			return true
		return not profile.law and not Bodies.helpless(c)
	if profile.law:
		return false
	if Bodies.surrendered(c):
		return profile.hostile
	return true


func _finishes(_downed: bool, _gave_up: bool) -> bool:
	return finishes(target)


func _other_threat() -> bool:
	for id in _provokers:
		var e: Array = _provokers[id]
		var n: Node3D = e[0]
		if n != target and is_instance_valid(n) and not Bodies.down(n) and not Bodies.surrendered(n)\
		and can_engage(n):
			return true
	return false


func _candidates() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if target != null and is_instance_valid(target):
		out.append(target)
	var sensed =  senses()
	for id in _provokers:
		var n: Node3D = _provokers[id][0]
		if is_instance_valid(n) and not out.has(n)\
		and ( not sensed or _clock - float(_hurt_by.get(id, - INF)) < HURT_MEMORY or _perceives(n)):
			out.append(n)
	var me =  npc.global_position
	var team =  profile.teamwork if profile != null else 0.0
	if profile != null and profile.hostile:
		for p in NpcSquads.people(npc.nav):
			if p != npc and not out.has(p) and not (p is Npc) and NpcSquads.hostile_to(npc, p)\
			and me.distance_to(Bodies.feet(p)) <= _sight() and ( not sensed or _perceives(p)):
				out.append(p)
	for id in _foes:
		var f: Variant = _foes[id]
		if is_instance_valid(f) and not out.has(f as Node3D) and me.distance_to(Bodies.feet(f as Node3D)) <= _track()\
		and ( not sensed or _perceives(f as Node3D)):
			out.append(f as Node3D)
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or out.has(n) or n.brain == null:
			continue
		if me.distance_to(n.global_position) > maxf(_sight(), HELP_RANGE):
			continue
		if NpcSquads.hunts(npc, n):
			out.append(n)
			continue
		if team <= 0.2 or n.brain.mode != NpcBrain.Mode.COMBAT or NpcSquads.allied(npc, n):
			continue
		var t =  n.brain.combat.target
		if t == npc or (t != null and NpcSquads.allied(npc, t)):
			out.append(n)
	return out


func _score(c: Node3D) -> float:
	if Bodies.dead(c) or _spared(c):
		return 0.0
	var id =  c.get_instance_id()
	var downed =  Bodies.down(c)
	var gave_up =  Bodies.surrendered(c)
	if c != target and not would_attack(c):
		return 0.0
	if c == target and _settled.has(id):
		return 0.0
	var d =  npc.global_position.distance_to(Bodies.feet(c))
	if profile.zombie:
		return _zombie_score(c, d, downed or Bodies.lying(c))
	var close =  _gun_slot() < 0 or (target != null and wants_melee())
	var s =  10.0 / (1.0 + d * (0.5 if close else 0.08))
	if _clock - float(_hurt_by.get(id, - INF)) < HURT_MEMORY:
		s += 5.0
	if NpcSquads.aiming_at(c, npc):
		s += 4.0
	var n =  c as Npc
	if n != null and n.brain != null and n.brain.mode == NpcBrain.Mode.COMBAT:
		var t =  n.brain.combat.target
		if t == npc:
			s += 2.5
		elif t != null and NpcSquads.allied(npc, t):
			s += 1.5 * profile.teamwork
	s += NpcSquads.strength(c, npc) * 0.5
	if not _sees(c):
		s *= 0.45
	if downed or gave_up:
		s *= 0.1
	if c == target:
		s *= SWITCH_MARGIN
	return s


func _zombie_score(c: Node3D, d: float, easy: bool) -> float:
	var s =  10.0 / (1.0 + d * ZOMBIE_DIST_K)
	if easy:
		s *= ZOMBIE_EASY
	if _clock - float(_hurt_by.get(c.get_instance_id(), - INF)) < HURT_MEMORY:
		s += ZOMBIE_HURT
	if d > ZombieBrain.NOTICE and not _sees(c):
		s *= 0.45
	if c == target:
		s *= SWITCH_MARGIN
	return s


func _sees(c: Node3D) -> bool:
	var id =  c.get_instance_id()
	if c == target:
		return visible
	var e: Array = _vis.get(id, [])
	if not e.is_empty() and _clock - float(e[0]) < VIS_EVERY:
		return bool(e[1])
	var eye =  npc.avatar.eye_position()
	var at =  Bodies.mark(c)
	var ok =  eye.distance_to(at) <= _sight() and ( not senses() or brain.in_cone(eye, at))\
	and _clear(eye, at, Bodies.sight_skip(c))
	_vis[id] = [_clock, ok]
	return ok


func _select() -> void :
	if profile == null:
		return
	var best: Node3D = null
	var best_s =  0.0
	for c in _candidates():
		var s =  _score(c)
		if s > best_s:
			best_s = s
			best = c
	if best == null or best == target:
		return
	if target != null and is_instance_valid(target) and not Bodies.dead(target) and not _settled.has(target.get_instance_id()):
		var item =  hands().held() if hands() != null else null
		if NpcMelee._swinging(item):
			return
	brain.retarget(best)


func _look() -> void :
	var was =  visible
	var eye =  npc.avatar.eye_position()
	var at =  Bodies.mark(target)
	var sensed =  senses()
	visible = eye.distance_to(at) <= _track() and ( not sensed or brain.in_cone(eye, at))\
	and _clear(eye, at, Bodies.sight_skip(target))
	if not visible and sensed:
		var me =  npc.global_position
		var at_feet =  Bodies.feet(target)
		if Vector2(at_feet.x - me.x, at_feet.z - me.z).length() <= CONTACT or brain._steps(target, me) >= 0.0 or _mate_sees():
			heard(target)
	if visible:
		_scan_face = Vector3.INF
		if resolve.watch(target) and npc.match_id == 0 and not profile.fearless:
			_decide_t = minf(_decide_t, resolve.reaction())
			melee.startled()
		seen_at = Bodies.feet(target)
		_seen_vel = Bodies.velocity(target)
		if not was:
			var held =  _angle_t > 0.0 and _angle_t != INF and seen_at.distance_to(_angle_at) < ANGLE_NEAR
			if held:
				angle_hits += 1
			else:
				_settle = maxf(0.0, _settle - maxf(0.0, lost_t - BRIEF_LOSS) * SETTLE_LOSS)
			if lost_t >= BRIEF_LOSS:
				_track_v = Vector3.ZERO
				if _react <= 0.0:
					_react = _reaction() * REACQUIRE * (ANGLE_REACT if held else 1.0)
		_angle_t = INF
		_split = 0.0
		if hands() != null and hands().gun() != null:
			_edges(eye, at)


func _edges(eye: Vector3, at: Vector3) -> void :
	var skip =  Bodies.sight_skip(target)
	var side =  Vector3(eye.z - at.z, 0.0, at.x - eye.x).normalized()
	_open_r = _side_open(eye, side, at, skip)
	_open_l = _side_open(eye, - side, at, skip)
	_low_ok = npc.combat_crouch or _clear(_low_eye(), at, skip)


func _side_open(eye: Vector3, side: Vector3, at: Vector3, skip: Array[RID]) -> bool:
	var p =  eye + side * PEEK_EDGE
	return _clear(eye, p, skip) and _clear(p, at, skip)


func _low_eye() -> Vector3:
	return npc.global_position + Vector3.UP * CROUCH_EYE


func _sight() -> float:
	return sight()


func sight() -> float:
	if brain is ZombieBrain:
		return (brain as ZombieBrain).sight
	var g =  _gun_slot()
	if g < 0:
		return SIGHT
	var r: Vector2 = RANGES.get(NpcSquads.kind_of(hands().weapons[g].def.id), Vector2(10.0, 30.0))
	return clampf(r.y, SIGHT, ENGAGE_MAX)


func has_gun() -> bool:
	return _gun_slot() >= 0


func _track() -> float:
	if brain is ZombieBrain:
		return (brain as ZombieBrain).sight * ZOMBIE_TRACK
	return TRACK_RANGE


func _clear(from: Vector3, to: Vector3, skip: Array[RID]) -> bool:
	var ex =  npc.ragdoll.rids().duplicate()
	ex.append_array(skip)
	_ray.from = from
	_ray.to = to
	_ray.exclude = ex
	var hit =  npc.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():
		return true
	var by: Object = hit.get("collider")
	return by is DollPart and (by as DollPart).ragdoll != null and not (by as DollPart).ragdoll.on_feet


func _recheck() -> bool:
	if profile.fearless:
		return true
	var v =  decide(target, NpcSquads.aiming_at(target, npc))
	if v == Verdict.FIGHT or (defend and v != Verdict.SURRENDER):
		return true
	brain.verdict(v, target)
	return false


func _pushing() -> bool:
	return npc.global_position.distance_to(Bodies.feet(target)) <= WARN_PUSH\
	and Bodies.velocity(target).length() > 0.5


func _far_gone(dt: float) -> bool:
	var d =  npc.global_position.distance_to(Bodies.feet(target))
	if d <= WARN_KEEP and visible:
		_far_t = 0.0
		return false
	_far_t += dt
	return _far_t >= WARN_LEAVE


func _target_gone() -> void :
	var was: Node3D = target if is_instance_valid(target) else null
	disengage()
	brain.combat_over(was)


func _gun_slot() -> int:
	var h =  hands()
	if h == null:
		return -1
	var best =  -1
	var score =  -1.0
	for i in h.weapons.size():
		var w =  h.weapons[i]
		if not (w is FPWeapon) or w.def == null or not h.can_hold(w) or not _usable(h, w as FPWeapon):
			continue
		var k =  NpcSquads.kind_of(w.def.id)
		var s =  float(NpcSquads.STRENGTH[k])
		if s > score:
			score = s
			best = i
	return best


func _pistol_slot() -> int:
	var h =  hands()
	if h == null:
		return -1
	for i in h.weapons.size():
		var w =  h.weapons[i]
		if w is FPWeapon and w.def != null and NpcSquads.kind_of(w.def.id) == "pistol" and h.can_hold(w)\
		and _usable(h, w as FPWeapon):
			return i
	return -1


func can_fight() -> bool:
	var h =  hands()
	if h == null:
		return false
	for w in h.weapons:
		if h.can_hold(w) and ( not (w is FPWeapon) or _usable(h, w as FPWeapon)):
			return true
	return false


func _usable(h: NpcHands, w: FPWeapon) -> bool:
	return w.ammo > 0 or h.can_reload()


func _melee_slot() -> int:
	var f =  Engine.get_physics_frames()
	if _ms_frame == f:
		return _ms
	_ms_frame = f
	_ms = -1
	var h =  hands()
	if h == null:
		return -1
	for i in h.weapons.size():
		var w =  h.weapons[i]
		if w is FPFists:
			_ms = i
		elif w is FPMelee and h.can_hold(w):
			_ms = i
			break
	return _ms


func _choose_slot() -> int:
	var h =  hands()
	if h == null or target == null:
		return -1
	var gun =  _gun_slot()
	var d =  npc.global_position.distance_to(Bodies.feet(target))
	if gun >= 0 and npc.posture == Npc.Posture.SWIM:
		var held =  h.weapon if h.weapon != null and h.weapon.equipped else null
		return h.weapons.find(held) if held is FPWeapon and _usable(h, held as FPWeapon) else gun
	if gun < 0 or defend:
		return _melee_slot()
	if profile.aggression * (1.0 - profile.discipline) >= 0.6 and d <= GUN_SWAP_RANGE and _melee_slot() >= 0\
	and h.weapons[_melee_slot()] is FPMelee and not (h.weapons[_melee_slot()] is FPFists):
		return _melee_slot()
	var cur =  h.weapons.find(h.weapon) if h.weapon != null and h.weapon.equipped else -1
	if cur >= 0 and h.weapons[cur] is FPWeapon:
		var w =  h.weapons[cur] as FPWeapon
		var pistol =  _pistol_slot()
		if w.ammo <= 0 and not w.is_reloading():
			if cur == pistol and gun != cur and (h.weapons[gun] as FPWeapon).ammo > 0:
				return gun
			if pistol >= 0 and pistol != cur and (h.weapons[pistol] as FPWeapon).ammo > 0\
			and (d <= 2.5 or (visible and d <= PISTOL_SWAP)):
				return pistol
			if d <= 2.5:
				return _melee_slot()
		if cur == pistol and gun != cur and not visible and lost_t > TOP_UP_LOST:
			return gun
		return cur
	if cur < 0 and h.want_slot >= 0 and h.want_slot < h.weapons.size() and h.weapons[h.want_slot] is FPWeapon\
	and (h.weapons[h.want_slot] as FPWeapon).ammo > 0 and h.can_hold(h.weapons[h.want_slot]):
		return h.want_slot
	if cur >= 0 and h.weapons[cur] is FPMelee and d <= 2.5:
		return cur
	if d <= GUN_SWAP_RANGE:
		var pistol =  _pistol_slot()
		if pistol >= 0:
			return pistol
	return gun


func _gunfight(dt: float, d: float) -> void :
	var h =  hands()
	if h == null:
		return
	var w =  h.gun()
	if timing:
		var t0 =  Time.get_ticks_usec()
		_position_gun(dt, d, w)
		pos_us += Time.get_ticks_usec() - t0
		pos_max = maxi(pos_max, Time.get_ticks_usec() - t0)
	else:
		_position_gun(dt, d, w)
	if w == null:
		h.aim_target = Bodies.chest(target) if visible else seen_at + Vector3.UP * CHEST
		return
	if w.ammo <= 0 and not w.is_reloading():
		w.trigger = false
		w.reload()
	elif not visible and lost_t > TOP_UP_LOST and not w.is_reloading() and _top_up(w):
		w.trigger = false
		w.reload()
	var kind =  NpcSquads.kind_of(w.def.id)
	var range: Vector2 = RANGES.get(kind, Vector2(10.0, 30.0))
	w.ads = visible and d > ADS_RANGE and npc.planar_velocity().length() < 1.5 and profile.discipline >= 0.3\
	and not w.is_reloading()
	_track_target(dt)
	var aim =  _aim_point(d, w)
	h.aim_target = aim
	h.aim_tau = lerpf(AIM_TAU.x, AIM_TAU.y, profile.skill)
	_fire_gap -= dt
	var suppress =  _suppressing(w)
	_shooting = visible and not warn and _react <= 0.0 and not w.is_reloading() and w.ammo > 0 and not _cover_reload and d <= range.y
	var can =  visible and not warn and _react <= 0.0 and not w.is_reloading() and w.ammo > 0 and not _cover_reload and not _fleeing()
	can = can and (d <= range.y or (suppress and d <= range.y * 1.6))
	if can and profile.discipline >= 0.5 and not suppress:
		can = _settle_mul() <= SETTLED_ENOUGH
	if can and (h.is_sprinting() or (w.motion != null and w.motion.sprint_k > RAISED)):
		can = false
	if can and bound_on and (_bound != Vector3.INF or _rush_t > 0.0):
		can = false
	if _stop_t > 0.0:
		_stop_t -= dt
		if can and npc.planar_velocity().length() > BOUND_STOP_SPEED:
			can = false
	if can and profile.discipline >= 0.5 and not suppress and npc.planar_velocity().length() > FIRE_MOVE_MAX:
		can = false
	if can:
		var cone =  FIRE_CONE_TIGHT if profile.discipline >= 0.5 or _stop_t > 0.0 else FIRE_CONE_LOOSE
		var real =  w._bore()
		var from: Vector3 = real[0]
		var bore =  - (real[1] as Basis).z
		can = bore.angle_to(aim - from) <= cone + _error_angle(d, w)
	if can:
		can = _line_clear(h.camera.global_position, aim)
	_trigger(w, can)


func _top_up(w: FPWeapon) -> bool:
	return profile.discipline >= 0.5\
	and float(w.ammo) <= float(w.stats.mag) * minf(RELOAD_EARLY * profile.discipline * 2.0, 0.5)


func _trigger(w: FPWeapon, want: bool) -> void :
	var auto =  w.is_auto()
	if not want:
		w.trigger = false
		_burst_left = 0
		return
	if auto:
		if _burst_left <= 0:
			if _fire_gap > 0.0:
				w.trigger = false
				return
			var range =  BURST if profile.discipline >= 0.5 else SPRAY
			_burst_left = randi_range(range.x, range.y)
			_burst_ammo = w.ammo
		w.trigger = true
		if _burst_ammo - w.ammo >= _burst_left or w.ammo <= 0:
			w.trigger = false
			_burst_left = 0
			_fire_gap = randf_range(BURST_GAP.x, BURST_GAP.y)
		return
	if _pulse:
		w.trigger = false
		_pulse = false
		return
	if _fire_gap > 0.0:
		w.trigger = false
		return
	w.trigger = true
	_pulse = true
	var gap =  AIMED_GAP if profile.discipline >= 0.5 else RAPID_GAP
	_fire_gap = randf_range(gap.x, gap.y)


func _suppressing(w: FPWeapon) -> bool:
	if w.ammo <= int(w.stats.mag) * SUPPRESS_RESERVE:
		return false
	return _hit_t < UNDER_FIRE_TIME or NpcSquads.aiming_at(target, npc) or _overwatch > 0.0


func _settle_mul() -> float:
	var t =  _settle_time()
	return lerpf(SETTLE_START, 1.0, clampf(_settle / maxf(t, 0.01), 0.0, 1.0))


func _sigma(d: float, w: FPWeapon, with_target =  true) -> float:
	var s =  (ERR_BASE + ERR_PER_M * d) * lerpf(ERR_SKILL.x, ERR_SKILL.y, profile.skill)
	var kind =  NpcSquads.kind_of(w.def.id)
	if kind != "pistol":
		s *= ERR_LONG_GUN
	if _hit_t < UNDER_FIRE_TIME:
		s *= ERR_UNDER_FIRE
	if npc.posture == Npc.Posture.CROUCH and npc.planar_velocity().length() < 0.2:
		s *= ERR_BRACED
	if with_target:
		s += ERR_TARGET_SPEED * Bodies.velocity(target).length()
	s += ERR_OWN_SPEED * npc.planar_velocity().length() * lerpf(OWN_SPEED_SKILL.x, OWN_SPEED_SKILL.y, profile.skill)
	s *= _settle_mul()
	return minf(s, tan(ERR_CAP) * maxf(d, 1.0))


func _error_angle(d: float, w: FPWeapon) -> float:
	return atan(_sigma(d, w) / maxf(d, 1.0))


func _aim_point(d: float, w: FPWeapon) -> Vector3:
	var at =  Bodies.mark(target) if visible else seen_at + Vector3.UP * CHEST
	var sigma =  _sigma(d, w, false)
	if _suppressing(w) and _settle_mul() > SETTLED_ENOUGH:
		sigma += tan(SUPPRESS_EXTRA) * d
	var eye =  npc.avatar.eye_position()
	var fwd =  (at - eye).normalized()
	var side =  fwd.cross(Vector3.UP).normalized()
	if side.length_squared() < 1e-06:
		side = Vector3.RIGHT
	var up =  side.cross(fwd).normalized()
	var t =  _clock
	var nx =  (0.6 * sin(1.7 * t + _phase.x) + 0.4 * sin(3.9 * t + _phase.y)) * WANDER_NORM
	var ny =  (0.6 * sin(1.3 * t + _phase.z) + 0.4 * sin(3.1 * t + _phase.w)) * WANDER_NORM * WANDER_UP
	var off =  (side * nx + up * ny) * sigma
	var tv =  Bodies.velocity(target)
	var lat =  tv - fwd * tv.dot(fwd)
	var nl =  (0.6 * sin(2.3 * t + _phase.y) + 0.4 * sin(5.1 * t + _phase.w)) * WANDER_NORM
	off += lat * ERR_TARGET_SPEED * _settle_mul() * nl
	var lead =  _lead()
	lead -= fwd * lead.dot(fwd)
	return at + lead + off.limit_length(tan(ERR_CAP) * maxf(d, 1.0))


func _track_target(dt: float) -> void :
	if not visible:
		return
	var tau =  lerpf(LEAD_SENSE.x, LEAD_SENSE.y, profile.skill)
	_track_v += (Bodies.velocity(target) - _track_v) * (1.0 - exp( - dt / tau))


func _lead() -> Vector3:
	if not visible:
		return Vector3.ZERO
	var k =  lerpf(LEAD_SKILL.x, LEAD_SKILL.y, profile.skill) * (1.0 + LEAD_WOBBLE * sin(0.9 * _clock + _phase.z))
	return _track_v * (lerpf(AIM_TAU.x, AIM_TAU.y, profile.skill) + LEAD_LAG) * k


func _line_clear(from: Vector3, to: Vector3) -> bool:
	var ex =  npc.ragdoll.rids().duplicate()
	ex.append_array(Bodies.sight_skip(target))
	_ray.from = from
	_ray.to = to
	_ray.exclude = ex
	var hit =  npc.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():
		return true
	var by: Object = hit.get("collider")
	if by is DollPart and (by as DollPart).ragdoll != null:
		var who =  (by as DollPart).ragdoll.get_parent() as Node3D
		if who is Npc and (NpcSquads.allied(npc, who) or profile.discipline >= 0.5):
			return false
		return true
	return (hit.position as Vector3).distance_to(to) <= FRIEND_CLEAR * 2.0


func _position_gun(dt: float, d: float, w: FPWeapon) -> void :
	npc.combat_back = false
	npc.combat_back_goal = false
	npc.running = false
	npc.gun_up = false
	npc.combat_pace = 0.0
	if _bound != Vector3.INF and ( not bound_on or _clock - _bound_seen > BOUND_LOST):
		_drop_bound()
	if _rush_t > 0.0 and ( not bound_on or _clock - _bound_seen > BOUND_LOST):
		_rush_t = 0.0
	_bound_seen = _clock
	if _cover_logic(dt, w):
		_drop_bound()
		return
	npc.combat_crouch = false
	var kind =  NpcSquads.kind_of(w.def.id) if w != null else "pistol"
	var range: Vector2 = RANGES.get(kind, Vector2(10.0, 30.0))
	var hold =  range.x * (1.4 - 0.8 * profile.aggression)
	var me =  npc.global_position
	var at =  Bodies.feet(target) if visible else seen_at
	var pushes =  profile.hostile or profile.law or profile.aggression >= 0.4 or sworn(target)
	if warn:
		hold = maxf(hold * 0.5, 4.0)
	if Bodies.down(target):
		_kneel = false
		_low = false
		_drop_bound()
		if visible and d <= FINISH_RANGE:
			_hold_still()
		else:
			var rush =  d > FINISH_RANGE + (DOWN_RUSH if bound_on else 4.0)
			if bound_on and rush and not _down_rush:
				rushes += 1
			_down_rush = rush
			_path_to(at, rush)
		return
	_down_rush = false
	if bound_on and not warn:
		if _bound != Vector3.INF and _bounding(dt):
			return
		if _rush(dt, d, hold, me, at, pushes):
			return
	if not visible:
		_kneel = false
		_low = false
		if _hold_t >= 0.0:
			_hold_t = maxf(_hold_t, BOUND_SETTLE.x)
		if pushes and not warn and _peek_again(me, at, w):
			return
		if pushes and not warn:
			if _hold_angle(dt, me):
				return
			_search_lost(dt, me)
		else:
			_hold_still()
		return
	_search = Vector3.INF
	_move_t -= dt
	if d < KITE_RANGE and FpsRules.infection and FpsRules.balance and Bodies.zombie(target) and not Bodies.zombie(npc):
		_kite(me, at)
		return
	if d > range.y:
		_kneel = false
		_low = false
		if not pushes:
			if _locked_on_me():
				_path_to(at + (me - at).normalized() * range.y * 0.8, d > range.y + 6.0)
			else:
				_hold_still()
			return
		if bound_on and not warn and _legs(dt):
			return
		_path_to(at + (me - at).normalized() * range.y * 0.8, true)
		return
	_leg_t = 0.0
	_pause_t = 0.0
	var flat =  Vector2(at.x - me.x, at.z - me.z)
	var dir =  flat.normalized() if flat.length() > 0.01 else npc.facing()
	var side =  Vector2( - dir.y, dir.x)
	var aimed =  NpcSquads.aiming_at(target, npc)
	var pinned =  _edged(w)
	if pinned and _peek_step(dt, side):
		return
	_juke_t -= dt
	_juke_cd -= dt
	if aimed and _juke_cd <= 0.0 and not warn and _overwatch <= 0.0 and randf() >= JUKE_CHANCE.x + JUKE_CHANCE.y * profile.skill:
		_juke_cd = randf_range(JUKE_RETRY.x, JUKE_RETRY.y)
	elif aimed and _juke_cd <= 0.0 and not warn and _overwatch <= 0.0 and not pinned:
		_juke_cd = randf_range(JUKE_GAP.x, JUKE_GAP.y)
		jukes += 1
		_advance = false
		_low = false
		if d >= KNEEL_RANGE * 0.5 and not _kneel and _low_ok and randf() < JUKE_DROP * profile.discipline:
			_kneel = true
			_strafe = 0.0
			_strafe_t = randf_range(STRAFE_STAY.x, STRAFE_STAY.y)
		else:
			_kneel = false
			_strafe = - _strafe if _strafe != 0.0 else (1.0 if randf() < 0.5 else -1.0)
			_juke_t = randf_range(JUKE_TIME.x, JUKE_TIME.y)
			_juke_v = randf_range(JUKE_SPEED.x, JUKE_SPEED.y)
			_strafe_t = _juke_t + randf_range(STRAFE_GO.x, STRAFE_GO.y)
	if _juke_t > 0.0 and _strafe != 0.0 and not pinned:
		_step(side * _strafe * _juke_v)
		return
	if d < hold * 0.5:
		_kneel = false
		_low = false
		_advance = false
		_step( - dir * BACK_SPEED + side * _strafe * BACK_SPEED * 0.5)
		return
	var far =  pushes and not warn and d > hold + 4.0
	var pressed =  _hit_t < UNDER_FIRE_TIME or aimed
	var bounding =  bound_on and _bounds_apply()
	if bounding:
		if _fire_phase(dt, d, hold, range, me, at, pushes, far):
			return
		if _fallback <= 0.0:
			_advance = false
	else:
		_hold_t = -1.0
	_strafe_t -= dt
	if _strafe_t <= 0.0 or (_advance and not far):
		var was_low =  _low or _kneel
		var chance =  MOVE_BASE + MOVE_AGGRESSION * profile.aggression - MOVE_DISCIPLINE * profile.discipline
		if pressed:
			chance += PRESSED_STRAFE
		var go_k =  lerpf(1.0, GO_LONGER, profile.aggression)
		var stay_k =  lerpf(1.0, STAY_SHORTER, profile.aggression)
		var go =  randf() < chance and not warn and _overwatch <= 0.0 and not pinned
		_advance = far and randf() < 0.55 + 0.35 * profile.aggression and ( not bounding or _fallback > 0.0)
		_low = false
		if go or _advance:
			if go or _strafe == 0.0:
				_strafe = 1.0 if randf() < 0.5 else -1.0
			_strafe_t = randf_range(STRAFE_GO.x, STRAFE_GO.y) * go_k
			var low_k: float = LOW_MOVE + LOW_MOVE_DISCIPLINE * profile.discipline if was_low\
			else LOW_FROM_STAND * profile.discipline * (LOW_PRESSED if pressed else 1.0)
			_low = go and not _advance and d >= LOW_RANGE and not warn and _low_ok and randf() < low_k
			if _low:
				_strafe_t = randf_range(LOW_SHIFT.x, LOW_SHIFT.y)
				low_moves += 1
		else:
			_strafe = 0.0
			_strafe_t = randf_range(STRAFE_STAY.x, STRAFE_STAY.y) * stay_k
			if was_low and d >= LOW_RANGE and not warn and not pinned and _low_ok and _overwatch <= 0.0\
			and randf() < LOW_NUDGE_CHANCE:
				_strafe = 1.0 if randf() < 0.5 else -1.0
				_strafe_t = randf_range(LOW_NUDGE.x, LOW_NUDGE.y)
				_low = true
				low_moves += 1
		_kneel = _strafe == 0.0 and not _advance and d >= KNEEL_RANGE\
		and (was_low or _overwatch > 0.0 or randf() < profile.discipline * 0.8)\
		and not warn
	var want =  Vector2.ZERO
	if _advance:
		want = dir * ADVANCE_SPEED + side * _strafe * ADVANCE_DRIFT
	elif _strafe != 0.0 and not pinned:
		want = side * _strafe * lerpf(STRAFE_SPEED, STRAFE_FAST, profile.aggression)
	if want.length() > 0.5 and npc.planar_velocity().length() < STUCK_SPEED:
		_stuck += dt
		if _stuck >= STUCK_TIME:
			_stuck = 0.0
			if _advance:
				_advance = false
				npc.gun_up = true
				npc.running = true
				npc.combat_pace = GUN_UP_PACE
				_path_to(at + (me - at).normalized() * hold, true)
				_strafe_t = randf_range(STRAFE_GO.x, STRAFE_GO.y)
				return
			_strafe = - _strafe
			want = - want
	else:
		_stuck = 0.0
	if want != Vector2.ZERO and _low and not _advance:
		_step(want.limit_length(minf(Npc.CROUCH_PACE, AIM_PACE) if _shooting else Npc.CROUCH_PACE))
		npc.combat_crouch = true
		return
	if want != Vector2.ZERO:
		_kneel = false
		_low = false
		if _shooting and (profile.discipline >= 0.5 or bounding):
			want = want.limit_length(AIM_PACE)
		_step(want)
		return
	_step(Vector2.ZERO)
	npc.combat_crouch = _kneel and _low_ok and (w == null or not w.is_reloading())


func _edged(w: FPWeapon) -> bool:
	if (_open_l and _open_r) or warn or w == null or w.ammo <= 0 or w.is_reloading():
		_peek_t = 0.0
		return false
	return true


func _peek_step(dt: float, side: Vector2) -> bool:
	if _open_l == _open_r or _peek_t >= PEEK_TIME or _burst_left > 0:
		return false
	_peek_t += dt
	_kneel = false
	_low = false
	_advance = false
	peeks += 1
	_step(side * (1.0 if _open_r else -1.0) * (AIM_PACE if _shooting else PEEK_PACE))
	return true


func _peek_again(me: Vector3, at: Vector3, w: FPWeapon) -> bool:
	if lost_t >= PEEK_AGAIN or _seen_vel.length() > PEEK_STILL or w == null or w.ammo <= 0 or w.is_reloading():
		return false
	if _open_l == _open_r:
		_hold_still()
		return true
	var flat =  Vector2(at.x - me.x, at.z - me.z)
	var dir =  flat.normalized() if flat.length() > 0.01 else npc.facing()
	_step(Vector2( - dir.y, dir.x) * (1.0 if _open_r else -1.0) * PEEK_PACE)
	return true


func _bounds_apply() -> bool:
	if defend or warn or npc.posture == Npc.Posture.SWIM or npc.is_prone() or target == null:
		return false
	return Bodies.held(target) is FPWeapon


func _reset_bound(keep_move =  false) -> void :
	if not keep_move:
		_bound = Vector3.INF
		_bound_t = 0.0
		_flank = false
		_stop_t = 0.0
	_hold_t = -1.0
	_overwatch = 0.0
	_fallback = 0.0
	_pick_i = -1
	_rush_t = 0.0
	_rush_was = false
	_down_rush = false
	_leg_t = 0.0
	_pause_t = 0.0


func _drop_bound() -> void :
	if _bound != Vector3.INF:
		bound_ends[4] += 1
	_bound = Vector3.INF
	_flank = false
	_pick_i = -1
	_rush_t = 0.0


func _hold_time(far: bool, pushes: bool) -> float:
	var t =  randf_range(BOUND_HOLD.x, BOUND_HOLD.y) * lerpf(1.0, BOUND_HOLD_AGGRESSION, profile.aggression)
	if far:
		t *= BOUND_HOLD_FAR
	elif _squad().is_empty():
		t *= BOUND_HOLD_SOLO
	if _hit_t < UNDER_FIRE_TIME:
		t *= BOUND_HOLD_PRESSED
	if not pushes:
		t *= BOUND_HOLD_CALM
	return t


func cover_for(secs: float) -> void :
	_overwatch = maxf(_overwatch, secs)
	_hold_t = maxf(_hold_t, secs + randf_range(OVERWATCH_AFTER.x, OVERWATCH_AFTER.y))
	_pick_i = -1
	_strafe = 0.0
	overwatches += 1


func bound_left() -> float:
	return maxf(0.0, _bound_len - _bound_t) if _bound != Vector3.INF else 0.0


func _squad() -> Array[Npc]:
	var out: Array[Npc] = []
	if target == null or profile.teamwork < TEAM_TACTICS:
		return out
	var me =  npc.global_position
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or n.brain == null or n.brain.mode != NpcBrain.Mode.COMBAT:
			continue
		if n.brain.combat.target == null or not NpcSquads.allied(npc, n) or not n.is_walking():
			continue
		if me.distance_to(n.global_position) > NpcSquads.LINK:
			continue
		out.append(n)
	return out


func _fire_phase(dt: float, d: float, hold: float, range: Vector2, me: Vector3, at: Vector3, pushes: bool, 
		far: bool) -> bool:
	_fallback -= dt
	if _overwatch > 0.0:
		_strafe = 0.0
	if _hold_t < 0.0:
		_hold_t = _hold_time(far, pushes)
	_hold_t -= dt
	if _hold_t > BOUND_LEAD or _burst_left > 0:
		return false
	if _pick_i < 0:
		var mates =  _squad()
		var longest =  0.0
		var moving =  0
		for n in mates:
			var left =  n.brain.combat.bound_left()
			if left > 0.0:
				moving += 1
				longest = maxf(longest, left)
		if moving >= maxi(1, (mates.size() + 1) / MOVERS_PER):
			cover_for(longest)
			return false
		_start_pick(d, hold, range, me, at, pushes, far, mates.size() > moving)
	_pick_step(me, at)
	if _pick_i < BOUND_TRIES or _hold_t > 0.0:
		return false
	_pick_i = -1
	if _pick_best == Vector3.INF or not npc.mover.go(_pick_best):
		bound_fails += 1
		_hold_t = randf_range(BOUND_RETRY.x, BOUND_RETRY.y)
		_fallback = BOUND_FALLBACK
		_pick_k = BOUND_RETRY_K
		_side = - _side
		return false
	var flat =  Vector2(_pick_best.x - me.x, _pick_best.z - me.z).length()
	_bound = _pick_best
	_bound_t = 0.0
	_bound_slow = 0.0
	_bound_len = clampf(flat / _sprint_speed() + BOUND_OVER, BOUND_TIME.x, BOUND_TIME.y + BOUND_OVER)
	_flank = _pick_flank
	_hold_t = -1.0
	_kneel = false
	_low = false
	_strafe = 0.0
	_advance = false
	_asked = Vector3.INF
	bounds += 1
	_pick_k = 1.0
	if _flank:
		flanks += 1
		for n in _squad():
			if n.brain.combat.bound_left() <= 0.0:
				n.brain.combat.cover_for(_bound_len)
	npc.step_want = Vector2.INF
	npc.running = true
	npc.combat_crouch = false
	return true


func _sprint_speed() -> float:
	return maxf(1.0, minf(npc.run_speed, npc.run_cap) * ArmorKit.speed_mul(DollArmor.kg_of(npc.ragdoll)))


func _start_pick(d: float, hold: float, range: Vector2, me: Vector3, at: Vector3, pushes: bool, far: bool, 
		covered: bool) -> void :
	var flat =  Vector2(at.x - me.x, at.z - me.z)
	_pick_dir = flat / maxf(flat.length(), 0.01)
	_pick_i = 0
	_pick_best = Vector3.INF
	_pick_cost = INF
	_pick_flank = pushes and covered
	_pick_sign = _side
	if _pick_flank:
		var mid =  Vector2.ZERO
		var count =  0
		for n in _squad():
			if n.brain.combat.bound_left() <= 0.0:
				mid += Vector2(n.global_position.x - at.x, n.global_position.z - at.z)
				count += 1
		var from =  - _pick_dir
		var c =  from.cross(mid / maxi(count, 1))
		if absf(c) > 0.5:
			_pick_sign = signf(c)
		_pick_arc = FLANK_ARC
	elif pushes and far:
		_pick_arc = ADVANCE_ARC
	else:
		_pick_arc = SHIFT_ARC
	_pick_len = _sprint_speed() * randf_range(BOUND_TIME.x, BOUND_TIME.y) * BOUND_STRAIGHT * _pick_k
	_pick_keep = hold if _pick_arc == ADVANCE_ARC else d
	if _pick_arc != ADVANCE_ARC:
		_pick_len = minf(_pick_len, d * BOUND_CLOSE_K)
	else:
		_pick_len = minf(_pick_len, maxf(d - _pick_keep, 0.0) * ADVANCE_CLOSE_K + ADVANCE_CLOSE_ADD)
	_pick_near = maxf(hold * BOUND_NEAR_K, BOUND_NEAR)
	_pick_far = maxf(range.y, d) if pushes and far else range.y
	if d < _pick_near:
		_pick_near = d * 0.8


func _pick_step(me: Vector3, at: Vector3) -> void :
	var nav =  npc.nav
	if nav == null or not nav.ready_at(me):
		_pick_i = BOUND_TRIES
		return
	var f =  Engine.get_physics_frames()
	if f != _budget_frame:
		_budget_frame = f
		_budget_used = 0
	var n =  0
	while _pick_i < BOUND_TRIES and n < BOUND_PER_THINK and _budget_used < BOUND_BUDGET:
		_pick_eval(nav, me, at, _pick_i)
		_pick_i += 1
		n += 1
		_budget_used += 1


func _pick_eval(nav: NavWorld, me: Vector3, at: Vector3, i: int) -> void :
	var sign =  _pick_sign
	var k =  float(i) / float(BOUND_TRIES - 1)
	var cost =  0.0
	if not _pick_flank:
		if i % 2 == 1:
			sign = - sign
			cost += OFF_SIDE
		k = float(i / 2) / float(BOUND_TRIES / 2 - 1)
	var ang =  lerpf(_pick_arc.x, _pick_arc.y, k) * sign
	cost += absf(k - 0.5)
	var dir =  _pick_dir.rotated(ang)
	var p =  nav.closest(Vector3(me.x + dir.x * _pick_len, me.y, me.z + dir.y * _pick_len))
	if absf(p.y - me.y) > BOUND_CLIMB:
		return
	var run =  Vector2(p.x - me.x, p.z - me.z).length()
	if run < _pick_len * BOUND_SHORT:
		return
	var left =  Vector2(p.x - at.x, p.z - at.z).length()
	if left < _pick_near * BOUND_NEAR_HARD or left > _pick_far + BOUND_FAR_SLACK:
		return
	cost += maxf(0.0, _pick_near - left) * BOUND_NEAR_COST + maxf(0.0, left - _pick_far) * BOUND_FAR_COST
	cost += absf(left - _pick_keep) * KEEP_COST
	var seg =  Vector2(p.x - me.x, p.z - me.z)
	var rel =  Vector2(at.x - me.x, at.z - me.z)
	var gap =  (rel - seg * clampf(rel.dot(seg) / maxf(seg.length_squared(), 0.01), 0.0, 1.0)).length()
	cost += maxf(0.0, _pick_near - gap) * PASS_COST
	for m in Npc.all:
		if m == npc or not is_instance_valid(m) or not NpcSquads.allied(npc, m) or Bodies.dead(m):
			continue
		var there =  m.brain.combat._bound if m.brain != null and m.brain.combat._bound != Vector3.INF else m.global_position
		if there.distance_to(p) < BOUND_ALLY_GAP:
			cost += ALLY_NEAR
			break
	if cost >= _pick_cost:
		return
	var mark =  Bodies.mark(target)
	if not _clear(p + Vector3.UP * VANTAGE_EYE, mark, Bodies.sight_skip(target)):
		cost += NO_SHOT
	elif not _clear(Bodies.eye(target), p + Vector3.UP * 0.9, Bodies.rids(target)):
		cost -= COVER_BONUS
	if cost < _pick_cost:
		_pick_cost = cost
		_pick_best = p


func _bounding(dt: float) -> bool:
	_bound_t += dt
	var me =  npc.global_position
	var spd =  npc.planar_velocity().length()
	_bound_slow = _bound_slow + dt if spd < BOUND_STUCK_SPEED and _bound_t > 0.5 else 0.0
	var arrived =  Vector2(_bound.x - me.x, _bound.z - me.z).length() < BOUND_ARRIVE
	var why =  0 if arrived else (1 if _bound_t >= _bound_len else (2 if _bound_slow >= BOUND_STUCK else 3))
	if why < 3 or (npc.mover.status != NpcMover.Status.MOVING and _bound_t > 0.2):
		bound_ends[why] += 1
		_end_bound()
		return false
	npc.step_want = Vector2.INF
	npc.running = true
	npc.gun_up = false
	npc.combat_pace = 0.0
	npc.combat_crouch = false
	npc.combat_face = Vector3.INF
	return true


func _end_bound() -> void :
	_bound = Vector3.INF
	_stop_t = BOUND_STOP
	_flank = false
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()
	_asked = Vector3.INF
	_hold_t = -1.0
	_strafe = 0.0
	_advance = false
	_strafe_t = randf_range(BOUND_SETTLE.x, BOUND_SETTLE.y)
	_kneel = npc.global_position.distance_to(Bodies.feet(target)) >= KNEEL_RANGE\
	and randf() < BOUND_KNEEL.x + BOUND_KNEEL.y * profile.discipline


func _target_reloading() -> bool:
	var w =  Bodies.held(target)
	return w is FPWeapon and (w as FPWeapon).is_reloading()


func _rush(dt: float, d: float, hold: float, me: Vector3, at: Vector3, pushes: bool) -> bool:
	var reloading =  visible and _target_reloading()
	if reloading and not _rush_was and _rush_t <= 0.0 and pushes and d > maxf(hold * BOUND_NEAR_K, RUSH_MIN)\
	and d < RUSH_RANGE and randf() < RUSH_CHANCE.x + RUSH_CHANCE.y * profile.aggression:
		var goal =  at + (me - at).normalized() * maxf(hold * 0.5, RUSH_STOP)
		var nav =  npc.nav
		if nav != null and nav.ready_at(me) and npc.mover.go(nav.closest(goal)):
			if _bound != Vector3.INF:
				bound_ends[4] += 1
			_bound = Vector3.INF
			_pick_i = -1
			_rush_t = RUSH_CAP
			_rush_goal = goal
			_asked = Vector3.INF
			rushes += 1
	_rush_was = reloading
	if _rush_t <= 0.0:
		return false
	_rush_t -= dt
	var flat =  Vector2(_rush_goal.x - me.x, _rush_goal.z - me.z).length()
	if not reloading or _rush_t <= 0.0 or flat < BOUND_ARRIVE or npc.mover.status != NpcMover.Status.MOVING:
		_rush_t = 0.0
		_end_bound()
		return false
	npc.step_want = Vector2.INF
	npc.running = true
	npc.combat_crouch = false
	npc.combat_face = Vector3.INF
	return true


func _legs(dt: float) -> bool:
	if not visible or not (Bodies.held(target) is FPWeapon):
		_leg_t = 0.0
		return false
	if _pause_t > 0.0:
		_pause_t -= dt
		_hold_still()
		return true
	if _leg_len <= 0.0:
		_leg_len = randf_range(BOUND_TIME.x, BOUND_TIME.y)
	if npc.planar_velocity().length() > 3.0:
		_leg_t += dt
	if _leg_t >= _leg_len:
		_leg_t = 0.0
		_leg_len = randf_range(BOUND_TIME.x, BOUND_TIME.y)
		_pause_t = randf_range(LEG_PAUSE.x, LEG_PAUSE.y)
		_hold_still()
		return true
	return false


func _hold_angle(dt: float, me: Vector3) -> bool:
	if _angle_t == INF:
		var mates =  _squad()
		var held =  false
		for n in mates:
			var c =  n.brain.combat
			if c._angle_t > 0.0 and c._angle_t != INF:
				held = true
		if mates.is_empty():
			_angle_t = randf_range(ANGLE_SOLO.x, ANGLE_SOLO.y) * lerpf(0.5, 1.0, profile.discipline)
		elif not held:
			_angle_t = randf_range(ANGLE_HOLD.x, ANGLE_HOLD.y) * lerpf(0.6, 1.2, profile.discipline)
		else:
			_angle_t = 0.0
			_split = (1.0 if npc.get_instance_id() % 2 == 0 else -1.0) * randf_range(SPLIT_OFF.x, SPLIT_OFF.y)
			splits += 1
		if _angle_t > 0.0:
			angle_holds += 1
			_angle_at = seen_at
			_angle_low = _clear(_low_eye(), _angle_at + Vector3.UP * CHEST, Bodies.sight_skip(target))
	if _angle_t <= 0.0:
		return false
	_angle_t -= dt
	_hold_still()
	npc.combat_crouch = _angle_low and profile.discipline >= 0.5 and me.distance_to(_angle_at) >= KNEEL_RANGE * 0.5
	return true


func _search_lost(dt: float, me: Vector3) -> void :
	if senses():
		_sweep(dt, me)
		return
	_search_t -= dt
	if _search == Vector3.INF or _search_t <= 0.0 or me.distance_to(_search) < 1.5:
		_search_t = SEARCH_REFRESH
		var flat_v =  Vector3(_seen_vel.x, 0.0, _seen_vel.z)
		var guess =  seen_at + flat_v * minf(lost_t, SEARCH_GUESS)
		var knows =  profile.hostile or sworn(target)
		if knows and (lost_t > SEARCH_GUESS + 0.5 or me.distance_to(seen_at) < 2.0):
			var feet =  Bodies.feet(target)
			var err =  me.distance_to(feet) * SEARCH_ERROR
			var ang =  randf() * TAU
			guess = feet + Vector3(sin(ang), 0.0, cos(ang)) * randf() * err
		if _split != 0.0 and me.distance_to(guess) > SPLIT_FAR:
			var to =  guess - me
			var side =  Vector3( - to.z, 0.0, to.x).normalized()
			var off =  guess + side * _split
			if npc.nav != null:
				off = npc.nav.closest(off)
			guess = off
		_search = guess
	var near =  me.distance_to(_search) <= SEARCH_NEAR and hands() != null and hands().gun() != null
	npc.gun_up = near
	npc.combat_pace = GUN_UP_PACE if near else 0.0
	_path_to(_search, true)


func _sweep(dt: float, me: Vector3) -> void :
	if seen_at == Vector3.INF:
		_hold_still()
		return
	if _sweep_from == Vector3.INF or _sweep_from.distance_to(seen_at) > GOAL_SAME:
		_sweep_from = seen_at
		_swept.clear()
		_search = Vector3.INF
		_scan_t = 0.0
	if _scan_t > 0.0:
		_scan_t -= dt
		_hold_still()
		_scan_look(dt, me)
		if _scan_t <= 0.0:
			_search = _sweep_pick(me)
			_search_t = me.distance_to(_search) / SWEEP_PACE + SWEEP_SLACK if _search != Vector3.INF else 0.0
			if _search == Vector3.INF:
				_scan_t = randf_range(SWEEP_SCAN.x, SWEEP_SCAN.y)
		return
	if _search == Vector3.INF:
		var flat_v =  Vector3(_seen_vel.x, 0.0, _seen_vel.z)
		var ahead =  flat_v * SEARCH_GUESS
		if ahead.length() > SWEEP_AHEAD:
			ahead = ahead.normalized() * SWEEP_AHEAD
		_search = seen_at + ahead
		if npc.nav != null:
			_search = npc.nav.closest(_search)
		_search_t = me.distance_to(_search) / SWEEP_PACE + SWEEP_SLACK
	_search_t -= dt
	var flat =  Vector2(_search.x - me.x, _search.z - me.z)
	if flat.length() < SWEEP_ARRIVE or _search_t <= 0.0:
		_swept.append(_search)
		_scan_t = randf_range(SWEEP_SCAN.x, SWEEP_SCAN.y)
		_scan_turn = 0.0
		_scan_side = 1.0 if randf() < 0.5 else -1.0
		var out =  Vector3(_search.x - _sweep_from.x, 0.0, _search.z - _sweep_from.z)
		if out.length() < 0.5:
			out = Vector3(flat.x, 0.0, flat.y) if flat.length() > 0.1 else Vector3(npc.facing().x, 0.0, npc.facing().y)
		_scan_dir = out.normalized()
		_hold_still()
		return
	_scan_face = _search + Vector3.UP * 1.5
	var near =  me.distance_to(_search) <= SEARCH_NEAR and hands() != null and hands().gun() != null
	npc.gun_up = near
	npc.combat_pace = GUN_UP_PACE if near else 0.0
	_path_to(_search, true)


func _scan_look(dt: float, me: Vector3) -> void :
	_scan_turn -= dt
	if _scan_turn <= 0.0:
		_scan_turn = randf_range(SWEEP_TURN.x, SWEEP_TURN.y)
		_scan_side = - _scan_side
		var a =  atan2(_scan_dir.x, _scan_dir.z) + _scan_side * randf_range(SWEEP_YAW.x, SWEEP_YAW.y)
		_scan_face = me + Vector3(sin(a), 0.0, cos(a)) * 8.0 + Vector3.UP * 1.5


func _sweep_pick(me: Vector3) -> Vector3:
	var r =  lerpf(SWEEP_RADIUS.x, SWEEP_RADIUS.y, clampf(lost_t / SWEEP_GROW, 0.0, 1.0))
	var eye =  npc.avatar.eye_position()
	var skip =  Bodies.sight_skip(target)
	var head =  Vector3(_seen_vel.x, 0.0, _seen_vel.z)
	var mates =  _squad()
	var best =  Vector3.INF
	var best_s =  - INF
	for i in SWEEP_TRIES:
		var a =  randf() * TAU
		var p =  _sweep_from + Vector3(sin(a), 0.0, cos(a)) * randf_range(r * 0.3, r)
		if npc.nav != null:
			p = npc.nav.closest(p)
		if p.distance_to(_sweep_from) > r * 1.4 or p.distance_to(me) < SWEEP_ARRIVE * 2.0:
			continue
		var done =  false
		for q in _swept:
			if q.distance_to(p) < SWEEP_SPACING:
				done = true
				break
		if done:
			continue
		var sc =  - me.distance_to(p) / maxf(r, 1.0) * SWEEP_FAR_COST
		if head.length() > 0.5:
			sc += (p - _sweep_from).normalized().dot(head.normalized()) * SWEEP_HEADING
		if not _clear(eye, p + Vector3.UP * CHEST, skip):
			sc += SWEEP_HIDDEN
		for n in mates:
			var o: Vector3 = n.brain.combat._search
			if o != Vector3.INF and o.distance_to(p) < SWEEP_SPACING * 1.5:
				sc -= SWEEP_SHARED
		if sc > best_s:
			best_s = sc
			best = p
	return best


func _kite(me: Vector3, at: Vector3) -> void :
	kites += 1
	_kneel = false
	_low = false
	_advance = false
	_drop_bound()
	var flat =  Vector2(me.x - at.x, me.z - at.z)
	var away =  flat.normalized() if flat.length() > 0.01 else - npc.facing()
	if _strafe == 0.0:
		_strafe = 1.0 if randf() < 0.5 else -1.0
	npc.running = true
	npc.combat_pace = KITE_SPEED
	npc.combat_back = true
	_step((away + Vector2( - away.y, away.x) * _strafe * KITE_SIDE).normalized() * KITE_SPEED)


func _step(v: Vector2) -> void :
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()
	_asked = Vector3.INF
	npc.step_want = v


func _hold_still() -> void :
	_step(Vector2.ZERO)


func _path_to(goal: Vector3, run: bool) -> void :
	npc.step_want = Vector2.INF
	npc.running = run
	var same =  _asked != Vector3.INF and _asked.distance_to(goal) <= GOAL_SAME
	if same and (npc.mover.status == NpcMover.Status.MOVING or _go_fail > 0.0):
		return
	_asked = goal
	if not _go(goal):
		_go_fail = GO_RETRY


func _go(goal: Vector3) -> bool:
	var nav =  npc.nav
	if nav == null or not nav.ready_at(npc.global_position):
		return false
	var p =  nav.closest(goal)
	if npc.global_position.distance_to(p) < 0.3:
		npc.mover.stop()
		return false
	if npc.mover.go(p):
		return true
	var look =  Bodies.chest(target) if target != null and is_instance_valid(target) else p + Vector3.UP * CHEST
	return go_near(p, look)


func go_near(goal: Vector3, look: Vector3) -> bool:
	var nav =  npc.nav
	var me =  npc.global_position
	if nav == null or not nav.ready_at(me):
		return false
	var v =  _vantage_point(look)
	if v != Vector3.INF and me.distance_to(v) > 1.0 and npc.mover.go(v):
		return true
	var route =  nav.path(nav.closest(me), goal)
	if route.size() < 2:
		return false
	var end =  route[route.size() - 1]
	if end.distance_to(goal) < me.distance_to(goal) - GOAL_SAME and me.distance_to(end) > 1.0:
		return npc.mover.go(end)
	return false


func _vantage_point(look: Vector3) -> Vector3:
	if _vantage_for != Vector3.INF and _vantage_for.distance_to(look) < 3.0 and _clock - _vantage_t < VANTAGE_KEEP:
		return _vantage
	_vantage_for = look
	_vantage_t = _clock
	_vantage = Vector3.INF
	var nav =  npc.nav
	var me =  npc.global_position
	var start =  nav.closest(me)
	var skip: Array[RID] = []
	if target != null and is_instance_valid(target):
		skip = Bodies.sight_skip(target)
	var best_cost =  INF
	for i in VANTAGE_TRIES:
		var ang =  randf() * TAU
		var r =  randf_range(VANTAGE_RING.x, VANTAGE_RING.y)
		var p =  nav.closest(Vector3(look.x, me.y, look.z) + Vector3(sin(ang), 0.0, cos(ang)) * r)
		if p.distance_to(look) > ENGAGE_MAX or not _clear(p + Vector3.UP * VANTAGE_EYE, look, skip):
			continue
		if not nav.may_reach(start, p):
			continue
		var route =  nav.path(start, p)
		if not nav.reaches(route, p):
			continue
		var length =  0.0
		for k in range(route.size() - 1):
			length += route[k].distance_to(route[k + 1])
		if length < best_cost:
			best_cost = length
			_vantage = p
	return _vantage


func _cover_logic(dt: float, w: FPWeapon) -> bool:
	if profile.fearless or defend or npc.posture == Npc.Posture.SWIM:
		return false
	if _cover != Vector3.INF:
		var there =  npc.global_position.distance_to(_cover) < (COVER_LOW_ARRIVE if _cover_low else 0.8)
		if there:
			_cover_low = false
			_step(Vector2.ZERO)
			npc.combat_crouch = true
			if _cover_reload:
				if w != null and not w.is_reloading() and w.ammo >= int(w.stats.mag):
					if _cover_hold <= 0.0:
						_leave_cover()
						return false
					_cover_reload = false
					return true
				if w != null and not w.is_reloading():
					w.reload()
				_cover_hold -= dt
				if _cover_hold <= - COVER_RELOAD_WAIT:
					_leave_cover()
					return true
				_try_shift(dt)
				return true
			_cover_hold -= dt
			if _cover_hold <= 0.0:
				_leave_cover()
				return false
			_try_shift(dt)
			return true
		if _cover_reload and visible and w != null and not w.is_reloading() and w.ammo >= int(w.stats.mag):
			_leave_cover()
			return false
		if _cover_low:
			if not _low_step(dt, _cover):
				_cover_low = false
				if not npc.mover.go(_cover):
					_leave_cover()
					return false
			return true
		if npc.mover.status != NpcMover.Status.MOVING:
			_leave_cover()
			return false
		npc.step_want = Vector2.INF
		npc.combat_crouch = false
		npc.running = true
		if bound_on:
			npc.combat_face = Vector3.INF
		return true
	if _cover_gap > 0.0 or w == null:
		return false
	var low =  w.ammo <= 0
	var pressed =  (NpcSquads.aiming_at(target, npc) or _hit_t < UNDER_FIRE_TIME)\
	and Bodies.vigor(npc) < COVER_VIGOR + 0.4 * (1.0 - profile.bravery)
	if not low and not pressed:
		return false
	var spot =  _find_cover()
	if spot == Vector3.INF:
		_cover_gap = 2.0
		return false
	_cover = spot
	_cover_reload = low
	_cover_hold = COVER_HOLD * (1.6 - profile.aggression)
	_cover_shift_t = randf_range(COVER_SHIFT.x, COVER_SHIFT.y)
	_low_stuck = 0.0
	_cover_low = (low or npc.posture == Npc.Posture.CROUCH) and npc.global_position.distance_to(spot) <= COVER_LOW\
	and not npc.nav.crosses_wall(npc.global_position, spot)
	if _cover_low:
		low_covers += 1
		if low and not w.is_reloading():
			w.reload()
		_low_step(0.0, spot)
		return true
	npc.step_want = Vector2.INF
	npc.combat_crouch = false
	npc.running = true
	if bound_on:
		npc.combat_face = Vector3.INF
	npc.mover.go(spot)
	return true


func _leave_cover() -> void :
	_cover = Vector3.INF
	_cover_low = false
	_cover_reload = false
	_cover_gap = COVER_GAP * (1.4 - profile.aggression * 0.8)
	_move_t = 0.0
	npc.combat_crouch = false


func _low_step(dt: float, goal: Vector3) -> bool:
	var me =  npc.global_position
	var flat =  Vector2(goal.x - me.x, goal.z - me.z)
	var dist =  flat.length()
	npc.running = false
	npc.combat_crouch = true
	if npc.planar_velocity().length() < STUCK_SPEED:
		_low_stuck += dt
		if _low_stuck > LOW_STUCK:
			return false
	else:
		_low_stuck = 0.0
	_step(flat / maxf(dist, 0.01) * minf(Npc.CROUCH_PACE, maxf(dist * 2.0, 0.4)))
	return true


func _try_shift(dt: float) -> void :
	_cover_shift_t -= dt
	if _cover_shift_t > 0.0:
		return
	_cover_shift_t = randf_range(COVER_SHIFT.x, COVER_SHIFT.y)
	var shift =  _shift_spot()
	if shift != Vector3.INF:
		_cover = shift
		_cover_low = true
		_low_stuck = 0.0
		cover_shifts += 1


func _shift_spot() -> Vector3:
	var nav =  npc.nav
	var me =  npc.global_position
	if nav == null or target == null or not nav.ready_at(me):
		return Vector3.INF
	if not visible and seen_at == Vector3.INF:
		return Vector3.INF
	var at =  Bodies.feet(target) if visible else seen_at
	var to =  Vector2(at.x - me.x, at.z - me.z)
	if to.length() < 1.0:
		return Vector3.INF
	var side =  Vector2( - to.y, to.x).normalized()
	var eye =  Bodies.eye(target) if visible else seen_at + Vector3.UP * 1.6
	var skip =  Bodies.rids(target)
	for flip: float in [_side, - _side]:
		for r: float in [randf_range(COVER_SHIFT_DIST.x, COVER_SHIFT_DIST.y), randf_range(COVER_SHIFT_NEAR.x, COVER_SHIFT_NEAR.y)]:
			var want =  me + Vector3(side.x, 0.0, side.y) * r * flip
			var p =  nav.closest(want)
			if Vector2(p.x - want.x, p.z - want.z).length() > 0.25 or nav.crosses_wall(me, p):
				continue
			if _clear(eye, p + Vector3.UP * 1.0, skip):
				continue
			_side = flip
			return p
	return Vector3.INF


func _find_cover() -> Vector3:
	var nav =  npc.nav
	var me =  npc.global_position
	if nav == null or not nav.ready_at(me):
		return Vector3.INF
	var eye =  Bodies.eye(target) if visible else seen_at + Vector3.UP * 1.6
	var start =  nav.closest(me)
	var best =  Vector3.INF
	var best_cost =  INF
	var skip =  Bodies.rids(target)
	for i in COVER_TRIES:
		var ang =  randf() * TAU
		var r =  randf_range(COVER_RING.x, COVER_RING.y)
		var p =  nav.closest(me + Vector3(sin(ang), 0.0, cos(ang)) * r)
		if p.distance_to(me) < 1.5:
			continue
		if _clear(eye, p + Vector3.UP * 1.0, skip):
			continue
		if not nav.may_reach(start, p):
			continue
		var route =  nav.path(start, p)
		if not nav.reaches(route, p):
			continue
		var length =  0.0
		for k in range(route.size() - 1):
			length += route[k].distance_to(route[k + 1])
		var toward =  (p - me).normalized().dot((Bodies.feet(target) - me).normalized())
		var cost =  length + maxf(0.0, toward) * 4.0
		if _clear(eye, p + Vector3.UP * 1.5, skip):
			cost += 2.0
		if cost < best_cost:
			best_cost = cost
			best = p
	return best
