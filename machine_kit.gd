class_name MachineKit
extends RefCounted

const DIR =  "res://resources/model/props/"

static var _scenes =  {}
static var _meshes =  {}
static var _looks =  {}


static func mesh(file: String, node: String) -> ArrayMesh:
	var key =  file + "/" + node
	if _meshes.has(key):
		return _meshes[key]
	var out =  ArrayMesh.new()
	var top =  _scene(file)
	if top != null:
		var hit =  top.find_child(node, true, false) as MeshInstance3D if node != "" else null
		var list: Array = [hit] if hit != null else (top.find_children("*", "MeshInstance3D", true, false) if node == "" else [])
		out = _merge(list, top, Transform3D.IDENTITY)
	_meshes[key] = out
	return out


static func whole(file: String, size: float) -> ArrayMesh:
	var key =  "%s#%f" % [file, size]
	if _meshes.has(key):
		return _meshes[key]
	var out =  ArrayMesh.new()
	var top =  _scene(file)
	if top != null:
		var box =  MapProp.rest_box(top)
		var s =  size / maxf(box.size[box.get_longest_axis_index()], 0.0001)
		out = _merge(top.find_children("*", "MeshInstance3D", true, false), top, 
			Transform3D(Basis.from_scale(Vector3.ONE * s), - box.get_center() * s))
	_meshes[key] = out
	return out


static func still(parts: Array) -> ArrayMesh:
	var groups =  {}
	var order: Array = []
	for p: Array in parts:
		var m: ArrayMesh = p[0]
		for i in m.get_surface_count():
			var mat =  m.surface_get_material(i)
			if not groups.has(mat):
				groups[mat] = MeshBatch.new()
				order.append(mat)
			(groups[mat] as MeshBatch).add_arrays(m.surface_get_arrays(i), p[1], Vector3.ONE)
	var out =  ArrayMesh.new()
	for mat: Material in order:
		(groups[mat] as MeshBatch).commit(out, mat)
	return out


static func _scene(file: String) -> Node3D:
	if not _scenes.has(file):
		var path =  DIR + file
		var ps =  load(path) as PackedScene if ResourceLoader.exists(path) else null
		_scenes[file] = ps
	var got: PackedScene = _scenes[file]
	return got.instantiate() as Node3D if got != null else null


static func _merge(list: Array, top: Node3D, place: Transform3D) -> ArrayMesh:
	var groups =  {}
	var order: Array = []
	for n: Node in list:
		var mi =  n as MeshInstance3D
		var xf =  place * MapProp._in_frame(mi, top)
		for i in mi.mesh.get_surface_count():
			var mat =  mi.get_active_material(i)
			if not groups.has(mat):
				groups[mat] = MeshBatch.new()
				order.append(mat)
			(groups[mat] as MeshBatch).add_arrays(mi.mesh.surface_get_arrays(i), xf, Vector3.ONE)
	var out =  ArrayMesh.new()
	for mat: Material in order:
		(groups[mat] as MeshBatch).commit(out, _look(mat))
	top.free()
	return out


static func _look(mat: Material) -> Material:
	if _looks.has(mat):
		return _looks[mat]
	var out =  MapProp._look(mat)
	var sm =  out as StandardMaterial3D
	if sm != null and mat.resource_name.begins_with("wood"):
		sm.albedo_texture = MapTextures.texture("fence")
		sm.normal_enabled = true
		sm.normal_texture = MapTextures.normal_texture("fence")
	_looks[mat] = out
	return out
