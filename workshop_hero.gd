class_name WorkshopHero
extends Control

signal opened(mod: Dictionary)

const SIDE_W =  360.0
const ROWS =  5
const GAP =  14.0
const ADVANCE =  7.0
const FADE =  0.35
const CUT =  26.0
const PAD =  34.0
const LINE =  2.0
const FILL =  Color(0.0, 0.0, 0.0, 0.86)
const VOID =  Color(0.07, 0.075, 0.085)
const DIM =  Color(0.72, 0.74, 0.78)

var items: Array = []
var label =  "官方推荐"

var _index =  0
var _clock =  0.0
var _fade =  1.0
var _tex: Texture2D
var _old_tex: Texture2D
var _rows: Array[Row] = []
var _side: VBoxContainer
var _info: VBoxContainer
var _title: Label
var _meta: Label
var _summary: Label
var _view: SlantButton
var _stage: Control
var _tag: Control


class Row:
	extends Button

	var mod: Dictionary = {}
	var progress =  0.0
	var on =  false
	var _tex: Texture2D
	var _title =  TextLine.new()
	var _sub =  TextLine.new()
	var _w =  -1.0
	var _hover =  false

	func _init() -> void :
		flat = true
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		mouse_entered.connect( func() -> void :
			_hover = true
			queue_redraw())
		mouse_exited.connect( func() -> void :
			_hover = false
			queue_redraw())
		resized.connect( func() -> void :
			_w = -1.0
			queue_redraw())

	func setup(m: Dictionary) -> void :
		mod = m
		_w = -1.0
		var path =  str(m.get("thumb", ""))
		if path == "":
			path = str(m.get("cover", ""))
		Workshop.image(self, path, func(tex: Texture2D) -> void :
			if is_instance_valid(self) and mod == m:
				_tex = tex
				queue_redraw())

	func _draw() -> void :
		var w =  size.x
		var h =  size.y
		if w < 8.0:
			return
		var ih =  h - 16.0
		var iw =  roundf(ih * 16.0 / 9.0)
		if absf(_w - w) > 0.5:
			_w = w
			var tw =  maxf(10.0, w - iw - 34.0)
			_title.clear()
			_title.add_string(WordFilter.other(str(mod.get("title", ""))), UIStyle.font(700), 16)
			_title.width = tw
			_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_sub.clear()
			_sub.add_string("%s  ·  %s" % [Lang.t(WorkshopCard.kind_name(mod)), WordFilter.other(str(mod.get("author", "")))], 
				UIStyle.font(400), 13)
			_sub.width = tw
			_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var r =  Rect2(Vector2.ZERO, size)
		draw_rect(r, Color.WHITE if on else (Color(1, 1, 1, 0.07) if _hover or has_focus() else Color(0, 0, 0, 0.86)))
		draw_rect(r.grow( - LINE * 0.5), Color(1, 1, 1, 0.9 if on else (0.6 if _hover or has_focus() else 0.16)), false, LINE)
		var img =  Rect2(8.0, 8.0, iw, ih)
		if _tex != null:
			WorkshopCard.draw_cover(self, _tex, img, 0.0)
		else:
			draw_rect(img, VOID)
		var ink =  Color.BLACK if on else Color.WHITE
		var ty =  (h - _title.get_size().y - _sub.get_size().y - 2.0) * 0.5
		_title.draw(get_canvas_item(), Vector2(iw + 22.0, ty), ink)
		_sub.draw(get_canvas_item(), Vector2(iw + 22.0, ty + _title.get_size().y + 2.0), Color(0.3, 0.3, 0.3) if on else DIM)
		if on and progress > 0.0:
			draw_rect(Rect2(0.0, h - 4.0, w * progress, 4.0), Color.BLACK)


func _init() -> void :
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stage.gui_input.connect( func(ev: InputEvent) -> void :
		var mb =  ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not items.is_empty():
			opened.emit(items[_index]))
	_stage.draw.connect(_draw_stage)
	add_child(_stage)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 10)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_info)
	_info.minimum_size_changed.connect(_place_info, CONNECT_DEFERRED)
	_tag = Control.new()
	_tag.custom_minimum_size = Vector2(0, 30)
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.draw.connect( func() -> void :
		WorkshopCard.draw_tag(_tag, Vector2.ZERO, Lang.t(label), true, 15))
	_info.add_child(_tag)
	_title = UIStyle.title("", 46)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.max_lines_visible = 2
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	_info.add_child(_title)
	_meta = UIStyle.label("", 16, DIM, 600)
	_meta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_info.add_child(_meta)
	_summary = UIStyle.label("", 17, UIStyle.TEXT)
	_summary.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.max_lines_visible = 2
	_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_info.add_child(_summary)
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(gap)
	_view = MenuPage.slant("View", "查看", "info.svg", Vector2(190, 50))
	_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_view.pressed.connect( func() -> void :
		if not items.is_empty():
			opened.emit(items[_index]))
	_info.add_child(_view)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", - int(LINE))
	add_child(_side)
	resized.connect(_place)


func set_items(list: Array, tag: String) -> void :
	items = list.slice(0, ROWS)
	label = tag
	_tag.queue_redraw()
	for r in _rows:
		r.queue_free()
	_rows.clear()
	for i in items.size():
		var row =  Row.new()
		row.setup(items[i])
		row.custom_minimum_size = Vector2(0, 0)
		row.pressed.connect( func() -> void :
			if i == _index:
				opened.emit(items[i])
			else:
				_show(i, true))
		_side.add_child(row)
		_rows.append(row)
	_index = 0
	_show(0, false)
	_place()


func _place() -> void :
	var side =  SIDE_W if size.x > 900.0 else 0.0
	_side.visible = side > 0.0
	_stage.position = Vector2.ZERO
	_stage.size = Vector2(size.x - side - (GAP if side > 0.0 else 0.0), size.y)
	_side.position = Vector2(size.x - side, 0.0)
	_side.size = Vector2(side, size.y)
	var rh =  floorf((size.y + LINE * (ROWS - 1)) / ROWS)
	for r in _rows:
		r.custom_minimum_size = Vector2(side, rh)
	_place_info()
	_stage.queue_redraw()


func _place_info() -> void :
	var w =  minf(_stage.size.x * 0.58, 640.0)
	_info.custom_minimum_size = Vector2(w, 0.0)
	_info.size = Vector2(w, 0.0)
	_info.reset_size()
	_info.position = Vector2(PAD, maxf(PAD, _stage.size.y - _info.size.y - PAD))


func _show(i: int, _user: bool) -> void :
	if items.is_empty():
		_title.text = ""
		_meta.text = ""
		_summary.text = ""
		_view.hide()
		_tex = null
		_stage.queue_redraw()
		return
	_view.show()
	_index = clampi(i, 0, items.size() - 1)
	_clock = 0.0
	var m: Dictionary = items[_index]
	_title.text = WordFilter.other(str(m.get("title", "")))
	var bits: Array[String] = [WordFilter.other(str(m.get("author", ""))), Lang.t(WorkshopCard.kind_name(m))]
	if m.has("downloads"):
		bits.append(Lang.t("%s 次下载") % WorkshopCard.count_text(int(m.downloads)))
	_meta.text = "  ·  ".join(bits)
	_summary.text = WordFilter.other(str(m.get("summary", ""))).strip_edges()
	_summary.visible = _summary.text != ""
	for k in _rows.size():
		_rows[k].on = k == _index
		_rows[k].progress = 0.0
		_rows[k].queue_redraw()
	_old_tex = _tex
	_fade = 0.0
	var path =  str(m.get("cover", ""))
	if path == "":
		path = str(m.get("thumb", ""))
	_tex = null
	Workshop.image(self, path, func(tex: Texture2D) -> void :
		if is_instance_valid(self) and not items.is_empty() and items[_index] == m:
			_tex = tex
			_stage.queue_redraw())
	_place()


func _process(dt: float) -> void :
	if not is_visible_in_tree() or items.is_empty():
		return
	if _fade < 1.0:
		_fade = minf(1.0, _fade + dt / FADE)
		_stage.queue_redraw()
	var held =  get_global_rect().has_point(get_global_mouse_position()) and DisplayServer.mouse_get_button_state() == 0
	if items.size() > 1 and not held:
		_clock += dt
		if _clock >= ADVANCE:
			_show((_index + 1) % items.size(), false)
	if _index < _rows.size():
		_rows[_index].progress = clampf(_clock / ADVANCE, 0.0, 1.0) if items.size() > 1 else 0.0
		_rows[_index].queue_redraw()


func _draw_stage() -> void :
	var w =  _stage.size.x
	var h =  _stage.size.y
	if w < 8.0 or h < 8.0:
		return
	var pts =  WorkshopCard.shape(w, h, CUT)
	SlantButton.fill(_stage, pts, VOID)
	var r =  Rect2(0.0, 0.0, w, h)
	if _old_tex != null and _fade < 1.0:
		WorkshopCard.draw_cover(_stage, _old_tex, r, 0.0)
	if _tex != null:
		WorkshopCard.draw_cover(_stage, _tex, r, 0.0, Color(1, 1, 1, _fade if _old_tex != null else 1.0))
	var shade =  Color(0, 0, 0, 0.88)
	var clear =  Color(0, 0, 0, 0.0)
	_stage.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.7, 0), Vector2(w * 0.7, h), Vector2(0, h)]), 
		PackedColorArray([Color(0, 0, 0, 0.55), clear, clear, shade]))
	_stage.draw_polygon(PackedVector2Array([Vector2(0, h * 0.45), Vector2(w, h * 0.45), Vector2(w, h), Vector2(0, h)]), 
		PackedColorArray([clear, clear, Color(0, 0, 0, 0.6), shade]))
	if items.size() > 1:
		var dot =  26.0
		var x =  w - PAD - CUT - items.size() * (dot + 6.0)
		for k in items.size():
			_stage.draw_rect(Rect2(x + k * (dot + 6.0), PAD + 8.0, dot, 4.0), Color(1, 1, 1, 1.0 if k == _index else 0.3))
	SlantButton.edge(_stage, pts, Color(1, 1, 1, 0.16), LINE)
