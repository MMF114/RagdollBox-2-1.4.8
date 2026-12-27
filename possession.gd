class_name Possession
extends Node

enum View{THIRD, FIRST, CAM}

const RANGE =  200.0
const ORBIT_BACK =  2.8
const DRIVE_BACK =  2.2
const SHOULDER =  0.45
const DOWN_LIFT =  0.6
const STAND_PIVOT =  1.55
const CROUCH_PIVOT =  1.05
const PRONE_PIVOT =  0.55
const PIVOT_TAU =  0.04
const ARM_TAU =  0.12
const LOOK_TAU =  0.06
const WALL_GAP =  0.2
const ORBIT_PITCH =  -0.3

static var current: Possession

var player: Player
var player_hud: CanvasLayer
var npc: Npc
var view =  View.THIRD
var driving =  false
var yaw =  0.0
var pitch =  0.0
var cam: Camera3D

var _on =  false
var _bodycam: Bodycam
var _hud: WeaponHUD
var _fainted =  false
var _pivot =  Vector3.INF
var _side =  0.0
var _back =  ORBIT_BACK
var _look =  Basis.IDENTITY
var _look_set =  false
var _hid_head =  false
var _look_bank =  Vector2.ZERO


static func live() -> bool:
	return current != null and is_instance_valid(current) and current._on


static func allowed() -> bool:
	return GameSettings.possess and not Net.active()


func _ready() -> void :
	current = self
	process_priority = 40
	cam = Camera3D.new()
	cam.name = "PossessCamera"
	cam.current = false
	add_child(cam)


func _exit_tree() -> void :
	if current == self:
		current = null


func _can_begin() -> bool:
	return allowed() and player != null and player.has_focus() and not player.is_dead()\
	and player.view_camera().current and not get_tree().paused


func _pick() -> Npc:
	var c =  player.view_camera()
	var from =  c.global_position
	var q =  PhysicsRayQueryParameters3D.create(from, from - c.global_basis.z * RANGE)
	q.exclude = player.self_rids()
	var hit =  player.get_world_3d().direct_space_state.intersect_ray(q)
	var part =  hit.get("collider") as DollPart
	if part == null or part.ragdoll == null:
		return null
	return part.ragdoll.get_parent() as Npc


func _alive() -> bool:
	return is_instance_valid(npc) and npc.is_inside_tree()


func begin(target: Npc) -> void :
	_on = true
	npc = target
	view = View.THIRD
	driving = false
	_fainted = false
	_pivot = Vector3.INF
	_side = 0.0
	_back = ORBIT_BACK
	_look_set = false
	_hid_head = false
	_look_bank = Vector2.ZERO
	TouchInput.take_look()
	yaw = player.yaw
	pitch = ORBIT_PITCH
	if player.weapon != null:
		player.weapon.trigger = false
		player.weapon.ads = false
	player.input_enabled = false
	var pc =  player.camera
	cam.near = pc.near
	cam.far = pc.far
	cam.cull_mask = pc.cull_mask
	cam.attributes = pc.attributes
	cam.environment = pc.environment
	cam.fov = GameSettings.view_fov()
	npc.hands.view_cam = cam
	_place(0.0)
	cam.current = true


func end() -> void :
	if not _on:
		return
	_on = false
	_stop_drive()
	if is_instance_valid(npc):
		npc.avatar.set_fp_hidden(false)
		if npc.hands != null:
			npc.hands.view_cam = null
			npc.hands.bodycam = null
	npc = null
	if _bodycam != null:
		_bodycam.mount = Bodycam.Mount.OFF
		_bodycam._show_ui()
		_bodycam.queue_free()
		_bodycam = null
	cam.current = false
	if is_instance_valid(player):
		player.input_enabled = true
		player.camera.current = true
		if _fainted and not player.is_dead() and player.ragdoll_ctrl.unconscious():
			player.ragdoll_ctrl.end_knock_out()
		if player_hud != null:
			player_hud.visible = true
	_fainted = false


func cycle() -> void :
	match view:
		View.THIRD:
			view = View.FIRST
		View.FIRST:
			view = View.CAM
			_ensure_bodycam()
			_bodycam.mount = Bodycam.first_mount()
		View.CAM:
			_bodycam.cycle()
			if _bodycam.mount == Bodycam.Mount.OFF:
				view = View.THIRD


func _ensure_bodycam() -> void :
	if _bodycam != null:
		return
	_bodycam = Bodycam.new()
	_bodycam.name = "NpcBodycam"
	_bodycam.primary = false
	_bodycam.player = npc.hands
	_bodycam.view = cam
	add_child(_bodycam)
	npc.hands.bodycam = _bodycam


func _toggle_drive() -> void :
	if driving:
		_stop_drive()
		return
	if npc.bleeding.dead:
		return
	if view != View.THIRD:
		var e =  cam.global_basis.get_euler()
		pitch = clampf(e.x, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
		yaw = e.y
	driving = true
	var p =  npc.take_pilot()
	p.yaw = yaw
	p.pitch = pitch
	p.instant = view != View.THIRD
	_hud = WeaponHUD.new()
	_hud.name = "PossessHUD"
	_hud.player = npc.hands
	add_child(_hud)
	if not player.is_dead():
		_fainted = true
		_hold_faint()


func _stop_drive() -> void :
	if not driving:
		return
	driving = false
	if is_instance_valid(npc):
		npc.drop_pilot()
	if _hud != null:
		_hud.queue_free()
		_hud = null


func _hold_faint() -> void :
	if _fainted and not player.is_dead() and not player.ragdoll_ctrl.unconscious():
		player.ragdoll_ctrl.knock_out(INF)


func _focused() -> bool:
	return player._mouse_captured and not get_tree().paused


func _unhandled_input(event: InputEvent) -> void :
	if TouchInput.active and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if _on and not _alive():
		end()
	if not _on:
		if Keys.pressed(event, "possess") and not (event is InputEventKey) and _can_begin():
			var target =  _pick()
			if target != null:
				begin(target)
				get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		if _focused():
			var mm =  event as InputEventMouseMotion
			var sens =  player.mouse_sensitivity * GameSettings.sensitivity * _look_k()
			yaw = wrapf(yaw - mm.relative.x * sens, - PI, PI)
			pitch = clampf(pitch - mm.relative.y * sens, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
			_steer_pilot()
			get_viewport().set_input_as_handled()
		return
	var mb =  event as InputEventMouseButton
	if mb == null:
		return
	if not player._mouse_captured:
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			player.set_mouse_captured(true)
			get_viewport().set_input_as_handled()
		return
	if _button(event):
		get_viewport().set_input_as_handled()


func _button(event: InputEvent) -> bool:
	if Keys.matches(event, "possess"):
		if event.is_pressed():
			end()
		return true
	if not driving:
		return false
	if Keys.matches(event, "fire"):
		_press(0, event.is_pressed())
	elif Keys.matches(event, "aim"):
		_press(1, event.is_pressed())
	elif Keys.matches(event, "use") and _use_choke(event.is_pressed()):
		pass
	elif Keys.matches(event, "next"):
		if event.is_pressed():
			_cycle_slot(1)
	elif Keys.matches(event, "prev"):
		if event.is_pressed():
			_cycle_slot(-1)
	else:
		return false
	return true


func _unhandled_key_input(event: InputEvent) -> void :
	if _on and not _alive():
		end()
	if not _on:
		if Keys.pressed(event, "possess") and _can_begin():
			var target =  _pick()
			if target != null:
				begin(target)
				get_viewport().set_input_as_handled()
		return
	var k =  event as InputEventKey
	if k == null or k.echo:
		return
	var on =  _focused()
	if on and _button(event):
		get_viewport().set_input_as_handled()
		return
	if not k.pressed:
		return
	if Keys.matches(event, "camera"):
		cycle()
	elif Keys.matches(event, "use"):
		if on and not _use_aimed():
			_toggle_drive()
	elif Keys.matches(event, "launch"):
		if on and driving:
			var hit =  use_aim()
			if not hit.is_empty() and hit.collider is Door:
				npc.hands.door_hand.lock(npc.hands, hit.collider as Door)
	elif Keys.matches(event, "knock_down"):
		if on and driving and not npc.is_down() and not ChokeHold.busy(npc):
			npc.controller.knock_down()
	elif Keys.matches(event, "knock_out"):
		if on and driving and not npc.is_down() and not ChokeHold.busy(npc):
			npc.controller.knock_out(Player.KNOCK_OUT_TIME)
	elif Keys.matches(event, "fly") or Keys.matches(event, "freecam"):
		pass
	elif Keys.matches(event, "jump"):
		if on and driving:
			_jump()
	elif Keys.matches(event, "prone"):
		if on and driving:
			_prone()
	elif Keys.matches(event, "reload"):
		if on and driving:
			npc.hands.reload_weapon()
	elif Keys.matches(event, "inspect"):
		if on and driving:
			npc.hands.inspect_weapon()
	elif Keys.matches(event, "shove"):
		if on and driving:
			npc.hands.try_shove()
	else:
		var slot =  Keys.action_of(event, "slot")
		if on and driving and slot >= 0:
			_slot(slot + 1)
		else:
			return
	get_viewport().set_input_as_handled()


func _jump() -> void :
	if npc.pilot == null:
		return
	if npc.is_down():
		npc.controller.roll(_ahead() * Player.ROLL_SPEED + Vector3.UP * Player.ROLL_LIFT, Player.ROLL_COOLDOWN)
	else:
		npc.pilot.jump()


func _prone() -> void :
	if npc.pilot == null:
		return
	if npc.is_down():
		npc.controller.request_prone(_ahead())
	else:
		npc.pilot.prone_asked = true


func touch_begin() -> void :
	if _on or not _can_begin():
		return
	var target =  _pick()
	if target != null:
		begin(target)


func touch_button(id: StringName, on: bool) -> bool:
	if not _on:
		return false
	if not _alive():
		end()
		return false
	var live =  driving and _focused()
	match id:
		&"possess":
			if on:
				end()
		&"bodycam":
			if on:
				cycle()
		&"fly", &"freecam", &"freecam_switch", &"drop", &"drag_far", &"drag_near":
			pass
		&"grab":
			if driving and _use_choke(on and _focused()):
				pass
			elif on and _focused() and not _use_aimed():
				_toggle_drive()
		&"fire":
			if driving:
				_press(0, on and _focused())
		&"ads":
			if driving:
				_press(1, on and _focused())
		&"reload":
			if on and live:
				npc.hands.reload_weapon()
		&"inspect":
			if on and live:
				npc.hands.inspect_weapon()
		&"shove":
			if on and live:
				npc.hands.try_shove()
		&"jump":
			if on and live:
				_jump()
		&"prone":
			if on and live:
				_prone()
		&"knock_down":
			if on and live:
				if npc.is_down():
					npc.controller.request_getup()
				elif not ChokeHold.busy(npc):
					npc.controller.knock_down()
		&"knock_out":
			if on and live and not npc.is_down() and not ChokeHold.busy(npc):
				npc.controller.knock_out(Player.KNOCK_OUT_TIME)
		&"door_lock":
			if on and live:
				var hit =  use_aim()
				if not hit.is_empty() and hit.collider is Door:
					npc.hands.door_hand.lock(npc.hands, hit.collider as Door)
		_:
			return false
	return true


func touch_slot(i: int) -> bool:
	if not _on:
		return false
	if driving and _focused() and _alive() and i >= 0 and i < npc.hands.weapons.size():
		_draw_index(i)
	return true


func _touch_look(dt: float) -> void :
	_look_bank += TouchInput.take_look()
	if not _focused() or _look_bank.is_zero_approx():
		_look_bank = Vector2.ZERO
		return
	var step =  _look_bank * (1.0 - exp( - dt / Player.LOOK_SMOOTH_TAU))
	_look_bank -= step
	var sens =  TouchControls.LOOK_RAD_PER_PX * GameSettings.touch_sensitivity * _look_k()
	yaw = wrapf(yaw - step.x * sens, - PI, PI)
	pitch = clampf(pitch - step.y * sens, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	_steer_pilot()


func _pad_look(dt: float) -> void :
	if not Gamepad.active or not _focused():
		return
	var d =  Gamepad.turn(dt) * _look_k()
	if d.is_zero_approx():
		return
	yaw = wrapf(yaw - d.x, - PI, PI)
	pitch = clampf(pitch - d.y, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	_steer_pilot()


func use_aim() -> Dictionary:
	if not driving or npc == null or not is_instance_valid(npc) or npc.hands == null or npc.hands.is_down():
		return {}
	var eye =  npc.avatar.eye_position()
	var from =  cam.global_position
	var q =  PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * (from.distance_to(eye) + PlayerGrab.REACH))
	var exclude =  npc.ragdoll.rids().duplicate()
	exclude.append_array(player.self_rids())
	q.exclude = exclude
	var hit =  npc.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.position as Vector3).distance_to(eye) > PlayerGrab.REACH:
		return {}
	return hit


func focused() -> bool:
	return _focused()


func _use_aimed() -> bool:
	var hit =  use_aim()
	if hit.is_empty() or not PlayerGrab.usable(hit.collider):
		return false
	var c: Object = hit.collider
	var at: Vector3 = hit.position
	if c is Door:
		npc.hands.door_hand.use(npc.hands, c as Door)
		return true
	var wait =  npc.hands.reach.begin(npc.hands, at)
	if wait > 0.0:
		get_tree().create_timer(wait, false, true).timeout.connect(_use_late.bind(c, at, npc))
	else:
		_use_on(c, at, npc)
	return true


func _use_late(c: Object, at: Vector3, by: Npc) -> void :
	if not is_instance_valid(c) or not is_instance_valid(by) or by.hands == null or by.hands.is_down():
		return
	_use_on(c, at, by)


static func _use_on(c: Object, at: Vector3, by: Npc) -> void :
	Achievements.used(by, c as Node)
	if c.has_method("use_at"):
		c.call("use_at", by, at)
	else:
		c.call("use", by)


func _look_k() -> float:
	if driving and npc.hands.weapon != null and npc.hands.weapon.equipped:
		return npc.hands.weapon.look_sensitivity()
	return 1.0


func _ahead() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD


func _use_choke(on: bool) -> bool:
	var h =  npc.hands
	if h == null:
		return false
	if not on:
		if not ChokeHold.choking(npc):
			return false
		ChokeHold.ungrab(h)
		return true
	if ChokeHold.busy(npc):
		return true
	var hit =  use_aim()
	return not hit.is_empty() and ChokeHold.grab(h, hit.collider)


func _press(button: int, on: bool) -> void :
	if on and button == 0 and npc.is_down():
		npc.controller.request_getup()
		return
	var h =  npc.hands
	if h == null or h.weapons.is_empty() or h.is_down():
		return
	if on and button == 0 and h.held() == null and h.want_slot < 0:
		h.draw(maxi(0, h.weapons.find(h.weapon)))
		return
	var w =  h.weapon
	if w == null:
		return
	if button == 0:
		w.trigger = on
	else:
		w.ads = on


func _slot(key: int) -> void :
	var i =  npc.hands.weapon_keys.find(key)
	if i >= 0:
		_draw_index(i)


func _draw_index(i: int) -> void :
	var h =  npc.hands
	if h.want_slot == i and h.held() == h.weapons[i]:
		h.holster()
	else:
		h.draw(i)


func _cycle_slot(step: int) -> void :
	var h =  npc.hands
	var n =  h.weapons.size()
	if n < 2:
		return
	var from =  h.want_slot if h.want_slot >= 0 else h.weapons.find(h.weapon)
	h.draw(posmod(from + step, n))


func _steer_pilot() -> void :
	if not driving or npc.pilot == null:
		return
	npc.pilot.yaw = yaw
	npc.pilot.instant = view != View.THIRD
	if view != View.THIRD:
		npc.pilot.aim_at = Vector3.INF
		npc.pilot.pitch = pitch


func _process(dt: float) -> void :
	if not _on:
		return
	if not _alive() or not is_instance_valid(player)\
	or not allowed() or player.is_dead():
		end()
		return
	if driving and npc.bleeding.dead:
		_stop_drive()
	_hold_faint()
	if player_hud != null:
		player_hud.visible = false
	if TouchInput.active:
		_touch_look(dt)
	_pad_look(dt)
	if driving:
		_feed()
	_place(dt)
	_hide_head()


func _feed() -> void :
	var p =  npc.pilot
	if p == null:
		return
	if not _focused():
		p.clear()
		_press(0, false)
		_press(1, false)
	else:
		var x =  0.0
		var z =  0.0
		if Keys.held("forward"):
			z -= 1.0
		if Keys.held("back"):
			z += 1.0
		if Keys.held("left"):
			x -= 1.0
		if Keys.held("right"):
			x += 1.0
		x += TouchInput.move.x
		z -= TouchInput.move.y
		p.move = Vector2(x, z)
		p.run = Keys.held("sprint") or TouchInput.run
		p.crouch = Keys.held("crouch") or TouchInput.crouch
		p.rise = Keys.held("jump") or TouchInput.jump
	_steer_pilot()


func _place(dt: float) -> void :
	if view == View.THIRD or not _has_head():
		_place_orbit(dt)
	else:
		_place_eye(dt)


func _has_head() -> bool:
	var limbs =  npc.ragdoll.limbs
	return limbs == null or limbs.head_ok()


func _place_orbit(dt: float) -> void :
	var want: Vector3
	if npc._upright():
		var h =  STAND_PIVOT
		if npc.is_prone():
			h = PRONE_PIVOT
		elif npc.posture == Npc.Posture.CROUCH or npc.posture == Npc.Posture.SQUAT or npc.posture == Npc.Posture.SLIDE or npc.posture == Npc.Posture.HIDE:
			h = CROUCH_PIVOT
		want = npc.avatar.global_position + Vector3.UP * h
	else:
		want = npc.ragdoll.part_position("chestU") + Vector3.UP * DOWN_LIFT
	if _pivot == Vector3.INF or dt <= 0.0:
		_pivot = want
	else:
		_pivot = _pivot.lerp(want, 1.0 - exp( - dt / PIVOT_TAU))
	var k =  1.0 if dt <= 0.0 else 1.0 - exp( - dt / ARM_TAU)
	_side = lerpf(_side, SHOULDER if driving else 0.0, k)
	_back = lerpf(_back, DRIVE_BACK if driving else ORBIT_BACK, k)
	var look =  Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var at =  _pivot + look.x * _side + look.z * _back
	at = _clear_line(_pivot, at)
	cam.global_position = at
	cam.global_basis = look
	cam.fov = GameSettings.view_fov()
	_look_set = false
	if driving and npc.pilot != null:
		_aim_from_orbit()


func _clear_line(from: Vector3, to: Vector3) -> Vector3:
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	var exclude =  npc.ragdoll.rids().duplicate()
	var space =  npc.get_world_3d().direct_space_state
	for i in 6:
		q.exclude = exclude
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return to
		if hit.collider is StaticBody3D:
			var dir =  (to - from).normalized()
			return (hit.position as Vector3) - dir * WALL_GAP
		exclude.append(hit.rid)
	return to


func _aim_from_orbit() -> void :
	var fwd =  - cam.global_basis.z
	var start =  cam.global_position + fwd * maxf(0.0, (_pivot - cam.global_position).dot(fwd))
	var q =  PhysicsRayQueryParameters3D.create(start, start + fwd * RANGE)
	q.exclude = npc.hands.self_rids()
	var hit =  npc.get_world_3d().direct_space_state.intersect_ray(q)
	var aim: Vector3 = hit.position if not hit.is_empty() else start + fwd * RANGE
	var p =  npc.pilot
	p.aim_at = aim
	var d =  aim - npc.avatar.eye_position()
	p.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), - Player.PITCH_LIMIT, Player.PITCH_LIMIT)


func _place_eye(dt: float) -> void :
	if not npc._upright():
		_skull()
		return
	cam.global_position = npc.avatar.eye_position()
	var h =  npc.hands
	var gun =  h != null and h.weapon is FPWeapon and h.weapon.equipped and npc.hands_free()
	if driving:
		cam.global_basis = h.camera.global_basis if npc.hands_free() else Basis.from_euler(Vector3(pitch, yaw, 0.0))
		cam.fov = h.camera.fov if gun else GameSettings.view_fov()
		_look_set = false
		return
	var want: Basis
	if h != null and h.held() != null and npc.hands_free():
		want = h.camera.global_basis.orthonormalized()
	else:
		want = _npc_look()
	if not _look_set or dt <= 0.0:
		_look = want
		_look_set = true
	else:
		_look = Basis(Quaternion(_look.orthonormalized()).slerp(Quaternion(want), 1.0 - exp( - dt / LOOK_TAU)))
	cam.global_basis = _look
	cam.fov = GameSettings.view_fov()


func _npc_look() -> Basis:
	var skel =  npc.avatar.skeleton.global_basis.orthonormalized()
	var hy =  npc._head_yaw
	var hp =  npc._head_pitch
	var dir =  skel * Vector3(sin(hy) * cos(hp), sin(hp), cos(hy) * cos(hp))
	if dir.length_squared() < 1e-06:
		return cam.global_basis
	dir = dir.normalized()
	var up =  Vector3.UP if absf(dir.y) < 0.99 else Vector3.BACK
	return Basis.looking_at(dir, up)


func _skull() -> void :
	var head =  npc.ragdoll.part_transform("head")
	var basis =  head.basis.orthonormalized()
	var box_in_bone: Vector3 = DollGeometry.PARTS["head"].bone_offset
	cam.global_position = head.origin + basis * (PlayerAvatar.EYE_IN_HEAD - box_in_bone)
	cam.global_basis = basis * Basis(Vector3.UP, PI)
	cam.fov = GameSettings.view_fov()
	_look = cam.global_basis
	_look_set = true


func _hide_head() -> void :
	var inside =  false
	if view == View.FIRST:
		inside = _has_head()
	elif view == View.CAM and _bodycam != null and _bodycam.live():
		inside = _bodycam.on_head()
	if inside != _hid_head:
		_hid_head = inside
		npc.avatar.set_fp_hidden(inside)
