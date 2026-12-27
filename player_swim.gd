class_name PlayerSwim
extends RefCounted

const ENTER =  1.3
const LEAVE =  1.1
const LEAVE_HOLD =  0.3
const COLUMN_MIN =  1.3
const DEEP_COLUMN =  1.5
const REST =  1.6
const REST_HIGH =  1.45
const FLOAT_GAIN =  0.735
const FLOAT_VMAX =  0.55
const UNDER_RISE =  0.5
const SPEED =  2.5
const SPEED_FAST =  3.6
const UP =  2.4
const DOWN =  2.1
const PITCH_LIFT =  1.15
const ACCEL_TAU =  0.42
const RISE_CAP =  2.4
const DRAG_FREE =  4.0
const DRAG_QUAD =  0.72
const WADE_SLOW =  0.62
const WADE_FROM =  0.1
const CAPSULE_H =  1.7
const SWIM_COST =  0.1
const FAST_COST =  0.5
const HELD_DRAIN =  0.022
const EYE_UNDER =  0.0
const EYE_OVER =  0.03
const ARMOR_FREE =  6.0
const ARMOR_SINK =  0.03
const ARMOR_SINK_MAX =  0.7
const ENTRY_SAFE =  15.0
const ENTRY_HARD =  35.0
const EXIT_UNDER =  0.3
const ENTRY_LOSS =  0.45
const PRONE_MAX =  0.15
const SLIDE_MAX =  0.45
const EXIT_LIP =  1.05
const HAND_TIME =  0.25
const UNDER_HANDLING =  0.7
const CEIL_SLACK =  0.06
const CEIL_GAIN =  5.0
const SURGE =  Vector2(0.18, 0.28)
const SURGE_AT =  Vector2(0.45, 0.78)

var player: Player
var body: WaterBody
var surface =  - INF
var feet_depth =  0.0
var column =  0.0
var under =  false
var power =  PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var _leave_t =  0.0
var _wet =  false
var _fall_v =  0.0
var _hand_k =  0.0
var stroke =  0.0


func _init(owner_player: Player) -> void :
	player = owner_player


func feet() -> Vector3:
	return player.global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)


func eye_y() -> float:
	if player.is_down() and player.ragdoll != null:
		var head =  player.ragdoll.body("head")
		if head != null and player.ragdoll.is_attached("head"):
			return (head as Node3D).global_position.y + 0.05
	if player.avatar != null:
		return player.avatar.eye_position().y
	return player.global_position.y + 0.85


func head_point() -> Vector3:
	if player.is_down() and player.ragdoll != null:
		var head =  player.ragdoll.body("head")
		if head != null:
			return (head as Node3D).global_position
	return Vector3(player.global_position.x, eye_y(), player.global_position.z)


func update(dt: float) -> void :
	var f =  feet()
	var probe =  player.global_position if player.is_down() else f
	if player.is_down() and player.ragdoll != null:
		var pelvis =  player.ragdoll.body("pelvis")
		if pelvis != null:
			probe = (pelvis as Node3D).global_position
	body = Waters.body_at(Vector3(probe.x, probe.y, probe.z), 0.0)
	if body == null:
		var hp =  head_point()
		body = Waters.body_at(hp, 0.0)
	var was_wet =  _wet
	if body == null:
		surface = - INF
		feet_depth = 0.0
		column = 0.0
		_wet = false
		under = false
		if player.swimming:
			set_swimming(false)
		return
	surface = body.surface_y()
	feet_depth = maxf(0.0, surface - f.y)
	column = Waters.column_at(player.get_world_3d().direct_space_state, Vector3(f.x, minf(f.y, surface), f.z))
	_wet = feet_depth > 0.0
	var ey =  eye_y()
	under = ey < surface - (EYE_UNDER if not under else - EYE_OVER)
	if _wet and not was_wet:
		_entered()
	if (player.seat != null or player.is_down() or player.prone != Player.Prone.NONE or player.flying
			or player.climb_ctrl.active()):
		if player.swimming and (player.seat != null or player.is_down() or player.flying):
			set_swimming(false)
		return
	if player.swimming:
		var shallow =  feet_depth < LEAVE or column < LEAVE
		_leave_t = _leave_t + dt if shallow else 0.0
		if _leave_t >= LEAVE_HOLD:
			set_swimming(false)
	elif feet_depth >= ENTER and column >= COLUMN_MIN:
		set_swimming(true)


func set_swimming(on: bool) -> void :
	if player.swimming == on:
		return
	player.swimming = on
	_leave_t = 0.0
	if player.role == Player.Role.LOCAL:
		TouchInput.crouch = false
	if on:
		if player.flying:
			player.fly_ctrl.set_flying(false)
		if player.sliding:
			player._end_slide()
		if player.crouching:
			player._update_crouch(false)
		if player._anim_sm.hard_landing():
			player._anim_sm.end_hard_land()
		player._jumping = false
		player._jump_buf = 0.0
		player._coyote = 0.0
		player._carry_air = false
		player._launched = false
	player._air_top = - INF


func wade_mul() -> float:
	if player.swimming or feet_depth <= WADE_FROM:
		return 1.0
	return 1.0 - WADE_SLOW * clampf(feet_depth / CAPSULE_H, 0.0, 1.0)


func allows_prone() -> bool:
	return feet_depth <= PRONE_MAX


func allows_slide() -> bool:
	return feet_depth <= SLIDE_MAX


func catches_fall(pos: Vector3) -> bool:
	var w: WaterBody = null
	for b in Waters.bodies:
		if is_instance_valid(b) and b.is_inside_tree() and b.covers(pos) and b.surface_y() < pos.y + Player.FOOT_DROP + 0.5 and (w == null or b.surface_y() > w.surface_y()):
			w = b
	if w == null:
		return false
	var deep =  w.surface_y() - DEEP_COLUMN
	if pos.y <= deep:
		return true
	var q =  PhysicsRayQueryParameters3D.create(pos, Vector3(pos.x, deep, pos.z), 1)
	q.exclude = player.self_rids()
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _entered() -> void :
	_fall_v = maxf(0.0, - player.velocity.y)
	var drop =  maxf(player._air_top - player.global_position.y if player._air_top > - INF else 0.0, 
		_fall_v * _fall_v / (2.0 * Player.G_FALL))
	if player.net_body() or player.seat != null:
		return
	if player.is_down():
		return
	if drop > ENTRY_SAFE and column >= DEEP_COLUMN:
		_slam(drop)


static func slam_body(b: DollBleeding, drop: float) -> void :
	var k =  clampf((drop - ENTRY_SAFE) / (ENTRY_HARD - ENTRY_SAFE), 0.0, 1.5)
	if b != null:
		b.bruise("chestU", 0.45 * k, 0.2)
		b.bruise("belly", 0.35 * k, 0.2)
		b.trauma(ENTRY_LOSS * k * 0.45, 150.0 * k)


func _slam(drop: float) -> void :
	slam_body(player.bleeding, drop)
	player.ragdoll_ctrl.knock_down()


func breathe(dt: float) -> void :
	if player.bleeding == null or player.bleeding.dead:
		return
	if under and not player.endless():
		player.stamina.hold_breath(HELD_DRAIN, dt)


func read_power() -> void :
	power = power_of(player.ragdoll, player.bleeding)


static func power_of(rag: Ragdoll, b: DollBleeding) -> PackedFloat32Array:
	var out =  PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	var limbs: DollLimbs = rag.limbs if rag != null else null
	var i =  0
	for side in ["L", "R"]:
		var k =  1.0
		if limbs != null and not limbs.leg_ok(side):
			k = 0.0
		elif b != null:
			for bone in Player.LEG_PARTS:
				if b.bone_broken.has(bone + side):
					k = 0.5
					break
		out[i] = k
		i += 1
	for side in ["L", "R"]:
		var k =  1.0
		if limbs != null and not limbs.arm_ok(side):
			k = 0.0
		elif b != null:
			for part in DollLimbs.ARMS[side]:
				if b.bone_broken.has(part):
					k = 0.5
					break
		out[i] = k
		i += 1
	return out


func strength() -> float:
	return strength_of(power)


static func strength_of(pw: PackedFloat32Array) -> float:
	return clampf(0.15 + 0.5 * (pw[0] + pw[1]) * 0.5 + 0.35 * (pw[2] + pw[3]) * 0.5, 0.15, 1.0)


func armor_sink() -> float:
	return clampf((player.armor_kg() - ARMOR_FREE) * ARMOR_SINK, 0.0, ARMOR_SINK_MAX)


func physics(dt: float) -> void :
	read_power()
	var cmd =  player._cmd
	var rise_held: bool = cmd.focused(NetCmd.JUMP)
	var sink_held: bool = cmd.focused(NetCmd.CROUCH)
	var run: bool = cmd.focused(NetCmd.RUN) and player.stamina.can_sprint()
	var wish =  Vector3(cmd.move.x, 0.0, cmd.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	var moving =  wish.length_squared() > 0.01
	var k_str =  strength()
	var speed =  (SPEED_FAST if run else SPEED) * k_str * player.mod_speed * ArmorKit.speed_mul(player.armor_kg())
	if rise_held and not player._jump_was_held and eye_y() > surface - EXIT_UNDER and player.climb_ctrl.try_water():
		player._jump_was_held = rise_held
		return
	var want =  Vector3.ZERO
	var target_vy =  0.0
	if under:
		var view =  Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0))
		want = view * wish * speed
		target_vy = want.y + UNDER_RISE * k_str - armor_sink()
	else:
		want = Basis(Vector3.UP, player.yaw) * wish * speed
		var rest =  REST_HIGH if rise_held else REST
		target_vy = clampf((feet_depth - rest) * FLOAT_GAIN, - FLOAT_VMAX, FLOAT_VMAX)
		if moving and player.pitch < 0.0:
			target_vy += clampf(sin(player.pitch), -1.0, 0.0) * PITCH_LIFT * clampf( - wish.z, 0.0, 1.0)
		target_vy -= armor_sink()
	var pace =  clampf(player.velocity.length() / SwimPose.SPEED_REF, 0.0, 1.6)
	stroke = fposmod(stroke + dt * lerpf(SwimPose.STROKE_HZ.x, SwimPose.STROKE_HZ.y, clampf(pace - 0.4, 0.0, 1.0)) * maxf(pace, 0.55), 1.0)
	if player.avatar != null and player.avatar.swim_pose != null:
		player.avatar.swim_pose.stroke_ext = stroke
	var fwd =  clampf( - wish.z, 0.0, 1.0)
	want *= 1.0 + fwd * (SURGE.x * cos(TAU * (stroke - SURGE_AT.x)) + SURGE.y * cos(TAU * (stroke - SURGE_AT.y)))
	if rise_held and under:
		target_vy = UP * k_str
	elif sink_held:
		target_vy = - DOWN * k_str
	var sp =  player.velocity.length()
	if sp > DRAG_FREE:
		var over =  sp - DRAG_FREE
		player.velocity *= (DRAG_FREE + over / (1.0 + DRAG_QUAD * over * dt)) / sp
	var k =  1.0 - exp( - dt / ACCEL_TAU)
	player.velocity.x += (want.x - player.velocity.x) * k
	player.velocity.z += (want.z - player.velocity.z) * k
	player.velocity.y += (target_vy - player.velocity.y) * k
	if under:
		player.velocity.y = minf(player.velocity.y, RISE_CAP)
	if not under and not rise_held:
		player.velocity.y = minf(player.velocity.y, FLOAT_VMAX + PITCH_LIFT)
	if not under:
		var rest_now =  REST_HIGH if rise_held else REST
		player.velocity.y = minf(player.velocity.y, maxf(0.0, (feet_depth - rest_now + CEIL_SLACK) * CEIL_GAIN))
	player._anim_running = run and moving
	player._jump_was_held = rise_held
	player._crouch_was = sink_held
	player._jumping = false
	player._jump_buf = 0.0
	player._coyote = 0.0
	var before =  player.global_position
	var into =  player.velocity
	var snap =  player.floor_snap_length
	player.floor_snap_length = 0.0
	player.move_and_slide()
	player.floor_snap_length = snap
	player._push_rigid_bodies(into)
	player._vy = player.velocity.y
	player._air_top = - INF
	var effort =  moving or rise_held or sink_held
	player._tick_stamina(dt, (FAST_COST if run and moving else (SWIM_COST if effort else 0.0))
		* ArmorKit.drain_mul(player.armor_kg()), effort, false)
	player._update_anim_speeds(dt, player.global_position - before)
	player._anim_sm.swim_under = under
	player._anim_sm.swim_power = power
	player._anim_sm.update(dt, player._anim_speed, false, false, player._vy, false, player._anim_forward, 
		false, player._anim_running, true, player.prone, player._anim_side, false, false)


func hands(dt: float) -> void :
	var ik =  player.avatar.arm_ik
	if ik == null or player.weapon == null:
		return
	var w =  player.weapon
	var fists =  w is FPFists
	var idle_fists =  fists and w.clip == "" and not w.trigger and not (w as FPFists).blocking()
	var free =  player.swimming and ( not w.equipped or idle_fists)
	_hand_k = move_toward(_hand_k, 1.0 if free else 0.0, dt / HAND_TIME)
	var k =  smoothstep(0.0, 1.0, _hand_k)
	if k <= 0.0:
		return
	var keep =  1.0 - k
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
