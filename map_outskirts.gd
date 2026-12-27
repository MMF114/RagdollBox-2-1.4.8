class_name MapOutskirts
extends Node3D

const WALL_LAYER =  1 << 19
const WALL_THICK =  40.0
const WATCH_MARGIN =  4.0
const WALL_LOW =  -250.0
const WALL_HIGH =  1500.0
const REACH =  800.0
const FIRST_STEP =  3.0
const STEP_GROW =  1.16
const STEP_MAX =  64.0
const INNER_STEP =  16.0
const SKIRT =  0.6
const SINK =  0.015
const SKIRT_SINK =  0.06
const FLAT =  14.0
const RISE =  170.0
const ROLL =  6.0
const ROLL_FAR =  3.0
const HILL_WAVE =  190.0
const ROAD_FLAT =  3.0
const ROAD_BLEND =  12.0
const ROAD_LIFT =  0.03
const ROAD_BOX =  0.3
const MIN_GAP =  0.25
const TREE_NEAR =  12.0
const TREE_FAR =  420.0
const TREE_KINDS =  ["tree_broadleaf", "tree_birch", "tree_spruce", "tree_bush"]
const CLUSTER =  6
const BACKDROP_OVERLAP =  0.85
const PLAIN =  4200.0
const PLAIN_GROW =  1.35
const REACH_PER_FOG =  1.6
const REACH_MIN =  300.0
const FOG_FLAT_FROM =  0.55
const FOG_FLAT_TO =  1.1
const FOG_TREES =  1.15
const TINT_FROM =  6.0
const TINT_FULL =  40.0
const TINT_WAVE =  70.0
const TINT_DARK =  0.8
const TINT_DRY =  Color(1.12, 1.04, 0.78)

static var rect =  Rect2()
static var _live: Array[MapOutskirts] = []

var walls =  Rect2()
var _watch: Area3D
var inner =  Rect2()
var ground_y =  0.0
var reach =  REACH
var roll =  ROLL
var roads: Array[Dictionary] = []
var fog_end =  INF
var _noise =  FastNoiseLite.new()
var _tint =  FastNoiseLite.new()


static func build(parent: Node3D, data: Dictionary, style: Dictionary, fog: float = INF) -> MapOutskirts:
	var w =  rect_of(data.get("walls"))
	if w.size.x <= 0.0 or w.size.y <= 0.0:
		return null
	var o =  MapOutskirts.new()
	o.name = "Outskirts"
	o.walls = w
	var i =  rect_of(data.get("inner"))
	o.inner = i if i.size.x > 0.0 and i.size.y > 0.0 else w
	o.ground_y = MapBuilder.num_of(data.get("y"), 0.0)
	o.reach = clampf(MapBuilder.num_of(data.get("reach"), REACH), 50.0, 3000.0)
	o.roll = clampf(MapBuilder.num_of(data.get("roll"), ROLL), 0.0, 60.0)
	o.fog_end = fog
	if fog < INF:
		o.reach = minf(o.reach, maxf(fog * REACH_PER_FOG, REACH_MIN))
	o._noise.seed = int(MapBuilder.num_of(data.get("seed"), 1.0))
	o._noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	o._noise.fractal_octaves = 4
	o._noise.frequency = 1.0 / HILL_WAVE
	o._tint.seed = o._noise.seed + 101
	o._tint.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	o._tint.fractal_octaves = 3
	o._tint.frequency = 1.0 / TINT_WAVE
	if data.get("roads") is Array:
		for r in data.roads:
			if r is Dictionary:
				o.roads.append(r)
	parent.add_child(o)
	o._build(data, style)
	return o


static func rect_of(v: Variant) -> Rect2:
	if not (v is Array) or (v as Array).size() < 4:
		return Rect2()
	var x0 =  MapBuilder.num_of(v[0], 0.0)
	var z0 =  MapBuilder.num_of(v[1], 0.0)
	var x1 =  MapBuilder.num_of(v[2], 0.0)
	var z1 =  MapBuilder.num_of(v[3], 0.0)
	return Rect2(minf(x0, x1), minf(z0, z1), absf(x1 - x0), absf(z1 - z0))


static func active() -> bool:
	return not _live.is_empty()


static func inside(p: Vector3) -> bool:
	return not _live.is_empty() and rect.has_point(Vector2(p.x, p.z))


static func mask(p: Vector3, m: int) -> int:
	return (m | WALL_LAYER) if inside(p) else (m & ~ WALL_LAYER)


func _enter_tree() -> void :
	if not _live.has(self):
		_live.append(self)
	rect = walls


func _exit_tree() -> void :
	_live.erase(self)
	rect = _live.back().walls if not _live.is_empty() else Rect2()


func _build(data: Dictionary, style: Dictionary) -> void :
	_build_walls()
	var tex =  str(data.get("ground", ""))
	var look: Dictionary = {}
	if tex != "field":
		look = {"tex": tex} if MapTextures.NAMES.has(tex) else {"color": data.get("color", "#6f7a4a")}
	var tile =  maxf(MapBuilder.num_of(data.get("tile"), 2.0), 0.05)
	_build_ground(look, tile)
	_build_roads()
	if DisplayServer.get_name() == "headless":
		return
	if data.get("trees") is Dictionary:
		_build_trees(data.trees, style)
	if data.get("backdrop") is Dictionary:
		var edge =  minf(inner.size.x, inner.size.y) * 0.5 + reach
		MapBackdrop.create(self, data.backdrop, walls.get_center(), ground_y, edge * BACKDROP_OVERLAP)


func _build_walls() -> void :
	var body =  StaticBody3D.new()
	body.name = "AirWalls"
	body.collision_layer = WALL_LAYER
	body.collision_mask = 0
	var h =  WALL_HIGH - WALL_LOW
	var y =  (WALL_HIGH + WALL_LOW) * 0.5
	var c =  walls.get_center()
	var t =  WALL_THICK
	for s in [
		[Vector3(walls.position.x - t * 0.5, y, c.y), Vector3(t, h, walls.size.y + t * 2.0)], 
		[Vector3(walls.end.x + t * 0.5, y, c.y), Vector3(t, h, walls.size.y + t * 2.0)], 
		[Vector3(c.x, y, walls.position.y - t * 0.5), Vector3(walls.size.x, h, t)], 
		[Vector3(c.x, y, walls.end.y + t * 0.5), Vector3(walls.size.x, h, t)], 
	]:
		var box =  BoxShape3D.new()
		box.size = s[1]
		var cs =  CollisionShape3D.new()
		cs.shape = box
		cs.position = s[0]
		body.add_child(cs)
	add_child(body)
	_watch = Area3D.new()
	_watch.name = "WallWatch"
	_watch.collision_layer = 0
	_watch.collision_mask = 2147483647 & ~ WALL_LAYER
	_watch.monitorable = false
	var m =  WATCH_MARGIN
	for s in [
		[Vector3(walls.position.x - t * 0.5 + m * 0.5, y, c.y), Vector3(t + m, h, walls.size.y + t * 2.0)], 
		[Vector3(walls.end.x + t * 0.5 - m * 0.5, y, c.y), Vector3(t + m, h, walls.size.y + t * 2.0)], 
		[Vector3(c.x, y, walls.position.y - t * 0.5 + m * 0.5), Vector3(walls.size.x, h, t + m)], 
		[Vector3(c.x, y, walls.end.y + t * 0.5 - m * 0.5), Vector3(walls.size.x, h, t + m)], 
	]:
		var box =  BoxShape3D.new()
		box.size = s[1]
		var cs =  CollisionShape3D.new()
		cs.shape = box
		cs.position = s[0]
		_watch.add_child(cs)
	add_child(_watch)
	set_physics_process(true)


func _physics_process(_dt: float) -> void :
	if _watch == null or not _watch.has_overlapping_bodies():
		return
	var keep =  walls.grow(WALL_THICK * 0.5)
	for b in _watch.get_overlapping_bodies():
		var rb =  b as RigidBody3D
		if rb == null or rb is Vehicle or rb.collision_mask == 0:
			continue
		var p =  rb.global_position
		var want =  (rb.collision_mask | WALL_LAYER) if keep.has_point(Vector2(p.x, p.z)) else (rb.collision_mask & ~ WALL_LAYER)
		if want != rb.collision_mask:
			rb.collision_mask = want


func _lines(lo: float, hi: float, extra: PackedFloat32Array) -> PackedFloat32Array:
	var out: Array[float] = [lo, lo + SKIRT, hi - SKIRT, hi]
	var span =  hi - lo - SKIRT * 2.0
	var n =  maxi(1, ceili(span / INNER_STEP))
	for k in range(1, n):
		out.append(lo + SKIRT + span * k / n)
	var o =  0.0
	var step =  FIRST_STEP
	while o < reach:
		o = minf(o + step, reach)
		out.append(lo - o)
		out.append(hi + o)
		step = minf(step * STEP_GROW, STEP_MAX)
	while o < PLAIN:
		step *= PLAIN_GROW
		o = minf(o + step, PLAIN)
		out.append(lo - o)
		out.append(hi + o)
	for e in extra:
		if e > lo - reach and e < hi + reach:
			out.append(e)
	out.sort()
	var clean =  PackedFloat32Array()
	for v in out:
		if clean.is_empty() or v - clean[clean.size() - 1] > MIN_GAP:
			clean.append(v)
	return clean


func _road_lines(axis: String) -> PackedFloat32Array:
	var out =  PackedFloat32Array()
	for r in roads:
		var hw =  MapBuilder.num_of(r.get("width"), 8.0) * 0.5
		var at =  MapBuilder.num_of(r.get("at"), 0.0)
		if str(r.get("axis", "x")) == axis:
			for k in [hw, hw + ROAD_FLAT, hw + ROAD_BLEND]:
				out.append(at - k)
				out.append(at + k)
		else:
			out.append(MapBuilder.num_of(r.get("from"), 0.0))
			out.append(MapBuilder.num_of(r.get("to"), 0.0))
	return out


func outside(x: float, z: float) -> float:
	var dx =  maxf(maxf(inner.position.x - x, x - inner.end.x), 0.0)
	var dz =  maxf(maxf(inner.position.y - z, z - inner.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


func _hill(x: float, z: float) -> float:
	var d =  outside(x, z)
	if d <= 0.0:
		return 0.0
	var k =  smoothstep(FLAT, FLAT + RISE, d)
	if k <= 0.0:
		return 0.0
	var far =  smoothstep(RISE, reach, d)
	var n =  _noise.get_noise_2d(x, z)
	var seen =  1.0 - smoothstep(fog_end * FOG_FLAT_FROM, fog_end * FOG_FLAT_TO, d)
	return roll * (1.0 + ROLL_FAR * far) * k * seen * clampf(0.55 + 0.8 * n, 0.0, 1.5)


func _road_at(x: float, z: float) -> Array:
	for r in roads:
		var along =  str(r.get("axis", "x")) == "x"
		var a =  x if along else z
		var across =  z if along else x
		var f =  MapBuilder.num_of(r.get("from"), 0.0)
		var t =  MapBuilder.num_of(r.get("to"), 0.0)
		if a < minf(f, t) or a > maxf(f, t):
			continue
		var at =  MapBuilder.num_of(r.get("at"), 0.0)
		var hw =  MapBuilder.num_of(r.get("width"), 8.0) * 0.5
		var off =  absf(across - at)
		if off >= hw + ROAD_BLEND:
			continue
		var centre =  _hill(x, at) if along else _hill(at, z)
		return [centre, 1.0 - smoothstep(hw + ROAD_FLAT, hw + ROAD_BLEND, off)]
	return []


func height(x: float, z: float) -> float:
	var h =  _hill(x, z)
	var r =  _road_at(x, z)
	if not r.is_empty():
		h = lerpf(h, float(r[0]), float(r[1]))
	return ground_y - SINK + h


func _vertex_y(x: float, z: float) -> float:
	var in_x =  x > inner.position.x + 0.001 and x < inner.end.x - 0.001
	var in_z =  z > inner.position.y + 0.001 and z < inner.end.y - 0.001
	if in_x and in_z:
		return ground_y - SKIRT_SINK
	return height(x, z)


func _build_ground(look: Dictionary, tile: float) -> void :
	var xs =  _lines(inner.position.x, inner.end.x, _road_lines("z"))
	var zs =  _lines(inner.position.y, inner.end.y, _road_lines("x"))
	var nx =  xs.size()
	var nz =  zs.size()
	var verts =  PackedVector3Array()
	verts.resize(nx * nz)
	for j in nz:
		for i in nx:
			verts[j * nx + i] = Vector3(xs[i], _vertex_y(xs[i], zs[j]), zs[j])
	var keep_lo =  Vector2(inner.position.x + SKIRT, inner.position.y + SKIRT)
	var keep_hi =  Vector2(inner.end.x - SKIRT, inner.end.y - SKIRT)
	var indices =  PackedInt32Array()
	var faces =  PackedVector3Array()
	var normals =  PackedVector3Array()
	normals.resize(verts.size())
	for j in nz - 1:
		for i in nx - 1:
			var cx =  (xs[i] + xs[i + 1]) * 0.5
			var cz =  (zs[j] + zs[j + 1]) * 0.5
			if cx > keep_lo.x and cx < keep_hi.x and cz > keep_lo.y and cz < keep_hi.y:
				continue
			var a =  j * nx + i
			var b =  a + 1
			var c =  a + nx
			var d =  c + 1
			for tri in [[a, b, d], [a, d, c]]:
				indices.append_array(tri)
				var n =  (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
				for k in tri:
					normals[k] += n
			var outer =  cx < inner.position.x or cx > inner.end.x or cz < inner.position.y or cz > inner.end.y
			if outer and outside(cx, cz) <= reach:
				faces.append_array([verts[a], verts[b], verts[d], verts[a], verts[d], verts[c]])
	var body =  StaticBody3D.new()
	body.name = "Ground"
	var obj =  look.duplicate()
	body.physics_material_override = PhysMat.physics(PhysMat.for_object(obj))
	PhysMat.tag(body, PhysMat.for_object(obj))
	body.set_meta("surface", MapTextures.surface_of(obj))
	body.set_meta("tex", str(obj.get("tex", "")))
	if MapTextures.ground_of(obj) != "":
		body.set_meta("ground", MapTextures.ground_of(obj))
	var shape =  ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var cs =  CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	if DisplayServer.get_name() == "headless":
		return
	var uvs =  PackedVector2Array()
	uvs.resize(verts.size())
	var colors =  PackedColorArray()
	colors.resize(verts.size())
	for k in verts.size():
		normals[k] = normals[k].normalized() if normals[k].length_squared() > 0.0 else Vector3.UP
		uvs[k] = Vector2(verts[k].x, verts[k].z) / tile
		colors[k] = _tint_at(verts[k].x, verts[k].z)
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat: Material = GrassField.ground_material()
	if not look.is_empty():
		var tinted =  (MapTextures.for_object(look, {}).material as StandardMaterial3D).duplicate() as StandardMaterial3D
		tinted.vertex_color_use_as_albedo = true
		mat = tinted
	mesh.surface_set_material(0, mat)
	var mi =  MeshInstance3D.new()
	mi.name = "GroundMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _tint_at(x: float, z: float) -> Color:
	var k =  smoothstep(TINT_FROM, TINT_FULL, outside(x, z))
	if k <= 0.0:
		return Color.WHITE
	var a =  _tint.get_noise_2d(x, z)
	var b =  _tint.get_noise_2d(x * 3.1 + 517.0, z * 3.1 - 211.0)
	var shade =  lerpf(1.0, lerpf(TINT_DARK, 1.06, clampf(0.5 + a * 0.9, 0.0, 1.0)), k)
	var dry =  clampf(b * 1.4, 0.0, 1.0) * k
	var c =  Color(shade, shade, shade).lerp(Color(shade * TINT_DRY.r, shade * TINT_DRY.g, shade * TINT_DRY.b), dry)
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))


func _build_roads() -> void :
	var xs =  _lines(inner.position.x, inner.end.x, _road_lines("z"))
	var zs =  _lines(inner.position.y, inner.end.y, _road_lines("x"))
	for r in roads:
		var along =  str(r.get("axis", "x")) == "x"
		var f =  MapBuilder.num_of(r.get("from"), 0.0)
		var t =  MapBuilder.num_of(r.get("to"), 0.0)
		var lo =  minf(f, t)
		var hi =  maxf(f, t)
		var at =  MapBuilder.num_of(r.get("at"), 0.0)
		var w =  MapBuilder.num_of(r.get("width"), 8.0)
		var stops =  PackedFloat32Array([lo, hi])
		for v in (xs if along else zs):
			if v > lo and v < hi:
				stops.append(v)
		stops.sort()
		var tex =  str(r.get("tex", "road"))
		_road_box(along, lo, hi, at, w, tex)
		if DisplayServer.get_name() == "headless":
			continue
		var verts =  PackedVector3Array()
		var uvs =  PackedVector2Array()
		var normals =  PackedVector3Array()
		var indices =  PackedInt32Array()
		for k in stops.size():
			var a =  stops[k]
			var p =  Vector2(a, at) if along else Vector2(at, a)
			var y =  height(p.x, p.y) + SINK + ROAD_LIFT
			if outside(p.x, p.y) <= 0.0:
				y = ground_y + ROAD_LIFT
			var side =  Vector3(0.0, 0.0, w * 0.5) if along else Vector3(w * 0.5, 0.0, 0.0)
			var mid =  Vector3(p.x, y, p.y)
			verts.append(mid - side)
			verts.append(mid + side)
			var v =  (a - lo) / w
			uvs.append(Vector2(0.0, v))
			uvs.append(Vector2(1.0, v))
			normals.append(Vector3.UP)
			normals.append(Vector3.UP)
			if k > 0:
				var b =  (k - 1) * 2
				if along:
					indices.append_array([b, b + 3, b + 1, b, b + 2, b + 3])
				else:
					indices.append_array([b, b + 1, b + 3, b, b + 3, b + 2])
		var arrays =  []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh =  ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var st =  SurfaceTool.new()
		st.create_from(mesh, 0)
		st.generate_normals()
		st.generate_tangents()
		mesh = st.commit()
		mesh.surface_set_material(0, MapTextures.for_object({"tex": tex}, {}).material)
		var mi =  MeshInstance3D.new()
		mi.name = "Road"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _road_box(along: bool, lo: float, hi: float, at: float, w: float, tex: String) -> void :
	var a =  maxf(lo, walls.position.x if along else walls.position.y)
	var b =  minf(hi, walls.end.x if along else walls.end.y)
	if b <= a:
		return
	var body =  StaticBody3D.new()
	body.name = "RoadBox"
	body.set_meta("surface", MapTextures.surface_of({"tex": tex}))
	body.set_meta("tex", tex)
	body.physics_material_override = PhysMat.physics(PhysMat.for_object({"tex": tex}))
	PhysMat.tag(body, PhysMat.for_object({"tex": tex}))
	var box =  BoxShape3D.new()
	box.size = Vector3(b - a, ROAD_BOX, w) if along else Vector3(w, ROAD_BOX, b - a)
	var cs =  CollisionShape3D.new()
	cs.shape = box
	body.add_child(cs)
	var mid =  (a + b) * 0.5
	var top =  ground_y + ROAD_LIFT
	body.position = Vector3(mid, top - ROAD_BOX * 0.5, at) if along else Vector3(at, top - ROAD_BOX * 0.5, mid)
	add_child(body)


func _build_trees(d: Dictionary, style: Dictionary) -> void :
	var count =  clampi(int(MapBuilder.num_of(d.get("count"), 0.0)), 0, 600)
	if count <= 0:
		return
	var kinds: Array = d.kinds if d.get("kinds") is Array and not (d.kinds as Array).is_empty() else TREE_KINDS
	var near =  MapBuilder.num_of(d.get("near"), TREE_NEAR)
	var far =  minf(minf(MapBuilder.num_of(d.get("far"), TREE_FAR), reach - 20.0), fog_end * FOG_TREES)
	var rng =  RandomNumberGenerator.new()
	rng.seed = int(MapBuilder.num_of(d.get("seed"), 7.0))
	var list: Array = []
	var guard =  0
	while list.size() < count and guard < count * 40:
		guard += 1
		var c =  Vector2(rng.randf_range(inner.position.x - far, inner.end.x + far), 
			rng.randf_range(inner.position.y - far, inner.end.y + far))
		var dc =  outside(c.x, c.y)
		if dc < near or dc > far:
			continue
		var main_kind =  str(kinds[rng.randi() % kinds.size()])
		var spread =  rng.randf_range(6.0, 22.0)
		var n =  rng.randi_range(2, CLUSTER * 2 - 2)
		for k in n:
			if list.size() >= count:
				break
			var p =  c + Vector2(rng.randfn(0.0, spread), rng.randfn(0.0, spread))
			var dp =  outside(p.x, p.y)
			if dp < near or dp > far or _on_road(p):
				continue
			var kind =  main_kind if rng.randf() < 0.75 else str(kinds[rng.randi() % kinds.size()])
			var yaw =  rng.randf() * TAU
			var xf =  Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, height(p.x, p.y) - 0.05, p.y))
			list.append({"id": kind, "d": {"s": rng.randf_range(0.8, 1.15), "solid": false}, "xf": xf})
	var field =  TreeField.create(self, list, style)
	if field != null:
		field.far_shadows = false
		field._apply_settings()


func _on_road(p: Vector2) -> bool:
	for r in roads:
		var along =  str(r.get("axis", "x")) == "x"
		var a =  p.x if along else p.y
		var across =  p.y if along else p.x
		var f =  MapBuilder.num_of(r.get("from"), 0.0)
		var t =  MapBuilder.num_of(r.get("to"), 0.0)
		if a < minf(f, t) - 6.0 or a > maxf(f, t) + 6.0:
			continue
		if absf(across - MapBuilder.num_of(r.get("at"), 0.0)) < MapBuilder.num_of(r.get("width"), 8.0) * 0.5 + 5.0:
			return true
	return false
