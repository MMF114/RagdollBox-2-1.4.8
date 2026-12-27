class_name DanceWheel
extends CanvasLayer

const RADIUS_K =  0.3
const INNER_K =  0.4
const GAP =  0.028
const DEAD_K =  0.36
const OPEN_TIME =  0.13
const POP =  0.07
const POP_RATE =  16.0
const ICON_K =  0.56
const LABEL_K =  0.12
const SEG_POINTS =  28
const IDLE =  Color(0.035, 0.04, 0.048, 0.8)
const HOT =  Color(0.16, 0.17, 0.2, 0.95)
const EDGE =  Color(1, 1, 1, 0.1)
const CENTER =  Color(0.025, 0.028, 0.034, 0.92)
const SHADE =  Color(0.0, 0.0, 0.0, 0.42)
const KEYS =  [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]

var player: Player

var _root: Control
var _open =  false
var _touch =  false
var _sticky =  false
var _ptr =  Vector2.ZERO
var _hover =  -1
var _k =  0.0
var _t =  0.0
var _pop: Array[float] = []
var _slots: Array[int] = []
var _font: Font
var _font_bold: Font


func _ready() -> void :
	layer = 97
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = UIStyle.font(500)
	_font_bold = UIStyle.font(800)
	_pop.resize(Dances.SLOTS)
	_pop.fill(0.0)
	_root = Control.new()
	_root.name = "Wheel"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw)
	_root.visible = false
	add_child(_root)


func is_open() -> bool:
	return _open


func can_open() -> bool:
	return player != null and is_instance_valid(player) and player.has_focus() and player.dance_ready()\
	and not Possession.live() and not get_tree().paused


func open(touch: bool) -> void :
	if _open or not can_open():
		return
	_open = true
	_touch = touch
	_sticky = false
	_ptr = Vector2.ZERO
	_hover = -1
	_slots = Dances.slots()
	UISound.play("ui_click")


func close() -> void :
	_open = false
	_sticky = false


func commit() -> void :
	if not _open:
		return
	var pick =  Dances.slot(_hover) if _hover >= 0 else -1
	if _hover >= 0 and Dances.valid(pick):
		player.request_dance(pick)
		UISound.play("ui_toggle")
	elif _hover < 0 and player.dancing():
		player.request_dance(-1)
		UISound.play("ui_toggle")
	close()


func release_touch() -> void :
	if not _open or _sticky:
		return
	if _hover >= 0:
		commit()
		return
	_sticky = true
	_ptr = Vector2.ZERO


func steer(rel: Vector2) -> void :
	if not _open:
		return
	var r =  _radius()
	_ptr = (_ptr + rel).limit_length(r)
	_set_hover(_pick_at(_ptr))


func _pick_at(off: Vector2) -> int:
	var r =  _radius()
	if off.length() < r * DEAD_K:
		return -1
	var n =  Dances.SLOTS
	return posmod(roundi((off.angle() - angle_of(0, n)) / (TAU / n)), n)


func _set_hover(pick: int) -> void :
	if pick != _hover:
		_hover = pick
		if pick >= 0:
			UISound.play("ui_hover")
		_root.queue_redraw()


func _input(event: InputEvent) -> void :
	if TouchInput.active and (event is InputEventMouseButton or event is InputEventMouseMotion):
		if _open and _sticky:
			get_viewport().set_input_as_handled()
		return
	var k =  event as InputEventKey
	if Keys.matches(event, "dance") and not (k != null and k.echo):
		if Keys.pressed(event, "dance"):
			if not _open and can_open():
				open(false)
				get_viewport().set_input_as_handled()
		elif _open and not _touch:
			commit()
			get_viewport().set_input_as_handled()
		return
	if not _open:
		return
	if _touch:
		if _sticky and event is InputEventScreenTouch:
			var st =  event as InputEventScreenTouch
			if st.pressed:
				var off =  st.position - _root.size * 0.5
				if off.length() > _radius() * (1.0 + POP) * 1.08:
					close()
				else:
					_set_hover(_pick_at(off))
					commit()
			get_viewport().set_input_as_handled()
		elif _sticky and event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		steer((event as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb =  event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			commit()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			close()
		get_viewport().set_input_as_handled()
	elif k != null and k.pressed and not k.echo:
		if k.keycode == KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()
			return
		var at =  KEYS.find(k.keycode)
		if at >= 0:
			_hover = at
			commit()
			get_viewport().set_input_as_handled()


func _pad_steer() -> void :
	var v =  Gamepad.wheel_stick()
	if v.length() < 0.45:
		return
	_ptr = v.limit_length(1.0) * _radius()
	_set_hover(_pick_at(_ptr))


func _process(delta: float) -> void :
	if _open and not can_open():
		close()
	if _open and not _touch and Gamepad.active:
		_pad_steer()
	var real =  delta / maxf(Engine.time_scale, 0.01) if not get_tree().paused else delta
	_t += real
	var was =  _k
	_k = move_toward(_k, 1.0 if _open else 0.0, real / OPEN_TIME)
	_root.visible = _k > 0.0
	var moving =  false
	for i in _pop.size():
		var want =  1.0 if (i == _hover and _open) else 0.0
		var v =  _pop[i] + (want - _pop[i]) * minf(1.0, POP_RATE * real)
		if absf(v - want) < 0.002:
			v = want
		moving = moving or v != _pop[i]
		_pop[i] = v
	if _root.visible and (_k != was or _open or moving):
		_root.queue_redraw()


func _radius() -> float:
	return _root.size.y * RADIUS_K


static func angle_of(i: int, n: int) -> float:
	return - PI * 0.5 + float(i) * TAU / float(n)


func _draw() -> void :
	var e =  ease(_k, 0.4)
	var c =  _root.size * 0.5
	var outer =  _radius() * (0.88 + 0.12 * e)
	_shade(c, outer, e)
	var current =  player.dance.index if player != null and is_instance_valid(player) and player.dancing() else -1
	paint(_root, c, outer, _slots, _hover, current, e, _pop, _font, _font_bold, not _touch, _t)
	if not _sticky and _ptr.length() > _radius() * DEAD_K * 0.4:
		_root.draw_circle(c + _ptr.normalized() * outer * INNER_K * 0.86, maxf(outer * 0.016, 3.0), Color(UIStyle.ACCENT, e))


func _shade(c: Vector2, outer: float, e: float) -> void :
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(SHADE, SHADE.a * 0.45 * e))
	for i in 10:
		var f =  1.0 - float(i) / 10.0
		_root.draw_circle(c, outer * (1.05 + 0.75 * f), Color(SHADE, SHADE.a * 0.09 * e))


static func paint(ci: CanvasItem, c: Vector2, outer: float, slots: Array[int], hover: int, current: int, e: float, 
		pops: Array[float], font: Font, font_bold: Font, keys: bool, t: float, center_text =  true) -> void :
	var n =  slots.size()
	if n == 0:
		return
	var inner =  outer * INNER_K
	var half =  TAU / float(n) * 0.5
	ci.draw_arc(c, outer * (1.0 + POP) + outer * 0.035, 0.0, TAU, 96, Color(1, 1, 1, 0.07 * e), 1.0, true)
	for i in 120:
		var a =  float(i) / 120.0 * TAU
		var r0 =  outer * (1.0 + POP) + outer * 0.035
		var r1 =  r0 + (outer * 0.02 if i % 15 == 0 else outer * 0.008)
		ci.draw_line(c + Vector2.from_angle(a) * r0, c + Vector2.from_angle(a) * r1, Color(1, 1, 1, 0.1 * e), 1.0, true)
	for i in n:
		var pop: float = pops[i] if i < pops.size() else 0.0
		var a =  angle_of(i, n)
		var o =  outer * (1.0 + POP * pop)
		var dance: int = slots[i]
		var hot =  i == hover
		var playing =  dance >= 0 and dance == current
		var pts =  PackedVector2Array()
		for j in SEG_POINTS + 1:
			var tt =  lerpf(a - half + GAP, a + half - GAP, float(j) / SEG_POINTS)
			pts.append(c + Vector2.from_angle(tt) * o)
		for j in SEG_POINTS + 1:
			var g =  GAP * outer / inner
			var tt =  lerpf(a + half - g, a - half + g, float(j) / SEG_POINTS)
			pts.append(c + Vector2.from_angle(tt) * inner)
		var fill: Color = IDLE.lerp(HOT, pop)
		ci.draw_colored_polygon(pts, Color(fill, fill.a * e))
		var ring =  pts.duplicate()
		ring.append(pts[0])
		var edge =  EDGE
		var width =  1.0
		if hot:
			edge = UIStyle.ACCENT
			width = 3.0
		elif playing:
			edge = Color(UIStyle.ACCENT, 0.75)
			width = 2.0
		ci.draw_polyline(ring, Color(edge, edge.a * e), width, true)
		var band =  o - inner
		var mid =  c + Vector2.from_angle(a) * (inner + band * 0.5)
		var size =  band * ICON_K * (1.0 + 0.08 * pop)
		var top =  mid - Vector2(size, size) * 0.5 - Vector2(0, band * 0.1)
		var tex =  Dances.icon(dance)
		var fs =  maxi(10, int(band * LABEL_K))
		if tex != null:
			var alpha =  lerpf(0.72, 1.0, pop) * e
			ci.draw_texture_rect(tex, Rect2(top, Vector2(size, size)), false, Color(1, 1, 1, alpha))
			var cap =  Dances.title(dance)
			var col =  UIStyle.ACCENT if hot else Color(1, 1, 1, 0.9)
			ci.draw_string(font_bold if hot else font, Vector2(mid.x - band, top.y + size + fs * 0.95), 
				cap, HORIZONTAL_ALIGNMENT_CENTER, band * 2.0, fs, Color(col, col.a * e))
		else:
			var plus =  band * 0.09
			var pc =  Color(1, 1, 1, 0.18 * e)
			ci.draw_line(mid - Vector2(plus, 0), mid + Vector2(plus, 0), pc, 2.0, true)
			ci.draw_line(mid - Vector2(0, plus), mid + Vector2(0, plus), pc, 2.0, true)
		if keys:
			var kp =  c + Vector2.from_angle(a - half * 0.62) * (o - band * 0.11)
			var ks =  maxi(9, int(band * 0.085))
			ci.draw_string(font, Vector2(kp.x - ks, kp.y + ks * 0.35), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 
				ks * 2.0, ks, Color(1, 1, 1, 0.32 * e))
		if playing:
			_bars(ci, c + Vector2.from_angle(a + half * 0.6) * (o - band * 0.13), band * 0.1, t, e)
	ci.draw_circle(c, inner * 0.92, Color(CENTER, CENTER.a * e))
	ci.draw_arc(c, inner * 0.92, 0.0, TAU, 64, Color(1, 1, 1, 0.12 * e), 1.0, true)
	if not center_text:
		return
	var word =  ""
	var sub =  ""
	var sub_col =  UIStyle.TEXT_DIM
	var hd =  slots[hover] if hover >= 0 and hover < n else -1
	if hd >= 0:
		word = Dances.title(hd)
		if hd == current:
			sub = Lang.t("停止")
			sub_col = UIStyle.ACCENT
	elif hover >= 0:
		word = Lang.t("空")
	elif current >= 0:
		word = Lang.t("停止")
		sub = Dances.title(current)
	else:
		word = Lang.t("舞蹈")
	var cs =  int(inner * 0.22)
	var wy =  c.y + cs * 0.36 - (cs * 0.42 if sub != "" else 0.0)
	ci.draw_string(font_bold, Vector2(c.x - inner, wy), word, HORIZONTAL_ALIGNMENT_CENTER, inner * 2.0, cs, 
		Color(1, 1, 1, e))
	if sub != "":
		var ss =  int(inner * 0.13)
		ci.draw_string(font, Vector2(c.x - inner, wy + ss * 1.5), sub, HORIZONTAL_ALIGNMENT_CENTER, inner * 2.0, ss, 
			Color(sub_col, e))


static func _bars(ci: CanvasItem, at: Vector2, h: float, t: float, e: float) -> void :
	var w =  h * 0.22
	for i in 3:
		var k =  0.35 + 0.65 * absf(sin(t * (5.0 + i * 1.7) + i * 1.3))
		var x =  at.x + (float(i) - 1.0) * w * 1.7
		ci.draw_rect(Rect2(x - w * 0.5, at.y + h * 0.5 - h * k, w, h * k), Color(UIStyle.ACCENT, 0.95 * e))
