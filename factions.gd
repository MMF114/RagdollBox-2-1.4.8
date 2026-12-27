class_name Factions
extends RefCounted

const BUILTIN =  {"none": NpcProfile.Faction.NONE, "civil": NpcProfile.Faction.CIVIL, "militia": NpcProfile.Faction.MILITIA, 
	"police": NpcProfile.Faction.POLICE, "gang": NpcProfile.Faction.GANG, "zombie": NpcProfile.Faction.ZOMBIE}
const ALIASES =  {"civilian": "civil"}
const MOD_BASE =  16
const MAX =  255

static var defs =  {}
static var _by_id =  {}
static var _rel =  {}


static func use_mods(rows: Dictionary) -> void :
	defs = {}
	_by_id = {}
	_rel = {}
	var next =  MOD_BASE
	for name: String in rows:
		var row: Dictionary = (rows[name] as Dictionary).duplicate(true)
		if BUILTIN.has(name):
			row.id = int(BUILTIN[name])
		else:
			if next > MAX:
				continue
			row.id = next
			next += 1
		defs[name] = row
		_by_id[int(row.id)] = name
	for name: String in defs:
		var me =  int(defs[name].id)
		for a: Variant in defs[name].get("allies", []):
			var o =  id_of(str(a))
			if o >= 0 and o != me:
				_rel[_key(me, o)] = 1
		for e: Variant in defs[name].get("enemies", []):
			var o =  id_of(str(e))
			if o >= 0:
				_rel[_key(me, o)] = -1


static func _key(a: int, b: int) -> int:
	return mini(a, b) * 256 + maxi(a, b)


static func id_of(name: String) -> int:
	var n =  str(ALIASES.get(name, name))
	if defs.has(n):
		return int(defs[n].id)
	if BUILTIN.has(n):
		return int(BUILTIN[n])
	return -1


static func name_of(id: int) -> String:
	if _by_id.has(id):
		return str(_by_id[id])
	for k: String in BUILTIN:
		if int(BUILTIN[k]) == id:
			return k
	return ""


static func display(id: int) -> String:
	var n =  name_of(id)
	if defs.has(n) and defs[n].has("name"):
		return ModContent.text(defs[n].name)
	return n


static func valid(id: int) -> bool:
	return name_of(id) != ""


static func relation(a: int, b: int) -> int:
	if _rel.is_empty() or a == b:
		return 0
	return int(_rel.get(_key(a, b), 0))


static func mod_row(id: int) -> Dictionary:
	var n =  name_of(id)
	return defs.get(n, {}) if not BUILTIN.has(n) else {}


static func names() -> Array[String]:
	var out: Array[String] = []
	for k: String in BUILTIN:
		out.append(k)
	for k: String in defs:
		if not BUILTIN.has(k):
			out.append(k)
	return out
