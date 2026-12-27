class_name DollSection
extends RefCounted

const GRID =  0.012
const JITTER =  0.3
const LIFT =  0.0012
const CLIP_PAD =  0.0012
const OUTSET =  0.0003
const BACK_LIFT =  0.0005
const DROP =  0.003
const JIT =  0.004
const BLOOD =  Color(0.215, 0.014, 0.011)
const SHADE =  0.1
const CLEAN_DARK =  0.18
const PLANES_MAX =  48
const CELLS_MAX =  8
const CELL_PLANES =  8
const SALT =  613
const ORGAN_SRGB =  {
	DollAnatomy.HEART: [Color8(134, 26, 32), Color8(70, 10, 14)], 
	DollAnatomy.LUNG: [Color8(172, 96, 104), Color8(116, 46, 56)], 
	DollAnatomy.LIVER: [Color8(120, 44, 34), Color8(62, 17, 15)], 
	DollAnatomy.KIDNEY: [Color8(132, 50, 44), Color8(72, 20, 20)], 
	DollAnatomy.STOMACH: [Color8(184, 124, 114), Color8(124, 68, 62)], 
	DollAnatomy.GUT: [Color8(190, 108, 98), Color8(124, 54, 52)], 
	DollAnatomy.CORD: [Color8(208, 172, 152), Color8(148, 102, 90)], 
}

static var _skull =  PackedFloat32Array()
static var _organs =  {}
static var _jobs: Array = []
static var _land_frame =  -1


static func material() -> StandardMaterial3D:
	return DollStumps.material()


static func clip(mat: Material, cells: Array, k: Vector3, pad =  CLIP_PAD) -> void :
	var sm =  mat as ShaderMaterial
	if sm == null:
		return
	for c: DollCells.Cell in cells:
		if c.planes.is_empty():
			unclip(sm)
			return
	var planes =  PackedVector4Array()
	planes.resize(PLANES_MAX)
	var counts =  PackedInt32Array()
	counts.resize(CELLS_MAX)
	var at =  0
	for i in mini(cells.size(), CELLS_MAX):
		var c: DollCells.Cell = cells[i]
		var n =  0
		for pl: Array in c.planes:
			if n >= CELL_PLANES or at >= PLANES_MAX:
				break
			var m =  (pl[0] as Vector3) / k
			planes[at] = Vector4(m.x, m.y, m.z, float(pl[1]) + pad)
			at += 1
			n += 1
		counts[i] = n
	sm.set_shader_parameter("saw_planes", planes)
	sm.set_shader_parameter("saw_n", counts)


static func unclip(mat: Material) -> void :
	var sm =  mat as ShaderMaterial
	if sm != null:
		var counts =  PackedInt32Array()
		counts.resize(CELLS_MAX)
		sm.set_shader_parameter("saw_n", counts)


static func dress(node: MeshInstance3D, rd: Ragdoll, part: String, cells: Array) -> void :
	for c in node.get_children():
		if c.has_meta("saw_face"):
			node.remove_child(c)
			c.queue_free()
	if cells.is_empty() or rd == null or rd.avatar == null:
		unclip(node.material_override)
		return
	var k =  (DollGeometry.PARTS[part].size as Vector3) / rd.full_box(part)
	var clean =  GameSettings.gore_live() == 2
	clip(node.material_override, cells, k, CLIP_PAD if clean else LIFT - DROP)
	DollAnatomy.data()
	_organ(DollAnatomy.GUT, false)
	if part == "head" and _skull.is_empty():
		_skull = DollSkull.pack()
	var base =  rd.avatar.part_colour(part).srgb_to_linear()
	var band =  0.0 if clean else DollTissue.cloth(rd.avatar.appearance, part) + DollTissue.skin(part) + DollVoxels.LIP_DEPTH
	var host =  node if node == rd.avatar.part(part) else node.get_parent() as MeshInstance3D
	var fp =  host != null and rd.avatar.part(str(host.name)) == host and str(host.name) in PlayerAvatar.FP_HIDDEN_PARTS
	for c: DollCells.Cell in cells:
		for i in c.planes.size():
			var job =  {"half": c.half, "off": c.off, "planes": c.planes.duplicate(true), "at": i, "k": k, "part": part, 
				"base": base, "clean": clean, "band": band}
			var flat =  _placeholder(job)
			if flat == null:
				continue
			var face =  MeshInstance3D.new()
			face.name = "SawFace"
			face.mesh = flat
			face.material_override = material()
			face.layers = node.layers
			face.cast_shadow = node.cast_shadow
			face.set_meta("saw_face", true)
			node.add_child(face)
			if fp:
				rd.avatar.gear_added(face)
				face.tree_exiting.connect(rd.avatar.gear_removed.bind(face))
			job["node"] = weakref(face)
			job["task"] = WorkerThreadPool.add_task(_build.bind(job), true, "DollSection cap")
			_jobs.append(job)


static func land() -> void :
	var frame =  Engine.get_process_frames()
	if frame == _land_frame or _jobs.is_empty():
		return
	_land_frame = frame
	var i =  0
	while i < _jobs.size():
		var job: Dictionary = _jobs[i]
		if not WorkerThreadPool.is_task_completed(int(job.task)):
			i += 1
			continue
		WorkerThreadPool.wait_for_task_completion(int(job.task))
		_jobs.remove_at(i)
		var face =  (job.node as WeakRef).get_ref() as MeshInstance3D
		var arrays: Array = job.get("arrays", [])
		if face == null or not is_instance_valid(face) or arrays.is_empty():
			continue
		var mesh =  face.mesh as ArrayMesh
		if mesh == null:
			mesh = ArrayMesh.new()
			face.mesh = mesh
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


static func finish_all() -> void :
	for job: Dictionary in _jobs:
		WorkerThreadPool.wait_for_task_completion(int(job.task))
	_land_frame = -1
	land()


static func _frame(job: Dictionary) -> Array:
	var planes: Array = job.planes
	var pl: Array = planes[int(job.at)]
	var n: Vector3 = pl[0]
	var f =  SawCut.frame(n)
	var others: Array = []
	for i in planes.size():
		if i != int(job.at):
			others.append(planes[i])
	return [n, float(pl[1]), f[0], f[1], others]


static func _placeholder(job: Dictionary) -> ArrayMesh:
	var fr =  _frame(job)
	var n: Vector3 = fr[0]
	var origin: Vector3 = n * float(fr[1])
	var u: Vector3 = fr[2]
	var v: Vector3 = fr[3]
	var poly =  SawCut.section((job.half as Vector3) + Vector3.ONE * (OUTSET if job.clean else 0.0), job.off, fr[4], origin, n, u, v)
	if poly.size() < 3:
		return null
	var k: Vector3 = job.k
	var col: Color = (job.base as Color) * (1.0 - CLEAN_DARK) if job.clean else DollVoxels.RED2
	var verts =  PackedVector3Array()
	var cols =  PackedColorArray()
	var nrm =  PackedVector3Array()
	var nm =  (n / k).normalized()
	_emit(poly, true, origin, u, v, n, k, col, nm, verts, nrm, cols, BACK_LIFT if job.clean else LIFT - DROP - JIT - BACK_LIFT)
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _build(job: Dictionary) -> void :
	var fr =  _frame(job)
	var n: Vector3 = fr[0]
	var origin: Vector3 = n * float(fr[1])
	var u: Vector3 = fr[2]
	var v: Vector3 = fr[3]
	var others: Array = fr[4]
	var half: Vector3 = job.half
	var off: Vector3 = job.off
	var k: Vector3 = job.k
	var part: String = job.part
	var poly =  SawCut.section(half + Vector3.ONE * OUTSET, off, others, origin, n, u, v)
	if poly.size() < 3:
		return
	var band: float = job.band
	var inner =  poly
	if band > 0.0:
		inner = SawCut.section(half - Vector3.ONE * band, off, others, origin, n, u, v)
	var lo =  Vector2(INF, INF)
	var hi =  Vector2( - INF, - INF)
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	var i0 =  floori(lo.x / GRID) - 1
	var j0 =  floori(lo.y / GRID) - 1
	var ni =  ceili(hi.x / GRID) + 2 - i0
	var nj =  ceili(hi.y / GRID) + 2 - j0
	var row: Dictionary = {}
	var data =  DollAnatomy.data()
	var limb =  not (part in DollLimbs.TRUNK) and part != "neck"
	if data != null and data.parts.has(part) and not limb:
		row = data.parts[part]
	var corners =  PackedVector2Array()
	var tags =  PackedByteArray()
	var in_poly =  PackedByteArray()
	var in_inner =  PackedByteArray()
	corners.resize(ni * nj)
	tags.resize(ni * nj)
	in_poly.resize(ni * nj)
	in_inner.resize(ni * nj)
	for a in ni:
		for b in nj:
			var q =  _corner(i0 + a, j0 + b)
			var id =  a * nj + b
			corners[id] = q
			in_poly[id] = 1 if Geometry2D.is_point_in_polygon(q, poly) else 0
			in_inner[id] = 1 if inner.size() >= 3 and Geometry2D.is_point_in_polygon(q, inner) else 0
			if not row.is_empty():
				tags[id] = _tag(row, (origin + u * q.x + v * q.y) * k)
	var verts =  PackedVector3Array()
	var cols =  PackedColorArray()
	var nrm =  PackedVector3Array()
	var nm =  (n / k).normalized()
	var lip =  DollVoxels.LIP
	for a in ni - 1:
		for b in nj - 1:
			var ids =  PackedInt32Array([a * nj + b, (a + 1) * nj + b, (a + 1) * nj + b + 1, a * nj + b + 1])
			var flip =  DollVoxels._hash3(i0 + a, j0 + b, 0, SALT + 5) < 0.5
			var tris: Array = [[ids[0], ids[1], ids[2]], [ids[0], ids[2], ids[3]]] if flip else [[ids[0], ids[1], ids[3]], [ids[1], ids[2], ids[3]]]
			for t in 2:
				var tri: Array = tris[t]
				var ta: int = tri[0]
				var tb: int = tri[1]
				var tc: int = tri[2]
				if in_poly[ta] + in_poly[tb] + in_poly[tc] == 0 and not _touches(corners[ta], corners[tb], corners[tc], lo, hi):
					continue
				var tri2 =  PackedVector2Array([corners[ta], corners[tb], corners[tc]])
				var mid =  (corners[ta] + corners[tb] + corners[tc]) / 3.0
				var h =  DollVoxels._hash3(i0 + a, j0 + b, t, SALT)
				var p =  origin + u * mid.x + v * mid.y
				var col =  _colour(job, row, p, h, tags, ta, tb, tc)
				if in_inner[ta] + in_inner[tb] + in_inner[tc] == 3:
					_emit(tri2, true, origin, u, v, n, k, col, nm, verts, nrm, cols)
					continue
				var shade =  1.0 + SHADE * (h - 0.5)
				var stain =  lip.lerp(BLOOD, clampf(0.75 + 0.35 * _soak(p * 1.7), 0.0, 1.0))
				var skin =  Color(stain.r * shade, stain.g * shade, stain.b * shade)
				for piece in Geometry2D.intersect_polygons(tri2, poly):
					if inner.size() < 3:
						_emit(piece, true, origin, u, v, n, k, col if job.clean else skin, nm, verts, nrm, cols)
						continue
					for kept in Geometry2D.intersect_polygons(piece, inner):
						_emit(kept, true, origin, u, v, n, k, col, nm, verts, nrm, cols)
					for rim in Geometry2D.clip_polygons(piece, inner):
						if Geometry2D.is_polygon_clockwise(rim) != Geometry2D.is_polygon_clockwise(piece):
							continue
						_slope(rim, origin, u, v, n, k, skin, nm, verts, nrm, cols, half, off, band)
	if verts.is_empty():
		return
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_COLOR] = cols
	job["arrays"] = arrays


static func _touches(a: Vector2, b: Vector2, c: Vector2, lo: Vector2, hi: Vector2) -> bool:
	var tl =  a.min(b).min(c)
	var th =  a.max(b).max(c)
	return th.x >= lo.x and th.y >= lo.y and tl.x <= hi.x and tl.y <= hi.y


static func _emit(poly: PackedVector2Array, convex: bool, origin: Vector3, u: Vector3, v: Vector3, n: Vector3, k: Vector3, col: Color, 
		nm: Vector3, verts: PackedVector3Array, nrm: PackedVector3Array, cols: PackedColorArray, lift_by =  LIFT) -> void :
	if poly.size() < 3:
		return
	var idx =  PackedInt32Array()
	if convex:
		for t in range(1, poly.size() - 1):
			idx.append_array([0, t, t + 1])
	else:
		idx = Geometry2D.triangulate_polygon(poly)
	var lift =  n * lift_by
	for t in range(0, idx.size() - 2, 3):
		var a =  poly[idx[t]]
		var b =  poly[idx[t + 1]]
		var c =  poly[idx[t + 2]]
		if (b - a).cross(c - a) > 0.0:
			var s =  b
			b = c
			c = s
		for q in [a, b, c]:
			verts.append((origin + u * (q as Vector2).x + v * (q as Vector2).y + lift) * k)
			nrm.append(nm)
			cols.append(col)


static func _slope(poly: PackedVector2Array, origin: Vector3, u: Vector3, v: Vector3, n: Vector3, k: Vector3, col: Color, nm: Vector3, 
		verts: PackedVector3Array, nrm: PackedVector3Array, cols: PackedColorArray, half: Vector3, off: Vector3, band: float) -> void :
	if poly.size() < 3:
		return
	var idx =  Geometry2D.triangulate_polygon(poly)
	var tilt =  n
	for t in range(0, idx.size() - 2, 3):
		var a =  poly[idx[t]]
		var b =  poly[idx[t + 1]]
		var c =  poly[idx[t + 2]]
		if (b - a).cross(c - a) > 0.0:
			var sw =  b
			b = c
			c = sw
		var pts: Array[Vector3] = []
		for q in [a, b, c]:
			var p =  origin + u * (q as Vector2).x + v * (q as Vector2).y
			var r =  p - off
			var depth =  clampf(minf(half.x - absf(r.x), minf(half.y - absf(r.y), half.z - absf(r.z))), 0.0, band)
			var key =  ((q as Vector2) * 10000.0).round()
			var j =  DollVoxels._hash3(int(key.x), int(key.y), 0, SALT + 9)
			var w =  depth / maxf(band, 1e-05)
			pts.append(p + n * (LIFT - DROP * (1.0 - w) - JIT * j * 4.0 * w * (1.0 - w)))
		var fn =  ((pts[1] - pts[0]) * k).cross((pts[2] - pts[0]) * k).normalized()
		if fn.dot(nm) < 0.0:
			fn = - fn
		tilt = fn
		for p in pts:
			verts.append(p * k)
			nrm.append(tilt)
			cols.append(col)


static func _corner(i: int, j: int) -> Vector2:
	var hx =  DollVoxels._hash3(i, j, 0, SALT + 1) - 0.5
	var hy =  DollVoxels._hash3(i, j, 0, SALT + 2) - 0.5
	return Vector2((i + hx * JITTER) * GRID, (j + hy * JITTER) * GRID)


static func _tag(row: Dictionary, local: Vector3) -> int:
	var dims: Vector3i = row.dims
	var cell: float = row.cell
	var q =  local / cell + Vector3(dims) * 0.5
	var i =  floori(q.x)
	var j =  floori(q.y)
	var k =  floori(q.z)
	if i < 0 or j < 0 or k < 0 or i >= dims.x or j >= dims.y or k >= dims.z:
		return DollAnatomy.NONE
	return (row.tags as PackedByteArray)[(i * dims.y + j) * dims.z + k]


static func _organ(tag: int, rim: bool) -> Color:
	if _organs.is_empty():
		var out =  {}
		for t: int in ORGAN_SRGB:
			var pair: Array = ORGAN_SRGB[t]
			out[t] = [(pair[0] as Color).srgb_to_linear(), (pair[1] as Color).srgb_to_linear()]
		_organs = out
	var row: Array = _organs[tag]
	return row[1] if rim else row[0]


static func _colour(job: Dictionary, row: Dictionary, p: Vector3, h: float, tags: PackedByteArray, ta: int, tb: int, tc: int) -> Color:
	var shade =  1.0 + SHADE * (h - 0.5)
	if job.clean:
		var base: Color = job.base
		var m =  shade - CLEAN_DARK
		return Color(base.r * m, base.g * m, base.b * m)
	var half: Vector3 = job.half
	var q =  p - (job.off as Vector3)
	var depth =  maxf(0.0, minf(half.x - absf(q.x), minf(half.y - absf(q.y), half.z - absf(q.z))))
	var part: String = job.part
	var pm =  p * (job.k as Vector3)
	var out: Color
	if depth < DollVoxels.RED_DEPTH:
		out = DollVoxels.RED
	elif depth < DollVoxels.RED2_DEPTH:
		out = DollVoxels.RED2
	elif depth < DollVoxels.FLESH_DEPTH:
		out = DollVoxels.FLESH
	else:
		out = DollVoxels.DEEP
	if part == "head":
		if not _skull.is_empty():
			out = DollVoxels._organ_colour(_skull, DollSkull.layer(_skull, pm, depth), out, _soak(pm), h)
	elif not row.is_empty():
		var tag =  _tag(row, pm)
		var rim =  tags[ta] != tag or tags[tb] != tag or tags[tc] != tag
		if ORGAN_SRGB.has(tag):
			out = _organ(tag, rim)
		elif tag == DollAnatomy.SPINE or tag == DollAnatomy.C_SPINE or tag == DollAnatomy.BONE:
			if rim:
				out = DollVoxels.BONE if h < 0.85 else DollVoxels.BONE_STAINED
			else:
				out = DollVoxels.DIPLOE
	else:
		var r =  DollTissue.bone_radius(part)
		var axis =  DollTissue.bone_axis(part)
		if r > 0.0 and axis.length_squared() > 0.25:
			var rb =  (pm - axis * pm.dot(axis)).length()
			if rb < r * DollVoxels.MARROW_SHARE:
				out = DollVoxels.MARROW
			elif rb < r:
				out = DollVoxels.BONE
	return Color(out.r * shade, out.g * shade, out.b * shade)


static func _soak(p: Vector3) -> float:
	var g =  p / DollVoxels.STAIN_GRAIN
	var x =  floori(g.x)
	var y =  floori(g.y)
	var z =  floori(g.z)
	var fx =  g.x - x
	var fy =  g.y - y
	var fz =  g.z - z
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var s =  SALT + 31
	var a =  lerpf(VoxelMesh.hash3(x, y, z, s), VoxelMesh.hash3(x + 1, y, z, s), fx)
	var b =  lerpf(VoxelMesh.hash3(x, y + 1, z, s), VoxelMesh.hash3(x + 1, y + 1, z, s), fx)
	var c =  lerpf(VoxelMesh.hash3(x, y, z + 1, s), VoxelMesh.hash3(x + 1, y, z + 1, s), fx)
	var d =  lerpf(VoxelMesh.hash3(x, y + 1, z + 1, s), VoxelMesh.hash3(x + 1, y + 1, z + 1, s), fx)
	return lerpf(lerpf(a, b, fy), lerpf(c, d, fy), fz)
