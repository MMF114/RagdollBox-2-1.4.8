class_name ZombieBrain
extends NpcBrain

const SIGHT_BY_STAGE =  [22.0, 22.0, 18.0, 14.0]
const VIEW_HALF =  70.0
const NOTICE =  3.0
const HEAR_SHOT =  70.0
const HEAR_BLAST =  100.0
const HEAR_FIGHT =  20.0
const HEAR_CALL =  25.0
const SENSE_EVERY_Z =  0.2
const LOOKS_PER_SENSE =  4
const CALL_EVERY =  1.0
const CALL_SEE =  15.0
const CALL_NEAR =  6.0
const ALERT_LEN =  Vector2(12.0, 18.0)
const SEARCH_LEN =  Vector2(5.0, 8.0)
const ARRIVE =  2.0
const TRAVEL_MAX =  90.0
const SEARCH_STEP =  Vector2(2.0, 5.0)
const FEED_RANGE =  25.0
const FEED_SEE =  8.0
const FEED_FRESH =  120.0
const FEED_GIVE_UP =  40.0
const GATHER_RANGE =  20.0
const GATHER_NEAR =  4.0
const GATHER_EVERY =  Vector2(6.0, 14.0)
const GATHER_CHANCE =  0.45
const PRONE_REACH =  1.0
const PRONE_BITE_GAP =  Vector2(1.2, 2.0)
const PRONE_MAUL_REACH =  0.62
const PRONE_MAUL_GAP =  Vector2(0.1, 0.6)
const PRONE_REPATH =  0.5
const WALK =  [1.0, 1.0, 0.7, 0.55]
const RUN =  [6.8, 6.8, 6.3, 5.9]
const LOPE =  [3.2, 3.2, 2.9, 2.6]
const HURRY_BEYOND =  10.0
const SPEED_SPREAD =  0.08
const RUN_SPREAD =  0.05
const STAGGER_IMPULSE =  60.0
const BALANCE_MARGIN =  0.8
const KNOCKDOWN_IMPULSE =  70.0
const POISE_PER_IMPULSE =  0.6
const MELEE_POISE =  0.3
const DOWN_TIME =  1.0
const PREP_TIME =  0.35

static var deaths =  {}

const MATCH_SEEK =  1.0
var _match_t =  0.0
var stage =  1
var sight =  22.0
var noise_at =  Vector3.INF
var feeding: Node3D = null
var calls =  0
var hears =  0
var feeds =  0
var bites =  0
var _search_t =  0.0
var _alert_left =  0.0
var _call_t =  0.0
var _feed_t =  0.0
var _feed_check =  0.0
var _gather_t =  0.0
var _crawl_target: Node3D = null
var _crawl_repath =  0.0
var _bite_t =  0.0
var _gathering =  false
var _travel =  0.0
var _hurry =  false


func _init(owner_npc: Npc, world: NavWorld) -> void :
	super._init(owner_npc, world)
	stage = maxi(1, ZombieLook.stage_of(owner_npc.avatar.appearance))
	sight = SIGHT_BY_STAGE[clampi(stage, 0, SIGHT_BY_STAGE.size() - 1)]
	_sense_t = randf() * SENSE_EVERY_Z
	_gather_t = randf_range(GATHER_EVERY.x, GATHER_EVERY.y)
	_call_t = randf() * CALL_EVERY


static func tune(n: Npc) -> void :
	var st =  clampi(maxi(1, ZombieLook.stage_of(n.avatar.appearance)), 1, WALK.size() - 1)
	n.speed = float(WALK[st]) * randf_range(1.0 - SPEED_SPREAD, 1.0 + SPEED_SPREAD)
	n.run_speed = float(RUN[st]) * randf_range(1.0 - RUN_SPREAD, 1.0 + RUN_SPREAD)
	if n.bleeding != null:
		n.bleeding.tough = true
	if n.controller != null and n.controller.profile != null:
		n.controller.profile = profile_from(n.controller.profile)
	var v =  DollVoice.of(n.ragdoll)
	if v != null:
		v.zombie = true
	ZombieInfection.ensure(n)


static func profile_from(base: RagdollProfile) -> RagdollProfile:
	var p =  base.duplicate() as RagdollProfile
	p.stagger_impulse = STAGGER_IMPULSE
	p.balance_margin = BALANCE_MARGIN
	p.stagger_poise = 0.0
	p.stagger_reeling = 2.0
	p.knockdown_impulse = KNOCKDOWN_IMPULSE
	p.poise_per_impulse = POISE_PER_IMPULSE
	p.melee_poise_k = MELEE_POISE
	p.min_down_time = DOWN_TIME
	p.prep_time = PREP_TIME
	p.clutch_wound = false
	p.clutch_in_stagger = false
	p.leg_collapse = false
	p.gut_bend = false
	p.neck_clutch = false
	p.spine_paralysis = false
	return p


static func note_death(body: Node) -> void :
	if body == null:
		return
	deaths[body.get_instance_id()] = Time.get_ticks_msec() / 1000.0


static func died_at(body: Node) -> float:
	return float(deaths.get(body.get_instance_id(), - INF))


func update(dt: float) -> void :
	_clock += dt
	_duck_wait -= dt
	combat.tick(dt)
	_sense_t -= dt
	if _sense_t <= 0.0:
		_sense_t = SENSE_EVERY_Z
		_zsense()
	match mode:
		Mode.COMBAT:
			if is_instance_valid(combat.target):
				threat_pos = Bodies.feet(combat.target)
			combat.think(dt)
			_call(dt)
		Mode.ALERT:
			_tick_alert(dt)
		_:
			mode = Mode.CALM
	if mode != Mode.COMBAT:
		if feeding == null:
			combat.idle(dt)
			npc.combat_squat = false
			npc.step_want = Vector2.INF
		npc.combat_back = false
		npc.mover.ignore = null
		npc.combat_crouch = false
		npc.running = false
	npc.run_cap = INF
	if mode == Mode.ALERT and _hurry:
		npc.running = true
		npc.run_cap = float(LOPE[clampi(stage, 0, LOPE.size() - 1)])
	if mode == Mode.CALM and feeding == null:
		npc.face_at = Vector3.INF
		npc.look_point = npc.wander.watch_point()
	hiding = false
	cowering = false
	var face =  npc.avatar.face
	if face != null:
		face.fear = 0.0


func seek(dt: float) -> bool:
	if npc.match_id != 0 and Match.active():
		return _match_seek(dt)
	_feed_check -= dt
	if feeding == null and _feed_check <= 0.0:
		_feed_check = 1.0
		_find_meal()
	if feeding != null:
		return _feed(dt)
	if _gathering:
		if npc.mover.status == NpcMover.Status.MOVING:
			return true
		_gathering = false
		npc.wander.rest()
	_gather_t -= dt
	if _gather_t <= 0.0:
		_gather_t = randf_range(GATHER_EVERY.x, GATHER_EVERY.y)
		if randf() < GATHER_CHANCE and _gather():
			_gathering = true
			return true
	return false


func _match_seek(dt: float) -> bool:
	_match_t -= dt
	if _match_t > 0.0:
		return npc.mover.status == NpcMover.Status.MOVING
	_match_t = MATCH_SEEK
	var me =  npc.global_position
	var best: Node3D = null
	var best_d =  INF
	for c in NpcSquads.people(nav):
		if c == npc or not is_instance_valid(c) or not NpcSquads.hunts(npc, c) or Bodies.dead(c):
			continue
		var d =  me.distance_to(Bodies.feet(c))
		if d < best_d:
			best_d = d
			best = c
	if best == null:
		return false
	_hunt_down(best)
	return true


func wants_crouch() -> bool:
	return false


func away_dir() -> Vector3:
	return Vector3.ZERO


func crawling() -> bool:
	return _crawl_target != null and npc.mover.status == NpcMover.Status.MOVING


func prone_urgent() -> bool:
	return false


func on_prone() -> void :
	npc.mover.stop()
	_crawl_repath = 0.0


func update_prone(dt: float) -> void :
	_clock += dt
	combat.tick(dt)
	_sense_t -= dt
	_bite_t -= dt
	_crawl_repath -= dt
	if _sense_t <= 0.0:
		_sense_t = SENSE_EVERY_Z
		_crawl_target = _nearest_prey(sight, true)
		if _crawl_target == null and is_instance_valid(combat.target) and not Bodies.dead(combat.target) and not combat._spared(combat.target):
			_crawl_target = combat.target
	npc.running = false
	npc.face_at = Vector3.INF
	hiding = false
	cowering = false
	if _crawl_target == null or not is_instance_valid(_crawl_target) or Bodies.dead(_crawl_target) or combat._spared(_crawl_target):
		_crawl_target = null
		mode = Mode.CALM
		if npc.mover.status == NpcMover.Status.MOVING:
			npc.mover.stop()
		return
	mode = Mode.COMBAT
	var at =  Bodies.feet(_crawl_target)
	npc.look_point = Bodies.head(_crawl_target) if not Bodies.down(_crawl_target) else Bodies.chest(_crawl_target)
	var head =  npc.avatar.eye_position()
	var close =  _reach_point(_crawl_target, head)
	var maul =  ZombieMaul.clip_of(npc, ZombieMaul.Kind.PRONE) != null
	if ZombieMaul.busy(npc):
		if npc.mover.status == NpcMover.Status.MOVING:
			npc.mover.stop()
		return
	if head.distance_to(close) <= (PRONE_MAUL_REACH if maul else PRONE_REACH):
		if npc.mover.status == NpcMover.Status.MOVING:
			npc.mover.stop()
		if _bite_t <= 0.0:
			if maul and ZombieMaul.start(npc, ZombieMaul.Kind.PRONE, _crawl_target):
				_bite_t = ZombieMaul.length_of(npc) + randf_range(PRONE_MAUL_GAP.x, PRONE_MAUL_GAP.y)
				return
			_bite_t = randf_range(PRONE_BITE_GAP.x, PRONE_BITE_GAP.y)
			if ZombieBite.bite(npc, _crawl_target, close):
				bites += 1
		return
	if _crawl_repath <= 0.0 or npc.mover.status != NpcMover.Status.MOVING:
		_crawl_repath = PRONE_REPATH
		if nav.ready_at(npc.global_position):
			npc.mover.go(nav.closest(at))


func _reach_point(t: Node3D, from: Vector3) -> Vector3:
	var rd =  Bodies.ragdoll_of(t)
	if rd == null:
		return Bodies.feet(t)
	var best =  Bodies.feet(t)
	var best_d =  INF
	for part in rd.bodies:
		var p =  rd.part_position(part)
		var d =  from.distance_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best


func _zsense() -> void :
	if npc.is_prone():
		return
	if mode == Mode.COMBAT:
		return
	var prey =  _nearest_prey(sight, false)
	if prey != null:
		_hunt_down(prey)


func _nearest_prey(reach: float, any_dir: bool) -> Node3D:
	var eye =  npc.avatar.eye_position()
	var me =  npc.global_position
	var cands: Array = []
	for c in NpcSquads.people(nav):
		if c == npc or not is_instance_valid(c) or not NpcSquads.hunts(npc, c):
			continue
		var d =  me.distance_to(Bodies.feet(c))
		if d > reach:
			continue
		cands.append([d, c])
	cands.sort_custom( func(a, b): return a[0] < b[0])
	var looked =  0
	for e in cands:
		var c: Node3D = e[1]
		var d: float = e[0]
		if d <= NOTICE:
			return c
		if not any_dir and not _in_cone(eye, Bodies.chest(c)):
			continue
		if looked >= LOOKS_PER_SENSE:
			break
		looked += 1
		if _clear_to(eye, Bodies.chest(c), Bodies.rids(c)):
			return c
	return null


func _in_cone(eye: Vector3, target: Vector3) -> bool:
	var to =  Vector2(target.x - eye.x, target.z - eye.z)
	if to.length_squared() < 1e-06:
		return true
	return rad_to_deg(absf(npc.facing().angle_to(to.normalized()))) <= VIEW_HALF


func _clear_to(eye: Vector3, target: Vector3, skip: Array[RID]) -> bool:
	var ex =  npc.ragdoll.rids().duplicate()
	ex.append_array(skip)
	_ray.from = eye
	_ray.to = target
	_ray.exclude = ex
	return npc.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _hunt_down(prey: Node3D) -> void :
	if prey == null or not is_instance_valid(prey) or Bodies.dead(prey):
		return
	_stop_feeding()
	_gathering = false
	noise_at = Vector3.INF
	combat.provoke(prey)
	if mode == Mode.COMBAT:
		combat.notice(prey)
		return
	_engage(prey)


func hear(at: Vector3, by: Node3D = null) -> void :
	if mode == Mode.COMBAT or npc.is_prone():
		return
	if by != null and is_instance_valid(by) and (Bodies.zombie(by) or Bodies.dead(by)):
		by = null
	hears += 1
	if by != null and npc.global_position.distance_to(Bodies.feet(by)) <= NOTICE * 2.0:
		_hunt_down(by)
		return
	_stop_feeding()
	if mode != Mode.ALERT:
		_begin_alert()
	mode = Mode.ALERT
	noise_at = at
	look_at = at
	suspect = by
	_alert_left = randf_range(ALERT_LEN.x, ALERT_LEN.y)
	_search_t = 0.0
	_travel = 0.0
	_go(at)


func _go(at: Vector3) -> bool:
	var me =  npc.global_position
	if not nav.ready_at(me):
		return false
	var p =  nav.closest(at)
	if me.distance_to(p) < 0.5:
		return false
	return npc.mover.go(p)


func _tick_alert(dt: float) -> void :
	npc.look_point = noise_at + Vector3.UP * 1.2 if noise_at != Vector3.INF else Vector3.INF
	var me =  npc.global_position
	var left =  INF if noise_at == Vector3.INF else Vector2(me.x - noise_at.x, me.z - noise_at.z).length()
	var arrived =  noise_at == Vector3.INF or left <= ARRIVE
	_travel += dt
	_hurry = not arrived and _travel < TRAVEL_MAX and left > HURRY_BEYOND
	if not arrived and _travel < TRAVEL_MAX and npc.mover.status != NpcMover.Status.MOVING:
		if not _go(noise_at):
			arrived = true
	if arrived or _travel >= TRAVEL_MAX:
		_alert_left -= dt
		if _alert_left <= 0.0:
			_end_alert_z()
			return
		_search_t -= dt
		if _search_t <= 0.0:
			_search_t = randf_range(SEARCH_LEN.x, SEARCH_LEN.y) * 0.5
			var ang =  randf() * TAU
			var r =  randf_range(SEARCH_STEP.x, SEARCH_STEP.y)
			var base =  noise_at if noise_at != Vector3.INF else me
			_go(base + Vector3(sin(ang), 0.0, cos(ang)) * r)
			npc.look_point = Vector3.INF


func _end_alert_z() -> void :
	mode = Mode.CALM
	noise_at = Vector3.INF
	look_at = Vector3.INF
	suspect = null
	threat = null
	npc.mover.stop()
	npc.wander.rest()


func combat_over(was: Node3D = null) -> void :
	npc.mover.stop()
	npc.mover.ignore = null
	npc.combat_back = false
	npc.step_want = Vector2.INF
	npc.combat_crouch = false
	npc.combat_squat = false
	threat = null
	if is_instance_valid(was) and Bodies.dead(was) and _edible(was):
		mode = Mode.CALM
		feeding = was
		_feed_t = 0.0
		feeds += 1
		return
	var last =  threat_pos
	if is_instance_valid(was):
		last = combat.seen_at if combat.seen_at != Vector3.INF else Bodies.feet(was)
	mode = Mode.CALM
	if last != Vector3.INF:
		hear(last, null)


func _call(dt: float) -> void :
	_call_t -= dt
	if _call_t > 0.0:
		return
	_call_t = CALL_EVERY
	var t =  combat.target
	if t == null or not is_instance_valid(t) or Bodies.dead(t):
		return
	var me =  npc.global_position
	var eye =  npc.avatar.eye_position()
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or not (n.brain is ZombieBrain) or not n.is_walking():
			continue
		var zb =  n.brain as ZombieBrain
		if zb.mode == Mode.COMBAT:
			continue
		var d =  me.distance_to(n.global_position)
		if d > CALL_SEE:
			continue
		if d > CALL_NEAR and not zb._clear_to(n.avatar.eye_position(), eye, npc.ragdoll.rids()):
			continue
		zb.called(t, Bodies.feet(t))
		calls += 1


func called(target: Node3D, at: Vector3) -> void :
	if mode == Mode.COMBAT or npc.is_prone():
		return
	if target != null and is_instance_valid(target) and not Bodies.dead(target)\
	and npc.global_position.distance_to(Bodies.feet(target)) <= sight\
	and _clear_to(npc.avatar.eye_position(), Bodies.chest(target), Bodies.rids(target)):
		_hunt_down(target)
		return
	hear(at, null)


func _find_meal() -> void :
	if mode != Mode.CALM:
		return
	var me =  npc.global_position
	var now =  Time.get_ticks_msec() / 1000.0
	var best: Node3D = null
	var best_d =  FEED_RANGE
	for rd in nav.ragdolls():
		if not is_instance_valid(rd) or rd.bleeding == null or not rd.bleeding.dead:
			continue
		var body =  rd.get_parent() as Node3D
		if body == null or not _edible(body):
			continue
		var at =  died_at(body)
		if at > - INF and now - at > FEED_FRESH:
			continue
		var p =  rd.part_position("pelvis") if rd.bodies.has("pelvis") else body.global_position
		var d =  me.distance_to(p)
		if d >= best_d:
			continue
		if d > FEED_SEE and not _clear_to(npc.avatar.eye_position(), p + Vector3.UP * 0.2, rd.rids()):
			continue
		best = body
		best_d = d
	if best != null:
		feeding = best
		_feed_t = 0.0
		feeds += 1


func _edible(body: Node) -> bool:
	if body == null or not is_instance_valid(body) or body.is_queued_for_deletion() or Bodies.zombie(body):
		return false
	return body is TrainingDummy or body is Player


func _feed(dt: float) -> bool:
	_feed_t += dt
	if not is_instance_valid(feeding) or _feed_t > FEED_GIVE_UP or mode != Mode.CALM or not Bodies.dead(feeding) or not _edible(feeding):
		_stop_feeding()
		return false
	var rd =  Bodies.ragdoll_of(feeding)
	var h =  npc.hands
	if rd == null or h == null:
		_stop_feeding()
		return false
	var slot =  combat._melee_slot()
	if slot < 0:
		_stop_feeding()
		return false
	if h.want_slot != slot:
		h.draw(slot)
	var item =  h.held()
	if item == null:
		npc.look_point = rd.part_position("chestL") if rd.bodies.has("chestL") else feeding.global_position
		var p =  rd.part_position("pelvis") if rd.bodies.has("pelvis") else feeding.global_position
		if npc.global_position.distance_to(p) > 1.2 and npc.mover.status != NpcMover.Status.MOVING:
			_go(p)
		return true
	combat.melee.cool(dt)
	combat.melee._finish(dt, feeding, item)
	return true


func _stop_feeding() -> void :
	if feeding == null:
		return
	feeding = null
	npc.combat_squat = false
	npc.step_want = Vector2.INF
	combat.melee.reset()
	if npc.mover.status == NpcMover.Status.MOVING:
		npc.mover.stop()


func _gather() -> bool:
	var me =  npc.global_position
	var best: Npc = null
	var best_d =  GATHER_RANGE
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or not (n.brain is ZombieBrain) or not n.is_walking():
			continue
		var d =  me.distance_to(n.global_position)
		if d < GATHER_NEAR or d >= best_d:
			continue
		best = n
		best_d = d
	if best == null:
		return false
	var ang =  randf() * TAU
	return _go(best.global_position + Vector3(sin(ang), 0.0, cos(ang)) * randf_range(1.5, 3.0))


func on_gunshot(shooter: Node3D, muzzle: Vector3, end: Vector3, victim: Node, victim_pos: Vector3, loud =  1.0) -> void :
	if shooter == npc or Cheats.is_ignored(shooter):
		return
	var by: Node3D = shooter if is_instance_valid(shooter) and not Bodies.zombie(shooter) else null
	if victim == npc:
		if by != null:
			combat.on_hit(by)
			if not npc.is_prone():
				_hunt_down(by)
		return
	if mode == Mode.COMBAT:
		if by != null and npc.global_position.distance_to(muzzle) <= CALL_NEAR * loud:
			combat.provoke(by)
		return
	var d =  npc.global_position.distance_to(muzzle)
	if d <= HEAR_SHOT * loud:
		hear(muzzle, by if d <= HEAR_FIGHT * loud else null)


func on_struck(attacker: Node3D, victim: Node, at: Vector3) -> void :
	if attacker == npc or Cheats.is_ignored(attacker):
		return
	var by: Node3D = attacker if is_instance_valid(attacker) and not Bodies.zombie(attacker) else null
	if victim == npc:
		if by != null:
			combat.on_hit(by)
			if not npc.is_prone():
				_hunt_down(by)
		return
	if mode == Mode.COMBAT or by == null:
		return
	if npc.global_position.distance_to(at) <= HEAR_FIGHT:
		hear(at, by)


func on_swung(attacker: Node3D, eye: Vector3, view: Vector3, reach: float) -> void :
	if not is_instance_valid(attacker) or attacker == npc or Bodies.zombie(attacker) or Cheats.is_ignored(attacker):
		return
	var me =  npc.global_position + Vector3.UP * CHEST
	if me.distance_to(eye) <= reach + SWING_MARGIN and not npc.is_prone():
		_hunt_down(attacker)


func on_explosion(ex: Explosion) -> void :
	if Cheats.is_ignored(ex.instigator):
		return
	if npc.global_position.distance_to(ex.position) <= HEAR_BLAST and mode != Mode.COMBAT:
		hear(ex.position, null)


func told(at: Vector3, by: Node3D, from: Npc = null) -> void :
	if npc.is_prone() or by == npc or Cheats.is_ignored(by):
		return
	if npc.global_position.distance_to(at) > HEAR_CALL:
		return
	if from != null and from.brain is ZombieBrain:
		called(by, at)
		return
	hear(at, null)
