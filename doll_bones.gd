class_name DollBones
extends RefCounted

const DATA =  "res://resources/anatomy/bones.res"
const BONE =  Color8(242, 241, 230)
const BONE_DARK =  Color8(214, 208, 190)
const MARROW =  Color8(106, 43, 42)
const MARROW_SHARE =  0.55

static var _data: DollBonesData
static var _slabs =  {}


class Buf:
	var v =  PackedVector3Array()
	var n =  PackedVector3Array()
	var c =  PackedColorArray()

	func tri(a: Vector3, b: Vector3, cc: Vector3, out: Vector3, col: Color) -> void :
		var nrm =  (b - a).cross(cc - a)
		if nrm.length_squared() < 1e-14:
			return
		if nrm.dot(out) > 0.0:
			v.append(a)
			v.append(cc)
			v.append(b)
		else:
			v.append(a)
			v.append(b)
			v.append(cc)
		var face =  out.normalized()
		var lin =  col.srgb_to_linear()
		for i in 3:
			n.append(face)
			c.append(lin)

	func add(o: Buf) -> void :
		v.append_array(o.v)
		n.append_array(o.n)
		c.append_array(o.c)

	func commit() -> ArrayMesh:
		var m =  ArrayMesh.new()
		if v.is_empty():
			return m
		var arrays =  []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return m


static func triangles(part: String) -> PackedVector3Array:
	if _data == null:
		_data = load(DATA) as DollBonesData
	if _data == null:
		return PackedVector3Array()
	return _data.parts.get(part, PackedVector3Array())


static func clip(tris: PackedVector3Array, planes: Array) -> Array:
	var cur =  tris
	var loops: Array = []
	for pl in planes:
		var res =  _clip_plane(cur, pl[0], float(pl[1]))
		cur = res[0]
		if bool(pl[2]):
			loops.append([pl[0], pl[1], res[1]])
	return [cur, loops]


static func _clip_plane(tris: PackedVector3Array, n: Vector3, d: float) -> Array:
	var out =  PackedVector3Array()
	var edges =  PackedVector3Array()
	for t in range(0, tris.size(), 3):
		var poly: Array[Vector3] = [tris[t], tris[t + 1], tris[t + 2]]
		var kept: Array[Vector3] = []
		var cut: Array[Vector3] = []
		for i in 3:
			var a =  poly[i]
			var b =  poly[(i + 1) % 3]
			var da =  a.dot(n) - d
			var db =  b.dot(n) - d
			if da <= 0.0:
				kept.append(a)
			if (da <= 0.0) != (db <= 0.0):
				var p =  a.lerp(b, da / (da - db))
				kept.append(p)
				cut.append(p)
		for i in range(1, kept.size() - 1):
			out.append(kept[0])
			out.append(kept[i])
			out.append(kept[i + 1])
		if cut.size() == 2:
			edges.append(cut[0])
			edges.append(cut[1])
	return [out, edges]


static func box_planes(half: Vector3, open: Array, slack =  0.0) -> Array:
	var planes: Array = []
	for a in 3:
		for sgn in [-1.0, 1.0]:
			var key =  Vector2i(a, int(sgn))
			if open.has(key):
				continue
			var n =  Vector3.ZERO
			n[a] = sgn
			planes.append([n, half[a] + slack, false])
	return planes


static func emit(buf: Buf, tris: PackedVector3Array, shift: Vector3, rng: RandomNumberGenerator) -> void :
	for t in range(0, tris.size(), 3):
		var a =  tris[t] + shift
		var b =  tris[t + 1] + shift
		var c =  tris[t + 2] + shift
		var nrm =  (b - a).cross(c - a)
		if nrm.length_squared() < 1e-14:
			continue
		nrm = - nrm.normalized()
		var col =  BONE.lerp(BONE_DARK, rng.randf() * 0.5).srgb_to_linear()
		buf.v.append(a)
		buf.v.append(b)
		buf.v.append(c)
		for i in 3:
			buf.n.append(nrm)
			buf.c.append(col)


static func cap(buf: Buf, edges: PackedVector3Array, n: Vector3, shift: Vector3) -> void :
	if edges.size() < 6:
		return
	var c =  Vector3.ZERO
	for e in edges:
		c += e
	c /= float(edges.size())
	for i in range(0, edges.size(), 2):
		var a =  edges[i] + shift
		var b =  edges[i + 1] + shift
		var cc =  c + shift
		var ia =  cc.lerp(a, MARROW_SHARE)
		var ib =  cc.lerp(b, MARROW_SHARE)
		buf.tri(a, b, ib, n, BONE)
		buf.tri(a, ib, ia, n, BONE)
		buf.tri(ia, ib, cc, n, MARROW)


static func extent(tris: PackedVector3Array, n: Vector3) -> float:
	var top =  - INF
	for v in tris:
		top = maxf(top, v.dot(n))
	return top


static func slab(part: String, axis: Vector3, from: float, to: float) -> Array:
	var key =  [part, axis, from, to]
	if not _slabs.has(key):
		_slabs[key] = _slab(part, axis, from, to)
	return _slabs[key]


static func _slab(part: String, axis: Vector3, from: float, to: float) -> Array:
	var tris =  triangles(part)
	if tris.is_empty():
		return []
	var res =  clip(tris, [[axis, to, true], [ - axis, - from, true]])
	var kept: PackedVector3Array = res[0]
	if kept.size() < 9:
		return []
	var c =  Vector3.ZERO
	for v in kept:
		c += v
	c /= float(kept.size())
	return [kept, res[1], c]
