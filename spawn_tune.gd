class_name SpawnTune
extends RefCounted

const FILE =  "user://spawn_tune.cfg"
const FACTIONS =  [
	[NpcProfile.Faction.CIVIL, "平民", false], 
	[NpcProfile.Faction.MILITIA, "民兵", false], 
	[NpcProfile.Faction.POLICE, "特警", false], 
	[NpcProfile.Faction.GANG, "帮派", true], 
	[NpcProfile.Faction.NONE, "无阵营", true], 
]
const FIELDS =  {
	"mass": {"name": "质量", "unit": "kg", "lo": 0.01, "hi": 100000.0}, 
	"scale": {"name": "缩放", "unit": "×", "lo": 0.1, "hi": 10.0}, 
	"friction": {"name": "摩擦", "unit": "", "lo": 0.0, "hi": 1.0}, 
	"bounce": {"name": "弹性", "unit": "", "lo": 0.0, "hi": 1.0}, 
	"gravity": {"name": "重力", "unit": "×", "lo": -5.0, "hi": 5.0}, 
	"damp": {"name": "阻力", "unit": "", "lo": 0.0, "hi": 20.0}, 
	"frozen": {"name": "冻结", "flag": true}, 
	"power": {"name": "威力", "unit": "", "lo": 0.0, "hi": 500.0}, 
	"push": {"name": "冲击", "unit": "", "lo": 0.0, "hi": 500.0}, 
	"radius": {"name": "半径", "unit": "m", "lo": 0.5, "hi": 40.0}, 
	"fragments": {"name": "碎片", "unit": "", "lo": 0.0, "hi": 64.0, "whole": true}, 
	"hp": {"name": "耐久", "unit": "", "lo": 1.0, "hi": 100000.0}, 
	"fuse": {"name": "引信", "unit": "s", "lo": 0.0, "hi": 30.0}, 
	"impact": {"name": "撞击引爆", "flag": true}, 
	"faction": {"name": "阵营", "pick": true}, 
	"god": {"name": "无敌", "flag": true}, 
	"vest": {"name": "防弹衣", "pick": true, "slot": ArmorKit.Slot.BODY}, 
	"helmet": {"name": "头盔", "pick": true, "slot": ArmorKit.Slot.HEAD}, 
}
const KEYS =  ["mass", "scale", "friction", "bounce", "gravity", "damp", "frozen", 
	"power", "radius", "fragments", "hp", "fuse", "impact", "faction", "god", "vest", "helmet", "push"]
const WEAR =  ["vest", "helmet"]
const WEAR_DEFAULT =  0
const WEAR_NONE =  1
const WEAR_FIRST =  2
const BODY =  ["mass", "scale"]
const PHYSICS =  ["friction", "bounce", "gravity", "damp", "frozen"]
const BLAST =  ["power", "push", "radius", "fragments", "hp", "fuse", "impact"]
const PHYSICS_GROUP =  "属性"
const BLAST_GROUP =  "爆炸"
const FX_MIN =  0.3
const FX_MAX =  4.0
const MAX_SEND =  16

static var path =  FILE
static var _vals =  {}
static var _loaded =  false


static func groups(id: String) -> Array:
	if SpawnCatalog.is_doll(id):
		return [["", (["faction"] if has_faction(id) else []) + WEAR + ["god"]]]
	if not MapProp.KINDS.has(id):
		return []
	var out =  [["", BODY + (["faction"] if MapProp.type_of(id) == PropTurret.KIND else [])], [PHYSICS_GROUP, PHYSICS]]
	if blast_of(id) != null:
		out.append([BLAST_GROUP, BLAST])
	return out


static func keys_of(id: String) -> Array:
	var out =  []
	for g in groups(id):
		out.append_array(g[1])
	return out


static func has_faction(id: String) -> bool:
	if not SpawnCatalog.is_npc(id):
		return false
	var row: Dictionary = NpcProfile.PRESETS.get(str(SpawnCatalog.NPC_PRESETS[id]), {})
	return not bool(row.get("zombie", false))


static func blast_of(id: String) -> ExplosionDef:
	var k: Dictionary = MapProp.KINDS.get(id, {})
	if not k.has("blast"):
		return null
	return Blasts.def(str(k.blast))


static func base(id: String, key: String, tune: Dictionary = {}) -> float:
	var k: Dictionary = MapProp.KINDS.get(id, {})
	match key:
		"mass":
			var s =  limit("scale", float(tune.get("scale", 1.0)))
			return limit("mass", float(k.get("mass", 1.0)) * s * s * s)
		"friction":
			return MapProp.friction_of(id)
		"scale", "gravity", "impact":
			return 1.0
		"power":
			return blast_of(id).power
		"push":
			return blast_of(id).shove()
		"radius":
			var src =  blast_of(id)
			if not tune.has("power"):
				return src.radius
			var p =  limit("power", float(tune.power))
			return limit("radius", src.radius * pow(maxf(p, 0.0) / maxf(src.power, 0.01), 1.0 / 3.0))
		"fragments":
			return float(blast_of(id).fragments)
		"hp":
			return float(k.get("hp", 100.0))
		"fuse":
			var f: Vector2 = k.get("fuse", Vector2.ZERO)
			return (f.x + f.y) * 0.5
		"faction":
			if MapProp.type_of(id) == PropTurret.KIND:
				return float(PropTurret.ANY)
			var row: Dictionary = NpcProfile.PRESETS.get(str(SpawnCatalog.NPC_PRESETS.get(id, "")), {})
			return float(int(row.get("faction", NpcProfile.Faction.CIVIL)))
	return 0.0


static func limit(key: String, v: float) -> float:
	var f: Dictionary = FIELDS.get(key, {})
	if f.is_empty():
		return v
	if f.has("flag"):
		return 1.0 if v >= 0.5 else 0.0
	if f.has("pick") and f.has("slot"):
		var n =  ArmorKit.ids_in(int(f.slot)).size()
		var i =  int(v) if not is_nan(v) else WEAR_DEFAULT
		return float(i) if i >= WEAR_DEFAULT and i < WEAR_FIRST + n else float(WEAR_DEFAULT)
	if f.has("pick"):
		if int(v) == PropTurret.ANY:
			return float(PropTurret.ANY)
		for row in factions():
			if int(row[0]) == int(v):
				return float(int(row[0]))
		return float(int(FACTIONS[0][0]))
	if is_nan(v):
		v = float(f.lo)
	v = clampf(v, float(f.lo), float(f.hi))
	return roundf(v) if f.has("whole") else v


static func resolved(id: String, tune: Dictionary) -> Dictionary:
	var out =  {}
	for key in keys_of(id):
		out[key] = limit(key, float(tune[key])) if tune.has(key) else base(id, key, tune)
	return out


static func mine(id: String) -> Dictionary:
	_load()
	var out =  {}
	var d: Dictionary = _vals.get(id, {})
	var keys =  keys_of(id)
	for key in d:
		if keys.has(key):
			out[key] = float(d[key])
	return out


static func value(id: String, key: String) -> float:
	return float(resolved(id, mine(id)).get(key, 0.0))


static func edited(id: String, key: String = "") -> bool:
	var d =  mine(id)
	return not d.is_empty() if key == "" else d.has(key)


static func put(id: String, key: String, v: float) -> void :
	_load()
	if not keys_of(id).has(key):
		return
	var d: Dictionary = _vals.get(id, {})
	d[key] = limit(key, v)
	if is_equal_approx(float(d[key]), base(id, key, d)):
		d.erase(key)
	if d.has("mass") and is_equal_approx(float(d.mass), base(id, "mass", d)):
		d.erase("mass")
	if d.has("radius") and is_equal_approx(float(d.radius), base(id, "radius", d)):
		d.erase("radius")
	if d.is_empty():
		_vals.erase(id)
	else:
		_vals[id] = d
	_save()


static func reset(id: String) -> void :
	_load()
	if _vals.has(id):
		_vals.erase(id)
		_save()


static func shown(key: String, v: float) -> String:
	if FIELDS.get(key, {}).has("whole"):
		return str(int(roundf(v)))
	var t =  ("%.3f" if absf(v) < 10.0 else "%.2f") % v
	t = t.rstrip("0").rstrip(".")
	return "0" if t == "-0" or t == "" else t


static func choices(id: String, key: String) -> Array:
	if key == "faction":
		var out =  [[PropTurret.ANY, "默认"]] if MapProp.type_of(id) == PropTurret.KIND else []
		for row in factions():
			out.append([int(row[0]), str(row[1])])
		return out
	var f: Dictionary = FIELDS.get(key, {})
	if not f.has("slot"):
		return []
	var out =  [[WEAR_DEFAULT, "默认" if SpawnCatalog.is_npc(id) else "无"]]
	if SpawnCatalog.is_npc(id):
		out.append([WEAR_NONE, "无"])
	var list =  ArmorKit.ids_in(int(f.slot))
	for i in list.size():
		out.append([WEAR_FIRST + i, ArmorKit.display_name(str(list[i]))])
	return out


static func wear(doll: TrainingDummy, tune: Dictionary) -> void :
	for key in WEAR:
		if not tune.has(key):
			continue
		var slot =  int(FIELDS[key].slot)
		var v =  int(limit(key, float(tune[key])))
		if v == WEAR_DEFAULT:
			continue
		if v == WEAR_NONE:
			var a =  DollArmor.of_ragdoll(doll.ragdoll)
			if a != null:
				a.take_off(slot)
			continue
		var list =  ArmorKit.ids_in(slot)
		DollArmor.ensure(doll.ragdoll).put_on(str(list[v - WEAR_FIRST]))


static func faction_name(f: int) -> String:
	for row in factions():
		if int(row[0]) == f:
			return str(row[1])
	return ""


static func write(w: NetWriter, tune: Dictionary) -> void :
	var keys =  []
	for key in tune:
		if KEYS.has(key):
			keys.append(key)
	var n =  mini(keys.size(), MAX_SEND)
	w.u8(n)
	for i in n:
		w.u8(KEYS.find(keys[i]))
		w.f32(float(tune[keys[i]]))


static func read(r: NetReader, id: String) -> Dictionary:
	var out =  {}
	if r.left() <= 0:
		return out
	var n =  mini(r.u8(), MAX_SEND)
	var keys =  keys_of(id)
	for i in n:
		var k =  r.u8()
		var v =  r.f32()
		if not r.ok:
			return {}
		if k < KEYS.size() and keys.has(KEYS[k]):
			out[KEYS[k]] = limit(str(KEYS[k]), v)
	return out


static func blast_now(id: String, fallback: ExplosionDef) -> ExplosionDef:
	var tune =  mine(id)
	if fallback == null or not (tune.has("power") or tune.has("push") or tune.has("radius") or tune.has("fragments")):
		return fallback
	var v =  resolved(id, tune)
	return blast_def(blast_of(id), float(v.power), float(v.radius), int(v.fragments), float(v.push))


static func blast_def(src: ExplosionDef, power: float, radius: float, fragments: int, push: float = -1.0) -> ExplosionDef:
	var d =  src.duplicate() as ExplosionDef
	d.power = power
	d.push = push if push >= 0.0 else src.push
	d.radius = radius
	d.fragments = fragments
	var k =  clampf(radius / maxf(src.radius, 0.01), FX_MIN, FX_MAX)
	d.fireball = src.fireball * k
	d.scorch = src.scorch * k
	d.set_meta("base", Blasts.id_of(src))
	d.set_meta(Blasts.ID, Blasts.id_of(src))
	d.set_meta(Blasts.ROOT, Blasts.root_of(src))
	return d


static func factions() -> Array:
	var out: Array = FACTIONS.duplicate()
	for n in Factions.names():
		var row =  Factions.mod_row(Factions.id_of(n))
		if not row.is_empty():
			out.append([int(row.id), Factions.display(int(row.id)), bool(row.get("hostile", false))])
	return out


static func join(p: NpcProfile, faction: int) -> void :
	if faction == NpcProfile.Faction.ZOMBIE:
		p.faction = faction as NpcProfile.Faction
		return
	var mod =  Factions.mod_row(faction)
	if not mod.is_empty():
		p.faction = faction as NpcProfile.Faction
		p.hostile = bool(mod.get("hostile", p.hostile))
		p.law = bool(mod.get("law", false))
		return
	for row in FACTIONS:
		if int(row[0]) == faction:
			p.faction = faction as NpcProfile.Faction
			p.hostile = bool(row[2])
			p.law = p.law and faction == NpcProfile.Faction.POLICE
			return


static func apply(node: Node3D, id: String, tune: Dictionary) -> void :
	if node == null or tune.is_empty():
		return
	var v =  resolved(id, tune)
	if node is TrainingDummy:
		var doll =  node as TrainingDummy
		if doll.bleeding != null and v.has("god"):
			doll.bleeding.immortal = float(v.god) > 0.5
		var npc =  node as Npc
		if npc != null and npc.profile != null and tune.has("faction"):
			join(npc.profile, int(v.faction))
		wear(doll, tune)
		return
	var body =  node as RigidBody3D
	if body == null:
		return
	if tune.has("scale"):
		body.scale = Vector3.ONE * float(v.scale)
	if tune.has("mass") or tune.has("scale"):
		body.mass = float(v.mass)
	if tune.has("friction") or tune.has("bounce"):
		var m =  PhysicsMaterial.new()
		m.friction = float(v.friction)
		m.bounce = float(v.bounce)
		body.physics_material_override = m
	if tune.has("gravity"):
		body.gravity_scale = float(v.gravity)
	if tune.has("damp"):
		body.linear_damp = float(v.damp)
	if node is PropTurret and tune.has("faction"):
		(node as PropTurret).set_faction(int(v.faction))
	var prop =  node as MapProp
	if prop != null and v.has("power") and BLAST.any( func(k: String) -> bool: return tune.has(k)):
		var def =  blast_of(id)
		if tune.has("power") or tune.has("push") or tune.has("radius") or tune.has("fragments"):
			def = blast_def(def, float(v.power), float(v.radius), int(v.fragments), float(v.push))
		prop.set_blast(def, float(v.hp), float(v.fuse), float(v.impact) > 0.5)
	if float(v.get("frozen", 0.0)) > 0.5:
		body.set_meta(ToolDrag.FROZEN, body.freeze_mode)
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		body.freeze = true


static func _load() -> void :
	if _loaded:
		return
	_loaded = true
	var cfg =  ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for id in cfg.get_sections():
		var d =  {}
		for key in cfg.get_section_keys(id):
			if FIELDS.has(key):
				d[key] = limit(key, float(cfg.get_value(id, key, 0.0)))
		if not d.is_empty():
			_vals[id] = d


static func _save() -> void :
	var cfg =  ConfigFile.new()
	for id in _vals:
		var d: Dictionary = _vals[id]
		for key in d:
			cfg.set_value(id, key, d[key])
	cfg.save(path)
