@tool
class_name SlantButton
extends Button

signal inked(ink: Color, hot: float)

const SLANT =  0.272
const EDGE_DROP =  0.626
const EDGE_IN =  0.184
const CUT_IN =  0.673
const CUT_MAX =  0.45
const LINE =  0.056
const TAB_GAP =  0.075
const TAB_DROP =  0.17
const TAB_LINE =  0.02
const INK =  Color.BLACK
const PAPER =  Color.WHITE
const HOVER_SCALE =  1.04
const PRESS_SCALE =  0.96
const IN_TIME =  0.1
const OUT_TIME =  0.16
const TEXT_CJK =  0.5
const TEXT_LATIN =  0.62
const TEXT_MIN =  12
const ART =  "res://resources/ui/menu/"
const ICON_X =  0.5
const ICON_SIZE =  0.56
const TEXT_LEFT =  0.86
const TEXT_RIGHT =  0.36
const CAPTION =  Color(0.72, 0.72, 0.72)
const CAPTION_HOT =  Color(0.3, 0.3, 0.3)

static var keyboard =  false

@export var grow_from_left =  true:
	set(v):
		grow_from_left = v
		_pivot()
@export var bevel =  0.0:
	set(v):
		bevel = v
		queue_redraw()

var _hot =  0.0
var _mouse =  false
var _focus =  false
var _lit_kb =  false
var _tw: Tween


func _init() -> void :
	flat = true
	focus_mode = Control.FOCUS_ALL


func _ready() -> void :
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	mouse_entered.connect(_set_mouse.bind(true))
	mouse_exited.connect(_set_mouse.bind(false))
	focus_entered.connect(_set_focus.bind(true))
	focus_exited.connect(_set_focus.bind(false))
	button_down.connect(_press.bind(true))
	button_up.connect(_press.bind(false))
	toggled.connect( func(_on: bool) -> void : _refresh())
	resized.connect(_on_resized)
	_on_resized()
	if _picked():
		_hot = 1.0
	_paint()


func _input(event: InputEvent) -> void :
	if event is InputEventKey or event is InputEventJoypadButton:
		keyboard = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		keyboard = true
	elif event is InputEventMouseButton or event is InputEventScreenTouch:
		keyboard = false
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0:
		keyboard = false
	if _focus and keyboard != _lit_kb:
		_refresh()


func _notification(what: int) -> void :
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fit_text.call_deferred()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_mouse = false
		_focus = has_focus()
		_kill()
		_hot = 1.0 if (_focus and keyboard) or _picked() else 0.0
		scale = Vector2.ONE
		_paint()
		queue_redraw()


static func shape(w: float, h: float, b: float = 0.0) -> PackedVector2Array:
	if b <= 0.0:
		var cut =  minf(CUT_IN * h, CUT_MAX * w)
		return PackedVector2Array([Vector2(SLANT * h, 0.0), Vector2(w, 0.0), Vector2(w - EDGE_IN * h, EDGE_DROP * h), 
			Vector2(w - cut, h), Vector2(0.0, h)])
	var k =  SLANT * b / h
	var y1 =  h - (1.0 - EDGE_DROP) * b
	return PackedVector2Array([Vector2(SLANT * b, 0.0), Vector2(w, 0.0), Vector2(w - k * y1, y1), 
		Vector2(w - k * h - minf((CUT_IN - SLANT) * b, CUT_MAX * w), h), Vector2(0.0, h)])


static func make(node_name: String, text: String, icon: String, size: Vector2, labelled: bool) -> SlantButton:
	var b =  SlantButton.new()
	b.name = node_name
	b.custom_minimum_size = size
	var h =  size.y
	var half =  h * ICON_SIZE * 0.5
	var ic =  TextureRect.new()
	ic.name = "Icon"
	ic.texture = load(ART + icon) as Texture2D
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.anchor_top = 0.5
	ic.anchor_bottom = 0.5
	ic.offset_top = - half
	ic.offset_bottom = half
	if labelled:
		ic.offset_left = h * ICON_X - half
		ic.offset_right = h * ICON_X + half
	else:
		ic.anchor_left = 0.5
		ic.anchor_right = 0.5
		ic.offset_left = - half
		ic.offset_right = half
	b.add_child(ic)
	if not labelled:
		b.tooltip_text = text
		return b
	var l =  Label.new()
	l.name = "Text"
	l.text = text
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.anchor_right = 1.0
	l.anchor_bottom = 1.0
	l.offset_left = h * TEXT_LEFT
	l.offset_right = - h * TEXT_RIGHT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UIStyle.display_marker())
	l.add_theme_font_size_override("font_size", int(h * 0.5))
	l.add_theme_color_override("font_color", Color.WHITE)
	b.add_child(l)
	return b


static func fill(ci: CanvasItem, pts: PackedVector2Array, c: Color) -> void :
	if pts.size() < 3:
		return
	ci.draw_colored_polygon(pts, c)
	var loop =  pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, c, 1.0, true)


static func para(r: Rect2, slant: float) -> PackedVector2Array:
	var s =  r.size.y * slant
	return PackedVector2Array([r.position + Vector2(s, 0.0), r.position + Vector2(r.size.x, 0.0), 
		r.position + Vector2(r.size.x - s, r.size.y), r.position + Vector2(0.0, r.size.y)])


static func edge(ci: CanvasItem, pts: PackedVector2Array, c: Color, width: float) -> void :
	var loop =  pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, c, width, true)


static func key_size(key: String, font: Font, fs: int) -> Vector2:
	var h =  roundf(fs * 1.45)
	return Vector2(maxf(h * 1.35, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + h * 0.95), h)


static func draw_key(ci: CanvasItem, r: Rect2, key: String, font: Font, fs: int, on: bool, alpha: float = 1.0) -> void :
	var pts =  para(r, SLANT)
	fill(ci, pts, Color(PAPER, alpha) if on else Color(INK, 0.8 * alpha))
	edge(ci, pts, Color(PAPER, alpha), maxf(1.5, r.size.y * 0.075))
	var tw =  font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base =  Vector2(r.position.x + (r.size.x - tw) * 0.5, 
		r.position.y + (r.size.y + font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
	ci.draw_string(font, base, key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK if on else PAPER, alpha))


func _has_point(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, shape(size.x, size.y, bevel))


func _draw() -> void :
	var w =  size.x
	var h =  size.y
	if w < 4.0 or h < 4.0:
		return
	var b =  bevel if bevel > 0.0 else h
	var pts =  shape(w, h, bevel)
	var tab =  _tab(pts, h, b)
	fill(self, tab, INK)
	draw_line(tab[0], tab[2], PAPER, maxf(1.0, b * TAB_LINE), true)
	fill(self, pts, PAPER)
	var inner =  Geometry2D.offset_polygon(pts, - maxf(1.5, b * LINE), Geometry2D.JOIN_MITER)
	if not inner.is_empty():
		fill(self, inner[0], INK.lerp(PAPER, _hot))


func _tab(pts: PackedVector2Array, h: float, b: float) -> PackedVector2Array:
	var r1 =  pts[2]
	var r2 =  pts[3]
	var d =  (r2 - r1).normalized()
	var e =  (r1 - pts[1]).normalized()
	var a =  r1 + Vector2(d.y, - d.x) * (TAB_GAP * b)
	var y =  h + b * TAB_DROP
	var right =  a + e * ((y - a.y) / e.y)
	var left =  a + d * ((y - a.y) / d.y)
	return PackedVector2Array([a, right, left])


func _on_resized() -> void :
	_pivot()
	_fit_text()
	queue_redraw()


func _pivot() -> void :
	pivot_offset = Vector2(0.0 if grow_from_left else size.x * 0.5, size.y * 0.5)


func _fit_text() -> void :
	var text_node =  get_node_or_null("Text") as Label
	if text_node == null or size.y < 4.0 or bevel > 0.0:
		return
	var shown =  text_node.atr(text_node.text)
	if text_node.uppercase:
		shown = shown.to_upper()
	var latin =  true
	for i in shown.length():
		if shown.unicode_at(i) > 767:
			latin = false
			break
	var px =  int(size.y * (TEXT_LATIN if latin else TEXT_CJK))
	var room =  text_node.size.x - 4.0
	var font =  text_node.get_theme_font("font")
	while font != null and room > 0.0 and px > TEXT_MIN and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	text_node.add_theme_font_size_override("font_size", px)


func _set_mouse(on: bool) -> void :
	_mouse = on
	_refresh()


func _set_focus(on: bool) -> void :
	_focus = on
	_refresh()


func _refresh() -> void :
	_lit_kb = keyboard
	var on =  (_mouse or (_focus and keyboard) or _picked()) and not disabled
	_go(1.0 if on else 0.0, HOVER_SCALE if on else 1.0, IN_TIME if on else OUT_TIME)


func sync_state() -> void :
	_refresh()


func _picked() -> bool:
	return toggle_mode and button_pressed


func _press(down: bool) -> void :
	if disabled:
		return
	if down:
		_go(1.0, PRESS_SCALE, 0.06)
	else:
		_refresh()


func _kill() -> void :
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null


func _go(hot: float, s: float, time: float) -> void :
	_kill()
	if not is_inside_tree():
		return
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_method(_set_hot, _hot, hot, time)
	_tw.tween_property(self, "scale", Vector2.ONE * s, time)


func _set_hot(v: float) -> void :
	_hot = v
	_paint()
	queue_redraw()


func _paint() -> void :
	var ink =  PAPER.lerp(INK, _hot)
	var icon =  get_node_or_null("Icon") as CanvasItem
	if icon != null:
		icon.self_modulate = ink
	var text_node =  get_node_or_null("Text") as Label
	if text_node != null:
		text_node.add_theme_color_override("font_color", ink)
	var caption =  get_node_or_null("Caption") as Label
	if caption != null:
		caption.add_theme_color_override("font_color", CAPTION.lerp(CAPTION_HOT, _hot))
	inked.emit(ink, _hot)
