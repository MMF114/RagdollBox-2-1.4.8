class_name NewsPage
extends MenuPage

const LIST_WIDTH =  440
const TEXT_WIDTH =  980
const PAD =  22
const EDGE =  Color(1.0, 1.0, 1.0, 0.2)
const FILL =  Color(0.0, 0.0, 0.0, 0.86)
const NAMES =  ["往期公告", "最新公告"]

var _latest_view: Control
var _past_view: Control
var _latest_box: VBoxContainer
var _list: VBoxContainer
var _detail: VBoxContainer
var _toggle: SlantButton
var _group =  ButtonGroup.new()
var _picked =  ""
var _past =  false


func _ready() -> void :
	_build_page("公告")
	var stack =  Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(stack)

	var latest =  _panel()
	latest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(latest)
	_latest_box = VBoxContainer.new()
	latest.add_child(_latest_box)
	_latest_view = latest

	var past =  HBoxContainer.new()
	past.add_theme_constant_override("separation", 12)
	past.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(past)
	_past_view = past
	var left =  _panel()
	left.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	past.add_child(left)
	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var right =  _panel()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	past.add_child(right)
	_detail = VBoxContainer.new()
	right.add_child(_detail)

	_toggle = slant("Past", NAMES[0], "news.svg", SLANT_FOOT)
	_toggle.pressed.connect( func() -> void : _show_past( not _past))
	footer_left.add_child(_toggle)
	slant_fit(_toggle, NAMES, SLANT_FOOT.x)
	slant_back()
	NetNews.events.updated.connect(_fill)
	hide()


func _opening() -> void :
	slant_fit(_toggle, NAMES, SLANT_FOOT.x)
	_show_past(false)
	NetNews.fetch(self)
	NetNews.mark_read()


func _initial_focus() -> Control:
	return _toggle


func _show_past(on: bool) -> void :
	_past = on
	title_label.text = "往期公告" if on else "公告"
	(_toggle.get_node("Text") as Label).text = NAMES[1] if on else NAMES[0]
	_latest_view.visible = not on
	_past_view.visible = on
	_fill()


func _fill() -> void :
	if not is_inside_tree():
		return
	if visible:
		NetNews.mark_read()
	var rows =  NetNews.news
	_toggle.disabled = rows.size() < 1 and not _past
	_toggle.modulate.a = 0.55 if _toggle.disabled else 1.0
	if not _past:
		_clear(_latest_box)
		if rows.is_empty():
			_latest_box.add_child(_empty())
		else:
			_article(_latest_box, rows[0], TEXT_WIDTH)
		return
	_clear(_list)
	var keep: Button = null
	for n in rows:
		var b =  _row(n)
		_list.add_child(b)
		if str(n.get("id", "")) == _picked:
			keep = b
	if rows.is_empty():
		_list.add_child(_empty())
		_clear(_detail)
		return
	var pick =  keep if keep != null else _list.get_child(0) as Button
	pick.button_pressed = true


func _row(n: Dictionary) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "InkTile"
	b.toggle_mode = true
	b.button_group = _group
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 76)
	var m =  MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)
	var t =  _raw(UIStyle.label(NetNews.pick(n, "title"), 19, Color.WHITE, 700))
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(t)
	col.add_child(_raw(UIStyle.label(NetNews.date(int(n.get("time", 0))), 15, UIStyle.TEXT_DIM)))
	b.toggled.connect( func(on: bool) -> void :
		if on:
			_open(n))
	return b


func _open(n: Dictionary) -> void :
	_picked = str(n.get("id", ""))
	_clear(_detail)
	_article(_detail, n, 0)


func _article(box: VBoxContainer, n: Dictionary, width: int) -> void :
	box.add_theme_constant_override("separation", 12)
	var head =  VBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	box.add_child(head)
	var title =  _raw(UIStyle.title(NetNews.pick(n, "title"), 34))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(_raw(UIStyle.label(NetNews.date(int(n.get("time", 0))), 16, UIStyle.TEXT_DIM)))
	var line =  ColorRect.new()
	line.color = Color.WHITE
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	var scroll =  ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var text =  _raw(UIStyle.label(NetNews.pick(n, "body"), 20, UIStyle.TEXT))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_constant_override("line_spacing", 8)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if width > 0:
		text.size_flags_horizontal = Control.SIZE_FILL
		text.custom_minimum_size = Vector2(width, 0)
		title.custom_minimum_size = Vector2(width, 0)
	scroll.add_child(text)


func _empty() -> Label:
	var l =  UIStyle.label("暂无公告" if NetNews.state != NetNews.State.FETCHING else "…", 20, UIStyle.TEXT_DIM, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(0, 120)
	return l


func _panel() -> PanelContainer:
	var p =  PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.ink_panel(FILL, EDGE, PAD))
	return p


static func _raw(l: Label) -> Label:
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


static func _clear(n: Node) -> void :
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
