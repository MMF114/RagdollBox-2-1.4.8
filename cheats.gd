class_name Cheats
extends RefCounted

const PATH =  "user://cheats.cfg"
const TOOL =  1
const GOD =  2
const STAMINA =  4
const IGNORED =  8
const FLY =  16
const AMMO =  32
const BITS =  {"toolgun": TOOL, "god": GOD, "stamina": STAMINA, "ignored": IGNORED, "fly": FLY, "ammo": AMMO}
const DEFAULT =  TOOL

static var wish =  DEFAULT
static var wishes =  {}
static var _loaded =  false


static func load_wish() -> void :
	if _loaded:
		return
	_loaded = true
	var cfg =  ConfigFile.new()
	if cfg.load(PATH) == OK:
		wish = int(cfg.get_value("cheats", "wish", DEFAULT)) & all()


static func save_wish() -> void :
	var cfg =  ConfigFile.new()
	cfg.set_value("cheats", "wish", wish)
	cfg.save(PATH)


static func all() -> int:
	var out =  0
	for key in BITS:
		out |= int(BITS[key])
	return out


static func wants(key: String) -> bool:
	load_wish()
	return wish & int(BITS.get(key, 0)) != 0


static func set_wish(key: String, on: bool) -> void :
	load_wish()
	var bit =  int(BITS.get(key, 0))
	wish = (wish | bit) if on else (wish & ~ bit)
	save_wish()
	if on:
		Achievements.level_changed()


static func effective(peer: int, wanted: int) -> int:
	var out =  0
	for key in BITS:
		var bit =  int(BITS[key])
		if wanted & bit != 0 and RoomRules.level_ok(peer, key):
			out |= bit
	return out


static func with_tool(slots: Array, on: bool) -> Array:
	var out =  []
	for pair in slots:
		if str(pair[1]) == Loadout.TOOL and not on:
			continue
		out.append(pair)
	return out


static func is_ignored(n: Variant) -> bool:
	return is_instance_valid(n) and n is Player and (n as Player).level_bits & IGNORED != 0
