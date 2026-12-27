class_name AchievementsPage
extends MenuPage

const DETAIL_W =  440.0
const GROUP_ICONS =  {"": "trophy.svg", "sandbox": "set_physics.svg", "combat": "weapons.svg", "time": "ach_time.svg", "versus": "badge.svg"}
const TILE =  Vector2(300.0, 112.0)
const TILE_GAP =  12
const EMBLEM =  84.0
const BIG =  208.0
const PAD =  22.0
const FILL =  Color(0.0, 0.0, 0.0, 0.86)
const EDGE =  Color(1.0, 1.0, 1.0, 0.2)
const LOCKED =  Color(0.52, 0.55, 0.6)
const GRAY_SHADER =  "shader_type canvas_item;\r\nuniform float gray = 1.0;\r\nvoid fragment() {\r\n\tvec4 c = texture(TEXTURE, UV);\r\n\tfloat l = dot(c.rgb, vec3(0.299, 0.587, 0.114));\r\n\tc.rgb = mix(c.rgb, vec3(l * 0.5), gray);\r\n\tCOLOR = c * COLOR;\r\n}"








static var _gray: Shader

var _filter =  ""
var _picked =  ""
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _grid: GridContainer
var _detail: VBoxContainer
var _count_label: Label
var _bar: Control
var _tiers_label: Label
var _tiles =  {}
var _group =  ButtonGroup.new()
var _sig =  ""


func _ready() -> void :
	_build_page(Achievements.tr2("成就", "Achievements"))
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var tab_group =  ButtonGroup.new()
	header_extra.add_theme_constant_override("separation", 10)
	var groups: Array = [["", "全部", "All"]]
	groups.append_array(Achievements.GROUPS)
	for g: Array in groups:
		var key =  str(g[0])
		var tab =  slant("Tab_" + (key if key != "" else "all"), Achievements.tr2(str(g[1]), str(g[2])), 
			str(GROUP_ICONS.get(key, "trophy.svg")), SLANT_TAB)
		(tab.get_node("Text") as Label).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		slant_fit(tab, [], SLANT_TAB.x)
		tab.toggle_mode = true
		tab.button_group = tab_group
		tab.button_pressed = key == _filter
		tab.set_meta("group", key)
		tab.toggled.connect( func(on: bool) -> void :
			if on:
				_filter = key
				_fill())
		header_extra.add_child(tab)
		_tabs.append(tab)

	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)

	var left =  VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	left.add_child(_summary())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", TILE_GAP)
	_grid.add_theme_constant_override("v_separation", TILE_GAP)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_grid)
	_scroll.resized.connect(_fit_columns)

	var right =  PanelContainer.new()
	right.add_theme_stylebox_override("panel", UIStyle.ink_panel(FILL, EDGE, PAD))
	right.custom_minimum_size = Vector2(DETAIL_W, 0)
	row.add_child(right)
	var detail_scroll =  ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(detail_scroll)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 10)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(_detail)

	slant_back()
	Achievements.events.changed.connect(_on_changed)
	hide()


func _opening() -> void :
	Achievements.start()
	_sig = ""
	_fill()


func _initial_focus() -> Control:
	for t in _tabs:
		if t.button_pressed:
			return t
	return back_button


func _on_changed() -> void :
	if visible:
		_fill()


func _summary() -> Control:
	var p =  PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.ink_panel(FILL, EDGE, 16.0))
	var h =  HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	p.add_child(h)
	_count_label = _raw(UIStyle.title("", 40))
	_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_count_label)
	var col =  VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	h.add_child(col)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 12)
	_bar.draw.connect(_draw_bar)
	col.add_child(_bar)
	_tiers_label = _raw(UIStyle.label("", 16, UIStyle.TEXT_DIM, 700))
	col.add_child(_tiers_label)
	return p


func _draw_bar() -> void :
	var w =  _bar.size.x
	var h =  _bar.size.y
	_bar.draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.08))
	var all =  Achievements.defs()
	if all.is_empty():
		return
	var x =  0.0
	var step =  w / float(all.size())
	for tier in Achievements.Tier.values():
		for d: Dictionary in all:
			if int(d.tier) == tier and Achievements.is_unlocked(str(d.id)):
				_bar.draw_rect(Rect2(x, 0, step + 0.5, h), Achievements.TIER_COLORS[tier])
				x += step
	_bar.draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.25), false, 1.0)


func _fill() -> void :
	if not is_inside_tree():
		return
	var all =  Achievements.defs()
	var got =  Achievements.count()
	_count_label.text = "%d / %d" % [got, all.size()]
	var parts =  PackedStringArray()
	for tier in Achievements.Tier.values():
		var n =  0
		var have =  0
		for d: Dictionary in all:
			if int(d.tier) == tier:
				n += 1
				if Achievements.is_unlocked(str(d.id)):
					have += 1
		var row: Array = Achievements.TIER_NAMES[tier]
		parts.append("%s %d/%d" % [Achievements.tr2(str(row[0]), str(row[1])), have, n])
	_tiers_label.text = "   ".join(parts)
	_bar.queue_redraw()
	var sig =  str([_filter, Achievements.export_data().hash(), Lang.current, int(Achievements.play_secs() / 60.0)])
	if sig == _sig:
		return
	_sig = sig
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_tiles.clear()
	var first =  ""
	for d: Dictionary in all:
		if _filter != "" and str(d.group) != _filter:
			continue
		var b =  _tile(d)
		_grid.add_child(b)
		_tiles[str(d.id)] = b
		if first == "":
			first = str(d.id)
	_fit_columns()
	var pick =  _picked if _tiles.has(_picked) else first
	if pick != "":
		(_tiles[pick] as Button).button_pressed = true
		_show(Achievements.def(pick))


func _fit_columns() -> void :
	if _grid == null or _scroll == null:
		return
	var w =  _scroll.size.x - 14.0
	_grid.columns = maxi(1, int((w + TILE_GAP) / (TILE.x + TILE_GAP)))
	var cols =  _grid.columns
	var each =  floorf((w - TILE_GAP * (cols - 1)) / float(cols))
	for c in _grid.get_children():
		(c as Control).custom_minimum_size.x = maxf(TILE.x * 0.8, each)


func _tile(d: Dictionary) -> Button:
	var id =  str(d.id)
	var on =  Achievements.is_unlocked(id)
	var b =  Button.new()
	b.theme_type_variation = "InkTile"
	b.toggle_mode = true
	b.button_group = _group
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = TILE
	var m =  MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var h =  HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	var em =  _emblem(d, EMBLEM)
	em.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(em)
	var col =  VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(col)
	var t =  _raw(UIStyle.label(Achievements.title(d), 21, Color.WHITE if on else LOCKED, 700))
	t.add_theme_font_override("font", UIStyle.display())
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(t)
	var how =  _raw(UIStyle.label(Achievements.how(d), 14, UIStyle.TEXT_DIM))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.max_lines_visible = 2
	how.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(how)
	var goal =  Achievements.goal_of(d)
	if not on and goal > 0.0 and Achievements.shows(d):
		col.add_child(_progress_bar(d, 6.0))
	elif on:
		col.add_child(_raw(UIStyle.label(_date(Achievements.unlocked_at(id)), 13, Achievements.tier_color(d), 700)))
	b.toggled.connect( func(pressed: bool) -> void :
		if pressed:
			_picked = id
			_show(d))
	return b


func _emblem(d: Dictionary, px: float) -> Control:
	var on =  Achievements.is_unlocked(str(d.id))
	var box =  Control.new()
	box.custom_minimum_size = Vector2(px, px)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr =  TextureRect.new()
	tr.texture = Achievements.icon_of(d)
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tr)
	if not on and Achievements.shows(d):
		if _gray == null:
			_gray = Shader.new()
			_gray.code = GRAY_SHADER
		var mat =  ShaderMaterial.new()
		mat.shader = _gray
		tr.material = mat
		var lock =  Control.new()
		lock.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.draw.connect( func() -> void : _draw_lock(lock, px))
		box.add_child(lock)
	return box


static func _draw_lock(c: Control, px: float) -> void :
	var s =  px * 0.26
	var at =  Vector2(px * 0.5, px * 0.5)
	c.draw_circle(at, s * 1.05, Color(0, 0, 0, 0.6))
	var body =  Rect2(at.x - s * 0.5, at.y - s * 0.12, s, s * 0.72)
	c.draw_arc(Vector2(at.x, body.position.y), s * 0.3, PI, TAU, 16, Color.WHITE, maxf(2.0, px * 0.035), true)
	c.draw_rect(body, Color.WHITE)


func _progress_bar(d: Dictionary, h: float) -> Control:
	var bar =  Control.new()
	bar.custom_minimum_size = Vector2(0, h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k =  clampf(Achievements.have_of(d) / maxf(Achievements.goal_of(d), 1.0), 0.0, 1.0)
	var tint =  Achievements.tier_color(d)
	bar.draw.connect( func() -> void :
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(1, 1, 1, 0.1))
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * k, bar.size.y)), tint))
	return bar


func _show(d: Dictionary) -> void :
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	if d.is_empty():
		return
	var id =  str(d.id)
	var on =  Achievements.is_unlocked(id)
	var shown =  Achievements.shows(d)
	var tint =  Achievements.tier_color(d) if shown else LOCKED
	var top =  HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail.add_child(top)
	top.add_child(_emblem(d, BIG))
	var tier =  _raw(UIStyle.label("%s  ·  %s" % [Achievements.tier_name(d) if shown else "?", 
		_group_name(str(d.group))], 15, tint, 700))
	tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.add_child(tier)
	var name_label =  _raw(UIStyle.title(Achievements.title(d), 38, Color.WHITE if on else UIStyle.TEXT))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(name_label)
	if shown:
		var other =  _raw(UIStyle.label(str(d.zh if Lang.is_en() else d.en), 16, UIStyle.TEXT_DIM))
		other.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_detail.add_child(other)
	var line =  ColorRect.new()
	line.color = Color(tint, 0.9)
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(line)
	var how =  _raw(UIStyle.label(Achievements.how(d), 19, UIStyle.TEXT))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(how)
	var goal =  Achievements.goal_of(d)
	if goal > 0.0 and shown:
		var have =  minf(Achievements.have_of(d), goal) if not on else goal
		var txt =  ""
		if d.has("secs"):
			txt = "%s / %s" % [_duration(have), _duration(goal)]
		else:
			txt = "%d / %d" % [int(have), int(goal)]
		_detail.add_child(_raw(UIStyle.label("%s  %s" % [Achievements.tr2("进度", "Progress"), txt], 16, UIStyle.TEXT_DIM, 700)))
		var bar =  _progress_bar(d, 8.0)
		if on:
			bar.draw.connect( func() -> void : bar.draw_rect(Rect2(Vector2.ZERO, bar.size), tint))
		_detail.add_child(bar)
	var badge =  Achievements.badge_of(d)
	if badge != "" and shown:
		var row =  HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var tex =  NetProfile.icon(int(d.badge))
		if tex != null:
			var ic =  TextureRect.new()
			ic.texture = tex
			ic.custom_minimum_size = Vector2(28, 28)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic)
		var bl =  _raw(UIStyle.label(Achievements.tr2("奖励：联机徽章「%s」", "Reward: the \"%s\" online badge") % badge, 17, 
			Achievements.tier_color(d), 700))
		bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bl)
		_detail.add_child(row)
	var state =  _raw(UIStyle.label(_date(Achievements.unlocked_at(id)) if on else Achievements.tr2("尚未解锁", "Locked"), 
		16, tint if on else UIStyle.TEXT_DIM, 700))
	_detail.add_child(state)


func _group_name(g: String) -> String:
	for row: Array in Achievements.GROUPS:
		if str(row[0]) == g:
			return Achievements.tr2(str(row[1]), str(row[2]))
	return ""


static func _duration(secs: float) -> String:
	if secs < 3600.0:
		return Achievements.tr2("%d 分钟", "%d min") % int(secs / 60.0)
	var h =  secs / 3600.0
	var t =  ("%.1f" % h) if h < 10.0 and absf(h - roundf(h)) > 0.05 else str(int(roundf(h)))
	return Achievements.tr2("%s 小时", "%s h") % t


static func _date(unix: int) -> String:
	if unix <= 0:
		return ""
	var dt =  Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	var s =  "%04d-%02d-%02d %02d:%02d" % [int(dt.year), int(dt.month), int(dt.day), int(dt.hour), int(dt.minute)]
	return Achievements.tr2("解锁于 %s", "Unlocked %s") % s


static func _raw(l: Label) -> Label:
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l
