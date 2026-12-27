class_name WaterBody
extends Node3D

const SURFACE_SHADER =  preload("res://resources/fx/shaders/water_surface.gdshader")
const LOW_SHADER =  preload("res://resources/fx/shaders/water_surface_low.gdshader")
const QUALITY_NAMES =  ["低", "中", "高"]
const BODY_SHADER =  preload("res://resources/fx/shaders/water_body.gdshader")
const WAVE_TEX =  preload("res://resources/fx/textures/water_waves.png")
const CAUSTICS =  0.8
const DEPTH_MIN =  0.15
const DEPTH_DEFAULT =  2.4
const SIZE_DEFAULT =  10.0
const RIPPLES =  32
const RIPPLE_LIFE =  3.5
const RIPPLE_MAX =  1.0
const RIPPLE_MERGE =  0.45
const RIPPLE_MERGE_T =  0.05
const FOAMS =  8
const FOAM_LIFE =  5.0
const DRIP_GAP =  0.05
const DRIP_R =  0.5
const CIRCLE_SEGS =  64
const BOWL_SEGS =  Vector2i(40, 20)
const EDGE_STEP =  0.75
const EDGE_POINTS =  800
const LAND_DIP =  0.95
const CLIMB_UNDER =  0.45
const DROP_MAX =  2.6
const DROP_COST =  0.6
const CLIMB_COST =  1.0
const HOP_COST =  6.0
const SHALLOW_COST =  1.5
const SHORE_FIRST =  0.04
const SHORE_STEP =  0.08
const SHORE_STAND =  0.34
const SHORE_REACH =  2.2
const SHORE_BACK =  0.45
const FACE_HEIGHTS: Array[float] = [-0.3, 0.12]
const LAND_SHAPES =  64
const LAND_GRID =  5
const LAND_WIDE =  32
const LAND_FACES =  30000

var is_round =  false
var size =  Vector2(SIZE_DEFAULT, SIZE_DEFAULT)
var depth =  DEPTH_DEFAULT
var deep =  Color("#0b3644")
var shallow =  Color("#2f93a4")
var opacity =  1.0
var caustics =  true

var surface_mat: ShaderMaterial
var quality =  -1
var body_mat: ShaderMaterial
var _ripples =  PackedVector4Array()
var _foams =  PackedVector4Array()
var _clock =  0.0
var _live_until =  0.0
var _ripples_dirty =  false
var _foams_dirty =  false
var _drip_p =  Vector3.INF
var _drip_t =  -1.0
var blood: WaterBlood
var _exits: Array = []
var _land: Array[Vector3] = []
var _scanned =  false
var _land_scanned =  false
static var _cap: CapsuleShape3D
static var _ray: PhysicsRayQueryParameters3D


static func from_map(d: Dictionary) -> WaterBody:
	var w =  WaterBody.new()
	w.name = "Water"
	w.is_round = str(d.get("shape", "rect")) == "round"
	w.position = MapBuilder.vec3_of(d.get("position"), Vector3.ZERO)
	var sx =  absf(MapBuilder.num_of(d.get("sizeX"), SIZE_DEFAULT))
	var sz =  sx if w.is_round else absf(MapBuilder.num_of(d.get("sizeZ"), SIZE_DEFAULT))
	w.size = Vector2(sx, sz)
	var dp =  MapBuilder.num_of(d.get("depth"), DEPTH_DEFAULT)
	w.depth = maxf(DEPTH_MIN, dp if dp != 0.0 else DEPTH_DEFAULT)
	w.deep = MapBuilder.color_of(d.get("deep"), w.deep)
	w.shallow = MapBuilder.color_of(d.get("shallow"), w.shallow)
	w.opacity = clampf(MapBuilder.num_of(d.get("opacity"), 1.0), 0.0, 1.0)
	w.caustics = MapBuilder.flag(d.get("caustics"), true)
	return w


func _init() -> void :
	_ripples.resize(RIPPLES)
	_foams.resize(FOAMS)


func _ready() -> void :
	_build()
	set_process(false)
	WaterBuoyancy.ensure(self)
	WaterStir.ensure(self)
	WaterView.ensure(self)
	WaterSim.ensure(self)


func _enter_tree() -> void :
	if not Waters.bodies.has(self):
		Waters.bodies.append(self)


func _exit_tree() -> void :
	Waters.bodies.erase(self)


func surface_y() -> float:
	return global_position.y


func half() -> Vector2:
	return size * 0.5


func covers(p: Vector3, margin: float = 0.0) -> bool:
	var o =  global_position
	var h =  half() + Vector2(margin, margin)
	if h.x <= 0.0 or h.y <= 0.0:
		return false
	if is_round:
		return Vector2((p.x - o.x) / h.x, (p.z - o.z) / h.y).length_squared() <= 1.0
	return absf(p.x - o.x) <= h.x and absf(p.z - o.z) <= h.y


func floor_at(p: Vector3) -> float:
	var o =  global_position
	if not covers(p):
		return INF
	return o.y - depth


func contains(p: Vector3) -> bool:
	return p.y <= surface_y() and p.y >= floor_at(p)


func box() -> AABB:
	var h =  half()
	return AABB(global_position - Vector3(h.x, depth, h.y), Vector3(size.x, depth, size.y))


func ray_span(from: Vector3, dir: Vector3, max_d: float) -> Vector2:
	var o =  global_position
	var lo =  o.y - depth - Waters.BOTTOM_SLACK
	var hi =  o.y
	var t0 =  0.0
	var t1 =  max_d
	if absf(dir.y) < 1e-06:
		if from.y < lo or from.y > hi:
			return Vector2(-1.0, -1.0)
	else:
		var a =  (lo - from.y) / dir.y
		var b =  (hi - from.y) / dir.y
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	var h =  half()
	if is_round:
		var px =  (from.x - o.x) / maxf(h.x, 0.001)
		var pz =  (from.z - o.z) / maxf(h.y, 0.001)
		var dx =  dir.x / maxf(h.x, 0.001)
		var dz =  dir.z / maxf(h.y, 0.001)
		var qa =  dx * dx + dz * dz
		var qb =  2.0 * (px * dx + pz * dz)
		var qc =  px * px + pz * pz - 1.0
		if qa < 1e-09:
			if qc > 0.0:
				return Vector2(-1.0, -1.0)
		else:
			var disc =  qb * qb - 4.0 * qa * qc
			if disc < 0.0:
				return Vector2(-1.0, -1.0)
			var sq =  sqrt(disc)
			t0 = maxf(t0, ( - qb - sq) / (2.0 * qa))
			t1 = minf(t1, ( - qb + sq) / (2.0 * qa))
	else:
		for ax in [0, 2]:
			var oo: float = o.x if ax == 0 else o.z
			var hh: float = h.x if ax == 0 else h.y
			var f: float = from.x if ax == 0 else from.z
			var d: float = dir.x if ax == 0 else dir.z
			if absf(d) < 1e-09:
				if f < oo - hh or f > oo + hh:
					return Vector2(-1.0, -1.0)
				continue
			var a =  (oo - hh - f) / d
			var b =  (oo + hh - f) / d
			t0 = maxf(t0, minf(a, b))
			t1 = minf(t1, maxf(a, b))
	if t1 <= t0:
		return Vector2(-1.0, -1.0)
	return Vector2(t0, t1)


func exits() -> Array:
	_scan_edges()
	return _exits


func land() -> Array[Vector3]:
	_scan_land()
	return _land


static func solid_hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID], inside: bool = false) -> Dictionary:
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.collision_mask = 1
	_ray.from = from
	_ray.to = to
	_ray.exclude = exclude
	_ray.hit_from_inside = inside
	for i in Waters.COLUMN_TRIES:
		var hit =  space.intersect_ray(_ray)
		if hit.is_empty() or not (hit.collider is PhysicsBody3D) or hit.collider is StaticBody3D:
			return hit
		var skip =  _ray.exclude
		skip.append(hit.rid)
		_ray.exclude = skip
	return {}


static func fits(space: PhysicsDirectSpaceState3D, stand: Vector3, exclude: Array[RID]) -> bool:
	if _cap == null:
		_cap = CapsuleShape3D.new()
		_cap.radius = 0.3
		_cap.height = 1.7
	var sq =  PhysicsShapeQueryParameters3D.new()
	sq.shape = _cap
	sq.transform = Transform3D(Basis.IDENTITY, stand + Vector3.UP * 0.9)
	sq.collision_mask = 1
	sq.exclude = exclude
	for r in space.intersect_shape(sq, 4):
		var c: Object = r.get("collider")
		if not (c is PhysicsBody3D) or c is StaticBody3D:
			return false
	return true


static func shore(space: PhysicsDirectSpaceState3D, own: WaterBody, face: Vector3, out: Vector3, exclude: Array[RID]) -> Dictionary:
	var top =  own.surface_y()
	var lid =  top + PlayerSwim.EXIT_LIP + 0.35
	var high =  - INF
	var lip =  Vector3.INF
	var s =  SHORE_FIRST
	while s <= SHORE_REACH:
		var at =  face + out * s
		var hit =  solid_hit(space, Vector3(at.x, lid, at.z), Vector3(at.x, top - DROP_MAX, at.z), exclude, true)
		if hit.is_empty():
			var other =  Waters.body_at(Vector3(at.x, top - 0.1, at.z), 0.3)
			if other == null or other == own or lip == Vector3.INF or other.surface_y() < top - 1.0:
				return {}
			return {"goal": face - out * SHORE_BACK, "lip": Vector3(lip.x, high, lip.z), "stand": Vector3(at.x, other.surface_y() - 0.6, at.z), 
				"cost": (high - top) * CLIMB_COST + HOP_COST, "into": other, "out": out}
		var y: float = (hit.position as Vector3).y
		if y > top + PlayerSwim.EXIT_LIP:
			return {}
		var flat =  (hit.normal as Vector3).y >= 0.7
		if lip == Vector3.INF:
			if y < top - LAND_DIP:
				return {}
			if y < top - 0.05 and flat:
				return {"goal": Vector3(at.x, top, at.z), "lip": Vector3.INF, "stand": Vector3.INF, "cost": SHALLOW_COST, "into": null, "out": out}
			lip = Vector3(at.x, y, at.z)
		high = maxf(high, y)
		if s >= SHORE_STAND and flat and y >= high - DROP_MAX:
			var stand =  Vector3(at.x, y, at.z)
			var wet =  Waters.body_at(stand + Vector3.UP * 0.05)
			if wet == own:
				return {}
			if fits(space, stand, exclude):
				var into: WaterBody = wet if wet != null and wet.surface_y() - y >= PlayerSwim.ENTER else null
				return {"goal": face - out * SHORE_BACK, "lip": Vector3(lip.x, high, lip.z), "stand": stand, 
					"cost": (high - top) * CLIMB_COST + (high - y) * DROP_COST + (HOP_COST if into != null else 0.0), "into": into, "out": out}
		s += SHORE_STEP
	return {}


static func face_hit(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float, exclude: Array[RID]) -> Dictionary:
	var best =  {}
	var best_d =  INF
	for hy: float in FACE_HEIGHTS:
		var a =  from + Vector3.UP * hy
		var hit =  solid_hit(space, a, a + dir * reach, exclude)
		if hit.is_empty():
			continue
		var d =  a.distance_to(hit.position)
		if d < best_d:
			best_d = d
			best = hit
	return best


func _scan_edges() -> void :
	if _scanned or not is_inside_tree():
		return
	_scanned = true
	var space =  get_world_3d().direct_space_state
	var o =  global_position
	var h =  half()
	var top =  surface_y()
	var none: Array[RID] = []
	var pts: Array = []
	var around =  TAU * maxf(h.x, h.y) if is_round else 4.0 * (h.x + h.y)
	var step =  maxf(EDGE_STEP, around / EDGE_POINTS)
	if is_round:
		var n =  maxi(12, int(around / step))
		for i in n:
			var a =  TAU * float(i) / float(n)
			var dir =  Vector3(cos(a), 0.0, sin(a))
			pts.append([o + Vector3(cos(a) * (h.x - 0.5), 0.0, sin(a) * (h.y - 0.5)), dir])
	else:
		for ax: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var along =  Vector3(absf(ax.z), 0.0, absf(ax.x))
			var reach =  h.x if absf(ax.x) > 0.5 else h.y
			var span =  h.y if absf(ax.x) > 0.5 else h.x
			var n =  maxi(1, int(span * 2.0 / step))
			for i in n:
				var s =  - span + (float(i) + 0.5) * span * 2.0 / float(n)
				pts.append([o + ax * (reach - 0.5) + along * s, ax])
	for e in pts:
		var inner: Vector3 = e[0]
		var dir: Vector3 = e[1]
		inner.y = top
		var hit =  face_hit(space, inner, dir, 2.0, none)
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		var out =  - Vector3(n.x, 0.0, n.z).normalized() if Vector2(n.x, n.z).length() > 0.5 else dir
		var spot =  shore(space, self, hit.position, out, none)
		if not spot.is_empty():
			_exits.append(spot)


func _scan_land() -> void :
	if _land_scanned or not is_inside_tree():
		return
	_land_scanned = true
	var space =  get_world_3d().direct_space_state
	var o =  global_position
	var top =  surface_y()
	var lo =  top - LAND_DIP
	var hi =  top + PlayerSwim.EXIT_LIP
	var band =  BoxShape3D.new()
	band.size = Vector3(size.x, hi - lo, size.y)
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = band
	q.transform = Transform3D(Basis.IDENTITY, Vector3(o.x, (lo + hi) * 0.5, o.z))
	q.collision_mask = 1
	var none: Array[RID] = []
	var wide =  false
	for r in space.intersect_shape(q, LAND_SHAPES):
		var c: Object = r.get("collider")
		if c == null or (c is PhysicsBody3D and not (c is StaticBody3D)):
			continue
		var area =  _shape_box(c, int(r.get("shape", 0)))
		if area.size == Vector3.ZERO:
			wide = true
			continue
		_sample_land(space, area, LAND_GRID, top, none)
	if wide:
		_sample_land(space, box(), LAND_WIDE, top, none)


func _sample_land(space: PhysicsDirectSpaceState3D, area: AABB, most: int, top: float, none: Array[RID]) -> void :
	var o =  global_position
	var h =  half()
	var x0 =  maxf(area.position.x, o.x - h.x)
	var x1 =  minf(area.end.x, o.x + h.x)
	var z0 =  maxf(area.position.z, o.z - h.y)
	var z1 =  minf(area.end.z, o.z + h.y)
	if x1 < x0 or z1 < z0:
		return
	var nx =  clampi(int((x1 - x0) / EDGE_STEP) + 1, 1, most)
	var nz =  clampi(int((z1 - z0) / EDGE_STEP) + 1, 1, most)
	for i in nx:
		for j in nz:
			var c =  Vector3(x0 + (x1 - x0) * (float(i) + 0.5) / nx, top, z0 + (z1 - z0) * (float(j) + 0.5) / nz)
			if not covers(c):
				continue
			var hit =  solid_hit(space, Vector3(c.x, top + PlayerSwim.EXIT_LIP + 0.3, c.z), Vector3(c.x, top - LAND_DIP, c.z), none, true)
			if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
				continue
			_land.append(Vector3(c.x, (hit.position as Vector3).y, c.z))


static func _shape_box(c: Object, idx: int) -> AABB:
	var co =  c as CollisionObject3D
	if co == null:
		return AABB()
	var owner_id =  co.shape_find_owner(idx)
	var shape: Shape3D = null
	for k in co.shape_owner_get_shape_count(owner_id):
		if co.shape_owner_get_shape_index(owner_id, k) == idx:
			shape = co.shape_owner_get_shape(owner_id, k)
	var local =  AABB()
	if shape is BoxShape3D:
		var s =  (shape as BoxShape3D).size
		local = AABB( - s * 0.5, s)
	elif shape is CylinderShape3D:
		var cy =  shape as CylinderShape3D
		local = AABB(Vector3( - cy.radius, - cy.height * 0.5, - cy.radius), Vector3(cy.radius * 2.0, cy.height, cy.radius * 2.0))
	elif shape is CapsuleShape3D:
		var ca =  shape as CapsuleShape3D
		local = AABB(Vector3( - ca.radius, - ca.height * 0.5, - ca.radius), Vector3(ca.radius * 2.0, ca.height, ca.radius * 2.0))
	elif shape is SphereShape3D:
		var r =  (shape as SphereShape3D).radius
		local = AABB( - Vector3.ONE * r, Vector3.ONE * r * 2.0)
	elif shape is ConvexPolygonShape3D or shape is ConcavePolygonShape3D:
		var pts =  (shape as ConvexPolygonShape3D).points if shape is ConvexPolygonShape3D else (shape as ConcavePolygonShape3D).get_faces()
		if pts.is_empty() or pts.size() > LAND_FACES:
			return AABB()
		local = AABB(pts[0], Vector3.ZERO)
		for v in pts:
			local = local.expand(v)
	else:
		return AABB()
	return co.global_transform * co.shape_owner_get_transform(owner_id) * local


func blood_add(pos: Vector3, ml: float, burst: bool, vel =  Vector3.ZERO) -> void :
	if Net.dedicated or WaterBlood.level() == 0:
		return
	if blood == null:
		blood = WaterBlood.new(self)
	blood.add(pos, ml, burst, vel)
	set_process(true)


func ripple(p: Vector3, strength: float, delay: float = 0.0) -> void :
	if strength <= 0.0:
		return
	var o =  global_position
	var x =  p.x - o.x
	var z =  p.z - o.z
	var birth =  _clock + delay
	var s =  minf(strength, RIPPLE_MAX)
	var slot =  -1
	var least =  INF
	for i in RIPPLES:
		var r =  _ripples[i]
		if r.w > 0.0 and absf(r.z - birth) < RIPPLE_MERGE_T and (r.x - x) * (r.x - x) + (r.y - z) * (r.y - z) < RIPPLE_MERGE * RIPPLE_MERGE:
			var sum =  r.w + s
			_ripples[i] = Vector4((r.x * r.w + x * s) / sum, (r.y * r.w + z * s) / sum, minf(r.z, birth), minf(maxf(r.w, s) + 0.3 * minf(r.w, s), RIPPLE_MAX))
			slot = -2
			break
		var age =  _clock - r.z
		var left =  0.0
		if r.w > 0.0 and age <= RIPPLE_LIFE:
			left = r.w if age < 0.0 else r.w * (1.0 - age / RIPPLE_LIFE) * (1.0 - age / RIPPLE_LIFE)
		if left < least:
			least = left
			slot = i
	if slot >= 0:
		_ripples[slot] = Vector4(x, z, birth, s)
	_live_until = maxf(_live_until, birth + RIPPLE_LIFE)
	_ripples_dirty = true
	set_process(true)


func drip(p: Vector3, strength: float) -> void :
	if _clock - _drip_t < DRIP_GAP and p.distance_squared_to(_drip_p) < DRIP_R * DRIP_R:
		return
	_drip_t = _clock
	_drip_p = p
	ripple(p, strength)


func foam(p: Vector3, strength: float) -> void :
	var o =  global_position
	var x =  p.x - o.x
	var z =  p.z - o.z
	var s =  minf(strength, 2.0)
	var slot =  -1
	var least =  INF
	for i in FOAMS:
		var f =  _foams[i]
		if f.w > 0.0 and _clock - f.z < RIPPLE_MERGE_T * 2.0 and (f.x - x) * (f.x - x) + (f.y - z) * (f.y - z) < RIPPLE_MERGE * RIPPLE_MERGE:
			var sum =  f.w + s
			_foams[i] = Vector4((f.x * f.w + x * s) / sum, (f.y * f.w + z * s) / sum, f.z, minf(maxf(f.w, s) + 0.3 * minf(f.w, s), 2.0))
			slot = -2
			break
		var age =  _clock - f.z
		var left =  f.w * exp( - age * 0.7) if f.w > 0.0 and age <= FOAM_LIFE else 0.0
		if left < least:
			least = left
			slot = i
	if slot >= 0:
		_foams[slot] = Vector4(x, z, _clock, s)
	_live_until = maxf(_live_until, _clock + FOAM_LIFE)
	_foams_dirty = true
	set_process(true)


func _process(dt: float) -> void :
	_clock += dt
	if surface_mat != null:
		surface_mat.set_shader_parameter("clock", _clock)
		if _ripples_dirty:
			surface_mat.set_shader_parameter("ripples", _ripples)
		if _foams_dirty:
			surface_mat.set_shader_parameter("foams", _foams)
	_ripples_dirty = false
	_foams_dirty = false
	var bleeding =  blood != null and blood.active() and WaterBlood.level() > 0
	if bleeding:
		blood.tick(dt)
		if surface_mat != null:
			blood.push(surface_mat)
	elif blood != null:
		if surface_mat != null:
			WaterBlood.push_none(surface_mat)
		blood = null
	if _clock > _live_until and not bleeding:
		set_process(false)


func _build() -> void :
	surface_mat = ShaderMaterial.new()
	surface_mat.shader = SURFACE_SHADER
	body_mat = ShaderMaterial.new()
	body_mat.shader = BODY_SHADER
	for m: ShaderMaterial in [surface_mat, body_mat]:
		m.set_shader_parameter("deep_color", deep)
		m.set_shader_parameter("shallow_color", shallow)
		m.set_shader_parameter("max_depth", depth)
		m.set_shader_parameter("opacity", opacity)
	apply_quality(GameSettings.water_quality)
	body_mat.set_shader_parameter("surface_y", global_position.y)

	var top =  MeshInstance3D.new()
	top.name = "Surface"
	top.mesh = _circle() if is_round else _rect()
	top.material_override = surface_mat
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(top)
	var side =  MeshInstance3D.new()
	side.name = "Body"
	side.mesh = _bowl() if is_round else _tub()
	side.material_override = body_mat
	side.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(side)


func blood_level_changed() -> void :
	if surface_mat != null:
		surface_mat.set_shader_parameter("blood_wisps", WaterBlood.wisps() if quality > 0 else 0.0)
	if blood != null:
		set_process(true)


func apply_quality(q: int) -> void :
	if surface_mat == null or q == quality:
		return
	quality = q
	surface_mat.shader = LOW_SHADER if q <= 0 else SURFACE_SHADER
	surface_mat.set_shader_parameter("deep_color", deep)
	surface_mat.set_shader_parameter("shallow_color", shallow)
	surface_mat.set_shader_parameter("max_depth", depth)
	surface_mat.set_shader_parameter("opacity", opacity)
	surface_mat.set_shader_parameter("quality", 3 if q >= 2 and not OS.has_feature("mobile") else 2)
	surface_mat.set_shader_parameter("wave_tex", WAVE_TEX)
	surface_mat.set_shader_parameter("caustics", CAUSTICS if caustics and q > 0 else 0.0)
	surface_mat.set_shader_parameter("ripples", _ripples)
	surface_mat.set_shader_parameter("foams", _foams)
	surface_mat.set_shader_parameter("clock", _clock)
	surface_mat.set_shader_parameter("blood_wisps", WaterBlood.wisps() if q > 0 else 0.0)
	if DisplayServer.get_name() != "headless":
		surface_mat.set_shader_parameter("blood_noise", WaterBlood.noise_tex())
	if blood != null:
		blood.push(surface_mat, true)
	var sim =  WaterSim.of(self)
	if sim != null:
		sim.apply_to(self)


func _rect() -> ArrayMesh:
	var h =  half()
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var a =  Vector3( - h.x, 0.0, - h.y)
	var b =  Vector3(h.x, 0.0, - h.y)
	var c =  Vector3(h.x, 0.0, h.y)
	var d =  Vector3( - h.x, 0.0, h.y)
	_quad(st, d, c, b, a, Vector3.UP)
	return st.commit()


func _circle() -> ArrayMesh:
	var h =  half()
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(CIRCLE_SEGS):
		var a0 =  TAU * float(i) / float(CIRCLE_SEGS)
		var a1 =  TAU * float(i + 1) / float(CIRCLE_SEGS)
		var p0 =  Vector3(cos(a0) * h.x, 0.0, sin(a0) * h.y)
		var p1 =  Vector3(cos(a1) * h.x, 0.0, sin(a1) * h.y)
		_tri(st, Vector3.ZERO, p1, p0, Vector3.UP)
	return st.commit()


func _tub() -> ArrayMesh:
	var h =  half()
	var y0 =  - depth
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c =  [Vector3( - h.x, 0, - h.y), Vector3(h.x, 0, - h.y), Vector3(h.x, 0, h.y), Vector3( - h.x, 0, h.y)]
	for i in range(4):
		var p: Vector3 = c[i]
		var q: Vector3 = c[(i + 1) % 4]
		var n =  Vector3(q.z - p.z, 0.0, p.x - q.x).normalized()
		_quad(st, p, q, q + Vector3(0, y0, 0), p + Vector3(0, y0, 0), n)
	_quad(st, Vector3( - h.x, y0, - h.y), Vector3(h.x, y0, - h.y), Vector3(h.x, y0, h.y), Vector3( - h.x, y0, h.y), Vector3.DOWN)
	return st.commit()


func _bowl() -> ArrayMesh:
	var h =  half()
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows =  BOWL_SEGS.y
	var cols =  BOWL_SEGS.x
	for j in range(rows):
		var t0 =  PI * 0.5 * float(j) / float(rows)
		var t1 =  PI * 0.5 * float(j + 1) / float(rows)
		for i in range(cols):
			var a0 =  TAU * float(i) / float(cols)
			var a1 =  TAU * float(i + 1) / float(cols)
			var p00 =  _bowl_point(t0, a0, h)
			var p01 =  _bowl_point(t0, a1, h)
			var p10 =  _bowl_point(t1, a0, h)
			var p11 =  _bowl_point(t1, a1, h)
			_tri(st, p00, p01, p11, _bowl_normal(p00 + p01 + p11, h))
			if j < rows - 1:
				_tri(st, p00, p11, p10, _bowl_normal(p00 + p11 + p10, h))
	return st.commit()


func _bowl_point(t: float, a: float, h: Vector2) -> Vector3:
	return Vector3(cos(t) * cos(a) * h.x, - sin(t) * depth, cos(t) * sin(a) * h.y)


func _bowl_normal(sum: Vector3, h: Vector2) -> Vector3:
	var p =  sum / 3.0
	return Vector3(p.x / (h.x * h.x), p.y / (depth * depth), p.z / (h.y * h.y)).normalized()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void :
	_tri(st, a, b, c, n)
	_tri(st, a, c, d, n)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void :
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t =  b
		b = c
		c = t
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)
