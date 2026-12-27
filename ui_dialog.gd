class_name UIDialog
extends Control

signal closed

const WIDTH =  640.0
const FADE =  0.18
const CUT =  20
const FILL =  Color(0.0, 0.0, 0.0, 0.94)
const METER =  Color(0.92, 0.92, 0.92)

static var open =  0

var content: VBoxContainer
var buttons: HBoxContainer
var title_label: Label
var _box: PanelContainer
var _closing =  false


func _init(title: String = "", width: float = WIDTH) -> void :
	theme = UIStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	var shade =  ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center =  CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UIStyle.ink_panel(FILL, Color.WHITE, 30.0, CUT))
	_box.custom_minimum_size = Vector2(width, 0)
	center.add_child(_box)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	_box.add_child(col)
	var line =  ColorRect.new()
	line.color = Color.WHITE
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	title_label = UIStyle.title(title, 30)
	col.add_child(title_label)
	col.add_child(UIStyle.rule())
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	content.child_entered_tree.connect(_ink)
	col.add_child(content)
	col.add_child(UIStyle.rule())
	buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	col.add_child(buttons)


func _enter_tree() -> void :
	open += 1


func _exit_tree() -> void :
	open -= 1


func _ready() -> void :
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_SINE)
	var first =  buttons.get_child(0) as Control if buttons.get_child_count() > 0 else null
	if first != null:
		first.grab_focus.call_deferred()


func add_button(text: String, action: Callable, primary: bool = false) -> Button:
	var b =  UIStyle.menu_button(text, "InkButtonMain" if primary else "InkButton")
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	buttons.add_child(b)
	return b


func clear_buttons() -> void :
	for c in buttons.get_children():
		buttons.remove_child(c)
		c.queue_free()


func clear_content() -> void :
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()


func row(key: String, value: String, color: Color = Color.WHITE) -> Label:
	var r =  HBoxContainer.new()
	r.add_theme_constant_override("separation", 16)
	content.add_child(r)
	r.add_child(UIStyle.label(key, 18, UIStyle.TEXT_DIM))
	var v =  UIStyle.label(value, 18, color, 700)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	r.add_child(v)
	return v


func text(body: String, size: int = 18, color: Color = UIStyle.TEXT, raw: bool = false) -> Label:
	var l =  UIStyle.label(body, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_box.custom_minimum_size.x - 60.0, 0)
	if raw:
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(l)
	return l


func _ink(n: Node) -> void :
	var c =  n as Control
	if c != null and c.theme_type_variation == "":
		if n is LineEdit:
			var f =  c.get_theme_stylebox("focus") if c.has_theme_stylebox_override("focus") else null
			if f is StyleBoxFlat and (f as StyleBoxFlat).border_color == UIStyle.ACCENT:
				c.remove_theme_stylebox_override("normal")
				c.remove_theme_stylebox_override("focus")
			c.theme_type_variation = "InkField"
		elif n is CheckBox:
			c.theme_type_variation = "InkCheckBox"
		elif n is HSlider:
			c.theme_type_variation = "InkSlider"
	if n is UIMeter and (n as UIMeter).color == UIStyle.ACCENT:
		(n as UIMeter).color = METER
	for child in n.get_children():
		_ink(child)


func dismiss() -> void :
	if _closing:
		return
	_closing = true
	var t =  create_tween()
	t.tween_property(self, "modulate:a", 0.0, FADE).set_trans(Tween.TRANS_SINE)
	t.tween_callback( func() -> void :
		closed.emit()
		queue_free())


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_back()


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()


func _on_back() -> void :
	var last =  buttons.get_child(buttons.get_child_count() - 1) as Button if buttons.get_child_count() > 0 else null
	if last != null and not last.disabled:
		last.pressed.emit()
