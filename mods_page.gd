class_name ModsPage
extends MenuPage

signal workshop_wanted

const DETAIL_WIDTH =  560
const BANNER =  0.45
const DETAIL_PAD =  20
const ROW_HEIGHT =  92
const ROW_THUMB =  Vector2(128, 72)
const BAD =  Color(0.95, 0.45, 0.35)
const PANEL_FILL =  Color(0.0, 0.0, 0.0, 0.86)
const PANEL_EDGE =  Color(1.0, 1.0, 1.0, 0.2)
const VOID =  Color(0.06, 0.06, 0.06)

var _list: VBoxContainer
var _empty: Label
var _list_scroll: ScrollContainer
var _pager: HBoxContainer
var _page_label: Label
var _prev: Button
var _next: Button
var _group =  ButtonGroup.new()
var _rows: Array[Button] = []
var _chosen =  ""

var _thumb: TextureRect
var _blank: Label
var _badge: Label
var _name: Label
var _desc: Label
var _info: GridContainer
var _detail_scroll: ScrollContainer
var _up: Button
var _down: Button
var _toggle: Button
var _hint: Label
var _dev: CheckBox
var _pack: Button
var _bundle: Button
var _delete: Button
var _dialog: FileDialog
var _badge_box: StyleBoxFlat


func _ready() -> void :
	_build_page("模组")
	var cols =  HBoxContainer.new()
	cols.add_theme_constant_override("separation", 48)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	cols.add_child(_build_list())
	cols.add_child(_build_detail())
	_fit_toggle()

	if not OS.has_feature("mobile"):
		var folder =  _foot_button("打开模组文件夹")
		folder.pressed.connect( func() -> void :
			DirAccess.make_dir_recursive_absolute(Mods.root())
			OS.shell_open(ProjectSettings.globalize_path(Mods.root())))
	var bring =  _foot_button("导入模组…")
	bring.pressed.connect( func() -> void : _dialog.popup_file_dialog())
	var shop =  _foot_button("浏览创意工坊")
	shop.pressed.connect( func() -> void : workshop_wanted.emit())
	var again =  _foot_button("刷新")
	again.pressed.connect(Mods.refresh)
	if not OS.has_feature("mobile"):
		var make =  _foot_button("新建模组")
		make.pressed.connect(_new_mod)
		_dev = CheckBox.new()
		_dev.theme_type_variation = "InkCheckBox"
		_dev.text = "开发模式"
		_dev.focus_mode = Control.FOCUS_ALL
		_dev.toggled.connect( func(on: bool) -> void : Mods.set_dev(on))
		footer_left.add_child(_dev)
	slant_back()
	_hint = footer_hint("")
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.clip_text = true
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.use_native_dialog = true
	_dialog.title = "导入模组"
	if not OS.has_feature("android"):
		_dialog.filters = PackedStringArray(["*.rdbmod, *.zip ; " + Lang.t("RagdollBox 2 模组")])
	_dialog.files_selected.connect(_import)
	add_child(_dialog)
	get_window().files_dropped.connect( func(files: PackedStringArray) -> void :
		if is_visible_in_tree():
			_import(files))
	Mods.events.changed.connect( func() -> void :
		if is_visible_in_tree():
			_fill())
	hide()


func _opening() -> void :
	Mods.ensure_loaded()
	if _dev != null:
		_dev.set_pressed_no_signal(Mods.dev)
	_fill()
	Mods.check_disk( func(changed: bool) -> void :
		if changed:
			Mods.refresh())
	ModSync.check_trust(self, Mods.packs, func() -> void :
		if is_visible_in_tree():
			_fill())


func _foot_button(text: String) -> Button:
	var b =  UIStyle.menu_button(text, "InkButton")
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(0, SLANT_FOOT.y)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer_left.add_child(b)
	return b


func _fit_toggle() -> void :
	var size =  _toggle.custom_minimum_size
	for look: Array in [["停用", "InkButton"], ["启用", "InkButtonMain"]]:
		_toggle.text = look[0]
		_toggle.theme_type_variation = look[1]
		size = size.max(_toggle.get_minimum_size())
	_toggle.custom_minimum_size = size


func _initial_focus() -> Control:
	for b in _rows:
		if b.button_pressed:
			return b
	return back_button


func _build_list() -> Control:
	var col =  VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	var scroll =  ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list_scroll = scroll
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_empty = UIStyle.label("无", 16, UIStyle.TEXT_DIM)
	_list.add_child(_empty)

	_pager = HBoxContainer.new()
	_pager.add_theme_constant_override("separation", 12)
	_pager.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_pager)
	_prev = UIStyle.menu_button("上一页", "InkButton")
	_prev.custom_minimum_size = Vector2(140, 48)
	_prev.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prev.pressed.connect( func() -> void : _turn(-1))
	_pager.add_child(_prev)
	_page_label = UIStyle.label("", 18, UIStyle.TEXT, 700)
	_page_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_page_label.custom_minimum_size = Vector2(90, 0)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pager.add_child(_page_label)
	_next = UIStyle.menu_button("下一页", "InkButton")
	_next.custom_minimum_size = Vector2(140, 48)
	_next.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next.pressed.connect( func() -> void : _turn(1))
	_pager.add_child(_next)
	_pager.visible = false
	scroll.resized.connect(_sync_pager)
	_list.resized.connect(_sync_pager)
	scroll.get_v_scroll_bar().value_changed.connect( func(_v: float) -> void : _sync_pager())
	return col


func _page_step() -> float:
	var stride =  float(ROW_HEIGHT + 10)
	return maxf(stride, floorf((_list_scroll.size.y + 10.0) / stride) * stride)


func _pages() -> int:
	var over =  _list.size.y - _list_scroll.size.y
	return 1 if over <= 1.0 else 1 + ceili(over / _page_step())


func _sync_pager() -> void :
	if _list_scroll == null:
		return
	var n =  _pages()
	_pager.visible = n > 1
	var at =  mini(n - 1, roundi(float(_list_scroll.scroll_vertical) / _page_step()))
	if float(_list_scroll.scroll_vertical) >= _list.size.y - _list_scroll.size.y - 1.0:
		at = n - 1
	_page_label.text = "%d / %d" % [at + 1, n]
	_prev.disabled = _list_scroll.scroll_vertical <= 0
	_next.disabled = at >= n - 1


func _turn(step: int) -> void :
	var n =  _pages()
	var at =  clampi(roundi(float(_list_scroll.scroll_vertical) / _page_step()) + step, 0, n - 1)
	_list_scroll.scroll_vertical = int(at * _page_step())
	_sync_pager.call_deferred()


func _fill() -> void :
	for b in _rows:
		b.queue_free()
	_rows.clear()
	var keep =  _chosen
	_chosen = ""
	var first: Button
	for p in Mods.tree_order(Mods.packs):
		var row =  _row(p)
		_list.add_child(row)
		_rows.append(row)
		if first == null:
			first = row
		if p.id == keep:
			row.button_pressed = true
	_empty.visible = _rows.is_empty()
	if _chosen == "" and first != null:
		first.button_pressed = true
	if _rows.is_empty():
		_show(null)


func _row(p: ModPack) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "InkTile"
	b.toggle_mode = true
	b.button_group = _group
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var m =  MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	m.add_theme_constant_override("margin_left", 10 + 40 * mini(p.depth, 4))
	m.add_theme_constant_override("margin_right", 18)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(line)

	line.add_child(_picture(p, ROW_THUMB, 22))
	var text =  VBoxContainer.new()
	text.add_theme_constant_override("separation", 4)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(text)
	var name_label =  UIStyle.label(ModContent.text(p.manifest.get("name", p.id)), 22, UIStyle.TEXT, 700)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(name_label)
	var meta =  UIStyle.label(_line(p), 14, UIStyle.TEXT_DIM)
	meta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(meta)

	var state =  UIStyle.label("", 16, UIStyle.TEXT_DIM, 700)
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not p.ok():
		state.text = Lang.t("%d 个错误") % p.errors.size()
		state.add_theme_color_override("font_color", BAD)
	elif p.blocked != "" and p.enabled:
		state.text = "父模组未启用"
	else:
		state.text = "已启用" if p.enabled else "未启用"
		if p.enabled:
			state.add_theme_color_override("font_color", Color.WHITE)
	line.add_child(state)
	var sw =  CheckBox.new()
	sw.theme_type_variation = "InkCheckBox"
	sw.focus_mode = Control.FOCUS_NONE
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.set_pressed_no_signal(p.enabled and p.ok())
	sw.disabled = not p.ok()
	sw.toggled.connect( func(on: bool) -> void : _enable(p, on))
	line.add_child(sw)

	b.toggled.connect( func(on: bool) -> void :
		name_label.add_theme_color_override("font_color", Color.WHITE if on else UIStyle.TEXT)
		if on:
			_show(p))
	return b


func _line(p: ModPack) -> String:
	var parts: Array[String] = []
	if p.parent != "":
		var up =  Mods.find(p.parent)
		parts.append(Lang.t("子模组 · 挂在「%s」下") % (up.label() if up != null else p.parent))
	if p.version != "":
		parts.append("v" + p.version)
	if p.author != "":
		parts.append(p.author)
	var s =  ModContent.summary(p)
	if not (s.added as Array).is_empty():
		parts.append(Lang.t("新增 %d") % (s.added as Array).size())
	if not (s.changed as Array).is_empty():
		parts.append(Lang.t("改动 %d") % (s.changed as Array).size())
	if int(s.sounds) > 0:
		parts.append(Lang.t("音效 %d") % int(s.sounds))
	var ts =  ModSync.trust_state(p)
	if ts > 0:
		parts.append(Lang.t("工坊审核版"))
	elif ts == 0 and ModSync.checked:
		parts.append(Lang.t("未验证的模组"))
	return " · ".join(parts)


func _picture(p: ModPack, px: Vector2, letter_size: int) -> Control:
	var frame =  PanelContainer.new()
	frame.custom_minimum_size = px
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb =  StyleBoxFlat.new()
	sb.bg_color = VOID
	frame.add_theme_stylebox_override("panel", sb)
	var tex =  ModAssets.texture(p.thumb) if p.thumb != "" else null
	if tex != null:
		var r =  TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(r)
	else:
		var l =  UIStyle.label(_initial(p), letter_size, UIStyle.TEXT_DIM, 700)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(l)
	return frame


func _initial(p: ModPack) -> String:
	var n =  ModContent.text(p.manifest.get("name", p.id)).strip_edges()
	return n.substr(0, 1).to_upper() if n != "" else "?"


func _build_detail() -> Control:
	var panel =  PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.ink_panel(PANEL_FILL, PANEL_EDGE, DETAIL_PAD))
	var col =  VBoxContainer.new()
	col.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	col.add_theme_constant_override("separation", 0)
	panel.add_child(col)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_detail_scroll)
	var body =  VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.add_child(body)

	var frame =  Panel.new()
	frame.custom_minimum_size = Vector2(0, roundf(DETAIL_WIDTH * BANNER))
	frame.clip_contents = true
	var fsb =  StyleBoxFlat.new()
	fsb.bg_color = VOID
	frame.add_theme_stylebox_override("panel", fsb)
	body.add_child(frame)
	body.resized.connect( func() -> void : frame.custom_minimum_size.y = roundf(body.size.x * BANNER))
	_thumb = TextureRect.new()
	_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(_thumb)
	_blank = UIStyle.label("", 96, Color(1, 1, 1, 0.08), 800)
	_blank.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_blank.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_blank.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(_blank)
	var badge_bg =  PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	sb.border_color = Color(1.0, 1.0, 1.0, 0.35)
	sb.set_border_width_all(1)
	_badge_box = sb
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	badge_bg.add_theme_stylebox_override("panel", sb)
	badge_bg.position = Vector2(12, 12)
	frame.add_child(badge_bg)
	_badge = UIStyle.label("", 14, Color.WHITE, 700)
	badge_bg.add_child(_badge)
	var grad =  Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.025, 0.03, 0.0), Color(0.02, 0.025, 0.03, 0.85)])
	var gt =  GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(0.0, 1.0)
	var shade =  TextureRect.new()
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.55
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(shade)
	_name = UIStyle.title("", 36)
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_name.offset_left = 16
	_name.offset_right = -16
	_name.offset_bottom = -8
	_name.grow_vertical = Control.GROW_DIRECTION_BEGIN
	frame.add_child(_name)

	var desc_pad =  MarginContainer.new()
	desc_pad.add_theme_constant_override("margin_top", 12)
	desc_pad.add_theme_constant_override("margin_right", 12)
	body.add_child(desc_pad)
	_desc = UIStyle.label("", 16, UIStyle.TEXT)
	_desc.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.add_theme_constant_override("line_spacing", 4)
	desc_pad.add_child(_desc)

	var rule_pad =  MarginContainer.new()
	rule_pad.add_theme_constant_override("margin_top", 12)
	rule_pad.add_theme_constant_override("margin_bottom", 12)
	rule_pad.add_child(UIStyle.rule())
	body.add_child(rule_pad)

	var info_pad =  MarginContainer.new()
	info_pad.add_theme_constant_override("margin_right", 12)
	body.add_child(info_pad)
	_info = GridContainer.new()
	_info.columns = 2
	_info.add_theme_constant_override("h_separation", 24)
	_info.add_theme_constant_override("v_separation", 8)
	info_pad.add_child(_info)

	var order =  HBoxContainer.new()
	order.add_theme_constant_override("separation", 12)
	var order_pad =  MarginContainer.new()
	order_pad.add_theme_constant_override("margin_top", 14)
	order_pad.add_child(order)
	col.add_child(order_pad)
	_up = UIStyle.menu_button("上移", "InkButton")
	_up.custom_minimum_size = Vector2(0, 64)
	_up.pressed.connect( func() -> void : _move(-1))
	order.add_child(_up)
	_down = UIStyle.menu_button("下移", "InkButton")
	_down.custom_minimum_size = Vector2(0, 64)
	_down.pressed.connect( func() -> void : _move(1))
	order.add_child(_down)

	_pack = UIStyle.menu_button("打包", "InkButton")
	_pack.custom_minimum_size = Vector2(0, 64)
	_pack.visible = false
	_pack.pressed.connect(_pack_chosen)
	if not OS.has_feature("mobile"):
		order.add_child(_pack)
	_bundle = UIStyle.menu_button("打包整合包", "InkButton")
	_bundle.custom_minimum_size = Vector2(0, 64)
	_bundle.visible = false
	_bundle.pressed.connect(_bundle_chosen)
	if not OS.has_feature("mobile"):
		order.add_child(_bundle)

	_delete = UIStyle.menu_button("删除", "InkButton")
	_delete.custom_minimum_size = Vector2(0, 64)
	_delete.visible = false
	_delete.pressed.connect(_ask_delete)
	order.add_child(_delete)

	_toggle = UIStyle.menu_button("启用", "InkButtonMain")
	_toggle.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toggle.custom_minimum_size = Vector2(0, 64)
	_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toggle.pressed.connect( func() -> void :
		var p =  Mods.find(_chosen)
		if p != null:
			_enable(p, not p.enabled))
	order.add_child(_toggle)
	return panel


func _show(p: ModPack) -> void :
	for c in _info.get_children():
		c.queue_free()
	if (p.id if p != null else "") != _chosen:
		_detail_scroll.scroll_vertical = 0
	_chosen = p.id if p != null else ""
	_toggle.visible = p != null
	_up.visible = p != null
	_down.visible = p != null
	_pack.visible = p != null
	_bundle.visible = p != null and Mods.family(p).size() > 1
	_delete.visible = p != null
	if p == null:
		_thumb.texture = null
		_blank.text = ""
		_badge.get_parent().visible = false
		_name.text = ""
		_desc.text = ""
		return
	var tex =  ModAssets.texture(p.thumb) if p.thumb != "" else null
	_thumb.texture = tex
	_blank.text = "" if tex != null else _initial(p)
	_badge.get_parent().visible = true
	var lit =  p.ok() and p.enabled
	_badge_box.bg_color = Color.WHITE if lit else Color(0.0, 0.0, 0.0, 0.6)
	_badge_box.border_color = Color(1.0, 1.0, 1.0, 0.9 if lit else 0.35)
	if not p.ok():
		_badge.text = Lang.t("%d 个错误") % p.errors.size()
		_badge.add_theme_color_override("font_color", BAD)
	else:
		_badge.text = Lang.t("已启用") if p.enabled else Lang.t("未启用")
		_badge.add_theme_color_override("font_color", Color.BLACK if p.enabled else UIStyle.TEXT_DIM)
	_name.text = ModContent.text(p.manifest.get("name", p.id))
	_desc.text = ModContent.text(p.manifest.get("description", ""))
	_desc.get_parent().visible = _desc.text != ""

	var s =  ModContent.summary(p)
	if not (s.added as Array).is_empty():
		_info_row("新增", " · ".join(s.added))
	if not (s.changed as Array).is_empty():
		_info_row("改动", " · ".join(s.changed))
	if int(s.sounds) > 0:
		_info_row("音效", Lang.t("%d 组") % int(s.sounds))
	for e in p.errors:
		_info_row("错误", e, BAD)
	for w in p.warnings:
		_info_row("提示", w, Color.WHITE)
	for st: Dictionary in Mods.settings_of(p):
		_setting_row(p, st)
	var ms =  float(ModLua.last_ms.get(p.id, -1.0))
	if ms >= 0.0:
		_info_row("脚本", Lang.t("上次运行每帧平均 %.3f ms") % ms)
	var log: PackedStringArray = ModLua.history.get(p.id, PackedStringArray())
	if not log.is_empty():
		_info_row("日志", "\n".join(log.slice(maxi(0, log.size() - 12))), UIStyle.TEXT_DIM)

	var i =  Mods.packs.find(p)
	_up.disabled = i <= 0
	_down.disabled = i < 0 or i >= Mods.packs.size() - 1
	_toggle.disabled = not p.ok()
	_toggle.text = Lang.t("停用") if p.enabled and p.ok() else Lang.t("启用")
	_toggle.theme_type_variation = "InkButton" if p.enabled and p.ok() else "InkButtonMain"


func _info_row(key: String, value: String, color: Color = UIStyle.TEXT) -> void :
	var k =  UIStyle.label(key, 16, UIStyle.TEXT_DIM)
	k.custom_minimum_size = Vector2(64, 0)
	_info.add_child(k)
	var v =  UIStyle.label(value, 16, color)
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_child(v)


func _setting_row(p: ModPack, st: Dictionary) -> void :
	var key =  str(st.key)
	var k =  UIStyle.label(ModContent.text(st.get("name", key)), 16, UIStyle.TEXT_DIM)
	k.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	k.custom_minimum_size = Vector2(64, 0)
	_info.add_child(k)
	var value: Variant = Mods.setting(p, key)
	var c: Control
	match str(st.get("type", "toggle")):
		"toggle":
			var t =  CheckButton.new()
			t.theme_type_variation = "InkCheckBox"
			t.button_pressed = bool(value)
			t.toggled.connect( func(on: bool) -> void : Mods.set_setting(p, key, on))
			c = t
		"slider":
			var row =  HBoxContainer.new()
			var s =  HSlider.new()
			s.theme_type_variation = "InkSlider"
			s.min_value = float(st.get("min", 0.0))
			s.max_value = float(st.get("max", 1.0))
			s.step = float(st.get("step", 0.0))
			s.value = float(value)
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s.custom_minimum_size = Vector2(0, 32)
			var v =  UIStyle.label(str(value), 16, Color.WHITE, 600)
			v.custom_minimum_size = Vector2(56, 0)
			s.value_changed.connect( func(x: float) -> void :
				Mods.set_setting(p, key, x)
				v.text = str(Mods.setting(p, key)))
			row.add_child(s)
			row.add_child(v)
			c = row
		"list":
			var o =  OptionButton.new()
			o.theme_type_variation = "InkOption"
			var opts: Array = st.get("options", []) if st.get("options", []) is Array else []
			for x: Variant in opts:
				o.add_item(str(x))
			o.selected = maxi(0, opts.find(value))
			o.item_selected.connect( func(i: int) -> void : Mods.set_setting(p, key, opts[i]))
			c = o
		_:
			var e =  LineEdit.new()
			e.theme_type_variation = "InkField"
			e.text = str(value)
			e.text_submitted.connect( func(t: String) -> void : Mods.set_setting(p, key, t))
			e.focus_exited.connect( func() -> void : Mods.set_setting(p, key, e.text))
			c = e
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_child(c)


func _new_mod() -> void :
	var d =  UIDialog.new("新建模组", 560.0)
	d.text("id：小写字母、数字、下划线")
	var id_edit =  LineEdit.new()
	id_edit.placeholder_text = "my_mod"
	d.content.add_child(id_edit)
	d.text("名字")
	var name_edit =  LineEdit.new()
	d.content.add_child(name_edit)
	var err =  d.text("", 16, BAD)
	d.add_button("取消", d.dismiss)
	d.add_button("新建", func() -> void :
		var r: Variant = Mods.create(id_edit.text.strip_edges(), name_edit.text.strip_edges())
		if r is String:
			err.text = r
			return
		d.dismiss()
		_chosen = (r as ModPack).id
		_fill()
		_hint.text = Lang.t("已创建：%s") % ProjectSettings.globalize_path((r as ModPack).dir)
		OS.shell_open(ProjectSettings.globalize_path((r as ModPack).dir)), true)
	add_child(d)
	id_edit.grab_focus.call_deferred()


func _pack_chosen() -> void :
	var p =  Mods.find(_chosen)
	if p == null:
		return
	var r: Variant = Mods.pack_mod(p)
	if r is String and FileAccess.file_exists(str(r)):
		_hint.text = Lang.t("已打包：%s") % str(r).get_file()
		OS.shell_open(ProjectSettings.globalize_path(str(r).get_base_dir()))
	else:
		_hint.text = str(r)


func _bundle_chosen() -> void :
	var p =  Mods.find(_chosen)
	if p == null:
		return
	var r: Variant = Mods.pack_bundle(p)
	if r is String and FileAccess.file_exists(str(r)):
		_hint.text = Lang.t("已打包整合包（%d 个模组）：%s") % [Mods.family(p).size(), str(r).get_file()]
		OS.shell_open(ProjectSettings.globalize_path(str(r).get_base_dir()))
	else:
		_hint.text = str(r)


func _ask_delete() -> void :
	var p =  Mods.find(_chosen)
	if p == null:
		return
	var id =  p.id
	var title =  ModContent.text(p.manifest.get("name", p.id))
	var d =  UIDialog.new("删除模组", 600.0)
	d.text(Lang.t("确定要删除模组「%s」吗？模组文件夹会被删除，无法恢复。") % title, 18, UIStyle.TEXT, true)
	d.add_button("取消", func() -> void : d.dismiss())
	d.add_button("删除", func() -> void :
		d.dismiss()
		if Mods.delete(id):
			_chosen = ""
			_hint.remove_theme_color_override("font_color")
			_hint.text = Lang.t("已删除：%s") % title
		else:
			_hint.add_theme_color_override("font_color", BAD)
			_hint.text = Lang.t("无法删除：%s") % title, true)
	add_child(d)


func _enable(p: ModPack, on: bool) -> void :
	if not p.ok():
		return
	_chosen = p.id
	if on and not ModSync.trusted(p) and not ModSync.acked(p):
		ModSync.check_trust(self, [p] as Array[ModPack], func() -> void :
			if ModSync.trusted(p):
				Mods.set_enabled(p.id, true)
				return
			Mods.set_enabled(p.id, true)
			add_child(ModSync.stranger_dialog([p], func(_kept: bool) -> void : _fill())))
		return
	Mods.set_enabled(p.id, on)
	_hint.text = ""


func _move(step: int) -> void :
	if _chosen == "":
		return
	Mods.move(_chosen, step)


func _import(files: PackedStringArray) -> void :
	var done: Array[ModPack] = []
	var failed: Array[String] = []
	_import_next(Array(files), done, failed)


func _import_next(queue: Array, done: Array[ModPack], failed: Array[String]) -> void :
	if queue.is_empty():
		_import_done(done, failed)
		return
	var r =  Mods.import_file(str(queue.pop_front()))
	if r.has("error"):
		failed.append(str(r.error))
		_import_next(queue, done, failed)
		return
	var old: ModPack = r.get("replaces")
	if old == null:
		_import_finish(r, queue, done, failed)
		return
	var d =  UIDialog.new("替换模组", 600.0)
	d.text(Lang.t("已安装同 id 的模组「%s」（v%s），是否替换为导入的 v%s？") % [ModContent.text(old.manifest.get("name", old.id)), old.version, str(r.version)], 18, UIStyle.TEXT, true)
	d.add_button("取消", func() -> void :
		Mods.cancel_import(r)
		d.dismiss()
		_import_next(queue, done, failed))
	d.add_button("替换", func() -> void :
		d.dismiss()
		_import_finish(r, queue, done, failed), true)
	add_child(d)


func _import_finish(r: Dictionary, queue: Array, done: Array[ModPack], failed: Array[String]) -> void :
	var p =  Mods.finish_import(r)
	if p == null:
		failed.append(Lang.t("%s：%s") % [str(r.name), Lang.t("无法写入模组文件夹")])
	else:
		done.append(p)
	_import_next(queue, done, failed)


func _import_done(done: Array[ModPack], failed: Array[String]) -> void :
	var names: Array[String] = []
	for p in done:
		names.append(ModContent.text(p.manifest.get("name", p.id)))
	var msg: Array[String] = []
	if not names.is_empty():
		msg.append(Lang.t("已导入：") + Lang.t("、").join(names))
	if not failed.is_empty():
		msg.append(Lang.t("未导入：") + Lang.t("；").join(failed))
	if not done.is_empty():
		_chosen = done[done.size() - 1].id
		_fill()
	_hint.text = "  ".join(msg)
	if failed.is_empty():
		_hint.remove_theme_color_override("font_color")
	else:
		_hint.add_theme_color_override("font_color", BAD)
	if done.is_empty():
		return
	ModSync.check_trust(self, done, func() -> void :
		var odd: Array[ModPack] = []
		for p in done:
			var now =  Mods.find(p.id)
			if now != null and now.enabled and now.ok() and not ModSync.trusted(now) and not ModSync.acked(now):
				odd.append(now)
		if not odd.is_empty():
			add_child(ModSync.stranger_dialog(odd, func(_kept: bool) -> void : _fill()))
		elif is_visible_in_tree():
			_fill())
