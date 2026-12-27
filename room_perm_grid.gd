class_name RoomPermGrid
extends Control

signal changed

const HEAD_H =  66.0
const ROW_H =  36.0
const GROUP_H =  34.0
const LABEL_W =  196.0
const ROOM_W =  92.0
const COL_MIN =  58.0
const COL_MAX =  150.0
const BOX =  22.0
const INK =  Color(0.04, 0.04, 0.04)
const DIM =  Color(1.0, 1.0, 1.0, 0.34)

var editable =  false
var label_w =  LABEL_W
var rows: Array = []
var cols: Array = []
var _hot =  Vector2i(-1, -1)


func _init() -> void :
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(queue_redraw)
	mouse_exited.connect( func() -> void :
		_hot = Vector2i(-1, -1)
		queue_redraw())
	focus_exited.connect( func() -> void :
		_hot = Vector2i(-1, -1)
		queue_redraw())


func setup(p_rows: Array, p_cols: Array) -> void :
	rows = p_rows
	cols = p_cols
	var h =  HEAD_H
	var font =  UIStyle.font(500)
	label_w = LABEL_W
	for r: Dictionary in rows:
		h += GROUP_H if r.has("group") else ROW_H
		if r.has("title"):
			label_w = maxf(label_w, minf(ceilf(font.get_string_size(str(r.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x) + 32.0, 320.0))
	custom_minimum_size = Vector2(label_w + ROOM_W + COL_MIN * maxi(cols.size() - 1, 0), h)
	queue_redraw()


func _col_w() -> float:
	var n =  cols.size() - 1
	if n <= 0:
		return COL_MIN
	return clampf((size.x - label_w - ROOM_W) / n, COL_MIN, COL_MAX)


func _col_x(c: int) -> float:
	if c == 0:
		return label_w
	return label_w + ROOM_W + (c - 1) * _col_w()


func _col_width(c: int) -> float:
	return ROOM_W if c == 0 else _col_w()


func _row_y(r: int) -> float:
	var y =  HEAD_H
	for i in r:
		y += GROUP_H if (rows[i] as Dictionary).has("group") else ROW_H
	return y


func _hit(p: Vector2) -> Vector2i:
	var c =  -1
	if p.x >= label_w:
		for i in cols.size():
			if p.x >= _col_x(i) and p.x < _col_x(i) + _col_width(i):
				c = i
				break
	var r =  -1
	if p.y >= HEAD_H:
		var y =  HEAD_H
		for i in rows.size():
			var h =  GROUP_H if (rows[i] as Dictionary).has("group") else ROW_H
			if p.y < y + h:
				r = i if not (rows[i] as Dictionary).has("group") else -1
				break
			y += h
	return Vector2i(c, r)


func value(c: int, key: String) -> int:
	var room =  bool(RoomRules.room_perm(key))
	if c == 0:
		return 1 if room else 0
	var id =  int((cols[c] as Dictionary).id)
	var own: Dictionary = RoomRules.members.get(id, {}).get("perms", {})
	if own.has(key):
		return 3 if bool(own[key]) else 2
	return 1 if room else 0


func flip(c: int, key: String) -> void :
	if not editable:
		return
	if c == 0:
		RoomRules.perms[key] = not bool(RoomRules.room_perm(key))
	else:
		var m: Dictionary = RoomRules.members.get(int((cols[c] as Dictionary).id), {})
		if m.is_empty():
			return
		var own: Dictionary = m.perms
		var now =  value(c, key)
		var want =  not (now == 1 or now == 3)
		if want == bool(RoomRules.room_perm(key)):
			own.erase(key)
		else:
			own[key] = want
	queue_redraw()
	changed.emit()


func _gui_input(event: InputEvent) -> void :
	if event is InputEventMouseMotion:
		var h =  _hit((event as InputEventMouseMotion).position)
		if h != _hot:
			_hot = h
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb =  event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var h =  _hit(mb.position)
			_hot = h
			if h.x >= 0 and h.y >= 0:
				flip(h.x, str((rows[h.y] as Dictionary).key))
				accept_event()
			queue_redraw()
	elif event.is_action_pressed("ui_accept") and _hot.x >= 0 and _hot.y >= 0:
		flip(_hot.x, str((rows[_hot.y] as Dictionary).key))
		accept_event()
	else:
		for step: Array in [["ui_left", -1, 0], ["ui_right", 1, 0], ["ui_up", 0, -1], ["ui_down", 0, 1]]:
			if event.is_action_pressed(str(step[0])):
				_move(int(step[1]), int(step[2]))
				accept_event()
				return


func _move(dx: int, dy: int) -> void :
	var c =  clampi(maxi(_hot.x, 0) + dx, 0, cols.size() - 1)
	var r =  maxi(_hot.y, 0)
	if dy != 0 or _hot.y < 0:
		var i =  r + dy if _hot.y >= 0 else 0
		while i >= 0 and i < rows.size() and (rows[i] as Dictionary).has("group"):
			i += dy if dy != 0 else 1
		if i >= 0 and i < rows.size():
			r = i
	_hot = Vector2i(c, r)
	queue_redraw()


func _get_tooltip(at: Vector2) -> String:
	var h =  _hit(at)
	if h.x > 0 and at.y < HEAD_H:
		return str((cols[h.x] as Dictionary).name)
	if h.x < 0 and h.y >= 0:
		return str((rows[h.y] as Dictionary).title)
	if h.x >= 0 and h.y >= 0:
		var key =  str((rows[h.y] as Dictionary).key)
		var v =  value(h.x, key)
		var state =  Lang.t("允许") if v == 1 or v == 3 else Lang.t("禁止")
		if h.x > 0 and v < 2:
			state = "%s · %s" % [Lang.t("默认"), state]
		return "%s  ·  %s  ·  %s" % [str((cols[h.x] as Dictionary).name), str((rows[h.y] as Dictionary).title), state]
	return ""


func _draw() -> void :
	var font =  UIStyle.font(500)
	var bold =  UIStyle.font(700)
	var disp =  UIStyle.display()
	var right =  _col_x(cols.size() - 1) + _col_width(cols.size() - 1)
	if _hot.x >= 0:
		draw_rect(Rect2(_col_x(_hot.x), 0.0, _col_width(_hot.x), size.y), Color(1.0, 1.0, 1.0, 0.05))
	draw_rect(Rect2(label_w, 0.0, ROOM_W, size.y), Color(1.0, 1.0, 1.0, 0.035))
	for c in cols.size():
		var col: Dictionary = cols[c]
		var x =  _col_x(c)
		var cw =  _col_width(c)
		var name =  str(col.name)
		var fs =  20 if c == 0 else 16
		var f =  disp if c == 0 else bold
		var shown =  _trim(f, name, fs, cw - 10.0)
		var tw =  f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(x + (cw - tw) * 0.5, 30.0), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.get("color", Color.WHITE) as Color)
		var sub =  str(col.get("sub", ""))
		if sub != "":
			var sw =  font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(font, Vector2(x + (cw - sw) * 0.5, 52.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIStyle.TEXT_DIM)
	draw_line(Vector2(0.0, HEAD_H - 1.0), Vector2(right, HEAD_H - 1.0), Color(1.0, 1.0, 1.0, 0.35), 1.0)
	var y =  HEAD_H
	for r in rows.size():
		var row: Dictionary = rows[r]
		if row.has("group"):
			draw_string(bold, Vector2(0.0, y + 24.0), str(row.group), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIStyle.TEXT_DIM)
			y += GROUP_H
			continue
		if r == _hot.y:
			draw_rect(Rect2(0.0, y, right, ROW_H), Color(1.0, 1.0, 1.0, 0.06))
		draw_line(Vector2(0.0, y + ROW_H - 0.5), Vector2(right, y + ROW_H - 0.5), Color(1.0, 1.0, 1.0, 0.06), 1.0)
		draw_string(font, Vector2(12.0, y + 24.0), _trim(font, str(row.title), 17, label_w - 20.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UIStyle.ROW_TEXT)
		for c in cols.size():
			var center =  Vector2(_col_x(c) + _col_width(c) * 0.5, y + ROW_H * 0.5)
			_glyph(center, value(c, str(row.key)), c == 0, r == _hot.y and c == _hot.x)
		y += ROW_H


func _trim(f: Font, text: String, fs: int, room: float) -> String:
	if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room:
		return text
	var shown =  text
	while shown.length() > 1 and f.get_string_size(shown + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		shown = shown.substr(0, shown.length() - 1)
	return shown + "…"


func _glyph(center: Vector2, v: int, room: bool, hot: bool) -> void :
	var rect =  Rect2(center - Vector2(BOX, BOX) * 0.5, Vector2(BOX, BOX))
	var allow =  v == 1 or v == 3
	var own =  room or v >= 2
	if hot and editable:
		draw_rect(rect.grow(4.0), Color(1.0, 1.0, 1.0, 0.7), false, 1.0)
	if not own:
		var c =  DIM
		if allow:
			_check(rect, c, 2.0)
		else:
			_cross(rect.grow(-3.0), c, 2.0)
		return
	if allow:
		draw_rect(rect, Color.WHITE)
		_check(rect, INK, 3.0)
	else:
		draw_rect(rect, Color(0.0, 0.0, 0.0, 0.6))
		draw_rect(rect, Color.WHITE, false, 2.0)
		_cross(rect.grow(-5.0), Color.WHITE, 2.5)


func _check(r: Rect2, c: Color, width: float) -> void :
	var p =  PackedVector2Array([r.position + r.size * Vector2(0.22, 0.52), r.position + r.size * Vector2(0.43, 0.72), 
		r.position + r.size * Vector2(0.79, 0.3)])
	draw_polyline(p, c, width, true)


func _cross(r: Rect2, c: Color, width: float) -> void :
	draw_line(r.position, r.end, c, width, true)
	draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), c, width, true)
