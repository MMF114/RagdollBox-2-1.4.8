class_name UIMeter
extends Control

const EDGE =  Color(0.2, 0.21, 0.24)
const WELL_TOP =  Color(0.008, 0.01, 0.014, 0.96)
const WELL_BOTTOM =  Color(0.05, 0.054, 0.064, 0.96)
const GHOST =  Color(1.0, 0.95, 0.86)
const EASE =  12.0
const GHOST_HOLD =  0.4
const GHOST_RATE =  0.55
const GLOW_W =  16.0
const STRIPE_SPEED =  26.0
const SHEEN_EVERY =  2.4
const SHEEN_TIME =  1.0
const TICK_MIN_GAP =  6.0

static var _stripe_tex: ImageTexture
static var _grain_tex: ImageTexture

var color =  UIStyle.ACCENT:
	set(c):
		if c != color:
			color = c
			queue_redraw()
var segments =  0
var edged =  true
var busy =  false
var ghost =  true
var rate =  EASE
var value =  0.0

var _shown =  -1.0
var _ghost =  -1.0
var _hold =  0.0
var _t =  0.0
var _drawn =  []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_textures()


func set_value(v: float, snap =  false) -> void :
	v = clampf(v, 0.0, 1.0)
	if snap or _shown < 0.0:
		_shown = v
		_ghost = v
		_hold = 0.0
	elif v < value and _ghost <= _shown + 0.002:
		_hold = GHOST_HOLD
	if v != value or snap:
		value = v
		queue_redraw()


func shown() -> float:
	return maxf(_shown, 0.0)


func _process(dt: float) -> void :
	if not is_visible_in_tree():
		return
	_t += dt
	if _shown < 0.0:
		_shown = value
		_ghost = value
	_shown = lerpf(_shown, value, 1.0 - exp( - dt * rate))
	if absf(_shown - value) < 0.0008:
		_shown = value
	if not ghost or _ghost <= _shown:
		_ghost = _shown
	elif _hold > 0.0:
		_hold -= dt
	else:
		_ghost = move_toward(_ghost, _shown, dt * GHOST_RATE)
	var state =  [_shown, _ghost, color, size]
	if busy or state != _drawn:
		_drawn = state
		queue_redraw()


func _draw() -> void :
	var r =  Rect2(Vector2.ZERO, size)
	if r.size.x < 3.0 or r.size.y < 2.0:
		return
	var inner =  r
	if edged:
		draw_rect(r, EDGE)
		inner = r.grow(-1.0)
	_vgrad(inner, WELL_TOP, WELL_BOTTOM)
	draw_texture_rect(_grain_tex, inner, true, Color(1, 1, 1, 0.018))
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1.0)), Color(0, 0, 0, 0.6))
	var k =  clampf(_shown, 0.0, 1.0)
	var fw =  roundf(inner.size.x * k)
	var gw =  roundf(inner.size.x * clampf(_ghost, 0.0, 1.0))
	if gw > fw:
		var g =  Rect2(inner.position + Vector2(fw, 0.0), Vector2(gw - fw, inner.size.y))
		_vgrad(g, Color(GHOST, 0.62), Color(GHOST.lerp(color, 0.5), 0.38))
	if fw >= 1.0:
		var f =  Rect2(inner.position, Vector2(fw, inner.size.y))
		var mid =  color
		_vgrad(Rect2(f.position, Vector2(f.size.x, f.size.y * 0.45)), color.lerp(Color.WHITE, 0.32), mid)
		_vgrad(Rect2(f.position + Vector2(0.0, f.size.y * 0.45), Vector2(f.size.x, f.size.y * 0.55)), 
			mid, color.lerp(Color.BLACK, 0.38))
		draw_texture_rect(_grain_tex, f, true, Color(1, 1, 1, 0.045))
		if busy:
			draw_texture_rect_region(_stripe_tex, f, Rect2(Vector2( - _t * STRIPE_SPEED, 0.0), f.size), 
				Color(1, 1, 1, 0.11))
			_sheen(f)
		if f.size.y >= 4.0:
			draw_rect(Rect2(f.position, Vector2(f.size.x, 1.0)), Color(1, 1, 1, 0.3))
			draw_rect(Rect2(f.position + Vector2(0.0, f.size.y - 1.0), Vector2(f.size.x, 1.0)), Color(0, 0, 0, 0.28))
		if k < 0.999:
			draw_rect(Rect2(Vector2(f.end.x - 1.0, f.position.y), Vector2(1.0, f.size.y)), color.lerp(Color.WHITE, 0.6))
			var gl =  minf(GLOW_W, inner.end.x - f.end.x)
			if gl >= 1.0:
				_hgrad(Rect2(Vector2(f.end.x, f.position.y), Vector2(gl, f.size.y)), Color(color, 0.3), Color(color, 0.0))
	if segments > 1 and inner.size.x / float(segments) >= TICK_MIN_GAP:
		for i in range(1, segments):
			var x =  roundf(inner.position.x + inner.size.x * float(i) / float(segments))
			draw_rect(Rect2(x, inner.position.y, 1.0, inner.size.y), Color(0, 0, 0, 0.5))


func _sheen(f: Rect2) -> void :
	var p =  fmod(_t, SHEEN_EVERY) / SHEEN_TIME
	if p >= 1.0:
		return
	var half =  maxf(30.0, f.size.x * 0.12)
	var cx =  lerpf(f.position.x - half, f.end.x + half, p)
	var peak =  0.22 * sin(p * PI)
	var a =  clampf(cx - half, f.position.x, f.end.x)
	var b =  clampf(cx, f.position.x, f.end.x)
	var c =  clampf(cx + half, f.position.x, f.end.x)
	var at =  func(x: float) -> Color: return Color(1, 1, 1, peak * maxf(0.0, 1.0 - absf(x - cx) / half))
	if b - a >= 0.5:
		_hgrad(Rect2(a, f.position.y, b - a, f.size.y), at.call(a), at.call(b))
	if c - b >= 0.5:
		_hgrad(Rect2(b, f.position.y, c - b, f.size.y), at.call(b), at.call(c))


func _vgrad(r: Rect2, top: Color, bottom: Color) -> void :
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), 
		PackedColorArray([top, top, bottom, bottom]))


func _hgrad(r: Rect2, left: Color, right: Color) -> void :
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), 
		PackedColorArray([left, right, right, left]))


static func _textures() -> void :
	if _stripe_tex != null:
		return
	var s =  Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	for y in 24:
		for x in 24:
			var on =  (x + y) % 12 < 5
			s.set_pixel(x, y, Color(1, 1, 1, 1.0 if on else 0.0))
	_stripe_tex = ImageTexture.create_from_image(s)
	var g =  Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var h =  float(hash(x * 7919 + y * 104729) % 1000) / 999.0
			g.set_pixel(x, y, Color(1, 1, 1, h) if h > 0.5 else Color(0, 0, 0, 1.0 - h))
	_grain_tex = ImageTexture.create_from_image(g)
