class_name MapGlass
extends RigidBody3D

const CRACK_SHADER =  "res://resources/fx/shaders/car_glass.gdshader"
const THICK =  0.006
const MIN_SIZE =  Vector3(0.1, 0.1, 0.003)
const MAX_SIZE =  Vector3(8.0, 6.0, 0.05)
const TINT =  Color(0.8, 0.88, 0.9, 0.22)
const ROUGH =  0.05
const CRACK =  Vector2(0.32, 0.48)
const HOLE =  0.11
const REACH =  0.3
const BLAST =  0.15
const HIT_SMASH =  45.0
const COLLIDE_T =  0.06
const GROUP =  &"map_glass"
const SENSE_MARGIN =  0.3
const SENSE_DEPTH =  1.0
const LOOK_TICKS =  2.0
const LOOK_PAD =  0.01
const MIN_V =  1.0
const DOLL_K =  3.0
const SOFT =  ["flesh", "fabric", "cardboard"]
const SOFT_J =  Vector2(30.0, 120.0)
const HARD_J =  Vector2(2.5, 12.0)
const CRACK_WEAKEN =  0.12
const WEAK_MIN =  0.35
const KEEP_MIN =  0.25
const COOL_MS =  500
const CLIMB_PUSH =  2.5
const STAND_H =  1.8
const IMPACT_CRACK =  Vector2(0.7, 1.1)
const PUSH =  2.0
const BLAST_PUSH =  4.0
const Q_SCALE =  1000.0
const HITS_MAX =  32
const SHARD_LIFE =  7.0
const SHARD_THICK =  0.006
const SHARD_DENSITY =  2500.0
const SHARD_SPEED =  Vector2(0.4, 1.8)
const SHARD_RIGID =  0.0003
const SHARDS_MAX =  28
const CHIP_AREA =  0.00012
const CHIPS_MAX =  6
const CHIPS_DROP =  90
const CHUNKS_HIT =  4
const CHUNKS_SMASH =  16
const BODIES_PER_FRAME =  12
const SHARD_SIZE =  Vector2(0.004, 0.009)
const SHARD_SHAPE =  Vector3(1.0, 0.6, 0.8)
const SHARDS_PER_M2 =  100.0
const SPRAY =  Vector2i(20, 70)

var size =  Vector3(1.0, 1.0, THICK)
var hits: Array = []
var smashed =  false
var smash_q =  Vector2.ZERO
var smash_side =  1
var version =  0

var _mi: MeshInstance3D
var _cs: CollisionShape3D
var _quad: ArrayMesh
var _base: StandardMaterial3D
var _mat: ShaderMaterial
var _pane: GlassPane
var _applied =  0
var _shards: Array = []
var _sensor: Area3D
var _near =  {}
var _boxes =  {}
var _cool =  {}

static var _crack_sh: Shader
static var _body_frame =  -1
static var _body_used =  0


static func build(entry: Dictionary) -> MapGlass:
	var g =  MapGlass.new()
	g._setup(entry)
	return g


func _setup(entry: Dictionary) -> void :
	name = "Glass"
	var raw: Variant = entry.get("size")
	if raw is Array and (raw as Array).size() >= 3:
		size = Vector3(float(raw[0]), float(raw[1]), float(raw[2]))
	elif raw is Array and (raw as Array).size() == 2:
		size = Vector3(float(raw[0]), float(raw[1]), THICK)
	size = size.abs().clamp(MIN_SIZE, MAX_SIZE)
	var basis =  Basis.IDENTITY
	if entry.get("q") is Array and (entry.q as Array).size() == 4:
		var q: Array = entry.q
		basis = Basis(Quaternion(float(q[0]), float(q[1]), float(q[2]), float(q[3])).normalized())
	transform = Transform3D(basis, MapBuilder.vec3_of(entry.get("p"), Vector3.ZERO))
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	mass = maxf(size.x * size.y * size.z * SHARD_DENSITY, 0.1)
	set_meta("surface", "glass")
	set_meta("own_marks", true)
	set_meta(PhysMat.SHELL_META, size.z * 0.5)
	PhysMat.tag(self, "glass")
	var pm =  PhysicsMaterial.new()
	pm.friction = PhysMat.friction("glass")
	pm.bounce = 0.0
	physics_material_override = pm
	_cs = CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = Vector3(size.x, size.y, maxf(size.z, COLLIDE_T))
	_cs.shape = box
	add_child(_cs)
	_base = StandardMaterial3D.new()
	_base.albedo_color = TINT
	_base.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_base.cull_mode = BaseMaterial3D.CULL_DISABLED
	_base.roughness = ROUGH
	_base.metallic_specular = 0.5
	_quad = _quad_mesh(Vector2(size.x, size.y))
	_mi = MeshInstance3D.new()
	_mi.name = "Pane"
	_mi.mesh = _quad
	_mi.material_override = _base
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mi)
	add_to_group(GROUP)
	MapSounds.ensure_sensor(self)
	if not Net.is_client():
		_make_sensor()
	set_physics_process(false)


func _make_sensor() -> void :
	_sensor = Area3D.new()
	_sensor.name = "GlassSensor"
	_sensor.monitorable = false
	_sensor.collision_layer = 0
	_sensor.collision_mask = 4294967295
	var cs =  CollisionShape3D.new()
	var bs =  BoxShape3D.new()
	bs.size = Vector3(size.x + SENSE_MARGIN * 2.0, size.y + SENSE_MARGIN * 2.0, size.z + SENSE_DEPTH * 2.0)
	cs.shape = bs
	_sensor.add_child(cs)
	add_child(_sensor)
	_sensor.body_entered.connect(_on_enter)
	_sensor.body_exited.connect(_on_exit)


func _on_enter(b: Node3D) -> void :
	if not (b is RigidBody3D) or b is MapGlass or not _host():
		return
	_near[b.get_instance_id()] = b
	set_physics_process( not smashed)


func _on_exit(b: Node3D) -> void :
	if b == null:
		return
	var id =  b.get_instance_id()
	_near.erase(id)
	_boxes.erase(id)
	_cool.erase(id)
	if _near.is_empty():
		set_physics_process(false)


func _physics_process(dt: float) -> void :
	if smashed or not _host():
		set_physics_process(false)
		return
	var inv =  global_transform.affine_inverse()
	var h =  Vector3(size.x, size.y, maxf(size.z, COLLIDE_T)) * 0.5
	for id: int in _near.keys():
		var o: Variant = _near[id]
		if not is_instance_valid(o):
			_near.erase(id)
			_boxes.erase(id)
			continue
		var rb =  o as RigidBody3D
		if rb.freeze or rb.is_queued_for_deletion():
			continue
		var b =  (inv * rb.global_transform) * _box_of(rb)
		if b.end.x < - h.x or b.position.x > h.x or b.end.y < - h.y or b.position.y > h.y:
			continue
		var c =  b.get_center()
		var side =  1.0 if c.z >= 0.0 else -1.0
		var vn =  - (inv.basis * rb.linear_velocity).z * side
		if vn < MIN_V:
			continue
		var gap =  b.position.z - h.z if side > 0.0 else - h.z - b.end.z
		if gap > vn * dt * LOOK_TICKS + LOOK_PAD:
			continue
		var at =  global_transform * Vector3(clampf(c.x, - h.x, h.x), clampf(c.y, - h.y, h.y), 0.0)
		var took =  _impact(rb, vn, at, normal() * - side)
		if took > 0.0:
			_slow(rb, vn, took)
		if smashed:
			break
	if _near.is_empty():
		set_physics_process(false)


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


func limits(rb: RigidBody3D) -> Vector2:
	var lim =  SOFT_J if PhysMat.of(rb) in SOFT else HARD_J
	var t =  pow(size.z / THICK, 2.0)
	var weak =  maxf(WEAK_MIN, 1.0 - CRACK_WEAKEN * hits.size())
	return Vector2(lim.x * t, maxf(lim.x, lim.y * weak) * t)


func _impact(rb: RigidBody3D, vn: float, at: Vector3, dir: Vector3) -> float:
	var id =  rb.get_instance_id()
	var now =  Time.get_ticks_msec()
	if _cool.has(id) and now - int(_cool[id]) < COOL_MS:
		return 0.0
	var m =  rb.mass * (DOLL_K if rb is DollPart else 1.0)
	var e =  0.5 * m * vn * vn
	var lim =  limits(rb)
	if e < lim.x:
		return 0.0
	_cool[id] = now
	if e >= lim.y:
		shatter(at, dir * maxf(PUSH, vn))
		return lim.y
	var k =  (e - lim.x) / (lim.y - lim.x)
	crack_at(at - dir * 0.05, dir, lerpf(IMPACT_CRACK.x, IMPACT_CRACK.y, k))
	return 0.0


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
	var keep =  maxf(KEEP_MIN, sqrt(maxf(0.0, 1.0 - took / e)))
	for b in group:
		if is_instance_valid(b) and not (b as RigidBody3D).freeze:
			(b as RigidBody3D).linear_velocity *= keep


static func climb_through(body: Node, start: Vector3, plan: Dictionary) -> void :
	if Net.is_client() or body == null or not body.is_inside_tree() or plan.is_empty():
		return
	var stand: Vector3 = plan.get("stand", start)
	var lip: Vector3 = plan.get("lip", stand)
	var dir: Vector3 = plan.get("dir", stand - start)
	var tall =  ClimbProbe.TUCK_H if bool(plan.get("over", false)) else STAND_H
	for g in body.get_tree().get_nodes_in_group(GROUP):
		var mg =  g as MapGlass
		if mg != null and not mg.smashed:
			mg._climb_cross(start, lip, stand, tall, dir)


func _climb_cross(start: Vector3, lip: Vector3, stand: Vector3, tall: float, dir: Vector3) -> void :
	var inv =  global_transform.affine_inverse()
	var a =  inv * start
	var b =  inv * stand
	var r =  ClimbProbe.TUCK_R
	if a.z * b.z > 0.0 and minf(absf(a.z), absf(b.z)) > r:
		return
	var t =  0.5 if absf(a.z - b.z) < 0.0001 else clampf(a.z / (a.z - b.z), 0.0, 1.0)
	var w =  start.lerp(stand, t)
	var lo =  inv * Vector3(w.x, lip.y, w.z)
	var hi =  inv * Vector3(w.x, lip.y + tall, w.z)
	var hs =  size * 0.5
	if absf(lo.x) > hs.x + r or maxf(lo.y, hi.y) < - hs.y or minf(lo.y, hi.y) > hs.y:
		return
	var y =  clampf((lo.y + hi.y) * 0.5, - hs.y, hs.y)
	var push =  Vector3(dir.x, 0.0, dir.z).normalized() * CLIMB_PUSH
	shatter(global_transform * Vector3(clampf(lo.x, - hs.x, hs.x), y, 0.0), push)


static func _quad_mesh(s: Vector2) -> ArrayMesh:
	var h =  s * 0.5
	var pos =  PackedVector3Array([Vector3( - h.x, - h.y, 0.0), Vector3(h.x, - h.y, 0.0), Vector3(h.x, h.y, 0.0), 
		Vector3( - h.x, - h.y, 0.0), Vector3(h.x, h.y, 0.0), Vector3( - h.x, h.y, 0.0)])
	var nrm =  PackedVector3Array()
	var uv =  PackedVector2Array()
	for p in pos:
		nrm.append(Vector3.BACK)
		uv.append(Vector2(p.x / s.x + 0.5, 0.5 - p.y / s.y))
	var arr =  []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


func net_entity() -> NetEntity:
	return NetGlass.new(self)


func make_replica() -> void :
	set_meta("net_replica", true)


func _host() -> bool:
	return not has_meta("net_replica")


func pane() -> GlassPane:
	if _pane == null:
		_pane = GlassPane.new(_mi, false)
	return _pane


func normal() -> Vector3:
	return global_basis.z.normalized()


func take_round(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if not _host() or smashed:
		return
	var power =  impulse / FPWeapon.RIFLE_IMPULSE
	crack_at(pos, dir, lerpf(CRACK.x, CRACK.y, clampf(power, 0.0, 1.0)))


func take_hit(point: Vector3, dir: Vector3, impulse: float) -> void :
	if not _host() or smashed:
		return
	if impulse >= HIT_SMASH:
		shatter(point, dir)
		return
	var power =  impulse / FPWeapon.RIFLE_IMPULSE
	crack_at(point, dir, lerpf(CRACK.x, CRACK.y, clampf(power, 0.0, 1.0)))


func take_explosion(ex: Explosion) -> void :
	if not _host() or smashed or not ex.claim(self):
		return
	var c =  global_position
	if ex.falloff(c) * float(ex.cover(self).k) <= BLAST:
		return
	var away =  c - ex.position
	shatter(c - away.normalized() * 0.01, away.normalized() * BLAST_PUSH)


func sensed_impact(other: Node, lost: float) -> void :
	if not _host() or smashed or not (other is RigidBody3D):
		return
	var rb =  other as RigidBody3D
	var at =  rb.global_position
	var n =  normal()
	var dir =  - n if (at - global_position).dot(n) > 0.0 else n
	_impact(rb, lost, global_transform * _clamp_local(global_transform.affine_inverse() * at), dir)


func _clamp_local(p: Vector3) -> Vector3:
	var h =  size * 0.5
	return Vector3(clampf(p.x, - h.x, h.x), clampf(p.y, - h.y, h.y), 0.0)


func crack_at(pos: Vector3, dir: Vector3, crack: float) -> bool:
	if smashed or hits.size() >= HITS_MAX:
		return false
	var gp =  pane()
	if gp == null or not gp.ok():
		return false
	var inv =  global_transform.affine_inverse()
	var on: Variant = gp.project(inv * pos, inv.basis * dir, REACH)
	if on == null:
		return false
	var q2 =  gp.to2d(on as Vector3)
	var qx =  clampi(roundi(q2.x * Q_SCALE), -32767, 32767)
	var qy =  clampi(roundi(q2.y * Q_SCALE), -32767, 32767)
	if gp.piece_at(Vector2(qx, qy) / Q_SCALE) < 0:
		return false
	var side =  1 if dir.dot(normal()) >= 0.0 else 0
	hits.append([qx, qy, clampi(roundi(crack * 100.0), 1, 255), randi() & 65535, side])
	version += 1
	_apply_hits(false)
	return true


func shatter(at: Vector3, push: Vector3) -> void :
	if smashed:
		return
	var gp =  pane()
	var q =  Vector2.ZERO
	if gp != null and gp.ok():
		q = gp.to2d(_clamp_local(global_transform.affine_inverse() * at))
	smash_q = Vector2(roundi(q.x * Q_SCALE), roundi(q.y * Q_SCALE)) / Q_SCALE
	smash_side = 1 if push.dot(normal()) >= 0.0 else 0
	version += 1
	_smash(smash_q, push, false)


func _side_dir(side: int) -> Vector3:
	return normal() * (1.0 if side == 1 else -1.0)


func _apply_hits(quiet: bool) -> void :
	while _applied < hits.size():
		var h: Array = hits[_applied]
		_applied += 1
		_break(Vector2(float(h[0]), float(h[1])) / Q_SCALE, float(h[2]) / 100.0, int(h[3]), _side_dir(int(h[4])), quiet)


func _break(q: Vector2, crack: float, seed_value: int, dir: Vector3, quiet: bool) -> void :
	if smashed:
		return
	var gp =  pane()
	if gp == null or not gp.ok():
		return
	var fallen =  gp.hit(q, crack * 0.5, crack * HOLE, seed_value)
	_look()
	if not quiet and not Net.dedicated:
		Sfx.play_at(self, "veh_glass_crack", -4.0 if fallen.is_empty() else -1.0, "hit")
		if not gp.chunks.is_empty() and not gp.broken:
			Sfx.play_at(self, "veh_glass_shatter", -7.0, "hit")
		var groups: Array = []
		for pc in fallen:
			groups.append([pc])
		_fall(groups, dir, 0)
		_fall(gp.chunks, dir, CHUNKS_HIT)
	if gp.broken:
		if _host():
			smash_q = q
			smash_side = 1 if dir.dot(normal()) >= 0.0 else 0
			version += 1
		_smash(q, dir * PUSH, quiet)


func _look() -> void :
	var gp =  pane()
	if _mat == null:
		if _crack_sh == null:
			_crack_sh = load(CRACK_SHADER) as Shader
		_mat = ShaderMaterial.new()
		_mat.shader = _crack_sh
		_mat.set_shader_parameter("albedo", TINT)
		_mat.set_shader_parameter("metallic", 0.0)
		_mat.set_shader_parameter("roughness", ROUGH)
		_mat.set_shader_parameter("specular", 0.5)
	_mi.material_override = _mat
	_mi.mesh = gp.build_mesh()


func _smash(q: Vector2, push: Vector3, quiet: bool) -> void :
	if smashed:
		return
	smashed = true
	_cs.set_deferred("disabled", true)
	var gp =  pane()
	if quiet or Net.dedicated or gp == null or not gp.ok() or gp.pieces.is_empty():
		_mi.visible = false
		if gp != null:
			gp.pieces.clear()
			gp.broken = true
		if not quiet and not Net.dedicated:
			_spray(push)
			Sfx.play_at(self, "veh_glass_shatter", 0.0, "hit")
		return
	if _mat == null:
		_look()
	_mi.visible = false
	var groups =  gp.smash(q, randi() & 65535)
	Sfx.play_at(self, "veh_glass_shatter", 0.0, "hit")
	_fall(groups, push if push.length_squared() > 1e-08 else Vector3.DOWN, CHUNKS_SMASH)


func restore() -> void :
	for s in _shards:
		if is_instance_valid(s):
			(s as Node).queue_free()
	_shards.clear()
	_cool.clear()
	hits.clear()
	smashed = false
	_applied = 0
	_pane = null
	version += 1
	_mi.mesh = _quad
	_mi.material_override = _base
	_mi.visible = true
	_cs.set_deferred("disabled", false)
	set_physics_process( not _near.is_empty() and _host())


func write_net(w: NetWriter) -> void :
	w.u8((1 if smashed else 0) | (smash_side << 1))
	w.u8(hits.size())
	for h in hits:
		w.s16(int(h[0]))
		w.s16(int(h[1]))
		w.u8(int(h[2]))
		w.u16(int(h[3]))
		w.u8(int(h[4]))
	if smashed:
		w.s16(roundi(smash_q.x * Q_SCALE))
		w.s16(roundi(smash_q.y * Q_SCALE))


func read_net(r: NetReader) -> void :
	var flags =  r.u8()
	var n =  r.u8()
	var list: Array = []
	for i in n:
		list.append([r.s16(), r.s16(), r.u8(), r.u16(), r.u8()])
	var sq =  Vector2.ZERO
	if flags & 1:
		sq = Vector2(r.s16(), r.s16()) / Q_SCALE
	if not r.ok:
		return
	var quiet =  Net.catching_up()
	if n < _applied or (smashed and not (flags & 1) and n == 0):
		restore()
	for i in range(_applied, n):
		hits.append(list[i])
	_apply_hits(quiet)
	if flags & 1 and not smashed:
		smash_q = sq
		smash_side = (flags >> 1) & 1
		_smash(sq, _side_dir(smash_side) * PUSH, quiet)


func _fall(groups: Array, dir: Vector3, cap: int) -> void :
	if groups.is_empty() or Net.dedicated:
		return
	var push =  dir.normalized() if dir.length_squared() > 1e-08 else Vector3.DOWN
	var sized: Array = []
	for grp in groups:
		var a =  0.0
		for pc in grp:
			a += (pc as GlassPane.Piece).area
		sized.append([a, grp])
	sized.sort_custom( func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	var bodies =  0
	var loose: Array = []
	var frame =  Engine.get_physics_frames()
	if frame != _body_frame:
		_body_frame = frame
		_body_used = 0
	for e in sized:
		if bodies < cap and _body_used < BODIES_PER_FRAME and float(e[0]) >= SHARD_RIGID and get_parent() != null:
			_chunk(e[1] as Array, push)
			bodies += 1
			_body_used += 1
		else:
			loose.append_array(e[1] as Array)
	_bits(loose, push)


func _bits(list: Array, push: Vector3) -> void :
	var ex =  ExplosionFX.of(self)
	if list.is_empty() or ex == null or ex.debris == null:
		return
	var xf =  _mi.global_transform
	var chips =  0
	for each in list:
		var pc =  each as GlassPane.Piece
		if pc.pos.size() < 3 or chips >= CHIPS_DROP:
			continue
		var count =  mini(clampi(ceili(pc.area / CHIP_AREA), 1, CHIPS_MAX), CHIPS_DROP - chips)
		chips += count
		var s =  clampf(sqrt(pc.area / count), SHARD_SIZE.x, SHARD_SIZE.y * 1.4)
		for i in count:
			var t =  (randi() % (pc.pos.size() / 3)) * 3
			var b =  Vector2(randf(), randf())
			if b.x + b.y > 1.0:
				b = Vector2.ONE - b
			var p =  xf * (pc.pos[t] + (pc.pos[t + 1] - pc.pos[t]) * b.x + (pc.pos[t + 2] - pc.pos[t]) * b.y)
			var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(SHARD_SHAPE * s)
			var v =  push * randf_range(SHARD_SPEED.x, SHARD_SPEED.y) + FXParticles.unit() * randf_range(0.2, 1.0)
			FXParticles.emit(ex.debris, Transform3D(basis, p), v, Color(0.75, 0.86, 0.92, 1.0), 
				Color(randf_range(1.5, 3.0), 0.0, randf(), 0.0), FXParticles.EMIT)


func _chunk(list: Array, push: Vector3) -> void :
	var gp =  pane()
	var xf =  _mi.global_transform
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
			pos.append(v - c)
		nrm.append_array(pc.nrm)
		col.append_array(pc.col)
		uv.append_array(pc.uv)
		uv2.append_array(pc.uv2)
	var up =  gp.az.normalized() * SHARD_THICK * 0.5
	var hull =  PackedVector3Array()
	for h in Geometry2D.convex_hull(flat):
		var lv =  (gp._map(h)[0] as Vector3) - c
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
	rb.mass = maxf(area * SHARD_THICK * SHARD_DENSITY, 0.004)
	rb.set_meta("surface", "glass")
	rb.set_meta("net_skip", true)
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mi)
	var cs =  CollisionShape3D.new()
	var shape =  ConvexPolygonShape3D.new()
	shape.points = hull
	cs.shape = shape
	rb.add_child(cs)
	rb.add_collision_exception_with(self)
	get_parent().add_child(rb)
	rb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * c)
	rb.linear_velocity = push * randf_range(SHARD_SPEED.x, SHARD_SPEED.y) + FXParticles.unit() * 0.3
	rb.angular_velocity = FXParticles.unit() * randf_range(2.0, 9.0) / maxf(1.0, sqrt(area) * 8.0)
	_shards = _shards.filter( func(x: Variant) -> bool: return is_instance_valid(x))
	_shards.append(rb)
	while _shards.size() > SHARDS_MAX:
		var old: Variant = _shards.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()
	rb.get_tree().create_timer(SHARD_LIFE).timeout.connect(rb.queue_free)


func _spray(push: Vector3) -> void :
	var ex =  ExplosionFX.of(self)
	if ex == null or ex.debris == null:
		return
	var box =  global_transform * AABB( - size * 0.5, size)
	var count =  clampi(roundi(size.x * size.y * SHARDS_PER_M2), SPRAY.x, SPRAY.y)
	for i in count:
		var p =  box.position + Vector3(randf(), randf(), randf()) * box.size
		var s =  randf_range(SHARD_SIZE.x, SHARD_SIZE.y)
		var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(SHARD_SHAPE * s)
		var v =  push + FXParticles.unit() * randf_range(0.5, 2.5) + Vector3.DOWN * 0.5
		FXParticles.emit(ex.debris, Transform3D(basis, p), v, Color(0.75, 0.86, 0.92, 1.0), 
			Color(randf_range(1.5, 3.0), 0.0, randf(), 0.0), FXParticles.EMIT)
