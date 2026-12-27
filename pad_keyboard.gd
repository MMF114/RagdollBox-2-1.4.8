class_name PadKeyboard
extends CanvasLayer

const ROWS =  ["1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm,._"]
const KEY =  Vector2(70.0, 54.0)
const GAP =  6

var _panel: PanelContainer
var _keys: Array[Button] = []
var _shift =  false
var _field: Control


func _ready() -> void :
	layer = 126
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func is_open() -> bool:
	return visible


static func wanted(f: Control) -> bool:
	return (f is LineEdit and (f as LineEdit).editable) or (f is TextEdit and (f as TextEdit).editable)


func open_for_focus() -> void :
	if not Gamepad.active or OS.has_feature("mobile"):
		return
	var f =  get_viewport().gui_get_focus_owner()
	if f == null:
		return
	if not wanted(f) or not f.is_visible_in_tree():
		return
	_field = f
	if f is LineEdit and not (f as LineEdit).is_editing():
		(f as LineEdit).edit()
	if _panel == null:
		_build()
	visible = true


func close() -> void :
	visible = false
	_field = null


func _alive() -> bool:
	return _field != null and is_instance_valid(_field) and _field.is_visible_in_tree()


func _process(_dt: float) -> void :
	if visible and ( not _alive() or not Gamepad.active):
		close()


func _build() -> void :
	var root =  Control.new()
	root.theme = UIStyle.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.04, 0.05, 0.98)
	sb.border_color = UIStyle.BOX_EDGE
	sb.set_border_width_all(UIStyle.BOX_LINE)
	sb.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_top = -24.0
	_panel.offset_bottom = -24.0
	root.add_child(_panel)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", GAP)
	_panel.add_child(col)
	for r: String in ROWS:
		var line =  _line(col)
		for i in r.length():
			var ch =  r.substr(i, 1)
			var b =  _key(line, ch, KEY.x)
			b.set_meta("ch", ch)
			b.pressed.connect( func() -> void : put(b.text))
			_keys.append(b)
	var last =  _line(col)
	_key(last, "Shift", KEY.x * 1.6).pressed.connect(_toggle_shift)
	_key(last, "空格", KEY.x * 3.6).pressed.connect( func() -> void : put(" "))
	_key(last, "←", KEY.x).pressed.connect( func() -> void : _tap(KEY_LEFT))
	_key(last, "→", KEY.x).pressed.connect( func() -> void : _tap(KEY_RIGHT))
	_key(last, "退格", KEY.x * 1.6).pressed.connect(erase)
	_key(last, "确定", KEY.x * 1.6).pressed.connect(submit)


func _line(col: VBoxContainer) -> HBoxContainer:
	var h =  HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", GAP)
	col.add_child(h)
	return h


func _key(line: HBoxContainer, text: String, w: float) -> Button:
	var b =  Button.new()
	b.text = text
	b.theme_type_variation = "InkRowButton"
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(w, KEY.y)
	line.add_child(b)
	return b


func _toggle_shift() -> void :
	_shift = not _shift
	for b in _keys:
		var ch =  str(b.get_meta("ch"))
		b.text = ch.to_upper() if _shift else ch


func put(text: String) -> void :
	if not _alive():
		return
	var letter =  text.unicode_at(0)
	get_tree().root.push_input(PadEvent.key(KEY_NONE, true, letter), true)


func erase() -> void :
	_tap(KEY_BACKSPACE)


func submit() -> void :
	var f =  _field
	if f is LineEdit:
		_tap(KEY_ENTER)
	close()


func _tap(code: Key) -> void :
	if not _alive():
		return
	get_tree().root.push_input(PadEvent.key(code, true), true)
	get_tree().root.push_input(PadEvent.key(code, false), true)
