class_name PlayerSlide
extends RefCounted

const HAND_TIME =  0.14

var player: Player
var _mu =  0.53
var air =  0.0


func _init(owner_player: Player) -> void :
	player = owner_player


func _normal() -> Vector3:
	var n =  player.get_floor_normal()
	var flat =  Vector2(player.velocity.x, player.velocity.z)
	if SlideMotion.level_onto(flat, n).y <= SlideMotion.EDGE_RISE or flat.length_squared() < 0.0001:
		return n
	var out =  Vector3(flat.x, 0.0, flat.y).normalized() * SlideMotion.EDGE_STEP
	for i in range(player.get_slide_collision_count()):
		var c =  player.get_slide_collision(i)
		if c.get_normal().dot(n) < 0.999:
			continue
		var at =  c.get_position()
		var top =  _ray(at + out + Vector3.UP * SlideMotion.EDGE_PROBE, at + out + Vector3.DOWN * SlideMotion.EDGE_PROBE)
		if top.y > n.y + SlideMotion.EDGE_FLAT:
			var under =  _ray(player.global_position, player.global_position + Vector3.DOWN * (Player.FOOT_DROP + SlideMotion.GROUND_PROBE))
			return under if under.y >= cos(SlideMotion.MAX_SLOPE) else Vector3.UP
		return n
	return n


func _ray(from: Vector3, to: Vector3) -> Vector3:
	var q =  PhysicsRayQueryParameters3D.create(from, to, player.collision_mask)
	var exclude =  player.ragdoll.rids().duplicate()
	exclude.append(player.get_rid())
	for i in range(4):
		q.exclude = exclude
		var hit =  player.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return Vector3.UP
		if hit.collider is RigidBody3D:
			exclude.append(hit.rid)
			continue
		return hit.normal
	return Vector3.UP


func ready_to_slide() -> bool:
	if not player.is_on_floor() or player.swimming or not player.swim_ctrl.allows_slide() or player.prone != Player.Prone.NONE or player.flying or player.is_down() or player._slide_rearm > 0.0:
		return false
	var flat =  Vector2(player.velocity.x, player.velocity.z)
	if not SlideMotion.ahead(flat, player.yaw):
		return false
	if flat.length() >= SlideMotion.ENTER_SPEED:
		return true
	var n =  _normal()
	return (SlideMotion.pull(n, SlideMotion.mu_of(player._floor_surface())) > 0.0
		and SlideMotion.downhill_speed(SlideMotion.level_onto(flat, n), n) >= SlideMotion.DOWNHILL_ENTER)


func begin() -> bool:
	if player.avatar == null or player._anim_sm == null or player.zombie or player.mod_block & ModApiExt.BLOCK_SLIDE != 0:
		return false
	player.sliding = true
	air = 0.0
	player._carry_air = false
	player._jump_buf = 0.0
	if player._anim_sm.hard_landing():
		player._anim_sm.end_hard_land()
	if not player.crouching:
		player.crouching = true
		player._set_shape(Player.Shape.CROUCH)
	if player.is_on_floor():
		var n =  _normal()
		player.velocity = SlideMotion.level_onto(Vector2(player.velocity.x, player.velocity.z), n)
		player._tilt_want = SlideMotion.tilt_of(n, player._body_yaw)
	_mu = SlideMotion.mu_of(player._floor_surface())
	return true


func end() -> void :
	player.sliding = false
	player.avatar.slide_pose.steer = 0.0
	air = 0.0
	player._slide_rearm = SlideMotion.REARM
	if player.prone == Player.Prone.NONE:
		player._tilt_want = Vector2.ZERO
	player.floor_max_angle = Player.PRONE_MAX_SLOPE if player._prone_shape else Player.FLOOR_MAX_ANGLE


func net_slide(on: bool) -> void :
	if on == player.sliding:
		return
	if not on:
		end()
		return
	player.sliding = true
	air = 0.0
	player._carry_air = false
	player.crouching = true
	player._set_shape(Player.Shape.CROUCH)


func physics(dt: float) -> bool:
	var focus =  player._cmd.has(NetCmd.FOCUS)
	var crouch_held: bool = player._cmd.focused(NetCmd.CROUCH)
	var jump_held: bool = player._cmd.focused(NetCmd.JUMP)
	player._prone_pressed(focus)
	if player.swimming or player.prone != Player.Prone.NONE:
		end()
		return false
	var grounded =  player.is_on_floor()
	var n =  _normal() if grounded else Vector3.UP
	var along =  SlideMotion.level_onto(Vector2(player.velocity.x, player.velocity.z), n)
	if grounded:
		_mu = SlideMotion.mu_of(player._floor_surface())
		var speed =  along.length()
		var jump =  jump_held and not player._jump_was_held and not player.stamina.locked
		if speed <= SlideMotion.STAND_MAX and ((jump and crouch_held) or ( not crouch_held and player._has_headroom())):
			end()
			return false
		if crouch_held and speed < SlideMotion.END_SPEED and SlideMotion.pull(n, _mu) <= 0.0:
			end()
			return false
	player._crouch_was = crouch_held
	player._jump_was_held = jump_held
	player._jump_buf = 0.0
	player._jumping = false
	player._anim_running = false
	var wish =  Vector3.ZERO
	if focus:
		var m =  player._cmd.move.limit_length(1.0)
		wish = Basis(Vector3.UP, player.yaw) * Vector3(m.x, 0.0, m.y)
	player.avatar.slide_pose.steer = SlideMotion.steer_of(along, wish)
	if grounded:
		air = 0.0
		player.velocity = SlideMotion.step(along, n, wish, _mu, dt) + Vector3.DOWN * SlideMotion.STICK
	else:
		air += dt
		if air > SlideMotion.AIR_T:
			end()
			player._slide_rearm = 0.0
			player._carry_air = true
			return false
		var h =  SlideMotion.air(Vector2(player.velocity.x, player.velocity.z), dt)
		player.velocity.x = h.x
		player.velocity.z = h.y
		player._vy -= Player.G_FALL * dt
		player.velocity.y = player._vy
	player.floor_max_angle = SlideMotion.MAX_SLOPE
	var before =  player.global_position
	var fall_speed =  - player.velocity.y
	var into =  player.velocity
	player.move_and_slide()
	player._push_rigid_bodies(into)
	if grounded:
		var slope_vy =  into.y + SlideMotion.STICK
		player.velocity.y = minf(player.velocity.y, maxf(slope_vy, 0.0))
		var climb =  (player.global_position.y - before.y) - slope_vy * dt
		if climb > SlideMotion.CLIMB_MIN and player.global_position.y > before.y:
			var flat =  Vector2(player.velocity.x, player.velocity.z)
			var s =  flat.length()
			if s > 0.01:
				flat *= SlideMotion.after_climb(s, climb) / s
				player.velocity.x = flat.x
				player.velocity.z = flat.y
			player.avatar.slide_pose.bump(climb)
	player._vy = player.velocity.y
	if player.is_on_floor():
		if not grounded:
			player.audio.landed(fall_speed)
		player._air_top = - INF
		player._tilt_want = SlideMotion.tilt_of(_normal(), player._body_yaw)
	else:
		player._air_top = maxf(player._air_top, player.global_position.y)
	player._tick_stamina(dt, 0.0, true, true)
	player._update_anim_speeds(dt, player.global_position - before)
	player._drive_animation(dt)
	return true


func hands(dt: float) -> void :
	var ik =  player.avatar.arm_ik
	if ik == null or player.weapon == null or player.avatar.slide_pose == null:
		return
	var fists =  player.weapon is FPFists
	var free =  player.trigger_hand() and player.support_hand() and player.weapon.clip == ""\
	and not (fists and ((player.weapon as FPFists).blocking() or player.weapon.trigger))
	var want =  player.avatar.slide_pose.arm_weight() if free else 0.0
	player._slide_hand_k = move_toward(player._slide_hand_k, want, dt / HAND_TIME)
	var k =  smoothstep(0.0, 1.0, player._slide_hand_k)
	if k <= 0.0:
		return
	if not fists:
		ik.arm_weights[1] *= 1.0 - k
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
