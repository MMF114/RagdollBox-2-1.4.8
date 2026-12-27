class_name AchCredit
extends RefCounted

const LIFE =  60.0

static var by: Node3D
static var shot =  0
static var from =  Vector3.INF
static var gun =  false
static var _serial =  0


static func push(attacker: Node, muzzle =  Vector3.INF, key =  0, is_gun =  false) -> Array:
	var was =  [by, shot, from, gun]
	by = attacker as Node3D if is_instance_valid(attacker) else null
	if key == 0:
		_serial += 1
		key = _serial
	shot = key
	from = muzzle
	gun = is_gun
	return was


static func keep(attacker_id: int, key: int, muzzle: Vector3, is_gun: bool) -> Array:
	var was =  [by, shot, from, gun]
	var o: Object = instance_from_id(attacker_id) if attacker_id != 0 else null
	by = o as Node3D if is_instance_valid(o) else null
	shot = key
	from = muzzle
	gun = is_gun
	return was


static func pop(was: Array) -> void :
	by = was[0] as Node3D if is_instance_valid(was[0]) else null
	shot = int(was[1])
	from = was[2]
	gun = bool(was[3])


static func id() -> int:
	return by.get_instance_id() if is_instance_valid(by) else 0


static func net_key(peer: int, shot_id: int) -> int:
	return (peer << 24) ^ (shot_id & 16777215) ^ 1073741824


static func mark(part: String, at: Vector3) -> Array:
	if not is_instance_valid(by):
		return []
	var d =  from.distance_to(at) if from != Vector3.INF else -1.0
	return [by.get_instance_id(), shot, d, part, now(), ModScripts.cause_weapon, gun]


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0
