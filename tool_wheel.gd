class_name ToolWheel
extends CanvasLayer

const RADIUS_K =  0.21
const SUB_RADIUS_K =  0.17
const DWELL =  0.35
const TAP =  0.22
const INNER_K =  0.4
const GAP =  0.05
const DEAD_K =  0.22
const OPEN_TIME =  0.09
const ICON_K =  0.46
const LABEL_K =  0.15
const CENTER_LABEL_K =  0.2
const SEGMENT_POINTS =  40
const IDLE =  Color(0.03, 0.035, 0.04, 0.66)
const EDGE =  Color(1, 1, 1, 0.16)

var player: Player

var _root: Control
var _open =  false
var _from_touch =  false
var _ptr =  Vector2.ZERO
var _hover =  -1
var _k =  0.0
var _font: Font
var _font_bold: Font
var _icons: Array[Texture2D] = []
var _sub_icons: Array[Texture2D] = []
var _page =  0
var _dwell =  0.0
var _held =  0.0
var _by_key =  false


func _ready() -> void :
	layer = 96
	_font = UIStyle.font(400)
	_font_bold = UIStyle.font(700)
	for icon_name in FPToolGun.MODE_ICONS:
		var path =  TouchControls.ICON_DIR + String(icon_name) + ".png"
		_icons.append(load(path) as Texture2D if ResourceLoader.exists(path) else null)
	for t: int in Sandbox.SUBS:
		var sub_path =  TouchControls.ICON_DIR + String(Sandbox.TOOL_ICONS[t]) + ".png"
		_sub_icons.append(load(sub_path) as Texture2D if ResourceLoader.exists(sub_path) else null)
	_root = Control.new()
	_root.name = "Wheel"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_wheel)
	_root.visible = false
	add_child(_root)


func is_open() -> bool:
	return _open


func open(touch: bool, page =  0) -> void :
	if _open or _tool() == null or not player.has_focus() or player.is_down():
		return
	_open = true
	_from_touch = touch
	_page = page
	_by_key = page == 1
	_dwell = 0.0
	_held = 0.0
	_ptr = Vector2.ZERO
	_hover = -1
	UISound.play("ui_click")


func close(apply: bool) -> void :
	if not _open:
		return
	_open = false
	var tool =  _tool()
	if not apply or tool == null:
		return
	if _page == 1:
		if _hover >= 0 and _hover < Sandbox.SUBS.size() and int(Sandbox.SUBS[_hover]) != tool.sub:
			tool.set_sub(int(Sandbox.SUBS[_hover]))
			UISound.play("ui_toggle")
		elif _hover < 0 and _by_key and _held < TAP:
			tool.next_sub()
			UISound.play("ui_toggle")
	elif _hover >= 0 and _hover != tool.mode:
		tool.set_mode(_hover)
		UISound.play("ui_toggle")


func _count() -> int:
	return Sandbox.SLOTS if _page == 1 else FPToolGun.modes()


func _word(i: int) -> String:
	if _page == 1:
		return Lang.t(Sandbox.slot_name(i))
	return Lang.t(FPToolGun.MODE_NAMES[i])


func _icon(i: int) -> Texture2D:
	var set =  _sub_icons if _page == 1 else _icons
	return set[i] if i < set.size() else null


func _current() -> int:
	var tool =  _tool()
	if tool == null:
		return -1
	return Sandbox.SUBS.find(tool.sub) if _page == 1 else tool.mode


func _drill() -> void :
	var tool =  _tool()
	if tool == null:
		return
	if tool.mode != FPToolGun.SANDBOX:
		tool.set_mode(FPToolGun.SANDBOX)
	_page = 1
	_by_key = false
	_dwell = 0.0
	_ptr = Vector2.ZERO
	_hover = -1
	UISound.play("ui_click")
	_root.queue_redraw()


func steer(rel: Vector2) -> void :
	if not _open:
		return
	var r =  _radius()
	_ptr = (_ptr + rel).limit_length(r)
	var pick =  -1
	if _ptr.length() > r * DEAD_K:
		var n =  _count()
		pick = posmod(roundi((_ptr.angle() - _angle_of(0)) / (TAU / n)), n)
	if pick != _hover:
		_hover = pick
		if pick >= 0:
			UISound.play("ui_hover")
	_root.queue_redraw()


func _tool() -> FPToolGun:
	return player.weapon as FPToolGun if player != null and player.weapon is FPToolGun else null


func _input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if Keys.matches(event, "launch") and not (k != null and k.echo):
		var tool =  _tool()
		if Keys.pressed(event, "launch"):
			if not _open and tool != null and tool.mode == FPToolGun.SANDBOX and tool.equipped\
			and player.has_focus() and not player.is_down():
				open(false, 1)
				get_viewport().set_input_as_handled()
				return
		elif _open and _by_key:
			close(true)
			get_viewport().set_input_as_handled()
			return
	if Keys.matches(event, "reload") and not (k != null and k.echo):
		if Keys.pressed(event, "reload"):
			if _tool() != null and player.has_focus() and not player.is_down():
				open(false)
				get_viewport().set_input_as_handled()
		elif _open and not _from_touch and not _by_key:
			close(true)
			get_viewport().set_input_as_handled()
		return
	if not _open or _from_touch:
		return
	if event is InputEventMouseMotion:
		steer((event as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb =  event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close(true)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void :
	if _open and not _from_touch and Gamepad.active:
		var v =  Gamepad.wheel_stick()
		if v.length() >= 0.45:
			_ptr = Vector2.ZERO
			steer(v.limit_length(1.0) * _radius())
	if _open and (_tool() == null or not player.has_focus() or player.is_down()):
		close(false)
	var real =  delta / maxf(Engine.time_scale, 0.01)
	if _open:
		_held += real
		if _page == 0 and _hover == FPToolGun.SANDBOX and FPToolGun.modes() > FPToolGun.SANDBOX:
			_dwell += real
			if _dwell >= DWELL:
				_drill()
		else:
			_dwell = 0.0
	var was =  _k
	_k = move_toward(_k, 1.0 if _open else 0.0, real / OPEN_TIME)
	_root.visible = _k > 0.0
	if _root.visible and (_k != was or _open):
		_root.queue_redraw()


func _radius() -> float:
	return _root.size.y * (SUB_RADIUS_K if _page == 1 else RADIUS_K)


func _angle_of(i: int) -> float:
	return float(i) * TAU / float(_count()) - (PI * 0.5 if _page == 1 else 0.0)


func _draw_wheel() -> void :
	var tool =  _tool()
	var e =  ease(_k, 0.4)
	var c =  _root.size * 0.5
	var outer =  _radius() * (0.86 + 0.14 * e)
	var inner =  outer * INNER_K
	var n =  _count()
	var half =  TAU / float(n) * 0.5
	var current =  _current()
	for i in n:
		var a =  _angle_of(i)
		var pts =  PackedVector2Array()
		for j in SEGMENT_POINTS + 1:
			var t =  lerpf(a - half + GAP, a + half - GAP, float(j) / SEGMENT_POINTS)
			pts.append(c + Vector2.from_angle(t) * outer)
		for j in SEGMENT_POINTS + 1:
			var t =  lerpf(a + half - GAP * outer / inner, a - half + GAP * outer / inner, float(j) / SEGMENT_POINTS)
			pts.append(c + Vector2.from_angle(t) * inner)
		var hot =  i == _hover
		var blank =  _page == 1 and i >= Sandbox.SUBS.size()
		var fill =  Color(UIStyle.ACCENT, (0.3 if blank else 0.88) * e) if hot else Color(IDLE, IDLE.a * (0.6 if blank else 1.0) * e)
		_root.draw_colored_polygon(pts, fill)
		var ring =  pts.duplicate()
		ring.append(pts[0])
		_root.draw_polyline(ring, Color(UIStyle.ACCENT, 0.9 * e) if i == current and not hot else Color(EDGE, EDGE.a * e), 
			2.0 if i == current else 1.0, true)
		var mid =  c + Vector2.from_angle(a) * (inner + outer) * 0.5
		var band =  outer - inner
		var size =  band * ICON_K
		var tex =  _icon(i)
		if _page == 0 and i == FPToolGun.SANDBOX and _dwell > 0.0:
			_root.draw_arc(c, outer + 5.0, a - half + GAP, lerpf(a - half + GAP, a + half - GAP, minf(_dwell / DWELL, 1.0)), 
				24, Color(1, 1, 1, 0.9 * e), 3.0, true)
		if tex != null:
			_root.draw_texture_rect(tex, Rect2(mid - Vector2(size, size) * 0.5 - Vector2(0, band * 0.08), Vector2(size, size)), 
				false, Color(1, 1, 1, e))
		var label =  _word(i)
		var fs =  int(band * LABEL_K)
		var ly =  mid.y + fs * 0.36 if blank else mid.y + size * 0.5 + fs * 0.6
		_root.draw_string(_font_bold if hot else _font, Vector2(mid.x - band, ly), 
			label, HORIZONTAL_ALIGNMENT_CENTER, band * 2.0, fs, Color(1, 1, 1, (0.4 if blank else 1.0) * e))
	_root.draw_circle(c, inner * 0.9, Color(IDLE, IDLE.a * e))
	var name_i =  _hover if _hover >= 0 else current
	if name_i >= 0:
		var word =  _word(name_i)
		var cs =  int(inner * CENTER_LABEL_K * 1.6)
		_root.draw_string(_font_bold, Vector2(c.x - inner, c.y + cs * 0.36), word, HORIZONTAL_ALIGNMENT_CENTER, 
			inner * 2.0, cs, Color(1, 1, 1, e))
	if _ptr.length() > _radius() * DEAD_K * 0.5:
		_root.draw_circle(c + _ptr.normalized() * inner * 0.9, maxf(inner * 0.06, 3.0), Color(UIStyle.ACCENT, e))
