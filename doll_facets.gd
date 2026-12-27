class_name DollFacets
extends DollVoxels

const CELL =  0.045
const MIN_CELLS =  3.0
const EPS =  0.0003
const SUB_CELL =  0.02
const LIP_MIN =  0.003
const DEEP_AT =  0.02

const DERMIS =  Color(0.55, 0.3, 0.26)
const FACET_FAT =  Color(0.4, 0.21, 0.1)
const FACET_MUSCLE =  Color(0.31, 0.042, 0.036)
const FACET_DEEP =  Color(0.165, 0.019, 0.016)
const FACET_BONE =  Color(0.72, 0.64, 0.5)
const SOAK =  Color(0.2, 0.018, 0.014)
const BRUISE =  Color(0.3, 0.06, 0.07)
const RING_STEPS =  [Vector2(0.72, 0.7), Vector2(0.45, 0.42), Vector2(0.18, 0.18)]
const RING_JITTER =  0.4
const BAND_ALPHA =  [0.35, 0.8, 1.0, 1.0]
const BONE_ALPHA =  0.6
const TONE =  Vector2(0.88, 0.24)

const ENTRY =  0
const EXIT =  1
const BLAST =  2
const ENTRY_R =  0.045
const FACE_PULL =  0.6
const LOBES =  [Vector2i(5, 7), Vector2i(6, 8), Vector2i(7, 9)]
const SLOPE =  [Vector2(30.0, 48.0), Vector2(30.0, 48.0), Vector2(40.0, 58.0)]
const STRETCH =  [Vector2(1.0, 1.4), Vector2(1.0, 1.6), Vector2(1.0, 1.5)]
const DEPTH =  [Vector2(0.85, 1.1), Vector2(0.8, 1.05), Vector2(1.0, 1.0)]
const SATELLITES =  [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)]
const SAT_LOBES =  Vector2i(4, 6)
const SAT_R =  Vector2(0.35, 0.55)
const SAT_OFF =  Vector2(0.55, 0.9)
const LOBE_R =  Vector2(0.75, 1.2)
const LOBE_JITTER =  0.35
const TILT =  0.3
const LIMB_ALIGN =  0.5
const REACH =  0.22
const REACH_MIN =  0.01

var half: Vector3
var clothed =  false
var lip_t =  0.0
var fat_end =  0.0
var deep_t =  0.0
var _bone: Array = []


func _init(part_name =  "", box =  Vector3.ONE, colour =  Color.WHITE, appearance =  {}) -> void :
	super (part_name, box, minf(CELL, minf(box.x, minf(box.y, box.z)) / MIN_CELLS), colour, appearance)
	half = box * 0.5
	var cloth =  DollTissue.cloth(appearance, part_name)
	clothed = cloth > 0.0
	lip_t = maxf(cloth + DollTissue.skin(part_name), LIP_MIN)
	fat_end = lip_t + DollTissue.fat(part_name)
	deep_t = fat_end + DEEP_AT
	_bone = _bone_planes()


static func copy_facets(src: DollFacets) -> DollFacets:
	var c =  DollFacets.new()
	c.part = src.part
	c.size = src.size
	c.half = src.half
	c.dims = src.dims
	c.vox = src.vox
	c.skin_dims = src.skin_dims
	c.present = src.present.duplicate()
	c.removed = src.removed
	c.cuts = src.cuts.duplicate()
	c.base = src.base
	c.skin = src.skin
	c.clothed = src.clothed
	c.lip_t = src.lip_t
	c.fat_end = src.fat_end
	c.deep_t = src.deep_t
	c.bone_r = src.bone_r
	c.bone_axis = src.bone_axis
	c.seed_v = src.seed_v
	c._bone = src._bone
	c.skin_gone = []
	for m in src.skin_gone:
		c.skin_gone.append((m as PackedByteArray).duplicate())
	c.skin_done = src.skin_done
	return c


static func bullet_cuts(part: String, inv: Transform3D, pos: Vector3, dir: Vector3, power: float, 
		out: Array) -> Array:
	var rng =  RandomNumberGenerator.new()
	rng.seed = randi()
	var hb =  _half_of(part)
	var d =  (inv.basis * dir).normalized()
	var k: float = DollGore.RIFLE_K if power >= BloodSpray.RIFLE_POWER else DollGore.PISTOL_K
	var cap =  _cap_of(part, DollGore.CAP_BULLET)
	var a =  _on_face(inv * pos, hb)
	var list =  _chunk(part, a, _into(d, a, hb), minf(ENTRY_R * k, cap), cap, ENTRY, 0.0, rng)
	if not out.is_empty() and BloodSpray.exit_marks(part, power):
		var b =  _on_face(inv * (out[0] as Vector3), hb)
		list.append_array(_chunk(part, b, _into( - d, b, hb), minf(DollGore.EXIT_R * k, cap), cap, 
			EXIT, 0.0, rng))
	return list


static func blast_cuts(part: String, inv: Transform3D, pos: Vector3, normal: Vector3, 
		strength: float) -> Array:
	var rng =  RandomNumberGenerator.new()
	rng.seed = randi()
	var hb =  _half_of(part)
	var s =  clampf(strength, 0.0, 1.0)
	var a =  _on_face(inv * pos, hb)
	var into =  - (inv.basis * normal).normalized()
	var cap =  _cap_of(part, DollGore.CAP_BLAST)
	var r: float = minf(DollGore.BLAST_R.x + DollGore.BLAST_R.y * s, cap)
	return _chunk(part, a, _into(into, a, hb), r, cap, BLAST, 
		DollGore.BLAST_DEEP.x + DollGore.BLAST_DEEP.y * s, rng)


func add(list: Array) -> int:
	var added =  0
	for spec in list:
		var c =  _make(spec.planes, float(spec.reach), int(spec.tint))
		if c.is_empty():
			continue
		cuts.append(c)
		removed += _take(c)
		added += 1
	return added


func cut() -> bool:
	return not cuts.is_empty()


func mark_skin() -> void :
	if skin_gone.size() != 6:
		skin_gone = [PackedByteArray(), PackedByteArray(), PackedByteArray(), 
			PackedByteArray(), PackedByteArray(), PackedByteArray()]
	skin_fresh = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), 
		PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var cell =  BloodProps.CELL
	for n in range(skin_done, cuts.size()):
		var cut_n: Dictionary = cuts[n]
		var planes: Array = cut_n.planes
		var lo: Vector3 = cut_n.lo
		var hi: Vector3 = cut_n.hi
		for f in 6:
			var ax =  f / 2
			var sgn =  1.0 if f % 2 == 0 else -1.0
			var plane =  sgn * half[ax]
			if plane < lo[ax] - EPS or plane > hi[ax] + EPS:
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
					if _inside(planes, row + u * (x + 0.5)):
						m[k] = 1
						fresh.append(k)
			skin_gone[f] = m
			skin_fresh[f] = fresh
	skin_done = cuts.size()


func build_arrays() -> Array:
	_vn = 0
	_reserve(4096)
	_emit_skin()
	_emit_walls()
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


func _make(planes: Array, reach: float, tint: int) -> Dictionary:
	var faces =  []
	var lo =  Vector3.INF
	var hi =  - Vector3.INF
	var any =  false
	var box =  _box_planes(EPS)
	for k in planes.size():
		var poly =  _plane_quad(planes[k])
		for k2 in planes.size():
			if k2 == k:
				continue
			var o: Plane = planes[k2]
			poly = _clip(poly, o.normal, o.d)
			if poly.size() < 3:
				break
		if poly.size() >= 3:
			poly = _clip_all(poly, box)
		if poly.size() < 3:
			faces.append(PackedVector3Array())
			continue
		faces.append(poly)
		any = true
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
	if not any:
		return {}
	return {"planes": planes, "faces": faces, "lo": lo, "hi": hi, "reach": reach, "tint": tint}


func _take(cut_n: Dictionary) -> int:
	var lo: Vector3 = cut_n.lo
	var hi: Vector3 = cut_n.hi
	var planes: Array = cut_n.planes
	var i0 =  maxi(0, int(floor((lo.x + half.x) / vox.x)))
	var i1 =  mini(dims.x - 1, int(floor((hi.x + half.x) / vox.x)))
	var j0 =  maxi(0, int(floor((lo.y + half.y) / vox.y)))
	var j1 =  mini(dims.y - 1, int(floor((hi.y + half.y) / vox.y)))
	var k0 =  maxi(0, int(floor((lo.z + half.z) / vox.z)))
	var k1 =  mini(dims.z - 1, int(floor((hi.z + half.z) / vox.z)))
	var gone =  0
	for i in range(i0, i1 + 1):
		for j in range(j0, j1 + 1):
			for k in range(k0, k1 + 1):
				var id =  idx(i, j, k)
				if present[id] == 0:
					continue
				if _inside(planes, centre(i, j, k)):
					present[id] = 0
					gone += 1
	return gone


func _emit_skin() -> void :
	var cs =  Vector3(size.x / skin_dims.x, size.y / skin_dims.y, size.z / skin_dims.z)
	for f in 6:
		var ax =  f / 2
		var sgn =  1.0 if f % 2 == 0 else -1.0
		var iu =  (ax + 1) % 3
		var iv =  (ax + 2) % 3
		var fn: Vector3 = FACE_N[f]
		for a in skin_dims[iu]:
			for b in skin_dims[iv]:
				var cell =  Vector3i.ZERO
				cell[ax] = skin_dims[ax] - 1 if sgn > 0.0 else 0
				cell[iu] = a
				cell[iv] = b
				var colour =  _speckle(cell, f)
				var lo =  Vector3.ZERO
				lo[ax] = sgn * half[ax]
				lo[iu] = - half[iu] + a * cs[iu]
				lo[iv] = - half[iv] + b * cs[iv]
				var hi =  lo
				hi[iu] += cs[iu]
				hi[iv] += cs[iv]
				var near =  _near(lo, hi)
				if near.is_empty():
					_poly(_rect(lo, hi, iu, iv), fn, colour)
				else:
					_skin_cell(lo, hi, ax, iu, iv, f, fn, colour, near, cell)


func _skin_cell(lo: Vector3, hi: Vector3, ax: int, iu: int, iv: int, f: int, fn: Vector3, 
		colour: Color, near: Array, cell: Vector3i) -> void :
	var w =  hi - lo
	var nu =  maxi(1, ceili(w[iu] / SUB_CELL))
	var nv =  maxi(1, ceili(w[iv] / SUB_CELL))
	for a in nu:
		for b in nv:
			var slo =  lo
			var shi =  lo
			slo[iu] = lo[iu] + w[iu] * a / nu
			shi[iu] = lo[iu] + w[iu] * (a + 1) / nu
			slo[iv] = lo[iv] + w[iv] * b / nv
			shi[iv] = lo[iv] + w[iv] * (b + 1) / nv
			shi[ax] = lo[ax]
			var col =  _ring(colour, (slo + shi) * 0.5, near, 
				VoxelMesh.hash3(cell.x * 31 + a, cell.y * 17 + b, cell.z * 13 + f, seed_v + 53))
			var pieces =  [_rect(slo, shi, iu, iv)]
			for ci in near:
				pieces = _cut_by(pieces, cuts[ci])
				if pieces.is_empty():
					break
			for p in pieces:
				_poly(p, fn, col)


func _ring(colour: Color, p: Vector3, near: Array, jitter: float) -> Color:
	var u =  INF
	for ci in near:
		var cut_n: Dictionary = cuts[ci]
		u = minf(u, _sd(cut_n.planes, p) / float(cut_n.reach))
	var t =  1.0 - clampf(u, 0.0, 1.0)
	if t <= 0.0:
		return colour
	t += (jitter - 0.5) * RING_JITTER
	for step in RING_STEPS:
		if t > step.x:
			var c =  colour.lerp(SOAK if clothed else BRUISE, step.y)
			c.a = 0.0
			return c
	return colour


func _emit_walls() -> void :
	for ci in cuts.size():
		var cut_n: Dictionary = cuts[ci]
		var planes: Array = cut_n.planes
		var faces: Array = cut_n.faces
		var tint =  int(cut_n.tint)
		for k in faces.size():
			var poly: PackedVector3Array = faces[k]
			if poly.size() < 3:
				continue
			var pieces =  [poly]
			for cj in cuts.size():
				if cj == ci:
					continue
				pieces = _cut_by(pieces, cuts[cj])
				if pieces.is_empty():
					break
			if pieces.is_empty():
				continue
			var nrm =  - (planes[k] as Plane).normal
			var tone =  TONE.x + TONE.y * VoxelMesh.hash3(tint & 65535, (tint >> 16) & 65535, k, seed_v + 41)
			for p in pieces:
				_flesh(p, nrm, tone)


func _flesh(poly: PackedVector3Array, nrm: Vector3, tone: float) -> void :
	var rest =  [poly]
	if not _bone.is_empty():
		var outside =  []
		for p in rest:
			var inner =  _clip_all(p, _bone)
			if inner.size() >= 3:
				_poly(inner, nrm, _tissue(FACET_BONE, tone, BONE_ALPHA))
			outside.append_array(_minus(p, _bone, 0.0))
		rest = outside
	var cols =  [skin.lerp(DERMIS, 0.6), FACET_FAT, FACET_MUSCLE, FACET_DEEP]
	var levels =  [lip_t, fat_end, deep_t]
	for band in levels.size():
		var shrunk =  _box_planes( - float(levels[band]))
		var next =  []
		for p in rest:
			for q in _minus(p, shrunk, 0.0):
				_poly(q, nrm, _tissue(cols[band], tone, BAND_ALPHA[band]))
			var inner =  _clip_all(p, shrunk)
			if inner.size() >= 3:
				next.append(inner)
		rest = next
		if rest.is_empty():
			return
	for p in rest:
		_poly(p, nrm, _tissue(cols[3], tone, BAND_ALPHA[3]))


func _tissue(c: Color, tone: float, alpha: float) -> Color:
	return Color(c.r * tone, c.g * tone, c.b * tone, alpha)


func _speckle(cell: Vector3i, f: int) -> Color:
	var variation =  VoxelMesh.hash3(cell.x * 7 + f, cell.y * 13, cell.z * 17, seed_v + 4)
	var c =  base * (VoxelMesh.VARIATION_BASE + VoxelMesh.VARIATION_SPAN * variation)
	c.a = 0.0
	return c


func _near(lo: Vector3, hi: Vector3) -> Array:
	var out =  []
	for ci in cuts.size():
		var cut_n: Dictionary = cuts[ci]
		var grow =  float(cut_n.reach) * 2.0
		if _overlap(lo, hi, cut_n.lo, cut_n.hi, grow):
			out.append(ci)
	return out


func _cut_by(pieces: Array, cut_n: Dictionary) -> Array:
	var out =  []
	var clo: Vector3 = cut_n.lo
	var chi: Vector3 = cut_n.hi
	for p in pieces:
		var b =  _bounds(p)
		if not _overlap(b[0], b[1], clo, chi, EPS):
			out.append(p)
			continue
		out.append_array(_minus(p, cut_n.planes, EPS))
	return out


func _bone_planes() -> Array:
	if bone_r <= 0.0:
		return []
	var out =  []
	if bone_axis.length_squared() > 0.25:
		var ax =  bone_axis.normalized()
		var t1 =  ax.cross(Vector3.RIGHT if absf(ax.x) < 0.9 else Vector3.FORWARD).normalized()
		var t2 =  ax.cross(t1)
		for i in 8:
			var a =  TAU * (i + 0.5) / 8.0
			out.append(Plane((t1 * cos(a) + t2 * sin(a)).normalized(), bone_r))
		return out
	for n in FACE_N:
		out.append(Plane(n, bone_r))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				out.append(Plane(Vector3(sx, sy, sz).normalized(), bone_r * 1.15))
	return out


func _box_planes(grow: float) -> Array:
	return [
		Plane(Vector3.RIGHT, half.x + grow), Plane(Vector3.LEFT, half.x + grow), 
		Plane(Vector3.UP, half.y + grow), Plane(Vector3.DOWN, half.y + grow), 
		Plane(Vector3.BACK, half.z + grow), Plane(Vector3.FORWARD, half.z + grow), 
	]


func _poly(poly: PackedVector3Array, nrm: Vector3, col: Color) -> void :
	var cnt =  poly.size()
	if cnt < 3:
		return
	var p0 =  poly[0]
	var area =  Vector3.ZERO
	for i in range(1, cnt - 1):
		area += (poly[i] - p0).cross(poly[i + 1] - p0)
	if area.length_squared() < 1e-16:
		return
	var flip =  area.dot(nrm) > 0.0
	_reserve(_vn + (cnt - 2) * 3)
	for i in range(1, cnt - 1):
		var o =  _vn
		_vn += 3
		_v[o] = p0
		if flip:
			_v[o + 1] = poly[i + 1]
			_v[o + 2] = poly[i]
		else:
			_v[o + 1] = poly[i]
			_v[o + 2] = poly[i + 1]
		_n[o] = nrm
		_n[o + 1] = nrm
		_n[o + 2] = nrm
		_c[o] = col
		_c[o + 1] = col
		_c[o + 2] = col


static func _chunk(part: String, s: Vector3, w: Vector3, r: float, cap: float, kind: int, deep: float, 
		rng: RandomNumberGenerator) -> Array:
	var u =  w.cross(Vector3.UP if absf(w.y) < 0.9 else Vector3.RIGHT).normalized()
	var v =  w.cross(u)
	var psi =  rng.randf() * TAU
	var axis =  DollTissue.bone_axis(part)
	var along =  axis - w * axis.dot(w)
	if along.length_squared() > 0.04 and rng.randf() < LIMB_ALIGN:
		psi = atan2(along.dot(v), along.dot(u))
	var h: float = deep if deep > 0.0 else r * rng.randf_range(DEPTH[kind].x, DEPTH[kind].y)
	var reach =  maxf(r * REACH, REACH_MIN)
	var out =  [_piece(s, w, u, v, r, h, cap, psi, LOBES[kind], STRETCH[kind], SLOPE[kind], reach, rng)]
	var face =  _face_n(s, _half_of(part))
	var sats =  rng.randi_range(SATELLITES[kind].x, SATELLITES[kind].y)
	for i in sats:
		var phi =  rng.randf() * TAU
		var rs =  r * rng.randf_range(SAT_R.x, SAT_R.y)
		var lobes =  rng.randi_range(SAT_LOBES.x, SAT_LOBES.y)
		var room =  cap - rs / cos(PI / lobes) * LOBE_R.y
		if room <= 0.0:
			continue
		var off =  minf(r * rng.randf_range(SAT_OFF.x, SAT_OFF.y), room)
		var c =  s + (u * cos(phi) + v * sin(phi)) * off
		c -= face * (c - s).dot(face)
		var hs =  h * (rs / r) * rng.randf_range(DEPTH[kind].x, DEPTH[kind].y)
		out.append(_piece(c, w, u, v, rs, hs, cap, psi + rng.randf() * PI, 
			Vector2i(lobes, lobes), STRETCH[kind], SLOPE[kind], reach, rng))
	return out


static func _piece(s: Vector3, w: Vector3, u: Vector3, v: Vector3, r: float, h: float, cap: float, 
		psi: float, lobes: Vector2i, stretch: Vector2, slope: Vector2, reach: float, 
		rng: RandomNumberGenerator) -> Dictionary:
	var n =  rng.randi_range(lobes.x, lobes.y)
	var e =  rng.randf_range(stretch.x, stretch.y)
	var ax_a =  sqrt(e)
	var ax_b =  1.0 / ax_a
	var limit =  cap * cos(PI / n)
	var step =  TAU / n
	var start =  rng.randf() * TAU
	var planes =  []
	for i in n:
		var th =  start + step * (i + rng.randf_range( - LOBE_JITTER, LOBE_JITTER))
		var rel =  th - psi
		var ell =  1.0 / sqrt(pow(cos(rel) / ax_a, 2.0) + pow(sin(rel) / ax_b, 2.0))
		var ri =  minf(r * ell * rng.randf_range(LOBE_R.x, LOBE_R.y), limit)
		var q =  u * cos(th) + v * sin(th)
		var beta =  deg_to_rad(rng.randf_range(slope.x, slope.y))
		planes.append(Plane((q * cos(beta) + w * sin(beta)).normalized(), s + q * ri))
	var tilt =  u * rng.randf_range( - TILT, TILT) + v * rng.randf_range( - TILT, TILT)
	planes.append(Plane((w + tilt).normalized(), s + w * h))
	return {"planes": planes, "reach": reach, "tint": rng.randi()}


static func _half_of(part: String) -> Vector3:
	return (DollGeometry.PARTS[part].size as Vector3) * 0.5


static func _cap_of(part: String, share: float) -> float:
	var box: Vector3 = DollGeometry.PARTS[part].size
	return share * minf(box.x, minf(box.y, box.z))


static func _face_n(p: Vector3, hb: Vector3) -> Vector3:
	var gap =  hb - p.abs()
	if gap.x <= gap.y and gap.x <= gap.z:
		return Vector3(1.0 if p.x >= 0.0 else -1.0, 0.0, 0.0)
	if gap.y <= gap.z:
		return Vector3(0.0, 1.0 if p.y >= 0.0 else -1.0, 0.0)
	return Vector3(0.0, 0.0, 1.0 if p.z >= 0.0 else -1.0)


static func _on_face(p: Vector3, hb: Vector3) -> Vector3:
	var n =  _face_n(p, hb)
	var q =  p.clamp( - hb, hb)
	return q - n * q.dot(n) + n * hb.dot(n.abs())


static func _into(d: Vector3, p: Vector3, hb: Vector3) -> Vector3:
	var n =  _face_n(p, hb)
	var w =  d - n * FACE_PULL
	if w.length_squared() < 1e-08 or w.dot(n) >= 0.0:
		return - n
	return w.normalized()


static func _rect(lo: Vector3, hi: Vector3, iu: int, iv: int) -> PackedVector3Array:
	var p10 =  lo
	p10[iu] = hi[iu]
	var p11 =  p10
	p11[iv] = hi[iv]
	var p01 =  lo
	p01[iv] = hi[iv]
	return PackedVector3Array([lo, p10, p11, p01])


static func _plane_quad(pl: Plane) -> PackedVector3Array:
	var n =  pl.normal
	var c =  n * pl.d
	var t1 =  n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized() * 2.0
	var t2 =  n.cross(t1)
	return PackedVector3Array([c + t1 + t2, c + t1 - t2, c - t1 - t2, c - t1 + t2])


static func _clip(poly: PackedVector3Array, n: Vector3, d: float) -> PackedVector3Array:
	var out =  PackedVector3Array()
	var cnt =  poly.size()
	if cnt == 0:
		return out
	var prev =  poly[cnt - 1]
	var dp =  n.dot(prev) - d
	for i in cnt:
		var cur =  poly[i]
		var dc =  n.dot(cur) - d
		if dc <= 0.0:
			if dp > 0.0 and dc < 0.0:
				out.append(prev.lerp(cur, dp / (dp - dc)))
			out.append(cur)
		elif dp < 0.0:
			out.append(prev.lerp(cur, dp / (dp - dc)))
		prev = cur
		dp = dc
	return out


static func _clip_all(poly: PackedVector3Array, planes: Array) -> PackedVector3Array:
	var out =  poly
	for pl in planes:
		out = _clip(out, (pl as Plane).normal, (pl as Plane).d)
		if out.size() < 3:
			return PackedVector3Array()
	return out


static func _minus(poly: PackedVector3Array, planes: Array, eps: float) -> Array:
	for pl in planes:
		var n: Vector3 = (pl as Plane).normal
		var d: float = (pl as Plane).d - eps
		var clear =  true
		for v in poly:
			if n.dot(v) - d < 0.0:
				clear = false
				break
		if clear:
			return [poly]
	var out =  []
	var rest =  poly
	for pl in planes:
		var n: Vector3 = (pl as Plane).normal
		var d: float = (pl as Plane).d - eps
		var o =  _clip(rest, - n, - d)
		if o.size() >= 3:
			out.append(o)
		rest = _clip(rest, n, d)
		if rest.size() < 3:
			return out
	return out


static func _inside(planes: Array, p: Vector3) -> bool:
	for pl in planes:
		if (pl as Plane).distance_to(p) >= 0.0:
			return false
	return true


static func _sd(planes: Array, p: Vector3) -> float:
	var best =  - INF
	for pl in planes:
		best = maxf(best, (pl as Plane).distance_to(p))
	return best


static func _bounds(poly: PackedVector3Array) -> Array:
	var lo =  poly[0]
	var hi =  poly[0]
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	return [lo, hi]


static func _overlap(alo: Vector3, ahi: Vector3, blo: Vector3, bhi: Vector3, grow: float) -> bool:
	return (alo.x <= bhi.x + grow and blo.x <= ahi.x + grow
		and alo.y <= bhi.y + grow and blo.y <= ahi.y + grow
		and alo.z <= bhi.z + grow and blo.z <= ahi.z + grow)
