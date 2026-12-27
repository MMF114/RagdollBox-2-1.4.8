class_name ZombieInfection
extends Node

const NODE_NAME =  "ZombieInfection"
const TICK =  0.5
const BITE_MEMORY =  30.0
const RISE_AFTER =  Vector2(10.0, 20.0)
const STAGE =  1
const NO_RISE =  [DollBleeding.Death.DECAP, DollBleeding.Death.SPLIT]
const NPC_TURN =  Vector2(120.0, 240.0)
const PLAYER_TURN =  Vector2(180.0, 300.0)
const BITE_SOONER =  10.0
const SOONEST =  5.0
const COUGH_FROM =  0.4
const COUGH_GAP =  Vector2(12.0, 25.0)
const COUGH =  "voice_cough"
const COUGH_DB =  -4.0
const RETCH =  "voice_retch"
const RETCH_CHANCE =  Vector2(0.35, 0.65)
const WEAK_FROM =  0.7
const NPC_WEAK =  0.6
const PLAYER_WEAK =  0.5
const DYING =  Vector2(4.0, 6.0)
const WAKE =  0.4

static var current: ZombieInfection
static var risen =  0
static var risen_players =  0
static var infections =  0
static var turned =  0

var _bitten =  {}
var _dead_seen =  {}
var _rising =  {}
var _infected =  {}
var _rising_players =  {}
var _waking =  {}
var _t =  0.0


static func ensure(from: Node) -> void :
	if is_instance_valid(current) or from == null or not from.is_inside_tree():
		return
	var scene =  from.get_tree().current_scene
	if scene == null:
		scene = from.get_tree().root
	var n =  ZombieInfection.new()
	n.name = NODE_NAME
	scene.add_child.call_deferred(n)
	current = n


static func mark(target: Node) -> void :
	if target == null or not is_instance_valid(target) or not Net.authority() or Bodies.zombie(target):
		return
	if not (target is TrainingDummy or target is Player):
		return
	ensure(target)
	if current == null:
		return
	if target is TrainingDummy:
		current._bitten[target.get_instance_id()] = [target, _now()]
	if RoomRules.zombie_infect and not Bodies.dead(target):
		current._infect(target)


static func infected(n: Node) -> bool:
	return is_instance_valid(current) and n != null and current._infected.has(n.get_instance_id())


static func progress(n: Node) -> float:
	if not is_instance_valid(current) or n == null:
		return 0.0
	var e: Variant = current._infected.get(n.get_instance_id())
	if e == null:
		return 0.0
	var a: Array = e
	return clampf((_now() - float(a[1])) / maxf(float(a[2]) - float(a[1]), 1.0), 0.0, 1.0)


static func turning(p: Node) -> bool:
	return is_instance_valid(current) and p != null and current._rising_players.has(p.get_instance_id())


static func forget(n: Node) -> void :
	if not is_instance_valid(current) or n == null:
		return
	var id =  n.get_instance_id()
	current._infected.erase(id)
	current._rising_players.erase(id)
	current._waking.erase(id)
	var p =  n as Player
	if p != null:
		p.infection = 0.0
		p.stamina.cap = 1.0
		p.stamina.regen = 1.0


func _infect(target: Node) -> void :
	var id =  target.get_instance_id()
	var now =  _now()
	var e: Variant = _infected.get(id)
	if e != null:
		var a: Array = e
		a[2] = maxf(now + SOONEST, float(a[2]) - BITE_SOONER)
		return
	var span =  PLAYER_TURN if target is Player else NPC_TURN
	_infected[id] = [target, now, now + randf_range(span.x, span.y), now + randf_range(COUGH_GAP.x, COUGH_GAP.y)]
	infections += 1


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _enter_tree() -> void :
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null


func _physics_process(dt: float) -> void :
	if not Net.authority():
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = TICK
	var now =  _now()
	_note_deaths(now)
	_tick_infected(now)
	_tick_players(now)
	for id in _bitten.keys():
		var e: Array = _bitten[id]
		if not is_instance_valid(e[0]) or (e[0] as Node).is_queued_for_deletion():
			_bitten.erase(id)
			continue
		var body =  e[0] as TrainingDummy
		if body.bleeding == null or not body.bleeding.dead:
			if now - float(e[1]) > BITE_MEMORY * 4.0:
				_bitten.erase(id)
			continue
		var died =  float(_dead_seen.get(id, now))
		_bitten.erase(id)
		if _rising.has(id) or died - float(e[1]) > BITE_MEMORY or not RoomRules.zombie_infect or not _whole(body):
			continue
		_rising[id] = [body, now + randf_range(RISE_AFTER.x, RISE_AFTER.y)]
	for id in _rising.keys():
		var r: Array = _rising[id]
		if not is_instance_valid(r[0]):
			_rising.erase(id)
			continue
		var body =  r[0] as TrainingDummy
		if body.is_queued_for_deletion() or body.bleeding == null\
		or not body.bleeding.dead or not _whole(body):
			_rising.erase(id)
			continue
		if now >= float(r[1]):
			_rising.erase(id)
			rise(body)


func _tick_infected(now: float) -> void :
	for id in _infected.keys():
		var e: Array = _infected[id]
		if not is_instance_valid(e[0]):
			_infected.erase(id)
			continue
		var n =  e[0] as Node
		if n.is_queued_for_deletion() or Bodies.zombie(n):
			_infected.erase(id)
			continue
		if Bodies.dead(n):
			_infected.erase(id)
			_died_infected(n, now)
			continue
		if not RoomRules.zombie_infect:
			continue
		var k =  clampf((now - float(e[1])) / maxf(float(e[2]) - float(e[1]), 1.0), 0.0, 1.0)
		var weak =  clampf((k - WEAK_FROM) / (1.0 - WEAK_FROM), 0.0, 1.0)
		var p =  n as Player
		if p != null:
			p.infection = k
			p.stamina.cap = lerpf(1.0, PLAYER_WEAK, weak)
			p.stamina.regen = lerpf(1.0, PLAYER_WEAK, weak)
		var npc =  n as Npc
		if npc != null and not npc.profile.zombie:
			npc.run_cap = INF if weak <= 0.0 else npc.run_speed * lerpf(1.0, NPC_WEAK, weak)
		if k >= COUGH_FROM and now >= float(e[3]):
			e[3] = now + randf_range(COUGH_GAP.x, COUGH_GAP.y)
			_cough(n, weak)
		if k >= 1.0:
			var b =  _bleeding_of(n)
			if b != null and not b.dying and not b.dead:
				b.begin_dying(randf_range(DYING.x, DYING.y))
				turned += 1


func _died_infected(n: Node, now: float) -> void :
	if not RoomRules.zombie_infect:
		return
	var p =  n as Player
	if p != null:
		if _whole(p):
			_rising_players[p.get_instance_id()] = [p, now + randf_range(RISE_AFTER.x, RISE_AFTER.y)]
		return
	var body =  n as TrainingDummy
	if body != null and _whole(body):
		_rising[body.get_instance_id()] = [body, now + randf_range(RISE_AFTER.x, RISE_AFTER.y)]


func _tick_players(now: float) -> void :
	for id in _rising_players.keys():
		var r: Array = _rising_players[id]
		var p =  r[0] as Player
		if not is_instance_valid(p) or not p.is_dead() or not _whole(p):
			_rising_players.erase(id)
			continue
		if now >= float(r[1]):
			_rising_players.erase(id)
			p.infection = 0.0
			p.rise_zombie(randi())
			_waking[id] = [p, now + 6.0]
			risen_players += 1
	for id in _waking.keys():
		var w: Array = _waking[id]
		var p =  w[0] as Player
		if not is_instance_valid(p) or now > float(w[1]) or not p.is_down():
			_waking.erase(id)
			continue
		if p.is_down_awake():
			p.ragdoll_ctrl.request_getup()


func _cough(n: Node, weak: float) -> void :
	var rd =  Bodies.ragdoll_of(n)
	if rd == null or not rd.is_attached("head"):
		return
	var id =  RETCH if randf() < lerpf(RETCH_CHANCE.x, RETCH_CHANCE.y, weak) and Sfx.stream(RETCH) != null else COUGH
	var v =  DollVoice.of(rd)
	if v != null:
		v.say(id, COUGH_DB)
		return
	DollVoice.utter(rd, id, COUGH_DB, "voice")


static func _bleeding_of(n: Node) -> DollBleeding:
	if n is Player:
		return (n as Player).bleeding
	if n is TrainingDummy:
		return (n as TrainingDummy).bleeding
	return null


static func write_ack(w: NetWriter, p: Player) -> void :
	var b =  0
	if turning(p):
		b = 255
	elif p.infection > 0.0:
		b = 1 + clampi(roundi(p.infection * 253.0), 0, 253)
	w.u8(b)


static func read_ack(r: NetReader, p: Player) -> void :
	var b =  r.u8()
	if not r.ok or p == null:
		return
	if b == 255:
		p.infection = 1.0
		p.turning_net = true
		return
	p.turning_net = false
	p.infection = 0.0 if b == 0 else clampf(float(b - 1) / 253.0, 0.0, 1.0)
	var weak =  clampf((p.infection - WEAK_FROM) / (1.0 - WEAK_FROM), 0.0, 1.0)
	p.stamina.cap = lerpf(1.0, PLAYER_WEAK, weak)
	p.stamina.regen = lerpf(1.0, PLAYER_WEAK, weak)


func _note_deaths(now: float) -> void :
	for n in get_tree().get_nodes_in_group(Explosion.LISTENERS):
		if n is TrainingDummy:
			_check_dead(n as TrainingDummy, now)
	for e in _bitten.values():
		if is_instance_valid(e[0]):
			_check_dead(e[0] as TrainingDummy, now)


func _check_dead(body: TrainingDummy, now: float) -> void :
	var id =  body.get_instance_id()
	if body.bleeding == null or not body.bleeding.dead:
		_dead_seen.erase(id)
		return
	if not _dead_seen.has(id):
		_dead_seen[id] = now
		ZombieBrain.deaths[id] = now


func pending() -> int:
	return _rising.size()


static func _whole(body: Node) -> bool:
	var b =  _bleeding_of(body)
	if b != null and int(b.death_kind) in NO_RISE:
		return false
	var rd =  Bodies.ragdoll_of(body)
	if rd == null or not rd.bodies.has("head") or rd.gone_parts.has("head") or rd.gone_parts.has("neck"):
		return false
	for part in ["head", "neck", "chestU", "chestL", "waist", "pelvis"]:
		if rd.free_parts.has(part):
			return false
	return true


static func rise(body: TrainingDummy) -> Npc:
	if body == null or not is_instance_valid(body) or not Net.authority():
		return null
	var holder =  body.get_parent()
	if holder == null:
		return null
	var look: Dictionary = body.avatar.appearance.duplicate(true) if body is Npc else Appearance.DEFAULT.duplicate(true)
	look.zombie = STAGE
	look.zseed = randi()
	_drop_weapons(body)
	var pelvis =  body.ragdoll.part_position("pelvis")
	var head =  body.ragdoll.part_position("head")
	var flat =  Vector3(head.x - pelvis.x, 0.0, head.z - pelvis.z)
	var yaw =  atan2( - flat.x, - flat.z) if flat.length() > 0.05 else body.global_rotation.y
	var floor_y =  minf(pelvis.y, body.global_position.y)
	var z =  Npc.new()
	z.name = "Npc"
	z.preset = "zombie"
	z.profile = NpcProfile.roll("zombie")
	z.look = Appearance.normalize(look)
	var at =  Transform3D(Basis(Vector3.UP, yaw + PI), Vector3(pelvis.x, floor_y, pelvis.z))
	z.transform = (holder as Node3D).global_transform.affine_inverse() * at if holder is Node3D else at
	holder.add_child(z, true)
	NetItems.spawned(z, "npc_zombie", Vector3.INF)
	risen += 1
	_take_over(body, z)
	return z


static func _take_over(body: TrainingDummy, z: Npc) -> void :
	if not is_instance_valid(z) or z.controller == null:
		return
	if is_instance_valid(body) and body.ragdoll != null:
		z.controller.knock_down()
		var xfs =  {}
		for part in z.ragdoll.bodies:
			var src: RigidBody3D = body.ragdoll.bodies.get(part)
			if src != null:
				xfs[part] = src.global_transform
		z.ragdoll.place(xfs)
		NetHistory.copy_marks(body, z)
		var fx =  BloodFX.of(body)
		if fx != null:
			fx.clear_bodies(body.ragdoll.bodies.values())
		body.queue_free()
	z.controller.knock_out(0.3)


static func _drop_weapons(body: TrainingDummy) -> void :
	var npc =  body as Npc
	if npc == null or npc.hands == null or FpsRules.on:
		return
	var at =  body.ragdoll.part_position("chestL")
	for w in npc.hands.weapons:
		if w == null or w.def == null or w is FPFists or not Inventory.weapon_id(w.def.id):
			continue
		var rounds =  (w as FPWeapon).ammo if w is FPWeapon else 0
		var red =  w.build
		var xf =  Transform3D(Basis(Vector3.UP, randf() * TAU), at + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3)))
		var node =  DroppedWeapon.create(w.def.id, rounds, red, npc.hands, xf, Vector3(0.0, 0.5, 0.0), Vector3.ZERO)
		if node != null:
			NetItems.weapon_dropped(node)
