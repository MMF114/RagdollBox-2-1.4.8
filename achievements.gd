class_name Achievements
extends Node

class Events extends RefCounted:
	signal unlocked(id: String)
	signal changed

enum Tier{BRONZE, SILVER, GOLD, LEGEND}

const CFG =  "user://achievements.cfg"
const SALT =  "rdb2-ach-4b7e19c2-a85d"
const ICON_DIR =  "res://resources/ui/achievements/"
const TICK =  0.5
const CRASH_WINDOW =  8.0
const SHOT_LIFE =  120.0
const GLOCK =  "Glock17"
const MULTI =  5
const TIER_COLORS =  [Color("cf8f58"), Color("c6d0da"), Color("f4c04e"), Color("ec5040")]
const TIER_NAMES =  [["铜", "Bronze"], ["银", "Silver"], ["金", "Gold"], ["传奇", "Legendary"]]
const GROUPS =  [["sandbox", "沙盒", "Sandbox"], ["combat", "战斗", "Combat"], ["time", "时光", "Time"], 
	["versus", "对战", "Versus"]]
const DEFS =  [
	{"id": "torture", "group": "sandbox", "tier": Tier.BRONZE, "zh": "工欲善其事", "en": "First, Sharpen the Tools", 
		"how_zh": "用工具枪放置一台刑具。", "how_en": "Place a torture device with the Tool Gun."}, 
	{"id": "gunsmith", "group": "sandbox", "tier": Tier.BRONZE, "zh": "玉不琢，不成器", "en": "Uncut Jade", 
		"how_zh": "在改装台或武器页为枪械更换一个配件。", "how_en": "Fit an attachment to a gun at a gun bench or on the Weapons page."}, 
	{"id": "interact", "group": "sandbox", "tier": Tier.BRONZE, "zh": "举手之劳", "en": "Lift a Finger", 
		"how_zh": "与地图中的物件互动，例如门、灯、电视或摄像头。", "how_en": "Interact with something in the map, such as a door, a lamp, a TV or a camera."}, 
	{"id": "level_all", "group": "sandbox", "tier": Tier.SILVER, "zh": "无所不能", "en": "Omnipotent", 
		"how_zh": "在生成菜单的“关卡”页开启全部选项。", "how_en": "Turn on every option on the Level page of the spawn menu."}, 
	{"id": "full_car", "group": "sandbox", "tier": Tier.GOLD, "hidden": true, "zh": "同舟共济", "en": "All in the Same Boat", 
		"how_zh": "乘坐一辆所有座位都坐满的车。", "how_en": "Ride in a vehicle with every seat taken."}, 
	{"id": "egg44", "group": "sandbox", "tier": Tier.LEGEND, "hidden": true, "zh": "深渊回望", "en": "The Abyss Gazes Back", 
		"how_zh": "在草地地图触发“44”彩蛋。", "how_en": "Trigger the \"44\" secret on the Meadow map."}, 
	{"id": "getup_cut", "group": "combat", "tier": Tier.BRONZE, "zh": "东山未起", "en": "The Comeback That Wasn't", 
		"how_zh": "起身途中被再次击倒。", "how_en": "Get knocked down again while getting up."}, 
	{"id": "crash_self", "group": "combat", "tier": Tier.SILVER, "zh": "一路走好", "en": "Bon Voyage", 
		"how_zh": "驾驶车辆时撞车身亡。", "how_en": "Die in a crash while driving."}, 
	{"id": "militants10", "group": "combat", "tier": Tier.SILVER, "zh": "以暴制暴", "en": "Fight Fire with Fire", 
		"how_zh": "击杀 10 名武装分子。", "how_en": "Kill 10 Militants.", "key": "militants", "goal": 10}, 
	{"id": "civilians100", "group": "combat", "tier": Tier.GOLD, "hidden": true, "zh": "好人难当", "en": "No Good Deed", 
		"how_zh": "击杀 100 名热心市民。", "how_en": "Kill 100 Vigilantes.", "key": "civilians", "goal": 100}, 
	{"id": "pierce5", "group": "combat", "tier": Tier.GOLD, "zh": "一以贯之", "en": "One Thread Through All", 
		"how_zh": "一次射击击杀 5 个人偶，这一枪引爆的爆炸也算在内。", "how_en": "Kill 5 dolls with a single shot, including any explosion that shot sets off."}, 
	{"id": "glock100", "group": "combat", "tier": Tier.SILVER, "zh": "百步穿杨", "en": "A Hundred Paces", 
		"how_zh": "在 100 米外用格洛克 17 爆头击杀。", "how_en": "Land a headshot kill with the Glock 17 from 100 m or more."}, 
	{"id": "glock200", "group": "combat", "tier": Tier.LEGEND, "zh": "神乎其技", "en": "Uncanny", 
		"how_zh": "在 200 米外用格洛克 17 爆头击杀。", "how_en": "Land a headshot kill with the Glock 17 from 200 m or more."}, 
	{"id": "play10m", "group": "time", "tier": Tier.BRONZE, "zh": "一盏茶", "en": "A Cup of Tea", 
		"how_zh": "累计游戏时长达到 10 分钟。", "how_en": "Play for 10 minutes in total.", "secs": 600}, 
	{"id": "play1h", "group": "time", "tier": Tier.BRONZE, "zh": "一炷香", "en": "An Incense Stick", 
		"how_zh": "累计游戏时长超过 1 小时。", "how_en": "Play for more than 1 hour in total.", "secs": 3600}, 
	{"id": "play2h", "group": "time", "tier": Tier.SILVER, "zh": "一个时辰", "en": "One Double Hour", 
		"how_zh": "累计游戏时长超过 2 小时。", "how_en": "Play for more than 2 hours in total.", "secs": 7200}, 
	{"id": "play5h", "group": "time", "tier": Tier.SILVER, "zh": "废寝忘食", "en": "Forgot to Eat", 
		"how_zh": "累计游戏时长超过 5 小时。", "how_en": "Play for more than 5 hours in total.", "secs": 18000}, 
	{"id": "play12h", "group": "time", "tier": Tier.GOLD, "zh": "夜以继日", "en": "Night into Day", 
		"how_zh": "累计游戏时长超过 12 小时。", "how_en": "Play for more than 12 hours in total.", "secs": 43200}, 
	{"id": "play24h", "group": "time", "tier": Tier.GOLD, "zh": "周而复始", "en": "Full Circle", 
		"how_zh": "累计游戏时长超过 24 小时。", "how_en": "Play for more than 24 hours in total.", "secs": 86400}, 
	{"id": "play100h", "group": "time", "tier": Tier.LEGEND, "zh": "乐此不疲", "en": "Never Weary", 
		"how_zh": "累计游戏时长超过 100 小时。", "how_en": "Play for more than 100 hours in total.", "secs": 360000}, 
	{"id": "pvp13", "group": "versus", "tier": Tier.BRONZE, "zh": "小试牛刀", "en": "Blooded", 
		"how_zh": "在对战模式中击杀其他玩家超过 13 名。", "how_en": "Kill more than 13 other players in matches.", 
		"key": "pvp", "goal": 14, "badge": NetProfile.KILLS13}, 
	{"id": "pvp100", "group": "versus", "tier": Tier.SILVER, "zh": "所向披靡", "en": "Unstoppable", 
		"how_zh": "在对战模式中击杀其他玩家超过 100 名。", "how_en": "Kill more than 100 other players in matches.", 
		"key": "pvp", "goal": 101, "badge": NetProfile.KILLS100}, 
	{"id": "pvp1000", "group": "versus", "tier": Tier.LEGEND, "zh": "万骨枯", "en": "Ten Thousand Bones", 
		"how_zh": "在对战模式中击杀其他玩家超过 1000 名。", "how_en": "Kill more than 1000 other players in matches.", 
		"key": "pvp", "goal": 1001, "badge": NetProfile.KILLS1000}, 
]
const LOOKS =  ["Door", "PropLamp", "PropMonitor", "PropTV", "PropCamera", "PropBoard", "SecretButton"]

static var events =  Events.new()
static var _node: Achievements
static var _toast: AchToast
static var _loaded =  false
static var _unlocked =  {}
static var _progress =  {}
static var _uid =  ""
static var _crash_at =  - INF
static var _shots =  {}
static var _icons =  {}
static var _sent =  {}
static var _badge_wait =  0.0

var _t =  0.0
var _died_of =  0
var _profile_hooked =  false


static func start() -> void :
	_load()
	if is_instance_valid(_node):
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_node = Achievements.new()
	_node.name = "Achievements"
	_node.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_node)


static func defs() -> Array:
	return DEFS


static func def(id: String) -> Dictionary:
	for d: Dictionary in DEFS:
		if str(d.id) == id:
			return d
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in DEFS:
		out.append(str(d.id))
	return out


static func is_unlocked(id: String) -> bool:
	_load()
	return _unlocked.has(id)


static func unlocked_at(id: String) -> int:
	_load()
	return int(_unlocked.get(id, 0))


static func count() -> int:
	_load()
	return _unlocked.size()


static func progress(key: String) -> int:
	_load()
	return int(_progress.get(key, 0))


static func goal_of(d: Dictionary) -> float:
	if d.has("secs"):
		return float(d.secs)
	return float(d.get("goal", 0))


static func have_of(d: Dictionary) -> float:
	if d.has("secs"):
		return play_secs()
	if d.has("key"):
		return float(progress(str(d.key)))
	return 0.0


static func shows(d: Dictionary) -> bool:
	return not bool(d.get("hidden", false)) or is_unlocked(str(d.id))


static func title(d: Dictionary) -> String:
	if not shows(d):
		return "隐藏成就" if not Lang.is_en() else "Hidden Achievement"
	return str(d.en if Lang.is_en() else d.zh)


static func how(d: Dictionary) -> String:
	if not shows(d):
		return "继续游玩，解锁后揭晓。" if not Lang.is_en() else "Keep playing to reveal it."
	return str(d.how_en if Lang.is_en() else d.how_zh)


static func tr2(zh: String, en: String) -> String:
	return en if Lang.is_en() else zh


static func tier_name(d: Dictionary) -> String:
	var row: Array = TIER_NAMES[int(d.get("tier", 0))]
	return str(row[1] if Lang.is_en() else row[0])


static func tier_color(d: Dictionary) -> Color:
	return TIER_COLORS[int(d.get("tier", 0))]


static func icon(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	var path =  ICON_DIR + id + ".png"
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_icons[id] = tex
	return tex


static func icon_of(d: Dictionary) -> Texture2D:
	return icon(str(d.id) if shows(d) else "hidden")


static func for_badge(b: int) -> Dictionary:
	for d: Dictionary in DEFS:
		if d.has("badge") and int(d.badge) == b:
			return d
	return {}


static func badge_of(d: Dictionary) -> String:
	if not d.has("badge"):
		return ""
	return Lang.t(str(NetProfile.BADGE_NAMES[int(d.badge)]))


static func play_secs() -> float:
	return PlayClock.total_secs()


static func unlock(id: String, quiet =  false) -> bool:
	_load()
	if _unlocked.has(id) or def(id).is_empty():
		return false
	_unlocked[id] = int(Time.get_unix_time_from_system())
	_save()
	events.unlocked.emit(id)
	events.changed.emit()
	if not quiet:
		_show(id)
	if def(id).has("badge"):
		_badge_wait = AchCredit.now()
	return true


static func add(key: String, n =  1) -> void :
	_load()
	if n <= 0:
		return
	_progress[key] = progress(key) + n
	_save()
	_check_keys(false)
	events.changed.emit()


static func raise(key: String, v: int, quiet =  false) -> void :
	_load()
	if v <= progress(key):
		return
	_progress[key] = v
	_save()
	_check_keys(quiet)
	events.changed.emit()


static func _check_keys(quiet: bool) -> void :
	for d: Dictionary in DEFS:
		if d.has("key") and progress(str(d.key)) >= int(d.goal):
			unlock(str(d.id), quiet)


static func export_data() -> Dictionary:
	_load()
	return {"unlocked": _unlocked.duplicate(), "progress": _progress.duplicate()}


static func import_data(d: Dictionary) -> void :
	_load()
	var got: Array[String] = []
	var dirty =  false
	var u: Variant = d.get("unlocked", {})
	if u is Dictionary:
		for k: Variant in u:
			var id =  str(k)
			if def(id).is_empty():
				continue
			var at =  int((u as Dictionary)[k])
			if at <= 0:
				at = int(Time.get_unix_time_from_system())
			if not _unlocked.has(id):
				_unlocked[id] = at
				got.append(id)
				dirty = true
			elif at < int(_unlocked[id]):
				_unlocked[id] = at
				dirty = true
	var p: Variant = d.get("progress", {})
	if p is Dictionary:
		for k: Variant in p:
			var v =  int((p as Dictionary)[k])
			if v > progress(str(k)):
				_progress[str(k)] = v
				dirty = true
	if not dirty:
		return
	_save()
	for d2: Dictionary in DEFS:
		if d2.has("key") and progress(str(d2.key)) >= int(d2.goal) and not _unlocked.has(str(d2.id)):
			_unlocked[str(d2.id)] = int(Time.get_unix_time_from_system())
			got.append(str(d2.id))
	_save()
	var badge =  false
	for id in got:
		events.unlocked.emit(id)
		badge = badge or def(id).has("badge")
	events.changed.emit()
	if badge:
		_badge_wait = AchCredit.now()


static func report() -> String:
	_load()
	var list: Array[String] = []
	for id: Variant in _unlocked:
		list.append(str(id))
	list.sort()
	return ",".join(list)


static func placed(p: Node, id: String) -> void :
	if SpawnCatalog.section_of(id) == "torture":
		_credit(_peer_of(p), "unlock", {"id": "torture"})


static func modded(slot: String) -> void :
	if not (slot in Gunsmith.LOOKS):
		unlock("gunsmith")


static func used(by: Node, node: Node) -> void :
	if node == null:
		return
	var ok =  node is MapProp and ModWorld.usable(node as MapProp)
	for cls: String in LOOKS:
		ok = ok or node.is_class(cls) or _script_is(node, cls)
	if ok:
		_credit(_peer_of(by), "unlock", {"id": "interact"})


static func _script_is(node: Node, cls: String) -> bool:
	var s =  node.get_script() as Script
	while s != null:
		if str(s.get_global_name()) == cls:
			return true
		s = s.get_base_script()
	return false


static func level_changed() -> void :
	var want =  0
	for key: String in RoomRules.LEVEL_TOGGLES:
		want |= int(Cheats.BITS.get(key, 0))
	if Cheats.effective(_me(), Cheats.wish) & want == want:
		unlock("level_all")


static func secret_seen() -> void :
	unlock("egg44")


static func pvp_kill() -> void :
	add("pvp", 1)


static func struck(attacker: Node, body: Object) -> void :
	if not (body is DollPart) or not Net.authority() or not is_instance_valid(attacker):
		return
	var part =  body as DollPart
	var rd =  part.ragdoll
	if rd == null or rd.bleeding == null or rd.get_parent() == attacker:
		return
	if is_instance_valid(AchCredit.by) and AchCredit.by == attacker:
		return
	var was =  AchCredit.push(attacker, (attacker as Node3D).global_position if attacker is Node3D else Vector3.INF)
	rd.bleeding.credit = AchCredit.mark(part.part_name, part.global_position)
	AchCredit.pop(was)


static func getup_cut(ctrl: RagdollController) -> void :
	if ctrl == null or ctrl.ragdoll == null or not Net.authority():
		return
	_credit(_peer_of(ctrl.ragdoll.get_parent()), "unlock", {"id": "getup_cut"})


static func car_bump(car: Node, k: float) -> void :
	if k < Vehicle.CRASH_DV:
		return
	var p =  local_player()
	if p != null and p.seat != null and p.seat.car == car and p.seat.driver():
		_crash_at = AchCredit.now()


static func died(b: DollBleeding) -> void :
	if b == null or b.ragdoll == null:
		return
	var c: Array = b.credit
	b.credit = []
	if is_instance_valid(AchCredit.by) and (c.is_empty() or int(c[0]) != AchCredit.id() or int(c[1]) != AchCredit.shot):
		var part =  "head" if b.death_kind == DollBleeding.Death.BRAIN else ""
		c = AchCredit.mark(part, b.ragdoll.part_position("head" if part != "" else "chestU"))
	if c.is_empty() or AchCredit.now() - float(c[4]) > AchCredit.LIFE:
		return
	var killer: Object = instance_from_id(int(c[0]))
	if not is_instance_valid(killer) or not (killer is Node):
		return
	var peer =  _peer_of(killer as Node)
	var body =  b.ragdoll.get_parent()
	if peer == 0 or peer == _peer_of(body):
		return
	var n =  0
	if bool(c[6]):
		var key =  "%d:%d" % [int(c[0]), int(c[1])]
		var now =  AchCredit.now()
		var row: Array = _shots.get(key, [0, now])
		row[0] = int(row[0]) + 1
		row[1] = now
		_shots[key] = row
		n = int(row[0])
		if _shots.size() > 64:
			for k: Variant in _shots.keys():
				if now - float((_shots[k] as Array)[1]) > SHOT_LIFE:
					_shots.erase(k)
	var kind =  "doll"
	if body is Npc:
		kind = "npc:" + str((body as Npc).preset)
	elif body is Player:
		kind = "player"
	var head =  str(c[3]) == "head" or (b.death_kind == DollBleeding.Death.BRAIN and AchCredit.now() - float(c[4]) < 0.5)
	_credit(peer, "kill", {"v": kind, "w": str(c[5]), "h": head, "d": float(c[2]), "n": n})


static func _event(ev: String, data: Dictionary) -> void :
	match ev:
		"unlock":
			unlock(str(data.get("id", "")))
		"kill":
			var kind =  str(data.get("v", ""))
			if kind == "npc:civilian2":
				add("civilians", 1)
			elif kind == "npc:militant":
				add("militants", 1)
			if str(data.get("w", "")) == GLOCK and bool(data.get("h", false)):
				var dist =  float(data.get("d", -1.0))
				if dist >= 100.0:
					unlock("glock100")
				if dist >= 200.0:
					unlock("glock200")
			if int(data.get("n", 0)) >= MULTI:
				unlock("pierce5")


static func _credit(peer: int, ev: String, data: Dictionary) -> void :
	if peer == 0:
		return
	if peer == _me():
		_event(ev, data)
		return
	if not Net.is_host():
		return
	if ev == "unlock":
		var key =  "%d:%s" % [peer, str(data.get("id", ""))]
		if _sent.has(key):
			return
		_sent[key] = true
	var w =  NetWriter.new(Net.Msg.ACH)
	w.text(ev)
	w.blob(var_to_bytes(data))
	Net.send_to(peer, w.bytes(), true)


func _on_msg(_from: int, r: NetReader) -> void :
	var ev =  r.text()
	var raw =  r.blob()
	if not r.ok or ev.length() > 16 or raw.size() > 512:
		return
	var d: Variant = bytes_to_var(raw)
	if d is Dictionary:
		_event(ev, d as Dictionary)


static func _me() -> int:
	return Net.local_id() if Net.active() else 1


static func _peer_of(n: Node) -> int:
	if not is_instance_valid(n):
		return 0
	if n is NpcHands:
		n = (n as NpcHands).npc
	if n is Npc:
		return _me() if Possession.live() and Possession.current.npc == n else 0
	var p =  n as Player
	if p == null:
		return 0
	if p.role == Player.Role.LOCAL:
		return _me()
	if p.role == Player.Role.REMOTE and Net.is_host():
		return p.peer
	return 0


static func local_player() -> Player:
	var tree =  Engine.get_main_loop() as SceneTree
	var scene =  tree.current_scene if tree != null else null
	if scene == null:
		return null
	var p: Variant = scene.get("player")
	return p as Player if p is Player and is_instance_valid(p) else null


static func _show(id: String) -> void :
	if DisplayServer.get_name() == "headless" or not is_instance_valid(_node):
		return
	if not is_instance_valid(_toast):
		_toast = AchToast.new()
		_toast.name = "AchToast"
		_node.add_child(_toast)
	_toast.push(id)


static func _load() -> void :
	if _loaded:
		return
	_loaded = true
	var c =  ConfigFile.new()
	if c.load(CFG) != OK:
		return
	var u: Variant = c.get_value("ach", "unlocked", {})
	var p: Variant = c.get_value("ach", "progress", {})
	if not (u is Dictionary) or not (p is Dictionary):
		return
	if str(c.get_value("sig", "v", "")) != _sig(u as Dictionary, p as Dictionary):
		return
	for k: Variant in u:
		if not def(str(k)).is_empty():
			_unlocked[str(k)] = int((u as Dictionary)[k])
	for k: Variant in p:
		_progress[str(k)] = maxi(0, int((p as Dictionary)[k]))


static func _save() -> void :
	var c =  ConfigFile.new()
	c.set_value("ach", "unlocked", _unlocked)
	c.set_value("ach", "progress", _progress)
	c.set_value("sig", "v", _sig(_unlocked, _progress))
	c.save(CFG)


static func _sig(u: Dictionary, p: Dictionary) -> String:
	if _uid == "":
		_uid = OS.get_unique_id()
	var a =  PackedStringArray()
	for k: Variant in u:
		a.append("%s=%d" % [str(k), int(u[k])])
	a.sort()
	var b =  PackedStringArray()
	for k: Variant in p:
		b.append("%s=%d" % [str(k), int(p[k])])
	b.sort()
	var msg =  "%s|%s|%s" % [_uid, ",".join(a), ",".join(b)]
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, SALT.to_utf8_buffer(), msg.to_utf8_buffer()).hex_encode()


func _process(dt: float) -> void :
	_t += dt
	if _t < TICK:
		return
	_t = 0.0
	if not _profile_hooked and NetProfile.events != null:
		_profile_hooked = true
		NetProfile.events.changed.connect(_on_profile)
		_on_profile()
	if _badge_wait > 0.0 and NetStats.pending_kills() == 0 and AchCredit.now() - _badge_wait > 3.0:
		_badge_wait = 0.0
		NetProfile.refresh(true)
	if Net.is_client() and not Net._handlers.has(Net.Msg.ACH):
		Net.on(Net.Msg.ACH, _on_msg)
	if NetStats.where == "game" and not Net.dedicated:
		var secs =  play_secs()
		for d: Dictionary in DEFS:
			if d.has("secs") and secs >= float(d.secs):
				unlock(str(d.id))
	if Net.is_host() and is_instance_valid(NetPlayers.current):
		for id: Variant in Net.peers:
			var rp =  NetPlayers.current.player_of(int(id))
			if rp != null and rp.role == Player.Role.REMOTE and _full(rp):
				_credit(rp.peer, "unlock", {"id": "full_car"})
	elif not Net.active():
		_sent.clear()
	var p =  local_player()
	if p == null:
		return
	if p.get_instance_id() != _died_of:
		_died_of = p.get_instance_id()
		p.died.connect(_on_local_died)
	if _full(p):
		unlock("full_car")


static func _full(p: Player) -> bool:
	if p.seat == null or not is_instance_valid(p.seat.car):
		return false
	var car =  p.seat.car
	var seats =  car.def.seats().size()
	var taken =  0
	for s: Variant in car.occupants:
		if is_instance_valid(car.occupants[s]):
			taken += 1
	return seats >= 2 and taken >= seats


func _on_local_died() -> void :
	if AchCredit.now() - _crash_at <= CRASH_WINDOW:
		unlock("crash_self")


func _on_profile() -> void :
	var i =  NetProfile.info
	if i.is_empty():
		return
	raise("pvp", int(i.get("kills", 0)))
	var a: Variant = i.get("ach", [])
	if a is Array and not (a as Array).is_empty():
		var u =  {}
		for x: Variant in a:
			u[str(x)] = 0
		import_data({"unlocked": u})
