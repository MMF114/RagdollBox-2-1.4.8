class_name ArmorKit
extends RefCounted

enum Slot{BODY, HEAD}
enum Mat{SOFT, PLATE, STEEL}

const DIR =  "res://resources/model/armor/"

const BUILTIN_DEFS =  {
	"armor_light": {"name": "轻型防弹衣", "slot": Slot.BODY, "mat": Mat.SOFT, "parts": ["chestL"], 
		"rating": 0.8, "hp": 55.0, "reduce": 0.04, "kg": 2.6, "ergo": -3, 
		"inner": Color8(201, 166, 74)}, 
	"armor_mid": {"name": "防弹衣", "slot": Slot.BODY, "mat": Mat.SOFT, "parts": ["chestL", "uarmL", "uarmR"], 
		"rating": 0.9, "hp": 80.0, "reduce": 0.07, "kg": 4.8, "ergo": -6, 
		"inner": Color8(201, 166, 74)}, 
	"armor_vest": {"name": "战术防弹衣", "slot": Slot.BODY, "mat": Mat.PLATE, "parts": ["chestL"], 
		"rating": 1.2, "hp": 120.0, "reduce": 0.11, "kg": 8.5, "ergo": -10, 
		"inner": Color8(184, 182, 174)}, 
	"armor_heavy": {"name": "重型防弹衣", "slot": Slot.BODY, "mat": Mat.PLATE, "parts": ["chestL"], 
		"rating": 1.8, "hp": 260.0, "reduce": 0.15, "kg": 14.0, "ergo": -18, 
		"inner": Color8(184, 182, 174)}, 
	"helmet_nv": {"name": "头戴式双眼夜视仪", "slot": Slot.HEAD, "mat": Mat.SOFT, "parts": ["head"], 
		"rating": 0.35, "hp": 12.0, "reduce": 0.02, "kg": 0.9, "ergo": -2, 
		"inner": Color8(42, 42, 42)}, 
	"helmet_steel": {"name": "旧式钢盔", "slot": Slot.HEAD, "mat": Mat.STEEL, "parts": ["head"], 
		"rating": 0.56, "hp": 40.0, "reduce": 0.05, "kg": 1.4, "ergo": -3, 
		"inner": Color8(154, 156, 160)}, 
	"helmet_riot": {"name": "武警头盔", "slot": Slot.HEAD, "mat": Mat.PLATE, "parts": ["head"], 
		"rating": 0.8, "hp": 50.0, "reduce": 0.07, "kg": 1.5, "ergo": -3, 
		"inner": Color8(201, 166, 74)}, 
	"helmet_riot_visor": {"name": "武警头盔（带面罩）", "slot": Slot.HEAD, "mat": Mat.PLATE, "parts": ["head"], 
		"rating": 0.8, "hp": 60.0, "reduce": 0.09, "kg": 2.1, "ergo": -5, 
		"inner": Color8(201, 166, 74)}, 
	"helmet_tactical": {"name": "战术头盔", "slot": Slot.HEAD, "mat": Mat.PLATE, "parts": ["head"], 
		"rating": 0.82, "hp": 55.0, "reduce": 0.08, "kg": 1.4, "ergo": -2, 
		"inner": Color8(201, 166, 74)}, 
	"helmet_heavy": {"name": "重型头盔", "slot": Slot.HEAD, "mat": Mat.STEEL, "parts": ["head"], 
		"rating": 1.05, "hp": 100.0, "reduce": 0.13, "kg": 3.4, "ergo": -8, 
		"inner": Color8(154, 156, 160)}, 
}

const BUILTIN_ORDER =  ["armor_light", "armor_mid", "armor_vest", "armor_heavy", 
	"helmet_nv", "helmet_steel", "helmet_riot", "helmet_riot_visor", "helmet_tactical", "helmet_heavy"]
const SLOT_NAMES =  ["防弹衣", "头盔"]
const MAT_NAMES =  ["软质", "插板", "钢"]

const SPEED_PER_KG =  0.012
const JUMP_PER_KG =  0.008
const DRAIN_PER_KG =  0.04
const REGEN_PER_KG =  0.01
const HANDLING_PER_ERGO =  0.01
const SWAY_PER_ERGO =  0.02

static var DEFS: Dictionary = BUILTIN_DEFS.duplicate(true)
static var ORDER: Array = BUILTIN_ORDER.duplicate()
static var _meshes =  {}
static var _tris =  {}


static func use_mods(rows: Dictionary) -> void :
	DEFS = BUILTIN_DEFS.duplicate(true)
	ORDER = BUILTIN_ORDER.duplicate()
	_meshes.clear()
	_tris.clear()
	for id: String in rows:
		DEFS[id] = rows[id]
		if not ORDER.has(id) and ORDER.size() < 250:
			ORDER.append(id)


static func is_mod(id: String) -> bool:
	return def(id).has("mod")


static func ids_in(slot: int) -> Array:
	var out =  []
	for id in ORDER:
		if int(DEFS[id].slot) == slot:
			out.append(id)
	return out


static func has(id: String) -> bool:
	return DEFS.has(id)


static func def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func index_of(id: String) -> int:
	return ORDER.find(id)


static func id_at(i: int) -> String:
	return ORDER[i] if i >= 0 and i < ORDER.size() else ""


static func slot_of(id: String) -> int:
	return int(def(id).get("slot", -1))


static func display_name(id: String) -> String:
	var d =  def(id)
	if d.has("mod_name"):
		return ModContent.text(d.mod_name)
	return str(d.get("name", id))


static func mesh(id: String, part: String) -> Mesh:
	var key =  id + "__" + part
	if _meshes.has(key):
		return _meshes[key]
	var m: Mesh = null
	var models: Dictionary = def(id).get("models", {})
	if models.has(part):
		m = _mod_mesh(def(id), part)
	else:
		var src =  str(def(id).get("mesh_of", id))
		var path =  DIR + src + "__" + part + ".res"
		m = load(path) as Mesh if ResourceLoader.exists(path) else null
	_meshes[key] = m
	return m


static func _mod_mesh(d: Dictionary, part: String) -> Mesh:
	var sc =  ModAssets.scene(str(d.models[part]))
	if sc == null:
		return null
	var inst =  sc.instantiate()
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var off: Vector3 = d.get("offset", Vector3.ZERO)
	if str(d.get("space", "body")) == "body":
		off -= DollGeometry.PARTS[part].rest_center
	var xf =  Transform3D(Basis.from_scale(Vector3.ONE * float(d.get("scale", 1.0))), off)
	var any =  [false]
	_bake(inst, xf, st, any)
	inst.free()
	return st.commit() if any[0] else null


static func _bake(n: Node, xf: Transform3D, st: SurfaceTool, any: Array) -> void :
	var here =  xf * (n as Node3D).transform if n is Node3D and n.get_parent() != null else xf
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi =  n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var arr =  mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var mat =  mi.get_active_material(s) as BaseMaterial3D
			var tint =  mat.albedo_color if mat != null else Color.WHITE
			var img: Image = null
			if mat != null and mat.albedo_texture != null:
				img = mat.albedo_texture.get_image()
				if img != null and img.is_compressed():
					img.decompress()
			var order: PackedInt32Array = idx if not idx.is_empty() else PackedInt32Array(range(verts.size()))
			for i in order:
				var c =  tint
				if i < cols.size():
					c *= cols[i]
				if img != null and i < uvs.size():
					var uv =  uvs[i]
					c *= img.get_pixel(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1), 
						clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
				st.set_color(Color(c.r, c.g, c.b, 1.0))
				if i < norms.size():
					st.set_normal((here.basis * norms[i]).normalized())
				st.set_uv(Vector2.ZERO)
				st.add_vertex(here * verts[i])
			any[0] = true
	for c in n.get_children():
		_bake(c, here, st, any)


static func prop_mesh(id: String) -> ArrayMesh:
	var key =  id + "__prop"
	if _meshes.has(key):
		return _meshes[key]
	var c =  prop_center(id)
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in def(id).get("parts", []):
		var m =  mesh(id, str(part))
		if m == null:
			continue
		var rest: Vector3 = DollGeometry.PARTS[part].rest_center
		for s in m.get_surface_count():
			st.append_from(m, s, Transform3D(Basis(), rest - c))
	var out =  st.commit()
	_meshes[key] = out
	return out


static func prop_center(id: String) -> Vector3:
	var box =  AABB()
	var first =  true
	for part in def(id).get("parts", []):
		var m =  mesh(id, str(part))
		if m == null:
			continue
		var b =  Transform3D(Basis(), DollGeometry.PARTS[part].rest_center) * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box.get_center()


static func tris(id: String, only =  "") -> TriangleMesh:
	var key =  id + "__" + only
	if _tris.has(key):
		return _tris[key]
	var faces =  PackedVector3Array()
	for part in def(id).get("parts", []):
		if only != "" and str(part) != only:
			continue
		var m =  mesh(id, str(part))
		if m == null:
			continue
		var rest: Vector3 = DollGeometry.PARTS[part].rest_center
		for s in m.get_surface_count():
			var arr =  m.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx != null and (idx as PackedInt32Array).size() > 0:
				for i in idx:
					faces.append(verts[i] + rest)
			else:
				for v in verts:
					faces.append(v + rest)
	var tm =  TriangleMesh.new()
	if faces.is_empty() or not tm.create_from_faces(faces):
		tm = null
	_tris[key] = tm
	return tm


static func reaches(attach: String) -> Array:
	match attach:
		"chestL":
			return ["pelvis", "waist", "chestL", "chestU"]
		"head":
			return ["head", "neck"]
	return [attach]


static func kg_of(ids: Array) -> float:
	var kg =  0.0
	for id in ids:
		kg += float(def(str(id)).get("kg", 0.0))
	return kg


static func ergo_of(ids: Array) -> int:
	var e =  0
	for id in ids:
		e += int(def(str(id)).get("ergo", 0))
	return e


static func speed_mul(kg: float) -> float:
	return maxf(0.5, 1.0 - SPEED_PER_KG * kg)


static func jump_mul(kg: float) -> float:
	return maxf(0.5, 1.0 - JUMP_PER_KG * kg)


static func drain_mul(kg: float) -> float:
	return 1.0 + DRAIN_PER_KG * kg


static func regen_mul(kg: float) -> float:
	return maxf(0.3, 1.0 - REGEN_PER_KG * kg)


static func handling_mul(ergo: int) -> float:
	return maxf(0.4, 1.0 + HANDLING_PER_ERGO * ergo)


static func sway_mul(ergo: int) -> float:
	return 1.0 - SWAY_PER_ERGO * ergo


static func stat_rows(id: String) -> Array:
	var d =  def(id)
	if d.is_empty():
		return []
	return [
		["类型", SLOT_NAMES[int(d.slot)]], 
		["材质", MAT_NAMES[int(d.mat)]], 
		["防护", "%.2f" % float(d.rating)], 
		["耐久", "%d" % roundi(float(d.hp))], 
		["减伤", "%d%%" % roundi(float(d.reduce) * 100.0)], 
		["重量", "%.1f kg" % float(d.kg)], 
		["人机工效", "%d" % int(d.ergo)], 
	]
