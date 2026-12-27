class_name NetRef
extends RefCounted

enum {NONE, STATIC, ENTITY, PART}


static func write(w: NetWriter, n: Node) -> bool:
	if n is DollPart:
		var part =  n as DollPart
		var ent =  Net.entity_of(part)
		if ent != 0 and part.ragdoll != null:
			w.u8(PART)
			w.u16(ent)
			w.u8(part.ragdoll.bodies.keys().find(part.part_name))
			return true
	elif n != null and n.has_meta("net_id"):
		w.u8(ENTITY)
		w.u16(int(n.get_meta("net_id")))
		return true
	elif n != null and n.has_meta("net_static"):
		w.u8(STATIC)
		w.u16(int(n.get_meta("net_static")))
		return true
	w.u8(NONE)
	return false


static func read(r: NetReader) -> Node:
	match r.u8():
		STATIC:
			var i =  r.u16()
			if i < Net.statics.size() and is_instance_valid(Net.statics[i]):
				return Net.statics[i]
		ENTITY:
			var e: NetEntity = Net.entities.get(r.u16())
			if e != null and e.alive():
				return e.node
		PART:
			var e: NetEntity = Net.entities.get(r.u16())
			var i =  r.u8()
			if e != null and e.alive() and e.ragdoll_of() != null:
				var names: Array = e.ragdoll_of().bodies.keys()
				if i < names.size():
					return e.ragdoll_of().bodies[names[i]]
	return null


static func draw_parent(n: Node) -> Node3D:
	var part =  n as DollPart
	if part != null and part.ragdoll != null and part.ragdoll.avatar != null:
		return part.ragdoll.avatar.part(part.part_name)
	return n as Node3D


static func collider_of_drawn(parent: Node) -> Node:
	if parent is CollisionObject3D:
		return parent
	for id in Net.entities:
		var rd =  (Net.entities[id] as NetEntity).ragdoll_of()
		if rd == null or rd.avatar == null:
			continue
		for part in rd.bodies:
			if rd.avatar.part(part) == parent:
				return rd.bodies[part]
	return null
