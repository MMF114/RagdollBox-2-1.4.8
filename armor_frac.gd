class_name ArmorFrac
extends RefCounted

const DIR =  "res://resources/model/armor/frac/"
const PARTS =  ["chestL", "head", "uarmL", "uarmR"]
const HOLE_TAKE =  0.75
const HOLE_REACH =  2.4
const HOLE_HIT =  0.9
const DENT_REACH =  0.075
const DENT_HIT =  0.8
const SCRATCH_HIT =  0.3
const WEAR_GROW =  1.5
const BREAK_AT =  0.75
const BREAK_HIT =  0.5
const BREAK_LUCK =  0.5
const BREAK_WEAR =  0.2
const MOVE_MIN =  0.04
const TILT =  [0.5, 0.55, 0.3]
const TILT_CAP =  [0.3, 0.32, 0.18]
const PUSH =  [0.012, 0.014, 0.016]
const SINK_CAP =  1.2
const EDGE =  0.5
const REACH_MAX =  0.28
const CACHE_MAX =  2048

static var _cache =  {}

var mesh: ArrayMesh
var count =  0
var sites =  PackedVector3Array()
var outs =  PackedVector3Array()
var nbr: Array = []
var cell =  0.05
var key =  0
var _near =  {}
var _ident =  PackedFloat32Array()


static func of(id: String, part: String) -> ArmorFrac:
	var k =  id + "__" + part
	if _cache.has(k):
		return _cache[k]
	var f: ArmorFrac = null
	var path =  DIR + k + ".res"
	if ResourceLoader.exists(path):
		var m =  load(path) as ArrayMesh
		if m != null and m.has_meta("sites"):
			f = ArmorFrac.new()
			f._setup(m, ArmorKit.index_of(id) * 8 + PARTS.find(part))
	_cache[k] = f
	return f


func _setup(m: ArrayMesh, k: int) -> void :
	mesh = m
	key = k
	sites = m.get_meta("sites")
	outs = m.get_meta("outs")
	cell = float(m.get_meta("cell"))
	var g_starts: PackedInt32Array = m.get_meta("g_starts")
	var w_j: PackedInt32Array = m.get_meta("w_j")
	count = sites.size()
	var links: Array = []
	for i in count:
		links.append({})
	for i in count:
		for g in range(g_starts[i], g_starts[i + 1]):
			var j =  w_j[g]
			(links[i] as Dictionary)[j] = true
			(links[j] as Dictionary)[i] = true
	for i in count:
		var l =  PackedInt32Array((links[i] as Dictionary).keys())
		l.sort()
		nbr.append(l)
	_ident.resize(count * 16)
	for i in count:
		_ident[i * 16] = 1.0
		_ident[i * 16 + 5] = 1.0
		_ident[i * 16 + 10] = 1.0


func _around(p: Vector3) -> Array:
	var k =  Vector3i(roundi(p.x * 10000.0), roundi(p.y * 10000.0), roundi(p.z * 10000.0))
	var got: Variant = _near.get(k)
	if got != null:
		return got
	var pairs: Array[Vector2] = []
	for i in count:
		var dd =  sites[i].distance_to(p)
		if dd <= REACH_MAX:
			pairs.append(Vector2(dd, i))
	pairs.sort()
	var ids =  PackedInt32Array()
	var ds =  PackedFloat32Array()
	for v in pairs:
		ids.append(int(v.y))
		ds.append(v.x)
	if _near.size() >= CACHE_MAX:
		_near.clear()
	var out =  [ids, ds]
	_near[k] = out
	return out


func _h(i: int, k: int) -> float:
	return VoxelMesh.hash3(i, k, key, 29)


static func _q(x: float, k: float) -> float:
	return float(roundi(x * k)) / k


func _bowl(h: PackedFloat32Array, tv: PackedVector3Array, ids: PackedInt32Array, ds: PackedFloat32Array, p: Vector3, 
		reach: float, hit: float) -> void :
	for n in ids.size():
		if ds[n] > reach:
			return
		var i =  ids[n]
		var k =  hit * (1.0 - ds[n] / reach)
		h[i] += k
		var to =  p - sites[i]
		to -= outs[i] * to.dot(outs[i])
		if to.length() > cell * 0.25:
			tv[i] += outs[i].cross(to.normalized()) * k


func nearest(p: Vector3) -> Vector2:
	var ar =  _around(p)
	var ids: PackedInt32Array = ar[0]
	var ds: PackedFloat32Array = ar[1]
	if ids.is_empty() or ds[0] > cell * 2.0:
		return Vector2(-1.0, INF)
	return Vector2(float(ids[0]), ds[0])


func merge(st: Dictionary, was: PackedByteArray) -> PackedByteArray:
	var gone: PackedByteArray = st.gone
	var blood: PackedFloat32Array = st.blood
	var out =  was.duplicate()
	if out.size() != count:
		out.resize(count)
		out.fill(0)
		for i in mini(was.size(), count):
			out[i] = was[i]
	for i in count:
		if gone[i] != 0:
			out[i] = maxi(out[i], 1 + roundi(clampf(blood[i], 0.0, 1.0) * 254.0))
	return out


static func any(lost: PackedByteArray) -> bool:
	for v in lost:
		if v != 0:
			return true
	return false


func damage(marks: PackedVector4Array, info: PackedVector4Array, hp: float, mx: float, offset: Vector3, 
		rating: float, lost =  PackedByteArray()) -> Dictionary:
	var h =  PackedFloat32Array()
	var tv =  PackedVector3Array()
	var gone =  PackedByteArray()
	var blood =  PackedFloat32Array()
	h.resize(count)
	tv.resize(count)
	gone.resize(count)
	blood.resize(count)
	for i in mini(lost.size(), count):
		if lost[i] != 0:
			gone[i] = 1
			blood[i] = float(lost[i] - 1) / 254.0
	var wear =  1.0 - clampf(_q(hp, 10.0) / maxf(mx, 0.001), 0.0, 1.0)
	var grow =  1.0 + WEAR_GROW * wear
	for k in mini(marks.size(), info.size()):
		var m =  marks[k]
		var p =  Vector3(_q(m.x, 10000.0), _q(m.y, 10000.0), _q(m.z, 10000.0)) - offset
		var r =  _q(m.w, 2000.0)
		var kind =  int(info[k].x)
		var ar =  _around(p)
		var ids: PackedInt32Array = ar[0]
		var ds: PackedFloat32Array = ar[1]
		if ids.is_empty() or ds[0] > cell * 2.0:
			continue
		var near =  ids[0]
		if kind == DollArmor.Mark.HOLE:
			var bl =  _q(info[k].w, 255.0)
			gone[near] = 1
			blood[near] = maxf(blood[near], bl)
			for n in ids.size():
				if ds[n] > r * HOLE_TAKE:
					break
				gone[ids[n]] = 1
				blood[ids[n]] = maxf(blood[ids[n]], bl)
			_bowl(h, tv, ids, ds, p, minf(maxf(r * HOLE_REACH, cell * 1.2) * grow, REACH_MAX), HOLE_HIT)
		elif kind == DollArmor.Mark.DENT:
			var s =  clampf(_q(info[k].y, 100.0) / maxf(rating, 0.01), 0.25, 1.0)
			h[near] += DENT_HIT * s * 0.5
			_bowl(h, tv, ids, ds, p, minf(DENT_REACH * grow, REACH_MAX), DENT_HIT * s)
		else:
			h[near] += SCRATCH_HIT
	if _q(hp, 10.0) <= 0.0:
		for i in count:
			if BREAK_HIT * minf(h[i], 1.0) + BREAK_LUCK * _h(i, 2) + BREAK_WEAR * _h(i, 1) > BREAK_AT:
				gone[i] = 1
		for i in count:
			if gone[i] != 0 or (nbr[i] as PackedInt32Array).is_empty():
				continue
			var held =  false
			for j in nbr[i] as PackedInt32Array:
				if gone[j] == 0:
					held = true
					break
			if not held:
				gone[i] = 1
	return {"d": h, "t": tv, "gone": gone, "blood": blood}


func _move(i: int, h: float, t: Vector3, mat: int) -> Transform3D:
	var out =  outs[i]
	var b =  Basis()
	var pivot =  sites[i]
	var ang =  minf(t.length() * float(TILT[mat]), float(TILT_CAP[mat]))
	if ang > 0.001:
		var axis =  t.normalized()
		b = Basis(axis, ang)
		pivot -= axis.cross(out) * cell * EDGE
	var sink =  minf(h, SINK_CAP) * float(PUSH[mat])
	return Transform3D(b, pivot - b * pivot - out * sink)


func texels(st: Dictionary, mat: int) -> PackedFloat32Array:
	var f =  _ident.duplicate()
	var d: PackedFloat32Array = st.d
	var tv: PackedVector3Array = st.t
	var gone: PackedByteArray = st.gone
	var blood: PackedFloat32Array = st.blood
	for i in count:
		var o =  i * 16
		f[o + 14] = blood[i]
		if gone[i] != 0:
			f[o + 12] = 1.0
			continue
		if d[i] < MOVE_MIN and tv[i].length() * float(TILT[mat]) < 0.01:
			continue
		var xf =  _move(i, d[i], tv[i], mat)
		var b =  xf.basis
		f[o] = b.x.x
		f[o + 1] = b.y.x
		f[o + 2] = b.z.x
		f[o + 3] = xf.origin.x
		f[o + 4] = b.x.y
		f[o + 5] = b.y.y
		f[o + 6] = b.z.y
		f[o + 7] = xf.origin.y
		f[o + 8] = b.x.z
		f[o + 9] = b.y.z
		f[o + 10] = b.z.z
		f[o + 11] = xf.origin.z
	return f


static func push_tex(mat: ShaderMaterial, data: PackedFloat32Array, rows: int) -> void :
	var img =  Image.create_from_data(4, rows, false, Image.FORMAT_RGBAF, data.to_byte_array())
	var tex =  mat.get_shader_parameter("frag_xf") as ImageTexture
	if tex != null and tex.get_height() == rows:
		tex.update(img)
	else:
		mat.set_shader_parameter("frag_xf", ImageTexture.create_from_image(img))


static func intact(hp: float, mx: float, marks: PackedVector4Array) -> bool:
	return marks.is_empty() and hp >= mx


static func dress(mi: MeshInstance3D, id: String, part: String, hp: float, mx: float, marks: PackedVector4Array, 
		info: PackedVector4Array, lost =  PackedByteArray()) -> void :
	var f =  of(id, part)
	if f == null or (intact(hp, mx, marks) and not any(lost)):
		show(mi, id, part, {})
		return
	var d =  ArmorKit.def(id)
	show(mi, id, part, f.damage(marks, info, hp, mx, DollGeometry.PARTS[part].rest_center, float(d.rating), lost))


static func show(mi: MeshInstance3D, id: String, part: String, st: Dictionary) -> void :
	var mat =  mi.material_override as ShaderMaterial
	var f =  of(id, part)
	if f == null or mat == null or st.is_empty():
		mi.mesh = ArmorKit.mesh(id, part)
		if mat != null:
			mat.set_shader_parameter("fractured", false)
		return
	if mi.mesh != f.mesh:
		mi.mesh = f.mesh
	push_tex(mat, f.texels(st, int(ArmorKit.def(id).mat)), f.count)
	mat.set_shader_parameter("fractured", true)
