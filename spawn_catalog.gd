class_name SpawnCatalog
extends RefCounted

const ICON_DIR =  "res://resources/ui/spawn/"
const DOLL =  "doll"
const DOLL_NAME =  "默认人偶"
const NPC =  "npc"
static var NPC_PRESETS: Dictionary = BUILTIN_NPC_PRESETS.duplicate()
const BUILTIN_NPC_PRESETS =  {

	"npc": "civilian", "npc_civilian2": "civilian2", "npc_armed": "armed", "npc_militia": "militia", 
	"npc_police": "police", "npc_thug": "thug", "npc_villain": "villain", "npc_militant": "militant", 
	"npc_maniac": "maniac", "npc_zombie": "zombie", 
}
const SPAWNED =  "Spawned"
const DOLLS =  "Dolls"
const SKIN =  0.004
const CLEAR_STEP =  0.05
const CLEAR_MAX =  1.5

const BUILTIN_CATEGORIES =  [
	{"id": "props", "name": "道具", "sections": [["interior", "家具"], ["clutter", "杂物"]]}, 
	{"id": "entities", "name": "实体", "sections": [["explosive", "爆炸物"], ["spawn", "重生点"], ["defense", "防御"], ["workshop", "改装"], ["torture", "刑具"]]}, 
	{"id": "npcs", "name": "人偶", "sections": [["dolls", "人偶"], ["npc", "NPC"]]}, 
	{"id": "items", "name": "物品", "sections": [["medical", "医疗"], ["ammo", "弹药"]]}, 
	{"id": "vehicles", "name": "载具", "sections": [["cars", "汽车"]]}, 
]
const VEHICLES =  {"sedan": ["Sedan", "轿车"]}
const WEAPON_CATEGORY =  "weapons"
const WEAPON_SECTIONS =  [["primary", "主武器"], ["secondary", "副武器"]]
const WEAPON_BEFORE =  "items"
const WEAPON_ICON_DIR =  "res://resources/ui/weapons/"
const ARMOR_CATEGORY =  "armor"
const ARMOR_SECTIONS =  [["body", "防弹衣"], ["head", "头盔"], ["gear", "装备"]]
const HOST_ONLY =  ["spawnpoint"]
const ARMOR_ICON_DIR =  "res://resources/ui/armor/"

const BUILTIN_ENTRIES =  [
	["table", "props", "interior"], 
	["bed", "props", "interior"], 
	["plankbed", "props", "interior"], 
	["lamp", "props", "interior"], 
	["tv", "props", "interior"], 
	["monitor", "props", "interior"], 
	["clock", "props", "interior"], 
	["radio", "props", "interior"], 
	["crate", "props", "clutter"], 
	["barrel", "props", "clutter"], 
	["plank", "props", "clutter"], 
	["nail", "props", "clutter"], 
	["board", "props", "clutter"], 
	["camera", "props", "clutter"], 
	["phone", "props", "clutter"], 
	["smartphone", "props", "clutter"], 
	["button", "props", "clutter"], 
	["explbarrel", "entities", "explosive"], 
	["oil", "entities", "explosive"], 
	["spawnpoint", "entities", "spawn"], 
	[PropTurret.KIND, "entities", "defense"], 
	[PropGunBench.KIND, "entities", "workshop"], 
	[PropRack.KIND, "entities", "torture"], 
	[PropGuillotine.KIND, "entities", "torture"], 
	[PropShredder.KIND, "entities", "torture"], 
	[DOLL, "npcs", "dolls"], 
	[NPC, "npcs", "npc"], 
	["npc_civilian2", "npcs", "npc"], 
	["npc_armed", "npcs", "npc"], 
	["npc_militia", "npcs", "npc"], 
	["npc_police", "npcs", "npc"], 
	["npc_thug", "npcs", "npc"], 
	["npc_villain", "npcs", "npc"], 
	["npc_militant", "npcs", "npc"], 
	["npc_maniac", "npcs", "npc"], 
	["npc_zombie", "npcs", "npc"], 
	["bandage", "items", "medical"], 
	["smallmed", "items", "medical"], 
	["medmed", "items", "medical"], 
	["painkiller", "items", "medical"], 
	["ammo_pistol", "items", "ammo"], 
	["ammo_revolver", "items", "ammo"], 
	["ammo_rifle", "items", "ammo"], 
	["ammo_smg", "items", "ammo"], 
	["ammo_shotgun", "items", "ammo"], 
	["ammo_sniper", "items", "ammo"], 
	["sedan", "vehicles", "cars"], 
	["armor_light", "armor", "body"], 
	["armor_mid", "armor", "body"], 
	["armor_vest", "armor", "body"], 
	["armor_heavy", "armor", "body"], 
	["helmet_nv", "armor", "head"], 
	["helmet_steel", "armor", "head"], 
	["helmet_riot", "armor", "head"], 
	["helmet_riot_visor", "armor", "head"], 
	["helmet_tactical", "armor", "head"], 
	["helmet_heavy", "armor", "head"], 
	["headlamp", "armor", "gear"], 
]

static var selected =  "crate"
static var CATEGORIES: Array = BUILTIN_CATEGORIES.duplicate(true)
static var ENTRIES: Array = BUILTIN_ENTRIES.duplicate(true)
static var _icons =  {}
static var _doll_mass =  -1.0


static func ids() -> Array[String]:
	var out: Array[String] = []
	for e in ENTRIES:
		out.append(str(e[0]))
	return out


static func entries_in(category: String, section: String = "") -> Array[String]:
	var out: Array[String] = []
	for e in ENTRIES:
		if e[1] == category and (section == "" or e[2] == section):
			out.append(str(e[0]))
	return out


static func menu_ids() -> Array[String]:
	var out: Array[String] = []
	for id in ids():
		if not (Net.is_client() and HOST_ONLY.has(id)):
			out.append(id)
	out.append_array(weapon_ids())
	return out


static func menu_entries(category: String, section: String = "") -> Array[String]:
	var out: Array[String] = []
	for id in entries_in(category, section):
		if not (Net.is_client() and HOST_ONLY.has(id)):
			out.append(id)
	if category == WEAPON_CATEGORY:
		for id in weapon_ids():
			if section == "" or weapon_section(id) == section:
				out.append(id)
	return out


static func menu_categories() -> Array:
	var out =  []
	for c in CATEGORIES:
		if c.id == WEAPON_BEFORE:
			out.append({"id": WEAPON_CATEGORY, "name": "武器", "sections": weapon_sections()})
			out.append({"id": ARMOR_CATEGORY, "name": "护甲", "sections": ARMOR_SECTIONS})
		out.append(c)
	return out


static func sections(category: String) -> Array:
	for c in menu_categories():
		if c.id == category:
			return c.sections
	return []


static func weapon_ids() -> Array[String]:
	var out: Array[String] = []
	for table in [Loadout.PRIMARY, Loadout.SECONDARY]:
		for id in table:
			out.append(str(id))
	return out


static func is_weapon(id: String) -> bool:
	return Loadout.PRIMARY.has(id) or Loadout.SECONDARY.has(id)


static func is_armor(id: String) -> bool:
	return ArmorKit.has(id)


static func armor_section(id: String) -> String:
	if not ArmorKit.has(id):
		return ""
	return "head" if ArmorKit.slot_of(id) == ArmorKit.Slot.HEAD else "body"


static func weapon_sections() -> Array:
	var out: Array = WEAPON_SECTIONS.duplicate()
	var seen =  {}
	for id in weapon_ids():
		var c =  ModWeapons.category_of(id)
		if c.is_empty() or seen.has(c.key):
			continue
		seen[c.key] = true
		out.append(["cat:" + str(c.key), str(c.name)])
	return out


static func weapon_section(id: String) -> String:
	var c =  ModWeapons.category_of(id)
	if not c.is_empty():
		return "cat:" + str(c.key)
	if Loadout.PRIMARY.has(id):
		return "primary"
	if Loadout.SECONDARY.has(id):
		return "secondary"
	return ""


static func category_of(id: String) -> String:
	if is_weapon(id):
		return WEAPON_CATEGORY
	if is_armor(id):
		return ARMOR_CATEGORY
	for e in ENTRIES:
		if e[0] == id:
			return str(e[1])
	return ""


static func section_of(id: String) -> String:
	if is_weapon(id):
		return weapon_section(id)
	if is_armor(id):
		return armor_section(id)
	for e in ENTRIES:
		if e[0] == id:
			return str(e[2])
	return ""


static func is_doll(id: String) -> bool:
	return id == DOLL or NPC_PRESETS.has(id)


static func is_npc(id: String) -> bool:
	return NPC_PRESETS.has(id)


static func is_vehicle(id: String) -> bool:
	return VEHICLES.has(id)


static func display_name(id: String) -> String:
	if id == DOLL:
		return Lang.t(DOLL_NAME)
	if NPC_PRESETS.has(id):
		return Lang.t(NpcProfile.display_name(str(NPC_PRESETS[id])))
	if VEHICLES.has(id):
		return Lang.t(str(VEHICLES[id][1]))
	if is_weapon(id):
		return Loadout.display_name(id)
	if is_armor(id):
		return Lang.t(ArmorKit.display_name(id))
	return MapProp.display_name(id)


static func use_mods(defs: Dictionary) -> void :
	CATEGORIES = BUILTIN_CATEGORIES.duplicate(true)
	ENTRIES = []
	for e: Array in BUILTIN_ENTRIES:
		var k: Dictionary = defs.get(str(e[0]), {})
		if not bool(k.get("hidden", false)):
			ENTRIES.append(e.duplicate())
	_icons.clear()
	for id: String in defs:
		var k: Dictionary = defs[id]
		if not bool(k.get("hidden", false)) and is_armor(id) and ArmorKit.is_mod(id):
			ENTRIES.append([id, ARMOR_CATEGORY, armor_section(id)])
			continue
		if bool(k.get("hidden", false)) or category_of(id) != "":
			continue
		var cat =  str(k.get("menu_category", "props"))
		var sec =  str(k.get("menu_section", ModContent.PROP_SECTION[0]))
		var row =  {}
		for c: Dictionary in CATEGORIES:
			if c.id == cat:
				row = c
		if row.is_empty():
			row = {"id": cat, "name": str(k.get("menu_category_name", cat)), "sections": []}
			CATEGORIES.append(row)
		var has_sec =  false
		for one: Array in row.sections:
			has_sec = has_sec or one[0] == sec
		if not has_sec:
			(row.sections as Array).append([sec, str(k.get("menu_section_name", ModContent.PROP_SECTION[1] if sec == ModContent.PROP_SECTION[0] else sec))])
		ENTRIES.append([id, cat, sec])


static func use_mod_npcs(rows: Dictionary) -> void :
	NPC_PRESETS = BUILTIN_NPC_PRESETS.duplicate()
	for id: String in rows:
		var k: Dictionary = rows[id]
		NPC_PRESETS[id] = id
		_icons.erase(id)
		if bool(k.get("hidden", false)):
			continue
		var cat =  str(k.get("menu_category", "npcs"))
		var sec =  str(k.get("menu_section", NPC))
		var row =  {}
		for c: Dictionary in CATEGORIES:
			if c.id == cat:
				row = c
		if row.is_empty():
			row = {"id": cat, "name": str(k.get("menu_category_name", cat)), "sections": []}
			CATEGORIES.append(row)
		var has_sec =  false
		for one: Array in row.sections:
			has_sec = has_sec or one[0] == sec
		if not has_sec:
			(row.sections as Array).append([sec, str(k.get("menu_section_name", sec))])
		ENTRIES.append([id, cat, sec])


static func icon(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	if NPC_PRESETS.has(id) and not BUILTIN_NPC_PRESETS.has(id):
		var row: Dictionary = NpcProfile.PRESETS.get(id, {})
		if row.has("icon"):
			_icons[id] = ModAssets.texture(str(row.icon))
		else:
			var base =  str(row.get("base", NpcProfile.DEFAULT))
			var entry =  NPC
			for e: String in BUILTIN_NPC_PRESETS:
				if BUILTIN_NPC_PRESETS[e] == base:
					entry = e
			_icons[id] = icon(entry)
		return _icons[id]
	var mk: Dictionary = MapProp.KINDS.get(id, {})
	if mk.has("icon"):
		_icons[id] = ModAssets.texture(str(mk.icon))
		return _icons[id]
	if mk.has("icon_of") and str(mk.icon_of) != id:
		_icons[id] = icon(str(mk.icon_of))
		return _icons[id]
	var path =  (ARMOR_ICON_DIR if is_armor(id) else ICON_DIR) + "%s.png" % id
	var tex: Texture2D = ModWeapons.icon(id) if is_weapon(id) else (load(path) as Texture2D if ResourceLoader.exists(path) else null)
	_icons[id] = tex
	return tex


static func stats(id: String) -> Array:
	var rows =  []
	if is_weapon(id):
		return weapon_stats(id)
	if is_armor(id):
		return ArmorKit.stat_rows(id)
	if MapProp.type_of(id) == PropTurret.KIND:
		return PropTurret.stat_rows()
	if is_doll(id):
		rows.append(["质量", "%.1f kg" % doll_mass()])
		rows.append(["部位", "%d" % DollRig.MASS.size()])
		return rows
	if VEHICLES.has(id):
		var vd =  VehicleDef.get_def(str(VEHICLES[id][0]))
		rows.append(["质量", "%s kg" % _num(vd.mass)])
		rows.append(["座位", str(vd.seats().size())])
		return rows
	return rows


static func weapon_stats(id: String) -> Array:
	var primary =  Loadout.PRIMARY.has(id)
	var desc =  str((Loadout.PRIMARY if primary else Loadout.SECONDARY)[id]["desc"])
	var raw =  desc.split(" · ")
	var parts =  Lang.t(desc).split(" · ")
	if parts.size() != raw.size():
		parts = raw
	var rows =  [["栏位", "主武器" if primary else "副武器"]]
	if raw.size() < 2:
		if desc != "":
			rows.append(["说明", Lang.t(desc)])
		return rows
	var names =  ["类型", "握持", "攻击"] if raw[0] == "近战" else ["射击", "弹匣", "口径"]
	for i in mini(parts.size(), names.size()):
		rows.append([names[i], parts[i]])
	if parts.size() > names.size():
		rows.append(["配置", " · ".join(parts.slice(names.size()))])
	if FPWeapon.STATS.has(id):
		var st: Dictionary = FPWeapon.STATS[id]
		var pw =  float(st.impulse) / FPWeapon.RIFLE_IMPULSE
		var n =  int(st.get("pellets", 1))
		rows.append(["威力", "%.2f" % pw if n <= 1 else "%.2f ×%d" % [pw, n]])
	return rows


static func doll_mass() -> float:
	if _doll_mass < 0.0:
		_doll_mass = 0.0
		for part in DollRig.MASS:
			_doll_mass += float(DollRig.MASS[part])
	return _doll_mass


static func _num(v: float) -> String:
	if absf(v - roundf(v)) < 0.005:
		return str(int(roundf(v)))
	if v < 1.0:
		return "%.3f" % v if absf(v * 100.0 - roundf(v * 100.0)) > 0.05 else "%.2f" % v
	return "%.2f" % v if absf(v * 10.0 - roundf(v * 10.0)) > 0.05 else "%.1f" % v


static func placement(id: String, hit: Dictionary, face_yaw: float, space: PhysicsDirectSpaceState3D, 
		exclude: Array[RID], scale: float = 1.0) -> Variant:
	if hit.is_empty():
		return null
	var n: Vector3 = (hit.normal as Vector3).normalized()
	var p: Vector3 = hit.position
	var basis =  Basis(Vector3.UP, face_yaw + float((MapProp.KINDS.get(id, {}) as Dictionary).get("yaw", 0.0)))
	if is_doll(id):
		if n.y < 0.6:
			var q =  PhysicsRayQueryParameters3D.create(p + n * 0.45 + Vector3.UP * 0.2, p + n * 0.45 + Vector3.DOWN * 3.0)
			q.exclude = exclude
			var down =  space.intersect_ray(q)
			if down.is_empty():
				return null
			p = down.position
		return Transform3D(basis, p)
	if VEHICLES.has(id):
		return _vehicle_place(id, hit, face_yaw, space, exclude)
	if not MapProp.KINDS.has(id):
		return null
	var bb =  MapProp.bounds(id)
	var half =  bb.size * 0.5 * scale
	var mid =  basis * (bb.get_center() * scale)
	var reach =  absf(n.dot(basis.x)) * half.x + absf(n.dot(basis.y)) * half.y + absf(n.dot(basis.z)) * half.z
	var origin =  p + n * (reach + SKIN) - mid
	var box =  BoxShape3D.new()
	box.size = (half * 2.0 - Vector3.ONE * SKIN * 2.0).max(Vector3.ONE * 0.002)
	var sq =  PhysicsShapeQueryParameters3D.new()
	sq.shape = box
	sq.exclude = exclude
	var lift =  0.0
	while lift <= CLEAR_MAX * maxf(scale, 1.0):
		sq.transform = Transform3D(basis, origin + mid + n * lift)

		if space.intersect_shape(sq, 1).is_empty():
			return Transform3D(basis, origin + n * lift)
		lift += CLEAR_STEP
	return Transform3D(basis, origin)


static func _vehicle_place(id: String, hit: Dictionary, face_yaw: float, space: PhysicsDirectSpaceState3D, 
		exclude: Array[RID]) -> Variant:
	var vd =  VehicleDef.get_def(str(VEHICLES[id][0]))
	var b: Dictionary = vd.data.get("bounds", {})
	if b.is_empty():
		return null
	var lo =  VehicleDef.v3(b["min"])
	var hi =  VehicleDef.v3(b["max"])
	var basis =  Basis(Vector3.UP, face_yaw + PI * 0.5)
	var p: Vector3 = hit.position
	var n: Vector3 = (hit.normal as Vector3).normalized()
	if n.y < 0.6:
		var q =  PhysicsRayQueryParameters3D.create(p + n * 1.5 + Vector3.UP * 0.5, p + n * 1.5 + Vector3.DOWN * 4.0)
		q.exclude = exclude
		var down =  space.intersect_ray(q)
		if down.is_empty():
			return null
		p = down.position
	var box =  BoxShape3D.new()
	box.size = Vector3(hi.x - lo.x, hi.y - lo.y - 0.25, hi.z - lo.z)
	var sq =  PhysicsShapeQueryParameters3D.new()
	sq.shape = box
	sq.exclude = exclude
	var lift =  0.05
	while lift <= CLEAR_MAX + 1.5:
		var origin =  p + Vector3.UP * lift
		sq.transform = Transform3D(basis, origin + basis * ((lo + hi) * 0.5 + Vector3.UP * 0.125))
		if space.intersect_shape(sq, 1).is_empty():
			return Transform3D(basis, origin)
		lift += CLEAR_STEP * 2.0
	return Transform3D(basis, p + Vector3.UP * 0.05)


static func warm(id: String) -> void :
	if is_weapon(id):
		WeaponDef.load_weapon(id)
		return
	if VEHICLES.has(id):
		VehicleDef.get_def(str(VEHICLES[id][0]))
	if MapProp.KINDS.has(id):
		MapProp.mesh_of(id)
	if NPC_PRESETS.has(id):
		var row: Dictionary = NpcProfile.PRESETS.get(str(NPC_PRESETS[id]), {})
		for kit in row.get("loadouts", []):
			for w in kit:
				if not WeaponDef._scenes.has(str(w)):
					WeaponDef.load_weapon(str(w))


static func create(id: String, parent_of: Node, profile: NpcProfile = null) -> Node3D:
	var scene =  parent_of.get_tree().current_scene
	if scene == null:
		scene = parent_of.get_tree().root
	if is_doll(id):
		var doll =  make_doll(id)
		if profile != null and doll is Npc:
			(doll as Npc).profile = profile
		_holder(scene, DOLLS).add_child(doll, true)
		return doll
	if VEHICLES.has(id):
		var car =  make_vehicle(id)
		_holder(scene, SPAWNED).add_child(car, true)
		return car
	var prop =  MapProp.create(id)
	if prop == null:
		return null
	_holder(scene, SPAWNED).add_child(prop, true)
	return prop


static func make_doll(id: String) -> TrainingDummy:
	var doll: TrainingDummy = Npc.new() if is_npc(id) else TrainingDummy.new()
	if doll is Npc:
		(doll as Npc).preset = str(NPC_PRESETS[id])
	doll.name = "Npc" if is_npc(id) else "Doll"
	return doll


static func make_vehicle(id: String) -> Vehicle:
	var car =  Vehicle.new()
	car.vid = str(VEHICLES[id][0])
	car.name = "Vehicle"
	return car


static func vehicle_id(vid: String) -> String:
	for id in VEHICLES:
		if str(VEHICLES[id][0]) == vid:
			return str(id)
	return ""


static func put(node: Node3D, id: String, xf: Transform3D) -> void :
	if is_doll(id):
		node.global_position = xf.origin
		node.rotation.y = xf.basis.get_euler().y + PI
	else:
		node.global_transform = xf


static func _holder(scene: Node, holder_name: String) -> Node3D:
	var h =  scene.get_node_or_null(holder_name) as Node3D
	if h == null:
		h = Node3D.new()
		h.name = holder_name
		scene.add_child(h)
	return h


static func deletable(collider: Object, player: Player) -> Node3D:
	if collider == null or not is_instance_valid(collider):
		return null
	if collider is DollPart:
		var rd =  (collider as DollPart).ragdoll
		if rd == null or (player != null and rd == player.ragdoll):
			return null
		var owner =  rd.get_parent()
		return owner as Node3D if owner is TrainingDummy else null
	if collider is MapProp:
		return collider as Node3D
	if collider is RigidBody3D:
		return collider as Node3D
	return null
