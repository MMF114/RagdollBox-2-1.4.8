class_name FpsAlert
extends Button

const SIZE =  Vector2(72.0, 72.0)
const HALF =  23.0
const LEAN =  0.26
const BOB =  4.0
const BOB_TIME =  1.7
const SHAKE_EVERY =  2.8
const SHAKE_TIME =  0.55
const SHAKE_ANGLE =  0.24
const PULSE_TIME =  1.8
const PULSE_GROW =  0.85
const HOT_GROW =  0.1
const HOT_SPEED =  9.0
const INK =  Color(0.05, 0.05, 0.06)
const GLOW =  Color(1.0, 0.86, 0.55)

var _t =  0.0
var _hot =  0.0


func _init() -> void :
	flat = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "FPS"


func _ready() -> void :
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())


func _process(dt: float) -> void :
	_t += dt
	_hot = move_toward(_hot, 1.0 if is_hovered() or has_focus() else 0.0, dt * HOT_SPEED)
	queue_redraw()


static func _badge(c: Vector2, half: float) -> PackedVector2Array:
	var k =  half * LEAN
	return PackedVector2Array([c + Vector2( - half + k, - half), c + Vector2(half + k, - half), c + Vector2(half - k, half), 
		c + Vector2( - half - k, half)])


func _draw() -> void :
	var c =  size * 0.5 + Vector2(0.0, sin(_t * TAU / BOB_TIME) * BOB)
	var half =  HALF * (1.0 + HOT_GROW * _hot)
	for i in 2:
		var k =  fmod(_t / PULSE_TIME + i * 0.5, 1.0)
		var ring =  _badge(c, half * (1.0 + PULSE_GROW * k))
		ring.append(ring[0])
		draw_polyline(ring, Color(UIStyle.ACCENT, (1.0 - k) * (0.55 + 0.35 * _hot)), 3.0)
	var phase =  fmod(_t, SHAKE_EVERY)
	var ang =  0.0
	if phase < SHAKE_TIME:
		var f =  phase / SHAKE_TIME
		ang = sin(f * TAU * 3.0) * SHAKE_ANGLE * (1.0 - f)
	draw_set_transform(c, ang, Vector2.ONE)
	var shadow =  _badge(Vector2(3.0, 4.0), half)
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.45))
	var body =  _badge(Vector2.ZERO, half)
	draw_colored_polygon(body, UIStyle.ACCENT.lerp(GLOW, 0.5 * _hot))
	var edge =  body.duplicate()
	edge.append(body[0])
	draw_polyline(edge, INK, 3.0)
	var top =  - half * 0.64
	var low =  half * 0.2
	var w =  half * 0.19
	var lean =  half * LEAN * 0.55
	draw_colored_polygon(PackedVector2Array([Vector2( - w + lean, top), Vector2(w + lean, top), 
		Vector2(w * 0.72 - lean * 0.2, low), Vector2( - w * 0.72 - lean * 0.2, low)]), INK)
	var d =  half * 0.16
	var dc =  Vector2( - lean * 0.45, half * 0.5)
	draw_colored_polygon(PackedVector2Array([dc + Vector2( - d + 2.0, - d), dc + Vector2(d + 2.0, - d), 
		dc + Vector2(d - 2.0, d), dc + Vector2( - d - 2.0, d)]), INK)
	draw_set_transform(Vector2.ZERO)
