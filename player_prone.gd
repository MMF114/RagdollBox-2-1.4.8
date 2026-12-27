class_name PlayerProne
extends RefCounted





const PITCH_DOWN =  deg_to_rad(-25.0)
const PITCH_UP =  deg_to_rad(30.0)

const FALL_T =  0.25



const SHIFTS =  [0.0, -0.15, -0.3, -0.45, -0.6, 0.15]
const UPRIGHT_LIFT =  0.25

var player: Player
var _t =  0.0

var _travel =  Vector3.ZERO
var _shift_rate =  Vector3.ZERO
var _crouch_end =  false

var pending_shift =  Vector3.ZERO

var cut: float = INF
var air: float = 0.0
var view_from =  0.0


func _init(owner_player: Player) -> void :
	player = owner_player



func key_pressed(focus: bool) -> bool:
	var held =  focus and player._cmd.has(NetCmd.PRONE)
	var pressed =  held and not player._prone_key_was
	player._prone_key_was = held
	if player._cmd.has(NetCmd.PRONE_TAP):
		pressed = pressed or focus
	return pressed







func begin() -> bool:
	if player.avatar.anim == null or not player.avatar.anim.has_animation("prone_down") or player.mod_block & ModApiExt.BLOCK_PRONE != 0:
		return false
	var clip =  "prone_down"
	var hips =  player._hips_stand
	if player._hips_idx >= 0:
		hips = player.avatar.skeleton.get_bone_pose_position(player._hips_idx).y
	var end_t =  player._anim_sm.settle_time(clip)
	var entry =  minf(player._anim_sm.time_at_hips(clip, hips), end_t)
	var switch_t =  clampf(player._anim_sm.time_at_hips(clip, Player.PRONE_SHAPE_HIPS), entry, end_t)
	var travel0 =  player._anim_sm.travel_at(clip, entry)
	var yb =  Basis(Vector3.UP, player.yaw + PI)
	var fwd =  yb * Vector3.BACK
	var to_switch =  yb * (player._anim_sm.travel_at(clip, switch_t) - travel0)
	var to_end =  yb * (player._anim_sm.travel_at(clip, end_t) - travel0)
	var steep =  false
	for s in SHIFTS:
		var shift: Vector3 = fwd * float(s)
		if not shift.is_zero_approx() and not upright_fits(player.global_position + shift, true):
			continue
		var end_origin =  player.global_position + shift + to_end
		var g =  ground_under(end_origin, player.yaw)
		if not g.hit:
			continue
		var tilt: Vector2 = g.tilt
		if Player.too_steep(tilt):
			steep = true
			continue
		end_origin.y = float(g.y) + Player.FOOT_DROP
		var mid_origin =  player.global_position + shift + to_switch
		mid_origin.y = lerpf(player.global_position.y, end_origin.y, 0.5)
		if not fits(end_origin, player.yaw, tilt) or not fits(mid_origin, player.yaw, tilt):
			continue
		player.prone = Player.Prone.DOWN
		player.crouching = false
		player._ground_tilt = tilt

		player._set_shape(Player.Shape.CROUCH)
		player._body_yaw = player.yaw
		_travel = travel0
		pending_shift = shift


		_shift_rate = shift / maxf(0.1, switch_t - entry)
		air = 0.0
		cut = INF
		_t = entry
		view_from = amount()
		player._anim_sm.start_prone(clip, entry)
		return true
	player._show_hint("坡度过大，无法趴下" if steep else "此处无法趴下")
	return false





func begin_up(to_crouch: bool) -> bool:
	if player.avatar.anim == null or not player.avatar.anim.has_animation("prone_up"):
		return false
	if not player.can_stand():
		player._show_hint("无法站立")
		return false
	var clip =  "prone_up"
	var yb =  Basis(Vector3.UP, player._body_yaw + PI)
	var end =  player.global_position + yb * player._anim_sm.travel_at(clip, player._anim_sm.settle_time(clip))
	var feet =  end + Vector3.DOWN * Player.FOOT_DROP
	var ground: Variant = player._ground_ray(feet + Vector3.UP * Player.PRONE_PROBE_UP, feet + Vector3.DOWN * Player.PRONE_PROBE_DOWN)
	if ground != null:
		end.y = (ground as Vector3).y + Player.FOOT_DROP
	if not upright_fits(player.global_position, true) or not upright_fits(end, true):
		player._show_hint("此处无法站起")
		return false
	_crouch_end = to_crouch or not upright_fits(end, false)



	cut = player._hips_crouch if _crouch_end else INF
	player.prone = Player.Prone.UP
	_travel = Vector3.ZERO
	pending_shift = Vector3.ZERO
	_t = 0.0
	view_from = 0.0
	player._anim_sm.start_prone(clip, 0.0)
	return true


func end_up() -> void :
	player.prone = Player.Prone.NONE
	player.crouching = _crouch_end
	player._set_shape(Player.Shape.CROUCH if player.crouching else Player.Shape.STAND)
	player._tilt_want = Vector2.ZERO
	cut = INF




func interrupt() -> void :
	player.prone = Player.Prone.NONE
	player.crouching = not upright_fits(player.global_position, false)
	player._set_shape(Player.Shape.CROUCH if player.crouching else Player.Shape.STAND)
	player._tilt_want = Vector2.ZERO
	cut = INF



func reset_stance() -> void :
	player.prone = Player.Prone.NONE
	player.sliding = false
	player.slide_ctrl.air = 0.0
	player._carry_air = false
	if player._anim_sm != null:
		player._anim_sm.end_hard_land()
	player.crouching = false
	player._set_shape(Player.Shape.STAND)
	player._tilt = Vector2.ZERO
	player._tilt_want = Vector2.ZERO
	player._ground_tilt = Vector2.ZERO
	pending_shift = Vector3.ZERO
	cut = INF
	if player.avatar != null and player.avatar.head_look != null:
		player.avatar.head_look.anchor = 0.0
	player._set_slide_twist(0.0)





func physics(dt: float) -> void :
	var focus =  player._cmd.has(NetCmd.FOCUS)
	var key =  key_pressed(focus)
	var jump_held: bool = player._cmd.focused(NetCmd.JUMP)
	var jump_pressed =  jump_held and not player._jump_was_held
	player._jump_was_held = jump_held
	var crouch_held: bool = player._cmd.focused(NetCmd.CROUCH)
	var crouch_pressed =  crouch_held and not player._crouch_was
	player._crouch_was = crouch_held
	player._anim_running = false
	player._jumping = false
	player._jump_buf = 0.0

	match player.prone:
		Player.Prone.DOWN, Player.Prone.UP:
			var clip =  "prone_down" if player.prone == Player.Prone.DOWN else "prone_up"
			_t += dt
			var t =  _t
			var tr =  player._anim_sm.travel_at(clip, t)
			var move =  Basis(Vector3.UP, player._body_yaw + PI) * (tr - _travel) / dt
			_travel = tr
			if not pending_shift.is_zero_approx():
				var s =  _shift_rate * dt
				if s.length() >= pending_shift.length():
					s = pending_shift
				pending_shift -= s
				move += s / dt
			player.velocity.x = move.x
			player.velocity.z = move.z
			var hips =  player._anim_sm.hips_y_at(clip, t)
			if player.prone == Player.Prone.DOWN:
				if not player._prone_shape and hips <= Player.PRONE_SHAPE_HIPS:
					player._set_shape(Player.Shape.PRONE)
				if t >= player._anim_sm.settle_time(clip):
					if not player._prone_shape:
						player._set_shape(Player.Shape.PRONE)
					player.prone = Player.Prone.LYING
			else:
				if player._prone_shape and hips >= Player.PRONE_SHAPE_HIPS:
					player._set_shape(Player.Shape.CROUCH)
				if hips >= cut or t >= player._anim_sm.settle_time(clip):
					end_up()
		Player.Prone.LYING:
			if (key or jump_pressed or crouch_pressed) and begin_up(crouch_held):
				player.velocity.x = 0.0
				player.velocity.z = 0.0
			else:
				var input =  player._cmd.move if focus else Vector2.ZERO
				if input.length_squared() > 1.0:
					input = input.normalized()
				var along =  Player.SPEED_PRONE if input.y < 0.0 else Player.SPEED_PRONE_BACK
				var wish =  Basis(Vector3.UP, player._body_yaw)\
				* Vector3(input.x * Player.SPEED_PRONE_SIDE, 0.0, input.y * along)
				wish *= player.crawl_mul() * ArmorKit.speed_mul(player.armor_kg())\
				* player.motion("prone", Player.SPEED_PRONE) / Player.SPEED_PRONE
				var k =  1.0 - exp( - dt / player.motion("accel", Player.TAU_GROUND))
				player.velocity.x += (wish.x - player.velocity.x) * k
				player.velocity.z += (wish.z - player.velocity.z) * k
				var held =  player.grab.restrain(Vector3(player.velocity.x, 0.0, player.velocity.z))
				player.velocity.x = held.x
				player.velocity.z = held.z



				var flat =  Vector3(player.velocity.x, 0.0, player.velocity.z)
				if flat.length() > 0.01:
					var ahead =  player.global_position + flat * dt + flat.normalized() * Player.PRONE_EDGE_LOOK
					var ahead_g =  ground_under(ahead, player._body_yaw)
					if not ahead_g.hit or Player.too_steep(ahead_g.tilt):
						player.velocity.x = 0.0
						player.velocity.z = 0.0

	player._vy -= Player.G_FALL * dt
	player.velocity.y = player._vy
	if player._prone_shape:
		player._shape.transform = xform(player._body_yaw, player._ground_tilt, Player.PRONE_RADIUS, 0.0)
	var before =  player.global_position
	var into =  player.velocity
	player.move_and_slide()
	player._push_rigid_bodies(into)
	player._tick_stamina(dt, 0.0, Vector2(player.velocity.x, player.velocity.z).length() > 0.3, true)
	player._vy = player.velocity.y
	if player.is_on_floor() and player._vy < 0.0:
		player._vy = Player.GROUND_STICK



	var middle =  update_tilt_want()
	if player.prone != Player.Prone.NONE:
		if player.is_on_floor() and middle:
			air = 0.0
		else:
			air += dt
			if air >= FALL_T:
				interrupt()
	player._update_anim_speeds(dt, player.global_position - before)
	player._drive_animation(dt)




func crawl_speed(forward: bool) -> float:
	var clip =  "prone_crawl" if forward else "prone_crawl_back"
	if player.avatar.anim == null or not player.avatar.anim.has_animation(clip):
		return 0.4
	return float(player.avatar.anim.get_animation(clip).get_meta("root_speed", 0.4))




func amount() -> float:
	if player.avatar == null or player.avatar.skeleton == null or player._hips_idx < 0:
		return 1.0 if player.prone != Player.Prone.NONE else 0.0
	var y =  player.avatar.skeleton.get_bone_pose_position(player._hips_idx).y
	return clampf((player._hips_stand - y) / maxf(0.01, player._hips_stand - player._hips_prone), 0.0, 1.0)




func update_tilt_want() -> bool:
	if player.prone == Player.Prone.NONE:
		player._tilt_want = Vector2.ZERO
		return true
	var g =  ground_under(player.global_position, player._body_yaw)
	if not g.hit:
		return false
	player._ground_tilt = Player._clamp_tilt(g.tilt)
	player._tilt_want = player._ground_tilt * amount()
	return true








func ground_under(origin: Vector3, body_yaw: float) -> Dictionary:
	var feet =  origin + Vector3.DOWN * Player.FOOT_DROP
	var yb =  Basis(Vector3.UP, body_yaw + PI)
	var c =  Player.PRONE_CENTER_Z
	var points =  [
		Vector3(0.0, 0.0, c), 
		Vector3(0.0, 0.0, c + Player.PRONE_PROBE_REACH), 
		Vector3(0.0, 0.0, c - Player.PRONE_PROBE_REACH), 
		Vector3(Player.PRONE_PROBE_SIDE, 0.0, Player.PRONE_PROBE_SIDE_Z), 
		Vector3( - Player.PRONE_PROBE_SIDE, 0.0, Player.PRONE_PROBE_SIDE_Z), 
	]
	var h: Array[float] = []
	for p in points:
		var at: Vector3 = feet + yb * (p as Vector3)
		var hit: Variant = player._ground_ray(at + Vector3.UP * Player.PRONE_PROBE_UP, at + Vector3.DOWN * Player.PRONE_PROBE_DOWN)
		h.append(NAN if hit == null else (hit as Vector3).y - feet.y)
	if is_nan(h[0]):
		return {"hit": false, "tilt": Vector2.ZERO, "y": feet.y}
	for i in range(1, h.size()):
		if is_nan(h[i]):
			h[i] = h[0]
	var pitch_a =  atan2(h[1] - h[2], Player.PRONE_PROBE_REACH * 2.0)
	var roll_a =  atan2(h[3] - h[4], Player.PRONE_PROBE_SIDE * 2.0)
	return {"hit": true, "tilt": Vector2(pitch_a, roll_a), "y": feet.y + h[0]}





func xform(body_yaw: float, tilt: Vector2, radius: float, lift: float) -> Transform3D:
	var yb =  Basis(Vector3.UP, body_yaw + PI)
	var tb =  Player._tilt_basis(tilt)
	var pivot =  Vector3(0.0, 0.0, Player.PRONE_CENTER_Z)
	var centre =  Vector3(0.0, - Player.FOOT_DROP, 0.0) + yb * (pivot + tb * Vector3(0.0, radius + lift, 0.0))

	return Transform3D(yb * tb * Basis(Vector3.RIGHT, PI * 0.5), centre)



func fits(origin: Vector3, body_yaw: float, tilt: Vector2) -> bool:
	var probe =  CapsuleShape3D.new()
	probe.radius = Player.PRONE_TEST_RADIUS
	probe.height = Player.PRONE_LENGTH - 2.0 * (Player.PRONE_RADIUS - Player.PRONE_TEST_RADIUS)
	var xf =  xform(body_yaw, tilt, Player.PRONE_TEST_RADIUS, Player.PRONE_TEST_LIFT)
	return player._clear(probe, Transform3D(xf.basis, origin + xf.origin))





func upright_fits(origin: Vector3, crouched: bool) -> bool:
	var probe =  CapsuleShape3D.new()
	probe.radius = Player.RADIUS
	probe.height = (Player.CROUCH_HALF if crouched else Player.STAND_HALF) * 2.0 + Player.RADIUS * 2.0 - UPRIGHT_LIFT
	var y =  - Player.FOOT_DROP + UPRIGHT_LIFT + probe.height * 0.5
	return player._clear(probe, Transform3D(Basis.IDENTITY, origin + Vector3(0.0, y, 0.0)))








func _turn(from: float, to: float) -> float:
	if fits_facing(to) or not fits_facing(from):
		return to
	var lo =  0.0
	var hi =  1.0
	for i in range(5):
		var mid =  (lo + hi) * 0.5
		if fits_facing(lerpf(from, to, mid)):
			lo = mid
		else:
			hi = mid
	return lerpf(from, to, lo)


func fits_facing(body_yaw: float) -> bool:
	var g =  ground_under(player.global_position, body_yaw)
	var tilt =  Player._clamp_tilt(g.tilt) if g.hit else player._ground_tilt
	return fits(player.global_position, body_yaw, tilt)



func view(dt: float) -> void :
	if player._prone_shape:
		player._set_slide_twist(0.0)
		if not is_equal_approx(player.yaw, player._body_yaw):
			player._body_yaw = _turn(player._body_yaw, player.yaw)
			player.yaw = player._body_yaw
	elif player.dance.active():
		player._set_slide_twist(0.0)
		player._body_yaw = player.dance.yaw
	else:
		player._body_yaw = player._slide_facing(dt)
	player._tilt = player._tilt.lerp(player._tilt_want, 1.0 - exp( - dt / Player.PRONE_TILT_TAU))
	var k =  amount() if player.prone != Player.Prone.NONE else 0.0
	var kv =  k
	if player.prone == Player.Prone.DOWN and view_from > 0.0:
		kv = clampf((k - view_from) / maxf(1.0 - view_from, 0.01), 0.0, 1.0)
	if kv > 0.0:
		var lo =  lerpf( - Player.PITCH_LIMIT, player._tilt.x + PITCH_DOWN, kv)
		var hi =  lerpf(Player.PITCH_LIMIT, player._tilt.x + PITCH_UP, kv)
		player.pitch = clampf(player.pitch, lo, hi)
	if player.avatar.head_look != null:
		player.avatar.head_look.anchor = move_toward(player.avatar.head_look.anchor, k, dt * 4.0)
