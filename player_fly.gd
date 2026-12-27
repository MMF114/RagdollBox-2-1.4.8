class_name PlayerFly
extends RefCounted

var player: Player
var _run_was =  false
var _tap =  INF
var _boost =  false


func _init(owner_player: Player) -> void :
	player = owner_player


func request_fly() -> void :
	player._fly_pending = true


func toggle() -> void :
	if not player.flying and player.level_bits & Cheats.FLY == 0:
		if player.role == Player.Role.LOCAL:
			player._show_hint("无权限")
		return
	set_flying( not player.flying)


func from_ragdoll() -> void :
	if player.net_body():
		return
	if player.ragdoll_ctrl.taking_off():
		player.ragdoll_ctrl.cancel_takeoff()
	elif player.level_bits & Cheats.FLY == 0:
		if player.role == Player.Role.LOCAL:
			player._show_hint("无权限")
	elif player.is_down_awake():
		player.ragdoll_ctrl.request_takeoff(player.yaw + PI)


func boost_k() -> float:
	if not player.flying:
		return 0.0
	return clampf((player.velocity.length() - Player.FLY_RUN) / (Player.FLY_BOOST - Player.FLY_RUN), 0.0, 1.0)


func taking_off() -> bool:
	if player.net_body():
		return player._net_down and player._net_rising
	return player.ragdoll_ctrl != null and player.ragdoll_ctrl.taking_off()


func can_take_off() -> bool:
	return player.level_bits & Cheats.FLY != 0 and player.is_down_awake() and not taking_off()


func set_flying(on: bool) -> void :
	if player.flying == on:
		return
	player.flying = on
	_run_was = false
	_tap = INF
	_boost = false
	if on:
		player.velocity = Vector3.ZERO
		player._vy = 0.0
		player._carry_air = false
		if player.sliding:
			player._end_slide()
		if player.crouching:
			player._update_crouch(false)
	player._air_top = player.global_position.y
	player._jump_buf = 0.0
	player._coyote = 0.0
	player._jumping = false
	if player.role == Player.Role.LOCAL:
		TouchInput.crouch = false
		TouchInput.fly_down = false
		player._show_hint("飞行模式开启" if on else "飞行模式关闭", HintIcon.Icon.ON if on else HintIcon.Icon.OFF)


func physics(dt: float) -> void :
	if player.crouching:
		player._update_crouch(false)
	if player._anim_sm.hard_landing():
		player._anim_sm.end_hard_land()
	var rise_held: bool = player._cmd.focused(NetCmd.JUMP)
	var sink_held: bool = player._cmd.focused(NetCmd.CROUCH)
	var rise =  (1.0 if rise_held else 0.0) - (1.0 if sink_held else 0.0)
	var view =  Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0))
	var dir =  - view.z * - player._cmd.move.y + view.x * player._cmd.move.x + Vector3.UP * rise
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	var run: bool = player._cmd.focused(NetCmd.RUN)
	if run and not _run_was:
		_boost = _tap <= Player.FLY_DOUBLE_TAP
		_tap = 0.0
	_run_was = run
	_tap += dt
	_boost = _boost and run
	var want =  dir * (Player.FLY_BOOST if _boost else (Player.FLY_RUN if run else Player.FLY_SPEED))
	var k =  1.0 - exp( - dt / (Player.FLY_IN if dir.length_squared() > 1e-06 else Player.FLY_GLIDE))
	player.velocity += (want - player.velocity) * k
	player._anim_running = run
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
	var flat =  Vector2(player.velocity.x, player.velocity.z).length()
	player._tick_stamina(dt, 0.0, flat > 0.3, false)
	player._update_anim_speeds(dt, player.global_position - before)
	player._anim_sm.update(dt, player._anim_speed, true, false, player._vy, false, player._anim_forward, player.injured, run, false, player.prone, player._anim_side, 
		true)
