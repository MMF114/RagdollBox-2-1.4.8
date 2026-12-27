






class_name LooseBody
extends RefCounted


const MIN_BOX =  0.01


static func from_part(src: Node3D, parent: Node, body_name: String, world: Transform3D, 
		velocity: Vector3, body_mass: float) -> RigidBody3D:
	var rb =  RigidBody3D.new()
	rb.name = body_name
	rb.mass = body_mass
	rb.set_meta("surface", "metal")
	var meshes: Array[MeshInstance3D] = []
	if src is MeshInstance3D:
		meshes.append(src as MeshInstance3D)
	for c in src.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible:
			meshes.append(c as MeshInstance3D)
	for mesh in meshes:
		var mi =  mesh.duplicate() as MeshInstance3D
		if mesh == src:


			mi.transform = Transform3D.IDENTITY
			for cc in mi.get_children():
				cc.free()
		rb.add_child(mi)
		var aabb =  mesh.get_aabb()
		var shape =  CollisionShape3D.new()
		var box =  BoxShape3D.new()
		box.size = aabb.size.max(Vector3.ONE * MIN_BOX)
		shape.shape = box
		shape.transform = mi.transform * Transform3D(Basis.IDENTITY, aabb.get_center())
		rb.add_child(shape)


	rb.add_to_group(GameSettings.CCD_GROUP)
	rb.continuous_cd = GameSettings.physics_ccd
	parent.add_child(rb)
	rb.global_transform = Transform3D(world.basis.orthonormalized(), world.origin)
	rb.linear_velocity = velocity
	as_debris(rb)
	return rb


static func as_debris(rb: RigidBody3D) -> void :
	rb.set_meta("debris", true)
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for v in tree.get_nodes_in_group("vehicles"):
		if v is PhysicsBody3D and is_instance_valid(v):
			rb.add_collision_exception_with(v as PhysicsBody3D)
