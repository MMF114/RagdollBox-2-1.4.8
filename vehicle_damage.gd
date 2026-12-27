class_name VehicleDamage
extends RefCounted

const WINDSHIELD =  "Glass_Front"
const CRACK_SHADER =  "res://resources/fx/shaders/car_glass.gdshader"
const LAMINATED_CRACK =  Vector2(0.2, 0.32)
const TEMPERED_CRACK =  Vector2(0.32, 0.48)
const LAMINATED_HOLE =  0.05
const TEMPERED_HOLE =  0.11
const CRASH_SIZE =  0.6
const CRASH_CRACK =  Vector2(0.7, 1.1)
const SMASH_CRACK =  1.6
const CRACK_REACH =  0.3
const CRASH_INSET =  0.3
const SHARD_RIGID =  0.0003
const SHARD_RIGID_MAX =  28
const SHARD_LIFE =  7.0
const SHARD_THICK =  0.005
const SHARD_DENSITY =  2500.0
const SHARD_SPEED =  Vector2(0.4, 1.8)
const CHIP_AREA =  0.00012
const CHIPS_MAX =  6
const CHIPS_DROP =  90
const CHUNKS_HIT =  4
const CHUNKS_SMASH =  10
const CHUNK_SOLO =  0.3
const SMASH_TOWARD =  0.25
const BODIES_PER_FRAME =  12
const SMASH_PER_FRAME =  2
const SHARDS_PER_M2 =  100.0
const SHARDS =  Vector2i(20, 70)
const SHARD_SIZE =  Vector2(0.004, 0.009)
const SHARD_SHAPE =  Vector3(1.0, 0.6, 0.8)
const GLASS_KEEP =  0.85
const PANEL_KEEP =  0.6
const SEAT_KEEP =  0.8
const MIN_IMPULSE =  2.0
const STOPS =  ["nose"]
const ENGINE_ZONE =  ["nose", "radiator"]
const ENGINE_PER_POWER =  0.035
const ENGINE_IMPACT_DV =  4.0
const ENGINE_PER_DV =  0.035
const ENGINE_REAR_K =  0.3
const SMOKE_WHITE =  0.6
const SMOKE_BLACK =  0.3
const WEAK_POWER =  0.6
const BURN_TIME =  18.0
const WRECK_BURN =  25.0
const DEFLATE_TIME =  1.5
const GLASS_CRACK_DV =  7.0
const GLASS_BREAK_DV =  12.0
const GLASS_FACING =  0.3
const GLASS_BLAST =  0.25
const TIRE_BLAST =  0.55
const ENGINE_BLAST =  0.025
const BLAST_DENT =  0.006
const DOOR_DETACH_DEPTH =  0.3
const DOOR_BLAST =  0.6
const DOOR_MASS =  28.0
const DOOR_REACH =  0.55
const LOOSE_PARTS_MAX =  16
const BUMPER_MASS =  10.0
const SOLID_MASS =  40.0
const DOOR_TEAR_SPEED =  3.0
const DOOR_TEAR_OPEN =  0.25
const DOOR_TEAR_KEEP =  0.6
const DOOR_LOOK_TICKS =  3.0
const SCRAPE_MIN =  3.0
const DOOR_SCRAPE =  5.0
const BUMPER_SCRAPE =  3.0
const PART_HIT_DV =  3.0
const DOOR_HIT_SPAN =  6.0
const BUMPER_HIT_SPAN =  5.0
const WHEEL_DENT_DEPTH =  0.35
const GLASS_DENT_BREAK =  0.08
const LAMP_DENT_BREAK =  0.05
const LAMP_REACH =  0.12
const LAMP_SHARDS =  14
const GLASS_DENT_SHATTER =  0.2
const SENSE_MARGIN =  1.0
const SPIN_REACH =  3.0
const BUMP_MIN_MASS =  0.05
const BUMP_EDGE =  0.05
const BUMP_INSET =  0.05
const WHEEL_BLAST =  0.85
const WHEEL_SPIN =  25.0
const EXPLOSION =  "res://resources/explosions/car.tres"
const ROUND_RANGE =  80.0
const FX_EVERY =  0.12
const FX_LAYERS =  2.0
const WRECK_SHADER =  "res://resources/fx/shaders/car_wreck.gdshader"
const COOL_TIME =  40.0
const SMOLDER_MIN =  0.25
const HEAT_EVERY =  0.25
const SPREAD_AT_BLAST =  0.8
const SPREAD_CURVE =  1.5
const WRECK_LOOK =  {"reach": 6.0, "rust_amount": 0.8, "ash_amount": 1.0, "soot_amount": 0.85, "scorch_amount": 0.8, 
	"ember_amount": 0.8, "ember_energy": 4.0, "ember_cover": 0.55, "crack_width": 0.08}
const WRECK_KINDS =  {
	"paint": {"base_rough": 0.4, "base_metal": 0.05, "base_coat": 0.55}, 
	"chrome": {"base_rough": 0.22, "base_metal": 0.85, "kind_temper": 1.0}, 
	"rim": {"base_rough": 0.35, "base_metal": 0.6, "kind_temper": 0.5}, 
	"mirror": {"base_rough": 0.04, "base_metal": 1.0, "kind_temper": 1.0}, 
	"fabric": {"base_rough": 0.95, "kind_char": 1.0}, 
	"rubber": {"base_rough": 0.95, "kind_char": 1.0}, 
	"lamp_front": {"base_rough": 0.2, "kind_char": 0.6}, 
	"lamp_rear": {"base_rough": 0.2, "kind_char": 0.6}, 
	"trim": {"base_rough": 0.75}, 
}

static var _crack_sh: Shader
static var _shards: Array = []
static var _body_frame =  -1
static var _body_used =  0
static var _smash_count =  0
static var _smash_at =  -1
static var _loose_parts: Array = []
static var _wreck_sh: Shader

var car: Vehicle
var engine =  1.0
var glass =  {}
var burn_t =  -1.0
var wreck_t =  0.0
var exploded =  false
var lamps_out =  0
var doors_off =  {}
var parts_off =  {}
var _wear =  {}
var _hp =  {}
var _part_of =  {}
var _ahead_q: PhysicsShapeQueryParameters3D
var _fx_t =  0.0
var _engine_at =  Vector3.ZERO
var _wreck_mats =  {}
var scorched =  false
var _heat =  1.0
var _burn =  0.0
var _look_t =  0.0
var _sensor: Area3D
var _near =  {}
var _boxes =  {}
var _cool =  {}


func _init(v: Vehicle) -> void :
	car = v
	for g in v.def.glass():
		_add_glass(String(g["name"]))
	for d in v.def.doors():
		for g in d["glass"]:
			_add_glass(String(g["name"]))
	var n =  0
	for h in v.def.hulls():
		if String(h["name"]) == "nose":
			for p in h["points"]:
				_engine_at += VehicleDef.v3(p)
				n += 1
	if n > 0:
		_engine_at /= n
	_engine_at.y += 0.35
	for d in v.def.doors():
		_part_of[String(d["name"])] = String(d["name"])
		for g in d["glass"]:
			_part_of[String(g["name"])] = String(d["name"])
	for b in v.def.bumpers():
		_part_of[String(b["name"])] = String(b["name"])


func _add_glass(n: String) -> void :
	var node =  car.model.find_child(n, true, false) as MeshInstance3D
	glass[n] = {"state": 0, "hits": 0, "node": node, "pane": null, "mat": null, "src_mat": null}


func power_k() -> float:
	if exploded or engine <= 0.0:
		return 0.0
	return WEAK_POWER if engine < SMOKE_BLACK else 1.0


func engine_point() -> Vector3:
	return car.global_transform * _engine_at


func round_hit(pos: Vector3, dir: Vector3, impulse: float) -> void :
	_lamp_shot(pos, dir)
	var shape =  car.shape_at(pos, dir)
	var power =  impulse / FPWeapon.RIFLE_IMPULSE
	var keep =  PANEL_KEEP
	if shape.begins_with("Glass_"):
		keep = GLASS_KEEP if glass_hit(shape, pos, dir, power) else 1.0
	elif shape in ENGINE_ZONE:
		hurt_engine(ENGINE_PER_POWER * power)
	elif shape.begins_with("seat_"):
		keep = SEAT_KEEP
	if shape in STOPS:
		return
	_continue(pos, dir, impulse * keep)


func _continue(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if impulse < MIN_IMPULSE:
		return
	var from =  pos + dir * 0.03
	var q =  PhysicsRayQueryParameters3D.create(from, from + dir * ROUND_RANGE)
	var ex: Array[RID] = []
	for w in car.wheels:
		if w.hitbox != null:
			ex.append(w.hitbox.get_rid())
	q.exclude = ex
	var hit =  car.get_world_3d().direct_space_state.intersect_ray(q)
	WeaponFX.of(car).fire_round(from, dir, hit, 900.0, 0.0, impulse, impulse / FPWeapon.RIFLE_IMPULSE, ROUND_RANGE)


func glass_hit(n: String, pos: Vector3, dir: Vector3, power =  1.0) -> bool:
	var g: Dictionary = glass.get(n, {})
	if g.is_empty() or int(g.state) == 2:
		return false
	var r =  LAMINATED_CRACK if _laminated(n) else TEMPERED_CRACK
	var hit =  crack(n, pos, dir, lerpf(r.x, r.y, clampf(power, 0.0, 1.0)))
	if hit:
		g.hits = int(g.hits) + 1
	return hit


static func _laminated(n: String) -> bool:
	return n == WINDSHIELD


func pane(n: String) -> GlassPane:
	var g: Dictionary = glass.get(n, {})
	if g.is_empty() or g.node == null:
		return null
	if g.pane == null:
		g.pane = GlassPane.new(g.node as MeshInstance3D, _laminated(n))
		g.src_mat = (g.node as MeshInstance3D).get_active_material(0)
	return g.pane as GlassPane


func crack(n: String, pos: Vector3, dir: Vector3, size =  -1.0, quiet =  false) -> bool:
	var g: Dictionary = glass.get(n, {})
	if g.is_empty() or int(g.state) == 2 or g.node == null:
		return false
	var gp =  pane(n)
	if gp == null or not gp.ok():
		return false
	if size < 0.0:
		size = LAMINATED_CRACK.x
	var node =  g.node as MeshInstance3D
	var inv =  node.global_transform.affine_inverse()
	var on: Variant = gp.project(inv * pos, inv.basis * dir, CRACK_REACH / _scale_of(node))
	if on == null:
		return false
	var q2 =  gp.to2d(on as Vector3)
	var qx =  roundi(q2.x * NetWriter.POS_SCALE)
	var qy =  roundi(q2.y * NetWriter.POS_SCALE)
	var q =  Vector2(qx / NetWriter.POS_SCALE, qy / NetWriter.POS_SCALE)
	if gp.piece_at(q) < 0:
		return false
	size = clampi(roundi(size * 100.0), 0, 255) / 100.0
	var rot =  float(randi() % 65536) / 65536.0 * TAU
	NetVehicles.cracked(car, n, q, dir, size, rot)
	_break_at(n, q, dir, size, rot, quiet)
	return true


func net_crack(n: String, q: Vector2, dir: Vector3, size: float, rot: float, quiet: bool) -> void :
	_break_at(n, q, dir, size, rot, quiet)


func _break_at(n: String, q: Vector2, dir: Vector3, size: float, rot: float, quiet: bool) -> void :
	var g: Dictionary = glass.get(n, {})
	if g.is_empty() or int(g.state) == 2 or g.node == null:
		return
	var gp =  pane(n)
	if gp == null or not gp.ok():
		return
	var node =  g.node as MeshInstance3D
	var sc =  _scale_of(node)
	var seed_value =  roundi(fposmod(rot, TAU) / TAU * 65536.0) & 65535
	var hole =  0.0 if size >= CRASH_SIZE else size * (LAMINATED_HOLE if gp.laminated else TEMPERED_HOLE)
	var fallen =  gp.hit(q, size * 0.5 / sc, hole / sc, seed_value)
	g.state = 1
	_glass_look(g)
	if not quiet:
		Sfx.play_at(car, "veh_glass_crack", -4.0 if fallen.is_empty() else -1.0, "hit")
		if not gp.chunks.is_empty() and not gp.broken:
			Sfx.play_at(car, "veh_glass_shatter", -7.0, "hit")
		_drop(g, fallen, dir)
		_fall(g, gp.chunks, dir, CHUNKS_HIT)
	if gp.broken:
		shatter(n, dir.normalized() * 2.0, quiet, q)


func _glass_look(g: Dictionary) -> void :
	var node =  g.node as MeshInstance3D
	var gp =  g.pane as GlassPane
	if g.mat == null:
		var m =  ShaderMaterial.new()
		if _crack_sh == null:
			_crack_sh = load(CRACK_SHADER) as Shader
		m.shader = _crack_sh
		var base =  g.src_mat as BaseMaterial3D
		if base != null:
			m.set_shader_parameter("albedo", base.albedo_color)
			m.set_shader_parameter("metallic", base.metallic)
			m.set_shader_parameter("roughness", base.roughness)
			m.set_shader_parameter("specular", base.metallic_specular)
		g.mat = m
		node.material_override = m
	var mesh =  gp.build_mesh()
	if mesh.get_surface_count() > 0 and g.src_mat != null:
		mesh.surface_set_material(0, g.src_mat)
	node.mesh = mesh


static func _scale_of(node: Node3D) -> float:
	var s =  node.global_basis.get_scale()
	return maxf((s.x + s.y + s.z) / 3.0, 0.0001)


func _drop(g: Dictionary, fallen: Array, dir: Vector3) -> void :
	if fallen.is_empty():
		return
	var gp =  g.pane as GlassPane
	var groups: Array = []
	for pc in fallen:
		groups.append([pc])
	_fall(g, groups, dir, 0 if gp == null or not gp.laminated else SHARD_RIGID_MAX)


func _fall(g: Dictionary, groups: Array, dir: Vector3, cap: int) -> void :
	if groups.is_empty():
		return
	var node =  g.node as MeshInstance3D
	var sc =  _scale_of(node)
	var push =  dir.normalized() if dir.length_squared() > 1e-08 else Vector3.DOWN
	var sized: Array = []
	for grp in groups:
		var a =  0.0
		for pc in grp:
			a += (pc as GlassPane.Piece).area
		sized.append([a * sc * sc, grp])
	sized.sort_custom( func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	var bodies =  0
	var loose: Array = []
	var frame =  Engine.get_physics_frames()
	if frame != _body_frame:
		_body_frame = frame
		_body_used = 0
	for e in sized:
		if bodies < cap and _body_used < BODIES_PER_FRAME and float(e[0]) >= SHARD_RIGID and car.get_parent() != null:
			_chunk(g, e[1] as Array, push)
			bodies += 1
			_body_used += 1
		else:
			loose.append_array(e[1] as Array)
	_bits(g, loose, push)


func _bits(g: Dictionary, list: Array, push: Vector3) -> void :
	var ex =  ExplosionFX.of(car)
	if list.is_empty() or ex == null or ex.debris == null:
		return
	var node =  g.node as MeshInstance3D
	var xf =  node.global_transform
	var sc =  _scale_of(node)
	var chips =  0
	for each in list:
		var pc =  each as GlassPane.Piece
		if pc.pos.size() < 3 or chips >= CHIPS_DROP:
			continue
		var area =  pc.area * sc * sc
		var count =  mini(clampi(ceili(area / CHIP_AREA), 1, CHIPS_MAX), CHIPS_DROP - chips)
		chips += count
		var size =  clampf(sqrt(area / count), SHARD_SIZE.x, SHARD_SIZE.y * 1.4)
		for i in count:
			var t =  (randi() % (pc.pos.size() / 3)) * 3
			var b =  Vector2(randf(), randf())
			if b.x + b.y > 1.0:
				b = Vector2.ONE - b
			var p =  xf * (pc.pos[t] + (pc.pos[t + 1] - pc.pos[t]) * b.x + (pc.pos[t + 2] - pc.pos[t]) * b.y)
			var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(SHARD_SHAPE * size)
			var v =  car.velocity() + push * randf_range(SHARD_SPEED.x, SHARD_SPEED.y) + FXParticles.unit() * randf_range(0.2, 1.0)
			FXParticles.emit(ex.debris, Transform3D(basis, p), v, Color(0.75, 0.86, 0.92, 1.0), 
				Color(randf_range(1.5, 3.0), 0.0, randf(), 0.0), FXParticles.EMIT)


func _chunk(g: Dictionary, list: Array, push: Vector3) -> void :
	var node =  g.node as MeshInstance3D
	var gp =  g.pane as GlassPane
	var xf =  node.global_transform
	var sc =  _scale_of(node)
	var c =  Vector3.ZERO
	var nv =  0
	var area =  0.0
	var flat =  PackedVector2Array()
	for each in list:
		var pc =  each as GlassPane.Piece
		for v in pc.pos:
			c += v
		nv += pc.pos.size()
		area += pc.area
		flat.append_array(pc.poly)
	if nv < 3:
		return
	c /= nv
	var pos =  PackedVector3Array()
	var nrm =  PackedVector3Array()
	var col =  PackedColorArray()
	var uv =  PackedVector2Array()
	var uv2 =  PackedVector2Array()
	for each in list:
		var pc =  each as GlassPane.Piece
		for v in pc.pos:
			pos.append((v - c) * sc)
		nrm.append_array(pc.nrm)
		col.append_array(pc.col)
		uv.append_array(pc.uv)
		uv2.append_array(pc.uv2)
	var up =  gp.az.normalized() * SHARD_THICK * 0.5
	var hull =  PackedVector3Array()
	for h in Geometry2D.convex_hull(flat):
		var lv =  ((gp._map(h)[0] as Vector3) - c) * sc
		hull.append(lv + up)
		hull.append(lv - up)
	var arr =  []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var rb =  RigidBody3D.new()
	rb.name = "GlassShard"
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = maxf(area * sc * sc * SHARD_THICK * SHARD_DENSITY, 0.004)
	rb.set_meta("surface", "glass")
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = g.mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mi)
	var cs =  CollisionShape3D.new()
	var shape =  ConvexPolygonShape3D.new()
	shape.points = hull
	cs.shape = shape
	rb.add_child(cs)
	rb.add_collision_exception_with(car)
	car.get_parent().add_child(rb)
	rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * c)
	rb.linear_velocity = car.velocity() + push * randf_range(SHARD_SPEED.x, SHARD_SPEED.y) + FXParticles.unit() * 0.3
	rb.angular_velocity = FXParticles.unit() * randf_range(2.0, 9.0) / maxf(1.0, sqrt(area * sc * sc) * 8.0)
	_shards.append(rb)
	while _shards.size() > SHARD_RIGID_MAX:
		var old: Variant = _shards.pop_front()
		if old != null and is_instance_valid(old):
			(old as Node).queue_free()
	var tree =  rb.get_tree()
	tree.create_timer(CHUNK_SOLO).timeout.connect(VehicleDamage._shard_solo.bind(rb.get_instance_id(), car.get_instance_id()))
	tree.create_timer(SHARD_LIFE).timeout.connect(VehicleDamage._shard_expire.bind(rb.get_instance_id()))


static func _shard_solo(id: int, host_id: int) -> void :
	var rb =  instance_from_id(id) as RigidBody3D
	var host =  instance_from_id(host_id) as PhysicsBody3D
	if rb != null and host != null:
		rb.remove_collision_exception_with(host)


static func _shard_expire(id: int) -> void :
	var rb =  instance_from_id(id) as RigidBody3D
	if rb != null:
		_shards.erase(rb)
		rb.queue_free()


func _glass_point(n: String, toward: Vector3) -> Vector3:
	var g: Dictionary = glass.get(n, {})
	var node =  g.get("node") as MeshInstance3D
	var gp =  pane(n)
	if node == null or gp == null:
		return Vector3.ZERO
	var c =  node.global_transform * gp.origin
	var best =  - INF
	var far =  c
	for v in gp.tri3:
		var w =  node.global_transform * v
		var k =  (w - c).dot(toward)
		if k > best:
			best = k
			far = w
	return far.lerp(c, CRASH_INSET)


func shatter(n: String, push: Vector3, quiet =  false, at =  Vector2.INF) -> void :
	var g: Dictionary = glass.get(n, {})
	if g.is_empty() or int(g.state) == 2:
		return
	g.state = 2
	ModWorld.vehicle_event(car, "vehicle_damage", {"what": "glass", "name": n})
	if NetVehicles.live(car):
		var fx_seed =  randi()
		NetVehicles.shattered(car, n, push, fx_seed)
		seed(fx_seed)
	var cs =  car.shapes.get(n) as CollisionShape3D
	if cs != null:
		cs.set_deferred("disabled", true)
	var node =  g.node as MeshInstance3D
	if node == null:
		return
	var box =  node.global_transform * node.get_aabb()
	var gp =  pane(n)
	if quiet or gp == null or not gp.ok() or gp.pieces.is_empty():
		node.visible = false
		if gp != null:
			gp.pieces.clear()
			gp.broken = true
		if quiet:
			return
		_spray(box, push)
		Sfx.play_at(car, "veh_glass_shatter", 0.0, "hit")
		return
	var q =  at
	if q.x == INF:
		var pd =  push.normalized() if push.length_squared() > 1e-08 else Vector3.ZERO
		q = gp.to2d(node.global_transform.affine_inverse() * (node.global_transform * gp.origin - pd * SMASH_TOWARD))
	var smash_seed =  randi() & 65535
	var frame =  Engine.get_physics_frames()
	if _smash_at < frame:
		_smash_at = frame
		_smash_count = 0
	elif _smash_count >= SMASH_PER_FRAME:
		_smash_at += 1
		_smash_count = 0
	_smash_count += 1
	var wait =  _smash_at - frame
	for i in wait:
		if not is_instance_valid(car) or not car.is_inside_tree():
			return
		await car.get_tree().physics_frame
	if not is_instance_valid(car) or not is_instance_valid(node) or gp.pieces.is_empty():
		return
	if g.mat == null:
		_glass_look(g)
	node.visible = false
	var groups =  gp.smash(q, smash_seed)
	Sfx.play_at(car, "veh_glass_shatter", 0.0, "hit")
	_fall(g, groups, push if push.length_squared() > 1e-08 else Vector3.DOWN, SHARD_RIGID_MAX if gp.laminated else CHUNKS_SMASH)


func _spray(box: AABB, push: Vector3) -> void :
	var ex =  ExplosionFX.of(car)
	if ex == null or ex.debris == null:
		return
	var dims =  [box.size.x, box.size.y, box.size.z]
	dims.sort()
	var count =  clampi(roundi(float(dims[1]) * float(dims[2]) * SHARDS_PER_M2), SHARDS.x, SHARDS.y)
	for i in count:
		var p =  box.position + Vector3(randf(), randf(), randf()) * box.size
		var size =  randf_range(SHARD_SIZE.x, SHARD_SIZE.y)
		var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(SHARD_SHAPE * size)
		var v =  car.velocity() + push + FXParticles.unit() * randf_range(0.5, 2.5) + Vector3.DOWN * 0.5
		FXParticles.emit(ex.debris, Transform3D(basis, p), v, Color(0.75, 0.86, 0.92, 1.0), 
			Color(randf_range(1.5, 3.0), 0.0, randf(), 0.0), FXParticles.EMIT)


func _lamp_shot(pos: Vector3, dir: Vector3) -> void :
	var d =  dir.normalized()
	for i in car.lamps.size():
		var mi =  car.lamps[i]
		if lamps_out & (1 << i) or mi == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var inv =  mi.global_transform.affine_inverse()
		var a =  inv * (pos - d * LAMP_REACH)
		var b =  inv * (pos + d * LAMP_REACH)
		if not mi.mesh.get_aabb().grow(0.01).intersects_segment(a, b):
			continue
		var tm =  mi.mesh.generate_triangle_mesh()
		if tm != null and not tm.intersect_segment(a, b).is_empty():
			break_lamp(i, d * 2.0)
			return


func break_lamp(i: int, push: Vector3, quiet =  false) -> void :
	if i < 0 or i >= car.lamps.size() or lamps_out & (1 << i):
		return
	lamps_out |= 1 << i
	NetVehicles.lamp(car, i)
	car.relamp()
	var mi =  car.lamps[i]
	if quiet or mi == null or mi.mesh == null:
		return
	var box =  mi.global_transform * mi.mesh.get_aabb()
	Sfx.play_at(car, "veh_glass_crack", -2.0, "hit")
	var ex =  ExplosionFX.of(car)
	if ex == null or ex.debris == null:
		return
	var tint =  Color(1.0, 0.35, 0.3, 1.0) if i >= 2 else Color(0.9, 0.92, 0.95, 1.0)
	for k in LAMP_SHARDS:
		var p =  box.position + Vector3(randf(), randf(), randf()) * box.size
		var size =  randf_range(0.006, 0.018)
		var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(Vector3(1.0, 0.25, 1.0) * size)
		var v =  car.velocity() + push + FXParticles.unit() * randf_range(0.4, 1.8) + Vector3.DOWN * 0.5
		FXParticles.emit(ex.debris, Transform3D(basis, p), v, tint, 
			Color(randf_range(1.5, 3.0), 0.0, randf(), 0.0), FXParticles.EMIT)


func dent_lamps(at_local: Vector3, depth: float, radius: float, flat: float) -> void :
	for i in car.lamps.size():
		if lamps_out & (1 << i) or car.lamps[i] == null or car.lamps[i].mesh == null:
			continue
		var c =  car.lamp_center(i)
		var r =  clampf((c.distance_to(at_local) / radius - flat) / (1.0 - flat), 0.0, 1.0)
		var crush =  depth * 0.5 * (1.0 + cos(PI * r)) if r < 1.0 else 0.0
		if crush >= LAMP_DENT_BREAK:
			break_lamp(i, (car.global_basis * (c - at_local)).normalized() * 1.5)


func tire_hit(i: int, pos: Vector3, dir: Vector3, impulse: float) -> void :
	pop(i)


func pop(i: int, quiet =  false) -> void :
	if i < 0 or i >= car.wheels.size():
		return
	var w =  car.wheels[i]
	if w.popped:
		return
	w.popped = true
	ModWorld.vehicle_event(car, "vehicle_damage", {"what": "tire", "wheel": i + 1})
	NetVehicles.popped(car, i)
	if w.node != null and not quiet:
		Sfx.play_at(w.node, "veh_tire_pop", 0.0, "hit")


func hurt_engine(amount: float) -> void :
	if exploded or amount <= 0.0:
		return
	engine -= amount
	ModWorld.vehicle_event(car, "vehicle_damage", {"what": "engine", "amount": amount, "engine": maxf(engine, 0.0)})
	if engine <= 0.0 and burn_t < 0.0:
		engine = 0.0
		burn_t = BURN_TIME
		car.burning = true
		_scorch()
		NetVehicles.burning(car)
	NetVehicles.engine(car)


func net_engine(v: float) -> void :
	if not exploded:
		engine = v


func net_burn(left: float) -> void :
	if burn_t >= 0.0 or exploded:
		return
	engine = 0.0
	burn_t = maxf(left, 0.01)
	car.burning = true
	_scorch()
	_update_look(0.0)


func net_explode(elapsed: float, quiet: bool) -> void :
	if exploded:
		return
	explode(quiet)
	wreck_t = elapsed
	if wreck_t >= WRECK_BURN:
		car.burning = false
	if elapsed > 0.0:
		_update_look(elapsed)


func net_off(kind: int, index: int) -> void :
	match kind:
		NetVehicles.PART_DOOR:
			var doors =  car.def.doors()
			if index < doors.size():
				_hide_part(String(doors[index]["name"]), doors_off, _ids_of_door(doors[index]))
		NetVehicles.PART_BUMPER:
			var bumpers =  car.def.bumpers()
			if index < bumpers.size():
				var nm =  String(bumpers[index]["name"])
				_hide_part(nm, parts_off, [nm])
		NetVehicles.PART_WHEEL:
			if index < car.wheels.size():
				var w =  car.wheels[index]
				if w.broken:
					return
				w.broken = true
				w.grounded = false
				w.load = 0.0
				if w.node != null:
					w.node.visible = false
				if w.hitbox != null and is_instance_valid(w.hitbox):
					w.hitbox.queue_free()
					w.hitbox = null


static func _ids_of_door(d: Dictionary) -> Array:
	var ids: Array = [String(d["name"])]
	for g in d["glass"]:
		ids.append(String(g["name"]))
	return ids


func _hide_part(nm: String, into: Dictionary, ids: Array) -> void :
	if into.has(nm):
		return
	into[nm] = true
	var node =  car.model.get_node_or_null(nm) as Node3D
	if node != null:
		node.visible = false
	for id in ids:
		var shape =  car.shapes.get(id) as CollisionShape3D
		if shape != null:
			shape.set_deferred("disabled", true)


func net_detach(kind: int, index: int, xf: Transform3D) -> RigidBody3D:
	var rb: RigidBody3D = null
	match kind:
		NetVehicles.PART_DOOR:
			var doors =  car.def.doors()
			if index < doors.size():
				rb = detach_door(String(doors[index]["name"]), Vector3.ZERO)
		NetVehicles.PART_BUMPER:
			var bumpers =  car.def.bumpers()
			if index < bumpers.size():
				rb = detach_bumper(String(bumpers[index]["name"]), Vector3.ZERO)
		NetVehicles.PART_WHEEL:
			rb = detach_wheel(index, Vector3.ZERO)
	if rb != null:
		rb.global_transform = xf
	return rb


func impact(before: Vector3, dv: Vector3) -> void :
	_hit_parts(dv)
	var k =  dv.length()
	if k < ENGINE_IMPACT_DV:
		return
	var fwd =  - car.global_basis.z
	var front =  clampf( - dv.normalized().dot(fwd), 0.0, 1.0)
	hurt_engine((k - ENGINE_IMPACT_DV) * ENGINE_PER_DV * lerpf(ENGINE_REAR_K, 1.0, front))
	if k < GLASS_CRACK_DV:
		return
	var side =  - dv.normalized()
	for n in glass:
		var g: Dictionary = glass[n]
		if int(g.state) == 2 or g.node == null:
			continue
		var c =  (g.node as MeshInstance3D).global_transform * (g.node as MeshInstance3D).get_aabb().get_center()
		var to =  (c - car.global_transform * car.center_of_mass).normalized()
		if to.dot(side) < GLASS_FACING:
			continue
		if n == WINDSHIELD:
			var size =  SMASH_CRACK if k >= GLASS_BREAK_DV else lerpf(CRASH_CRACK.x, CRASH_CRACK.y, (k - GLASS_CRACK_DV) / (GLASS_BREAK_DV - GLASS_CRACK_DV))
			crack(n, _glass_point(n, side), - to, size)
		else:
			shatter(n, - side * k * 0.2)


func blast(ex: Explosion) -> void :
	var k =  ex.falloff(car.global_position) * float(ex.cover(car).k)
	hurt_engine(ex.def.power * k * ENGINE_BLAST)
	car.dent_toward(ex.position, ex.def.power * k * BLAST_DENT)
	for n in glass:
		var g: Dictionary = glass[n]
		if g.node == null:
			continue
		var c =  (g.node as MeshInstance3D).global_transform * (g.node as MeshInstance3D).get_aabb().get_center()
		if ex.falloff(c) > GLASS_BLAST:
			shatter(n, (c - ex.position).normalized() * 4.0)
	for i in car.lamps.size():
		var lc =  car.global_transform * car.lamp_center(i)
		if ex.falloff(lc) > GLASS_BLAST:
			break_lamp(i, (lc - ex.position).normalized() * 4.0)
	for i in car.wheels.size():
		var w =  car.wheels[i]
		if w.node == null or w.broken:
			continue
		var f =  ex.falloff(w.node.global_position)
		if f > WHEEL_BLAST:
			detach_wheel(i, (w.node.global_position - ex.position).normalized() * ex.def.shove() * f * 0.3 + Vector3.UP * 3.0)
		elif f > TIRE_BLAST:
			pop(i)
	for d in car.def.doors():
		var c =  car.global_transform * door_center(d)
		var f =  ex.falloff(c)
		if f > DOOR_BLAST:
			detach_door(String(d["name"]), (c - ex.position).normalized() * ex.def.shove() * f * 0.25 + Vector3.UP * 2.0)


func tick(dt: float) -> void :
	for w in car.wheels:
		if w.popped:
			w.deflate = move_toward(w.deflate, 1.0, dt / DEFLATE_TIME)
	if burn_t > 0.0:
		burn_t -= dt
		if burn_t <= 0.0 and not exploded and car.authority():
			explode()
	if exploded and car.burning:
		wreck_t += dt
		if wreck_t >= WRECK_BURN:
			car.burning = false
	if scorched and (_heat > 0.0 or _burn < 1.0):
		_look_t += dt
		if _look_t >= HEAT_EVERY:
			_update_look(_look_t)
			_look_t = 0.0
	if not smoking():
		return
	_fx_t -= dt
	if _fx_t <= 0.0:
		_fx_t = FX_EVERY / smoke_k()
		_emit()


func smoking() -> bool:
	if car.burning:
		return true
	if exploded:
		return _heat > 0.0
	return engine < SMOKE_WHITE


func smoke_k() -> float:
	if exploded and not car.burning:
		return clampf(_heat, SMOLDER_MIN, 1.0)
	return 1.0


func explode(quiet =  false) -> void :
	if exploded:
		return
	exploded = true
	engine = 0.0
	car.wrecked = true
	ModWorld.vehicle_event(car, "vehicle_destroy", {})
	car.burning = true
	car.controlled = false
	for n in glass:
		shatter(n, Vector3.UP * 3.0, quiet)
	for i in car.lamps.size():
		break_lamp(i, Vector3.UP * 3.0, true)
	for i in car.wheels.size():
		pop(i, quiet)
		car.wheels[i].deflate = 1.0
	NetVehicles.exploded(car)
	_burn = 1.0
	_scorch()
	_set_look("burn", _burn)
	if car.dents != null:
		car.dents.relook()
	var def =  Blasts.def("car")
	if def != null and not Net.is_client():
		Explosion.detonate(car, engine_point(), def, null)


func _scorch() -> void :
	scorched = true
	for n in car.model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null or mi.has_meta(BloodMeshStains.META):
			continue
		for i in mi.mesh.get_surface_count():
			var kind =  VehicleLook.kind_of(mi.mesh, i)
			if kind == "glass":
				continue
			mi.set_surface_override_material(i, wreck_material(mi, kind))


func part_origin(mi: Node3D) -> Vector3:
	if mi.has_meta("wreck_origin"):
		return mi.get_meta("wreck_origin")
	var o =  Vector3.ZERO
	var n: Node = mi
	while n != null and n != car.model:
		o += (n as Node3D).position
		n = n.get_parent()
	if n == null:
		return Vector3.ZERO
	mi.set_meta("wreck_origin", o)
	return o


func _keep_origins(node: Node3D) -> void :
	part_origin(node)
	for n in node.find_children("*", "MeshInstance3D", true, false):
		part_origin(n as Node3D)


func wreck_material(mi: Node3D, kind: String) -> Material:
	var o =  part_origin(mi)
	var key =  "%s|%.3f,%.3f,%.3f" % [kind, o.x, o.y, o.z]
	if _wreck_mats.has(key):
		return _wreck_mats[key]
	var m =  ShaderMaterial.new()
	m.shader = _wreck_shader()
	for k in WRECK_LOOK:
		m.set_shader_parameter(k, WRECK_LOOK[k])
	var kp: Dictionary = WRECK_KINDS.get(kind, WRECK_KINDS["trim"])
	for k in kp:
		m.set_shader_parameter(k, kp[k])
	m.set_shader_parameter("part_origin", o)
	m.set_shader_parameter("fire_at", _engine_at - car.model.position)
	m.set_shader_parameter("heat", _heat)
	m.set_shader_parameter("burn", _burn)
	_wreck_mats[key] = m
	return m


static func _wreck_shader() -> Shader:
	if _wreck_sh == null:
		_wreck_sh = load(WRECK_SHADER) as Shader
	return _wreck_sh


static func warm_mesh() -> MeshInstance3D:
	var m =  ShaderMaterial.new()
	m.shader = _wreck_shader()
	for k in WRECK_LOOK:
		m.set_shader_parameter(k, WRECK_LOOK[k])
	m.set_shader_parameter("heat", 1.0)
	m.set_shader_parameter("burn", 1.0)
	var a =  []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(0.01, 0, 0), Vector3(0, 0.01, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, m)
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _update_look(dt: float) -> void :
	if not exploded:
		var b =  pow(clampf(1.0 - burn_t / BURN_TIME, 0.0, 1.0), SPREAD_CURVE) * SPREAD_AT_BLAST
		if not is_equal_approx(b, _burn):
			_burn = b
			_set_look("burn", b)
	var h =  1.0 if car.burning else maxf(0.0, _heat - dt / COOL_TIME)
	if not is_equal_approx(h, _heat):
		_heat = h
		_set_look("heat", h)


func _set_look(param: String, v: float) -> void :
	for k in _wreck_mats:
		(_wreck_mats[k] as ShaderMaterial).set_shader_parameter(param, v)


func _emit() -> void :
	var ex =  ExplosionFX.of(car)
	if ex == null:
		return
	var at =  engine_point()
	var v =  car.velocity() * 0.6
	if car.burning:
		for i in int(3 * FX_LAYERS):
			FXParticles.emit(ex.fire, Transform3D(Basis.IDENTITY, at + FXParticles.unit() * 0.35), v + Vector3.UP * randf_range(0.8, 1.8), 
				Color(randf_range(0.8, 1.1), 0, 0, randf_range(0.7, 1.0)), 
				Color(randf_range(0.35, 0.7), 0.3, randf_range(0.7, 1.1), randf()), FXParticles.EMIT)
	var g =  lerpf(0.12, 0.8, clampf((engine - 0.0) / SMOKE_WHITE, 0.0, 1.0)) if not car.burning else 0.08
	var a =  clampf((SMOKE_WHITE - engine) / SMOKE_WHITE, 0.15, 1.0) * (0.55 if not car.burning else 0.75)
	a = (1.0 - pow(1.0 - a, FX_LAYERS)) * smoke_k()
	FXParticles.emit(ex.smoke, Transform3D(Basis.IDENTITY, at + FXParticles.unit() * 0.25), v + Vector3.UP * randf_range(0.6, 1.4), 
		Color(g, g, g * 0.97, a), Color(randf_range(2.5, 4.5), 0.35, randf_range(1.4, 2.4), randf()), FXParticles.EMIT)


static func door_center(d: Dictionary) -> Vector3:
	return VehicleDef.v3(d["hinge"]) + Vector3(0.0, 0.0, DOOR_REACH)


func dent_doors(at_local: Vector3, depth: float, radius: float, dv: Vector3) -> void :
	if depth < DOOR_DETACH_DEPTH:
		return
	for d in car.def.doors():
		var c =  door_center(d)
		if c.distance_to(at_local) < radius * 0.8:
			var out =  car.global_basis * Vector3(signf(c.x), 0.0, 0.0)
			detach_door(String(d["name"]), dv * 0.3 + out * 2.5 + Vector3.UP * 1.0)


func detach_door(door: String, push: Vector3) -> RigidBody3D:
	if doors_off.has(door):
		return null
	var node =  car.model.get_node_or_null(door) as Node3D
	var parent =  car.get_parent()
	if node == null or parent == null:
		return null
	var entry =  {}
	var index =  -1
	var doors =  car.def.doors()
	for i in doors.size():
		if String(doors[i]["name"]) == door:
			entry = doors[i]
			index = i
	if entry.is_empty():
		return null
	doors_off[door] = true
	var rb =  _break_off(node, "LooseDoor", VehicleDef.points(entry["points"]), DOOR_MASS, push, _ids_of_door(entry))
	NetVehicles.part_off(car, NetVehicles.PART_DOOR, index, rb)
	return rb


func detach_bumper(name: String, push: Vector3) -> RigidBody3D:
	if parts_off.has(name):
		return null
	var node =  car.model.get_node_or_null(name) as Node3D
	if node == null or car.get_parent() == null:
		return null
	var entry =  {}
	var index =  -1
	var bumpers =  car.def.bumpers()
	for i in bumpers.size():
		if String(bumpers[i]["name"]) == name:
			entry = bumpers[i]
			index = i
	if entry.is_empty():
		return null
	parts_off[name] = true
	var rb =  _break_off(node, "LooseBumper", VehicleDef.points(entry["points"]), float(entry.get("mass", BUMPER_MASS)), 
		push, [name])
	NetVehicles.part_off(car, NetVehicles.PART_BUMPER, index, rb)
	return rb


func _break_off(node: Node3D, nm: String, pts: PackedVector3Array, mass: float, push: Vector3, ids: Array) -> RigidBody3D:
	var rb =  RigidBody3D.new()
	rb.name = nm
	rb.mass = mass
	rb.collision_layer = 1
	rb.collision_mask = 1
	rb.continuous_cd = true
	rb.set_meta("surface", "metal")
	_keep_origins(node)
	var cs =  CollisionShape3D.new()
	var hull =  ConvexPolygonShape3D.new()
	hull.points = pts
	cs.shape = hull
	rb.add_child(cs)
	car.get_parent().add_child(rb)
	var xf =  node.global_transform
	rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	node.get_parent().remove_child(node)
	rb.add_child(node)
	node.transform = Transform3D.IDENTITY
	rb.linear_velocity = car.velocity() + push
	rb.angular_velocity = FXParticles.unit() * randf_range(1.0, 4.0)
	for id in ids:
		var shape =  car.shapes.get(id) as CollisionShape3D
		if shape != null:
			shape.set_deferred("disabled", true)
	Sfx.play_at(car, "veh_bump", 0.0, "hit")
	if car.authority():
		_keep_loose(rb)
	return rb


static func _solid(o: Object) -> bool:
	if o == null or o is DollPart or o is CharacterBody3D or o is VehicleHitbox:
		return false
	if o is RigidBody3D:
		var rb =  o as RigidBody3D
		return rb.freeze or rb.mass >= SOLID_MASS
	return true


func _part_at(st: PhysicsDirectBodyState3D, i: int) -> String:
	var owner =  car.shape_owner_get_owner(car.shape_find_owner(st.get_contact_local_shape(i))) as Node
	if owner == null:
		return ""
	var part =  String(_part_of.get(String(owner.name).trim_prefix("Shape_"), ""))
	if part == "" or doors_off.has(part) or parts_off.has(part):
		return ""
	return part


func doors_ahead(dt: float) -> void :
	if car.speed < DOOR_TEAR_SPEED * 0.5:
		return
	var com =  car.global_transform * car.center_of_mass
	var space =  car.get_world_3d().direct_space_state
	for n in car.panels:
		var p: Dictionary = car.panels[n]
		if not p.door or doors_off.has(n) or car.panel_k(n) < DOOR_TEAR_OPEN:
			continue
		var cs =  car.shapes.get(n) as CollisionShape3D
		if cs == null or cs.shape == null or cs.disabled:
			continue
		var xf =  car.global_transform * cs.transform
		var mid =  xf * (p.aabb as AABB).get_center()
		var v =  car.linear_velocity + car.angular_velocity.cross(mid - com)
		if v.length() < DOOR_TEAR_SPEED:
			continue
		if _ahead_q == null:
			_ahead_q = PhysicsShapeQueryParameters3D.new()
			_ahead_q.collision_mask = 1
		_ahead_q.shape = cs.shape
		_ahead_q.exclude = [car.get_rid()]
		_ahead_q.transform = Transform3D(xf.basis, xf.origin + v * dt * DOOR_LOOK_TICKS)
		for h in space.intersect_shape(_ahead_q, 6):
			if _solid(h["collider"]):
				detach_door(n, - v * DOOR_TEAR_KEEP + Vector3.UP * 0.8)
				break


func contacts(dt: float) -> void :
	var st =  PhysicsServer3D.body_get_direct_state(car.get_rid())
	if st == null or st.get_contact_count() == 0:
		return
	var com =  car.global_transform * car.center_of_mass
	var slide =  {}
	for i in st.get_contact_count():
		if not _solid(st.get_contact_collider_object(i)):
			continue
		var part =  _part_at(st, i)
		if part == "":
			continue
		var at =  st.get_contact_local_position(i)
		var v =  car.linear_velocity + car.angular_velocity.cross(at - com) - st.get_contact_collider_velocity_at_position(i)
		var nrm =  st.get_contact_local_normal(i)
		slide[part] = maxf(float(slide.get(part, 0.0)), (v - nrm * v.dot(nrm)).length())
	for part in slide:
		var vt =  float(slide[part])
		if vt < SCRAPE_MIN:
			continue
		_wear[part] = float(_wear.get(part, 0.0)) + vt * dt
		if float(_wear[part]) >= (BUMPER_SCRAPE if String(part).begins_with("Bumper_") else DOOR_SCRAPE):
			_tear(part, - car.linear_velocity * 0.3 + Vector3.UP * 0.5)


func _hit_parts(dv: Vector3) -> void :
	var k =  dv.length()
	if k < PART_HIT_DV:
		return
	var st =  PhysicsServer3D.body_get_direct_state(car.get_rid())
	if st == null:
		return
	var hit =  {}
	for i in st.get_contact_count():
		if not _solid(st.get_contact_collider_object(i)):
			continue
		var part =  _part_at(st, i)
		if part != "":
			hit[part] = true
	for part in hit:
		var span =  BUMPER_HIT_SPAN if String(part).begins_with("Bumper_") else DOOR_HIT_SPAN
		_hp[part] = float(_hp.get(part, 0.0)) + (k - PART_HIT_DV) / span
		if float(_hp[part]) >= 1.0:
			_tear(part, dv * 0.4 + Vector3.UP * 1.0)


func _tear(part: String, push: Vector3) -> void :
	if part.begins_with("Door_"):
		detach_door(part, push)
	else:
		detach_bumper(part, push)


static func _keep_loose(rb: RigidBody3D) -> void :
	_loose_parts.append(rb)
	while _loose_parts.size() > LOOSE_PARTS_MAX:
		var old: Variant = _loose_parts.pop_front()
		if old != null and is_instance_valid(old):
			(old as Node).queue_free()


func melee_hit(pos: Vector3, dir: Vector3, impulse: float) -> void :
	var n =  car.shape_at(pos, dir)
	if not n.begins_with("Glass_"):
		return
	var g: Dictionary = glass.get(n, {})
	if g.is_empty() or int(g.state) == 2:
		return
	if impulse >= MapGlass.HIT_SMASH and not _laminated(n):
		shatter(n, dir * MapGlass.PUSH)
		return
	glass_hit(n, pos, dir, impulse / FPWeapon.RIFLE_IMPULSE)


func glass_near(dt: float) -> void :
	if not car.authority() or Net.is_client():
		return
	if _sensor == null:
		_make_sensor()
		return
	if _near.is_empty():
		return
	var cv =  car.linear_velocity
	var slack =  MapGlass.MIN_V - car.angular_velocity.length() * SPIN_REACH
	var com =  Vector3.INF
	var panes: Array = []
	for id: int in _near.keys():
		var o: Variant = _near[id]
		if not is_instance_valid(o):
			_near.erase(id)
			_boxes.erase(id)
			continue
		var rb =  o as RigidBody3D
		if slack > 0.0 and (rb.linear_velocity - cv).length_squared() < slack * slack:
			continue
		if rb.freeze or rb.is_queued_for_deletion() or _pinned(rb):
			continue
		var box =  _box_of(rb)
		var bx =  rb.global_transform
		var c =  bx * box.get_center()
		var rv =  rb.linear_velocity - car.point_velocity(c)
		if rv.length_squared() < MapGlass.MIN_V * MapGlass.MIN_V:
			continue
		if panes.is_empty():
			com = car.global_transform * car.center_of_mass
			panes = _panes(com)
			if panes.is_empty():
				return
		var h =  box.size * 0.5
		var best: Array = []
		for p: Array in panes:
			var nrm: Vector3 = p[2]
			var d =  (c - (p[1] as Vector3)).dot(nrm)
			if d <= 0.0:
				continue
			var vn =  - rv.dot(nrm)
			if vn < MapGlass.MIN_V:
				continue
			var r =  absf(bx.basis.x.dot(nrm)) * h.x + absf(bx.basis.y.dot(nrm)) * h.y + absf(bx.basis.z.dot(nrm)) * h.z
			if d - r > vn * dt * MapGlass.LOOK_TICKS + MapGlass.LOOK_PAD:
				continue
			var at =  c - nrm * d
			if not (p[4] as AABB).has_point((p[3] as Transform3D).affine_inverse() * at):
				continue
			if best.is_empty() or vn > float(best[1]):
				best = [p[0], vn, at, - nrm]
		if not best.is_empty():
			_bump(best[0], rb, float(best[1]), best[2], best[3])


func _panes(com: Vector3) -> Array:
	var out: Array = []
	for n: String in glass:
		var g: Dictionary = glass[n]
		var node =  g.node as MeshInstance3D
		if int(g.state) == 2 or node == null or not car.model.is_ancestor_of(node):
			continue
		if not g.has("plane"):
			g.plane = _plane_of(g)
		var pl: Array = g.plane
		if pl.is_empty():
			continue
		var xf =  node.global_transform
		var o: Vector3 = xf * (pl[0] as Vector3)
		var nrm =  (xf.basis * (pl[1] as Vector3)).normalized()
		if nrm.dot(o - com) < 0.0:
			nrm = - nrm
		out.append([n, o, nrm, xf, node.get_aabb().grow(BUMP_EDGE / _scale_of(node))])
	return out


static func _plane_of(g: Dictionary) -> Array:
	var gp =  g.pane as GlassPane
	if gp != null and gp.ok():
		return [gp.origin, gp.az]
	var node =  g.node as MeshInstance3D
	if node.mesh == null:
		return []
	var tri: PackedVector3Array = GlassPane._source(node.mesh)[0]
	if tri.size() < 3:
		return []
	var sum =  Vector3.ZERO
	var c =  Vector3.ZERO
	for t in range(0, tri.size(), 3):
		var fn =  (tri[t + 1] - tri[t]).cross(tri[t + 2] - tri[t])
		if sum.length_squared() > 0.0 and fn.dot(sum) < 0.0:
			fn = - fn
		sum += fn
		c += (tri[t] + tri[t + 1] + tri[t + 2]) / 3.0
	if sum.length_squared() < 1e-12:
		return []
	return [c / (tri.size() / 3.0), sum.normalized()]


func _bump(n: String, rb: RigidBody3D, vn: float, at: Vector3, dir: Vector3) -> void :
	var key =  "%s|%d" % [n, _group_id(rb)]
	var now =  Time.get_ticks_msec()
	if _cool.has(key) and now - int(_cool[key]) < MapGlass.COOL_MS:
		return
	var g: Dictionary = glass[n]
	var m =  rb.mass * (MapGlass.DOLL_K if rb is DollPart else 1.0)
	var e =  0.5 * m * vn * vn
	var lim =  MapGlass.SOFT_J if PhysMat.of(rb) in MapGlass.SOFT else MapGlass.HARD_J
	if e < lim.x:
		return
	var top =  maxf(lim.x, lim.y * maxf(MapGlass.WEAK_MIN, 1.0 - MapGlass.CRACK_WEAKEN * int(g.hits)))
	_cool[key] = now
	if e >= top and not _laminated(n):
		if not _on_glass(n, at, dir):
			return
		shatter(n, dir * maxf(MapGlass.PUSH, vn))
		_slow(rb, vn, top)
		return
	var k =  clampf((e - lim.x) / maxf(top - lim.x, 1e-06), 0.0, 1.0)
	if crack(n, at - dir * BUMP_INSET, dir, lerpf(CRASH_CRACK.x, CRASH_CRACK.y, k)):
		g.hits = int(g.hits) + 1


func _on_glass(n: String, pos: Vector3, dir: Vector3) -> bool:
	var gp =  pane(n)
	if gp == null or not gp.ok():
		return false
	if gp.pieces.is_empty():
		return true
	var node =  (glass[n] as Dictionary).node as MeshInstance3D
	var inv =  node.global_transform.affine_inverse()
	var on: Variant = gp.project(inv * (pos - dir * BUMP_INSET), inv.basis * dir, CRACK_REACH / _scale_of(node))
	return on != null and gp.piece_at(gp.to2d(on as Vector3)) >= 0


func _slow(rb: RigidBody3D, vn: float, took: float) -> void :
	var group: Array = [rb]
	var rd =  rb.get_parent() as Ragdoll
	if rb is DollPart and rd != null:
		group = rd.bodies.values()
	var m =  0.0
	for b in group:
		if is_instance_valid(b) and not (b as RigidBody3D).freeze:
			m += (b as RigidBody3D).mass
	var e =  0.5 * m * vn * vn
	if e <= 0.0:
		return
	var keep =  maxf(MapGlass.KEEP_MIN, sqrt(maxf(0.0, 1.0 - took / e)))
	for b in group:
		if is_instance_valid(b) and not (b as RigidBody3D).freeze:
			var body =  b as RigidBody3D
			var base =  car.point_velocity(body.global_position)
			body.linear_velocity = base + (body.linear_velocity - base) * keep


static func _group_id(rb: RigidBody3D) -> int:
	var rd =  rb.get_parent() as Ragdoll
	return rd.get_instance_id() if rb is DollPart and rd != null else rb.get_instance_id()


static func _pinned(rb: RigidBody3D) -> bool:
	var part =  rb as DollPart
	if part == null or part.ragdoll == null or part.ragdoll.bleeding == null:
		return false
	var ctrl =  part.ragdoll.bleeding.controller
	return ctrl != null and ctrl.state == RagdollController.State.ANIMATED


func _box_of(rb: RigidBody3D) -> AABB:
	var id =  rb.get_instance_id()
	if _boxes.has(id):
		return _boxes[id]
	var box =  AABB(Vector3.ONE * -0.05, Vector3.ONE * 0.1)
	var first =  true
	for c in rb.get_children():
		var cs =  c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var bb =  cs.transform * cs.shape.get_debug_mesh().get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	_boxes[id] = box
	return box


func _make_sensor() -> void :
	_sensor = Area3D.new()
	_sensor.name = "GlassSensor"
	_sensor.monitorable = false
	_sensor.collision_layer = 0
	_sensor.collision_mask = 4294967295
	var inv =  car.global_transform.affine_inverse()
	var box =  AABB()
	var first =  true
	for n: String in glass:
		var node =  (glass[n] as Dictionary).node as MeshInstance3D
		if node == null:
			continue
		var b =  inv * node.global_transform * node.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	box = box.grow(SENSE_MARGIN)
	var cs =  CollisionShape3D.new()
	var bs =  BoxShape3D.new()
	bs.size = box.size
	cs.shape = bs
	cs.position = box.get_center()
	_sensor.add_child(cs)
	car.add_child(_sensor)
	_sensor.body_entered.connect(_on_near)
	_sensor.body_exited.connect(_on_far)


func _on_near(b: Node3D) -> void :
	var rb =  b as RigidBody3D
	if rb == null or rb == car or rb is Vehicle or rb.mass < BUMP_MIN_MASS or _shards.has(rb) or _loose_parts.has(rb):
		return
	_near[rb.get_instance_id()] = rb


func _on_far(b: Node3D) -> void :
	if b == null:
		return
	var id =  b.get_instance_id()
	_near.erase(id)
	_boxes.erase(id)
	if _near.is_empty():
		_cool.clear()


func dent_glass(at_local: Vector3, dir_local: Vector3, depth: float, radius: float, flat: float) -> void :
	var to_model =  car.model.global_transform.affine_inverse()
	for n in glass:
		var g: Dictionary = glass[n]
		var node =  g.node as MeshInstance3D
		if node == null or int(g.state) == 2 or not car.model.is_ancestor_of(node):
			continue
		var c =  to_model * node.global_transform * node.get_aabb().get_center()
		var r =  clampf((c.distance_to(at_local) / radius - flat) / (1.0 - flat), 0.0, 1.0)
		var crush =  depth * 0.5 * (1.0 + cos(PI * r)) if r < 1.0 else 0.0
		if crush < GLASS_DENT_BREAK:
			continue
		var push =  car.global_basis * dir_local * (2.0 + crush * 8.0)
		if n == WINDSHIELD and crush < GLASS_DENT_SHATTER:
			var at_w =  car.model.global_transform * at_local
			var size =  lerpf(CRASH_CRACK.x, CRASH_CRACK.y, (crush - GLASS_DENT_BREAK) / (GLASS_DENT_SHATTER - GLASS_DENT_BREAK))
			crack(n, _glass_point(n, (at_w - node.global_transform * node.get_aabb().get_center()).normalized()), car.global_basis * dir_local, size)
		else:
			shatter(n, push)


func dent_wheels(at_local: Vector3, depth: float, radius: float, dv: Vector3) -> void :
	if depth < WHEEL_DENT_DEPTH:
		return
	for i in car.wheels.size():
		var w =  car.wheels[i]
		if not w.broken and w.rest.distance_to(at_local) < radius * 0.5:
			var out =  car.global_basis * Vector3(signf(w.rest.x), 0.0, 0.0)
			detach_wheel(i, dv * 0.3 + out * 3.0 + Vector3.UP * 1.5)


func detach_wheel(i: int, push: Vector3) -> RigidBody3D:
	if i < 0 or i >= car.wheels.size():
		return null
	var w =  car.wheels[i]
	var parent =  car.get_parent()
	if w.broken or w.node == null or parent == null:
		return null
	w.broken = true
	w.grounded = false
	w.load = 0.0
	_keep_origins(w.node)
	var rb =  RigidBody3D.new()
	rb.name = "LooseWheel"
	rb.mass = car.def.wheel_mass
	rb.collision_layer = 1
	rb.collision_mask = 1
	rb.continuous_cd = true
	rb.set_meta("surface", "wood")
	var cs =  CollisionShape3D.new()
	var cyl =  CylinderShape3D.new()
	cyl.radius = w.eff_radius()
	cyl.height = w.width
	cs.shape = cyl
	cs.basis = Basis(Vector3.BACK, PI * 0.5)
	rb.add_child(cs)
	parent.add_child(rb)
	var xf =  w.node.global_transform
	rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	w.node.get_parent().remove_child(w.node)
	rb.add_child(w.node)
	w.node.transform = Transform3D.IDENTITY
	rb.linear_velocity = car.point_velocity(rb.global_position) + push
	rb.angular_velocity = car.global_basis.x * w.omega + FXParticles.unit() * randf_range(1.0, WHEEL_SPIN * 0.2)
	if w.hitbox != null and is_instance_valid(w.hitbox):
		w.hitbox.queue_free()
		w.hitbox = null
	Sfx.play_at(car, "veh_crash", -4.0, "hit")
	if car.authority():
		_keep_loose(rb)
	NetVehicles.part_off(car, NetVehicles.PART_WHEEL, i, rb)
	return rb
