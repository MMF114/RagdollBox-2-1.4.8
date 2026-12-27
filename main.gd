









extends Node3D


const PLAYER_SPAWN =  Vector3(0.0, Player.FOOT_DROP + 0.2, 6.0)

const FREECAM_OFFSET =  Vector3(3.4, 2.0 - PLAYER_SPAWN.y, 2.0)


const VOID_Y =  -120.0


const DOLL_AHEAD =  2.0
const DOLL_WALL_CLEARANCE =  0.4
const WIPE_EVERY =  600.0
const SPAWN_RING =  1.2
const SPAWN_TRIES =  24
const SPAWN_CLEAR =  0.8
const SLOW_GEARS =  [1.0, 0.5, 0.25, 0.1]

var player: Player

var map_entry: Dictionary
var _map =  {}
var _spawn =  PLAYER_SPAWN
var _spawns: Array[Vector3] = [PLAYER_SPAWN]
var _spawn_random =  false
var _turn =  0
var _void_y =  VOID_Y
var _wipe_t =  0.0
var _world_rest: Array = []
var _map_npcs: Array = []
var _cam: FreeCam
var _hud: DebugHUD
var _pause: PauseMenu
var _death: DeathScreen
var _spawn_menu: SpawnMenu
var _body_inspector: BodyInspector

var _notice: GoreNotice
var _dummy: TrainingDummy

var _dolls: Node3D
var _freecam_active: bool = false
var _blood: BloodFX

var _touch: TouchControls
var _tool_panel: ToolPanel
var _see: DollSeeThrough
var _net_players: NetPlayers
var _net_dolls: NetDolls
var _net_chat: NetChat
var _chat: ChatBox
var _wheel: ToolWheel
var _dance_wheel: DanceWheel
var _possess: Possession
var _match_host: MatchHost
var _match_view: MatchView
const MATCH_TOUCH =  [&"doll", &"respawn", &"spawn_menu", &"spawn", &"fly", &"freecam", &"freecam_switch", 
	&"clear_blood", &"slow", &"time_stop", &"possess", &"see_through"]



enum FreecamControl{BOTH, CAMERA, PLAYER}
var _freecam_control =  FreecamControl.BOTH
var _slow_gear =  0
var _frozen =  false
var _time_freeze: TimeFreeze


func _ready() -> void :
	ErrorLog.install()
	CompatGuard.setup(get_tree())
	Lang.setup()


	GameSettings.load_from_disk()
	Mods.ensure_loaded()
	Loadout.load_from_disk()
	Audio.apply()
	UISound.install(get_tree())
	TouchScroll.install(get_tree())
	Gamepad.install(get_tree())
	Gamepad.bind_world(self)
	GameSettings.apply_physics()


	TouchInput.active = TouchInput.wanted()
	TouchInput.clear()
	FloatFilterCheck.run(get_tree())
	if not Net.active() and Ads.cli_allowed():
		Net.parse_args(OS.get_cmdline_user_args())
	_build_world()
	MeadowSecret.setup(self, str(map_entry.id), _map)
	if Net.wants_host and Net.host(str(map_entry.id), _map) != OK:
		push_error("Main: %s" % Net.last_error)
	NetStats.start()
	Sfx.prewarm()
	NetProfile.start()
	PlayClock.start()
	NetAccount.start()
	Achievements.start()
	NetStats.set_where("game", str(map_entry.get("name", map_entry.get("id", ""))))
	if Net.active():
		Net.bind_world(self)
		if Net.dedicated:
			_remember_world()
		Net.events.ended.connect(_on_net_ended)
		Net.events.rules_changed.connect(_on_rules_changed)


	Graphics.apply(get_tree(), self)
	_dolls = Node3D.new()
	_dolls.name = "Dolls"
	add_child(_dolls)
	var wake =  PhysicsWake.new()
	wake.name = "PhysicsWake"
	add_child(wake)

	var weapon_fx =  WeaponFX.new()
	weapon_fx.name = "WeaponFX"
	add_child(weapon_fx)

	var explosion_fx =  ExplosionFX.new()
	explosion_fx.name = "ExplosionFX"
	add_child(explosion_fx)
	_blood = BloodFX.new()
	_blood.name = "BloodFX"
	add_child(_blood)
	var tool_fx =  ToolFX.new()
	tool_fx.name = "ToolFX"
	add_child(tool_fx)
	var sandbox =  Sandbox.new()
	sandbox.name = "Sandbox"
	add_child(sandbox)

	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.global_position = _next_spawn()
	if not Net.is_client() and not Net.dedicated:
		player.wear_armor(Loadout.armor)
	if not Net.dedicated:
		var warm =  BodyWarm.new()
		warm.name = "BodyWarm"
		add_child(warm)
		Ambience.start(self, str(map_entry.id), _map)
	if Net.active():
		_net_players = NetPlayers.new()
		_net_players.name = "NetPlayers"
		_net_players.setup(self, player)
		add_child(_net_players)
		var combat =  NetCombat.new()
		combat.name = "NetCombat"
		add_child(combat)
		var history =  NetHistory.new()
		history.name = "NetHistory"
		add_child(history)
		var items =  NetItems.new()
		items.name = "NetItems"
		items.setup(self)
		add_child(items)
		var cars =  NetVehicles.new()
		cars.name = "NetVehicles"
		cars.setup(self)
		add_child(cars)
		var names =  NetNames.new()
		names.name = "NetNames"
		add_child(names)
		_net_chat = NetChat.new()
		_net_chat.name = "NetChat"
		add_child(_net_chat)
		var watch =  AcWatch.new()
		watch.name = "AcWatch"
		add_child(watch)
		if Net.is_host():
			var lobby =  NetLobby.new()
			lobby.name = "NetLobby"
			add_child(lobby)
			var bans =  AcBans.new()
			bans.name = "AcBans"
			add_child(bans)
		if Net.dedicated:
			_park_host_player()
			Engine.max_fps = Net.TICK_RATE
		_net_dolls = NetDolls.new()
		_net_dolls.name = "NetDolls"
		_net_dolls.setup(self, _dolls)
		add_child(_net_dolls)
		if Net.is_host() and is_instance_valid(_dummy):
			_net_dolls.register(_dummy)
		if Net.is_host() and Match.on:
			_remember_world()
			_match_host = MatchHost.new()
			_match_host.name = "MatchHost"
			_match_host.main = self
			add_child(_match_host)
	_spawn_map_npcs.call_deferred()
	if OS.get_cmdline_user_args().has("--holster") and player.weapon != null:
		player.weapon.stow_now()
	if OS.get_cmdline_user_args().has("--bot") and OS.has_feature("editor"):
		var bot =  NetBot.new()
		bot.name = "NetBot"
		bot.player = player
		bot.seed_value = hash(Net.local_name)
		bot.shooter = OS.get_cmdline_user_args().has("--shooter")
		bot.downer = OS.get_cmdline_user_args().has("--downer")
		bot.still = OS.get_cmdline_user_args().has("--still")
		bot.items = OS.get_cmdline_user_args().has("--items")
		bot.spray = OS.get_cmdline_user_args().has("--spray")
		bot.mash = OS.get_cmdline_user_args().has("--mash")
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--digest="):
				bot.digest_path = a.substr(9)
			elif a.begins_with("--zlog="):
				bot.zlog_path = a.substr(7)
			elif a.begins_with("--target="):
				bot.target_name = a.substr(9)
			elif a.begins_with("--cheat="):
				bot.cheat = a.substr(8)
			elif a.begins_with("--report="):
				bot.report_name = a.substr(9)
			elif a.begins_with("--car-plan="):
				bot.car_plan = a.substr(11)
			elif a == "--target-car":
				bot.car_target = true
				bot.shooter = true
			elif a.begins_with("--car-aim="):
				var c =  a.substr(10).split_floats(",")
				if c.size() == 3:
					bot.car_aim = Vector3(c[0], c[1], c[2])
			elif a.begins_with("--car-cam="):
				bot.car_cam = a.substr(10)
			elif a == "--car-fire":
				bot.car_fire = true
			elif a == "--enter-by-e":
				bot.enter_e = true
			elif a.begins_with("--pad="):
				var pv =  a.substr(6).split(",")
				bot.pad = Vector3(float(pv[0]), float(pv[1]), float(pv[2]))
			elif a.begins_with("--view="):
				var v =  a.substr(7).split(",")
				bot.shot_path = v[0]
				bot.shot_after = float(v[1])
				bot.shot_eye = Vector3(float(v[2]), float(v[3]), float(v[4]))
				bot.shot_look = Vector3(float(v[5]), float(v[6]), float(v[7]))
		add_child(bot)

	_cam = FreeCam.new()
	_cam.name = "FreeCam"
	add_child(_cam)
	_cam.global_position = _spawn + FREECAM_OFFSET
	_cam.look_at_point(_spawn)
	_cam.current = false

	_hud = DebugHUD.new()
	_hud.name = "DebugHUD"
	_hud.player = player
	_hud.dummy = _dummy
	add_child(_hud)

	_time_freeze = TimeFreeze.new()
	_time_freeze.name = "TimeFreeze"
	_time_freeze.main = self
	_time_freeze.player = player
	add_child(_time_freeze)

	var screen_fx =  ScreenFX.new()
	screen_fx.name = "ScreenFX"
	screen_fx.player = player
	add_child(screen_fx)

	if Net.active() and not Net.dedicated:
		var net_hud =  NetHUD.new()
		net_hud.name = "NetHUD"
		net_hud.player = player
		add_child(net_hud)
		_chat = ChatBox.new()
		_chat.name = "ChatBox"
		_chat.chat = _net_chat
		_chat.closed.connect(_on_chat_closed)
		add_child(_chat)

	var weapon_hud =  WeaponHUD.new()
	weapon_hud.name = "WeaponHUD"
	weapon_hud.player = player
	add_child(weapon_hud)

	_possess = Possession.new()
	_possess.name = "Possession"
	_possess.player = player
	_possess.player_hud = weapon_hud
	add_child(_possess)

	_wheel = ToolWheel.new()
	_wheel.name = "ToolWheel"
	_wheel.player = player
	add_child(_wheel)

	_death = DeathScreen.new()
	_death.name = "DeathScreen"
	_death.player = player
	_death.respawn.connect(respawn_player)
	add_child(_death)
	player.died.connect(_death.begin)

	_spawn_menu = SpawnMenu.new()
	_spawn_menu.name = "SpawnMenu"
	_spawn_menu.player = player
	_spawn_menu.closed.connect(_on_menu_closed)
	_spawn_menu.picked.connect(_on_spawn_picked)
	_spawn_menu.weapon_picked.connect(_on_weapon_picked)
	_spawn_menu.armor_worn.connect(_on_armor_worn)
	_spawn_menu.level_toggled.connect(set_cheat)
	_spawn_menu.level_cleared.connect(request_clear)
	_spawn_menu.level_rules_changed.connect(apply_level)
	add_child(_spawn_menu)

	_body_inspector = BodyInspector.new()
	_body_inspector.name = "BodyInspector"
	_body_inspector.player = player
	_body_inspector.closed.connect(_on_menu_closed)
	add_child(_body_inspector)

	_pause = PauseMenu.new()
	_pause.name = "PauseMenu"
	_pause.resume_requested.connect(_resume)
	_pause.layout_requested.connect(_edit_touch_layout)
	_pause.preview_camera = player.camera
	add_child(_pause)

	_pause.watch_avatar(player.avatar)

	if TouchInput.active:
		_touch = TouchControls.new()
		_touch.name = "TouchControls"
		_touch.player = player
		_touch.main = self
		_touch.wheel = _wheel
		_touch.button.connect(_on_touch_button)
		_touch.weapon_slot.connect(_on_touch_slot)
		add_child(_touch)
	else:
		var tool_layer =  CanvasLayer.new()
		tool_layer.name = "ToolLayer"
		tool_layer.layer = 105
		tool_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(tool_layer)
		_tool_panel = ToolPanel.new()
		_tool_panel.main = self
		_tool_panel.tool.connect(_on_touch_button)
		_tool_panel.closed.connect(_on_tool_panel_closed)
		tool_layer.add_child(_tool_panel)

	_see = DollSeeThrough.new()
	_see.name = "SeeThrough"
	add_child(_see)

	_dance_wheel = DanceWheel.new()
	_dance_wheel.name = "DanceWheel"
	_dance_wheel.player = player
	add_child(_dance_wheel)
	if _touch != null:
		_touch.dance_wheel = _dance_wheel
		var body_hud =  weapon_hud.get_node_or_null(^"BodyHud") as BodyHud
		if body_hud != null:
			body_hud.touch = _touch


	if Net.active() and not Net.dedicated:
		_match_view = MatchView.new()
		_match_view.name = "MatchView"
		_match_view.main = self
		_match_view.player = player
		_match_view.weapon_hud = weapon_hud
		_match_view.touch = _touch
		add_child(_match_view)

	if OS.get_cmdline_user_args().has("--freecam"):
		_toggle_freecam()

	if OS.get_cmdline_user_args().has("--unshaded"):
		_force_unshaded()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--amb="):
			var e: Environment = ($Environment as WorldEnvironment).environment
			e.ambient_light_energy = float(arg.substr(6))
			print("  ambient energy  : %.2f" % e.ambient_light_energy)
		elif arg == "--nosun":
			for c in get_children():
				if c is DirectionalLight3D:
					(c as DirectionalLight3D).light_energy = 0.0
			print("  sun             : off")
		elif arg.begins_with("--gi="):
			var n =  0
			var stack: Array[Node] = [self]
			while stack.size() > 0:
				var node: Node = stack.pop_back()
				if node is GeometryInstance3D:
					(node as GeometryInstance3D).gi_mode = int(arg.substr(5))
					n += 1
				for c in node.get_children():
					stack.append(c)
			print("  gi_mode         : %s on %d instances" % [arg.substr(5), n])
		elif arg.begins_with("--debugdraw="):



			get_viewport().debug_draw = int(arg.substr(12))
			print("  debug_draw      : %d" % get_viewport().debug_draw)





	if OS.get_cmdline_user_args().is_empty() and not Net.active() and not GameSettings.gore_ack:
		_notice = GoreNotice.new()
		_notice.name = "GoreNotice"
		_notice.agreed.connect(_on_notice_agreed)
		_notice.declined.connect(_on_notice_declined)
		add_child(_notice)
		if _notice.open():
			player.set_mouse_captured(false)
			if _touch != null:
				_touch.set_shown(false)

	if not Net.is_client():
		apply_level()
	ModScripts.start(self)
	if Net.authority() and not Match.active():
		NavWorld.warm(self)

	_print_banner()
	_maybe_screenshot()
	_maybe_benchmark()




func _build_world() -> void :
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			MapCatalog.selected = arg.substr(6)
	if Net.is_client():
		MapCatalog.selected = Net.map_id
		var found =  MapCatalog.find(Net.map_id)
		map_entry = found if not found.is_empty() else {"id": Net.map_id, "name": Net.map_id}
	else:
		map_entry = MapCatalog.current()
	var map =  Net.map_data if Net.is_client() else MapCatalog.read(map_entry)
	_map = map
	if map_entry.id != MapCatalog.TEST and not map.is_empty():
		var built =  MapBuilder.build(self, map)
		_spawn = built.spawn
		_spawns = built.spawns
		_spawn_random = built.spawn_random
		_void_y = built.void_y
		_map_npcs = built.npcs
		if not (built.skipped as Dictionary).is_empty():
			print("  map skipped     : %s" % str(built.skipped))
		return
	if map_entry.id != MapCatalog.TEST:
		push_error("Main: map %s did not load, building the test ground" % map_entry.id)
		map_entry = MapCatalog.find(MapCatalog.TEST)
	WorldBuilder.build_lighting(self)
	WorldBuilder.build_ground(self)
	WorldBuilder.build_grid(self)
	WorldBuilder.build_test_props(self)
	_dummy = WorldBuilder.build_shooting_range(self, PLAYER_SPAWN, not Net.is_client())



func _physics_process(dt: float) -> void :
	Mods.poll(dt)
	if player == null:
		return
	if Net.is_host() and _net_players != null:
		_net_players.respawn_fallen(_void_y)
	if Net.dedicated:
		_wipe_t += dt
		if _wipe_t >= WIPE_EVERY:
			_wipe_t = 0.0
			wipe_world()
	if Net.is_client() or Net.dedicated:
		return
	var y =  player.ragdoll.part_position("pelvis").y if player.is_down() else player.global_position.y
	if y < _void_y:
		if Match.active():
			if MatchHost.current == null or not MatchHost.current.fell(1):
				match_place(_next_spawn(), player.yaw)
		else:
			respawn_player()






func wipe_world() -> void :
	var n_dolls =  _clear_dolls()
	var n_items =  _clear_items()
	NetHistory.wipe()
	_restore_world.call_deferred()
	print("wipe: %d dolls, %d items, blood and marks cleared" % [n_dolls, n_items])


func _holders() -> Array[Player]:
	var out: Array[Player] = []
	if is_instance_valid(player):
		out.append(player)
	if _net_players != null:
		for id in _net_players._remote:
			var rp = _net_players._remote[id].get("player")
			if is_instance_valid(rp):
				out.append(rp as Player)
	return out


func _clear_dolls() -> int:
	var holders =  _holders()
	var dolls: Array[TrainingDummy] = []
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is TrainingDummy:
			dolls.append(n as TrainingDummy)
			continue
		stack.append_array(n.get_children())
	for d in dolls:
		_free_doll(d, holders)
	return dolls.size()


func _free_doll(d: TrainingDummy, holders: Array[Player]) -> void :
	for p in holders:
		if p.grab != null and p.grab.grip != null and is_instance_valid(p.grab.grip.part) and p.grab.grip.part.ragdoll == d.ragdoll:
			p.grab.release()
	d.queue_free()


func _clear_items() -> int:
	var scene: Node = get_tree().current_scene if get_tree().current_scene != null else self
	var items =  scene.get_node_or_null(SpawnCatalog.SPAWNED)
	if items == null:
		return 0
	for p in _holders():
		if p.grab != null and is_instance_valid(p.grab.prop) and is_instance_valid(p.grab.prop.body) and items.is_ancestor_of(p.grab.prop.body):
			p.grab.release()
	var n =  0
	for c in items.get_children():
		if c is PropSpawnPad:
			continue
		c.queue_free()
		n += 1
	return n


func clear_traces_local() -> void :
	var chunks =  get_tree().get_first_node_in_group(GoreChunks.GROUP) as GoreChunks
	if chunks != null:
		chunks.clear()
	var fx =  WeaponFX.of(self)
	if fx != null:
		fx.clear_decals()
	var ex =  ExplosionFX.of(self)
	if ex != null:
		ex.clear_scorches()


func clear_level(key: String) -> void :
	if Net.is_client():
		return
	match key:
		"clear_items":
			_clear_items()
		"clear_dolls":
			_clear_dolls()
		"clear_traces":
			clear_traces_local()
			if Net.is_host():
				NetHistory.forget_decals()
				var w =  NetWriter.new(Net.Msg.LEVEL_CLEAR)
				w.u8(RoomRules.LEVEL_CLEARS.find(key))
				Net.send_all(w.bytes(), true)


func request_clear(key: String) -> void :
	if not RoomRules.level_mine(key):
		player._show_hint("无权限")
		return
	if Net.is_client():
		NetPlayers.send_clear(key)
		return
	clear_level(key)


func set_cheat(key: String, on: bool) -> void :
	Cheats.set_wish(key, on)
	apply_level()


func apply_level() -> void :
	Cheats.load_wish()
	if Net.is_client():
		NetPlayers.send_wish()
	elif Net.is_host():
		if _net_players != null:
			_net_players.apply_kits()
	else:
		var bits =  Cheats.effective(1, Cheats.wish)
		player.set_level(bits)
		player.rearm(Cheats.with_tool(Loadout.weapon_slots(), bits & Cheats.TOOL != 0))


func _spawn_map_npcs() -> void :
	if Net.is_client() or _dolls == null or Match.active():
		return
	for e in _map_npcs:
		var id =  str(e.id)
		var xf: Transform3D = e.xf
		var doll =  SpawnCatalog.make_doll(id)
		_dolls.add_child(doll, true)
		doll.global_position = xf.origin
		doll.rotation.y = xf.basis.get_euler().y
		if doll is Npc:
			(doll as Npc).yaw = doll.rotation.y
		if Net.is_host() and _net_dolls != null:
			_net_dolls.register(doll)


func _remember_world() -> void :
	_world_rest.clear()
	for e in Net.entities.values():
		var ent =  e as NetEntity
		if ent.spawn_kind >= 0 or not (ent.node is RigidBody3D):
			continue
		var body =  ent.node as RigidBody3D
		var rec =  {"node": body, "kind": (body as MapProp).kind if body is MapProp else "", 
			"xf": body.global_transform}
		if body is MapBreakable:
			rec["breakable"] = (body as MapBreakable).spec
		elif body is DroppedWeapon:
			rec["weapon"] = (body as DroppedWeapon).weapon_id
			rec["mods"] = (body as DroppedWeapon).mods
		elif body is Vehicle:
			rec["vehicle"] = SpawnCatalog.vehicle_id((body as Vehicle).vid)
			rec["paint"] = (body as Vehicle).paint
		_world_rest.append(rec)


func _restore_world() -> void :
	var holder =  get_node_or_null("Restored") as Node3D
	var back =  0
	for rec in _world_rest:
		var node = rec.node
		var xf: Transform3D = rec.xf
		if is_instance_valid(node) and (node as Node).is_inside_tree() and not (node as Node).is_queued_for_deletion():
			if node is MapProp:
				(node as MapProp).restore(xf)
			elif node is MapBreakable:
				(node as MapBreakable).restore(xf)
			elif node is Door:
				(node as Door).restore(xf)
			elif node is MapGlass:
				(node as MapGlass).restore()
			else:
				var rb =  node as RigidBody3D
				rb.linear_velocity = Vector3.ZERO
				rb.angular_velocity = Vector3.ZERO
				rb.global_transform = xf
			continue
		var kind =  str(rec.kind)
		var prop: RigidBody3D = null
		if kind != "":
			prop = MapProp.create(kind)
		elif str(rec.get("weapon", "")) != "":
			var wid =  str(rec.weapon)
			prop = DroppedWeapon.build(wid, DroppedWeapon.full_ammo(wid), str(rec.get("mods", "")))
		elif str(rec.get("vehicle", "")) != "":
			prop = SpawnCatalog.make_vehicle(str(rec.vehicle))
			(prop as Vehicle).paint = rec.get("paint", Color(0, 0, 0, 0))
		elif rec.get("breakable") is Dictionary:
			var spec: Dictionary = rec.breakable
			var map_assets: Dictionary = _map.get("assets") if _map.get("assets") is Dictionary else {}
			prop = MapBreakable.build(spec.get("obj", {}), spec.get("xf", xf), map_assets)
		if prop == null:
			continue
		if holder == null:
			holder = Node3D.new()
			holder.name = "Restored"
			add_child(holder)
		holder.add_child(prop, true)
		prop.global_transform = xf
		rec.node = prop
		if prop is MapBreakable:
			NetItems.breakable_spawned(prop as MapBreakable)
		elif prop is DroppedWeapon:
			NetItems.weapon_dropped(prop as DroppedWeapon)
		elif prop is Vehicle:
			NetItems.spawned(prop, str(rec.vehicle), xf.origin)
		else:
			NetItems.spawned(prop, kind, xf.origin)
		back += 1
	_spawn_map_npcs()
	if back > 0:
		print("wipe: %d map props brought back" % back)


func _force_unshaded() -> void :
	var n =  0
	var stack: Array[Node] = [self]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi =  node as MeshInstance3D
			var src =  mi.material_override
			if src == null and mi.mesh != null and mi.mesh is PrimitiveMesh:
				src = (mi.mesh as PrimitiveMesh).material
			var flat =  StandardMaterial3D.new()
			flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flat.vertex_color_use_as_albedo = true
			flat.vertex_color_is_srgb = true
			flat.albedo_color = (src as StandardMaterial3D).albedo_color if src is StandardMaterial3D else Color.WHITE
			mi.material_override = flat
			n += 1
		for c in node.get_children():
			stack.append(c)
	print("  unshaded        : forced on %d meshes" % n)





func _maybe_screenshot() -> void :
	var path =  ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--screenshot":
			path = "user://screenshot.png"
		elif arg.begins_with("--screenshot="):
			path = arg.substr("--screenshot=".length())
	if path.is_empty():
		return





	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw

	var img =  get_viewport().get_texture().get_image()
	var err =  img.save_png(path)
	if err == OK:
		print("  screenshot      : %s (%dx%d)" % [
			ProjectSettings.globalize_path(path), img.get_width(), img.get_height()])
	else:
		push_error("screenshot failed: %d" % err)
	get_tree().quit(0 if err == OK else 1)





func _maybe_benchmark() -> void :
	var seconds =  0
	for arg in OS.get_cmdline_user_args():
		if arg == "--benchmark":
			seconds = 10
		elif arg.begins_with("--benchmark="):
			seconds = int(arg.substr("--benchmark=".length()))
	if seconds <= 0:
		return

	print("  -- benchmark (%ds) --" % seconds)
	for i in range(seconds):
		await get_tree().create_timer(1.0).timeout
		print("    t=%2ds  fps=%3d  frame=%6.2f ms  physics=%6.2f ms  bodies=%d" % [
			i + 1, 
			Engine.get_frames_per_second(), 
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 
			int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)), 
		])
	get_tree().quit()





func _print_banner() -> void :
	var requested =  str(ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT"))
	var jolt_present =  ProjectSettings.has_setting("physics/jolt_physics_3d/simulation/velocity_steps")
	print_rich("[b]RagdollBox 2[/b] -- player prototype")
	print("  map             : %s (%s)" % [map_entry.get("name", "?"), map_entry.get("id", "?")])
	print("  engine          : Godot %s" % Engine.get_version_info().string)
	print("  physics engine  : %s" % requested)
	print("  jolt module     : %s" % ("present" if jolt_present else "NOT FOUND"))
	print("  physics tick    : %d Hz" % Engine.physics_ticks_per_second)
	print("  renderer        : %s" % ProjectSettings.get_setting(
		"rendering/renderer/rendering_method", "?"))
	if player != null and player.avatar != null:
		print("  avatar parts    : %d" % player.avatar.part_names().size())
		print("  clips           : %s" % str(
			player.avatar.anim.get_animation_list() if player.avatar.anim else []))


func _unhandled_key_input(event: InputEvent) -> void :
	_game_key(event)


func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and not TouchInput.active:
		_game_key(event)


func _game_key(event: InputEvent) -> void :
	if not event.is_pressed() or event.is_echo():
		return
	if Match.active():
		for key in Match.hidden_keys():
			if Keys.matches(event, key):
				get_viewport().set_input_as_handled()
				return
	var k =  event as InputEventKey
	if k != null and k.keycode == KEY_ESCAPE:
		_open_pause()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "chat") and _chat != null:
		_open_chat()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "spawn"):
		_toggle_spawn_menu()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "body"):
		toggle_body_inspector()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "tools"):
		toggle_tools()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "fly") and not _freecam_active_camera():
		player.request_fly()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "inspect") and _freecam_active:
		cycle_freecam_control()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "freecam"):
		_toggle_freecam()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "camera"):
		if player.seat != null:
			player.seat.cycle_view()
		elif player.bodycam != null:
			player.bodycam.cycle()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "slow") and time_controls():
		toggle_slow_motion()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "freeze") and time_controls():
		toggle_freeze()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "respawn"):
		respawn_player()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "knock_down") and not _freecam_active_camera():
		knock_down_player()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "knock_out"):
		knock_out_player()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "carry") and not _freecam_active_camera():
		player.press_carry()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "clear"):
		clear_blood()
		get_viewport().set_input_as_handled()
	elif Keys.matches(event, "headlamp") and player.seat == null and HeadLamp.worn(player.ragdoll):
		HeadLamp.toggle(player)
		get_viewport().set_input_as_handled()






func _notification(what: int) -> void :
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		_apply_time()
		return
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or _pause == null or _pause.is_open():
		return
	if _notice != null and _notice.blocking():
		return
	if BoardEditor.live() or GunsmithScreen.live():
		return
	if _chat != null and _chat.is_open():
		_chat.close()
	elif _spawn_menu.is_open():
		_spawn_menu.close()
	elif _body_inspector.is_open():
		_body_inspector.close()
	elif _touch != null and _touch.back():
		pass
	else:
		_open_pause()








func time_controls() -> bool:
	return GameSettings.slow_motion and not Net.active()


func slow_gear() -> int:
	return _slow_gear


func slow_scale() -> float:
	return float(SLOW_GEARS[_slow_gear])


func is_frozen() -> bool:
	return _frozen


func toggle_slow_motion() -> void :
	_slow_gear = (_slow_gear + 1) % SLOW_GEARS.size()
	_apply_time()


func toggle_freeze() -> void :
	set_frozen( not _frozen)


func set_frozen(on: bool) -> void :
	if on and ( not time_controls() or not is_inside_tree() or get_tree().paused):
		return
	if on == _frozen:
		return
	_frozen = on
	_cam.process_mode = Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_INHERIT
	if on:
		_time_freeze.begin()
	else:
		_time_freeze.end()
	if not _pause.is_open():
		get_tree().paused = on
	_apply_time()


func _apply_time() -> void :
	if not time_controls():
		_slow_gear = 0
		if _frozen and is_inside_tree():
			set_frozen(false)
			return
	var s =  slow_scale() if is_inside_tree() and not get_tree().paused else 1.0
	Engine.time_scale = s
	AudioServer.playback_speed_scale = s


func knock_down_player() -> void :
	if not player.is_down():
		player.knock_down()


func knock_out_player() -> void :
	if not player.is_down():
		player.knock_out()


func clear_blood() -> void :
	if not RoomRules.mine("clear"):
		player._show_hint("无权限")
		return
	if Net.active():
		NetHistory.request_clear()
		return
	_blood.clear_all()



func respawn_player() -> void :
	if Net.is_client() or Match.active():
		return
	if _possess != null:
		_possess.end()
	_death.clear()
	player.revive(_next_spawn(), player.yaw)


func _next_spawn() -> Vector3:
	var at =  spawn_point(0, _turn, player)
	_turn += 1
	return at


func spawn_point(slot: int, turn: int, who: Player) -> Vector3:
	var at =  _base_spawn_point(slot, turn, who)
	if not ModScripts.wants("spawn_point") or who == null:
		return at
	var feet =  at - Vector3.UP * (Player.FOOT_DROP + 0.01)
	var to =  ModScripts.spawn_point(who, feet)
	return at if to == feet else to + Vector3.UP * (Player.FOOT_DROP + 0.01)


func _base_spawn_point(slot: int, turn: int, who: Player) -> Vector3:
	if MatchHost.current != null and is_instance_valid(MatchHost.current):

		return MatchHost.current.spawn_for(who)
	var pads =  PropSpawnPad.pads(get_tree())
	if not pads.is_empty():
		var pad: PropSpawnPad = pads[randi() % pads.size()]
		var lift =  Vector3.UP * (Player.FOOT_DROP + 0.01)
		for k in SPAWN_TRIES:
			var at =  pad.spot(k) + lift
			if not _spawn_taken(at, who):
				return at
		return pad.top() + lift
	var n =  _spawns.size()
	var base: Vector3 = _spawns[randi() % n] if _spawn_random else _spawns[posmod(slot + turn, n)]
	for k in SPAWN_TRIES:
		var at =  base
		if k > 0:
			var a =  float(k) * 2.399963
			at += Vector3(cos(a), 0.0, sin(a)) * SPAWN_RING * sqrt(float(k))
			at = _on_floor(at)
		if not _spawn_taken(at, who):
			return at
	return base


func _on_floor(at: Vector3) -> Vector3:
	if not is_inside_tree():
		return at
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 20.0, 1)
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at.y = (hit.position as Vector3).y + Player.FOOT_DROP + 0.01
	return at


func _spawn_taken(at: Vector3, who: Player) -> bool:
	var others: Array = []
	if not Net.dedicated:
		others.append(player)
	if _net_players != null:
		for id in _net_players._remote:
			others.append(_net_players._remote[id].get("player"))
	for p in others:
		if p == who or not is_instance_valid(p) or (p as Player).is_dead():
			continue
		var d: Vector3 = (p as Player).global_position - at
		if Vector2(d.x, d.z).length() < SPAWN_CLEAR and absf(d.y) < 2.0:
			return true
	return false






func _on_touch_button(id: StringName, pressed: bool) -> void :
	if Match.active() and (MATCH_TOUCH.has(id) or (Match.fps() and id == &"knock_down")):
		return
	if _possess != null and _possess.touch_button(id, pressed):
		return
	if ModScripts.press_action("freeze" if id == &"time_stop" else String(id), player, pressed):
		if id == &"fire":
			TouchInput.fire = false
			player.set_trigger(false)
		return
	match id:
		&"fire":
			TouchInput.fire = pressed
			player.set_trigger(pressed and player.input_enabled)
		&"ads":
			TouchInput.aim = pressed
			player.set_ads(pressed and player.input_enabled)
		&"reload":
			if not player.input_enabled:
				pass
			elif player.weapon is FPToolGun:
				if pressed:
					_wheel.open(true)
				else:
					_wheel.close(true)
			elif player.weapon != null and not player.is_down():
				player.reload_weapon()
		&"pause":
			_open_pause()
		&"doll":
			_spawn_doll()
		&"knock_down":
			if player.is_down():
				player.request_getup()
			else:
				knock_down_player()
		&"knock_out":
			knock_out_player()
		&"carry":
			if pressed:
				player.press_carry()
		&"clear_blood":
			clear_blood()
		&"respawn":
			respawn_player()
		&"spawn_menu", &"spawn":
			_toggle_spawn_menu()
		&"body":
			toggle_body_inspector()
		&"fly":
			player.request_fly()
		&"room":
			_open_pause()
			_pause.open_room()
		&"chat":
			_open_chat()
		&"freecam":
			if pressed != _freecam_active:
				_toggle_freecam()
		&"freecam_switch":
			if _freecam_active:
				_freecam_control = (FreecamControl.CAMERA if _freecam_control != FreecamControl.CAMERA
					else FreecamControl.PLAYER)
				_apply_freecam_control()
		&"real_fp":
			player.real_fp = not pressed
			player.refresh_fp_hidden()
		&"debug_hud":
			_hud.visible = not _hud.visible
		&"see_through":
			_see.set_on(pressed)
		&"bodycam":
			if player.seat != null:
				player.seat.cycle_view()
			elif player.bodycam != null:
				player.bodycam.cycle()
		&"dance":
			if pressed:
				_dance_wheel.open(true)
			else:
				_dance_wheel.release_touch()
		&"headlamp":
			if pressed:
				HeadLamp.toggle(player)
		&"gadget":
			if pressed:
				player.toggle_gadget()
		&"zoom":
			if pressed:
				player.cycle_zoom()
		&"magnifier":
			if pressed:
				player.flip_magnifier()
		&"lights":
			if player.seat != null and player.seat.driver() and player.seat.alive():
				TouchInput.lights_tap = true
		&"possess":
			if _possess != null:
				_possess.touch_begin()
		&"drop":
			if not player.throw_carried():
				player.drop_weapon()
		&"inspect":
			player.inspect_weapon()
		&"shove":
			if pressed:
				player.try_shove()
		&"choke":
			if pressed:
				player.try_choke()
		&"slow":
			if time_controls():
				toggle_slow_motion()
		&"time_stop":
			if time_controls():
				toggle_freeze()
		&"drag_far", &"drag_near":
			if _freecam_active_camera():
				if pressed:
					_cam.speed = clampf(_cam.speed * (1.15 if id == &"drag_far" else 1.0 / 1.15), FreeCam.SPEED_MIN, FreeCam.SPEED_MAX)
				return
			var tool =  player.weapon as FPToolGun
			if tool != null and tool.mode == FPToolGun.DRAG and tool.trigger:
				tool.scroll(1 if id == &"drag_far" else -1)


func _on_touch_slot(slot: int) -> void :
	if _possess != null and _possess.touch_slot(slot):
		return
	player.select_weapon(slot)





func _spawn_doll() -> void :
	if not RoomRules.mine("doll"):
		player._show_hint("无权限")
		return
	if Net.is_client():
		if RoomRules.place_wait(player.peer) > 0.0:
			player._show_hint(RoomRules.place_hint(player.peer), HintIcon.Icon.WAIT)
			return
		if is_instance_valid(_net_dolls):
			RoomRules.take_place(player.peer)
			_net_dolls.request()
		return
	var doll =  spawn_doll_for(player)
	if Net.is_host() and is_instance_valid(_net_dolls):
		_net_dolls.register(doll)


func spawn_doll_for(p: Player) -> TrainingDummy:
	if not ModScripts.can_spawn(SpawnCatalog.DOLL, Bodies.feet(p), p):
		return null
	var fwd =  Vector3( - sin(p.yaw), 0.0, - cos(p.yaw))
	var feet =  p.global_position + Vector3.DOWN * Player.FOOT_DROP
	var space =  get_world_3d().direct_space_state
	var ahead =  DOLL_AHEAD
	var chest =  feet + Vector3.UP
	var q =  PhysicsRayQueryParameters3D.create(chest, chest + fwd * (DOLL_AHEAD + DOLL_WALL_CLEARANCE))
	q.exclude = p.self_rids()
	var hit =  space.intersect_ray(q)
	if not hit.is_empty():
		ahead = chest.distance_to(hit.position) - DOLL_WALL_CLEARANCE
		if ahead < Player.RADIUS + DOLL_WALL_CLEARANCE:
			return null
	var spot =  feet + fwd * ahead
	q = PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 1.5, spot + Vector3.DOWN * 3.0)
	q.exclude = p.self_rids()
	hit = space.intersect_ray(q)
	if hit.is_empty():
		return null
	var doll =  TrainingDummy.new()
	doll.name = "Doll"
	_dolls.add_child(doll, true)
	doll.global_position = hit.position

	doll.rotation.y = atan2( - fwd.x, - fwd.z) + PI
	if ModScripts.wants("spawn"):
		ModScripts.spawned(doll, "doll", p)
	return doll



func _freecam_active_camera() -> bool:
	return _freecam_active and _freecam_control != FreecamControl.PLAYER





func _on_notice_agreed() -> void :
	get_tree().paused = false
	if _touch != null:
		_touch.set_shown(true)
	if not _freecam_active or _freecam_control == FreecamControl.PLAYER:
		player.set_mouse_captured(true)


func _on_notice_declined() -> void :
	get_tree().paused = false
	get_tree().change_scene_to_file(PauseMenu.MENU_SCENE)


func _on_spawn_picked(_id: String) -> void :
	player.select_tool_gun()
	var tool =  player.tool_gun()
	if tool != null:
		tool.set_mode(FPToolGun.SPAWN)


func _on_weapon_picked(id: String) -> void :
	if not SpawnCatalog.is_weapon(id) or player.zombie:
		return
	if not RoomRules.mine("spawn") or (Net.is_client() and RoomRules.kit_fixed(Net.local_id())):
		player._show_hint("无权限")
		return
	var held =  player.weapon
	Loadout.carry(id)
	Loadout.save()
	if Net.is_client():
		if player.kit_index(id) >= 0:
			player.draw_kit(id, held)
			return
		player.kit_draw = id
		NetPlayers.send_loadout(id)
		return
	if Net.is_host() and _net_players != null:
		_net_players.refit(1, id)
	else:
		var want =  Cheats.with_tool(Loadout.weapon_slots(), Cheats.effective(1, Cheats.wish) & Cheats.TOOL != 0)
		player.rearm(want, player.kit_dropped(id))
	player.draw_kit(id, held)


func _on_armor_worn(id: String, on: bool) -> void :
	if not ArmorKit.has(id) or player.zombie:
		return
	if not RoomRules.mine("spawn"):
		player._show_hint("无权限")
		return
	Loadout.set_armor(id, on)
	Loadout.save()
	if Net.is_client():
		NetArmor.send_slot(id, on)
	else:
		player.armor_slot(id, on)


func _toggle_spawn_menu() -> void :
	if _spawn_menu.is_open():
		_spawn_menu.close()
		return
	if (_notice != null and _notice.blocking()) or get_tree().paused:
		return
	_body_inspector.close()
	player.set_mouse_captured(false)
	if _touch != null:
		_touch.set_shown(false)
	_spawn_menu.open()


func toggle_body_inspector() -> void :
	if _body_inspector.is_open():
		_body_inspector.close()
		return
	if (_notice != null and _notice.blocking()) or get_tree().paused:
		return
	if _spawn_menu.is_open():
		_spawn_menu.close()
	player.set_mouse_captured(false)
	if _touch != null:
		_touch.set_shown(false)
	_body_inspector.open()


func toggle_tools() -> void :
	if _touch != null:
		_touch.toggle_panel()
		return
	if _tool_panel == null:
		return
	if _tool_panel.is_open():
		_tool_panel.close()
		return
	if (_notice != null and _notice.blocking()) or _pause.is_open():
		return
	if _chat != null and _chat.is_open():
		return
	if _spawn_menu.is_open():
		_spawn_menu.close()
	_body_inspector.close()
	player.set_mouse_captured(false)
	_tool_panel.open(tool_states())


func tools_open() -> bool:
	return (_tool_panel != null and _tool_panel.is_open()) or (_touch != null and _touch.panel_open())


func tool_states() -> Dictionary:
	return {&"freecam": _freecam_active, &"real_fp": not player.real_fp, &"debug_hud": _hud.visible, 
		&"see_through": _see != null and _see.on}


func _on_tool_panel_closed() -> void :
	if _spawn_menu.is_open() or _body_inspector.is_open() or _pause.is_open() or (_chat != null and _chat.is_open()):
		return
	_on_menu_closed()


func _on_menu_closed() -> void :
	if _touch != null:
		_touch.set_shown(true)
	if not _freecam_active or _freecam_control == FreecamControl.PLAYER:
		player.set_mouse_captured(true)


func _open_chat() -> void :
	if _chat == null or _chat.is_open() or _pause.is_open():
		return
	if _notice != null and _notice.blocking():
		return
	if not RoomRules.mine("chat"):
		player._show_hint("无权限")
		return
	if _spawn_menu.is_open():
		_spawn_menu.close()
	_body_inspector.close()
	if _freecam_active:
		_cam.release()
		_cam.input_enabled = false
	player.set_mouse_captured(false)
	if _touch != null:
		_touch.set_shown(false)
	_chat.open()
	Gamepad.typing()


func open_board(board: PropBoard, manage: bool, roster: Dictionary) -> void :
	if player == null or board == null or not is_instance_valid(board) or BoardEditor.live():
		return
	if _pause.is_open() or (_notice != null and _notice.blocking()):
		return
	if _chat != null and _chat.is_open():
		_chat.close()
	if _spawn_menu.is_open():
		_spawn_menu.close()
	_body_inspector.close()
	if _freecam_active:
		_cam.release()
		_cam.input_enabled = false
	player.set_mouse_captured(false)
	if _touch != null:
		_touch.set_shown(false)
	var layer =  CanvasLayer.new()
	layer.name = "BoardEditor"
	layer.layer = 110
	add_child(layer)
	var ed =  BoardEditor.new(board, manage, roster)
	ed.closed.connect(_on_board_closed.bind(layer))
	layer.add_child(ed)


func open_gunsmith(bench: PropGunBench) -> void :
	if player == null or bench == null or not is_instance_valid(bench) or BoardEditor.live() or GunsmithScreen.live():
		return
	if _pause.is_open() or (_notice != null and _notice.blocking()):
		return
	var why =  NetGunsmith.block(player)
	if why != "":
		player._show_hint(why)
		return
	if _chat != null and _chat.is_open():
		_chat.close()
	if _spawn_menu.is_open():
		_spawn_menu.close()
	_body_inspector.close()
	if _freecam_active:
		_cam.release()
		_cam.input_enabled = false
	player.press_weapon(0, false)
	player.press_weapon(1, false)
	player.set_mouse_captured(false)
	if _touch != null:
		_touch.set_shown(false)
	var layer =  CanvasLayer.new()
	layer.name = "GunsmithScreen"
	layer.layer = 110
	add_child(layer)
	var screen =  GunsmithScreen.new(player, bench)
	screen.closed.connect(_on_board_closed.bind(layer))
	layer.add_child(screen)


func _on_board_closed(layer: CanvasLayer) -> void :
	if is_instance_valid(layer):
		layer.queue_free()
	_on_chat_closed()


func _on_chat_closed() -> void :
	if _freecam_active:
		_apply_freecam_control()
	if _pause.is_open():
		return
	_on_menu_closed()


func _open_pause() -> void :

	if _notice != null and _notice.blocking():
		return
	if _spawn_menu.is_open():
		_spawn_menu.close()
	_body_inspector.close()
	if _chat != null and _chat.is_open():
		_chat.close()
	player.set_mouse_captured(false)
	if _touch != null:
		_touch.set_shown(false)
	get_tree().paused = not Net.active()
	_pause.open()


func _resume() -> void :
	_pause.close()
	get_tree().paused = _frozen
	if _touch != null:
		_touch.set_shown(true)

	if not _freecam_active or _freecam_control == FreecamControl.PLAYER:
		player.set_mouse_captured(true)


func _edit_touch_layout() -> void :
	_resume()
	if _touch != null:
		_touch.begin_layout()




func _toggle_freecam() -> void :
	if not _freecam_active and not RoomRules.mine("freecam"):
		player._show_hint("无权限")
		return
	_freecam_active = not _freecam_active
	_freecam_control = FreecamControl.CAMERA if _freecam_active and (_touch != null or Gamepad.active) else FreecamControl.BOTH
	_apply_freecam_control()
	if not _freecam_active and (_touch != null or Gamepad.active):
		_cam.release()
		player.set_mouse_captured(true)
	_cam.current = _freecam_active
	player.camera.current = not _freecam_active
	player.refresh_fp_hidden()
	if _freecam_active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_cam.global_position = player.global_position + Vector3(1.9, 0.7, 2.3)
		_cam.look_at_point(player.global_position)


func pad_freecam() -> bool:
	return _freecam_active and _cam != null and _cam.current and _cam.input_enabled and not _pause.is_open()


func cycle_freecam_control() -> void :
	_freecam_control = (FreecamControl.CAMERA if _freecam_control != FreecamControl.CAMERA
		else FreecamControl.PLAYER)
	_apply_freecam_control()


func _apply_freecam_control() -> void :
	match _freecam_control:
		FreecamControl.BOTH:
			player.input_enabled = true
			_cam.input_enabled = true
		FreecamControl.CAMERA:
			player.input_enabled = false
			player.set_mouse_captured(false)
			_cam.input_enabled = true
		FreecamControl.PLAYER:
			_cam.release()
			_cam.input_enabled = false
			player.input_enabled = true
			player.set_mouse_captured(true)
	if _touch != null:
		_touch.release_all()
		_touch.freecam = TouchControls.FREECAM_OFF if not _freecam_active else (
			TouchControls.FREECAM_PLAYER if _freecam_control == FreecamControl.PLAYER
			else TouchControls.FREECAM_CAMERA)
	_hud.status = "" if not _freecam_active else ("freecam: " + {
		FreecamControl.BOTH: "camera + player (I: lock player)", 
		FreecamControl.CAMERA: "PLAYER LOCKED, flying the camera (I: lock camera)", 
		FreecamControl.PLAYER: "CAMERA LOCKED, driving the player (I: lock player)", 
	}[_freecam_control])


func _on_rules_changed() -> void :
	if _freecam_active and not RoomRules.mine("freecam"):
		_toggle_freecam()


func _exit_tree() -> void :
	ModScripts.stop()
	_slow_gear = 0
	_frozen = false
	_apply_time()
	NetStats.set_where("menu")
	if Net.events.ended.is_connected(_on_net_ended):
		Net.events.ended.disconnect(_on_net_ended)
	if Net.events.rules_changed.is_connected(_on_rules_changed):
		Net.events.rules_changed.disconnect(_on_rules_changed)
	Net.leave("")
	WeaponDef.trim()


func _park_host_player() -> void :
	player.global_position = Vector3(0.0, -5000.0, 0.0)
	player.collision_layer = 0
	player.collision_mask = 0
	for b in player.ragdoll.bodies.values():
		(b as CollisionObject3D).collision_layer = 0
		(b as CollisionObject3D).collision_mask = 0
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED


func match_void_y() -> float:
	return _void_y


func match_place(at: Vector3, face_yaw: float) -> void :
	if _possess != null:
		_possess.end()
	_death.clear()
	player.revive(at, face_yaw)


func match_floor(at: Vector3) -> Vector3:
	var on =  _on_floor(at)
	if on.y == at.y:
		on.y += Player.FOOT_DROP + 0.05
	return on


func match_add_doll(doll: TrainingDummy, at: Vector3, face_yaw: float) -> int:
	if _dolls == null:
		return 0
	_dolls.add_child(doll, true)
	doll.global_position = at
	doll.rotation.y = face_yaw
	if doll is Npc:
		(doll as Npc).yaw = face_yaw
	if _net_dolls != null:
		return _net_dolls.register(doll)
	return 0


func match_free_doll(doll: TrainingDummy) -> void :
	if is_instance_valid(doll) and not doll.is_queued_for_deletion():
		_free_doll(doll, _holders())


func match_wipe() -> void :
	wipe_world()
	clear_traces_local()
	if Net.is_host():
		NetHistory.forget_decals()
		var w =  NetWriter.new(Net.Msg.LEVEL_CLEAR)
		w.u8(RoomRules.LEVEL_CLEARS.find("clear_traces"))
		Net.send_all(w.bytes(), true)


func net_revived() -> void :
	_death.clear()
	if player.zombie:
		return
	player.revive(player.global_position, player.yaw)


func _on_net_ended(reason: String) -> void :
	if reason != "":
		push_warning("Main: %s" % reason)
	get_tree().paused = false
	LoadingScreen.to_scene(get_tree(), PauseMenu.MENU_SCENE)
