class_name Ammo
extends RefCounted

const KINDS =  {
	"pistol": {"name": "手枪弹", "box": 30, "cap": 150}, 
	"revolver": {"name": "左轮弹", "box": 18, "cap": 60}, 
	"rifle": {"name": "步枪弹", "box": 60, "cap": 360}, 
	"smg": {"name": "冲锋枪弹", "box": 60, "cap": 360}, 
	"shotgun": {"name": "霰弹", "box": 12, "cap": 60}, 
	"sniper": {"name": "狙击弹", "box": 10, "cap": 50}, 
	"grenade": {"name": "40mm 榴弹", "box": 0, "cap": 18, "least": 12}, 
	"bolt": {"name": "弩箭", "box": 0, "cap": 20, "least": 10}, 
}
const ORDER: Array[String] = ["pistol", "revolver", "rifle", "smg", "shotgun", "sniper", "grenade", "bolt"]
const GUNS =  {
	"AK47": "rifle", "M16": "rifle", "AUG": "rifle", "RPK": "rifle", "M249": "rifle", "ASVal": "rifle", 
	"SVD": "sniper", "AWM": "sniper", 
	"M870": "shotgun", "AA12": "shotgun", "CoachGun": "shotgun", 
	"MP7": "smg", "MAC10": "smg", "MP5K": "smg", 
	"M32A1": "grenade", "Crossbow": "bolt", 
	"Glock17": "pistol", "DesertEagle": "pistol", "Beretta92FS": "pistol", "M1911": "pistol", 
	"ColtPython": "revolver", 
}
const BOXES =  {
	"ammo_pistol": "pistol", "ammo_revolver": "revolver", "ammo_rifle": "rifle", 
	"ammo_smg": "smg", "ammo_shotgun": "shotgun", "ammo_sniper": "sniper", 
}
const START_MAGS =  3


static func kind_of(gun: FPWeapon) -> String:
	if gun == null or gun.def == null:
		return ""
	return kind_for(gun.def.id, gun.stats, gun.def.is_revolver())


static func kind_for(id: String, stats: Dictionary, revolver =  false) -> String:
	var own =  str(stats.get("ammo_kind", ""))
	if KINDS.has(own):
		return own
	if GUNS.has(id):
		return str(GUNS[id])
	if stats.has("bolt_speed"):
		return "bolt"
	if stats.has("grenade_speed"):
		return "grenade"
	if int(stats.get("pellets", 1)) > 1:
		return "shotgun"
	if revolver:
		return "revolver"
	if Loadout.SECONDARY.has(id):
		return "pistol"
	var auto =  bool(stats.get("auto", false))
	var kick =  float(stats.get("impulse", 0.0))
	if not auto and kick >= 30.0:
		return "sniper"
	if auto and kick < 17.0:
		return "smg"
	return "rifle"


static func box_kind(prop_kind: String) -> String:
	var own =  str((MapProp.KINDS.get(prop_kind, {}) as Dictionary).get("ammo", ""))
	if KINDS.has(own):
		return own
	return str(BOXES.get(MapProp.type_of(prop_kind), BOXES.get(prop_kind, "")))


static func box_rounds(prop_kind: String) -> int:
	var k =  box_kind(prop_kind)
	var own: Variant = (MapProp.KINDS.get(prop_kind, {}) as Dictionary).get("rounds")
	if own != null and int(own) > 0:
		return int(own)
	return int((KINDS.get(k, {}) as Dictionary).get("box", 0))


static func cap(kind: String) -> int:
	return int((KINDS.get(kind, {}) as Dictionary).get("cap", 0))


static func name_of(kind: String) -> String:
	return str((KINDS.get(kind, {}) as Dictionary).get("name", kind))


static func start_of(gun: FPWeapon) -> int:
	var k =  kind_of(gun)
	if k == "":
		return 0
	var d: Dictionary = KINDS[k]
	var least =  int(d.get("least", d.get("box", 0)))
	return clampi(maxi(int(gun.stats.get("mag", 0)) * START_MAGS, least), 0, cap(k))


static func write(w: NetWriter, bank: Dictionary) -> void :
	for k in ORDER:
		w.u16(clampi(int(bank.get(k, 0)), 0, 65535))


static func read(r: NetReader) -> Dictionary:
	var out =  {}
	for k in ORDER:
		out[k] = mini(r.u16(), cap(k))
	return out
