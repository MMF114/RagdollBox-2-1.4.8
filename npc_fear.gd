class_name NpcFear
extends RefCounted

enum Tier{CALM, ALERT, EVACUATE, FLEE}

const ALERT =  0.1
const EVACUATE =  0.35
const JOG =  0.5
const FLEE =  0.6
const HYST =  0.1
const ALERT_END =  0.15
const K =  Vector2(1.5, 0.5)
const FREEZE_K =  Vector2(1.3, 0.6)
const SELF_SPREAD =  Vector2(0.8, 1.2)
const QUIET =  2.0
const HALF_LIFE =  7.5
const HABIT =  0.8
const HABIT_WINDOW =  5.0
const AFTER =  60.0
const AFTER_K =  1.3
const DISTRUST =  180.0
const DANGER_TIME =  120.0
const DANGER_NEAR =  25.0
const DANGER_COST =  6.0
const DANGER_MAX =  6

const SHOT_BASE =  0.05
const SHOT_LOUD =  0.12
const SHOT_NEAR =  0.45
const WHIZZ =  0.6
const HIT =  0.8
const STRUCK =  0.6
const WITNESS =  0.5
const WITNESS_DOWN =  0.2
const AIM_OTHER =  0.35
const CORPSE =  0.3
const CORPSE_FRESH =  0.1
const FRESH_BODY =  60.0
const CRY =  0.15
const CROWD_RATE =  1.0
const CROWD_N0 =  2.0
const CROWD_HALF =  0.5
const WARY_RANGE =  18.0
const WARY_DRAWN =  6.4
const WARY_CARRIED =  3.7
const WARY_SPEED =  0.4
const WARY_TOUCH =  2.0
const CHARGE =  2.8
const ZOMBIE =  0.6
const BLAST_NEAR =  0.8
const BLAST_MID =  0.5
const BLAST_FAR =  0.2
const AIMED_FLOOR =  0.8
const BETRAYED =  0.6

const FID_GUN =  20.0
const FID_MELEE =  6.4
const FID_HANDS =  3.7
const FID_LEAD =  1.5

const FREEZE_BODY =  Vector2(1.0, 2.0)
const FREEZE_BODY_MAX =  2.0
const FREEZE_WITNESS =  Vector2(0.4, 1.2)
const FREEZE_JUMP =  0.3

var value =  0.0
var k =  1.0
var freeze_k =  1.0
var peak =  0.0

var _clock =  0.0
var _quiet =  0.0
var _habit =  {}
var _after =  - INF
var _distrust =  {}
var _danger: Array = []


func setup(profile: NpcProfile) -> void :
	var b =  profile.bravery if profile != null else 0.1
	var self_k =  randf_range(SELF_SPREAD.x, SELF_SPREAD.y)
	k = lerpf(K.x, K.y, b) * self_k
	freeze_k = lerpf(FREEZE_K.x, FREEZE_K.y, b) * self_k
	if profile != null and profile.fear_k > 0.0:
		k = profile.fear_k
	if profile != null and profile.freeze_k > 0.0:
		freeze_k = profile.freeze_k


func add(dv: float, kind =  "") -> float:
	if dv <= 0.0:
		return 0.0
	if kind != "":
		var h: Array = _habit.get(kind, [0, - INF])
		var n =  int(h[0]) + 1 if _clock - float(h[1]) <= HABIT_WINDOW else 1
		_habit[kind] = [n, _clock]
		dv *= pow(HABIT, n - 1)
	var gain =  dv * k * (AFTER_K if _clock < _after else 1.0)
	value = minf(1.0, value + gain)
	_quiet = 0.0
	_noted()
	return gain


func raise_to(v: float) -> void :
	if v > value:
		value = minf(1.0, v)
	_quiet = 0.0
	_noted()


func _noted() -> void :
	peak = maxf(peak, value)
	if value >= FLEE:
		_after = _clock + AFTER


func tick(dt: float, threat_seen: bool) -> void :
	_clock += dt
	if threat_seen:
		_quiet = 0.0
		return
	_quiet += dt
	if _quiet > QUIET and value > 0.0:
		value *= pow(0.5, dt / HALF_LIFE)
		if value < 0.005:
			value = 0.0


func calm_down() -> void :
	value = 0.0
	_quiet = QUIET


func tier_of(cur: int) -> int:
	var up =  Tier.FLEE if value >= FLEE else (Tier.EVACUATE if value >= EVACUATE else (Tier.ALERT if value >= ALERT else Tier.CALM))
	if up >= cur:
		return up
	var lines =  [0.0, ALERT, EVACUATE, FLEE]
	var t =  cur
	while t > up and value < float(lines[t]) - HYST:
		t -= 1
	return t


static func crowd(running: float, watching: float, calm: float) -> float:
	var s =  (running + CROWD_HALF * watching - calm) / (running + watching + calm + CROWD_N0)
	return CROWD_RATE * maxf(s, 0.0)


static func fid(kind: String, fear: float, closing: float) -> float:
	var base =  FID_HANDS
	if kind == "gun":
		base = FID_GUN
	elif kind == "melee":
		base = FID_MELEE
	return base * (1.0 + fear) + FID_LEAD * maxf(closing, 0.0)


func freeze_for(range_s: Vector2, cap =  INF) -> float:
	return minf(randf_range(range_s.x, range_s.y) * freeze_k, cap)


func distrust(by: Node) -> void :
	if by != null:
		_distrust[by.get_instance_id()] = _clock + DISTRUST


func distrusts(by: Node) -> bool:
	return by != null and float(_distrust.get(by.get_instance_id(), - INF)) > _clock


func mark_danger(at: Vector3) -> void :
	if at == Vector3.INF:
		return
	for d in _danger:
		if (d[0] as Vector3).distance_to(at) < DANGER_NEAR * 0.5:
			d[0] = at
			d[1] = _clock + DANGER_TIME
			return
	_danger.append([at, _clock + DANGER_TIME])
	if _danger.size() > DANGER_MAX:
		_danger.pop_front()


func danger_cost(p: Vector3) -> float:
	var cost =  0.0
	for i in range(_danger.size() - 1, -1, -1):
		var d: Array = _danger[i]
		if float(d[1]) <= _clock:
			_danger.remove_at(i)
			continue
		var gap =  Vector2(p.x - (d[0] as Vector3).x, p.z - (d[0] as Vector3).z).length()
		if gap < DANGER_NEAR:
			cost += DANGER_COST * (1.0 - gap / DANGER_NEAR)
	return cost


func shaken() -> bool:
	return _clock < _after


func forget(id: int) -> void :
	_distrust.erase(id)


static var _dead_since =  {}


static func note_dead(id: int) -> void :
	if _dead_since.has(id):
		return
	if _dead_since.size() > 256:
		_dead_since.clear()
	_dead_since[id] = Engine.get_physics_frames()


static func death_age(id: int) -> float:
	if not _dead_since.has(id):
		return INF
	return float(Engine.get_physics_frames() - int(_dead_since[id])) / float(Engine.physics_ticks_per_second)
