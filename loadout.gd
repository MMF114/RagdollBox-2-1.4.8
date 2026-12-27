





class_name Loadout
extends RefCounted

const PATH =  "user://loadout.cfg"


const BUILTIN_PRIMARY =  {
	"AK47": {"name": "AK-47", "desc": "全自动 · 30 发 · 7.62×39mm · 机械瞄具"}, 
	"M16": {"name": "M16A2", "desc": "全自动 · 30 发 · 5.56×45mm · 机械瞄具"}, 
	"AUG": {"name": "AUG A1", "desc": "全自动 · 30 发 · 5.56×45mm · 1.5× 光学瞄镜"}, 
	"RPK": {"name": "RPK", "desc": "全自动 · 40 发 · 7.62×39mm · 重枪管"}, 
	"M249": {"name": "M249", "desc": "全自动 · 100 发弹链 · 5.56×45mm · 弹箱供弹"}, 
	"ASVal": {"name": "AS Val", "desc": "全自动 · 20 发 · 9×39mm · 一体消音"}, 
	"SVD": {"name": "SVD", "desc": "半自动 · 10 发 · 7.62×54mmR · PSO-1 4× 光学瞄镜"}, 
	"AWM": {"name": "AWM", "desc": "栓动 · 5 发 · .338 Lapua Magnum · 4–12× 光学瞄镜"}, 
	"M870": {"name": "M870", "desc": "泵动 · 5 发 · 12 号霰弹"}, 
	"AA12": {"name": "AA-12", "desc": "全自动 · 8 发 · 12 号霰弹 · 弹匣供弹"}, 
	"CoachGun": {"name": "双管猎枪", "desc": "折开式 · 2 发 · 12 号霰弹 · 双扳机"}, 
	"MP7": {"name": "MP7A1", "desc": "全自动 · 40 发 · 4.6×30mm · 可收枪托 · 折叠前握把"}, 
	"MAC10": {"name": "MAC-10", "desc": "全自动 · 30 发 · .45 ACP"}, 
	"MP5K": {"name": "MP5K", "desc": "全自动 · 30 发 · 9×19mm · 垂直前握把"}, 
	"M32A1": {"name": "M32A1", "desc": "榴弹发射器 · 6 发转轮 · 40×46mm 高爆 · M2A1 反射式瞄具"}, 
	"Crossbow": {"name": "反曲弩", "desc": "单发 · 碳纤维弩箭 · 4× 光学瞄镜 · 箭矢下坠"}, 
	"Crowbar": {"name": "撬棍", "desc": "近战 · 双手横持 · 三种挥击"}, 
	"BaseballBat": {"name": "棒球棍", "desc": "近战 · 双手 · 钝击"}, 
	"Sledgehammer": {"name": "大锤", "desc": "近战 · 双手 · 重锤"}, 
}
static var PRIMARY: Dictionary = BUILTIN_PRIMARY.duplicate(true)
const BUILTIN_SECONDARY =  {
	"Glock17": {"name": "Glock 17", "desc": "半自动 · 17 发 · 9×19mm"}, 
	"ColtPython": {"name": "Colt Python", "desc": "左轮 · 6 发 · .357 Magnum · 6 寸枪管 · 快速装弹器"}, 
	"DesertEagle": {"name": "Desert Eagle", "desc": "半自动 · 7 发 · .50 AE · 6 寸枪管"}, 
	"Beretta92FS": {"name": "Beretta 92FS", "desc": "半自动 · 15 发 · 9×19mm"}, 
	"M1911": {"name": "M1911", "desc": "半自动 · 7 发 · .45 ACP"}, 
	"Knife": {"name": "军刀", "desc": "近战 · 单手 · 劈砍与突刺"}, 
	"Dagger": {"name": "匕首", "desc": "近战 · 单手 · 轻快"}, 
	"Machete": {"name": "开山刀", "desc": "近战 · 单手 · 长刃劈砍"}, 
	"Hatchet": {"name": "战术手斧", "desc": "近战 · 单手 · 重劈"}, 
	"Kukri": {"name": "尼泊尔弯刀", "desc": "近战 · 单手 · 前重弯刃"}, 
	"PipeWrench": {"name": "管钳", "desc": "近战 · 单手 · 钝击"}, 
}
static var SECONDARY: Dictionary = BUILTIN_SECONDARY.duplicate(true)

const BUILTIN_SPECIAL =  {
	"Grenade": {"name": "手雷", "desc": "破片手雷 · 3 枚 · 引信 2.8 s"}, 
	"Bandage": {"name": "绷带", "desc": "弹性绷带 · 3 卷"}, 
	"Painkiller": {"name": "止痛药", "desc": "止痛药 · 4 次 · 240 s"}, 
	"": {"name": "无", "desc": ""}, 
}
static var SPECIAL: Dictionary = BUILTIN_SPECIAL.duplicate(true)

const TOOL =  "ToolGun"
const TOOL_NAME =  "工具枪"
const TOOL_KEY =  5
const FISTS =  "Fists"
const FISTS_NAME =  "拳头"
const FISTS_KEY =  1

const DEFAULT_PRIMARY =  "AK47"
const DEFAULT_SECONDARY =  "Glock17"
const DEFAULT_SPECIAL =  "Grenade"
const RETIRED =  {"Glock18": ["Glock17", "reflex+glock_33+glock_auto"], "MP7Folded": ["MP7", "mp7_grip_fold+mp7_stock_in"]}

static var primary: String = DEFAULT_PRIMARY
static var secondary: String = DEFAULT_SECONDARY
static var special: String = DEFAULT_SPECIAL
static var armor: Array = []
static var builds =  {}

static var _loaded =  false


static func load_from_disk() -> void :
	if _loaded:
		return
	_loaded = true
	var cfg =  ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	primary = _valid(PRIMARY, str(cfg.get_value("loadout", "primary", DEFAULT_PRIMARY)), DEFAULT_PRIMARY)
	var saved_secondary =  str(cfg.get_value("loadout", "secondary", DEFAULT_SECONDARY))
	var moved =  retired_id(saved_secondary)
	secondary = _valid(SECONDARY, moved, DEFAULT_SECONDARY)
	special = _valid(SPECIAL, str(cfg.get_value("loadout", "special", DEFAULT_SPECIAL)), DEFAULT_SPECIAL)
	armor = clean_armor(str(cfg.get_value("loadout", "armor", "")).split(",", false))
	builds.clear()
	if cfg.has_section("builds"):
		for id in cfg.get_section_keys("builds"):
			var b =  Gunsmith.clean(id, str(cfg.get_value("builds", id, "")))
			if b != "":
				builds[id] = b
	for id in WeaponOptic.MOUNTS:
		if bool(cfg.get_value("red_dot", id, false)) and not builds.has(id):
			builds[id] = Gunsmith.clean(id, Gunsmith.LEGACY_DOT)
	if moved != saved_secondary and secondary == moved and not builds.has(secondary):
		var b =  retired_build(saved_secondary, str(cfg.get_value("builds", saved_secondary, "")))
		if b != "":
			builds[secondary] = b


static func save() -> void :
	var cfg =  ConfigFile.new()
	cfg.set_value("loadout", "primary", primary)
	cfg.set_value("loadout", "secondary", secondary)
	cfg.set_value("loadout", "special", special)
	cfg.set_value("loadout", "armor", ",".join(armor))
	for id in builds:
		if str(builds[id]) != "":
			cfg.set_value("builds", id, str(builds[id]))
	var err =  cfg.save(PATH)
	if err != OK:
		push_warning("Loadout: cannot write %s (%d)" % [PATH, err])



static func weapon_ids() -> Array[String]:
	var ids: Array[String] = []
	for pair in weapon_slots():
		ids.append(pair[1])
	return ids


static func clean_armor(ids: Array) -> Array:
	var slots =  [null, null]
	for id in ids:
		var s =  str(id).strip_edges()
		if ArmorKit.has(s):
			slots[ArmorKit.slot_of(s)] = s
	var out =  []
	for s in slots:
		if s != null:
			out.append(s)
	return out


static func set_armor(id: String, on: bool) -> void :
	if not ArmorKit.has(id):
		return
	if not on:
		armor.erase(id)
		return
	var slot =  ArmorKit.slot_of(id)
	var keep =  []
	for a in armor:
		if ArmorKit.slot_of(str(a)) != slot:
			keep.append(a)
	keep.append(id)
	armor = clean_armor(keep)


static func weapon_slots() -> Array:
	var out =  []
	for pair in [[FISTS_KEY, FISTS], [2, primary], [3, secondary], [4, special], [TOOL_KEY, TOOL]]:
		if pair[1] != "":
			var b =  build_of(str(pair[1]))
			if not carries_builds():
				b = Gunsmith.looks_of(b)
			if b != "":
				pair.append(b)
			out.append(pair)
	return out


static func carries_builds() -> bool:
	return Net.mode == Net.Mode.OFFLINE and not Net.wants_host


static func build_of(weapon_id: String) -> String:
	return GunSkin.owned_build(Gunsmith.clean(weapon_id, str(builds.get(weapon_id, ""))))


static func sent_builds() -> Dictionary:
	var out =  {}
	for id: Variant in builds:
		out[id] = GunSkin.owned_build(str(builds[id]))
	return out


static func set_build(weapon_id: String, b: String) -> void :
	var clean =  Gunsmith.clean(weapon_id, b)
	if clean == "":
		builds.erase(weapon_id)
	else:
		builds[weapon_id] = clean




static func display_name(weapon_id: String) -> String:
	if weapon_id == TOOL:
		return Lang.t(TOOL_NAME)
	if weapon_id == FISTS:
		return Lang.t(FISTS_NAME)
	for choices in [PRIMARY, SECONDARY, SPECIAL]:
		if choices.has(weapon_id):
			return Lang.t(str(choices[weapon_id]["name"]))
	if weapon_id == "Medkit":
		return Lang.t("医疗箱")
	return weapon_id





static func carry(weapon_id: String) -> void :
	_loaded = true
	if PRIMARY.has(weapon_id):
		primary = weapon_id
	elif SECONDARY.has(weapon_id):
		secondary = weapon_id
	elif SPECIAL.has(weapon_id):
		special = weapon_id


static func retired_id(id: String) -> String:
	if RETIRED.has(id) and not (PRIMARY.has(id) or SECONDARY.has(id) or SPECIAL.has(id)):
		return str((RETIRED[id] as Array)[0])
	return id


static func retired_build(id: String, build: String) -> String:
	var to =  retired_id(id)
	if to == id:
		return build
	return Gunsmith.clean(to, str((RETIRED[id] as Array)[1]) + Gunsmith.SEP + build)


static func revalidate() -> void :
	primary = _valid(PRIMARY, primary, DEFAULT_PRIMARY)
	secondary = _valid(SECONDARY, secondary, DEFAULT_SECONDARY)
	special = _valid(SPECIAL, special, DEFAULT_SPECIAL)


static func _valid(choices: Dictionary, id: String, fallback: String) -> String:
	return id if choices.has(id) else fallback
