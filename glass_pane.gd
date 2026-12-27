class_name GlassPane
extends RefCounted

const FRAME_TOL =  0.002
const NO_EDGE =  9.0
const MIN_AREA =  1.5e-06
const FAR =  4.0
const PIECES_MAX =  900
const TOUCH =  0.0006
const GRID =  0.01
const EDGE_CELL =  0.05
const RADIALS =  Vector2i(8, 12)
const RING_GROW =  Vector2(1.5, 1.8)
const RING_JITTER =  0.16
const BEND =  0.11
const TAIL_GROW =  Vector2(1.2, 1.5)
const TAIL_BEND =  0.08
const LINE_FADE =  Vector2(0.3, 1.6)
const HOLE_NEXT_REACH =  2.5
const FIRST_RING =  Vector2(0.05, 0.075)
const LONG_RADIALS =  Vector2i(3, 5)
const SPLIT_RING =  Vector2(0.12, 0.6)
const SPLIT_RADIAL =  Vector2(0.04, 0.45)
const HOLE_NEXT =  0.35
const COLLAPSE =  Vector2(0.25, 0.45)
const COLLAPSE_HITS =  Vector2i(4, 7)
const COLLAPSE_HITS_L =  Vector2i(9, 13)
const CHUNK_REACH =  Vector2(0.3, 0.35)
const CHUNK_AT =  Vector2(1.4, 0.5)
const CHUNK_RAND =  0.6
const CHUNK_R =  Vector2(0.11, 0.12)
const CHUNK_GROW =  0.7
const CHUNK_ARC =  Vector2(2.1, 4.2)
const SMASH_RADIALS =  Vector2i(12, 18)
const SMASH_SPLIT =  0.004
const SMASH_SHEETS =  Vector2i(2, 4)
const TILT =  Vector2(0.6, 2.4)
const TILT_FAR =  0.3
const FROST_BAND =  2.0
const FROST_MAX =  0.85

static var _src_cache =  {}

var node: MeshInstance3D
var laminated =  false
var origin =  Vector3.ZERO
var ax =  Vector3.RIGHT
var ay =  Vector3.UP
var az =  Vector3.BACK
var outline =  PackedVector2Array()
var tri2 =  PackedVector2Array()
var tri3 =  PackedVector3Array()
var trin =  PackedVector3Array()
var tric =  PackedColorArray()
var pieces: Array = []
var area0 =  0.0
var lost =  0.0
var broken =  false
var hits =  0
var collapse_hits =  0
var unit =  1.0
var impacts =  PackedVector2Array()
var byid =  {}
var _next_id =  1
var chunks: Array = []
var history: Array = []
var _last =  0
var _mp =  Vector3.ZERO
var _mn =  Vector3.ZERO
var _mc =  Color.WHITE
var _edge_grid =  {}


class Piece:
	var poly =  PackedVector2Array()
	var area =  0.0
	var center =  Vector2.ZERO
	var ring =  99
	var frame =  false
	var tilt =  Vector2.ZERO
	var frost =  0.0
	var q =  Vector2(INF, INF)
	var reach =  1.0
	var id =  0
	var nb =  PackedInt32Array()
	var pos =  PackedVector3Array()
	var nrm =  PackedVector3Array()
	var col =  PackedColorArray()
	var uv =  PackedVector2Array()
	var uv2 =  PackedVector2Array()


func _init(mi: MeshInstance3D, is_laminated: bool) -> void :
	node = mi
	laminated = is_laminated
	if mi == null or mi.mesh == null:
		return
	var gs =  mi.global_basis.get_scale()
	unit = 3.0 / maxf(gs.x + gs.y + gs.z, 0.0001)
	var src =  _source(mi.mesh)
	tri3 = src[0]
	trin = src[1]
	tric = src[2]
	if tri3.size() < 3:
		return
	var sum =  Vector3.ZERO
	var c =  Vector3.ZERO
	for t in range(0, tri3.size(), 3):
		var fn =  (tri3[t + 1] - tri3[t]).cross(tri3[t + 2] - tri3[t])
		if sum.length_squared() > 0.0 and fn.dot(sum) < 0.0:
			fn = - fn
		sum += fn
		c += (tri3[t] + tri3[t + 1] + tri3[t + 2]) / 3.0
	az = sum.normalized()
	origin = c / (tri3.size() / 3.0)
	ax = (Vector3.UP.cross(az) if absf(az.y) < 0.95 else Vector3.RIGHT.cross(az)).normalized()
	ay = az.cross(ax).normalized()
	tri2.resize(tri3.size())
	for i in tri3.size():
		tri2[i] = to2d(tri3[i])
	outline = _outline()
	if outline.size() < 3:
		return
	_index_outline()
	var p =  Piece.new()
	p.poly = outline
	_bake(p)
	_add(p)
	area0 = p.area


static func _source(mesh: Mesh) -> Array:
	var key =  mesh.get_instance_id()
	if _src_cache.has(key):
		return _src_cache[key]
	var pos =  PackedVector3Array()
	var nrm =  PackedVector3Array()
	var col =  PackedColorArray()
	for s in mesh.get_surface_count():
		var a =  mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var cc: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if ix.is_empty():
			ix.resize(v.size())
			for k in v.size():
				ix[k] = k
		for k in ix:
			pos.append(v[k])
			nrm.append(n[k] if k < n.size() else Vector3.ZERO)
			col.append(cc[k] if k < cc.size() else Color.WHITE)
	var out =  [pos, nrm, col]
	_src_cache[key] = out
	return out


func ok() -> bool:
	return not pieces.is_empty() or broken


func to2d(p: Vector3) -> Vector2:
	var d =  p - origin
	return Vector2(d.dot(ax), d.dot(ay))


func _outline() -> PackedVector2Array:
	var keys =  {}
	var pts: Array[Vector2] = []
	var tri_keys: Array = []
	for i in tri2.size():
		var k =  Vector2i(roundi(tri2[i].x * 20000.0), roundi(tri2[i].y * 20000.0))
		if not keys.has(k):
			keys[k] = pts.size()
			pts.append(tri2[i])
		tri_keys.append(int(keys[k]))
	var count =  {}
	for t in range(0, tri_keys.size(), 3):
		for e in 3:
			var a: int = tri_keys[t + e]
			var b: int = tri_keys[t + (e + 1) % 3]
			var ek =  Vector2i(mini(a, b), maxi(a, b))
			count[ek] = int(count.get(ek, 0)) + 1
	var nxt =  {}
	for ek: Vector2i in count:
		if int(count[ek]) == 1:
			nxt.get_or_add(ek.x, []).append(ek.y)
			nxt.get_or_add(ek.y, []).append(ek.x)
	var poly =  PackedVector2Array()
	var start =  -1
	var cur =  -2
	if not nxt.is_empty():
		start = nxt.keys()[0]
		var prev =  -1
		cur = start
		for guard in nxt.size() + 1:
			poly.append(pts[cur])
			var opts: Array = nxt[cur]
			var go: int = opts[0] if opts[0] != prev else (opts[1] if opts.size() > 1 else -1)
			prev = cur
			cur = go
			if cur == start or cur < 0:
				break
	if poly.size() < 3 or cur != start:
		var cloud =  PackedVector2Array(pts)
		poly = Geometry2D.convex_hull(cloud)
		if poly.size() > 1 and poly[0] == poly[poly.size() - 1]:
			poly.remove_at(poly.size() - 1)
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	return poly


func project(p: Vector3, d: Vector3, reach: float) -> Variant:
	var best =  INF
	var out: Variant = null
	var dn =  d.normalized()
	for t in range(0, tri3.size(), 3):
		var x: Variant = Geometry3D.ray_intersects_triangle(p - dn * reach, dn, tri3[t], tri3[t + 1], tri3[t + 2]) if dn.length_squared() > 0.0 else null
		if x != null:
			var k =  ((x as Vector3) - p).length()
			if k < best and k < reach:
				best = k
				out = x
	if out != null:
		return out
	for t in range(0, tri3.size(), 3):
		var c =  _closest_on_tri(p, tri3[t], tri3[t + 1], tri3[t + 2])
		var k =  c.distance_to(p)
		if k < best:
			best = k
			out = c
	return out if best < reach else null


func _map(q: Vector2) -> Array:
	_map_at(q)
	return [_mp, _mn, _mc]


func _map_at(q: Vector2) -> void :
	var lb =  _bary(q, tri2[_last], tri2[_last + 1], tri2[_last + 2])
	if lb.x >= 0.0 and lb.y >= 0.0 and lb.z >= 0.0:
		_mp = tri3[_last] * lb.x + tri3[_last + 1] * lb.y + tri3[_last + 2] * lb.z
		_mn = (trin[_last] * lb.x + trin[_last + 1] * lb.y + trin[_last + 2] * lb.z).normalized()
		_mc = tric[_last] * lb.x + tric[_last + 1] * lb.y + tric[_last + 2] * lb.z
		return
	var best =  - INF
	var bt =  0
	var bb =  Vector3(1.0, 0.0, 0.0)
	for t in range(0, tri2.size(), 3):
		var b =  _bary(q, tri2[t], tri2[t + 1], tri2[t + 2])
		var m =  minf(b.x, minf(b.y, b.z))
		if m > best:
			best = m
			bt = t
			bb = b
			if m >= 0.0:
				break
	_last = bt
	if best < 0.0:
		bb = Vector3(maxf(bb.x, 0.0), maxf(bb.y, 0.0), maxf(bb.z, 0.0))
		var s =  bb.x + bb.y + bb.z
		bb = bb / s if s > 0.0 else Vector3(1.0, 0.0, 0.0)
		var p0 =  tri3[bt] * bb.x + tri3[bt + 1] * bb.y + tri3[bt + 2] * bb.z
		var lift =  (origin + ax * q.x + ay * q.y) - p0
		p0 += lift - az * lift.dot(az)
		_mp = p0
		_mn = (trin[bt] * bb.x + trin[bt + 1] * bb.y + trin[bt + 2] * bb.z).normalized()
		_mc = tric[bt] * bb.x + tric[bt + 1] * bb.y + tric[bt + 2] * bb.z
		return
	_mp = tri3[bt] * bb.x + tri3[bt + 1] * bb.y + tri3[bt + 2] * bb.z
	_mn = (trin[bt] * bb.x + trin[bt + 1] * bb.y + trin[bt + 2] * bb.z).normalized()
	_mc = tric[bt] * bb.x + tric[bt + 1] * bb.y + tric[bt + 2] * bb.z


static func _closest_on_tri(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab =  b - a
	var ac =  c - a
	var ap =  p - a
	var d1 =  ab.dot(ap)
	var d2 =  ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bp =  p - b
	var d3 =  ab.dot(bp)
	var d4 =  ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc =  d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var cp =  p - c
	var d5 =  ab.dot(cp)
	var d6 =  ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb =  d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va =  d3 * d6 - d5 * d4
	if va <= 0.0 and (d4 - d3) >= 0.0 and (d5 - d6) >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var den =  1.0 / (va + vb + vc)
	return a + ab * (vb * den) + ac * (vc * den)


static func _bary(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Vector3:
	var v0 =  b - a
	var v1 =  c - a
	var v2 =  p - a
	var den =  v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-14:
		return Vector3(-1.0, -1.0, -1.0)
	var v =  (v2.x * v1.y - v1.x * v2.y) / den
	var w =  (v0.x * v2.y - v2.x * v0.y) / den
	return Vector3(1.0 - v - w, v, w)


func _index_outline() -> void :
	_edge_grid = {}
	var n =  outline.size()
	for i in n:
		var a =  outline[i]
		var b =  outline[(i + 1) % n]
		var lo =  Vector2i(floori((minf(a.x, b.x) - FRAME_TOL) / EDGE_CELL), floori((minf(a.y, b.y) - FRAME_TOL) / EDGE_CELL))
		var hi =  Vector2i(floori((maxf(a.x, b.x) + FRAME_TOL) / EDGE_CELL), floori((maxf(a.y, b.y) + FRAME_TOL) / EDGE_CELL))
		for gx in range(lo.x, hi.x + 1):
			for gy in range(lo.y, hi.y + 1):
				var key =  Vector2i(gx, gy)
				var list: PackedInt32Array = _edge_grid.get(key, PackedInt32Array())
				list.append(i)
				_edge_grid[key] = list


func _near_outline(q: Vector2) -> bool:
	var list: Variant = _edge_grid.get(Vector2i(floori(q.x / EDGE_CELL), floori(q.y / EDGE_CELL)))
	if list == null:
		return false
	var n =  outline.size()
	for i: int in list:
		var a =  outline[i]
		var b =  outline[(i + 1) % n]
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)) < FRAME_TOL:
			return true
	return false


func _bake(pc: Piece) -> void :
	var poly =  pc.poly
	var n =  poly.size()
	pc.area = absf(_signed_area(poly))
	var cc =  Vector2.ZERO
	for v in poly:
		cc += v
	pc.center = cc / maxf(n, 1)
	var idx =  Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		idx = Geometry2D.triangulate_delaunay(poly)
	var near =  PackedByteArray()
	near.resize(n)
	for i in n:
		near[i] = 1 if _near_outline(poly[i]) else 0
		if near[i] == 1:
			pc.frame = true
	var frame =  PackedByteArray()
	frame.resize(n)
	for i in n:
		var j =  (i + 1) % n
		frame[i] = 1 if near[i] == 1 and near[j] == 1 and _near_outline((poly[i] + poly[j]) * 0.5) else 0
	var mp =  PackedVector3Array()
	var mn =  PackedVector3Array()
	var mc =  PackedColorArray()
	mp.resize(n)
	mn.resize(n)
	mc.resize(n)
	var tn =  ax * pc.tilt.x + ay * pc.tilt.y
	for i in n:
		_map_at(poly[i])
		mp[i] = _mp
		mn[i] = (_mn + tn).normalized()
		mc[i] = _mc
	var cnt =  idx.size()
	var pos =  PackedVector3Array()
	var nrm =  PackedVector3Array()
	var col =  PackedColorArray()
	var uv =  PackedVector2Array()
	var uv2 =  PackedVector2Array()
	pos.resize(cnt)
	nrm.resize(cnt)
	col.resize(cnt)
	uv.resize(cnt)
	uv2.resize(cnt)
	var fades =  pc.q.x != INF
	var fq =  pc.q
	var fr =  pc.reach * LINE_FADE.y
	var frost =  pc.frost
	var w =  0
	for t in range(0, cnt, 3):
		var ia =  idx[t]
		var ib =  idx[t + 1]
		var ic =  idx[t + 2]
		var a =  poly[ia]
		var b =  poly[ib]
		var c =  poly[ic]
		var a2 =  absf((b - a).cross(c - a))
		if a2 < 1e-12:
			continue
		var h =  Vector3(a2 / maxf(b.distance_to(c), 1e-09), a2 / maxf(c.distance_to(a), 1e-09), a2 / maxf(a.distance_to(b), 1e-09))
		var k0 =  (frame[ib] == 0) if ic == (ib + 1) % n else ((frame[ic] == 0) if ib == (ic + 1) % n else false)
		var k1 =  (frame[ic] == 0) if ia == (ic + 1) % n else ((frame[ia] == 0) if ic == (ia + 1) % n else false)
		var k2 =  (frame[ia] == 0) if ib == (ia + 1) % n else ((frame[ib] == 0) if ia == (ib + 1) % n else false)
		var fade =  Vector3.ONE
		if fades:
			fade = Vector3(clampf(1.0 - ((b + c) * 0.5).distance_to(fq) / fr, LINE_FADE.x, 1.0), 
				clampf(1.0 - ((c + a) * 0.5).distance_to(fq) / fr, LINE_FADE.x, 1.0), 
				clampf(1.0 - ((a + b) * 0.5).distance_to(fq) / fr, LINE_FADE.x, 1.0))
		var e0 =  0.0 if k0 else NO_EDGE
		var e1 =  0.0 if k1 else NO_EDGE
		var e2 =  0.0 if k2 else NO_EDGE
		pos[w] = mp[ia]
		nrm[w] = mn[ia]
		col[w] = mc[ia]
		uv[w] = Vector2(h.x / fade.x if k0 else NO_EDGE, e1)
		uv2[w] = Vector2(e2, frost)
		pos[w + 1] = mp[ib]
		nrm[w + 1] = mn[ib]
		col[w + 1] = mc[ib]
		uv[w + 1] = Vector2(e0, h.y / fade.y if k1 else NO_EDGE)
		uv2[w + 1] = Vector2(e2, frost)
		pos[w + 2] = mp[ic]
		nrm[w + 2] = mn[ic]
		col[w + 2] = mc[ic]
		uv[w + 2] = Vector2(e0, e1)
		uv2[w + 2] = Vector2(h.z / fade.z if k2 else NO_EDGE, frost)
		w += 3
	if w < cnt:
		pos.resize(w)
		nrm.resize(w)
		col.resize(w)
		uv.resize(w)
		uv2.resize(w)
	pc.pos = pos
	pc.nrm = nrm
	pc.col = col
	pc.uv = uv
	pc.uv2 = uv2


static func _signed_area(poly: PackedVector2Array) -> float:
	var s =  0.0
	for i in poly.size():
		var a =  poly[i]
		var b =  poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


func piece_at(q: Vector2) -> int:
	for i in pieces.size():
		if Geometry2D.is_point_in_polygon(q, (pieces[i] as Piece).poly):
			return i
	return -1


func hit(q: Vector2, r_crack: float, r_hole: float, seed_value: int) -> Array:
	chunks = []
	if broken:
		return []
	var hp =  piece_at(q)
	if hp < 0:
		return []
	hits += 1
	var rng =  RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + hits
	if collapse_hits == 0:
		var ch =  COLLAPSE_HITS_L if laminated else COLLAPSE_HITS
		collapse_hits = rng.randi_range(ch.x, ch.y)
	var r_frost =  maxf(r_hole, r_crack * FIRST_RING.y) * (1.0 + FROST_BAND)
	var src =  pieces[hp] as Piece
	var fallen: Array = []
	var old_nb =  src.nb.duplicate()
	pieces.remove_at(hp)
	_unlink(src)
	var fresh: Array = []
	if pieces.size() + 1 >= PIECES_MAX:
		fallen.append(src)
	else:
		var cells =  _pattern(q, r_crack, rng)
		var hole_ring =  -1
		for cell in cells:
			if float(cell[2]) <= r_hole:
				hole_ring = maxi(hole_ring, int(cell[1]))
		var sbox =  _box(src.poly)
		for cell in cells:
			var cpoly =  cell[0] as PackedVector2Array
			if not sbox.intersects(_box(cpoly)):
				continue
			var parts =  Geometry2D.intersect_polygons(src.poly, cpoly)
			for part: PackedVector2Array in parts:
				if part.size() < 3 or Geometry2D.is_polygon_clockwise(part):
					continue
				if absf(_signed_area(part)) < MIN_AREA:
					continue
				var pc =  Piece.new()
				pc.poly = part
				pc.ring = int(cell[1])
				pc.q = q
				pc.reach = r_crack
				_shade(pc, q, r_frost, float(cell[2]) >= FAR, rng)
				_bake(pc)
				var drop =  r_hole > 0.0 and (pc.ring <= hole_ring or pc.center.distance_to(q) < r_hole)
				if not drop and r_hole > 0.0 and pc.ring == hole_ring + 1 and rng.randf() < HOLE_NEXT and _reach_of(pc.poly, q) < r_hole * HOLE_NEXT_REACH:
					drop = true
				if drop:
					fallen.append(pc)
				else:
					_add(pc)
					fresh.append(pc)
	if r_hole > 0.0:
		var keep: Array = []
		for each in pieces:
			var pc =  each as Piece
			var inside =  true
			for v in pc.poly:
				if v.distance_to(q) > r_hole * 1.25:
					inside = false
					break
			if inside:
				fallen.append(pc)
			else:
				keep.append(pc)
		pieces = keep
	var olds: Array = []
	for i in old_nb:
		if byid.has(i):
			olds.append(byid[i])
	_link(fresh, olds)
	for pc in fallen:
		_unlink(pc as Piece)
	var k =  0 if laminated else 1
	var worn =  0.0
	for im in impacts:
		worn += maxf(0.0, 1.0 - q.distance_to(im) / (CHUNK_REACH[k] * unit))
	impacts.append(q)
	if worn + rng.randf() * CHUNK_RAND >= CHUNK_AT[k]:
		var rc =  CHUNK_R[k] * unit * (1.0 + CHUNK_GROW * minf(worn, 3.0))
		var aim =  rng.randf() * TAU
		var arc =  rng.randf_range(CHUNK_ARC.x, CHUNK_ARC.y)
		var core =  maxf(r_hole, r_crack * FIRST_RING.y) * 3.0
		var keep: Array = []
		var out: Array = []
		for each in pieces:
			var pc =  each as Piece
			var far =  _reach_of(pc.poly, q)
			if far <= rc * 1.15 and (far <= core or absf(angle_difference((pc.center - q).angle(), aim)) <= arc * 0.5):
				out.append(pc)
			else:
				keep.append(pc)
		pieces = keep
		chunks.append_array(_cut_off(out))
	chunks.append_array(_cut_off(_islands()))
	var dropped =  fallen.size()
	for each in fallen:
		lost += (each as Piece).area
	for group in chunks:
		dropped += (group as Array).size()
		for each in group:
			lost += (each as Piece).area
	if hits >= collapse_hits or area0 > 0.0 and lost / area0 > COLLAPSE[k]:
		broken = true
	history.append([snappedf(q.x, 0.01), snappedf(q.y, 0.01), pieces.size(), dropped])
	return fallen


func smash(q: Vector2, seed_value: int) -> Array:
	var rng =  RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 104729
	var ext =  0.0
	for v in outline:
		ext = maxf(ext, v.distance_to(q))
	var cells =  _pattern(q, ext * 1.05, rng, RADIALS if laminated else SMASH_RADIALS)
	var boxes: Array[Rect2] = []
	for cell in cells:
		boxes.append(_box(cell[0] as PackedVector2Array))
	var r_frost =  ext * FIRST_RING.y * 2.0
	var out: Array = []
	for each in pieces:
		var pc =  each as Piece
		if pc.area < SMASH_SPLIT * unit * unit:
			out.append(pc)
			continue
		var box =  _box(pc.poly)
		for ci in cells.size():
			if not box.intersects(boxes[ci]):
				continue
			for part: PackedVector2Array in Geometry2D.intersect_polygons(pc.poly, cells[ci][0] as PackedVector2Array):
				if part.size() < 3 or Geometry2D.is_polygon_clockwise(part) or absf(_signed_area(part)) < MIN_AREA:
					continue
				var np =  Piece.new()
				np.poly = part
				np.ring = int(cells[ci][1])
				np.q = q
				np.reach = ext
				_shade(np, q, r_frost, float(cells[ci][2]) >= FAR, rng)
				_bake(np)
				out.append(np)
	pieces.clear()
	byid.clear()
	broken = true
	var groups: Array = []
	if not laminated:
		for pc in out:
			groups.append([pc])
		return groups
	var sheets =  rng.randi_range(SMASH_SHEETS.x, SMASH_SHEETS.y)
	var base =  rng.randf() * TAU
	var bins: Array = []
	for i in sheets:
		bins.append([])
	for each in out:
		var pc =  each as Piece
		var a =  fposmod((pc.center - q).angle() - base, TAU)
		(bins[mini(int(a / TAU * sheets), sheets - 1)] as Array).append(pc)
	for b in bins:
		if not (b as Array).is_empty():
			groups.append(b)
	return groups


static func _box(poly: PackedVector2Array) -> Rect2:
	var lo =  Vector2.INF
	var hi =  - Vector2.INF
	for v in poly:
		lo = lo.min(v)
		hi = hi.max(v)
	return Rect2(lo, hi - lo)


static func _reach_of(poly: PackedVector2Array, q: Vector2) -> float:
	var r =  0.0
	for v in poly:
		r = maxf(r, v.distance_to(q))
	return r


func _shade(pc: Piece, q: Vector2, r_frost: float, far: bool, rng: RandomNumberGenerator) -> void :
	var cc =  Vector2.ZERO
	for v in pc.poly:
		cc += v
	cc /= maxf(pc.poly.size(), 1)
	var out =  (cc - q).normalized() if cc.distance_squared_to(q) > 1e-10 else Vector2.RIGHT
	var a =  deg_to_rad(TILT_FAR if far else rng.randf_range(TILT.x, TILT.y))
	pc.tilt = (out * 0.7 + Vector2.from_angle(rng.randf() * TAU) * 0.6).normalized() * tan(a)
	pc.frost = clampf(1.0 - cc.distance_to(q) / maxf(r_frost, 1e-05), 0.0, 1.0) * FROST_MAX


func _pattern(c: Vector2, r_crack: float, rng: RandomNumberGenerator, radials =  RADIALS) -> Array:
	var n =  rng.randi_range(radials.x, radials.y)
	var base =  rng.randf() * TAU
	var ang =  PackedFloat32Array()
	for i in n:
		ang.append(base + TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / n)
	var radii =  PackedFloat32Array()
	var r =  r_crack * rng.randf_range(FIRST_RING.x, FIRST_RING.y)
	while r < r_crack:
		radii.append(r)
		r *= rng.randf_range(RING_GROW.x, RING_GROW.y)
	radii.append(r_crack)
	var nk =  radii.size()
	var pts: Array = []
	var bend =  PackedFloat32Array()
	bend.resize(n)
	for i in n:
		var row =  PackedVector2Array()
		for k in nk:
			bend[i] += rng.randf_range( - BEND, BEND)
			bend[i] *= 0.75
			var a =  ang[i] + bend[i]
			row.append(c + Vector2(cos(a), sin(a)) * radii[k] * rng.randf_range(1.0 - RING_JITTER, 1.0 + RING_JITTER))
		pts.append(row)
	var m =  rng.randi_range(LONG_RADIALS.x, LONG_RADIALS.y)
	var long =  PackedInt32Array()
	var off =  rng.randi_range(0, n - 1)
	for j in m:
		var li =  (off + roundi(float(j) * n / m)) % n
		if not long.has(li):
			long.append(li)
	long.sort()
	var parent =  PackedInt32Array()
	parent.resize(n * (nk - 1) + n)
	for i in parent.size():
		parent[i] = i
	var cells: Array = []
	var groups =  {}
	for k in nk - 1:
		var t =  float(k) / maxf(nk - 2, 1)
		for i in n:
			var id =  k * n + i
			if k + 1 < nk - 1 and rng.randf() < lerpf(SPLIT_RING.x, SPLIT_RING.y, t):
				_union(parent, id, (k + 1) * n + i)
			if rng.randf() < lerpf(SPLIT_RADIAL.x, SPLIT_RADIAL.y, t):
				_union(parent, id, k * n + (i + 1) % n)
	for k in nk - 1:
		for i in n:
			var j =  (i + 1) % n
			var p0: Vector2 = (pts[i] as PackedVector2Array)[k]
			var p1: Vector2 = (pts[j] as PackedVector2Array)[k]
			var p2: Vector2 = (pts[j] as PackedVector2Array)[k + 1]
			var p3: Vector2 = (pts[i] as PackedVector2Array)[k + 1]
			var root =  _find(parent, k * n + i)
			groups.get_or_add(root, []).append([PackedVector2Array([p0, p1, p2, p3]), k, radii[k + 1]])
	for i in n:
		var j =  (i + 1) % n
		cells.append([PackedVector2Array([c, (pts[i] as PackedVector2Array)[0], (pts[j] as PackedVector2Array)[0]]), -1, radii[0]])
	for root in groups:
		var list: Array = groups[root]
		var polys: Array = [list[0][0]]
		var ring: int = list[0][1]
		var reach: float = list[0][2]
		for e in range(1, list.size()):
			ring = mini(ring, int(list[e][1]))
			reach = maxf(reach, float(list[e][2]))
			var merged =  false
			for pi in polys.size():
				var u =  Geometry2D.merge_polygons(polys[pi] as PackedVector2Array, list[e][0] as PackedVector2Array)
				if u.size() == 1:
					polys[pi] = u[0]
					merged = true
					break
			if not merged:
				polys.append(list[e][0])
		for p in polys:
			cells.append([_ccw(p), ring, reach])
	var tails =  {}
	for li in long:
		var e: Vector2 = (pts[li] as PackedVector2Array)[nk - 1]
		var a0 =  (e - c).angle()
		var a =  a0
		var tr =  e.distance_to(c)
		var tail =  PackedVector2Array()
		while tr < FAR:
			tr = minf(tr * rng.randf_range(TAIL_GROW.x, TAIL_GROW.y) + 0.01, FAR)
			a += rng.randf_range( - TAIL_BEND, TAIL_BEND)
			a += (a0 - a) * 0.3
			tail.append(c + Vector2.from_angle(a) * tr)
		tails[li] = tail
	for li in long.size():
		var a =  long[li]
		var b =  long[(li + 1) % long.size()]
		var poly =  PackedVector2Array()
		var ta: PackedVector2Array = tails[a]
		for k in range(ta.size() - 1, -1, -1):
			poly.append(ta[k])
		var i =  a
		while true:
			poly.append((pts[i] as PackedVector2Array)[nk - 1])
			if i == b:
				break
			i = (i + 1) % n
		poly.append_array(tails[b] as PackedVector2Array)
		cells.append([_ccw(poly), nk, FAR])
	return cells


static func _ccw(p: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(p):
		var q =  p.duplicate()
		q.reverse()
		return q
	return p


static func _find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


static func _union(parent: PackedInt32Array, a: int, b: int) -> void :
	var ra =  _find(parent, a)
	var rb =  _find(parent, b)
	if ra != rb:
		parent[maxi(ra, rb)] = mini(ra, rb)


func _adjacency(list: Array, nf: int) -> Dictionary:
	var flo =  Vector2.INF
	var fhi =  - Vector2.INF
	for i in nf:
		for v in (list[i] as Piece).poly:
			flo = flo.min(v)
			fhi = fhi.max(v)
	flo -= Vector2(TOUCH, TOUCH) * 2.0
	fhi += Vector2(TOUCH, TOUCH) * 2.0
	var grid =  {}
	for i in list.size():
		var poly =  (list[i] as Piece).poly
		var ps =  poly.size()
		var old =  i >= nf
		for e in ps:
			var a =  poly[e]
			var b =  poly[(e + 1) % ps]
			if old and (maxf(a.x, b.x) < flo.x or minf(a.x, b.x) > fhi.x or maxf(a.y, b.y) < flo.y or minf(a.y, b.y) > fhi.y):
				continue
			_cells_into(grid, a, b, Vector2i(i, e))
	var touch =  {}
	var none: Array = []
	var none_d =  {}
	for i in list.size():
		var poly =  (list[i] as Piece).poly
		var old =  i >= nf
		for v in poly:
			if old and (v.x < flo.x or v.x > fhi.x or v.y < flo.y or v.y > fhi.y):
				continue
			var lo =  Vector2i(floori((v.x - TOUCH) / GRID), floori((v.y - TOUCH) / GRID))
			var hi =  Vector2i(floori((v.x + TOUCH) / GRID), floori((v.y + TOUCH) / GRID))
			var multi =  lo != hi
			var done: Dictionary = {} if multi else none_d
			for gx in range(lo.x, hi.x + 1):
				for gy in range(lo.y, hi.y + 1):
					for ref: Vector2i in grid.get(Vector2i(gx, gy), none):
						if ref.x == i or old and ref.x >= nf:
							continue
						if multi:
							if done.has(ref):
								continue
							done[ref] = true
						var other =  (list[ref.x] as Piece).poly
						var a =  other[ref.y]
						var b =  other[(ref.y + 1) % other.size()]
						if v.distance_to(Geometry2D.get_closest_point_to_segment(v, a, b)) < TOUCH:
							var key =  Vector2i(mini(i, ref.x), maxi(i, ref.x))
							touch[key] = int(touch.get(key, 0)) + 1
	var adj =  {}
	for key: Vector2i in touch:
		if int(touch[key]) >= 2:
			adj.get_or_add(key.x, []).append(key.y)
			adj.get_or_add(key.y, []).append(key.x)
	return adj


static func _cells_into(grid: Dictionary, a: Vector2, b: Vector2, ref: Vector2i) -> void :
	var c =  Vector2i(floori(a.x / GRID), floori(a.y / GRID))
	var end =  Vector2i(floori(b.x / GRID), floori(b.y / GRID))
	var l: Variant = grid.get(c)
	if l == null:
		grid[c] = [ref]
	else:
		(l as Array).append(ref)
	var d =  b - a
	var step =  Vector2i(1 if d.x > 0.0 else -1, 1 if d.y > 0.0 else -1)
	var t_max =  Vector2(INF, INF)
	var t_delta =  Vector2(INF, INF)
	if d.x != 0.0:
		t_max.x = ((c.x + (1 if d.x > 0.0 else 0)) * GRID - a.x) / d.x
		t_delta.x = GRID / absf(d.x)
	if d.y != 0.0:
		t_max.y = ((c.y + (1 if d.y > 0.0 else 0)) * GRID - a.y) / d.y
		t_delta.y = GRID / absf(d.y)
	var guard =  absi(end.x - c.x) + absi(end.y - c.y) + 2
	while c != end and guard > 0:
		if t_max.x < t_max.y:
			c.x += step.x
			t_max.x += t_delta.x
		else:
			c.y += step.y
			t_max.y += t_delta.y
		l = grid.get(c)
		if l == null:
			grid[c] = [ref]
		else:
			(l as Array).append(ref)
		guard -= 1


func _add(pc: Piece) -> void :
	pc.id = _next_id
	_next_id += 1
	byid[pc.id] = pc
	pieces.append(pc)


func _unlink(pc: Piece) -> void :
	for i in pc.nb:
		var other =  byid.get(i) as Piece
		if other != null:
			var at =  other.nb.find(pc.id)
			if at >= 0:
				other.nb.remove_at(at)
	pc.nb.clear()
	byid.erase(pc.id)


func _link(fresh: Array, olds: Array) -> void :
	if fresh.is_empty():
		return
	var local =  fresh + olds
	var nf =  fresh.size()
	var adj =  _adjacency(local, nf)
	for i: int in adj:
		for j: int in adj[i]:
			if i < j and i < nf:
				(local[i] as Piece).nb.append((local[j] as Piece).id)
				(local[j] as Piece).nb.append((local[i] as Piece).id)


func _islands() -> Array:
	var seen =  {}
	var queue: Array = []
	for each in pieces:
		var pc =  each as Piece
		if pc.frame:
			seen[pc.id] = true
			queue.append(pc)
	while not queue.is_empty():
		var cur =  queue.pop_back() as Piece
		for i in cur.nb:
			if not seen.has(i) and byid.has(i):
				seen[i] = true
				queue.append(byid[i])
	var keep: Array = []
	var fallen: Array = []
	for each in pieces:
		if seen.has((each as Piece).id):
			keep.append(each)
		else:
			fallen.append(each)
	pieces = keep
	return fallen


func _cut_off(list: Array) -> Array:
	var out: Array = []
	if list.is_empty():
		return out
	var inside =  {}
	for each in list:
		inside[(each as Piece).id] = each
	var seen =  {}
	for each in list:
		var pc =  each as Piece
		if seen.has(pc.id):
			continue
		var group: Array = []
		var queue: Array = [pc]
		seen[pc.id] = true
		while not queue.is_empty():
			var cur =  queue.pop_back() as Piece
			group.append(cur)
			for i in cur.nb:
				if inside.has(i) and not seen.has(i):
					seen[i] = true
					queue.append(inside[i])
		out.append(group)
	for each in list:
		_unlink(each as Piece)
	return out


func build_mesh() -> ArrayMesh:
	var pos =  PackedVector3Array()
	var nrm =  PackedVector3Array()
	var col =  PackedColorArray()
	var uv =  PackedVector2Array()
	var uv2 =  PackedVector2Array()
	for each in pieces:
		var pc =  each as Piece
		pos.append_array(pc.pos)
		nrm.append_array(pc.nrm)
		col.append_array(pc.col)
		uv.append_array(pc.uv)
		uv2.append_array(pc.uv2)
	var mesh =  ArrayMesh.new()
	if pos.is_empty():
		return mesh
	var arr =  []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
