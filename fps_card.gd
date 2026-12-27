class_name FpsCard
extends Button

const CUT =  30.0
const ZOOM =  1.06
const SHADE_FROM =  0.38
const PAD =  Vector2(30.0, 30.0)
const BAR =  Vector2(56.0, 5.0)
const BAR_HOT =  140.0
const DIM =  0.72
const IN_TIME =  0.14
const OUT_TIME =  0.22

var picture: Texture2D:
	set(v):
		picture = v
		queue_redraw()
var heading =  "":
	set(v):
		heading = v
		queue_redraw()
var caption =  "":
	set(v):
		caption = v
		queue_redraw()
var tag =  "":
	set(v):
		tag = v
		queue_redraw()
var heading_size =  58
var caption_size =  20
var cut =  CUT
var _hot =  0.0
var _tw: Tween


func _init() -> void :
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void :
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	mouse_entered.connect(_heat)
	mouse_exited.connect(_heat)
	focus_entered.connect(_heat)
	focus_exited.connect(_heat)
	toggled.connect( func(_on: bool) -> void : _heat())
	resized.connect(queue_redraw)
	pressed.connect( func() -> void : UISound.play("fps_select"))
	_hot = 1.0 if _lit() else 0.0


func _lit() -> bool:
	return is_hovered() or has_focus() or button_pressed


func _heat() -> void :
	if not is_inside_tree():
		return
	if _tw != null and _tw.is_valid():
		_tw.kill()
	var on =  _lit()
	_tw = create_tween()
	_tw.tween_method(_set_hot, _hot, 1.0 if on else 0.0, IN_TIME if on else OUT_TIME)\
	.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_hot(v: float) -> void :
	_hot = v
	queue_redraw()


func _shape(r: Rect2) -> PackedVector2Array:
	var c =  minf(cut, minf(r.size.x, r.size.y) * 0.3)
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y - c), 
		Vector2(r.end.x - c, r.end.y), Vector2(r.position.x, r.end.y)])


func _draw() -> void :
	var r =  Rect2(Vector2.ZERO, size)
	if r.size.x < 4.0 or r.size.y < 4.0:
		return
	var pts =  _shape(r)
	var lit =  1.0 if disabled else lerpf(DIM, 1.0, _hot)
	if picture != null:
		var ts =  picture.get_size()
		var box =  r.size.x / r.size.y
		var pic =  ts.x / maxf(ts.y, 1.0)
		var uw =  1.0
		var uh =  1.0
		if pic > box:
			uw = box / pic
		else:
			uh = pic / box
		var z =  lerpf(1.0, ZOOM, _hot)
		uw /= z
		uh /= z
		var u0 =  (1.0 - uw) * 0.5
		var v0 =  (1.0 - uh) * 0.5
		var uvs =  PackedVector2Array()
		for p in pts:
			uvs.append(Vector2(u0 + p.x / r.size.x * uw, v0 + p.y / r.size.y * uh))
		draw_colored_polygon(pts, Color(lit, lit, lit, 0.45 if disabled else 1.0), uvs, picture)
	else:
		draw_colored_polygon(pts, UIStyle.BOX_FILL.lerp(UIStyle.BOX_FILL_HOVER, _hot))
	var y0 =  r.size.y * SHADE_FROM
	var c =  minf(cut, minf(r.size.x, r.size.y) * 0.3)
	var shade =  PackedVector2Array([Vector2(0.0, y0), Vector2(r.size.x, y0), Vector2(r.size.x, r.size.y - c), 
		Vector2(r.size.x - c, r.size.y), Vector2(0.0, r.size.y)])
	var clear =  Color(0.0, 0.0, 0.0, 0.0)
	var dark =  Color(0.01, 0.012, 0.016, 0.9)
	draw_polygon(shade, PackedColorArray([clear, clear, dark.lerp(clear, c / maxf(r.size.y - y0, 1.0)), dark, dark]))
	var x =  PAD.x
	var y =  r.size.y - PAD.y
	var body =  UIStyle.font(700)
	if caption != "":
		draw_string(body, Vector2(x, y), caption, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - x * 2.0, caption_size, 
			UIStyle.TEXT_DIM.lerp(UIStyle.TEXT, _hot))
		y -= caption_size + 18.0
	var bar_w =  lerpf(BAR.x, BAR_HOT, _hot)
	draw_rect(Rect2(x, y, bar_w, BAR.y), UIStyle.ACCENT if not disabled else UIStyle.BOX_EDGE)
	y -= 14.0
	if heading != "":
		draw_string(UIStyle.display(), Vector2(x, y), heading, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - x * 2.0, 
			heading_size, Color.WHITE if not disabled else UIStyle.TEXT_DIM)
	if tag != "":
		var ts =  body.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
		var chip =  Rect2(Vector2(18.0, 18.0), Vector2(ts.x + 20.0, 28.0))
		draw_rect(chip, Color(0.0, 0.0, 0.0, 0.7))
		draw_rect(chip, UIStyle.ACCENT, false, 2.0)
		draw_string(body, Vector2(chip.position.x + 10.0, chip.position.y + 20.0), tag, HORIZONTAL_ALIGNMENT_LEFT, 
			-1, 16, UIStyle.ACCENT)
	var edge =  UIStyle.BOX_EDGE.lerp(UIStyle.ACCENT, 1.0 if button_pressed else _hot)
	var ring =  pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, edge, float(UIStyle.BOX_LINE) if not button_pressed else float(UIStyle.BOX_LINE) + 1.0)
