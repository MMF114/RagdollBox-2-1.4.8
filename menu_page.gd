













class_name MenuPage
extends Control

signal closed
signal swapped(page: MenuPage)

const SLANT_TAB =  Vector2(150.0, 48.0)
const SLANT_FOOT =  Vector2(170.0, 46.0)

var header_extra: HBoxContainer
var body: VBoxContainer
var footer_left: HBoxContainer
var back_button: Button
var title_label: Label
var _page_tabs: Array[Button] = []
var _page_me =  -1


func _build_page(title: String) -> void :
	theme = UIStyle.theme()


	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UIStyle.wash(1.0, 0.62, 0.9, 0.55))

	var margin =  MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", UIStyle.MARGIN_X)
	margin.add_theme_constant_override("margin_right", UIStyle.MARGIN_X)
	margin.add_theme_constant_override("margin_top", UIStyle.MARGIN_TOP)
	margin.add_theme_constant_override("margin_bottom", UIStyle.MARGIN_BOTTOM)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	margin.add_child(col)

	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 56)
	col.add_child(head)
	title_label = UIStyle.title(title, 44)
	title_label.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(title_label)
	header_extra = HBoxContainer.new()
	header_extra.add_theme_constant_override("separation", 36)
	header_extra.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(header_extra)
	col.add_child(UIStyle.rule())

	var body_margin =  MarginContainer.new()
	body_margin.add_theme_constant_override("margin_top", 24)
	body_margin.add_theme_constant_override("margin_bottom", 20)
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(body_margin)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body_margin.add_child(body)

	col.add_child(UIStyle.rule())
	var foot =  HBoxContainer.new()
	foot.add_theme_constant_override("separation", 24)
	var foot_margin =  MarginContainer.new()
	foot_margin.add_theme_constant_override("margin_top", 14)
	foot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_margin.add_child(foot)
	col.add_child(foot_margin)
	footer_left = HBoxContainer.new()
	footer_left.add_theme_constant_override("separation", 24)
	footer_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(footer_left)
	back_button = UIStyle.menu_button("返回", "QuietButton")
	back_button.custom_minimum_size = Vector2(0, 0)
	back_button.pressed.connect(close)
	foot.add_child(back_button)



func footer_hint(text: String) -> Label:
	var l =  UIStyle.label(text, 15, UIStyle.TEXT_DIM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer_left.add_child(l)
	return l


static func slant(node_name: String, text: String, icon: String, size: Vector2) -> SlantButton:
	var b =  SlantButton.make(node_name, text, icon, size, true)
	(b.get_node("Text") as Label).add_theme_font_override("font", UIStyle.display())
	return b


static func slant_plain(node_name: String, text: String, size: Vector2) -> SlantButton:
	var b =  slant(node_name, text, "back.svg", size)
	var icon =  b.get_node("Icon")
	b.remove_child(icon)
	icon.free()
	var label =  b.get_node("Text") as Label
	label.offset_left = size.y * SlantButton.TEXT_RIGHT
	return b


static func slant_fit(b: SlantButton, texts: Array = [], min_w: float = 0.0) -> void :
	var label =  b.get_node_or_null("Text") as Label
	if label == null:
		return
	var h =  b.custom_minimum_size.y
	var w =  0.0
	for t in (texts if not texts.is_empty() else [label.text]):
		var shown =  label.atr(str(t)).to_upper()
		var latin =  true
		for i in shown.length():
			if shown.unicode_at(i) > 767:
				latin = false
				break
		var px =  int(h * (SlantButton.TEXT_LATIN if latin else SlantButton.TEXT_CJK))
		w = maxf(w, UIStyle.display().get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	b.custom_minimum_size.x = maxf(min_w, ceilf(w + label.offset_left - label.offset_right + 22.0))


func slant_back() -> void :
	var old =  back_button
	var b =  slant("Back", "返回", "back.svg", SLANT_FOOT)
	b.pressed.connect(close)
	old.get_parent().add_child(b)
	old.get_parent().move_child(b, old.get_index())
	old.get_parent().remove_child(old)
	old.queue_free()
	back_button = b


func page_tabs(pages: Array, names: Array, me: int, icons: Array = []) -> void :
	var group =  ButtonGroup.new()
	_page_me = me
	if not icons.is_empty():
		header_extra.add_theme_constant_override("separation", 10)
		for i in pages.size():
			var st =  slant("Tab%d" % i, str(names[i]), str(icons[i]), SLANT_TAB)
			st.toggle_mode = true
			st.button_group = group
			st.button_pressed = i == me
			var target: MenuPage = pages[i]
			st.toggled.connect( func(on: bool) -> void :
				if on:
					swap_to(target))
			header_extra.add_child(st)
			_page_tabs.append(st)
		return
	header_extra.add_theme_constant_override("separation", - UIStyle.BOX_LINE)
	for i in pages.size():
		var tab =  Button.new()
		tab.text = str(names[i])
		tab.theme_type_variation = "TabButton"
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_ALL
		tab.custom_minimum_size = Vector2(150, 0)
		tab.button_pressed = i == me
		tab.z_index = 1 if i == me else 0
		var to: MenuPage = pages[i]
		tab.toggled.connect( func(on: bool) -> void :
			tab.z_index = 1 if on else 0
			if on:
				swap_to(to))
		tab.mouse_entered.connect( func() -> void : tab.z_index = 2)
		tab.mouse_exited.connect( func() -> void : tab.z_index = 1 if tab.button_pressed else 0)
		header_extra.add_child(tab)
		_page_tabs.append(tab)


func swap_to(other: MenuPage) -> void :
	if other == self or other == null or not visible:
		return
	_closing()
	hide()
	for i in _page_tabs.size():
		_page_tabs[i].set_pressed_no_signal(i == _page_me)
		_page_tabs[i].z_index = 1 if i == _page_me else 0
		if _page_tabs[i] is SlantButton:
			(_page_tabs[i] as SlantButton).sync_state()
	other.open()
	swapped.emit(other)


func open() -> void :
	_opening()
	show()
	var f =  _initial_focus()
	if f != null:
		f.grab_focus()


func close() -> void :
	if not visible:
		return
	_closing()
	hide()
	closed.emit()


func _opening() -> void :
	pass


func _closing() -> void :
	pass


func _initial_focus() -> Control:
	return back_button


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if visible and k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE and UIDialog.open == 0:
		close()
		get_viewport().set_input_as_handled()




func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and UIDialog.open == 0:
		close()
