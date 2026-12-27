class_name GetUpPrompt
extends Control

const MOUSE =  Vector2(30, 44)
const KEY =  Vector2(40, 40)
const BOTTOM =  150.0
const POP =  0.2
const POP_FROM =  0.5
const IN =  0.06

var getup =  false
var fly =  false

var _label: Label
var _glyph: Control
var _fly_label: Label
var _key: Control
var _row: HBoxContainer
var _pad =  false
var _age =  9.0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_glyph = Control.new()
	_glyph.custom_minimum_size = MOUSE
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.draw.connect(_draw_mouse)
	row.add_child(_glyph)
	_label = _text("按下起身")
	row.add_child(_label)
	_key = Control.new()
	_key.custom_minimum_size = KEY
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_key.draw.connect(_draw_key)
	row.add_child(_key)
	_fly_label = _text("按下飞行")
	row.add_child(_fly_label)
	_row = row
	visible = false


func _text(s: String) -> Label:
	var l =  Label.new()
	l.text = s
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_override("font", UIStyle.display())
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _process(dt: float) -> void :
	var was =  visible
	visible = getup or fly
	if not visible:
		return
	if not was:
		_age = 0.0
	_age += dt
	if _pad != Gamepad.active:
		_pad = Gamepad.active
		_glyph.custom_minimum_size = MOUSE
		_glyph.queue_redraw()
		_key.queue_redraw()
	_glyph.visible = getup
	_label.visible = getup
	_key.visible = fly
	_fly_label.visible = fly
	var vp =  get_viewport_rect().size
	var s =  _row.get_combined_minimum_size()
	_row.size = s
	position = Vector2(roundf((vp.x - s.x) * 0.5), roundf(vp.y - BOTTOM - s.y))
	_row.pivot_offset = s * 0.5
	_row.scale = Vector2.ONE * lerpf(POP_FROM, 1.0, _back(clampf(_age / POP, 0.0, 1.0)))
	_row.modulate.a = clampf(_age / IN, 0.0, 1.0)


func _back(x: float) -> float:
	var c1 =  2.4
	var c3 =  c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


func _draw_mouse() -> void :
	var fire =  Keys.codes("fire")
	if Gamepad.active or fire.is_empty() or int(fire[0]) != - MOUSE_BUTTON_LEFT:
		_cap(_glyph, Keys.short("fire"))
		return
	var r =  Rect2(Vector2.ZERO, MOUSE)
	var body =  StyleBoxFlat.new()
	body.bg_color = Color(0.03, 0.035, 0.04, 0.55)
	body.border_color = Color(1, 1, 1, 0.9)
	body.set_border_width_all(2)
	body.set_corner_radius_all(int(MOUSE.x * 0.5))
	_glyph.draw_style_box(body, r)
	var split =  MOUSE.y * 0.42
	var left =  StyleBoxFlat.new()
	left.bg_color = Color.WHITE
	left.corner_radius_top_left = int(MOUSE.x * 0.5) - 2
	_glyph.draw_style_box(left, Rect2(Vector2(2, 2), Vector2(MOUSE.x * 0.5 - 3, split - 2)))
	_glyph.draw_line(Vector2(2, split), Vector2(MOUSE.x - 2, split), Color(1, 1, 1, 0.9), 2.0)
	_glyph.draw_line(Vector2(MOUSE.x * 0.5, 2), Vector2(MOUSE.x * 0.5, split), Color(1, 1, 1, 0.9), 2.0)


func _draw_key() -> void :
	_cap(_key, Keys.short("fly"))


func _cap(c: Control, text: String) -> void :
	var font =  UIStyle.display()
	var fs =  24
	var ks =  SlantButton.key_size(text, font, fs)
	var box =  Vector2(maxf(KEY.x, ks.x), KEY.y)
	if c.custom_minimum_size != box:
		c.custom_minimum_size = box
	SlantButton.draw_key(c, Rect2(Vector2(0.0, (c.size.y - box.y) * 0.5), box), text, font, fs, false)
