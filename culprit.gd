class_name Culprit
extends RefCounted

const LIFE =  4.0
const NEAR =  0.9
const GAP =  0.5

static var _marks =  {}
static var _said =  {}


static func hold(body: Node, who: Node3D) -> void :
	_put(body, who, INF)


static func thrown(body: Node, who: Node3D) -> void :
	_put(body, who, _now() + LIFE)


static func _put(body: Node, who: Node3D, until: float) -> void :
	var key =  _key(body)
	if key == null or who == null or not is_instance_valid(who) or not Net.authority():
		return
	_marks[key.get_instance_id()] = [key, who, until]
	if _marks.size() > 32:
		_trim()


static func of(o: Object) -> Node3D:
	if o == null or not is_instance_valid(o):
		return null
	if o is Vehicle:
		return (o as Vehicle).culprit()
	var key =  _key(o as Node)
	if key == null:
		return null
	var e: Variant = _marks.get(key.get_instance_id())
	if e == null or _now() > float(e[2]) or not is_instance_valid(e[1]):
		return null
	return e[1] as Node3D


static func near(at: Vector3) -> Node3D:
	var now =  _now()
	for id in _marks:
		var e: Array = _marks[id]
		if now > float(e[2]) or not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
			continue
		var key =  e[0] as Node
		if key is Ragdoll:
			var rd =  key as Ragdoll
			for part in rd.bodies:
				if (rd.bodies[part] as DollPart).global_position.distance_to(at) <= NEAR * 0.5:
					return e[1] as Node3D
		elif key is Node3D and (key as Node3D).global_position.distance_to(at) <= NEAR:
			return e[1] as Node3D
	return null


static func spaced(victim: Node, who: Node) -> bool:
	var k =  "%d:%d" % [victim.get_instance_id(), who.get_instance_id()]
	var now =  _now()
	if now - float(_said.get(k, - INF)) < GAP:
		return false
	_said[k] = now
	if _said.size() > 64:
		for key in _said.keys():
			if now - float(_said[key]) >= GAP:
				_said.erase(key)
	return true


static func _key(n: Node) -> Node:
	if n == null or not is_instance_valid(n):
		return null
	if n is DollPart:
		return (n as DollPart).ragdoll
	return n


static func _trim() -> void :
	var now =  _now()
	for id in _marks.keys():
		var e: Array = _marks[id]
		if now > float(e[2]) or not is_instance_valid(e[0]) or not is_instance_valid(e[1]):
			_marks.erase(id)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
