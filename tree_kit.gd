class_name TreeKit
extends RefCounted

const DIR =  "res://resources/world/trees/"
const META_PATH =  DIR + "trees.json"
const BARK_SHADER =  preload("res://resources/fx/shaders/tree_bark.gdshader")
const LEAF_SHADER =  preload("res://resources/fx/shaders/tree_leaf.gdshader")
const IMPOSTOR_SHADER =  preload("res://resources/fx/shaders/tree_impostor.gdshader")
const VARIANTS =  3
const FRAMES =  8
const SURFACE =  "wood"

const KINDS =  {
	"tree_broadleaf": {"name": "阔叶树", "species": "broadleaf", "bark": "broad", "leaves": "leaves_broad", 
		"tint": Color(1.0, 1.0, 1.0), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.55, 
		"translucency": Color(0.5, 0.62, 0.22), "clear": 1.0}, 
	"tree_birch": {"name": "白桦", "species": "birch", "bark": "birch", "leaves": "leaves_birch", 
		"tint": Color(1.0, 1.0, 1.0), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.0, 
		"translucency": Color(0.6, 0.7, 0.25), "clear": 0.6}, 
	"tree_spruce": {"name": "云杉", "species": "spruce", "bark": "spruce", "leaves": "needles_spruce", 
		"tint": Color(1.0, 1.0, 1.0), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.25, 
		"translucency": Color(0.2, 0.3, 0.12), "clear": 2.2}, 
	"tree_dead": {"name": "枯树", "species": "dead", "bark": "broad", "leaves": "", 
		"tint": Color(0.86, 0.84, 0.82), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.3, 
		"translucency": Color(0.0, 0.0, 0.0), "clear": 0.5}, 
	"tree_bush": {"name": "灌木丛", "species": "bush", "bark": "broad", "leaves": "leaves_broad", 
		"tint": Color(0.9, 0.85, 0.8), "leaf_tint": Color(0.86, 0.95, 0.84), "moss": 0.0, 
		"translucency": Color(0.45, 0.55, 0.2), "lod": 0.6, "cull": 220.0, "clear": 1.0}, 
	"tree_shrub": {"name": "圆形灌木", "species": "shrub", "bark": "broad", "leaves": "leaves_small", 
		"tint": Color(0.9, 0.85, 0.8), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.0, 
		"translucency": Color(0.32, 0.42, 0.14), "lod": 0.6, "cull": 220.0, "clear": 0.9}, 
	"tree_deadbush": {"name": "枯灌木", "species": "deadbush", "bark": "broad", "leaves": "", 
		"tint": Color(0.8, 0.78, 0.74), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.0, 
		"translucency": Color(0.0, 0.0, 0.0), "lod": 0.6, "cull": 160.0, "clear": 0.5}, 
	"plant_fern": {"name": "蕨类", "species": "fern", "bark": "", "leaves": "fern_fronds", 
		"tint": Color(1.0, 1.0, 1.0), "leaf_tint": Color(0.95, 1.0, 0.8), "moss": 0.0, 
		"translucency": Color(0.4, 0.5, 0.15), "lod": 0.45, "cull": 110.0, "clear": 0.9}, 
	"plant_tallgrass": {"name": "高草丛", "species": "tallgrass", "bark": "", "leaves": "tallgrass", 
		"tint": Color(1.0, 1.0, 1.0), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.0, 
		"translucency": Color(0.5, 0.55, 0.22), "lod": 0.4, "cull": 120.0, "shadow": false, "clear": 0.35}, 
	"plant_flowers": {"name": "野花丛", "species": "flowers", "bark": "", "leaves": "flowers", 
		"tint": Color(1.0, 1.0, 1.0), "leaf_tint": Color(1.0, 1.0, 1.0), "moss": 0.0, 
		"translucency": Color(0.45, 0.5, 0.25), "lod": 0.35, "cull": 90.0, "shadow": false, "hue": 0.05}, 
}

static var _meta =  {}
static var _meshes =  {}
static var _mats =  {}
static var _impostors =  {}
static var _wind_dir =  Vector2(0.85, 0.53)
static var _wind_on =  true


static func is_tree(id: String) -> bool:
	return KINDS.has(id)


static func ids() -> Array[String]:
	var out: Array[String] = []
	for id in KINDS:
		out.append(str(id))
	return out


static func display_name(id: String) -> String:
	if not KINDS.has(id):
		return id
	return Lang.t(str((KINDS[id] as Dictionary).name))


static func collides(id: String) -> bool:
	return not capsules(id, 0).is_empty()


static func species(id: String) -> String:
	return str((KINDS[id] as Dictionary).species)


static func lod_scale(id: String) -> float:
	return float((KINDS[id] as Dictionary).get("lod", 1.0))


static func cull(id: String) -> float:
	return float((KINDS[id] as Dictionary).get("cull", 0.0))


static func clear_radius(id: String) -> float:
	return float((KINDS[id] as Dictionary).get("clear", 0.0))


static func shadows(id: String) -> bool:
	return bool((KINDS[id] as Dictionary).get("shadow", true))


static func has_bark(id: String) -> bool:
	return str((KINDS[id] as Dictionary).bark) != ""


static func assign(m: ArrayMesh, bark: Material, leaf: Material, id: String) -> void :
	var si =  0
	if has_bark(id):
		m.surface_set_material(0, bark)
		si = 1
	if str((KINDS[id] as Dictionary).leaves) != "" and m.get_surface_count() > si:
		m.surface_set_material(si, leaf)


static func meta(id: String, v: int) -> Dictionary:
	if _meta.is_empty():
		var f =  FileAccess.open(META_PATH, FileAccess.READ)
		if f == null:
			return {}
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			_meta = parsed
	var sp = _meta.get(species(id))
	if not (sp is Dictionary):
		return {}
	var vs = (sp as Dictionary).get("variants")
	if not (vs is Array) or (vs as Array).is_empty():
		return {}
	var row = (vs as Array)[clampi(v, 0, (vs as Array).size() - 1)]
	return row if row is Dictionary else {}


static func capsules(id: String, v: int) -> Array:
	var m =  meta(id, v)
	return m.get("capsules", []) if m.get("capsules") is Array else []


static func variant_of(id: String, origin: Vector3, d: Dictionary) -> int:
	if d.has("v"):
		return clampi(int(MapBuilder.num_of(d.v, 0)), 0, VARIANTS - 1)
	var h =  (roundi(origin.x * 10.0) * 73856093) ^ (roundi(origin.z * 10.0) * 19349663) ^ (id.length() * 83492791)
	return posmod(h, VARIANTS)


static func mesh(id: String, v: int, lod: int) -> ArrayMesh:
	var key =  "%s|%d|%d" % [id, v, lod]
	if _meshes.has(key):
		return _meshes[key]
	var path =  DIR + "mesh/%s_%d_%d.res" % [species(id), v, lod]
	if not ResourceLoader.exists(path):
		return null
	var m =  load(path) as ArrayMesh
	if m == null:
		return null
	assign(m, bark_material(id) if has_bark(id) else null, leaf_material(id) if str((KINDS[id] as Dictionary).leaves) != "" else null, id)
	_meshes[key] = m
	return m


static func bark_material(id: String) -> ShaderMaterial:
	var key =  "bark|" + id
	if _mats.has(key):
		return _mats[key]
	var k: Dictionary = KINDS[id]
	var mat =  ShaderMaterial.new()
	mat.shader = BARK_SHADER
	mat.set_shader_parameter("albedo_tex", load(DIR + "bark_%s.png" % str(k.bark)))
	mat.set_shader_parameter("normal_tex", load(DIR + "bark_%s_n.png" % str(k.bark)))
	mat.set_shader_parameter("tint", k.tint)
	mat.set_shader_parameter("moss", float(k.moss))
	_wind(mat)
	_mats[key] = mat
	return mat


static func leaf_material(id: String) -> ShaderMaterial:
	var key =  "leaf|" + id
	if _mats.has(key):
		return _mats[key]
	var k: Dictionary = KINDS[id]
	var mat =  ShaderMaterial.new()
	mat.shader = LEAF_SHADER
	mat.set_shader_parameter("leaf_tex", load(DIR + "%s.png" % str(k.leaves)))
	mat.set_shader_parameter("tint", k.leaf_tint)
	mat.set_shader_parameter("translucency", k.translucency)
	mat.set_shader_parameter("hue_var", float(k.get("hue", 0.16)))
	_wind(mat)
	_mats[key] = mat
	return mat


static func impostor(id: String) -> Dictionary:
	if _impostors.has(id):
		return _impostors[id]
	var sp =  species(id)
	var path =  DIR + "impostor_%s.png" % sp
	if not ResourceLoader.exists(path):
		_impostors[id] = {}
		return {}
	var k: Dictionary = KINDS[id]
	var info: Array[Vector2] = []
	var biggest =  1.0
	var top =  1.0
	for v in VARIANTS:
		var m =  meta(id, v)
		var fr = m.get("frame")
		var size =  1.0
		var cy =  0.5
		if fr is Array and (fr as Array).size() >= 2:
			size = float(fr[0])
			cy = float(fr[1])
		info.append(Vector2(size, cy))
		biggest = maxf(biggest, size)
		top = maxf(top, cy + size * 0.5)
	while info.size() < 4:
		info.append(info[0])
	var mat =  ShaderMaterial.new()
	mat.shader = IMPOSTOR_SHADER
	mat.set_shader_parameter("atlas", load(path))
	mat.set_shader_parameter("frames", float(FRAMES))
	mat.set_shader_parameter("rows", float(VARIANTS))
	mat.set_shader_parameter("frame_info", PackedVector2Array(info))
	mat.set_shader_parameter("tint", k.leaf_tint)
	mat.set_shader_parameter("translucency", (k.translucency as Color) * 0.6)
	mat.set_shader_parameter("hue_var", float(k.get("hue", 0.16)))
	var arr =  []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var quad =  ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	quad.surface_set_material(0, mat)
	var half =  biggest * 0.5 * 1.6
	quad.custom_aabb = AABB(Vector3( - half, -0.5, - half), Vector3(half * 2.0, top * 1.6 + 1.0, half * 2.0))
	var out =  {"mesh": quad, "material": mat}
	_impostors[id] = out
	return out


static func set_wind(dir: Vector2, on: bool) -> void :
	if dir.length() > 0.01:
		_wind_dir = dir.normalized()
	_wind_on = on
	for k in _mats:
		_wind(_mats[k] as ShaderMaterial)


static func _wind(mat: ShaderMaterial) -> void :
	mat.set_shader_parameter("wind_noise", GrassField._wind_noise())
	mat.set_shader_parameter("wind_dir", _wind_dir)
	mat.set_shader_parameter("wind_on", 1.0 if _wind_on else 0.0)


static func preview(id: String, v: int = 0) -> Node3D:
	var root =  Node3D.new()
	root.name = id
	var src =  load(DIR + "mesh/%s_%d_1.res" % [species(id), v]) as ArrayMesh
	if src == null:
		return root
	var k: Dictionary = KINDS[id]
	var m =  src.duplicate() as ArrayMesh
	var bark: StandardMaterial3D = null
	if has_bark(id):
		bark = StandardMaterial3D.new()
		bark.albedo_texture = load(DIR + "bark_%s.png" % str(k.bark))
		bark.albedo_color = k.tint
		bark.roughness = 0.9
	var leaf: StandardMaterial3D = null
	if str(k.leaves) != "":
		leaf = StandardMaterial3D.new()
		leaf.albedo_texture = load(DIR + "%s.png" % str(k.leaves))
		leaf.albedo_color = k.leaf_tint
		leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		leaf.alpha_scissor_threshold = 0.45
		leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
		leaf.roughness = 0.8
	assign(m, bark, leaf, id)
	var mi =  MeshInstance3D.new()
	mi.name = "Tree"
	mi.mesh = m
	root.add_child(mi)
	return root
