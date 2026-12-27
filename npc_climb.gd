class_name NpcClimb
extends RefCounted

const STALL_TIME =  0.8
const STALL_MOVE =  0.15
const RETRY =  1.5
const RETRY_NEAR =  0.25
const WANT_MIN =  0.3
const GAIN =  0.2
const ABOVE =  0.3
const ABORT_PUSH =  0.6
const NEAR_TARGET =  2.5
const SEEK =  6.0
const FORCE_WALL =  0.1

var npc: Npc
var run: ClimbRun
var serial =  0
var last_why =  ""
var view =  ClimbView.new()
var _stall_t =  0.0
var _stall_at =  Vector3.INF
var _retry =  0.0
var _from =  ClimbMotion.From.GROUND


func _init(owner_npc: Npc) -> void :
	npc = owner_npc


func active() -> bool:
	return run != null


func hands_busy() -> bool:
	var m =  run.motion if run != null else view.net_motion
	return m != null and m.hands_on and (run != null or view.showing(_pose()))


func _pose() -> ClimbPose:
	return npc.avatar.climb_pose if npc.avatar != null else null


func _arms() -> int:
	var limbs: DollLimbs = npc.ragdoll.limbs if npc.ragdoll != null else null
	var b =  npc.bleeding
	var n =  0
	for side in ["L", "R"]:
		if limbs != null and not limbs.arm_ok(side):
			continue
		var broken =  false
		if b != null:
			for part in DollLimbs.ARMS[side]:
				if b.bone_broken.has(part):
					broken = true
					break
		if not broken:
			n += 1
	return n


func try_face(face: Vector3, from: int = ClimbMotion.From.GROUND, surface =  - INF) -> bool:
	if run != null or not npc._upright():
		return false
	var plan =  plan_at(npc.global_position, face, from, surface)
	if plan.is_empty():
		return false
	_start(plan, from)
	return true


func force_water(lip: Vector3, out: Vector3, stand: Vector3, wet =  false) -> bool:
	if run != null or not npc._upright():
		return false
	var dir =  Vector3(out.x, 0.0, out.z)
	if dir.length_squared() < 1e-06 or lip == Vector3.INF or stand == Vector3.INF:
		return false
	dir = dir.normalized()
	var feet =  npc.global_position
	var center =  feet + Vector3.UP * Player.FOOT_DROP
	var side =  Vector3.UP.cross(dir)
	var shift =  side * Vector3(center.x - lip.x, 0.0, center.z - lip.z).dot(side)
	lip += shift
	stand += shift
	var rel =  stand - lip
	var ys =  rel.y
	var over =  wet or ys < - ClimbProbe.STAND_TOL
	var falls =  wet or (over and ys < - ClimbProbe.STEP_DOWN)
	var plan =  {"tier": ClimbProbe.Tier.HIGH, "lip": lip, "dir": dir, "rise": lip.y - feet.y, 
		"back": maxf((lip - center).dot(dir), 0.05), "stand": stand, 
		"stand_z": maxf(rel.dot(dir), Player.RADIUS + ClimbProbe.STAND_IN), 
		"stand_y": - ClimbProbe.DROP_FEET if falls else ys, "crouch": false, "wall": false, 
		"hands": Vector2(ClimbProbe.HAND_X[0], ClimbProbe.HAND_X[0]), "body": null, "over": over, 
		"wall_t": FORCE_WALL, "drop": ys}
	_start(plan, ClimbMotion.From.WATER)
	return true


func plan_at(feet: Vector3, face: Vector3, from: int = ClimbMotion.From.GROUND, surface =  - INF) -> Dictionary:
	var arms =  _arms()
	var opt =  {"hands": arms >= 1 or from == ClimbMotion.From.WATER, "high": arms >= 2, "drop": ClimbProbe.OVER_DROP, 
		"wide": from == ClimbMotion.From.GROUND}
	if from == ClimbMotion.From.WATER:
		opt["water"] = true
		opt["surface"] = surface
	return ClimbProbe.find(npc.get_world_3d().direct_space_state, feet + Vector3.UP * Player.FOOT_DROP, feet.y, 
		face, Bodies.rids(npc), opt)


func _start(plan: Dictionary, from: int) -> void :
	var h =  npc.hands
	var free =  h == null or h.weapon == null or not h.weapon.equipped
	run = ClimbRun.new()
	run.start(plan, npc.global_position + Vector3.UP * Player.FOOT_DROP, Vector3(npc.velocity.x, npc._vy, npc.velocity.z), 
		from, free)
	MapGlass.climb_through(npc, npc.global_position + Vector3.UP * Player.FOOT_DROP, plan)
	if arms_slow():
		run.motion.dur *= PlayerClimb.ARM_SLOW
	serial = (serial + 1) & 255
	last_why = ""
	_from = from
	npc.velocity = Vector3.ZERO
	npc._vy = 0.0
	npc._jumping = false
	npc._grounded = false
	npc._air_top = - INF
	npc.yaw = run.yaw()
	npc.rotation.y = npc.yaw
	npc.posture = Npc.Posture.CLIMB
	view.plan_sounds(run.motion, run.t)
	if from == ClimbMotion.From.WATER:
		Sfx.play_at(npc, "water_exit", 0.0, "body")
	var pose =  _pose()
	if pose != null:
		pose.begin(run.motion, run.frame, run.t)


func arms_slow() -> bool:
	return run != null and run.motion.hands_on and _arms() < 2


func step(dt: float) -> bool:
	if run == null:
		return false
	var space =  npc.get_world_3d().direct_space_state
	var ex =  Bodies.rids(npc)
	var was =  run.t
	var end =  run.step(dt * ArmorKit.speed_mul(DollArmor.kg_of(npc.ragdoll)), space, ex)
	if end == ClimbRun.End.ABORT:
		_abort()
		return false
	if was < PlayerClimb.CLEAR_AT and run.t >= PlayerClimb.CLEAR_AT:
		ClimbProbe.clear_small(space, run.stand_feet(), ex, false)
	var before =  npc.global_position
	var at =  run.capsule() - Vector3.UP * Player.FOOT_DROP
	npc.global_position = at
	npc.velocity = (at - before) / maxf(dt, 0.001)
	npc._vy = 0.0
	npc._air_top = - INF
	npc.yaw = run.yaw()
	npc.rotation.y = npc.yaw
	view.tick_sounds(run.t, run.motion, run.body, npc)
	var pose =  _pose()
	if pose != null:
		pose.frame = run.frame
		pose.t_prev = run.t_prev
		pose.t = run.t
		pose.set_tick = Engine.get_physics_frames()
	if end == ClimbRun.End.DONE:
		_finish(space, ex)
	return true


func _finish(space: PhysicsDirectSpaceState3D, ex: Array[RID]) -> void :
	var m =  run.motion
	ClimbProbe.clear_small(space, run.stand_feet(), ex, true)
	npc.global_position = run.stand_feet()
	npc.velocity = run.body_velocity()
	npc._vy = 0.0
	npc._grounded = not m.falls()
	npc._air_top = - INF
	npc._prev = npc.global_position
	npc.posture = Npc.Posture.CROUCH if m.crouch else Npc.Posture.STAND
	_end_pose(ClimbPose.FADE_OUT)
	run = null
	_stall_t = 0.0
	_stall_at = Vector3.INF
	if _from == ClimbMotion.From.WATER and npc.swim != null:
		npc.swim.left_water()


func _abort() -> void :
	last_why = run.why if run.why != "" else "abort"
	npc.velocity = - run.frame.basis.z * ABORT_PUSH
	npc._vy = -0.5
	npc._grounded = false
	npc._air_top = npc.global_position.y
	npc.posture = Npc.Posture.STAND
	_end_pose(ClimbPose.ABORT_OUT)
	run = null
	_retry = RETRY


func cancel() -> void :
	if run == null:
		return
	last_why = "cancel"
	run = null
	npc.posture = Npc.Posture.STAND
	var pose =  _pose()
	if pose != null:
		pose.cut()


func _end_pose(out_time: float) -> void :
	var pose =  _pose()
	if pose != null:
		pose.t_prev = run.t_prev
		pose.t = run.t
		pose.set_tick = Engine.get_physics_frames()
		pose.finish(out_time)


func _goal() -> Vector3:
	var b =  npc.brain
	if b != null and b.combat != null and is_instance_valid(b.combat.target) and b.mode == NpcBrain.Mode.COMBAT:
		return Bodies.feet(b.combat.target)
	if npc.mover != null and npc.mover.goal != Vector3.INF:
		return npc.mover.goal
	return Vector3.INF


func steer(want: Vector2) -> Vector2:
	if run != null or not npc._grounded or npc.is_prone():
		return want
	var b =  npc.brain
	if b == null or b.mode != NpcBrain.Mode.COMBAT or b.combat == null or not is_instance_valid(b.combat.target):
		return want
	var zombie =  npc.profile != null and npc.profile.zombie
	var h =  npc.hands
	if not zombie and h != null and h.weapon is FPWeapon and h.weapon.equipped:
		return want
	var p =  npc.global_position
	var g =  Bodies.feet(b.combat.target)
	var above =  g.y - p.y
	var flat =  Vector2(g.x - p.x, g.z - p.z)
	var d =  flat.length()
	if above < ClimbProbe.MIN_RISE - 0.05 or above > ClimbProbe.MAX_RISE + 0.3 or d > SEEK or d < 0.3:
		return want
	var dir =  flat / d
	var from =  p + Vector3.UP * clampf(above * 0.5, 0.2, 1.0)
	var hit =  ClimbProbe.ray(npc.get_world_3d().direct_space_state, from, from + Vector3(dir.x, 0.0, dir.y) * d, 
		Bodies.rids(npc))
	if hit.is_empty() or int(hit.kind) != ClimbProbe.Kind.SOLID:
		return want
	return dir * maxf(npc.pace(), want.length())


func stalled(dt: float, want: Vector2) -> bool:
	_retry = maxf(0.0, _retry - dt)
	var p =  npc.global_position
	if _stall_at == Vector3.INF or want.length() < WANT_MIN or Vector2(p.x - _stall_at.x, p.z - _stall_at.z).length() > STALL_MOVE:
		_stall_t = 0.0
		_stall_at = p
	else:
		_stall_t += dt
	if _retry > 0.0 or not npc._grounded or npc.is_prone():
		return false
	var goal =  _goal()
	if goal == Vector3.INF:
		return false
	var flat =  Vector2(goal.x - p.x, goal.z - p.z)
	var above =  goal.y - p.y
	var near_above =  flat.length() < NEAR_TARGET and above >= ClimbProbe.MIN_RISE - 0.05 and above <= ClimbProbe.MAX_RISE + 0.3
	var stuck =  _stall_t >= STALL_TIME
	if not near_above and not stuck:
		return false
	_retry = RETRY
	_stall_t = 0.0
	var face =  Vector3(flat.x, 0.0, flat.y).normalized() if flat.length() > 0.2 else Vector3( - sin(npc.yaw), 0.0, - cos(npc.yaw))
	if stuck and not near_above and want.length() >= WANT_MIN:
		face = Vector3(want.x, 0.0, want.y).normalized()
	var arms =  _arms()
	var plan =  ClimbProbe.find(npc.get_world_3d().direct_space_state, p + Vector3.UP * Player.FOOT_DROP, p.y, face, 
		Bodies.rids(npc), {"hands": arms >= 1, "high": arms >= 2, "drop": ClimbProbe.OVER_DROP, "wide": true})
	if plan.is_empty():
		if near_above:
			_retry = RETRY_NEAR
		return false
	var stand: Vector3 = plan.stand
	var closer =  flat.length() - Vector2(goal.x - stand.x, goal.z - stand.z).length()
	if closer < GAIN and above < ABOVE:
		return false
	_start(plan, ClimbMotion.From.GROUND)
	return true


func write_net(w: NetWriter) -> void :
	ClimbView.write(w, run, serial)


func show_net(a: Dictionary, b: Dictionary, k: float) -> void :
	view.show(_pose(), a, b, k, npc)
