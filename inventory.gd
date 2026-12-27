class_name Inventory
extends RefCounted

const MAX =  7
const STACK =  5
const META =  "inv"
const KINDS =  {
	"smallmed": "Medkit", 
	"medmed": "Medkit", 
	"bandage": "Bandage", 
	"painkiller": "Painkiller", 
}
const TAG_KIT =  "0"
const TAG_ITEM =  "1"
const TAG_WEAPON =  "w"
const TAG_DROPPED =  "d"


static func found_tag(mods: String) -> String:
	return TAG_WEAPON if mods == "" else TAG_WEAPON + Gunsmith.SEP + mods


static func is_found_tag(tag: String) -> bool:
	return tag == TAG_WEAPON or tag.begins_with(TAG_WEAPON + Gunsmith.SEP)


static func build_of_tag(tag: String) -> String:
	return tag.substr(TAG_WEAPON.length() + Gunsmith.SEP.length()) if tag.begins_with(TAG_WEAPON + Gunsmith.SEP) else ""


static func pickable(kind: String) -> bool:
	return KINDS.has(kind) or str((MapProp.KINDS.get(kind, {}) as Dictionary).get("item", "")) != ""


static func item_of(kind: String) -> String:
	if KINDS.has(kind):
		return str(KINDS[kind])
	return str((MapProp.KINDS.get(kind, {}) as Dictionary).get("item", ""))


static func picked(w: FPItem) -> bool:
	return w != null and is_instance_valid(w) and w.has_meta(META)


static func found(w: FPItem) -> bool:
	return picked(w) and not (w is FPMed)


static func count_of(w: FPItem) -> int:
	return (w as FPMed).count if w is FPMed else -1


static func droppable(w: FPItem) -> bool:
	return w != null and is_instance_valid(w) and w.def != null and (w is FPWeapon or (w is FPMelee and not (w is FPFists)))


static func weapon_id(id: String) -> bool:
	return Loadout.PRIMARY.has(id) or Loadout.SECONDARY.has(id)


static func med_id(id: String) -> bool:
	if KINDS.values().has(id):
		return true
	if not Loadout.SPECIAL.has(id):
		return false
	var d =  WeaponDef.load_weapon(id)
	return d != null and d.is_med()


static func throw_id(id: String) -> bool:
	if not Loadout.SPECIAL.has(id):
		return false
	var d =  WeaponDef.load_weapon(id)
	return d != null and d.is_throwable()


static func key_label(key: int) -> String:
	if key >= 1 and key <= MAX:
		return Keys.short("slot%d" % key)
	return str(key)


static func encode(p: Player) -> String:
	var parts: Array[String] = []
	for pair in p.dropped_kit:
		parts.append("%d:%s:0:%s" % [int(pair[0]), str(pair[1]), TAG_DROPPED])
	for i in mini(p.weapons.size(), p.weapon_keys.size()):
		var w =  p.weapons[i]
		if w.def == null:
			continue
		if w is FPMed:
			parts.append("%d:%s:%d:%s" % [p.weapon_keys[i], w.def.id, (w as FPMed).count, TAG_ITEM if picked(w) else TAG_KIT])
		elif found(w):
			var mods =  w.build
			var ammo =  (w as FPWeapon).ammo if w is FPWeapon else ((w as FPGrenade).count if w is FPGrenade else 0)
			parts.append("%d:%s:%d:%s" % [p.weapon_keys[i], w.def.id, ammo, found_tag(mods)])
	return "|".join(parts)


static func decode(text: String) -> Array:
	var out =  []
	for part in text.split("|", false):
		var f =  part.split(":")
		if f.size() != 4:
			continue
		var key =  int(f[0])
		var tag =  f[3]
		if key < 1 or key > 9:
			continue
		if tag == TAG_KIT or tag == TAG_ITEM:
			if not med_id(f[1]):
				continue
		elif is_found_tag(tag) or tag == TAG_DROPPED:
			if not weapon_id(f[1]) and not throw_id(f[1]):
				continue
			if is_found_tag(tag):
				tag = found_tag(Gunsmith.clean(f[1], build_of_tag(tag)))
		else:
			continue
		out.append([key, f[1], clampi(int(f[2]), 0, 999), tag])
		if out.size() >= 16:
			break
	return out
