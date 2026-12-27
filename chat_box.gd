class_name ChatBox
extends CanvasLayer

signal closed

const KEEP =  100
const SHOW_SECS =  12.0
const FADE_SECS =  1.0
const SHOW_LINES =  6
const MARGIN =  24.0
const PAD =  10.0
const GAP =  8.0
const WIDTH =  540.0
const FEED_H =  176.0
const EDIT_H =  40.0
const FONT =  19
const TOUCH_WIDTH =  640.0
const TOUCH_FEED_H =  214.0
const TOUCH_EDIT_H =  56.0
const TOUCH_FONT =  24
const TOUCH_TOP =  12.0
const TEXT_COLOR =  Color(0.95, 0.96, 0.97)
const BADGE_PX =  21
const TOUCH_BADGE_PX =  26

var chat: NetChat

var _lines: Array = []
var _block_rev =  -1
var _open =  false
var _touch =  false
var _blocker: Control
var _box: Control
var _bg: Panel
var _log: RichTextLabel
var _row: HBoxContainer
var _edit: LineEdit
var _shown =  []
var _dirty =  true
var _filter =  []
var _badge_px =  BADGE_PX
var _shift =  0.0


func _ready() -> void :
	layer = 105
	_touch = TouchInput.active
	if chat != null:
		chat.said.connect(_on_said)

	_blocker = Control.new()
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.visible = false
	_blocker.gui_input.connect(_on_blocker_input)
	add_child(_blocker)

	var width =  TOUCH_WIDTH if _touch else WIDTH
	var feed_h =  TOUCH_FEED_H if _touch else FEED_H
	var edit_h =  TOUCH_EDIT_H if _touch else EDIT_H
	var font_size =  TOUCH_FONT if _touch else FONT
	_badge_px = TOUCH_BADGE_PX if _touch else BADGE_PX
	var height =  PAD * 2.0 + feed_h + GAP + edit_h

	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _touch:
		_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_box.offset_left = - width * 0.5
		_box.offset_right = width * 0.5
		_box.offset_top = TOUCH_TOP
		_box.offset_bottom = TOUCH_TOP + height
	else:
		_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_box.offset_left = MARGIN - PAD
		_box.offset_right = MARGIN - PAD + width
		_box.offset_top = - MARGIN + PAD - height
		_box.offset_bottom = - MARGIN + PAD
	add_child(_box)

	_bg = Panel.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.04, 0.62)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	_bg.add_theme_stylebox_override("panel", sb)
	_bg.visible = false
	_box.add_child(_bg)

	var stack =  VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = PAD
	stack.offset_top = PAD
	stack.offset_right = - PAD
	stack.offset_bottom = - PAD
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", int(GAP))
	stack.alignment = BoxContainer.ALIGNMENT_END if _touch else BoxContainer.ALIGNMENT_BEGIN
	_box.add_child(stack)

	_log = RichTextLabel.new()
	_log.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_log.bbcode_enabled = true
	_log.scroll_active = false
	_log.scroll_following = true
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.vertical_alignment = VERTICAL_ALIGNMENT_TOP if _touch else VERTICAL_ALIGNMENT_BOTTOM
	_log.custom_minimum_size = Vector2(0, feed_h)
	_log.size_flags_vertical = Control.SIZE_FILL
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.focus_mode = Control.FOCUS_NONE
	_log.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_log.add_theme_font_override("normal_font", UIStyle.font(500))
	_log.add_theme_font_override("bold_font", UIStyle.font(700))
	_log.add_theme_font_size_override("normal_font_size", font_size)
	_log.add_theme_font_size_override("bold_font_size", font_size)
	_log.add_theme_constant_override("outline_size", 5)
	_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_log.add_theme_color_override("default_color", TEXT_COLOR)
	_log.add_theme_constant_override("line_separation", 3)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", int(GAP))
	_row.visible = false

	_edit = LineEdit.new()
	_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_edit.max_length = NetChat.MAX_CHARS
	_edit.custom_minimum_size = Vector2(0, edit_h)
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.context_menu_enabled = false
	_edit.add_theme_font_override("font", UIStyle.font(500))
	_edit.add_theme_font_size_override("font_size", font_size)
	var normal =  StyleBoxFlat.new()
	normal.bg_color = Color(0.02, 0.022, 0.028, 0.9)
	normal.border_color = Color(1, 1, 1, 0.12)
	normal.set_border_width_all(1)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	_edit.add_theme_stylebox_override("normal", normal)
	var focus =  normal.duplicate() as StyleBoxFlat
	focus.border_color = UIStyle.ACCENT
	focus.draw_center = false
	_edit.add_theme_stylebox_override("focus", focus)
	_edit.text_submitted.connect(_on_submit)
	_row.add_child(_edit)

	if _touch:
		var send =  UIStyle.menu_button("发送", "QuietButton")
		send.custom_minimum_size = Vector2(edit_h * 1.8, edit_h)
		send.add_theme_font_size_override("font_size", font_size)
		send.alignment = HORIZONTAL_ALIGNMENT_CENTER
		send.focus_mode = Control.FOCUS_NONE
		send.pressed.connect( func() -> void : _on_submit(_edit.text))
		_row.add_child(send)

	if _touch:
		stack.add_child(_row)
		stack.add_child(_log)
	else:
		stack.add_child(_log)
		stack.add_child(_row)


func is_open() -> bool:
	return _open


func open() -> void :
	if _open:
		return
	_open = true
	_blocker.visible = true
	_bg.visible = true
	_row.visible = true
	_log.scroll_active = true
	_log.mouse_filter = Control.MOUSE_FILTER_STOP
	_dirty = true
	_refresh()
	_edit.text = ""
	_edit.grab_focus()
	_edit.edit()


func close() -> void :
	if not _open:
		return
	_open = false
	_edit.unedit()
	_edit.release_focus()
	_edit.text = ""
	_blocker.visible = false
	_bg.visible = false
	_row.visible = false
	_log.scroll_active = false
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dirty = true
	_refresh()
	closed.emit()


func _on_submit(text: String) -> void :
	if chat != null and is_instance_valid(chat):
		chat.say(text)
	close()


func _on_said(peer: int, who: String, text: String, look: Dictionary) -> void :
	_lines.append({"peer": peer, "hid": NetChat.is_blocked(peer), "who": who, "text": text, "look": look, 
		"at": Time.get_ticks_msec()})
	if _lines.size() > KEEP:
		_lines.pop_front()
	_dirty = true


func _hidden(line: Dictionary) -> bool:
	return bool(line.get("hid", false))


func _on_blocker_input(event: InputEvent) -> void :
	var mb =  event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		close()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void :
	if not _open:
		return
	var k =  event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void :
	if _open:
		get_viewport().set_input_as_handled()


func _process(_dt: float) -> void :
	if not _touch:
		var shift =  BodyHud.reserve(get_viewport().get_visible_rect().size)
		if shift != _shift:
			_box.offset_left += shift - _shift
			_box.offset_right += shift - _shift
			_shift = shift
	_refresh()


func _refresh() -> void :
	var now =  Time.get_ticks_msec()
	if NetChat.block_rev != _block_rev:
		_block_rev = NetChat.block_rev
		for line in _lines:
			if line.has("peer"):
				line.hid = NetChat.is_blocked(int(line.peer))
		_dirty = true
	var rows =  []
	if _open:
		for i in _lines.size():
			if not _hidden(_lines[i]):
				rows.append([i, 20])
	else:
		var first =  maxi(0, _lines.size() - SHOW_LINES)
		for i in range(first, _lines.size()):
			if _hidden(_lines[i]):
				continue
			var age =  float(now - int(_lines[i].at)) / 1000.0
			var a =  clampf((SHOW_SECS - age) / FADE_SECS, 0.0, 1.0)
			if a > 0.0:
				rows.append([i, ceili(a * 20.0)])
	var filter =  [GameSettings.chat_filter, GameSettings.chat_filter_mode, GameSettings.chat_filter_other]
	if filter != _filter:
		_filter = filter
		_dirty = true
	if rows == _shown and not _dirty:
		return
	_shown = rows
	_dirty = false
	var parts =  PackedStringArray()
	for r in rows:
		var line: Dictionary = _lines[int(r[0])]
		var a =  float(r[1]) / 20.0
		if line.has("raw"):
			parts.append(str(line.raw))
			continue
		var look: Dictionary = line.get("look", {})
		parts.append("[outline_color=#%s]%s[b]%s[/b] %s[/outline_color]" % [
			Color(0, 0, 0, 0.8 * a).to_html(true), 
			NetProfile.badges_bbcode(int(look.get("bd", 0)), _badge_px, a), 
			NetProfile.name_bbcode(_escape(WordFilter.other(str(line.who))) + ":", int(look.get("nc", 0)), UIStyle.ACCENT, a), 
			NetProfile.text_bbcode(_escape(WordFilter.chat(str(line.text))), int(look.get("cc", 0)), int(look.get("fx", 0)), 
				TEXT_COLOR, UIStyle.ACCENT, a)])
	_log.text = "\n".join(parts)


func possess() -> void :
	if _open:
		close()
	_open = true
	_bg.visible = true
	_row.visible = true
	_edit.editable = false
	_edit.text = ""
	_log.scroll_active = true
	_dirty = true


func possessed_line(bbcode: String, edit: String) -> void :
	_lines.append({"raw": bbcode, "who": "", "text": "", "at": Time.get_ticks_msec()})
	if _lines.size() > KEEP:
		_lines.pop_front()
	_edit.text = edit
	_dirty = true


func possess_height(h: float) -> void :
	if _touch:
		_box.offset_bottom = TOUCH_TOP + h
	else:
		_box.offset_top = - MARGIN + PAD - h
	_log.custom_minimum_size.y = h - PAD * 2.0 - GAP - (TOUCH_EDIT_H if _touch else EDIT_H)


func possess_min() -> float:
	return PAD * 2.0 + GAP + (TOUCH_FEED_H + TOUCH_EDIT_H if _touch else FEED_H + EDIT_H)


static func _escape(s: String) -> String:
	return s.replace("[", "[lb]")
