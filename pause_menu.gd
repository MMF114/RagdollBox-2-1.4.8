



class_name PauseMenu
extends CanvasLayer

const MENU_SCENE =  "res://scenes/main_menu.tscn"
const GAME_SCENE =  "res://scenes/main.tscn"


const UI_SCENE =  "res://scenes/ui/pause_menu_ui.tscn"

const NAV =  [["Resume", "继续游戏", "play.png"], ["Restart", "重新开始", "restart.svg"], ["Settings", "设置", "gear.png"], 
	["SelfCheck", "系统信息", "info.svg"], ["MainMenu", "返回主菜单", "home.svg"], ["Quit", "退出游戏", "quit.svg"]]
const TITLE_POS =  Vector2(40.0, 64.0)
const TITLE_SIZE =  72
const NAV_LIMIT =  860.0
const OPEN_SLIDE =  90.0
const OPEN_TIME =  0.22

signal resume_requested
signal layout_requested




var preview_camera: Camera3D

var _root: Control
var _front: Control
var _settings: SettingsPanel
var _self_check: SelfCheck
var _room: RoomPanel
var _ach: AchievementsPage
var _resume: Button



func _ready() -> void :
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.theme = UIStyle.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var shade =  ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.03, 0.3)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)

	var ui: Control = null
	if ResourceLoader.exists(UI_SCENE):
		var ps =  load(UI_SCENE) as PackedScene
		if ps != null:
			ui = ps.instantiate() as Control
	if ui == null:
		ui = build_front_ui()



	ui.theme = null
	UIStyle.refont(ui)
	_root.add_child(ui)
	_bind(ui)

	_settings = SettingsPanel.new()
	_settings.in_game = true
	_settings.closed.connect(_on_settings_closed)
	_settings.layout_wanted.connect( func() -> void : layout_requested.emit())
	_root.add_child(_settings)

	_self_check = SelfCheck.new()
	_self_check.closed.connect(_on_settings_closed)
	_root.add_child(_self_check)

	if Net.active():
		_room = RoomPanel.new()
		_room.closed.connect(_on_settings_closed)
		_root.add_child(_room)
		var nav =  _front.get_node_or_null("Nav")
		if nav != null and nav.get_node_or_null("Room") == null:
			var room_btn: Button
			if nav is Container:
				room_btn = UIStyle.nav_button(nav, "房间", "", "Room")
			else:
				room_btn = SlantButton.make("Room", "房间", "room.svg", MenuSlab.NAV_SIZE, true)
				nav.add_child(room_btn)
			var after =  nav.get_node_or_null("Settings")
			if after != null:
				nav.move_child(room_btn, after.get_index())
			room_btn.pressed.connect(_on_room)
		if nav is Control and not (nav is Container):
			MenuSlab.stack(nav as Control, NAV_LIMIT)

	_ach = AchievementsPage.new()
	_ach.closed.connect(_on_settings_closed)
	_root.add_child(_ach)
	var ach_nav =  _front.get_node_or_null("Nav")
	if ach_nav != null and ach_nav.get_node_or_null("Achievements") == null:
		var ach_btn: Button
		if ach_nav is Container:
			ach_btn = UIStyle.nav_button(ach_nav, "成就", "", "Achievements")
		else:
			ach_btn = SlantButton.make("Achievements", "成就", "trophy.svg", MenuSlab.NAV_SIZE, true)
			ach_nav.add_child(ach_btn)
		var before =  ach_nav.get_node_or_null("SelfCheck")
		if before != null:
			ach_nav.move_child(ach_btn, before.get_index())
		ach_btn.pressed.connect( func() -> void :
			_front.hide()
			_ach.open())
		if ach_nav is Control and not (ach_nav is Container):
			MenuSlab.stack(ach_nav as Control, NAV_LIMIT)

	visible = false




static func build_front_ui() -> Control:
	var ui =  Control.new()
	ui.name = "PauseMenuUI"
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var front =  Control.new()
	front.name = "Front"
	front.set_anchors_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(front)

	var slab =  MenuSlab.new()
	slab.name = "Slab"
	slab.anchor_bottom = 1.0
	slab.offset_right = slab.top_width + slab.stripe + 40.0
	slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(slab)

	var title =  Label.new()
	title.name = "Paused"
	title.text = "已暂停"
	title.add_theme_font_override("font", UIStyle.display_marker())
	title.add_theme_font_size_override("font_size", TITLE_SIZE)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.position = TITLE_POS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(title)

	var nav =  Control.new()
	nav.name = "Nav"
	nav.set_anchors_preset(Control.PRESET_FULL_RECT)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(nav)
	for i in NAV.size():
		var row: Array = NAV[i]
		var b =  SlantButton.make(str(row[0]), str(row[1]), str(row[2]), MenuSlab.NAV_SIZE, true)
		var r =  MenuSlab.nav_rect(i)
		b.offset_left = r.position.x
		b.offset_top = r.position.y
		b.offset_right = r.end.x
		b.offset_bottom = r.end.y
		nav.add_child(b)
	return ui


func _bind(ui: Control) -> void :
	_front = ui.get_node_or_null("Front") as Control
	if _front == null:
		_front = ui
	var nav =  _front.get_node_or_null("Nav")
	if nav == null:
		push_warning("PauseMenu: no Front/Nav in %s -- nothing to press" % UI_SCENE)
		return
	_resume = nav.get_node_or_null("Resume") as Button
	if _resume != null:
		_resume.pressed.connect( func() -> void : resume_requested.emit())
	var restart =  nav.get_node_or_null("Restart") as Button
	if restart != null:
		restart.pressed.connect(_on_restart)
		restart.visible = not Net.active()
	var settings_btn =  nav.get_node_or_null("Settings") as Button
	if settings_btn != null:
		settings_btn.pressed.connect(_on_settings)
	var check =  nav.get_node_or_null("SelfCheck") as Button
	if check != null:
		check.pressed.connect(_on_self_check)
	var to_menu =  nav.get_node_or_null("MainMenu") as Button
	if to_menu != null:
		to_menu.pressed.connect(_on_main_menu)
	var quit =  nav.get_node_or_null("Quit") as Button
	if quit != null:
		quit.pressed.connect( func() -> void : get_tree().quit())


func is_open() -> bool:
	return visible


func open() -> void :
	visible = true
	_front.show()
	_slide_in()
	if _resume != null:
		_resume.grab_focus()


func _slide_in() -> void :
	_front.position.x = - OPEN_SLIDE
	_front.modulate.a = 0.0
	var t =  _front.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_front, "position:x", 0.0, OPEN_TIME)
	t.tween_property(_front, "modulate:a", 1.0, OPEN_TIME * 0.6)


func close() -> void :
	_settings.close()
	_self_check.close()
	_ach.close()
	if _room != null:
		_room.close()
	visible = false


func _process(_dt: float) -> void :
	if visible and preview_camera != null:
		preview_camera.fov = GameSettings.fov


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if not visible or k == null or not k.pressed or k.echo or k.keycode != KEY_ESCAPE:
		return


	if not _settings.visible and not _self_check.visible and not _room_open() and not _ach.visible:
		resume_requested.emit()
	get_viewport().set_input_as_handled()


func _room_open() -> bool:
	return _room != null and _room.visible


func _on_room() -> void :
	_front.hide()
	_room.open()


func open_room() -> void :
	if _room != null:
		_on_room()




func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and not _settings.visible and not _self_check.visible and not _room_open()\
	and not _ach.visible:
		resume_requested.emit()



func watch_avatar(avatar: PlayerAvatar) -> void :
	if _self_check != null:
		_self_check.watch(avatar)


func _on_self_check() -> void :
	_front.hide()
	_self_check.open()


func _on_settings() -> void :
	_front.hide()
	_settings.open()


func _on_settings_closed() -> void :
	_front.show()
	_slide_in()
	if _resume != null:
		_resume.grab_focus()





func _on_restart() -> void :
	get_tree().paused = false
	var map =  MapCatalog.current()
	LoadingScreen.to_scene(get_tree(), GAME_SCENE, MapCatalog.thumbnail(map), str(map.name))


func _on_main_menu() -> void :
	get_tree().paused = false
	LoadingScreen.to_scene(get_tree(), MENU_SCENE)
