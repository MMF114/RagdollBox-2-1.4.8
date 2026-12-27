






class_name FXParticles
extends RefCounted

const TEX =  "res://resources/fx/textures/"

const SPARK_DRAW =  preload("res://resources/fx/shaders/spark_draw.gdshader")
const PUFF_DRAW =  preload("res://resources/fx/shaders/puff_draw.gdshader")
const PUFF_LIT_DRAW =  preload("res://resources/fx/shaders/puff_lit_draw.gdshader")
const GLINT_DRAW =  preload("res://resources/fx/shaders/glint_draw.gdshader")

const EMIT =  GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_ROTATION_SCALE\
| GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_CUSTOM



const VIS_EXTENT =  400.0


static func pool(parent: Node, pool_name: String, amount: int, lifetime: float, process: Shader, mesh: Mesh) -> GPUParticles3D:
	var p =  GPUParticles3D.new()
	p.name = pool_name
	p.amount = amount
	p.lifetime = lifetime


	p.emitting = false
	p.local_coords = false



	p.fixed_fps = 0
	p.interpolate = false
	p.collision_base_size = 0.01
	p.visibility_aabb = AABB( - Vector3.ONE * VIS_EXTENT, Vector3.ONE * VIS_EXTENT * 2.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm =  ShaderMaterial.new()
	pm.shader = process
	p.process_material = pm
	p.draw_pass_1 = mesh
	var dm =  (mesh as PrimitiveMesh).material as ShaderMaterial if mesh is PrimitiveMesh else null
	if dm != null and dm.shader == PUFF_DRAW:
		p.set_meta("sunlit", true)
		FXLight.ensure(Engine.get_main_loop() as SceneTree)
	parent.add_child(p)
	if FXCpuParticles.active():
		FXCpuParticles.attach(p)
	return p


static func emit(p: GPUParticles3D, xform: Transform3D, velocity: Vector3, color: Color, custom: Color, flags: int) -> void :
	if p.has_meta("sunlit"):
		custom.a = FXLight.shaded_seed(p, xform.origin, custom.a)
	if p.has_meta("cpu"):
		(p.get_meta("cpu") as FXCpuParticles).emit(xform, velocity, color, custom, flags)
	else:
		p.emit_particle(xform, velocity, color, custom, flags)



static func process_of(p: GPUParticles3D) -> ShaderMaterial:
	return p.process_material as ShaderMaterial



static func draw_of(p: GPUParticles3D) -> ShaderMaterial:
	return (p.draw_pass_1 as PrimitiveMesh).material as ShaderMaterial


static func spark_mesh() -> QuadMesh:
	var q =  QuadMesh.new()
	q.size = Vector2.ONE
	var m =  ShaderMaterial.new()
	m.shader = SPARK_DRAW
	q.material = m
	return q


static func glint_mesh() -> QuadMesh:
	var q =  QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var m =  ShaderMaterial.new()
	m.shader = GLINT_DRAW
	q.material = m
	return q




static func puff_mesh(shader: Shader = PUFF_DRAW) -> QuadMesh:
	var q =  QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var m =  ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("atlas", load(TEX + "puff_atlas.png"))
	q.material = m
	return q




static func chip_mesh() -> Mesh:
	var rng =  RandomNumberGenerator.new()
	rng.seed = 7
	var c: Array[Vector3] = []
	for i in range(8):
		var base =  Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0) * 0.5
		c.append(base * Vector3(rng.randf_range(0.55, 1.15), rng.randf_range(0.55, 1.15), rng.randf_range(0.55, 1.15)))
	var faces =  [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		for tri in [[f[0], f[1], f[2]], [f[0], f[2], f[3]]]:
			var a: Vector3 = c[tri[0]]
			var b: Vector3 = c[tri[1]]
			var d: Vector3 = c[tri[2]]


			var normal =  (b - a).cross(d - a).normalized()
			if normal.dot(a + b + d) < 0.0:
				normal = - normal
			for v in [a, b, d]:
				st.set_normal(normal)
				st.add_vertex(v)
	var mesh =  st.commit()
	var mat =  StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	return mesh




static func warm(p: GPUParticles3D) -> void :
	emit(p, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0.0, -200.0, 0.0)), Vector3.ZERO, 
		Color(0, 0, 0, 0), Color(0.05, 0.001, 0.001, 0.0), EMIT)


static func roll(r: Vector2i, power: float) -> int:
	return int(round(randf_range(r.x, r.y) * power))


static func unit() -> Vector3:
	return Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()


static func jitter(axis: Vector3, spread: float) -> Vector3:
	return (axis + unit() * spread * sqrt(randf())).normalized()
