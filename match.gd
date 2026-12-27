class_name Match
extends RefCounted

enum State{WAITING, COUNTDOWN, PLAYING, RESULTS, BETWEEN}
enum Kind{DEATHMATCH, SCORE, GUNGAME, INFECTION, FFA}

const SPECTATOR =  -1
const DRAW =  -1
const BOT_BASE =  -100
const BOT_LEVELS =  ["简单", "普通", "困难"]
const BOT_SKILL =  [0.25, 0.55, 0.9]
const BOT_FILLS =  [2, 3, 4, 6, 8, 10, 12, 16]
const FORMATS =  ["ffa", "1v1", "2v2", "3v3", "4v4"]
const FORMAT_NAMES =  {"ffa": "多人", "1v1": "1v1", "2v2": "2v2", "3v3": "3v3", "4v4": "4v4"}
const KIND_NAMES =  ["死斗", "分数", "武器升级", "生化危机", "个人竞技"]
const FPS_KIND_NAMES =  ["死斗", "分数对战", "武器升级", "生化危机", "个人竞技"]
const SANDBOX_KINDS =  [Kind.DEATHMATCH, Kind.SCORE]
const FPS_KINDS =  [Kind.DEATHMATCH, Kind.GUNGAME, Kind.SCORE, Kind.INFECTION, Kind.FFA]
const SOLO_KINDS =  [Kind.GUNGAME, Kind.FFA]
const TEAM_NAMES =  ["蓝队", "红队"]
const INFECT_NAMES =  ["人类", "丧尸"]
const TEAM_COLORS =  [Color(0.36, 0.62, 1.0), Color(1.0, 0.36, 0.3)]
const INFECT_COLORS =  [Color(0.36, 0.62, 1.0), Color(0.55, 0.85, 0.3)]
const HUMANS =  0
const ZOMBIES =  1
const INFECT_DELAYS =  [10, 15, 20, 30]
const INFECT_DELAY =  20
const INFECT_TIMES =  [3, 5, 8, 10]
const INFECT_TIME =  5
const ZOMBIE_HP =  2.5
const ZOMBIE_TURN =  2.5
const PER_MOTHER =  8
const FFA_TARGETS =  [0, 10, 20, 30, 40, 50]
const FFA_TARGET =  20
const GUN_TIME =  10
const AUTO_START =  15.0
const FPS_CFG =  "fps"
const F_INFECT =  16
const F_LEVEL =  32
const KIT_MODES =  ["玩家自选", "房主指定", "随机分配"]
const KIT_OWN =  0
const KIT_ROOM =  1
const KIT_RANDOM =  2
const RANDOM_PRIMARY =  ["AK47", "M16", "AUG", "RPK", "M249", "ASVal", "SVD", "AWM", "M870", "AA12", "CoachGun", "MP7", "MAC10", 
	"MP5K"]
const RANDOM_SECONDARY =  ["Glock17", "ColtPython", "DesertEagle", "Beretta92FS", "M1911"]
const GUN_GAME =  ["MP7", "MP5K", "MAC10", "AK47", "M16", "AUG", "RPK", "ASVal", "M870", "AA12", "CoachGun", "SVD", 
	"AWM", "Crossbow", "M32A1", "DesertEagle", "ColtPython", "M1911", "Beretta92FS", "Glock17", "Sledgehammer", "Crowbar", 
	"BaseballBat", "PipeWrench", "Hatchet", "Kukri", "Machete", "Dagger", "Knife"]
const KILL_TARGETS =  [5, 10, 15, 20, 30, 40, 50]
const ROUND_TARGETS =  [1, 2, 3, 4, 5, 7, 10]
const ROUND_TIMES =  [1, 2, 3, 5, 0]
const ROUND_TIME =  3
const ROUND_COUNTDOWN =  3
const ROUND_END_TIME =  4.0
const SCORE_TARGETS =  [0, 1000, 2000, 3000, 5000]
const TIMES =  [3, 5, 10, 15, 20, 0]
const RESPAWNS =  [1, 3, 5, 8]
const COUNTDOWNS =  [3, 5, 10]
const RESULTS_TIME =  15.0
const KILL_POINTS =  100
const HEAD_POINTS =  50
const MELEE_POINTS =  50
const SELF_POINTS =  -100
const TEAM_POINTS =  -100
const ASSIST_POINTS =  50
const ASSIST_MIN =  0.05
const BLAME_TIME =  10.0
const FEED_MAX =  6
const F_HEAD =  1
const F_MELEE =  2
const F_TEAM =  4
const F_SELF =  8
const SANDBOX_PERMS =  ["doll", "npc", "spawn", "vehicle", "delete", "clear", "freecam", "sandbox"]
const PLAY_PERMS =  ["guns", "melee", "explosives", "pvp", "grab", "ragdoll"]
const HIDDEN_KEYS =  ["spawn", "fly", "freecam", "respawn", "clear", "slow", "freeze"]
const FPS_HIDDEN_KEYS =  ["knock_down", "knock_out", "drop", "shove"]

static var wanted =  false
static var bots_pick =  -1
static var fps_pick =  {}
static var infect_at =  0.0
static var infected =  false
static var zeros: Array = []
static var sim_clock =  false
static var on =  false
static var state =  State.WAITING
static var ends_at =  0.0
static var settings =  {}
static var roster =  {}
static var feed: Array = []
static var winner =  DRAW
static var map_id =  ""
static var serial =  0
static var bank: Array = [[0, 0], [0, 0]]
static var round_no =  0
static var wins: Array = [0, 0]
static var round_winner =  DRAW


static func active() -> bool:
	return on and Net.active()


static func now() -> float:
	if sim_clock:
		return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
	return Time.get_ticks_msec() / 1000.0


static func left() -> float:
	return maxf(0.0, ends_at - now()) if ends_at > 0.0 else 0.0


static func playing() -> bool:
	return active() and live() == State.PLAYING


static func live() -> int:
	if state == State.COUNTDOWN and Net.is_client() and ends_at > 0.0 and left() <= 0.0:
		return State.PLAYING
	return state


static func format() -> String:
	return str(settings.get("format", "ffa"))


static func kind() -> int:
	return int(settings.get("kind", Kind.DEATHMATCH))


static func fps() -> bool:
	return bool(settings.get("fps", false))


static func fps_room() -> bool:
	return active() and fps()


static func infection() -> bool:
	return kind() == Kind.INFECTION


static func kind_name(k: int) -> String:
	var names: Array = FPS_KIND_NAMES if fps() else KIND_NAMES
	return str(names[clampi(k, 0, names.size() - 1)])


static func team_name(team: int) -> String:
	var names: Array = INFECT_NAMES if infection() else TEAM_NAMES
	return str(names[clampi(team, 0, 1)])


static func team_color(team: int) -> Color:
	var colors: Array = INFECT_COLORS if infection() else TEAM_COLORS
	return colors[clampi(team, 0, 1)]


static func zombie_count(players: int) -> int:
	return clampi(ceili(players / float(PER_MOTHER)), 1, 3)


static func infect_left() -> float:
	return maxf(0.0, infect_at - now()) if infect_at > 0.0 else 0.0


static func level(peer: int) -> int:
	return clampi(int((roster.get(peer, {}) as Dictionary).get("lvl", 0)), 0, GUN_GAME.size() - 1)


static func gun_of(peer: int) -> String:
	return str(GUN_GAME[level(peer)])


static func random_kit(peer: int) -> Array:
	var rk: Variant = (roster.get(peer, {}) as Dictionary).get("rk")
	if rk is Array and (rk as Array).size() == 2:
		return rk
	return [RANDOM_PRIMARY[0], RANDOM_SECONDARY[0]]


static func roll_kit(rng: RandomNumberGenerator) -> Array:
	return [RANDOM_PRIMARY[rng.randi() % RANDOM_PRIMARY.size()], RANDOM_SECONDARY[rng.randi() % RANDOM_SECONDARY.size()]]


static func gun_key(id: String) -> int:
	return 2 if Loadout.BUILTIN_PRIMARY.has(id) else 3


static func one_life() -> bool:
	return kind() == Kind.DEATHMATCH


static func out(peer: int) -> bool:
	return bool((roster.get(peer, {}) as Dictionary).get("out", false))


static func alive(team: int) -> Array:
	var list: Array = []
	for peer in members(team):
		if not out(peer):
			list.append(peer)
	return list


static func teams() -> bool:
	return format() != "ffa"


static func team_size() -> int:
	if infection():
		return Net.max_players
	return int(format().left(1)) if teams() else Net.max_players


static func team_of(peer: int) -> int:
	return int((roster.get(peer, {}) as Dictionary).get("team", SPECTATOR))


static func in_play(peer: int) -> bool:
	return roster.has(peer) and team_of(peer) >= 0


static func locked_for(peer: int) -> bool:
	return active() and (live() != State.PLAYING or not in_play(peer) or out(peer))


static func locked() -> bool:
	return locked_for(Net.local_id())


static func allies(a: int, b: int) -> bool:
	return teams() and team_of(a) >= 0 and team_of(a) == team_of(b)


static func spares(from: int, to: int) -> bool:
	if not active():
		return false
	if live() != State.PLAYING or not in_play(to):
		return true
	if from == 0 or from == to:
		return false
	return allies(from, to) and not bool(settings.get("ff", false))


static func is_bot(id: int) -> bool:
	return id <= BOT_BASE


static func humans(team: int) -> Array:
	var out: Array = []
	for id in members(team):
		if not is_bot(id):
			out.append(id)
	return out


static func bots(team: int) -> Array:
	var out: Array = []
	for id in members(team):
		if is_bot(id):
			out.append(id)
	out.sort()
	out.reverse()
	return out


static func side(n: Object) -> int:
	if n == null or not is_instance_valid(n):
		return 0
	var at: Object = n
	if at is DollPart:
		var rd =  (at as DollPart).ragdoll
		if rd == null:
			return 0
		at = rd.get_parent()
	if at is NpcHands:
		at = (at as NpcHands).npc
	if at is Npc:
		return (at as Npc).match_id
	if at is Player:
		return (at as Player).peer
	return 0


static func friends(a: Object, b: Object) -> bool:
	var ia =  side(a)
	var ib =  side(b)
	return ia != 0 and ib != 0 and (ia == ib or allies(ia, ib))


static func enemies(a: Object, b: Object) -> bool:
	var ia =  side(a)
	var ib =  side(b)
	if ia == 0 or ib == 0 or ia == ib or allies(ia, ib):
		return false
	return not spares(ia, ib)


static func shooter(p: Player) -> int:
	if active():
		var id =  side(p)
		if id != 0:
			return id
	return 1


static func holder(id: int) -> Player:
	if is_bot(id):
		if MatchHost.current == null or MatchHost.current.bots == null:
			return null
		var n: Npc = MatchHost.current.bots.body(id)
		return n.hands if n != null else null
	return NetPlayers.current.player_of(id) if NetPlayers.current != null else null


static func body_of(id: int) -> Node3D:
	if is_bot(id):
		if MatchHost.current != null and MatchHost.current.bots != null:
			return MatchHost.current.bots.body(id)
		var ent =  int((roster.get(id, {}) as Dictionary).get("ent", 0))
		var e: NetEntity = Net.entities.get(ent) if ent != 0 else null
		if e != null and is_instance_valid(e.node) and e.node is Node3D:
			return e.node as Node3D
		return null
	if Net.is_host() and NetPlayers.current != null:
		return NetPlayers.current.player_of(id)
	for e in Net.entities.values():
		var np =  e as NetPlayer
		if np != null and np.owner_id == id and is_instance_valid(np.player):
			return np.player
	return null


static func held_id(id: int) -> String:
	var p =  holder(id)
	if p != null and p.weapon != null and p.weapon.def != null:
		return p.weapon.def.id
	return ""


static func blocks(peer: int, perm: String) -> bool:
	return verdict(peer, perm) == 0


static func verdict(peer: int, perm: String) -> int:
	if not active():
		return -1
	if SANDBOX_PERMS.has(perm):
		return 0
	if fps() and (perm == "ragdoll" or perm == "grab"):
		return 0
	if PLAY_PERMS.has(perm):
		return 0 if locked_for(peer) else 1
	return -1


static func members(team: int) -> Array:
	var out: Array = []
	for peer in roster:
		if team_of(peer) == team:
			out.append(peer)
	return out


static func players_in() -> Array:
	var out: Array = []
	for peer in roster:
		if team_of(peer) >= 0:
			out.append(peer)
	return out


static func metric(peer: int) -> int:
	var e: Dictionary = roster.get(peer, {})
	match kind():
		Kind.DEATHMATCH:
			return int(e.get("wins", 0))
		Kind.GUNGAME:
			return int(e.get("lvl", 0))
		Kind.FFA:
			return int(e.get("kills", 0))
	return int(e.get("score", 0))


static func metric_key() -> String:
	match kind():
		Kind.DEATHMATCH:
			return "wins"
		Kind.GUNGAME:
			return "lvl"
	return "score"


static func metric_name() -> String:
	match kind():
		Kind.DEATHMATCH:
			return "胜局"
		Kind.GUNGAME:
			return "等级"
	return "分数"


static func team_total(team: int) -> int:
	if one_life():
		return int(wins[team]) if team >= 0 and team < wins.size() else 0
	if infection():
		return members(team).size()
	var n =  0
	if team >= 0 and team < bank.size():
		n = int(bank[team][1])
	for peer in members(team):
		n += metric(peer)
	return n


static func target() -> int:
	return int(settings.get("target", 0))


static func ranking() -> Array:
	var out =  players_in()
	out.sort_custom( func(a: int, b: int) -> bool:
		var ma =  metric(a)
		var mb =  metric(b)
		if ma != mb:
			return ma > mb
		var ka =  int(roster[a].get("kills", 0))
		var kb =  int(roster[b].get("kills", 0))
		if ka != kb:
			return ka > kb
		return int(roster[a].get("deaths", 0)) < int(roster[b].get("deaths", 0)))
	return out


static func rank_of(peer: int) -> int:
	return ranking().find(peer) + 1


static func name_of(peer: int) -> String:
	var e: Dictionary = roster.get(peer, {})
	if e.has("bot"):
		return Lang.t("机器人 %d") % int(e.bot)
	if e.has("name"):
		return str(e.name)
	return str((Net.peers.get(peer, {}) as Dictionary).get("name", "?"))


static func time_text(sec: float) -> String:
	var s =  ceili(sec)
	return "%d:%02d" % [s / 60, s % 60]


static func defaults(map: String) -> Dictionary:
	var f: String = MatchMaps.formats(map)[0]
	return {"format": f, "kind": Kind.DEATHMATCH, "target": target_default(Kind.DEATHMATCH, f), "time": ROUND_TIME, 
		"respawn": 3, "countdown": 5, 
		"spawn": "random" if MatchMaps.random_ok(map) else "side", "ff": false, "kit_mode": 0, "attach": RoomRules.Attach.OWN, 
		"kit": {"primary": Loadout.DEFAULT_PRIMARY, "secondary": Loadout.DEFAULT_SECONDARY, 
			"special": Loadout.DEFAULT_SPECIAL}, 
		"armor": true, "bots": true, "bot_level": 1, "bot_fill": 4, "fps": false, "infect": INFECT_DELAY}


static func target_default(k: int, f: String) -> int:
	if k == Kind.DEATHMATCH:
		return 5 if f == "1v1" else 3
	if k == Kind.FFA:
		return FFA_TARGET
	return 0


static func targets(k: int) -> Array:
	match k:
		Kind.DEATHMATCH:
			return ROUND_TARGETS
		Kind.SCORE:
			return SCORE_TARGETS
		Kind.FFA:
			return FFA_TARGETS
	return [0]


static func times(k: int) -> Array:
	match k:
		Kind.DEATHMATCH:
			return ROUND_TIMES
		Kind.INFECTION:
			return INFECT_TIMES
	return TIMES


static func time_default(k: int) -> int:
	match k:
		Kind.DEATHMATCH:
			return ROUND_TIME
		Kind.INFECTION:
			return INFECT_TIME
		Kind.GUNGAME:
			return GUN_TIME
	return 10


static func kind_format(k: int, f: String, map: String) -> String:
	if SOLO_KINDS.has(k):
		return "ffa"
	if k == Kind.INFECTION:
		return "inf"
	return f if MatchMaps.formats(map).has(f) else str(MatchMaps.formats(map)[0])


static func kill_default(f: String) -> int:
	match f:
		"1v1":
			return 10
		"2v2":
			return 20
		"3v3":
			return 30
		"4v4":
			return 40
	return 20


static func clean(d: Dictionary, map: String) -> Dictionary:
	var out =  defaults(map)
	for k in out:
		if d.has(k):
			out[k] = d[k]
	out.fps = bool(out.fps)
	out.kind = clampi(int(out.kind), 0, KIND_NAMES.size() - 1)
	if not out.fps and not SANDBOX_KINDS.has(int(out.kind)):
		out.kind = Kind.DEATHMATCH
	out.format = kind_format(int(out.kind), str(out.format), map)
	if not targets(int(out.kind)).has(int(out.target)):
		out.target = target_default(int(out.kind), str(out.format))
	if not times(int(out.kind)).has(int(out.time)):
		out.time = time_default(int(out.kind))
	if int(out.time) == 0 and int(out.target) == 0 and int(out.kind) != Kind.GUNGAME:
		out.time = 10
	if not INFECT_DELAYS.has(int(out.infect)):
		out.infect = INFECT_DELAY
	if not RESPAWNS.has(int(out.respawn)):
		out.respawn = 3
	if not COUNTDOWNS.has(int(out.countdown)):
		out.countdown = 5
	if str(out.spawn) != "side" and not MatchMaps.random_ok(map):
		out.spawn = "side"
	out.ff = bool(out.ff)
	out.armor = bool(out.armor)
	out.bots = bool(out.bots)
	out.bot_level = clampi(int(out.bot_level), 0, BOT_LEVELS.size() - 1)
	if not BOT_FILLS.has(int(out.bot_fill)):
		out.bot_fill = 4
	out.kit_mode = clampi(int(out.kit_mode), 0, KIT_MODES.size() - 1)
	out.attach = clampi(int(out.attach), 0, RoomRules.ATTACH_MODES.size() - 1)
	var k: Dictionary = out.kit if out.kit is Dictionary else {}
	var kit =  {}
	for slot in RoomRules.KIT_SLOTS:
		var id =  str(k.get(slot, ""))
		kit[slot] = id if RoomRules.choices(slot).has(id) else str(defaults(map).kit[slot])
	out.kit = kit
	return out


static func kit_slots(own: Array, peer =  0) -> Array:
	if kind() == Kind.GUNGAME:
		var id =  gun_of(peer)
		return RoomRules._own_optics([[Loadout.FISTS_KEY, Loadout.FISTS], [gun_key(id), id]], own)
	if infection() and team_of(peer) == ZOMBIES:
		return [[Loadout.FISTS_KEY, Loadout.FISTS]]
	if int(settings.get("kit_mode", 0)) == KIT_RANDOM:
		var rk: Array = random_kit(peer)
		return RoomRules._own_optics([[Loadout.FISTS_KEY, Loadout.FISTS], [2, str(rk[0])], [3, str(rk[1])]], own)
	if int(settings.get("kit_mode", 0)) == 1:
		var k: Dictionary = (settings.get("kit", {}) as Dictionary).duplicate()
		k.tool = false
		return RoomRules._own_optics(RoomRules.slots_of(k), own)
	var out: Array = []
	for pair in own:
		if str(pair[1]) != Loadout.TOOL:
			out.append(pair)
	return out


static func armor_ok() -> bool:
	return bool(settings.get("armor", true))


static func hidden_keys() -> Array:
	var out: Array = HIDDEN_KEYS.duplicate()
	if fps():
		out.append_array(FPS_HIDDEN_KEYS)
	return out


static func pack() -> Dictionary:
	return {"on": on, "state": state, "left": left(), "timed": ends_at > 0.0, "settings": settings, "roster": roster, 
		"feed": feed, "winner": winner, "map": map_id, "bank": bank, "round": round_no, "wins": wins, 
		"round_winner": round_winner, "infected": infected, "infect_left": infect_left(), 
		"infect_timed": infect_at > 0.0, "zeros": zeros}


static func unpack(d: Dictionary, delay: float) -> void :
	on = bool(d.get("on", false))
	state = clampi(int(d.get("state", State.WAITING)), 0, State.BETWEEN)
	ends_at = now() + maxf(0.0, float(d.get("left", 0.0)) - delay) if bool(d.get("timed", false)) else 0.0
	var s: Variant = d.get("settings", {})
	settings = s if s is Dictionary else {}
	var r: Variant = d.get("roster", {})
	roster = r if r is Dictionary else {}
	var f: Variant = d.get("feed", [])
	feed = f if f is Array else []
	winner = int(d.get("winner", DRAW))
	map_id = str(d.get("map", ""))
	var b: Variant = d.get("bank", [])
	bank = b if b is Array and (b as Array).size() == 2 else [[0, 0], [0, 0]]
	round_no = int(d.get("round", 0))
	var w: Variant = d.get("wins", [])
	wins = w if w is Array and (w as Array).size() == 2 else [0, 0]
	round_winner = int(d.get("round_winner", DRAW))
	infected = bool(d.get("infected", false))
	var z: Variant = d.get("zeros", [])
	zeros = z if z is Array else []
	infect_at = now() + maxf(0.0, float(d.get("infect_left", 0.0)) - delay) if bool(d.get("infect_timed", false)) else 0.0
	serial += 1


static func reset() -> void :
	infected = false
	zeros = []
	infect_at = 0.0
	on = false
	state = State.WAITING
	ends_at = 0.0
	roster = {}
	feed = []
	winner = DRAW
	bank = [[0, 0], [0, 0]]
	round_no = 0
	wins = [0, 0]
	round_winner = DRAW
	serial += 1


static func send(to: int) -> void :
	var w =  NetWriter.new(Net.Msg.MATCH)
	var raw =  var_to_bytes(pack())
	w.blob(raw.compress(FileAccess.COMPRESSION_ZSTD))
	w.u32(raw.size())
	if to == 0:
		Net.send_all(w.bytes(), true)
	else:
		Net.send_to(to, w.bytes(), true)


static func on_msg(_from: int, r: NetReader) -> void :
	var packed =  r.blob()
	var raw_size =  r.u32()
	if not r.ok or raw_size > 256 * 1024:
		return
	var d: Variant = bytes_to_var(packed.decompress(raw_size, FileAccess.COMPRESSION_ZSTD))
	if d is Dictionary:
		unpack(d, Net.rtt_ms / 2000.0)


static func wish_team(team: int) -> void :
	if Net.is_host():
		if MatchHost.current != null:
			MatchHost.current.move(1, team)
		return
	var w =  NetWriter.new(Net.Msg.MATCH_WISH)
	w.u8(team + 1)
	Net.send_server(w.bytes(), true)


static func hurt(victim: int, from: int, weapon: String, melee: bool) -> void :
	if MatchHost.current != null and victim != 0:
		MatchHost.current.hurt(victim, from, weapon, melee)


static func struck(by: Player, body: Object, weapon: String) -> bool:
	if not active() or by == null or not (body is DollPart):
		return false
	var to =  side(body)
	if to == 0:
		return false
	var from =  side(by)
	if spares(from, to):
		return true
	_marker(from, to, body)
	if Net.authority():
		hurt(to, from, weapon, true)
	return false


static func _marker(from: int, to: int, body: Object) -> void :
	if from == 0 or from == to or not fps():
		return
	var head =  body is DollPart and (body as DollPart).part_name.begins_with("head")
	if from == Net.local_id() and not Net.dedicated:
		FpsHitMarker.hit(head)
	elif Net.is_host() and from > 1 and Net.peers.has(from):
		var w =  NetWriter.new(Net.Msg.MATCH_MARK)
		w.u8(1 if head else 0)
		Net.send_to(from, w.bytes(), false)


static func on_mark(_from: int, r: NetReader) -> void :
	var flags =  r.u8()
	if r.ok and fps():
		FpsHitMarker.hit(flags & 1 != 0)


static func shields(from: int, body: Object) -> bool:
	if not active() or not (body is DollPart):
		return false
	var to =  side(body)
	return to != 0 and spares(from, to)


static func landed(shooter_id: int, body: Object, fragment: bool, melee: bool) -> bool:
	if not active() or not (body is DollPart):
		return false
	var to =  side(body)
	if to == 0:
		return false
	var from =  shooter_id
	var weapon =  ""
	if fragment:
		from = side(Explosion.blaming)
		weapon = "blast"
	if spares(from, to):
		return true
	if not fragment:
		_marker(from, to, body)
	if from != 0 and Net.authority():
		if weapon == "":
			weapon = held_id(from)
		hurt(to, from, weapon, melee)
	return false


static func blast(victim: Node, ex: Explosion) -> bool:
	if not active() or not (victim is Player or victim is Npc):
		return false
	var to =  side(victim)
	if to == 0:
		return false
	var from =  side(ex.instigator)
	if spares(from, to):
		return true
	if Net.authority():
		hurt(to, from, "blast", false)
	return false


static func weapon_name(id: String) -> String:
	if id == "":
		return ""
	if id == "blast":
		return Lang.t("爆炸")
	if id == "infect":
		return Lang.t("感染")
	return Loadout.display_name(id)


static func peer_of(n: Node) -> int:
	return side(n)
