class_name WorkshopCard
extends Button

const CUT =  18.0
const TEXT_H =  66.0
const PAD =  12.0
const LINE =  2.0
const ZOOM =  0.06
const IN_TIME =  0.14
const OUT_TIME =  0.22
const FILL =  Color(0.0, 0.0, 0.0, 0.86)
const VOID =  Color(0.07, 0.075, 0.085)
const EDGE =  Color(1.0, 1.0, 1.0, 0.16)
const EDGE_HOT =  Color(1.0, 1.0, 1.0, 0.75)
const DIM =  Color(0.62, 0.64, 0.68)
const TITLE_SIZE =  18
const META_SIZE =  14
const TAG_SIZE =  13
const DL_ICON =  "res://resources/ui/menu/workshop.svg"
const LIKE_ICON =  "res://resources/ui/menu/ws_heart.svg"
const MAP_ICON =  "res://resources/ui/menu/map.svg"
const MOD_ICON =  "res://resources/ui/menu/mods.svg"

var mod: Dictionary = {}
var state =  ""
var picked =  false

var _tex: Texture2D
var _hot =  0.0
var _tw: Tween
var _title =  TextLine.new()
var _author =  TextLine.new()
var _dl =  TextLine.new()
var _likes =  TextLine.new()
var _tags: Array = []
var _lines_w =  -1.0


func _init() -> void :
	flat = true
	focus_mode = Control.FOCUS_ALL
	clip_contents = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))
	focus_entered.connect(_set_hot.bind(true))
	focus_exited.connect(_set_hot.bind(false))
	resized.connect(_on_resized)


func setup(m: Dictionary) -> void :
	mod = m
	_lines_w = -1.0
	var path =  str(m.get("thumb", ""))
	if path == "":
		path = str(m.get("cover", ""))
	_tex = null
	if path != "":
		Workshop.image(self, path, func(tex: Texture2D) -> void :
			if is_instance_valid(self) and tex != null and mod == m:
				_tex = tex
				queue_redraw())
	queue_redraw()


func set_state(text: String) -> void :
	if text == state:
		return
	state = text
	_lines_w = -1.0
	queue_redraw()


func set_picked(on: bool) -> void :
	picked = on
	queue_redraw()


func image_height(w: float) -> float:
	return roundf(w * 9.0 / 16.0)


func _on_resized() -> void :
	custom_minimum_size.y = image_height(size.x) + TEXT_H
	pivot_offset = size * 0.5
	queue_redraw()


func _set_hot(on: bool) -> void :
	if not on and (has_focus() or is_hovered()):
		return
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_method( func(v: float) -> void :
		_hot = v
		queue_redraw(), _hot, 1.0 if on else 0.0, IN_TIME if on else OUT_TIME)


func _notification(what: int) -> void :
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_hot = 0.0
	elif what == NOTIFICATION_TRANSLATION_CHANGED:
		_lines_w = -1.0
		queue_redraw()


func _layout_text(w: float) -> void :
	_lines_w = w
	var bold =  UIStyle.font(700)
	var body =  UIStyle.font(400)
	var inner =  maxf(10.0, w - PAD * 2.0)
	_title.clear()
	_title.add_string(WordFilter.other(str(mod.get("title", ""))), bold, TITLE_SIZE)
	_title.width = inner
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dl.clear()
	_likes.clear()
	var right =  0.0
	if mod.has("downloads"):
		_dl.add_string(WorkshopCard.count_text(int(mod.get("downloads", 0))), bold, META_SIZE)
		_likes.add_string(WorkshopCard.count_text(int(mod.get("likes", 0))), bold, META_SIZE)
		right = _dl.get_size().x + _likes.get_size().x + META_SIZE * 2.0 + 22.0
	_author.clear()
	_author.add_string(WordFilter.other(str(mod.get("author", ""))), body, META_SIZE)
	_author.width = maxf(10.0, inner - right - 10.0)
	_author.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tags.clear()
	if bool(mod.get("featured", false)):
		_tags.append([Lang.t("官方推荐"), true])
	if str(mod.get("kind", "")) == "pack":
		_tags.append([Lang.t("整合包 · %d 个模组") % Workshop.pack_ids(mod).size(), false])
	if state != "":
		_tags.append([Lang.t(state), state == "可更新"])


static func kind_name(m: Dictionary) -> String:
	match str(m.get("kind", "map")):
		"mod":
			return "模组"
		"pack":
			return "整合包"
	return "地图"


static func count_text(n: int) -> String:
	if n >= 100000:
		return "%dk" % (n / 1000)
	if n >= 10000:
		return "%.1fk" % (n / 1000.0)
	return str(n)


static func shape(w: float, h: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, h - cut), Vector2(w - cut, h), Vector2(0.0, h)])


static func cover_uv(tex: Texture2D, r: Rect2, zoom: float) -> Rect2:
	var ts =  Vector2(tex.get_width(), tex.get_height())
	var want =  r.size.x / maxf(1.0, r.size.y)
	var have =  ts.x / maxf(1.0, ts.y)
	var uv =  Rect2(0.0, 0.0, 1.0, 1.0)
	if have > want:
		uv.size.x = want / have
		uv.position.x = (1.0 - uv.size.x) * 0.5
	else:
		uv.size.y = have / want
		uv.position.y = (1.0 - uv.size.y) * 0.5
	var shrink =  uv.size * zoom
	return Rect2(uv.position + shrink * 0.5, uv.size - shrink)


static func draw_cover(ci: CanvasItem, tex: Texture2D, r: Rect2, zoom: float, tint =  Color.WHITE) -> void :
	var uv =  cover_uv(tex, r, zoom)
	ci.draw_texture_rect_region(tex, r, Rect2(uv.position * Vector2(tex.get_width(), tex.get_height()), 
		uv.size * Vector2(tex.get_width(), tex.get_height())), tint)


static func draw_tag(ci: CanvasItem, pos: Vector2, text: String, bright: bool, fs: int) -> float:
	var f =  UIStyle.font(700)
	var tw =  f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var h =  roundf(fs * 1.75)
	var r =  Rect2(pos, Vector2(tw + h * 0.9 + h * SlantButton.SLANT, h))
	var pts =  SlantButton.para(r, SlantButton.SLANT * 0.6)
	SlantButton.fill(ci, pts, Color.WHITE if bright else Color(0.0, 0.0, 0.0, 0.85))
	if not bright:
		SlantButton.edge(ci, pts, Color(1.0, 1.0, 1.0, 0.85), 1.5)
	var base =  Vector2(r.position.x + (r.size.x - tw) * 0.5, r.position.y + (h + f.get_ascent(fs) - f.get_descent(fs)) * 0.5)
	ci.draw_string(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.BLACK if bright else Color.WHITE)
	return r.size.x


func _draw() -> void :
	var w =  size.x
	var h =  size.y
	if w < 8.0 or h < 8.0:
		return
	if absf(_lines_w - w) > 0.5:
		_layout_text(w)
	var pts =  shape(w, h, CUT)
	SlantButton.fill(self, pts, FILL)
	var ih =  image_height(w)
	var img =  Rect2(0.0, 0.0, w, ih)
	if _tex != null:
		draw_cover(self, _tex, img, ZOOM * _hot)
	else:
		draw_rect(img, VOID)
		var ic =  load(MOD_ICON if str(mod.get("kind", "map")) != "map" else MAP_ICON) as Texture2D
		var s =  ih * 0.32
		draw_texture_rect(ic, Rect2(img.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 0.08))
	draw_polygon(PackedVector2Array([Vector2(0.0, ih - 40.0), Vector2(w, ih - 40.0), Vector2(w, ih), Vector2(0.0, ih)]), 
		PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55)]))
	var x =  10.0
	for t: Array in _tags:
		x += draw_tag(self, Vector2(x, 10.0), str(t[0]), bool(t[1]), TAG_SIZE) + 4.0
	var on =  picked or button_pressed
	var title_c =  Color.WHITE
	_title.draw(get_canvas_item(), Vector2(PAD, ih + 10.0), title_c)
	var my =  ih + 10.0 + _title.get_size().y + 4.0
	_author.draw(get_canvas_item(), Vector2(PAD, my), DIM)
	if mod.has("downloads"):
		var rx =  w - PAD - CUT * 0.6
		var ah =  _likes.get_size().y
		rx -= _likes.get_size().x
		_likes.draw(get_canvas_item(), Vector2(rx, my), DIM)
		rx -= META_SIZE + 4.0
		draw_texture_rect(load(LIKE_ICON) as Texture2D, Rect2(rx, my + (ah - META_SIZE) * 0.5, META_SIZE, META_SIZE), false, DIM)
		rx -= 12.0 + _dl.get_size().x
		_dl.draw(get_canvas_item(), Vector2(rx, my), DIM)
		rx -= META_SIZE + 4.0
		draw_texture_rect(load(DL_ICON) as Texture2D, Rect2(rx, my + (ah - META_SIZE) * 0.5, META_SIZE, META_SIZE), false, DIM)
	var edge =  EDGE.lerp(EDGE_HOT, _hot)
	if on:
		edge = Color.WHITE
	SlantButton.edge(self, pts, edge, LINE if not on else LINE * 1.5)
