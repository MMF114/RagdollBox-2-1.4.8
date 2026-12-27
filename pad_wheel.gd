class_name PadWheel
extends CanvasLayer

const RADIUS_K =  0.29
const INNER_K =  0.42
const DEAD =  0.45
const GAP =  0.03
const OPEN_TIME =  0.1
const ICON_K =  0.4
const LABEL_K =  0.135
const SEGMENT_POINTS =  28
const IDLE =  Color(0.03, 0.035, 0.04, 0.72)
const EDGE =  Color(1, 1, 1, 0.16)

var code =  0

var _root: Control
var _open =  false
var _k =  0.0
var _hover =  -1
var _rows: Array = []
var _icons =  {}
var _font: Font
var _bold: Font


func _ready() -> void :
	layer = 98
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	_root.draw.connect(_draw_wheel)
	add_child(_root)


func is_open() -> bool:
	return _open


func busy() -> bool:
	if _open:
		return true
	var m =  Gamepad._main
	if m == null or not is_instance_valid(m):
		return false
	for key: String in ["_wheel", "_dance_wheel"]:
		var w: Variant = m.get(key)
		if w is Node and is_instance_valid(w) and bool(w.call("is_open")):
			return true
	return false


func open(by: int, rows: Array) -> void :
	if _open or rows.is_empty():
		return
	if _font == null:
		_font = UIStyle.font(400)
		_bold = UIStyle.font(700)
	code = by
	_rows = rows
	_hover = -1
	_open = true
	UISound.play("ui_click")


func close(apply: bool) -> void :
	if not _open:
		return
	_open = false
	if apply and _hover >= 0 and _hover < _rows.size():
		UISound.play("ui_toggle")
		Gamepad.current.run_entry.call_deferred(str(_rows[_hover][0]))


func steer(v: Vector2) -> void :
	if not _open or v.length() < DEAD:
		return
	var n =  _rows.size()
	var pick =  posmod(roundi((v.angle() - _angle(0, n)) / (TAU / n)), n)
	if pick != _hover:
		_hover = pick
		UISound.play("ui_hover")
		_root.queue_redraw()


func _process(dt: float) -> void :
	var was =  _k
	var real =  dt / Engine.time_scale if Engine.time_scale > 0.001 else dt
	_k = move_toward(_k, 1.0 if _open else 0.0, real / OPEN_TIME)
	_root.visible = _k > 0.0
	if _root.visible and (_open or _k != was):
		_root.queue_redraw()


static func _angle(i: int, n: int) -> float:
	return - PI * 0.5 + float(i) * TAU / float(n)


func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var path =  TouchControls.ICON_DIR + id + ".png"
		_icons[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _icons[id]


func _draw_wheel() -> void :
	var n =  _rows.size()
	if n == 0:
		return
	var e =  ease(_k, 0.4)
	var c =  _root.size * 0.5
	var outer =  _root.size.y * RADIUS_K * (0.88 + 0.12 * e)
	var inner =  outer * INNER_K
	var half =  TAU / float(n) * 0.5
	for i in n:
		var a =  _angle(i, n)
		var pts =  PackedVector2Array()
		for j in SEGMENT_POINTS + 1:
			var t =  lerpf(a - half + GAP, a + half - GAP, float(j) / SEGMENT_POINTS)
			pts.append(c + Vector2.from_angle(t) * outer)
		var g =  minf(GAP * outer / inner, half * 0.8)
		for j in SEGMENT_POINTS + 1:
			var t =  lerpf(a + half - g, a - half + g, float(j) / SEGMENT_POINTS)
			pts.append(c + Vector2.from_angle(t) * inner)
		var hot =  i == _hover
		_root.draw_colored_polygon(pts, Color(UIStyle.ACCENT, 0.88 * e) if hot else Color(IDLE, IDLE.a * e))
		var ring =  pts.duplicate()
		ring.append(pts[0])
		_root.draw_polyline(ring, Color(EDGE, EDGE.a * e), 1.0, true)
		var band =  outer - inner
		var mid =  c + Vector2.from_angle(a) * (inner + outer) * 0.5
		var size =  band * ICON_K
		var tex =  _icon(str(_rows[i][1]))
		if tex != null:
			_root.draw_texture_rect(tex, Rect2(mid - Vector2(size, size) * 0.5 - Vector2(0, band * 0.1), Vector2(size, size)), 
				false, Color(1, 1, 1, e))
		var fs =  int(band * LABEL_K)
		_root.draw_string(_bold if hot else _font, Vector2(mid.x - band, mid.y + size * 0.5 + fs * 0.55), 
			Lang.t(str(_rows[i][2])), HORIZONTAL_ALIGNMENT_CENTER, band * 2.0, fs, Color(1, 1, 1, e))
	_root.draw_circle(c, inner * 0.92, Color(IDLE, IDLE.a * e))
	if _hover >= 0:
		var word =  Lang.t(str(_rows[_hover][2]))
		var cs =  int(inner * 0.24)
		_root.draw_string(_bold, Vector2(c.x - inner, c.y + cs * 0.36), word, HORIZONTAL_ALIGNMENT_CENTER, inner * 2.0, cs, 
			Color(1, 1, 1, e))
		_root.draw_circle(c + Vector2.from_angle(_angle(_hover, n)) * inner * 0.82, maxf(inner * 0.045, 3.0), Color(UIStyle.ACCENT, e))
