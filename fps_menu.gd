class_name FpsMenu
extends Control

signal back_wanted
signal page_wanted(page: StringName)
signal hosted(entry: Dictionary)

const LOGO =  "res://resources/ui/menu/logo.png"
const LOGO_POS =  Vector2(34.0, 66.0)
const LOGO_H =  86.0
const TAG =  Vector2(118.0, 46.0)
const TAG_GAP =  18.0
const NAV =  [["Play", "开始游戏", "play.png"], ["Weapons", "武器", "weapons.svg"], ["Custom", "个性化", "look.svg"], 
	["Settings", "设置", "gear.png"], ["Back", "返回", "back.svg"]]
const MODES_W =  330.0
const MODE_H =  104.0
const MODE_GAP =  10.0
const EDGE =  36.0
const PAN =  Vector2(26.0, 12.0)
const PAN_TIME =  38.0
const ZOOM =  1.08
const SLIDE =  0.5
const STAGGER =  0.07

static var resume =  false

var _bg: TextureRect
var _front: Control
var _slab: MenuSlab
var _nav: Control
var _tag: Control
var _modes: VBoxContainer
var _play: FpsPlay
var _lobby: FpsLobby
var _search: FpsSearch
var _settings: SettingsPanel
var _t =  0.0
var _first: Control


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UIStyle.theme()
	var base =  ColorRect.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.color = Color(0.035, 0.04, 0.05)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_bg = TextureRect.new()
	_bg.texture = FpsJoin.art("bg")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	add_child(UIStyle.wash(1.0, 0.18, 0.55, 0.12, "Shade"))

	_front = Control.new()
	_front.name = "Front"
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_front)
	_slab = MenuSlab.new()
	_slab.anchor_bottom = 1.0
	_slab.offset_right = MenuSlab.TOP + 133.0
	_slab.stripe_color = UIStyle.ACCENT
	_slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.add_child(_slab)
	var logo_tex =  load(LOGO) as Texture2D
	var logo_w =  LOGO_H * logo_tex.get_width() / float(logo_tex.get_height())
	var logo =  TextureRect.new()
	logo.texture = logo_tex
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.position = LOGO_POS
	logo.size = Vector2(logo_w, LOGO_H)
	_front.add_child(logo)
	_tag = Control.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.position = Vector2(LOGO_POS.x + logo_w + TAG_GAP, LOGO_POS.y + (LOGO_H - TAG.y) * 0.5 + 6.0)
	_tag.size = TAG
	_tag.pivot_offset = TAG * 0.5
	_tag.draw.connect(_draw_tag)
	_front.add_child(_tag)

	_nav = Control.new()
	_nav.name = "Nav"
	_nav.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.add_child(_nav)
	for i in NAV.size():
		var row: Array = NAV[i]
		var b =  SlantButton.make(str(row[0]), Lang.t(str(row[1])), str(row[2]), MenuSlab.NAV_SIZE, true)
		var r =  MenuSlab.nav_rect(i)
		b.position = r.position
		b.size = r.size
		_nav.add_child(b)
		if i == 0:
			_first = b
	(_nav.get_node("Play") as BaseButton).pressed.connect(_open_play)
	(_nav.get_node("Weapons") as BaseButton).pressed.connect( func() -> void : page_wanted.emit(&"_weapons"))
	(_nav.get_node("Custom") as BaseButton).pressed.connect( func() -> void : page_wanted.emit(&"custom"))
	(_nav.get_node("Settings") as BaseButton).pressed.connect(_open_settings)
	(_nav.get_node("Back") as BaseButton).pressed.connect( func() -> void : back_wanted.emit())

	_modes = VBoxContainer.new()
	_modes.add_theme_constant_override("separation", int(MODE_GAP))
	_modes.anchor_left = 1.0
	_modes.anchor_right = 1.0
	_modes.anchor_top = 1.0
	_modes.anchor_bottom = 1.0
	_modes.offset_left = - EDGE - MODES_W
	_modes.offset_right = - EDGE
	var h =  Match.FPS_KINDS.size() * (MODE_H + MODE_GAP) - MODE_GAP
	_modes.offset_top = - EDGE - 30.0 - h
	_modes.offset_bottom = - EDGE - 30.0
	_modes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_modes.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_front.add_child(_modes)
	for k in Match.FPS_KINDS:
		var c =  FpsCard.new()
		c.picture = FpsJoin.mode_art(int(k))
		c.heading = Lang.t(FpsJoin.kind_name(int(k)))
		c.heading_size = 30
		c.cut = 16.0
		c.custom_minimum_size = Vector2(MODES_W, MODE_H)
		var kind =  int(k)
		c.pressed.connect( func() -> void : _open_create(kind))
		_modes.add_child(c)
	var ver =  UIStyle.label("v" + NetNews.version(), 15, Color.WHITE)
	ver.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ver.add_theme_color_override("font_outline_color", Color.BLACK)
	ver.add_theme_constant_override("outline_size", 5)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_right = - EDGE
	ver.offset_bottom = - EDGE + 14.0
	ver.offset_left = - EDGE - 200.0
	ver.offset_top = - EDGE - 10.0
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_front.add_child(ver)

	_play = FpsPlay.new()
	_play.closed.connect(_back_to_front)
	_play.quick_wanted.connect(_open_search)
	_play.lobby_wanted.connect( func() -> void :
		_play.hide()
		_lobby.open())
	add_child(_play)
	_lobby = FpsLobby.new()
	_lobby.closed.connect( func() -> void : _play.open())
	_lobby.hosted.connect( func(entry: Dictionary) -> void : hosted.emit(entry))
	add_child(_lobby)
	_settings = SettingsPanel.new()
	_settings.fps_mode = true
	_settings.closed.connect(_back_to_front)
	add_child(_settings)
	_search = FpsSearch.new()
	_search.closed.connect( func() -> void : _play.open())
	_search.hosted.connect( func(entry: Dictionary) -> void : hosted.emit(entry))
	add_child(_search)
	UIStyle.refont(_front)
	hide()


func open() -> void :
	show()
	for p: Control in [_play, _lobby, _settings, _search]:
		p.hide()
	_back_to_front()


func show_front() -> void :
	show()
	_back_to_front()


func busy() -> bool:
	return visible and (_play.visible or _lobby.visible or _settings.visible or _search.visible)


func close_top() -> bool:
	if _search.visible:
		_search.cancel()
		return true
	for p: MenuPage in [_lobby, _play, _settings]:
		if p.visible:
			p.close()
			return true
	return false


func _back_to_front() -> void :
	_front.show()
	_intro()
	if _first != null:
		_first.grab_focus()


func _open_play() -> void :
	_front.hide()
	_play.open()


func _open_settings() -> void :
	_front.hide()
	_settings.open()


func _open_search() -> void :
	_play.hide()
	_search.begin()


func _open_create(kind: int) -> void :
	_front.hide()
	_lobby.open()
	_lobby.create_with(kind)


func _intro() -> void :
	var t =  create_tween().set_parallel()
	_slab.position.x = - (MenuSlab.TOP + 160.0)
	t.tween_property(_slab, "position:x", 0.0, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slab.stripe_show = 0.0
	t.tween_property(_slab, "stripe_show", 1.0, 0.35).set_delay(SLIDE * 0.8).set_trans(Tween.TRANS_CUBIC)\
	.set_ease(Tween.EASE_OUT)
	var i =  0
	for b in _nav.get_children():
		var c =  b as Control
		var x =  MenuSlab.nav_rect(i).position.x
		c.position.x = x - 420.0
		c.modulate.a = 0.0
		t.tween_property(c, "position:x", x, SLIDE).set_delay(0.12 + STAGGER * i).set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
		t.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(0.12 + STAGGER * i)
		i += 1
	_tag.scale = Vector2(0.2, 0.2)
	_tag.modulate.a = 0.0
	t.tween_property(_tag, "scale", Vector2.ONE, 0.45).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_tag, "modulate:a", 1.0, 0.2).set_delay(0.35)
	var j =  0
	for c in _modes.get_children():
		var card =  c as Control
		card.modulate.a = 0.0
		t.tween_property(card, "modulate:a", 1.0, 0.3).set_delay(0.45 + STAGGER * j)
		j += 1


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if visible and _front.visible and k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE and UIDialog.open == 0:
		get_viewport().set_input_as_handled()
		back_wanted.emit()


func _draw_tag() -> void :
	var s =  _tag.size
	var lean =  s.y * SlantButton.SLANT
	var pts =  PackedVector2Array([Vector2(lean, 0.0), Vector2(s.x, 0.0), Vector2(s.x - lean, s.y), Vector2(0.0, s.y)])
	_tag.draw_colored_polygon(pts, UIStyle.ACCENT)
	var font =  UIStyle.display()
	var fs =  38
	var w =  font.get_string_size("FPS", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_tag.draw_string(font, Vector2((s.x - w) * 0.5, s.y * 0.5 + fs * 0.36), "FPS", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 
		Color(0.05, 0.05, 0.06))


func _process(dt: float) -> void :
	if not visible or _bg == null:
		return
	_t += dt
	var k =  _t * TAU / PAN_TIME
	var vs =  size
	_bg.size = vs * ZOOM
	_bg.position = - vs * (ZOOM - 1.0) * 0.5 + Vector2(sin(k) * PAN.x, cos(k * 0.7) * PAN.y)
