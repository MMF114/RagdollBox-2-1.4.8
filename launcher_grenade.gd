







class_name LauncherGrenade
extends Node3D

const GRAVITY =  Vector3(0.0, -9.8, 0.0)
const LIFE =  14.0
const MAX_LIVE =  48
const SKIP_MAX =  16
const SHOW_AFTER =  0.25
const DUD_MASS =  0.23
const DUD_KEEP =  25.0
const DUD_SPIN =  12.0
const PREDICT_STEP =  0.06
const PREDICT_MAX =  4.0
const BODY_R =  0.0199
const BODY_LEN =  0.026
const NOSE_LEN =  0.031
const BLAST =  "grenade_40mm"

static var _live: Array = []
static var _parts: Array = []

var by: Node3D
var weapon_id =  ""
var authority =  false
var arm_m =  10.0
var blast =  BLAST
var age =  0.0
var _origin =  Vector3.ZERO
var _v0 =  Vector3.ZERO
var _behind =  0.0
var _skip: Array[RID] = []
var _done =  false


static func launch(ctx: Node, origin: Vector3, muzzle: Vector3, velocity: Vector3, shooter: Node3D, skip: Array[RID], 
		stats: Dictionary, weapon: String, is_authority: bool) -> LauncherGrenade:
	var tree =  ctx.get_tree()
	if tree == null:
		return null
	_live = _live.filter( func(g: Variant) -> bool: return is_instance_valid(g))
	while _live.size() >= MAX_LIVE:
		var old: Variant = _live.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()
	var g =  LauncherGrenade.new()
	g.name = "Grenade40"
	g.by = shooter
	g.weapon_id = weapon
	g.authority = is_authority
	g.arm_m = float(stats.get("arm_m", 10.0))
	g.blast = str(stats.get("blast", BLAST))
	g._origin = origin
	g._v0 = velocity
	g._behind = origin.distance_to(muzzle)
	g._skip = skip.duplicate()
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(g)
	g.global_position = origin
	g._face(velocity)
	g.visible = false
	_live.append(g)
	return g


static func at_age(origin: Vector3, v0: Vector3, t: float) -> Vector3:
	return origin + v0 * t + GRAVITY * (0.5 * t * t)





static func predict(space: PhysicsDirectSpaceState3D, origin: Vector3, v0: Vector3, skip: Array[RID]) -> Dictionary:
	var t =  0.0
	var from =  origin
	while t < PREDICT_MAX:
		t += PREDICT_STEP
		var to =  at_age(origin, v0, t)
		var hit =  _ray(space, from, to, skip)
		if not hit.is_empty():
			return hit
		from = to
	return {}


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, skip: Array[RID]) -> Dictionary:
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	var ex =  skip.duplicate()
	q.exclude = ex
	var hit =  space.intersect_ray(q)
	while not hit.is_empty() and hit.collider is CharacterBody3D and ex.size() < skip.size() + SKIP_MAX:
		ex.append(hit.rid)
		q.exclude = ex
		hit = space.intersect_ray(q)
	return hit


func _ready() -> void :
	for mi in _visual_parts():
		add_child(mi)


func _physics_process(dt: float) -> void :
	if _done:
		return
	var from =  at_age(_origin, _v0, age)
	age += dt
	if age > LIFE:
		_done = true
		queue_free()
		return
	var to =  at_age(_origin, _v0, age)
	var hit =  _ray(get_world_3d().direct_space_state, from, to, _skip)
	if hit.is_empty():
		global_position = to
		_face(velocity())
		visible = (to - _origin).length() > _behind + SHOW_AFTER
		return
	_done = true
	var at: Vector3 = hit.position
	global_position = at
	if (at - _origin).length() - _behind >= arm_m:
		if authority:
			var def =  Blasts.resolve(blast, BLAST)
			Explosion.detonate(self, at + (hit.normal as Vector3) * 0.05, def, by if is_instance_valid(by) else null)
	else:
		_dud(from)
	queue_free()


func velocity() -> Vector3:
	return _v0 + GRAVITY * age


func _face(v: Vector3) -> void :
	if v.length_squared() < 1e-06:
		return
	var d =  v.normalized()
	global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)





func _dud(from: Vector3) -> void :
	var own =  GroundDrops.own_by(by) if is_instance_valid(by) else false
	if not authority and not GroundDrops.wanted(GroundDrops.CASING, own):
		return
	var rb =  RigidBody3D.new()
	rb.name = "Grenade40Dud"
	rb.mass = DUD_MASS
	rb.continuous_cd = true
	rb.set_meta("surface", "metal")
	var shape =  CollisionShape3D.new()
	var cyl =  CylinderShape3D.new()
	cyl.radius = BODY_R
	cyl.height = BODY_LEN + NOSE_LEN
	shape.shape = cyl
	shape.rotation.x = PI * 0.5
	shape.position.z = - (BODY_LEN + NOSE_LEN) * 0.5
	rb.add_child(shape)
	for mi in _visual_parts():
		rb.add_child(mi)
	var tree =  get_tree()
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(rb)
	for rid in _skip:
		PhysicsServer3D.body_add_collision_exception(rb.get_rid(), rid)
	if not authority:
		LooseBody.as_debris(rb)
	rb.global_transform = Transform3D(global_basis, from)
	rb.linear_velocity = velocity()
	rb.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * DUD_SPIN
	ImpactSound.attach(rb, "mag_pistol_drop_hard", 0.8, 5.0, 4)
	GroundDrops.add(GroundDrops.CASING, rb, own)
	tree.create_timer(DUD_KEEP).timeout.connect( func() -> void :
		if is_instance_valid(rb):
			rb.queue_free())


static func _visual_parts() -> Array[MeshInstance3D]:
	if _parts.is_empty():
		var body =  CylinderMesh.new()
		body.top_radius = BODY_R
		body.bottom_radius = BODY_R
		body.height = BODY_LEN
		body.radial_segments = 16
		body.rings = 1
		body.material = _mat(Color(0.24, 0.27, 0.16), 0.15, 0.62)
		var band =  CylinderMesh.new()
		band.top_radius = BODY_R + 0.0005
		band.bottom_radius = BODY_R + 0.0005
		band.height = 0.0045
		band.radial_segments = 16
		band.rings = 1
		band.material = _mat(Color(0.66, 0.38, 0.22), 0.9, 0.35)
		var nose =  CylinderMesh.new()
		nose.top_radius = 0.0045
		nose.bottom_radius = BODY_R
		nose.height = NOSE_LEN
		nose.radial_segments = 16
		nose.rings = 3
		nose.material = _mat(Color(0.74, 0.58, 0.24), 0.85, 0.36)
		_parts = [[body, - BODY_LEN * 0.5], [band, -0.008], [nose, - BODY_LEN - NOSE_LEN * 0.5]]
	var out: Array[MeshInstance3D] = []
	for p: Array in _parts:
		var mi =  MeshInstance3D.new()
		mi.mesh = p[0]
		mi.rotation.x = - PI * 0.5
		mi.position.z = float(p[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(mi)
	return out


static func _mat(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m =  StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m
