class_name FpsLobby
extends MenuPage

signal hosted(entry: Dictionary)

const PREFS =  "user://fps.cfg"
const SIDE_W =  520
const GAP =  22
const ROW_H =  74
const MODE_CARD =  Vector2(0.0, 132.0)
const MAP_CARD =  Vector2(300.0, 112.0)
const CREATE_W =  360
const DROP_W =  260
const KEY_W =  120
const REFRESH_EVERY =  12.0

var _tab_buttons: Array[Button] = []
var _views: Array[Control] = []
var _tab =  0
var _rooms_box: VBoxContainer
var _rooms_head: Label
var _empty: Label
var _room_group =  ButtonGroup.new()
var _room: Dictionary = {}
var _room_key =  ""
var _detail_card: FpsCard
var _detail_info: VBoxContainer
var _join: Button
var _status: Label
var _fetching =  false
var _refresh_t =  0.0
var _busy =  false
var _pw: UIDialog

var _kind =  Match.Kind.GUNGAME
var _map =  "town"
var _format =  "ffa"
var _players =  FpsJoin.PLAYERS_DEFAULT
var _bots =  true
var _level =  1
var _public =  true
var _kit =  Match.KIT_RANDOM
var _attach =  RoomRules.Attach.RANDOM
var _mode_cards: Array[FpsCard] = []
var _map_cards: Array[FpsCard] = []
var _format_row: Control
var _format_drop: OptionButton
var _formats_shown: Array = []
var _password: LineEdit
var _refreshers: Array[Callable] = []


func _ready() -> void :
	_build_page("公开大厅")
	slant_back()
	header_extra.add_theme_constant_override("separation", 4)
	var group =  ButtonGroup.new()
	for i in 2:
		var t =  Button.new()
		t.text = Lang.t(["房间列表", "创建房间"][i])
		t.theme_type_variation = "ChoiceTab"
		t.toggle_mode = true
		t.button_group = group
		t.focus_mode = Control.FOCUS_ALL
		var idx =  i
		t.toggled.connect( func(on: bool) -> void :
			if on:
				_show(idx))
		header_extra.add_child(t)
		_tab_buttons.append(t)
	var stack =  Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(stack)
	_views = [_rooms_view(), _create_view()]
	for v in _views:
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(v)
	_status = footer_hint("")
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var refresh =  UIStyle.menu_button(Lang.t("刷新"), "QuietButton")
	refresh.custom_minimum_size = Vector2(0, 0)
	refresh.pressed.connect(_refresh)
	footer_left.add_child(refresh)
	footer_left.move_child(refresh, 0)
	_load()
	Net.events.ended.connect(_on_ended)
	_tab_buttons[0].button_pressed = true
	hide()


func _show(i: int) -> void :
	_tab = i
	for j in _views.size():
		_views[j].visible = j == i


func _panel() -> PanelContainer:
	var p =  PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.033, 0.04, 0.72)
	sb.border_color = UIStyle.PANEL_EDGE
	sb.set_border_width_all(1)
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _rooms_view() -> Control:
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	var left =  _panel()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	left.add_child(col)
	_rooms_head = UIStyle.label(Lang.t("房间"), 20, UIStyle.TEXT_DIM, 700)
	col.add_child(_rooms_head)
	col.add_child(UIStyle.rule())
	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_rooms_box = VBoxContainer.new()
	_rooms_box.add_theme_constant_override("separation", 8)
	_rooms_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rooms_box)
	_empty = UIStyle.label(Lang.t("暂无房间"), 22, UIStyle.TEXT_DIM, 600)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.visible = false
	col.add_child(_empty)

	var right =  VBoxContainer.new()
	right.add_theme_constant_override("separation", 16)
	right.custom_minimum_size = Vector2(SIDE_W, 0)
	row.add_child(right)
	_detail_card = FpsCard.new()
	_detail_card.custom_minimum_size = Vector2(SIDE_W, 290)
	_detail_card.heading_size = 54
	_detail_card.focus_mode = Control.FOCUS_NONE
	_detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_detail_card)
	_detail_info = VBoxContainer.new()
	_detail_info.add_theme_constant_override("separation", 6)
	_detail_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_detail_info)
	_join = UIStyle.menu_button(Lang.t("加入"), "PrimaryButton")
	_join.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_join.custom_minimum_size = Vector2(SIDE_W, 70)
	_join.pressed.connect(_on_join)
	right.add_child(_join)
	_show_room({})
	return row


func _room_row(r: Dictionary) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "CardButton"
	b.toggle_mode = true
	b.button_group = _room_group
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, ROW_H)
	var m =  MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 18)
	b.add_child(m)
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(line)
	var kind =  int(r.get("kind", 0))
	var mode =  UIStyle.label(Lang.t(FpsJoin.kind_name(kind)), 22, UIStyle.ACCENT, 800)
	mode.custom_minimum_size = Vector2(130, 0)
	mode.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(mode)
	var text =  VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(text)
	var title =  UIStyle.label(WordFilter.other(str(r.get("name", ""))), 20, Color.WHITE, 700)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)
	var sub =  UIStyle.label(str(r.get("map", "")), 15, UIStyle.TEXT_DIM)
	text.add_child(sub)
	var state =  FpsJoin.state(r)
	if state != "":
		var s =  UIStyle.label(Lang.t(state), 16, UIStyle.TEXT_DIM, 600)
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(s)
	var count =  UIStyle.label("%d/%d" % [int(r.get("players", 0)), int(r.get("max", 0))], 22, UIStyle.TEXT, 700)
	count.custom_minimum_size = Vector2(70, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(count)
	b.toggled.connect( func(on: bool) -> void :
		if on:
			_show_room(r))
	b.gui_input.connect( func(ev: InputEvent) -> void :
		var mb =  ev as InputEventMouseButton
		if mb != null and mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
			_show_room(r)
			_on_join())
	UIStyle.refont(b)
	return b


func _show_room(r: Dictionary) -> void :
	_room = r
	if not r.is_empty():
		_room_key = _key_of(r)
	for c in _detail_info.get_children():
		_detail_info.remove_child(c)
		c.queue_free()
	if r.is_empty():
		_detail_card.picture = FpsJoin.art("lobby")
		_detail_card.heading = ""
		_detail_card.caption = ""
		_join.disabled = true
		_join.text = Lang.t("加入")
		return
	var kind =  int(r.get("kind", 0))
	_detail_card.picture = FpsJoin.mode_art(kind)
	_detail_card.heading = Lang.t(FpsJoin.kind_name(kind))
	_detail_card.caption = Lang.t(str(r.get("map", "")))
	_info(Lang.t("房间"), WordFilter.other(str(r.get("name", ""))))
	_info(Lang.t("地图"), str(r.get("map", "")))
	_info(Lang.t("人数"), "%d / %d" % [int(r.get("players", 0)), int(r.get("max", 0))])
	var state =  FpsJoin.state(r)
	_info(Lang.t("状态"), Lang.t("可加入") if state == "" else Lang.t(state))
	_join.text = Lang.t("加入") if state == "" else Lang.t(state)
	_join.disabled = state != "" or _busy
	UIStyle.refont(_detail_info)


func _info(key: String, value: String) -> void :
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	var k =  UIStyle.label(key, 18, UIStyle.TEXT_DIM, 600)
	k.custom_minimum_size = Vector2(KEY_W, 0)
	line.add_child(k)
	var v =  UIStyle.label(value, 18, Color.WHITE, 700)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(v)
	_detail_info.add_child(line)


static func _key_of(r: Dictionary) -> String:
	var id =  str(r.get("id", ""))
	return id if id != "" else "%s:%d" % [str(r.get("ip", "")), int(r.get("port", 0))]


func _refresh() -> void :
	if _fetching:
		return
	_fetching = true
	_refresh_t = 0.0
	_rooms_head.text = Lang.t("房间") + " · …"
	NetLobby.find(self, _on_rooms)


func _on_rooms(rooms: Array, ok: bool, final: bool) -> void :
	if final:
		_fetching = false
	if not is_inside_tree():
		return
	var list =  FpsJoin.fps_rooms(rooms)
	list.sort_custom( func(a: Dictionary, b: Dictionary) -> bool:
		var sa =  FpsJoin.state(a) == ""
		var sb =  FpsJoin.state(b) == ""
		if sa != sb:
			return sa
		return int(a.get("players", 0)) > int(b.get("players", 0)))
	for c in _rooms_box.get_children():
		_rooms_box.remove_child(c)
		c.queue_free()
	if final:
		_rooms_head.text = Lang.t("房间") + " · " + ("%d" % list.size() if ok or not list.is_empty() else Lang.t("离线"))
	var keep: Button = null
	var first: Button = null
	for r in list:
		var b =  _room_row(r)
		_rooms_box.add_child(b)
		if first == null:
			first = b
		if _key_of(r) == _room_key:
			keep = b
	_empty.visible = final and list.is_empty()
	var pick =  keep if keep != null else first
	if pick != null:
		pick.button_pressed = true
	else:
		_show_room({})


func _on_join(password =  "") -> void :
	if _room.is_empty() or _busy or FpsJoin.state(_room) != "":
		return
	_busy = true
	_join.disabled = true
	_status.add_theme_color_override("font_color", UIStyle.TEXT_DIM)
	_status.text = Lang.t("连接中")
	if FpsJoin.join(_room, password) != OK:
		_on_ended(Net.last_error)


func _on_ended(reason: String) -> void :
	if not is_inside_tree() or not visible:
		return
	_busy = false
	_show_room(_room)
	if reason == Net.NEED_PASS or reason == Net.BAD_PASS or reason == Lang.t(Net.NEED_PASS) or reason == Lang.t(Net.BAD_PASS):
		_ask_password(reason)
	_status.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))
	_status.text = reason


func _ask_password(reason: String) -> void :
	if is_instance_valid(_pw):
		_pw.dismiss()
	_pw = UIDialog.new("房间密码", 520.0)
	_pw.text(reason, 16, Color(1.0, 0.75, 0.4), true)
	var edit =  OnlinePanel._field(0)
	edit.secret = true
	edit.max_length = 32
	_pw.content.add_child(edit)
	var go =  func() -> void :
		var p =  edit.text.strip_edges()
		_pw.dismiss()
		_on_join(p)
	edit.text_submitted.connect( func(_t: String) -> void : go.call())
	_pw.add_button("加入", go, true)
	_pw.add_button("取消", func() -> void : _pw.dismiss())
	add_child(_pw)
	edit.grab_focus.call_deferred()


func _create_view() -> Control:
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.add_child(_head(Lang.t("玩法")))
	var modes =  HBoxContainer.new()
	modes.add_theme_constant_override("separation", 12)
	col.add_child(modes)
	var mode_group =  ButtonGroup.new()
	for k in Match.FPS_KINDS:
		var c =  FpsCard.new()
		c.toggle_mode = true
		c.button_group = mode_group
		c.picture = FpsJoin.mode_art(int(k))
		c.heading = Lang.t(FpsJoin.kind_name(int(k)))
		c.heading_size = 32
		c.cut = 18.0
		c.custom_minimum_size = MODE_CARD
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kind =  int(k)
		c.pressed.connect( func() -> void :
			_kind = kind
			_sync())
		c.set_meta("kind", kind)
		modes.add_child(c)
		_mode_cards.append(c)
	var low =  HBoxContainer.new()
	low.add_theme_constant_override("separation", GAP + 10)
	low.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(low)
	var maps =  VBoxContainer.new()
	maps.add_theme_constant_override("separation", 12)
	maps.custom_minimum_size = Vector2(MAP_CARD.x, 0)
	low.add_child(maps)
	maps.add_child(_head(Lang.t("地图")))
	var map_group =  ButtonGroup.new()
	for id in FpsJoin.MAPS:
		if MapCatalog.find(str(id)).is_empty():
			continue
		var c =  FpsCard.new()
		c.toggle_mode = true
		c.button_group = map_group
		c.picture = FpsJoin.map_art(str(id))
		c.heading = Lang.t(FpsJoin.map_name(str(id)))
		c.heading_size = 30
		c.cut = 18.0
		c.custom_minimum_size = MAP_CARD
		var map_id =  str(id)
		c.pressed.connect( func() -> void :
			_map = map_id
			_sync())
		c.set_meta("map", map_id)
		maps.add_child(c)
		_map_cards.append(c)
	var opts =  VBoxContainer.new()
	opts.add_theme_constant_override("separation", 4)
	opts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low.add_child(opts)
	opts.add_child(_head(Lang.t("设置")))
	_format_drop = OptionButton.new()
	_format_drop.custom_minimum_size = Vector2(DROP_W, 42)
	_format_drop.add_theme_font_size_override("font_size", 18)
	_format_drop.item_selected.connect( func(i: int) -> void :
		if i >= 0 and i < _formats_shown.size():
			_format = str(_formats_shown[i])
			_save())
	_format_row = _row(Lang.t("模式"), _format_drop)
	opts.add_child(_format_row)
	opts.add_child(_row(Lang.t("人数上限"), _choice(FpsJoin.PLAYERS, func(v: Variant) -> String: return str(v), 
		func() -> Variant: return _players, func(v: Variant) -> void : _players = int(v))))
	opts.add_child(_row(Lang.t("机器人"), _choice([true, false], 
		func(v: Variant) -> String: return Lang.t("补位") if bool(v) else Lang.t("关"), 
		func() -> Variant: return _bots, func(v: Variant) -> void : _bots = bool(v))))
	opts.add_child(_row(Lang.t("难度"), _choice([0, 1, 2], func(v: Variant) -> String: return Lang.t(Match.BOT_LEVELS[int(v)]), 
		func() -> Variant: return _level, func(v: Variant) -> void : _level = int(v))))
	opts.add_child(_row(Lang.t("武器"), _choice([Match.KIT_RANDOM, Match.KIT_OWN], 
		func(v: Variant) -> String: return Lang.t(Match.KIT_MODES[int(v)]), 
		func() -> Variant: return _kit, func(v: Variant) -> void : _kit = int(v))))
	opts.add_child(_row(Lang.t("配件"), _choice([RoomRules.Attach.RANDOM, RoomRules.Attach.NONE, RoomRules.Attach.OWN], 
		func(v: Variant) -> String: return Lang.t(RoomRules.ATTACH_MODES[int(v)]), 
		func() -> Variant: return _attach, func(v: Variant) -> void : _attach = int(v) as RoomRules.Attach)))
	opts.add_child(_row(Lang.t("房间"), _choice([true, false], 
		func(v: Variant) -> String: return Lang.t("公开") if bool(v) else Lang.t("私人"), 
		func() -> Variant: return _public, func(v: Variant) -> void : _public = bool(v))))
	_password = OnlinePanel._field(300)
	_password.secret = true
	_password.max_length = 32
	_password.placeholder_text = Lang.t("无")
	opts.add_child(_row(Lang.t("密码"), _password))
	var right =  VBoxContainer.new()
	right.custom_minimum_size = Vector2(CREATE_W, 0)
	low.add_child(right)
	var push =  Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(push)
	var go =  UIStyle.menu_button(Lang.t("创建"), "PrimaryButton")
	go.alignment = HORIZONTAL_ALIGNMENT_CENTER
	go.custom_minimum_size = Vector2(CREATE_W, 70)
	go.pressed.connect(_on_create)
	right.add_child(go)
	return col


func _head(text: String) -> Control:
	var box =  VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UIStyle.label(text, 18, UIStyle.TEXT_DIM, 700))
	box.add_child(UIStyle.rule())
	return box


func _row(title: String, control: Control) -> Control:
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	line.custom_minimum_size = Vector2(0, 46)
	var l =  UIStyle.label(title, 19, UIStyle.ROW_TEXT, 600)
	l.custom_minimum_size = Vector2(KEY_W, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(l)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(control)
	return line


func _choice(values: Array, label_of: Callable, getter: Callable, setter: Callable) -> OptionButton:
	var ob =  OptionButton.new()
	ob.custom_minimum_size = Vector2(DROP_W, 42)
	ob.add_theme_font_size_override("font_size", 18)
	for v in values:
		ob.add_item(str(label_of.call(v)))
	ob.item_selected.connect( func(i: int) -> void :
		if i >= 0 and i < values.size():
			setter.call(values[i])
			_save())
	_refreshers.append( func() -> void :
		var cur: Variant = getter.call()
		for i in values.size():
			if str(values[i]) == str(cur) and ob.selected != i:
				ob.select(i))
	return ob


func _formats() -> Array:
	if Match.SOLO_KINDS.has(_kind) or _kind == Match.Kind.INFECTION:
		return []
	return MatchMaps.formats(_map)


func _sync() -> void :
	var fmts =  _formats()
	if not fmts.is_empty() and not fmts.has(_format):
		_format = str(fmts[fmts.size() - 1])
	_format_row.visible = not fmts.is_empty()
	_format_drop.clear()
	_formats_shown = fmts.duplicate()
	for f in fmts:
		_format_drop.add_item(Lang.t(str(Match.FORMAT_NAMES.get(str(f), str(f)))))
	_format_drop.select(fmts.find(_format))
	for c in _mode_cards:
		c.set_pressed_no_signal(int(c.get_meta("kind")) == _kind)
		c.queue_redraw()
	for c in _map_cards:
		c.set_pressed_no_signal(str(c.get_meta("map")) == _map)
		c.queue_redraw()
	for r in _refreshers:
		r.call()
	_save()


func _on_create() -> void :
	var fmt =  _format if not _formats().is_empty() else ("inf" if _kind == Match.Kind.INFECTION else "ffa")
	var pick =  FpsJoin.pick(_kind, fmt, _players, _bots, _level)
	pick.kit_mode = _kit
	pick.attach = _attach
	var entry =  FpsJoin.host(_map, pick, _players, _public, _password.text)
	if entry.is_empty():
		_status.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))
		_status.text = Lang.t("无法创建房间")
		return
	_save()
	hosted.emit(entry)


func _load() -> void :
	var cfg =  ConfigFile.new()
	cfg.load(PREFS)
	_kind = int(cfg.get_value("create", "kind", Match.Kind.GUNGAME))
	if not Match.FPS_KINDS.has(_kind):
		_kind = Match.Kind.GUNGAME
	_map = str(cfg.get_value("create", "map", "town"))
	if not FpsJoin.MAPS.has(_map):
		_map = "town"
	_format = str(cfg.get_value("create", "format", "4v4"))
	_players = int(cfg.get_value("create", "players", FpsJoin.PLAYERS_DEFAULT))
	if not FpsJoin.PLAYERS.has(_players):
		_players = FpsJoin.PLAYERS_DEFAULT
	_bots = bool(cfg.get_value("create", "bots", true))
	_level = clampi(int(cfg.get_value("create", "level", 1)), 0, 2)
	_public = bool(cfg.get_value("create", "public", true))
	_kit = int(cfg.get_value("create", "kit", Match.KIT_RANDOM))
	if _kit != Match.KIT_OWN:
		_kit = Match.KIT_RANDOM
	_attach = clampi(int(cfg.get_value("create", "attach", RoomRules.Attach.RANDOM)), 0, RoomRules.ATTACH_MODES.size() - 1) as RoomRules.Attach
	_sync()


func _save() -> void :
	var cfg =  ConfigFile.new()
	cfg.set_value("create", "kind", _kind)
	cfg.set_value("create", "map", _map)
	cfg.set_value("create", "format", _format)
	cfg.set_value("create", "players", _players)
	cfg.set_value("create", "bots", _bots)
	cfg.set_value("create", "level", _level)
	cfg.set_value("create", "public", _public)
	cfg.set_value("create", "kit", _kit)
	cfg.set_value("create", "attach", _attach)
	cfg.save(PREFS)


func create_with(kind: int) -> void :
	_kind = kind
	_sync()
	_tab_buttons[1].button_pressed = true
	_tab_buttons[1].grab_focus()


func _opening() -> void :
	_busy = false
	_status.text = ""
	_refresh()


func _process(dt: float) -> void :
	if not visible or _tab != 0:
		return
	_refresh_t += dt
	if _refresh_t >= REFRESH_EVERY and not _busy:
		_refresh()


func _initial_focus() -> Control:
	return _tab_buttons[_tab]
