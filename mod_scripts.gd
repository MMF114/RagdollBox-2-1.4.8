class_name ModScripts
extends RefCounted

const BLAME_TIME =  3.0
const MAX_DEPTH =  4
const UI_HUD =  0
const UI_HINT =  1
const UI_LABEL =  2
const FRAME_BUDGET_MS =  6.0
static var frame_budget =  FRAME_BUDGET_MS
const OVER_FRAMES =  90

static var runs: Array[ModLua] = []
static var client_runs: Array[ModLua] = []
static var world: Node3D
static var hud: ModHud
static var clock =  0.0
static var keys: Array = []
static var local_keys: Array = []
static var remote_keys: Array = []
static var keys_version =  0
static var labels =  {}
static var names =  {}
static var recent: Array = []
static var frame_ms =  0.0
static var over_budget =  0
static var _list: Array[ModPack] = []
static var _listening =  {}
static var _client_listening =  {}
static var _depth =  0
static var _blame =  {}
static var _frame =  0
static var in_tools =  OS.get_environment("RDB2_MOD_SCRIPTS") == "1"
static var _tool_run =  -1
static var _held_seen =  ""
static var cause =  ""
static var cause_weapon =  ""


static func cause_in(kind: String, weapon =  "") -> Array:
	var was =  [cause, cause_weapon]
	cause = kind
	cause_weapon = weapon
	return was


static func cause_out(was: Array) -> void :
	cause = str(was[0])
	cause_weapon = str(was[1])


static func _cause_of(fallback: String) -> Array:
	return [cause if cause != "" else fallback, cause_weapon]


static func allowed() -> bool:
	if in_tools:
		return true
	if _tool_run < 0:
		_tool_run = 1 if OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s") else 0
	return _tool_run == 0


static func verify(list: Array[ModPack]) -> void :
	for p in list:
		ModLua.verify(p)


static func use(list: Array[ModPack]) -> void :
	_list = list
	if live():
		_restart()
		_greet()


static func live() -> bool:
	return world != null and is_instance_valid(world) and world.is_inside_tree()


static func authority() -> bool:
	return not Net.is_client()


static func start(main: Node3D) -> void :
	stop()
	world = main
	clock = 0.0
	_blame.clear()
	labels.clear()
	remote_keys.clear()
	hud = ModHud.new()
	hud.name = "ModHud"
	main.add_child(hud)
	if Net.is_host():
		Net.on(Net.Msg.MOD_KEY, _on_key_msg)
	elif Net.is_client():
		Net.on(Net.Msg.MOD_KEYS, _on_keys_msg)
		Net.on(Net.Msg.MOD_UI, _on_ui_msg)
	ModNet.start()
	ModModelAnim.start()
	ModWorld.start()
	_restart()
	_greet()


static func _greet() -> void :
	emit("start", {})
	emit_client("start", {})
	for p in ModApi.players():
		emit("join", ModApi.join_payload(p))


static func stop() -> void :
	if not runs.is_empty():
		emit("stop", {})
	if not client_runs.is_empty():
		emit_client("stop", {})
	for r in runs:
		r.stop()
	for r in client_runs:
		r.stop()
	runs.clear()
	client_runs.clear()
	keys.clear()
	local_keys.clear()
	remote_keys.clear()
	labels.clear()
	_listening.clear()
	_client_listening.clear()
	keys_version += 1
	ModWorld.stop()
	ModArms.reset_hooks()
	ModLooks.stop()
	ModModelAnim.stop()
	ModCam.stop()
	ModUI.reset()
	ModGui.reset_world()
	ModApiGui.reset()
	ModConsole.close_vm()
	ModApiExt.restore_time()
	ModSound.reset(false)
	ModPlayer.reset()
	ModBodyAnim.reset()
	ModWeaponStats.reset()
	ModWeaponFeel.reset()
	ModApiExt.moved.clear()
	ModApiExt.clear_forces()
	ModCam.clear_offset()
	ModNpcs.reset()
	ModNav.reset()
	GameSettings.fov_override = 0.0

	if hud != null and is_instance_valid(hud):
		hud.queue_free()
	hud = null
	world = null


static func _restart() -> void :
	for r in runs:
		r.stop()
	for r in client_runs:
		r.stop()
	runs.clear()
	client_runs.clear()
	keys.clear()
	local_keys.clear()
	_listening.clear()
	_client_listening.clear()
	ModWorld.reset_scripts()
	ModArms.reset_hooks()
	ModUI.reset()
	ModGui.reset_world()
	ModApiGui.reset()
	ModCam.clear_offset()
	if authority():
		ModWeaponStats.revert_all()
		ModWeaponFeel.revert_all()
		ModApiExt.revert_moves()
	if ModLua.supported() and allowed():
		for p in _list:
			if p.parent != "" and _list.any( func(q: ModPack) -> bool: return q.layers.has(p)):
				continue
			if authority() and ModLua.has_scripts(p):
				var r =  ModLua.new(p)
				runs.append(r)
				if not r.start():
					runs.erase(r)
			if not Net.dedicated and ModLua.has_scripts(p, true):
				var c =  ModLua.new(p, true)
				client_runs.append(c)
				if not c.start():
					client_runs.erase(c)
	listens_changed()
	keys_changed()


static func run_of(mod_id: String, client =  false) -> ModLua:
	for r in (client_runs if client else runs):
		if r.pack.id == mod_id and r.running():
			return r
	return null


static func listens_changed() -> void :
	_listening.clear()
	_client_listening.clear()
	for r in runs:
		if r.running():
			for ev in r.listens:
				_listening[ev] = true
	for r in client_runs:
		if r.running():
			for ev in r.listens:
				_client_listening[ev] = true


static func errors_changed(p: ModPack, text: String) -> void :
	if hud != null and is_instance_valid(hud) and Mods.dev:
		hud.error("%s: %s" % [p.label(), text])
	Mods.events.changed.emit()


static func _deep(event: String, list: Array) -> void :
	for r: ModLua in list:
		if r.wants(event):
			r._fail(Lang.t("事件 %s 在事件处理里嵌套触发超过 %d 层，这一层没有发出") % [event, MAX_DEPTH])


static func wants(event: String) -> bool:
	return _listening.has(event)


static func emit(event: String, payload: Variant = null) -> Variant:
	if not _listening.has(event) or not live():
		return null
	if _depth >= MAX_DEPTH:
		_deep(event, runs)
		return null
	_depth += 1
	var result: Variant = null
	for r in runs.duplicate():
		if r.wants(event):
			var v: Variant = r.emit(event, payload)
			if v is bool and not v:
				result = false
	_depth -= 1
	listens_changed()
	return result


static func emit_client(event: String, payload: Variant = null) -> void :
	if not _client_listening.has(event) or not live():
		return
	if _depth >= MAX_DEPTH:
		_deep(event, client_runs)
		return
	_depth += 1
	for r in client_runs.duplicate():
		if r.wants(event):
			r.emit(event, payload)
	_depth -= 1
	listens_changed()


static func emit_to(r: ModLua, event: String, payload: Variant) -> Variant:
	if r == null or not r.wants(event):
		return null
	if _depth >= MAX_DEPTH:
		_deep(event, [r])
		return null
	_depth += 1
	var v: Variant = r.emit(event, payload)
	_depth -= 1
	listens_changed()
	return v


static func filter(event: String, payload: Dictionary, key: String) -> Variant:
	var value: Variant = payload.get(key)
	if not _listening.has(event) or not live():
		return value
	if _depth >= MAX_DEPTH:
		_deep(event, runs)
		return value
	_depth += 1
	for r in runs.duplicate():
		if r.wants(event):
			payload[key] = value
			var v: Variant = r.invoke("filter", [event, payload, key])
			if v is bool and not v:
				value = false
				break
			if v != null:
				value = v
	_depth -= 1
	listens_changed()
	return value


static func tick(dt: float) -> void :
	clock += dt
	_frame += 1
	ModModelAnim.tick(dt)
	if runs.is_empty() and client_runs.is_empty():
		return
	_depth += 1
	ModWorld.tick(dt)
	ModApiBody.poll()
	ModPlayer.poll()
	ModNav.tick()
	ModApiGui.watch()
	ModCam.tick_pending()
	ModApiMore.tick_drive()
	ModArms.tick(dt)
	var ticking =  _listening.has("tick") or _listening.has("@timer")
	if ticking:
		for r in runs.duplicate():
			if not r.throttled or _frame % 2 == 0:
				r.tick(dt, clock)
	if _client_listening.has("tick") or _client_listening.has("@timer"):
		for r in client_runs.duplicate():
			r.tick(dt, clock)
	_depth -= 1
	_account()
	listens_changed()
	_watch_held()
	ModNet.flush()
	ModGui.flush()


static func _account() -> void :
	var total =  0.0
	var worst: ModLua = null
	for list: Array[ModLua] in [runs, client_runs]:
		for r in list:
			total += r.usec_frame / 1000.0
			r.frame_done()
			if worst == null or r.ms_avg > worst.ms_avg:
				worst = r
	frame_ms = lerpf(frame_ms, total, 0.05)
	if total > frame_budget:
		over_budget += 1
	else:
		over_budget = maxi(0, over_budget - 1)
	if over_budget >= OVER_FRAMES and worst != null and not worst.throttled:
		worst.throttled = true
		worst._log(Lang.t("所有模组每帧合计耗时超过 %.0f ms，该模组耗时最高（平均 %.2f ms），其 tick 已改为隔帧执行") % [frame_budget, worst.ms_avg])
		worst.pack.warn(Lang.t("耗时过高：每帧平均 %.2f ms，tick 已改为隔帧执行") % worst.ms_avg)
		over_budget = 0


static func keys_changed() -> void :
	keys.clear()
	local_keys.clear()
	for r in runs:
		if r.running():
			for k: Dictionary in r.keys:
				keys.append(k)
	for r in client_runs:
		if r.running():
			for k: Dictionary in r.keys:
				local_keys.append(k)
	if Mods.dev and authority() and TouchInput.active and live():
		local_keys.append({"index": 0, "key": "QuoteLeft", "label": Lang.t("控制台"), "code": KEY_QUOTELEFT, "lua": null, 
			"console": true})
	keys_version += 1
	if Net.is_host():
		Net.send_all(_keys_msg(), true)


static func shown_keys() -> Array:
	var out =  (remote_keys if Net.is_client() else keys).duplicate()
	out.append_array(local_keys)
	return out


static func action_of(key: String) -> String:
	if not key.begins_with("@"):
		return ""
	var id =  key.substr(1).to_lower()
	for a in Keys.ACTIONS:
		if str(a[0]) == id:
			return id
	return ""


static func claim_index(action: String, who: Node) -> int:
	if action == "":
		return -1
	var list =  shown_keys()
	var held =  held_id(who)
	var fallback =  -1
	for i in list.size():
		var row: Dictionary = list[i]
		if action_of(str(row.key)) != action:
			continue
		var w =  str(row.get("weapon", ""))
		if w == "" and fallback < 0:
			fallback = i
		elif w != "" and w == held:
			return i
	return fallback


static func claim_label(action: String) -> String:
	var i =  claim_index(action, ModNet.local_player())
	return str((shown_keys()[i] as Dictionary).label) if i >= 0 else ""


static func event_claim(event: InputEvent, who: Node) -> int:
	for i in shown_keys().size():
		var row: Dictionary = shown_keys()[i]
		var action =  action_of(str(row.key))
		if action != "" and Keys.matches(event, action):
			return claim_index(action, who)
	return -1


static func press_action(action: String, who: Node, down =  true) -> bool:
	var i =  claim_index(action, who)
	if i < 0:
		return false
	press(i, who, down)
	return true


static func replaces(index: int) -> bool:
	var list =  shown_keys()
	return index >= 0 and index < list.size() and bool((list[index] as Dictionary).get("replace", false))


static func held_id(who: Node) -> String:
	var p =  who as Player
	if p == null or p.weapon == null or p.weapon.def == null or not p.weapon.equipped or p.is_dead():
		return ""
	return p.weapon.def.id


static func key_active(row: Dictionary, who: Node) -> bool:
	var w =  str(row.get("weapon", ""))
	return w == "" or w == held_id(who)


static func _watch_held() -> void :
	var held =  held_id(ModNet.local_player())
	if held == _held_seen:
		return
	_held_seen = held
	for row: Dictionary in shown_keys():
		if str(row.get("weapon", "")) != "":
			keys_version += 1
			return


static func visible_keys() -> Array:
	var out =  []
	var me =  ModNet.local_player()
	var list =  shown_keys()
	for i in list.size():
		if key_active(list[i], me) and not str((list[i] as Dictionary).key).begins_with("@"):
			out.append(i)
	return out


static func key_index(code: int) -> int:
	var list =  shown_keys()
	var held =  held_id(ModNet.local_player())
	var fallback =  -1
	for i in list.size():
		var row: Dictionary = list[i]
		if int(row.code) != code or code == 0 or str(row.key).begins_with("@"):
			continue
		var w =  str(row.get("weapon", ""))
		if w == "" and fallback < 0:
			fallback = i
		elif w != "" and w == held:
			return i
	return fallback


static func press(index: int, who: Node, down =  true) -> void :
	var host_n =  (remote_keys if Net.is_client() else keys).size()
	if index >= host_n:
		var li =  index - host_n
		if li < 0 or li >= local_keys.size():
			return
		var lrow: Dictionary = local_keys[li]
		if lrow.has("console"):
			if hud != null and is_instance_valid(hud):
				hud.toggle_console()
			return
		var lr: ModLua = lrow.lua
		if down and not key_active(lrow, who):
			return
		if not down and not bool(lrow.get("release", false)):
			return
		if client_runs.has(lr) and lr.running():
			_depth += 1
			lr.press(int(lrow.index), ModApi.id_of(who), down)
			_depth -= 1
			listens_changed()
		return
	if Net.is_client():
		if not down and (index >= remote_keys.size() or not bool((remote_keys[index] as Dictionary).get("release", false))):
			return
		var w =  NetWriter.new(Net.Msg.MOD_KEY)
		w.u16(index)
		w.u8(1 if down else 0)
		Net.send_server(w.bytes(), true)
		return
	if index < 0 or index >= keys.size():
		return
	var row: Dictionary = keys[index]
	var r: ModLua = row.lua
	if not runs.has(r) or not r.running() or (down and not key_active(row, who)) or ( not down and not bool(row.get("release", false))):
		return
	_depth += 1
	r.press(int(row.index), ModApi.id_of(who), down)
	_depth -= 1
	listens_changed()


static func _keys_msg() -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.MOD_KEYS)
	w.u8(mini(keys.size(), 255))
	for i in mini(keys.size(), 255):
		var k: Dictionary = keys[i]
		w.text(str(k.key))
		w.text(str(k.label))
		w.u32(int(k.code))
		w.text(str(k.get("weapon", "")))
		w.u8((1 if bool(k.get("release", false)) else 0) | (2 if bool(k.get("replace", false)) else 0))
	return w.bytes()


static func host_modded() -> bool:
	return not Net.is_client() or ( not Net.no_mods and not Mods.active().is_empty())


static func _on_keys_msg(_from: int, r: NetReader) -> void :
	if not host_modded():
		return
	var n =  r.u8()
	var list =  []
	for i in n:
		var key =  r.text()
		var label =  r.text()
		var code =  r.u32()
		var weapon =  r.text()
		var flags =  r.u8()
		if not r.ok:
			return
		list.append({"key": key, "label": label.left(16), "code": code, "weapon": weapon, "release": flags & 1 != 0, 
			"replace": flags & 2 != 0})
	remote_keys = list
	keys_version += 1


static func _on_key_msg(from: int, r: NetReader) -> void :
	var index =  r.u16()
	var down =  r.u8() != 0
	if not r.ok or NetPlayers.current == null:
		return
	var p =  NetPlayers.current.player_of(from)
	if p != null and index < keys.size():
		press(index, p, down)


static func joined(peer: int, p: Player) -> void :
	if not Net.is_host():
		return
	Net.join_push(peer, _keys_msg)
	for key: String in labels:
		var text: String = labels[key]
		Net.join_push(peer, func() -> PackedByteArray: return _ui_msg(UI_LABEL, key, text, 0.0))
	ModNet.joined(peer)
	if wants("join"):
		emit("join", ModApi.join_payload(p))


static func left(peer: int, p: Player) -> void :
	if Net.is_host():
		ModNet.left(peer)
	if wants("leave") and p != null:
		var e =  ModApi.join_payload(p)
		e.peer = peer
		emit("leave", e)


static func ui_event(mod_id: String, client_side: bool, panel: String, widget: String, value: Variant, who: Player, extra =  {}) -> void :
	var r =  run_of(mod_id, client_side)
	if r == null:
		return
	var e =  {"player": ModApi.id_of(who), "panel": panel, "id": widget, "value": value}
	for k: Variant in extra:
		if k is String and not e.has(k):
			e[k] = extra[k]
	emit_to(r, "ui", e)


static func message(mod_id: String, to_client: bool, name: String, data: Variant, who: Player) -> void :
	var r =  run_of(mod_id, to_client)
	if r == null:
		return
	var e =  {"name": name, "data": data}
	if not to_client:
		e.player = ModApi.id_of(who)
	emit_to(r, "message", e)


static func show(kind: int, key: String, text: String, seconds: float, who: Node) -> void :
	var peer =  1
	if who is Player:
		peer = (who as Player).peer if Net.active() else 1
	if who == null and kind == UI_LABEL:
		if text == "":
			labels.erase(key)
		else:
			labels[key] = text
	if Net.is_host() and (who == null or peer != 1):
		var msg =  _ui_msg(kind, key, text, seconds)
		if who == null:
			Net.send_all(msg, true)
		else:
			Net.send_to(peer, msg, true)
	if who == null or peer == 1 or not Net.active():
		show_local(kind, key, text, seconds)


static func _ui_msg(kind: int, key: String, text: String, seconds: float) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.MOD_UI)
	w.u8(kind)
	w.text(key)
	w.text(text)
	w.f32(seconds)
	return w.bytes()


static func _on_ui_msg(_from: int, r: NetReader) -> void :
	if not host_modded():
		return
	var kind =  r.u8()
	var key =  r.text()
	var text =  r.text()
	var seconds =  r.f32()
	if r.ok:
		show_local(kind, key, text, seconds)


static func show_local(kind: int, key: String, text: String, seconds: float) -> void :
	if kind != UI_LABEL:
		recent.append([kind, text])
		if recent.size() > 64:
			recent.pop_front()
	if hud == null or not is_instance_valid(hud):
		return
	match kind:
		UI_HUD:
			hud.message(text, seconds)
		UI_HINT:
			var p: Variant = world.get("player") if live() else null
			if p is Player:
				(p as Player)._show_hint(text, HintIcon.Icon.INFO)
		UI_LABEL:
			hud.label(key, text)


static func blame(victim: Object, attacker: Object) -> void :
	if not authority() or _listening.is_empty():
		return
	var v: Variant = ModApi.id_of(victim)
	var a: Variant = ModApi.id_of(attacker)
	if v == null or a == null or v == a:
		return
	_blame[v] = [a, clock]
	if _blame.size() > 64:
		for k in _blame.keys():
			if clock - float(_blame[k][1]) > BLAME_TIME:
				_blame.erase(k)


static func blamed(victim_id: Variant) -> Variant:
	var e: Variant = _blame.get(victim_id)
	if e == null or clock - float(e[1]) > BLAME_TIME:
		return null
	var a: Variant = e[0]
	return a if ModApi.node(a) != null else null


static func hit(rd: Ragdoll, part: String, pos: Vector3, dir: Vector3, impulse: float) -> void :
	if not _listening.has("hit") or not authority() or rd == null:
		return
	var body: Variant = ModApi.id_of(rd)
	var c =  _cause_of("")
	emit("hit", {"body": body, "part": part, "pos": pos, "dir": dir, "impulse": impulse, "by": blamed(body), 
		"cause": c[0], "weapon": c[1], "head": part == "head" or part == "neck", "dead": rd.bleeding != null and rd.bleeding.dead})


static func damage(b: DollBleeding, amount: float, part: String) -> float:
	if not _listening.has("damage") or not authority() or b == null:
		return amount
	var body: Variant = ModApi.id_of(b.ragdoll)
	var c =  [b.cause_now, b.weapon_now]
	var v: Variant = filter("damage", {"body": body, "amount": amount, "part": part, "life": b.life, "by": blamed(body), 
		"cause": c[0], "weapon": c[1]}, "amount")
	if v is bool:
		return 0.0 if not v else amount
	if v is float or v is int:
		return clampf(float(v), 0.0, ModApi.DAMAGE_MAX)
	return amount


static func hurt(b: DollBleeding, amount: float, part: String) -> void :
	if not _listening.has("hurt") or not authority() or b == null:
		return
	var body: Variant = ModApi.id_of(b.ragdoll)
	var c =  [b.cause_now, b.weapon_now]
	emit("hurt", {"body": body, "amount": amount, "part": part, "life": b.life, "dying": b.dying, 
		"by": blamed(body), "cause": c[0], "weapon": c[1]})


static func died(b: DollBleeding, kind: int) -> void :
	if not _listening.has("death") or not authority() or b == null:
		return
	var body: Variant = ModApi.id_of(b.ragdoll)
	var by: Variant = blamed(body)
	if by == null:
		by = ModApi.id_of(Culprit.of(b.ragdoll))
	var names =  DollBleeding.Death.keys()
	var c: Array = _cause_of("") if cause != "" else [b.cause_now, b.weapon_now]
	emit("death", {"body": body, "kind": str(names[kind]).to_lower() if kind >= 0 and kind < names.size() else "", 
		"by": by, "cause": c[0], "weapon": c[1]})


static func spawned(node: Node, id: String, by: Object) -> void :
	if node != null and authority():
		ModWorld.spawned(node)
		var k: Variant = ModApi.kind_of(node)
		node.tree_exiting.connect(_removed.bind(node.get_instance_id(), id, str(k) if k != null else ""), CONNECT_ONE_SHOT)
	if not _listening.has("spawn") or not authority() or node == null:
		return
	var n3 =  node as Node3D
	emit("spawn", {"body": ModApi.id_of(node), "id": id, "kind": ModApi.kind_of(node), 
		"pos": n3.global_position if n3 != null else Vector3.ZERO, "by": ModApi.id_of(by)})


static func _removed(oid: int, id: String, kind: String) -> void :
	if live() and _listening.has("remove") and authority():
		emit("remove", {"body": oid, "id": id, "kind": kind})


static func can_gunsmith(p: Player, weapon: String, build: String) -> bool:
	if not _listening.has("can_gunsmith") or not authority():
		return true
	return emit("can_gunsmith", {"player": ModApi.id_of(p), "weapon": weapon, "build": build}) != false


static func gunsmithed(p: Player, weapon: String, build: String, prev: String, how: String) -> void :
	if _listening.has("gunsmith") and authority():
		emit("gunsmith", {"player": ModApi.id_of(p), "weapon": weapon, "build": build, "prev": prev, "by": how})


static func can_grab(p: Player, target: Object) -> bool:
	if not _listening.has("can_grab") or not authority():
		return true
	var part =  (target as DollPart).part_name if target is DollPart else ""
	return emit("can_grab", {"player": ModApi.id_of(p), "body": ModApi.id_of(target), "part": part}) != false


static func grabbed(p: Player, target: Object, on: bool) -> void :
	if _listening.has("grab") and authority() and p != null:
		var part =  (target as DollPart).part_name if target is DollPart and is_instance_valid(target) else ""
		emit("grab", {"player": ModApi.id_of(p), "body": ModApi.id_of(target), "part": part, "on": on})


static func can_spawn(id: String, at: Vector3, by: Object) -> bool:
	if not _listening.has("can_spawn") or not authority():
		return true
	return emit("can_spawn", {"id": id, "pos": at, "player": ModApi.id_of(by)}) != false


static func can_pickup(item: Node, by: Object) -> bool:
	if not _listening.has("can_pickup") or not authority() or item == null:
		return true
	var what =  ""
	if item is DroppedWeapon:
		what = str(item.get("weapon_id")) if item.get("weapon_id") != null else str(item.name)
	elif item is MapProp:
		what = (item as MapProp).kind
	return emit("can_pickup", {"item": ModApi.id_of(item), "id": what, "player": ModApi.id_of(by)}) != false


static func spawn_point(who: Player, at: Vector3) -> Vector3:
	if not _listening.has("spawn_point") or not authority() or who == null:
		return at
	var v: Variant = filter("spawn_point", {"player": ModApi.id_of(who), "pos": at}, "pos")
	var p: Variant = ModApi.vec(v)
	return p if p != null else at


static func exploded(at: Vector3, def: ExplosionDef, by: Object) -> void :
	if not _listening.has("explosion") or not authority() or def == null:
		return
	emit("explosion", {"pos": at, "power": def.power, "push": def.shove(), "radius": def.radius, "kind": Blasts.id_of(def), 
		"by": ModApi.id_of(by)})


static func chat(peer: int, who: String, text: String) -> bool:
	if not _listening.has("chat") or not authority():
		return true
	var p: Player = NetPlayers.current.player_of(peer) if NetPlayers.current != null else null
	return emit("chat", {"player": ModApi.id_of(p), "peer": peer, "name": who, "text": text}) != false


static func body_event(event: String, body: Object, extra: Dictionary = {}) -> void :
	if not _listening.has(event) or not authority():
		return
	var id: Variant = ModApi.id_of(body)
	if id == null:
		return
	var e =  {"body": id}
	e.merge(extra, true)
	emit(event, e)


static func picked(item: Node, by: Object) -> Array:
	if not _listening.has("pickup") or not authority() or item == null:
		return []
	var what =  ""
	if item is DroppedWeapon:
		what = str(item.get("weapon_id")) if item.get("weapon_id") != null else str(item.name)
	elif item is MapProp:
		what = (item as MapProp).kind
	else:
		what = str(item.name)
	return [ModApi.id_of(item), what, ModApi.id_of(by)]


static func picked_done(row: Array) -> void :
	if not row.is_empty():
		emit("pickup", {"item": row[0], "id": row[1], "player": row[2]})


static func setting_changed(mod_id: String, key: String, value: Variant) -> void :
	for r in [run_of(mod_id, false), run_of(mod_id, true)]:
		if r != null:
			emit_to(r, "setting", {"key": key, "value": value})
