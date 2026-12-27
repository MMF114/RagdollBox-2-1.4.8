class_name FpsJoin
extends RefCounted

const ART =  "res://resources/ui/fps/"
const MAPS =  ["town", "mall", "proto", "default"]
const PLAYERS =  [4, 6, 8, 10, 12, 16]
const PLAYERS_DEFAULT =  8
const MODE_ART =  {0: "mode_dm", 1: "mode_score", 2: "mode_gun", 3: "mode_inf", 4: "mode_ffa"}


static func art(file: String) -> Texture2D:
	for ext in [".png", ".jpg", ".webp"]:
		var path: String = ART + file + ext
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


static func mode_art(kind: int) -> Texture2D:
	return art(str(MODE_ART.get(kind, "mode_dm")))


static func map_art(id: String) -> Texture2D:
	var e =  MapCatalog.find(id)
	return MapCatalog.thumbnail(e) if not e.is_empty() else null


static func map_name(id: String) -> String:
	return str(MapCatalog.find(id).get("name", id))


static func kind_name(kind: int) -> String:
	return str(Match.FPS_KIND_NAMES[clampi(kind, 0, Match.FPS_KIND_NAMES.size() - 1)])


static func fps_rooms(rooms: Array) -> Array:
	var out: Array = []
	for r in rooms:
		if r is Dictionary and str((r as Dictionary).get("mode", "")) == "fps":
			out.append(r)
	return out


static func state(r: Dictionary) -> String:
	if int(r.get("ver", 0)) != NetBuild.id():
		return "版本不同"
	if bool(r.get("locked", false)):
		return "已锁定"
	if int(r.get("players", 0)) >= int(r.get("max", 0)):
		return "已满"
	return ""


static func local_name() -> String:
	var n =  OnlinePanel.saved_name().strip_edges()
	return n if n != "" else "玩家"


static func join(r: Dictionary, password =  "") -> Error:
	var ip =  str(r.get("ip", ""))
	if ip == "":
		return ERR_INVALID_PARAMETER
	var port =  int(r.get("port", Net.DEFAULT_PORT))
	Net.join_password = password
	Net.local_name = local_name()
	Net.address = ip
	Net.port = port
	var room =  "" if bool(r.get("official", false)) or bool(r.get("local", false)) else str(r.get("id", ""))
	FpsMenu.resume = true
	var err =  OK
	if room != "":
		err = Net.join_room(ip, port, room)
	else:
		Net.relay_room = ""
		err = Net.join()
	Net.no_mods = err == OK
	return err


static func bot_fill(players: int) -> int:
	var best =  int(Match.BOT_FILLS[0])
	for n in Match.BOT_FILLS:
		if int(n) <= players:
			best = int(n)
	return best


static func pick(kind: int, format: String, players: int, bots: bool, level: int) -> Dictionary:
	return {"kind": kind, "format": format, "bots": bots, "bot_level": level, "bot_fill": bot_fill(players), 
		"kit_mode": Match.KIT_RANDOM, "attach": RoomRules.Attach.RANDOM}


static func host(map_id: String, settings: Dictionary, players: int, public: bool, password: String) -> Dictionary:
	var entry =  MapCatalog.find(map_id)
	if entry.is_empty() or not MatchMaps.has(map_id):
		return {}
	var cfg =  ConfigFile.new()
	cfg.load(OnlinePanel.PREFS)
	var port =  int(cfg.get_value("net", "host_port", Net.DEFAULT_PORT))
	Net.local_name = local_name()
	Net.room_password = password.strip_edges()
	Net.port = port if port > 0 and port < 65536 else Net.DEFAULT_PORT
	Net.max_players = clampi(players, 2, Net.MAX_PLAYERS)
	NetLobby.public_room = public
	NetLobby.room_name = Net.local_name
	Match.wanted = true
	Match.bots_pick = -1
	Match.fps_pick = settings.duplicate(true)
	Mods.begin_session(PackedStringArray())
	Net.wants_host = true
	Net.last_error = ""
	MapCatalog.choose(map_id)
	FpsMenu.resume = true
	return entry


static func random_settings() -> Array:
	var map_id =  str(MAPS[randi() % MAPS.size()])
	var kinds: Array = Match.FPS_KINDS.duplicate()
	var kind =  int(kinds[randi() % kinds.size()])
	var formats: Array = MatchMaps.formats(map_id)
	var fmt =  "ffa" if formats.has("ffa") else str(formats[formats.size() - 1])
	if kind == Match.Kind.DEATHMATCH or kind == Match.Kind.SCORE:
		fmt = str(formats[formats.size() - 1])
	return [map_id, pick(kind, fmt, PLAYERS_DEFAULT, true, 1)]
