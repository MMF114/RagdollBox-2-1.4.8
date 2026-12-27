class_name ToolSandbox
extends Node

const GROUP =  &"tool_sandbox"
const WIND_RANGE =  28.0
const WIND_COS =  0.9063
const WIND_ACCEL =  70.0
const WIND_REF =  60.0
const WIND_KNOCK =  16.0
const WIND_PUSH =  0.8
const WIND_SCAN =  6
const WIND_HOLD =  1.6
const WIND_MAX =  96
const MOUTH =  0.7

var player: Player
var wind =  0

var _area: Area3D
var _targets: Array = []
var _seen: Dictionary = {}
var _tick =  0
var _fx: WindFX


func _init(owner_player: Player) -> void :
	player = owner_player
	name = "ToolSandbox"


func _ready() -> void :
	add_to_group(GROUP)
	if not Net.dedicated:
		_fx = WindFX.new()
		_fx.name = "WindFX"
		add_child(_fx)


func world() -> Sandbox:
	return Sandbox.of(self)


func _tool() -> FPToolGun:
	var tool =  player.weapon as FPToolGun
	if tool == null or tool.mode != FPToolGun.SANDBOX or not tool.equipped or tool._equip_k < 1.0 or player.is_down():
		return null
	return tool


func _physics_process(dt: float) -> void :
	var tool =  _tool()
	if Net.active():
		if wind != 0:
			_set_wind(0)
		return
	var fire =  false
	var ads =  false
	match player.role:
		Player.Role.LOCAL:
			var ok =  tool != null and player.has_focus() and RoomRules.can(player, "sandbox")
			fire = ok and tool.trigger
			ads = ok and tool.ads
		Player.Role.REMOTE:
			var c =  player._cmd
			var ok =  tool != null and c != null and RoomRules.allowed(player.peer, "sandbox")
			fire = ok and c.focused(NetCmd.FIRE)
			ads = ok and c.has(NetCmd.ADS)
		_:
			return
	var sub =  tool.sub if tool != null else -1
	_set_wind((1 if fire else (2 if ads else 0)) if sub == Sandbox.Tool.WIND else 0)
	if wind != 0:
		_blow(dt)


func _process(dt: float) -> void :
	if _fx == null:
		return
	var tool =  _tool()
	var mode =  wind
	if Net.is_client() and player.role == Player.Role.LOCAL:
		mode = 0
		if tool != null and tool.sub == Sandbox.Tool.WIND and player.has_focus() and RoomRules.can(player, "sandbox"):
			mode = 1 if tool.trigger else (2 if tool.ads else 0)
	elif tool == null and player.role == Player.Role.PUPPET:
		mode = wind if player.weapon is FPToolGun else 0
	var held =  player.weapon as FPToolGun
	if mode != 0 and held != null:
		var aim =  - player.camera.global_basis.z if player.role == Player.Role.LOCAL else _look()
		_fx.tick(dt, mode, held.muzzle().global_position, aim)
		held.blowing()
	else:
		_fx.tick(dt, 0, Vector3.ZERO, Vector3.FORWARD)


func _look() -> Vector3:
	return Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD


func _set_wind(mode: int) -> void :
	if mode == wind:
		return
	wind = mode
	if mode != 0 and _area == null:
		_area = Area3D.new()
		_area.name = "Wind"
		_area.collision_layer = 0
		_area.collision_mask = 1 | Player.HITBOX_LAYER
		_area.monitorable = false
		var cs =  CollisionShape3D.new()
		var sh =  SphereShape3D.new()
		sh.radius = WIND_RANGE * 0.5 + 1.0
		cs.shape = sh
		_area.add_child(cs)
		add_child(_area)
	if _area != null:
		_area.monitoring = mode != 0
	if mode == 0:
		_targets.clear()
	_tick = 0
	world().wind_changed(player, mode)


func _accel(r: float, cosang: float) -> float:
	return WIND_ACCEL * (1.0 - smoothstep(WIND_RANGE * 0.25, WIND_RANGE, r))\
	* smoothstep(WIND_COS, minf(WIND_COS + 0.04, 1.0), cosang)


func _blow(dt: float) -> void :
	_tick += 1
	var eye =  player.camera.global_position
	var aim =  _look()
	var mouth =  eye + aim * MOUTH
	_area.global_position = eye + aim * (WIND_RANGE * 0.5)
	if _tick % WIND_SCAN == 3:
		_scan(mouth, aim)
	var suck =  wind == 2
	_seen.clear()
	for node: Variant in _targets:
		if not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
			continue
		var rb =  node as RigidBody3D
		var part =  rb as DollPart
		if part != null and not _doll(part, mouth, aim, suck, dt):
			continue
		if rb.freeze:
			continue
		var off =  rb.global_position - mouth
		var r =  off.length()
		if r > WIND_RANGE or r < 0.001:
			continue
		var out =  off / r
		var cosang =  out.dot(aim)
		if cosang < WIND_COS:
			continue
		var a =  _accel(r, cosang)
		if part == null:
			a *= sqrt(clampf(WIND_REF / maxf(rb.mass, 0.01), 0.04, 3.0))
		var acc =  (aim * 0.75 + out * 0.25).normalized() * a
		if suck:
			acc = - rb.linear_velocity * 5.0 if r < WIND_HOLD else - out * a
		rb.sleeping = false
		rb.apply_central_force(acc * rb.mass)


func _scan(mouth: Vector3, aim: Vector3) -> void :
	_targets.clear()
	var space =  player.get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	q.exclude = player.self_rids()
	q.from = mouth
	for b in _area.get_overlapping_bodies():
		var rb =  b as RigidBody3D
		if rb == null or rb is PropSpawnPad:
			continue
		var off =  rb.global_position - mouth
		var r =  off.length()
		if r > WIND_RANGE or r < 0.001 or off.dot(aim) / r < WIND_COS:
			continue
		q.to = rb.global_position
		var hit =  space.intersect_ray(q)
		if not hit.is_empty() and hit.collider != rb and not (hit.collider is RigidBody3D):
			continue
		_targets.append(rb)
		if _targets.size() >= WIND_MAX:
			break


func _doll(part: DollPart, mouth: Vector3, aim: Vector3, suck: bool, dt: float) -> bool:
	var rd =  part.ragdoll
	if rd == null or rd == player.ragdoll or rd.gone_parts.has(part.part_name):
		return false
	if rd.bleeding != null and rd.bleeding.immortal:
		return false
	if rd.is_free(part.part_name) or not part.freeze:
		return true
	var key =  rd.get_instance_id()
	if _seen.has(key):
		return false
	_seen[key] = true
	var off =  rd.part_position("chestL") - mouth
	var r =  off.length()
	if r > WIND_RANGE or r < 0.001:
		return false
	var out =  off / r
	var a =  _accel(r, out.dot(aim))
	if a <= 0.0:
		return false
	var holder =  rd.get_parent()
	var pl =  holder as Player
	if pl != null:
		if pl.in_vehicle() or pl.is_dead() or pl.flying or pl.ragdoll_ctrl == null:
			return false
		if a >= WIND_KNOCK:
			pl.ragdoll_ctrl.knock_down()
			return false
		var push =  ( - out if suck else aim) * (a * WIND_PUSH * dt)
		pl.velocity.x += push.x
		pl.velocity.z += push.z
		return false
	var d =  holder as TrainingDummy
	if d != null and d.controller != null and a >= WIND_KNOCK:
		d.controller.knock_down()
	return false
