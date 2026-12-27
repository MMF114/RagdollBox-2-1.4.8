




class_name WorldBuilder
extends RefCounted

const GROUND_SIZE =  Vector3(60.0, 1.0, 60.0)
const GROUND_FRICTION =  0.9



static func build_ground(parent: Node3D) -> StaticBody3D:
	var body =  StaticBody3D.new()
	body.name = "Ground"
	Graphics.gi_keep(body)
	Graphics.gi_world(parent)
	body.position = Vector3(0.0, - GROUND_SIZE.y * 0.5, 0.0)

	var phys_mat =  PhysicsMaterial.new()
	phys_mat.friction = GROUND_FRICTION
	phys_mat.bounce = 0.0
	body.physics_material_override = phys_mat

	var box =  BoxShape3D.new()
	box.size = GROUND_SIZE
	var shape =  CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	body.set_meta("surface", "concrete")
	add_particle_collider(body, GROUND_SIZE)

	var mat =  StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.32, 0.34)
	mat.roughness = 0.95
	mat.metallic = 0.0
	var mesh =  BoxMesh.new()
	mesh.size = GROUND_SIZE
	mesh.material = mat
	var mesh_inst =  MeshInstance3D.new()
	mesh_inst.mesh = mesh
	body.add_child(mesh_inst)

	parent.add_child(body)
	return body




static func build_grid(parent: Node3D, half: float = 25.0, step: float = 1.0) -> MeshInstance3D:
	var mat =  StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var im =  ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var n =  int(half / step)
	for i in range( - n, n + 1):
		var p =  i * step
		var a =  0.24 if i % 5 == 0 else 0.07
		var c =  Color(1.0, 1.0, 1.0, a)
		im.surface_set_color(c)
		im.surface_add_vertex(Vector3(p, 0.0, - half))
		im.surface_set_color(c)
		im.surface_add_vertex(Vector3(p, 0.0, half))
		im.surface_set_color(c)
		im.surface_add_vertex(Vector3( - half, 0.0, p))
		im.surface_set_color(c)
		im.surface_add_vertex(Vector3(half, 0.0, p))
	im.surface_end()

	var inst =  MeshInstance3D.new()
	inst.name = "Grid"
	inst.mesh = im

	inst.position = Vector3(0.0, 0.002, 0.0)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Graphics.gi_keep(inst)
	parent.add_child(inst)
	return inst


static func build_lighting(parent: Node3D) -> void :
	var sun =  DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50.0, -40.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	parent.add_child(sun)

	var sky =  Sky.new()



























	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME

	var env =  Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky





	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.68)
	env.ambient_light_energy = 1.0


	env.ambient_light_sky_contribution = 0.0



	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR




	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.4
	env.glow_bloom = 0.0

	var rig: SkyRig = null
	if DisplayServer.get_name() != "headless":
		rig = SkyRig.new().setup(env, sun)
		sky.sky_material = rig.material

	var env_node =  WorldEnvironment.new()
	env_node.name = "Environment"
	env_node.environment = env
	parent.add_child(env_node)
	if rig != null:
		parent.add_child(rig)


static func gradient_sky(top: Color, mid: Color, bottom: Color) -> ProceduralSkyMaterial:
	var m =  ProceduralSkyMaterial.new()
	m.sky_top_color = top
	m.sky_horizon_color = mid
	m.ground_horizon_color = mid
	m.ground_bottom_color = bottom
	return m





static func build_test_props(parent: Node3D) -> void :
	var props =  Node3D.new()
	props.name = "TestProps"
	parent.add_child(props)



	for i in range(6):
		var rise =  0.15 + i * 0.04
		_slab(props, "Step%d" % i, Vector3(2.0, 0.3, 0.9), 
			Vector3(-6.0, rise * (i + 1) - 0.15, -2.0 - i * 0.9), 
			Color(0.42, 0.4, 0.38))



	var angles =  [15.0, 25.0, 40.0]
	for i in range(angles.size()):
		var ramp =  _slab(props, "Ramp%d" % int(angles[i]), Vector3(2.0, 0.2, 4.0), 
			Vector3(0.0 + i * 2.6, 0.5, -5.0), Color(0.38, 0.42, 0.4))
		ramp.rotation_degrees = Vector3( - float(angles[i]), 0.0, 0.0)



	for i in range(4):
		var h =  0.5 + i * 0.45
		_slab(props, "Jump%.2f" % h, Vector3(1.2, 0.2, 1.2), 
			Vector3(7.0, h, -1.0 + i * 1.8), Color(0.46, 0.38, 0.34))



	_slab(props, "TunnelRoof", Vector3(3.0, 0.3, 3.0), Vector3(-2.0, 1.31, 3.5), 
		Color(0.34, 0.34, 0.4))
	_slab(props, "TunnelWallL", Vector3(0.3, 1.16, 3.0), Vector3(-3.35, 0.58, 3.5), 
		Color(0.34, 0.34, 0.4))
	_slab(props, "TunnelWallR", Vector3(0.3, 1.16, 3.0), Vector3(-0.65, 0.58, 3.5), 
		Color(0.34, 0.34, 0.4))


	for i in range(5):
		_crate(props, "Crate%d" % i, Vector3(3.0 + i * 0.8, 0.3, 3.0 + (i % 2) * 0.9))



	for i in range(2):
		var plate =  _slab(props, "SteelPlate%d" % i, Vector3(0.9, 0.9, 0.03), 
			Vector3(-4.2 + i * 1.3, 1.05, -8.0 - i * 3.0), Color(0.36, 0.38, 0.4), "metal", 0.7)
		plate.rotation_degrees = Vector3(0.0, 12.0 - i * 24.0, 0.0)
		_slab(props, "PlatePost%d" % i, Vector3(0.08, 0.6, 0.08), 
			Vector3(-4.2 + i * 1.3, 0.3, -8.0 - i * 3.0), Color(0.25, 0.26, 0.27), "metal", 0.7)





static func build_shooting_range(parent: Node3D, spawn: Vector3, with_dummy: bool = true) -> TrainingDummy:
	var range_root =  Node3D.new()
	range_root.name = "ShootingRange"
	parent.add_child(range_root)

	var dummy: TrainingDummy = null
	if with_dummy:
		dummy = TrainingDummy.new()
		dummy.name = "Dummy"
		range_root.add_child(dummy)
		_face(dummy, Vector3(9.5, 0.0, -4.0), spawn, false)

	var spots =  [Vector3(11.5, 0.0, -10.0), Vector3(20.0, 0.0, -10.0)]
	for i in range(spots.size()):
		var target =  ShootingTarget.new()
		target.name = "Target%d" % i
		range_root.add_child(target)
		_face(target, spots[i], spawn, true)
	return dummy




static func _face(node: Node3D, pos: Vector3, at: Vector3, plus_z: bool) -> void :
	node.position = pos
	var d =  at - pos
	var yaw =  atan2(d.x, d.z)
	node.rotation.y = yaw if plus_z else yaw + PI







static func add_particle_collider(body: Node3D, size: Vector3) -> GPUParticlesCollisionBox3D:
	var col =  GPUParticlesCollisionBox3D.new()
	col.name = "ParticleCollider"
	col.size = size
	body.add_child(col)
	return col


static func _slab(parent: Node3D, slab_name: String, size: Vector3, pos: Vector3, 
		color: Color, surface: String = "concrete", metallic: float = 0.0) -> StaticBody3D:
	var body =  StaticBody3D.new()
	body.name = slab_name
	body.position = pos
	Graphics.gi_keep(body)
	body.set_meta("surface", surface)

	var box =  BoxShape3D.new()
	box.size = size
	var shape =  CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	add_particle_collider(body, size)

	var mat =  StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.45 if metallic > 0.0 else 0.9
	var mesh =  BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	body.add_child(mi)

	parent.add_child(body)
	return body


static func _crate(parent: Node3D, crate_name: String, pos: Vector3) -> RigidBody3D:
	var body =  RigidBody3D.new()
	body.name = crate_name
	body.position = pos
	body.mass = 8.0
	body.set_meta("surface", "wood")

	var size =  Vector3(0.5, 0.5, 0.5)
	var box =  BoxShape3D.new()
	box.size = size
	var shape =  CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	add_particle_collider(body, size)

	var mat =  StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.45, 0.26)
	mat.roughness = 0.85
	var mesh =  BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	body.add_child(mi)

	parent.add_child(body)
	return body
