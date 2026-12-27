class_name ZombieBite
extends RefCounted

const POWER =  0.35
const DEPTH =  0.025
const IMPULSE =  9.0
const GASH_LEN =  0.045
const GASH_WIDTH =  0.011
const SOUND =  "gore_chunk"
const BITE_SOUND =  "zombie_bite"
const SOUND_DB =  -6.0
const CLAW_POWER =  0.22
const CLAW_DEPTH =  0.012
const CLAW_LEN =  0.09
const CLAW_WIDTH =  0.006
const CLAW_GAP =  0.022
const PREFER =  ["neck", "farmL", "farmR", "uarmL", "uarmR", "chestU", "head", "shinL", "shinR", "handL", "handR"]


static func nearest_part(rd: Ragdoll, at: Vector3) -> String:
	var best =  ""
	var best_d =  INF
	for part in rd.bodies:
		if rd.gone_parts.has(part):
			continue
		var d =  at.distance_to(rd.part_position(part)) - (0.04 if part in PREFER else 0.0)
		if d < best_d:
			best_d = d
			best = part
	return best


static func bite(z: Node3D, target: Node3D, at: Vector3) -> bool:
	if z == null or target == null or not is_instance_valid(target) or not Net.authority():
		return false
	if not _may_hurt(z, target):
		return false
	var rd =  Bodies.ragdoll_of(target)
	if rd == null:
		return false
	var part =  nearest_part(rd, at)
	var body =  rd.body(part) as DollPart
	if body == null:
		return false
	var mouth =  Bodies.eye(z) + Vector3.DOWN * 0.08
	var c =  body.global_position
	var dir =  (c - mouth).normalized() if c.distance_to(mouth) > 0.01 else - z.global_basis.z
	var point =  _surface(body, mouth, dir)
	var normal =  - dir
	var hold =  ZombieHold.of(target)
	var push =  Vector3(dir.x, maxf(dir.y, 0.0), dir.z)
	if (hold == null or hold.zombie != z or hold.kind != ZombieHold.Kind.STAND) and push.length() > 0.2:
		FPMelee.blow(body, point, push.normalized(), IMPULSE * push.length())
	NpcEvents.struck(z, body, point)
	var hit_seed =  randi() | 1
	var cause_was =  ModScripts.cause_in("bite")
	var armor =  WeaponFX.of(z).land_hit(0, body, point, normal, dir, "flesh", POWER, hit_seed, 0.0, false, DEPTH)
	ModScripts.cause_out(cause_was)
	if not armor.is_empty() and int(armor.out) == DollArmor.Out.STOP:
		Sfx.play_at(body, SOUND, SOUND_DB - 6.0, "impact")
		NetItems.sound_at(point, SOUND, SOUND_DB - 6.0, "impact")
		return true
	var impacts =  rd.get_node_or_null("Impacts") as DollImpacts
	if impacts != null:
		var along =  z.global_basis.x - normal * z.global_basis.x.dot(normal)
		impacts.cut(part, point, normal, along.normalized(), GASH_LEN, GASH_WIDTH)
	Sfx.play_at(body, BITE_SOUND, SOUND_DB, "impact")
	NetItems.sound_at(point, BITE_SOUND, SOUND_DB, "impact")
	ZombieInfection.mark(target)
	return true


static func zombie_of(holder: Node) -> Node3D:
	var n =  NpcEvents.who(holder as Node3D)
	return n if n != null and Bodies.zombie(n) else null


static func _may_hurt(z: Node3D, target: Node3D) -> bool:
	if (z is Player or target is Player) and Bodies.zombie(z) and Bodies.zombie(target):
		return false
	var zp =  z as Player
	if zp == null or not (target is Player) or not Net.active():
		return true
	return RoomRules.allowed(zp.peer, "pvp")


static func claw(z: Node3D, body: Object, point: Vector3, normal: Vector3, dir: Vector3) -> void :
	var part =  body as DollPart
	if z == null or part == null or part.ragdoll == null or not Net.authority():
		return
	var victim =  NpcEvents.victim_of(part)
	if victim != null and not _may_hurt(z, victim):
		return
	var along =  dir - normal * dir.dot(normal)
	along = along.normalized() if along.length() > 0.001 else z.global_basis.x
	var into =  - normal
	var hit_seed =  randi() | 1
	var cause_was =  ModScripts.cause_in("bite")
	var armor =  WeaponFX.of(z).land_hit(0, part, point, normal, into, "flesh", CLAW_POWER, hit_seed, 0.0, false, 
		CLAW_DEPTH)
	ModScripts.cause_out(cause_was)
	if not armor.is_empty() and int(armor.out) == DollArmor.Out.STOP:
		return
	var impacts =  part.ragdoll.get_node_or_null("Impacts") as DollImpacts
	if impacts == null:
		return
	var side =  along.cross(normal).normalized()
	for k in [-1.0, 0.0, 1.0]:
		impacts.cut(part.part_name, point + side * CLAW_GAP * k, normal, along, CLAW_LEN * (0.8 if k != 0.0 else 1.0), CLAW_WIDTH)


static func _surface(body: DollPart, from: Vector3, dir: Vector3) -> Vector3:
	var q =  PhysicsRayQueryParameters3D.create(from, from + dir * 1.5)
	q.collide_with_areas = false
	var hit =  body.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit.collider == body:
		return hit.position
	return body.global_position - dir * 0.06
