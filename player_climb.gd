class_name PlayerClimb
extends RefCounted

const COST =  [0.0, 0.04, 0.08, 0.14]
const AIR_FALL =  15.0
const ARM_OK =  0.25
const ARM_SLOW =  1.35
const LEG_SLOW =  1.25
const CATCH_SHAKE =  0.22
const STEER_OUT =  0.86
const STEER_RATE =  1.3
const STEER_TIME =  0.15
const TURN_TAU =  0.12
const LET_GO =  0.46
const CLEAR_AT =  0.8
const BACK_INPUT =  0.5
const FWD_GRAB =  0.5
const ABORT_PUSH =  0.6
const HAND_TIME =  0.15

var player: Player
var run: ClimbRun
var serial =  0
var hands_k =  0.0
var view =  ClimbView.new()
var last_why =  ""
var _redraw =  false
var _crouch_was =  false
var _steer_k =  0.0
var _twist =  0.0


func _init(owner_player: Player) -> void :
	player = owner_player


func active() -> bool:
	return run != null


func hands_busy() -> bool:
	return run != null and run.motion.hands_on


func want_slot(slot: int) -> void :
	var p =  player
	if p.weapons[slot] == p.weapon:
		_redraw = not _redraw
		p._switch_to = -1
	elif p.weapons[slot].can_draw() and p.can_hold(p.weapons[slot]):
		p._switch_to = slot
		_redraw = false


func shown() -> ClimbMotion:
	if run != null:
		return run.motion
	return view.net_motion


func tier() -> int:
	return run.motion.tier if run != null else ClimbProbe.Tier.NONE


func body_yaw() -> float:
	return run.yaw() if run != null else player.yaw


func twist(dt: float) -> float:
	var want =  clampf(angle_difference(body_yaw(), player.yaw), - HeadLook.YAW_MAX, HeadLook.YAW_MAX)
	_twist = lerpf(_twist, want, 1.0 - exp( - dt / TURN_TAU))
	return _twist


func _able() -> bool:
	var p =  player
	return ( not p.is_down() and p.seat == null and p.prone == Player.Prone.NONE and not p.sliding and not p.flying
		and not p.swimming and not p.dance.active() and not p.stamina.locked and p.zhold == ZombieHold.Kind.NONE
		and not ZombieGrapple.locks(p) and not Shove.locks(p) and not ChokeHold.locks(p) and not Match.locked_for(p.peer)
		and not p._anim_sm.hard_locked())


func _idle_fists() -> bool:
	var w =  player.weapon
	return w is FPFists and w.clip == "" and not w.trigger and not (w as FPFists).blocking()


func _hands_free() -> bool:
	var w =  player.weapon
	return w == null or not w.equipped or _idle_fists()


func _options(water: bool) -> Dictionary:
	var p =  player
	p.swim_ctrl.read_power()
	var pw =  p.swim_ctrl.power
	var arms =  (1 if pw[2] > ARM_OK else 0) + (1 if pw[3] > ARM_OK else 0)
	var drain =  ArmorKit.drain_mul(p.armor_kg())
	var hands =  arms >= 1 and not p.grab.holding() and p.stamina.air >= COST[ClimbProbe.Tier.MID] * drain
	var high =  hands and arms >= 2 and p.stamina.air >= COST[ClimbProbe.Tier.HIGH] * drain
	var opt =  {"hands": hands or water, "high": high}
	if water:
		opt["water"] = true
		opt["surface"] = p.swim_ctrl.surface
	return opt


func _probe(water: bool, wide =  false) -> Dictionary:
	var p =  player
	var face =  Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	var center =  p.global_position
	var opt =  _options(water)
	if wide:
		opt["wide"] = true
	return ClimbProbe.find(p.get_world_3d().direct_space_state, center, center.y - Player.FOOT_DROP, face, 
		p.self_rids(), opt)


func try_ground() -> bool:
	if not _able() or player._cmd.move.y > BACK_INPUT or player.mod_block & ModApiExt.BLOCK_CLIMB != 0:
		return false
	var plan =  _probe(false, true)
	if plan.is_empty():
		return false
	_start(plan, ClimbMotion.From.GROUND)
	return true


func try_air(held =  true) -> bool:
	if not _able() or player.mod_block & ModApiExt.BLOCK_CLIMB != 0 or player.is_on_floor() or player._vy < - AIR_FALL or player._cmd.move.y > BACK_INPUT:
		return false
	if not held and not _wall_ahead():
		return false
	var plan =  _probe(false)
	if plan.is_empty():
		return false
	_start(plan, ClimbMotion.From.AIR)
	return true


func _wall_ahead() -> bool:
	var p =  player
	var space =  p.get_world_3d().direct_space_state
	var face =  Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	var feet =  p.global_position - Vector3.UP * Player.FOOT_DROP
	var reach =  Player.RADIUS + ClimbProbe.REACH
	for hgt: float in [0.3, 1.0, 1.8]:
		var a =  feet + Vector3.UP * hgt
		if not ClimbProbe.ray(space, a, a + face * reach, p.self_rids()).is_empty():
			return true
	return false


func try_water() -> bool:
	var p =  player
	if p.is_down() or p.seat != null or p.flying or run != null:
		return false
	var plan =  _probe(true)
	if plan.is_empty():
		return false
	_start(plan, ClimbMotion.From.WATER)
	return true


func _start(plan: Dictionary, from: int) -> void :
	var p =  player
	last_why = ""
	run = ClimbRun.new()
	run.start(plan, p.global_position, p.velocity, from, _hands_free())
	MapGlass.climb_through(p, p.global_position, plan)
	serial = (serial + 1) & 255
	var m =  run.motion
	p.swim_ctrl.read_power()
	var pw =  p.swim_ctrl.power
	var slow =  1.0
	if m.hands_on and (pw[2] < 0.99 or pw[3] < 0.99):
		slow *= ARM_SLOW
	if m.tier != ClimbProbe.Tier.HIGH and (pw[0] < 0.99 or pw[1] < 0.99):
		slow *= LEG_SLOW
	m.dur *= slow
	p.velocity = Vector3.ZERO
	p._vy = 0.0
	p._jumping = false
	p._jump_buf = 0.0
	p._coyote = 0.0
	p._air_top = - INF
	p._launched = false
	p._carry_air = false
	p.crouching = false
	p._shape.disabled = true
	_crouch_was = p._cmd.focused(NetCmd.CROUCH)
	_steer_k = 0.0
	_twist = p._slide_twist
	_redraw = false
	if m.hands_on and p.weapon != null:
		if p.weapon.equipped and not _idle_fists():
			_redraw = true
			p.weapon.put_away()
		p.weapon.trigger = false
		p.weapon.ads = false
		p.pickup.stop()
		p.reach.stop(p.avatar.arm_ik)
		p.toss.stop(p)
	if from != ClimbMotion.From.WATER:
		p.stamina.spend(COST[m.tier] * ArmorKit.drain_mul(p.armor_kg()))
	if from == ClimbMotion.From.AIR and p.role == Player.Role.LOCAL:
		p.shake.add(CATCH_SHAKE)
	view.plan_sounds(m, run.t)
	if from == ClimbMotion.From.WATER:
		Sfx.play_at(p, "water_exit", 0.0, "body")
	if p.avatar != null and p.avatar.climb_pose != null:
		p.avatar.climb_pose.begin(m, run.frame, run.t)


func physics(dt: float) -> void :
	var p =  player
	if run == null:
		return
	var cmd =  p._cmd
	var crouch_held: bool = cmd.focused(NetCmd.CROUCH)
	var m =  run.motion
	if m.tier == ClimbProbe.Tier.HIGH and crouch_held and not _crouch_was and run.t < LET_GO:
		run.why = "let go"
		_crouch_was = crouch_held
		abort()
		return
	_crouch_was = crouch_held
	var steering =  run.t >= STEER_OUT and cmd.move.length() > 0.5
	_steer_k = move_toward(_steer_k, 1.0 if steering else 0.0, dt / STEER_TIME)
	var rate =  dt * (1.0 + (STEER_RATE - 1.0) * smoothstep(0.0, 1.0, _steer_k)) * ArmorKit.speed_mul(p.armor_kg())
	var was =  run.t
	var end =  run.step(rate, p.get_world_3d().direct_space_state, p.self_rids())
	if end == ClimbRun.End.ABORT:
		abort()
		return
	if was < CLEAR_AT and run.t >= CLEAR_AT:
		ClimbProbe.clear_small(p.get_world_3d().direct_space_state, run.stand_feet(), p.self_rids(), false)
	var before =  p.global_position
	var at =  run.capsule()
	p.global_position = at
	p.velocity = (at - before) / maxf(dt, 0.001)
	p._vy = 0.0
	p._air_top = - INF
	p._jump_was_held = cmd.focused(NetCmd.JUMP)
	p._crouch_was = crouch_held
	p._anim_running = false
	p._update_anim_speeds(dt, Vector3.ZERO)
	p._anim_sm.update(dt, 0.0, true, false, 0.0, false, 0.0, false, false, false, p.prone, 0.0, false, false)
	if p.avatar.foot_ground != null:
		p.avatar.foot_ground.set("engaged", false)
	p._tick_stamina(dt, 0.0, true, false)
	view.tick_sounds(run.t, run.motion, run.body, player)
	_sync_pose()
	if end == ClimbRun.End.DONE:
		_finish()


func _sync_pose() -> void :
	var pose: ClimbPose = player.avatar.climb_pose if player.avatar != null else null
	if pose == null or run == null:
		return
	pose.frame = run.frame
	pose.t_prev = run.t_prev
	pose.t = run.t
	pose.set_tick = Engine.get_physics_frames()


func _finish() -> void :
	var p =  player
	var m =  run.motion
	ClimbProbe.clear_small(p.get_world_3d().direct_space_state, run.stand_feet(), p.self_rids(), true)
	p.global_position = run.stand_feet() + Vector3.UP * Player.FOOT_DROP
	p._shape.disabled = false
	p.velocity = run.body_velocity()
	p._vy = minf(p.velocity.y, 0.0)
	p.crouching = m.crouch
	p._set_shape(Player.Shape.CROUCH if m.crouch else Player.Shape.STAND)
	p._air_top = - INF
	_end_pose(ClimbPose.FADE_OUT)
	run = null
	_redraw_weapon()
	if m.from == ClimbMotion.From.WATER:
		p.swim_ctrl.set_swimming(false)


func abort() -> void :
	var p =  player
	if run == null:
		return
	last_why = run.why if run.why != "" else "abort"
	var dir =  run.frame.basis.z
	p._shape.disabled = false
	p.velocity = - dir * ABORT_PUSH + Vector3.DOWN * 0.5
	p._vy = -0.5
	p._air_top = p.global_position.y
	p._jumping = false
	_end_pose(ClimbPose.ABORT_OUT)
	run = null
	_redraw_weapon()


func cancel() -> void :
	var p =  player
	if run == null:
		return
	var gone =  p.is_down() or p.seat != null
	last_why = "cancel"
	run = null
	if p.avatar != null and p.avatar.climb_pose != null:
		p.avatar.climb_pose.cut()
	if gone:
		if _redraw:
			p._redraw = true
		_redraw = false
		return
	p._shape.disabled = false
	_redraw_weapon()


func _end_pose(out_time: float) -> void :
	var pose: ClimbPose = player.avatar.climb_pose if player.avatar != null else null
	if pose != null:
		pose.t_prev = run.t_prev
		pose.t = run.t
		pose.set_tick = Engine.get_physics_frames()
		pose.finish(out_time)


func _redraw_weapon() -> void :
	var p =  player
	if _redraw and p.weapon != null and not p.is_down() and p.weapon.can_draw() and p.can_hold(p.weapon):
		p.weapon.equipped = true
	_redraw = false


func hands(dt: float) -> void :
	var p =  player
	var ik =  p.avatar.arm_ik if p.avatar != null else null
	if ik == null:
		return
	var m =  shown()
	var want =  1.0 if m != null and (m.hands_on or m.free_hands) and _showing() else 0.0
	hands_k = move_toward(hands_k, want, dt / HAND_TIME)
	if hands_k <= 0.0:
		return
	var keep =  1.0 - smoothstep(0.0, 1.0, hands_k)
	ik.arm_weight *= keep
	ik.twist_weight *= keep
	ik.head_steady *= keep
	ik.body_hips *= keep
	ik.body_twist *= keep
	ik.body_lean *= keep
	ik.body_side *= keep
	for i in 2:
		ik.clav_fwd[i] *= keep
		ik.clav_up[i] *= keep


func _showing() -> bool:
	return run != null or view.showing(player.avatar.climb_pose if player.avatar != null else null)


func write_net(w: NetWriter) -> void :
	ClimbView.write(w, run, serial)


static func read_net(r: NetReader) -> Dictionary:
	return ClimbView.read(r)


func show_net(a: Dictionary, b: Dictionary, k: float) -> void :
	view.show(player.avatar.climb_pose if player.avatar != null else null, a, b, k, player)
