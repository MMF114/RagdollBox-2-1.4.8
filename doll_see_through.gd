class_name DollSeeThrough
extends Node

const NODE =  &"SeeThrough"
const GHOST =  &"SeeGhost"
const META =  &"see_through"
const META_T =  &"see_t"
const META_C =  &"see_c"
const META_N =  &"see_n"
const META_V =  &"see_v"
const HIDE_RANGE =  0.0001
const SHELL =  0.82
const SCAN =  0.25
const TRUNK =  ["pelvis", "waist", "chestL", "chestU"]
const ORGAN_DATA =  "res://resources/anatomy/organs_torn.res"
const HEAD_DATA =  "res://resources/anatomy/head_organs.res"
const SKULL_OUT =  0.134
const SKULL_T =  0.014
const SKULL_FLOOR =  -0.021
const JAW =  Vector2(0.076, 0.077)
const ORBIT =  Rect2(0.036, -0.012, 0.058, 0.048)
const NOSE =  Rect2(-0.014, -0.05, 0.028, 0.034)
const MAXILLA =  -0.065
const SOFT =  ["stomach", "liver", "gut", "colon"]
const SOFT_ALPHA =  0.6
const META_S =  &"see_s"
const META_K =  &"see_k"
const FINE =  0.012
const ORGAN_COLOURS =  {
	"gut": Color8(176, 86, 86), "colon": Color8(150, 94, 84), "liver": Color8(110, 30, 28), 
	"stomach": Color8(168, 108, 104), "lung": Color8(170, 92, 98), "heart": Color8(120, 20, 26), 
	"kidney": Color8(110, 30, 34), 
}

static var _meshes =  {}
static var _layers =  {}
static var _built =  false
static var _ghost_mats =  {}
static var _soft_mat: StandardMaterial3D

var on =  false
var _clock =  0.0
var _dressed: Array[WeakRef] = []
var _jobs: Array = []
var _busy =  {}


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_on(v: bool) -> void :
	if v == on:
		return
	on = v
	_clock = 0.0
	if on:
		_scan()
	else:
		for w in _dressed:
			var av =  w.get_ref() as PlayerAvatar
			if av != null:
				strip(av)
		_dressed.clear()
		_busy.clear()


func toggle() -> void :
	set_on( not on)


func _process(dt: float) -> void :
	_poll_jobs()
	if not on:
		return
	if Match.active():
		set_on(false)
		return
	_track()
	_clock -= dt
	if _clock > 0.0:
		return
	_clock = SCAN
	_scan()


func _scan() -> void :
	var live: Array[WeakRef] = []
	for w in _dressed:
		var av =  w.get_ref() as PlayerAvatar
		if av != null and is_instance_valid(av):
			live.append(w)
	_dressed = live
	for r in DollLod.ragdolls:
		if not is_instance_valid(r) or r.avatar == null or not is_instance_valid(r.avatar):
			continue
		var av =  r.avatar
		if av.fp_hidden():
			if av.has_meta(META):
				strip(av)
			continue
		dress(av)
		if not av.has_meta(META):
			av.set_meta(META, true)
			_dressed.append(weakref(av))


func _notification(what: int) -> void :
	if what == NOTIFICATION_PREDELETE:
		for job: Clip in _jobs:
			WorkerThreadPool.wait_for_task_completion(job.task)
		_jobs.clear()


func _poll_jobs() -> void :
	if _jobs.is_empty():
		return
	var left: Array = []
	for job: Clip in _jobs:
		if not WorkerThreadPool.is_task_completed(job.task):
			left.append(job)
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		var inner =  job.inner.get_ref() as MeshInstance3D
		if inner != null and is_instance_valid(inner):
			_busy.erase(inner.get_instance_id())
		_land(job)
		var rd =  job.rd.get_ref() as Ragdoll
		var av =  job.av.get_ref() as PlayerAvatar
		if inner != null and is_instance_valid(inner) and rd != null and av != null and on:
			var now: Array = inner.get_meta(META_S, [])
			if now != job.sig:
				_reclip(rd, av, job.part, inner, now)
	_jobs = left


func _track() -> void :
	for r in DollLod.ragdolls:
		if not is_instance_valid(r) or r.avatar == null or not is_instance_valid(r.avatar):
			continue
		var av =  r.avatar
		if not av.has_meta(META):
			continue
		for pn in av.part_names():
			var part =  str(pn)
			var mi =  av.part(part)
			if mi == null or not is_instance_valid(mi):
				continue
			var inner =  mi.get_node_or_null(NodePath(NODE)) as MeshInstance3D
			if inner == null:
				continue
			var sig =  [mi.mesh.get_instance_id() if mi.mesh != null else 0, float(r.stump_keep.get(part, -1.0))]
			var old: Array = inner.get_meta(META_S, [])
			if old == sig:
				continue
			inner.set_meta(META_S, sig)
			_reclip(r, av, part, inner, sig)


func _reclip(rd: Ragdoll, av: PlayerAvatar, part: String, inner: MeshInstance3D, sig: Array) -> void :
	var cut =  inputs(rd, av, part)
	if bool(cut[0]):
		inner.mesh = null
		inner.set_meta(META_K, true)
		return
	var grid: Array = cut[1]
	var cuts: Array = cut[2]
	var plane: Array = cut[3]
	if grid.is_empty() and cuts.is_empty() and plane.is_empty():
		if inner.has_meta(META_K):
			inner.mesh = mesh_for(part)
			inner.remove_meta(META_K)
		return
	var job =  Clip.new()
	job.layers = layers_of(part)
	job.grid = grid
	job.cuts = cuts
	job.plane = plane
	job.sig = sig
	job.inner = weakref(inner)
	job.rd = weakref(rd)
	job.av = weakref(av)
	job.part = part
	var id =  inner.get_instance_id()
	if _busy.has(id):
		return
	_busy[id] = true
	job.task = WorkerThreadPool.add_task(job.run, false, "DollSeeThrough clip " + part)
	_jobs.append(job)


static func inputs(rd: Ragdoll, av: PlayerAvatar, part: String) -> Array:
	var g =  av.gore
	if g != null and g.blocked.has(part):
		return [true, [], [], []]
	var grid: Array = []
	var cuts: Array = []
	var plane: Array = []
	if g != null and DollGore.flesh_checks:
		var b: DollVoxels = g.blocks.get(part)
		if b != null and b.removed > 0:
			var alive =  b.present.duplicate()
			grid = [alive, b.dims, b.vox, b.size, b.offset]
			if not (b is DollFacets):
				for c: Dictionary in b.cuts:
					var a: Vector3 = (c.a as Vector3) + b.offset
					var ab: Vector3 = c.ab
					var r0: float = c.r0
					var r1: float = c.r1
					var rm =  maxf(r0, r1)
					cuts.append([a, ab, float(c.len_sq), r0, r1, a.min(a + ab) - Vector3.ONE * rm, a.max(a + ab) + Vector3.ONE * rm])
					var pad =  float(c.get("pad", 0.0))
					if pad <= 0.0:
						continue
					var r =  _cells(grid, a.min(a + ab) - Vector3.ONE * (rm + pad), a.max(a + ab) + Vector3.ONE * (rm + pad))
					for i in range(r[0].x, r[1].x + 1):
						for j in range(r[0].y, r[1].y + 1):
							for k in range(r[0].z, r[1].z + 1):
								var id =  b.idx(i, j, k)
								if alive[id] != 0:
									continue
								var ctr =  b.centre(i, j, k) + b.offset
								var ls =  float(c.len_sq)
								var t =  0.0 if ls < 1e-09 else clampf((ctr - a).dot(ab) / ls, 0.0, 1.0)
								if ctr.distance_to(a + ab * t) < lerpf(r0, r1, t) + pad:
									alive[id] = 1
				grid[0] = alive
	if rd.stump_keep.has(part):
		var keep =  float(rd.stump_keep[part])
		var full =  rd.full_box(part)
		var u =  rd.stump_axis(part)
		var ax =  0
		for a in 3:
			if absf(u[a]) > absf(u[ax]):
				ax = a
		var n =  Vector3.ZERO
		n[ax] = signf(u[ax]) if u[ax] != 0.0 else -1.0
		plane = [n, full[ax] * 0.5 * (2.0 * keep - 1.0)]
	return [false, grid, cuts, plane]


static func layers_of(part: String) -> Array:
	mesh_for(part)
	return _layers.get(part, [])


static func _land(job: Clip) -> void :
	var inner =  job.inner.get_ref() as MeshInstance3D
	if inner == null or not is_instance_valid(inner):
		return
	var now: Array = inner.get_meta(META_S, [])
	if now != job.sig:
		return
	inner.mesh = _mesh_from(job.out)
	inner.set_meta(META_K, true)


static func dress(av: PlayerAvatar) -> void :
	var gl =  CompatGuard.running_gl
	for part_name in av.part_names():
		var mi =  av.part(str(part_name))
		if mi == null or not is_instance_valid(mi):
			continue
		var ghost =  mi.get_node_or_null(NodePath(GHOST)) as MeshInstance3D
		if ghost != null and ghost.mesh != mi.mesh:
			ghost.mesh = mi.mesh
		var n =  mi.get_child_count()
		if mi.has_meta(META_N) and int(mi.get_meta(META_N)) == n:
			continue
		if mi.get_node_or_null(NodePath(NODE)) == null:
			var mesh =  mesh_for(str(part_name))
			if mesh != null:
				var inner =  MeshInstance3D.new()
				inner.name = NODE
				inner.mesh = mesh
				inner.set_meta(META, true)
				mi.add_child(inner)
		if gl and ghost == null:
			ghost = MeshInstance3D.new()
			ghost.name = GHOST
			ghost.mesh = mi.mesh
			ghost.material_override = _ghost_mat(av.part_colour(str(part_name)))
			ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost.set_meta(META, true)
			mi.add_child(ghost)
		_fade(mi, gl)
		mi.set_meta(META_N, mi.get_child_count())


static func strip(av: PlayerAvatar) -> void :
	av.remove_meta(META)
	for part_name in av.part_names():
		var mi =  av.part(str(part_name))
		if mi == null or not is_instance_valid(mi):
			continue
		for key in [NODE, GHOST]:
			var c =  mi.get_node_or_null(NodePath(key))
			if c != null:
				mi.remove_child(c)
				c.queue_free()
		mi.remove_meta(META_N)
		_unfade(mi)


static func _ghost_mat(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = _ghost_mats.get(col)
	if m == null:
		m = StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(col.r, col.g, col.b, 1.0 - SHELL)
		m.roughness = 0.9
		_ghost_mats[col] = m
	return m


static func _fade(n: Node, gl: bool) -> void :
	if n.has_meta(META):
		return
	var g =  n as GeometryInstance3D
	if g != null and not g.has_meta(META_C):
		g.set_meta(META_C, g.cast_shadow)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if gl:
			g.set_meta(META_V, g.visibility_range_end)
			g.visibility_range_end = HIDE_RANGE
		else:
			g.set_meta(META_T, g.transparency)
			g.transparency = 1.0 - (1.0 - g.transparency) * (1.0 - SHELL)
	for c in n.get_children():
		_fade(c, gl)


static func _unfade(n: Node) -> void :
	var g =  n as GeometryInstance3D
	if g != null and g.has_meta(META_C):
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g.cast_shadow = int(g.get_meta(META_C)) as GeometryInstance3D.ShadowCastingSetting
		if g.has_meta(META_T):
			g.transparency = float(g.get_meta(META_T))
			g.remove_meta(META_T)
		if g.has_meta(META_V):
			if is_equal_approx(g.visibility_range_end, HIDE_RANGE):
				g.visibility_range_end = float(g.get_meta(META_V))
			g.remove_meta(META_V)
		g.remove_meta(META_C)
	for c in n.get_children():
		_unfade(c)


static func shell_transparency(g: GeometryInstance3D) -> float:
	return float(g.get_meta(META_T)) if g.has_meta(META_T) else g.transparency


static func mesh_for(part_name: String) -> ArrayMesh:
	if not _built:
		_built = true
		_build()
	return _meshes.get(part_name)


static func _build() -> void :
	var bufs =  {}
	var soft =  {}
	for part_name in DollGeometry.PARTS:
		bufs[part_name] = Smooth.new()
		soft[part_name] = Smooth.new()
		var tris =  DollBones.triangles(part_name)
		var bone =  DollBones.BONE.srgb_to_linear()
		for t in range(0, tris.size(), 3):
			(bufs[part_name] as Smooth).tri(tris[t], tris[t + 1], tris[t + 2], bone)
	var organs =  load(ORGAN_DATA) as DollBonesData if ResourceLoader.exists(ORGAN_DATA) else null
	if organs != null:
		for key in organs.parts:
			var col: Color = ORGAN_COLOURS.get(key, ORGAN_COLOURS["gut"])
			var lin =  col.srgb_to_linear()
			var tris: PackedVector3Array = organs.parts[key]
			var into: Dictionary = soft if SOFT.has(key) else bufs
			for t in range(0, tris.size(), 3):
				var c =  (tris[t] + tris[t + 1] + tris[t + 2]) / 3.0
				var part_name =  _trunk_part(c)
				var rc: Vector3 = DollGeometry.PARTS[part_name].rest_center
				(into[part_name] as Smooth).tri(tris[t] - rc, tris[t + 1] - rc, tris[t + 2] - rc, lin)
	var head =  load(HEAD_DATA) as DollBonesData if ResourceLoader.exists(HEAD_DATA) else null
	if head != null and bufs.has("head"):
		var box: AABB = head.parts.get("brain_box", AABB())
		var mid =  box.get_center()
		var tris: PackedVector3Array = head.parts.get("brain_tris", PackedVector3Array())
		var cols: PackedColorArray = head.parts.get("brain_cols", PackedColorArray())
		for t in range(0, tris.size(), 3):
			var p =  [tris[t], tris[t + 1], tris[t + 2]]
			for k in 3:
				p[k] = mid + ((p[k] as Vector3) - mid) * DollSkull.BRAIN_SCALE
			var col: Color = cols[t] if t < cols.size() else Color(0.6, 0.35, 0.35)
			(bufs["head"] as Smooth).tri(p[0], p[2], p[1], col)
	if bufs.has("head"):
		_cranium(bufs["head"] as Smooth)
	for part_name in ["handL", "handR"]:
		if bufs.has(part_name):
			_hand(bufs[part_name] as Smooth, signf((DollGeometry.PARTS[part_name].rest_center as Vector3).x))
	for part_name in bufs:
		var layers =  [(bufs[part_name] as Smooth).arrays(), (soft[part_name] as Smooth).arrays()]
		var m =  _mesh_from(layers)
		if m != null:
			_layers[part_name] = layers
			_meshes[part_name] = m


static func _mesh_from(layers: Array) -> ArrayMesh:
	var m =  ArrayMesh.new()
	for i in layers.size():
		var layer: Array = layers[i]
		if layer.is_empty() or (layer[0] as PackedVector3Array).is_empty():
			continue
		var arrays =  []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = layer[0]
		arrays[Mesh.ARRAY_NORMAL] = layer[1]
		arrays[Mesh.ARRAY_COLOR] = layer[2]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(m.get_surface_count() - 1, DollStumps.material() if i == 0 else _soft())
	return m if m.get_surface_count() > 0 else null


static func clip_layers(layers: Array, grid: Array, cuts: Array, plane: Array) -> Array:
	var out: Array = []
	for layer: Array in layers:
		if layer.is_empty():
			out.append([])
			continue
		out.append(_clip(layer[0], layer[1], layer[2], grid, cuts, plane))
	return out


static func _clip(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, grid: Array, cuts: Array, 
		plane: Array) -> Array:
	var ov =  PackedVector3Array()
	var onn =  PackedVector3Array()
	var oc =  PackedColorArray()
	var bounds: Array = [[], [], []]
	var buckets =  {}
	if not grid.is_empty():
		var d: Vector3i = grid[1]
		var vx: Vector3 = grid[2]
		var base: Vector3 = (grid[4] as Vector3) - (grid[3] as Vector3) * 0.5
		for a in 3:
			var list: Array = []
			for m in range(1, d[a]):
				list.append(base[a] + m * vx[a])
			bounds[a] = list
		for cut: Array in cuts:
			var r =  _cells(grid, cut[5], cut[6])
			for i in range(r[0].x, r[1].x + 1):
				for j in range(r[0].y, r[1].y + 1):
					for k in range(r[0].z, r[1].z + 1):
						var id =  (i * d.y + j) * d.z + k
						if not buckets.has(id):
							buckets[id] = []
						(buckets[id] as Array).append(cut)
	for t in range(0, v.size(), 3):
		var p0 =  v[t]
		var p1 =  v[t + 1]
		var p2 =  v[t + 2]
		var lo0 =  p0.min(p1).min(p2)
		var hi0 =  p0.max(p1).max(p2)
		var near =  _near(grid, buckets, lo0, hi0) if not cuts.is_empty() else cuts
		var region =  _region(lo0, hi0, p0, p1, p2, grid, near, plane)
		if region == 0:
			continue
		if region == 1:
			for q in 3:
				ov.append(v[t + q])
				onn.append(n[t + q])
				oc.append(c[t + q])
			continue
		var polys: Array = [[PackedVector3Array([p0, p1, p2]), PackedVector3Array([n[t], n[t + 1], n[t + 2]]), 
			PackedColorArray([c[t], c[t + 1], c[t + 2]])]]
		if not plane.is_empty():
			var kept: Array = []
			for poly: Array in polys:
				var halves =  _split(poly, plane[0], plane[1])
				if not (halves[0][0] as PackedVector3Array).is_empty():
					kept.append(halves[0])
			polys = kept
		for a in 3:
			if (bounds[a] as Array).is_empty():
				continue
			var axis =  Vector3.ZERO
			axis[a] = 1.0
			for b: float in bounds[a]:
				var next: Array = []
				for poly: Array in polys:
					var lo =  INF
					var hi =  - INF
					for p: Vector3 in poly[0]:
						lo = minf(lo, p[a])
						hi = maxf(hi, p[a])
					if hi <= b or lo >= b:
						next.append(poly)
						continue
					var halves =  _split(poly, axis, b)
					for h: Array in halves:
						if (h[0] as PackedVector3Array).size() >= 3:
							next.append(h)
				polys = next
		for poly: Array in polys:
			var pp: PackedVector3Array = poly[0]
			if pp.size() < 3:
				continue
			var mid =  Vector3.ZERO
			for p in pp:
				mid += p
			mid /= float(pp.size())
			if not grid.is_empty() and not DollVoxels.solid_in(grid, mid):
				continue
			var plo =  pp[0]
			var phi =  pp[0]
			for p in pp:
				plo = plo.min(p)
				phi = phi.max(p)
			var pnear =  _near(grid, buckets, plo, phi) if not cuts.is_empty() else cuts
			for k in range(1, pp.size() - 1):
				var got =  _emit_cut(poly, 0, k, k + 1, pnear)
				ov.append_array(got[0])
				onn.append_array(got[1])
				oc.append_array(got[2])
	return [ov, onn, oc]


static func _cells(grid: Array, lo: Vector3, hi: Vector3) -> Array:
	var d: Vector3i = grid[1]
	var vx: Vector3 = grid[2]
	var base: Vector3 = (grid[3] as Vector3) * 0.5 - (grid[4] as Vector3)
	var a =  lo + base
	var b =  hi + base
	return [Vector3i(clampi(floori(a.x / vx.x), 0, d.x - 1), clampi(floori(a.y / vx.y), 0, d.y - 1), clampi(floori(a.z / vx.z), 0, d.z - 1)), 
		Vector3i(clampi(floori(b.x / vx.x), 0, d.x - 1), clampi(floori(b.y / vx.y), 0, d.y - 1), clampi(floori(b.z / vx.z), 0, d.z - 1))]


static func _near(grid: Array, buckets: Dictionary, lo: Vector3, hi: Vector3) -> Array:
	if grid.is_empty() or buckets.is_empty():
		return []
	var d: Vector3i = grid[1]
	var r =  _cells(grid, lo, hi)
	var c0: Vector3i = r[0]
	var c1: Vector3i = r[1]
	if c0 == c1:
		return buckets.get((c0.x * d.y + c0.y) * d.z + c0.z, [])
	var seen =  {}
	var out: Array = []
	for i in range(c0.x, c1.x + 1):
		for j in range(c0.y, c1.y + 1):
			for k in range(c0.z, c1.z + 1):
				for cut: Array in buckets.get((i * d.y + j) * d.z + k, []):
					var key =  cut.hash()
					if not seen.has(key):
						seen[key] = true
						out.append(cut)
	return out


static func _split(poly: Array, axis: Vector3, d: float) -> Array:
	var pp: PackedVector3Array = poly[0]
	var nn: PackedVector3Array = poly[1]
	var cc: PackedColorArray = poly[2]
	var ap =  PackedVector3Array()
	var an =  PackedVector3Array()
	var ac =  PackedColorArray()
	var bp =  PackedVector3Array()
	var bn =  PackedVector3Array()
	var bc =  PackedColorArray()
	var cnt =  pp.size()
	for i in cnt:
		var j =  (i + 1) % cnt
		var di =  pp[i].dot(axis) - d
		var dj =  pp[j].dot(axis) - d
		if di <= 0.0:
			ap.append(pp[i])
			an.append(nn[i])
			ac.append(cc[i])
		else:
			bp.append(pp[i])
			bn.append(nn[i])
			bc.append(cc[i])
		if (di <= 0.0) != (dj <= 0.0):
			var f =  di / (di - dj)
			var p =  pp[i].lerp(pp[j], f)
			var q =  nn[i].lerp(nn[j], f).normalized()
			var col =  cc[i].lerp(cc[j], f)
			ap.append(p)
			an.append(q)
			ac.append(col)
			bp.append(p)
			bn.append(q)
			bc.append(col)
	return [[ap, an, ac], [bp, bn, bc]]


static func _emit_cut(poly: Array, i0: int, i1: int, i2: int, cuts: Array) -> Array:
	var ov =  PackedVector3Array()
	var onn =  PackedVector3Array()
	var oc =  PackedColorArray()
	var pp: PackedVector3Array = poly[0]
	var nn: PackedVector3Array = poly[1]
	var cc: PackedColorArray = poly[2]
	var stack: Array = [[pp[i0], pp[i1], pp[i2], nn[i0], nn[i1], nn[i2], cc[i0], cc[i1], cc[i2]]]
	while not stack.is_empty():
		var tri: Array = stack.pop_back()
		var p0: Vector3 = tri[0]
		var p1: Vector3 = tri[1]
		var p2: Vector3 = tri[2]
		var region =  _region(p0.min(p1).min(p2), p0.max(p1).max(p2), p0, p1, p2, [], cuts, [])
		if region == 0:
			continue
		if region < 0:
			var e01 =  p0.distance_squared_to(p1)
			var e12 =  p1.distance_squared_to(p2)
			var e20 =  p2.distance_squared_to(p0)
			if maxf(e01, maxf(e12, e20)) > FINE * FINE:
				var i =  0 if e01 >= e12 and e01 >= e20 else (1 if e12 >= e20 else 2)
				var j =  (i + 1) % 3
				var pm: Vector3 = (tri[i] as Vector3).lerp(tri[j], 0.5)
				var nm: Vector3 = (tri[3 + i] as Vector3).lerp(tri[3 + j], 0.5).normalized()
				var cm: Color = (tri[6 + i] as Color).lerp(tri[6 + j], 0.5)
				var a =  tri.duplicate()
				a[j] = pm
				a[3 + j] = nm
				a[6 + j] = cm
				var b =  tri.duplicate()
				b[i] = pm
				b[3 + i] = nm
				b[6 + i] = cm
				stack.append(a)
				stack.append(b)
				continue
			if not _keep((p0 + p1 + p2) / 3.0, [], cuts, []):
				continue
		for q in 3:
			ov.append(tri[q])
			onn.append(tri[3 + q])
			oc.append(tri[6 + q])
	return [ov, onn, oc]


static func _region(lo: Vector3, hi: Vector3, p0: Vector3, p1: Vector3, p2: Vector3, grid: Array, cuts: Array, 
		plane: Array) -> int:
	var mixed =  false
	if not plane.is_empty():
		var pn: Vector3 = plane[0]
		var pd: float = plane[1]
		var d0 =  p0.dot(pn) - pd
		var d1 =  p1.dot(pn) - pd
		var d2 =  p2.dot(pn) - pd
		if d0 > 0.0 and d1 > 0.0 and d2 > 0.0:
			return 0
		if d0 > 0.0 or d1 > 0.0 or d2 > 0.0:
			mixed = true
	if not grid.is_empty():
		var present: PackedByteArray = grid[0]
		var d: Vector3i = grid[1]
		var vx: Vector3 = grid[2]
		var base: Vector3 = (grid[3] as Vector3) * 0.5 - (grid[4] as Vector3)
		var a =  lo + base
		var b =  hi + base
		var i0 =  clampi(floori(a.x / vx.x), 0, d.x - 1)
		var i1 =  clampi(floori(b.x / vx.x), 0, d.x - 1)
		var j0 =  clampi(floori(a.y / vx.y), 0, d.y - 1)
		var j1 =  clampi(floori(b.y / vx.y), 0, d.y - 1)
		var k0 =  clampi(floori(a.z / vx.z), 0, d.z - 1)
		var k1 =  clampi(floori(b.z / vx.z), 0, d.z - 1)
		var full =  0
		var gone =  0
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				for k in range(k0, k1 + 1):
					if present[(i * d.y + j) * d.z + k] != 0:
						full += 1
					else:
						gone += 1
		if full == 0:
			return 0
		if gone > 0:
			mixed = true
	if cuts.is_empty():
		return -1 if mixed else 1
	var mid =  (lo + hi) * 0.5
	var rad =  (hi - lo).length() * 0.5
	for cut: Array in cuts:
		var clo: Vector3 = cut[5]
		var chi: Vector3 = cut[6]
		if hi.x < clo.x or hi.y < clo.y or hi.z < clo.z or lo.x > chi.x or lo.y > chi.y or lo.z > chi.z:
			continue
		var a: Vector3 = cut[0]
		var ab: Vector3 = cut[1]
		var ls: float = cut[2]
		var t =  0.0 if ls < 1e-09 else clampf((mid - a).dot(ab) / ls, 0.0, 1.0)
		var dist =  mid.distance_to(a + ab * t)
		var r0: float = cut[3]
		var r1: float = cut[4]
		if dist - rad >= maxf(r0, r1):
			continue
		if dist + rad < minf(r0, r1):
			return 0
		mixed = true
	return -1 if mixed else 1


static func _keep(p: Vector3, grid: Array, cuts: Array, plane: Array) -> bool:
	if not plane.is_empty() and p.dot(plane[0]) > float(plane[1]):
		return false
	if not grid.is_empty() and not DollVoxels.solid_in(grid, p):
		return false
	for cut: Array in cuts:
		var clo: Vector3 = cut[5]
		var chi: Vector3 = cut[6]
		if p.x < clo.x or p.y < clo.y or p.z < clo.z or p.x > chi.x or p.y > chi.y or p.z > chi.z:
			continue
		var a: Vector3 = cut[0]
		var ab: Vector3 = cut[1]
		var ls: float = cut[2]
		var t =  0.0 if ls < 1e-09 else clampf((p - a).dot(ab) / ls, 0.0, 1.0)
		if p.distance_to(a + ab * t) < lerpf(cut[3], cut[4], t):
			return false
	return true


static func _soft() -> StandardMaterial3D:
	if _soft_mat == null:
		var base =  DollStumps.material()
		var colour =  StandardMaterial3D.new()
		colour.vertex_color_use_as_albedo = true
		colour.roughness = base.roughness
		colour.metallic_specular = base.metallic_specular
		colour.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		colour.albedo_color = Color(1.0, 1.0, 1.0, SOFT_ALPHA)
		_soft_mat = StandardMaterial3D.new()
		_soft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soft_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		_soft_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
		_soft_mat.render_priority = -1
		_soft_mat.next_pass = colour
	return _soft_mat


static func _cranium(b: Smooth) -> void :
	var col =  DollBones.BONE.srgb_to_linear()
	var o =  SKULL_OUT
	var i =  o - SKULL_T
	var top =  o
	var lo =  SKULL_FLOOR
	b.box(Vector3( - o, top - SKULL_T, - o), Vector3(o, top, o), col)
	b.box(Vector3( - o, lo, - o), Vector3(o, top - SKULL_T, - i), col)
	b.box(Vector3( - o, lo, - i), Vector3( - i, top - SKULL_T, i), col)
	b.box(Vector3(i, lo, - i), Vector3(o, top - SKULL_T, i), col)
	b.box(Vector3( - i, lo, - i), Vector3(i, lo + SKULL_T, - JAW.y), col)
	b.box(Vector3( - i, lo, JAW.y), Vector3(i, lo + SKULL_T, i), col)
	b.box(Vector3( - i, lo, - JAW.y), Vector3( - JAW.x, lo + SKULL_T, JAW.y), col)
	b.box(Vector3(JAW.x, lo, - JAW.y), Vector3(i, lo + SKULL_T, JAW.y), col)
	var e0 =  ORBIT.position
	var e1 =  ORBIT.end
	var n0 =  NOSE.position
	var n1 =  NOSE.end
	var fz =  Vector2(i, o)
	b.box(Vector3( - o, e1.y, fz.x), Vector3(o, top - SKULL_T, fz.y), col)
	b.box(Vector3( - e0.x, e0.y, fz.x), Vector3(e0.x, e1.y, fz.y), col)
	b.box(Vector3(e1.x, e0.y, fz.x), Vector3(o, e1.y, fz.y), col)
	b.box(Vector3( - o, e0.y, fz.x), Vector3( - e1.x, e1.y, fz.y), col)
	b.box(Vector3( - o, n1.y, fz.x), Vector3(o, e0.y, fz.y), col)
	b.box(Vector3( - o, n0.y, fz.x), Vector3(n0.x, n1.y, fz.y), col)
	b.box(Vector3(n1.x, n0.y, fz.x), Vector3(o, n1.y, fz.y), col)
	b.box(Vector3( - o, MAXILLA, fz.x), Vector3(o, n0.y, fz.y), col)


static func _hand(b: Smooth, side: float) -> void :
	var col =  DollBones.BONE.srgb_to_linear()
	b.box(Vector3(-0.034, 0.028, -0.016), Vector3(0.034, 0.05, 0.012), col)
	for x in [-0.03, -0.01, 0.01, 0.03]:
		b.box(Vector3(x - 0.0065, -0.012, -0.008), Vector3(x + 0.0065, 0.026, 0.004), col)
		b.box(Vector3(x - 0.006, -0.04, -0.008), Vector3(x + 0.006, -0.016, 0.003), col)
		b.box(Vector3(x - 0.005, -0.064, -0.007), Vector3(x + 0.005, -0.044, 0.002), col)
	var tx =  - side * 0.031
	b.box(Vector3(tx - 0.008, -0.002, 0.008), Vector3(tx + 0.008, 0.026, 0.022), col)
	b.box(Vector3(tx - 0.007, -0.03, 0.01), Vector3(tx + 0.007, -0.006, 0.022), col)


static func _trunk_part(c: Vector3) -> String:
	var best =  "chestL"
	var best_d =  INF
	for p in TRUNK:
		var spec: Dictionary = DollGeometry.PARTS[p]
		var half: Vector3 = spec.size * 0.5
		var local: Vector3 = c - spec.rest_center
		var d =  (local.abs() - half).max(Vector3.ZERO).length() * 10.0 + absf(local.y)
		if d < best_d:
			best_d = d
			best = p
	return best


class Smooth:
	var v =  PackedVector3Array()
	var c =  PackedColorArray()
	var f =  PackedVector3Array()
	var hard =  PackedByteArray()

	func tri(a: Vector3, b: Vector3, cc: Vector3, col: Color, flat =  false) -> void :
		var nrm =  (b - a).cross(cc - a)
		if nrm.length_squared() < 1e-14:
			return
		v.append(a)
		v.append(b)
		v.append(cc)
		for i in 3:
			c.append(col)
			f.append( - nrm)
			hard.append(1 if flat else 0)

	func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, out: Vector3, col: Color) -> void :
		if ( - (b - a).cross(cc - a)).dot(out) >= 0.0:
			tri(a, b, cc, col, true)
			tri(a, cc, d, col, true)
		else:
			tri(a, cc, b, col, true)
			tri(a, d, cc, col, true)

	func box(lo: Vector3, hi: Vector3, col: Color) -> void :
		var x0 =  lo.x
		var y0 =  lo.y
		var z0 =  lo.z
		var x1 =  hi.x
		var y1 =  hi.y
		var z1 =  hi.z
		if x1 - x0 < 1e-05 or y1 - y0 < 1e-05 or z1 - z0 < 1e-05:
			return
		quad(Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3.RIGHT, col)
		quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3.LEFT, col)
		quad(Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3.UP, col)
		quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.DOWN, col)
		quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK, col)
		quad(Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3.FORWARD, col)

	func arrays() -> Array:
		if v.is_empty():
			return []
		var sums =  {}
		for i in v.size():
			if hard[i] == 1:
				continue
			var key =  Vector3i((v[i] * 20000.0).round())
			sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + f[i]
		var n =  PackedVector3Array()
		n.resize(v.size())
		for i in v.size():
			if hard[i] == 1:
				n[i] = f[i].normalized()
				continue
			var key =  Vector3i((v[i] * 20000.0).round())
			var s: Vector3 = sums[key]
			var face =  f[i].normalized()
			var smooth =  s.normalized() if s.length_squared() > 1e-20 else face
			n[i] = smooth if smooth.dot(face) > 0.5 else face
		return [v, n, c]


class Clip:
	var layers: Array = []
	var grid: Array = []
	var cuts: Array = []
	var plane: Array = []
	var sig: Array = []
	var inner: WeakRef
	var rd: WeakRef
	var av: WeakRef
	var part =  ""
	var task =  -1
	var out: Array = []

	func run() -> void :
		out = DollSeeThrough.clip_layers(layers, grid, cuts, plane)
