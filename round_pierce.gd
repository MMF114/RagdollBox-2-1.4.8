


class_name RoundPierce
extends RefCounted

const LAYERS =  4
const MIN_K =  0.1
const SKIN =  0.002
const MIN_THICK =  0.0001
const STEP =  0.005
const HOLLOW_PROBE =  3.0
const BACK_TRIES =  6


static func pierceable(body: Object) -> bool:
	if body == null or not (body is CollisionObject3D):
		return false
	if body is Vehicle or body is VehicleHitbox or body is CharacterBody3D:
		return false
	return true


static func chain(space: PhysicsDirectSpaceState3D, muzzle: Vector3, dir: Vector3, hit: Dictionary, s: float, 
		power: float, reach: float, statics_only: bool) -> Array:
	var out: Array = []
	if s <= 0.0 or hit.is_empty():
		return out
	var k =  1.0
	var cur =  hit
	for _i in LAYERS:
		var body: Object = cur.get("collider")
		if not pierceable(body):
			break
		var entry: Vector3 = cur.position
		var key =  PhysMat.of(body)
		var room =  PhysMat.depth(key, s * k)
		var exit =  {}
		var thick =  0.0
		var worn_k =  -1.0
		if body is DollPart:
			exit = _flesh_exit(body as DollPart, entry, dir, power * k)
			if exit.is_empty():
				break
			thick = entry.distance_to(exit.position)
		elif body is PropArmor:
			worn_k = (body as PropArmor).pass_k(entry, dir, power * k)
			if worn_k <= 0.0:
				break
			exit = _exit(space, body, entry, dir, HOLLOW_PROBE + SKIN)
			if exit.is_empty():
				break
		else:
			var shell =  PhysMat.shell_of(body)
			exit = _exit(space, body, entry, dir, (HOLLOW_PROBE if shell > 0.0 else room) + SKIN)
			if exit.is_empty():
				break
			thick = entry.distance_to(exit.position)
			if shell > 0.0:
				thick = minf(thick, 2.0 * shell)
		if worn_k < 0.0 and thick >= room:
			break
		var k_out =  k * worn_k if worn_k >= 0.0 else k * (1.0 - thick / room)
		if k_out < MIN_K:
			break
		var start: Vector3 = (exit.position as Vector3) + dir * STEP
		var left =  reach - (start - muzzle).dot(dir)
		var nxt =  {}
		if left > STEP:
			nxt = _cast(space, start, dir, left, body)
			if statics_only and not nxt.is_empty() and not (nxt.collider is StaticBody3D):
				nxt = {}
		out.append({"body": body, "key": key, "exit": exit.position, "exit_n": exit.normal, "k_in": k, 
			"k_out": k_out, "hit": nxt, "flesh": body is DollPart})
		if nxt.is_empty():
			break
		k = k_out
		cur = nxt
	return out


static func _flesh_exit(part: DollPart, entry: Vector3, dir: Vector3, power: float) -> Dictionary:
	if not BloodSpray.exits(part.part_name, power):
		return {}
	var e =  BloodSpray.exit_of(part, entry, dir)
	if e.is_empty():
		return {}
	var armor =  DollArmor.of(part)
	if armor != null and (armor.covers(part, entry, dir) or armor.covers(part, e[0] as Vector3, - dir)):
		return {}
	return {"position": e[0], "normal": e[1]}


static func _exit(space: PhysicsDirectSpaceState3D, body: Object, entry: Vector3, dir: Vector3, probe: float) -> Dictionary:
	var a =  entry + dir * SKIN
	var fwd =  space.intersect_ray(PhysicsRayQueryParameters3D.create(a, entry + dir * probe))
	var stop =  probe
	if not fwd.is_empty():
		var n: Vector3 = fwd.normal
		if fwd.collider == body and (n.dot(dir) > 0.0 or _concave(body, int(fwd.shape))):
			return {"position": fwd.position, "normal": n if n.dot(dir) > 0.0 else - n}
		stop = entry.distance_to(fwd.position) - SKIN
	if stop <= SKIN * 2.0:
		return {}
	var back =  PhysicsRayQueryParameters3D.create(entry + dir * stop, entry)
	var skip: Array[RID] = []
	for _i in BACK_TRIES:
		back.exclude = skip
		var h =  space.intersect_ray(back)
		if h.is_empty():
			return {}
		if h.collider == body:
			if entry.distance_to(h.position) <= MIN_THICK:
				return {}
			return {"position": h.position, "normal": h.normal}
		skip.append(h.rid)
	return {}


static func _concave(body: Object, shape: int) -> bool:
	var co =  body as CollisionObject3D
	var owner_id =  co.shape_find_owner(shape)
	if owner_id < 0 or co.shape_owner_get_shape_count(owner_id) == 0:
		return false
	var sh =  co.shape_owner_get_shape(owner_id, 0)
	return sh is ConcavePolygonShape3D or sh is HeightMapShape3D


static func _cast(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, length: float, skip_body: Object) -> Dictionary:
	var inside =  _inside(space, from, dir, skip_body)
	if not inside.is_empty():
		return inside
	var q =  PhysicsRayQueryParameters3D.create(from, from + dir * length)
	var skip: Array[RID] = [(skip_body as CollisionObject3D).get_rid()]
	q.exclude = skip
	var hit =  DollArmor.past(space, q, space.intersect_ray(q))
	while not hit.is_empty() and hit.collider is CharacterBody3D and skip.size() < 16:
		skip.append(hit.rid)
		q.exclude = skip
		hit = DollArmor.past(space, q, space.intersect_ray(q))
	return hit


static func _inside(space: PhysicsDirectSpaceState3D, at: Vector3, dir: Vector3, skip_body: Object) -> Dictionary:
	var q =  PhysicsPointQueryParameters3D.new()
	q.position = at
	q.exclude = [(skip_body as CollisionObject3D).get_rid()]
	var own: Ragdoll = (skip_body as DollPart).ragdoll if skip_body is DollPart else null
	for h: Dictionary in space.intersect_point(q, 8):
		var c: Object = h.get("collider")
		if c == null or c is CharacterBody3D or DollArmor.is_armor_hit(h):
			continue
		if own != null and c is DollPart and (c as DollPart).ragdoll == own:
			continue
		return {"collider": c, "collider_id": h.get("collider_id", 0), "rid": h.get("rid", RID()), "shape": h.get("shape", 0), 
			"position": at, "normal": - dir}
	return {}
