class_name MapBreakable
extends RigidBody3D

const HP_DEFAULT =  60.0
const HP_RANGE =  Vector2(1.0, 100000.0)
const PIECE_DEFAULT =  0.35
const PIECE_RANGE =  Vector2(0.1, 2.0)
const MAX_PIECES =  64
const PIECE_GROW =  1.15
const PIECE_SKIN =  0.96
const SCATTER =  Vector2(0.6, 1.8)
const PUSH_MAX =  6.0
const SPIN =  6.0
const BLAST_K =  3.0
const IMPACT_SAFE =  2.0
const SELF_MASS =  40.0
const BREAK_SOUND =  "explosion_debris"
const BREAK_DB =  -6.0

var spec =  {}
var hp =  HP_DEFAULT
var hp_max =  HP_DEFAULT
var piece =  PIECE_DEFAULT
var shape_type =  "box"
var shape =  {}
var size =  Vector3.ONE
var look: Material
var repeat =  Vector2.ONE
var _broken =  false


static func config(obj: Dictionary) -> Dictionary:
	var raw: Variant = obj.get("breakable")
	if raw is Dictionary:
		return raw
	if MapBuilder.flag(raw, false):
		return {}
	return {"off": true}


static func wanted(obj: Dictionary) -> bool:
	return not config(obj).has("off")


static func build(obj: Dictionary, xf: Transform3D, assets: Dictionary) -> MapBreakable:
	var b =  MapBreakable.new()
	b._setup(obj, xf, assets)
	return b


func _setup(obj: Dictionary, xf: Transform3D, assets: Dictionary) -> void :
	spec = {"obj": obj, "xf": xf}
	name = "Breakable"
	shape_type = str(obj.get("type", "box"))
	shape = MapShapes.params(obj)
	size = MapBuilder.vec3_of(obj.get("scale"), Vector3.ONE)
	var cfg =  config(obj)
	hp_max = clampf(MapBuilder.num_of(cfg.get("hp"), HP_DEFAULT), HP_RANGE.x, HP_RANGE.y)
	hp = hp_max
	piece = clampf(MapBuilder.num_of(cfg.get("piece"), PIECE_DEFAULT), PIECE_RANGE.x, PIECE_RANGE.y)
	transform = xf
	look = MapTextures.for_object(obj, assets).material
	repeat = MapBuilder._repeat(obj.get("texRepeat"))
	set_meta("surface", MapTextures.surface_of(obj))
	set_meta("tex", str(obj.get("tex", "")))
	if MapTextures.ground_of(obj) != "":
		set_meta("ground", MapTextures.ground_of(obj))
	MapBuilder._add_collision(self, shape_type, size, shape)
	var batch =  MeshBatch.new()
	MapBuilder._add_shape(batch, shape_type, Transform3D.IDENTITY, size, repeat, shape)
	var mesh =  ArrayMesh.new()
	batch.commit(mesh, look)
	var mi =  MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	add_child(mi)
	var mat_key =  PhysMat.for_object(obj)
	PhysMat.tag(self, mat_key)
	mass = clampf(MapBuilder.num_of(obj.get("mass"), PhysMat.mass(mat_key, size, MapBuilder.shape_volume(shape_type, size, shape))), 
		MapBuilder.DYN_MASS.x, MapBuilder.DYN_MASS.y)
	var pm =  PhysicsMaterial.new()
	if MapBuilder.flag(obj.get("physics"), false):
		pm.friction = clampf(MapBuilder.num_of(obj.get("friction"), PhysMat.friction(mat_key)), 0.0, 4.0)
		pm.bounce = clampf(MapBuilder.num_of(obj.get("bounce"), 0.12), 0.0, 0.95)
		linear_damp = 0.04
		angular_damp = 0.25
	else:
		pm.friction = PhysMat.friction(mat_key)
		pm.bounce = 0.0
		freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		freeze = true
	physics_material_override = pm
	MapSounds.attach(obj, self, null, Vector3.ZERO)
	MapSounds.ensure_sensor(self)


func net_entity() -> NetEntity:
	return NetBreakable.new(self)


func take_hit(point: Vector3, dir: Vector3, impulse: float) -> void :
	if has_meta("net_replica") or _broken:
		return
	if not freeze:
		apply_impulse(dir * impulse, point - global_position)
	_damage(impulse, point, dir)


func take_explosion(ex: Explosion) -> void :
	if has_meta("net_replica") or _broken or not ex.claim(self):
		return
	if not freeze:
		ex.throw_body(self)
	var away =  global_position - ex.position
	var dmg =  ex.damage(global_position, float(ex.cover(self).k)) * BLAST_K
	var throw =  dmg * ex.def.shove() / ex.def.power if ex.def.power > 0.0 else 0.0
	_damage(dmg, global_position, away.normalized() if away.length() > 0.001 else Vector3.UP, throw)


func sensed_impact(other: Node, lost: float) -> void :
	var over =  lost - IMPACT_SAFE
	if has_meta("net_replica") or _broken or over <= 0.0:
		return
	var m =  minf(mass, SELF_MASS)
	if other is RigidBody3D:
		var om =  (other as RigidBody3D).mass
		m = om if freeze else om * mass / (om + mass)
	var at =  (other as Node3D).global_position if other is Node3D else global_position
	var dir =  (global_position - at).normalized() if other is Node3D else Vector3.DOWN
	_damage(m * over, at, dir)


func restore(xf: Transform3D) -> void :
	hp = hp_max
	_broken = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = xf


func _damage(amount: float, point: Vector3, dir: Vector3, throw =  -1.0) -> void :
	if amount <= 0.0 or _broken:
		return
	hp -= amount
	if hp <= 0.0:
		shatter(point, dir, amount if throw < 0.0 else throw)


func shatter(point: Vector3, dir: Vector3, strength: float) -> void :
	if _broken or not is_inside_tree():
		return
	_broken = true
	_debris(point, dir, strength)
	_sound(point)
	queue_free()


func shatter_remote() -> void :
	if _broken or not is_inside_tree():
		return
	_broken = true
	_debris(global_position, Vector3.UP, 0.0)
	_sound(global_position)


func _sound(at: Vector3) -> void :
	if MapSounds.trigger(self, "break", at):
		return
	Sfx.play_point(self, at, BREAK_SOUND, BREAK_DB, "impact")
	Sfx.play_point(self, at, "melee_" + SurfaceAudio.melee_key(str(get_meta("surface", "concrete"))), BREAK_DB, "impact")


static func grid(a: Vector3, want: float) -> Vector3i:
	var p =  maxf(want, 0.01)
	while true:
		var n =  Vector3i(maxi(1, ceili(a.x / p)), maxi(1, ceili(a.y / p)), maxi(1, ceili(a.z / p)))
		if n.x * n.y * n.z <= MAX_PIECES:
			return n
		p *= PIECE_GROW
	return Vector3i.ONE


func _debris(point: Vector3, dir: Vector3, strength: float) -> void :
	if Net.dedicated or not GroundDrops.wanted(GroundDrops.DEBRIS, true):
		return
	var a =  size.abs().max(Vector3.ONE * 0.02)
	var n =  grid(a, piece)
	var cell =  a / Vector3(n)
	var cells: Array[Vector3] = []
	for i in n.x:
		for j in n.y:
			for k in n.z:
				var c =  - a * 0.5 + cell * Vector3(i + 0.5, j + 0.5, k + 0.5)
				if MapShapes.inside(shape_type, shape, c / a):
					cells.append(c)
	if cells.is_empty():
		cells.append(Vector3.ZERO)
		cell = a
	var scene =  get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	var holder =  SpawnCatalog._holder(scene, SpawnCatalog.SPAWNED)
	var piece_mass =  maxf(mass / float(cells.size()), 0.05)
	var push =  minf(strength / maxf(mass, 1.0), PUSH_MAX)
	var tile =  repeat * maxf(maxf(cell.x / a.x, cell.y / a.y), cell.z / a.z)
	var batch =  MeshBatch.new()
	batch.add_box(Transform3D.IDENTITY, cell * PIECE_SKIN, tile)
	var mesh =  ArrayMesh.new()
	batch.commit(mesh, look)
	var shape =  BoxShape3D.new()
	shape.size = cell * PIECE_SKIN
	var surface =  str(get_meta("surface", "concrete"))
	var xf =  global_transform
	for c in cells:
		var rb =  RigidBody3D.new()
		rb.name = "Debris"
		rb.mass = piece_mass
		rb.set_meta("surface", surface)
		var cs =  CollisionShape3D.new()
		cs.shape = shape
		rb.add_child(cs)
		var mi =  MeshInstance3D.new()
		mi.mesh = mesh
		rb.add_child(mi)
		holder.add_child(rb, true)
		var at =  xf * c
		rb.global_transform = Transform3D(xf.basis.orthonormalized(), at)
		var out =  at - point
		out = out.normalized() if out.length() > 0.001 else Vector3.UP
		rb.linear_velocity = linear_velocity + dir.normalized() * push + out * randf_range(SCATTER.x, SCATTER.y)
		rb.angular_velocity = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SPIN
		GroundDrops.add(GroundDrops.DEBRIS, rb, true)
