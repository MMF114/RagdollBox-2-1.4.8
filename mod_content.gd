class_name ModContent
extends RefCounted

const SOUND_EXT =  ["ogg", "wav", "mp3"]
const PROP_SECTION =  ["mods", "模组"]
const PROP_TYPES =  ["plain", "monitor", "lamp", "tv", "board", "camera", "spawnpoint", "headlamp", "sentry", "gunbench", "armor"]
const PROP_SKINNED =  ["monitor", "lamp", "tv", "camera"]

static var props =  {}
static var sounds =  {}
static var weapons =  {}
static var fx =  {}
static var explosions =  {}
static var npcs =  {}
static var attachments =  {}
static var factions =  {}
static var armor =  {}
static var owners =  {}


static func rebuild(list: Array[ModPack]) -> void :
	var use =  list.duplicate()
	for attempt in 3:
		_build(use)
		var bad =  ModWeapons.verify(weapons)
		if bad.is_empty():
			return
		use = use.filter( func(p: ModPack) -> bool: return not bad.has(p.id))


static func _build(list: Array) -> void :
	props = {}
	sounds = {}
	weapons = {}
	fx = {}
	explosions = {}
	npcs = {}
	owners = {}
	attachments = {}
	factions = {}
	armor = {}
	ModAssets.clear()
	for p: ModPack in list:
		_load_armor(p)
	ArmorKit.use_mods(armor)
	for id: String in armor:
		if not props.has(id):
			props[id] = {"name": ArmorKit.display_name(id), "mod_name": armor[id].get("mod_name", id), "build": "armor", "armor": id, 
				"mass": maxf(0.1, float(armor[id].kg)), "surface": ["armor_soft", "armor_plate", "metal"][int(armor[id].mat)], 
				"mod": armor[id].mod, "hidden": bool(armor[id].get("hidden", false))}
			if armor[id].has("icon"):
				props[id].icon = armor[id].icon
	for p: ModPack in list:
		_load_factions(p)
		_load_sounds(p)
		_load_fx(p)
		_load_explosions(p)
		_load_props(p)
		ModGunsmith.parse_parts(p, attachments)
		ModWeapons.parse(p, weapons)
	ModGunsmith.use_parts(attachments)
	Sfx.use_mods(sounds)
	ModFX.use_mods(fx)
	Blasts.use_mods(explosions)
	MapProp.use_mods(props)
	SpawnCatalog.use_mods(props)
	ModWeapons.apply(weapons)
	ModGunsmith.fit_parts(attachments)
	ModAnims.use(list)
	Factions.use_mods(factions)
	_check_factions()
	for p: ModPack in list:
		_load_npcs(p)
	NpcProfile.use_mods(npcs)
	SpawnCatalog.use_mod_npcs(npcs)


static func summary(p: ModPack) -> Dictionary:
	if not p.content_summary.is_empty():
		return p.content_summary
	var added: Array[String] = []
	var changed: Array[String] = []
	for rel in Mods.files(p, "props", "json"):
		var src =  _peek(p.path(rel))
		var id =  str(src.get("id", rel.get_file().get_basename()))
		if MapProp.BUILTIN.has(id):
			changed.append(Lang.t(str((MapProp.BUILTIN[id] as Dictionary).name)))
		else:
			added.append(text(src.get("name", id)))
	for rel in Mods.files(p, "weapons", "json"):
		if rel.get_file() != ModWeapons.FILE:
			continue
		var src =  _peek(p.path(rel))
		var id =  str(src.get("id", rel.get_base_dir().get_file()))
		if ModWeapons._known(id, {}):
			var row: Dictionary = {}
			for d: Dictionary in [Loadout.BUILTIN_PRIMARY, Loadout.BUILTIN_SECONDARY, Loadout.BUILTIN_SPECIAL]:
				if d.has(id):
					row = d[id]
			changed.append(Lang.t(str(row.get("name", id))))
		else:
			added.append(text(src.get("name", id)))
	for rel in Mods.files(p, "explosions", "json"):
		var id =  str(_peek(p.path(rel)).get("id", rel.get_file().get_basename()))
		if Blasts.builtin(id) != null:
			changed.append(Lang.t("爆炸 %s") % id)
		else:
			added.append(Lang.t("爆炸 %s") % id)
	for rel in Mods.files(p, "fx", "json"):
		added.append(Lang.t("特效 %s") % str(_peek(p.path(rel)).get("id", rel.get_file().get_basename())))
	for rel in Mods.files(p, "npcs", "json"):
		var src =  _peek(p.path(rel))
		added.append(Lang.t("NPC %s") % text(src.get("name", src.get("id", rel.get_file().get_basename()))))
	for rel in Mods.files(p, ModGunsmith.PART_DIR, "json"):
		var src =  _peek(p.path(rel))
		added.append(Lang.t("配件 %s") % text(src.get("name", src.get("id", rel.get_file().get_basename()))))
	var groups =  {}
	var num =  RegEx.create_from_string("_\\d+$")
	for rel in Mods.files(p, "sounds", ""):
		if rel.get_extension().to_lower() in SOUND_EXT:
			var inner =  rel.trim_prefix("sounds/")
			groups[inner.get_slice("/", 0) if inner.contains("/") else num.sub(inner.get_basename(), "")] = true
	p.content_summary = {"added": added, "changed": changed, "sounds": groups.size()}
	return p.content_summary


static func _peek(file: String) -> Dictionary:
	var f =  FileAccess.open(file, FileAccess.READ)
	if f == null or f.get_length() > Mods.JSON_MAX:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


static func owner_of(kind: String, id: String) -> String:
	return str(owners.get(kind + ":" + id, ""))


static func text(v: Variant) -> String:
	if v is Dictionary:
		var d: Dictionary = v
		var key =  "en" if Lang.is_en() else "zh"
		return str(d.get(key, d.get("zh", d.get("en", ""))))
	return str(v)


static func _claim(kind: String, id: String, p: ModPack) -> void :
	var was =  owner_of(kind, id)
	if was != "" and was != p.id:
		p.warn(Lang.t("%s「%s」覆盖了模组 %s 的同名内容") % [kind, id, was])
	owners[kind + ":" + id] = p.id


static func _load_sounds(p: ModPack) -> void :
	var trims =  {}
	if FileAccess.file_exists(p.path("sounds/sounds.json")):
		var t: Variant = Mods.read_json(p, "sounds/sounds.json")
		if t is Dictionary:
			trims = t
	var num =  RegEx.create_from_string("_\\d+$")
	var groups =  {}
	for rel in Mods.files(p, "sounds", ""):
		if not rel.get_extension().to_lower() in SOUND_EXT:
			continue
		var inner =  rel.trim_prefix("sounds/")
		var group =  inner.get_slice("/", 0) if inner.contains("/") else num.sub(inner.get_basename(), "")
		if not groups.has(group):
			groups[group] = []
		(groups[group] as Array).append(p.path(rel))
	for group: String in groups:
		var row: Variant = trims.get(group, {})
		var db =  float((row as Dictionary).get("db", 0.0)) if row is Dictionary else 0.0
		sounds[group] = {"files": groups[group], "db": db, "mod": p.id}
		_claim("sound", group, p)


static func _load_props(p: ModPack) -> void :
	for rel in Mods.files(p, "props", "json"):
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var src: Dictionary = raw
		var id =  str(src.get("id", rel.get_file().get_basename()))
		var base_id =  str(src.get("base", id))
		var def =  {}
		if props.has(base_id):
			def = (props[base_id] as Dictionary).duplicate(true)
		elif MapProp.BUILTIN.has(base_id):
			def = (MapProp.BUILTIN[base_id] as Dictionary).duplicate(true)
		elif src.has("base"):
			p.error(Lang.t("%s：未找到可继承的道具「%s」") % [rel, base_id])
			continue
		if base_id != id and not src.has("icon"):
			def.icon_of = str(def.get("icon_of", base_id))
		if base_id != id and not def.has("type") and MapProp.BUILTIN.has(base_id):
			def.type = base_id
		var bad =  _prop_fields(p, rel, src, def)
		if bad != "":
			p.error("%s: %s" % [rel, bad])
			continue
		if not def.has("model") and not def.has("mod_model") and not def.has("build"):
			p.error(Lang.t("%s：新道具必须指定 model（glb 文件）") % rel)
			continue
		if def.has("mod_model") and str(def.get("type", "")) in PROP_SKINNED:
			p.error(Lang.t("%s：type「%s」要用自带模型（它的屏幕/灯泡/镜头长在自带模型上），自己的模型请用 rdb.prop 写交互") % [rel, def.type])
			continue
		if not def.has("mass"):
			def.mass = 10.0
		if def.has("anim"):
			if not def.has("mod_model") or not ModModelAnim.animated(str(def.mod_model)):
				p.warn(Lang.t("%s：模型里没有动画，anim 不会播放") % rel)
				def.erase("anim")
			else:
				var lost =  ModModelAnim.missing(str(def.mod_model), def.anim)
				if not lost.is_empty():
					p.warn(Lang.t("%s：模型里没有动画「%s」") % [rel, ", ".join(lost)])
		def.mod = p.id
		props[id] = def
		_claim("prop", id, p)


static func _prop_fields(p: ModPack, rel: String, src: Dictionary, def: Dictionary) -> String:
	var dir =  rel.get_base_dir()
	for key: String in src:
		var v: Variant = src[key]
		match key:
			"id", "base":
				pass
			"name":
				def.name = text(v)
				def.mod_name = v
			"model":
				var file =  p.path(dir.path_join(str(v)))
				if file == "" or not FileAccess.file_exists(file):
					return Lang.t("未找到模型 %s") % str(v)
				def.erase("build")
				def.erase("model")
				def.mod_model = file
			"icon":
				var icon =  p.path(dir.path_join(str(v)))
				if icon == "" or not FileAccess.file_exists(icon):
					return Lang.t("未找到图标 %s") % str(v)
				def.icon = icon
			"box":
				var b =  _vec(v, 3)
				if b.is_empty():
					return "box = [x, y, z]"
				def.erase("collide")
				def.erase("drum")
				def.erase("ball")
				def.box = Vector3(b[0], b[1], b[2])
			"drum":
				var d =  _vec(v, 2)
				if d.is_empty():
					return "drum = [height, radius]"
				def.erase("collide")
				def.erase("box")
				def.erase("ball")
				def.drum = Vector2(d[0], d[1])
			"ball":
				if not (v is float or v is int) or float(v) <= 0.0:
					return "ball = radius"
				def.erase("collide")
				def.erase("box")
				def.erase("drum")
				def.ball = float(v)
			"fuse":
				var f =  _vec(v, 2)
				if f.is_empty():
					return "fuse = [min, max]"
				def.fuse = Vector2(f[0], f[1])
			"parts":
				var parts =  []
				for part: Variant in (v as Array) if v is Array else []:
					var c =  _vec(part[0] if part is Array and (part as Array).size() == 2 else null, 3)
					var s =  _vec(part[1] if part is Array and (part as Array).size() == 2 else null, 3)
					if c.is_empty() or s.is_empty():
						return "parts = [[[x, y, z], [w, h, d]], ...]"
					parts.append([Vector3(c[0], c[1], c[2]), Vector3(s[0], s[1], s[2])])
				def.parts = parts
			"offset":
				var o =  _vec(v, 3)
				if o.is_empty():
					return "offset = [x, y, z]"
				def.offset = Vector3(o[0], o[1], o[2])
			"shapes":
				var shapes =  []
				for sh: Variant in (v as Array) if v is Array else []:
					var row =  _shape_row(sh)
					if row.is_empty():
						return "shapes = [{box = [x, y, z] | ball = r | drum = [h, r] | capsule = [h, r], at = [x, y, z], rot = [x, y, z]}, ...]"
					shapes.append(row)
				if shapes.is_empty() or shapes.size() > 32:
					return "shapes: 1-32"
				for k in ["box", "ball", "drum", "parts", "collide"]:
					def.erase(k)
				def.shapes = shapes
			"yaw":
				def.yaw = deg_to_rad(float(v))
			"mass", "size", "scale", "hp", "impact":
				if not (v is float or v is int) or float(v) <= 0.0:
					return Lang.t("%s 必须是正数") % key
				def[key] = float(v)
			"blast":
				if not explosions.has(str(v)) and Blasts.builtin(str(v)) == null:
					return Lang.t("未找到爆炸「%s」") % str(v)
				def.blast = str(v)
			"surface":
				def.surface = str(v)
			"type":
				if not str(v) in PROP_TYPES and not ArmorKit.has(str(v)):
					return "type = " + " | ".join(PROP_TYPES)
				def.type = str(v)
			"item":
				if str(v).strip_edges() == "":
					return Lang.t("item 必须是特殊栏物品的武器 id，比如 Medkit")
				def.item = str(v)
			"armor":
				def.armor = str(v)
				if not def.has("type"):
					def.type = "armor"
			"blood_film":
				def.blood_film = bool(v)
			"collide":
				if not str(v) in ["convex", "mesh"]:
					return "collide = convex | mesh"
				for k in ["box", "ball", "drum", "parts", "shapes"]:
					def.erase(k)
				def.collide = str(v)
			"ccd":
				def.ccd = bool(v)
			"category", "section":
				var cn =  _menu_name(v)
				if cn.is_empty():
					return Lang.t("%s = \"id\" 或 {\"id\": ..., \"name\": {\"zh\": ..., \"en\": ...}}") % key
				def["menu_" + key] = cn.id
				if cn.has("name"):
					def["menu_" + key + "_name"] = cn.name
			"hidden":
				def.hidden = bool(v)
			"anim":
				var anims =  ModModelAnim.specs(v)
				if anims.is_empty():
					return "anim = clip | {clip, speed, loop, from, player, events} | [...]"
				def.anim = anims
			_:
				p.warn(Lang.t("%s：未知字段 %s") % [rel, key])
	if str(def.get("type", "")) == "armor" and not ArmorKit.has(str(def.get("armor", ""))):
		return Lang.t("未找到护甲「%s」") % str(def.get("armor", ""))
	if def.has("blast") and not (def.has("fuse") and def.has("impact") and def.has("hp")):
		if not def.has("fuse"):
			def.fuse = Vector2(0.05, 0.16)
		if not def.has("impact"):
			def.impact = 6.0
		if not def.has("hp"):
			def.hp = 20.0
	return ""


static func _shape_row(sh: Variant) -> Dictionary:
	if not sh is Dictionary:
		return {}
	var d: Dictionary = sh
	var row =  {}
	if d.has("box"):
		var b =  _vec(d.box, 3)
		if b.is_empty() or b[0] <= 0.0 or b[1] <= 0.0 or b[2] <= 0.0:
			return {}
		row.box = Vector3(b[0], b[1], b[2])
	elif d.has("ball"):
		if not (d.ball is float or d.ball is int) or float(d.ball) <= 0.0:
			return {}
		row.ball = float(d.ball)
	elif d.has("drum") or d.has("capsule"):
		var key =  "drum" if d.has("drum") else "capsule"
		var c =  _vec(d[key], 2)
		if c.is_empty() or c[0] <= 0.0 or c[1] <= 0.0:
			return {}
		row[key] = Vector2(c[0], c[1])
	else:
		return {}
	for key in ["at", "rot"]:
		if d.has(key):
			var a =  _vec(d[key], 3)
			if a.is_empty():
				return {}
			row[key] = Vector3(a[0], a[1], a[2])
	return row


static func _menu_name(v: Variant) -> Dictionary:
	if v is String and str(v) != "":
		return {"id": str(v)}
	if v is Dictionary and str((v as Dictionary).get("id", "")) != "":
		var out =  {"id": str(v.id)}
		if (v as Dictionary).has("name"):
			out.name = text(v.name)
		return out
	return {}


static func _vec(v: Variant, n: int) -> PackedFloat64Array:

	var out =  PackedFloat64Array()
	if not v is Array or (v as Array).size() != n:
		return out
	for x: Variant in v:
		if not (x is float or x is int):
			return PackedFloat64Array()
		out.append(float(x))
	return out


static func sound_exists(group: String) -> bool:
	if group == "":
		return false
	if sounds.has(group):
		return true
	for ext in ["wav", "mp3"]:
		if ResourceLoader.exists(Sfx.DIR + "%s_01.%s" % [group, ext]):
			return true
	return false


static func _load_fx(p: ModPack) -> void :
	for rel in Mods.files(p, "fx", "json"):
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var id =  str((raw as Dictionary).get("id", rel.get_file().get_basename()))
		var def =  ModFX.parse(p, rel, raw, sound_exists)
		if def.is_empty():
			continue
		def.mod = p.id
		fx[id] = def
		_claim("fx", id, p)


const BLAST_NUM =  {"power": [0.0, 2000.0], "push": [-1.0, 2000.0], "radius": [0.1, 80.0], "cover_factor": [0.0, 1.0], "tear_reach": [0.0, 1.0], 
	"fragment_range": [0.0, 100.0], "fragment_impulse": [0.0, 200.0], "fragment_power": [0.0, 5.0], 
	"fragment_decal": [0.0, 3.0], "fireball": [0.0, 20.0], "smoke": [0.0, 20.0], "debris": [0.0, 20.0], 
	"sparks": [0.0, 20.0], "flash": [0.0, 200.0], "scorch": [0.0, 40.0], "shake": [0.0, 10.0], 
	"charge": [-1.0, 5000.0], "fragment_yield": [0.0, 1000.0], "fragment_mass": [1e-05, 20.0], 
	"fragment_speed": [0.0, 5000.0], "fuel": [-1.0, 1.0]}


static func _load_explosions(p: ModPack) -> void :
	for rel in Mods.files(p, "explosions", "json"):
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var src: Dictionary = raw
		var id =  str(src.get("id", rel.get_file().get_basename()))
		var base_id =  str(src.get("base", id if Blasts.builtin(id) != null or explosions.has(id) else Blasts.DEFAULT))
		var base: ExplosionDef = explosions.get(base_id, Blasts.builtin(base_id))
		if base == null:
			p.error(Lang.t("%s：未找到可继承的爆炸「%s」") % [rel, base_id])
			continue
		var d =  base.duplicate() as ExplosionDef
		var bad =  _blast_fields(p, rel, src, d)
		if bad != "":
			p.error("%s: %s" % [rel, bad])
			continue
		d.set_meta(Blasts.ID, id)
		d.set_meta(Blasts.ROOT, Blasts.root_of(base))
		d.set_meta(&"mod", p.id)
		explosions[id] = d
		_claim("explosion", id, p)


static func _blast_fields(p: ModPack, rel: String, src: Dictionary, d: ExplosionDef) -> String:
	for key: String in src:
		var v: Variant = src[key]
		if BLAST_NUM.has(key):
			if not (v is float or v is int):
				return Lang.t("%s 必须是数字") % key
			var r: Array = BLAST_NUM[key]
			d.set(key, clampf(float(v), float(r[0]), float(r[1])))
			continue
		match key:
			"id", "base", "name":
				pass
			"fragments":
				if not (v is float or v is int):
					return Lang.t("%s 必须是数字") % key
				d.fragments = clampi(int(v), 0, 400)
			"shockwave":
				d.shockwave = bool(v)
			"sound":
				if str(v) != "" and not sound_exists(str(v)):
					return Lang.t("未找到音效「%s」") % str(v)
				d.sound = str(v)
			"fx":
				var ids =  PackedStringArray()
				for one: Variant in (v as Array) if v is Array else [v]:
					if not fx.has(str(one)):
						return Lang.t("未找到特效「%s」（fx/ 目录下的 json）") % str(one)
					ids.append(str(one))
				d.set_meta(Blasts.FX, ids)
			"scorch_texture":
				var file =  p.path(rel.get_base_dir().path_join(str(v)))
				if file == "" or not FileAccess.file_exists(file) or ModAssets.texture(file) == null:
					return Lang.t("未找到贴图 %s") % str(v)
				d.set_meta(Blasts.SCORCH, file)
			_:
				p.warn(Lang.t("%s：未知字段 %s") % [rel, key])
	return ""


const NPC_NUM =  ["bravery", "discipline", "aggression", "skill", "teamwork"]
const NPC_FLAGS =  ["hostile", "surrender", "fearless", "law", "vigilante", "fighter"]


static func _kits(v: Variant, check: Callable) -> Variant:
	var lists: Array = []
	if v is Array and not (v as Array).is_empty() and (v as Array)[0] is Array:
		lists = v
	elif v is Array:
		lists = [v]
	else:
		return null
	var out =  []
	for kit: Variant in lists:
		if not kit is Array:
			return null
		var row =  []
		for w: Variant in kit:
			if not check.call(str(w)):
				return str(w)
			row.append(str(w))
		out.append(row)
	return out


static func _load_armor(p: ModPack) -> void :
	for rel in Mods.files(p, "armor", "json"):
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var src: Dictionary = raw
		var id =  str(src.get("id", rel.get_file().get_basename()))
		if not RegEx.create_from_string("^[a-z0-9_]{2,40}$").search(id):
			p.error(Lang.t("%s：护甲 id 只能是 2–40 个小写字母、数字、下划线") % rel)
			continue
		var base =  str(src.get("base", id))
		var row: Dictionary = (armor.get(base, ArmorKit.BUILTIN_DEFS.get(base, {})) as Dictionary).duplicate(true)
		if src.has("base") and row.is_empty():
			p.error(Lang.t("%s：未找到可继承的护甲「%s」") % [rel, base])
			continue
		if base != id and ArmorKit.BUILTIN_DEFS.has(base) and not row.has("mesh_of"):
			row.mesh_of = base
		var bad =  _armor_fields(p, rel, src, row)
		if bad == "" and not row.has("slot"):
			bad = "slot = head | body"
		if bad == "" and (row.get("parts", []) as Array).is_empty():
			bad = Lang.t("parts 至少要有一个身体部位")
		if bad != "":
			p.error("%s: %s" % [rel, bad])
			continue
		for k: String in {"mat": ArmorKit.Mat.SOFT, "rating": 0.8, "hp": 50.0, "reduce": 0.05, "kg": 1.0, "ergo": 0, "inner": Color8(201, 166, 74)}:
			if not row.has(k):
				row[k] = {"mat": ArmorKit.Mat.SOFT, "rating": 0.8, "hp": 50.0, "reduce": 0.05, "kg": 1.0, "ergo": 0, "inner": Color8(201, 166, 74)}[k]
		row.mod = p.id
		armor[id] = row
		_claim("armor", id, p)


static func _armor_fields(p: ModPack, rel: String, src: Dictionary, row: Dictionary) -> String:
	var dir =  rel.get_base_dir()
	for key: String in src:
		var v: Variant = src[key]
		match key:
			"id", "base":
				pass
			"name":
				row.name = text(v)
				row.mod_name = v
			"slot":
				if not str(v) in ["head", "body"]:
					return "slot = head | body"
				row.slot = ArmorKit.Slot.HEAD if str(v) == "head" else ArmorKit.Slot.BODY
			"mat":
				if not str(v) in ["soft", "plate", "steel"]:
					return "mat = soft | plate | steel"
				row.mat = ["soft", "plate", "steel"].find(str(v))
			"parts":
				if not v is Array:
					return Lang.t("parts 必须是身体部位名的数组")
				var parts =  []
				for x: Variant in v:
					if not DollGeometry.PARTS.has(str(x)):
						return Lang.t("没有身体部位「%s」") % str(x)
					parts.append(str(x))
				row.parts = parts
			"rating", "hp", "reduce", "kg", "ergo", "scale":
				if not (v is float or v is int):
					return Lang.t("%s 必须是数字") % key
				var r: Array = {"rating": [0.01, 10.0], "hp": [1.0, 10000.0], "reduce": [0.0, 0.95], "kg": [0.0, 60.0], 
					"ergo": [-60.0, 30.0], "scale": [0.01, 100.0]}[key]
				row[key] = int(clampf(float(v), r[0], r[1])) if key == "ergo" else clampf(float(v), r[0], r[1])
			"models":
				if not v is Dictionary:
					return "models = {部位名: \"模型.glb\"}"
				var models =  {}
				for part: Variant in v:
					if not DollGeometry.PARTS.has(str(part)):
						return Lang.t("没有身体部位「%s」") % str(part)
					var f =  p.path(dir.path_join(str((v as Dictionary)[part])))
					if f == "" or not FileAccess.file_exists(f):
						return Lang.t("未找到模型 %s") % str((v as Dictionary)[part])
					models[str(part)] = f
				row.models = models
				row.erase("mesh_of")
			"space":
				if not str(v) in ["body", "part"]:
					return "space = body | part"
				row.space = str(v)
			"offset":
				var o =  _vec(v, 3)
				if o.is_empty():
					return "offset = [x, y, z]"
				row.offset = Vector3(o[0], o[1], o[2])
			"glow":
				row.glow = bool(v)
			"icon":
				var icon =  p.path(dir.path_join(str(v)))
				if icon == "" or not FileAccess.file_exists(icon):
					return Lang.t("未找到图标 %s") % str(v)
				row.icon = icon
			"hidden":
				row.hidden = bool(v)
			_:
				p.warn(Lang.t("%s：未知字段 %s") % [rel, key])
	for part: String in (row.get("models", {}) as Dictionary):
		if not part in row.get("parts", []):
			(row.parts as Array).append(part) if row.has("parts") else row.set("parts", [part])
	return ""


static func _load_factions(p: ModPack) -> void :
	for rel in Mods.files(p, "factions", "json"):
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var src: Dictionary = raw
		var id =  str(src.get("id", rel.get_file().get_basename()))
		if not RegEx.create_from_string("^[a-z0-9_]{2,40}$").search(id) or Factions.ALIASES.has(id):
			p.error(Lang.t("%s：阵营 id 只能是 2–40 个小写字母、数字、下划线") % rel)
			continue
		var row: Dictionary = (factions.get(id, {}) as Dictionary).duplicate(true)
		var bad =  ""
		for key: String in src:
			var v: Variant = src[key]
			match key:
				"id":
					pass
				"name":
					row.name = v
				"hostile", "law":
					row[key] = bool(v)
				"allies", "enemies":
					if not v is Array:
						bad = Lang.t("%s 必须是阵营 id 的数组") % key
						break
					var list: Array = row.get(key, [])
					for x: Variant in v:
						if not str(x) in list:
							list.append(str(x))
					row[key] = list
				"color":
					var c: Variant = ModFX.color(v)
					if c == null:
						bad = Lang.t("color 必须是颜色")
						break
					row.color = c
				_:
					p.warn(Lang.t("%s：未知字段 %s") % [rel, key])
		if bad != "":
			p.error("%s: %s" % [rel, bad])
			continue
		if Factions.BUILTIN.has(id):
			row.erase("hostile")
			row.erase("law")
		row.mod = p.id
		factions[id] = row
		_claim("faction", id, p)


static func _check_factions() -> void :
	for id: String in factions:
		for key in ["allies", "enemies"]:
			for x: Variant in factions[id].get(key, []):
				if Factions.id_of(str(x)) < 0:
					var p =  Mods.find(str(factions[id].mod))
					if p != null:
						p.warn(Lang.t("factions/%s：%s 里的阵营「%s」不存在") % [id, key, str(x)])


static func _npc_anims(v: Variant) -> Variant:
	if not v is Dictionary:
		return "anims = {walk = \"clip\", run = \"clip\", stand = \"clip\", …}"
	var out =  {}
	for k: Variant in v:
		var key =  str(ModBodyAnim.MOVE_ALIAS.get(str(k), str(k)))
		if not ModBodyAnim.MOVES.has(key):
			return Lang.t("anims 中的未知动作「%s」（可用：%s）") % [str(k), ", ".join(ModBodyAnim.MOVES)]
		if not (v as Dictionary)[k] is String:
			return Lang.t("anims.%s 必须是动画名") % str(k)
		out[key] = str((v as Dictionary)[k])
	return out


static func _load_npcs(p: ModPack) -> void :
	for rel in Mods.files(p, "npcs", "json"):
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var src: Dictionary = raw
		var id =  str(src.get("id", rel.get_file().get_basename()))
		if MapProp.KINDS.has(id) or SpawnCatalog.is_vehicle(id) or id == SpawnCatalog.DOLL or SpawnCatalog.BUILTIN_NPC_PRESETS.has(id):
			p.error(Lang.t("%s：id「%s」与已有生成物重复") % [rel, id])
			continue
		var base =  str(src.get("base", id if NpcProfile.BUILTIN_PRESETS.has(id) else NpcProfile.DEFAULT))
		var from: Dictionary = npcs.get(base, NpcProfile.BUILTIN_PRESETS.get(base, {}))
		if from.is_empty():
			p.error(Lang.t("%s：未找到可继承的 NPC「%s」") % [rel, base])
			continue
		var row =  from.duplicate(true)
		row.base = str(from.get("base", base))
		var bad =  ""
		for key: String in src:
			var v: Variant = src[key]
			if NPC_NUM.has(key):
				if not (v is float or v is int):
					bad = Lang.t("%s 必须是 0 到 1 的数字") % key
					break
				row[key] = clampf(float(v), 0.0, 1.0)
				continue
			if NPC_FLAGS.has(key):
				row[key] = bool(v)
				continue
			match key:
				"id", "base":
					pass
				"name":
					row.name = text(v)
					row.mod_name = v
				"faction":
					if Factions.id_of(str(v)) < 0:
						bad = "faction = none / civil / militia / police / gang / zombie / " + Lang.t("模组 factions 里的 id")
						break
					row.faction = Factions.id_of(str(v))
				"weapons":
					var k: Variant = _kits(v, func(w: String) -> bool: return Inventory.weapon_id(w))
					if k is String or k == null:
						bad = Lang.t("未找到武器「%s」") % str(k)
						break
					row.loadouts = k
				"armor":
					var a: Variant = _kits(v, func(w: String) -> bool: return ArmorKit.has(w))
					if a is String or a == null:
						bad = Lang.t("未找到盔甲「%s」") % str(a)
						break
					row.armor = a
				"look":
					if not v is Dictionary:
						bad = "look = {top_color, pants_color, hair_style, ...}"
						break
					var look =  {}
					for lk: String in v:
						if not Appearance.DEFAULT.has(lk):
							p.warn(Lang.t("%s：look 中的未知字段 %s") % [rel, lk])
							continue
						var lv: Variant = (v as Dictionary)[lk]
						if Appearance.DEFAULT[lk] is Color:
							var c: Variant = ModFX.color(lv)
							if c == null:
								bad = Lang.t("look.%s 必须是颜色") % lk
								break
							look[lk] = c
						elif Appearance.DEFAULT[lk] is bool:
							look[lk] = bool(lv)
						elif Appearance.DEFAULT[lk] is int:
							look[lk] = int(lv) if lv is float or lv is int else int(Appearance.DEFAULT[lk])
						else:
							look[lk] = lv
					row.look = look
				"health":
					if not (v is float or v is int) or float(v) <= 0.0:
						bad = Lang.t("%s 必须是正数") % key
						break
					row.health = clampf(float(v), 0.05, 50.0)
				"strength":
					if not (v is float or v is int) or float(v) <= 0.0:
						bad = Lang.t("%s 必须是正数") % key
						break
					row.strength = clampf(float(v), 0.2, 3.0)
				"brain":
					if not str(v) in ["default", "script", "zombie"]:
						bad = "brain = default | script | zombie"
						break
					row.scripted = str(v) == "script"
					if str(v) == "zombie":
						row.zombie = true
						row.faction = NpcProfile.Faction.ZOMBIE
				"sight", "fov", "hear", "react":
					if not (v is float or v is int) or float(v) <= 0.0:
						bad = Lang.t("%s 必须是正数") % key
						break
					var pr: Array = {"sight": [1.0, 500.0], "fov": [5.0, 180.0], "hear": [1.0, 500.0], "react": [0.05, 10.0]}[key]
					row[key] = clampf(float(v), pr[0], pr[1])
				"voice":
					row.voice = str(v)
				"body":
					if not v is Dictionary:
						bad = "body = {attach = [{part, model, offset, rot, scale, hide}], hide = [部位]}"
						break
					var bd =  {"attach": [], "hide": []}
					for a: Variant in (v as Dictionary).get("attach", []):
						if not a is Dictionary or str((a as Dictionary).get("model", "")) == "":
							bad = Lang.t("body.attach 每项要有 model")
							break
						var ad: Dictionary = a
						var mrel =  str(ad.model) if MapProp.KINDS.has(str(ad.model)) else rel.get_base_dir().path_join(str(ad.model))
						if not MapProp.KINDS.has(mrel) and (p.path(mrel) == "" or not FileAccess.file_exists(p.path(mrel))):
							bad = Lang.t("未找到模型 %s") % str(ad.model)
							break
						if ad.has("part") and str(ad.part) != "" and not DollGeometry.PARTS.has(str(ad.part)):
							bad = Lang.t("没有身体部位「%s」") % str(ad.part)
							break
						var off =  _vec(ad.get("offset"), 3)
						var rot =  _vec(ad.get("rot"), 3)
						(bd.attach as Array).append({"part": str(ad.get("part", "")), "model": mrel, 
							"offset": Vector3(off[0], off[1], off[2]) if not off.is_empty() else Vector3.ZERO, 
							"rot": Quaternion.from_euler(Vector3(rot[0], rot[1], rot[2]) * (PI / 180.0)) if not rot.is_empty() else Quaternion.IDENTITY, 
							"scale": clampf(float(ad.get("scale", 1.0)), 0.01, 20.0), "hide": bool(ad.get("hide", false))})
					if bad != "":
						break
					for hp: Variant in (v as Dictionary).get("hide", []):
						if not DollGeometry.PARTS.has(str(hp)):
							bad = Lang.t("没有身体部位「%s」") % str(hp)
							break
						(bd.hide as Array).append(str(hp))
					if bad != "":
						break
					row.body = bd
				"walk", "run":
					if not (v is float or v is int) or float(v) <= 0.0:
						bad = Lang.t("%s 必须是正数（米/秒）") % key
						break
					row[key] = clampf(float(v), 0.1, float(ModApiExt.NPC_SPEED[key]))
				"icon":
					var icon =  p.path(rel.get_base_dir().path_join(str(v)))
					if icon == "" or not FileAccess.file_exists(icon):
						bad = Lang.t("未找到图标 %s") % str(v)
						break
					row.icon = icon
				"category", "section":
					var cn =  _menu_name(v)
					if cn.is_empty():
						bad = Lang.t("%s = \"id\" 或 {\"id\": ..., \"name\": {...}}") % key
						break
					row["menu_" + key] = cn.id
					if cn.has("name"):
						row["menu_" + key + "_name"] = cn.name
				"anims":
					var am: Variant = _npc_anims(v)
					if am is String:
						bad = str(am)
						break
					row.anims = am
				"hidden":
					row.hidden = bool(v)
				_:
					p.warn(Lang.t("%s：未知字段 %s") % [rel, key])
		if bad != "":
			p.error("%s: %s" % [rel, bad])
			continue
		row.mod = p.id
		npcs[id] = row
		_claim("npc", id, p)
