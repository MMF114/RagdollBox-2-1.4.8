class_name GunSkin
extends RefCounted

enum Fin{KEEP, PATTERN, PAINT, GOLD, DARK, CASE, WOOD, ETCH, POLISH, FADE, SPRAY, ALLOY}

const SHADER =  preload("res://resources/fx/shaders/gun_skin.gdshader")
const DIR =  "res://resources/weapons/skins/"
const ROLES =  ["body", "furniture", "mag", "metal", "part"]
const WHOLE =  "coat"
const LAYERS =  ["coat1", "coat2"]
const FREE =  ["coat_black", "coat_fde", "coat_od"]
const COATS =  {
	"coat_woodland": {"slot": "coat", "kind": "coat", "name": "林地迷彩", "kg": 0.0, 
		"tex": "woodland", "tile": 0.34, "all": [Fin.PATTERN]}, 
	"coat_digital": {"slot": "coat", "kind": "coat", "name": "城市数码", "kg": 0.0, 
		"tex": "digital", "tile": 0.3, "all": [Fin.PATTERN]}, 
	"coat_tiger": {"slot": "coat", "kind": "coat", "name": "沙漠虎纹", "kg": 0.0, 
		"tex": "tiger", "tile": 0.34, "all": [Fin.PATTERN]}, 
	"coat_gold": {"slot": "coat", "kind": "coat", "name": "黄金", "kg": 0.0, 
		"tex": "gold", "tile": 0.26, "gold": true, "all": [Fin.GOLD, true]}, 
	"coat_black": {"slot": "coat", "kind": "coat", "name": "哑光黑", "kg": 0.0, "all": [Fin.PAINT, Color(0.055, 0.055, 0.06)]}, 
	"coat_grey": {"slot": "coat", "kind": "coat", "name": "狼灰", "kg": 0.0, "all": [Fin.PAINT, Color(0.33, 0.35, 0.37)]}, 
	"coat_white": {"slot": "coat", "kind": "coat", "name": "雪地白", "kg": 0.0, "all": [Fin.PAINT, Color(0.8, 0.81, 0.8)]}, 
	"coat_od": {"slot": "coat", "kind": "coat", "name": "橄榄绿", "kg": 0.0, "all": [Fin.PAINT, Color(0.27, 0.29, 0.18)]}, 
	"coat_fde": {"slot": "coat", "kind": "coat", "name": "沙漠土", "kg": 0.0, "all": [Fin.PAINT, Color(0.52, 0.43, 0.3)]}, 
	"coat_coyote": {"slot": "coat", "kind": "coat", "name": "狼棕", "kg": 0.0, "all": [Fin.PAINT, Color(0.4, 0.31, 0.2)]}, 
	"coat_navy": {"slot": "coat", "kind": "coat", "name": "海军蓝", "kg": 0.0, "all": [Fin.PAINT, Color(0.11, 0.15, 0.25)]}, 
	"coat_crimson": {"slot": "coat", "kind": "coat", "name": "猩红", "kg": 0.0, "all": [Fin.PAINT, Color(0.48, 0.06, 0.06)]}, 
	"coat_pink": {"slot": "coat", "kind": "coat", "name": "樱花粉", "kg": 0.0, "all": [Fin.PAINT, Color(0.86, 0.56, 0.63)]}, 
}
const SKINS =  {
	"skin_ranger": {"slot": "skin", "kind": "skin", "name": "林地游骑兵", "kg": 0.0, 
		"tex": "woodland", "tile": 0.34, 
		"body": [Fin.PATTERN], "furniture": [Fin.PAINT, Color(0.29, 0.31, 0.2)], "mag": [Fin.PAINT, Color(0.5, 0.45, 0.32)], 
		"metal": [Fin.KEEP], "part": [Fin.PAINT, Color(0.29, 0.31, 0.2)]}, 
	"skin_ghost": {"slot": "skin", "kind": "skin", "name": "城市幽灵", "kg": 0.0, 
		"tex": "digital", "tile": 0.3, 
		"body": [Fin.PATTERN], "furniture": [Fin.PAINT, Color(0.5, 0.52, 0.55)], "mag": [Fin.PAINT, Color(0.3, 0.33, 0.37)], 
		"metal": [Fin.KEEP], "part": [Fin.PAINT, Color(0.5, 0.52, 0.55)]}, 
	"skin_dune": {"slot": "skin", "kind": "skin", "name": "沙暴", "kg": 0.0, 
		"tex": "tiger", "tile": 0.34, 
		"body": [Fin.PAINT, Color(0.6, 0.5, 0.35)], "furniture": [Fin.PATTERN], "mag": [Fin.PAINT, Color(0.29, 0.22, 0.15)], 
		"metal": [Fin.KEEP], "part": [Fin.PAINT, Color(0.6, 0.5, 0.35)]}, 
	"skin_gilded": {"slot": "skin", "kind": "skin", "name": "鎏金典藏", "kg": 0.0, 
		"tex": "gold", "tile": 0.26, "gold": true, 
		"body": [Fin.GOLD, true], "furniture": [Fin.KEEP], "mag": [Fin.GOLD, false], "metal": [Fin.DARK], 
		"part": [Fin.GOLD, false]}, 
	"skin_marsh": {"slot": "skin", "kind": "skin", "name": "沼泽猎手", "kg": 0.0, 
		"only": "shotgun", "tex": "marsh", "tile": 0.3, 
		"body": [Fin.PATTERN], "furniture": [Fin.PATTERN], "mag": [Fin.PATTERN], "metal": [Fin.PAINT, Color(0.06, 0.06, 0.065)], 
		"part": [Fin.PATTERN]}, 
	"skin_casehard": {"slot": "skin", "kind": "skin", "name": "渗碳胡桃", "kg": 0.0, 
		"only": "shotgun", "tex": "casehard", "tile": 0.22, 
		"body": [Fin.CASE, "casehard"], "furniture": [Fin.WOOD, "walnut"], "mag": [Fin.CASE, "casehard"], "metal": [Fin.DARK], 
		"part": [Fin.CASE, "casehard"]}, 
	"skin_riot": {"slot": "skin", "kind": "skin", "name": "防暴橙", "kg": 0.0, 
		"only": "shotgun", 
		"body": [Fin.PAINT, Color(0.06, 0.06, 0.065)], "furniture": [Fin.PAINT, Color(0.9, 0.36, 0.04)], 
		"mag": [Fin.PAINT, Color(0.9, 0.36, 0.04)], "metal": [Fin.KEEP], "part": [Fin.PAINT, Color(0.06, 0.06, 0.065)]}, 
	"skin_damascus": {"slot": "skin", "kind": "skin", "name": "大马士革", "kg": 0.0, 
		"only": "Kukri", "tile": 0.11, 
		"body": [Fin.ETCH, "damascus"], "edge": [Fin.ETCH, "damascus", true], 
		"furniture": [Fin.WOOD, "horn"], "metal": [Fin.POLISH, Color(0.8, 0.6, 0.32)]}, 
	"skin_rdb2": {"slot": "skin", "kind": "skin", "name": "RDB2 纪念版", "kg": 0.0, 
		"only": "M1911", "tile": 0.07, 
		"body": [Fin.PAINT, Color(0.07, 0.07, 0.075)], "furniture": [Fin.WOOD, "g10"], "mag": [Fin.DARK], 
		"metal": [Fin.POLISH, Color(0.74, 0.74, 0.73)], "part": [Fin.PAINT, Color(0.07, 0.07, 0.075)], 
		"sticker": {"tex": "sticker_icon", "on": "body", "at": [-0.04, -0.003], "half": 0.0073, "tilt": -5.0, "x": 0.0118}}, 
	"skin_fade": {"slot": "skin", "kind": "skin", "name": "幻彩渐变", "kg": 0.0, 
		"only": "Glock17", "fade": Vector4(0.086, 0.186, -3.5, 1.0), "fade_with": {"glock_sup": Vector4(0.086, 0.383, -3.5, 1.0)}, 
		"body": [Fin.FADE, "fade_ramp"], "furniture": [Fin.KEEP], "mag": [Fin.KEEP], "metal": [Fin.KEEP], "part": [Fin.KEEP], 
		"zones": [["part_glock_sup", "", [Fin.FADE, "fade_ramp"]], ["magwell", "", [Fin.KEEP]], 
			["muzzle_mesh", "machined", [Fin.POLISH, Color(0.78, 0.78, 0.8)]], 
			["body_mesh", "parkerized", [Fin.POLISH, Color(0.86, 0.1, 0.22)], -0.093, [Fin.POLISH, Color(0.78, 0.78, 0.8)]]]}, 
	"skin_alloy": {"slot": "skin", "kind": "skin", "name": "合金黑", "kg": 0.0, 
		"only": "CoachGun", "tex": "brushed", "tile": 0.22, 
		"body": [Fin.ALLOY, Color(0.3, 0.3, 0.32), true], "furniture": [Fin.WOOD, "ebony"], 
		"mag": [Fin.ALLOY, Color(0.36, 0.36, 0.38)], "metal": [Fin.ALLOY, Color(0.36, 0.36, 0.38)], 
		"part": [Fin.ALLOY, Color(0.36, 0.36, 0.38)], 
		"zones": [["", "edge steel", [Fin.POLISH, Color(0.8, 0.8, 0.82)]], ["", "engraving", [Fin.POLISH, Color(0.86, 0.86, 0.87)]], 
			["", "stainless", [Fin.POLISH, Color(0.8, 0.8, 0.82)]]]}, 
	"skin_whitepaint": {"slot": "skin", "kind": "skin", "name": "白色喷漆", "kg": 0.0, 
		"only": "MAC10", "tex": "spray", "tile": 0.12, 
		"body": [Fin.SPRAY, Color(0.77, 0.76, 0.73)], "furniture": [Fin.SPRAY, Color(0.77, 0.76, 0.73)], 
		"mag": [Fin.KEEP], "metal": [Fin.KEEP], "part": [Fin.KEEP], 
		"zones": [["charging", "", [Fin.KEEP]], ["safety", "", [Fin.KEEP]], ["selector", "", [Fin.KEEP]], 
			["trigger", "", [Fin.KEEP]], ["magazine", "", [Fin.KEEP]], ["bolt", "", [Fin.KEEP]], ["muzzle", "", [Fin.KEEP]], 
			["frontstrap", "", [Fin.KEEP]], ["sight", "", [Fin.SPRAY, Color(0.77, 0.76, 0.73), true]], 
			["", "folded edge", [Fin.SPRAY, Color(0.77, 0.76, 0.73), true]]]}, 
}
const KEEP =  ["glass", "lens", "coating", "optic", "reticle", "sight", "inlay", "insert", "mark", "paint", "ivory", "brass", 
	"copper", "primer", "bullet", "cartridge", "rubber", "buttpad", "nylon", "stitch", "leather", "string", "arrow", 
	"vane", "shaft", "nock", "recess", "shadow", "medallion", "emit", "pictogram"]
const KEEP_WORDS =  ["red", "white", "case", "gold", "text"]
const PART_KEEP =  ["ink", "fineink", "yellow", "green", "led", "silver", "amber", "shellred"]
const MAG_NODES =  ["magazine"]
const METAL_NODES =  ["barrel", "muzzle", "bolt", "charging", "trigger", "hammer", "safety", "selector", "latch", "release", 
	"pin", "spring", "gas", "ejector", "extractor", "sight", "rail", "lever", "screw", "stop", "decock", "cylinder", 
	"crane", "rod", "handle", "bipod", "controls"]
const FURNITURE_MATS =  ["wood", "walnut", "laminate", "birch", "varnish", "polymer", "grip", "stock", "composite", "limb", 
	"webbing", "handguard"]
const LAYOUT =  {
	"AK47": {"front": -0.225, "rules": [["", "machined steel", "metal"]]}, 
	"M16": {"front": -0.282, "rules": [["", "machined steel", "metal"]]}, 
	"SVD": {"front": -0.228, "rules": [["", "machined steel", "metal"]]}, 
	"M870": {"front": -0.03, "rules": [["pump", "blued", "metal"], ["stock", "", "furniture"], ["", "dark machined steel", "metal"]]}, 
	"AA12": {"rules": [["round", "", "keep"], ["lowerframe", "", "metal"], ["body_mesh", "polymer", "body"], 
		["seams", "polymer", "body"], ["body_mesh", "", "metal"], ["seams", "", "metal"]]}, 
	"CoachGun": {"rules": [["hull", "", "keep"], ["shell", "", "keep"], ["chamber", "", "keep"], ["rib", "", "metal"]]}, 
	"AUG": {"rules": [["foregrip", "", "furniture"], ["charging", "", "metal"], ["optic", "", "metal"], 
		["", "olive polymer", "body"], ["", "olive edge", "body"]]}, 
	"Glock17": {"rules": [["bolt", "", "body"], ["", "parkerized", "metal"], ["", "machined", "metal"]]}, 
	"DesertEagle": {"rules": [["slide_mesh", "", "body"], ["frontsight", "", "metal"]]}, 
	"Beretta92FS": {"rules": [["slide_mesh", "", "body"], ["", "black steel controls", "metal"]]}, 
	"M1911": {"rules": [["slide_mesh", "", "body"], ["grip_mesh", "walnut", "furniture"], ["", "polished blued controls", "metal"]]}, 
	"MP7": {"rules": [["foregrip", "", "furniture"], ["stock", "", "furniture"], ["", "black polymer", "body"], 
		["", "dark machined steel", "metal"]]}, 
	"MAC10": {"rules": [["stock", "", "furniture"], ["", "dark machined steel", "metal"]]}, 
	"MP5K": {"rules": [["", "burnished", "metal"]]}, 
	"M249": {"rules": [["link", "", "keep"], ["round", "", "keep"]]}, 
	"M32A1": {"rules": [["m2a1", "", "metal"], ["optic mount", "", "metal"], ["front cylinder frame", "", "body"]]}, 
	"Kukri": {"rules": [["recurved_blade", "bevel", "edge"], ["recurved_blade", "", "body"], ["grip", "", "furniture"], 
		["bolster", "", "metal"], ["pommel", "", "metal"], ["pin", "", "metal"]]}, 
	"Crossbow": {"rules": [["loadedarrow", "", "keep"], ["mainframe", "polymer", "body"], ["riser", "polymer", "body"], 
		["riser", "limb edge", "body"], ["scope", "", "metal"], ["safety", "", "metal"], ["arrowrail", "", "metal"], 
		["footstirrup", "", "metal"], ["", "hardware", "metal"]]}, 
}

static var layouts: Dictionary = LAYOUT.duplicate(true)
static var _lum =  {}
static var _tex =  {}


static func look_of(part_id: String) -> String:
	if COATS.has(part_id) or SKINS.has(part_id):
		return part_id
	for layer: String in LAYERS:
		if part_id.begins_with(layer):
			var coat =  WHOLE + part_id.trim_prefix(layer)
			if COATS.has(coat):
				return coat
	return ""


static func ad_key(look: String) -> String:
	return "gun_" + look


static func ad_ids() -> Array:
	var out =  []
	for id: String in COATS.keys() + SKINS.keys():
		if not FREE.has(id):
			out.append(ad_key(id))
	return out


static func locked(part_id: String) -> bool:
	var look =  look_of(part_id)
	return look != "" and not FREE.has(look) and not Ads.owns(ad_key(look))


static func owned_build(build: String) -> String:
	if build == "":
		return build
	var parts =  Gunsmith.unpack(build)
	var cut =  false
	for slot: String in Gunsmith.LOOKS:
		if parts.has(slot) and locked(str(parts[slot])):
			parts.erase(slot)
			cut = true
	return Gunsmith.pack(parts) if cut else build


static func coat_ids() -> Array:
	return COATS.keys()


static func skin_ids(weapon_id =  "") -> Array:
	var out =  []
	for id: String in SKINS:
		var only =  str((SKINS[id] as Dictionary).get("only", ""))
		if only == "" or (weapon_id != "" and (only == weapon_id or NpcSquads.kind_of(weapon_id) == only)):
			if only != "" or weapon_id == "" or Gunsmith.is_gun(weapon_id):
				out.append(id)
	return out


static func own_skins(weapon_id: String) -> bool:
	for id: String in SKINS:
		if str((SKINS[id] as Dictionary).get("only", "")) == weapon_id:
			return true
	return false


static func layer_id(coat_id: String, layer: String) -> String:
	return layer + coat_id.trim_prefix(WHOLE)


static func layer_ids(layer: String) -> Array:
	var out =  []
	for id: String in COATS:
		out.append(layer_id(id, layer))
	return out


static func all() -> Dictionary:
	var out =  COATS.merged(SKINS)
	for layer: String in LAYERS:
		for id: String in COATS:
			var row: Dictionary = (COATS[id] as Dictionary).duplicate(true)
			row["slot"] = layer
			row["coat"] = id
			out[layer_id(id, layer)] = row
	return out


static func layer_of(r: String) -> String:
	return LAYERS[0] if r == "body" else LAYERS[1]


static func part_role(weapon: Node3D, mi: MeshInstance3D, m: Material) -> String:
	if keeps(m) or PART_KEEP.has(str(m.resource_name).to_lower()):
		return ""
	var cur: Node = mi.get_parent()
	while cur != null and cur != weapon:
		for k: String in MAG_NODES:
			if str(cur.name).to_lower().begins_with(k):
				return "mag"
		cur = cur.get_parent()
	return "part"


static func keeps(m: Material) -> bool:
	if m == null or not (m is BaseMaterial3D):
		return true
	var bm =  m as BaseMaterial3D
	if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.emission_enabled:
		return true
	var n =  str(m.resource_name).to_lower()
	if n.strip_edges() == "":
		return true
	for k: String in KEEP:
		if n.contains(k):
			return true
	var words =  n.replace("|", " ").replace("-", " ").split(" ", false)
	for k: String in KEEP_WORDS:
		if words.has(k):
			return true
	return false


static func role(weapon_id: String, mi: MeshInstance3D, m: Material) -> String:
	if keeps(m):
		return ""
	var mat =  str(m.resource_name).to_lower()
	var names =  (str(mi.name) + "|" + str(mi.get_parent().name if mi.get_parent() != null else "")).to_lower()
	var rules: Array = (layouts.get(weapon_id, {}) as Dictionary).get("rules", [])
	for rule: Array in rules:
		if str(rule[0]) != "" and names.contains(str(rule[0])) and (str(rule[1]) == "" or mat.contains(str(rule[1]))):
			return "" if str(rule[2]) == "keep" else str(rule[2])
	for k: String in METAL_NODES:
		if names.contains(k):
			return "metal"
	for k: String in MAG_NODES:
		if names.contains(k):
			return "mag"
	for rule: Array in rules:
		if str(rule[0]) == "" and mat.contains(str(rule[1])):
			return "" if str(rule[2]) == "keep" else str(rule[2])
	for k: String in FURNITURE_MATS:
		if mat.contains(k):
			return "furniture"
	return "body"


static func meshes(weapon: Node3D) -> Array:
	var out: Array = []
	for n in weapon.find_children("*", "MeshInstance3D", true, false):
		out.append(n)
	return out


static func paint(weapon: Node3D, stock: Array, looks: Dictionary, weapon_id =  "") -> int:
	if weapon == null:
		return 0
	var skin: Dictionary = SKINS.get(str(looks.get("skin", "")), {})
	var longer: Dictionary = skin.get("fade_with", {})
	for pid in looks.values():
		if longer.has(str(pid)):
			skin = skin.duplicate()
			skin["fade"] = longer[str(pid)]
	var coats =  {}
	for layer: String in LAYERS:
		var row: Dictionary = Gunsmith.part(str(looks.get(layer, "")))
		coats[layer] = COATS.get(str(row.get("coat", "")), {})
	if skin.is_empty() and (coats[LAYERS[0]] as Dictionary).is_empty() and (coats[LAYERS[1]] as Dictionary).is_empty():
		return 0
	var lay: Dictionary = layouts.get(weapon_id, {})
	var done =  0
	for n in meshes(weapon):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		var am =  mi.mesh as ArrayMesh
		if am != null and am.shadow_mesh != null and am.shadow_mesh.get_surface_count() != am.get_surface_count():
			am.shadow_mesh = null
		var own =  stock.has(mi)
		var to_root =  Gunsmith._in(weapon, mi)
		if mi.material_override != null:
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, mi.material_override)
			mi.material_override = null
		var covered =  own and _under_sticker(weapon_id, skin, mi, to_root)
		for s in mi.mesh.get_surface_count():
			var src =  mi.get_active_material(s)
			var r =  role(weapon_id, mi, src) if own else part_role(weapon, mi, src)
			if r == "":
				if covered and src is BaseMaterial3D and not (src as BaseMaterial3D).emission_enabled and (src as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					var keep =  _material(src as BaseMaterial3D, [[Fin.KEEP], {}], [[Fin.KEEP], {}], -1000.0, to_root)
					_sticker(keep, skin, str((skin.sticker as Dictionary).on))
					mi.set_surface_override_material(s, keep)
				continue
			var zone =  _zone(weapon, skin, mi, src)
			var a =  _finish(coats, skin, r, zone.slice(2, 3))
			var b =  a
			var split =  -1000.0
			if zone.size() > 4:
				split = float(zone[3])
				b = _finish(coats, skin, r, zone.slice(4, 5))
			elif own and r == "body" and lay.has("front"):
				split = float(lay.front)
				b = _finish(coats, skin, "metal")
			if int((a[0] as Array)[0]) == Fin.KEEP and int((b[0] as Array)[0]) == Fin.KEEP:
				continue
			var m =  _material(src as BaseMaterial3D, a, b, split, to_root)
			if own:
				_sticker(m, skin, r)
			mi.set_surface_override_material(s, m)
			done += 1
	return done


static func _zone(weapon: Node3D, skin: Dictionary, mi: MeshInstance3D, m: Material) -> Array:
	var zones: Array = skin.get("zones", [])
	if zones.is_empty() or m == null:
		return []
	var mat =  str(m.resource_name).to_lower()
	var path =  ""
	var cur: Node = mi
	while cur != null and cur != weapon:
		path += str(cur.name).to_lower() + "|"
		cur = cur.get_parent()
	for z: Array in zones:
		if (str(z[0]) == "" or path.contains(str(z[0]))) and (str(z[1]) == "" or mat.contains(str(z[1]))):
			return z
	return []


static func _finish(coats: Dictionary, skin: Dictionary, r: String, zone =  []) -> Array:
	if not skin.is_empty():
		var f: Array = zone[0] if not zone.is_empty() else skin.get(r, [Fin.KEEP])
		return [f, skin] if int(f[0]) != Fin.KEEP else [[Fin.KEEP], {}]
	var coat: Dictionary = coats.get(layer_of(r), {})
	if not coat.is_empty():
		return [coat.all, coat]
	return [[Fin.KEEP], {}]


static func _material(src: BaseMaterial3D, a: Array, b: Array, split: float, to_root: Transform3D) -> ShaderMaterial:
	var m =  ShaderMaterial.new()
	m.shader = SHADER
	for pair in [["a", a], ["b", b]]:
		var key =  str(pair[0])
		var f: Array = (pair[1] as Array)[0]
		var from: Dictionary = (pair[1] as Array)[1]
		m.set_shader_parameter("fin_" + key, int(f[0]))
		if f.size() > 1 and f[1] is Color:
			m.set_shader_parameter("col_" + key, f[1])
		if f.size() > 1 and f[1] is bool:
			m.set_shader_parameter("engrave_" + key, f[1])
		if f.size() > 2 and f[2] is bool:
			m.set_shader_parameter("engrave_" + key, f[2])
		var tex_key =  str(f[1]) if f.size() > 1 and f[1] is String else str(from.get("tex", ""))
		if tex_key != "":
			var mask =  bool(from.get("gold", false)) or int(f[0]) in [Fin.ETCH, Fin.SPRAY, Fin.ALLOY]
			m.set_shader_parameter(("mask_" if mask else "tex_") + key, _texture(tex_key))
			m.set_shader_parameter("tile_" + key, float(from.get("tile", 0.3)))
		if int(f[0]) == Fin.FADE:
			m.set_shader_parameter("fade", from.get("fade", Vector4(0.1, 0.2, 0.0, 1.0)))
	m.set_shader_parameter("split_z", split)
	m.set_shader_parameter("to_root", Projection(to_root))
	m.set_shader_parameter("base_color", src.albedo_color)
	var lum =  src.albedo_color.get_luminance()
	if src.albedo_texture != null:
		m.set_shader_parameter("base_tex", src.albedo_texture)
		m.set_shader_parameter("has_base_tex", true)
		lum *= _avg_lum(src.albedo_texture)
	m.set_shader_parameter("base_lum", lum)
	if src.normal_enabled and src.normal_texture != null:
		m.set_shader_parameter("normal_tex", src.normal_texture)
		m.set_shader_parameter("has_normal", true)
		m.set_shader_parameter("normal_scale", src.normal_scale)
	if src.roughness_texture != null:
		m.set_shader_parameter("rough_tex", src.roughness_texture)
		m.set_shader_parameter("has_rough_tex", true)
	m.set_shader_parameter("base_rough", src.roughness)
	m.set_shader_parameter("base_metal", src.metallic)
	return m


static func _under_sticker(weapon_id: String, skin: Dictionary, mi: MeshInstance3D, to_root: Transform3D) -> bool:
	var st: Dictionary = skin.get("sticker", {})
	if st.is_empty():
		return false
	var on =  str(st.get("on", ""))
	var hit =  false
	for s in mi.mesh.get_surface_count():
		if role(weapon_id, mi, mi.get_active_material(s)) == on:
			hit = true
	if not hit:
		return false
	var at: Array = st.get("at", [0.0, 0.0])
	var reach =  float(st.get("half", 0.01)) * 1.5
	var box =  to_root * mi.get_aabb()
	return box.end.z > float(at[0]) - reach and box.position.z < float(at[0]) + reach and box.end.y > float(at[1]) - reach and box.position.y < float(at[1]) + reach


static func _sticker(m: ShaderMaterial, skin: Dictionary, r: String) -> void :
	var st: Dictionary = skin.get("sticker", {})
	if st.is_empty() or str(st.get("on", "")) != r:
		return
	var at: Array = st.get("at", [0.0, 0.0])
	var half =  float(st.get("half", 0.01))
	m.set_shader_parameter("sticker_on", true)
	m.set_shader_parameter("sticker_tex", _texture(str(st.get("tex", ""))))
	m.set_shader_parameter("sticker_rect", Vector4(at[0], at[1], half, half))
	m.set_shader_parameter("sticker_tilt", deg_to_rad(float(st.get("tilt", 0.0))))
	m.set_shader_parameter("sticker_x", float(st.get("x", 0.0)))


static func _texture(key: String) -> Texture2D:
	if not _tex.has(key):
		var path =  DIR + key + ".png"
		_tex[key] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex[key]


static func _avg_lum(t: Texture2D) -> float:
	var key =  t.get_instance_id()
	if _lum.has(key):
		return float(_lum[key])
	var out =  0.35
	var img =  t.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		if not img.is_compressed():
			img.resize(16, 16, Image.INTERPOLATE_TRILINEAR)
			var sum =  0.0
			for y in 16:
				for x in 16:
					sum += img.get_pixel(x, y).get_luminance()
			out = sum / 256.0
	_lum[key] = out
	return out
