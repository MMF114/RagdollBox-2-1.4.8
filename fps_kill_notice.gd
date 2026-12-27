class_name FpsKillNotice
extends Control

enum Kind{KILL, HEAD, MELEE, INFECT, ASSIST}

const LIFE =  2.1
const FADE =  0.45
const CHAIN =  4.5
const DROP =  0.165
const BADGE =  58.0
const SLAM =  0.11
const SETTLE =  0.1
const SLAM_FROM =  1.75
const UNDER =  0.9
const RING =  0.38
const FLASH =  0.16
const AIM_IN =  0.22
const MINI =  11.0
const MINI_GAP =  6.0
const MINI_STEP =  0.06
const PLATE =  Color(0.06, 0.065, 0.08, 0.92)
const PLATE_LIT =  Color(0.16, 0.17, 0.2, 0.92)
const HOLE =  Color(0.05, 0.05, 0.06, 1.0)
const RIMS =  [Color(0.95, 0.95, 0.95), Color(1.0, 0.3, 0.18), Color(0.8, 0.84, 0.9), Color(0.5, 0.86, 0.3), Color(0.6, 0.63, 0.68)]
const ICONS =  [Color(0.97, 0.97, 0.97), Color(1.0, 0.95, 0.92), Color(0.92, 0.94, 0.97), Color(0.72, 0.95, 0.55), Color(0.75, 0.77, 0.8)]
const NAME_SIZE =  21
const PTS_SIZE =  21
const GUN_H =  19.0

var _t =  9.0
var _clock =  0.0
var _last =  -99.0
var _chain =  0
var _kind =  Kind.KILL
var _victim =  ""
var _pts =  0
var _gun: Texture2D = null


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func kill(victim: String, weapon: String, head: bool, melee: bool, infect: bool, pts: int) -> void :
	_chain = _chain + 1 if _clock - _last <= CHAIN else 1
	_last = _clock
	_kind = Kind.INFECT if infect else (Kind.HEAD if head else (Kind.MELEE if melee else Kind.KILL))
	_show(victim, weapon, pts)


func assist(victim: String, pts: int) -> void :
	if _t < LIFE - FADE and _kind != Kind.ASSIST:
		return
	_kind = Kind.ASSIST
	_show(victim, "", pts)


func _show(victim: String, weapon: String, pts: int) -> void :
	_victim = victim
	_pts = pts
	_gun = WeaponSlots.icon(weapon) if weapon != "" and weapon != "blast" else null
	_t = 0.0
	queue_redraw()


func _process(dt: float) -> void :
	_clock += dt
	if _t < LIFE:
		_t += dt
		queue_redraw()


func _draw() -> void :
	if _t >= LIFE:
		return
	var rect =  get_viewport_rect()
	var k =  maxf(0.75, rect.size.y / 1080.0)
	var a =  clampf((LIFE - _t) / FADE, 0.0, 1.0)
	var c =  Vector2(rect.size.x * 0.5, rect.size.y * (0.5 + DROP))
	var small =  _kind == Kind.ASSIST
	var r =  BADGE * k * (0.7 if small else 1.0)
	var sc =  _slam()
	var rim: Color = RIMS[_kind]
	var ink: Color = ICONS[_kind]
	var rt =  clampf(_t / RING, 0.0, 1.0)
	if rt < 1.0 and not small:
		draw_arc(c, r * lerpf(1.0, 2.1, ease(rt, 0.4)), 0.0, TAU, 48, Color(rim, (1.0 - rt) * 0.8 * a), 3.0 * k * (1.0 - rt) + 1.0, true)
	_plate(c, r * sc, rim, a)
	var flash =  clampf(1.0 - _t / FLASH, 0.0, 1.0)
	match _kind:
		Kind.MELEE:
			_knife(c, r * sc * 0.95, ink, a)
		_:
			_skull(c + Vector2(0.0, r * sc * 0.04), r * sc * 1.05, ink, a)
	if flash > 0.0:
		draw_colored_polygon(_hex(c, r * sc), Color(1.0, 1.0, 1.0, flash * 0.75 * a))
	if _kind == Kind.HEAD:
		_crosshair(c, r * sc, a)
	var y =  c.y + r * 1.12
	if _chain >= 2 and not small:
		y += _streak(Vector2(c.x, y + MINI * k), k, rim, a) + 4.0 * k
	_caption(Vector2(c.x, y), k, a)


func _slam() -> float:
	if _t < SLAM:
		return lerpf(SLAM_FROM, UNDER, ease(_t / SLAM, 0.5))
	if _t < SLAM + SETTLE:
		return lerpf(UNDER, 1.0, ease((_t - SLAM) / SETTLE, -1.6))
	return 1.0


func _hex(c: Vector2, r: float) -> PackedVector2Array:
	var pts =  PackedVector2Array()
	for i in 6:
		var ang =  TAU * i / 6.0 + PI / 6.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * r)
	return pts


func _plate(c: Vector2, r: float, rim: Color, a: float) -> void :
	var outer =  _hex(c, r)
	var inner =  _hex(c, r * 0.86)
	draw_colored_polygon(_hex(c + Vector2(0.0, r * 0.06), r * 1.04), Color(0.0, 0.0, 0.0, 0.45 * a))
	var cols =  PackedColorArray()
	for p in outer:
		var lit =  clampf(0.5 - (p.y - c.y) / (r * 2.0), 0.0, 1.0)
		cols.append(Color(PLATE.lerp(PLATE_LIT, lit), PLATE.a * a))
	draw_polygon(outer, cols)
	var ring =  outer.duplicate()
	ring.append(outer[0])
	draw_polyline(ring, Color(rim, a), maxf(2.0, r * 0.07), true)
	var ring2 =  inner.duplicate()
	ring2.append(inner[0])
	draw_polyline(ring2, Color(rim, 0.35 * a), maxf(1.0, r * 0.025), true)


func _skull(c: Vector2, s: float, ink: Color, a: float) -> void :
	var col =  Color(ink, a)
	var hole =  Color(HOLE, a)
	var top =  c + Vector2(0.0, - s * 0.12)
	draw_circle(top, s * 0.36, col, true, -1.0, true)
	var jaw =  PackedVector2Array([c + Vector2( - s * 0.3, s * 0.02), c + Vector2(s * 0.3, s * 0.02), 
		c + Vector2(s * 0.22, s * 0.24), c + Vector2(s * 0.22, s * 0.38), c + Vector2( - s * 0.22, s * 0.38), 
		c + Vector2( - s * 0.22, s * 0.24)])
	draw_colored_polygon(jaw, col)
	for side in [-1.0, 1.0]:
		var eye =  c + Vector2(side * s * 0.14, - s * 0.06)
		draw_set_transform(eye, side * -0.35, Vector2(1.0, 0.82))
		draw_circle(Vector2.ZERO, s * 0.105, hole, true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, s * 0.07), c + Vector2(s * 0.05, s * 0.17), 
		c + Vector2( - s * 0.05, s * 0.17)]), hole)
	for i in 3:
		var x =  (i - 1) * s * 0.1
		draw_line(c + Vector2(x, s * 0.27), c + Vector2(x, s * 0.38), hole, maxf(1.5, s * 0.035), true)


func _knife(c: Vector2, s: float, ink: Color, a: float) -> void :
	for flip in [1.0, -1.0]:
		draw_set_transform(c, flip * PI * 0.25, Vector2(flip, 1.0))
		var col =  Color(ink, a)
		draw_colored_polygon(PackedVector2Array([Vector2( - s * 0.06, - s * 0.12), Vector2(s * 0.06, - s * 0.12), 
			Vector2(s * 0.06, - s * 0.52), Vector2(0.0, - s * 0.66), Vector2( - s * 0.06, - s * 0.5)]), col)
		draw_rect(Rect2( - s * 0.16, - s * 0.13, s * 0.32, s * 0.06), col)
		draw_rect(Rect2( - s * 0.05, - s * 0.07, s * 0.1, s * 0.34), Color(ink.darkened(0.25), a))
		draw_set_transform(Vector2.ZERO)


func _crosshair(c: Vector2, r: float, a: float) -> void :
	var p =  clampf(_t / AIM_IN, 0.0, 1.0)
	var red =  Color(1.0, 0.22, 0.14, a)
	var rr =  r * lerpf(1.6, 0.66, ease(p, 0.35))
	var w =  maxf(2.0, r * 0.06)
	var spin =  (1.0 - p) * 1.2
	draw_arc(c, rr, spin, spin + TAU, 40, red, w, true)
	for i in 4:
		var d =  Vector2.from_angle(spin + TAU * i / 4.0)
		draw_line(c + d * rr * 0.72, c + d * rr * 1.28, red, w, true)
	if p >= 1.0:
		draw_circle(c + Vector2(r * 0.12, - r * 0.42), r * 0.07, Color(0.55, 0.05, 0.03, a), true, -1.0, true)


func _streak(c: Vector2, k: float, rim: Color, a: float) -> float:
	var n =  mini(_chain, 6)
	var size =  MINI * k
	var gap =  MINI_GAP * k
	var width =  n * size * 2.0 + (n - 1) * gap
	var x0 =  c.x - width * 0.5 + size
	for i in n:
		var born =  SLAM + i * MINI_STEP
		if _t < born:
			continue
		var pop =  1.0 + 0.6 * clampf(1.0 - (_t - born) / 0.12, 0.0, 1.0)
		var at =  Vector2(x0 + i * (size * 2.0 + gap), c.y)
		var col =  rim if i == n - 1 else Color(rim, 0.8)
		_skull(at, size * 2.0 * pop, col, a)
	if _chain > 6:
		var f =  UIStyle.display()
		var label =  "×%d" % _chain
		var fs =  int(16 * k)
		draw_string_outline(f, Vector2(x0 + n * (size * 2.0 + gap) - size, c.y + fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8 * a))
		draw_string(f, Vector2(x0 + n * (size * 2.0 + gap) - size, c.y + fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(rim, a))
	return size * 2.0


func _caption(top: Vector2, k: float, a: float) -> void :
	var f =  UIStyle.font(700)
	var ns =  int(NAME_SIZE * k)
	var ps =  int(PTS_SIZE * k)
	var name_w =  f.get_string_size(_victim, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x
	var pts =  "+%d" % _pts if _pts > 0 else ""
	var pts_w =  f.get_string_size(pts, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x if pts != "" else 0.0
	var gun_w =  0.0
	var gh =  GUN_H * k
	if _gun != null:
		var ts =  _gun.get_size()
		gun_w = ts.x * gh / maxf(ts.y, 1.0)
	var gap =  9.0 * k
	var total =  gun_w + (gap if gun_w > 0.0 else 0.0) + name_w + (gap + pts_w if pts != "" else 0.0)
	var x =  top.x - total * 0.5
	var base =  top.y + ns
	var edge =  Color(0.0, 0.0, 0.0, 0.8 * a)
	if _gun != null:
		var r =  Rect2(Vector2(x, base - ns * 0.5 - gh * 0.5), Vector2(gun_w, gh))
		draw_texture_rect(_gun, Rect2(r.position + Vector2(1.5, 1.5) * k, r.size), false, Color(0, 0, 0, 0.6 * a))
		draw_texture_rect(_gun, r, false, Color(1, 1, 1, 0.85 * a))
		x += gun_w + gap
	var who =  Color(1.0, 1.0, 1.0, a) if _kind != Kind.ASSIST else Color(UIStyle.TEXT_DIM, a)
	draw_string_outline(f, Vector2(x, base), _victim, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, maxi(3, int(5 * k)), edge)
	draw_string(f, Vector2(x, base), _victim, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, who)
	x += name_w + gap
	if pts != "":
		draw_string_outline(f, Vector2(x, base), pts, HORIZONTAL_ALIGNMENT_LEFT, -1, ps, maxi(3, int(5 * k)), edge)
		draw_string(f, Vector2(x, base), pts, HORIZONTAL_ALIGNMENT_LEFT, -1, ps, Color(UIStyle.ACCENT, a))
