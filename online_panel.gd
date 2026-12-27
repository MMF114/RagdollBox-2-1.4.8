class_name OnlinePanel
extends MenuPage

signal host_requested(entry: Dictionary)

const PREFS =  "user://net.cfg"
const PAD =  14
const REFRESH_EVERY =  10.0
const TAB_SERVERS =  0
const TAB_HOST =  1
const BACKDROP =  Color(0.035, 0.037, 0.043)
const EDGE_X =  48
const EDGE_TOP =  24
const EDGE_BOTTOM =  32
const TITLE_SIZE =  30
const TAB_SIZE =  Vector2(112, 34)
const FIELD_H =  32.0
const ROW_H =  36.0
const TEXT_SIZE =  15
const COLS =  [["房间", 0.0], ["地图", 240.0], ["模式", 110.0], ["人数", 90.0], ["状态", 170.0]]
const COL_GAP =  12
const ROW_PAD =  14.0
const SIDE_W =  408.0
const TILE_MIN =  196.0
const TILE_GAP =  8
const SCROLL_ROOM =  14.0
const BACK =  Vector2(150.0, 46.0)
const HOST =  Vector2(SIDE_W, 46.0)
const WARN =  Color(0.95, 0.45, 0.35)

var _name: LineEdit
var _address: LineEdit
var _join_port: LineEdit
var _host_port: LineEdit
var _players_pick: OptionButton
var _players_n =  Net.DEFAULT_PLAYERS
var _direct: Button
var _join: Button
var _host: Button
var _status: Label
var _status_slots: Array[HBoxContainer] = []
var _foots: Array[Control] = []
var _vis_pick: OptionButton
var _want_public =  true
var _room_field: LineEdit
var _host_pass: LineEdit
var _mod_text =  ""
var _rejoin =  Callable()
var _pw_retry =  false
var _pw: UIDialog
var _tab_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _tab =  TAB_SERVERS

var _rooms: VBoxContainer
var _rooms_head: Label
var _rooms_empty: Label
var _rooms_final =  false
var _room_search: LineEdit
var _open_button: Button
var _only_open =  false
var _room_group =  ButtonGroup.new()
var _room_key =  ""
var _room: Dictionary = {}
var _room_pic: Control
var _room_title: Label
var _room_body: VBoxContainer
var _room_none: Label
var _room_tag_row: HBoxContainer
var _room_desc: Label
var _room_facts: GridContainer
var _desc: LineEdit

var _maps_box: VBoxContainer
var _map_scroll: ScrollContainer
var _grids: Array[GridContainer] = []
var _search: LineEdit
var _map_group =  ButtonGroup.new()
var _map_rows: Array[Button] = []
var _chosen: Dictionary = {}
var _map_pic: Control
var _map_name: Label
var _map_meta: Label
var _by_name =  {}
var _match_mode =  false
var _mode_pick: OptionButton
var _bots_on =  true
var _bots_pick: OptionButton

var _refresh_t =  0.0
var _fetching =  false
var _busy =  false
var _relay_shown =  false
var _dl: UIDialog
var _dl_bar: UIMeter
var _dl_text: Label
var _md: UIDialog
var _md_bar: UIMeter
var _md_text: Label


func _ready() -> void :
	theme = UIStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop =  ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = BACKDROP
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margin =  MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", EDGE_X)
	margin.add_theme_constant_override("margin_right", EDGE_X)
	margin.add_theme_constant_override("margin_top", EDGE_TOP)
	margin.add_theme_constant_override("margin_bottom", EDGE_BOTTOM)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)

	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 28)
	head.custom_minimum_size.y = 48
	col.add_child(head)
	title_label = UIStyle.title("联机", TITLE_SIZE)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title_label)
	var tabs =  HBoxContainer.new()
	tabs.add_theme_constant_override("separation", -2)
	tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tabs)
	var tab_group =  ButtonGroup.new()
	for spec in [["服务器", TAB_SERVERS], ["开房", TAB_HOST]]:
		var t =  _key(str(spec[0]), TAB_SIZE, 16)
		t.toggle_mode = true
		t.button_group = tab_group
		t.focus_mode = Control.FOCUS_ALL
		var idx =  int(spec[1])
		t.pressed.connect( func() -> void : _show_tab(idx))
		tabs.add_child(t)
		_tab_buttons.append(t)
	head.add_child(_spacer())
	var who =  HBoxContainer.new()
	who.add_theme_constant_override("separation", 8)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(who)
	who.add_child(_text("名字", 14, UIStyle.TEXT_DIM, 700))
	_name = _edit_box(230)
	_name.max_length = 24
	who.add_child(_name)
	col.add_child(UIStyle.rule())

	var stack =  Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(stack)
	_pages = [_servers_page(), _host_page()]
	for p in _pages:
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(p)

	var foot =  HBoxContainer.new()
	foot.add_theme_constant_override("separation", 20)
	foot.custom_minimum_size.y = 52
	col.add_child(foot)
	back_button = MenuPage.slant("Back", "返回", "back.svg", BACK)
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_button.pressed.connect(close)
	foot.add_child(back_button)
	_status = _text("", 14, UIStyle.TEXT_DIM)
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_foots = [_servers_foot(), _host_foot()]
	for f in _foots:
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(f)
	_status_slots[TAB_SERVERS].add_child(_status)

	_load_prefs()
	Net.events.ended.connect(_on_ended)
	Net.events.map_needed.connect(_on_map_needed)
	Net.events.mods_needed.connect(_on_mods_needed)
	hide()


func _servers_page() -> Control:
	var split =  HBoxContainer.new()
	split.add_theme_constant_override("separation", 24)
	var page =  VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(page)
	split.add_child(_room_panel())
	var bar =  HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	page.add_child(bar)
	_room_search = _edit_box(280)
	_room_search.placeholder_text = "搜索房间或地图"
	_room_search.text_changed.connect( func(_t: String) -> void : _filter_rooms())
	bar.add_child(_room_search)
	_open_button = _option("只看可加入")
	_open_button.toggled.connect( func(on: bool) -> void :
		_only_open = on
		_filter_rooms())
	bar.add_child(_open_button)
	bar.add_child(_spacer())
	_rooms_head = _text("", 14, UIStyle.TEXT_DIM)
	_rooms_head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	bar.add_child(_rooms_head)
	var refresh =  _key("刷新", Vector2(64, FIELD_H), TEXT_SIZE)
	refresh.focus_mode = Control.FOCUS_ALL
	refresh.pressed.connect(_on_refresh)
	bar.add_child(refresh)

	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", COL_GAP)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head_pad =  MarginContainer.new()
	head_pad.add_theme_constant_override("margin_left", int(ROW_PAD))
	head_pad.add_theme_constant_override("margin_right", int(ROW_PAD + SCROLL_ROOM))
	head_pad.add_theme_constant_override("margin_top", 6)
	head_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_pad.add_child(head)
	page.add_child(head_pad)
	for c in COLS:
		var l =  _text(str(c[0]), 13, UIStyle.TEXT_DIM, 700)
		_cell(l, float(c[1]))
		head.add_child(l)

	var scroll =  ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	page.add_child(scroll)
	var list =  VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	_rooms = VBoxContainer.new()
	_rooms.add_theme_constant_override("separation", -2)
	_rooms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(_rooms)
	_rooms_empty = _text("没有房间", 15, UIStyle.TEXT_DIM, 700)
	_rooms_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rooms_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rooms_empty.custom_minimum_size = Vector2(0, 80)
	_rooms_empty.hide()
	list.add_child(_rooms_empty)
	var fit_head =  func() -> void :
		head_pad.add_theme_constant_override("margin_right", int(ROW_PAD + maxf(0.0, scroll.size.x - list.size.x)))
	list.resized.connect(fit_head)
	scroll.resized.connect(fit_head)
	return split


func _room_panel() -> Control:
	var side =  PanelContainer.new()
	side.custom_minimum_size.x = SIDE_W
	side.add_theme_stylebox_override("panel", UIStyle.plain_box(Color(0.0, 0.0, 0.0, 0.55), Color(1.0, 1.0, 1.0, 0.16), PAD, PAD))
	var box =  VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	side.add_child(box)
	_room_pic = _frame()
	_room_pic.custom_minimum_size = Vector2(0, roundf((SIDE_W - PAD * 2.0) * 9.0 / 16.0))
	box.add_child(_room_pic)
	_room_none = _text("没有选中的房间", 14, UIStyle.TEXT_DIM)
	_room_none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_none.custom_minimum_size.y = 60
	box.add_child(_room_none)
	_room_body = VBoxContainer.new()
	_room_body.add_theme_constant_override("separation", 8)
	box.add_child(_room_body)
	_room_title = _text("", 22, Color.WHITE, 700)
	_room_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_room_title.clip_text = true
	_room_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_body.add_child(_room_title)
	_room_tag_row = HBoxContainer.new()
	_room_tag_row.add_theme_constant_override("separation", 6)
	_room_tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room_body.add_child(_room_tag_row)
	_room_desc = _text("", TEXT_SIZE, UIStyle.TEXT)
	_room_desc.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_room_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_room_body.add_child(_room_desc)
	_room_body.add_child(UIStyle.rule())
	_room_facts = GridContainer.new()
	_room_facts.columns = 2
	_room_facts.add_theme_constant_override("h_separation", 16)
	_room_facts.add_theme_constant_override("v_separation", 10)
	_room_body.add_child(_room_facts)
	return side


func _servers_foot() -> Control:
	var bar =  PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UIStyle.plain_box(Color(0.0, 0.0, 0.0, 0.6), Color(1.0, 1.0, 1.0, 0.16), 14.0, 5.0))
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	row.add_child(_text("直连", 14, UIStyle.TEXT_DIM, 700))
	_address = _edit_box(220)
	_address.placeholder_text = "地址"
	_address.text_submitted.connect( func(_t: String) -> void : _on_join())
	row.add_child(_address)
	_join_port = _edit_box(76)
	_join_port.placeholder_text = "端口"
	_join_port.text_submitted.connect( func(_t: String) -> void : _on_join())
	row.add_child(_join_port)
	_direct = _key("加入", Vector2(64, FIELD_H), TEXT_SIZE)
	_direct.focus_mode = Control.FOCUS_ALL
	_direct.pressed.connect(_on_join)
	row.add_child(_direct)
	var slot =  HBoxContainer.new()
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gap =  MarginContainer.new()
	gap.add_theme_constant_override("margin_left", 12)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.add_child(slot)
	row.add_child(gap)
	_status_slots.append(slot)
	var foot =  HBoxContainer.new()
	foot.add_theme_constant_override("separation", 24)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(bar)
	_join = MenuPage.slant("Join", "加入", "play.png", HOST)
	_join.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_join.pressed.connect(_on_join_room)
	foot.add_child(_join)
	return foot


func _host_page() -> Control:
	var page =  HBoxContainer.new()
	page.add_theme_constant_override("separation", 24)
	var left =  VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(left)
	_search = _edit_box(280)
	_search.placeholder_text = "搜索地图…"
	_search.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_search.text_changed.connect( func(_t: String) -> void : _filter_maps())
	left.add_child(_search)
	_map_scroll = ScrollContainer.new()
	_map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_map_scroll.follow_focus = true
	_map_scroll.resized.connect(_fit_tiles)
	left.add_child(_map_scroll)
	_maps_box = VBoxContainer.new()
	_maps_box.add_theme_constant_override("separation", 8)
	_maps_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_scroll.add_child(_maps_box)

	var side =  PanelContainer.new()
	side.custom_minimum_size.x = SIDE_W
	side.add_theme_stylebox_override("panel", UIStyle.plain_box(Color(0.0, 0.0, 0.0, 0.55), Color(1.0, 1.0, 1.0, 0.16), PAD, PAD))
	page.add_child(side)
	var info =  VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	side.add_child(info)
	_map_pic = _frame()
	_map_pic.custom_minimum_size = Vector2(0, roundf((SIDE_W - PAD * 2.0) * 9.0 / 16.0))
	info.add_child(_map_pic)
	_map_name = _text("", 22, Color.WHITE, 700)
	_map_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_map_name.clip_text = true
	_map_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(_map_name)
	_map_meta = _text("", 13, UIStyle.TEXT_DIM)
	_map_meta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_map_meta.clip_text = true
	_map_meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(_map_meta)
	info.add_child(UIStyle.rule())

	_room_field = _edit_box(0)
	_room_field.max_length = NetNames.ROOM_MAX
	_room_field.custom_minimum_size.y = FIELD_H + 2.0
	_room_field.add_theme_font_override("font", UIStyle.font(700))
	_room_field.add_theme_font_size_override("font_size", 17)
	info.add_child(_setting("房间名", _room_field))
	_desc = _edit_box(0)
	_desc.max_length = NetLobby.DESC_MAX
	_desc.placeholder_text = Lang.t("可不填")
	info.add_child(_setting("简介", _desc))

	var grid =  GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	info.add_child(grid)
	_mode_pick = _pick(["沙盒", "对战"])
	_mode_pick.item_selected.connect( func(i: int) -> void : _set_mode(i == 1))
	grid.add_child(_setting("玩法", _mode_pick))
	var counts: Array[String] = []
	for n in range(2, Net.MAX_PLAYERS + 1):
		counts.append(str(n))
	_players_pick = _pick(counts)
	_players_pick.item_selected.connect( func(i: int) -> void : _set_players(i + 2))
	grid.add_child(_setting("人数", _players_pick))
	_bots_pick = _pick(["补位", "关"])
	_bots_pick.item_selected.connect( func(i: int) -> void : _set_bots(i == 0))
	grid.add_child(_setting("机器人", _bots_pick))
	_vis_pick = _pick(["显示", "不显示"])
	_vis_pick.item_selected.connect( func(i: int) -> void : _want_public = i == 0)
	grid.add_child(_setting("服务器列表", _vis_pick))
	_host_pass = _edit_box(0)
	_host_pass.secret = true
	_host_pass.max_length = 32
	grid.add_child(_setting("密码", _host_pass))
	_host_port = _edit_box(0)
	grid.add_child(_setting("端口", _host_port))

	var fill =  Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(fill)
	var addrs =  _local_addresses()
	var al =  _text(Lang.t("本机地址") + "  " + (addrs if addrs != "" else "—"), 13, UIStyle.TEXT_DIM)
	al.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	al.clip_text = true
	al.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(al)
	return page


func _setting(key: String, ctl: Control) -> VBoxContainer:
	var box =  VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_text(key, 13, UIStyle.TEXT_DIM, 700))
	ctl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(ctl)
	return box


func _pick(items: Array) -> OptionButton:
	var o =  OptionButton.new()
	o.theme_type_variation = "PlainOption"
	o.custom_minimum_size.y = FIELD_H + 2.0
	o.focus_mode = Control.FOCUS_ALL
	o.clip_text = true
	o.fit_to_longest_item = false
	o.alignment = HORIZONTAL_ALIGNMENT_LEFT
	o.add_theme_font_size_override("font_size", TEXT_SIZE)
	for t in items:
		o.add_item(str(t))
	o.get_popup().add_theme_font_size_override("font_size", TEXT_SIZE + 1)
	return o


func _host_foot() -> Control:
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	var slot =  HBoxContainer.new()
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot)
	_status_slots.append(slot)
	_host = MenuPage.slant("Host", "开房", "play.png", HOST)
	_host.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_host.pressed.connect(_on_host)
	row.add_child(_host)
	return row


func _mod_rules() -> bool:
	var odd =  ModSync.strangers(Mods.active())
	_vis_pick.disabled = not odd.is_empty()
	_vis_pick.select(1 if not odd.is_empty() or not _want_public else 0)
	_host_pass.placeholder_text = Lang.t("必须设置密码" if not odd.is_empty() else "不设密码")
	if odd.is_empty():
		_mod_text = ""
		return false
	var names =  PackedStringArray()
	for p in odd:
		names.append(p.label())
	_mod_text = Lang.t("已启用非创意工坊来源的模组（%s），只能创建非公开房间，且必须设置密码。") % "、".join(names)
	return true


func _show_tab(idx: int) -> void :
	if idx == TAB_HOST and _vis_pick != null:
		_mod_rules()
		_room_field.placeholder_text = Net.local_name if _name.text.strip_edges() == "" else _name.text.strip_edges()
	_tab = idx
	for i in _pages.size():
		_pages[i].visible = i == idx
		_foots[i].visible = i == idx
		_tab_buttons[i].set_pressed_no_signal(i == idx)
		_tab_buttons[i].z_index = 1 if i == idx else 0
	if _status.get_parent() != _status_slots[idx]:
		_status.reparent(_status_slots[idx], false)


func _on_refresh() -> void :
	_refresh()
	_fill_maps()


func _refresh() -> void :
	if _fetching:
		return
	_fetching = true
	_refresh_t = 0.0
	_rooms_head.text = Lang.t("在线房间") + " · …"
	NetLobby.find(self, _on_rooms)


func _on_rooms(rooms: Array, ok: bool, final: bool) -> void :
	if final:
		_fetching = false
	if not is_inside_tree():
		return
	for c in _rooms.get_children():
		_rooms.remove_child(c)
		c.queue_free()
	if final:
		var n =  "%d" % rooms.size() if ok or not rooms.is_empty() else Lang.t("离线")
		if NetLobby.closed:
			n = Lang.t("仅局域网") + " · %d" % rooms.size()
		_rooms_head.text = Lang.t("在线房间") + " · " + n
	_rooms_final = final
	for r in rooms:
		if r is Dictionary:
			_rooms.add_child(_room_row(r))
	_filter_rooms()


func _filter_rooms() -> void :
	var q =  _room_search.text.strip_edges().to_lower()
	var keep: Button = null
	var first: Button = null
	var shown =  0
	for c in _rooms.get_children():
		var b =  c as Button
		if b == null:
			continue
		b.visible = (q == "" or str(b.get_meta("find", "")).contains(q)) and ( not _only_open or bool(b.get_meta("open", false)))
		if not b.visible:
			continue
		shown += 1
		if first == null:
			first = b
		if str(b.get_meta("key", "")) == _room_key:
			keep = b
	_rooms_empty.text = "没有房间" if _rooms.get_child_count() == 0 else "没有符合条件的房间"
	_rooms_empty.visible = _rooms_final and shown == 0
	var pick =  keep if keep != null else first
	if pick != null:
		if pick.button_pressed:
			_show_room(pick.get_meta("room", {}))
		else:
			pick.button_pressed = true
	else:
		_show_room({})


func _room_row(r: Dictionary) -> Button:
	var b =  _row_button(ROW_H)
	b.button_group = _room_group
	b.set_meta("room", r)
	b.set_meta("key", _key_of(r))
	b.set_meta("find", (_room_name(r) + " " + str(r.get("map", ""))).to_lower())
	b.set_meta("open", _room_state(r) == "")
	var row =  HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = ROW_PAD
	row.offset_right = - ROW_PAD
	row.add_theme_constant_override("separation", COL_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var name_cell =  HBoxContainer.new()
	name_cell.add_theme_constant_override("separation", 8)
	name_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cell(name_cell, 0.0)
	row.add_child(name_cell)
	for t in _room_tags(r):
		name_cell.add_child(_tag(str(t[0]), bool(t[1])))
	var title =  _text(_room_name(r), TEXT_SIZE, Color.WHITE, 700)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_cell(title, 0.0)
	name_cell.add_child(title)
	var state =  _room_state(r)
	var full =  int(r.get("players", 0)) >= int(r.get("max", 0))
	var map_l =  _text(str(r.get("map", "")), 14, UIStyle.TEXT)
	map_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var players =  _text("%d / %d" % [int(r.get("players", 0)), int(r.get("max", 0))], 14, UIStyle.TEXT_DIM if full else UIStyle.TEXT)
	players.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var cells: Array[Label] = [map_l, _text(_mode_name(r), 14, UIStyle.TEXT), players, 
		_text(_state_text(r), 14, UIStyle.TEXT_DIM if state != "" else UIStyle.TEXT)]
	cells[3].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for i in cells.size():
		_cell(cells[i], float(COLS[i + 1][1]))
		row.add_child(cells[i])
	b.toggled.connect( func(on: bool) -> void :
		b.z_index = 1 if on else 0
		if on:
			_show_room(r))
	b.gui_input.connect( func(ev: InputEvent) -> void :
		var mb =  ev as InputEventMouseButton
		if mb != null and mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
			_show_room(r)
			_on_join_room())
	return b


func _show_room(r: Dictionary) -> void :
	_room = r
	_room_key = _key_of(r) if not r.is_empty() else _room_key
	_room_picture(_room_pic, r)
	_room_body.visible = not r.is_empty()
	_room_none.visible = r.is_empty()
	if r.is_empty():
		_set_join("加入", true)
		return
	_room_title.text = _room_name(r)
	_clear(_room_tag_row)
	for t in _room_tags(r):
		_room_tag_row.add_child(_tag(str(t[0]), bool(t[1])))
	_room_tag_row.visible = _room_tag_row.get_child_count() > 0
	var desc =  str(r.get("desc", "")).strip_edges()
	if not Moderation.check(desc, 80):
		desc = ""
	_room_desc.text = desc
	_room_desc.visible = desc != ""
	_clear(_room_facts)
	_fact("地图", str(r.get("map", "")))
	_fact("模式", Lang.t(_mode_name(r)))
	_fact("人数", "%d / %d" % [int(r.get("players", 0)), int(r.get("max", 0))])
	_fact("状态", _state_text(r))
	var state =  _room_state(r)
	_set_join("加入" if state == "" else state, state != "" or _busy)


func _fact(key: String, value: String) -> void :
	var k =  _text(key, 14, UIStyle.TEXT_DIM)
	k.custom_minimum_size.x = 64
	_room_facts.add_child(k)
	var v =  _text(value, TEXT_SIZE, Color.WHITE)
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_facts.add_child(v)


func _set_join(text: String, off: bool) -> void :
	var label =  _join.get_node_or_null("Text") as Label
	if label != null:
		label.text = text
	_join.disabled = off
	_join.modulate.a = 0.45 if off else 1.0


func _needs_map(r: Dictionary) -> bool:
	var h =  str(r.get("mh", ""))
	return not bool(r.get("mb", true)) and h != "" and not NetMaps.known(h)


func _state_text(r: Dictionary) -> String:
	var state =  _room_state(r)
	if state != "":
		return Lang.t(state)
	if _needs_map(r):
		return Lang.t("需下载") + " " + NetMaps.size_text(int(r.get("msz", 0)))
	return Lang.t("可加入")


func _mode_name(r: Dictionary) -> String:
	match str(r.get("mode", "")):
		"match":
			return "对战"
		"fps":
			return "FPS"
	return "沙盒"


func _room_state(r: Dictionary) -> String:
	if int(r.get("ver", 0)) != NetBuild.id():
		return "版本不同"
	if bool(r.get("locked", false)):
		return "已锁定"
	if int(r.get("players", 0)) >= int(r.get("max", 0)):
		return "已满"
	return ""


func _room_tags(r: Dictionary) -> Array:
	if bool(r.get("official", false)):
		return [["官方", true]]
	if bool(r.get("local", false)):
		return [["局域网", false]]
	return []


func _room_name(r: Dictionary) -> String:
	return WordFilter.other(str(r.get("name", "")))


static func _key_of(r: Dictionary) -> String:
	var id =  str(r.get("id", ""))
	return id if id != "" else "%s:%d" % [str(r.get("ip", "")), int(r.get("port", 0))]


func _on_join_room() -> void :
	if _room.is_empty() or _room_state(_room) != "":
		return
	var official =  bool(_room.get("official", false))
	var room =  "" if official or bool(_room.get("local", false)) else str(_room.get("id", ""))
	_join_room(str(_room.get("ip", "")), int(_room.get("port", Net.DEFAULT_PORT)), room)


func _join_room(ip: String, port: int, room: String) -> void :
	if _busy or ip == "":
		return
	if not _pw_retry:
		Net.join_password = ""
	_pw_retry = false
	_save_prefs()
	_apply_name()
	Net.address = ip
	Net.port = port
	_rejoin = _join_room.bind(ip, port, room)
	_set_busy(true)
	_status.add_theme_color_override("font_color", UIStyle.TEXT_DIM)
	_status.text = Lang.t("连接中 %s:%d") % [ip, port]
	_relay_shown = false
	var err =  Net.join_room(ip, port, room) if room != "" else Net.join()
	if err != OK:
		_on_ended(Net.last_error)


func _set_busy(on: bool) -> void :
	_busy = on
	_direct.disabled = on
	_show_room(_room)


func _fill_maps() -> void :
	MapCatalog.refresh()
	_by_name.clear()
	_clear(_maps_box)
	_map_rows.clear()
	_grids.clear()
	var entries =  MapCatalog.entries()
	for e in entries:
		_by_name[str(e.name)] = e
	var want =  str(_chosen.get("id", MapCatalog.current().id))
	var groups =  []
	if _match_mode:
		var fights =  []
		for id in MatchMaps.ORDER:
			var me =  MapCatalog.find(str(id))
			if not me.is_empty():
				fights.append(me)
		groups.append(["对战地图", fights])
	else:
		for builtin in [true, false]:
			var some =  []
			for e in entries:
				if bool(e.builtin) == builtin:
					some.append(e)
			groups.append(["内置地图" if builtin else "自定义地图", some])
	var pick: Button = null
	var first: Button = null
	for g in groups:
		var items: Array = g[1]
		var head =  _text("%s  %d" % [Lang.t(str(g[0])), items.size()], 13, UIStyle.TEXT_DIM, 700)
		head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_maps_box.add_child(head)
		if items.is_empty():
			var none =  _text("无", 14, UIStyle.TEXT_DIM)
			none.custom_minimum_size = Vector2(0, 32)
			_maps_box.add_child(none)
			continue
		var grid =  GridContainer.new()
		grid.add_theme_constant_override("h_separation", TILE_GAP)
		grid.add_theme_constant_override("v_separation", TILE_GAP)
		_maps_box.add_child(grid)
		_grids.append(grid)
		for e: Dictionary in items:
			var t =  _map_tile(e)
			grid.add_child(t)
			_map_rows.append(t)
			if first == null:
				first = t
			if str(e.id) == want:
				pick = t
	_fit_tiles()
	if pick == null:
		pick = first
	if pick != null:
		pick.button_pressed = true
	_filter_maps()


func _map_tile(e: Dictionary) -> Button:
	var b =  _row_button(0.0)
	b.button_group = _map_group
	b.set_meta("name", str(e.name))
	var box =  VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 4
	box.offset_top = 4
	box.offset_right = -4
	box.offset_bottom = -2
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var pic =  _frame()
	_set_picture(pic, e)
	box.add_child(pic)
	b.set_meta("pic", pic)
	var l =  _text(str(e.name), 13, Color.WHITE)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(l)
	b.toggled.connect( func(on: bool) -> void :
		b.z_index = 1 if on else 0
		if on:
			_show_map(e))
	return b


func _fit_tiles() -> void :
	if _map_scroll == null:
		return
	var w =  _map_scroll.size.x - SCROLL_ROOM
	if w < TILE_MIN:
		return
	var cols =  maxi(1, floori((w + TILE_GAP) / (TILE_MIN + TILE_GAP)))
	var tw =  floorf((w - TILE_GAP * (cols - 1)) / cols)
	var ph =  roundf((tw - 8.0) * 9.0 / 16.0)
	for g in _grids:
		g.columns = cols
	for b in _map_rows:
		b.custom_minimum_size = Vector2(tw, ph + 30.0)
		(b.get_meta("pic") as Control).custom_minimum_size = Vector2(0, ph)


func _filter_maps() -> void :
	var q =  _search.text.strip_edges().to_lower()
	for b in _map_rows:
		b.visible = q == "" or str(b.get_meta("name", "")).to_lower().contains(q)


func _show_map(e: Dictionary) -> void :
	_chosen = e
	_set_picture(_map_pic, e)
	_map_name.text = str(e.name)
	var s =  MapCatalog.summary(e)
	var meta =  PackedStringArray([Lang.t(MapCatalog.kind_name(e)), "%d × %d m" % [roundi(s.size.x), roundi(s.size.y)]])
	if _match_mode and MatchMaps.has(str(e.id)):
		var names =  PackedStringArray()
		for f in MatchMaps.formats(str(e.id)):
			names.append(Lang.t(str(Match.FORMAT_NAMES.get(str(f), str(f)))))
		meta.append(Lang.t("对战") + " " + " / ".join(names))
	_map_meta.text = "  ·  ".join(meta)


func _entry_named(map_name: String) -> Dictionary:
	if _by_name.is_empty():
		for e in MapCatalog.entries():
			_by_name[str(e.name)] = e
	return _by_name.get(map_name, {})


func _frame() -> Control:
	var f =  Panel.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.055, 0.065)
	f.add_theme_stylebox_override("panel", sb)
	f.clip_contents = true
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f


func _set_picture(f: Control, e: Dictionary) -> void :
	_clear(f)
	if e.is_empty():
		return
	var tex =  MapCatalog.thumbnail(e)
	if tex != null:
		var r =  TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(r)
	else:
		var plan =  MapPlan.new()
		plan.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.add_child(plan)
		plan.plan = MapCatalog.plan(e)


func _room_picture(f: Control, r: Dictionary) -> void :
	var h =  str(r.get("mh", ""))
	f.set_meta("cover_for", h)
	if r.is_empty() or h == "" or bool(r.get("mb", true)):
		_set_picture(f, _entry_named(str(r.get("map", ""))) if not r.is_empty() else {})
		return
	var local =  NetMaps.local_entry(h)
	if not local.is_empty():
		_set_picture(f, local)
		return
	_clear(f)
	var shown =  [false]
	NetMaps.cover(h, self, func(tex: Texture2D) -> void :
		if not is_instance_valid(f) or str(f.get_meta("cover_for", "")) != h:
			return
		shown[0] = true
		_clear(f)
		var t =  TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(t))
	if shown[0]:
		return
	var cached: Variant = NetMaps.cached_map(h)
	if cached is Dictionary:
		var plan =  MapPlan.new()
		plan.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.add_child(plan)
		plan.map = cached


func _on_map_needed() -> void :
	_close_download()
	_dl = UIDialog.new("下载地图")
	_dl.text("即将下载未知来源的地图资源")
	_dl.row("地图", Net.map_name).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_dl.row("大小", NetMaps.size_text(Net.map_size))
	_dl.add_button("下载", _on_download, true)
	_dl.add_button("取消", _on_download_cancel)
	add_child(_dl)


func _on_download() -> void :
	if not is_instance_valid(_dl) or not Net.map_waiting:
		return
	Net.request_map()
	_dl.clear_content()
	_dl.clear_buttons()
	_dl.row("地图", Net.map_name).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_dl_bar = UIMeter.new()
	_dl_bar.custom_minimum_size = Vector2(0, 22)
	_dl_bar.ghost = false
	_dl_bar.busy = true
	_dl.content.add_child(_dl_bar)
	_dl_bar.set_value(0.0, true)
	_dl_text = _dl.row("已下载", "")
	_dl_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_dl.add_button("取消", _on_download_cancel).grab_focus()
	_status.add_theme_color_override("font_color", UIStyle.TEXT_DIM)
	_status.text = Lang.t("下载地图")


func _on_download_cancel() -> void :
	_close_download()
	Net.leave("")


func _on_mods_needed() -> void :
	_close_mods()
	_md = UIDialog.new("该房间已启用模组", 600.0)
	_md.text("正在查询创意工坊…", 16, UIStyle.TEXT_DIM)
	_md.add_button("取消", _on_mods_cancel)
	add_child(_md)
	ModSync.resolve(self, _show_mods)


func _show_mods() -> void :
	if not is_instance_valid(_md) or not Net.mods_waiting:
		return
	_md.clear_content()
	_md.clear_buttons()
	_md.text("房主启用了以下模组，你尚未安装或版本不同，需从创意工坊下载后才能加入。这些模组仅在本房间内启用，不会更改你的模组设置。", 16, UIStyle.TEXT_DIM)
	var total =  0
	for row: Array in ModSync.missing:
		var s =  ModSync.status_of(row)
		var ok =  bool(s.ok)
		var label =  _md.row("%s  %s" % [str(row[3]), str(row[1])], NetMaps.size_text(int(s.size)) if ok else str(s.why), 
			UIStyle.TEXT if ok else Color(0.95, 0.45, 0.35))
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		total += int(s.get("size", 0))
	var have =  ModSync.wanted.size() - ModSync.missing.size()
	if have > 0:
		_md.row("已安装", str(have)).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if ModSync.can_fetch():
		var go =  _md.add_button(Lang.t("下载并进入") + Lang.t("（%s）") % NetMaps.size_text(total), _on_mods_download, true)
		go.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		go.grab_focus()
	else:
		_md.text("部分模组在创意工坊中不存在，或房主使用了修改版本，无法加入该房间。", 16, Color(0.95, 0.45, 0.35))
	_md.add_button("取消", _on_mods_cancel)


func _on_mods_download() -> void :
	if not is_instance_valid(_md) or not Net.mods_waiting:
		return
	_md.clear_content()
	_md.clear_buttons()
	_md.text("从创意工坊下载模组", 16, UIStyle.TEXT_DIM)
	_md_bar = UIMeter.new()
	_md_bar.custom_minimum_size = Vector2(0, 22)
	_md_bar.ghost = false
	_md_bar.busy = true
	_md.content.add_child(_md_bar)
	_md_bar.set_value(0.0, true)
	_md_text = _md.row("已下载", "")
	_md_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_md.add_button("取消", _on_mods_cancel).grab_focus()
	ModSync.download(self, _mods_done)


func _mods_done(err: String) -> void :
	if not is_instance_valid(_md):
		return
	if err == "":
		_close_mods()
		Net.mods_ready()
		return
	_md_bar = null
	_md_text = null
	_md.clear_content()
	_md.clear_buttons()
	_md.text(err, 16, Color(0.95, 0.45, 0.35), true)
	_md.add_button("取消", _on_mods_cancel).grab_focus()


func _on_mods_cancel() -> void :
	ModSync.cancel()
	_close_mods()
	Net.leave("")


func _close_mods() -> void :
	if is_instance_valid(_md):
		_md.dismiss()
	_md = null
	_md_bar = null
	_md_text = null


func _ask_password(reason: String) -> void :
	if is_instance_valid(_pw):
		_pw.dismiss()
	_pw = UIDialog.new("房间密码", 480.0)
	_pw.text(reason, 16, Color(1.0, 0.75, 0.4) if reason == Net.BAD_PASS or reason == Lang.t(Net.BAD_PASS) else UIStyle.TEXT_DIM)
	var edit =  _field(0)
	edit.secret = true
	edit.max_length = 32
	_pw.content.add_child(edit)
	var go =  func() -> void :
		Net.join_password = edit.text.strip_edges()
		_pw.dismiss()
		_set_busy(false)
		_pw_retry = true
		_rejoin.call()
	edit.text_submitted.connect( func(_t: String) -> void : go.call())
	_pw.add_button("进入", go, true)
	_pw.add_button("取消", func() -> void : _pw.dismiss())
	add_child(_pw)
	edit.grab_focus.call_deferred()


func _close_download() -> void :
	if is_instance_valid(_dl):
		_dl.dismiss()
	_dl = null
	_dl_bar = null
	_dl_text = null


func _process(dt: float) -> void :
	if is_instance_valid(_md_bar):
		_md_bar.set_value(ModSync.progress())
		_md_text.text = "%d / %d" % [ModSync.done_n, ModSync.missing.size()]
	if is_instance_valid(_dl_bar):
		var done =  not Net.map_loading and Net.map_got >= Net.map_size
		_dl_bar.set_value(1.0 if done else Net.map_progress())
		_dl_bar.busy = not done
		_dl_text.text = "%s / %s" % [NetMaps.size_text(Net.map_got), NetMaps.size_text(Net.map_size)]
	if not visible:
		return
	if not _relay_shown and Net.via_relay():
		_relay_shown = true
		_status.text += "  ·  " + Lang.t("中转")
	_refresh_t += dt
	if _refresh_t >= REFRESH_EVERY:
		_refresh()


static func _panel(bg: Color = UIStyle.PANEL_FILL) -> PanelContainer:
	var p =  PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = UIStyle.PANEL_EDGE
	sb.set_border_width_all(UIStyle.BOX_LINE)
	sb.set_content_margin_all(PAD)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func _section(text: String) -> HBoxContainer:
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l =  UIStyle.label(text, 15, UIStyle.TEXT_DIM, 700)
	row.add_child(l)
	var r =  UIStyle.rule()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(r)
	return row


func _text(text: String, size: int, color: Color = UIStyle.TEXT, weight: int = 400) -> Label:
	var l =  UIStyle.label(text, size, color, weight)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _cell(c: Control, width: float) -> void :
	if width > 0.0:
		c.custom_minimum_size.x = width
	else:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l =  c as Label
	if l != null:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _edit_box(width: int) -> LineEdit:
	var e =  LineEdit.new()
	e.theme_type_variation = "PlainField"
	e.custom_minimum_size = Vector2(width, FIELD_H)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e.add_theme_font_size_override("font_size", TEXT_SIZE)
	e.add_theme_stylebox_override("normal", UIStyle.plain_box(UIStyle.PLAIN_FILL, UIStyle.PLAIN_EDGE, 10.0, 1.0))
	e.add_theme_stylebox_override("focus", UIStyle.plain_box(UIStyle.PLAIN_FILL, Color.WHITE, 10.0, 1.0))
	return e


func _key(text: String, size: Vector2, font_size: int) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "PlainKey"
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", font_size)
	return b


func _option(text: String) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "PlainOption"
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, FIELD_H)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 14)
	return b


func _row_button(h: float) -> Button:
	var b =  Button.new()
	b.set_meta(&"fx", true)
	b.theme_type_variation = "PlainTile"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, h)
	b.mouse_entered.connect( func() -> void : b.z_index = 2)
	b.mouse_exited.connect( func() -> void : b.z_index = 1 if b.button_pressed else 0)
	return b


func _tag(text: String, strong: bool) -> PanelContainer:
	var p =  PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb =  UIStyle.plain_box(Color(0, 0, 0, 0), Color(1.0, 1.0, 1.0, 0.75 if strong else 0.35), 6.0, 0.0)
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_text(text, 12, Color.WHITE if strong else UIStyle.TEXT))
	return p


func _spacer() -> Control:
	var c =  Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _well() -> StyleBoxFlat:
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.015, 0.017, 0.02, 0.95)
	sb.border_color = UIStyle.BOX_EDGE
	sb.set_border_width_all(2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func _field(width: int) -> LineEdit:
	var e =  LineEdit.new()
	e.custom_minimum_size = Vector2(width, 44)
	e.add_theme_font_size_override("font_size", 19)
	e.add_theme_font_override("font", UIStyle.font(500))
	e.add_theme_color_override("font_placeholder_color", Color(UIStyle.TEXT_DIM, 0.6))
	var normal =  _well()
	e.add_theme_stylebox_override("normal", normal)
	var focus =  normal.duplicate() as StyleBoxFlat
	focus.border_color = UIStyle.ACCENT
	focus.draw_center = false
	e.add_theme_stylebox_override("focus", focus)
	return e


static func _small_button(text: String) -> Button:
	var b =  Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(44, 44)
	b.add_theme_font_size_override("font_size", 20)
	return b


static func _clear(n: Node) -> void :
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _set_players(n: int) -> void :
	_players_n = clampi(n, 2, Net.MAX_PLAYERS)
	_players_pick.select(_players_n - 2)


func _local_addresses() -> String:
	var v6: Array[String] = []
	for a in IP.get_local_addresses():
		if a.contains(":") and (a.begins_with("2") or a.begins_with("3")) and not a.begins_with("2001:0:"):
			v6.append(a)
	return "   ".join(NetLobby.local_ipv4().slice(0, 3) + v6.slice(0, 1))


func _opening() -> void :
	_name.text = saved_name()
	_busy = false
	_direct.disabled = false
	_host.disabled = false
	_show_tab(_tab)
	_fill_maps()
	_refresh()
	_status.text = Net.last_error
	_status.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))


func _closing() -> void :
	_save_prefs()


func _initial_focus() -> Control:
	return _tab_buttons[_tab]


func _load_prefs() -> void :
	var cfg =  ConfigFile.new()
	cfg.load(PREFS)
	_name.text = str(cfg.get_value("net", "name", "玩家"))
	_address.text = str(cfg.get_value("net", "address", ""))
	_join_port.text = str(cfg.get_value("net", "join_port", Net.DEFAULT_PORT))
	_host_port.text = str(cfg.get_value("net", "host_port", Net.DEFAULT_PORT))
	_desc.text = str(cfg.get_value("net", "desc", ""))
	_set_players(int(cfg.get_value("net", "players", Net.DEFAULT_PLAYERS)))
	_want_public = bool(cfg.get_value("net", "public", true))
	_vis_pick.select(0 if _want_public else 1)
	_room_field.text = str(cfg.get_value("net", "room", ""))
	_tab = clampi(int(cfg.get_value("net", "tab", TAB_SERVERS)), TAB_SERVERS, TAB_HOST)
	_match_mode = bool(cfg.get_value("net", "match", false))
	_mode_pick.select(1 if _match_mode else 0)
	_bots_on = bool(cfg.get_value("net", "bots", true))
	_sync_bots()
	_only_open = bool(cfg.get_value("net", "only_open", false))
	_open_button.set_pressed_no_signal(_only_open)


func _save_prefs() -> void :
	var cfg =  ConfigFile.new()
	cfg.set_value("net", "name", _name.text.strip_edges())
	cfg.set_value("net", "address", _address.text.strip_edges())
	cfg.set_value("net", "join_port", _port_of(_join_port))
	cfg.set_value("net", "host_port", _port_of(_host_port))
	cfg.set_value("net", "desc", _desc.text.strip_edges())
	cfg.set_value("net", "players", _players_n)
	cfg.set_value("net", "public", _want_public)
	cfg.set_value("net", "room", _room_field.text.strip_edges())
	cfg.set_value("net", "tab", _tab)
	cfg.set_value("net", "match", _match_mode)
	cfg.set_value("net", "bots", _bots_on)
	cfg.set_value("net", "only_open", _only_open)
	cfg.save(PREFS)


static func saved_name() -> String:
	var cfg =  ConfigFile.new()
	cfg.load(PREFS)
	return str(cfg.get_value("net", "name", "玩家"))


static func store_name(n: String) -> void :
	var cfg =  ConfigFile.new()
	cfg.load(PREFS)
	cfg.set_value("net", "name", n.strip_edges())
	cfg.save(PREFS)


static func _port_of(e: LineEdit) -> int:
	var p =  int(e.text.strip_edges())
	return p if p > 0 and p < 65536 else Net.DEFAULT_PORT


func _apply_name() -> void :
	var n =  _name.text.strip_edges()
	Net.local_name = n if n != "" else "玩家"


func _set_mode(on: bool) -> void :
	if on == _match_mode:
		return
	_match_mode = on
	_save_prefs()
	_sync_bots()
	_fill_maps()


func _set_bots(on: bool) -> void :
	_bots_on = on
	_save_prefs()
	_sync_bots()


func _sync_bots() -> void :
	_bots_pick.disabled = not _match_mode
	_bots_pick.select(0 if _bots_on else 1)


func _on_host() -> void :
	if _host.disabled:
		return
	if _chosen.is_empty():
		_status.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))
		_status.text = Lang.t("请先选择地图")
		return
	var desc =  _desc.text.strip_edges()
	if desc != "" and not Moderation.check(desc, NetLobby.DESC_MAX):
		_status.add_theme_color_override("font_color", WARN)
		_status.text = Lang.t("简介里有不允许的内容")
		return
	var odd =  _mod_rules()
	if odd and _host_pass.text.strip_edges() == "":
		_ask_host_password()
		return
	Net.room_password = _host_pass.text.strip_edges()
	_host.disabled = true
	_save_prefs()
	_apply_name()
	Net.port = _port_of(_host_port)
	Net.max_players = _players_n
	NetLobby.public_room = _want_public and not odd
	var room =  _room_field.text.strip_edges()
	NetLobby.room_name = room if room != "" else Net.local_name
	NetLobby.room_desc = desc
	Match.wanted = _match_mode and MatchMaps.has(str(_chosen.id))
	Match.bots_pick = (1 if _bots_on else 0) if Match.wanted else -1
	Net.wants_host = true
	Net.last_error = ""
	MapCatalog.choose(str(_chosen.id))
	host_requested.emit(_chosen)


func _ask_host_password() -> void :
	if is_instance_valid(_pw):
		_pw.dismiss()
	_pw = UIDialog.new("房间密码", 520.0)
	_pw.text(_mod_text, 16, Color(1.0, 0.75, 0.4), true)
	var edit =  _field(0)
	edit.secret = true
	edit.max_length = 32
	edit.placeholder_text = Lang.t("输入房间密码")
	_pw.content.add_child(edit)
	var warn =  UIStyle.label("", 15, Color(0.95, 0.45, 0.35))
	_pw.content.add_child(warn)
	var go =  func() -> void :
		var p =  edit.text.strip_edges()
		if p == "":
			warn.text = Lang.t("启用未验证的模组时必须设置密码")
			edit.grab_focus()
			return
		_host_pass.text = p
		_pw.dismiss()
		_on_host()
	edit.text_submitted.connect( func(_t: String) -> void : go.call())
	_pw.add_button("开房", go, true)
	_pw.add_button("取消", func() -> void : _pw.dismiss())
	add_child(_pw)
	edit.grab_focus.call_deferred()


func _on_join() -> void :
	var to =  _address.text.strip_edges()
	if to == "" or _busy:
		return
	if not _pw_retry:
		Net.join_password = ""
	_pw_retry = false
	_save_prefs()
	_apply_name()
	Net._split_address(to)
	if not to.contains("]:") and to.count(":") != 1:
		Net.port = _port_of(_join_port)
	_rejoin = _on_join
	_set_busy(true)
	_status.add_theme_color_override("font_color", UIStyle.TEXT_DIM)
	_status.text = Lang.t("连接中 %s:%d") % [Net.address, Net.port]
	Net.relay_room = ""
	if Net.join() != OK:
		_on_ended(Net.last_error)


func _on_ended(reason: String) -> void :
	if not is_inside_tree():
		return
	_close_download()
	_close_mods()
	if (reason == Net.NEED_PASS or reason == Net.BAD_PASS or reason == Lang.t(Net.NEED_PASS) or reason == Lang.t(Net.BAD_PASS)) and _rejoin.is_valid():
		_ask_password(reason)
	_set_busy(false)
	_status.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))
	_status.text = reason
