class_name SpawnMenu
extends CanvasLayer

signal closed
signal picked(id: String)
signal weapon_picked(id: String)
signal armor_worn(id: String, on: bool)
signal level_toggled(key: String, on: bool)
signal level_cleared(key: String)
signal level_rules_changed

const MARGIN =  Vector2(56, 40)
const RAIL_W =  210.0
const DETAIL_W =  400.0
const CELL =  Vector2(164, 184)
const CELL_ICON =  132.0
const DOUBLE_CLICK =  0.35
const LEVEL_ICON =  "res://resources/ui/weapons/ToolGun.png"
const LEVEL_ROW =  68.0
const LEVEL_COL =  128.0
const DETAIL_PAD =  24.0
const PREVIEW =  300.0
const PREVIEW_MIN =  110.0
const ROW_H =  34.0
const FIELD_W =  128.0
const UNIT_W =  26.0
const NAME_EDITED =  Color(1.0, 0.82, 0.55)
const LABEL_W =  104.0
const DROP_H =  40.0

var _root: Control
var _search: LineEdit
var _rail: VBoxContainer
var _rail_buttons =  {}
var _tabs: HBoxContainer
var _tab_group =  ButtonGroup.new()
var _rail_group =  ButtonGroup.new()
var _cell_group =  ButtonGroup.new()
var _grid: GridContainer
var _scroll: ScrollContainer
var _cells =  {}
var _count: Label
var _preview: TextureRect
var _name: Label
var _path: Label
var _form: VBoxContainer
var _form_id =  ""
var _open_group =  ""
var _aligned =  false
var _inputs =  {}
var _names =  {}
var _heads =  {}
var _marks =  {}
var _reset: Button
var _fresh: LineEdit
var _category =  ""
var _section =  ""
var _hover =  ""
var _last_click_id =  ""
var _last_click_t =  -1.0
var _center: Control
var _detail: Control
var _level: Control
var _level_rail: Button
var _level_open =  false
var _level_rows =  {}
var player: Player
var _seen_arm =  -1
var _wear: Button
var _wear_sig =  ""
var _last_weapon =  ""


func _ready() -> void :
	layer = 106
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UIStyle.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim =  ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.025, 0.03, 0.95)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var margin =  MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(MARGIN.x))
	margin.add_theme_constant_override("margin_right", int(MARGIN.x))
	margin.add_theme_constant_override("margin_top", int(MARGIN.y))
	margin.add_theme_constant_override("margin_bottom", int(MARGIN.y))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	var page =  VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	page.add_child(head)
	head.add_child(UIStyle.title("生成", 40))
	var fill =  Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(fill)
	_search = LineEdit.new()
	_search.placeholder_text = "搜索"
	_search.custom_minimum_size = Vector2(340, 0)
	_search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_search.clear_button_enabled = true
	_search.add_theme_font_size_override("font_size", 20)
	_search.theme_type_variation = "PlainField"
	_search.text_changed.connect(_on_search)
	head.add_child(_search)
	var shut =  _key("关闭" if TouchInput.active else "关闭  B")
	shut.add_theme_font_size_override("font_size", 20)
	shut.custom_minimum_size = Vector2(0, 46)
	shut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shut.focus_mode = Control.FOCUS_NONE
	shut.pressed.connect(close)
	head.add_child(shut)
	page.add_child(UIStyle.rule())

	var cols =  HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 28)
	page.add_child(cols)
	cols.add_child(_build_rail())
	_center = _build_center()
	cols.add_child(_center)
	_detail = _build_detail()
	cols.add_child(_detail)
	_level = _build_level()
	_level.visible = false
	cols.add_child(_level)

	visible = false
	_show_category(str(SpawnCatalog.menu_categories()[0].id))
	Net.events.rules_changed.connect(_refresh_level)
	_root.resized.connect(_fit_preview)


func _exit_tree() -> void :
	if Net.events.rules_changed.is_connected(_refresh_level):
		Net.events.rules_changed.disconnect(_refresh_level)
	for id in _cells:
		var c =  _cells[id] as Node
		if is_instance_valid(c) and c.get_parent() == null:
			c.free()


func _build_rail() -> Control:
	_rail = VBoxContainer.new()
	_rail.custom_minimum_size = Vector2(RAIL_W, 0)
	_rail.add_theme_constant_override("separation", 6)
	for cat in SpawnCatalog.menu_categories():
		var id =  str(cat.id)
		var ids =  SpawnCatalog.menu_entries(id)
		var b =  _rail_entry(id, str(cat.name), SpawnCatalog.icon(ids[0]) if not ids.is_empty() else null, str(ids.size()))
		b.pressed.connect(_on_rail.bind(id))
		_rail.add_child(b)
		_rail_buttons[id] = b
	_level_rail = _rail_entry("level", "关卡", load(LEVEL_ICON) as Texture2D, "")
	_level_rail.pressed.connect(_on_level_rail)
	_rail.add_child(_level_rail)
	return _rail


func _rail_entry(id: String, text: String, icon: Texture2D, count: String) -> Button:
	var b =  _key("")
	b.name = "Rail_" + id.validate_node_name()
	b.toggle_mode = true
	b.button_group = _rail_group
	b.custom_minimum_size = Vector2(RAIL_W, 64)
	b.set_meta(&"pad_tab", true)
	var row =  HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var ic =  TextureRect.new()
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.texture = icon
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var name_l =  UIStyle.label(text, 22, UIStyle.TEXT, 700)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_l)
	var n =  UIStyle.label(count, 16, UIStyle.TEXT_DIM)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(n)
	return b


func _key(text: String) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "PlainKey"
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	return b


func _build_level() -> Control:
	var col =  VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	var bar =  HBoxContainer.new()
	bar.add_theme_constant_override("separation", 0)
	col.add_child(bar)
	var title =  UIStyle.label("关卡", 22, UIStyle.TEXT, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	for text in ["成员", "房主"]:
		var h =  UIStyle.label(text, 18, UIStyle.TEXT_DIM, 700)
		h.custom_minimum_size = Vector2(LEVEL_COL, 0)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.size_flags_vertical = Control.SIZE_SHRINK_END
		bar.add_child(h)
	col.add_child(UIStyle.rule())
	var scroll =  ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var rows =  VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	scroll.add_child(rows)
	for key in RoomRules.LEVEL_TOGGLES:
		rows.add_child(_level_row(key, true))
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	rows.add_child(gap)
	rows.add_child(UIStyle.label("清除", 18, UIStyle.TEXT_DIM, 700))
	for key in RoomRules.LEVEL_CLEARS:
		rows.add_child(_level_row(key, false))
	return col


func _level_row(key: String, toggle: bool) -> Control:
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var main =  Button.new()
	main.focus_mode = Control.FOCUS_NONE
	main.custom_minimum_size = Vector2(0, LEVEL_ROW)
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sw: TextureRect = null
	if toggle:
		main.theme_type_variation = "PlainTile"
		main.toggle_mode = true
		var th =  UIStyle.theme()
		main.add_theme_stylebox_override("pressed", th.get_stylebox("normal", "PlainTile"))
		main.add_theme_stylebox_override("hover_pressed", th.get_stylebox("hover", "PlainTile"))
		var inner =  HBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 22
		inner.offset_right = -22
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.add_child(inner)
		var l =  UIStyle.label(str(RoomRules.LEVEL_NAMES[key]), 22, UIStyle.TEXT, 700)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(l)
		sw = TextureRect.new()
		sw.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(sw)
		main.toggled.connect(_on_level_toggled.bind(key))
	else:
		main.text = str(RoomRules.LEVEL_NAMES[key])
		main.theme_type_variation = "PlainRow"
		main.alignment = HORIZONTAL_ALIGNMENT_LEFT
		main.add_theme_font_size_override("font_size", 22)
		main.add_theme_font_override("font", UIStyle.font(700))
		main.pressed.connect(_on_level_clear.bind(key))
	row.add_child(main)
	var ticks: Array[Button] = []
	for column in 2:
		var t =  Button.new()
		t.toggle_mode = true
		t.focus_mode = Control.FOCUS_NONE
		t.custom_minimum_size = Vector2(LEVEL_COL, LEVEL_ROW)
		t.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			t.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		t.toggled.connect(_on_level_rule.bind(key, column))
		row.add_child(t)
		ticks.append(t)
	_level_rows[key] = {"main": main, "switch": sw, "ticks": ticks, "toggle": toggle}
	return row


func _on_level_rail() -> void :
	if _search.text != "":
		_search.text = ""
	_show_level(true)


func _show_level(on: bool) -> void :
	_level_open = on
	_level.visible = on
	_center.visible = not on
	_detail.visible = not on
	for id in _rail_buttons:
		(_rail_buttons[id] as Button).set_pressed_no_signal( not on and id == _category)
	_level_rail.set_pressed_no_signal(on)
	if on:
		_refresh_level()


func _on_search(text: String) -> void :
	if text != "" and _level_open:
		_show_level(false)
	_fill()


func _on_level_toggled(on: bool, key: String) -> void :
	level_toggled.emit(key, on)
	_refresh_level()


func _on_level_clear(key: String) -> void :
	level_cleared.emit(key)


func _on_level_rule(on: bool, key: String, column: int) -> void :
	RoomRules.set_level(key, column, on)
	level_rules_changed.emit()
	_refresh_level()


func _refresh_level() -> void :
	if _level_rows.is_empty():
		return
	var edit =  RoomRules.can_edit_level()
	var th =  UIStyle.theme()
	for key in _level_rows:
		var r: Dictionary = _level_rows[key]
		var ok =  RoomRules.level_mine(key)
		var main: Button = r.main
		main.disabled = not ok
		if r.toggle:
			var on =  ok and Cheats.wants(key)
			main.set_pressed_no_signal(on)
			var icon =  ("checked" if on else "unchecked") + ("" if ok else "_disabled")
			(r.switch as TextureRect).texture = th.get_icon(icon, "InkCheckBox")
		var cols: Array = RoomRules.level.get(key, RoomRules.LEVEL_DEFAULTS[key])
		for c in 2:
			var t: Button = r.ticks[c]
			t.set_pressed_no_signal(bool(cols[c]))
			t.disabled = not edit
			t.icon = UIStyle.ink_tick(bool(cols[c]), not edit)


func _build_center() -> Control:
	var col =  VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	var bar =  HBoxContainer.new()
	bar.add_theme_constant_override("separation", 24)
	col.add_child(bar)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 26)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_tabs)
	_count = UIStyle.label("", 16, UIStyle.TEXT_DIM)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_count)
	col.add_child(UIStyle.rule())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)
	_scroll.resized.connect(_fit_columns)
	for id in SpawnCatalog.menu_ids():
		var cell =  _cell(id)
		_cells[id] = cell
	return col


func _cell(id: String) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "PlainTile"
	b.toggle_mode = true
	if not SpawnCatalog.is_weapon(id):
		b.button_group = _cell_group
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CELL
	var box =  VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10
	box.offset_right = -10
	box.offset_top = 10
	box.offset_bottom = -8
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	if not SpawnTune.groups(id).is_empty():
		var dot =  ColorRect.new()
		dot.color = UIStyle.ACCENT
		dot.anchor_left = 1.0
		dot.anchor_right = 1.0
		dot.offset_left = -18.0
		dot.offset_right = -10.0
		dot.offset_top = 10.0
		dot.offset_bottom = 18.0
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.visible = SpawnTune.edited(id)
		b.add_child(dot)
		_marks[id] = dot
	var ic =  TextureRect.new()
	ic.custom_minimum_size = Vector2(0, CELL_ICON)
	ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = SpawnCatalog.icon(id)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ic)
	var l =  UIStyle.label(SpawnCatalog.display_name(id), 17, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	b.pressed.connect((_on_weapon_cell if SpawnCatalog.is_weapon(id) else _on_cell).bind(id))
	b.mouse_entered.connect(_on_hover.bind(id))
	b.mouse_exited.connect(_on_hover.bind(""))
	return b


func _build_detail() -> Control:
	var panel =  PanelContainer.new()
	panel.custom_minimum_size = Vector2(DETAIL_W, 0)
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.border_color = Color(1.0, 1.0, 1.0, 0.16)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(DETAIL_PAD)
	panel.add_theme_stylebox_override("panel", sb)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	_preview = TextureRect.new()
	_preview.custom_minimum_size = Vector2(0, PREVIEW)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(_preview)
	_name = UIStyle.label("", 30, Color.WHITE, 700)
	col.add_child(_name)
	_path = UIStyle.label("", 16, UIStyle.TEXT_DIM)
	col.add_child(_path)
	col.add_child(UIStyle.rule())
	_form = VBoxContainer.new()
	_form.add_theme_constant_override("separation", 8)
	col.add_child(_form)
	return panel


func is_open() -> bool:
	return visible


func open() -> void :
	var cat =  SpawnCatalog.category_of(SpawnCatalog.selected)
	if _level_open:
		_refresh_level()
	elif cat != "" and _search.text == "" and _category != SpawnCatalog.WEAPON_CATEGORY:
		_show_category(cat, SpawnCatalog.section_of(SpawnCatalog.selected))
	_mark_selected()
	_show_detail(_resting())
	visible = true


func close() -> void :
	if not visible:
		return
	var f =  get_viewport().gui_get_focus_owner()
	if f != null and _root.is_ancestor_of(f):
		f.release_focus()
	visible = false
	closed.emit()


func _process(_delta: float) -> void :
	if visible and is_instance_valid(player) and player.arm_serial != _seen_arm:
		_seen_arm = player.arm_serial
		_mark_selected()
	if visible and _wear != null and _wear_sig != _armor_sig():
		_sync_wear()


func _input(event: InputEvent) -> void :
	if not visible:
		return
	var mb =  event as InputEventMouseButton
	if mb != null and mb.pressed:
		var typing =  get_viewport().gui_get_focus_owner() as LineEdit
		if typing != null and typing != _search and not typing.get_global_rect().has_point(mb.position):
			typing.release_focus()
	var k =  event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		var f =  get_viewport().gui_get_focus_owner() as LineEdit
		if f != null:
			f.release_focus()
		else:
			close()
		get_viewport().set_input_as_handled()
	elif Keys.pressed(event, "spawn") and not _typing():
		close()
		get_viewport().set_input_as_handled()


func _typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit


func _on_rail(id: String) -> void :
	if _search.text != "":
		_search.text = ""
	_show_level(false)
	_show_category(id)


func _show_category(id: String, section: String = "") -> void :
	_category = id
	var cat: Dictionary = {}
	for c in SpawnCatalog.menu_categories():
		if c.id == id:
			cat = c
	if cat.is_empty():
		return
	for other in _rail_buttons:
		(_rail_buttons[other] as Button).set_pressed_no_signal(other == id)
	if _level_rail != null:
		_level_rail.set_pressed_no_signal(false)
	for c in _tabs.get_children():
		c.queue_free()
	var sections =  SpawnCatalog.sections(id)
	if section == "" or not sections.any( func(s): return s[0] == section):
		section = str(sections[0][0])
	for s in sections:
		var t =  _key(str(s[1]))
		t.toggle_mode = true
		t.custom_minimum_size = Vector2(96, 44)
		t.button_group = _tab_group
		t.set_pressed_no_signal(s[0] == section)
		t.pressed.connect(_on_tab.bind(str(s[0])))
		_tabs.add_child(t)
	_section = section
	_fill()


func _on_tab(section: String) -> void :
	_section = section
	_fill()


func _fill() -> void :
	for c in _grid.get_children():
		_grid.remove_child(c)
	var ids: Array[String] = []
	var query =  _search.text.strip_edges()
	_tabs.visible = query == ""
	if query != "":
		for id in SpawnCatalog.menu_ids():
			if SpawnCatalog.display_name(id).to_lower().contains(query.to_lower()) or id.to_lower().contains(query.to_lower()):
				ids.append(id)
	else:
		ids = SpawnCatalog.menu_entries(_category, _section)
	for id in ids:
		_grid.add_child(_cells[id])
	_count.text = "%d" % ids.size()
	_fit_columns()
	_mark_selected()


func _fit_columns() -> void :
	if _grid == null or _scroll == null:
		return
	var w =  _scroll.size.x - 14.0
	_grid.columns = maxi(1, int((w + 12.0) / (CELL.x + 12.0)))


func _mark_selected() -> void :
	for id in _cells:
		var on: bool = _carries(id) if SpawnCatalog.is_weapon(id) else id == SpawnCatalog.selected
		(_cells[id] as Button).set_pressed_no_signal(on)


func _carries(id: String) -> bool:
	if is_instance_valid(player):
		return player.kit_index(id) >= 0
	return Loadout.primary == id or Loadout.secondary == id


func _on_cell(id: String) -> void :
	var now =  Time.get_ticks_msec() / 1000.0
	var twice =  id == _last_click_id and now - _last_click_t < DOUBLE_CLICK
	_last_click_id = id
	_last_click_t = now
	SpawnCatalog.selected = id
	SpawnCatalog.warm(id)
	_mark_selected()
	_show_detail(id)
	picked.emit(id)
	if twice:
		close()


func _on_weapon_cell(id: String) -> void :
	var now =  Time.get_ticks_msec() / 1000.0
	var twice =  id == _last_click_id and now - _last_click_t < DOUBLE_CLICK
	_last_click_id = id
	_last_click_t = now
	_last_weapon = id
	SpawnCatalog.warm(id)
	_show_detail(id)
	weapon_picked.emit(id)
	_mark_selected()
	if twice:
		close()


func _on_hover(id: String) -> void :
	var f =  get_viewport().gui_get_focus_owner()
	if f is LineEdit and f != _search:
		return
	_hover = id
	_show_detail(id if id != "" else _resting())


func _resting() -> String:
	if _category != SpawnCatalog.WEAPON_CATEGORY or _search.text != "":
		return SpawnCatalog.selected
	if _last_weapon != "" and SpawnCatalog.section_of(_last_weapon) == _section:
		return _last_weapon
	var ids =  SpawnCatalog.menu_entries(_category, _section)
	for id in ids:
		if _carries(id):
			return id
	return ids[0] if not ids.is_empty() else SpawnCatalog.selected


func _show_detail(id: String) -> void :
	_preview.texture = SpawnCatalog.icon(id)
	_name.text = SpawnCatalog.display_name(id)
	var cat =  SpawnCatalog.category_of(id)
	var sec =  SpawnCatalog.section_of(id)
	var path =  ""
	for c in SpawnCatalog.menu_categories():
		if c.id == cat:
			path = Lang.t(str(c.name))
			for s in SpawnCatalog.sections(cat):
				if s[0] == sec:
					path += "  ›  " + Lang.t(str(s[1]))
	_path.text = path
	if id != _form_id:
		_build_form(id)


func _rebuild() -> void :
	_build_form(_form_id)


func _build_form(id: String) -> void :
	_form_id = id
	_inputs.clear()
	_names.clear()
	_heads.clear()
	_reset = null
	_wear = null
	for c in _form.get_children():
		_form.remove_child(c)
		c.queue_free()
	var groups =  SpawnTune.groups(id)
	var keys =  SpawnTune.keys_of(id)
	_aligned = not keys.is_empty() and keys.all( func(k: Variant) -> bool:
		var f: Dictionary = SpawnTune.FIELDS[k]
		return f.has("flag") or f.has("pick"))
	for g in groups:
		var title =  str(g[0])
		if title != "":
			_form.add_child(_group_head(title, g[1]))
			if title != _open_group:
				continue
		for key in g[1]:
			_form.add_child(_tune_row(id, str(key)))
	_lock_denied()
	var stats =  SpawnCatalog.stats(id)
	if _aligned and not stats.is_empty():
		_form.add_child(UIStyle.rule())
	for row in stats:
		_form.add_child(_stat_row(str(row[0]), str(row[1])))
	if SpawnCatalog.is_armor(id):
		var gap0 =  Control.new()
		gap0.custom_minimum_size = Vector2(0, 4)
		gap0.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_form.add_child(gap0)
		_wear = _key("穿上")
		_wear.custom_minimum_size = Vector2(0, ROW_H + 8.0)
		_wear.focus_mode = Control.FOCUS_NONE
		_wear.pressed.connect(_on_wear.bind(id))
		_form.add_child(_wear)
		_sync_wear()
	if not groups.is_empty():
		var gap =  Control.new()
		gap.custom_minimum_size = Vector2(0, 4)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_form.add_child(gap)
		_reset = _key("恢复默认")
		_reset.custom_minimum_size = Vector2(0, ROW_H + 4.0)
		_reset.focus_mode = Control.FOCUS_NONE
		_reset.pressed.connect(_on_reset.bind(id))
		_form.add_child(_reset)
	_sync_form()
	_fit_preview.call_deferred()


func _lock_denied() -> void :
	var tagged =  {}
	for title in _heads:
		var head: Array = _heads[title]
		if (head[1] as Array).all( func(k: Variant) -> bool: return not RoomRules.mine(RoomRules.tune_perm(str(k)))):
			_denied_tag(head[0] as Label)
			for k in head[1]:
				tagged[str(k)] = true
	for key in _inputs:
		if RoomRules.mine(RoomRules.tune_perm(str(key))):
			continue
		var ctl: Variant = _inputs[key]
		if ctl is LineEdit:
			(ctl as LineEdit).editable = false
			(ctl as LineEdit).modulate.a = 0.45
		elif ctl is BaseButton:
			(ctl as BaseButton).disabled = true
			(ctl as BaseButton).modulate.a = 0.45
		if _names.has(key) and not tagged.has(str(key)):
			_denied_tag(_names[key] as Label)


func _denied_tag(after: Label) -> void :
	var tag =  UIStyle.label("无权限", 15, UIStyle.TEXT_DIM)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	after.get_parent().add_child(tag)
	after.get_parent().move_child(tag, after.get_index() + 1)


func _fit_preview() -> void :
	if _form == null or _detail == null:
		return
	var col =  _preview.get_parent() as VBoxContainer
	var room =  _root.size.y - MARGIN.y - _detail.global_position.y - DETAIL_PAD * 2.0
	var used =  0.0
	var n =  0
	for c in col.get_children():
		var ctl =  c as Control
		if ctl != null and ctl != _preview and ctl.visible:
			used += ctl.get_combined_minimum_size().y
			n += 1
	used += n * col.get_theme_constant("separation")
	var fit =  room - used - col.get_theme_constant("separation")
	_preview.visible = fit >= PREVIEW_MIN
	_preview.custom_minimum_size.y = clampf(fit, PREVIEW_MIN, PREVIEW)


func _group_head(title: String, keys: Array) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "PlainRow"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, ROW_H + 2.0)
	var row =  HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var arrow =  UIStyle.label("▼" if title == _open_group else "▶", 11, UIStyle.TEXT_DIM)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(arrow)
	var l =  UIStyle.label(title, 18, UIStyle.TEXT, 700)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	_heads[title] = [l, keys]
	b.pressed.connect(_on_group.bind(title))
	return b


func _tune_row(id: String, key: String) -> Control:
	var f: Dictionary = SpawnTune.FIELDS[key]
	if f.has("pick"):
		return _pick_row(id, key)
	var row =  HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, DROP_H if _aligned else ROW_H)
	row.add_theme_constant_override("separation", 10)
	var name_l =  UIStyle.label(str(f.name), 18, UIStyle.TEXT_DIM)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_l)
	_names[key] = name_l
	if f.has("flag"):
		var c =  CheckBox.new()
		c.theme_type_variation = "InkCheckBox"
		c.focus_mode = Control.FOCUS_NONE
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.toggled.connect(_on_flag.bind(id, key))
		row.add_child(c)
		_inputs[key] = c
		if _aligned:
			name_l.size_flags_horizontal = Control.SIZE_FILL
			name_l.custom_minimum_size.x = LABEL_W
			return row
		var pad =  Control.new()
		pad.custom_minimum_size = Vector2(UNIT_W, 0)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pad)
		return row
	var e =  LineEdit.new()
	e.custom_minimum_size = Vector2(FIELD_W, 0)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	e.select_all_on_focus = true
	e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL if float(f.lo) >= 0.0 else LineEdit.KEYBOARD_TYPE_DEFAULT
	e.add_theme_font_size_override("font_size", 18)
	e.theme_type_variation = "PlainField"
	e.text_changed.connect(_on_field_typed.bind(id, key, e))
	e.focus_entered.connect(_on_field_focus.bind(e))
	e.gui_input.connect(_on_field_input.bind(e))
	e.text_submitted.connect(_on_field_submit.bind(id, key, e))
	e.focus_exited.connect(_on_field_left.bind(id, key, e))
	row.add_child(e)
	var u =  UIStyle.label(str(f.unit), 16, UIStyle.TEXT_DIM)
	u.custom_minimum_size = Vector2(UNIT_W, 0)
	u.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(u)
	_inputs[key] = e
	return row


func _pick_row(id: String, key: String) -> Control:
	var row =  HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, DROP_H)
	row.add_theme_constant_override("separation", 10)
	var name_l =  UIStyle.label(str(SpawnTune.FIELDS[key].name), 18, UIStyle.TEXT_DIM)
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_l)
	_names[key] = name_l
	var o =  OptionButton.new()
	o.theme_type_variation = "PlainDrop"
	o.focus_mode = Control.FOCUS_NONE
	o.custom_minimum_size = Vector2(0, DROP_H)
	o.clip_text = true
	o.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	o.alignment = HORIZONTAL_ALIGNMENT_LEFT
	o.fit_to_longest_item = false
	o.get_popup().theme_type_variation = "PlainPopup"
	o.get_popup().about_to_popup.connect(_place_drop.bind(o), CONNECT_DEFERRED)
	for c in SpawnTune.choices(id, key):
		o.add_item(Lang.t(str(c[1])))
		o.set_item_metadata(o.item_count - 1, int(c[0]))
	o.item_selected.connect(_on_drop.bind(o, id, key))
	if _aligned:
		name_l.custom_minimum_size.x = LABEL_W
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.custom_minimum_size.x = FIELD_W + UNIT_W + 10.0
	row.add_child(o)
	_inputs[key] = o
	return row


func _stat_row(text: String, value: String) -> Control:
	var row =  HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_H)
	row.add_theme_constant_override("separation", 24)
	var l =  UIStyle.label(text, 18, UIStyle.TEXT_DIM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var v =  UIStyle.label(value, 18, Color.WHITE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(v)
	return row


func _sync_form() -> void :
	var id =  _form_id
	var mine =  SpawnTune.mine(id)
	var v =  SpawnTune.resolved(id, mine)
	for key in _inputs:
		var ctl = _inputs[key]
		var value =  float(v.get(key, 0.0))
		if ctl is LineEdit:
			var e =  ctl as LineEdit
			if not e.has_focus():
				e.text = SpawnTune.shown(key, value)
		elif ctl is CheckBox:
			(ctl as CheckBox).set_pressed_no_signal(value > 0.5)
		elif ctl is OptionButton:
			var o =  ctl as OptionButton
			for i in o.item_count:
				if int(o.get_item_metadata(i)) == int(value):
					if o.selected != i:
						o.select(i)
					break
	for key in _names:
		(_names[key] as Label).add_theme_color_override("font_color", NAME_EDITED if mine.has(key) else UIStyle.TEXT_DIM)
	for title in _heads:
		var head: Array = _heads[title]
		var hit =  false
		for key in head[1]:
			hit = hit or mine.has(key)
		(head[0] as Label).add_theme_color_override("font_color", NAME_EDITED if hit else UIStyle.TEXT)
	if _reset != null:
		_reset.disabled = mine.is_empty()
	_mark(id)


func _mark(id: String) -> void :
	if _marks.has(id):
		(_marks[id] as Control).visible = SpawnTune.edited(id)


func _on_group(title: String) -> void :
	_open_group = "" if _open_group == title else title
	_rebuild.call_deferred()


func _on_field_focus(e: LineEdit) -> void :
	_fresh = e
	e.select_all.call_deferred()


func _on_field_input(event: InputEvent, e: LineEdit) -> void :
	var mb =  event as InputEventMouseButton
	if mb != null and not mb.pressed and _fresh == e:
		_fresh = null
		e.select_all.call_deferred()


func _on_field_typed(text: String, id: String, key: String, e: LineEdit) -> void :
	var clean =  ""
	for ch in text:
		if "0123456789.-,，。".contains(ch):
			clean += ch
	if clean != text and is_instance_valid(e):
		var col =  e.caret_column - (text.length() - clean.length())
		e.text = clean
		e.caret_column = clampi(col, 0, clean.length())
	var t =  clean.replace(",", ".").replace("，", ".").replace("。", ".")
	if not t.is_valid_float():
		return
	SpawnTune.put(id, key, t.to_float())
	if id == _form_id:
		_sync_form()


func _on_field_submit(_text: String, id: String, key: String, e: LineEdit) -> void :
	_on_field_left(id, key, e)
	if is_instance_valid(e):
		e.release_focus()


func _on_field_left(id: String, key: String, e: LineEdit) -> void :
	if not is_instance_valid(e):
		return
	_on_field_typed(e.text, id, key, e)
	if id == _form_id and e.is_inside_tree():
		e.text = SpawnTune.shown(key, SpawnTune.value(id, key))
		e.caret_column = e.text.length()


func _on_flag(on: bool, id: String, key: String) -> void :
	SpawnTune.put(id, key, 1.0 if on else 0.0)
	_sync_form()


func _place_drop(o: OptionButton) -> void :
	if not is_instance_valid(o):
		return
	var pop =  o.get_popup()
	var top =  o.get_screen_position()
	var below =  int(top.y + o.size.y * o.get_global_transform_with_canvas().get_scale().y)
	if not pop.visible or pop.position.y >= below:
		return
	var up =  int(top.y) - pop.size.y
	if up >= 0:
		pop.position = Vector2i(pop.position.x, up)


func _on_drop(index: int, o: OptionButton, id: String, key: String) -> void :
	SpawnTune.put(id, key, float(int(o.get_item_metadata(index))))
	_sync_form()


func _armor_sig() -> String:
	var a =  DollArmor.of_ragdoll(player.ragdoll) if is_instance_valid(player) else null
	return ",".join(a.worn_ids()) if a != null else ""


func _wearing(id: String) -> bool:
	return _armor_sig().split(",").has(id)


func _sync_wear() -> void :
	_wear_sig = _armor_sig()
	if _wear != null:
		_wear.text = Lang.t("脱下") if _wearing(_form_id) else Lang.t("穿上")


func _on_wear(id: String) -> void :
	armor_worn.emit(id, not _wearing(id))


func _on_reset(id: String) -> void :
	var f =  get_viewport().gui_get_focus_owner()
	if f != null and _form.is_ancestor_of(f):
		f.release_focus()
	SpawnTune.reset(id)
	if id == _form_id:
		_sync_form()
	_mark(id)
