class_name NetLimbs
extends RefCounted

static var core: Object = Native.make(&"NetCore") if Native.net else null


static func write_body(w: NetWriter, rd: Ragdoll, loose: bool) -> void :
	if core != null:
		w.raw(core.body(rd, loose))
		return
	var names: Array = rd.bodies.keys()
	var mask =  0
	for i in names.size():
		if rd.is_free(names[i]):
			mask |= 1 << i
	w.u32(mask)
	if loose:
		var root =  (rd.bodies[names[0]] as Node3D).global_transform
		w.pos(root.origin)
		w.quat(root.basis.get_rotation_quaternion())
		for i in range(1, names.size()):
			if mask & (1 << i):
				continue
			var xf =  (rd.bodies[names[i]] as Node3D).global_transform
			w.rel(xf.origin - root.origin)
			w.quat(xf.basis.get_rotation_quaternion())
	for i in names.size():
		if mask & (1 << i) == 0:
			continue
		var xf =  (rd.bodies[names[i]] as Node3D).global_transform
		w.pos(xf.origin)
		w.quat(xf.basis.get_rotation_quaternion())


static func read_body(r: NetReader, count: int, loose: bool) -> Dictionary:
	if core != null:
		var out: Array = core.read_body(r.data_bytes, r.position(), count, loose)
		if int(out[0]) >= 0:
			r.seek(int(out[0]))
			return {"parts": out[1], "free": out[2]}
	var mask =  r.u32()
	var parts: Array[Transform3D] = []
	if loose:
		var origin =  r.pos()
		parts.append(Transform3D(Basis(r.quat()), origin))
		for i in range(1, count):
			if mask & (1 << i):
				parts.append(Transform3D.IDENTITY)
				continue
			var at =  origin + r.rel()
			parts.append(Transform3D(Basis(r.quat()), at))
	var free =  {}
	for i in count:
		if mask & (1 << i) == 0:
			continue
		var at =  r.pos()
		free[i] = Transform3D(Basis(r.quat()), at)
	return {"parts": parts, "free": free}


static func write_hang(w: NetWriter, rd: Ragdoll) -> void :
	var hang =  rd.hanging()
	w.buf.put_u8(hang.size())
	if hang.is_empty():
		return
	var names: Array = rd.bodies.keys()
	for p in hang:
		var xf =  (rd.bodies[p] as Node3D).global_transform
		w.u8(names.find(p))
		w.pos(xf.origin)
		w.quat(xf.basis.get_rotation_quaternion())


static func read_hang(r: NetReader) -> Dictionary:
	var out =  {}
	for n in r.u8():
		var i =  r.u8()
		var at =  r.pos()
		out[i] = Transform3D(Basis(r.quat()), at)
	return out


static func present_hang(rd: Ragdoll, a: Dictionary, b: Dictionary, k: float) -> void :
	var ha: Dictionary = a.get("hang", {})
	if ha.is_empty() and rd._net_hang.is_empty():
		return
	var hb: Dictionary = b.get("hang", {})
	var names: Array = rd.bodies.keys()
	var out =  {}
	for i in ha:
		if i >= names.size():
			continue
		var xa: Transform3D = ha[i]
		var xb: Transform3D = hb.get(i, xa)
		out[names[i]] = xa.interpolate_with(xb, k)
	rd.net_drive_hang(out)


static func present_free(rd: Ragdoll, a: Dictionary, b: Dictionary, k: float) -> void :
	var fa: Dictionary = a.get("free", {})
	if fa.is_empty():
		return
	var fb: Dictionary = b.get("free", {})
	var names: Array = rd.bodies.keys()
	var out =  {}
	for i in fa:
		if i >= names.size():
			continue
		var xa: Transform3D = fa[i]
		var xb: Transform3D = fb.get(i, xa)
		out[names[i]] = xa.interpolate_with(xb, k)
	rd.net_drive_free(out)
