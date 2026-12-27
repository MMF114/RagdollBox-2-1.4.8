class_name Blasts
extends RefCounted

const DIR =  "res://resources/explosions/"
const DEFAULT =  "frag_grenade"
const ID =  &"blast_id"
const ROOT =  &"blast_root"
const FX =  &"mod_fx"
const SCORCH =  &"mod_scorch"

static var mods =  {}
static var _builtin =  {}


static func use_mods(defs: Dictionary) -> void :
	mods = defs


static func builtin(id: String) -> ExplosionDef:
	if _builtin.has(id):
		return _builtin[id]
	var d: ExplosionDef = null
	if id.is_valid_filename() and not id.contains("..") and ResourceLoader.exists(DIR + id + ".tres"):
		d = load(DIR + id + ".tres") as ExplosionDef
	_builtin[id] = d
	return d


static func exists(id: String) -> bool:
	return mods.has(id) or builtin(id) != null


static func def(id: String) -> ExplosionDef:
	if mods.has(id):
		return mods[id]
	return builtin(id)


static func ids() -> PackedStringArray:
	var out =  PackedStringArray()
	for f in DirAccess.get_files_at(DIR):
		var n =  f.trim_suffix(".remap")
		if n.ends_with(".tres") and not out.has(n.get_basename()):
			out.append(n.get_basename())
	for id: String in mods:
		if not out.has(id):
			out.append(id)
	return out


static func id_of(d: ExplosionDef) -> String:
	if d == null:
		return ""
	if d.has_meta(ID):
		return str(d.get_meta(ID))
	if d.resource_path.begins_with(DIR):
		return d.resource_path.get_file().get_basename()
	return DEFAULT


static func root_of(d: ExplosionDef) -> String:
	if d != null and d.has_meta(ROOT):
		return str(d.get_meta(ROOT))
	var id =  id_of(d)
	return id if builtin(id) != null else DEFAULT


static func tuned_from(d: ExplosionDef) -> ExplosionDef:
	if d == null or not d.has_meta("base"):
		return null
	return def(str(d.get_meta("base")))


static func resolve(id: String, fallback: String) -> ExplosionDef:
	var d =  def(id)
	if d == null:
		d = def(fallback)
	if d == null:
		d = builtin(DEFAULT)
	return d
