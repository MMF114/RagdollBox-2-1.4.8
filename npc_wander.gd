class_name NpcWander
extends RefCounted

const IDLE =  Vector2(2.0, 5.0)
const FIRST_IDLE =  Vector2(1.0, 2.7)
const NEAR =  Vector2(4.0, 20.0)
const CONE =  deg_to_rad(90.0)
const JITTER =  deg_to_rad(35.0)
const LOCAL_TRIES =  6
const GLOBAL_TRIES =  2
const MIN_PATH =  3.0
const CELL =  2.0
const FORGET =  90.0
const RETRY =  0.5
const AVOID_TIME =  10.0
const W_NEW =  2.0
const W_ALIGN =  0.6
const W_DIRECT =  0.4
const W_BLOCKED =  1.5
const W_SNAP =  1.5
const W_EDGE =  1.0
const EDGE_CLEAR =  0.8
const WATCH_CHANCE =  1.0 / 3.0
const WATCH_RANGE =  13.75
const DROP =  2.0
const WALK_WEIGHT =  7.0
const FOLLOW_WEIGHT =  1.0
const FOLLOW_RANGE =  13.75
const FOLLOW_SPACE =  2.1
const FOLLOW_TIME =  Vector2(7.0, 11.0)
const FOLLOW_SPRINT =  7.6
const FOLLOW_REPATH =  0.5
const FOLLOW_SLACK =  0.75
const FOLLOW_MOVED =  1.0
const BLOCK_SEE =  2.2
const BLOCK_MARGIN =  0.15
const BLOCK_AHEAD =  0.6
const BLOCK_MIN =  1.2
const BLOCK_CLEAR =  0.6
const BLOCK_IGNORE =  4.0
const BLOCK_PASS =  1.0
const BLOCK_RETRY =  Vector2(0.3, 0.8)
const PERSON_HEIGHT =  1.0
const FLOOR_GAP =  2.4
const BLOCK_HOLD =  1.0
const EYE =  1.55
const SHY_GO =  Vector2(3.5, 6.0)
const SHY_SPREAD =  deg_to_rad(55.0)
const SHY_TRIES =  7
const SHY_EVERY =  0.6
const SHY_HOLD =  1.6
const SHY_KEEP =  2.6
const SHY_LOOK =  Vector2(0.5, 1.0)
const SHY_LOOK_EVERY =  Vector2(1.0, 2.2)
const HEAD_REACH =  deg_to_rad(100.0)

var npc: Npc
var mover: NpcMover
var nav: NavWorld
var heading =  0.0
var goals =  0
var failures =  0
var blocks =  0
var watches =  0
var follows =  0
var visited =  {}
var hurry =  false
var blocker: Player = null
var watching: Node3D = null
var following: Node3D = null
var shying: Node3D = null
var shies =  0

var _shy_t =  0.0
var _shy_go =  0.0
var _shy_look =  0.0
var _shy_gap =  0.0
var _wait =  0.0
var _clock =  0.0
var _avoid_dir =  Vector2.ZERO
var _avoid_until =  - INF
var _follow_t =  0.0
var _follow_repath =  0.0
var _follow_at =  Vector3.INF
var _block_t =  0.0
var _block_seen =  0.0
var _block_clear =  0.0
var _resume_goal =  Vector3.INF
var _resume_route =  PackedVector3Array()
var _resume_idx =  0
var _ignore =  {}
var _ray =  PhysicsRayQueryParameters3D.new()


func _init(owner_npc: Npc, m: NpcMover, world: NavWorld) -> void :
	npc = owner_npc
	mover = m
	nav = world
	heading = randf() * TAU
	_wait = randf_range(FIRST_IDLE.x, FIRST_IDLE.y)
	_ray.collision_mask = 1


func update(dt: float) -> void :
	_clock += dt
	_mark(npc.global_position)
	_keep_watching()
	if shying != null:
		_tick_shy(dt)
		return
	if blocker != null:
		_tick_block(dt)
		return
	if following != null:
		_tick_follow(dt)
		return
	match mover.status:
		NpcMover.Status.MOVING:
			var who =  _find_blocker()
			if who != null:
				_start_block(who)
			return
		NpcMover.Status.BLOCKED:
			_avoid_dir = mover.blocked_dir
			_avoid_until = _clock + AVOID_TIME
			heading = atan2( - mover.blocked_dir.x, - mover.blocked_dir.y)
			failures += 1
			mover.stop()
			_wait = randf_range(0.2, 0.8)
		NpcMover.Status.FAILED:
			failures += 1
			mover.stop()
			_wait = RETRY
		NpcMover.Status.ARRIVED:
			mover.stop()
			_pause()
	_wait -= dt
	if _wait > 0.0:
		return
	if not nav.ready_at(npc.global_position):
		_wait = RETRY
		return
	watching = null
	if randf() * (WALK_WEIGHT + FOLLOW_WEIGHT) < FOLLOW_WEIGHT:
		var who =  _nearest_person(FOLLOW_RANGE)
		if who != null:
			_start_follow(who)
			return
	if not _pick():
		_wait = RETRY


func rest() -> void :
	mover.stop()
	blocker = null
	following = null
	shying = null
	hurry = false
	_pause()


func shy(who: Node3D) -> void :
	_shy_t = SHY_HOLD
	if shying == who:
		return
	mover.stop()
	shying = who
	shies += 1
	blocker = null
	following = null
	watching = who
	hurry = false
	_shy_go = 0.0
	_shy_look = randf_range(SHY_LOOK.x, SHY_LOOK.y)
	_shy_gap = 0.0


func _tick_shy(dt: float) -> void :
	_shy_t -= dt
	var who =  shying
	if _shy_t <= 0.0 or not is_instance_valid(who) or not _alive(who) or not _standing(who):
		shying = null
		if mover.status != NpcMover.Status.MOVING:
			_pause()
		return
	var me =  npc.global_position
	var from =  feet_of(who)
	if _shy_look > 0.0:
		_shy_look -= dt
		watching = who
		if _shy_look <= 0.0:
			watching = null
			_shy_gap = randf_range(SHY_LOOK_EVERY.x, SHY_LOOK_EVERY.y)
	else:
		_shy_gap -= dt
		if _shy_gap <= 0.0:
			_shy_look = randf_range(SHY_LOOK.x, SHY_LOOK.y)
	_shy_go -= dt
	if _shy_go > 0.0 or (mover.status == NpcMover.Status.MOVING and mover.remaining() > 1.0):
		return
	_shy_go = SHY_EVERY
	if not nav.ready_at(me):
		return
	var out =  Vector2(me.x - from.x, me.z - from.z)
	var gap =  out.length()
	out = out / gap if gap > 0.05 else Vector2(sin(heading), cos(heading))
	var best =  Vector3.INF
	var best_s =  - INF
	for i in SHY_TRIES:
		var a =  0.0 if i == 0 else randf_range( - SHY_SPREAD, SHY_SPREAD) * (1.0 + 0.25 * float(i))
		var dir =  out.rotated(a)
		var want =  me + Vector3(dir.x, 0.0, dir.y) * randf_range(SHY_GO.x, SHY_GO.y)
		var p =  nav.closest(want)
		var go =  Vector2(p.x - me.x, p.z - me.z)
		if go.length() < 1.0 or absf(p.y - me.y) > FLOOR_GAP:
			continue
		var s =  Vector2(p.x - from.x, p.z - from.z).length() - gap - absf(a)
		if go.dot(out) < 0.0 and gap < SHY_KEEP:
			s -= 2.0
		if s > best_s:
			best_s = s
			best = p
	if best == Vector3.INF or best_s < 0.0 or not mover.go(best):
		watching = who


func resume(wait: float) -> void :
	_wait = minf(_wait, wait)


func leave(from: Vector3) -> void :
	rest()
	var away =  Vector2(npc.global_position.x - from.x, npc.global_position.z - from.z)
	if away.length() > 0.1:
		heading = atan2(away.x, away.y)
	_wait = randf_range(0.3, 1.0)


func watch_point() -> Vector3:
	var who =  blocker if blocker != null else watching
	if who == null or not is_instance_valid(who):
		return Vector3.INF
	return head_of(who)


static func head_of(who: Node3D) -> Vector3:
	if who is Player:
		return (who as Player).camera.global_position
	if who is TrainingDummy:
		var d =  who as TrainingDummy
		if d.ragdoll != null and d.ragdoll.is_any_dynamic():
			return d.ragdoll.part_position("head")
		return d.avatar.eye_position()
	return who.global_position + Vector3.UP * EYE


static func feet_of(who: Node3D) -> Vector3:
	if who is Player:
		return (who as Player).global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)
	if who is TrainingDummy:
		var d =  who as TrainingDummy
		if d.ragdoll != null and d.ragdoll.is_any_dynamic():
			var p =  d.ragdoll.part_position("pelvis")
			return Vector3(p.x, d.global_position.y, p.z)
	return who.global_position


func novelty(p: Vector3) -> float:
	var k =  Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	if not visited.has(k):
		return 1.0
	return clampf((_clock - float(visited[k])) / FORGET, 0.0, 1.0)


func _mark(p: Vector3) -> void :
	visited[Vector2i(floori(p.x / CELL), floori(p.z / CELL))] = _clock


func _pause() -> void :
	_wait = randf_range(IDLE.x, IDLE.y)
	watching = null
	if randf() < WATCH_CHANCE:
		watching = _nearest_person(WATCH_RANGE)
		if watching != null:
			watches += 1


func _keep_watching() -> void :
	if watching == null:
		return
	if not is_instance_valid(watching) or not _alive(watching) or not _standing(watching):
		watching = null
		return
	var reach =  (FOLLOW_RANGE if watching == following else WATCH_RANGE) * DROP
	if npc.global_position.distance_to(feet_of(watching)) > reach:
		watching = null


func _alive(who: Node3D) -> bool:
	if who is Player:
		return not (who as Player).is_dead()
	if who is TrainingDummy:
		var d =  who as TrainingDummy
		return d.bleeding == null or not d.bleeding.dead
	return true


func _standing(who: Node3D) -> bool:
	if who is Player:
		return not (who as Player).is_down()
	if who is Npc:
		return (who as Npc).is_walking()
	return false


func _nearest_person(reach: float) -> Node3D:
	var me =  npc.global_position
	var eye =  npc.avatar.eye_position()
	var best: Node3D = null
	var best_d =  reach
	var people: Array[Node3D] = []
	for p in nav.players:
		if is_instance_valid(p):
			people.append(p)
	for n in Npc.all:
		if n != npc and is_instance_valid(n):
			people.append(n)
	for who in people:
		if not _alive(who) or not _standing(who) or Cheats.is_ignored(who):
			continue
		var at =  feet_of(who)
		var to =  Vector2(at.x - me.x, at.z - me.z)
		if to.length_squared() > 0.0001 and absf(npc.facing().angle_to(to)) > HEAD_REACH:
			continue
		var d =  me.distance_to(at)
		if d >= best_d or absf(feet_of(who).y - me.y) > FLOOR_GAP:
			continue
		if not _clear(eye, head_of(who), who):
			continue
		best = who
		best_d = d
	return best


func _clear(from: Vector3, to: Vector3, who: Node3D) -> bool:
	var ex =  npc.ragdoll.rids().duplicate()
	if who is Player:
		ex.append_array((who as Player).self_rids())
	elif who is TrainingDummy:
		ex.append_array((who as TrainingDummy).ragdoll.rids())
	_ray.from = from
	_ray.to = to
	_ray.exclude = ex
	return npc.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()


func _start_follow(who: Node3D) -> void :
	following = who
	watching = who
	follows += 1
	_follow_t = randf_range(FOLLOW_TIME.x, FOLLOW_TIME.y)
	_follow_repath = 0.0


func _tick_follow(dt: float) -> void :
	_follow_t -= dt
	var who =  following
	if _follow_t <= 0.0 or not is_instance_valid(who):
		_end_follow()
		return
	if not _alive(who) or not _standing(who):
		leave(feet_of(who))
		return
	var me =  npc.global_position
	var at =  feet_of(who)
	var d =  Vector2(at.x - me.x, at.z - me.z).length()
	if d > FOLLOW_RANGE * DROP:
		_end_follow()
		return
	watching = who
	hurry = d > FOLLOW_SPRINT
	if d <= FOLLOW_SPACE:
		if mover.status != NpcMover.Status.IDLE:
			mover.stop()
		return
	if mover.status != NpcMover.Status.MOVING and d <= FOLLOW_SPACE + FOLLOW_SLACK:
		return
	_follow_repath -= dt
	if mover.status == NpcMover.Status.MOVING and _follow_repath > 0.0:
		return
	_follow_repath = FOLLOW_REPATH
	if DollLod.on() and mover.status == NpcMover.Status.MOVING and _follow_at != Vector3.INF\
	and _follow_at.distance_to(at) < FOLLOW_MOVED:
		return
	_follow_at = at
	if not nav.ready_at(at) or not mover.go(nav.closest(at)):
		_end_follow()


func _end_follow() -> void :
	following = null
	hurry = false
	mover.stop()
	_pause()


func _find_blocker() -> Player:
	var dir =  mover.desired
	if dir.length_squared() < 0.0001 or mover.route.size() < 2:
		return null
	dir = dir.normalized()
	var lane =  NpcMover.radius_of(npc) + NpcMover.AVOID_RADIUS + BLOCK_MARGIN
	for p in nav.players:
		if not is_instance_valid(p) or p.is_down() or p.is_dead():
			continue
		if float(_ignore.get(p.get_instance_id(), - INF)) > _clock:
			continue
		var f =  feet_of(p)
		if absf(f.y - npc.global_position.y) > PERSON_HEIGHT:
			continue
		var v =  Vector2(p.velocity.x, p.velocity.z)
		if v.dot(dir) > npc.speed * BLOCK_AHEAD:
			continue
		if _in_lane(Vector2(f.x, f.z), mover.route, mover.idx, lane, BLOCK_SEE):
			return p
	return null


func _in_lane(q: Vector2, route: PackedVector3Array, from_idx: int, lane: float, reach: float) -> bool:
	var pos =  npc.global_position
	var a =  Vector2(pos.x, pos.z)
	if a.distance_to(q) > reach:
		return false
	var left =  reach + lane
	var i =  clampi(from_idx, 0, route.size() - 1)
	while i < route.size() and left > 0.0:
		var b =  Vector2(route[i].x, route[i].z)
		var seg =  b - a
		var length =  seg.length()
		if length > 0.0001:
			if length > left:
				b = a + seg / length * left
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)) < lane:
				return true
			left -= length
		a = b
		i += 1
	return false


func _start_block(who: Player) -> void :
	blocker = who
	blocks += 1
	_resume_goal = mover.goal
	_resume_route = mover.route
	_resume_idx = mover.idx
	_block_t = randf_range(IDLE.x, IDLE.y)
	_block_seen = 0.0
	_block_clear = 0.0
	mover.stop()


func _tick_block(dt: float) -> void :
	var who =  blocker
	if not is_instance_valid(who) or who.is_down() or who.is_dead():
		_resume(false)
		return
	_block_t -= dt
	_block_seen += dt
	var f =  feet_of(who)
	var lane =  NpcMover.radius_of(npc) + NpcMover.AVOID_RADIUS + BLOCK_MARGIN
	if _in_lane(Vector2(f.x, f.z), _resume_route, _resume_idx, lane, BLOCK_SEE + BLOCK_HOLD):
		_block_clear = 0.0
	else:
		_block_clear += dt
	if _block_seen >= BLOCK_MIN and _block_clear >= BLOCK_CLEAR:
		_resume(false)
		return
	if _block_t > 0.0:
		return
	var side =  _pass_side(who)
	if side != 0:
		mover.prefer_side(who.get_instance_id(), - side, BLOCK_IGNORE)
		_resume(true)
		return
	var away =  Vector2(f.x - npc.global_position.x, f.z - npc.global_position.z).normalized()
	_avoid_dir = away
	_avoid_until = _clock + AVOID_TIME
	heading = atan2( - away.x, - away.y)
	_ignore[who.get_instance_id()] = _clock + BLOCK_IGNORE
	blocker = null
	_wait = randf_range(BLOCK_RETRY.x, BLOCK_RETRY.y)


func _resume(passing: bool) -> void :
	if passing and is_instance_valid(blocker):
		_ignore[blocker.get_instance_id()] = _clock + BLOCK_IGNORE
	blocker = null
	if _resume_goal == Vector3.INF or not mover.go(_resume_goal):
		_wait = randf_range(BLOCK_RETRY.x, BLOCK_RETRY.y)


func _pass_side(who: Player) -> int:
	var pos =  npc.global_position
	var f =  feet_of(who)
	var dir =  Vector2(f.x - pos.x, f.z - pos.z)
	if dir.length_squared() < 0.0001:
		return 0
	dir = dir.normalized()
	var across =  Vector2( - dir.y, dir.x)
	var gap =  NpcMover.radius_of(npc) + NpcMover.PERSON_RADIUS + BLOCK_MARGIN
	var order =  [1, -1] if randf() < 0.5 else [-1, 1]
	for s in order:
		var off =  across * float(s) * gap
		var beside =  Vector3(f.x + off.x, f.y, f.z + off.y)
		var beyond =  beside + Vector3(dir.x, 0.0, dir.y) * BLOCK_PASS
		if not _on_mesh(beside) or not _on_mesh(beyond):
			continue
		if not mover.line_clear(pos, beside) or not mover.line_clear(beside, beyond):
			continue
		return s
	return 0


func _on_mesh(p: Vector3) -> bool:
	var c =  nav.below(p)
	return Vector2(c.x - p.x, c.z - p.z).length() <= NpcMover.SIGHT_EPS


func _pick() -> bool:
	var pos =  npc.global_position
	var start =  nav.closest(pos)
	heading += randf_range( - JITTER, JITTER)
	var hdir =  Vector2(sin(heading), cos(heading))
	var best_score =  - INF
	var best_goal =  Vector3.INF
	var best_route =  PackedVector3Array()
	for i in LOCAL_TRIES + GLOBAL_TRIES:
		var target: Vector3
		var snap =  0.0
		if i < LOCAL_TRIES:
			var ang =  heading + randf_range( - CONE, CONE)
			var d =  randf_range(NEAR.x, NEAR.y)
			var sample =  pos + Vector3(sin(ang), 0.0, cos(ang)) * d
			target = nav.closest(sample)
			snap = Vector2(target.x - sample.x, target.z - sample.z).length()
		else:
			target = nav.random_point()
		if not nav.may_reach(start, target):
			continue
		var found =  nav.path(start, target)
		if not nav.reaches(found, target):
			continue
		var length =  0.0
		for k in range(found.size() - 1):
			length += found[k].distance_to(found[k + 1])
		if length < MIN_PATH:
			continue
		var first =  Vector2(found[1].x - found[0].x, found[1].z - found[0].z).normalized()
		var straight =  Vector2(target.x - start.x, target.z - start.z).length()
		var mid =  found[found.size() / 2]
		var score =  W_NEW * (novelty(target) + novelty(mid)) * 0.5
		if npc.brain != null:
			score -= npc.brain.fear.danger_cost(target)
		score += W_ALIGN * first.dot(hdir)
		score += W_DIRECT * clampf(straight / length, 0.0, 1.0)
		var walls =  nav.walls_near(target, EDGE_CLEAR)
		var clear =  float(walls[0][0]) if not walls.is_empty() else EDGE_CLEAR
		score -= W_SNAP * minf(snap, 2.0) / 2.0 + W_EDGE * (1.0 - clear / EDGE_CLEAR)
		if _clock < _avoid_until:
			score -= W_BLOCKED * maxf(0.0, first.dot(_avoid_dir))
		if score > best_score:
			best_score = score
			best_goal = target
			best_route = found
	if best_goal == Vector3.INF:
		return false
	heading = atan2(best_goal.x - start.x, best_goal.z - start.z)
	goals += 1
	mover.follow(best_goal, best_route)
	return true
