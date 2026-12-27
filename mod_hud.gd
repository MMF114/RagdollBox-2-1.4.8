class_name ModHud
extends CanvasLayer

const FADE =  0.4
const MAX_LABELS =  64
const MAX_ERRORS =  6
const ERROR_TIME =  10.0

var _held_keys =  {}
var _message: Label
var _message_t =  0.0
var _errors: Label
var _errors_t =  0.0
var _error_lines =  PackedStringArray()
var _labels: VBoxContainer
var _rows =  {}
var console: ModConsole


func _ready() -> void :
	layer = 91
	_message = Label.new()
	_message.name = "Message"
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.position.y = 120.0
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.add_theme_font_override("font", UIStyle.font(700))
	_message.add_theme_font_size_override("font_size", 30)
	_message.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_message.add_theme_constant_override("outline_size", 8)
	_message.visible = false
	add_child(_message)
	_labels = VBoxContainer.new()
	_labels.name = "Labels"
	_labels.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_labels.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_labels.offset_left = -24.0
	_labels.offset_right = -24.0
	_labels.offset_top = 220.0 if TouchInput.active else 96.0
	_labels.alignment = BoxContainer.ALIGNMENT_BEGIN
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_labels)


func message(text: String, seconds: float) -> void :
	_message.text = text
	_message_t = seconds
	_message.visible = text != ""
	_message.modulate.a = 1.0


func label(key: String, text: String) -> void :
	var row: Label = _rows.get(key)
	if text == "":
		if row != null:
			row.queue_free()
			_rows.erase(key)
		return
	if row == null:
		if _rows.size() >= MAX_LABELS:
			return
		row = Label.new()
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_font_override("font", UIStyle.font(600))
		row.add_theme_font_size_override("font_size", 20)
		row.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		row.add_theme_constant_override("outline_size", 6)
		_labels.add_child(row)
		_rows[key] = row
	row.text = text


func error(text: String) -> void :
	if _errors == null:
		_errors = Label.new()
		_errors.name = "Errors"
		_errors.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_errors.position = Vector2(24.0, 140.0)
		_errors.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_errors.add_theme_font_override("font", UIStyle.font(600))
		_errors.add_theme_font_size_override("font_size", 16)
		_errors.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
		_errors.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		_errors.add_theme_constant_override("outline_size", 5)
		add_child(_errors)
	_error_lines.append(text.left(160))
	if _error_lines.size() > MAX_ERRORS:
		_error_lines = _error_lines.slice(_error_lines.size() - MAX_ERRORS)
	_errors.text = "\n".join(_error_lines)
	_errors.visible = true
	_errors_t = ERROR_TIME


func message_text() -> String:
	return _message.text if _message.visible else ""


func label_text(key: String) -> String:
	var row: Label = _rows.get(key)
	return row.text if row != null else ""


func _process(dt: float) -> void :
	ModWorld.tick_looks(dt)
	ModLooks.tick(dt)
	ModGui.tick(dt)
	if _errors_t > 0.0:
		_errors_t -= dt
		if _errors_t <= 0.0:
			_errors.visible = false
			_error_lines.clear()
	if _message_t <= 0.0:
		return
	_message_t -= dt
	_message.modulate.a = clampf(_message_t / FADE, 0.0, 1.0)
	if _message_t <= 0.0:
		_message.visible = false


func _physics_process(dt: float) -> void :
	ModScripts.tick(dt)


func _input(event: InputEvent) -> void :
	var mb =  event as InputEventMouseButton
	if mb != null:
		var p: Variant = ModScripts.world.get("player") if ModScripts.live() else null
		if not TouchInput.active and p is Player and (p as Player).has_focus() and not ModUI.modal_open():
			_route(event, mb.pressed)
		return
	var k =  event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		if console != null and console.visible:
			console.toggle(false)
			get_viewport().set_input_as_handled()
		elif ModGui.close_top() or ModUI.close_top():
			get_viewport().set_input_as_handled()
	elif k.keycode == KEY_QUOTELEFT and Mods.dev and ModScripts.authority():
		toggle_console()
		get_viewport().set_input_as_handled()


func toggle_console() -> void :
	if Match.fps():
		return
	if console == null:
		console = ModConsole.new()
		console.name = "Console"
		add_child(console)
	console.toggle( not console.visible)


func _shortcut_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if k == null or k.echo:
		return
	_route(event, k.pressed)


func _route(event: InputEvent, down: bool) -> void :
	var code =  Keys.code_of(event)
	var p: Variant = ModScripts.world.get("player") if ModScripts.live() else null
	var i =  -1
	if down:
		i = ModScripts.event_claim(event, p as Node) if p is Player else -1
		if i < 0 and event is InputEventKey:
			i = ModScripts.key_index(code)
		_held_keys[code] = i
	else:
		i = int(_held_keys.get(code, -1))
		_held_keys.erase(code)
	if i < 0:
		return
	var claimed =  str((ModScripts.shown_keys()[i] as Dictionary).key).begins_with("@") if i < ModScripts.shown_keys().size() else false
	if claimed or ModScripts.replaces(i):
		get_viewport().set_input_as_handled()
	if p is Player:
		ModScripts.press(i, p as Player, down)
