class_name PlayerGrab
extends Node



const REACH =  2.5




const LEASH =  0.5
const LEASH_TAU =  0.15




const DRAG_SPEED =  2.2
const DRAG_SPEED_STRAINED =  0.8
const LOAD_TAU =  0.3
const USE_HOLD =  0.25

var player: Player

var grip: DollGrip
var prop: PropGrip
var net_grip =  {}

var _hand_prev =  Vector3.ZERO
var _was_pressed =  false
var _load =  0.0
var scripted =  false
var _yaw_prev =  0.0
var _use: Node
var _use_t =  0.0
var _use_at =  Vector3.ZERO
var _lock_was =  false
var _touch: Node
var _touch_at =  Vector3.ZERO
var _touch_wait =  0.0
var _guess =  false
var _guess_door: Door
var _guess_node: Variant = null
var _holding =  false


func _init(owner_player: Player) -> void :
	player = owner_player
	name = "Grab"


func _physics_process(dt: float) -> void :
	if not (Net.is_client() and player.role != Player.Role.LOCAL):
		player.haul.physics(dt)
		player.carry_ctrl.physics(dt)
	if Net.is_client():
		if player.role == Player.Role.LOCAL:
			var down =  player.use_key() and player.has_focus() and not player.zombie
			if down and not _was_pressed and not RoomRules.mine("grab") and not aims_at_usable() and not Match.fps_room():
				player._show_hint("无权限")
			_guess_use(down, dt)
			_was_pressed = down
			player.door_hand.tick(player, dt)
			player.car_door.tick(player, dt)
		return
	_tick_touch(dt)
	player.door_hand.tick(player, dt)
	player.car_door.tick(player, dt)
	var want =  false
	if player.role == Player.Role.REMOTE:
		want = player._cmd.focused(NetCmd.USE) and not player.is_down()
	elif player.role == Player.Role.LOCAL:
		want = player.use_key() and player.has_focus() and not player.is_down()
	if ( not player.trigger_hand() and not player.support_hand()) or player.zombie:
		want = false
	if player.seat != null:
		if want and not _was_pressed:
			player.seat.request_use()
		_was_pressed = want
		return
	var pressed =  want and RoomRules.can(player, "grab")
	if player.carry_ctrl.active():
		if want and not _was_pressed:
			player.carry_ctrl.use_pressed()
		_was_pressed = want
		return
	if ChokeHold.busy(player):
		if not want and not ChokeHold.scripted(player):
			ChokeHold.ungrab(player)
		_was_pressed = want
		return
	var haul =  player.haul
	if scripted and not haul.active() and not holding():
		scripted = false
	var keep =  scripted or haul.throwing()
	if haul.active() and not haul.holding() and haul.phase != PlayerHaul.THROW and not pressed and not scripted:
		haul.let_go()
	if scripted and want and not _was_pressed:
		release()
	elif grip != null and (( not pressed and not keep) or not grip.is_held()):
		release()
	elif prop != null and (( not pressed and not keep) or not prop.is_held()):
		release()
	elif grip == null and prop == null and _use == null and want and not _was_pressed and not haul.active():
		_press(pressed)
	if _use != null:
		var hs =  _hold_of(_use)
		if not is_instance_valid(_use):
			_end_hold()
		elif not want:
			if not player.is_down() and _use_t < USE_HOLD and (hs.is_empty() or ModWorld.tappable(_use as MapProp)):
				_reach_for(_use, _use_at)
			_end_hold()
		elif not hs.is_empty():
			_use_t += dt
			var hit =  _aim()
			if player.is_down() or hit.is_empty() or hit.collider != _use:
				_end_hold()
			elif _use_t >= float(hs.time):
				var n =  _use as MapProp
				_use = null
				_holding = false
				ModWorld.held(n, player, _use_at)
		else:
			_use_t += dt
			if _use_t >= USE_HOLD:
				_use = null
				if pressed:
					_take()
	_was_pressed = want
	_lock_key()
	if grip != null:
		var hand =  _hand()
		if not grip.drive(hand, (hand - _hand_prev) / dt, dt):
			release()
		_hand_prev = hand
	elif prop != null:
		var hand =  _hand()
		var turn =  angle_difference(_yaw_prev, _yaw()) / dt
		if not prop.drive(hand, (hand - _hand_prev) / dt, turn, dt):
			release()
		_hand_prev = hand
	_yaw_prev = _yaw()
	var strain =  grip.strain if grip != null else (prop.strain if prop != null else 0.0)
	_load += (strain - _load) * (1.0 - exp( - dt / LOAD_TAU))


func _lock_key() -> void :
	var down =  false
	if player.role == Player.Role.REMOTE:
		down = player._cmd.focused(NetCmd.LAUNCH)
	elif player.role == Player.Role.LOCAL:
		down = (Keys.held("launch") or TouchInput.launch) and player.has_focus()
	down = down and not player.is_down() and not (player.weapon is FPToolGun and (player.weapon as FPToolGun).dragging())
	if down and not _lock_was:
		var hit =  _aim()
		if not hit.is_empty() and hit.collider is Door:
			player.door_hand.lock(player, hit.collider as Door)
	_lock_was = down


func _reach_for(node: Node, at: Vector3) -> void :
	if node.has_meta("pickup"):
		if player.pickup.begin(node as Node3D, at, _fire.bind(node, at)):
			NetItems.reached(player, at)
		return
	if node.has_method("wants_reach") and not bool(node.call("wants_reach", player, at)):
		_fire(node, at)
		return
	var wait =  player.reach.begin(player, at)
	if wait >= 0.0:
		NetItems.reached(player, at)
	if wait <= 0.0:
		_fire(node, at)
		return
	if _touch != null and _touch != node:
		_fire(_touch, _touch_at)
	_touch = node
	_touch_at = at
	_touch_wait = wait


func _tick_touch(dt: float) -> void :
	if _touch == null:
		return
	_touch_wait -= dt
	if _touch_wait > 0.0:
		return
	var node =  _touch
	_touch = null
	if not player.is_down():
		_fire(node, _touch_at)


func _fire(node: Node, at: Vector3) -> void :
	if not is_instance_valid(node) or player.zombie:
		return
	if node is MapProp and ModWorld.usable(node as MapProp):
		ModWorld.used(node as MapProp, player, at)
		return
	if node.has_meta("pickup") and not ModScripts.can_pickup(node, player):
		return
	var took =  ModScripts.picked(node, player) if node.has_meta("pickup") else []
	Achievements.used(player, node)
	if node.has_method("use_at"):
		node.call("use_at", player, at)
	else:
		node.call("use", player)
	if not took.is_empty() and ( not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree()):
		ModScripts.picked_done(took)


func _guess_use(down: bool, dt: float) -> void :
	if down and not _was_pressed:
		var hit =  _aim()
		_guess = not hit.is_empty() and usable(hit.collider) and not player.is_down()
		_guess_door = hit.collider as Door if _guess and hit.collider is Door else null
		if _guess and _guess_door == null and (hit.collider as Object).has_method("wants_reach"):
			_guess = bool((hit.collider as Object).call("wants_reach", player, hit.position))
		if _guess:
			_use_at = hit.position
			_guess_node = hit.collider as Node3D
		_use_t = 0.0
	elif down and _guess:
		_use_t += dt
		if _use_t >= USE_HOLD:
			_guess = false
	elif not down and _guess:
		_guess = false
		if _guess_door == null:
			var item: Node3D = _guess_node as Node3D if is_instance_valid(_guess_node) else null
			if item != null and item.has_meta("pickup"):
				if not player.pickup.begin(item, _use_at, Callable()) and item is PropAmmo and not PropAmmo.room_for(player, item):
					player._show_hint(Lang.t("%s已满") % Lang.t(Ammo.name_of((item as PropAmmo).ammo_kind())), HintIcon.Icon.FULL)
			else:
				player.reach.begin(player, _use_at)



func release() -> void :
	scripted = false
	player.haul.dropped()
	var held: Variant = grip.part if grip != null else (prop.body if prop != null else null)
	if is_instance_valid(held):
		ModScripts.grabbed(player, held, false)
	if grip != null:
		if is_instance_valid(grip.part):
			Culprit.thrown(grip.part, player)
		grip.queue_free()
		grip = null
	if prop != null:
		if is_instance_valid(prop.body):
			Culprit.thrown(prop.body, player)
		prop.queue_free()
		prop = null


func _drop_gone() -> void :
	if (grip != null and not grip.is_held()) or (prop != null and not prop.is_held()):
		release()


func holding() -> bool:
	return grip != null or prop != null


func holding_now() -> bool:
	return holding() or (Net.is_client() and not net_grip.is_empty()) or (player.haul.active() and player.haul.phase != PlayerHaul.LET)


func held_ok() -> bool:
	return (grip != null and grip.is_held()) or (prop != null and prop.is_held())


func grip_point() -> Vector3:
	if grip != null:
		return grip.grip_point()
	if prop != null:
		return prop.grip_point()
	return _hand_prev


func set_haul_force(f: float) -> void :
	if grip != null:
		grip.set_force(f)
	if prop != null:
		prop.set_force(f)


func set_haul_top(v: float) -> void :
	if grip != null:
		grip.max_speed = v
	if prop != null:
		prop.set_top(v)


func attach_haul(c: Object, at: Vector3, f: float) -> bool:
	if holding() or c == null or not is_instance_valid(c):
		return false
	if c is DollPart:
		var part =  c as DollPart
		if _standing_player(part) or not part.ragdoll.grip_part.is_empty():
			return false
		grip = DollGrip.new(part, at)
		grip.force = f
		grip.slips = false
		add_child(grip)
		Culprit.hold(part, player)
		ModScripts.grabbed(player, part, true)
	elif PropGrip.grabbable(c):
		prop = PropGrip.new(c as RigidBody3D, at, player)
		prop.force = f
		prop.slips = false
		add_child(prop)
		Culprit.hold(prop.body, player)
		ModScripts.grabbed(player, prop.body, true)
	else:
		return false
	_hand_prev = at
	_yaw_prev = _yaw()
	return true


func _yaw() -> float:
	return player.haul.heading if player.haul.holding() else player.yaw


func strain_now() -> float:
	if not net_grip.is_empty() and not holding():
		return float(net_grip.get("load", 0.0))
	return _load


func aims_at_grabbable() -> bool:
	var eye =  player.camera.global_position
	var q =  PhysicsRayQueryParameters3D.create(eye, eye + _look() * REACH)
	q.exclude = player.self_rids()
	var hit =  player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var c: Object = hit.collider
	if ChokeHold.aims_at(player, c):
		return true
	if c is DollPart:
		if _standing_player(c as DollPart):
			return false
		return Net.is_client() or (c as DollPart).ragdoll.grip_part.is_empty()
	if Net.is_client():
		return c is RigidBody3D and not (c as Node).has_meta("no_grab") and not (c as Node).has_meta("hinged")
	return PlayerHaul.hauls(c)


func aims_at_usable() -> bool:
	var hit =  _aim()
	return not hit.is_empty() and usable(hit.collider)


func aims_at_switch() -> bool:
	var hit =  _aim()
	return not hit.is_empty() and usable(hit.collider) and not (hit.collider as Object).has_meta("hinged")\
	and not (hit.collider as Object).has_meta("pickup")


func aimed_icon() -> String:
	var hit =  _aim()
	if hit.is_empty() or not usable(hit.collider) or not (hit.collider as Object).has_method("use_icon"):
		return ""
	return str((hit.collider as Object).call("use_icon"))


func aims_at_pickup() -> bool:
	var hit =  _aim()
	return not hit.is_empty() and usable(hit.collider) and (hit.collider as Object).has_meta("pickup")


static func usable(c: Object) -> bool:
	return c != null and is_instance_valid(c) and (c.has_method("use") or (c is MapProp and ModWorld.usable(c as MapProp)))


func carry_mul() -> float:
	if player.haul.holding() and not player.haul.carry:
		return 1.0
	if prop != null:
		return prop.carry_mul()
	if not net_grip.is_empty():
		return float(net_grip.get("mul", 1.0))
	return 1.0




func restrain(v: Vector3) -> Vector3:
	_drop_gone()
	var point: Vector3
	var gvel: Vector3
	var hand =  _hand_prev
	var load =  _load
	if grip != null:
		point = grip.grip_point()
		gvel = grip.grip_velocity()
	elif prop != null:
		point = prop.grip_point()
		gvel = prop.grip_velocity()
	elif not net_grip.is_empty():
		point = net_grip.point
		gvel = net_grip.vel
		load = net_grip.load
		hand = _hand()
	else:
		return v


	var toward =  point - player.global_position
	toward.y = 0.0
	if toward.length() < 0.01:
		return v
	toward = toward.normalized()
	var trail =  point - hand
	trail.y = 0.0
	var following =  - gvel.dot(toward)
	var leash =  following + (LEASH - trail.length()) / LEASH_TAU
	var pace =  lerpf(DRAG_SPEED, DRAG_SPEED_STRAINED, load)
	if player.haul.holding() and not player.haul.carry:
		pace = player.haul.haul_pace(load)
	var allowed =  maxf(0.0, minf(pace, leash))
	var away =  - v.dot(toward)
	if away > allowed:
		v += toward * (away - allowed)
	return v


func write_net(w: NetWriter) -> void :
	_drop_gone()
	var g: Node = grip if grip != null and is_instance_valid(grip) else (prop if prop != null and is_instance_valid(prop) else null)
	if g == null:
		w.u8(0)
	else:
		w.u8(1)
		w.pos(g.call("grip_point"))
		NetItems._vel(w, g.call("grip_velocity"))
		w.u8(clampi(roundi(_load * 255.0), 0, 255))
		w.u8(clampi(roundi(carry_mul() * 255.0), 0, 255))
	player.haul.write_net(w)
	player.carry_ctrl.write_net(w)


func read_net(r: NetReader) -> void :
	if r.u8() == 0:
		net_grip = {}
	else:
		var point =  r.pos()
		var vel =  NetItems._read_vel(r)
		var load =  float(r.u8()) / 255.0
		var mul =  float(r.u8()) / 255.0
		if r.ok:
			net_grip = {"point": point, "vel": vel, "load": load, "mul": mul}
	var h =  PlayerHaul.read_net(r)
	var c =  PlayerCarry.read_net(r)
	if r.ok:
		player.haul.net = h
		player.carry_ctrl.net = c


func _aim() -> Dictionary:
	var eye =  player.camera.global_position
	var q =  PhysicsRayQueryParameters3D.create(eye, eye + _look() * REACH)
	var exclude =  player.ragdoll.rids().duplicate()
	exclude.append(player.get_rid())
	q.exclude = exclude
	return player.get_world_3d().direct_space_state.intersect_ray(q)


func _press(may_grab: bool) -> void :
	var hit =  _aim()
	if may_grab and player.carry_ctrl.takes_from(hit):
		return
	if not hit.is_empty() and usable(hit.collider):
		_use = hit.collider as Node
		_use_t = 0.0
		_use_at = hit.position
		var hs =  _hold_of(_use)
		if not hs.is_empty() and not player.is_down():
			_holding = true
			ModNet.send(ModNet.Op.PROGRESS, ["", {"time": float(hs.time), "text": str(hs.text), "delay": USE_HOLD * 0.5}], player)
	elif may_grab:
		_take()


func _hold_of(n: Node) -> Dictionary:
	return ModWorld.hold_of(n as MapProp) if n is MapProp and is_instance_valid(n) else {}


func _end_hold() -> void :
	_use = null
	if _holding:
		_holding = false
		ModNet.send(ModNet.Op.PROGRESS, ["", null], player)


func _take() -> void :
	var hit =  _aim()
	if hit.is_empty():
		return
	if not ModScripts.can_grab(player, hit.collider):
		return
	var dp =  hit.collider as DollPart
	if dp != null and CarTrunk.holder(dp.ragdoll) != null:
		player.carry_ctrl.use_pressed()
		return
	if ChokeHold.grab(player, hit.collider):
		return
	take(hit.collider, hit.position)


func take(c: Object, at: Vector3, by_script =  false) -> bool:
	if not _haul_free(c) or not _may_haul(c) or not player.haul.begin(c, at):
		return false
	scripted = by_script
	return true


func _may_haul(c: Object) -> bool:
	var other =  NetCombat.player_part(c)
	if other == null or other == player or not Net.active():
		return true
	if not RoomRules.can(player, "pvp"):
		return false
	return not (Match.side(other) != 0 and Match.spares(player.peer, Match.side(other)))


static func _haul_free(c: Object) -> bool:
	var part =  c as DollPart
	if part == null:
		return true
	return not _standing_player(part) and part.ragdoll.grip_part.is_empty() and CarTrunk.holder(part.ragdoll) == null and not PlayerCarry.taken(part.ragdoll)


static func _standing_player(part: DollPart) -> bool:
	var other =  part.ragdoll.get_parent() as Player if part.ragdoll != null else null
	return other != null and not other.is_down()


func _look() -> Vector3:
	return Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD


func _hand() -> Vector3:
	return player.haul.anchor_world() if player.haul.active() else _hand_prev
