










extends Node3D

const GAME_SCENE =  "res://scenes/main.tscn"




const UI_SCENE =  "res://scenes/ui/main_menu_ui.tscn"
const ART =  "res://resources/ui/menu/"

const NEWS =  "欢迎游玩RDB2，作者：bilibili@小金和小小\nDemo版本"

const SLAB_TOP =  434.0
const SLAB_SLOPE =  0.16
const SLAB_STRIPE =  93.0
const LOGO_POS =  Vector2(34.0, 66.0)
const LOGO_H =  86.0
const NAV =  [["Start", "开始游戏", "play.png"], ["Custom", "个性化", "look.svg"], ["Weapons", "武器", "weapons.svg"], 
	["Online", "联机", "online.svg"], ["Workshop", "创意工坊", "workshop.svg"]]
const CORNER =  [["Achievements", "成就", "trophy.svg"], ["News", "公告", "news.svg"], ["Mods", "模组", "mods.svg"], ["Info", "系统信息", "info.svg"], 
	["Settings", "设置", "gear.png"], ["Quit", "退出游戏", "quit.svg"]]
const CORNER_SIZE =  Vector2(70.0, 52.0)
const CORNER_GAP =  12
const SOCIAL =  [["Discord", "Discord 服务器", "discord.png"], ["Links", "社区", "links.svg"]]
const SOCIAL_POS =  Vector2(106.0, 772.0)
const SOCIAL_SIZE =  Vector2(62.0, 48.0)
const SOCIAL_GAP =  26
const SOCIAL_TINT =  Color8(188, 188, 188)
const EDGE =  36.0
const DOT_AT =  Vector2(-7.0, 5.0)
const DOT_R =  6.5
const DOT_RIM =  2.0
const DOT_RED =  Color(0.9, 0.13, 0.12)

const OVER =  32.0
const UNDER =  6.0
const RISE =  0.62
const NAV_RISE =  0.42
const SETTLE =  0.62
const REBOUND =  0.22
const TITLE_DELAY =  0.05
const TITLE_DROP =  170.0
const NAV_DELAY =  0.3
const NAV_STAGGER =  0.075
const STRIPE_DELAY =  0.9
const STRIPE_OVER =  1.3
const CORNER_DELAY =  0.8
const FOOT_DELAY =  1.0
const RETURN_SPEED =  0.6
const FRAME_X =  0.3

const STAGE =  Vector3(0.0, 0.0, 12.0)

var _cam: Camera3D
var _drive: MenuDrive
var _room: MenuRoom
var _posing =  false
var _front: Control
var _settings: SettingsPanel
var _weapons: WeaponsPanel
var _maps: MapSelect
var _online: OnlinePanel
var _workshop: WorkshopPage
var _workshop_from_maps =  false
var _look: LookPanel
var _dances: DancePanel
var _style: StylePage
var _custom: Array = []
var _custom_tab =  0
var _self_check: SelfCheck
var _news: NewsPage
var _news_dot: Control
var _links: LinksPage
var _achievements: AchievementsPage
var _mods: ModsPage
var _fps: FpsMenu
var _alert: FpsAlert
var _fps_return =  false
var _root: Control
var _avatar: PlayerAvatar
var _start: Button
var _first_run: FirstRun
var _intro_tw: Tween
var _base =  {}
var _shift =  {}


func _ready() -> void :
	ErrorLog.install()
	CompatGuard.setup(get_tree())
	Lang.setup()
	GameSettings.load_from_disk()
	Mods.ensure_loaded()
	Mods.end_session()
	Loadout.load_from_disk()
	Audio.apply()
	UISound.install(get_tree())
	TouchScroll.install(get_tree())
	Gamepad.install(get_tree())
	GameSettings.apply_physics()
	if BlastTest.wanted():
		BlastTest.begin(get_tree())
	if FlowTest.wanted():
		FlowTest.begin(get_tree())
	if FaceTest.wanted():
		FaceTest.begin(get_tree())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--carry="):
			Loadout.carry(a.substr(8))
	if not OS.get_cmdline_user_args().is_empty() and Ads.cli_allowed():
		if Net.parse_args(OS.get_cmdline_user_args()) == "join":
			Net.events.welcomed.connect(_on_net_welcomed, CONNECT_ONE_SHOT)
			Net.events.ended.connect( func(why: String) -> void : push_error("MainMenu: " + why), CONNECT_ONE_SHOT)
			Net.join()
			return
		get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
		return

	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	BodyShaderCheck.run(get_tree())
	FloatFilterCheck.run(get_tree())
	_build_backdrop()
	Graphics.apply(get_tree(), self)
	_build_ui()


func _build_backdrop() -> void :
	WorldBuilder.build_lighting(self)
	_drive = MenuDrive.new()
	_drive.name = "Drive"
	add_child(_drive)
	_room = MenuRoom.new()
	_room.name = "Room"
	_room.position = STAGE
	add_child(_room)
	_room.show_room(false)

	var avatar =  PlayerAvatar.new()
	avatar.name = "Avatar"
	avatar.appearance = Appearance.current()
	add_child(avatar)
	_avatar = avatar
	avatar.position = _room.stand_point()
	if avatar.anim != null and avatar.anim.has_animation("stand"):
		avatar.anim.play("stand")
	avatar.visible = false

	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_cam.current = true
	_drive.place(_cam, FRAME_X)






static func build_front_ui() -> Control:
	var ui =  Control.new()
	ui.name = "MainMenuUI"
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var front =  Control.new()
	front.name = "Front"
	front.set_anchors_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(front)

	var slab =  MenuSlab.new()
	slab.name = "Slab"
	slab.top_width = SLAB_TOP
	slab.slope = SLAB_SLOPE
	slab.stripe = SLAB_STRIPE
	slab.anchor_bottom = 1.0
	slab.offset_right = SLAB_TOP + SLAB_STRIPE + 40.0
	slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(slab)

	var logo_tex =  load(ART + "logo.png") as Texture2D
	var logo_w =  LOGO_H * logo_tex.get_width() / float(logo_tex.get_height())
	var title =  Control.new()
	title.name = "Title"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(title, Rect2(LOGO_POS, Vector2(logo_w, LOGO_H)))
	front.add_child(title)
	var logo =  TextureRect.new()
	logo.name = "Logo"
	logo.texture = logo_tex
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(logo, Rect2(Vector2.ZERO, Vector2(logo_w, LOGO_H)))
	title.add_child(logo)

	var nav =  Control.new()
	nav.name = "Nav"
	nav.set_anchors_preset(Control.PRESET_FULL_RECT)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(nav)
	for i in NAV.size():
		var row: Array = NAV[i]
		var b =  SlantButton.make(str(row[0]), str(row[1]), str(row[2]), MenuSlab.NAV_SIZE, true)
		_put(b, MenuSlab.nav_rect(i))
		nav.add_child(b)

	var social =  HBoxContainer.new()
	social.name = "Socials"
	social.add_theme_constant_override("separation", SOCIAL_GAP)
	_put(social, Rect2(SOCIAL_POS, Vector2(SOCIAL_SIZE.x * SOCIAL.size() + SOCIAL_GAP * (SOCIAL.size() - 1), 
		SOCIAL_SIZE.y)))
	front.add_child(social)
	for row: Array in SOCIAL:
		var t =  TextureButton.new()
		t.name = str(row[0])
		t.texture_normal = load(ART + str(row[2])) as Texture2D
		t.ignore_texture_size = true
		t.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = SOCIAL_SIZE
		t.self_modulate = SOCIAL_TINT
		t.tooltip_text = str(row[1])
		t.focus_mode = Control.FOCUS_ALL
		social.add_child(t)

	var corner =  HBoxContainer.new()
	corner.name = "Corner"
	corner.add_theme_constant_override("separation", CORNER_GAP)
	var corner_w =  CORNER_SIZE.x * CORNER.size() + CORNER_GAP * (CORNER.size() - 1)
	corner.anchor_left = 1.0
	corner.anchor_right = 1.0
	corner.offset_left = - EDGE - corner_w
	corner.offset_right = - EDGE
	corner.offset_top = EDGE - 4.0
	corner.offset_bottom = EDGE - 4.0 + CORNER_SIZE.y
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	front.add_child(corner)
	for row: Array in CORNER:
		var b =  SlantButton.make(str(row[0]), str(row[1]), str(row[2]), CORNER_SIZE, false)
		b.grow_from_left = false
		corner.add_child(b)

	var foot =  VBoxContainer.new()
	foot.name = "Footer"
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 4)
	foot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	foot.offset_right = - EDGE
	foot.offset_bottom = - EDGE + 8.0
	foot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	front.add_child(foot)
	var credit =  _foot_label(NEWS, 15)
	credit.name = "Credit"
	foot.add_child(credit)
	var vrow =  HBoxContainer.new()
	vrow.name = "VersionRow"
	vrow.alignment = BoxContainer.ALIGNMENT_END
	vrow.add_theme_constant_override("separation", 14)
	foot.add_child(vrow)
	var game_ver =  _foot_label("v", 15)
	game_ver.name = "GameVersion"
	game_ver.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	vrow.add_child(game_ver)
	var ver =  _foot_label("Godot %s · Jolt Physics" % Engine.get_version_info().string, 14)
	ver.name = "Version"
	ver.modulate = Color(1, 1, 1, 0.7)
	vrow.add_child(ver)
	return ui


static func _put(c: Control, r: Rect2) -> void :
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


static func _foot_label(text: String, size: int) -> Label:
	var l =  UIStyle.label(text, size, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	return l


func _build_ui() -> void :
	var layer =  CanvasLayer.new()
	layer.name = "UI"
	add_child(layer)

	var root =  Control.new()
	root.name = "Root"
	root.theme = UIStyle.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_root = root

	var ui: Control = null
	if ResourceLoader.exists(UI_SCENE):
		var ps =  load(UI_SCENE) as PackedScene
		if ps != null:
			ui = ps.instantiate() as Control
	if ui == null:
		ui = build_front_ui()



	ui.theme = null
	UIStyle.refont(ui)
	root.add_child(ui)
	_bind(ui)
	_intro(1.0)

	_settings = SettingsPanel.new()
	_settings.closed.connect(_on_page_closed)
	root.add_child(_settings)

	_weapons = WeaponsPanel.new()
	_weapons.closed.connect(_on_page_closed)
	root.add_child(_weapons)

	_maps = MapSelect.new()
	_maps.closed.connect(_on_page_closed)
	_maps.closed.connect( func() -> void : Net.wants_host = false)
	_maps.start.connect(_on_map_start)
	_maps.workshop_requested.connect(_on_workshop_from_maps)
	root.add_child(_maps)

	_workshop = WorkshopPage.new()
	_workshop.closed.connect(_on_workshop_closed)
	_workshop.start.connect(_on_map_start)
	root.add_child(_workshop)

	_look = LookPanel.new()
	_look.setup(_avatar, _cam, STAGE)
	_look.closed.connect(_on_page_closed)
	root.add_child(_look)

	_dances = DancePanel.new()
	_dances.setup(_avatar, _cam, STAGE)
	_dances.closed.connect(_on_page_closed)
	root.add_child(_dances)

	_style = StylePage.new()
	_style.closed.connect(_on_page_closed)
	root.add_child(_style)
	_custom = [_look, _dances, _style]
	for i in _custom.size():
		var page: MenuPage = _custom[i]
		page.page_tabs(_custom, ["外观", "舞蹈", "个性"], i, ["look.svg", "dance.svg", "badge.svg"])
		page.swapped.connect( func(to: MenuPage) -> void : _custom_tab = maxi(_custom.find(to), 0))

	_online = OnlinePanel.new()
	_online.closed.connect(_on_page_closed)
	_online.host_requested.connect(_on_online_host)
	root.add_child(_online)
	Net.events.welcomed.connect(_on_net_welcomed)

	_self_check = SelfCheck.new()
	_self_check.closed.connect(_on_page_closed)
	root.add_child(_self_check)
	_self_check.watch(_avatar)
	_news = NewsPage.new()
	_news.closed.connect(_on_page_closed)
	root.add_child(_news)
	_links = LinksPage.new()
	_links.closed.connect(_on_page_closed)
	root.add_child(_links)
	_achievements = AchievementsPage.new()
	_achievements.closed.connect(_on_page_closed)
	root.add_child(_achievements)
	_build_fps(root)
	_mods = ModsPage.new()
	_mods.closed.connect(_on_page_closed)
	_mods.workshop_wanted.connect( func() -> void :
		_mods.hide()
		_workshop_from_maps = false
		_workshop.set_kind("mod")
		_workshop.open())
	root.add_child(_mods)
	NetNews.events.updated.connect(_maybe_pop_version)
	NetNews.events.updated.connect(_refresh_news_dot)
	NetNews.fetch(self)
	NetStats.start()
	NetProfile.start()
	Ads.start()
	PlayClock.start()
	NetAccount.start()
	Achievements.start()

	if not Lang.chosen():
		var prompt =  LanguagePrompt.new()
		prompt.name = "LanguagePrompt"
		root.add_child(prompt)
		prompt.picked.connect( func(_code: String) -> void : get_tree().reload_current_scene.call_deferred())
		return

	if not GameSettings.onboarded:
		_front.hide()
		_first_run = FirstRun.new()
		_first_run.name = "FirstRun"
		root.add_child(_first_run)
		_first_run.finished.connect(_on_first_run_done)
		return

	if _start != null:
		_start.grab_focus()
	if FpsMenu.resume:
		_open_fps()
	ModMenu.start(self)
	ModSync.check_trust(self, Mods.active(), _warn_strangers)


func _build_fps(root: Control) -> void :
	_alert = FpsAlert.new()
	_alert.name = "FpsAlert"
	_alert.anchor_left = 1.0
	_alert.anchor_right = 1.0
	_alert.offset_left = - EDGE - FpsAlert.SIZE.x + 6.0
	_alert.offset_right = - EDGE + 6.0
	_alert.offset_top = EDGE + CORNER_SIZE.y + 14.0
	_alert.offset_bottom = EDGE + CORNER_SIZE.y + 14.0 + FpsAlert.SIZE.y
	_alert.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_alert.pressed.connect(_open_fps)
	_front.add_child(_alert)
	_fps = FpsMenu.new()
	_fps.name = "FpsMenu"
	_fps.back_wanted.connect(_close_fps)
	_fps.hosted.connect( func(entry: Dictionary) -> void :
		_fps.hide()
		_on_map_start(entry))
	_fps.page_wanted.connect(_fps_page)
	root.add_child(_fps)


func _open_fps() -> void :
	Ads.gate_online(_root, func() -> void :
		_front.hide()
		_fps.open())


func _close_fps() -> void :
	_fps.hide()
	_fps_return = false
	FpsMenu.resume = false
	_on_page_closed()


func _fps_page(page: StringName) -> void :
	_fps_return = true
	_fps.hide()
	if page == &"custom":
		(_custom[_custom_tab] as MenuPage).open()
		return
	var p =  get(page) as MenuPage
	if p != null:
		p.open()


func _warn_strangers() -> void :
	if not is_inside_tree() or _root == null:
		return
	var list =  ModSync.strangers(Mods.active()).filter( func(p: ModPack) -> bool: return not ModSync.acked(p))
	if list.is_empty():
		return
	_root.add_child(ModSync.stranger_dialog(list, func(_kept: bool) -> void : pass))


func _on_first_run_done() -> void :
	_first_run = null
	_front.show()
	_intro(1.0)
	if _start != null:
		_start.grab_focus()
	_maybe_pop_version()







func _bind(ui: Control) -> void :
	_front = ui.get_node_or_null("Front") as Control
	if _front == null:
		_front = ui
	_start = _button(ui, "Start", _on_start)
	_button(ui, "Custom", _on_custom)
	_button(ui, "Weapons", _on_weapons)
	_button(ui, "Online", _on_online)
	_button(ui, "Workshop", _on_workshop)
	_button(ui, "Settings", _on_settings)
	_button(ui, "Quit", func() -> void : get_tree().quit())
	var news_btn =  _button(ui, "News", _open_page.bind("_news"))
	if news_btn != null:
		_news_dot = Control.new()
		_news_dot.name = "NewsDot"
		_news_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_news_dot.anchor_left = 1.0
		_news_dot.anchor_right = 1.0
		_news_dot.draw.connect( func() -> void :
			_news_dot.draw_circle(DOT_AT, DOT_R + DOT_RIM, Color.BLACK, true, -1.0, true)
			_news_dot.draw_circle(DOT_AT, DOT_R, DOT_RED, true, -1.0, true))
		news_btn.add_child(_news_dot)
		_news_dot.visible = NetNews.unread()
	_button(ui, "Mods", _open_page.bind("_mods"))
	_button(ui, "Info", _open_page.bind("_self_check"))
	_button(ui, "Links", _open_page.bind("_links"))
	_button(ui, "Achievements", _open_page.bind("_achievements"))
	_button(ui, "Discord", func() -> void : OS.shell_open(LinksPage.DISCORD))
	for n in ["Discord", "Links"]:
		var t =  ui.find_child(n, true, false) as TextureButton
		if t != null:
			t.mouse_entered.connect(_tint.bind(t, true))
			t.mouse_exited.connect(_tint.bind(t, false))
			t.focus_entered.connect(_tint.bind(t, true))
			t.focus_exited.connect(_tint.bind(t, false))

	var ver =  ui.find_child("Version", true, false) as Label
	if ver != null:
		ver.text = "Godot %s · Jolt Physics" % Engine.get_version_info().string
	var game_ver =  ui.find_child("GameVersion", true, false) as Label
	if game_ver != null:
		game_ver.text = "v" + NetNews.version()
		game_ver.mouse_filter = Control.MOUSE_FILTER_STOP
		game_ver.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		game_ver.gui_input.connect( func(ev: InputEvent) -> void :
			var mb =  ev as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_show_version())


func _tint(t: TextureButton, on: bool) -> void :
	if not on and (t.is_hovered() or t.has_focus()):
		on = true
	t.self_modulate = Color.WHITE if on else SOCIAL_TINT


func _open_page(page: StringName) -> void :
	var p =  get(page) as MenuPage
	if p == null:
		return
	_front.hide()
	p.open()


func _intro(speed: float) -> void :
	if _front == null:
		return
	if _intro_tw != null and _intro_tw.is_valid():
		_intro_tw.kill()
	var t =  create_tween().set_parallel()
	_intro_tw = t
	var slab =  _front.find_child("Slab", true, false) as MenuSlab
	if slab != null:
		_swing(t, slab, - (slab.top_width + 80.0), 0.0, RISE, speed)
		slab.stripe_show = 0.0
		var at =  STRIPE_DELAY * speed
		t.tween_property(slab, "stripe_show", STRIPE_OVER, 0.2 * speed).set_delay(at)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(slab, "stripe_show", 0.97, 0.42 * speed).set_delay(at + 0.2 * speed)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(slab, "stripe_show", 1.0, 0.2 * speed).set_delay(at + 0.62 * speed)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var title =  _front.find_child("Title", true, false) as Control
	if title != null:
		_swing(t, title, - (_offsets(title).z + 40.0), TITLE_DELAY, RISE, speed)
		_set_dy( - TITLE_DROP, title)
		t.tween_method(_set_dy.bind(title), - TITLE_DROP, 0.0, (RISE + SETTLE) * speed)\
		.set_delay(TITLE_DELAY * speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var i =  0
	var nav =  _front.find_child("Nav", true, false) as Control
	if nav != null and not (nav is Container):
		for b in nav.get_children():
			if b is Control and (b as Control).visible:
				_swing(t, b, - (_offsets(b).z + 40.0), NAV_DELAY + NAV_STAGGER * i, NAV_RISE, speed)
				i += 1
	var social =  _front.find_child("Socials", true, false) as Control
	if social != null:
		_swing(t, social, - (_offsets(social).z + 40.0), NAV_DELAY + NAV_STAGGER * i, NAV_RISE, speed)
	var corner =  _front.find_child("Corner", true, false) as Control
	if corner != null:
		_track(corner)
		_set_dy( - (_offsets(corner).w + 20.0), corner)
		corner.modulate.a = 0.0
		t.tween_method(_set_dy.bind(corner), - (_offsets(corner).w + 20.0), 0.0, 0.5 * speed)\
		.set_delay(CORNER_DELAY * speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(corner, "modulate:a", 1.0, 0.3 * speed).set_delay(CORNER_DELAY * speed)
	var foot =  _front.find_child("Footer", true, false) as Control
	if foot != null:
		foot.modulate.a = 0.0
		t.tween_property(foot, "modulate:a", 1.0, 0.4 * speed).set_delay(FOOT_DELAY * speed)


func relayout_nav() -> void :
	var nav =  _front.find_child("Nav", true, false) as Control if _front != null else null
	if nav == null or nav is Container:
		return
	var moving =  {}
	for c in nav.get_children():
		if _shift.has(c):
			moving[c] = _shift[c]
			_shift[c] = Vector2.ZERO
			_place(c)
	MenuSlab.stack(nav)
	for c in nav.get_children():
		if not (c is Control):
			continue
		_base.erase(c)
		if moving.has(c):
			_offsets(c)
			_shift[c] = moving[c]
			_place(c)
		elif c is BaseButton:
			(c as Control).modulate.a = 0.0
			(c as Control).create_tween().tween_property(c, "modulate:a", 1.0, NAV_RISE)


func _swing(t: Tween, n: Control, from: float, delay: float, rise: float, speed: float) -> void :
	_track(n)
	_set_dx(from, n)
	var at =  delay * speed
	t.tween_method(_set_dx.bind(n), from, OVER, rise * speed).set_delay(at)\
	.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	at += rise * speed
	t.tween_method(_set_dx.bind(n), OVER, - UNDER, SETTLE * speed).set_delay(at)\
	.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	at += SETTLE * speed
	t.tween_method(_set_dx.bind(n), - UNDER, 0.0, REBOUND * speed).set_delay(at)\
	.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _offsets(n: Control) -> Vector4:
	if not _base.has(n):
		_base[n] = Vector4(n.offset_left, n.offset_top, n.offset_right, n.offset_bottom)
	return _base[n]


func _track(n: Control) -> void :
	_offsets(n)
	_shift[n] = Vector2.ZERO
	_place(n)


func _place(n: Control) -> void :
	var b =  _offsets(n)
	var d: Vector2 = _shift.get(n, Vector2.ZERO)
	n.offset_left = b.x + d.x
	n.offset_top = b.y + d.y
	n.offset_right = b.z + d.x
	n.offset_bottom = b.w + d.y


func _set_dx(v: float, n: Control) -> void :
	if not is_instance_valid(n):
		return
	var d: Vector2 = _shift.get(n, Vector2.ZERO)
	_shift[n] = Vector2(v, d.y)
	_place(n)


func _set_dy(v: float, n: Control) -> void :
	if not is_instance_valid(n):
		return
	var d: Vector2 = _shift.get(n, Vector2.ZERO)
	_shift[n] = Vector2(d.x, v)
	_place(n)


func _on_workshop() -> void :
	_workshop_from_maps = false
	_front.hide()
	_workshop.open()


func _on_workshop_from_maps() -> void :
	_workshop_from_maps = true
	_maps.hide()
	_workshop.open()


func _on_workshop_closed() -> void :
	if _workshop_from_maps:
		_workshop_from_maps = false
		_maps.open()
		return
	_on_page_closed()


func _on_custom() -> void :
	_front.hide()
	(_custom[_custom_tab] as MenuPage).open()


func _button(ui: Control, node_name: String, action: Callable) -> BaseButton:
	var b =  ui.find_child(node_name, true, false) as BaseButton
	if b == null:
		push_warning("MainMenu: no %s button in %s" % [node_name, UI_SCENE])
		return null
	b.pressed.connect(action)
	return b


func _process(_dt: float) -> void :
	var fps_up =  _fps != null and _fps.visible
	var covered =  fps_up or (_weapons != null and _weapons.visible) or (_workshop != null and _workshop.visible) or (_maps != null and _maps.visible)
	if _drive != null and _drive.visible == covered and not ((_look != null and _look.visible) or (_dances != null and _dances.visible)):
		_drive.visible = not covered
		_drive.process_mode = Node.PROCESS_MODE_DISABLED if covered else Node.PROCESS_MODE_INHERIT
	if fps_up:
		return
	var posing =  (_look != null and _look.visible) or (_dances != null and _dances.visible)
	if posing != _posing:
		_posing = posing
		if _avatar != null:
			_avatar.visible = posing
		if _room != null:
			_room.show_room(posing)
		if _drive != null:
			_drive.visible = not posing
			_drive.process_mode = Node.PROCESS_MODE_DISABLED if posing else Node.PROCESS_MODE_INHERIT
			if not posing:
				_drive.set_look(Appearance.current())
	if _cam == null or posing or _drive == null:
		return
	_drive.place(_cam, FRAME_X)





func _notification(what: int) -> void :
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if is_instance_valid(_first_run) or UIDialog.open > 0:
		return
	if _news != null and _news.visible:
		return
	if _links != null and _links.visible:
		return
	if _achievements != null and _achievements.visible:
		return
	if _settings != null and _settings.visible:
		return
	if _weapons != null and _weapons.visible:
		return
	if _maps != null and _maps.visible:
		return
	if _online != null and _online.visible:
		return
	if _workshop != null and _workshop.visible:
		return
	if _look != null and _look.visible:
		return
	if _dances != null and _dances.visible:
		return
	if _style != null and _style.visible:
		return
	if _self_check != null and _self_check.visible:
		return
	if _mods != null and _mods.visible:
		return
	if _fps != null and _fps.visible:
		if not _fps.close_top():
			_close_fps()
		return
	get_tree().quit()



func _on_start() -> void :
	_front.hide()
	_maps.open()






func _on_map_start(entry: Dictionary) -> void :
	LoadingScreen.to_scene(get_tree(), GAME_SCENE, MapCatalog.thumbnail(entry), str(entry.name))


func _on_online() -> void :
	Ads.gate_online(_root, func() -> void :
		_front.hide()
		_online.open())


func _show_version() -> void :
	if UIDialog.open > 0 or _root == null:
		return
	VersionNotice.open(_root)


func _maybe_pop_version() -> void :
	if NetNews.popped or not NetNews.settled() or not Lang.chosen() or not GameSettings.onboarded:
		return
	if is_instance_valid(_first_run) or _front == null or not _front.visible or UIDialog.open > 0:
		return
	NetNews.popped = true
	_show_version()


func _on_online_host(entry: Dictionary) -> void :
	_online.hide()
	_on_map_start(entry)


func _on_net_welcomed() -> void :
	var entry =  MapCatalog.find(Net.map_id)
	LoadingScreen.to_scene(get_tree(), GAME_SCENE, MapCatalog.thumbnail(entry) if not entry.is_empty() else null, 
		str(entry.get("name", Net.map_id)))


func _on_settings() -> void :
	_front.hide()
	_settings.open()


func _on_weapons() -> void :
	_front.hide()
	_weapons.open()


func _on_page_closed() -> void :
	if _fps_return and _fps != null:
		var still =  false
		for p in _custom:
			still = still or (p as MenuPage).visible
		if still:
			return
		_fps_return = false
		_fps.show_front()
		return
	_front.show()
	_refresh_news_dot()
	_intro(RETURN_SPEED)
	if _start != null:
		_start.grab_focus()
	_maybe_pop_version()


func _refresh_news_dot() -> void :
	if _news_dot != null:
		_news_dot.visible = NetNews.unread()
