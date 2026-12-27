


























class_name DollVoxels
extends RefCounted




const SIZES =  [0.06, 0.045, 0.034, 0.025]
const LEVEL_NAMES =  ["低", "中", "高", "极高"]


const MAX_AXIS =  14

const MASK32 =  4294967295





const SUBS =  [1, 2, 3, 4]
const SMOOTH_NAMES =  ["方块", "低", "中", "高"]




const FACE_N =  [
	Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), 
	Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), 
]
const FACE_C =  [
	[Vector3i(1, 0, 1), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(1, 1, 1)], 
	[Vector3i(0, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 0)], 
	[Vector3i(0, 1, 1), Vector3i(1, 1, 1), Vector3i(1, 1, 0), Vector3i(0, 1, 0)], 
	[Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 0, 1), Vector3i(0, 0, 1)], 
	[Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(0, 1, 1)], 
	[Vector3i(1, 0, 0), Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0)], 
]

const LIP =  Color(0.4452, 0.2502, 0.2502)
const RED =  Color(0.1812, 0.0015, 0.0015)
const RED2 =  Color(0.1529, 0.0116, 0.011)
const FLESH =  Color(0.0782, 0.0052, 0.0048)
const DEEP =  Color(0.0497, 0.004, 0.006)
const MARROW =  Color(0.1441, 0.0242, 0.0232)
const BONE =  Color(0.8879, 0.8796, 0.7913)
const DIPLOE =  Color(0.5647, 0.2874, 0.2159)
const BONE_STAINED =  Color(0.5699, 0.4845, 0.4359)
const GREY_A =  Color(0.402, 0.1946, 0.1683)
const GREY_B =  Color(0.305, 0.1384, 0.1221)
const GREY_C =  Color(0.2159, 0.0931, 0.0844)
const PALE_A =  Color(0.5647, 0.3712, 0.305)
const PALE_B =  Color(0.4678, 0.2874, 0.2384)
const SOAK_CORTEX =  0.58
const SOAK_WHITE =  0.5
const LIP_DEPTH =  0.004
const RED_DEPTH =  0.03
const RED2_DEPTH =  0.055
const FLESH_DEPTH =  0.09
const MARROW_SHARE =  0.5
const FACET_JITTER =  0.16
const STAIN_DARK =  0.62
const STAIN_RED =  0.3
const STAIN_SOAK_FROM =  0.08



const WOBBLE =  0.15




const GATE0 =  0.85
const GATE1 =  1.5


const MAX_MOVE =  1.15
const DENT =  0.18
const DENT_MAX =  0.007
const DENT_TILT =  0.6
const DENT_REACH =  1.0
const DENT_MASK =  0.002
const STAIN_REACH =  1.6
const STAIN_JITTER =  0.5
const STAIN_GRAIN =  0.022
const RING_OPEN =  2
const RING_DRAW =  3

var part: String
var size: Vector3
var offset =  Vector3.ZERO
var dims: Vector3i
var vox: Vector3


var skin_dims: Vector3i
var present: PackedByteArray
var removed =  0










var cuts: Array = []
var anchors: Dictionary = {}
var base: Color
var skin: Color
var cloth_t =  0.0
var skin_t =  0.0
var fat_t =  0.0
var bone_r =  0.0
var bone_axis =  Vector3.ZERO
var organs =  PackedFloat32Array()
var seed_v =  0

var sub =  3



var built: Array = []
var build_ms =  0.0
var shifted =  false














var skin_gone: Array = []
var skin_done =  0


var skin_fresh: Array = []



var _v =  PackedVector3Array()
var _n =  PackedVector3Array()
var _c =  PackedColorArray()



var _vn =  0


var _cd =  0.0
var _cp =  Vector3.ZERO
var _cr =  0.0
var _cidx =  -1
var _slope =  0.0
var _away =  Vector3.ZERO
var _stain =  0.0
var _bare_ring: Array = []
var _covbuf =  PackedByteArray()
var _coff =  PackedInt32Array()
var _cnu: PackedInt32Array = PackedInt32Array()
var _cnv: PackedInt32Array = PackedInt32Array()

static var _carver: Object = Native.make(&"VoxelCore") if Native.voxels else null


func _init(part_name =  "", box =  Vector3.ONE, voxel =  1.0, colour =  Color.WHITE, 
		appearance =  {}) -> void :
	sub = SUBS[clampi(GameSettings.gore_smooth, 0, SUBS.size() - 1)]
	part = part_name
	size = box
	dims = Vector3i(
		clampi(int(round(box.x / voxel)), 1, MAX_AXIS), 
		clampi(int(round(box.y / voxel)), 1, MAX_AXIS), 
		clampi(int(round(box.z / voxel)), 1, MAX_AXIS))
	var spec: Dictionary = DollGeometry.PARTS.get(part_name, {})
	skin_dims = spec.get("voxels", dims)


	dims = Vector3i(maxi(dims.x, skin_dims.x), maxi(dims.y, skin_dims.y), maxi(dims.z, skin_dims.z))
	vox = Vector3(box.x / dims.x, box.y / dims.y, box.z / dims.z)
	present = PackedByteArray()
	present.resize(dims.x * dims.y * dims.z)
	present.fill(1)
	base = colour.srgb_to_linear()
	skin = (appearance.get("skin_color", Color.WHITE) as Color).srgb_to_linear()




	cloth_t = DollTissue.cloth(appearance, part_name) * DollWounds.GORE
	skin_t = DollTissue.skin(part_name)
	fat_t = DollTissue.fat(part_name)
	bone_r = DollTissue.bone_radius(part_name)
	bone_axis = DollTissue.bone_axis(part_name)
	organs = DollSkull.pack() if part_name == "head" else PackedFloat32Array()
	seed_v = hash(part_name)





static func copy_of(src: DollVoxels) -> DollVoxels:
	var c =  DollVoxels.new()
	c.part = src.part
	c.size = src.size
	c.offset = src.offset
	c.dims = src.dims
	c.vox = src.vox
	c.skin_dims = src.skin_dims
	c.present = src.present.duplicate()
	c.removed = src.removed
	c.cuts = src.cuts.duplicate()
	c.base = src.base
	c.skin = src.skin
	c.cloth_t = src.cloth_t
	c.skin_t = src.skin_t
	c.fat_t = src.fat_t
	c.bone_r = src.bone_r
	c.bone_axis = src.bone_axis
	c.organs = src.organs
	c.seed_v = src.seed_v
	c.sub = src.sub

	c.skin_gone = src.skin_gone.duplicate()
	c.skin_done = src.skin_done
	return c


func idx(i: int, j: int, k: int) -> int:
	return (i * dims.y + j) * dims.z + k


func at(i: int, j: int, k: int) -> bool:
	if i < 0 or j < 0 or k < 0 or i >= dims.x or j >= dims.y or k >= dims.z:
		return false
	return present[idx(i, j, k)] != 0


func grid() -> Array:
	return [present, dims, vox, size, offset]


static func solid_in(g: Array, p: Vector3) -> bool:
	var d: Vector3i = g[1]
	var v: Vector3 = g[2]
	var q: Vector3 = p - (g[4] as Vector3) + (g[3] as Vector3) * 0.5
	var i =  clampi(floori(q.x / v.x), 0, d.x - 1)
	var j =  clampi(floori(q.y / v.y), 0, d.y - 1)
	var k =  clampi(floori(q.z / v.z), 0, d.z - 1)
	return (g[0] as PackedByteArray)[(i * d.y + j) * d.z + k] != 0


func skin_open(face: int, p: Vector3) -> bool:
	if skin_gone.size() != 6:
		return false
	var mask: PackedByteArray = skin_gone[face]
	if mask.is_empty():
		return false
	var lat =  BloodSurface.lattice(size * 0.5, face)
	var q: Vector3 = (lat[0] as Transform3D).affine_inverse() * (p - offset)
	var nu: int = lat[2]
	var nv: int = lat[3]
	if mask.size() != nu * nv:
		return false
	var i =  clampi(floori(q.x / BloodSurface.CELL), 0, nu - 1)
	var j =  clampi(floori(q.y / BloodSurface.CELL), 0, nv - 1)
	return mask[j * nu + i] != 0


func flesh_at(p: Vector3, face =  -1) -> bool:
	if removed > 0 and not solid_in(grid(), p):
		return false
	return face < 0 or not skin_open(face, p)



func centre(i: int, j: int, k: int) -> Vector3:
	return Vector3(
		- size.x * 0.5 + (i + 0.5) * vox.x, 
		- size.y * 0.5 + (j + 0.5) * vox.y, 
		- size.z * 0.5 + (k + 0.5) * vox.z)






func carve(from: Vector3, to: Vector3, r_from: float, r_to: float, roll =  -1.0, draw_from =  -1.0, draw_to =  -1.0, 
		keep =  false) -> int:
	var axis =  to - from
	var len_sq =  axis.length_squared()
	var r_max =  maxf(r_from, r_to)
	var d0 =  r_from if draw_from < 0.0 else draw_from
	var d1 =  r_to if draw_to < 0.0 else draw_to
	var pad =  maxf(r_max, maxf(d0, d1)) + GATE1 * vox.length() + vox.length()
	cuts.append({
		"a": from, "ab": axis, "len_sq": len_sq, "r0": d0, "r1": d1, "pad": maxf(0.0, maxf(r_from - d0, r_to - d1)), 
		"roll": roll if roll >= 0.0 else VoxelMesh.hash3(int(from.x * 1000.0), int(from.y * 1000.0), int(from.z * 1000.0), 9001), 
		"lo": Vector3(minf(from.x, to.x), minf(from.y, to.y), minf(from.z, to.z)) - Vector3.ONE * pad, 
		"hi": Vector3(maxf(from.x, to.x), maxf(from.y, to.y), maxf(from.z, to.z)) + Vector3.ONE * pad, 
	})

	var lo =  Vector3(minf(from.x, to.x), minf(from.y, to.y), minf(from.z, to.z)) - Vector3.ONE * r_max * 1.4
	var hi =  Vector3(maxf(from.x, to.x), maxf(from.y, to.y), maxf(from.z, to.z)) + Vector3.ONE * r_max * 1.4
	var i0 =  maxi(0, int(floor((lo.x + size.x * 0.5) / vox.x)))
	var i1 =  mini(dims.x - 1, int(ceil((hi.x + size.x * 0.5) / vox.x)))
	var j0 =  maxi(0, int(floor((lo.y + size.y * 0.5) / vox.y)))
	var j1 =  mini(dims.y - 1, int(ceil((hi.y + size.y * 0.5) / vox.y)))
	var k0 =  maxi(0, int(floor((lo.z + size.z * 0.5) / vox.z)))
	var k1 =  mini(dims.z - 1, int(ceil((hi.z + size.z * 0.5) / vox.z)))
	var gone =  0
	if _carver != null:
		gone = _carver.carve(self, from, to, r_from, r_to)
	else:
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				for k in range(k0, k1 + 1):
					var id =  idx(i, j, k)
					if present[id] == 0:
						continue
					var c =  centre(i, j, k)
					var t =  0.0 if len_sq < 1e-09 else clampf((c - from).dot(axis) / len_sq, 0.0, 1.0)
					var d =  (c - (from + axis * t)).length()



					if d < lerpf(r_from, r_to, t):
						present[id] = 0
						gone += 1
	if gone == 0 and not (keep and _open_in(from, axis, len_sq, r_from, r_to, i0, i1, j0, j1, k0, k1)):



		cuts.remove_at(cuts.size() - 1)
	removed += gone
	return gone


func _open_in(from: Vector3, axis: Vector3, len_sq: float, r_from: float, r_to: float, 
		i0: int, i1: int, j0: int, j1: int, k0: int, k1: int) -> bool:
	for i in range(i0, i1 + 1):
		for j in range(j0, j1 + 1):
			for k in range(k0, k1 + 1):
				if present[idx(i, j, k)] != 0:
					continue
				var c =  centre(i, j, k)
				var t =  0.0 if len_sq < 1e-09 else clampf((c - from).dot(axis) / len_sq, 0.0, 1.0)
				if (c - (from + axis * t)).length() < lerpf(r_from, r_to, t):
					return true
	return false



func empty() -> bool:
	return removed >= present.size()



func cut() -> bool:
	return removed > 0









func build_mesh() -> ArrayMesh:
	return mesh_of(build_arrays())





static func mesh_of(arrays: Array) -> ArrayMesh:
	var mesh =  ArrayMesh.new()
	if not arrays.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh



func build_task() -> void :
	var t0 =  Time.get_ticks_usec()
	var core: Object = Native.make(&"VoxelCore") if Native.voxels and not (self is DollFacets) else null
	if core != null:
		core.build(self)
	else:
		built = build_arrays()
		mark_skin()
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0





func mark_skin() -> void :
	if skin_gone.size() != 6:
		skin_gone = [PackedByteArray(), PackedByteArray(), PackedByteArray(), 
			PackedByteArray(), PackedByteArray(), PackedByteArray()]
	skin_fresh = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), 
		PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var half =  size * 0.5
	var cell =  BloodProps.CELL
	var grow =  1.0 + WOBBLE
	for n in range(skin_done, cuts.size()):
		var cut_n: Dictionary = cuts[n]
		var a: Vector3 = cut_n.a
		var ab: Vector3 = cut_n.ab
		var ls: float = cut_n.len_sq
		var r0: float = float(cut_n.r0) * grow
		var r1: float = float(cut_n.r1) * grow
		var rm =  maxf(r0, r1)
		var b =  a + ab
		var lo =  Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) - Vector3.ONE * rm
		var hi =  Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)) + Vector3.ONE * rm
		for f in 6:
			var ax =  f / 2
			var sgn =  1.0 if f % 2 == 0 else -1.0
			var plane =  sgn * half[ax]
			if plane < lo[ax] or plane > hi[ax]:
				continue
			var lat =  BloodSurface.lattice(half, f)
			var frame: Transform3D = lat[0]
			var nu: int = lat[2]
			var nv: int = lat[3]


			var iu =  (ax + 1) % 3
			var iv =  (ax + 2) % 3
			var s0 =  lo[iu] + half[iu]
			var s1 =  hi[iu] + half[iu]
			var t0 =  lo[iv] + half[iv] if sgn > 0.0 else half[iv] - hi[iv]
			var t1 =  hi[iv] + half[iv] if sgn > 0.0 else half[iv] - lo[iv]
			var x0 =  maxi(0, floori(s0 / cell))
			var x1 =  mini(nu - 1, floori(s1 / cell))
			var y0 =  maxi(0, floori(t0 / cell))
			var y1 =  mini(nv - 1, floori(t1 / cell))
			if x0 > x1 or y0 > y1:
				continue
			var m: PackedByteArray = skin_gone[f]
			if m.is_empty():
				m.resize(nu * nv)
			var fresh: PackedInt32Array = skin_fresh[f]
			var o =  frame.origin
			var u =  frame.basis.x * cell
			var v =  frame.basis.y * cell
			for y in range(y0, y1 + 1):
				var row =  o + v * (y + 0.5)
				for x in range(x0, x1 + 1):
					var k =  y * nu + x
					if m[k] != 0:
						continue
					var p =  row + u * (x + 0.5)
					var t =  0.0 if ls < 1e-09 else clampf((p - a).dot(ab) / ls, 0.0, 1.0)
					var r =  lerpf(r0, r1, t)
					if (p - a - ab * t).length_squared() < r * r:
						m[k] = 1
						fresh.append(k)
			skin_gone[f] = m
			skin_fresh[f] = fresh
	skin_done = cuts.size()
	_mark_bare(half, cell)


func _mark_bare(half: Vector3, cell: float) -> void :
	if _bare_ring.size() != 6:
		return
	for f in 6:
		var ring: PackedByteArray = _bare_ring[f]
		if ring.is_empty():
			continue
		var off: int = _coff[f]
		var ax =  f / 2
		var sgn =  1.0 if f % 2 == 0 else -1.0
		var iu =  (ax + 1) % 3
		var iv =  (ax + 2) % 3
		var na: int = dims[iu]
		var nb: int = dims[iv]
		var nu: int = _cnu[f]
		var nv: int = _cnv[f]
		var m: PackedByteArray = skin_gone[f]
		if m.size() != nu * nv:
			m.resize(nu * nv)
		var fresh: PackedInt32Array = skin_fresh[f]
		var au =  vox[iu]
		var av =  vox[iv]
		for a in na:
			for b in nb:
				if ring[a * nb + b] > RING_OPEN:
					continue
				var s0 =  a * au
				var t0 =  b * av if sgn > 0.0 else size[iv] - (b + 1) * av
				var x0 =  maxi(0, ceili(s0 / cell - 0.5))
				var x1 =  mini(nu - 1, ceili((s0 + au) / cell - 0.5) - 1)
				var y0 =  maxi(0, ceili(t0 / cell - 0.5))
				var y1 =  mini(nv - 1, ceili((t0 + av) / cell - 0.5) - 1)
				for y in range(y0, y1 + 1):
					var row =  y * nu
					for x in range(x0, x1 + 1):
						var k =  row + x
						if _covbuf[off + k] == 0 and m[k] == 0:
							m[k] = 1
							fresh.append(k)
		skin_gone[f] = m
		skin_fresh[f] = fresh
	_bare_ring = []
	_covbuf = PackedByteArray()


func _rings() -> void :
	_bare_ring = []
	_cnu.resize(6)
	_cnv.resize(6)
	_coff.resize(6)
	var total =  0
	var half =  size * 0.5
	for f in 6:
		var ax =  f / 2
		var iu =  (ax + 1) % 3
		var iv =  (ax + 2) % 3
		var na: int = dims[iu]
		var nb: int = dims[iv]
		var q =  Vector3i.ZERO
		q[ax] = dims[ax] - 1 if f % 2 == 0 else 0
		var ring =  PackedByteArray()
		ring.resize(na * nb)
		ring.fill(255)
		for a in na:
			for b in nb:
				q[iu] = a
				q[iv] = b
				if present[idx(q.x, q.y, q.z)] != 0:
					continue
				for da in range( - RING_DRAW, RING_DRAW + 1):
					var a2 =  a + da
					if a2 < 0 or a2 >= na:
						continue
					for db in range( - RING_DRAW, RING_DRAW + 1):
						var b2 =  b + db
						if b2 < 0 or b2 >= nb:
							continue
						var r =  maxi(absi(da), absi(db))
						if r < ring[a2 * nb + b2]:
							ring[a2 * nb + b2] = r
		var lat =  BloodSurface.lattice(half, f)
		_cnu[f] = lat[2]
		_cnv[f] = lat[3]
		_coff[f] = total
		total += int(lat[2]) * int(lat[3])
		_bare_ring.append(ring)
	_covbuf = PackedByteArray()
	_covbuf.resize(total)


func _drawn_ring(f: int, i: int, j: int, k: int) -> bool:
	if _bare_ring.size() != 6:
		return false
	var ring: PackedByteArray = _bare_ring[f]
	if ring.is_empty():
		return false
	var ax =  f / 2
	var iu =  (ax + 1) % 3
	var iv =  (ax + 2) % 3
	var q =  Vector3i(i, j, k)
	return ring[q[iu] * dims[iv] + q[iv]] <= RING_DRAW


func _dented(pts: PackedVector3Array, f: int, half: Vector3) -> bool:
	var ax =  f / 2
	var sgn =  1.0 if f % 2 == 0 else -1.0
	for p in pts:
		if half[ax] - sgn * p[ax] > DENT_MASK:
			return true
	return false


func _open_square(f: int, i: int, j: int, k: int) -> void :
	if _bare_ring.size() != 6:
		return
	var ax =  f / 2
	var iu =  (ax + 1) % 3
	var iv =  (ax + 2) % 3
	var q =  Vector3i(i, j, k)
	var at: int = q[iu] * dims[iv] + q[iv]
	var ring: PackedByteArray = _bare_ring[f]
	if ring[at] > RING_OPEN:
		ring[at] = RING_OPEN
		_bare_ring[f] = ring


func _cover_tri(f: int, p0: Vector3, p1: Vector3, p2: Vector3, half: Vector3) -> void :
	var ax =  f / 2
	var sgn =  1.0 if f % 2 == 0 else -1.0
	if (half[ax] - sgn * p0[ax] > DENT_MASK or half[ax] - sgn * p1[ax] > DENT_MASK
			or half[ax] - sgn * p2[ax] > DENT_MASK):
		return
	var iu =  (ax + 1) % 3
	var iv =  (ax + 2) % 3
	var a =  Vector2(p0[iu] + half[iu], p0[iv] + half[iv] if sgn > 0.0 else half[iv] - p0[iv])
	var b =  Vector2(p1[iu] + half[iu], p1[iv] + half[iv] if sgn > 0.0 else half[iv] - p1[iv])
	var c =  Vector2(p2[iu] + half[iu], p2[iv] + half[iv] if sgn > 0.0 else half[iv] - p2[iv])
	var area =  (b - a).cross(c - a)
	if absf(area) < 1e-12:
		return
	var cell =  BloodProps.CELL
	var nu: int = _cnu[f]
	var nv: int = _cnv[f]
	var x0 =  maxi(0, ceili(minf(a.x, minf(b.x, c.x)) / cell - 0.5))
	var x1 =  mini(nu - 1, floori(maxf(a.x, maxf(b.x, c.x)) / cell - 0.5))
	var y0 =  maxi(0, ceili(minf(a.y, minf(b.y, c.y)) / cell - 0.5))
	var y1 =  mini(nv - 1, floori(maxf(a.y, maxf(b.y, c.y)) / cell - 0.5))
	if x0 > x1 or y0 > y1:
		return
	var off: int = _coff[f]
	var inv =  1.0 / area
	var eps =  -0.02
	for y in range(y0, y1 + 1):
		var py =  (y + 0.5) * cell
		var row =  off + y * nu
		for x in range(x0, x1 + 1):
			var p =  Vector2((x + 0.5) * cell, py)
			var w0 =  (b - p).cross(c - p) * inv
			if w0 < eps:
				continue
			var w1 =  (c - p).cross(a - p) * inv
			if w1 < eps or 1.0 - w0 - w1 < eps:
				continue
			_covbuf[row + x] = 1




func build_arrays() -> Array:
	_vn = 0
	_reserve(4096)
	var origin =  - size * 0.5
	var half =  size * 0.5
	var cw =  dims.x + 1
	var ch =  dims.y + 1
	var cd =  dims.z + 1
	var diag =  vox.length()




	var reach =  GATE1 * diag + 0.71 * maxf(vox.x, maxf(vox.y, vox.z))




	var near =  PackedInt32Array()
	near.resize(cw * ch * cd)
	if not cuts.is_empty():
		for ci in cw:
			for cj in ch:
				for ck in cd:
					var v =  Vector3(origin.x + ci * vox.x, origin.y + cj * vox.y, 
						origin.z + ck * vox.z)
					if _cavity(v) <= reach:
						near[(ci * ch + cj) * cd + ck] = _cidx + 1
		_rings()

	var dx =  dims.x
	var dy =  dims.y
	var dz =  dims.z
	for i in dx:
		for j in dy:
			var row =  (i * dy + j) * dz
			for k in dz:
				if present[row + k] == 0:
					continue
				for f in 6:
					var fn: Vector3 = FACE_N[f]
					var ni =  i + int(fn.x)
					var nj =  j + int(fn.y)
					var nk =  k + int(fn.z)
					var outside =  (ni < 0 or nj < 0 or nk < 0
						or ni >= dx or nj >= dy or nk >= dz)
					if not outside and present[(ni * dy + nj) * dz + nk] != 0:
						continue
					var co: Array = FACE_C[f]
					var g0 =  _grid(co[0], i, j, k, origin)
					var g1 =  _grid(co[1], i, j, k, origin)
					var g2 =  _grid(co[2], i, j, k, origin)
					var g3 =  _grid(co[3], i, j, k, origin)



					var flip =  (g1 - g0).cross(g2 - g0).dot(fn) > 0.0
					var k0 =  near[_corner_i(co[0], i, j, k, ch, cd)]
					var k1 =  near[_corner_i(co[1], i, j, k, ch, cd)]
					var k2 =  near[_corner_i(co[2], i, j, k, ch, cd)]
					var k3 =  near[_corner_i(co[3], i, j, k, ch, cd)]
					if k0 == 0 and k1 == 0 and k2 == 0 and k3 == 0:
						var c =  _skin_colour(i, j, k, f)
						_quad(g0, g1, g2, g3, c, c, c, c, fn, fn, fn, fn, flip)
						if outside and _drawn_ring(f, i, j, k):
							_cover_tri(f, g0, g1, g2, half)
							_cover_tri(f, g0, g2, g3, half)
						continue




					var one =  (k0 - 1) if (k0 == k1 and k1 == k2 and k2 == k3 and k0 != 0) else -1
					_patch(g0, g1, g2, g3, fn, flip, outside, i, j, k, f, half, one)
	if _vn == 0:
		return []
	_v.resize(_vn)
	_n.resize(_vn)
	_c.resize(_vn)
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()
	_vn = 0
	return arrays


func _reserve(n: int) -> void :
	if _v.size() >= n:
		return
	var want =  maxi(n, _v.size() * 2)
	_v.resize(want)
	_n.resize(want)
	_c.resize(want)



func _patch(g0: Vector3, g1: Vector3, g2: Vector3, g3: Vector3, fn: Vector3, 
		flip: bool, outside: bool, i: int, j: int, k: int, f: int, half: Vector3, 
		one: int) -> void :
	var n1 =  sub + 1
	var pts =  PackedVector3Array()
	var nrm =  PackedVector3Array()
	var stains =  PackedFloat32Array()
	pts.resize(n1 * n1)
	nrm.resize(n1 * n1)
	stains.resize(n1 * n1)
	var flat =  _skin_colour(i, j, k, f)
	for b in n1:
		var tv =  float(b) / float(sub)
		var e0 =  g0.lerp(g3, tv)
		var e1 =  g1.lerp(g2, tv)
		for a in n1:
			var at =  b * n1 + a
			var moved =  _project(e0.lerp(e1, float(a) / float(sub)), half, one)
			pts[at] = moved
			if outside:
				var nf =  fn
				if _slope > 0.0:
					var g =  _away - fn * _away.dot(fn)
					if g.length_squared() > 1e-10:
						nf = (fn - g.normalized() * _slope).normalized()
				nrm[at] = nf
				stains[at] = _stain
			else:
				var away =  _cp - moved
				nrm[at] = away.normalized() if away.length_squared() > 1e-12 else fn
	var cover =  false
	if outside:
		cover = _drawn_ring(f, i, j, k)
		if _dented(pts, f, half):
			_open_square(f, i, j, k)
			cover = true
	for b in sub:
		for a in sub:
			var i00 =  b * n1 + a
			var i10 =  i00 + 1
			var i01 =  i00 + n1
			var i11 =  i01 + 1
			_facet(pts, nrm, stains, i00, i10, i11, flip, outside, flat, i, j, k, half, 0)
			_facet(pts, nrm, stains, i00, i11, i01, flip, outside, flat, i, j, k, half, 1)
			if cover:
				_cover_tri(f, pts[i00], pts[i10], pts[i11], half)
				_cover_tri(f, pts[i00], pts[i11], pts[i01], half)


func _facet(pts: PackedVector3Array, nrm: PackedVector3Array, stains: PackedFloat32Array, 
		a: int, b: int, c: int, flip: bool, outside: bool, flat: Color, 
		i: int, j: int, k: int, half: Vector3, which: int) -> void :
	var p0 =  pts[a]
	var p1 =  pts[b]
	var p2 =  pts[c]
	var ref =  nrm[a] + nrm[b] + nrm[c]
	var n =  (p1 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-14:
		n = ref
	elif n.dot(ref) < 0.0:
		n = - n
	n = n.normalized() if n.length_squared() > 1e-14 else Vector3.UP
	var col: Color
	if outside:
		col = _stained(flat, (stains[a] + stains[b] + stains[c]) / 3.0)
	else:
		col = _flesh_colour((p0 + p1 + p2) / 3.0, half, which)
	_reserve(_vn + 3)
	var o =  _vn
	_vn += 3
	_v[o] = p0
	if flip:
		_v[o + 1] = p2
		_v[o + 2] = p1
	else:
		_v[o + 1] = p1
		_v[o + 2] = p2
	for q in 3:
		_n[o + q] = n
		_c[o + q] = col


func _quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, 
		c0: Color, c1: Color, c2: Color, c3: Color, 
		n0: Vector3, n1: Vector3, n2: Vector3, n3: Vector3, flip: bool) -> void :
	_reserve(_vn + 6)
	var o =  _vn
	_vn += 6
	if flip:
		_v[o] = p0;_v[o + 1] = p2;_v[o + 2] = p1
		_c[o] = c0;_c[o + 1] = c2;_c[o + 2] = c1
		_n[o] = n0;_n[o + 1] = n2;_n[o + 2] = n1
		_v[o + 3] = p0;_v[o + 4] = p3;_v[o + 5] = p2
		_c[o + 3] = c0;_c[o + 4] = c3;_c[o + 5] = c2
		_n[o + 3] = n0;_n[o + 4] = n3;_n[o + 5] = n2
	else:
		_v[o] = p0;_v[o + 1] = p1;_v[o + 2] = p2
		_c[o] = c0;_c[o + 1] = c1;_c[o + 2] = c2
		_n[o] = n0;_n[o + 1] = n1;_n[o + 2] = n2
		_v[o + 3] = p0;_v[o + 4] = p2;_v[o + 5] = p3
		_c[o + 3] = c0;_c[o + 4] = c2;_c[o + 5] = c3
		_n[o + 3] = n0;_n[o + 4] = n2;_n[o + 5] = n3


func _grid(co: Vector3i, i: int, j: int, k: int, origin: Vector3) -> Vector3:
	return Vector3(
		origin.x + (i + co.x) * vox.x, 
		origin.y + (j + co.y) * vox.y, 
		origin.z + (k + co.z) * vox.z)


func _corner_i(co: Vector3i, i: int, j: int, k: int, ch: int, cd: int) -> int:
	return ((i + co.x) * ch + (j + co.y)) * cd + (k + co.z)





func _cavity(v: Vector3) -> float:
	_cd = INF
	_cidx = -1
	for ci in cuts.size():
		var cut_i: Dictionary = cuts[ci]
		var lo: Vector3 = cut_i.lo
		var hi: Vector3 = cut_i.hi
		if v.x < lo.x or v.y < lo.y or v.z < lo.z or v.x > hi.x or v.y > hi.y or v.z > hi.z:
			continue
		var a: Vector3 = cut_i.a
		var ab: Vector3 = cut_i.ab
		var ls: float = cut_i.len_sq
		var t =  0.0 if ls < 1e-09 else clampf((v - a).dot(ab) / ls, 0.0, 1.0)
		var c: Vector3 = a + ab * t
		var r: float = lerpf(cut_i.r0, cut_i.r1, t)
		var d =  absf((v - c).length() - r)
		if d < _cd:
			_cd = d
			_cp = c
			_cr = r
			_cidx = ci
	return _cd






func _cavity_of(v: Vector3, ci: int) -> float:
	var cut_i: Dictionary = cuts[ci]
	var a: Vector3 = cut_i.a
	var ab: Vector3 = cut_i.ab
	var ls: float = cut_i.len_sq
	var t =  0.0 if ls < 1e-09 else clampf((v - a).dot(ab) / ls, 0.0, 1.0)
	_cp = a + ab * t
	_cr = lerpf(cut_i.r0, cut_i.r1, t)
	_cidx = ci
	_cd = absf((v - _cp).length() - _cr)
	return _cd










func _project(v: Vector3, half: Vector3, one: int) -> Vector3:
	_slope = 0.0
	_stain = 0.0
	if cuts.is_empty():
		return v
	var diag =  vox.length()
	var d =  _cavity_of(v, one) if one >= 0 else _cavity(v)
	if d >= GATE1 * diag:
		return v
	var w =  1.0 - smoothstep(GATE0 * diag, GATE1 * diag, d)
	var dir =  v - _cp
	if dir.length_squared() < 1e-12:
		return v
	dir = dir.normalized()


	var cell =  vox / float(sub)
	var q =  Vector3i(
		int(round((v.x + half.x) / cell.x)), 
		int(round((v.y + half.y) / cell.y)), 
		int(round((v.z + half.z) / cell.z)))
	var wob =  1.0 + WOBBLE * (VoxelMesh.hash3(q.x, q.y, q.z, seed_v + 29) - 0.5) * 2.0
	var move =  (_cp + dir * _cr * wob - v) * w
	var cap =  MAX_MOVE * minf(vox.x, minf(vox.y, vox.z))
	if move.length() > cap:
		move = move.normalized() * cap
	var on_x =  absf(v.x) >= half.x - 0.0001
	var on_y =  absf(v.y) >= half.y - 0.0001
	var on_z =  absf(v.z) >= half.z - 0.0001
	if on_x:
		move.x = 0.0
	if on_y:
		move.y = 0.0
	if on_z:
		move.z = 0.0
	var out =  v + move
	out = Vector3(
		clampf(out.x, - half.x, half.x), 
		clampf(out.y, - half.y, half.y), 
		clampf(out.z, - half.z, half.z))
	if not (on_x or on_y or on_z):
		return out
	var lim =  GATE0 * diag
	var reach =  minf(_cr * DENT_REACH, lim)
	var deep =  minf(_cr * DENT, DENT_MAX)
	if reach > 1e-05 and d < reach:
		var t =  d / reach
		var dent =  deep * (1.0 - t * t * (3.0 - 2.0 * t))
		_slope = DENT_TILT * deep * 6.0 * t * (1.0 - t) / reach
		_away = dir
		if on_x:
			out.x -= signf(v.x) * dent
		if on_y:
			out.y -= signf(v.y) * dent
		if on_z:
			out.z -= signf(v.z) * dent
	var sreach =  minf(_cr * STAIN_REACH, lim)
	if sreach > 1e-05 and d * (1.0 - STAIN_JITTER) < sreach:
		var jit =  1.0 + STAIN_JITTER * (_noise(v) - 0.5) * 2.0
		_stain = 1.0 - smoothstep(0.0, sreach, d * jit)
	return out


func _noise(p: Vector3) -> float:
	var g =  p / STAIN_GRAIN
	var x =  floori(g.x)
	var y =  floori(g.y)
	var z =  floori(g.z)
	var fx =  g.x - x
	var fy =  g.y - y
	var fz =  g.z - z
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var s =  seed_v + 31
	var a =  lerpf(VoxelMesh.hash3(x, y, z, s), VoxelMesh.hash3(x + 1, y, z, s), fx)
	var b =  lerpf(VoxelMesh.hash3(x, y + 1, z, s), VoxelMesh.hash3(x + 1, y + 1, z, s), fx)
	var c =  lerpf(VoxelMesh.hash3(x, y, z + 1, s), VoxelMesh.hash3(x + 1, y, z + 1, s), fx)
	var d =  lerpf(VoxelMesh.hash3(x, y + 1, z + 1, s), VoxelMesh.hash3(x + 1, y + 1, z + 1, s), fx)
	return lerpf(lerpf(a, b, fy), lerpf(c, d, fy), fz)


func _stained(c: Color, k: float) -> Color:
	var out =  c
	if k >= STAIN_DARK:
		out = FLESH
	elif k >= STAIN_RED:
		out = RED
	elif k >= STAIN_SOAK_FROM:
		out = c.lerp(RED2, 0.8)
	out.a = 0.0
	return out






func _skin_colour(i: int, j: int, k: int, f: int) -> Color:
	var si =  (i * skin_dims.x) / dims.x
	var sj =  (j * skin_dims.y) / dims.y
	var sk =  (k * skin_dims.z) / dims.z
	var variation =  VoxelMesh.hash3(si * 7 + f, sj * 13, sk * 17, seed_v + 4)
	var c =  base * (VoxelMesh.VARIATION_BASE + VoxelMesh.VARIATION_SPAN * variation)
	c.a = 0.0
	return c


func _flesh_colour(v: Vector3, half: Vector3, which: int) -> Color:
	var depth =  maxf(0.0, minf(half.x - absf(v.x), minf(half.y - absf(v.y), half.z - absf(v.z))))
	var h =  _hash3(int(round(v.x * 2000.0)), int(round(v.y * 2000.0)), int(round(v.z * 2000.0)), seed_v + 41 + which)
	var out: Color
	if depth < cloth_t:
		out = base.lerp(RED2, 0.8)
	elif depth < cloth_t + skin_t + LIP_DEPTH:
		out = LIP
	elif depth < RED_DEPTH:
		out = RED
	elif depth < RED2_DEPTH:
		out = RED2
	elif depth < FLESH_DEPTH:
		out = FLESH
	else:
		out = DEEP
	if not organs.is_empty():
		if depth >= cloth_t + skin_t + LIP_DEPTH:
			out = _organ_colour(organs, DollSkull.layer(organs, v, depth), out, _noise(v), 
				_hash3(int(round(v.x * 2000.0)), int(round(v.y * 2000.0)), int(round(v.z * 2000.0)), seed_v + 47 + which))
	elif bone_r > 0.0:
		var rb =  ((v - bone_axis * v.dot(bone_axis)).length()
			if bone_axis.length_squared() > 0.25 else v.length())
		if rb < bone_r * MARROW_SHARE and bone_axis.length_squared() > 0.25:
			out = MARROW
		elif rb < bone_r:
			out = BONE
	var m =  1.0 + FACET_JITTER * (h - 0.5)
	return Color(out.r * m, out.g * m, out.b * m, 1.0)


static func _organ_colour(o: PackedFloat32Array, code: int, out: Color, soak: float, h: float) -> Color:
	var c =  code >> 4
	match code & 15:
		DollSkull.CORTEX:
			if soak > SOAK_CORTEX or h >= 0.92:
				return RED2 if h < 0.6 else FLESH
			return GREY_A if h < 0.4 else (GREY_B if h < 0.75 else GREY_C)
		DollSkull.WHITE:
			if soak > SOAK_WHITE or h >= 0.92:
				return RED2 if h < 0.45 else (RED if h < 0.7 else FLESH)
			return PALE_A if h < 0.45 else (PALE_B if h < 0.8 else GREY_A)
		DollSkull.FISSURE:
			return DEEP
		DollSkull.TABLE:
			return BONE if h < 0.82 else BONE_STAINED
		DollSkull.DIPLOE:
			return DIPLOE
		DollSkull.EYE:
			if h >= 0.75:
				return RED
			var e =  1.0 if h < 0.45 else 0.85
			return Color(o[c] * e, o[c + 1] * e, o[c + 2] * e)
		DollSkull.ORBIT:
			return BONE if h < 0.75 else DIPLOE
	return out


static func _hash3(x: int, y: int, z: int, s: int) -> float:
	return VoxelMesh.hash3(x, y, z, s)
