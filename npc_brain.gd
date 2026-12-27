class_name NpcBrain
extends RefCounted

enum Mode{CALM, ALERT, FLEE, SURRENDER, SHOCK, COMBAT, EVACUATE}
enum Threat{ATTACKED, AIMED, WITNESS, ARMED, CRY, HUNT}

const SENSE_EVERY =  0.1
const SIGHT =  27.5
const FOV =  45.0
const FOV_ALERT =  90.0
const CLOSE =  3.7
const HEAR =  50.0
const ALERT_TIME =  8.0
const GUNPOINT_RANGE =  20.0
const RECHECK =  1.0
const HUDDLE =  6.0
const HOLD_SPOT =  Vector2(1.5, 4.5)
const HOLD_STEP =  1.2
const HOLD_WAIT =  Vector2(1.2, 3.0)
const HOLD_LOOK =  Vector2(0.7, 1.6)
const HOLD_TURN =  deg_to_rad(75.0)
const SEEK_EVERY =  4.0
const SEEK_RANGE =  80.0
const SEEK_NEAR =  15.0
const SEEK_ERROR =  0.15
const SEEK_RUN =  25.0
const FEAR_MEMORY =  60.0
const FLEE_TIME =  7.5
const FLEE_SAFE =  40.0
const WITNESS =  20.0
const CRY =  23.0
const TELL =  10.0
const WHIZZ =  2.0
const CORPSE_FLEE_TIME =  5.0
const CORPSE_SAFE =  15.0
const BLAST_FLEE =  2.0
const CHEST =  1.3
const THREAT_EYE =  1.6
const FEAR_RATE =  3.0
const DUCK_TIME =  Vector2(1.2, 2.2)
const DUCK_AGAIN =  5.0
const DUCK_MAX =  7.0
const DUCK_CHECK =  0.1
const DUCK_SPEED =  1.2
const HIDE_AFTER =  1.5
const FLEE_HEAR =  12.0
const SWING_MARGIN =  1.2
const SWING_CONE =  55.0
const SWING_SCARE =  7.0
const NADE_SEE =  18.0
const NADE_HEAR =  4.0
const NADE_DANGER =  2.5
const NADE_MIN =  9.0
const BLAST_DUCK =  15.0
const BLAST_PANIC =  30.0
const CRAWL_PAUSE =  0.4
const CRAWL_CHAIN =  1.0
const AFTER_FIGHT =  Vector2(1.5, 3.0)
const SEEK_PAUSE =  Vector2(1.5, 3.0)
const INVESTIGATE_AFTER =  1.5
const INVESTIGATE_NEAR =  8.0
const BODY_NEAR =  2.5
const BODY_RISE =  2.5
const REACT =  Vector2(0.2, 0.4)
const ALERT_SPREAD =  Vector2(0.8, 1.25)
const BODY_TURN =  deg_to_rad(40.0)
const BODY_LAG =  Vector2(0.3, 0.6)
const FOCUS_HOLD =  Vector2(1.0, 2.2)
const FOCUS_HOLD_PERSON =  Vector2(1.6, 3.0)
const GLANCE_HOLD =  Vector2(0.4, 1.0)
const GLANCE_YAW =  Vector2(25.0, 60.0)
const GLANCE_DIST =  Vector2(6.0, 12.0)
const GLANCE_LOW =  0.3
const GLANCE_TURN =  0.75
const SCAN_ARMED =  1.4
const FIDGET_EVERY =  Vector2(1.5, 3.5)
const FIDGET_CHANCE =  0.6
const STEP_BACK =  Vector2(0.4, 0.9)
const STEP_SIDE =  Vector2(0.3, 0.6)
const STEP_SIDE_ARMED =  Vector2(0.6, 1.5)
const STEP_SPEED =  Vector2(0.7, 1.0)
const STEP_LEAN =  0.4
const MOVE_ON_ARMED =  Vector2(0.5, 1.5)
const ZOMBIE_SCARE =  14.0
const MAW_SEE =  38.0
const MAW_HEAR =  10.0
const DOWN_DANGER =  8.0
const REACT_SEEN =  0.15
const BETRAY_FRESH =  1.0
const DOWN_GAP =  30
const SPOT =  Vector2(0.08, 1.3)
const SPOT_SIDE =  1.2
const SPOT_CROUCH =  1.6
const SPOT_PRONE =  2.4
const SPOT_STILL =  1.25
const SPOT_RUN =  0.6
const SPOT_ARMED =  0.7
const SPOT_ALERT =  0.35
const SPOT_KNOWN =  0.3
const SPOT_LOSE =  0.4
const SPOT_LOOK =  0.35
const PERIPHERAL =  100.0
const HEARD =  Vector2(0.25, 1.8)
const KNOW_MEMORY =  30.0
const KNOW_ARRIVE =  2.0

static var trace =  false

var npc: Npc
var nav: NavWorld
var combat: NpcCombat
var mode =  Mode.CALM
var threat: Node3D = null
var threat_pos =  Vector3.INF
var look_at =  Vector3.INF
var suspect: Node3D = null
var corpse =  false
var surrenders =  0
var flees =  0
var shocks =  0
var engages =  0
var car_scares =  0
var grabbed =  0
var fear =  NpcFear.new()
var flight: NpcFlight
var yielder: NpcYield
var evacuations =  0
var flee_goal: Vector3:
	get:
		return flight.goal if flight != null else Vector3.INF
var hiding: bool:
	get:
		return flight != null and flight.hiding
	set(v):
		if flight != null:
			flight.hiding = v
var cowering: bool:
	get:
		return flight != null and flight.cowering
	set(v):
		if flight != null:
			flight.cowering = v
var after_fight =  0.0
var alert_look =  Vector3.INF

var _alert_len =  ALERT_TIME
var _react_t =  0.0
var _scan_t =  0.0
var _glance =  Vector3.INF
var _glance_side =  1.0
var _body_t =  0.0
var _body_face =  Vector3.INF
var _fidget_t =  0.0
var _step_left =  0.0
var _step_v =  Vector2.ZERO
var _sense_t =  0.0
var _alert_t =  0.0
var _flee_t =  0.0
var _since_seen =  0.0
var _flee_safe =  FLEE_SAFE
var _aim_t =  0.0
var _aimed =  false
var _clear_t: float:
	get:
		return yielder.clear_t if yielder != null else 0.0
	set(v):
		if yielder != null:
			yielder.clear_t = v
var _react_due =  -1.0
var _react_seen =  false
var _seen_now =  false
var _frame =  0
var _shock_t =  0.0
var _shock_react =  0.0
var _seen_dead =  {}
var _seen_nades =  {}
var _duck_wait =  0.0
var _duck_from =  0.0
var _duck_at =  Vector3.INF
var _duck_look =  0.0
var _crawl_t =  0.0
var _recheck_t =  0.0
var _seek_t =  0.0
var _seek_run =  false
var _seek_close =  false
var seeking =  false
var _hold_wait =  0.0
var _hold_look_t =  0.0
var _hold_face =  Vector3.INF
var _hold_anchor =  Vector3.INF
var _hold_home =  Vector3.INF
var _feared =  {}
var _known =  {}
var _clock =  0.0
var _lie_wait =  0.0
var _investigate =  false
var _aware =  {}
var _turn_to: Node3D = null
var _ray =  PhysicsRayQueryParameters3D.new()


func _init(owner_npc: Npc, world: NavWorld) -> void :
	npc = owner_npc
	nav = world
	combat = NpcCombat.new(owner_npc, self)
	fear.setup(owner_npc.profile)
	flight = NpcFlight.new(self)
	yielder = NpcYield.new(self)
	_sense_t = randf() * SENSE_EVERY
	_ray.collision_mask = 1


func forget(who: Node3D) -> void :
	var id =  who.get_instance_id()
	_feared.erase(id)
	_known.erase(id)
	_aware.erase(id)
	var rd =  Bodies.ragdoll_of(who)
	if rd != null:
		var rid =  rd.get_instance_id()
		_seen_dead.erase(rid)
		for k in _seen_dead.keys():
			if k is String and (k as String).begins_with("%d:" % rid):
				_seen_dead.erase(k)
	combat.forget(who)
	fear.forget(id)
	if threat == who:
		threat = null
	if suspect == who:
		suspect = null
	if yielder.by == who:
		yielder.by = null


func sight_reach() -> float:
	return npc.profile.sight if npc.profile != null and npc.profile.sight > 0.0 else SIGHT


func fov_deg() -> float:
	return npc.profile.fov if npc.profile != null and npc.profile.fov > 0.0 else FOV


func hear_reach() -> float:
	return npc.profile.hear if npc.profile != null and npc.profile.hear > 0.0 else HEAR


func update(dt: float) -> void :
	_clock += dt
	_duck_wait = DUCK_AGAIN if npc.ducking() else _duck_wait - dt
	if npc.ducking() and mode != Mode.COMBAT:
		_keep_duck(dt)
	var frame =  Engine.get_physics_frames()
	var gap =  frame - _frame
	_frame = frame
	if mode == Mode.SURRENDER and gap > DOWN_GAP and is_instance_valid(threat) and fear.distrusts(threat) and not _fighter():
		yielder.end()
		mode = Mode.ALERT
		_flee(_where(threat), threat)
	if not is_instance_valid(threat):
		threat = null
	if not is_instance_valid(suspect):
		suspect = null
	combat.tick(dt)
	_seen_now = false
	_sense_t -= dt
	if _sense_t <= 0.0:
		_sense_t = SENSE_EVERY
		_sense(SENSE_EVERY)
	fear.tick(dt, _seen_now or mode == Mode.SURRENDER)
	match mode:
		Mode.ALERT:
			if _on_body():
				_leave_scene()
			elif after_fight > 0.0:
				after_fight -= dt
				if after_fight <= 0.0:
					_leave_scene()
			else:
				_alert_t -= dt
				if _alert_t <= 0.0:
					_end_alert()
				else:
					_tick_investigate()
		Mode.SHOCK:
			_shock_t -= dt
			if _shock_t <= 0.0:
				_after_shock()
		Mode.FLEE:
			_tick_flee(dt)
		Mode.EVACUATE:
			_tick_evacuate(dt)
		Mode.SURRENDER:
			if yielder.tick(dt, _aimed):
				_leave_surrender()
		Mode.COMBAT:
			if not combat.can_fight() and is_instance_valid(combat.target):
				var by =  combat.target
				verdict(combat.decide(by, NpcSquads.aiming_at(by, npc)), by)
			else:
				combat.think(dt)
	flight.breathe(dt)
	if mode != Mode.COMBAT:
		combat.idle(dt)
		if fleeing():
			flight.pace(dt, fear.value, mode == Mode.FLEE)
		else:
			npc.fear_pace = 0.0
			npc.running = mode == Mode.CALM and (npc.wander.hurry or _seek_run)
		if mode != Mode.CALM:
			seeking = false
		npc.gun_up = mode == Mode.CALM and seeking and _seek_close and npc.hands != null and npc.hands.gun() != null
		npc.combat_pace = NpcCombat.GUN_UP_PACE if npc.gun_up else 0.0
		npc.combat_back = false
		npc.combat_face = Vector3.INF
		npc.mover.ignore = null
		npc.step_want = Vector2.INF
		npc.combat_crouch = false
		npc.combat_squat = false
	else:
		npc.fear_pace = 0.0
	match mode:
		Mode.ALERT:
			_alert_life(dt)
		Mode.SHOCK:
			if _shock_react > 0.0:
				_shock_react -= dt
				if _shock_react <= 0.0:
					npc.mover.stop()
			else:
				npc.face_at = look_at
				npc.look_point = look_at
		Mode.CALM:
			npc.face_at = _heard_face()
			npc.look_point = npc.wander.watch_point()
		Mode.SURRENDER:
			npc.face_at = Vector3.INF
			npc.look_point = yielder.gaze()
		Mode.FLEE, Mode.EVACUATE:
			npc.face_at = flight.face()
			npc.look_point = flight.look(dt)
		Mode.COMBAT:
			pass
		_:
			npc.face_at = Vector3.INF
			npc.look_point = Vector3.INF
	if not fleeing():
		flight.clear()
	_fear(dt)


func _fear(dt: float) -> void :
	var want =  fear.value
	if mode == Mode.COMBAT and combat.engaged():
		want = 0.0
	var face =  npc.avatar.face
	if face != null:
		face.fear = move_toward(face.fear, want, FEAR_RATE * dt)


func wants_crouch() -> bool:
	return npc.match_id == 0 and fleeing() and flight.crouched()


func wants_sneak() -> bool:
	return npc.match_id == 0 and fleeing() and flight != null and flight.sneaking


func fleeing() -> bool:
	return mode == Mode.FLEE or mode == Mode.EVACUATE


func crawling() -> bool:
	return mode == Mode.FLEE and npc.mover.status == NpcMover.Status.MOVING


func away_dir() -> Vector3:
	var me =  npc.global_position
	var from =  threat_pos
	if from == Vector3.INF:
		var best =  INF
		for p in nav.players:
			if not is_instance_valid(p) or p.is_down() or p.is_dead() or Cheats.is_ignored(p):
				continue
			var d =  me.distance_to(_where(p))
			if d < best:
				best = d
				from = _where(p)
	if from == Vector3.INF:
		return Vector3.ZERO
	var away =  Vector3(me.x - from.x, 0.0, me.z - from.z)
	return away.normalized() if away.length() > 0.01 else Vector3.ZERO


func prone_urgent() -> bool:
	var me =  npc.global_position
	if mode != Mode.CALM and threat_pos != Vector3.INF and me.distance_to(threat_pos) <= DOWN_DANGER\
	and not (is_instance_valid(threat) and Bodies.down(threat)):
		return true
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or not Bodies.zombie(n) or Bodies.dead(n):
			continue
		if (n.is_walking() or n.is_prone()) and me.distance_to(n.global_position) <= DOWN_DANGER:
			return true
	return false


func on_prone() -> void :
	_lie_wait = CRAWL_PAUSE
	flight.stop()
	npc.mover.stop()
	if threat_pos != Vector3.INF and mode != Mode.CALM:
		_crawl_t = maxf(_crawl_t, FLEE_TIME)


func update_prone(dt: float) -> void :
	_clock += dt
	_lie_wait -= dt
	_crawl_t -= dt
	_sense_t -= dt
	if _sense_t <= 0.0:
		_sense_t = SENSE_EVERY
		_sense_prone()
	flight.clear()
	npc.running = false
	npc.fear_pace = 0.0
	npc.face_at = Vector3.INF
	npc.look_point = Vector3.INF
	var far =  threat_pos == Vector3.INF or Vector2(npc.global_position.x - threat_pos.x, 
		npc.global_position.z - threat_pos.z).length() >= _flee_safe
	if _aimed:
		mode = Mode.SURRENDER
		npc.mover.stop()
	elif _crawl_t > 0.0 and not far:
		mode = Mode.FLEE
		if _lie_wait <= 0.0:
			flight.crawl(dt, CRAWL_CHAIN)
	else:
		mode = Mode.ALERT if _crawl_t > - ALERT_TIME and threat_pos != Vector3.INF else Mode.CALM
		if npc.mover.status == NpcMover.Status.MOVING:
			npc.mover.stop()
	_fear(dt)


func _sense_prone() -> void :
	var me =  npc.global_position
	var eye =  npc.avatar.eye_position()
	var nade =  _nade_near(eye, me)
	if nade != null:
		_crawl_alarm(nade.global_position, nade.thrower)
		return
	_aimed = false
	var nearest: Player = null
	var best =  INF
	for p in nav.players:
		if not is_instance_valid(p) or p.is_down() or p.is_dead() or Cheats.is_ignored(p):
			continue
		var at =  _where(p)
		var d =  me.distance_to(at)
		if _aiming(p) and d <= GUNPOINT_RANGE and _aim_target(p, p.camera.global_position, _view(p)) == npc:
			_aimed = true
			threat = p
			threat_pos = at
		if d < best:
			best = d
			nearest = p
	if nearest == null or best > FLEE_SAFE:
		return
	if _steps(nearest, me) >= 0.0 or _in_view(eye, nearest.camera.global_position, nearest.self_rids()):
		_crawl_alarm(_where(nearest), nearest)


func _in_view(eye: Vector3, target: Vector3, skip: Array[RID]) -> bool:
	if eye.distance_to(target) > sight_reach():
		return false
	var ex =  npc.ragdoll.rids().duplicate()
	ex.append_array(skip)
	_ray.from = eye
	_ray.to = target
	_ray.exclude = ex
	return npc.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _crawl_alarm(at: Vector3, by: Node3D) -> void :
	if is_instance_valid(by):
		threat = by
	threat_pos = _where(by) if is_instance_valid(by) else at
	_flee_safe = FLEE_SAFE
	_crawl_t = FLEE_TIME
	fear.raise_to(NpcFear.FLEE + 0.1)


func _startle(at: Vector3) -> void :
	if mode == Mode.SURRENDER or npc.match_id != 0:
		return
	if flight.hiding or flight.sneaking:
		flight.stir()
		return
	if npc.ducking():
		_duck_at = at
		if _clock - _duck_from < DUCK_MAX:
			npc.duck(minf(fear.freeze_for(DUCK_TIME), DUCK_MAX - (_clock - _duck_from)))
		return
	if _duck_wait > 0.0:
		return
	_duck_wait = DUCK_AGAIN
	if npc.planar_velocity().length() <= DUCK_SPEED and flight.covered(at):
		_duck_from = _clock
		_duck_at = at
		npc.duck(fear.freeze_for(DUCK_TIME))
		return
	if mode != Mode.COMBAT:
		npc.flinch(at)
		flight.glance()


func _keep_duck(dt: float) -> void :
	_duck_look -= dt
	if _duck_look > 0.0 or npc.crouch_anim.phase == NpcCrouchAnim.Phase.IN:
		return
	_duck_look = DUCK_CHECK
	if _duck_at != Vector3.INF and not flight.covered(_duck_at):
		npc.stop_duck()


func _where(n: Node3D) -> Vector3:
	if n is Player:
		return (n as Player).global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)
	return n.global_position


func _tick_flee(dt: float) -> void :
	_flee_t -= dt
	_since_seen += dt
	var me =  npc.global_position
	if cowering and is_instance_valid(threat) and (threat is Player or threat is Npc)\
	and not Bodies.down(threat) and me.distance_to(_where(threat)) <= NpcCombat.DEFEND_RANGE\
	and not NpcSquads.aiming_at(threat, npc):
		verdict(NpcCombat.Verdict.DEFEND, threat)
		return
	if hiding or flight.sneaking:
		flight.step(dt)
		return
	if fear.value < NpcFear.FLEE - NpcFear.HYST and _since_seen >= HIDE_AFTER:
		_evacuate(threat_pos, threat)
		return
	var far =  Vector2(me.x - threat_pos.x, me.z - threat_pos.z).length() >= _flee_safe
	if _flee_t <= 0.0 and (far or _since_seen > FLEE_TIME * 2.0) and fear.value < NpcFear.FLEE - NpcFear.HYST:
		if fear.value >= NpcFear.EVACUATE - NpcFear.HYST or flight.leaving():
			_evacuate(threat_pos, threat)
		else:
			_alert(threat_pos, threat)
		return
	flight.step(dt)


func _tick_evacuate(dt: float) -> void :
	_flee_t -= dt
	_since_seen += dt
	if fear.value >= NpcFear.FLEE or _threat_close():
		_flee(threat_pos, threat, corpse)
		return
	if (fear.value < NpcFear.EVACUATE - NpcFear.HYST and not flight.leaving()) or (cowering and npc.mover.status != NpcMover.Status.MOVING):
		_alert(threat_pos, threat)
		return
	flight.step(dt)


func _threat_close() -> bool:
	var t =  threat
	if not is_instance_valid(t) or not (t is Player or t is Npc) or Bodies.down(t) or Bodies.dead(t):
		return false
	if NpcSquads.friendly(npc, t):
		return false
	var me =  npc.global_position
	var at =  _where(t)
	var flat =  Vector2(me.x - at.x, me.z - at.z)
	var d =  flat.length()
	var kind =  _arm_kind(t)
	var feared =  fears(t)
	var violent =  combat.violent_within(t, NpcCombat.DANGER_TIME * 2.0)
	if not violent and not feared:
		return false
	if kind == "hands" and not feared:
		return false
	var v =  Bodies.velocity(t)
	var closing =  Vector2(v.x, v.z).dot(flat / maxf(d, 0.01))
	if not violent and not NpcSquads.aiming_at(t, npc) and (closing < NpcFear.CHARGE or d > NpcFear.FID_MELEE):
		return false
	if d > NpcFear.fid(kind, fear.value, closing):
		return false
	return _sees(npc.avatar.eye_position(), Bodies.eye(t), Bodies.rids(t))


static func _arm_kind(t: Node3D) -> String:
	var held =  Bodies.held(t)
	if held is FPWeapon:
		return "gun"
	if held is FPMelee and not (held is FPFists):
		return "melee"
	return "hands"


func _calm_kind() -> bool:
	return not _fighter() and npc.profile != null and not npc.profile.hostile


func _tier() -> int:
	match mode:
		Mode.ALERT, Mode.SHOCK:
			return NpcFear.Tier.ALERT
		Mode.EVACUATE:
			return NpcFear.Tier.EVACUATE
		Mode.FLEE:
			return NpcFear.Tier.FLEE
	return NpcFear.Tier.CALM


func _ladder() -> void :
	if mode != Mode.CALM and mode != Mode.ALERT and mode != Mode.EVACUATE:
		_react_due = -1.0
		return
	var cur =  _tier()
	var want =  fear.tier_of(cur)
	if want >= NpcFear.Tier.ALERT and want < NpcFear.Tier.FLEE and _threat_close():
		want = NpcFear.Tier.FLEE
	if want <= cur:
		_react_due = -1.0
		return
	if _react_due < 0.0:
		var slow =  npc.profile.react if npc.profile != null and npc.profile.react > 0.0 else 1.0
		_react_due = _clock + randf_range(REACT.x, REACT.y) * slow + (REACT_SEEN if _react_seen else 0.0)
		return
	if _clock < _react_due:
		return
	_react_due = -1.0
	_react_seen = false
	_climb_to(want)


func _climb_to(t: int) -> void :
	var from =  threat_pos if threat_pos != Vector3.INF else look_at
	if from == Vector3.INF:
		var a =  away_dir()
		var me =  npc.global_position
		from = me - a * 10.0 if a != Vector3.ZERO else me - Vector3(npc.facing().x, 0.0, npc.facing().y) * 10.0
	var by =  threat if is_instance_valid(threat) else null
	match t:
		NpcFear.Tier.FLEE:
			_flee(from, by, corpse and by == null)
		NpcFear.Tier.EVACUATE:
			_evacuate(from, by)
		NpcFear.Tier.ALERT:
			if mode == Mode.CALM:
				_heard(from, by)


func _sense(dt: float) -> void :
	var eye =  npc.avatar.eye_position()
	var me =  npc.global_position
	if _nade_check(eye, me):
		return
	var calm =  _calm_kind()
	var watching =  mode == Mode.CALM or mode == Mode.ALERT or mode == Mode.SHOCK or mode == Mode.EVACUATE
	var aimed_by: Node3D = null
	var witnessed: Node3D = null
	var witnessed_victim: Node3D = null
	for p in nav.players:
		if not is_instance_valid(p) or not _aiming(p) or Cheats.is_ignored(p):
			continue
		var p_eye =  p.camera.global_position
		var view =  _view(p)
		var target =  _aim_target(p, p_eye, view)
		if target == npc:
			if _faces(eye, p_eye) and _sees(eye, p_eye, p.self_rids()):
				aimed_by = p
		elif target != null and watching and not NpcSquads.allied(npc, target):
			if me.distance_to(target.global_position) <= WITNESS and _sees(eye, p_eye, p.self_rids()):
				witnessed = p
				witnessed_victim = target
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or n.brain == null or NpcSquads.friendly(npc, n):
			continue
		var victim =  NpcSquads.aim_of(n)
		if victim == null:
			continue
		var n_eye =  n.avatar.eye_position()
		if victim == npc:
			if aimed_by == null and _faces(eye, n_eye) and _sees(eye, n_eye, n.ragdoll.rids()):
				aimed_by = n
		elif witnessed == null and watching:
			if me.distance_to(Bodies.feet(victim)) <= WITNESS and _sees(eye, n_eye, n.ragdoll.rids()):
				witnessed = n
				witnessed_victim = victim
	_aimed = aimed_by != null
	if witnessed != null and not _aimed:
		if calm:
			_watch_aim(witnessed, witnessed_victim, dt)
		elif mode != Mode.EVACUATE:
			_witness(witnessed, witnessed_victim)
	if _aimed:
		_aim_t += dt
		if _aim_t >= yielder.hold_time():
			_gunpoint(aimed_by)
	else:
		_aim_t = 0.0
	if _maw_check(eye, me):
		return
	if mode == Mode.SURRENDER or mode == Mode.COMBAT:
		return
	if fleeing() and is_instance_valid(threat) and (threat is Player or threat is Npc):
		var heard =  not Bodies.dead(threat) and me.distance_to(_where(threat)) <= FLEE_HEAR
		if heard or _sees(eye, Bodies.eye(threat), Bodies.rids(threat)):
			_flee_t = FLEE_TIME
			_since_seen = 0.0
			_seen_now = true
			threat_pos = _where(threat)
			_recheck_t -= dt
			if mode == Mode.FLEE and _recheck_t <= 0.0 and _fighter() and combat.can_engage(threat):
				_recheck_t = RECHECK
				var v =  combat.decide(threat, NpcSquads.aiming_at(threat, npc))
				if v == NpcCombat.Verdict.FIGHT:
					verdict(v, threat)
					return
	if mode == Mode.ALERT and is_instance_valid(suspect) and (suspect is Player or suspect is Npc)\
	and not NpcSquads.friendly(npc, suspect):
		var provoked =  combat.provoked_by(suspect)
		if provoked and combat.can_engage(suspect) and _sees(eye, Bodies.eye(suspect), Bodies.rids(suspect)):
			_threat(suspect, Threat.HUNT)
			return
		if not _fighter() and _armed(suspect) and _sees(eye, Bodies.eye(suspect), Bodies.rids(suspect)):
			if not calm:
				_threat(suspect, Threat.ARMED)
				return
			threat = suspect
			threat_pos = _where(suspect)
			_seen_now = combat.violent_within(suspect, NpcCombat.DANGER_TIME * 2.0)
	if mode == Mode.CALM or mode == Mode.ALERT or mode == Mode.SHOCK:
		var hunter =  _hunted(eye)
		if hunter != null:
			_threat(hunter, Threat.ATTACKED)
			return
	var hunter_kind =  npc.profile != null and (npc.profile.hostile or npc.profile.vigilante or npc.profile.fighter)
	if hunter_kind and (mode == Mode.CALM or mode == Mode.ALERT):
		if _hunt(eye, me):
			return
	if (mode == Mode.CALM or mode == Mode.ALERT or mode == Mode.EVACUATE) and not _fighter():
		var z =  _zombie_near(eye, me)
		if z != null:
			fear.add(NpcFear.ZOMBIE)
			_flee(_where(z), z)
			return
	for rd in nav.ragdolls():
		if not is_instance_valid(rd) or rd.bleeding == null or not rd.bleeding.dead:
			continue
		var id =  rd.get_instance_id()
		NpcFear.note_dead(id)
		if _seen_dead.has(id):
			continue
		var body =  rd.part_position("pelvis")
		if me.distance_to(body) > WITNESS or not _sees(eye, body, rd.rids()):
			continue
		_seen_dead[id] = true
		if (mode == Mode.CALM or mode == Mode.ALERT) and calm:
			_corpse(rd, body)
			return
		if calm and mode == Mode.EVACUATE:
			fear.add(NpcFear.CORPSE)
	for p in nav.players:
		if not is_instance_valid(p) or Cheats.is_ignored(p):
			continue
		var part =  Bodies.gore_load(p)
		if part == null:
			continue
		var rd =  part.ragdoll
		var root =  rd.piece_root(part.part_name)
		var key =  "%d:%s" % [rd.get_instance_id(), "drag" if root == "pelvis" else root]
		if _seen_dead.has(key):
			continue
		var at =  part.global_position
		var skip =  Bodies.rids(p).duplicate()
		skip.append_array(rd.rids())
		for nm in rd.piece_of(root):
			var b =  rd.body(str(nm))
			if b != null:
				skip.append(b.get_rid())
		if me.distance_to(at) > WITNESS or not _sees(eye, at, skip):
			continue
		_seen_dead[key] = true
		if (mode == Mode.CALM or mode == Mode.ALERT) and calm:
			_corpse(rd, at)
			return
		if calm and mode == Mode.EVACUATE:
			fear.add(NpcFear.CORPSE)
	_wary(eye, me)
	if calm and watching:
		if mode != Mode.EVACUATE:
			_crowd(eye, me, dt)
		_ladder()
		return
	if not _aimed and (mode == Mode.CALM or mode == Mode.ALERT or mode == Mode.SHOCK) and _fighter():
		for n in Npc.all:
			if n == npc or not is_instance_valid(n) or n.brain == null or n.brain.mode != Mode.FLEE\
			or n.brain.threat == npc or not n.is_walking():
				continue
			var at =  n.global_position
			if me.distance_to(at) > TELL or not _sees(eye, at + Vector3.UP * CHEST, n.ragdoll.rids()):
				continue
			if n.brain.threat_pos != Vector3.INF and mode != Mode.ALERT:
				_alert(n.brain.threat_pos, n.brain.threat)
			return


func _watch_aim(gunman: Node3D, _victim: Node3D, dt: float) -> void :
	combat.violent(gunman)
	threat = gunman
	threat_pos = _where(gunman)
	_seen_now = true
	_react_seen = true
	fear.add(NpcFear.AIM_OTHER * dt)
	if mode == Mode.CALM or mode == Mode.ALERT:
		_freeze_on(Bodies.eye(gunman), gunman, fear.freeze_for(NpcFear.FREEZE_WITNESS))


func _wary(eye: Vector3, me: Vector3) -> void :
	if npc.profile == null or npc.profile.hostile or npc.profile.law or npc.profile.fearless or npc.match_id != 0:
		return
	if mode != Mode.CALM and mode != Mode.ALERT:
		return
	var calm =  _calm_kind()
	var reach =  NpcFear.WARY_RANGE * NpcFear.WARY_RANGE
	var cands: Array[Node3D] = []
	for p in nav.players:
		if is_instance_valid(p) and not Cheats.is_ignored(p):
			cands.append(p)
	for n in Npc.all:
		if n != npc and is_instance_valid(n) and me.distance_squared_to(n.global_position) < reach:
			cands.append(n)
	for c in cands:
		var at =  _where(c)
		var flat =  Vector2(me.x - at.x, me.z - at.z)
		var d =  flat.length()
		var feared =  fears(c)
		if d > (NpcFear.WARY_RANGE if feared else NpcFear.WARY_DRAWN):
			continue
		if Bodies.down(c) or Bodies.dead(c) or Bodies.zombie(c) or NpcSquads.friendly(npc, c):
			continue
		var drawn =  Bodies.armed_drawn(c)
		var carried =  NpcSquads.best_kind(c) != "unarmed"
		if not drawn and not carried and not feared:
			continue
		if not feared and not drawn and d > NpcFear.WARY_CARRIED:
			continue
		var c_eye =  Bodies.eye(c)
		if d > CLOSE and not _faces(eye, c_eye):
			continue
		var v =  Bodies.velocity(c)
		var closing =  Vector2(v.x, v.z).dot(flat / maxf(d, 0.01))
		var near =  d <= NpcFear.WARY_TOUCH
		if not feared and not near and closing < NpcFear.WARY_SPEED and npc.wander.shying != c:
			continue
		if not calm and combat.resolve.margin(c) >= 0.0:
			continue
		if not _sees(eye, c_eye, Bodies.rids(c)):
			continue
		if mode == Mode.CALM:
			npc.wander.shy(c)
			return
		if feared or combat.violent_within(c, NpcCombat.DANGER_TIME * 2.0):
			fear.raise_to(NpcFear.EVACUATE + 0.02)
			_react_seen = true
		if threat == null or threat == c:
			threat = c
			threat_pos = at
		return


func _steps(c: Node3D, me: Vector3) -> float:
	var r =  Bodies.noise(c) * hear_reach() / HEAR
	if r <= 0.0:
		return -1.0
	var d =  me.distance_to(Bodies.feet(c))
	return d / r if d <= r else -1.0


func _noticed(c: Node3D, eye: Vector3, far: float, heard =  -1.0) -> bool:
	for id in _aware.keys():
		var e: Array = _aware[id]
		if not is_instance_valid(instance_from_id(id)):
			_aware.erase(id)
			continue
		if c == null or id != c.get_instance_id():
			e[0] = float(e[0]) - SENSE_EVERY * SPOT_LOSE
			if float(e[0]) <= 0.0:
				_aware.erase(id)
	if c == null:
		return false
	if npc.match_id != 0 or npc.profile.zombie or Match.active() or combat.provoked_by(c) or NpcSquads.aiming_at(c, npc):
		return true
	var t =  lerpf(HEARD.x, HEARD.y, pow(clampf(heard, 0.0, 1.0), 2.0))
	if heard < 0.0:
		t = lerpf(SPOT.x, SPOT.y, pow(clampf(far, 0.0, 1.0), 1.5))
		var to =  Bodies.chest(c) - eye
		var flat =  Vector2(to.x, to.z)
		if flat.length() > 0.05:
			t *= 1.0 + SPOT_SIDE * clampf(absf(npc.facing().angle_to(flat.normalized())) / deg_to_rad(FOV_ALERT), 0.0, 1.0)
		if Bodies.lying(c):
			t *= SPOT_PRONE
		elif c is Player and (c as Player).crouching:
			t *= SPOT_CROUCH
		var v =  Bodies.velocity(c)
		var speed =  Vector2(v.x, v.z).length()
		if speed < 0.3:
			t *= SPOT_STILL
		elif speed > 3.0:
			t *= SPOT_RUN
		if Bodies.armed_drawn(c):
			t *= SPOT_ARMED
	if mode == Mode.ALERT:
		t *= SPOT_ALERT
	if combat.remembers(c):
		t *= SPOT_KNOWN
	var id =  c.get_instance_id()
	var have: Array = _aware.get(id, [0.0])
	have[0] = float(have[0]) + SENSE_EVERY / maxf(t, 0.01)
	_aware[id] = have
	if float(have[0]) >= 1.0:
		_aware.erase(id)
		return true
	if float(have[0]) >= SPOT_LOOK and mode == Mode.CALM:
		if heard >= 0.0 and _turn_to != c:
			npc.wander.rest()
			_turn_to = c
		npc.wander.watching = c
	return false


func _heard_face() -> Vector3:
	if _turn_to == null or not is_instance_valid(_turn_to) or not _aware.has(_turn_to.get_instance_id()):
		_turn_to = null
		return Vector3.INF
	return Bodies.feet(_turn_to)


func _crowd(eye: Vector3, me: Vector3, dt: float) -> void :
	var run =  0.0
	var watch =  0.0
	var still =  0.0
	var src: Npc = null
	var best =  INF
	var top =  0.0
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or n.brain == null or not n.is_walking() or Bodies.zombie(n):
			continue
		var at =  n.global_position
		var d =  me.distance_to(at)
		if d > TELL:
			continue
		if d > CLOSE and not _faces(eye, at + Vector3.UP * CHEST):
			continue
		var m =  n.brain.mode
		if m == Mode.FLEE or m == Mode.EVACUATE:
			if n.brain.threat == npc or not _sees(eye, at + Vector3.UP * CHEST, n.ragdoll.rids()):
				continue
			run += 1.0
			top = maxf(top, n.brain.fear.value)
			if d < best and n.brain.threat_pos != Vector3.INF:
				best = d
				src = n
		elif m == Mode.ALERT or m == Mode.SHOCK or m == Mode.SURRENDER:
			watch += 1.0
		elif m == Mode.CALM:
			still += 1.0
	if run <= 0.0:
		return
	var gain =  NpcFear.crowd(run, watch, still) * dt
	if gain <= 0.0 or fear.value >= top - NpcFear.HYST:
		return
	fear.add(minf(gain, (top - NpcFear.HYST - fear.value) / maxf(fear.k, 0.01)))
	_react_seen = true
	if src != null and (threat_pos == Vector3.INF or mode == Mode.CALM):
		threat = src.brain.threat if is_instance_valid(src.brain.threat) else null
		threat_pos = src.brain.threat_pos
		corpse = src.brain.corpse


func _maw_check(eye: Vector3, me: Vector3) -> bool:
	if PropMaw.all.is_empty() or Bodies.zombie(npc):
		return false
	var m =  _maw_near(eye, me)
	if m == null:
		return false
	if fleeing() and threat == m:
		_flee_t = FLEE_TIME
		_since_seen = 0.0
		_seen_now = true
		threat_pos = m.global_position
		fear.raise_to(NpcFear.FLEE + 0.1)
		if mode == Mode.FLEE:
			return false
	fear.add(NpcFear.ZOMBIE)
	_flee(m.global_position, m, false, true)
	return true


func _maw_near(eye: Vector3, me: Vector3) -> PropMaw:
	var best: PropMaw = null
	var best_d =  INF
	for m in PropMaw.all:
		if not is_instance_valid(m) or not m.is_inside_tree():
			continue
		var d =  me.distance_to(m.global_position)
		if d >= best_d or d > MAW_SEE:
			continue
		if d <= MAW_HEAR or _sees(eye, m.eye(), m.rids(), MAW_SEE) or _sees(eye, m.global_position + Vector3.UP * 1.4, m.rids(), MAW_SEE):
			best = m
			best_d = d
	return best


func _zombie_near(eye: Vector3, me: Vector3) -> Node3D:
	for p in nav.players:
		if not is_instance_valid(p) or not p.zombie or p.is_dead() or p.is_down():
			continue
		if me.distance_to(p.global_position) <= ZOMBIE_SCARE and _sees(eye, Bodies.chest(p), p.self_rids()):
			return p
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or not Bodies.zombie(n) or Bodies.dead(n):
			continue
		if not n.is_walking() and not n.is_prone():
			continue
		if me.distance_to(n.global_position) > ZOMBIE_SCARE:
			continue
		if _sees(eye, Bodies.chest(n), n.ragdoll.rids()):
			return n
	return null


func _fighter() -> bool:
	return npc.profile != null and (npc.profile.armed() or npc.profile.fighter)


func _hunted(eye: Vector3) -> Node3D:
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or n.brain == null or n.brain.mode != Mode.COMBAT:
			continue
		if NpcSquads.allied(npc, n) or Bodies.down(n):
			continue
		var t =  n.brain.combat.target
		if t != npc and not (is_instance_valid(t) and t is Npc and NpcSquads.allied(npc, t)):
			continue
		if npc.global_position.distance_to(n.global_position) > sight_reach():
			continue
		if _sees(eye, Bodies.chest(n), n.ragdoll.rids()) or _steps(n, npc.global_position) >= 0.0:
			return n
	return null


func _huddle(dt: float) -> bool:
	var me =  npc.global_position
	if not nav.ready_at(me):
		npc.mover.stop()
		return true
	if npc.mover.status == NpcMover.Status.MOVING and _hold_wait > 0.0:
		return true
	if _hold_wait > 0.0:
		_hold_wait -= dt
		_hold_scan(dt, me)
		return true
	var best: Node3D = null
	var best_d =  INF
	for c in NpcSquads.people(nav):
		if c == npc or Bodies.dead(c) or Bodies.zombie(c) or not Match.allies(npc.match_id, Match.side(c)):
			continue
		var d =  me.distance_to(Bodies.feet(c))
		if d < best_d:
			best_d = d
			best = c
	var anchor =  me
	if best != null:
		anchor = Bodies.feet(best)
		_hold_home = Vector3.INF
	else:
		if _hold_home == Vector3.INF or me.distance_to(_hold_home) > HUDDLE * 2.0:
			_hold_home = me
		anchor = _hold_home
	if best != null and best_d > HUDDLE:
		_hold_wait = 0.0
		seeking = npc.mover.go(nav.closest(anchor + _hold_ring()))
		return true
	_hold_anchor = anchor
	_hold_wait = randf_range(HOLD_WAIT.x, HOLD_WAIT.y)
	_hold_look_t = 0.0
	for i in 4:
		var spot =  nav.closest(anchor + _hold_ring())
		if spot.distance_to(me) >= HOLD_STEP and npc.mover.go(spot):
			return true
	return true


func _hold_ring() -> Vector3:
	var a =  randf() * TAU
	return Vector3(sin(a), 0.0, cos(a)) * randf_range(HOLD_SPOT.x, HOLD_SPOT.y)


func _hold_scan(dt: float, me: Vector3) -> void :
	_hold_look_t -= dt
	if _hold_look_t <= 0.0 or _hold_face == Vector3.INF:
		_hold_look_t = randf_range(HOLD_LOOK.x, HOLD_LOOK.y)
		var out =  me - _hold_anchor if _hold_anchor != Vector3.INF else Vector3.ZERO
		out.y = 0.0
		var base =  atan2(out.x, out.z) if out.length() > 0.5 else randf() * TAU
		var a =  base + randf_range( - HOLD_TURN, HOLD_TURN)
		_hold_face = Vector3(sin(a), 0.0, cos(a))
	var p =  me + _hold_face * 8.0 + Vector3.UP * 1.5
	npc.face_at = p
	npc.look_point = p


func seek(dt: float) -> bool:
	if npc.profile == null or not (npc.profile.hostile or npc.profile.vigilante):
		seeking = false
		return false
	_seek_t -= dt
	if _seek_t > 0.0 and npc.mover.status == NpcMover.Status.MOVING:
		return seeking
	_seek_t = SEEK_EVERY
	var was =  seeking
	seeking = false
	if npc.match_id != 0 and FpsRules.infection and FpsRules.balance and not npc.profile.zombie:
		return _huddle(dt)
	var me =  npc.global_position
	var best: Node3D = null
	var best_d =  SEEK_RANGE if npc.match_id == 0 else INF
	var best_at =  Vector3.INF
	var informed =  _informed()
	var cands =  NpcSquads.people(nav)
	cands.erase(npc)
	if informed:
		cands.clear()
		for id in _known.keys():
			var e: Array = _known[id]
			var raw: Variant = e[0]
			if not is_instance_valid(raw) or _clock - float(e[2]) > KNOW_MEMORY:
				_known.erase(id)
				continue
			cands.append(raw as Node3D)
	for c in cands:
		if not NpcSquads.hunts(npc, c) or not combat.would_attack(c) or fears(c) or combat.lost_track(c):
			continue
		var at =  Bodies.feet(c)
		if informed:
			at = (_known[c.get_instance_id()] as Array)[1]
		var d =  me.distance_to(at)
		if npc.match_id == 0 and d < SEEK_NEAR and not combat.remembers(c):
			continue
		if d < best_d:
			best_d = d
			best = c
			best_at = at
	_seek_run = false
	_seek_close = false
	if best == null and was:
		npc.wander.rest()
	if best == null or not nav.ready_at(me):
		return false
	var err =  best_d * SEEK_ERROR
	var ang =  randf() * TAU
	var goal =  nav.closest(best_at + Vector3(sin(ang), 0.0, cos(ang)) * randf() * err)
	if me.distance_to(goal) < 1.5 or (informed and me.distance_to(best_at) < KNOW_ARRIVE):
		if informed:
			_known.erase(best.get_instance_id())
			if was:
				npc.wander.rest()
		return false
	var armed =  combat.has_gun()
	_seek_run = npc.profile.aggression >= 0.9 or best_d > SEEK_RUN or armed
	_seek_close = armed and best_d <= SEEK_RUN
	seeking = npc.mover.go(goal) or combat.go_near(goal, Bodies.chest(best))
	return seeking


func fears(c: Node) -> bool:
	return c != null and float(_feared.get(c.get_instance_id(), - INF)) > _clock


func _informed() -> bool:
	return npc.match_id == 0 and not Match.active() and npc.profile != null and not npc.profile.zombie


func know(c: Node3D, at: Vector3 = Vector3.INF) -> void :
	if c == null or not is_instance_valid(c) or c == npc:
		return
	_known[c.get_instance_id()] = [c, Bodies.feet(c) if at == Vector3.INF else at, _clock]


func _hunt(eye: Vector3, me: Vector3) -> bool:
	var best: Node3D = null
	var best_d =  INF
	var cands =  NpcSquads.people(nav)
	cands.erase(npc)
	var reach =  combat.sight()
	var best_heard =  -1.0
	for c in cands:
		if not is_instance_valid(c) or not NpcSquads.hunts(npc, c):
			continue
		if not combat.would_attack(c):
			continue
		var d =  me.distance_to(Bodies.feet(c))
		if d > reach or d >= best_d:
			continue
		var heard =  -1.0
		if not _sees(eye, Bodies.chest(c), Bodies.rids(c), reach):
			heard = _steps(c, me)
			if heard < 0.0:
				continue
		know(c)
		best = c
		best_d = d
		best_heard = heard
	if not _noticed(best, eye, best_d / maxf(reach, 1.0), best_heard):
		return false
	var v =  combat.decide(best, NpcSquads.aiming_at(best, npc), true)
	if v != NpcCombat.Verdict.FIGHT:
		return false
	combat.provoke(best)
	if trace:
		print("    [%s] hunts %s" % [npc.name, best.name])
	_engage(best)
	return true


func _threat(by: Node3D, kind: int) -> void :
	if by == null or not is_instance_valid(by) or by == npc or NpcSquads.friendly(npc, by):
		return
	if npc.is_prone():
		_crawl_alarm(_where(by), by)
		return
	if _calm_kind() and (kind == Threat.CRY or kind == Threat.WITNESS) and mode != Mode.COMBAT:
		combat.violent(by)
		_scared_by(by, NpcFear.WITNESS)
		return
	if kind == Threat.ATTACKED or kind == Threat.AIMED or kind == Threat.CRY or kind == Threat.WITNESS:
		combat.provoke(by)
	if kind == Threat.ATTACKED or kind == Threat.CRY or kind == Threat.WITNESS:
		combat.violent(by)
	if mode == Mode.COMBAT:
		combat.notice(by)
		return
	var aimed =  kind == Threat.AIMED or NpcSquads.aiming_at(by, npc)
	var v =  combat.decide(by, aimed)
	if v == NpcCombat.Verdict.FIGHT and not combat.can_engage(by):
		v = NpcCombat.Verdict.SURRENDER if aimed and npc.profile != null and npc.profile.surrender else NpcCombat.Verdict.FLEE
	var law =  by is Npc and (by as Npc).profile != null and (by as Npc).profile.law
	if aimed and law and npc.profile != null and not npc.profile.hostile:
		v = NpcCombat.Verdict.SURRENDER if npc.profile.surrender else NpcCombat.Verdict.FLEE
	if trace:
		print("    [%s] threat %s from %s -> %s" % [npc.name, Threat.keys()[kind], by.name, NpcCombat.Verdict.keys()[v]])
	verdict(v, by)


func _scared_by(by: Node3D, dv: float) -> void :
	fear.add(dv)
	combat.provoke(by)
	threat = by
	threat_pos = _where(by)
	_seen_now = true
	_react_seen = true
	if mode == Mode.CALM or mode == Mode.ALERT:
		_freeze_on(Bodies.eye(by), by, fear.freeze_for(NpcFear.FREEZE_WITNESS))


func _gunpoint(by: Node3D) -> void :
	if mode == Mode.SURRENDER:
		if fear.distrusts(by) and not _fighter() and yielder.clear_t > BETRAY_FRESH:
			yielder.end()
			mode = Mode.ALERT
			_flee(_where(by), by)
			return
		_surrender(by)
		return
	if mode == Mode.COMBAT and combat.target == by:
		return
	if npc.is_prone():
		return
	if fear.distrusts(by) and not _fighter():
		fear.raise_to(NpcFear.FLEE + 0.1)
		_flee(_where(by), by)
		return
	_threat(by, Threat.AIMED)


func verdict(v: int, by: Node3D) -> void :
	match v:
		NpcCombat.Verdict.FIGHT:
			_engage(by)
		NpcCombat.Verdict.DEFEND:
			_engage(by, true)
		NpcCombat.Verdict.SURRENDER:
			combat.resolve.broke(by)
			if combat.engaged():
				combat.disengage()
			_surrender(by)
		_:
			combat.resolve.broke(by)
			if combat.engaged():
				combat.disengage()
			if mode == Mode.COMBAT:
				mode = Mode.ALERT
			_flee(_where(by), by)


func _engage(by: Node3D, defence =  false) -> void :
	var fresh =  mode != Mode.COMBAT or combat.target != by
	mode = Mode.COMBAT
	after_fight = 0.0
	threat = by
	threat_pos = _where(by)
	flee_goal = Vector3.INF
	hiding = false
	cowering = false
	corpse = false
	_clear_t = 0.0
	npc.mover.stop()
	combat.engage(by, defence)
	if fresh:
		engages += 1
		NpcEvents.contact(npc, by, _where(by))


func retarget(by: Node3D) -> void :
	if by == null or not is_instance_valid(by):
		return
	if mode != Mode.COMBAT:
		_engage(by)
		return
	threat = by
	threat_pos = _where(by)
	combat.engage(by, combat.defend)
	NpcEvents.contact(npc, by, _where(by))


func combat_over(was: Node3D = null) -> void :
	npc.mover.stop()
	npc.mover.ignore = null
	npc.combat_back = false
	npc.step_want = Vector2.INF
	npc.combat_crouch = false
	var scene =  threat_pos
	if is_instance_valid(was):
		scene = Bodies.feet(was)
	if npc.profile != null and npc.profile.hostile:
		mode = Mode.CALM
		threat = null
		suspect = null
		look_at = Vector3.INF
		_seek_t = randf_range(SEEK_PAUSE.x, SEEK_PAUSE.y)
		_sense_t = 0.0
		_hold_wait = 0.0
		npc.wander.leave(scene)
		return
	_alert(scene + Vector3.UP * THREAT_EYE, null)
	after_fight = randf_range(AFTER_FIGHT.x, AFTER_FIGHT.y)


func _leave_scene() -> void :
	var from =  look_at
	combat.holster_now()
	_calm()
	if from != Vector3.INF:
		npc.wander.leave(from)


func _on_body() -> bool:
	var focus =  look_at
	if is_instance_valid(suspect) and suspect != npc and (suspect is Player or suspect is TrainingDummy):
		if Bodies.down(suspect):
			return true
		focus = Bodies.feet(suspect)
	return focus != Vector3.INF and _body_near(focus)


func _body_near(p: Vector3) -> bool:
	for rd in nav.ragdolls():
		if not is_instance_valid(rd) or rd == npc.ragdoll:
			continue
		if rd.on_feet and (rd.bleeding == null or not rd.bleeding.dead):
			continue
		var b =  rd.part_position("pelvis")
		if Vector2(b.x - p.x, b.z - p.z).length() <= BODY_NEAR and absf(b.y - p.y) <= BODY_RISE:
			return true
	return false


func _tick_investigate() -> void :
	if _investigate or look_at == Vector3.INF or not _fighter() or npc.profile == null:
		return
	if not npc.profile.law and npc.profile.aggression < 0.5:
		return
	if _alert_len - _alert_t < INVESTIGATE_AFTER:
		return
	_investigate = true
	var me =  npc.global_position
	if me.distance_to(look_at) <= INVESTIGATE_NEAR or not nav.ready_at(me):
		return
	var goal =  nav.closest(look_at + (me - look_at).normalized() * INVESTIGATE_NEAR * 0.75)
	if npc.mover.go(goal):
		_alert_t = maxf(_alert_t, _alert_len)


func _aiming(p: Player) -> bool:
	return is_instance_valid(p) and not p.is_down() and not p.is_dead() and p.weapon is FPWeapon\
	and p.weapon.equipped and p.weapon.ads


func _armed(n: Node3D) -> bool:
	if not is_instance_valid(n):
		return false
	if n is Player:
		var p =  n as Player
		return not p.is_down() and (p.weapon is FPWeapon or p.weapon is FPMelee
			or p.weapon is FPGrenade) and p.weapon.equipped
	return not Bodies.down(n) and Bodies.armed_drawn(n)


func _nade_near(eye: Vector3, me: Vector3) -> FragGrenade:
	if FragGrenade.live.is_empty():
		_seen_nades.clear()
		return null
	for g in FragGrenade.live:
		if not is_instance_valid(g) or not g.is_inside_tree():
			continue
		var at =  g.global_position
		var d =  me.distance_to(at)
		if d > NADE_SEE or d > maxf(NADE_MIN, (g.def.radius if g.def != null else 5.0) * NADE_DANGER):
			continue
		if _seen_nades.has(g.get_instance_id()) or Cheats.is_ignored(g.thrower):
			continue
		var skip: Array[RID] = [g.get_rid()]
		if d <= NADE_HEAR or _sees(eye, at, skip):
			_seen_nades[g.get_instance_id()] = true
			return g
	return null


func _nade_check(eye: Vector3, me: Vector3) -> bool:
	var g =  _nade_near(eye, me)
	if g == null:
		return false
	_flee(g.global_position, g.thrower, false, true)
	NpcEvents.cry(npc, g.thrower, g.global_position)
	return true


func on_swung(attacker: Node3D, eye: Vector3, view: Vector3, reach: float) -> void :
	if not is_instance_valid(attacker) or attacker == npc or Cheats.is_ignored(attacker):
		return
	if attacker is Player and (npc.profile == null or npc.profile.preset != NpcProfile.DEFAULT):
		return
	var me =  npc.global_position + Vector3.UP * CHEST
	var to =  me - eye
	var d =  to.length()
	var from =  _where(attacker)
	var hit_zone =  d <= reach + SWING_MARGIN and rad_to_deg(view.angle_to(to)) <= SWING_CONE
	if hit_zone and _steps(attacker, npc.global_position) < 0.0 and not _sees(npc.avatar.eye_position(), eye, _rids_of(attacker)):
		hit_zone = false
	if npc.is_prone():
		if hit_zone:
			_crawl_alarm(from, attacker)
		return
	if not npc.is_walking():
		return
	if NpcSquads.friendly(npc, attacker):
		return
	if hit_zone:
		if mode != Mode.COMBAT:
			_startle(from)
		_attacked(attacker, from)
		return
	if d <= SWING_SCARE and mode != Mode.FLEE and mode != Mode.COMBAT\
	and _sees(npc.avatar.eye_position(), eye, _rids_of(attacker)):
		_witness(attacker, null)


static func _view(p: Player) -> Vector3:
	return - Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)).z


static func _aim_target(p: Player, p_eye: Vector3, view: Vector3) -> Npc:
	return NpcYield.aim_target(p, p_eye, view)


func _faces(eye: Vector3, target: Vector3) -> bool:
	var to =  target - eye
	var flat =  Vector2(to.x, to.z)
	if flat.length_squared() < 1e-06:
		return true
	return rad_to_deg(absf(npc.facing().angle_to(flat.normalized()))) <= fov_deg()


func in_cone(eye: Vector3, target: Vector3) -> bool:
	var to =  target - eye
	var flat =  Vector2(to.x, to.z)
	if flat.length_squared() <= 1e-06:
		return true
	var cone =  FOV_ALERT * fov_deg() / FOV if mode != Mode.CALM else fov_deg()
	if to.length() <= CLOSE:
		cone = maxf(cone, PERIPHERAL)
	return rad_to_deg(absf(npc.facing().angle_to(flat.normalized()))) <= cone


func _sees(eye: Vector3, target: Vector3, skip: Array[RID], reach =  -1.0) -> bool:
	if reach < 0.0:
		reach = sight_reach()
	if eye.distance_to(target) > reach or not in_cone(eye, target):
		return false
	var ex =  npc.ragdoll.rids().duplicate()
	ex.append_array(skip)
	_ray.from = eye
	_ray.to = target
	_ray.exclude = ex
	return npc.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func on_gunshot(shooter: Node3D, muzzle: Vector3, end: Vector3, victim: Node, victim_pos: Vector3, loud =  1.0) -> void :
	if shooter == npc or Cheats.is_ignored(shooter):
		return
	if not npc.is_walking() and victim != npc:
		return
	var me =  npc.global_position
	var from =  _where(shooter) if is_instance_valid(shooter) else muzzle
	if victim == npc:
		_betrayal(shooter)
	var friendly =  is_instance_valid(shooter) and NpcSquads.friendly(npc, shooter)
	if npc.is_prone():
		if (victim == npc or me.distance_to(muzzle) <= hear_reach() * loud) and not friendly:
			_crawl_alarm(from, shooter)
		return
	if victim == npc:
		if friendly:
			_startle(from)
			return
		fear.add(NpcFear.HIT)
		_attacked(shooter, from)
		return
	if friendly:
		_assist(shooter, victim as Node3D)
		return
	var chest =  me + Vector3.UP * CHEST
	var near =  me.distance_to(muzzle) <= CLOSE * loud or (victim != null and me.distance_to(victim_pos) <= CLOSE)
	if chest.distance_to(Geometry3D.get_closest_point_to_segment(chest, muzzle, end)) <= WHIZZ:
		if mode != Mode.COMBAT:
			_startle(from)
		fear.add(NpcFear.WHIZZ)
		combat.on_hit(shooter)
		_attacked(shooter, from)
		return
	if mode == Mode.COMBAT:
		if shooter == combat.target and me.distance_to(muzzle) <= hear_reach() * loud:
			combat.heard(shooter)
		return
	if near:
		_startle(from)
	if victim != null and me.distance_to(victim_pos) <= WITNESS\
	and _sees(npc.avatar.eye_position(), victim_pos, _rids_of(victim)):
		_witness(shooter, victim as Node3D)
		return
	var reach =  hear_reach() * loud
	if not near and me.distance_to(muzzle) > reach:
		return
	if not _fighter():
		var dv =  NpcFear.SHOT_NEAR if near else NpcFear.SHOT_BASE + NpcFear.SHOT_LOUD * loud\
		* clampf(1.0 - me.distance_to(muzzle) / maxf(reach, 1.0), 0.0, 1.0)
		fear.add(dv, "shot")
		combat.violent(shooter)
		_note(from, shooter)
	_heard(muzzle, shooter)


func on_struck(attacker: Node3D, victim: Node, at: Vector3) -> void :
	if attacker == npc or Cheats.is_ignored(attacker):
		return
	var from =  _where(attacker) if is_instance_valid(attacker) else at
	if victim == npc:
		_betrayal(attacker)
	var friendly =  is_instance_valid(attacker) and NpcSquads.friendly(npc, attacker)
	if npc.is_prone():
		if (victim == npc or npc.global_position.distance_to(at) <= WITNESS) and not friendly:
			_crawl_alarm(from, attacker)
		return
	if victim == npc:
		if friendly:
			return
		fear.add(NpcFear.STRUCK)
		combat.on_hit(attacker)
		_attacked(attacker, from)
		return
	if not npc.is_walking():
		return
	if npc.global_position.distance_to(at) > WITNESS or not _sees(npc.avatar.eye_position(), at, _rids_of(victim)):
		return
	if friendly:
		_assist(attacker, victim as Node3D)
		return
	if mode == Mode.COMBAT:
		return
	_witness(attacker, victim as Node3D)


func _betrayal(by: Node3D) -> void :
	if is_instance_valid(by) and Bodies.driven(by):
		combat.betray(by)


func startled_by_car(_car: Vehicle) -> void :
	car_scares += 1


func grabbed_by(z: Node3D) -> void :
	grabbed += 1
	if is_instance_valid(z):
		combat.on_hit(z)


func _witness(attacker: Node3D, victim: Node3D) -> void :
	if attacker == null or not is_instance_valid(attacker) or NpcSquads.friendly(npc, attacker):
		return
	combat.violent(attacker)
	if victim != null and is_instance_valid(victim) and Bodies.surrendered(victim):
		fear.distrust(attacker)
	if victim != null and is_instance_valid(victim) and victim != npc and NpcSquads.allied(npc, victim):
		combat.ally_hit(attacker)
		combat.provoke(attacker)
		_threat(attacker, Threat.CRY)
		return
	var culprit =  attacker
	if victim != null and is_instance_valid(victim) and _started(victim, attacker):
		culprit = victim
	if npc.profile != null and npc.profile.law and npc.profile.armed():
		if not Bodies.down(culprit) and not Bodies.surrendered(culprit) and not Bodies.dead(culprit):
			combat.provoke(culprit)
			_threat(culprit, Threat.WITNESS)
		return
	if _calm_kind():
		var down =  victim != null and is_instance_valid(victim) and (Bodies.down(victim) or Bodies.dead(victim))
		_scared_by(attacker, NpcFear.WITNESS + (NpcFear.WITNESS_DOWN if down else 0.0))
		return
	if not _fighter():
		_threat(attacker, Threat.WITNESS)
		return
	if culprit == attacker and _innocent(victim, attacker):
		_threat(attacker, Threat.WITNESS)
		return
	if mode == Mode.CALM or mode == Mode.ALERT:
		_heard(Bodies.feet(attacker), attacker)


func _started(victim: Node3D, attacker: Node3D) -> bool:
	var a =  attacker as Npc
	if a != null and a.brain != null and a.brain.combat.provoked_by(victim):
		return true
	var v =  victim as Npc
	if v == null or v.profile == null or v.brain == null:
		return false
	return v.profile.hostile and (v.brain.combat.target == attacker or v.brain.mode == Mode.COMBAT)


func _innocent(victim: Node3D, attacker: Node3D) -> bool:
	if victim == null or not is_instance_valid(victim):
		return false
	if victim is Npc:
		var v =  victim as Npc
		if v.profile != null and v.profile.hostile:
			return false
		return v.brain == null or v.brain.combat.target != attacker
	return not _started(victim, attacker)


func _assist(ally: Node3D, foe: Node3D) -> void :
	if foe == null or not is_instance_valid(foe) or foe == npc or NpcSquads.friendly(npc, foe):
		return
	if not (foe is Player or foe is Npc) or Bodies.dead(foe) or Bodies.surrendered(foe):
		return
	var a =  ally as Npc
	if a == null or a.brain == null or a.brain.combat.target != foe:
		return
	combat.provoke(foe)
	if mode == Mode.COMBAT or mode == Mode.SURRENDER:
		return
	if _sees(npc.avatar.eye_position(), Bodies.chest(foe), Bodies.rids(foe)):
		_threat(foe, Threat.CRY)
	else:
		_heard(_where(foe), foe)


func on_explosion(ex: Explosion) -> void :
	if not npc.is_walking() or Cheats.is_ignored(ex.instigator):
		return
	var d =  npc.global_position.distance_to(ex.position)
	var by =  ex.instigator as Node3D
	if npc.is_prone():
		if d <= hear_reach():
			_crawl_alarm(ex.position, by)
		return
	var r =  ex.def.radius if ex.def != null else 5.0
	if is_instance_valid(by) and by != npc and d <= BLAST_PANIC and not NpcSquads.friendly(npc, by):
		combat.provoke(by)
	if mode == Mode.COMBAT and combat.sworn(combat.target):
		if d <= maxf(r * BLAST_FLEE, BLAST_DUCK):
			_startle(ex.position)
		return
	if d <= maxf(r * BLAST_FLEE, BLAST_DUCK):
		_startle(ex.position)
		fear.add(NpcFear.BLAST_NEAR)
		if combat.engaged():
			combat.disengage()
		_flee(ex.position, by, false, true)
	elif d <= BLAST_PANIC:
		if mode == Mode.COMBAT:
			return
		if not _calm_kind():
			_flee(ex.position, by, false, true)
			return
		fear.add(NpcFear.BLAST_MID, "blast")
		_note(ex.position, by)
		_heard(ex.position, by)
	elif d <= hear_reach():
		if _calm_kind():
			fear.add(NpcFear.BLAST_FAR, "blast")
			_note(ex.position, by)
		_heard(ex.position, by)


func told(at: Vector3, by: Node3D, from: Npc = null) -> void :
	if npc.is_prone() or by == npc or Cheats.is_ignored(by):
		return
	if npc.global_position.distance_to(at) > CRY:
		return
	if from != null and is_instance_valid(from) and NpcSquads.allied(npc, from) and is_instance_valid(by)\
	and (by is Player or by is Npc) and not NpcSquads.friendly(npc, by):
		combat.provoke(by)
		if mode == Mode.COMBAT or mode == Mode.SURRENDER:
			return
		if _sees(npc.avatar.eye_position(), Bodies.chest(by), Bodies.rids(by)):
			_threat(by, Threat.CRY)
			return
	if _calm_kind() and is_instance_valid(by) and (mode == Mode.CALM or mode == Mode.ALERT):
		fear.add(NpcFear.CRY, "cry")
		_note(at, by)
	_heard(at, by)


func _note(at: Vector3, by: Node3D) -> void :
	if fleeing() and threat_pos != Vector3.INF:
		return
	threat_pos = at
	if is_instance_valid(by) and by != npc and (by is Player or by is Npc):
		threat = by


static func _rids_of(n: Node) -> Array[RID]:
	if n is Player:
		return (n as Player).self_rids()
	if n is TrainingDummy:
		return (n as TrainingDummy).ragdoll.rids()
	var none: Array[RID] = []
	return none


func _attacked(by: Node3D, from: Vector3) -> void :
	NpcEvents.cry(npc, by, npc.global_position)
	if is_instance_valid(by):
		combat.on_hit(by)
	if npc.is_prone():
		_crawl_alarm(from, by)
		return
	if mode == Mode.SURRENDER:
		fear.distrust(by)
		fear.add(NpcFear.BETRAYED)
		if _aimed and npc.is_walking():
			return
		yielder.end()
		mode = Mode.ALERT
	if is_instance_valid(by) and (by is Player or by is Npc) and not NpcSquads.friendly(npc, by):
		_threat(by, Threat.ATTACKED)
		return
	_flee(from, by)


func _heard(at: Vector3, by: Node3D) -> void :
	if mode != Mode.CALM and mode != Mode.ALERT:
		return
	if mode == Mode.CALM:
		npc.mover.stop()
	if mode != Mode.ALERT or after_fight > 0.0:
		_investigate = false
	if mode != Mode.ALERT:
		_begin_alert()
	mode = Mode.ALERT
	after_fight = 0.0
	_alert_t = _alert_len
	look_at = at
	suspect = by


func _alert(at: Vector3, by: Node3D) -> void :
	if mode != Mode.ALERT:
		_begin_alert()
	mode = Mode.ALERT
	after_fight = 0.0
	_investigate = false
	flee_goal = Vector3.INF
	_alert_t = _alert_len
	look_at = at
	suspect = by
	flight.stop()
	npc.mover.stop()


func _begin_alert() -> void :
	_alert_len = ALERT_TIME * randf_range(ALERT_SPREAD.x, ALERT_SPREAD.y)
	_react_t = randf_range(REACT.x, REACT.y)
	_scan_t = randf_range(FOCUS_HOLD.x, FOCUS_HOLD.y)
	_glance = Vector3.INF
	_glance_side = 1.0 if randf() < 0.5 else -1.0
	_body_t = randf_range(BODY_LAG.x, BODY_LAG.y)
	_body_face = Vector3.INF
	_fidget_t = randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
	_step_left = 0.0
	alert_look = Vector3.INF


func _alert_life(dt: float) -> void :
	var person =  is_instance_valid(suspect) and suspect != npc and (suspect is Player or suspect is Npc)
	var focus =  Bodies.eye(suspect) if person else look_at
	if focus == Vector3.INF:
		npc.face_at = Vector3.INF
		npc.look_point = Vector3.INF
		alert_look = Vector3.INF
		return
	if _react_t > 0.0:
		_react_t -= dt
		return
	_scan(dt, focus, person)
	npc.look_point = alert_look
	_turn_body(dt, focus)
	npc.face_at = _body_face
	_fidget(dt, focus)


func _scan(dt: float, focus: Vector3, person: bool) -> void :
	_scan_t -= dt
	if _scan_t <= 0.0:
		var slow =  SCAN_ARMED if _fighter() else 1.0
		if _glance == Vector3.INF:
			_glance = _glance_point(focus)
			_scan_t = randf_range(GLANCE_HOLD.x, GLANCE_HOLD.y) * slow
		else:
			_glance = Vector3.INF
			var hold =  FOCUS_HOLD_PERSON if person else FOCUS_HOLD
			_scan_t = randf_range(hold.x, hold.y) * slow
	alert_look = _glance if _glance != Vector3.INF else focus


func _glance_point(focus: Vector3) -> Vector3:
	var eye =  npc.avatar.eye_position()
	var to =  Vector2(focus.x - eye.x, focus.z - eye.z)
	var fwd =  npc.facing()
	var base =  atan2(to.x, to.y) if to.length() > 0.1 else atan2(fwd.x, fwd.y)
	if randf() < GLANCE_TURN:
		_glance_side = - _glance_side
	var ang =  base + _glance_side * deg_to_rad(randf_range(GLANCE_YAW.x, GLANCE_YAW.y))
	var d =  randf_range(GLANCE_DIST.x, GLANCE_DIST.y)
	var rise =  npc.global_position.y - eye.y if randf() < GLANCE_LOW else randf_range(-0.3, 0.3)
	return eye + Vector3(sin(ang) * d, rise, cos(ang) * d)


func _turn_body(dt: float, focus: Vector3) -> void :
	var me =  npc.global_position
	var to =  Vector2(focus.x - me.x, focus.z - me.z)
	if to.length() < 0.3:
		return
	if absf(npc.facing().angle_to(to)) > BODY_TURN:
		_body_t -= dt
		if _body_t <= 0.0:
			_body_face = focus
	else:
		_body_t = randf_range(BODY_LAG.x, BODY_LAG.y)


func _fidget(dt: float, focus: Vector3) -> void :
	if npc.mover.status == NpcMover.Status.MOVING:
		_step_left = 0.0
		return
	if _step_left > 0.0:
		_step_left -= _step_v.length() * dt
		npc.step_want = _step_v
		npc.combat_face = focus
		return
	_fidget_t -= dt
	if _fidget_t > 0.0:
		return
	_fidget_t = randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
	if randf() > FIDGET_CHANCE:
		return
	var me =  npc.global_position
	var away =  Vector2(me.x - focus.x, me.z - focus.z)
	if away.length() < 0.1:
		return
	away = away.normalized()
	var side =  Vector2( - away.y, away.x) * (1.0 if randf() < 0.5 else -1.0)
	var dist: float
	var dirs: Array[Vector2] = []
	if _fighter():
		dist = randf_range(STEP_SIDE_ARMED.x, STEP_SIDE_ARMED.y)
		dirs = [side, - side]
	elif randf() < 0.5:
		dist = randf_range(STEP_BACK.x, STEP_BACK.y)
		var lean =  side * randf_range(0.0, STEP_LEAN)
		dirs = [(away + lean).normalized(), (away - lean).normalized()]
	else:
		dist = randf_range(STEP_SIDE.x, STEP_SIDE.y)
		dirs = [side, - side]
	for d in dirs:
		var to =  me + Vector3(d.x, 0.0, d.y) * dist
		var c =  nav.below(to)
		if Vector2(c.x - to.x, c.z - to.z).length() > NpcMover.SIGHT_EPS or not npc.mover.line_clear(me, to):
			continue
		_step_v = d * randf_range(STEP_SPEED.x, STEP_SPEED.y)
		_step_left = dist
		return


func _end_alert() -> void :
	if _calm_kind() and fear.value >= NpcFear.ALERT_END:
		_alert_t = 0.5
		return
	var from =  look_at
	if is_instance_valid(suspect) and suspect != npc and (suspect is Player or suspect is Npc):
		from = Bodies.feet(suspect)
	var armed =  _fighter()
	_calm()
	if from == Vector3.INF:
		return
	if armed:
		npc.wander.resume(randf_range(MOVE_ON_ARMED.x, MOVE_ON_ARMED.y))
	else:
		npc.wander.leave(from)


func _calm() -> void :
	mode = Mode.CALM
	threat = null
	suspect = null
	look_at = Vector3.INF
	corpse = false
	_react_due = -1.0
	fear.calm_down()
	flight.stop()
	yielder.end()
	npc.wander.rest()


func _shock(body: Vector3, secs =  -1.0) -> void :
	_freeze_on(body, null, secs if secs > 0.0 else fear.freeze_for(NpcFear.FREEZE_BODY, NpcFear.FREEZE_BODY_MAX))
	if mode != Mode.SHOCK:
		return
	threat = null
	threat_pos = body
	corpse = true
	NpcEvents.cry(npc, null, body)


func _corpse(rd: Ragdoll, body: Vector3) -> void :
	var dv =  NpcFear.CORPSE
	var gore =  rd.limbs != null and not rd.limbs.lost.is_empty()
	if gore or NpcFear.death_age(rd.get_instance_id()) <= NpcFear.FRESH_BODY:
		dv += NpcFear.CORPSE_FRESH
	fear.add(dv)
	_react_seen = true
	_shock(body)


func _freeze_on(look: Vector3, by: Node3D, secs: float) -> void :
	if mode != Mode.CALM and mode != Mode.ALERT:
		return
	mode = Mode.SHOCK
	shocks += 1
	_shock_react = randf_range(REACT.x, REACT.y)
	_shock_t = secs + _shock_react
	look_at = look
	_react_due = -1.0
	if is_instance_valid(by):
		threat = by
		threat_pos = _where(by)


func _after_shock() -> void :
	var want =  fear.tier_of(NpcFear.Tier.CALM)
	if want >= NpcFear.Tier.ALERT and want < NpcFear.Tier.FLEE and _threat_close():
		want = NpcFear.Tier.FLEE
	if want >= NpcFear.Tier.EVACUATE:
		mode = Mode.ALERT
		_climb_to(want)
		return
	var at =  look_at if look_at != Vector3.INF else threat_pos
	_alert(at, threat if is_instance_valid(threat) else null)


func _flee(from: Vector3, by: Node3D, from_corpse =  false, urgent =  false) -> void :
	if mode == Mode.SURRENDER and not urgent:
		return
	if combat.engaged():
		combat.disengage()
	var fresh =  mode != Mode.FLEE
	var was_evac =  mode == Mode.EVACUATE
	mode = Mode.FLEE
	fear.raise_to(NpcFear.FLEE + 0.1)
	if is_instance_valid(by) and by != npc and (by is Player or by is Npc):
		_feared[by.get_instance_id()] = _clock + FEAR_MEMORY
	if is_instance_valid(by):
		threat = by
	elif fresh:
		threat = null
	threat_pos = from
	corpse = from_corpse and threat == null
	_flee_t = CORPSE_FLEE_TIME if corpse else FLEE_TIME
	_flee_safe = CORPSE_SAFE if corpse else FLEE_SAFE
	_since_seen = 0.0
	_react_due = -1.0
	if yielder.by != null:
		yielder.end()
	if fresh:
		flees += 1
		fear.mark_danger(from)
		flight.begin( not was_evac, false)
	elif urgent:
		flight.bolt()


func _evacuate(from: Vector3, by: Node3D) -> void :
	if mode == Mode.SURRENDER:
		return
	if combat.engaged():
		combat.disengage()
	var fresh =  mode != Mode.EVACUATE and mode != Mode.FLEE
	mode = Mode.EVACUATE
	if is_instance_valid(by):
		threat = by
	elif fresh:
		threat = null
	threat_pos = from
	_react_due = -1.0
	if yielder.by != null:
		yielder.end()
	if fresh:
		evacuations += 1
		_since_seen = 0.0
		_flee_t = FLEE_TIME
		_flee_safe = FLEE_SAFE
		fear.mark_danger(from)
	flight.begin(fresh, true)


func _surrender(by: Node3D) -> void :
	threat = by
	threat_pos = _where(by)
	combat.yield_to(by)
	fear.raise_to(NpcFear.AIMED_FLOOR)
	if mode == Mode.SURRENDER:
		if yielder.by != by:
			yielder.begin(by)
		yielder.clear_t = 0.0
		return
	if combat.engaged():
		combat.disengage()
	mode = Mode.SURRENDER
	surrenders += 1
	flight.stop()
	yielder.begin(by)
	npc.mover.stop()
	NpcEvents.cry(npc, by, npc.global_position)


func _leave_surrender() -> void :
	var p =  threat
	yielder.end()
	mode = Mode.ALERT
	fear.raise_to(NpcFear.EVACUATE + 0.05)
	var alive =  is_instance_valid(p) and (p is Player or p is Npc) and not Bodies.dead(p)
	var from =  _where(p) if alive else threat_pos
	var by: Node3D = p if alive else null
	if fear.value >= NpcFear.FLEE:
		_flee(from, by)
	else:
		_evacuate(from, by)
