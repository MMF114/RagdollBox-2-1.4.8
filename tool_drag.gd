class_name ToolDrag
extends Node

const RANGE =  5000.0
const NEAR =  1.2
const STEP =  1.15
const DOLL_FORCE =  12000.0
const DOLL_SPEED =  30.0
const DOLL_ASSIST =  8000.0
const DOLL_CHAIN_MASS =  6.0
const PROP_FORCE_PER_KG =  150.0
const PROP_FORCE_MIN =  3000.0
const PROP_FORCE_MAX =  200000.0
const PROP_SPEED =  60.0
const PROP_TAU =  0.07
const TORQUE_PER_KG =  40.0
const TORQUE_MIN =  2.0
const TORQUE_MAX =  100000.0
const TURN_MAX =  25.0
const FROZEN =  &"tool_frozen"
const WAKE_MARGIN =  0.15
const HAND_W =  25.0
const DOLL_HAND_W =  12.0
const ARRIVE =  0.5
const LAUNCH_SPEED =  60.0
const PROP_ACCEL =  300.0
const PROP_LEAD =  2.0

var player: Player
var doll: DollGrip
var prop: PropGrip
var net_point: Variant = null
var net_load =  0.0

var _dist =  0.0
var _hand_s =  Vector3.ZERO
var _hand_v =  Vector3.ZERO
var _was =  false
var _ads_was =  false
var _launch_was =  false
var _wheel_seen =  0
var _facing =  Basis.IDENTITY


func _init(owner_player: Player) -> void :
	player = owner_player
	name = "ToolDrag"


func _physics_process(dt: float) -> void :
	if Net.is_client():
		return
	var tool =  player.weapon as FPToolGun
	var live =  tool != null and tool.mode == FPToolGun.DRAG and tool.equipped and not player.is_down()
	var pressed =  false
	var ads =  false
	var launch =  false
	match player.role:
		Player.Role.LOCAL:
			pressed = live and tool.trigger and player.has_focus()
			ads = live and tool.ads
			launch = live and (Keys.held("launch") or TouchInput.launch) and player.has_focus()
		Player.Role.REMOTE:
			var c =  player._cmd
			var ok =  c != null and RoomRules.allowed(player.peer, "grab")
			pressed = live and ok and c.focused(NetCmd.FIRE)
			ads = live and ok and c.has(NetCmd.ADS)
			launch = live and ok and c.focused(NetCmd.LAUNCH)
		_:
			return
	if launch and not _launch_was and holding() and _still_held():
		_launch(tool)
	_launch_was = launch
	if holding() and ( not pressed or not _still_held()):
		release()
	elif not holding() and pressed and not _was:
		_take(tool)
	_was = pressed
	if holding():
		var steps =  _wheel_steps(tool)
		if steps != 0:
			_dist = clampf(_dist * pow(STEP, steps), NEAR, RANGE)
		var w =  DOLL_HAND_W if doll != null else HAND_W
		_hand_v += ((_hand() - _hand_s) * w * w - _hand_v * 2.0 * w) * dt
		_hand_s += _hand_v * dt
		if doll != null:
			doll.drive(_hand_s, _hand_v, dt)
		elif prop != null:
			prop.drive_facing(_hand_s, _hand_v, Basis.from_euler(Vector3(0.0, player.yaw, 0.0)) * _facing, dt)
		if ads and not _ads_was:
			_freeze()
	elif tool != null:
		_wheel_seen = tool.wheel
	_ads_was = ads


func holding() -> bool:
	return doll != null or prop != null


func view_point() -> Variant:
	if holding() and _still_held():
		return doll.grip_point() if doll != null else prop.grip_point()
	if Net.is_client():
		return net_point
	return null


func load_now() -> float:
	if doll != null:
		return doll.strain
	if prop != null:
		return prop.strain
	return net_load if Net.is_client() else 0.0


func release(sound =  true) -> void :
	var was =  holding()
	var at: Variant = view_point()
	if doll != null:
		Culprit.thrown(doll.part, player)
		doll.let_go()
		doll.queue_free()
		doll = null
	if prop != null:
		Culprit.thrown(prop.body, player)
		prop.let_go()
		prop.queue_free()
		prop = null
	if was and sound:
		var tool =  player.tool_gun()
		if tool != null:
			tool.drag_ended(at)


func _launch(tool: FPToolGun) -> void :
	var at: Vector3 = view_point()
	var v =  _look() * LAUNCH_SPEED
	if doll != null:
		var part =  doll.part
		var rd =  part.ragdoll
		var piece =  rd.piece_of(rd.piece_root(part.part_name))
		release(false)
		for p in piece:
			if rd.is_dynamic(p):
				var b =  rd.body(p)
				b.sleeping = false
				b.linear_velocity = v
	elif prop != null:
		var body =  prop.body
		release(false)
		if is_instance_valid(body):
			body.sleeping = false
			body.linear_velocity = v
	if tool != null:
		tool.launched(at, v.normalized())


func write_net(w: NetWriter) -> void :
	var at: Variant = view_point()
	if at == null:
		w.u8(0)
		return
	w.u8(clampi(1 + roundi(load_now() * 254.0), 1, 255))
	w.pos(at)


static func read_net(r: NetReader) -> Array:
	var k =  r.u8()
	if k == 0:
		return [null, 0.0]
	return [r.pos(), float(k - 1) / 254.0]


func _still_held() -> bool:
	if doll != null:
		return is_instance_valid(doll) and doll.is_inside_tree() and doll.is_held()
	if prop != null:
		return is_instance_valid(prop) and prop.is_inside_tree() and prop.is_held()
	return false


func _wheel_steps(tool: FPToolGun) -> int:
	if tool == null:
		return 0
	var d =  posmod(tool.wheel - _wheel_seen + 32, 64) - 32
	_wheel_seen = tool.wheel
	return d


func _take(tool: FPToolGun) -> void :
	var eye =  player.camera.global_position
	var q =  PhysicsRayQueryParameters3D.create(eye, eye + _look() * RANGE)
	q.exclude = player.self_rids()
	var hit =  player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var c: Object = hit.collider
	var thawed =  false
	if c is DollPart:
		var part =  c as DollPart
		if PlayerGrab._standing_player(part):
			return
		var nail =  DollNail.of(part)
		if nail != null:
			nail.free()
			thawed = true
		if part.ragdoll.grip_part != "" and part.ragdoll.grip_part != part.part_name:
			return
		if part.ragdoll.grip_part == part.part_name:
			return
		doll = DollGrip.new(part, hit.position)
		doll.force = DOLL_FORCE
		doll.max_speed = DOLL_SPEED
		doll.assist = DOLL_ASSIST
		doll.arrive = DOLL_FORCE / maxf(part.ragdoll.mass_total, 1.0) * ARRIVE
		doll.chain_mass = DOLL_CHAIN_MASS
		doll.slips = false
		doll.crush = true
		add_child(doll)
		Culprit.hold(part, player)
	elif c is RigidBody3D:
		var body =  c as RigidBody3D
		if body.has_meta(FROZEN):
			_thaw(body)
			thawed = true
		if not PropGrip.grabbable(body):
			return
		prop = PropGrip.new(body, hit.position, player)
		strong_prop(prop)
		add_child(prop)
		Culprit.hold(body, player)
		_facing = Basis.from_euler(Vector3(0.0, player.yaw, 0.0)).inverse() * body.global_basis.orthonormalized()
	else:
		return
	_dist = clampf(_eye().distance_to(hit.position), NEAR, RANGE)
	_hand_s = _hand()
	_hand_v = Vector3.ZERO
	_wheel_seen = tool.wheel if tool != null else 0
	if tool != null:
		tool.drag_started(hit.position, thawed)


static func strong_prop(g: PropGrip, old =  false) -> void :
	var m =  maxf(g.body.mass, 0.05)
	var f =  clampf(m * PROP_FORCE_PER_KG, PROP_FORCE_MIN, PROP_FORCE_MAX)
	g.make_strong(f, PROP_SPEED, PROP_TAU, clampf(m * TORQUE_PER_KG, TORQUE_MIN, TORQUE_MAX), TURN_MAX)
	g.arrive = f / m * ARRIVE
	g.crush = true
	if old:
		return
	g.steady = true
	g.accel = PROP_ACCEL
	g.lead = PROP_LEAD


func _freeze() -> void :
	var at: Variant = view_point()
	if at == null:
		return
	if doll != null:
		var part =  doll.part
		if not is_instance_valid(part) or part.ragdoll.get_parent() is Player:
			return
		release()
		part.add_child(DollNail.new(part))
		ToolFX.of(player).freeze(at as Vector3, true, part)
	elif prop != null:
		var body =  prop.body
		release()
		if not is_instance_valid(body):
			return
		body.set_meta(FROZEN, body.freeze_mode)
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		body.freeze = true
		ToolFX.of(player).freeze(at as Vector3, true, body)
	NetItems.froze(at as Vector3, true)


func _thaw(body: RigidBody3D) -> void :
	body.freeze = false
	body.freeze_mode = int(body.get_meta(FROZEN, RigidBody3D.FREEZE_MODE_STATIC)) as RigidBody3D.FreezeMode
	body.remove_meta(FROZEN)
	body.sleeping = false
	_wake_around(body)


func _wake_around(body: RigidBody3D) -> void :
	var box =  AABB()
	var first =  true
	for n in body.find_children("*", "CollisionShape3D", true, false):
		var cs =  n as CollisionShape3D
		if cs.shape == null or cs.disabled:
			continue
		var b =  cs.global_transform * cs.shape.get_debug_mesh().get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	box = box.grow(WAKE_MARGIN)
	var shape =  BoxShape3D.new()
	shape.size = box.size
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, box.get_center())
	q.exclude = [body.get_rid()]
	for h in body.get_world_3d().direct_space_state.intersect_shape(q, 32):
		var rb =  h.collider as RigidBody3D
		if rb != null and not rb.freeze:
			rb.sleeping = false


func _look() -> Vector3:
	return Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD


func _eye() -> Vector3:
	return player.global_position + Vector3(0.0, Player.FP_EYE_REST_Y - Player.FOOT_DROP, 0.0)


func _hand() -> Vector3:
	return _eye() + _look() * _dist
