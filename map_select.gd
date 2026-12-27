class_name MapSelect
extends MenuPage

signal start(entry: Dictionary)
signal workshop_requested

const COL_W =  420.0
const COL_SHARE =  0.32
const COL_FILL =  Color(0.0, 0.0, 0.0, 0.86)
const COL_LINE =  2.0
const COL_PAD =  16.0
const HEAD_TOP =  30.0
const HEAD_H =  56.0
const TITLE_SIZE =  34
const COUNT_SIZE =  18
const ROW_H =  54.0
const ROW_PAD =  5.0
const ROW_NAME =  17
const ROW_DIM =  0.72
const HERO_PAD =  56.0
const ACTION_H =  44.0
const ACTION_TOP =  40.0
const NAME_SIZE =  84
const DESC_SIZE =  18
const DESC_WIDTH =  600.0
const DESC_LINES =  3
const START =  Vector2(300.0, 60.0)
const DELETE =  Vector2(150.0, 60.0)
const HINT_SIZE =  15
const INFO_ROOM =  290.0
const FADE =  0.3
const DRIFT =  1.06
const DRIFT_TIME =  18.0
const SLIDE =  26.0
const SLIDE_TIME =  0.24
const PLAN_RIGHT =  0.95
const PLAN_AIR =  28.0
const SHADES =  [[Vector2(0.15, 0.75), 0.75, 0.0, false], [Vector2(0.45, 1.0), 0.0, 0.92, true], [Vector2(0.0, 0.22), 0.55, 0.0, true]]

var _list: VBoxContainer
var _scroll: ScrollContainer
var _group =  ButtonGroup.new()
var _cards: Array[Button] = []
var _chosen: Dictionary = {}

var _pics: Control
var _slides: Array[Slide] = []
var _column: Column
var _side_shade: Control
var _count: Label
var _info: VBoxContainer
var _name: Label
var _desc: Label
var _hint: Label
var _start: Button
var _delete: Button
var _actions: HBoxContainer
var _dialog: FileDialog
var _drift: Tween
var _swap: Tween


func _ready() -> void :
	theme = UIStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_backdrop()
	_build_column()
	_build_actions()
	_build_info()
	_build_foot()
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.use_native_dialog = true
	_dialog.title = "导入 RagdollBox 地图"
	if not OS.has_feature("android"):
		_dialog.filters = PackedStringArray(["*.rbmap, *.json ; " + Lang.t("RagdollBox 地图")])
	_dialog.files_selected.connect(_import)
	add_child(_dialog)
	get_window().files_dropped.connect( func(files: PackedStringArray) -> void :
		if is_visible_in_tree():
			_import(files))
	resized.connect(_on_resized)
	_on_resized()
	hide()


func _on_resized() -> void :
	_pics.pivot_offset = _pics.size * 0.5
	if size.x < 1.0 or size.y < 1.0:
		return
	var w =  _col_width()
	_column.offset_right = w
	_side_shade.offset_left = w
	_info.offset_left = w + HERO_PAD
	_info.offset_right = maxf(w + HERO_PAD + DESC_WIDTH, size.x - UIStyle.MARGIN_X - SLANT_FOOT.x - 24.0)
	var top =  (ACTION_TOP + ACTION_H + PLAN_AIR) / size.y
	var bottom =  (size.y - UIStyle.MARGIN_BOTTOM - INFO_ROOM - PLAN_AIR) / size.y
	var left =  (w + HERO_PAD) / size.x
	for slide in _slides:
		slide.plan.frame = Rect2(left, top, maxf(PLAN_RIGHT - left, 0.1), maxf(bottom - top, 0.1))


func _col_width() -> float:
	return roundf(minf(COL_W, size.x * COL_SHARE))


func _notification(what: int) -> void :
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fit_actions.call_deferred()


func _opening() -> void :
	_start.disabled = false
	MapCatalog.refresh()
	_say("", true)
	_fill()
	_drift_on()


func _closing() -> void :
	if _drift != null and _drift.is_valid():
		_drift.kill()
	_drift = null
	_pics.scale = Vector2.ONE


func _initial_focus() -> Control:
	for b in _cards:
		if b.button_pressed:
			return b
	return _start


func _build_backdrop() -> void :
	var studio =  ColorRect.new()
	studio.color = MapPlan.BG
	studio.set_anchors_preset(Control.PRESET_FULL_RECT)
	studio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(studio)
	_pics = Control.new()
	_pics.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pics)
	for i in 2:
		var slide =  Slide.new()
		slide.build()
		_pics.add_child(slide)
		_slides.append(slide)
	for s: Array in SHADES:
		var shade =  _shade(s[0], s[1], s[2], s[3])
		add_child(shade)
		if not s[3]:
			shade.anchor_left = 0.0
			_side_shade = shade


func _shade(span: Vector2, a0: float, a1: float, vertical: bool) -> TextureRect:
	var grad =  Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, a0), Color(0, 0, 0, a1)])
	var tex =  GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 8 if vertical else 256
	tex.height = 256 if vertical else 8
	tex.fill_from = Vector2.ZERO
	tex.fill_to = Vector2(0.0, 1.0) if vertical else Vector2(1.0, 0.0)
	var r =  TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vertical:
		r.anchor_right = 1.0
		r.anchor_top = span.x
		r.anchor_bottom = span.y
	else:
		r.anchor_bottom = 1.0
		r.anchor_left = span.x
		r.anchor_right = span.y
	return r


func _build_column() -> void :
	_column = Column.new()
	_column.name = "Column"
	_column.anchor_bottom = 1.0
	_column.offset_right = COL_W
	_column.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_column)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = HEAD_TOP
	col.offset_right = - COL_LINE
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(col)
	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.custom_minimum_size.y = HEAD_H
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var indent =  Control.new()
	indent.custom_minimum_size.x = COL_PAD - 12.0
	indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(indent)
	title_label = UIStyle.title("选择地图", TITLE_SIZE)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.size_flags_vertical = Control.SIZE_FILL
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title_label)
	_count = UIStyle.label("", COUNT_SIZE, UIStyle.TEXT_DIM)
	_count.add_theme_font_override("font", UIStyle.display())
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.size_flags_vertical = Control.SIZE_FILL
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_count)

	_scroll = ScrollContainer.new()
	_scroll.name = "List"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	_column.track(_scroll)
	var pad =  MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 1)
	pad.add_theme_constant_override("margin_bottom", 1)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", - UIStyle.BOX_LINE)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(_list)


func _build_actions() -> void :
	_actions = HBoxContainer.new()
	_actions.name = "Actions"
	_actions.add_theme_constant_override("separation", - int(roundf(ACTION_H * SlantButton.SLANT)))
	_actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_actions.offset_right = - UIStyle.MARGIN_X
	_actions.offset_top = ACTION_TOP
	_actions.offset_bottom = ACTION_TOP + ACTION_H
	_actions.alignment = BoxContainer.ALIGNMENT_END
	add_child(_actions)
	var import_button =  slant("Import", "导入地图…", "map_import.svg", Vector2(200.0, ACTION_H))
	import_button.pressed.connect(_open_import)
	_actions.add_child(import_button)
	var workshop =  slant("Workshop", "创意工坊", "workshop.svg", Vector2(190.0, ACTION_H))
	workshop.pressed.connect( func() -> void : workshop_requested.emit())
	_actions.add_child(workshop)
	if not OS.has_feature("mobile"):
		var folder =  slant("Folder", "打开地图文件夹", "map_folder.svg", Vector2(240.0, ACTION_H))
		folder.pressed.connect( func() -> void : OS.shell_open(MapCatalog.user_dir()))
		_actions.add_child(folder)
	_fit_actions()


func _fit_actions() -> void :
	for c in _actions.get_children():
		var b =  c as SlantButton
		var text_node =  b.get_node_or_null("Text") as Label
		if text_node == null:
			continue
		var shown =  text_node.atr(text_node.text).to_upper()
		var latin =  true
		for i in shown.length():
			if shown.unicode_at(i) > 767:
				latin = false
				break
		var px =  int(ACTION_H * (SlantButton.TEXT_LATIN if latin else SlantButton.TEXT_CJK))
		var w =  UIStyle.display().get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		b.custom_minimum_size.x = ceilf(w + ACTION_H * (SlantButton.TEXT_LEFT + SlantButton.TEXT_RIGHT) + 22.0)


func _build_info() -> void :
	_info = VBoxContainer.new()
	_info.name = "Info"
	_info.add_theme_constant_override("separation", 0)
	_info.alignment = BoxContainer.ALIGNMENT_END
	_info.anchor_top = 1.0
	_info.anchor_bottom = 1.0
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info.offset_left = COL_W + HERO_PAD
	_info.offset_right = COL_W + HERO_PAD + DESC_WIDTH
	_info.offset_bottom = - UIStyle.MARGIN_BOTTOM
	_info.offset_top = _info.offset_bottom
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)
	_name = UIStyle.title("", NAME_SIZE)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.add_theme_constant_override("outline_size", 10)
	_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	_info.add_child(_name)
	_desc = UIStyle.label("", DESC_SIZE, UIStyle.TEXT)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(DESC_WIDTH, 0.0)
	_desc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_desc.max_lines_visible = DESC_LINES
	_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_desc.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_desc.add_theme_constant_override("shadow_offset_x", 0)
	_desc.add_theme_constant_override("shadow_offset_y", 2)
	_desc.add_theme_constant_override("shadow_outline_size", 4)
	_info.add_child(_desc)
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0.0, 24.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(gap)
	_hint = UIStyle.label("", HINT_SIZE, UIStyle.TEXT_DIM)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(DESC_WIDTH, 0.0)
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hint.hide()
	_info.add_child(_hint)
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(row)
	_start = slant("Start", "开始游戏", "play.png", START)
	_start.pressed.connect(_on_start)
	row.add_child(_start)
	_delete = slant("Delete", "删除", "map_delete.svg", DELETE)
	_delete.pressed.connect(_on_delete)
	_delete.hide()
	row.add_child(_delete)


func _build_foot() -> void :
	var back =  slant("Back", "返回", "back.svg", SLANT_FOOT)
	back.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	back.offset_right = - UIStyle.MARGIN_X
	back.offset_left = back.offset_right - SLANT_FOOT.x
	back.offset_bottom = - UIStyle.MARGIN_BOTTOM - (START.y - SLANT_FOOT.y) * 0.5
	back.offset_top = back.offset_bottom - SLANT_FOOT.y
	back.pressed.connect(close)
	add_child(back)
	back_button = back


func _open_import() -> void :
	_dialog.popup_file_dialog()


func _import(files: PackedStringArray) -> void :
	var done: Array[String] = []
	var failed: Array[String] = []
	var last =  ""
	for f in files:
		var r =  MapCatalog.import_file(f)
		if r.has("error"):
			failed.append(str(r.error))
		else:
			done.append(str(r.name))
			last = str(r.id)
	if last != "":
		MapCatalog.choose(last)
		_fill()
	var msg: Array[String] = []
	if not done.is_empty():
		msg.append(Lang.t("已导入：") + Lang.t("、").join(done))
	if not failed.is_empty():
		msg.append(Lang.t("未导入：") + Lang.t("；").join(failed))
	_say("  ".join(msg), failed.is_empty())


func _say(text: String, ok: bool) -> void :
	_hint.text = text
	_hint.visible = text != ""
	_hint.add_theme_color_override("font_color", Color.WHITE if ok else Color(0.95, 0.45, 0.35))


func _fill() -> void :
	for b in _cards:
		_list.remove_child(b)
		b.queue_free()
	_cards.clear()
	_chosen = {}
	for s in _slides:
		s.hide()
	var current =  MapCatalog.current()
	var pick: Button
	for e in MapCatalog.entries():
		var row =  _row(e)
		_list.add_child(row)
		_cards.append(row)
		if pick == null or e.id == current.id:
			pick = row
	_count.text = str(_cards.size())
	if pick != null:
		pick.button_pressed = true
		_scroll_to.call_deferred(pick)


func _scroll_to(row: Control) -> void :
	if is_instance_valid(row) and row.is_inside_tree():
		_scroll.ensure_control_visible(row)


func _row(e: Dictionary) -> Button:
	var b =  Button.new()
	b.name = "Map_" + str(e.get("id", "")).validate_node_name().replace("/", "_").right(40)
	b.theme_type_variation = "InkTile"
	b.set_meta(&"fx", true)
	b.toggle_mode = true
	b.button_group = _group
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0.0, ROW_H)
	b.clip_contents = true
	var row =  HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = ROW_PAD
	row.offset_top = ROW_PAD
	row.offset_bottom = - ROW_PAD
	row.offset_right = -12.0
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var pic =  _picture(e, Vector2(roundf((ROW_H - ROW_PAD * 2.0) * 16.0 / 9.0), ROW_H - ROW_PAD * 2.0))
	row.add_child(pic)
	var name_label =  UIStyle.label(str(e.name), ROW_NAME, UIStyle.TEXT, 500)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	row.add_child(name_label)
	var paint =  func() -> void :
		var on =  b.button_pressed
		var lit =  on or b.is_hovered() or (b.has_focus() and SlantButton.keyboard)
		var k =  1.0 if lit else ROW_DIM
		pic.modulate = Color(k, k, k)
		name_label.add_theme_color_override("font_color", Color.WHITE if lit else UIStyle.TEXT)
		name_label.add_theme_font_override("font", UIStyle.font(700 if on else 500))
		b.z_index = 2 if b.is_hovered() else (1 if on else 0)
	paint.call()
	b.mouse_entered.connect(paint)
	b.mouse_exited.connect(paint)
	b.focus_entered.connect(paint)
	b.focus_exited.connect(paint)
	b.toggled.connect( func(on: bool) -> void :
		paint.call()
		if on:
			_show(e))
	b.focus_entered.connect( func() -> void :
		if SlantButton.keyboard and not b.button_pressed:
			b.button_pressed = true)
	b.gui_input.connect( func(ev: InputEvent) -> void :
		var mb =  ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
			b.button_pressed = true
			_on_start()
			b.accept_event()
		elif not (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.is_action_pressed("ui_accept") and not ev.is_echo():
			b.button_pressed = true
			_on_start()
			b.accept_event())
	return b


func _picture(e: Dictionary, px: Vector2) -> Control:
	var frame =  Control.new()
	frame.custom_minimum_size = px
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex =  MapCatalog.thumbnail(e)
	if tex != null:
		var r =  TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(r)
	else:
		var plan =  MapPlan.new()
		plan.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame.add_child(plan)
		plan.plan = MapCatalog.plan(e)
	return frame


func _drift_on() -> void :
	if _drift != null and _drift.is_valid():
		return
	_pics.pivot_offset = _pics.size * 0.5
	_pics.scale = Vector2.ONE
	_drift = _pics.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_drift.tween_property(_pics, "scale", Vector2.ONE * DRIFT, DRIFT_TIME)
	_drift.tween_property(_pics, "scale", Vector2.ONE, DRIFT_TIME)


func _show(e: Dictionary) -> void :
	if not _chosen.is_empty() and _chosen.get("id") == e.get("id"):
		return
	if _swap != null and _swap.is_valid():
		_swap.kill()
		_slides[_slides.size() - 1].modulate.a = 1.0
		_slides[0].hide()
	var old =  _slides[_slides.size() - 1] if _slides[_slides.size() - 1].visible else null
	var fresh =  _slides[0] if old != _slides[0] else _slides[1]
	_chosen = e
	_delete.visible = not bool(e.get("builtin", false))
	fresh.set_entry(e)
	_pics.move_child(fresh, -1)
	_slides.erase(fresh)
	_slides.append(fresh)
	fresh.show()
	_name.text = str(e.name)
	_desc.text = MapCatalog.description(e)
	_desc.visible = _desc.text != ""
	var x0 =  _info.offset_left
	if old == null or not is_visible_in_tree():
		fresh.modulate.a = 1.0
		if old != null:
			old.hide()
		_info.modulate.a = 1.0
		return
	fresh.modulate.a = 0.0
	_info.modulate.a = 0.0
	_info.position.x = x0 - SLIDE
	_swap = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_swap.tween_property(fresh, "modulate:a", 1.0, FADE)
	_swap.tween_property(_info, "modulate:a", 1.0, SLIDE_TIME)
	_swap.tween_property(_info, "position:x", x0, SLIDE_TIME)
	_swap.chain().tween_callback(old.hide)


func _on_delete() -> void :
	var e =  _chosen
	if e.is_empty() or bool(e.get("builtin", false)):
		return
	var title =  str(e.name)
	var d =  UIDialog.new("删除地图")
	d.row("地图", title).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	d.add_button("删除", func() -> void :
		d.dismiss()
		if e.has("workshop"):
			Workshop.uninstall(str(e.workshop))
		var file =  str(e.get("file", ""))
		if file != "" and FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
		MapCatalog.refresh()
		_fill()
		_say(Lang.t("已删除：%s") % title, true), true)
	d.add_button("取消", func() -> void : d.dismiss())
	add_child(d)


func _on_start() -> void :
	if _chosen.is_empty() or _start.disabled:
		return
	_start.disabled = true
	MapCatalog.choose(str(_chosen.id))
	start.emit(_chosen)


class Column extends Control:
	const FILL =  Color(0.0, 0.0, 0.0, 0.86)
	const LINE =  2.0
	const THUMB =  4.0
	const THUMB_COLOR =  Color(1.0, 1.0, 1.0, 0.85)

	var _scroll: ScrollContainer

	func _ready() -> void :
		resized.connect(queue_redraw)

	func track(scroll: ScrollContainer) -> void :
		_scroll = scroll
		var bar =  scroll.get_v_scroll_bar()
		bar.value_changed.connect( func(_v: float) -> void : queue_redraw())
		bar.changed.connect(queue_redraw)
		scroll.resized.connect(queue_redraw)

	func _draw() -> void :
		var x =  size.x - LINE * 0.5
		draw_rect(Rect2(Vector2.ZERO, Vector2(x, size.y)), FILL)
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color.WHITE, LINE)
		if _scroll == null:
			return
		var bar =  _scroll.get_v_scroll_bar()
		var span =  bar.max_value - bar.min_value
		if span <= bar.page + 0.5:
			return
		var top =  _scroll.global_position.y - global_position.y
		var h =  _scroll.size.y
		var y0 =  top + h * (bar.value - bar.min_value) / span
		draw_rect(Rect2(size.x, y0, THUMB, h * bar.page / span), THUMB_COLOR)


class Slide extends Control:
	var pic: TextureRect
	var plan: MapPlan

	func build() -> void :
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		pic = TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
		plan = MapPlan.new()
		plan.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(plan)

	func set_entry(e: Dictionary) -> void :
		var tex =  MapCatalog.thumbnail(e)
		pic.texture = tex
		pic.visible = tex != null
		plan.visible = tex == null
		if tex == null:
			plan.plan = MapCatalog.plan(e)
