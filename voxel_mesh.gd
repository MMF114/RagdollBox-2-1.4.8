











class_name VoxelMesh
extends RefCounted

const BODY_SHADER =  preload("res://resources/fx/shaders/body_part.gdshader")
const INTACT_SHADER =  preload("res://resources/fx/shaders/body_part_intact.gdshader")
const HEAD_SHADER =  preload("res://resources/fx/shaders/body_part_head.gdshader")

static var split_head =  false
static var _heads: Array[WeakRef] = []


const VARIATION_BASE =  0.93
const VARIATION_SPAN =  0.13

const MASK32 =  4294967295
const CACHE_MAX =  512

static var _built =  {}
static var _shared =  {}



const FACES =  [
	{"n": Vector3(1, 0, 0), "c": [Vector3i(1, 0, 1), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(1, 1, 1)]}, 
	{"n": Vector3(-1, 0, 0), "c": [Vector3i(0, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 1), Vector3i(0, 1, 0)]}, 
	{"n": Vector3(0, 1, 0), "c": [Vector3i(0, 1, 1), Vector3i(1, 1, 1), Vector3i(1, 1, 0), Vector3i(0, 1, 0)]}, 
	{"n": Vector3(0, -1, 0), "c": [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 0, 1), Vector3i(0, 0, 1)]}, 
	{"n": Vector3(0, 0, 1), "c": [Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(0, 1, 1)]}, 
	{"n": Vector3(0, 0, -1), "c": [Vector3i(1, 0, 0), Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0)]}, 
]





static func hash3(x: int, y: int, z: int, s: int) -> float:
	var h =  (x * 374761393 + y * 668265263 + z * 1274126177 + s * 97531) & MASK32
	h = ((h ^ (h >> 13)) * 1103515245) & MASK32
	h = (h ^ (h >> 16)) & MASK32
	return float(h) / 4294967295.0


static func build(size: Vector3, voxels: Vector3i, color: Color, seed_value: int) -> ArrayMesh:
	var key =  [size, voxels, color, seed_value]
	var live: WeakRef = _shared.get(key)
	if live != null:
		var known =  live.get_ref() as ArrayMesh
		if known != null:
			return known
	var arrays: Variant = _built.get(key)
	if arrays == null:
		arrays = _build_arrays(size, voxels, color, seed_value)
		if _built.size() >= CACHE_MAX:
			_built.clear()
		_built[key] = arrays
	var mesh =  ArrayMesh.new()
	if not ((arrays as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _shared.size() >= CACHE_MAX:
		for k in _shared.keys():
			if (_shared[k] as WeakRef).get_ref() == null:
				_shared.erase(k)
	_shared[key] = weakref(mesh)
	return mesh


static func _build_arrays(size: Vector3, voxels: Vector3i, color: Color, seed_value: int) -> Array:
	var nx =  maxi(1, voxels.x)
	var ny =  maxi(1, voxels.y)
	var nz =  maxi(1, voxels.z)
	var v =  Vector3(size.x / nx, size.y / ny, size.z / nz)
	var origin =  - size * 0.5






	var base =  color.srgb_to_linear()

	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for f in range(FACES.size()):
		var face: Dictionary = FACES[f]
		var n: Vector3 = face.n


		var i_range =  range(nx)
		var j_range =  range(ny)
		var k_range =  range(nz)
		if n.x > 0:
			i_range = [nx - 1]
		elif n.x < 0:
			i_range = [0]
		elif n.y > 0:
			j_range = [ny - 1]
		elif n.y < 0:
			j_range = [0]
		elif n.z > 0:
			k_range = [nz - 1]
		else:
			k_range = [0]

		for i in i_range:
			for j in j_range:
				for k in k_range:
					var variation =  hash3(i * 7 + f, j * 13, k * 17, seed_value + 4)
					var c =  base * (VARIATION_BASE + VARIATION_SPAN * variation)


					c.a = 0.0
					_quad(st, face.c, Vector3i(i, j, k), origin, v, n, c)



	return st.commit_to_arrays()


static func _quad(st: SurfaceTool, corners: Array, cell: Vector3i, origin: Vector3, 
		v: Vector3, normal: Vector3, color: Color) -> void :
	var p: Array[Vector3] = []
	for q in range(4):
		var co: Vector3i = corners[q]
		p.append(Vector3(
			origin.x + (cell.x + co.x) * v.x, 
			origin.y + (cell.y + co.y) * v.y, 
			origin.z + (cell.z + co.z) * v.z))
















	var order =  [0, 1, 2, 0, 2, 3]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(normal) > 0.0:
		order = [0, 2, 1, 0, 3, 2]

	for idx in order:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(p[idx])







static func make_material(head =  false) -> ShaderMaterial:
	var m =  ShaderMaterial.new()
	m.shader = shader_for(head, false)
	if head:
		var live: Array[WeakRef] = []
		for w in _heads:
			if w.get_ref() != null:
				live.append(w)
		live.append(weakref(m))
		_heads = live
	return m


static func shader_for(head: bool, wounded: bool) -> Shader:
	if head and split_head:
		return HEAD_SHADER
	return BODY_SHADER if wounded else INTACT_SHADER


static func set_split_head(on: bool) -> void :
	split_head = on
	for w in _heads:
		var m =  w.get_ref() as ShaderMaterial
		if m != null:
			m.shader = shader_for(true, m.shader == BODY_SHADER)
