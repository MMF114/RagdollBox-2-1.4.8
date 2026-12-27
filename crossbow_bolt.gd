class_name CrossbowBolt
extends Node3D

const GRAVITY =  Vector3(0.0, -9.8, 0.0)
const LIFE =  6.0
const MAX_LIVE =  24
const SKIP_MAX =  16
const LENGTH =  0.4415
const HANG =  0.7
const SPIN =  9.0
const IMPULSE =  14.0
const POWER =  1.0
const FLESH_DEPTH =  0.27
const ARMOR_EMBED =  0.024
const SOFT_EMBED =  0.045
const MIN_STICK =  0.014
const DEPTH =  {"soil": 0.21, "wood": 0.075, "plaster": 0.055, "target": 0.11}
const GRAZE =  {"soil": 0.14, "wood": 0.24, "plaster": 0.32, "target": 0.18}
const BOUNCE =  {"metal": 0.36, "hard": 0.24, "soil": 0.12, "wood": 0.2, "plaster": 0.18, "target": 0.15, "armor": 0.3, 
	"flesh": 0.08}
const FRICTION =  0.55
const LOOSE_SPIN =  26.0
const BODY_PATH =  "res://resources/weapons/Crossbow/CrossbowBolt.glb"

static var _live: Array = []
static var _mesh: ArrayMesh

var by: Node3D
var by_ent =  0
var peer =  1
var authority =  false
var age =  0.0
var view_t =  -1.0
var speed0 =  92.0
var _origin =  Vector3.ZERO
var _muzzle =  Vector3.ZERO
var _v0 =  Vector3.ZERO
var _skip: Array[RID] = []
var _done =  false
var _hang =  -1.0
var _roll =  0.0
var _vis: MeshInstance3D


static func launch(ctx: Node, origin: Vector3, muzzle: Vector3, velocity: Vector3, shooter: Node3D, skip: Array[RID], 
		stats: Dictionary, is_authority: bool, rewind_t =  -1.0, shooter_peer =  0) -> CrossbowBolt:
	var tree =  ctx.get_tree()
	if tree == null:
		return null
	_live = _live.filter( func(g: Variant) -> bool: return is_instance_valid(g))
	while _live.size() >= MAX_LIVE:
		var old: Variant = _live.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()
	var b =  CrossbowBolt.new()
	b.name = "CrossbowBolt"
	b.by = shooter
	b.by_ent = Net.entity_of(_body_of(shooter)) if shooter != null else 0
	b.peer = shooter_peer if shooter_peer != 0 else (Match.shooter(shooter as Player) if shooter is Player else 1)
	b.authority = is_authority
	b.view_t = rewind_t
	b.speed0 = float(stats.get("bolt_speed", 92.0))
	b._origin = origin
	b._muzzle = muzzle
	b._v0 = velocity
	b._skip = skip.duplicate()
	b._roll = randf() * TAU
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(b)
	b._place(muzzle, velocity)
	_live.append(b)
	return b


static func _body_of(shooter: Node3D) -> Node:
	if shooter is NpcHands and shooter.get_parent() != null:
		return shooter.get_parent()
	return shooter


static func at_age(muzzle: Vector3, v0: Vector3, t: float) -> Vector3:
	return muzzle + v0 * t + GRAVITY * (0.5 * t * t)


static func arrow_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	_mesh = ArrayMesh.new()
	var ps =  load(BODY_PATH) as PackedScene
	if ps == null:
		return _mesh
	var scene =  ps.instantiate() as Node3D
	var mat =  StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.42
	mat.metallic = 0.25
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf =  _in(scene, mi)
		for si in mi.mesh.get_surface_count():
			var src =  mi.mesh.surface_get_material(si) as BaseMaterial3D
			var col =  src.albedo_color if src != null else Color(0.2, 0.2, 0.2)
			var arr =  mi.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var order: PackedInt32Array = idx
			if order.is_empty():
				order.resize(verts.size())
				for i in verts.size():
					order[i] = i
			for i in order:
				st.set_color(col)
				if not norms.is_empty():
					st.set_normal((xf.basis * norms[i]).normalized())
				st.add_vertex(xf * verts[i])
	scene.free()
	st.set_material(mat)
	st.commit(_mesh)
	return _mesh


static func _in(ancestor: Node, n: Node3D) -> Transform3D:
	var t =  Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != ancestor:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


static func visual() -> MeshInstance3D:
	var mi =  MeshInstance3D.new()
	mi.mesh = arrow_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


static func aim(dir: Vector3, roll: float) -> Basis:
	var d =  dir.normalized()
	var up =  Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT
	return Basis.looking_at(d, up) * Basis(Vector3.BACK, roll)


func _ready() -> void :
	_vis = visual()
	add_child(_vis)


func velocity() -> Vector3:
	return _v0 + GRAVITY * age


func _place(tip: Vector3, v: Vector3) -> void :
	var d =  v.normalized() if v.length_squared() > 1e-06 else - global_basis.z
	global_transform = Transform3D(aim(d, _roll), tip - d * LENGTH)


func _physics_process(dt: float) -> void :
	if _done:
		if _hang >= 0.0:
			_hang += dt
			if _hang > HANG:
				queue_free()
		return
	var from =  _origin if age <= 0.0 else at_age(_muzzle, _v0, age)
	age += dt
	if age > LIFE:
		_done = true
		queue_free()
		return
	var to =  at_age(_muzzle, _v0, age)
	_roll += SPIN * dt
	var hit =  _cast(from, to)
	if hit.is_empty():
		_place(to, velocity())
		return
	_done = true
	var at: Vector3 = hit.position
	if not authority:
		_place(at + velocity().normalized() * 0.03, velocity())
		_hang = 0.0
		return
	visible = false
	var cause_was =  ModScripts.cause_in("bolt", "Crossbow")
	BoltHit.resolve(self, hit, velocity())
	ModScripts.cause_out(cause_was)
	queue_free()


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	var d =  to - from
	var len =  d.length()
	if len < 1e-05:
		return {}
	if authority and view_t >= 0.0 and Net.is_host() and NetCombat.current != null:
		var hit =  NetCombat.current.trace(by_ent, from, d / len, len, view_t + age * Net.TICK_RATE, 
			RoomRules.allowed(peer, "pvp"))
		if not hit.is_empty() and ((hit.position as Vector3) - from).length() <= len + 0.0001:
			return hit
		return {}
	return _ray(get_world_3d().direct_space_state, from, to, _skip)


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, skip: Array[RID]) -> Dictionary:
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	var ex =  skip.duplicate()
	q.exclude = ex
	var hit =  DollArmor.past(space, q, space.intersect_ray(q))
	while not hit.is_empty() and (hit.collider is CharacterBody3D or (hit.collider as Node).has_meta("bolt"))\
	and ex.size() < skip.size() + SKIP_MAX:
		ex.append(hit.rid)
		q.exclude = ex
		hit = DollArmor.past(space, q, space.intersect_ray(q))
	return hit


static func predict(space: PhysicsDirectSpaceState3D, muzzle: Vector3, v0: Vector3, skip: Array[RID]) -> Dictionary:
	var t =  0.0
	var from =  muzzle
	while t < LauncherGrenade.PREDICT_MAX:
		t += LauncherGrenade.PREDICT_STEP
		var to =  at_age(muzzle, v0, t)
		var hit =  _ray(space, from, to, skip)
		if not hit.is_empty():
			return hit
		from = to
	return {}


static func settle(shooter_ent: int, near: Vector3) -> void :
	var best: CrossbowBolt = null
	var best_d =  INF
	for b in _live:
		if not is_instance_valid(b):
			continue
		var bolt =  b as CrossbowBolt
		if bolt.authority or bolt.by_ent != shooter_ent:
			continue
		var d =  bolt.global_position.distance_to(near)
		if bolt._hang >= 0.0:
			d -= 100.0
		if d < best_d:
			best_d = d
			best = bolt
	if best != null:
		best.queue_free()


static func clear_all() -> void :
	for b in _live:
		if is_instance_valid(b):
			(b as Node).queue_free()
	_live.clear()
