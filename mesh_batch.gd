






class_name MeshBatch
extends RefCounted

var verts =  PackedVector3Array()
var normals =  PackedVector3Array()
var uvs =  PackedVector2Array()
var indices =  PackedInt32Array()
var colors =  PackedColorArray()
var colored =  false
var color =  Color.WHITE






const BOX_FACES =  [
	[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], 
	[Vector3.LEFT, Vector3.BACK, Vector3.UP], 
	[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], 
	[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], 
	[Vector3.BACK, Vector3.RIGHT, Vector3.UP], 
	[Vector3.FORWARD, Vector3.LEFT, Vector3.UP], 
]
const QUAD =  [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


func is_empty() -> bool:
	return indices.is_empty()




func add_box(xf: Transform3D, size: Vector3, repeat: Vector2 = Vector2.ONE, tile: float = 0.0, grain =  false) -> void :
	for face in BOX_FACES:
		var n: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		var base =  verts.size()
		var wn =  (xf.basis * n).normalized()
		var lu =  (u * size).abs().length()
		var lv =  (v * size).abs().length()
		for q in QUAD:
			var local: Vector3 = (n * 0.5 + u * (q.x - 0.5) + v * (q.y - 0.5)) * size
			verts.append(xf * local)
			normals.append(wn)
			if colored:
				colors.append(color)
			if tile > 0.0:
				uvs.append(Vector2(q.y * lv, q.x * lu) / tile if grain and lu > lv else Vector2(q.x * lu, - q.y * lv) / tile)
			else:

				uvs.append(Vector2(q.x * repeat.x, 1.0 - q.y * repeat.y))

		indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])





func add_arrays(arrays: Array, xf: Transform3D, scale: Vector3, repeat: Vector2 = Vector2.ONE) -> void :
	var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var src_uv = arrays[Mesh.ARRAY_TEX_UV]
	var src_i = arrays[Mesh.ARRAY_INDEX]
	var base =  verts.size()
	var inv =  Vector3(_inv(scale.x), _inv(scale.y), _inv(scale.z))
	for i in range(src_v.size()):
		verts.append(xf * (src_v[i] * scale))
		normals.append((xf.basis * (src_n[i] * inv)).normalized())
		if colored:
			colors.append(color)
		var uv: Vector2 = src_uv[i] if src_uv != null and i < (src_uv as PackedVector2Array).size() else Vector2.ZERO
		uvs.append(Vector2(uv.x * repeat.x, 1.0 - (1.0 - uv.y) * repeat.y))
	var flip =  scale.x * scale.y * scale.z < 0.0
	if src_i == null or (src_i as PackedInt32Array).is_empty():
		for i in range(0, src_v.size(), 3):
			if flip:
				indices.append_array([base + i, base + i + 2, base + i + 1])
			else:
				indices.append_array([base + i, base + i + 1, base + i + 2])
		return
	var idx: PackedInt32Array = src_i
	for i in range(0, idx.size(), 3):
		if flip:
			indices.append_array([base + idx[i], base + idx[i + 2], base + idx[i + 1]])
		else:
			indices.append_array([base + idx[i], base + idx[i + 1], base + idx[i + 2]])


func append_batch(other: MeshBatch) -> void :
	var base =  verts.size()
	var start =  indices.size()
	verts.append_array(other.verts)
	normals.append_array(other.normals)
	uvs.append_array(other.uvs)
	indices.append_array(other.indices)
	if base > 0:
		for i in range(start, indices.size()):
			indices[i] += base



func commit(mesh: ArrayMesh, material: Material) -> void :
	if is_empty():
		return
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	if colored and colors.size() == verts.size():
		arrays[Mesh.ARRAY_COLOR] = colors
	var bm =  material as BaseMaterial3D
	if bm != null and bm.normal_enabled and not bm.uv1_triplanar:
		var st =  SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.generate_tangents()
		arrays = st.commit_to_arrays()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


static func _inv(s: float) -> float:
	return 1.0 / s if absf(s) > 1e-06 else 0.0
