class_name CartridgeCase
extends RefCounted

const SEGS =  16
const HULL_HEAD =  0.012

static var _cache =  {}


static func mesh_for(id: String, dims: Vector3, hull: Variant, case_mat: Material) -> Mesh:
	if _cache.has(id):
		return _cache[id]
	var mesh =  build(dims, hull, case_mat)
	_cache[id] = mesh
	return mesh


static func material_of(rounds: Array[Node3D]) -> Material:
	for r in rounds:
		for mi in [r] + r.find_children("*", "MeshInstance3D", true, false):
			if not mi is MeshInstance3D or (mi as MeshInstance3D).mesh == null:
				continue
			var m =  (mi as MeshInstance3D).mesh
			for s in m.get_surface_count():
				var mat =  m.surface_get_material(s)
				if mat != null and mat.resource_name == "Cartridge case":
					return mat
	return null


static func build(dims: Vector3, hull: Variant, case_mat: Material) -> ArrayMesh:
	var cr =  dims.x * 0.5
	var cl =  dims.y
	var z0 =  - cl * 0.5
	var zm =  cl * 0.5
	var mesh =  ArrayMesh.new()
	var soot =  _mat(Color(0.07, 0.06, 0.05), 0.3, 0.85)
	if hull is Color:
		var head =  _mat(Color(0.78, 0.6, 0.32), 1.0, 0.3)
		var plastic =  _mat(hull as Color, 0.0, 0.55)
		var r =  cr * 0.97
		var wall =  0.0006
		_add(mesh, [Vector2(0.0, z0), Vector2(cr * 0.92, z0), Vector2(cr, z0 + 0.0008), Vector2(cr, z0 + 0.0016), 
			Vector2(r, z0 + 0.0018), Vector2(r, z0 + HULL_HEAD)], head)
		_add(mesh, [Vector2(r, z0 + HULL_HEAD), Vector2(r, zm), Vector2(r - wall, zm)], plastic)
		_add(mesh, [Vector2(r - wall, zm), Vector2(r - wall, zm - cl * 0.5), Vector2(0.0, zm - cl * 0.5)], soot)
		_add(mesh, [Vector2(0.0, z0 - 5e-05), Vector2(cr * 0.3, z0 - 5e-05)], _mat(Color(0.84, 0.74, 0.52), 1.0, 0.35))
		return mesh
	var body =  case_mat
	if body == null:
		body = _mat(Color(0.75, 0.76, 0.78), 1.0, 0.35) if dims.x > 0.03 else _mat(Color(0.78, 0.6, 0.32), 1.0, 0.3)
	var neck =  cr * dims.z
	var wall =  maxf(0.00025, cr * 0.05)
	var depth =  minf(0.004, cl * 0.3)
	_add(mesh, [Vector2(0.0, z0), Vector2(cr * 0.92, z0), Vector2(cr, z0 + 0.0006), Vector2(cr, z0 + 0.0012), 
		Vector2(cr * 0.86, z0 + 0.0017), Vector2(cr * 0.86, z0 + 0.0024), Vector2(cr * 0.99, z0 + 0.003), 
		Vector2(cr * 0.97, z0 + cl * 0.8), Vector2(neck, z0 + cl * 0.9), Vector2(neck, zm), Vector2(neck - wall, zm)], body)
	_add(mesh, [Vector2(neck - wall, zm), Vector2(neck - wall, zm - depth), Vector2(0.0, zm - depth)], soot)
	_add(mesh, [Vector2(0.0, z0 - 5e-05), Vector2(cr * 0.36, z0 - 5e-05)], _mat(Color(0.84, 0.74, 0.52), 1.0, 0.35))
	return mesh


static func _add(mesh: ArrayMesh, prof: Array, mat: Material) -> void :
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var d =  b - a
		if d.length() < 1e-09:
			continue
		var e =  Vector2(d.y, - d.x).normalized()
		for k in SEGS:
			var t0 =  TAU * k / SEGS
			var t1 =  TAU * (k + 1) / SEGS
			var c0 =  Vector2(cos(t0), sin(t0))
			var c1 =  Vector2(cos(t1), sin(t1))
			var p =  [Vector3(c0.x * a.x, c0.y * a.x, a.y), Vector3(c1.x * a.x, c1.y * a.x, a.y), 
				Vector3(c1.x * b.x, c1.y * b.x, b.y), Vector3(c0.x * b.x, c0.y * b.x, b.y)]
			var n =  [Vector3(c0.x * e.x, c0.y * e.x, e.y), Vector3(c1.x * e.x, c1.y * e.x, e.y), 
				Vector3(c1.x * e.x, c1.y * e.x, e.y), Vector3(c0.x * e.x, c0.y * e.x, e.y)]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var va: Vector3 = p[tri[0]]
				var vb: Vector3 = p[tri[1]]
				var vc: Vector3 = p[tri[2]]
				var face =  (vb - va).cross(vc - va)
				if face.length() < 1e-14:
					continue
				var order: Array = tri if face.dot(n[tri[0]] + n[tri[1]] + n[tri[2]]) < 0.0 else [tri[0], tri[2], tri[1]]
				for j: int in order:
					st.set_normal(n[j])
					st.set_uv(Vector2(float(k) / SEGS, (p[j] as Vector3).z * 40.0))
					st.add_vertex(p[j])
	st.generate_tangents()
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m =  StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m
