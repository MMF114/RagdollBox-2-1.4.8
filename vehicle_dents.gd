class_name VehicleDents
extends RefCounted

const CELL =  0.2
const B0 =  2.2
const B1 =  24.0
const MAX_DEPTH =  0.6
const MAX_PUSH =  0.45
const RADIUS_BASE =  0.32
const RADIUS_PER_DEPTH =  1.3
const REBUILD_GAP =  0.1
const MIN_DEPTH =  0.008
const FLAT =  0.3
const WRINKLE_FREQ =  1.5
const WRINKLE =  0.45
const CRUMPLE =  0.6
const HOOD_Y =  1.06
const BUCKLE =  0.4
const SKIP =  ["Body", "SteeringWheel"]
const NOISE_COST =  2
const BUCKLE_BINS =  9
const BUCKLE_K =  0.45
const BUCKLE_MAX =  0.26
const BUCKLE_CREASE =  0.5
const BUCKLE_SWAY =  0.06
const BUCKLE_ROUND =  0.5
const BUCKLE_WRINKLE =  0.35
const BUCKLE_MIN =  0.05

var car: Vehicle
var dents: Array = []
var _parts: Array = []
var _fine =  false
var _prepared =  false
var warmed =  false
var _pending =  false
var _flushing =  false
var _since =  0.0
var last_add_ms =  0.0
var last_rebuild_ms =  0.0
var version =  0
var _noise =  FastNoiseLite.new()


func _init(v: Vehicle) -> void :
	car = v
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0
	_noise.seed = 1234


static func depth_for(dv: float) -> float:
	return clampf((dv - B0) / B1, 0.0, MAX_DEPTH)


func add(at_local: Vector3, dir_local: Vector3, depth: float, spread =  0.0) -> void :
	if depth < MIN_DEPTH or dir_local.length_squared() < 1e-08:
		return
	var t0 =  Time.get_ticks_usec()
	if not _fine:
		_go_fine()
	var radius =  maxf(RADIUS_BASE + depth * RADIUS_PER_DEPTH, spread * 0.5 + RADIUS_BASE)
	var d =  dir_local.normalized()
	dents.append([at_local, d, depth])
	for p in _parts:
		_dent_part(p, at_local, d, depth, radius)
	for p in _parts:
		if p.has("lid"):
			_buckle(p, at_local, d, depth, radius)
	_pending = true
	if car.damage != null and car.authority():
		car.damage.dent_doors(at_local, depth, radius, car.global_basis * d * depth * 8.0)
		car.damage.dent_wheels(at_local, depth, radius, car.global_basis * d * depth * 8.0)
		car.damage.dent_glass(at_local, d, depth, radius, FLAT)
		car.damage.dent_lamps(at_local, depth, radius, FLAT)
	last_add_ms = (Time.get_ticks_usec() - t0) / 1000.0


func process(dt: float) -> void :
	_since += dt
	if _pending and _since >= REBUILD_GAP:
		_since = 0.0
		_pending = false
		_flushing = true
		last_rebuild_ms = 0.0
	if not _flushing:
		return
	_flushing = false
	var t0 =  Time.get_ticks_usec()
	var built =  false
	for p in _parts:
		if not p.dirty:
			continue
		if built:
			_flushing = true
			break
		_rebuild(p)
		built = true
	if built:
		last_rebuild_ms = maxf(last_rebuild_ms, (Time.get_ticks_usec() - t0) / 1000.0)


func parts() -> Array:
	_prepare()
	return _parts


func _prepare() -> void :
	if _prepared:
		return
	_prepared = true
	var model =  car.model
	var fine =  model.get_node_or_null("Body_Fine") as MeshInstance3D
	if fine != null:
		_parts.append(_part(fine, model, model.get_node_or_null("Body") as MeshInstance3D))
	var lids =  car.def.lids()
	for d in car.def.doors() + lids + car.def.bumpers():
		var dn =  model.get_node_or_null(String(d["name"])) as MeshInstance3D
		var df =  model.get_node_or_null("%s/%s_Fine" % [d["name"], d["name"]]) as MeshInstance3D
		if dn != null and df != null:
			var p =  _part(df, model, dn)
			if d in lids:
				p["lid"] = _lid_info(d, p)
			_parts.append(p)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		var nm =  String(mi.name)
		if mi.mesh == null or nm in SKIP or nm.ends_with("_Fine") or nm.begins_with("Wheel_") or nm.begins_with("Door_"):
			continue
		if not nm.begins_with("Lamp_") and not nm.begins_with("Inside"):
			continue
		_parts.append(_part(mi, model, null))


func warm(budget: int) -> bool:
	_prepare()
	for p in _parts:
		for s in p.surfaces:
			if s.built:
				continue
			budget -= _build_step(s, budget)
			if budget <= 0:
				return false
	warmed = true
	return true


func _go_fine() -> void :
	_prepare()
	_fine = true
	for p in _parts:
		var mi =  p.mi as MeshInstance3D
		var coarse =  p.coarse as MeshInstance3D
		if not is_instance_valid(mi) or not (p.model as Node).is_ancestor_of(mi):
			continue
		var mesh =  ArrayMesh.new()
		var i =  0
		for s in p.surfaces:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.arrays)
			mesh.surface_set_material(i, s.mat)
			i += 1
		mi.mesh = mesh
		_relook(mi)
		if coarse != null:
			mi.visible = true
			if coarse.name == "Body":
				coarse.visible = false
			else:
				coarse.set_meta("coarse", coarse.mesh)
				coarse.mesh = null


func _rest_xf(mi: Node3D, model: Node3D) -> Transform3D:
	var xf =  Transform3D.IDENTITY
	var n: Node = mi
	while n != null and n != model:
		var t =  (n as Node3D).transform
		if n.get_parent() == model and (String(n.name).begins_with("Door_") or String(n.name).begins_with("Lid_")):
			t = Transform3D(Basis(), t.origin)
		xf = t * xf
		n = n.get_parent()
	return xf


func _part(mi: MeshInstance3D, model: Node3D, coarse: MeshInstance3D) -> Dictionary:
	var src =  mi.mesh
	var xf =  _rest_xf(mi, model)
	var surfaces: Array = []
	for i in src.get_surface_count():
		var arrays =  src.surface_get_arrays(i)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if arrays[Mesh.ARRAY_INDEX] == null:
			var idx =  PackedInt32Array()
			idx.resize(verts.size())
			for k in verts.size():
				idx[k] = k
			arrays[Mesh.ARRAY_INDEX] = idx
		var rest_m =  PackedVector3Array()
		rest_m.resize(verts.size())
		for k in verts.size():
			rest_m[k] = xf * verts[k]
		var off =  PackedVector3Array()
		off.resize(verts.size())
		surfaces.append({"arrays": arrays, "rest": verts.duplicate(), "rest_m": rest_m, "off": off, 
			"mat": src.surface_get_material(i), "grid": {}, "adj": [], "built": false, "gv": 0, "gt": 0, "gn": 0, "nq": PackedInt32Array(), 
			"crumple": PackedFloat32Array(), "wrinkle": PackedVector3Array()})
	return {"mi": mi, "surfaces": surfaces, "dirty": false, "model": model, "coarse": coarse, "aabb": src.get_aabb(), 
		"inv": xf.affine_inverse(), "src": src, "ver": 0}


func _lid_info(d: Dictionary, p: Dictionary) -> Dictionary:
	var hinge =  VehicleDef.v3(d["hinge"])
	var far =  0.0
	var w =  0.0
	for q in d["points"]:
		var v =  VehicleDef.v3(q)
		if absf(v.z) > absf(far):
			far = v.z
		w = maxf(w, absf(v.x))
	var e =  Vector3(0.0, 0.0, signf(far))
	var length =  absf(far)
	var ey =  0.0
	var n =  0
	for q in d["points"]:
		var v =  VehicleDef.v3(q)
		if v.dot(e) > 0.9 * length:
			ey += v.y
			n += 1
	ey /= maxf(n, 1)
	var bins =  PackedFloat32Array()
	bins.resize(BUCKLE_BINS)
	return {"e": e, "len": length, "hinge": hinge, "edge": hinge + e * length + Vector3(0.0, ey, 0.0), "w": w, 
		"bins": bins, "e_local": ((p.inv as Transform3D).basis * e).normalized()}


func _relook(mi: MeshInstance3D) -> void :
	for i in mi.mesh.get_surface_count():
		var kind =  VehicleLook.kind_of(mi.mesh, i)
		var m =  car.damage.wreck_material(mi, kind) if car.damage != null and car.damage.scorched and kind != "glass" else VehicleLook.material(kind, car.paint)
		mi.set_surface_override_material(i, m)
	if car.lamps.has(mi):
		car.relamp()


func _build_step(s: Dictionary, budget: int) -> int:
	var rest: PackedVector3Array = s.rest
	var idx: PackedInt32Array = s.arrays[Mesh.ARRAY_INDEX]
	var grid: Dictionary = s.grid
	var adj: Array = s.adj
	if adj.size() != rest.size():
		adj.resize(rest.size())
	var used =  0
	var gv: int = s.gv
	while gv < rest.size() and used < budget:
		var v =  rest[gv]
		var key =  Vector3i(floori(v.x / CELL), floori(v.y / CELL), floori(v.z / CELL))
		if grid.has(key):
			(grid[key] as Array).append(gv)
		else:
			grid[key] = [gv]
		gv += 1
		used += 1
	s.gv = gv
	var gt: int = s.gt
	while gt < idx.size() and used < budget:
		for k in 3:
			var vi =  idx[gt + k]
			if adj[vi] == null:
				adj[vi] = []
			(adj[vi] as Array).append(gt)
		gt += 3
		used += 1
	s.gt = gt
	var gn: int = s.gn
	if gn < rest.size() and used < budget:
		var rest_m: PackedVector3Array = s.rest_m
		var cr: PackedFloat32Array = s.crumple
		var wr: PackedVector3Array = s.wrinkle
		if cr.size() != rest.size():
			cr.resize(rest.size())
			wr.resize(rest.size())
		while gn < rest.size() and used < budget:
			var q =  rest_m[gn]
			cr[gn] = _noise.get_noise_3dv(q * WRINKLE_FREQ + Vector3(17.0, 3.0, 5.0))
			wr[gn] = _wrinkle(q)
			gn += 1
			used += NOISE_COST
		s.crumple = cr
		s.wrinkle = wr
	s.gn = gn
	s.built = gv >= rest.size() and gt >= idx.size() and gn >= rest.size()
	return used


func _wrinkle(q: Vector3) -> Vector3:
	var p =  q * WRINKLE_FREQ
	var w =  Vector3(_noise.get_noise_3dv(p), _noise.get_noise_3dv(p + Vector3(31.0, 7.0, 11.0)), 
		_noise.get_noise_3dv(p + Vector3(5.0, 23.0, 19.0))) * WRINKLE
	var hood =  smoothstep(HOOD_Y - 0.03, HOOD_Y + 0.03, q.y)
	if hood > 0.0:
		w.y += absf(_noise.get_noise_3dv(p * 1.7 + Vector3(13.0, 0.0, 3.0))) * BUCKLE * hood
	return w


func _dent_part(p: Dictionary, at_model: Vector3, dir_model: Vector3, depth: float, radius: float) -> void :
	var mi =  p.mi as MeshInstance3D
	if not is_instance_valid(mi) or not (p.model as Node).is_ancestor_of(mi):
		return
	var inv: Transform3D = p.inv
	var at =  inv * at_model
	var dir =  (inv.basis * dir_model).normalized()
	if not (p.aabb as AABB).grow(radius).has_point(at):
		return
	var k =  1.0
	if p.has("lid"):
		var el: Vector3 = p.lid.e_local
		var flat =  dir - el * dir.dot(el)
		k = flat.length()
		if k < BUCKLE_MIN:
			return
		dir = flat / k
	for s in p.surfaces:
		if not s.built:
			_build_step(s, 1 << 30)
		var verts: PackedVector3Array = s.arrays[Mesh.ARRAY_VERTEX]
		var rest: PackedVector3Array = s.rest
		var cr: PackedFloat32Array = s.crumple
		var wr: PackedVector3Array = s.wrinkle
		var off: PackedVector3Array = s.off
		var bk: PackedVector3Array = s.get("bk", PackedVector3Array())
		var has_bk =  bk.size() == rest.size()
		var lo =  Vector3i(floori((at.x - radius) / CELL), floori((at.y - radius) / CELL), floori((at.z - radius) / CELL))
		var hi =  Vector3i(floori((at.x + radius) / CELL), floori((at.y + radius) / CELL), floori((at.z + radius) / CELL))
		var moved =  PackedInt32Array()
		var grid: Dictionary = s.grid
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				for z in range(lo.z, hi.z + 1):
					var cell: Variant = grid.get(Vector3i(x, y, z))
					if cell == null:
						continue
					for vi in cell:
						var r0 =  rest[vi]
						var dist =  r0.distance_to(at)
						if dist >= radius:
							continue
						var r =  clampf((dist / radius - FLAT) / (1.0 - FLAT), 0.0, 1.0)
						var f =  0.5 * (1.0 + cos(PI * r))
						var want =  depth * k * f * (1.0 + CRUMPLE * cr[vi])
						var o =  off[vi]
						var along =  o.dot(dir)
						if want <= along:
							continue
						o = (o + dir * (want - along)).limit_length(MAX_PUSH)
						off[vi] = o
						if has_bk:
							verts[vi] = r0 + o + bk[vi] + wr[vi] * (o.length() + BUCKLE_WRINKLE * bk[vi].length())
						else:
							verts[vi] = r0 + o + wr[vi] * o.length()
						moved.append(vi)
		if moved.is_empty():
			continue
		s.off = off
		s.arrays[Mesh.ARRAY_VERTEX] = verts
		var nq: PackedInt32Array = s.nq
		nq.append_array(moved)
		s.nq = nq
		p.dirty = true


func _buckle(p: Dictionary, at_model: Vector3, dir_model: Vector3, depth: float, radius: float) -> void :
	var lid: Dictionary = p.lid
	var e: Vector3 = lid.e
	var comp =  - dir_model.dot(e)
	if comp < BUCKLE_MIN:
		return
	var bins: PackedFloat32Array = lid.bins
	var length: float = lid.len
	var changed =  false
	for b in BUCKLE_BINS:
		var x =  lerpf( - float(lid.w), float(lid.w), float(b) / float(BUCKLE_BINS - 1))
		var edge: Vector3 = lid.edge + Vector3(x, 0.0, 0.0)
		var r =  clampf((edge.distance_to(at_model) / radius - FLAT) / (1.0 - FLAT), 0.0, 1.0)
		if r >= 1.0:
			continue
		var c =  minf(depth * comp * 0.5 * (1.0 + cos(PI * r)), length * 0.6)
		if c > bins[b] + 0.0001:
			bins[b] = c
			changed = true
	if not changed:
		return
	lid.bins = bins
	_shape_lid(p)


func _shape_lid(p: Dictionary) -> void :
	var mi =  p.mi as MeshInstance3D
	if not is_instance_valid(mi) or not (p.model as Node).is_ancestor_of(mi):
		return
	var lid: Dictionary = p.lid
	var e: Vector3 = lid.e
	var hinge: Vector3 = lid.hinge
	var length: float = lid.len
	var to_part: Basis = (p.inv as Transform3D).basis
	for s in p.surfaces:
		if not s.built:
			_build_step(s, 1 << 30)
		var rest_m: PackedVector3Array = s.rest_m
		var rest: PackedVector3Array = s.rest
		var verts: PackedVector3Array = s.arrays[Mesh.ARRAY_VERTEX]
		var off: PackedVector3Array = s.off
		var wr: PackedVector3Array = s.wrinkle
		var bk: PackedVector3Array = s.get("bk", PackedVector3Array())
		if bk.size() != rest.size():
			bk.resize(rest.size())
		var moved =  PackedInt32Array()
		for vi in rest_m.size():
			var q =  rest_m[vi]
			var c =  _bin_at(lid, q.x)
			var nb =  Vector3.ZERO
			if c > 0.0001:
				var u =  clampf((q - hinge).dot(e), 0.0, length)
				var crease =  length * (BUCKLE_CREASE + BUCKLE_SWAY * _noise.get_noise_1d(q.x * 2.3 + 7.0))
				var fold =  _fold(u, length, crease, c)
				nb = to_part * (e * fold.x + Vector3.UP * fold.y)
			if nb.is_equal_approx(bk[vi]):
				continue
			bk[vi] = nb
			var o =  off[vi]
			verts[vi] = rest[vi] + o + nb + wr[vi] * (o.length() + BUCKLE_WRINKLE * nb.length())
			moved.append(vi)
		s.bk = bk
		if moved.is_empty():
			continue
		s.arrays[Mesh.ARRAY_VERTEX] = verts
		var nq: PackedInt32Array = s.nq
		nq.append_array(moved)
		s.nq = nq
		p.dirty = true


static func _bin_at(lid: Dictionary, x: float) -> float:
	var bins: PackedFloat32Array = lid.bins
	var w: float = lid.w
	var f =  clampf((x + w) / (2.0 * w), 0.0, 1.0) * float(BUCKLE_BINS - 1)
	var i =  mini(floori(f), BUCKLE_BINS - 2)
	return lerpf(bins[i], bins[i + 1], f - float(i))


static func _fold(u: float, length: float, a: float, c: float) -> Vector2:
	var b =  length - a
	var span =  length - c
	var px =  (a * a - b * b + span * span) / (2.0 * span)
	var h =  minf(sqrt(maxf(a * a - px * px, 0.0)) * BUCKLE_K, BUCKLE_MAX)
	var along: float
	var t: float
	if u <= a:
		t = u / a
		along = u * px / a
	else:
		t = (length - u) / b
		along = px + (u - a) / b * (span - px)
	return Vector2(along - u, h * lerpf(t, t * (2.0 - t), BUCKLE_ROUND))


func _renormal(s: Dictionary, moved: PackedInt32Array) -> void :
	var normals: PackedVector3Array = s.arrays[Mesh.ARRAY_NORMAL]
	if normals.is_empty():
		return
	var verts: PackedVector3Array = s.arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = s.arrays[Mesh.ARRAY_INDEX]
	var adj: Array = s.adj
	var seen =  PackedByteArray()
	seen.resize(verts.size())
	for vi in moved:
		var tris: Variant = adj[vi]
		if tris == null or seen[vi] != 0:
			continue
		seen[vi] = 1
		var n =  Vector3.ZERO
		for t in tris:
			var a =  verts[idx[t]]
			var b =  verts[idx[t + 1]]
			var c =  verts[idx[t + 2]]
			n += (c - a).cross(b - a)
		if n.length_squared() > 1e-12:
			n = n.normalized()
			normals[vi] = n if n.dot(normals[vi]) >= 0.0 else - n
	s.arrays[Mesh.ARRAY_NORMAL] = normals


func _rebuild(p: Dictionary) -> void :
	p.dirty = false
	p.ver = int(p.ver) + 1
	version += 1
	var box =  AABB()
	var first =  true
	var moved: Array = []
	for s in p.surfaces:
		var rest: PackedVector3Array = s.rest
		var flags =  PackedByteArray()
		flags.resize(rest.size())
		for vi in (s.nq as PackedInt32Array):
			flags[vi] = 1
			if first:
				box = AABB(rest[vi], Vector3.ZERO)
				first = false
			else:
				box = box.expand(rest[vi])
		moved.append(flags)
	p.box = box
	p.moved = moved
	var mi =  p.mi as MeshInstance3D
	var mesh =  mi.mesh as ArrayMesh
	mesh.clear_surfaces()
	var i =  0
	for s in p.surfaces:
		flush_normals(s)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.arrays)
		mesh.surface_set_material(i, s.mat)
		i += 1
	_relook(mi)


func flush_normals(s: Dictionary) -> void :
	var nq: PackedInt32Array = s.nq
	if nq.is_empty():
		return
	_renormal(s, nq)
	s.nq = PackedInt32Array()


func relook() -> void :
	for p in _parts:
		_relook(p.mi)
