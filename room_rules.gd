class_name RoomRules
extends RefCounted

const PATH =  "user://room.cfg"
const PERMS =  ["guns", "melee", "explosives", "pvp", "grab", "doll", "npc", "spawn", "vehicle", "delete", "clear", "ragdoll", 
	"freecam", "chat", "tune_size", "tune_physics", "tune_blast", "tune_doll", "tune_god", "gunsmith", "sandbox"]
const LIVE_DOLLS_MAX =  24
const MAW_MAX =  2
const PERMS_OFF =  ["tune_size", "tune_physics", "tune_blast", "tune_doll", "tune_god"]
const PERM_NAMES =  {
	"guns": "使用枪械", "melee": "近战攻击", "explosives": "投掷手雷", "pvp": "伤害玩家", 
	"grab": "抓取", "doll": "放置人偶", "npc": "放置 NPC", "spawn": "生成物品", "vehicle": "使用载具", "delete": "删除物品", 
	"clear": "清除血迹", "ragdoll": "主动倒地", "freecam": "自由视角", "chat": "聊天", "gunsmith": "改装武器", "sandbox": "沙箱工具", 
	"tune_size": "调整质量和缩放", "tune_physics": "调整物理属性", "tune_blast": "调整爆炸参数", 
	"tune_doll": "设置阵营和护甲", "tune_god": "设置人偶无敌", 
}
const TUNE_PERMS =  {
	"mass": "tune_size", "scale": "tune_size", 
	"friction": "tune_physics", "bounce": "tune_physics", "gravity": "tune_physics", "damp": "tune_physics", "frozen": "tune_physics", 
	"power": "tune_blast", "push": "tune_blast", "radius": "tune_blast", "fragments": "tune_blast", "hp": "tune_blast", "fuse": "tune_blast", "impact": "tune_blast", 
	"faction": "tune_doll", "vest": "tune_doll", "helmet": "tune_doll", "god": "tune_god", 
}
const PERM_GROUPS =  [["战斗", ["guns", "melee", "explosives", "pvp", "gunsmith"]], 
	["沙盒", ["grab", "doll", "npc", "spawn", "vehicle", "delete", "clear"]], 
	["生成属性", ["tune_size", "tune_physics", "tune_blast", "tune_doll", "tune_god"]], 
	["其他", ["ragdoll", "freecam", "chat"]]]
enum Names{SIGHT, ALWAYS, HIDDEN}
const NAME_MODES =  ["仅视野内", "永远显示", "不显示"]
enum Kit{OWN, ROOM}
const KIT_MODES =  ["玩家自选", "房主指定"]
enum Attach{RANDOM, NONE, OWN}
const ATTACH_MODES =  ["随机配件", "无配件", "自选配件"]
const KIT_SLOTS =  ["primary", "secondary", "special"]
const KIT_NAMES =  {"primary": "主武器", "secondary": "副武器", "special": "特殊", "tool": "工具枪"}
const PLACE_MAX_VALUES =  [5, 10, 20, 50, 0]
const PLACE_MAX_DEFAULT =  10
const PLACE_WINDOW_VALUES =  [60, 300, 600, 1800]
const PLACE_WINDOW_DEFAULT =  300
const VEHICLE_MAX_VALUES =  [2, 4, 8, 16, 0]
const VEHICLE_MAX_DEFAULT =  8
const LEVEL_TOGGLES =  ["toolgun", "god", "stamina", "ammo", "ignored", "fly"]
const LEVEL_CLEARS =  ["clear_items", "clear_dolls", "clear_traces"]
const LEVEL_NAMES =  {
	"toolgun": "工具枪", "god": "无敌", "stamina": "无限体力", "ammo": "无限弹药", "ignored": "NPC 无视", "fly": "可飞行", 
	"clear_items": "清除所有物品", "clear_dolls": "清除所有人偶", "clear_traces": "清除所有痕迹", 
}
const LEVEL_DEFAULTS =  {
	"toolgun": [true, true], "god": [false, true], "stamina": [false, true], "ammo": [false, true], "ignored": [false, true], 
	"fly": [false, true], "clear_items": [false, true], "clear_dolls": [false, true], "clear_traces": [false, true], 
}

static var names =  Names.SIGHT
static var locked =  false
static var perms =  {}
static var kit_mode =  Kit.OWN
static var attach =  Attach.OWN
static var kit =  {}
static var members =  {}
static var banned =  {}
static var serial =  0
static var dedicated =  false
static var place_max =  PLACE_MAX_DEFAULT
static var dismember =  true
static var chunks =  true
static var zombie_infect =  true
static var global_bans =  true
static var place_window =  PLACE_WINDOW_DEFAULT
static var vehicle_max =  VEHICLE_MAX_DEFAULT
static var level =  {}

static var _kept =  {}
static var _loaded =  false
static var _placed =  {}


static func defaults() -> void :
	names = Names.SIGHT
	perms = {}
	for p in PERMS:
		perms[p] = not PERMS_OFF.has(p)
	kit_mode = Kit.OWN
	attach = Attach.OWN
	kit = default_kit()
	place_max = PLACE_MAX_DEFAULT
	place_window = PLACE_WINDOW_DEFAULT
	vehicle_max = VEHICLE_MAX_DEFAULT
	dismember = true
	chunks = true
	zombie_infect = true
	global_bans = true
	level = default_level()


static func default_level() -> Dictionary:
	var out =  {}
	for key in LEVEL_DEFAULTS:
		out[key] = (LEVEL_DEFAULTS[key] as Array).duplicate()
	return out


static func _clean_level(d: Variant) -> Dictionary:
	var out =  default_level()
	if d is Dictionary:
		for key in out:
			var v: Variant = (d as Dictionary).get(key)
			if v is Array and (v as Array).size() == 2:
				out[key] = [bool(v[0]), bool(v[1])]
	return out


static func level_ok(peer: int, key: String) -> bool:
	if Match.active():
		return false
	if not _loaded and not Net.active():
		load_host()
	var row: Array = level.get(key, LEVEL_DEFAULTS.get(key, [false, false]))
	var host =  not Net.active() or (peer == 1 and not (Net.dedicated if Net.is_host() else dedicated))
	return bool(row[1]) if host else bool(row[0])


static func level_mine(key: String) -> bool:
	return level_ok(Net.local_id() if Net.active() else 1, key)


static func can_edit_level() -> bool:
	return not Net.active() or (Net.is_host() and not Net.dedicated)


static func set_level(key: String, column: int, on: bool) -> void :
	if not level.has(key) or not can_edit_level():
		return
	(level[key] as Array)[column] = on
	save_host()
	serial += 1
	if Net.active():
		Net.broadcast_rules()


static func default_kit() -> Dictionary:
	return {"primary": Loadout.DEFAULT_PRIMARY, "secondary": Loadout.DEFAULT_SECONDARY, 
		"special": Loadout.DEFAULT_SPECIAL, "tool": true}


static func choices(slot: String) -> Array:
	match slot:
		"primary":
			return Loadout.PRIMARY.keys() + [""]
		"secondary":
			return Loadout.SECONDARY.keys() + [""]
		"special":
			return Loadout.SPECIAL.keys()
	return []


static func choice_name(id: String) -> String:
	return Lang.t("无") if id == "" else Loadout.display_name(id)


static func load_host() -> void :
	defaults()
	locked = false
	members.clear()
	banned.clear()
	_kept.clear()
	_placed.clear()
	var cfg =  ConfigFile.new()
	if cfg.load(PATH) == OK:
		names = clampi(int(cfg.get_value("room", "names", Names.SIGHT)), 0, NAME_MODES.size() - 1)
		kit_mode = clampi(int(cfg.get_value("room", "kit_mode", Kit.OWN)), 0, KIT_MODES.size() - 1)
		attach = clampi(int(cfg.get_value("room", "attach", Attach.OWN)), 0, ATTACH_MODES.size() - 1) as Attach
		var saved: Variant = cfg.get_value("room", "perms", {})
		if saved is Dictionary:
			for p in PERMS:
				if (saved as Dictionary).has(p):
					perms[p] = bool(saved[p])
		var k: Variant = cfg.get_value("room", "kit", {})
		if k is Dictionary:
			kit = _clean_kit(k as Dictionary, default_kit())
		place_max = int(cfg.get_value("room", "place_max", PLACE_MAX_DEFAULT))
		if not PLACE_MAX_VALUES.has(place_max):
			place_max = PLACE_MAX_DEFAULT
		place_window = int(cfg.get_value("room", "place_window", PLACE_WINDOW_DEFAULT))
		if not PLACE_WINDOW_VALUES.has(place_window):
			place_window = PLACE_WINDOW_DEFAULT
		vehicle_max = int(cfg.get_value("room", "vehicle_max", VEHICLE_MAX_DEFAULT))
		if not VEHICLE_MAX_VALUES.has(vehicle_max):
			vehicle_max = VEHICLE_MAX_DEFAULT
		dismember = bool(cfg.get_value("room", "dismember", true))
		chunks = bool(cfg.get_value("room", "chunks", true))
		zombie_infect = bool(cfg.get_value("room", "zombie_infect", true))
		global_bans = bool(cfg.get_value("room", "global_bans", true))
		level = _clean_level(cfg.get_value("room", "level", {}))
	if Net.dedicated:
		perms["npc"] = false
		var kept: Variant = cfg.get_value("room", "perms", {})
		if not (kept is Dictionary and (kept as Dictionary).has("sandbox")):
			perms["sandbox"] = false
	_loaded = true
	serial += 1


static func save_host() -> void :
	var cfg =  ConfigFile.new()
	cfg.set_value("room", "names", names)
	cfg.set_value("room", "kit_mode", kit_mode)
	cfg.set_value("room", "attach", attach)
	cfg.set_value("room", "perms", perms)
	cfg.set_value("room", "kit", kit)
	cfg.set_value("room", "place_max", place_max)
	cfg.set_value("room", "place_window", place_window)
	cfg.set_value("room", "vehicle_max", vehicle_max)
	cfg.set_value("room", "dismember", dismember)
	cfg.set_value("room", "chunks", chunks)
	cfg.set_value("room", "zombie_infect", zombie_infect)
	cfg.set_value("room", "global_bans", global_bans)
	cfg.set_value("room", "level", level)
	cfg.save(PATH)


static func _clean_kit(k: Dictionary, base: Dictionary) -> Dictionary:
	var out =  base.duplicate()
	for slot in KIT_SLOTS:
		if k.has(slot) and choices(slot).has(str(k[slot])):
			out[slot] = str(k[slot])
	if k.has("tool"):
		out.tool = bool(k.tool)
	return out


static func place_perm(id: String) -> String:
	if SpawnCatalog.is_npc(id) or SpawnCatalog.section_of(id) == "monster":
		return "npc"
	if SpawnCatalog.is_vehicle(id):
		return "vehicle"
	return "doll" if SpawnCatalog.is_doll(id) else "spawn"


static func allowed(peer: int, perm: String) -> bool:
	var ruled =  Match.verdict(peer, perm)
	if ruled >= 0:
		return ruled == 1
	if not Net.active() or peer == 1:
		return true
	var m: Dictionary = members.get(peer, {})
	var own: Dictionary = m.get("perms", {})
	if own.has(perm):
		return bool(own[perm])
	return room_perm(perm)


static func room_perm(perm: String) -> bool:
	return bool(perms.get(perm, not PERMS_OFF.has(perm)))


static func tune_perm(key: String) -> String:
	return str(TUNE_PERMS.get(key, "spawn"))


static func tune_for(peer: int, tune: Dictionary) -> Dictionary:
	var out =  {}
	for key in tune:
		if allowed(peer, tune_perm(str(key))):
			out[key] = tune[key]
	return out


static func mine(perm: String) -> bool:
	return allowed(Net.local_id(), perm)


static func can(p: Player, perm: String) -> bool:
	if not Net.active() or p == null:
		return true
	return allowed(p.peer, perm)


static func _place_key(peer: int) -> String:
	if Net.is_client():
		return "self"
	var uid =  str((members.get(peer, {}) as Dictionary).get("uid", ""))
	return uid if uid != "" else "peer%d" % peer


static func _place_free(peer: int) -> bool:
	return not Net.active() or peer == 1 or place_max <= 0


static func place_wait(peer: int) -> float:
	if _place_free(peer):
		return 0.0
	var now =  Time.get_ticks_msec() / 1000.0
	var key =  _place_key(peer)
	var list: Array = _placed.get(key, [])
	while not list.is_empty() and now - float(list[0]) >= float(place_window):
		list.pop_front()
	_placed[key] = list
	if list.size() < place_max:
		return 0.0
	return maxf(0.001, float(place_window) - (now - float(list[0])))


static func take_place(peer: int) -> bool:
	if place_wait(peer) > 0.0:
		return false
	if not _place_free(peer):
		(_placed[_place_key(peer)] as Array).append(Time.get_ticks_msec() / 1000.0)
	return true


static func live_full(tree: SceneTree, peer: int, id: String) -> bool:
	if not Net.active() or peer == 1 or tree == null or tree.current_scene == null:
		return false
	if id == PropMaw.KIND:
		var maws =  0
		for m in PropMaw.all:
			if is_instance_valid(m) and not m.is_queued_for_deletion():
				maws += 1
		if maws >= MAW_MAX:
			return true
	if not (SpawnCatalog.is_doll(id) or SpawnCatalog.is_npc(id) or SpawnCatalog.section_of(id) == "monster"):
		return false
	var dolls =  tree.current_scene.get_node_or_null(SpawnCatalog.DOLLS)
	return dolls != null and dolls.get_child_count() >= LIVE_DOLLS_MAX


static func vehicles_full(tree: SceneTree) -> bool:
	if not Net.active() or vehicle_max <= 0 or tree == null:
		return false
	var n =  0
	for v in tree.get_nodes_in_group("vehicles"):
		if is_instance_valid(v) and (v as Node).is_inside_tree() and not (v as Node).is_queued_for_deletion():
			n += 1
	return n >= vehicle_max


static func place_hint(peer: int) -> String:
	var s =  ceili(place_wait(peer))
	return Lang.t("放置已达上限 %d:%02d") % [s / 60, s % 60]


static func slots_of(k: Dictionary) -> Array:
	var out =  [[Loadout.FISTS_KEY, Loadout.FISTS]]
	var keys =  {"primary": 2, "secondary": 3, "special": 4}
	for slot in KIT_SLOTS:
		var id =  str(k.get(slot, ""))
		if id != "":
			out.append([keys[slot], id])
	if bool(k.get("tool", true)):
		out.append([Loadout.TOOL_KEY, Loadout.TOOL])
	return out


static func kit_for(peer: int, own: Array) -> Array:
	if Match.active():
		return Match.kit_slots(own, peer)
	var m: Dictionary = members.get(peer, {})
	var custom: Dictionary = m.get("kit", {})
	if not custom.is_empty():
		return _own_optics(slots_of(custom), own)
	if kit_mode == Kit.ROOM:
		return _own_optics(slots_of(kit), own)
	return own


static func attach_mode() -> Attach:
	if Match.active():
		return clampi(int(Match.settings.get("attach", Attach.OWN)), 0, ATTACH_MODES.size() - 1) as Attach
	return attach


static func kit_fixed(peer: int) -> bool:
	if Match.active():
		return true
	var m: Dictionary = members.get(peer, {})
	return not (m.get("kit", {}) as Dictionary).is_empty() or kit_mode == Kit.ROOM


static func _own_optics(slots: Array, own: Array) -> Array:
	for pair in slots:
		for o in own:
			if (o as Array).size() > 2 and str(o[1]) == str(pair[1]):
				pair.append(str(o[2]))
				break
	return slots


static func member_joined(peer: int, who: String, uid: String) -> void :
	var m =  {"name": who, "uid": uid, "perms": {}, "kit": {}}
	if uid != "" and _kept.has(uid):
		var k: Dictionary = _kept[uid]
		m.perms = (k.perms as Dictionary).duplicate()
		m.kit = (k.kit as Dictionary).duplicate()
	members[peer] = m


static func member_left(peer: int) -> void :
	var m: Dictionary = members.get(peer, {})
	members.erase(peer)
	var uid =  str(m.get("uid", ""))
	if uid != "" and ( not (m.perms as Dictionary).is_empty() or not (m.kit as Dictionary).is_empty()):
		_kept[uid] = {"perms": m.perms, "kit": m.kit}


static func is_banned(uid: String) -> bool:
	return uid != "" and banned.has(uid)


static func pack() -> Dictionary:
	var ms =  {}
	for peer in members:
		var m: Dictionary = members[peer]
		ms[peer] = {"name": m.name, "perms": m.perms, "kit": m.kit, "bid": NetChat.bid_of(str(m.get("uid", "")))}
	return {"names": names, "locked": locked, "perms": perms, "kit_mode": kit_mode, "attach": attach, "kit": kit, 
		"members": ms, "max": Net.max_players, "room": NetNames.shown(NetLobby.room_name, "", NetNames.ROOM_MAX), 
		"public": NetLobby.public_room, 
		"dedicated": Net.dedicated, "place_max": place_max, "place_window": place_window, "vehicle_max": vehicle_max, 
		"dismember": dismember, "chunks": chunks, "zombie_infect": zombie_infect, "global_bans": global_bans, 
		"level": level}


static func unpack(d: Dictionary) -> void :
	names = clampi(int(d.get("names", Names.SIGHT)), 0, NAME_MODES.size() - 1)
	locked = bool(d.get("locked", false))
	var p: Variant = d.get("perms", {})
	perms = p if p is Dictionary else {}
	kit_mode = int(d.get("kit_mode", Kit.OWN))
	attach = clampi(int(d.get("attach", Attach.OWN)), 0, ATTACH_MODES.size() - 1) as Attach
	var k: Variant = d.get("kit", {})
	kit = k if k is Dictionary else default_kit()
	var ms: Variant = d.get("members", {})
	members = ms if ms is Dictionary else {}
	Net.max_players = clampi(int(d.get("max", Net.max_players)), 2, Net.MAX_PLAYERS)
	NetLobby.room_name = str(d.get("room", ""))
	NetLobby.public_room = bool(d.get("public", true))
	dedicated = bool(d.get("dedicated", false))
	place_max = int(d.get("place_max", PLACE_MAX_DEFAULT))
	place_window = maxi(1, int(d.get("place_window", PLACE_WINDOW_DEFAULT)))
	vehicle_max = int(d.get("vehicle_max", VEHICLE_MAX_DEFAULT))
	dismember = bool(d.get("dismember", true))
	chunks = bool(d.get("chunks", true))
	zombie_infect = bool(d.get("zombie_infect", true))
	global_bans = bool(d.get("global_bans", true))
	level = _clean_level(d.get("level", {}))
	serial += 1


static func player_count() -> int:
	return Net.peers.size() - (1 if (Net.dedicated if Net.is_host() else dedicated) else 0)


static func kit_of_slots(slots: Array) -> Dictionary:
	var k =  {"primary": "", "secondary": "", "special": "", "tool": false}
	var keys =  {2: "primary", 3: "secondary", 4: "special"}
	for pair in slots:
		var key =  int(pair[0])
		if keys.has(key):
			k[keys[key]] = str(pair[1])
		elif str(pair[1]) == Loadout.TOOL:
			k.tool = true
	return k


static func reset_client() -> void :
	dedicated = false
	defaults()
	locked = false
	members.clear()
	banned.clear()
	_placed.clear()
	serial += 1
