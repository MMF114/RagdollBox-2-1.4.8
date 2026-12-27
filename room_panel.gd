class_name RoomPanel
extends MenuPage

const PAD =  22.0
const ROW_H =  40.0
const TOUCH_ROW_H =  52.0
const CTRL_W =  260.0
const BLOCK_GAP =  56
const GROUP_GAP =  22
const KIT_GAP =  20
const KIT_COLS =  [240.0, 170.0, 210.0, 210.0, 210.0, 130.0]
const FILL =  Color(0.0, 0.0, 0.0, 0.86)
const EDGE =  Color(1.0, 1.0, 1.0, 0.2)
const DANGER =  Color(0.95, 0.42, 0.34)
const ROOM =  0
const TABS =  [["权限", "perm.svg"], ["装备", "weapons.svg"], ["成员", "ws_user.svg"], ["房间", "room.svg"]]

var _tabs_row: HBoxContainer
var _tabs: Array[Button] = []
var _stack: Control
var _pages =  {}
var _page =  "权限"
var _refreshers: Array[Callable] = []
var _grids: Array[RoomPermGrid] = []
var _pings =  {}
var _summary: Label
var _legend: Control
var _sig =  ""
var _blocks =  0
var _ping_t =  0.0
var _row_h =  TOUCH_ROW_H if OS.has_feature("mobile") else ROW_H
var _active_row: PanelContainer


func _ready() -> void :
	_build_page("房间")
	header_extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_extra.add_theme_constant_override("separation", 10)
	_tabs_row = HBoxContainer.new()
	_tabs_row.add_theme_constant_override("separation", 10)
	header_extra.add_child(_tabs_row)
	var push =  Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_extra.add_child(push)
	_summary = UIStyle.title("", 26, UIStyle.TEXT_DIM)
	_summary.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_summary.size_flags_vertical = Control.SIZE_SHRINK_END
	header_extra.add_child(_summary)

	var panel =  PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.ink_panel(FILL, EDGE, PAD))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	_stack = Control.new()
	_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(_stack)
	_stack.resized.connect(_on_resized)

	_legend = _make_legend()
	footer_left.add_child(_legend)
	slant_back()
	Net.events.rules_changed.connect(_on_changed)
	Net.events.peers_changed.connect(_on_changed)
	hide()


func _exit_tree() -> void :
	if Net.events.rules_changed.is_connected(_on_changed):
		Net.events.rules_changed.disconnect(_on_changed)
	if Net.events.peers_changed.is_connected(_on_changed):
		Net.events.peers_changed.disconnect(_on_changed)


func _host() -> bool:
	return Net.is_host()


func _opening() -> void :
	_page = "权限" if _host() else "成员"
	_sig = ""
	_rebuild()


func _initial_focus() -> Control:
	for t in _tabs:
		if t.button_pressed:
			return t
	return back_button


func _on_changed() -> void :
	if not visible:
		return
	if _signature() != _sig:
		_rebuild()
		return
	for r in _refreshers:
		r.call()
	_sync_cols()


func _on_resized() -> void :
	if visible and _want_blocks() != _blocks:
		_rebuild()


func _process(dt: float) -> void :
	if not visible:
		return
	_summary.text = "%s   %d/%d" % [WordFilter.other(NetLobby.room_name if NetLobby.room_name != "" else str(Net.peers.get(1, {}).get("name", ""))), 
		RoomRules.player_count(), Net.max_players]
	_ping_t -= dt
	if _ping_t > 0.0:
		return
	_ping_t = 0.5
	for id in _pings:
		var l =  _pings[id] as Label
		if is_instance_valid(l):
			_set_ping(l, id)


func _set_ping(l: Label, id: int) -> void :
	if id == 1 and Net.is_client():
		l.text = Lang.t("房主")
		l.add_theme_color_override("font_color", Color.WHITE)
		return
	var ms =  Net.peer_rtt(id)
	l.text = "%d ms" % roundi(ms)
	l.add_theme_color_override("font_color", NetHUD.ping_color(ms))


func _member_ids() -> Array:
	var ids: Array = RoomRules.members.keys()
	ids.sort()
	return ids


func _signature() -> String:
	var sig =  str(_member_ids()) + str(RoomRules.banned) + str(Match.fps_room()) + str(_host()) + str([GameSettings.chat_filter, GameSettings.chat_filter_mode, GameSettings.chat_filter_other])
	for id in RoomRules.members:
		sig += str(RoomRules.members[id].get("name", ""))
	for id in Net.peers:
		sig += str(NetProfile.style_of(Net.peers[id]))
	return sig


func _customised(id: int) -> bool:
	var m: Dictionary = RoomRules.members.get(id, {})
	return not (m.get("perms", {}) as Dictionary).is_empty() or not (m.get("kit", {}) as Dictionary).is_empty()


func _rebuild() -> void :
	_sig = _signature()
	_active_row = null
	_refreshers.clear()
	_grids.clear()
	_pings.clear()
	for c in _stack.get_children():
		_stack.remove_child(c)
		c.queue_free()
	_pages.clear()
	for c in _tabs_row.get_children():
		_tabs_row.remove_child(c)
		c.queue_free()
	_tabs.clear()
	var group =  ButtonGroup.new()
	for t: Array in TABS:
		var key =  str(t[0])
		if key == "装备" and Match.fps_room():
			continue
		var page: Control
		match key:
			"权限":
				page = _build_perms_page()
			"装备":
				page = _build_kit_page()
			"成员":
				page = _build_members_page()
			_:
				page = _build_room_page()
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_stack.add_child(page)
		_pages[key] = page
		var tab =  slant("Tab_" + key, key, str(t[1]), SLANT_TAB)
		slant_fit(tab, [], SLANT_TAB.x)
		tab.toggle_mode = true
		tab.button_group = group
		tab.set_meta("page", key)
		tab.toggled.connect( func(on: bool) -> void :
			if on:
				_show(key))
		_tabs_row.add_child(tab)
		_tabs.append(tab)
	if not _pages.has(_page):
		_page = "权限"
	_go(_page)


func _go(key: String) -> void :
	for t in _tabs:
		if str(t.get_meta("page")) == key:
			t.button_pressed = true
	_show(key)


func _show(key: String) -> void :
	_page = key
	for k in _pages:
		(_pages[k] as Control).visible = k == key
	_legend.visible = key == "权限"


func _scroll(child: Control) -> ScrollContainer:
	var s =  ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


func _perm_rows() -> Array:
	var fps =  Match.fps_room()
	var groups: Array = []
	for g in RoomRules.PERM_GROUPS:
		var rows: Array = []
		for k in (g[1] as Array):
			var key =  str(k)
			if fps and Match.verdict(1, key) >= 0:
				continue
			rows.append({"key": key, "title": Lang.t(str(RoomRules.PERM_NAMES[key]))})
		if not rows.is_empty():
			groups.append([Lang.t(str(g[0])), rows])
	return groups


func _perm_cols() -> Array:
	var cols: Array = [{"id": ROOM, "name": Lang.t("全体"), "sub": Lang.t("默认")}]
	for id in _member_ids():
		var m: Dictionary = RoomRules.members[id]
		var look =  NetProfile.style_of(Net.peers.get(id, {}))
		var sub =  ""
		if id == Net.local_id():
			sub = Lang.t("我")
		elif not (m.get("perms", {}) as Dictionary).is_empty():
			sub = Lang.t("自定义")
		cols.append({"id": id, "name": WordFilter.other(str(m.get("name", ""))), "sub": sub, 
			"color": NetProfile.color_of(int(look.get("nc", 0)), Color.WHITE)})
	return cols


func _want_blocks() -> int:
	var n =  RoomRules.members.size()
	var need =  RoomPermGrid.LABEL_W + RoomPermGrid.ROOM_W + RoomPermGrid.COL_MIN * n
	var w =  _stack.size.x if _stack.size.x > 0.0 else 1360.0
	return 2 if need * 2.0 + BLOCK_GAP <= w else 1


func _build_perms_page() -> Control:
	_blocks = _want_blocks()
	var groups =  _perm_rows()
	var lists: Array = []
	var filled: Array[int] = []
	for i in _blocks:
		lists.append([])
		filled.append(0)
	for g: Array in groups:
		var at =  filled.find(filled.min())
		(lists[at] as Array).append({"group": str(g[0])})
		(lists[at] as Array).append_array(g[1] as Array)
		filled[at] += (g[1] as Array).size() + 1
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", BLOCK_GAP)
	var cols =  _perm_cols()
	for rows: Array in lists:
		var grid =  RoomPermGrid.new()
		grid.editable = _host()
		grid.setup(rows, cols)
		grid.changed.connect( func() -> void :
			_commit()
			_sync_cols())
		row.add_child(grid)
		_grids.append(grid)
	return _scroll(row)


func _sync_cols() -> void :
	var cols =  _perm_cols()
	for g in _grids:
		if is_instance_valid(g):
			g.cols = cols
			g.queue_redraw()


func _make_legend() -> Control:
	var box =  HBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for item: Array in [[3, "允许"], [2, "禁止"], [1, "跟随默认"]]:
		var h =  HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var g =  Control.new()
		g.custom_minimum_size = Vector2(26, 26)
		var v =  int(item[0])
		g.draw.connect( func() -> void : _legend_glyph(g, v))
		h.add_child(g)
		var l =  UIStyle.label(str(item[1]), 15, UIStyle.TEXT_DIM, 600)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
		box.add_child(h)
	return box


func _legend_glyph(g: Control, v: int) -> void :
	var r =  Rect2(Vector2(3, 3), Vector2(20, 20))
	var check =  PackedVector2Array([r.position + r.size * Vector2(0.22, 0.52), r.position + r.size * Vector2(0.43, 0.72), 
		r.position + r.size * Vector2(0.79, 0.3)])
	match v:
		3:
			g.draw_rect(r, Color.WHITE)
			g.draw_polyline(check, RoomPermGrid.INK, 3.0, true)
		2:
			g.draw_rect(r, Color.WHITE, false, 2.0)
			var x =  r.grow(-5.0)
			g.draw_line(x.position, x.end, Color.WHITE, 2.5, true)
			g.draw_line(Vector2(x.end.x, x.position.y), Vector2(x.position.x, x.end.y), Color.WHITE, 2.5, true)
		_:
			g.draw_polyline(check, RoomPermGrid.DIM, 2.0, true)


func _head(text: String, w: float) -> Label:
	var l =  UIStyle.label(text, 15, UIStyle.TEXT_DIM, 700)
	l.custom_minimum_size = Vector2(w, 30)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _name_cell(id: int, title: String, tags: Array, w: float) -> Control:
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.custom_minimum_size = Vector2(w, _row_h)
	if id != ROOM:
		var look =  NetProfile.style_of(Net.peers.get(id, {}))
		if int(look.bd) != 0:
			for badge in NetProfile.shown(int(look.bd)):
				var icon =  TextureRect.new()
				icon.texture = NetProfile.icon(badge)
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(24, 24)
				icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				icon.tooltip_text = NetProfile.badge_name(badge)
				icon.mouse_filter = Control.MOUSE_FILTER_PASS
				line.add_child(icon)
		var name_label =  UIStyle.label(title, 19, NetProfile.color_of(int(look.get("nc", 0)), UIStyle.ROW_TEXT), 600)
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_fill_label(name_label)
		if w <= 0.0:
			name_label.clip_text = false
			name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		line.add_child(name_label)
	else:
		var t =  UIStyle.title(title, 21)
		_fill_label(t)
		line.add_child(t)
	for tag in tags:
		line.add_child(_tag(str(tag), str(tag) == Lang.t("房主")))
	if w <= 0.0:
		var push =  Control.new()
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		push.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(push)
	return line


func _fill_label(l: Label) -> void :
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _tag(text: String, solid: bool) -> Control:
	var p =  PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box =  StyleBoxFlat.new()
	box.bg_color = Color.WHITE if solid else Color(0.0, 0.0, 0.0, 0.0)
	box.border_color = Color(1.0, 1.0, 1.0, 1.0 if solid else 0.5)
	box.set_border_width_all(1)
	box.content_margin_left = 7.0
	box.content_margin_right = 7.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	p.add_theme_stylebox_override("panel", box)
	var l =  UIStyle.label(text, 13, RoomPermGrid.INK if solid else Color.WHITE, 700)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	p.add_child(l)
	return p


func _action(text: String, danger: bool) -> Button:
	var b =  Button.new()
	b.text = text
	b.theme_type_variation = "InkKey"
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, _row_h - 2.0)
	b.add_theme_font_size_override("font_size", 17)
	if danger:
		for c in ["font_color", "font_hover_color", "font_focus_color"]:
			b.add_theme_color_override(c, DANGER)
	return b


func _build_members_page() -> Control:
	var v =  VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var head_name =  _head(Lang.t("玩家"), 0)
	head_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_name)
	var head_ping =  _head(Lang.t("延迟"), 80)
	head_ping.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(head_ping)
	head.add_child(_head("", 560))
	var head_box =  MarginContainer.new()
	head_box.add_theme_constant_override("margin_left", 18)
	head_box.add_child(head)
	v.add_child(head_box)
	v.add_child(UIStyle.rule())
	if not (RoomRules.dedicated if Net.is_client() else Net.dedicated):
		v.add_child(_member_row(1, WordFilter.other(str(Net.peers.get(1, {}).get("name", ""))), [Lang.t("房主")]))
	for id in _member_ids():
		var m: Dictionary = RoomRules.members[id]
		var tags: Array = []
		if id == Net.local_id():
			tags.append(Lang.t("我"))
		if _customised(id):
			tags.append(Lang.t("自定义"))
		v.add_child(_member_row(id, WordFilter.other(str(m.get("name", ""))), tags))
	if _host() and not RoomRules.banned.is_empty():
		var gap =  Control.new()
		gap.custom_minimum_size = Vector2(0, 26)
		v.add_child(gap)
		var bm =  MarginContainer.new()
		bm.add_theme_constant_override("margin_left", 18)
		bm.add_child(_head("%s  %d" % [Lang.t("封禁"), RoomRules.banned.size()], 0))
		v.add_child(bm)
		v.add_child(UIStyle.rule())
		for uid in RoomRules.banned:
			v.add_child(_banned_row(str(uid), str(RoomRules.banned[uid])))
	return _scroll(v)


func _member_row(id: int, title: String, tags: Array) -> Control:
	var p =  _line_row()
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	p.add_child(line)
	var who =  _name_cell(id, title, tags, 0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(who)
	var ping =  UIStyle.label("", 17, UIStyle.TEXT_DIM, 500)
	ping.custom_minimum_size = Vector2(80, 0)
	ping.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ping.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(ping)
	_pings[id] = ping
	_set_ping(ping, id)
	var acts =  HBoxContainer.new()
	acts.add_theme_constant_override("separation", 6)
	acts.alignment = BoxContainer.ALIGNMENT_END
	acts.custom_minimum_size = Vector2(560, 0)
	acts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(acts)
	if id != Net.local_id():
		if id != 1:
			var rep =  _action("已举报" if AcWatch.reported_recently(id) else "举报作弊", false)
			rep.disabled = AcWatch.reported_recently(id)
			rep.pressed.connect( func() -> void :
				AcWatch.report(id)
				rep.text = "已举报"
				rep.disabled = true)
			acts.add_child(rep)
		var said =  _action("已举报" if NetChat.reported_recently(id) else "举报言论", false)
		said.disabled = NetChat.reported_recently(id)
		said.pressed.connect( func() -> void :
			NetChat.report(id)
			said.text = "已举报"
			said.disabled = true)
		acts.add_child(said)
		var mute =  _action("取消屏蔽" if NetChat.is_blocked(id) else "屏蔽", false)
		mute.pressed.connect( func() -> void :
			NetChat.set_blocked(id, not NetChat.is_blocked(id))
			mute.text = "取消屏蔽" if NetChat.is_blocked(id) else "屏蔽")
		acts.add_child(mute)
		if _host() and id != 1:
			var kick =  _action("踢出", false)
			kick.pressed.connect( func() -> void : Net.kick(id, false))
			acts.add_child(kick)
			var ban =  _action("封禁", true)
			ban.pressed.connect( func() -> void : Net.kick(id, true))
			acts.add_child(ban)
	_watch(p, p)
	return p


func _banned_row(uid: String, who: String) -> Control:
	var p =  _line_row()
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, _row_h)
	p.add_child(row)
	var l =  UIStyle.label(who, 18, UIStyle.TEXT_DIM)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_fill_label(l)
	row.add_child(l)
	var undo =  _action("解除", false)
	undo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	undo.pressed.connect( func() -> void :
		RoomRules.banned.erase(uid)
		_commit())
	row.add_child(undo)
	_watch(p, p)
	return p


func _build_kit_page() -> Control:
	var v =  VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_group(v, Lang.t("房间规则"))
	var rules =  HBoxContainer.new()
	rules.add_theme_constant_override("separation", BLOCK_GAP)
	var source =  _row(Lang.t("装备来源"), _dropdown(RoomRules.KIT_MODES.map( func(n): return Lang.t(n)), 
		func() -> int: return RoomRules.kit_mode, 
		func(i: int) -> void : RoomRules.kit_mode = i))
	var attach =  _row(Lang.t("配件"), _dropdown(RoomRules.ATTACH_MODES.map( func(n): return Lang.t(n)), 
		func() -> int: return RoomRules.attach, 
		func(i: int) -> void : RoomRules.attach = i as RoomRules.Attach))
	for r: Control in [source, attach]:
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rules.add_child(r)
	v.add_child(rules)
	_group(v, Lang.t("玩家装备"))
	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", KIT_GAP)
	var titles =  [Lang.t("玩家"), Lang.t("装备"), Lang.t(str(RoomRules.KIT_NAMES.primary)), 
		Lang.t(str(RoomRules.KIT_NAMES.secondary)), Lang.t(str(RoomRules.KIT_NAMES.special)), Lang.t("工具枪")]
	for i in titles.size():
		head.add_child(_head(str(titles[i]), float(KIT_COLS[i])))
	var head_box =  MarginContainer.new()
	head_box.add_theme_constant_override("margin_left", 18)
	head_box.add_child(head)
	v.add_child(head_box)
	v.add_child(_kit_row(ROOM, Lang.t("全体")))
	for id in _member_ids():
		v.add_child(_kit_row(id, WordFilter.other(str(RoomRules.members[id].get("name", "")))))
	return _scroll(v)


func _kit_row(id: int, title: String) -> Control:
	var row =  _line_row()
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", KIT_GAP)
	row.add_child(line)
	line.add_child(_name_cell(id, title, [], float(KIT_COLS[0])))
	if id == ROOM:
		var l =  UIStyle.label(Lang.t("房间默认"), 17, UIStyle.TEXT_DIM, 600)
		l.custom_minimum_size = Vector2(float(KIT_COLS[1]), 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(l)
	else:
		var mode =  _dropdown([Lang.t("跟随房间"), Lang.t("自定义")], 
			func() -> int: return 1 if _kit_custom(id) else 0, 
			func(i: int) -> void : _set_member_kit_mode(id, i == 1), float(KIT_COLS[1]))
		mode.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(mode)
	var gear =  HBoxContainer.new()
	gear.add_theme_constant_override("separation", KIT_GAP)
	line.add_child(gear)
	var slots: Array = RoomRules.KIT_SLOTS
	for i in slots.size():
		var key =  str(slots[i])
		var opts: Array = RoomRules.choices(key)
		var names: Array = opts.map( func(o): return RoomRules.choice_name(str(o)))
		var drop =  _dropdown(names, 
			func() -> int: return maxi(opts.find(str(_kit_view(id).get(key, ""))), 0), 
			func(at: int) -> void : _set_kit(id, key, opts[at]), float(KIT_COLS[2 + i]))
		drop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gear.add_child(drop)
	var tool =  _dropdown([Lang.t("有"), Lang.t("无")], 
		func() -> int: return 0 if bool(_kit_view(id).get("tool", true)) else 1, 
		func(at: int) -> void : _set_kit(id, "tool", at == 0), float(KIT_COLS[5]))
	tool.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.add_child(tool)
	var sync =  func() -> void : gear.modulate.a = 1.0 if _kit_custom(id) else 0.4
	sync.call()
	_refreshers.append(sync)
	_watch(row, row)
	return row


func _group(v: VBoxContainer, title: String) -> void :
	var m =  MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_top", GROUP_GAP if v.get_child_count() > 0 else 0)
	m.add_theme_constant_override("margin_bottom", 6)
	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	m.add_child(head)
	head.add_child(UIStyle.label(title, 15, UIStyle.TEXT_DIM, 700))
	var rule =  UIStyle.rule()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(rule)
	v.add_child(m)


func _line_row() -> PanelContainer:
	var row =  PanelContainer.new()
	row.theme_type_variation = "SettingsLine"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.custom_minimum_size = Vector2(0, _row_h + 8.0)
	return row


func _light(row: PanelContainer) -> void :
	if row == _active_row or not is_instance_valid(row):
		return
	if is_instance_valid(_active_row):
		_active_row.theme_type_variation = "SettingsLine"
	_active_row = row
	row.theme_type_variation = "InkLineActive"


func _watch(node: Node, row: PanelContainer) -> void :
	var c =  node as Control
	if c != null:
		c.mouse_entered.connect(_light.bind(row))
		if c.focus_mode != Control.FOCUS_NONE:
			c.focus_entered.connect(_light.bind(row))
	for child in node.get_children():
		_watch(child, row)


func _row(title: String, control: Control, enabled =  Callable()) -> PanelContainer:
	var row =  _line_row()
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	row.add_child(line)
	var name_label =  UIStyle.label(title, 18, UIStyle.ROW_TEXT)
	_fill_label(name_label)
	name_label.tooltip_text = title
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(name_label)
	control.size_flags_horizontal = Control.SIZE_SHRINK_END
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(control)
	if enabled.is_valid():
		var sync =  func() -> void : row.modulate.a = 1.0 if bool(enabled.call()) else 0.4
		sync.call()
		_refreshers.append(sync)
	_watch(row, row)
	return row


func _option(text: String) -> Button:
	var b =  Button.new()
	b.text = text
	b.theme_type_variation = "InkOption"
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_ALL if _host() else Control.FOCUS_NONE
	if not _host():
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(0, _row_h - 6.0)
	return b


func _choice(options: Array, getter: Callable, setter: Callable, width =  CTRL_W) -> HBoxContainer:
	var group =  ButtonGroup.new()
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var each =  floorf((width - 4.0 * (options.size() - 1)) / options.size())
	var buttons: Array[Button] = []
	for i in options.size():
		var b =  _option(str(options[i]))
		b.custom_minimum_size.x = each
		b.toggle_mode = true
		b.button_group = group
		b.toggled.connect( func(on: bool) -> void :
			_mark(buttons)
			if not on or not _host():
				return
			setter.call(i)
			_commit())
		row.add_child(b)
		buttons.append(b)
	var sync =  func() -> void :
		var at =  int(getter.call())
		for i in buttons.size():
			buttons[i].set_pressed_no_signal(i == at)
		_mark(buttons)
	sync.call()
	_refreshers.append(sync)
	return row


func _mark(buttons: Array[Button]) -> void :
	for b in buttons:
		if b.button_pressed:
			b.add_theme_font_override("font", UIStyle.font(700))
		else:
			b.remove_theme_font_override("font")


func _dropdown(options: Array, getter: Callable, setter: Callable, width =  CTRL_W, item_ok =  Callable()) -> OptionButton:
	var o =  OptionButton.new()
	o.theme_type_variation = "InkOption"
	o.add_theme_font_size_override("font_size", 17)
	o.custom_minimum_size = Vector2(width, _row_h - 6.0)
	o.clip_text = true
	o.fit_to_longest_item = false
	o.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for t in options:
		o.add_item(str(t))
	o.get_popup().add_theme_font_size_override("font_size", 17)
	if not _host():
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.focus_mode = Control.FOCUS_NONE
	o.item_selected.connect( func(i: int) -> void :
		if not _host():
			return
		setter.call(i)
		_commit())
	var sync =  func() -> void :
		if item_ok.is_valid():
			for i in o.item_count:
				o.set_item_disabled(i, not bool(item_ok.call(i)))
		var at =  int(getter.call())
		if o.selected != at:
			o.select(at)
	sync.call()
	_refreshers.append(sync)
	return o


func _commit() -> void :
	if not _host():
		return
	RoomRules.save_host()
	Net.broadcast_rules()
	if is_instance_valid(NetLobby.current):
		NetLobby.current.announce_soon()


func _on_off(getter: Callable, setter: Callable) -> HBoxContainer:
	return _choice(Graphics.OFF_ON, func() -> int: return 1 if bool(getter.call()) else 0, 
		func(i: int) -> void : setter.call(i == 1))


func _build_room_page() -> Control:
	var cols =  HBoxContainer.new()
	cols.add_theme_constant_override("separation", BLOCK_GAP)
	var left =  VBoxContainer.new()
	var right =  VBoxContainer.new()
	for c: VBoxContainer in [left, right]:
		c.add_theme_constant_override("separation", 2)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(c)

	var name_edit =  LineEdit.new()
	name_edit.theme_type_variation = "InkField"
	name_edit.max_length = 32
	name_edit.text = NetLobby.room_name
	name_edit.placeholder_text = str(Net.peers.get(1, {}).get("name", ""))
	name_edit.add_theme_font_size_override("font_size", 18)
	name_edit.custom_minimum_size = Vector2(CTRL_W, _row_h - 6.0)
	name_edit.editable = _host()
	var apply_name =  func() -> void :
		var t =  name_edit.text.strip_edges()
		if t != NetLobby.room_name and _host():
			NetLobby.room_name = t
			_commit()
	name_edit.text_submitted.connect( func(_t: String) -> void : apply_name.call())
	name_edit.focus_exited.connect(apply_name)
	_refreshers.append( func() -> void :
		if not name_edit.has_focus():
			name_edit.text = NetLobby.room_name)
	_group(left, Lang.t("房间"))
	left.add_child(_row(Lang.t("房间名"), name_edit))
	var counts: Array = []
	for n in range(2, Net.MAX_PLAYERS + 1):
		counts.append(str(n))
	left.add_child(_row(Lang.t("人数上限"), _dropdown(counts, 
		func() -> int: return Net.max_players - 2, 
		func(i: int) -> void : Net.max_players = clampi(i + 2, maxi(2, RoomRules.player_count()), Net.MAX_PLAYERS), 
		CTRL_W, func(i: int) -> bool: return i + 2 >= RoomRules.player_count())))
	left.add_child(_row(Lang.t("公开"), _on_off( func() -> bool: return NetLobby.public_room, 
		func(on: bool) -> void : NetLobby.public_room = on)))
	left.add_child(_row(Lang.t("锁定房间"), _on_off( func() -> bool: return RoomRules.locked, 
		func(on: bool) -> void : RoomRules.locked = on)))
	if not RoomRules.dedicated and not Net.dedicated:
		left.add_child(_row(Lang.t("官方封禁名单"), _on_off( func() -> bool: return RoomRules.global_bans, 
			func(on: bool) -> void : RoomRules.global_bans = on)))

	var shown =  right if Match.fps_room() else left
	_group(shown, Lang.t("显示"))
	shown.add_child(_row(Lang.t("玩家名字"), _dropdown(RoomRules.NAME_MODES.map( func(n): return Lang.t(n)), 
		func() -> int: return RoomRules.names, 
		func(i: int) -> void : RoomRules.names = i)))

	if not Match.fps_room():
		_group(right, Lang.t("玩法"))
		right.add_child(_row(Lang.t("断肢"), _on_off( func() -> bool: return RoomRules.dismember, 
			func(on: bool) -> void : RoomRules.dismember = on)))
		right.add_child(_row(Lang.t("碎肉块"), _on_off( func() -> bool: return RoomRules.chunks, 
			func(on: bool) -> void : RoomRules.chunks = on)))
		right.add_child(_row(Lang.t("丧尸感染"), _on_off( func() -> bool: return RoomRules.zombie_infect, 
			func(on: bool) -> void : RoomRules.zombie_infect = on)))
		_group(right, Lang.t("放置限制"))
		right.add_child(_row(Lang.t("每人上限"), _dropdown(
			RoomRules.PLACE_MAX_VALUES.map( func(n): return Lang.t("不限") if int(n) == 0 else str(n)), 
			func() -> int: return maxi(RoomRules.PLACE_MAX_VALUES.find(RoomRules.place_max), 0), 
			func(i: int) -> void : RoomRules.place_max = int(RoomRules.PLACE_MAX_VALUES[i]))))
		right.add_child(_row(Lang.t("时间段"), _dropdown(
			RoomRules.PLACE_WINDOW_VALUES.map( func(n): return Lang.t("%d 分钟") % (int(n) / 60)), 
			func() -> int: return maxi(RoomRules.PLACE_WINDOW_VALUES.find(RoomRules.place_window), 0), 
			func(i: int) -> void : RoomRules.place_window = int(RoomRules.PLACE_WINDOW_VALUES[i])), 
			func() -> bool: return RoomRules.place_max > 0))
		right.add_child(_row(Lang.t("载具上限"), _dropdown(
			RoomRules.VEHICLE_MAX_VALUES.map( func(n): return Lang.t("不限") if int(n) == 0 else str(n)), 
			func() -> int: return maxi(RoomRules.VEHICLE_MAX_VALUES.find(RoomRules.vehicle_max), 0), 
			func(i: int) -> void : RoomRules.vehicle_max = int(RoomRules.VEHICLE_MAX_VALUES[i]))))
	return _scroll(cols)


func _kit_custom(id: int) -> bool:
	if id == ROOM:
		return RoomRules.kit_mode == RoomRules.Kit.ROOM
	return not (RoomRules.members.get(id, {}).get("kit", {}) as Dictionary).is_empty()


func _kit_view(id: int) -> Dictionary:
	if id == ROOM:
		return RoomRules.kit
	var own: Dictionary = RoomRules.members.get(id, {}).get("kit", {})
	if not own.is_empty():
		return own
	var p =  _player_of(id)
	if p != null:
		return RoomRules.kit_of_slots(p.current_slots())
	return RoomRules.kit if RoomRules.kit_mode == RoomRules.Kit.ROOM else RoomRules.default_kit()


func _player_of(id: int) -> Player:
	for e in Net.entities.values():
		if e is NetPlayer and (e as NetPlayer).owner_id == id and is_instance_valid((e as NetPlayer).player):
			return (e as NetPlayer).player
	return null


func _set_member_kit_mode(id: int, custom: bool) -> void :
	var m: Dictionary = RoomRules.members.get(id, {})
	if m.is_empty():
		return
	m.kit = _kit_view(id).duplicate() if custom else {}


func _set_kit(id: int, key: String, value: Variant) -> void :
	if id == ROOM:
		RoomRules.kit[key] = value
		RoomRules.kit_mode = RoomRules.Kit.ROOM
		return
	var m: Dictionary = RoomRules.members.get(id, {})
	if m.is_empty():
		return
	if (m.kit as Dictionary).is_empty():
		m.kit = _kit_view(id).duplicate()
	m.kit[key] = value
