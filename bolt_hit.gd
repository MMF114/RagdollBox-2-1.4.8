class_name BoltHit
extends RefCounted


static func material(body: Object) -> String:
	if body is DollPart:
		return "flesh"
	if body is ShootingTarget:
		return "target"
	var node =  body as Node
	if node == null:
		return "hard"
	if str(node.get_meta("ground", "")) in MapTextures.SOFT_GROUND:
		return "soil"
	if str(node.get_meta("tex", "")) == "plaster":
		return "plaster"
	match SurfaceFX.of(body):
		"wood":
			return "wood"
		"metal":
			return "metal"
		"armor_soft", "fabric":
			return "plaster"
	return "hard"


static var last =  {}


static func resolve(bolt: CrossbowBolt, hit: Dictionary, v: Vector3) -> void :
	var body: Object = hit.collider
	last = {"body": str(body.name) if body is Node else "-", "mat": material(body), "pos": hit.position, 
		"cos": - v.normalized().dot((hit.normal as Vector3).normalized()), "speed": v.length()}
	var pos: Vector3 = hit.position
	var n =  (hit.normal as Vector3).normalized()
	var speed =  v.length()
	var dir =  v / maxf(speed, 0.0001)
	var k =  clampf(speed / maxf(bolt.speed0, 1.0), 0.0, 1.4)
	var seed_v =  randi() | 1
	if body is DollPart:
		_flesh(bolt, body as DollPart, pos, n, dir, v, k, seed_v)
		return
	var mat =  material(body)
	var push =  CrossbowBolt.IMPULSE * k
	if body is PropArmor:
		(body as PropArmor).bolt(pos, dir, CrossbowBolt.POWER * k)
	if body is Vehicle or body is VehicleHitbox:
		body.take_round(pos, dir, push * 0.4)
	elif body != null and body.has_method("take_hit"):
		body.take_hit(pos, dir, push * 0.6)
	elif body is RigidBody3D and not (body as RigidBody3D).freeze:
		var rb =  body as RigidBody3D
		rb.apply_impulse(dir * push * 0.5, pos - rb.global_position)
	var surface =  SurfaceFX.of(body)
	WeaponFX.of(bolt).land_hit(bolt.peer, body, pos, n, dir, surface, 0.3 * k, seed_v, 
		0.0 if mat == "soil" or mat == "metal" else 0.3, true, -1.0, false, false, false, true)
	var cos_in =  clampf( - dir.dot(n), 0.0, 1.0)
	var depth =  float(CrossbowBolt.DEPTH.get(mat, 0.0)) * k
	if depth >= CrossbowBolt.MIN_STICK and cos_in >= float(CrossbowBolt.GRAZE.get(mat, 1.0)):
		StuckBolts.stick_at(body as Node3D, pos + dir * depth, dir, bolt._roll, bolt.by_ent, mat)
		return
	StuckBolts.bounce(pos, n, v, mat, bolt.by_ent)


static func _flesh(bolt: CrossbowBolt, part: DollPart, pos: Vector3, n: Vector3, dir: Vector3, v: Vector3, k: float, 
		seed_v: int) -> void :
	if Match.shields(bolt.peer, part):
		StuckBolts.bounce(pos, n, v * 0.4, "flesh", bolt.by_ent)
		return
	var power =  CrossbowBolt.POWER * k
	var depth =  CrossbowBolt.FLESH_DEPTH * k
	var armor =  {}
	var a =  DollArmor.of(part)
	if a != null:
		armor = a.decide(part, pos, dir, power, false)
		if not armor.is_empty():
			armor = a.arrow(armor, part, dir, power)
	var out =  int(armor.out) if not armor.is_empty() else -1
	var stop =  out == DollArmor.Out.STOP
	if out == DollArmor.Out.THROUGH:
		depth *= float(armor.get("depth_k", 0.5))
		power = float(armor.power)
	part.take_hit(pos, dir, CrossbowBolt.IMPULSE * k * (0.45 if stop else 1.0))
	NpcEvents.struck(bolt.by, part, pos)
	WeaponFX.of(bolt).land_hit(bolt.peer, part, pos, n, dir, "flesh", power, seed_v, 0.0, false, 
		clampf(depth, 0.01, 0.5), false, false, false, false, armor, true)
	if not is_instance_valid(part) or part.ragdoll == null:
		return
	if stop:
		var face =  pos - dir * float(armor.get("back", 0.0))
		if bool(armor.get("embed", false)):
			StuckBolts.stick_body(part, face + dir * float(armor.get("embed_d", CrossbowBolt.ARMOR_EMBED)), dir, bolt._roll, 
				bolt.by_ent, "armor")
		else:
			var an: Vector3 = armor.get("n_world", n)
			StuckBolts.bounce(face - dir * 0.01, an, v, "armor", bolt.by_ent)
		return
	StuckBolts.stick_body(part, pos + dir * depth, dir, bolt._roll, bolt.by_ent, "flesh")
