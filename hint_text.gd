class_name HintText
extends Control

const BELOW =  140.0
const FONT_SIZE =  23
const OUTLINE =  6
const ICON =  32.0
const GAP =  8.0
const ICON_POP =  0.24
const ICON_FROM =  0.3
const LETTER_AT =  0.07
const LETTER_STEP =  0.022
const LETTER_POP =  0.16
const LETTER_FROM =  1.8
const LETTER_RISE =  10.0
const BUMP =  0.2
const IN =  0.05
const FADE =  0.32
const FLOAT =  14.0
const SHADOW =  Vector2(0.0, 3.0)
const SHADOW_LAYERS =  [[16, 0.07], [12, 0.1], [8, 0.16]]

var player: Player

var _text =  ""
var _chars =  PackedStringArray()
var _icon =  0
var _n =  -1
var _age =  9.0
var _bump =  9.0
var _shown =  0.0


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void :
	var live =  player != null and is_instance_valid(player) and player.hint_t > 0.0 and player.hint != ""
	if not live:
		visible = false
		_shown = 0.0
		return
	if player.hint_n != _n:
		_n = player.hint_n
		var text =  Lang.t(player.hint)
		if _shown > 0.0 and text == _text and player.hint_icon == _icon:
			_bump = 0.0
		else:
			_text = text
			_chars = PackedStringArray()
			for i in text.length():
				_chars.append(text[i])
			_icon = player.hint_icon
			_age = 0.0
			_bump = 9.0
	_age += dt
	_bump += dt
	_shown += dt
	visible = true
	queue_redraw()


func _draw() -> void :
	if _text == "":
		return
	var font =  UIStyle.display()
	var fs =  FONT_SIZE
	var tw =  font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var vp =  get_viewport_rect().size
	var out =  clampf(player.hint_t / FADE, 0.0, 1.0)
	var a =  clampf(_shown / IN, 0.0, 1.0) * out
	var top =  Vector2(roundf(vp.x * 0.5), roundf(vp.y * 0.5 + BELOW - (1.0 - out) * FLOAT))

	var ik =  clampf(_age / ICON_POP, 0.0, 1.0)
	var isc =  lerpf(ICON_FROM, 1.0, _back(ik))
	if _bump < BUMP:
		isc *= 1.0 + 0.22 * sin(_bump / BUMP * PI)
	var ic =  top + Vector2(0.0, ICON * 0.5)
	draw_set_transform(ic, 0.0, Vector2(isc, isc))
	var ia =  a * clampf(ik * 4.0, 0.0, 1.0)
	HintIcon.shadow(self, _icon, SHADOW, ICON, ia)
	HintIcon.draw(self, _icon, Vector2.ZERO, ICON, ia)
	draw_set_transform(Vector2.ZERO)

	var x =  top.x - tw * 0.5
	var mid =  top.y + ICON + GAP + font.get_height(fs) * 0.5
	var lift =  (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	for i in _chars.size():
		var ch =  _chars[i]
		var cw =  font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var k =  clampf((_age - LETTER_AT - i * LETTER_STEP) / LETTER_POP, 0.0, 1.0)
		if k <= 0.0:
			break
		var e =  1.0 - pow(1.0 - k, 3.0)
		var sc =  lerpf(LETTER_FROM, 1.0, e)
		var ca =  a * clampf(k * 3.0, 0.0, 1.0)
		var c =  Vector2(x + cw * 0.5, mid + (1.0 - e) * LETTER_RISE)
		draw_set_transform(c, 0.0, Vector2(sc, sc))
		var base =  Vector2( - cw * 0.5, lift)
		for layer in SHADOW_LAYERS:
			draw_string_outline(font, base + SHADOW, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(layer[0]), 
				Color(0, 0, 0, float(layer[1]) * ca))
		draw_string_outline(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUTLINE, Color(0, 0, 0, 0.85 * ca))
		draw_string(font, base, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, ca))
		x += cw
	draw_set_transform(Vector2.ZERO)


func _back(x: float) -> float:
	var c1 =  2.4
	var c3 =  c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)
