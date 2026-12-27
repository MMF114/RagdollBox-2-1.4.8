





class_name FragGrenade
extends RigidBody3D

const DEF =  preload("res://resources/explosions/frag_grenade.tres")


const MODEL =  "res://resources/weapons/Grenade/Grenade.glb"


const BALL_RADIUS =  0.07
const DENSITY =  2000.0
const BOUNCE =  0.3
const FRICTION =  0.9

const SPIN =  Vector3(5.0, 3.0, 4.0)
const LINEAR_DAMP =  0.15
const ANGULAR_DAMP =  1.8

const FUSE =  2.8


const ROLL_SLOW_BELOW =  2.5
const ROLL_DRAG =  7.67
const SPIN_DRAG =  10.46



const THROW_SPEED =  16.0
const THROW_LIFT =  2.5
const THROW_AHEAD =  0.5
const THROW_DROP =  0.1


const SPOON_SPEED =  3.0

var def: ExplosionDef = Blasts.resolve("frag_grenade", "frag_grenade")
var fuse =  FUSE
var weapon =  ""
var spec =  {}
var _age =  0.0
var _stuck: Node3D
var _stuck_at =  Transform3D.IDENTITY

var thrower: Node3D

static var live: Array[FragGrenade] = []





static func launch(by: Node3D, at: Transform3D, velocity: Vector3, weapon_id =  "") -> FragGrenade:
	var g =  FragGrenade.new()
	g.use(weapon_id)
	g.thrower = by
	var tree =  by.get_tree()
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(g)
	g.global_transform = Transform3D(at.basis.orthonormalized(), at.origin)
	g.linear_velocity = velocity
	g.angular_velocity = SPIN
	if by is PhysicsBody3D:
		g.add_collision_exception_with(by)
	var pin =  g._part("Pin")
	if pin != null:
		pin.queue_free()
	g._release_spoon(GroundDrops.own_by(by))
	if weapon_id != "" and ModScripts.wants("throw"):
		ModScripts.emit("throw", {"player": ModApi.id_of(by), "weapon": weapon_id, "grenade": ModApi.id_of(g), "pos": at.origin, "velocity": velocity})
	return g


func use(weapon_id: String) -> void :
	spec = ModArms.throw_of(weapon_id)
	if spec.is_empty():
		return
	weapon = weapon_id
	fuse = float(spec.get("fuse", FUSE)) if float(spec.get("fuse", FUSE)) > 0.0 else INF
	if spec.has("explosion"):
		def = Blasts.resolve(str(spec.explosion), "") if str(spec.explosion) != "" else null
	if spec.has("radius") or spec.has("mass"):
		var r =  float(spec.get("radius", BALL_RADIUS))
		for c in get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is SphereShape3D:
				((c as CollisionShape3D).shape as SphereShape3D).radius = r
		mass = float(spec.get("mass", 4.0 / 3.0 * PI * pow(r, 3) * DENSITY))
	physics_material_override.bounce = float(spec.get("bounce", BOUNCE))
	physics_material_override.friction = float(spec.get("friction", FRICTION))
	if spec.has("damp"):
		linear_damp = float(spec.damp)
	if spec.has("model"):
		var sc =  ModAssets.scene(str(spec.model))
		if sc != null:
			var old =  get_node_or_null("Model")
			if old != null:
				remove_child(old)
				old.free()
			for c in get_children():
				if c is MeshInstance3D:
					remove_child(c)
					c.free()
			var model =  sc.instantiate()
			model.name = "Model"
			add_child(model)
	if spec.has("sound"):
		var snd =  get_node_or_null("ImpactSound") as ImpactSound
		if snd != null:
			snd.sound_id = str(spec.sound)




static func throw_from_eye(by: Node3D, eye: Transform3D) -> FragGrenade:
	var forward =  - eye.basis.z.normalized()
	var origin =  eye.origin + forward * THROW_AHEAD + Vector3.DOWN * THROW_DROP
	return launch(by, Transform3D(Basis.IDENTITY, origin), forward * THROW_SPEED + Vector3.UP * THROW_LIFT)


func _init() -> void :
	name = "FragGrenade"
	mass = 4.0 / 3.0 * PI * pow(BALL_RADIUS, 3) * DENSITY
	linear_damp = LINEAR_DAMP
	angular_damp = ANGULAR_DAMP
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	set_meta("surface", "metal")
	var mat =  PhysicsMaterial.new()
	mat.bounce = BOUNCE
	mat.friction = FRICTION
	physics_material_override = mat

	var shape =  CollisionShape3D.new()
	var ball =  SphereShape3D.new()
	ball.radius = BALL_RADIUS
	shape.shape = ball
	add_child(shape)
	_build_visual()
	ImpactSound.attach(self, "grenade_bounce", 0.6, 6.0, 6)
	body_entered.connect(_on_contact)


func _enter_tree() -> void :
	live.append(self)


func _exit_tree() -> void :
	live.erase(self)


func _physics_process(dt: float) -> void :
	_age += dt
	if _stuck != null:
		if is_instance_valid(_stuck) and _stuck.is_inside_tree():
			global_transform = _stuck.global_transform * _stuck_at
		else:
			_stuck = null
			freeze = false
	fuse -= dt
	if fuse <= 0.0:
		detonate()


func _on_contact(body: Node) -> void :
	if _age < float(spec.get("arm", 0.05)) or body == thrower or is_queued_for_deletion():
		return
	if bool(spec.get("impact", false)):
		detonate("impact")
		return
	if bool(spec.get("stick", false)) and _stuck == null and not freeze:
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		if body is RigidBody3D or body is CharacterBody3D or body is AnimatableBody3D:
			_stuck = body as Node3D
			_stuck_at = _stuck.global_transform.affine_inverse() * global_transform


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void :
	if state.get_contact_count() == 0 or state.linear_velocity.length() >= ROLL_SLOW_BELOW:
		return
	var v =  state.linear_velocity
	var k =  exp( - ROLL_DRAG * state.step)
	state.linear_velocity = Vector3(v.x * k, v.y, v.z * k)
	state.angular_velocity *= exp( - SPIN_DRAG * state.step)


func detonate(why =  "fuse") -> void :
	if is_queued_for_deletion():
		return
	if weapon != "" and not Net.is_client() and ModScripts.wants("grenade"):
		var r: Variant = ModScripts.emit("grenade", {"grenade": ModApi.id_of(self), "weapon": weapon, "player": ModApi.id_of(thrower) if is_instance_valid(thrower) else null, 
			"pos": global_position, "why": why})
		if r is bool and not bool(r):
			fuse = INF
			return
	if def != null:
		Explosion.detonate(self, global_position, def, thrower if is_instance_valid(thrower) else null, [get_rid()])
	queue_free()


func _build_visual() -> void :
	if ResourceLoader.exists(MODEL):
		var model =  (load(MODEL) as PackedScene).instantiate()
		model.name = "Model"
		add_child(model)
		return

	var body =  MeshInstance3D.new()
	var sphere =  SphereMesh.new()
	sphere.radius = 0.063
	sphere.height = 0.11
	var olive =  StandardMaterial3D.new()
	olive.albedo_color = Color(0.29, 0.34, 0.25)
	olive.roughness = 0.7
	sphere.material = olive
	body.mesh = sphere
	add_child(body)
	var head =  MeshInstance3D.new()
	var cyl =  CylinderMesh.new()
	cyl.top_radius = 0.016
	cyl.bottom_radius = 0.016
	cyl.height = 0.04
	var steel =  StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.55, 0.55)
	steel.metallic = 0.8
	steel.roughness = 0.4
	cyl.material = steel
	head.mesh = cyl
	head.position = Vector3(0.0, 0.07, 0.0)
	add_child(head)



func _part(part_name: String) -> Node3D:
	var model =  get_node_or_null("Model")
	return model.find_child(part_name, true, false) as Node3D if model != null else null




func _release_spoon(own: bool) -> void :
	var spoon =  _part("Spoon")
	if spoon == null:
		return
	Sfx.play_at(self, "grenade_spoon", 0.0, "handling")
	if not GroundDrops.wanted(GroundDrops.GRENADE, own):
		spoon.queue_free()
		return

	var v =  linear_velocity + global_basis.x * SPOON_SPEED + Vector3.UP * SPOON_SPEED * 0.5
	var rb =  LooseBody.from_part(spoon, get_parent(), "GrenadeSpoon", spoon.global_transform, v, 0.03)
	rb.angular_velocity = Vector3(randf_range(-25, 25), randf_range(-25, 25), randf_range(-25, 25))
	rb.add_collision_exception_with(self)
	if thrower is PhysicsBody3D:
		rb.add_collision_exception_with(thrower)
	spoon.queue_free()
	GroundDrops.add(GroundDrops.GRENADE, rb, own)
