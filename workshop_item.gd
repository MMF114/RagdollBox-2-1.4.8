class_name WorkshopItem
extends HBoxContainer

signal primary_pressed(mod: Dictionary)
signal remove_pressed(mod: Dictionary)
signal sign_in_wanted
signal backdrop(tex: Texture2D)
signal liked(mod: Dictionary)

const RIGHT_W =  450.0
const GAP =  30
const CUT =  22.0
const THUMB =  Vector2(128, 72)
const ART =  "res://resources/ui/menu/"
const VOID =  Color(0.06, 0.065, 0.075)
const DIM =  Color(0.6, 0.62, 0.66)
const ERROR_COLOR =  Color(0.95, 0.45, 0.35)

var mod: Dictionary = {}
var comments: WorkshopComments

var _shots: Array = []
var _shot =  0
var _scroll: ScrollContainer
var _gallery: Gallery
var _strip_scroll: ScrollContainer
var _strip: HBoxContainer
var _about_title: Label
var _about: Label
var _title: Label
var _author: Label
var _tags: HFlowContainer
var _stats: Array[Label] = []
var _info: GridContainer
var _status: Label
var _bar: UIMeter
var _primary: SlantButton
var _like: SlantButton
var _web: SlantButton
var _remove: SlantButton
var _liking =  false


class Gallery:
	extends Control

	signal step(dir: int)

	var tex: Texture2D
	var count =  ""
	var _prev: Button
	var _next: Button

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_PASS
		_prev = _arrow("<", -1)
		_next = _arrow(">", 1)
		resized.connect(_place)

	func _arrow(glyph: String, dir: int) -> Button:
		var b =  Button.new()
		b.text = glyph
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(48, 64)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_override("font", UIStyle.display())
		b.add_theme_font_size_override("font_size", 34)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, Color.WHITE)
		var normal =  StyleBoxFlat.new()
		normal.bg_color = Color(0, 0, 0, 0.55)
		var hot =  StyleBoxFlat.new()
		hot.bg_color = Color(0, 0, 0, 0.85)
		hot.border_color = Color.WHITE
		hot.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", hot)
		b.add_theme_stylebox_override("pressed", hot)
		b.add_theme_stylebox_override("hover_pressed", hot)
		b.pressed.connect( func() -> void : step.emit(dir))
		add_child(b)
		return b

	func set_many(on: bool) -> void :
		_prev.visible = on
		_next.visible = on

	func _place() -> void :
		custom_minimum_size.y = roundf(size.x * 9.0 / 16.0)
		_prev.position = Vector2(12.0, (size.y - 64.0) * 0.5)
		_next.position = Vector2(size.x - 60.0, (size.y - 64.0) * 0.5)
		queue_redraw()

	func _draw() -> void :
		var w =  size.x
		var h =  size.y
		if w < 8.0:
			return
		var pts =  WorkshopCard.shape(w, h, CUT)
		SlantButton.fill(self, pts, VOID)
		if tex != null:
			var ts =  Vector2(tex.get_width(), tex.get_height())
			var k =  minf(w / ts.x, h / ts.y)
			var fit =  ts * k
			var r =  Rect2((Vector2(w, h) - fit) * 0.5, fit)
			draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(w, h)), false, Color(0.25, 0.25, 0.25))
			draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0, 0, 0, 0.55))
			draw_texture_rect(tex, r, false)
		if count != "":
			var f =  UIStyle.font(700)
			var tw =  f.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var box =  Rect2(w - tw - 34.0 - CUT, h - 40.0, tw + 20.0, 28.0)
			draw_rect(box, Color(0, 0, 0, 0.7))
			draw_string(f, Vector2(box.position.x + 10.0, box.position.y + 20.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		SlantButton.edge(self, pts, Color(1, 1, 1, 0.16), 2.0)


class Thumb:
	extends Button

	var tex: Texture2D
	var on =  false

	func _init() -> void :
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = THUMB
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void :
		var r =  Rect2(Vector2.ZERO, size)
		draw_rect(r, VOID)
		if tex != null:
			WorkshopCard.draw_cover(self, tex, r, 0.0, Color.WHITE if on or is_hovered() else Color(0.6, 0.6, 0.6))
		draw_rect(r.grow(-1.0), Color(1, 1, 1, 1.0 if on else (0.6 if is_hovered() else 0.16)), false, 2.0 if on else 1.5)


func _init() -> void :
	add_theme_constant_override("separation", GAP)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var pad =  MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_bottom", 24)
	_scroll.add_child(pad)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(col)
	_gallery = Gallery.new()
	_gallery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery.step.connect( func(dir: int) -> void :
		if _shots.size() > 1:
			_pick(posmod(_shot + dir, _shots.size())))
	col.add_child(_gallery)
	_strip_scroll = ScrollContainer.new()
	_strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip_scroll.custom_minimum_size = Vector2(0, THUMB.y + 4.0)
	col.add_child(_strip_scroll)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 8)
	_strip_scroll.add_child(_strip)
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	_about_title = UIStyle.title("介绍", 30)
	col.add_child(_about_title)
	_about = UIStyle.label("", 17, UIStyle.TEXT)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_about.add_theme_constant_override("line_spacing", 5)
	_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_about)
	var gap2 =  Control.new()
	gap2.custom_minimum_size = Vector2(0, 16)
	col.add_child(gap2)
	comments = WorkshopComments.new()
	comments.sign_in_wanted.connect( func() -> void : sign_in_wanted.emit())
	col.add_child(comments)

	var side =  VBoxContainer.new()
	side.custom_minimum_size = Vector2(RIGHT_W, 0)
	side.add_theme_constant_override("separation", 14)
	add_child(side)
	_title = UIStyle.title("", 40)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.max_lines_visible = 3
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.custom_minimum_size = Vector2(RIGHT_W, 0)
	side.add_child(_title)
	var who =  HBoxContainer.new()
	who.add_theme_constant_override("separation", 8)
	side.add_child(who)
	var ic =  TextureRect.new()
	ic.texture = load(ART + "ws_user.svg") as Texture2D
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(16, 16)
	ic.modulate = DIM
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(ic)
	_author = UIStyle.label("", 17, DIM, 600)
	_author.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	who.add_child(_author)
	_tags = HFlowContainer.new()
	_tags.add_theme_constant_override("h_separation", 6)
	_tags.add_theme_constant_override("v_separation", 6)
	side.add_child(_tags)
	var stats =  HBoxContainer.new()
	stats.add_theme_constant_override("separation", 0)
	side.add_child(stats)
	for i in 3:
		if i > 0:
			var line =  ColorRect.new()
			line.color = Color(1, 1, 1, 0.14)
			line.custom_minimum_size = Vector2(1, 0)
			stats.add_child(line)
		var cell =  VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats.add_child(cell)
		var n =  UIStyle.title("0", 32)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cell.add_child(n)
		var k =  UIStyle.label(["下载量", "点赞", "评论"][i], 14, DIM)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(k)
		_stats.append(n)
	_info = GridContainer.new()
	_info.columns = 2
	_info.add_theme_constant_override("h_separation", 20)
	_info.add_theme_constant_override("v_separation", 6)
	side.add_child(_info)
	var gap3 =  Control.new()
	gap3.custom_minimum_size = Vector2(0, 10)
	side.add_child(gap3)
	_status = UIStyle.label("", 15, DIM, 600)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_status.custom_minimum_size = Vector2(RIGHT_W, 0)
	_status.hide()
	side.add_child(_status)
	_bar = UIMeter.new()
	_bar.custom_minimum_size = Vector2(0, 14)
	_bar.ghost = false
	_bar.hide()
	side.add_child(_bar)
	_primary = MenuPage.slant("Primary", "安装", "workshop.svg", Vector2(RIGHT_W - 20.0, 66))
	_primary.pressed.connect( func() -> void : primary_pressed.emit(mod))
	side.add_child(_primary)
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	side.add_child(row)
	_like = MenuPage.slant("Like", "0", "ws_heart.svg", Vector2(170, 50))
	_like.toggle_mode = true
	_like.pressed.connect(_on_like)
	row.add_child(_like)
	_web = SlantButton.make("Web", "在网页中打开", "ws_web.svg", Vector2(80, 50), false)
	_web.pressed.connect( func() -> void :
		if str(mod.get("slug", "")) != "":
			OS.shell_open(Workshop.site() + "/mod?slug=" + str(mod.slug).uri_encode()))
	row.add_child(_web)
	_remove = SlantButton.make("Remove", "删除", "ws_trash.svg", Vector2(80, 50), false)
	_remove.pressed.connect( func() -> void : remove_pressed.emit(mod))
	row.add_child(_remove)
	var push =  Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(push)


func show_mod(m: Dictionary) -> void :
	var fresh =  str(m.get("slug", "")) != str(mod.get("slug", ""))
	mod = m
	if fresh:
		_scroll.scroll_vertical = 0
		set_status("", false)
	_title.text = WordFilter.other(str(m.get("title", "")))
	_author.text = WordFilter.other(str(m.get("author", "")))
	for c in _tags.get_children():
		c.queue_free()
	_tags.add_child(_chip(Lang.t(WorkshopCard.kind_name(m)), true))
	if bool(m.get("featured", false)):
		_tags.add_child(_chip(Lang.t("官方推荐"), true))
	var tags: Array = m.get("tags", []) if m.get("tags") is Array else []
	for t: Variant in tags:
		_tags.add_child(_chip(Lang.t(str(t)), false))
	_stats[0].text = WorkshopCard.count_text(int(m.get("downloads", 0)))
	_stats[1].text = WorkshopCard.count_text(int(m.get("likes", 0)))
	_stats[2].text = WorkshopCard.count_text(int(m.get("comments", 0)))
	for c in _info.get_children():
		c.queue_free()
	match str(m.get("kind", "map")):
		"pack":
			var ids =  Workshop.pack_ids(m)
			_row("模组数", str(ids.size()))
			_row("包含", ", ".join(ids))
		"mod":
			_row("模组 ID", str(m.get("modId", "")))
			_row("模组版本", str(m.get("modVersion", "")))
			_row("文件数", str(int(m.get("objects", 0))))
		_:
			_row("版本号", "v%d" % int(m.get("version", 1)))
			_row("物件", str(int(m.get("objects", 0))))
	_row("大小", NetMaps.size_text(int(m.get("size", 0))))
	var when  =  int(m.get("updatedAt", m.get("publishedAt", 0)))
	if when > 0:
		_row("更新于", NetNews.date( when / 1000).left(10))
	var lines: Array[String] = []
	var summary =  WordFilter.other(str(m.get("summary", ""))).strip_edges()
	if summary != "":
		lines.append(summary)
	var more =  WordFilter.other(str(m.get("body", ""))).strip_edges()
	if more != "" and more != summary:
		lines.append(more)
	_about.text = "\n\n".join(lines)
	_about_title.visible = not lines.is_empty()
	_about.visible = not lines.is_empty()
	var shots: Array = []
	if m.get("images") is Array:
		for img: Variant in m.images:
			if img is Dictionary and str(img.get("url", "")) != "":
				shots.append(str(img.url))
	if shots.is_empty() and str(m.get("cover", "")) != "":
		shots.append(str(m.cover))
	if shots.is_empty() and str(m.get("thumb", "")) != "":
		shots.append(str(m.thumb))
	if shots != _shots:
		_shots = shots
		_fill_strip()
		_pick(0)
	_like.set_pressed_no_signal(bool(m.get("liked", false)))
	_like.sync_state()
	_set_text(_like, WorkshopCard.count_text(int(m.get("likes", 0))))
	_web.visible = m.has("downloads")
	_like.visible = m.has("downloads")
	var id =  int(m.get("id", 0))
	comments.visible = id > 0
	if id > 0:
		comments.open_for(id, str(m.get("author", "")))


func _chip(text: String, bright: bool) -> Control:
	var p =  PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color.WHITE if bright else Color(0, 0, 0, 0.6)
	sb.border_color = Color(1, 1, 1, 0.9 if bright else 0.35)
	sb.set_border_width_all(1)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l =  UIStyle.label(text, 14, Color.BLACK if bright else Color.WHITE, 700)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	p.add_child(l)
	return p


func _row(key: String, value: String) -> void :
	_info.add_child(UIStyle.label(key, 15, DIM))
	var v =  UIStyle.label(WordFilter.other(value), 15, Color.WHITE, 700)
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_child(v)


func _fill_strip() -> void :
	for c in _strip.get_children():
		_strip.remove_child(c)
		c.queue_free()
	_strip_scroll.visible = _shots.size() > 1
	for i in _shots.size():
		var t =  Thumb.new()
		t.pressed.connect(_pick.bind(i))
		_strip.add_child(t)
		var path =  str(_shots[i])
		Workshop.image(self, path, func(tex: Texture2D) -> void :
			if is_instance_valid(t):
				t.tex = tex
				t.queue_redraw())


func _pick(i: int) -> void :
	_shot = i
	_gallery.set_many(_shots.size() > 1)
	_gallery.count = "%d / %d" % [i + 1, _shots.size()] if _shots.size() > 1 else ""
	_gallery.tex = null
	_gallery.queue_redraw()
	for k in _strip.get_child_count():
		var t =  _strip.get_child(k) as Thumb
		t.on = k == i
		t.queue_redraw()
	if _shots.is_empty():
		backdrop.emit(null)
		return
	var path =  str(_shots[i])
	Workshop.image(self, path, func(tex: Texture2D) -> void :
		if _shot < _shots.size() and str(_shots[_shot]) == path:
			_gallery.tex = tex
			_gallery.queue_redraw()
			if i == 0:
				backdrop.emit(tex))


func set_action(text: String, icon: String, disabled: bool, removable: bool) -> void :
	_set_text(_primary, text)
	(_primary.get_node("Icon") as TextureRect).texture = load(ART + icon) as Texture2D
	_primary.disabled = disabled
	_primary.modulate.a = 0.55 if disabled else 1.0
	_remove.visible = removable


func set_progress(on: bool, value: float) -> void :
	_bar.visible = on
	if on:
		_bar.set_value(value)


func show_progress(on: bool) -> void :
	_bar.visible = on


func reset_progress() -> void :
	_bar.set_value(0.0, true)


func set_status(text: String, error: bool) -> void :
	_status.text = text
	_status.visible = text != ""
	_status.add_theme_color_override("font_color", ERROR_COLOR if error else Color(0.8, 0.9, 0.8))


func _set_text(b: SlantButton, text: String) -> void :
	var l =  b.get_node_or_null("Text") as Label
	if l != null:
		l.text = text
		b.call("_fit_text")


func _on_like() -> void :
	_like.set_pressed_no_signal(bool(mod.get("liked", false)))
	_like.sync_state()
	if not WorkshopSocial.signed_in():
		sign_in_wanted.emit()
		return
	if _liking or int(mod.get("id", 0)) <= 0:
		return
	_liking = true
	var m =  mod
	WorkshopSocial.like(self, int(m.id), func(d: Dictionary) -> void :
		_liking = false
		if not bool(d.get("ok", false)):
			set_status(WorkshopSocial.error_text(d), true)
			return
		m["liked"] = bool(d.get("on", false))
		m["likes"] = int(d.get("count", m.get("likes", 0)))
		liked.emit(m)
		if m == mod:
			show_mod(m))
