class_name GrabIcon
extends Control

const FADE =  0.12
const OPEN_ALPHA =  0.8
const STRAIN =  Color(0.98, 0.5, 0.3)
const INK =  Color(0, 0, 0, 0.55)

var player: Player

var _a =  0.0
var _closed =  false
var _strain =  0.0
var _look_t =  0.0
var _aimed =  false
var _usable =  false
var _pickup =  false
var _icon =  ""


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void :
	var want =  0.0
	var g: PlayerGrab = player.grab if player != null and is_instance_valid(player) else null
	if g == null or player.is_down() or not player.has_focus():
		_closed = false
	elif g.holding_now():
		_closed = true
		want = 1.0
		_strain = g.strain_now()
	else:
		_closed = false
		_look_t -= dt
		if _look_t <= 0.0:
			_look_t = 0.05
			_usable = g.aims_at_switch()
			_icon = g.aimed_icon() if _usable else ""
			_pickup = not _usable and g.aims_at_pickup()
			var any_use =  _usable or _pickup or g.aims_at_usable()
			_aimed = any_use or (RoomRules.mine("grab") and g.aims_at_grabbable())
		want = OPEN_ALPHA if _aimed else 0.0
	_a = move_toward(_a, want, dt / FADE)
	visible = _a > 0.0
	if visible:
		queue_redraw()


func _draw() -> void :
	var vp =  get_viewport_rect().size
	var s =  clampf(vp.y / 1080.0, 0.6, 2.0)
	var c =  vp * 0.5 + Vector2(0.0, 46.0 * s)
	var col =  Color.WHITE.lerp(STRAIN, _strain if _closed else 0.0)
	col.a = _a
	var ink =  Color(INK, INK.a * _a)
	if _closed:
		_fist(c, s, col, ink)
	elif _usable and _icon == "edit":
		_pencil(c, s, col, ink)
	elif _usable and _icon == "view":
		_camera(c, s, col, ink)
	elif _usable:
		_power(c, s, col, ink)
	elif _pickup:
		_hand(c, s, col, ink)
		_plus(c + Vector2(13.0, -15.0) * s, s, col, ink)
	else:
		_hand(c, s, col, ink)


func _capsule(a: Vector2, b: Vector2, w: float, col: Color) -> void :
	draw_line(a, b, col, w, true)
	draw_circle(a, w * 0.5, col)
	draw_circle(b, w * 0.5, col)


func _round_rect(r: Rect2, radius: float, col: Color) -> void :
	var sb =  StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	draw_style_box(sb, r)


func _hand(c: Vector2, s: float, col: Color, ink: Color) -> void :
	var fingers =  [[-6.6, -15.0], [-2.2, -17.5], [2.3, -16.5], [6.6, -12.5]]
	var palm =  Rect2(c + Vector2(-9.5, -3.0) * s, Vector2(19.0, 17.0) * s)
	for pass_i in 2:
		var w =  (4.4 if pass_i == 1 else 7.4) * s
		var cc =  col if pass_i == 1 else ink
		var grow =  0.0 if pass_i == 1 else 1.5 * s
		for f in fingers:
			_capsule(c + Vector2(float(f[0]), -1.0) * s, c + Vector2(float(f[0]), float(f[1])) * s, w, cc)
		_capsule(c + Vector2(-8.0, 7.0) * s, c + Vector2(-15.0, -2.0) * s, w * 1.05, cc)
		_round_rect(palm.grow(grow), 5.0 * s + grow, cc)


func _power(c: Vector2, s: float, col: Color, ink: Color) -> void :
	var r =  10.0 * s
	var gap =  deg_to_rad(42.0)
	for pass_i in 2:
		var w =  (3.4 if pass_i == 1 else 6.4) * s
		var cc =  col if pass_i == 1 else ink
		draw_arc(c, r, - PI * 0.5 + gap, PI * 1.5 - gap, 40, cc, w, true)
		_capsule(c + Vector2(0.0, -13.0) * s, c + Vector2(0.0, -3.0) * s, w, cc)


func _pencil(c: Vector2, s: float, col: Color, ink: Color) -> void :
	var tip =  c + Vector2(-10.0, 10.0) * s
	var end =  c + Vector2(9.0, -9.0) * s
	var d =  (end - tip).normalized()
	var n =  Vector2( - d.y, d.x)
	var base =  tip + d * 6.5 * s
	for pass_i in 2:
		var w =  (5.6 if pass_i == 1 else 8.6) * s
		var cc =  col if pass_i == 1 else ink
		var grow =  0.0 if pass_i == 1 else 1.6 * s
		_capsule(base, end, w, cc)
		draw_colored_polygon(PackedVector2Array([tip - d * grow, base + n * w * 0.5, base - n * w * 0.5]), cc)
	draw_line(end - d * 4.2 * s + n * 2.8 * s, end - d * 4.2 * s - n * 2.8 * s, ink, 1.4 * s, true)


func _camera(c: Vector2, s: float, col: Color, ink: Color) -> void :
	var body =  Rect2(c + Vector2(-13.0, -7.5) * s, Vector2(18.0, 15.0) * s)
	var lens =  PackedVector2Array([c + Vector2(6.0, -1.5) * s, c + Vector2(13.5, -6.5) * s, 
		c + Vector2(13.5, 6.5) * s, c + Vector2(6.0, 1.5) * s])
	for pass_i in 2:
		var cc =  col if pass_i == 1 else ink
		var grow =  0.0 if pass_i == 1 else 1.6 * s
		_round_rect(body.grow(grow), 3.5 * s + grow, cc)
		if pass_i == 0:
			var fat =  PackedVector2Array()
			var mid =  c + Vector2(9.75, 0.0) * s
			for q in lens:
				fat.append(mid + (q - mid) * 1.35)
			draw_colored_polygon(fat, cc)
		else:
			draw_colored_polygon(lens, cc)
	draw_circle(c + Vector2(-8.5, -3.5) * s, 1.8 * s, ink)


func _plus(c: Vector2, s: float, col: Color, ink: Color) -> void :
	draw_circle(c, 8.0 * s, ink)
	draw_circle(c, 6.6 * s, col)
	var cut =  Color(ink, minf(1.0, ink.a * 1.6))
	draw_line(c + Vector2(-3.6, 0.0) * s, c + Vector2(3.6, 0.0) * s, cut, 2.2 * s, true)
	draw_line(c + Vector2(0.0, -3.6) * s, c + Vector2(0.0, 3.6) * s, cut, 2.2 * s, true)


func _fist(c: Vector2, s: float, col: Color, ink: Color) -> void :
	var body =  Rect2(c + Vector2(-11.0, -6.0) * s, Vector2(22.0, 18.0) * s)
	var knuckles =  [-7.5, -2.5, 2.5, 7.5]
	for pass_i in 2:
		var cc =  col if pass_i == 1 else ink
		var grow =  0.0 if pass_i == 1 else 1.5 * s
		_round_rect(body.grow(grow), 5.0 * s + grow, cc)
		for k in knuckles:
			draw_circle(c + Vector2(float(k), -6.0) * s, 3.4 * s + grow, cc)
	var crease =  Color(ink, ink.a * 0.9)
	for k in [-5.0, 0.0, 5.0]:
		draw_line(c + Vector2(k, -7.5) * s, c + Vector2(k, 1.5) * s, crease, 1.4 * s, true)
	_capsule(c + Vector2(-12.0, 5.0) * s, c + Vector2(3.5, 3.0) * s, 7.4 * s, ink)
	_capsule(c + Vector2(-12.0, 5.0) * s, c + Vector2(3.5, 3.0) * s, 4.8 * s, col)
