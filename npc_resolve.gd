class_name NpcResolve
extends RefCounted

const SHOCK_HALF =  6.0
const DRAW_SHOCK =  0.9
const DRAW_STEP =  1.15
const DRAW_KEEP =  2.0
const SHOWN_K =  0.6
const MATCHED_K =  0.35
const DISARM_SPIRIT =  0.5
const HURT_SHOCK =  1.2
const DOWN_SHOCK =  0.3
const NERVE =  1.25
const NEAR =  3.0
const FAR =  12.0
const FAR_K =  0.5
const HOSTILE =  0.35
const LAW =  0.3
const AGGRESSION =  0.5
const SWORN =  0.6
const ARMED =  0.5
const CONTACT =  2.5
const CONTACT_GAIN =  0.6
const CORNERED =  0.5
const START =  0.1
const HOLD =  -0.15
const RALLY =  0.4
const RALLY_WAIT =  Vector2(8.0, 3.0)
const REACT =  Vector2(0.5, 0.22)
const LIMIT =  2.0

var combat: NpcCombat
var npc: Npc
var shock =  0.0
var spirit =  0.0
var breaks =  0
var alarms =  0

var _clock =  0.0
var _drawn =  {}
var _broke =  {}
var _vigor =  1.0
var _downs =  -1


func forget(id: int) -> void :
	_drawn.erase(id)
	_broke.erase(id)


func _init(owner: NpcCombat) -> void :
	combat = owner
	npc = owner.npc


func nerve() -> float:
	var p =  combat.profile
	return maxf(0.1, NERVE - (p.bravery if p != null else 0.1))


func lean() -> float:
	var p =  combat.profile
	if p == null:
		return -1.0
	var v =  2.0 * p.bravery - 1.0 + AGGRESSION * (p.aggression - 0.5)
	if p.hostile:
		v += HOSTILE
	if p.law:
		v += LAW
	return v


func tick(dt: float) -> void :
	_clock += dt
	var k =  pow(0.5, dt / SHOCK_HALF)
	shock *= k
	spirit *= k
	var v =  Bodies.vigor(npc)
	if v < _vigor:
		shock = minf(LIMIT, shock + (_vigor - v) * HURT_SHOCK * nerve())
	_vigor = v
	if _downs >= 0 and npc.downs > _downs:
		shock = minf(LIMIT, shock + DOWN_SHOCK * nerve())
	_downs = npc.downs
	for id in _drawn.keys():
		if not is_instance_valid(instance_from_id(id)):
			_drawn.erase(id)
	for id in _broke.keys():
		if not is_instance_valid(instance_from_id(id)):
			_broke.erase(id)


func meet(by: Node3D) -> void :
	if by == null or not is_instance_valid(by):
		return
	var id =  by.get_instance_id()
	if not _drawn.has(id):
		_drawn[id] = [NpcSquads.power(Bodies.held(by)), _clock]


func watch(by: Node3D) -> bool:
	if by == null or not is_instance_valid(by) or Bodies.down(by):
		return false
	var id =  by.get_instance_id()
	var now =  NpcSquads.power(Bodies.held(by))
	var e: Array = _drawn.get(id, [])
	if e.is_empty():
		_drawn[id] = [now, _clock]
		return false
	var was =  float(e[0])
	if now >= was:
		_drawn[id] = [now, _clock]
		if now < was * DRAW_STEP:
			return false
		_drew(by, was, now)
		return true
	if _clock - float(e[1]) >= DRAW_KEEP:
		_drawn[id] = [now, _clock]
		if now * DRAW_STEP < was:
			spirit = minf(LIMIT, spirit + DISARM_SPIRIT * log(was / now) / log(2.0))
	return false


func _drew(by: Node3D, was: float, now: float) -> void :
	var gain =  log(now / was) / log(2.0) * DRAW_SHOCK * nerve()
	if NpcSquads.potential(npc) >= now:
		gain *= MATCHED_K
	var d =  npc.global_position.distance_to(Bodies.feet(by))
	gain *= lerpf(1.0, FAR_K, clampf((d - NEAR) / (FAR - NEAR), 0.0, 1.0))
	for w in Bodies.shown(by):
		if w != Bodies.held(by) and NpcSquads.power(w) >= now:
			gain *= SHOWN_K
			break
	shock = minf(LIMIT, shock + gain)
	alarms += 1


func reaction() -> float:
	var s =  combat.profile.skill if combat.profile != null else 0.5
	return lerpf(REACT.x, REACT.y, s)


func margin(by: Node3D) -> float:
	var m =  log(maxf(NpcSquads.confidence(npc, by), 0.01)) / log(2.0) + lean() + spirit - shock
	if combat.profile == null or by == null or not is_instance_valid(by):
		return m
	if NpcSquads.foes(npc, by):
		m += SWORN
	if combat.fights_back(by):
		m += ARMED
	var d =  npc.global_position.distance_to(Bodies.feet(by))
	if d <= CONTACT and not combat.has_gun() and Bodies.held(by) is FPWeapon and not NpcSquads.aiming_at(by, npc):
		m += CONTACT_GAIN * combat.profile.aggression
	if combat.brain.cowering:
		m += CORNERED * combat.profile.aggression
	return m


func broke(by: Node3D) -> void :
	if by == null or not is_instance_valid(by):
		return
	breaks += 1
	var b =  combat.profile.bravery if combat.profile != null else 0.1
	_broke[by.get_instance_id()] = _clock + lerpf(RALLY_WAIT.x, RALLY_WAIT.y, b) * randf_range(0.8, 1.2)


func stands(by: Node3D, starting: bool) -> bool:
	var m =  margin(by)
	var id =  by.get_instance_id() if by != null and is_instance_valid(by) else 0
	combat.verdicts[id] = m
	if _broke.has(id):
		if _clock < float(_broke[id]) or m < RALLY:
			return false
		_broke.erase(id)
		return true
	if starting:
		return m >= START
	return m >= (HOLD if combat.target == by and combat.engaged() else 0.0)
