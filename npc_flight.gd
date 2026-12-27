class_name NpcFlight
extends RefCounted

const FLEE_RING =  Vector2(10.0, 25.0)
const EVAC_RING =  Vector2(20.0, 40.0)
const CRAWL_RING =  Vector2(3.0, 6.0)
const TRIES =  16
const SPREAD =  deg_to_rad(80.0)
const BIAS =  deg_to_rad(70.0)
const GROUP =  12.0
const W_RADIAL =  1.0
const W_BIAS =  0.8
const W_CROWD =  1.4
const APART =  8.0
const APART_COST =  8.0
const BLOCKED_COST =  6.0
const CORNER_GAIN =  -3.0
const REPICK =  0.5
const MIN_GAIN =  1.0
const HIDDEN =  4.0
const AWAY =  8.0
const W_GAIN =  0.3
const GAIN_CAP =  15.0
const LANE =  6.0
const LANE_COS =  cos(deg_to_rad(35.0))
const LANE_COST =  6.0
const PASS =  3.0
const SNAP_COST =  3.0
const EDGE =  1.0
const EDGE_COST =  4.0
const W_KEEP =  6.0
const KEEP_SPEED =  1.5
const PIVOT_COS =  cos(deg_to_rad(75.0))
const PIVOT_COST =  8.0
const LEAD =  2.0
const CHAIN_TIME =  0.8
const CHAIN_MIN =  1.5
const CHEST =  1.3
const THREAT_EYE =  1.6
const REFUGE_NEAR =  Vector2(1.0, 4.0)
const REFUGE =  2.0
const PAL_COS =  cos(deg_to_rad(35.0))
const PAL_COST =  5.0
const PAL_TEAM =  0.4
const PAL_RANGE =  13.75
const COVER_NEAR =  1.5
const COVER_SIDE =  0.3
const SHADOW_BACK =  0.9
const SHADOW_FROM =  2.0
const COVER_EVERY =  0.1
const EXPOSED =  0.3
const HIDE_CLEAR =  14.0
const HIDE_LEAD =  1.5
const HIDE_APART =  8.0
const HIDE_GAP =  6.0
const HIDE_HOLD =  Vector2(1.6, 2.8)
const HIDE_MIN =  1.2
const HIDE_MAX =  5.0
const HIDE_STIR =  1.0
const HIDE_FACE =  deg_to_rad(55.0)
const HIDE_TURN =  deg_to_rad(60.0)
const SETTLE =  0.9
const LEAVE_GAIN =  12.0
const LEAVE_MAX =  15.0
const SNEAK_RING =  Vector2(2.5, 6.0)
const SNEAK_TRIES =  14
const SNEAK_LOSS =  0.3
const SNEAK_DETOUR =  1.5
const SNEAK_MAX =  7.0
const TRAPPED =  3
const COWER_MIN =  1.2
const COWER_NEAR =  12.0
const STEP_OUT =  [2.5, 4.5]
const STEP_OUT_DIRS =  12
const STEP_OUT_GAIN =  1.0
const CROSS_STEP =  0.4
const CROSS_STEPS =  8
const CROSS_OFF =  0.15
const CROSS_RISE =  0.4
const CROSS_PAST =  1.0
const CROSS_CLEAR =  6.0

const WALK_TOP =  1.74
const JOG_MIN =  2.9
const RUN_MIN =  3.5
const DRAIN =  0.045
const RECOVER =  0.033
const RECOVER_DELAY =  1.0
const LOCK_BELOW =  0.1
const UNLOCK_ABOVE =  0.3
const LOOK_FLEE =  Vector2(1.5, 3.0)
const LOOK_EVAC =  Vector2(1.0, 2.0)
const LOOK_HOLD =  Vector2(0.4, 0.7)
const LOOK_SIDE =  deg_to_rad(100.0)
const LOOK_TURN =  0.3
const SIDE_KEEP =  deg_to_rad(140.0)
const KEEP_GOING =  1.2

var brain: NpcBrain
var npc: Npc
var nav: NavWorld
var goal =  Vector3.INF
var hiding =  false
var cowering =  false
var evacuating =  false
var air =  1.0
var locked =  false
var looking_back =  false
var pal: Npc = null
var cover_goal =  false
var sneaking =  false
var low =  false
var wary =  false

var _hid_for =  0.0
var _hold_t =  0.0
var _hold_for =  0.0
var _legged =  false
var _left_gap =  0.0
var _leave_t =  0.0
var _exit =  false
var _cool =  0.0
var _alarmed =  false
var _spotted =  false
var _expose_t =  0.0
var _cover_t =  0.0
var _sneak_t =  0.0
var _hid_at =  Vector3.INF
var _fails =  0
var _cower_for =  0.0

var _repick_t =  0.0
var _bias =  0.0
var _rest_t =  0.0
var _look_t =  0.0
var _look_left =  0.0
var _look_w =  0.0
var _look_side =  0
var _ray =  PhysicsRayQueryParameters3D.new()


func _init(owner_brain: NpcBrain) -> void :
	brain = owner_brain
	npc = owner_brain.npc
	nav = owner_brain.nav
	_ray.collision_mask = 1


func begin(fresh: bool, evac: bool) -> void :
	var was =  evacuating
	evacuating = evac
	if fresh:
		clear()
		wary = false
		_alarmed = true
		_cool = 0.0
		_hid_at = Vector3.INF
		_fails = 0
		pal = _pal_of()
		_bias = randf_range( - BIAS, BIAS)
		_look_t = randf_range(LOOK_EVAC.x, LOOK_EVAC.y) if evac else randf_range(LOOK_FLEE.x, LOOK_FLEE.y)
		_look_left = 0.0
		_look_w = 0.0
		_look_side = 0
	elif evac and (hiding or sneaking):
		return
	elif was and not evac:
		clear()
		wary = false
	if fresh or was != evac:
		pick()


func clear() -> void :
	hiding = false
	sneaking = false
	low = false
	cowering = false


func stop() -> void :
	goal = Vector3.INF
	cover_goal = false
	clear()
	wary = false
	looking_back = false
	npc.fear_pace = 0.0


func bolt() -> void :
	clear()
	wary = false
	_alarmed = true
	_cool = HIDE_GAP
	pick()


func leaving() -> bool:
	return wary and _leave_t < LEAVE_MAX and _threat_gap() < _left_gap + LEAVE_GAIN


func crouched() -> bool:
	return (hiding and low) or (cowering and not evacuating)


func step(dt: float) -> void :
	_cool -= dt
	_leave_t += dt
	if brain._seen_now:
		_alarmed = true
		_spotted = true
		wary = false
	if hiding:
		_tick_hide(dt)
		return
	if sneaking:
		_tick_sneak(dt)
		return
	if cowering and not evacuating:
		_cower_for += dt
		if _cower_for < COWER_MIN:
			return
	_repick_t -= dt
	var moving =  npc.mover.status == NpcMover.Status.MOVING
	if _repick_t > 0.0:
		if not moving and goal != Vector3.INF and not cowering:
			_keep_going()
		return
	var left =  npc.mover.remaining()
	var chain =  not moving or left < maxf(CHAIN_MIN, npc.planar_velocity().length() * CHAIN_TIME)
	if not chain:
		return
	if cover_goal and _may_hide():
		if moving:
			if hidden(_threat_eye(), goal + Vector3.UP * CHEST):
				return
		elif _safe_here():
			_hide()
			return
	pick()


func _may_hide() -> bool:
	if evacuating or npc.match_id != 0 or not _alarmed or _cool > 0.0:
		return false
	if not is_instance_valid(brain.threat) or not brain.threat is Player:
		return false
	return _hid_at == Vector3.INF or npc.global_position.distance_to(_hid_at) >= HIDE_APART


func _safe_here() -> bool:
	if not hidden(_threat_eye(), npc.global_position + Vector3.UP * CHEST):
		return false
	var at =  _threat_eye()
	var me =  npc.global_position
	var flat =  Vector2(me.x - at.x, me.z - at.z)
	var v =  Bodies.velocity(brain.threat)
	var closing =  Vector2(v.x, v.z).dot(flat.normalized())
	return flat.length() >= HIDE_CLEAR + maxf(closing, 0.0) * HIDE_LEAD


func _hide() -> void :
	hiding = true
	low = false
	sneaking = false
	_exit = false
	_legged = false
	_hold_t = randf_range(HIDE_HOLD.x, HIDE_HOLD.y)
	_hold_for = 0.0
	_hid_for = 0.0
	_expose_t = 0.0
	_spotted = false
	_alarmed = false
	_hid_at = npc.global_position
	npc.mover.stop()


func _tick_hide(dt: float) -> void :
	var lost =  _lost_cover(dt)
	_hid_for += dt
	if not low:
		if lost or _spotted:
			bolt()
		elif npc.planar_velocity().length() < NpcCrouchAnim.ENTER_SPEED and (_hid_for >= SETTLE or _turned()):
			low = true
			_hid_for = 0.0
		return
	var near =  _threat_gap() <= NpcBrain.CLOSE
	if (lost or _spotted) and (_hid_for >= HIDE_MIN or near):
		bolt()
		return
	if npc.crouch_anim.phase != NpcCrouchAnim.Phase.HOLD:
		return
	_hold_for += dt
	_hold_t -= dt
	if _hold_t <= 0.0 or _hold_for >= HIDE_MAX:
		_move_on()


func _move_on() -> void :
	_hold_for = 0.0
	if not _legged and _cover_leg():
		_legged = true
		_begin_sneak(false)
		return
	_leave()


func _leave() -> void :
	_cool = HIDE_GAP
	if not wary:
		_left_gap = _threat_gap()
		_leave_t = 0.0
	wary = true
	cover_goal = false
	_spotted = false
	var was_low =  low
	pick()
	if npc.mover.status != NpcMover.Status.MOVING:
		cowering = false
		if was_low and not _exit:
			_hold_t = randf_range(HIDE_HOLD.x, HIDE_HOLD.y)
			return
		clear()
		return
	if was_low:
		_begin_sneak(true)
	else:
		clear()


func _begin_sneak(leaving: bool) -> void :
	hiding = false
	low = true
	sneaking = true
	_exit = leaving
	_sneak_t = 0.0
	_expose_t = 0.0


func _tick_sneak(dt: float) -> void :
	_sneak_t += dt
	_repick_t = maxf(_repick_t - dt, 0.0)
	if _spotted:
		bolt()
		return
	if _lost_cover(dt) or _sneak_t >= SNEAK_MAX:
		var out =  _exit
		low = false
		clear()
		if not out or npc.mover.status != NpcMover.Status.MOVING:
			_leave()
		return
	if npc.mover.status == NpcMover.Status.MOVING:
		return
	if _exit:
		clear()
	else:
		_leave()


func _cover_leg() -> bool:
	var pos =  npc.global_position
	if not nav.ready_at(pos):
		return false
	var eye =  _threat_eye()
	var start =  nav.closest(pos)
	var away =  Vector2(pos.x - eye.x, pos.z - eye.z)
	var d0 =  away.length()
	var base =  atan2(away.x, away.y)
	var best =  - INF
	var best_goal =  Vector3.INF
	var best_route =  PackedVector3Array()
	for i in SNEAK_TRIES:
		var ang =  base + randf_range(-1.0, 1.0) * deg_to_rad(115.0)
		var r =  randf_range(SNEAK_RING.x, SNEAK_RING.y)
		var sample =  pos + Vector3(sin(ang), 0.0, cos(ang)) * r
		if i % 2 == 1:
			sample = _shadow(eye, sample)
		var target =  nav.closest(sample)
		var flat =  Vector2(target.x - pos.x, target.z - pos.z).length()
		if flat < SNEAK_RING.x * 0.8:
			continue
		var gain =  Vector2(target.x - eye.x, target.z - eye.z).length() - d0
		if gain < - SNEAK_LOSS or not hidden(eye, target + Vector3.UP * CHEST):
			continue
		var route =  nav.path(start, target)
		if not nav.reaches(route, target) or not _covered_route(eye, route, flat * SNEAK_DETOUR):
			continue
		var score =  gain + minf(flat, 5.0) * 0.3
		if score > best:
			best = score
			best_goal = target
			best_route = route
	if best_goal == Vector3.INF:
		return false
	goal = best_goal
	cover_goal = true
	npc.mover.follow(best_goal, best_route)
	return true


func _covered_route(eye: Vector3, route: PackedVector3Array, longest: float) -> bool:
	var total =  0.0
	for i in range(route.size() - 1):
		total += route[i].distance_to(route[i + 1])
	if total > longest:
		return false
	for k: float in [0.35, 0.7]:
		var left =  total * k
		for i in range(route.size() - 1):
			var length =  route[i].distance_to(route[i + 1])
			if length >= left:
				if not hidden(eye, route[i].lerp(route[i + 1], left / maxf(length, 0.01)) + Vector3.UP * CHEST):
					return false
				break
			left -= length
	return true


func covered(from: Vector3) -> bool:
	return hidden(from + Vector3.UP * THREAT_EYE, npc.global_position + Vector3.UP * CHEST)


func stir() -> void :
	if hiding:
		_hold_t = maxf(_hold_t, HIDE_STIR)


func glance() -> void :
	_look_left = maxf(_look_left, LOOK_TURN + randf_range(LOOK_HOLD.x, LOOK_HOLD.y))


func face() -> Vector3:
	if not hiding or low or brain.threat_pos == Vector3.INF:
		return Vector3.INF
	var me =  npc.global_position
	var ang =  _threat_angle()
	if absf(ang) <= HIDE_FACE:
		return Vector3.INF
	var to =  Vector2(brain.threat_pos.x - me.x, brain.threat_pos.z - me.z).normalized().rotated( - signf(ang) * HIDE_FACE * 0.9)
	return me + Vector3(to.x, 0.0, to.y) * 4.0


func _turned() -> bool:
	return absf(_threat_angle()) <= HIDE_TURN


func _threat_angle() -> float:
	var to =  Vector2(brain.threat_pos.x - npc.global_position.x, brain.threat_pos.z - npc.global_position.z)
	return npc.facing().angle_to(to.normalized()) if to.length() > 0.3 else 0.0


func _threat_eye() -> Vector3:
	var t =  brain.threat
	if is_instance_valid(t) and (t is Player or t is Npc):
		return Bodies.eye(t)
	return brain.threat_pos + Vector3.UP * THREAT_EYE


func _threat_gap() -> float:
	var at =  _threat_eye()
	return Vector2(npc.global_position.x - at.x, npc.global_position.z - at.z).length()


func _lost_cover(dt: float) -> bool:
	_cover_t -= dt
	if _cover_t <= 0.0:
		_cover_t = COVER_EVERY
		if hidden(_threat_eye(), npc.global_position + Vector3.UP * CHEST):
			_expose_t = 0.0
		else:
			_expose_t += COVER_EVERY
	return _expose_t >= EXPOSED


func crawl(dt: float, chain: float) -> void :
	_repick_t -= dt
	if _repick_t <= 0.0 and (npc.mover.status != NpcMover.Status.MOVING or npc.mover.remaining() < chain):
		pick()


func _keep_going() -> void :
	var v =  npc.planar_velocity()
	var dir =  v.normalized() if v.length() > 0.3 else Vector2.ZERO
	if dir == Vector2.ZERO:
		return
	var pos =  npc.global_position
	var ahead =  nav.closest(pos + Vector3(dir.x, 0.0, dir.y) * maxf(KEEP_GOING, npc.pace() * KEEP_GOING))
	if Vector2(ahead.x - pos.x, ahead.z - pos.z).length() > 0.5:
		npc.mover.go(ahead)


func pace(_dt: float, fear: float, flee: bool) -> void :
	var want =  0.0
	if flee:
		want = lerpf(RUN_MIN, npc.run_speed, clampf((fear - NpcFear.FLEE) / (1.0 - NpcFear.FLEE), 0.0, 1.0))
	elif fear >= NpcFear.JOG:
		want = JOG_MIN
	else:
		want = lerpf(npc.speed, WALK_TOP, clampf((fear - NpcFear.EVACUATE) / (NpcFear.JOG - NpcFear.EVACUATE), 0.0, 1.0))
	if locked and want > WALK_TOP:
		want = WALK_TOP
	npc.fear_pace = want
	npc.running = want > WALK_TOP
	if wary and want > JOG_MIN:
		npc.fear_pace = JOG_MIN
	if hiding or cowering or sneaking:
		npc.running = false


func breathe(dt: float) -> void :
	var exerting: bool = npc.running and npc.planar_velocity().length() > WALK_TOP and npc.fear_pace > 0.0
	if exerting:
		air = maxf(0.0, air - DRAIN * dt)
		_rest_t = 0.0
	else:
		_rest_t += dt
		if _rest_t >= RECOVER_DELAY:
			air = minf(1.0, air + RECOVER * dt)
	if not locked and air <= LOCK_BELOW:
		locked = true
	elif locked and air >= UNLOCK_ABOVE:
		locked = false


func look(dt: float) -> Vector3:
	looking_back = false
	if brain.threat_pos == Vector3.INF or cowering:
		return Vector3.INF
	if hiding:
		looking_back = true
		_look_w = 1.0
		return _side_point(brain.threat_pos + Vector3.UP * THREAT_EYE, 1.0)
	if _look_left > 0.0:
		_look_left -= dt
		_look_w = minf(1.0, _look_w + dt / LOOK_TURN)
	else:
		_look_w = maxf(0.0, _look_w - dt / LOOK_TURN)
		if _look_w <= 0.0:
			_look_t -= dt
			if _look_t <= 0.0:
				_look_t = randf_range(LOOK_EVAC.x, LOOK_EVAC.y) if evacuating else randf_range(LOOK_FLEE.x, LOOK_FLEE.y)
				_look_left = LOOK_TURN + randf_range(LOOK_HOLD.x, LOOK_HOLD.y)
	if _look_w <= 0.0:
		return Vector3.INF
	looking_back = true
	return _back_point(smoothstep(0.0, 1.0, _look_w))


func _back_point(k: float) -> Vector3:
	return _side_point(Bodies.eye(brain.threat) if is_instance_valid(brain.threat) else brain.threat_pos + Vector3.UP * THREAT_EYE, k)


func _side_of(ang: float) -> int:
	var s =  1 if ang >= 0.0 else -1
	if _look_side == 0 or (s != _look_side and absf(ang) < SIDE_KEEP):
		_look_side = s
	return _look_side


func _side_point(at: Vector3, k: float) -> Vector3:
	var eye =  npc.avatar.eye_position()
	var to =  Vector2(at.x - eye.x, at.z - eye.z)
	var fwd =  npc.facing()
	if to.length() < 0.3:
		return Vector3.INF
	var ang =  fwd.angle_to(to.normalized())
	var side =  _side_of(ang)
	var a =  LOOK_SIDE * side if (ang >= 0.0) != (side > 0) else clampf(ang, - LOOK_SIDE, LOOK_SIDE)
	if k >= 1.0 and a == ang:
		return at
	var dir =  fwd.rotated(a * k)
	return eye + Vector3(dir.x, 0.0, dir.y) * to.length() + Vector3(0.0, (at.y - eye.y) * k, 0.0)


func pick() -> void :
	_repick_t = REPICK
	var ring =  CRAWL_RING if npc.is_prone() else (EVAC_RING if evacuating else FLEE_RING)
	var pos =  npc.global_position
	if not nav.ready_at(pos):
		return
	var threat_pos =  brain.threat_pos
	var start =  nav.closest(pos)
	var radial =  Vector2(pos.x - threat_pos.x, pos.z - threat_pos.z)
	var d0 =  radial.length()
	radial = radial.normalized() if d0 > 0.1 else Vector2.from_angle(randf() * TAU)
	var crowd =  Vector2.ZERO
	var taken: Array[Vector3] = []
	var lanes =  []
	var lead =  _pal_lane()
	for n in Npc.all:
		if n == npc or not is_instance_valid(n) or n.brain == null or not n.is_walking():
			continue
		var at =  n.global_position
		var gap =  pos.distance_to(at)
		if gap <= GROUP:
			crowd += Vector2(pos.x - at.x, pos.z - at.z).normalized() / maxf(gap, 1.0)
		var fl: NpcFlight = n.brain.flight
		if n.brain.fleeing() and fl != null and fl.goal != Vector3.INF:
			var g: Vector3 = fl.goal
			taken.append(g)
			var lane =  Vector2(g.x - at.x, g.z - at.z)
			if gap <= LANE and lane.length() > 1.0 and not (lead != Vector2.ZERO and n == pal):
				lanes.append([lane.normalized(), 1.0 - gap / LANE])
	var want =  radial * W_RADIAL + radial.rotated(_bias) * W_BIAS
	if crowd.length() > 0.0001 and lead == Vector2.ZERO:
		want += crowd.normalized() * W_CROWD
	want = want.normalized() if want.length() > 0.0001 else radial
	if lead != Vector2.ZERO:
		want = (want + lead * 2.0).normalized()
	var blocked =  npc.mover.blocked_dir
	var head =  npc.planar_velocity()
	var keep =  head.normalized() if head.length() > KEEP_SPEED else Vector2.ZERO
	var eye =  threat_pos + Vector3.UP * THREAT_EYE
	var best =  - INF
	var best_goal =  Vector3.INF
	var best_route =  PackedVector3Array()
	var best_cover =  false
	var base =  atan2(want.x, want.y)
	for i in TRIES:
		var cornered =  i >= TRIES / 2 and best_goal == Vector3.INF
		var spread =  PI if cornered else SPREAD
		var ang =  base + randf_range( - spread, spread)
		var r =  randf_range(ring.x, ring.y)
		var sample =  pos + Vector3(sin(ang), 0.0, cos(ang)) * r
		if i % 2 == 1:
			sample = _shadow(eye, sample)
		var target =  nav.closest(sample)
		if Vector2(target.x - pos.x, target.z - pos.z).length() < ring.x * 0.5:
			continue
		var snap =  Vector2(target.x - sample.x, target.z - sample.z).length()
		var walls =  nav.walls_near(target, REFUGE_NEAR.y)
		var wall_d =  float(walls[0][0]) if not walls.is_empty() else INF
		var clear =  minf(wall_d, EDGE)
		var route =  nav.path(start, target)
		if not nav.reaches(route, target):
			continue
		var gain =  Vector2(target.x - threat_pos.x, target.z - threat_pos.z).length() - d0
		if gain < (CORNER_GAIN if cornered else MIN_GAIN):
			continue
		if _passes(route, minf(d0, PASS) * 0.8):
			continue
		var first =  _lead(route, pos)
		var dir =  Vector2(target.x - pos.x, target.z - pos.z).normalized()
		var covered =  hidden(eye, target + Vector3.UP * CHEST)
		var score =  minf(gain, GAIN_CAP) * W_GAIN + AWAY * dir.dot(want)
		score -= SNAP_COST * minf(snap, 3.0) / 3.0 + (0.0 if covered else EDGE_COST * (1.0 - clear / EDGE))
		score += W_KEEP * first.dot(keep)
		if keep != Vector2.ZERO and first.dot(keep) < PIVOT_COS:
			score -= PIVOT_COST
		if covered:
			score += HIDDEN
		if wall_d >= REFUGE_NEAR.x and wall_d <= REFUGE_NEAR.y:
			score += REFUGE
		for g in taken:
			var gap =  target.distance_to(g)
			if gap < APART:
				score -= APART_COST * (1.0 - gap / APART)
		for l in lanes:
			var same =  dir.dot(l[0] as Vector2)
			if same > LANE_COS:
				score -= LANE_COST * (same - LANE_COS) / (1.0 - LANE_COS) * float(l[1])
		if lead != Vector2.ZERO and dir.dot(lead) < PAL_COS:
			score -= PAL_COST * (PAL_COS - dir.dot(lead))
		if blocked != Vector2.ZERO:
			score -= BLOCKED_COST * maxf(0.0, first.dot(blocked))
		if score > best:
			best = score
			best_goal = target
			best_route = route
			best_cover = covered
	if best_goal != Vector3.INF:
		cowering = false
		_fails = 0
		goal = best_goal
		cover_goal = best_cover
		npc.mover.follow(best_goal, best_route)
	elif npc.mover.status != NpcMover.Status.MOVING and not _step_out(start, d0) and not _cross(start):
		_fails += 1
		var trapped =  evacuating or (_fails >= TRAPPED and _threat_gap() <= COWER_NEAR)
		if trapped and not cowering:
			_cower_for = 0.0
		cowering = trapped


func _step_out(start: Vector3, d0: float) -> bool:
	var pos =  npc.global_position
	var best =  STEP_OUT_GAIN
	var best_goal =  Vector3.INF
	var best_route =  PackedVector3Array()
	for r: float in STEP_OUT:
		for i in STEP_OUT_DIRS:
			var ang =  TAU * float(i) / float(STEP_OUT_DIRS)
			var target =  nav.closest(pos + Vector3(sin(ang), 0.0, cos(ang)) * r)
			var gain =  Vector2(target.x - brain.threat_pos.x, target.z - brain.threat_pos.z).length() - d0
			if gain < best:
				continue
			var route =  nav.path(start, target)
			if not nav.reaches(route, target) or _passes(route, minf(d0, PASS) * 0.8):
				continue
			best = gain
			best_goal = target
			best_route = route
	if best_goal == Vector3.INF:
		return false
	cowering = false
	_fails = 0
	goal = best_goal
	cover_goal = false
	npc.mover.follow(best_goal, best_route)
	return true


func _cross(start: Vector3) -> bool:
	var pos =  npc.global_position
	var best =  CROSS_CLEAR
	var best_goal =  Vector3.INF
	for i in STEP_OUT_DIRS:
		var ang =  TAU * float(i) / float(STEP_OUT_DIRS)
		var dir =  Vector3(sin(ang), 0.0, cos(ang))
		var split =  false
		var end =  Vector3.INF
		var past =  0.0
		for k in range(1, CROSS_STEPS + 1):
			var p =  pos + dir * (CROSS_STEP * float(k))
			var c =  nav.closest(p)
			if Vector2(c.x - p.x, c.z - p.z).length() > CROSS_OFF or absf(c.y - start.y) > CROSS_RISE:
				break
			if not split:
				split = not nav.reaches(nav.path(start, c), c)
			else:
				past += CROSS_STEP
			if split:
				end = c
			if past >= CROSS_PAST:
				break
		if end == Vector3.INF:
			continue
		var gap =  Vector2(end.x - brain.threat_pos.x, end.z - brain.threat_pos.z).length()
		if gap > best:
			best = gap
			best_goal = end
	if best_goal == Vector3.INF:
		return false
	cowering = false
	goal = best_goal
	cover_goal = false
	npc.mover.follow(best_goal, PackedVector3Array([start, best_goal]))
	return true


func _pal_of() -> Npc:
	if npc.profile == null or npc.profile.teamwork < PAL_TEAM or npc.wander == null:
		return null
	var p =  npc.wander.following as Npc
	if p == null or not is_instance_valid(p) or p.brain == null or not p.is_walking():
		return null
	if npc.global_position.distance_to(p.global_position) > PAL_RANGE:
		return null
	return p


func _pal_lane() -> Vector2:
	var p =  pal
	if p == null or not is_instance_valid(p) or not p.is_walking() or not p.brain.fleeing()\
	or p.brain.flight.goal == Vector3.INF:
		return Vector2.ZERO
	var g: Vector3 = p.brain.flight.goal
	var at =  p.global_position
	var lane =  Vector2(g.x - at.x, g.z - at.z)
	return lane.normalized() if lane.length() > 1.0 else Vector2.ZERO


func _lead(route: PackedVector3Array, pos: Vector3) -> Vector2:
	var left =  LEAD
	var at =  route[0]
	for i in range(route.size() - 1):
		var length =  Vector2(route[i + 1].x - route[i].x, route[i + 1].z - route[i].z).length()
		if length >= left:
			at = route[i].lerp(route[i + 1], left / length)
			break
		left -= length
		at = route[i + 1]
	var d =  Vector2(at.x - pos.x, at.z - pos.z)
	return d.normalized() if d.length_squared() > 1e-06 else Vector2.ZERO


func _passes(route: PackedVector3Array, near: float) -> bool:
	var t =  Vector2(brain.threat_pos.x, brain.threat_pos.z)
	for i in range(route.size() - 1):
		var a =  Vector2(route[i].x, route[i].z)
		var b =  Vector2(route[i + 1].x, route[i + 1].z)
		if t.distance_to(Geometry2D.get_closest_point_to_segment(t, a, b)) < near:
			return true
	return false


func hidden(eye: Vector3, at: Vector3) -> bool:
	var ex =  _skip()
	var hit =  _block(eye, at, ex)
	if hit.is_empty():
		return false
	var p: Vector3 = hit.position
	if p.distance_to(at) > COVER_NEAR:
		return false
	var flat =  Vector3(at.x - eye.x, 0.0, at.z - eye.z)
	if flat.length_squared() < 0.0001:
		return true
	var side =  Vector3( - flat.z, 0.0, flat.x).normalized() * COVER_SIDE
	for s: Vector3 in [side, - side]:
		var h =  _block(eye, at + s, ex)
		if h.is_empty():
			return false
		var q: Vector3 = h.position
		if q.distance_to(at + s) > COVER_NEAR:
			return false
	return true


func _shadow(eye: Vector3, sample: Vector3) -> Vector3:
	var at =  sample + Vector3.UP * CHEST
	var hit =  _block(eye, at, _skip())
	if hit.is_empty():
		return sample
	var p: Vector3 = hit.position
	if p.distance_to(eye) < SHADOW_FROM or p.distance_to(at) <= COVER_NEAR:
		return sample
	var dir =  Vector3(at.x - eye.x, 0.0, at.z - eye.z).normalized()
	var out =  p + dir * SHADOW_BACK
	out.y = sample.y
	return out


func _skip() -> Array[RID]:
	var ex: Array[RID] = npc.ragdoll.rids().duplicate()
	if is_instance_valid(brain.threat) and brain.threat is Player:
		ex.append_array((brain.threat as Player).self_rids())
	return ex


func _block(eye: Vector3, at: Vector3, ex: Array[RID]) -> Dictionary:
	_ray.from = eye
	_ray.to = at
	_ray.exclude = ex
	var hit =  npc.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty():
		return {}
	var by: Object = hit.get("collider")
	if by is DollPart or by is CharacterBody3D:
		return {}
	return hit
