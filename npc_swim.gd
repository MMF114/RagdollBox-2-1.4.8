class_name NpcSwim
extends RefCounted

const SPEED =  1.8
const ZOMBIE_SPEED =  1.0
const FWD_TAU =  0.55
const SIDE_DRAG =  3.5
const TURN_RATE =  2.2
const TURN_GAIN =  3.5
const RISE =  0.6
const GOAL_EVERY =  1.5
const NEAR =  1.6
const NEAR_SPEED =  0.55
const REACH =  0.55
const ALIGN =  0.45
const NEAR_HOLD =  2.5
const TRY_EVERY =  0.1
const CLIMB_REACH =  0.3
const NEAR_LAT =  0.35
const CLIMB_WALL =  0.75
const CLIMB_SIDE =  1.0
const SLIDE_TRIES: Array[float] = [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2]
const EXIT_TIME =  1.15
const EXIT_DROP_TIME =  0.3
const WALL_LOOK =  0.7
const LOOK_UP =  1.25
const SCAN_DIRS =  24
const SCAN_RANGE =  40.0
const FAR_COST =  3.0
const FAR_NEAR =  6.0
const STUCK_TIME =  3.0
const STUCK_GAIN =  0.3
const BAN_NEAR =  2.0
const BAN_FAR =  8.0
const BAN_TIME =  30.0
const SURGE =  Vector2(0.18, 0.28)
const SURGE_AT =  Vector2(0.45, 0.78)

var npc: Npc
var on =  false
var exiting =  false
var exit_t =  0.0
var feet_depth =  0.0
var column =  0.0
var water: WaterBody
var pick_us =  0
var stroke =  0.0
var under =  false
var power =  PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var _goal =  Vector3.INF
var _goal_stand =  Vector3.INF
var _goal_far =  false
var _spot =  {}
var _goal_t =  0.0
var _leave_t =  0.0
var _near_t =  0.0
var _try_t =  0.0
var _slid =  false
var _slid_from =  Vector3.INF
var _path: Array[Vector3] = []
var _exit_time =  EXIT_TIME
var _spin =  0
var _anchor =  Vector3.INF
var _stuck_t =  0.0
var _clock =  0.0
var _bans: Array = []
var _far_bans: Array = []


func _init(owner_npc: Npc) -> void :
	npc = owner_npc


func step(dt: float) -> bool:
	if exiting:
		_exit_step(dt)
		return true
	var p =  npc.global_position
	water = Waters.body_at(p, 0.0)
	if water == null:
		if on:
			_stop()
		return false
	var top =  water.surface_y()
	var space =  npc.get_world_3d().direct_space_state
	feet_depth = maxf(0.0, top - p.y)
	column = Waters.column_at(space, Vector3(p.x, minf(p.y + LOOK_UP, top), p.z))
	if not on:
		if feet_depth >= PlayerSwim.ENTER and column >= PlayerSwim.COLUMN_MIN:
			on = true
			_goal_t = 0.0
			_leave_t = 0.0
			_anchor = Vector3.INF
		else:
			return false
	elif feet_depth < PlayerSwim.LEAVE or column < PlayerSwim.LEAVE:
		_leave_t += dt
		if _leave_t >= PlayerSwim.LEAVE_HOLD:
			_stop()
			return false
	else:
		_leave_t = 0.0
	if npc.pilot != null:
		return _driven(dt, top)
	under = false
	_clock += dt
	_goal_t -= dt
	if _goal_t <= 0.0:
		_goal_t = GOAL_EVERY + float(npc.get_instance_id() % 7) * 0.05
		_pick_goal()
	var ex =  npc.ragdoll.rids()
	var heading =  Vector3.ZERO
	var target =  0.0
	var speed =  (ZOMBIE_SPEED if npc.profile != null and npc.profile.zombie else SPEED) * ArmorKit.speed_mul(DollArmor.kg_of(npc.ragdoll))
	var fight =  npc.swim_fight()
	if fight != Vector3.INF:
		var aim =  Vector3(fight.x - p.x, 0.0, fight.z - p.z)
		heading = aim.normalized() if aim.length() > 0.3 else Vector3( - sin(npc.yaw), 0.0, - cos(npc.yaw))
		_anchor = Vector3.INF
		_near_t = 0.0
	elif _goal != Vector3.INF:
		var to =  Vector3(_goal.x - p.x, 0.0, _goal.z - p.z)
		var d =  to.length()
		var climb =  _goal_stand != Vector3.INF
		var out: Vector3 = _spot.get("out", Vector3.ZERO)
		if _stalled(p, dt):
			_give_up()
		elif climb and d < NEAR:
			if d < REACH:
				_near_t += dt
			var face =  out if out != Vector3.ZERO else to.normalized()
			var lat =  (to - face * to.dot(face)).length()
			var k =  clampf(maxf(d / NEAR, lat / NEAR_LAT), 0.0, 1.0)
			heading = (to.normalized() * k + face * (1.0 - k)).normalized() if d > 0.05 else face
			target = minf(NEAR_SPEED, d * 1.4)
			var err =  absf(wrapf(_yaw_of(face) - npc.yaw, - PI, PI))
			_try_t -= dt
			if (d < CLIMB_REACH or _at_wall(p, face)) and err < ALIGN and _try_t <= 0.0 and npc.climb != null:
				_try_t = TRY_EVERY
				if _spot.get("into") != null:
					if npc.climb.force_water(_spot.get("lip", Vector3.INF), face, _goal_stand, true):
						return true
				elif npc.climb.try_face(face, ClimbMotion.From.WATER, top):
					return true
				elif not _slid:
					_slid = true
					if not _slide_along(p, face, top):
						_near_t = NEAR_HOLD + dt
			if _near_t > NEAR_HOLD:
				if WaterBody.fits(space, _goal_stand, ex) or _spot.get("into") != null:
					if npc.climb == null or not npc.climb.force_water(_spot.get("lip", Vector3.INF), face, _goal_stand, _spot.get("into") != null):
						_begin_exit(top)
					return true
				_give_up()
		elif d > 0.05:
			_near_t = 0.0
			heading = to / d
			target = minf(speed, d * 1.5) if not climb else speed
	var fwd =  Vector3( - sin(npc.yaw), 0.0, - cos(npc.yaw))
	if heading != Vector3.ZERO:
		if fight == Vector3.INF:
			heading = _avoid(space, p, heading, ex)
		var err =  wrapf(_yaw_of(heading) - npc.yaw, - PI, PI)
		npc.yaw = wrapf(npc.yaw + clampf(err * TURN_GAIN, - TURN_RATE, TURN_RATE) * dt, - PI, PI)
		fwd = Vector3( - sin(npc.yaw), 0.0, - cos(npc.yaw))
		target *= pow(maxf(cos(err), 0.0), 2.0)
	var pace =  clampf(Vector2(npc.velocity.x, npc.velocity.z).length() / SwimPose.SPEED_REF, 0.0, 1.6)
	stroke = fposmod(stroke + dt * lerpf(SwimPose.STROKE_HZ.x, SwimPose.STROKE_HZ.y, clampf(pace - 0.4, 0.0, 1.0)) * maxf(pace, 0.55), 1.0)
	if npc.avatar != null and npc.avatar.swim_pose != null:
		npc.avatar.swim_pose.stroke_ext = stroke
	target *= 1.0 + SURGE.x * cos(TAU * (stroke - SURGE_AT.x)) + SURGE.y * cos(TAU * (stroke - SURGE_AT.y))
	var flat =  Vector3(npc.velocity.x, 0.0, npc.velocity.z)
	var along =  flat.dot(fwd)
	var side =  flat - fwd * along
	along += (target - along) * (1.0 - exp( - dt / FWD_TAU))
	side *= exp( - SIDE_DRAG * dt)
	flat = fwd * along + side
	if flat.length() > 0.05:
		var eye =  p + Vector3.UP * LOOK_UP
		var hit =  WaterBody.solid_hit(space, eye, eye + flat.normalized() * 0.45, ex)
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			n.y = 0.0
			if n.length_squared() > 0.01:
				n = n.normalized()
				flat -= n * minf(flat.dot(n), 0.0)
			else:
				flat = Vector3.ZERO
	var rest_y =  maxf(top - PlayerSwim.REST, top - column)
	npc.velocity = Vector3(flat.x, clampf((rest_y - p.y) * 1.5, - RISE, RISE), flat.z)
	npc.global_position = p + npc.velocity * dt
	npc._vy = 0.0
	npc._grounded = false
	return true


func _driven(dt: float, top: float) -> bool:
	var pl =  npc.pilot
	_goal_t = 0.0
	_anchor = Vector3.INF
	npc.running = false
	var p =  npc.global_position
	var eye =  npc.avatar.eye_position().y if npc.avatar != null else p.y + LOOK_UP
	under = eye < top - (PlayerSwim.EYE_UNDER if not under else - PlayerSwim.EYE_OVER)
	if pl.instant:
		npc.yaw = pl.yaw
	else:
		var err =  wrapf(pl.yaw - npc.yaw, - PI, PI)
		npc.yaw = wrapf(npc.yaw + clampf(err, - NpcPilot.TURN_RATE * dt, NpcPilot.TURN_RATE * dt), - PI, PI)
	if pl.jump_t > 0.0:
		pl.jump_t = maxf(0.0, pl.jump_t - dt)
		var face =  Vector3( - sin(npc.yaw), 0.0, - cos(npc.yaw))
		if eye > top - PlayerSwim.EXIT_UNDER and npc.climb != null and npc.climb.try_face(face, ClimbMotion.From.WATER, top):
			pl.jump_t = 0.0
			return true
	power = PlayerSwim.power_of(npc.ragdoll, npc.bleeding)
	var k_str =  PlayerSwim.strength_of(power)
	var wish =  Vector3(pl.move.x, 0.0, pl.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	var moving =  wish.length_squared() > 0.01
	var speed =  (PlayerSwim.SPEED_FAST if pl.run else PlayerSwim.SPEED) * k_str * ArmorKit.speed_mul(DollArmor.kg_of(npc.ragdoll))
	var sink =  clampf((DollArmor.kg_of(npc.ragdoll) - PlayerSwim.ARMOR_FREE) * PlayerSwim.ARMOR_SINK, 0.0, PlayerSwim.ARMOR_SINK_MAX)
	var want =  Vector3.ZERO
	var target_vy =  0.0
	var rest =  PlayerSwim.REST_HIGH if pl.rise else PlayerSwim.REST
	if under:
		want = Basis.from_euler(Vector3(pl.pitch, npc.yaw, 0.0)) * wish * speed
		target_vy = want.y + PlayerSwim.UNDER_RISE * k_str - sink
	else:
		want = Basis(Vector3.UP, npc.yaw) * wish * speed
		target_vy = clampf((feet_depth - rest) * PlayerSwim.FLOAT_GAIN, - PlayerSwim.FLOAT_VMAX, PlayerSwim.FLOAT_VMAX)
		if moving and pl.pitch < 0.0:
			target_vy += clampf(sin(pl.pitch), -1.0, 0.0) * PlayerSwim.PITCH_LIFT * clampf( - wish.z, 0.0, 1.0)
		target_vy -= sink
	var pace =  clampf(npc.velocity.length() / SwimPose.SPEED_REF, 0.0, 1.6)
	stroke = fposmod(stroke + dt * lerpf(SwimPose.STROKE_HZ.x, SwimPose.STROKE_HZ.y, clampf(pace - 0.4, 0.0, 1.0)) * maxf(pace, 0.55), 1.0)
	if npc.avatar != null and npc.avatar.swim_pose != null:
		npc.avatar.swim_pose.stroke_ext = stroke
	var ahead =  clampf( - wish.z, 0.0, 1.0)
	want *= 1.0 + ahead * (SURGE.x * cos(TAU * (stroke - SURGE_AT.x)) + SURGE.y * cos(TAU * (stroke - SURGE_AT.y)))
	if pl.rise and under:
		target_vy = PlayerSwim.UP * k_str
	elif pl.crouch:
		target_vy = - PlayerSwim.DOWN * k_str
	var v =  npc.velocity
	var sp =  v.length()
	if sp > PlayerSwim.DRAG_FREE:
		var over =  sp - PlayerSwim.DRAG_FREE
		v *= (PlayerSwim.DRAG_FREE + over / (1.0 + PlayerSwim.DRAG_QUAD * over * dt)) / sp
	var k =  1.0 - exp( - dt / PlayerSwim.ACCEL_TAU)
	v.x += (want.x - v.x) * k
	v.z += (want.z - v.z) * k
	v.y += (target_vy - v.y) * k
	if under:
		v.y = minf(v.y, PlayerSwim.RISE_CAP)
	else:
		if not pl.rise:
			v.y = minf(v.y, PlayerSwim.FLOAT_VMAX + PlayerSwim.PITCH_LIFT)
		v.y = minf(v.y, maxf(0.0, (feet_depth - rest + PlayerSwim.CEIL_SLACK) * PlayerSwim.CEIL_GAIN))
	var moved =  _slide(v * dt)
	npc.global_position = p + moved
	npc.velocity = moved / maxf(dt, 0.001)
	npc._vy = 0.0
	npc._grounded = false
	return true


func _slide(motion: Vector3) -> Vector3:
	var q =  npc._query
	var space =  npc.get_world_3d().direct_space_state
	var base =  npc.global_position + npc._offset
	var done =  Vector3.ZERO
	var left =  motion
	for i in 4:
		if left.length_squared() < 1e-10:
			break
		q.motion = left
		q.transform = Transform3D(Basis(), base + done)
		var r =  space.cast_motion(q)
		var safe =  float(r[0])
		done += left * safe
		if safe >= 1.0:
			break
		q.motion = Vector3.ZERO
		q.transform = Transform3D(Basis(), base + done + left * (float(r[1]) - safe) + left.normalized() * 0.01)
		var info =  space.get_rest_info(q)
		if info.is_empty():
			break
		var n: Vector3 = info.normal
		npc._touched(info, n)
		left = left * (1.0 - safe)
		left -= n * left.dot(n)
		if left.dot(motion) <= 0.0:
			break
	return done


func _at_wall(p: Vector3, face: Vector3) -> bool:
	var to =  _goal + face * WaterBody.SHORE_BACK - p
	to.y = 0.0
	var ahead =  to.dot(face)
	return ahead <= CLIMB_WALL and (to - face * ahead).length() <= CLIMB_SIDE


func _slide_along(p: Vector3, face: Vector3, top: float) -> bool:
	var side =  Vector3( - face.z, 0.0, face.x)
	var at =  Vector3(_goal.x, p.y, _goal.z)
	for o: float in SLIDE_TRIES:
		if npc.climb.plan_at(at + side * o, face, ClimbMotion.From.WATER, top).is_empty():
			continue
		if o == 0.0:
			return true
		_slid_from = _goal
		_goal += side * o
		_goal_stand += side * o
		_near_t = 0.0
		_anchor = Vector3.INF
		return true
	return false


func _avoid(space: PhysicsDirectSpaceState3D, p: Vector3, heading: Vector3, ex: Array[RID]) -> Vector3:
	var eye =  p + Vector3.UP * LOOK_UP
	var hit =  WaterBody.solid_hit(space, eye, eye + heading * WALL_LOOK, ex)
	if hit.is_empty() or _goal == Vector3.INF:
		return heading
	if _flat(hit.position, _goal) < 0.9:
		return heading
	var n: Vector3 = hit.normal
	n.y = 0.0
	if n.length_squared() < 0.01:
		return heading
	n = n.normalized()
	var slide =  heading - n * heading.dot(n)
	if slide.length() < 0.2:
		var t =  Vector3( - n.z, 0.0, n.x)
		slide = t if t.dot(_goal - p) > 0.0 else - t
	return slide.normalized()


func left_water() -> void :
	_stop()
	_goal_t = 0.0
	_anchor = Vector3.INF


func _stop() -> void :
	on = false
	_goal = Vector3.INF
	_goal_stand = Vector3.INF
	_goal_far = false
	_spot = {}
	_near_t = 0.0
	_slid = false
	_slid_from = Vector3.INF
	under = false
	power = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	npc.velocity.y = 0.0
	if npc.avatar != null and npc.avatar.swim_pose != null:
		npc.avatar.swim_pose.stroke_ext = -1.0


func _stalled(p: Vector3, dt: float) -> bool:
	if _anchor == Vector3.INF or _flat(p, _anchor) > STUCK_GAIN:
		_anchor = p
		_stuck_t = 0.0
		return false
	_stuck_t += dt
	return _stuck_t >= STUCK_TIME + (NEAR_HOLD if _near_t > 0.0 else 0.0)


func _give_up() -> void :
	if _goal != Vector3.INF:
		_bans.append([_goal, BAN_FAR if _goal_far else BAN_NEAR, _clock + BAN_TIME])
	_goal = Vector3.INF
	_goal_stand = Vector3.INF
	_goal_far = false
	_spot = {}
	_near_t = 0.0
	_slid = false
	_slid_from = Vector3.INF
	_anchor = Vector3.INF
	_goal_t = 0.0


func _alive(list: Array) -> Array:
	var keep: Array = []
	for b in list:
		if float(b[2]) > _clock:
			keep.append(b)
	return keep


static func _in(list: Array, g: Vector3) -> bool:
	for b in list:
		var at: Vector3 = b[0]
		var r: float = b[1]
		if Vector2(g.x - at.x, g.z - at.z).length() < r:
			return true
	return false


func _pick_goal() -> void :
	var t0 =  Time.get_ticks_usec()
	var old =  _goal
	if water == null:
		return
	_bans = _alive(_bans)
	_far_bans = _alive(_far_bans)
	var p =  npc.global_position
	var best =  INF
	var pick =  {}
	for e: Dictionary in water.exits():
		var sc =  _score(p, e)
		if sc < best:
			best = sc
			pick = e
	var scanned =  _scan(p, best)
	if not scanned.is_empty():
		pick = scanned
	var top =  water.surface_y()
	var far =  Vector3.INF
	if pick.is_empty():
		var lands =  water.land()
		for l in lands:
			if _flat(p, l) < FAR_NEAR and not _in(_far_bans, l):
				_far_bans.append([p, FAR_NEAR + 2.0, _clock + BAN_TIME])
				break
		var fbest =  INF
		for l in lands:
			if _in(_far_bans, l) or _in(_bans, l):
				continue
			var d =  _flat(p, l) + FAR_COST
			if d < fbest:
				fbest = d
				far = Vector3(l.x, top, l.z)
	if not pick.is_empty():
		var g: Vector3 = pick.goal
		if _slid_from != Vector3.INF and _flat(_slid_from, g) < 0.3:
			pick_us = Time.get_ticks_usec() - t0
			return
		var keep =  old != Vector3.INF and _flat(old, g) < 0.3
		if not keep:
			_slid = false
			_slid_from = Vector3.INF
		_spot = pick
		_goal = g
		_goal_stand = pick.stand
		_goal_far = false
		if not keep:
			_anchor = Vector3.INF
			_near_t = 0.0
	elif far != Vector3.INF:
		_slid = false
		_slid_from = Vector3.INF
		_spot = {}
		_goal = far
		_goal_stand = Vector3.INF
		_goal_far = true
		if old == Vector3.INF or _flat(old, far) > 0.3:
			_anchor = Vector3.INF
	else:
		_spot = {}
		_goal = Vector3.INF
		_goal_stand = Vector3.INF
	pick_us = Time.get_ticks_usec() - t0


func _score(p: Vector3, e: Dictionary) -> float:
	var g: Vector3 = e.goal
	if _in(_bans, g):
		return INF
	var into: WaterBody = e.get("into")
	if into != null and (into == water or not _has_way_out(into)):
		return INF
	return _flat(p, g) + float(e.cost)


static func _has_way_out(w: WaterBody) -> bool:
	for e: Dictionary in w.exits():
		if e.get("into") == null:
			return true
	return false


func _scan(p: Vector3, best: float) -> Dictionary:
	var space =  npc.get_world_3d().direct_space_state
	var ex =  npc.ragdoll.rids()
	var top =  water.surface_y()
	_spin = 1 - _spin
	var hits: Array = []
	for i in SCAN_DIRS:
		var a =  TAU * (float(i) + 0.5 * _spin) / SCAN_DIRS
		var dir =  Vector3(sin(a), 0.0, cos(a))
		var hit =  WaterBody.face_hit(space, Vector3(p.x, top, p.z), dir, SCAN_RANGE, ex)
		if hit.is_empty():
			continue
		hits.append([_flat(p, hit.position), hit.position, hit.normal, dir])
	hits.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var found =  {}
	for h in hits:
		if float(h[0]) - WaterBody.SHORE_BACK >= best:
			break
		var at: Vector3 = h[1]
		var n: Vector3 = h[2]
		var dir: Vector3 = h[3]
		var fn =  Vector3(n.x, 0.0, n.z)
		var out =  - fn.normalized() if fn.length() > 0.5 else dir
		var spot =  WaterBody.shore(space, water, at, out, ex)
		if spot.is_empty():
			continue
		var sc =  _score(p, spot)
		if sc < best:
			best = sc
			found = spot
	return found


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _yaw_of(dir: Vector3) -> float:
	return atan2( - dir.x, - dir.z)


func _begin_exit(top: float) -> void :
	exiting = true
	exit_t = 0.0
	var from =  npc.global_position
	var lip: Vector3 = _spot.get("lip", _goal_stand)
	var out: Vector3 = _spot.get("out", Vector3(_goal_stand.x - from.x, 0.0, _goal_stand.z - from.z).normalized())
	var crest =  Vector3(lip.x, maxf(lip.y, top - 0.1) + 0.04, lip.z)
	var wall =  Vector3(lip.x, from.y, lip.z) - out * 0.32
	var stand =  _goal_stand
	_path = [from, Vector3(wall.x, crest.y, wall.z), crest + out * 0.12, stand]
	_exit_time = EXIT_TIME + EXIT_DROP_TIME * clampf(crest.y - stand.y, 0.0, 2.0)
	npc.yaw = _yaw_of(out)
	npc.velocity = Vector3.ZERO
	Sfx.play_at(npc, "water_exit", 0.0, "body")


func _exit_step(dt: float) -> void :
	exit_t = minf(1.0, exit_t + dt / _exit_time)
	var p0: Vector3 = _path[0]
	var p1: Vector3 = _path[1]
	var p2: Vector3 = _path[2]
	var p3: Vector3 = _path[3]
	var p =  p0
	if exit_t < 0.58:
		var u =  exit_t / 0.58
		var rise =  smoothstep(0.0, 1.0, u)
		var reach =  smoothstep(0.0, 0.7, u)
		p = Vector3(lerpf(p0.x, p1.x, reach), lerpf(p0.y, p1.y, rise), lerpf(p0.z, p1.z, reach))
	elif exit_t < 0.8:
		var u =  smoothstep(0.0, 1.0, (exit_t - 0.58) / 0.22)
		p = p1.lerp(p2, u)
		p.y += 0.05 * sin(PI * u)
	else:
		var u =  (exit_t - 0.8) / 0.2
		var flat =  smoothstep(0.0, 1.0, u)
		var fall =  u * u if p3.y < p2.y else smoothstep(0.0, 1.0, u)
		p = Vector3(lerpf(p2.x, p3.x, flat), lerpf(p2.y, p3.y, fall), lerpf(p2.z, p3.z, flat))
	npc.velocity = (p - npc.global_position) / maxf(dt, 0.001)
	npc.global_position = p
	if exit_t >= 1.0:
		exiting = false
		var into: WaterBody = _spot.get("into")
		on = into != null
		_goal = Vector3.INF
		_goal_stand = Vector3.INF
		_spot = {}
		_goal_t = 0.0
		_anchor = Vector3.INF
		npc.velocity = Vector3.ZERO
		npc._vy = 0.0
		npc._grounded = into == null
		if into == null and npc.avatar != null and npc.avatar.swim_pose != null:
			npc.avatar.swim_pose.stroke_ext = -1.0
