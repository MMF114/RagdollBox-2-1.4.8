











class_name BloodSurface
extends RefCounted


const LIFT =  0.0012
const T =  BloodProps.TILE_CELLS
const CELL =  BloodProps.CELL
const FIT_PLANE =  0.01
const APRON =  BloodTile.APRON

const NO_EDGE =  1 << 30
const BLOCK_M =  0.02
const SCAN_POINTS =  1500

var fx: BloodFX
var key: String
var body: CollisionObject3D
var owner_id: int
var box: BoxShape3D
var face: int

var half: Vector3
var shape_xf: Transform3D

var frame_shape: Transform3D
var frame_body: Transform3D
var local_frame: Transform3D
var size: Vector2
var nu: int
var nv: int
var kind: String
var props: Dictionary

var dcos: float
var rough: float
var res_mult: float
var dry_rough: float
var splash: float
var tiles: Dictionary = {}




var holes =  PackedByteArray()
var block_div =  1
var _blocks: Dictionary = {}
var _gates: Dictionary = {}
var _rastered: Dictionary = {}
var _native_gate =  false
var _scan_q: PhysicsShapeQueryParameters3D
var _scan_box: BoxShape3D
var grafted =  false
var render_parent: Node3D
var render_frame: Transform3D


var world: Transform3D
var lod_k =  1
var lod_tick =  -1000000
var world_inv: Transform3D
var g2 =  Vector2.ZERO
var gn =  0.0
var sin_a =  0.0

var checks: Array[Vector2i] = []
var _check_set: Dictionary = {}
var _tick =  -1
var _noise_off: Vector2
var full_half =  Vector3.ZERO
var grid: Object
var _capsule_native =  false
var timed =  true
var _w =  -1
var _body_id =  0
var _body_rid =  RID()
var _rp_id =  0
var _box_id =  0
var _is_part =  false
var cell =  CELL
var ts =  7
var tc =  T


func _init(owner_fx: BloodFX, collider: CollisionObject3D, shape_owner: int, box_shape: BoxShape3D, face_index: int) -> void :
	fx = owner_fx
	body = collider
	owner_id = shape_owner
	box = box_shape
	face = face_index
	key = "%d:%d:%d" % [collider.get_instance_id(), shape_owner, face_index]
	_body_id = collider.get_instance_id()
	_body_rid = collider.get_rid()
	_box_id = box_shape.get_instance_id()
	_is_part = collider is DollPart
	if owner_fx._space != null:
		_w = owner_fx._space.watch(collider, shape_owner)
	half = box_shape.size * 0.5
	cell = BloodProps.cell
	ts = BloodProps.tile_shift
	tc = 1 << ts
	shape_xf = collider.shape_owner_get_transform(shape_owner)
	var unscale =  Transform3D.IDENTITY
	if collider.is_inside_tree():
		var g =  collider.global_transform
		if not g.basis.get_scale().is_equal_approx(Vector3.ONE):
			var unit =  g.orthonormalized()
			unscale = g.affine_inverse() * unit
			var sx =  unit.affine_inverse() * g * shape_xf
			half *= sx.basis.get_scale()
			shape_xf = Transform3D(sx.basis.orthonormalized(), sx.origin)
	var lat =  lattice(half, face, cell)
	frame_shape = lat[0]
	frame_body = shape_xf * frame_shape
	local_frame = unscale * frame_body
	size = lat[1]
	nu = lat[2]
	nv = lat[3]
	kind = SurfaceFX.of(collider)
	if collider.has_meta("blood_surface"):
		kind = str(collider.get_meta("blood_surface"))
	props = BloodProps.surface(kind)
	dcos = float(props.dcos)
	rough = float(props.rough)
	res_mult = float(props.res)
	dry_rough = float(props.get("dry_rough", 0.55))
	splash = float(props.get("splash", 57.7))
	render_parent = collider
	_rp_id = collider.get_instance_id()
	render_frame = local_frame
	if collider is DollPart:



		var part =  collider as DollPart
		var mesh =  part.ragdoll.avatar.part(part.part_name) if part.ragdoll != null else null
		if mesh != null:
			render_parent = mesh
			_rp_id = mesh.get_instance_id()
		var whole: Vector3 = (DollGeometry.PARTS[part.part_name].size as Vector3) * 0.5
		if not half.is_equal_approx(whole) or not shape_xf.origin.is_zero_approx():
			full_half = whole
		var place =  collider.shape_owner_get_owner(shape_owner) as Node
		grafted = place != null and place.has_meta("graft")
		if grafted:
			full_half = Vector3.ZERO
		var gore =  DollGore.of(part) if not grafted else null
		var block: DollVoxels = gore.blocks.get(part.part_name) if gore != null else null
		if block != null and block.skin_gone.size() == 6:
			holes = _fit(block.skin_gone[face])
		elif not grafted and (full_half != Vector3.ZERO or cell != CELL):
			holes = _fit(PackedByteArray())
	var where =  str(collider.get_path()) if collider.is_inside_tree() else str(collider.name)
	var hsh =  hash("%s:%d:%d" % [where, shape_owner, face_index])
	_noise_off = Vector2(float(hsh & 4095) * 7.0, float((hsh >> 12) & 4095) * 7.0)
	grid = Native.make(&"BloodGrid") if Native.blood_grid else null
	if grid != null and cell != CELL:
		if grid.has_method(&"set_cell"):
			grid.set_cell(cell, ts, BloodTile.mask_mm)
		else:
			grid = null
	block_div = maxi(1, roundi(BLOCK_M / cell))
	if grid != null:
		grid.setup(self, fx, nu, nv, dcos, rough, _noise_off, fx.pin_noise, fx.spread_noise)
		grid.set_holes(holes)
		_capsule_native = grid.has_method(&"claim_capsule")
		if BloodPuddle.ring_native and grid.has_method(&"gate_bytes"):
			grid.set_block_div(block_div)
			_native_gate = true
	timed = Native.puddle_timed and (grid == null or grid.has_method(&"claim_capsule_timed"))






static func lattice(half: Vector3, face: int, cell =  CELL) -> Array:
	var a =  face / 2
	var sgn =  1.0 if face % 2 == 0 else -1.0
	var iu =  (a + 1) % 3
	var iv =  (a + 2) % 3
	var n =  Vector3.ZERO
	n[a] = sgn
	var u =  Vector3.ZERO
	u[iu] = 1.0
	var v =  Vector3.ZERO
	v[iv] = sgn
	var corner =  n * half[a] - u * half[iu] - v * half[iv]
	var face_size =  Vector2(2.0 * half[iu], 2.0 * half[iv])
	return [Transform3D(Basis(u, v, n), corner), face_size, 
		maxi(1, int(face_size.x / cell)), maxi(1, int(face_size.y / cell))]



static func face_index_of(local_normal: Vector3) -> int:
	var a =  0
	var m =  absf(local_normal.x)
	if absf(local_normal.y) > m:
		a = 1
		m = absf(local_normal.y)
	if absf(local_normal.z) > m:
		a = 2
	return a * 2 + (0 if local_normal[a] >= 0.0 else 1)


func watch_on(space: Object) -> void :
	_w = space.watch(body, owner_id) if space != null and is_instance_valid(body) else -1


func valid() -> bool:
	if BloodFX.in_job:
		return fx._space.watch_ok(_w, _body_id, _box_id)
	return is_instance_valid(body) and body.is_inside_tree()\
	and (body as CollisionObject3D).shape_owner_get_shape(owner_id, 0) == box


func refresh(tick: int) -> void :
	if tick == _tick:
		return
	_tick = tick
	world = (fx._space.watch_xf(_w) if BloodFX.in_job else body.global_transform) * local_frame
	world_inv = world.affine_inverse()
	var b =  world.basis
	var g =  Vector3(0.0, - BloodProps.G, 0.0)
	g2 = Vector2(g.dot(b.x), g.dot(b.y))
	gn = g.dot(b.z)
	sin_a = g2.length() / BloodProps.G



func downhill() -> Vector2:
	return g2 / (sin_a * BloodProps.G) if sin_a > 0.0001 else Vector2.ZERO


func to_world(s: float, t: float, lift: float = 0.0) -> Vector3:
	return world * Vector3(s, t, lift)




func has_gates() -> bool:
	if _native_gate:
		return grid.has_gates()
	return not _gates.is_empty() or not holes.is_empty()


func gated(ci: int, cj: int) -> bool:
	if _native_gate:
		return grid.gated_cell(ci, cj)
	return hole(ci, cj) or ( not _gates.is_empty() and _gates.has(Vector2i(ci, cj)))


func has_blocks() -> bool:
	if _native_gate:
		return grid.has_blocks()
	return not _blocks.is_empty()


func blocked_fast(ci: int, cj: int) -> bool:
	return not _blocks.is_empty() and _blocks.has(Vector2i(ci / block_div, cj / block_div))


func set_gate(ci: int, cj: int, on: bool) -> void :
	if not _native_gate:
		if on:
			_gates[Vector2i(ci, cj)] = true
		else:
			_gates.erase(Vector2i(ci, cj))
	mark_gate(ci, cj)


func _mark_gates(cells: PackedInt32Array) -> void :
	var near =  {}
	var dirty =  fx.gate_dirty
	for k in cells:
		var ci =  k % nu
		var cj =  k / nu
		var home =  Vector2i(ci >> ts, cj >> ts)
		var around: Array = near.get(home, null) if near.has(home) else []
		if not near.has(home):
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var t: BloodTile = tiles.get(home + Vector2i(dx, dy))
					if t != null and (t.has_gate() or t.has_pud()):
						around.append(t)
			near[home] = around
		for t: BloodTile in around:
			if dirty.has(t):
				continue
			var lx =  ci - t.ci0
			var ly =  cj - t.cj0
			if lx < - APRON or ly < - APRON or lx >= t.w + APRON or ly >= t.h + APRON:
				continue
			dirty[t] = self


func mark_gate(ci: int, cj: int) -> void :
	var hx =  ci >> ts
	var hy =  cj >> ts
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var t: BloodTile = tiles.get(Vector2i(hx + dx, hy + dy))
			if t == null:
				continue
			var lx =  ci - t.ci0
			var ly =  cj - t.cj0
			if lx < - APRON or ly < - APRON or lx >= t.w + APRON or ly >= t.h + APRON:
				continue
			if t.has_gate() or t.has_pud():
				fx.gate_dirty[t] = self


func gate_bytes(tile: BloodTile) -> PackedByteArray:
	if _native_gate:
		return grid.gate_bytes(Vector2i(tile.ti, tile.tj))
	var stride =  tile.w + 2 * APRON
	var rows =  tile.h + 2 * APRON
	var out =  PackedByteArray()
	out.resize(stride * rows)
	for y in rows:
		var cj =  clampi(tile.cj0 + y - APRON, 0, nv - 1)
		for x in stride:
			var ci =  clampi(tile.ci0 + x - APRON, 0, nu - 1)
			if gated(ci, cj):
				out[y * stride + x] = 255
	return out




func scan_blocks(centre: Vector2, radius: float) -> void :
	if BloodFX.in_job:
		_scan_job(centre, radius)
		return
	if body is DollPart or not body.is_inside_tree():
		return
	if _scan_q == null:
		_scan_q = PhysicsShapeQueryParameters3D.new()
		_scan_box = BoxShape3D.new()
		_scan_q.shape = _scan_box
		_scan_q.collide_with_areas = false
	_scan_box.size = Vector3(radius * 2.0, radius * 2.0, 0.004)
	_scan_q.transform = Transform3D(world.basis.orthonormalized(), to_world(centre.x, centre.y, 0.002))
	_scan_q.exclude = [body.get_rid()]
	var area =  Rect2(centre - Vector2(radius, radius), Vector2(radius, radius) * 2.0).intersection(Rect2(Vector2.ZERO, size))
	for hit in fx.get_world_3d().direct_space_state.intersect_shape(_scan_q, 32):
		var col: Object = hit.collider
		if col == null or col is CharacterBody3D or col is DollPart or not (col is CollisionObject3D):
			continue
		_raster(col as CollisionObject3D, hit.rid, int(hit.shape), area)


func _scan_job(centre: Vector2, radius: float) -> void :
	if _is_part:
		return
	var area =  Rect2(centre - Vector2(radius, radius), Vector2(radius, radius) * 2.0).intersection(Rect2(Vector2.ZERO, size))
	var space: Object = fx._space
	for hit: Dictionary in space.box(Transform3D(world.basis.orthonormalized(), to_world(centre.x, centre.y, 0.002)), 
			Vector3(radius * 2.0, radius * 2.0, 0.004), _body_id, 32):
		var cid =  int(hit.collider_id)
		var k: int = space.kind(cid)
		if k < 0 or (k & 2) != 0:
			continue
		var sh: Array = space.shape_of(cid, int(hit.shape))
		if sh.is_empty():
			continue
		_raster_shape(cid, int(hit.shape), space.body_xf(cid) * (sh[2] as Transform3D), int(sh[0]), sh[1], area)


func _raster(col: CollisionObject3D, rid: RID, si: int, area: Rect2) -> void :
	var srid =  PhysicsServer3D.body_get_shape(rid, si)
	if not srid.is_valid():
		return
	var xf =  col.global_transform * PhysicsServer3D.body_get_shape_transform(rid, si)
	var kind =  PhysicsServer3D.shape_get_type(srid)
	var data: Variant = PhysicsServer3D.shape_get_data(srid)
	_raster_shape(col.get_instance_id(), si, xf, kind, data, area)


func _raster_shape(cid: int, si: int, xf: Transform3D, kind: int, data: Variant, area: Rect2) -> void :
	var pts =  PackedVector3Array()
	var half =  Vector3.ZERO
	if kind == PhysicsServer3D.SHAPE_BOX:
		half = data
		for c in 8:
			pts.append(Vector3(half.x if c & 1 else - half.x, half.y if c & 2 else - half.y, half.z if c & 4 else - half.z))
	elif data is PackedVector3Array:
		pts = data
	elif data is Dictionary and (data as Dictionary).has("faces"):
		pts = (data as Dictionary).faces
	if pts.is_empty():
		return
	var lo =  Vector2(INF, INF)
	var hi =  - lo
	for p in pts:
		var f =  to_face(xf * p)
		lo = lo.min(f)
		hi = hi.max(f)
	var want =  Rect2(lo, hi - lo).intersection(area)
	if want.size.x <= 0.0 or want.size.y <= 0.0:
		return
	var key =  "%d:%d" % [cid, si]
	var done: Rect2 = _rastered.get(key, Rect2())
	if done.has_area() and done.encloses(want):
		return
	_rastered[key] = done.merge(want) if done.has_area() else want
	var inv =  xf.affine_inverse()
	var bm =  float(block_div) * cell
	var points =  0
	for bj in range(floori(want.position.y / bm), floori(want.end.y / bm) + 1):
		for bi in range(floori(want.position.x / bm), floori(want.end.x / bm) + 1):
			var c =  Vector2(bi + 0.5, bj + 0.5) * bm
			if done.has_area() and done.has_point(c):
				continue
			var hit =  false
			if kind == PhysicsServer3D.SHAPE_BOX:
				for o in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
					var l =  inv * to_world(c.x + o.x * bm, c.y + o.y * bm, 0.002)
					if absf(l.x) <= half.x and absf(l.y) <= half.y and absf(l.z) <= half.z:
						hit = true
						break
			else:
				points += 1
				if points > SCAN_POINTS:
					return
				hit = fx.solid_job(to_world(c.x, c.y, 0.002), _body_id) if BloodFX.in_job else fx.solid_at(to_world(c.x, c.y, 0.002), body)
			if hit:
				_blocks[Vector2i(bi, bj)] = true
				if _native_gate:
					grid.add_block(bi, bj)


func to_face(p: Vector3) -> Vector2:
	var l =  world_inv * p
	return Vector2(l.x, l.y)



func dir_to_face(d: Vector3) -> Vector2:
	return Vector2(d.dot(world.basis.x), d.dot(world.basis.y))


func dir_to_world(d: Vector2) -> Vector3:
	return world.basis.x * d.x + world.basis.y * d.y


func on_face(ci: int, cj: int) -> bool:
	return ci >= 0 and cj >= 0 and ci < nu and cj < nv





func blocked(ci: int, cj: int) -> bool:
	if hole(ci, cj):
		return true
	if BloodFX.in_job:
		return fx.solid_job(to_world((ci + 0.5) * cell, (cj + 0.5) * cell, 0.002), _body_id)
	return fx.solid_at(to_world((ci + 0.5) * cell, (cj + 0.5) * cell, 0.002), body)





func hole(ci: int, cj: int) -> bool:
	if holes.is_empty() or not on_face(ci, cj):
		return false
	return holes[cj * nu + ci] != 0


func hole_at(s: float, t: float) -> bool:
	if holes.is_empty():
		return false
	return hole(floori(s / cell), floori(t / cell))







func out_of_hole(s: float, t: float, way =  Vector2.ZERO) -> Vector2:
	if not hole_at(s, t):
		return Vector2(s, t)
	var from =  Vector2(s, t)

	var first =  downhill() if sin_a >= BloodProps.SIN_FLAT else way
	if first.length_squared() > 1e-08:
		var p =  _escape(from, first.normalized())
		if p.x >= 0.0:
			return p

	var best =  Vector2(-1.0, -1.0)
	var best_d =  INF
	for k in 8:
		var p =  _escape(from, Vector2.from_angle(k * TAU / 8.0))
		if p.x >= 0.0 and p.distance_squared_to(from) < best_d:
			best_d = p.distance_squared_to(from)
			best = p
	return best





func _escape(from: Vector2, w: Vector2) -> Vector2:
	for n in range(1, nu + nv):
		var p =  from + w * (n * cell)
		if p.x < 0.0 or p.y < 0.0 or p.x >= size.x or p.y >= size.y:
			break
		if not hole_at(p.x, p.y):
			var q =  p + w * cell
			if q.x >= 0.0 and q.y >= 0.0 and q.x < size.x and q.y < size.y and not hole_at(q.x, q.y):
				return q
			return p
	return Vector2(-1.0, -1.0)






func _fit(mask: PackedByteArray) -> PackedByteArray:
	if cell != CELL:
		return _fit_coarse(mask)
	if full_half == Vector3.ZERO or mask.size() == nu * nv:
		return mask
	var lat =  lattice(full_half, face)
	var fnu: int = lat[2]
	var fnv: int = lat[3]
	var inv: Transform3D = (lat[0] as Transform3D).affine_inverse()
	var whole =  mask.size() == fnu * fnv
	var out =  PackedByteArray()
	out.resize(nu * nv)
	for j in nv:
		for i in nu:
			var q =  inv * (frame_body * Vector3((i + 0.5) * cell, (j + 0.5) * cell, 0.0))
			var v =  1
			if absf(q.z) < FIT_PLANE:
				var fi =  int(q.x / cell)
				var fj =  int(q.y / cell)
				v = mask[fj * fnu + fi] if whole and fi >= 0 and fj >= 0 and fi < fnu and fj < fnv else 0
			out[j * nu + i] = v
	return out


func _fit_coarse(mask: PackedByteArray) -> PackedByteArray:
	var trimmed =  full_half != Vector3.ZERO
	var lat =  lattice(full_half if trimmed else half, face)
	var fnu: int = lat[2]
	var fnv: int = lat[3]
	var whole =  mask.size() == fnu * fnv
	if not trimmed and not whole:
		return PackedByteArray()
	var inv: Transform3D = (lat[0] as Transform3D).affine_inverse()
	var k =  maxi(1, roundi(cell / CELL))
	var out =  PackedByteArray()
	out.resize(nu * nv)
	var any =  false
	for j in nv:
		for i in nu:
			var v =  0
			for b in k:
				for a in k:
					var fi =  i * k + a
					var fj =  j * k + b
					if trimmed:
						var q =  inv * (frame_body * Vector3((fi + 0.5) * CELL, (fj + 0.5) * CELL, 0.0))
						if absf(q.z) >= FIT_PLANE:
							v = 1
							break
						fi = int(q.x / CELL)
						fj = int(q.y / CELL)
					if whole and fi >= 0 and fj >= 0 and fi < fnu and fj < fnv and mask[fj * fnu + fi] != 0:
						v = 1
						break
				if v != 0:
					break
			out[j * nu + i] = v
			any = any or v != 0
	return out if any or trimmed else PackedByteArray()


func set_holes(mask: PackedByteArray, fresh: PackedInt32Array) -> void :
	if full_half != Vector3.ZERO or cell != CELL:
		holes = _fit(mask)
		fresh = PackedInt32Array()
		for k in holes.size():
			if holes[k] != 0:
				fresh.append(k)
	else:
		holes = mask if mask.size() == nu * nv else PackedByteArray()
	if grid != null:
		grid.set_holes(holes)
	if holes.is_empty() or tiles.is_empty():
		return
	_mark_gates(fresh)
	if grid != null:
		grid.clear_cells(fresh)
		return

	var tx =  -1
	var ty =  -1
	var tile: BloodTile = null
	for k in fresh:
		var ci =  k % nu
		var cj =  k / nu
		if (ci >> ts) != tx or (cj >> ts) != ty:
			tx = ci >> ts
			ty = cj >> ts
			tile = tiles.get(Vector2i(tx, ty))
		if tile == null:
			continue
		var lx =  ci - tile.ci0
		var ly =  cj - tile.cj0
		var i =  tile.idx(lx, ly)
		if tile.height[i] <= 0.0 and tile.wet[i] == BloodTile.NEVER:
			continue
		tile.put(i, 0.0)
		tile.wet[i] = BloodTile.NEVER
		tile.dirty_w = true
		fx.mark_dirty(tile)
		if lx < APRON or ly < APRON or lx >= tile.w - APRON or ly >= tile.h - APRON:
			_mirror(tile, ci, cj, 0.0, BloodTile.NEVER)
			if ci == 0 or cj == 0 or ci == nu - 1 or cj == nv - 1:
				_extend_edge(tile, ci, cj, 0.0, BloodTile.NEVER)




func tile_at(ci: int, cj: int, create: bool) -> BloodTile:
	var k =  Vector2i(ci >> ts, cj >> ts)
	if grid != null:
		if create and not tiles.has(k):
			grid.ensure(k)
		return tiles.get(k)
	var tile: BloodTile = tiles.get(k)
	if tile == null and create:
		tile = _make_tile(k)
	return tile


func get_h(ci: int, cj: int) -> float:
	if grid != null:
		return grid.get_h(ci, cj)
	if not on_face(ci, cj):
		return 0.0
	var tile: BloodTile = tiles.get(Vector2i(ci >> ts, cj >> ts))
	if tile == null:
		return 0.0
	return tile.height[tile.idx(ci - tile.ci0, cj - tile.cj0)]



func set_h(ci: int, cj: int, mm: float, now: float) -> void :
	if grid != null:
		grid.set_h(ci, cj, mm, now)
		return
	if not on_face(ci, cj):
		return
	if mm > 0.0 and hole(ci, cj):
		return
	var tile =  tile_at(ci, cj, true)
	var x =  ci - tile.ci0
	var y =  cj - tile.cj0
	var i =  tile.idx(x, y)
	tile.put(i, mm)
	if now >= 0.0:
		tile.wet[i] = now
		tile.dirty_w = true
	fx.mark_dirty(tile)
	if x < APRON or y < APRON or x >= tile.w - APRON or y >= tile.h - APRON:
		_mirror(tile, ci, cj, mm, tile.wet[i])
	if ci == 0 or cj == 0 or ci == nu - 1 or cj == nv - 1:
		_extend_edge(tile, ci, cj, mm, tile.wet[i])






func claim_cell(ci: int, cj: int, id: int, mm: float, now: float) -> float:
	if grid != null:
		return grid.claim_cell(ci, cj, id, mm, now)
	var tile =  tile_at(ci, cj, true)
	var x =  ci - tile.ci0
	var y =  cj - tile.cj0
	var i =  tile.idx(x, y)
	var cur =  tile.height[i]
	tile.set_pid(x, y, id)
	if mm > 0.0 and hole(ci, cj):
		return cur
	tile.put(i, mm)
	tile.wet[i] = now
	if tile.wet[i] > tile.reveal_until:
		tile.reveal_until = tile.wet[i]
	tile.dirty_w = true
	fx.mark_dirty(tile)
	if x < APRON or y < APRON or x >= tile.w - APRON or y >= tile.h - APRON:
		_mirror(tile, ci, cj, mm, now)
	if ci == 0 or cj == 0 or ci == nu - 1 or cj == nv - 1:
		_extend_edge(tile, ci, cj, mm, now)
	return cur


func in_capsule(ci: int, cj: int, ax: float, ay: float, bx: float, by: float, rad: float, edge_k: float) -> bool:
	var px =  float(ci) + 0.5
	var py =  float(cj) + 0.5
	var dx =  bx - ax
	var dy =  by - ay
	var l2 =  dx * dx + dy * dy
	var t =  0.0
	if l2 > 1e-12:
		t = clampf(((px - ax) * dx + (py - ay) * dy) / l2, 0.0, 1.0)
	var ex =  px - (ax + dx * t)
	var ey =  py - (ay + dy * t)
	var d2 =  ex * ex + ey * ey
	if d2 <= rad * rad:
		return true
	var r_out =  rad * (1.0 + edge_k)
	if d2 > r_out * r_out:
		return false
	var r =  rad * (1.0 + edge_k * spread_noise(ci, cj))
	return d2 <= r * r


func capsule_r(ci: int, cj: int, ax: float, ay: float, bx: float, by: float, rad: float, edge_k: float) -> float:
	var px =  float(ci) + 0.5
	var py =  float(cj) + 0.5
	var dx =  bx - ax
	var dy =  by - ay
	var l2 =  dx * dx + dy * dy
	var t =  0.0
	if l2 > 1e-12:
		t = clampf(((px - ax) * dx + (py - ay) * dy) / l2, 0.0, 1.0)
	var ex =  px - (ax + dx * t)
	var ey =  py - (ay + dy * t)
	var d2 =  ex * ex + ey * ey
	if d2 <= rad * rad:
		return rad
	var r_out =  rad * (1.0 + edge_k)
	if d2 > r_out * r_out:
		return -1.0
	var r =  rad * (1.0 + edge_k * spread_noise(ci, cj))
	return r if d2 <= r * r else -1.0


static func reveal_f(ci: int, cj: int, ax: float, ay: float, bx: float, by: float, re: float) -> float:
	var dx =  bx - ax
	var dy =  by - ay
	var l2 =  dx * dx + dy * dy
	if l2 <= 1e-12:
		return 0.0
	var ex =  float(ci) + 0.5 - ax
	var ey =  float(cj) + 0.5 - ay
	var a2 =  ex * ex + ey * ey
	if a2 <= re * re:
		return 0.0
	var l =  sqrt(l2)
	var u =  (ex * dx + ey * dy) / l
	var p2 =  a2 - u * u
	var k =  re * re - p2
	return clampf((u - sqrt(maxf(k, 0.0))) / l, 0.0, 1.0)


func capsule_pids(ax: float, ay: float, bx: float, by: float, rad: float, id: int, edge_k: float) -> PackedInt32Array:
	if _capsule_native:
		return grid.capsule_pids(ax, ay, bx, by, rad, id, edge_k)
	var out =  PackedInt32Array()
	var reach =  rad * (1.0 + edge_k)
	for cj in range(floori(minf(ay, by) - reach), ceili(maxf(ay, by) + reach) + 1):
		for ci in range(floori(minf(ax, bx) - reach), ceili(maxf(ax, bx) + reach) + 1):
			if not on_face(ci, cj):
				continue
			var p =  pid_at(ci, cj)
			if p == 0 or p == id or out.has(p) or not in_capsule(ci, cj, ax, ay, bx, by, rad, edge_k):
				continue
			out.append(p)
	return out


func claim_capsule(ax: float, ay: float, bx: float, by: float, rad: float, id: int, mm: float, lm: float, floor_mm: float, 
		now: float, edge_k: float) -> PackedFloat64Array:
	if _capsule_native:
		return grid.claim_capsule(ax, ay, bx, by, rad, id, mm, lm, floor_mm, now, edge_k)
	var laid =  0.0
	var extra =  0.0
	var n =  0
	var reach =  rad * (1.0 + edge_k)
	for cj in range(floori(minf(ay, by) - reach), ceili(maxf(ay, by) + reach) + 1):
		for ci in range(floori(minf(ax, bx) - reach), ceili(maxf(ax, bx) + reach) + 1):
			if not on_face(ci, cj) or pid_at(ci, cj) != 0 or not in_capsule(ci, cj, ax, ay, bx, by, rad, edge_k):
				continue
			var cur =  claim_cell(ci, cj, id, mm, now)
			n += 1
			if cur < lm:
				laid += lm - cur
			elif cur > floor_mm:
				extra += cur - floor_mm
	return PackedFloat64Array([laid, extra, float(n)])


func claim_capsule_timed(ax: float, ay: float, bx: float, by: float, rad: float, id: int, mm: float, lm: float, floor_mm: float, 
		now: float, t0: float, dur: float, edge_k: float) -> PackedFloat64Array:
	if grid != null:
		return grid.claim_capsule_timed(ax, ay, bx, by, rad, id, mm, lm, floor_mm, now, t0, dur, edge_k)
	var out =  PackedFloat64Array([0.0, 0.0, 0.0])
	var laid =  0.0
	var extra =  0.0
	var n =  0
	var reach =  rad * (1.0 + edge_k)
	for cj in range(floori(minf(ay, by) - reach), ceili(maxf(ay, by) + reach) + 1):
		for ci in range(floori(minf(ax, bx) - reach), ceili(maxf(ax, bx) + reach) + 1):
			if not on_face(ci, cj) or pid_at(ci, cj) != 0:
				continue
			var re =  capsule_r(ci, cj, ax, ay, bx, by, rad, edge_k)
			if re < 0.0:
				continue
			var at =  t0 + dur * reveal_f(ci, cj, ax, ay, bx, by, re)
			n += 1
			if at > now:
				var tile =  tile_at(ci, cj, true)
				var x =  ci - tile.ci0
				var y =  cj - tile.cj0
				if tile.height[tile.idx(x, y)] > 0.0:
					tile.set_pid(x, y, id)
					out.append(float(ci))
					out.append(float(cj))
					out.append(at)
					continue
			var cur =  claim_cell(ci, cj, id, mm, at)
			if cur < lm:
				laid += lm - cur
			elif cur > floor_mm:
				extra += cur - floor_mm
	out[0] = laid
	out[1] = extra
	out[2] = float(n)
	return out


func add_h(ci: int, cj: int, mm: float, now: float) -> void :
	if grid != null:
		grid.add_h(ci, cj, mm, now)
		return
	if not on_face(ci, cj):
		return
	set_h(ci, cj, get_h(ci, cj) + mm, now)



func wet_at(ci: int, cj: int) -> float:
	if grid != null:
		return grid.wet_at(ci, cj)
	if not on_face(ci, cj):
		return BloodTile.NEVER
	var tile: BloodTile = tiles.get(Vector2i(ci >> ts, cj >> ts))
	if tile == null:
		return BloodTile.NEVER
	return tile.wet[tile.idx(ci - tile.ci0, cj - tile.cj0)]


func pid_at(ci: int, cj: int) -> int:
	if grid != null:
		return grid.pid_at(ci, cj)
	if not on_face(ci, cj):
		return 0
	var tile: BloodTile = tiles.get(Vector2i(ci >> ts, cj >> ts))
	if tile == null:
		return 0
	return tile.pid_at(ci - tile.ci0, cj - tile.cj0)


func set_pid(ci: int, cj: int, id: int) -> void :
	if grid != null:
		grid.set_pid(ci, cj, id)
		return
	var tile =  tile_at(ci, cj, true)
	tile.set_pid(ci - tile.ci0, cj - tile.cj0, id)




func _mirror(tile: BloodTile, ci: int, cj: int, mm: float, wet_t: float) -> void :
	if tile.near_count == 0:
		return
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var nb: BloodTile = tiles.get(Vector2i(tile.ti + dx, tile.tj + dy))
			if nb == null:
				continue
			var x: int = ci - nb.ci0
			var y: int = cj - nb.cj0
			if x < - APRON or y < - APRON or x >= nb.w + APRON or y >= nb.h + APRON:
				continue
			var i =  nb.idx(x, y)
			nb.put(i, mm)
			nb.wet[i] = wet_t
			if nb.wet[i] > nb.reveal_until:
				nb.reveal_until = nb.wet[i]
			nb.dirty_w = true
			fx.mark_dirty(nb)





func _mirror_wet(tile: BloodTile, ci: int, cj: int, wet_t: float) -> void :
	if tile.near_count == 0:
		return
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var nb: BloodTile = tiles.get(Vector2i(tile.ti + dx, tile.tj + dy))
			if nb == null:
				continue
			var x: int = ci - nb.ci0
			var y: int = cj - nb.cj0
			if x < - APRON or y < - APRON or x >= nb.w + APRON or y >= nb.h + APRON:
				continue
			var i =  nb.idx(x, y)
			nb.wet[i] = wet_t
			nb.dirty_w = true
			_remask(nb, i)
			fx.mark_dirty(nb)












func _extend_edge(tile: BloodTile, ci: int, cj: int, mm: float, wet_t: float) -> void :
	var x =  ci - tile.ci0
	var y =  cj - tile.cj0

	var ax =  -2 if ci == 0 else (tile.w if ci == nu - 1 else NO_EDGE)
	var ay =  -2 if cj == 0 else (tile.h if cj == nv - 1 else NO_EDGE)
	if ax != NO_EDGE:
		_put_apron(tile, ax, y, mm, wet_t)
		_put_apron(tile, ax + 1, y, mm, wet_t)
	if ay != NO_EDGE:
		_put_apron(tile, x, ay, mm, wet_t)
		_put_apron(tile, x, ay + 1, mm, wet_t)


		if ax != NO_EDGE:
			_put_apron(tile, ax, ay, mm, wet_t)
			_put_apron(tile, ax, ay + 1, mm, wet_t)
			_put_apron(tile, ax + 1, ay, mm, wet_t)
			_put_apron(tile, ax + 1, ay + 1, mm, wet_t)



func _extend_wet(tile: BloodTile, ci: int, cj: int, wet_t: float) -> void :
	var x =  ci - tile.ci0
	var y =  cj - tile.cj0
	var ax =  -2 if ci == 0 else (tile.w if ci == nu - 1 else NO_EDGE)
	var ay =  -2 if cj == 0 else (tile.h if cj == nv - 1 else NO_EDGE)
	if ax != NO_EDGE:
		_wet_apron(tile, tile.idx(ax, y), wet_t)
		_wet_apron(tile, tile.idx(ax + 1, y), wet_t)
	if ay != NO_EDGE:
		_wet_apron(tile, tile.idx(x, ay), wet_t)
		_wet_apron(tile, tile.idx(x, ay + 1), wet_t)
		if ax != NO_EDGE:
			_wet_apron(tile, tile.idx(ax, ay), wet_t)
			_wet_apron(tile, tile.idx(ax, ay + 1), wet_t)
			_wet_apron(tile, tile.idx(ax + 1, ay), wet_t)
			_wet_apron(tile, tile.idx(ax + 1, ay + 1), wet_t)
	tile.dirty_w = true


func _wet_apron(tile: BloodTile, i: int, wet_t: float) -> void :
	tile.wet[i] = wet_t
	_remask(tile, i)




static func _remask(tile: BloodTile, i: int) -> void :
	var m =  minf(tile.height[i] / BloodTile.mask_mm, 1.0)
	if tile.mask[i] != m:
		tile.mask[i] = m
		tile.dirty_hm = true



func _put_apron(tile: BloodTile, x: int, y: int, mm: float, wet_t: float) -> void :
	if x < - APRON or y < - APRON or x >= tile.w + APRON or y >= tile.h + APRON:
		return
	var i =  tile.idx(x, y)
	tile.put(i, mm)
	tile.wet[i] = wet_t
	if tile.wet[i] > tile.reveal_until:
		tile.reveal_until = tile.wet[i]
	tile.dirty_w = true


func _native_tile(k: Vector2i) -> BloodTile:
	var tile =  BloodTile.new(k.x, k.y, mini(tc, nu - k.x * tc), mini(tc, nv - k.y * tc), grid)
	tiles[k] = tile
	tile.surface_key = key
	fx.tiles_built += 1
	tile.build(render_parent, render_frame, LIFT, key, dry_rough, float(fx.quality.view), 
		Vector2i(nu, nv), size)
	fx.tile_count += 1
	return tile


func _make_tile(k: Vector2i) -> BloodTile:
	var tile =  BloodTile.new(k.x, k.y, mini(tc, nu - k.x * tc), mini(tc, nv - k.y * tc))
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var nb: BloodTile = tiles.get(k + Vector2i(dx, dy))
			if nb != null and (dx != 0 or dy != 0):
				nb.near_count += 1
				tile.near_count += 1
	tiles[k] = tile


	for band in _apron_bands(tile):
		for y in range(band.position.y, band.end.y):
			for x in range(band.position.x, band.end.x):
				var ci =  tile.ci0 + x
				var cj =  tile.cj0 + y
				if not on_face(ci, cj):
					continue
				var nb: BloodTile = tiles.get(Vector2i(ci >> ts, cj >> ts))
				if nb == null or nb == tile:
					continue
				var j =  nb.idx(ci - nb.ci0, cj - nb.cj0)
				var i =  tile.idx(x, y)
				tile.put(i, nb.height[j])
				tile.wet[i] = nb.wet[j]
	tile.surface_key = key
	fx.tiles_built += 1
	tile.build(render_parent, render_frame, LIFT, key, dry_rough, float(fx.quality.view), 
		Vector2i(nu, nv), size)
	fx.tile_count += 1
	return tile




static func _apron_bands(tile: BloodTile) -> Array[Rect2i]:
	return [
		Rect2i( - APRON, - APRON, tile.w + 2 * APRON, APRON), 
		Rect2i( - APRON, tile.h, tile.w + 2 * APRON, APRON), 
		Rect2i( - APRON, 0, APRON, tile.h), 
		Rect2i(tile.w, 0, APRON, tile.h), 
	]





func drop_tile(tile: BloodTile) -> void :
	var k =  Vector2i(tile.ti, tile.tj)
	if tiles.get(k) != tile:
		return
	tile.free_render()
	tiles.erase(k)
	fx.tile_count -= 1
	if grid != null:
		grid.drop(k)
		return
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var nb: BloodTile = tiles.get(k + Vector2i(dx, dy))
			if nb == null:
				continue
			nb.near_count -= 1
			var cleared =  false
			for band in _apron_bands(nb):
				for y in range(band.position.y, band.end.y):
					for x in range(band.position.x, band.end.x):
						var ci =  nb.ci0 + x
						var cj =  nb.cj0 + y
						if ci < tile.ci0 or cj < tile.cj0 or ci >= tile.ci0 + tile.w or cj >= tile.cj0 + tile.h:
							continue
						var i =  nb.idx(x, y)
						nb.put(i, 0.0)
						nb.wet[i] = BloodTile.NEVER
						cleared = true
			if cleared:
				nb.dirty_w = true
				fx.mark_dirty(nb)


func clear() -> void :
	for k in tiles:
		(tiles[k] as BloodTile).free_render()
	fx.tile_count -= tiles.size()
	tiles.clear()
	checks.clear()
	_check_set.clear()
	if grid != null:
		grid.clear()






func pin(ci: int, cj: int) -> float:
	if grid != null:
		return grid.pin(ci, cj)
	return 1.0 + rough * fx.pin_noise.get_noise_2d(ci + _noise_off.x, cj + _noise_off.y)




func spread_noise(ci: int, cj: int) -> float:
	if grid != null:
		return grid.spread_noise(ci, cj)
	return fx.spread_noise.get_noise_2d(ci + _noise_off.x, cj + _noise_off.y)\
	+ fx.pin_noise.get_noise_2d(ci * 1.7 + _noise_off.y, cj * 1.7 + _noise_off.x) * 0.25



func resistance(s: float, t: float) -> float:
	if grid != null:
		return grid.resistance(s, t)
	var ci =  floori(s / cell)
	var cj =  floori(t / cell)
	if not on_face(ci, cj):
		return 3.0
	var wet_k =  smoothstep(0.015, 0.09, get_h(ci, cj))
	return lerpf(dcos * pin(ci, cj), BloodProps.DCOS_WET, wet_k)




static var _shape_ok =  -1
static var _mark_ok =  -1


func stamp_mark_ok() -> bool:
	if grid == null:
		return false
	if _mark_ok < 0:
		_mark_ok = 1 if grid.has_method(&"release_stamps") else 0
	return _mark_ok == 1


func stamp_shape(s: float, t: float, ra: float, rb: float, ang: float, ml: float, rim: float, now: float, 
		tail: float, reach: float, tail_w: float, front_k: float) -> float:
	if grid != null:
		if _shape_ok < 0:
			_shape_ok = 1 if grid.has_method(&"stamp_shape") else 0
		if _shape_ok == 1:
			return grid.stamp_shape(s, t, ra, rb, ang, ml, rim, now, fx.cell_ml, tail, reach, tail_w, front_k)
	return stamp_blob(s, t, ra, rb, ang, ml, rim, now)





var _blob_w =  PackedFloat32Array()


func stamp_blob(s: float, t: float, ra: float, rb: float, ang: float, ml: float, rim: float, now: float) -> float:
	if grid != null:
		return grid.stamp_blob(s, t, ra, rb, ang, ml, rim, now, fx.cell_ml)
	var ca =  cos(ang)
	var sa =  sin(ang)
	var ra_c =  maxf(ra / cell, 0.5)
	var rb_c =  maxf(rb / cell, 0.5)
	var cx =  s / cell
	var cy =  t / cell


	var ex =  sqrt(ra_c * ra_c * ca * ca + rb_c * rb_c * sa * sa)
	var ey =  sqrt(ra_c * ra_c * sa * sa + rb_c * rb_c * ca * ca)
	var x0 =  maxi(floori(cx - ex), 0)
	var x1 =  mini(floori(cx + ex), nu - 1)
	var y0 =  maxi(floori(cy - ey), 0)
	var y1 =  mini(floori(cy + ey), nv - 1)
	var span =  x1 - x0 + 1
	var rows =  y1 - y0 + 1
	var weights =  _blob_w
	if span > 0 and rows > 0:
		weights.resize(span * rows)
		weights.fill(0.0)
	var total =  0.0




	var big =  maxf(ra_c, rb_c)
	var sub =  3 if big < 3.0 else (2 if big < 6.0 else 1)
	var inv_sub =  1.0 / sub
	var inv_ra =  1.0 / ra_c
	var inv_rb =  1.0 / rb_c
	var gone =  holes
	var any_gone =  not gone.is_empty()
	var inv_sub2 =  inv_sub * inv_sub
	var rim_in =  1.0 - rim
	var sub_off =  PackedFloat64Array()
	for sy in sub:
		sub_off.append((sy + 0.5) * inv_sub)
	for y in range(y0, y1 + 1):
		var row =  (y - y0) * span
		var gone_row =  y * nu
		for x in range(x0, x1 + 1):
			if any_gone and gone[gone_row + x] != 0:
				continue
			var wgt =  0.0
			for sy in sub:
				var dy =  y + sub_off[sy] - cy
				var dy_sa =  dy * sa
				var dy_ca =  dy * ca
				for sx in sub:
					var dx =  x + sub_off[sx] - cx
					var p =  (dx * ca + dy_sa) * inv_ra
					var q =  (dy_ca - dx * sa) * inv_rb
					var d2 =  p * p + q * q
					if d2 < 1.0:
						wgt += sqrt(1.0 - d2) * rim_in + rim * (0.35 + smoothstep(0.3, 0.9, d2))
			if wgt <= 0.0:
				continue
			wgt *= inv_sub2
			weights[row + x - x0] = wgt
			total += wgt
	if total <= 0.0:
		var ci =  floori(cx)
		var cj =  floori(cy)
		if not on_face(ci, cj) or hole(ci, cj):
			return 0.0
		add_h(ci, cj, ml / fx.cell_ml, now)
		add_check(ci, cj)
		return ml



	var k =  ml / fx.cell_ml / total
	var tx =  -1
	var ty =  -1
	var tile: BloodTile = null
	var height: PackedFloat32Array
	var mask: PackedFloat32Array
	var wet: PackedFloat32Array
	var ci0 =  0
	var cj0 =  0
	var stride =  0
	var band_x0 =  0
	var band_y0 =  0
	var band_x1 =  0
	var band_y1 =  0
	var edge_x =  nu - 1
	var edge_y =  nv - 1
	for y in range(y0, y1 + 1):
		var row =  (y - y0) * span
		for x in range(x0, x1 + 1):
			var wgt =  weights[row + x - x0]
			if wgt <= 0.0:
				continue
			if (x >> ts) != tx or (y >> ts) != ty:
				tx = x >> ts
				ty = y >> ts
				tile = tile_at(x, y, true)
				fx.mark_dirty(tile)
				height = tile.height
				mask = tile.mask
				wet = tile.wet
				ci0 = tile.ci0
				cj0 = tile.cj0
				stride = tile.stride
				band_x0 = ci0 + APRON
				band_y0 = cj0 + APRON
				band_x1 = ci0 + tile.w - APRON
				band_y1 = cj0 + tile.h - APRON
				tile.dirty_hm = true
				tile.dirty_w = true
			var j =  (y - cj0 + APRON) * stride + x - ci0 + APRON
			var mm =  height[j] + wgt * k
			height[j] = mm
			mask[j] = minf(mm / BloodTile.mask_mm, 1.0)
			wet[j] = now
			if x < band_x0 or y < band_y0 or x >= band_x1 or y >= band_y1:
				if tile.near_count > 0:
					_mirror(tile, x, y, mm, now)
				if x == 0 or y == 0 or x == edge_x or y == edge_y:
					_extend_edge(tile, x, y, mm, now)
	add_check(floori(cx), floori(cy))
	return ml





























func stamp_trail(s0: float, t0: float, s1: float, t1: float, half_w: float, mm: float, now: float, 
		cost_k: float = 1.0, knee: float = 0.3, sweep: bool = true) -> float:
	if grid != null:
		return grid.stamp_trail(s0, t0, s1, t1, half_w, mm, now, cost_k, knee, sweep, fx.cell_ml, fx.keep_mm, fx.trail_mm)







	var hw =  maxf(half_w, cell * 0.8)
	var film =  mm * half_w / hw
	hw *= 1.5
	var ax =  s0 / cell
	var ay =  t0 / cell
	var bx =  s1 / cell
	var by =  t1 / cell
	var hw_c =  hw / cell
	var hw_c2 =  hw_c * hw_c
	var dx =  bx - ax
	var dy =  by - ay
	var len2 =  maxf(dx * dx + dy * dy, 1e-09)
	var added =  0.0

	var laid =  0.0
	var tx =  -1
	var ty =  -1
	var tile: BloodTile = null
	var dry0 =  BloodProps.DRY_T0 * 0.5
	var dry1 =  BloodProps.DRY_T1 * 0.5


	var y0 =  maxi(floori(minf(ay, by) - hw_c), 0)
	var y1 =  mini(floori(maxf(ay, by) + hw_c), nv - 1)
	var x0 =  maxi(floori(minf(ax, bx) - hw_c), 0)
	var x1 =  mini(floori(maxf(ax, bx) + hw_c), nu - 1)
	var gone =  holes
	var any_gone =  not gone.is_empty()
	for y in range(y0, y1 + 1):
		var py =  y + 0.5 - ay
		for x in range(x0, x1 + 1):
			if any_gone and gone[y * nu + x] != 0:
				continue
			var px =  x + 0.5 - ax
			var k =  clampf((px * dx + py * dy) / len2, 0.0, 1.0)
			var ex =  px - dx * k
			var ey =  py - dy * k
			var d2 =  ex * ex + ey * ey
			if d2 >= hw_c2:
				continue
			if (x >> ts) != tx or (y >> ts) != ty:
				tx = x >> ts
				ty = y >> ts
				tile = tile_at(x, y, true)


				fx.mark_dirty(tile)
			var lx =  x - tile.ci0
			var ly =  y - tile.cj0
			if not tile.pid.is_empty() and tile.pid[ly * tile.w + lx] != 0:
				continue
			var i =  (ly + APRON) * tile.stride + lx + APRON
			var cur =  tile.height[i]
			var target =  film * (1.0 - smoothstep(knee, 1.0, sqrt(d2 / hw_c2)))








			var floor_mm =  maxf(target, fx.keep_mm) if fx.trail_mm > 0.0 else target
			if cur < target:
				_write(tile, lx, ly, i, x, y, target, now)
				added += target - cur
				laid += target - cur
			elif sweep and cur > floor_mm * 2.5 and now - tile.wet[i] < dry0 + dry1 * cur:
				_write(tile, lx, ly, i, x, y, floor_mm, now)
				added -= cur - floor_mm
			elif now - tile.wet[i] > 0.2:


				_touch(tile, lx, ly, i, x, y, now)



	return (added - (1.0 - cost_k) * laid) * fx.cell_ml









func stamp_ring(s: float, t: float, r0: float, r1: float, mm: float, now: float) -> float:
	if grid != null:
		return grid.stamp_ring(s, t, r0, r1, mm, now, fx.cell_ml)
	var cx =  s / cell
	var cy =  t / cell




	var lobe =  minf(0.16 * r1 / cell, 1.5)
	var r0_c =  maxf(r0 / cell - lobe - 1.0, 0.0)
	var r1_c =  maxf(r1 / cell, 0.6)
	var out_c =  r1_c + lobe
	var in2 =  r0_c * r0_c
	var out2 =  out_c * out_c
	var r1_2 =  r1_c * r1_c
	var added =  0.0
	var tx =  -1
	var ty =  -1
	var tile: BloodTile = null
	var y0 =  maxi(floori(cy - out_c), 0)
	var y1 =  mini(floori(cy + out_c), nv - 1)
	var gone =  holes
	var any_gone =  not gone.is_empty()
	for y in range(y0, y1 + 1):
		var dy =  y + 0.5 - cy
		var dy2 =  dy * dy
		if dy2 >= out2:
			continue




		var out_x =  sqrt(out2 - dy2)
		var in_x =  sqrt(in2 - dy2) if dy2 < in2 else -1.0
		var runs =  2 if in_x > 0.0 else 1
		for run in runs:
			var from_x =  cx - out_x if run == 0 else cx + in_x
			var to_x =  cx - in_x if runs == 2 and run == 0 else cx + out_x
			var x0 =  maxi(floori(from_x), 0)
			var x1 =  mini(floori(to_x), nu - 1)
			for x in range(x0, x1 + 1):
				var dx =  x + 0.5 - cx
				var d2 =  dx * dx + dy2
				if d2 < in2 or d2 > out2:
					continue

				if d2 > r1_2 and d2 > (r1_c + lobe * spread_noise(x, y)) ** 2:
					continue
				if any_gone and gone[y * nu + x] != 0:
					continue
				if (x >> ts) != tx or (y >> ts) != ty:
					tx = x >> ts
					ty = y >> ts
					tile = tile_at(x, y, true)
					fx.mark_dirty(tile)
				var lx =  x - tile.ci0
				var ly =  y - tile.cj0
				if tile.pid_at(lx, ly) != 0:
					continue
				var i =  (ly + APRON) * tile.stride + lx + APRON
				var cur =  tile.height[i]
				if cur >= mm:

					if now - tile.wet[i] > 0.2:
						_touch(tile, lx, ly, i, x, y, now)
					continue
				_write(tile, lx, ly, i, x, y, mm, now)
				added += mm - cur
	return added * fx.cell_ml













func _write(tile: BloodTile, lx: int, ly: int, i: int, ci: int, cj: int, mm: float, now: float) -> void :
	tile.height[i] = mm
	tile.mask[i] = minf(mm / BloodTile.mask_mm, 1.0)
	tile.wet[i] = now
	tile.dirty_hm = true
	tile.dirty_w = true
	if lx < APRON or ly < APRON or lx >= tile.w - APRON or ly >= tile.h - APRON:
		if tile.near_count > 0:
			_mirror(tile, ci, cj, mm, now)
		if ci == 0 or cj == 0 or ci == nu - 1 or cj == nv - 1:
			_extend_edge(tile, ci, cj, mm, now)











func _touch(tile: BloodTile, lx: int, ly: int, i: int, ci: int, cj: int, now: float) -> void :
	tile.wet[i] = now
	tile.dirty_w = true
	_remask(tile, i)
	if lx < APRON or ly < APRON or lx >= tile.w - APRON or ly >= tile.h - APRON:
		if tile.near_count > 0:
			_mirror_wet(tile, ci, cj, now)
		if ci == 0 or cj == 0 or ci == nu - 1 or cj == nv - 1:
			_extend_wet(tile, ci, cj, now)




func add_check(ci: int, cj: int) -> void :
	var c =  Vector2i(ci, cj)
	if _check_set.has(c) or not on_face(ci, cj):
		return
	_check_set[c] = true
	checks.append(c)
	fx.mark_check(self)


func pop_check() -> Vector2i:
	var c: Vector2i = checks.pop_back()
	_check_set.erase(c)
	return c




func wet_k(s: float, t: float) -> float:
	if grid != null:
		return grid.wet_k(s, t)
	return smoothstep(0.015, 0.09, get_h(floori(s / cell), floori(t / cell)))





func _standing(x: int, y: int, keep_mm: float, cache: Array) -> float:
	if x < 0 or y < 0 or x >= nu or y >= nv:
		return 0.0
	var k =  (x >> ts) * 4096 + (y >> ts)
	if cache[0] != k:
		cache[0] = k
		cache[1] = tiles.get(Vector2i(x >> ts, y >> ts))
	var tile: BloodTile = cache[1]
	if tile == null:
		return 0.0
	var lx =  x - tile.ci0
	var ly =  y - tile.cj0
	if not tile.pid.is_empty() and tile.pid[ly * tile.w + lx] != 0:
		return 0.0
	var i =  (ly + APRON) * tile.stride + lx + APRON
	var hc =  tile.height[i]
	if hc <= keep_mm or fx.time - tile.wet[i] >= (BloodProps.DRY_T0 + BloodProps.DRY_T1 * hc) * 0.5:
		return 0.0
	return hc - keep_mm





func accumulation(ci: int, cj: int, r: int, keep_mm: float) -> Dictionary:
	if grid != null:
		return grid.accumulation(ci, cj, r, keep_mm, fx.time, fx.cell_ml, downhill())
	var down =  downhill()
	var across =  Vector2( - down.y, down.x)
	var ml =  0.0
	var cs =  Vector2.ZERO
	var lo_a =  INF
	var hi_a =  - INF
	var low =  Vector2.ZERO
	var low_d =  - INF
	var peak =  0.0
	var peak_cell =  Vector2i(ci, cj)
	var cache =  [-1, null]
	var r2 =  (r + 0.5) * (r + 0.5)
	for y in range(cj - r, cj + r + 1):
		for x in range(ci - r, ci + r + 1):
			if (x - ci) * (x - ci) + (y - cj) * (y - cj) > r2:
				continue
			var ex =  _standing(x, y, keep_mm, cache)
			if ex <= 0.0:
				continue
			var hc =  ex + keep_mm
			var p =  Vector2(x + 0.5, y + 0.5) * cell
			var m =  ex * fx.cell_ml
			ml += m
			cs += p * m
			var a =  p.dot(across)
			lo_a = minf(lo_a, a)
			hi_a = maxf(hi_a, a)
			var dd =  p.dot(down)
			if dd > low_d:
				low_d = dd
				low = p
			if hc > peak:
				peak = hc
				peak_cell = Vector2i(x, y)
	if ml <= 0.0:
		return {"ml": 0.0}
	return {"ml": ml, "centroid": cs / ml, "low": low, "width": maxf(hi_a - lo_a + cell, cell), 
		"peak": peak, "peak_cell": peak_cell}



func take(ci: int, cj: int, r: int, keep_mm: float) -> float:
	if grid != null:
		return grid.take(ci, cj, r, keep_mm, fx.time, fx.cell_ml)
	var got =  0.0
	var cache =  [-1, null]
	var r2 =  (r + 0.5) * (r + 0.5)
	for y in range(cj - r, cj + r + 1):
		for x in range(ci - r, ci + r + 1):

			if (x - ci) * (x - ci) + (y - cj) * (y - cj) > r2:
				continue
			var ex =  _standing(x, y, keep_mm, cache)
			if ex <= 0.0:
				continue
			got += ex
			set_h(x, y, keep_mm, -1.0)
	return got * fx.cell_ml
