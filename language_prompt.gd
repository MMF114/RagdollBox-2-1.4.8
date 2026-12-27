class_name LanguagePrompt
extends Control

signal picked(code: String)

const WIDTH =  760.0
const TITLE =  {"zh": "选择语言", "en": "Choose your language"}
const CONFIRM =  {"zh": "确认", "en": "Confirm"}

var _code =  "zh"
var _col: VBoxContainer
var _title: Label
var _confirm: Button


func _ready() -> void :
	theme = UIStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_code = Lang.guess()

	var shade =  ColorRect.new()
	shade.color = FirstRun.BG
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 18)
	_col.custom_minimum_size = Vector2(WIDTH, 0)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)

	_title = UIStyle.label("", 40, Color.WHITE, 700)
	_col.add_child(_title)
	_col.add_child(UIStyle.rule())
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_col.add_child(gap)

	var group =  ButtonGroup.new()
	var order =  [0, 1] if _code == "zh" else [1, 0]
	var first: Button
	for i in order:
		var b =  UIStyle.menu_button(Lang.NAMES[i])
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(WIDTH, 60)
		b.add_theme_font_size_override("font_size", 24)
		var code: String = Lang.CODES[i]
		b.button_pressed = code == _code
		b.toggled.connect( func(on: bool) -> void :
			if on:
				_code = code
				_relabel())
		_col.add_child(b)
		if first == null:
			first = b

	var foot =  Control.new()
	foot.custom_minimum_size = Vector2(0, 14)
	_col.add_child(foot)
	_col.add_child(UIStyle.rule())
	var row =  HBoxContainer.new()
	_col.add_child(row)
	_confirm = UIStyle.menu_button("", "PrimaryButton")
	_confirm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.custom_minimum_size = Vector2(300, 0)
	_confirm.pressed.connect(_pick)
	row.add_child(_confirm)
	_relabel()

	_col.modulate.a = 0.0
	var t =  _col.create_tween()
	t.tween_property(_col, "modulate:a", 1.0, 0.5).set_delay(0.15).set_trans(Tween.TRANS_SINE)
	first.grab_focus.call_deferred()


func _process(_dt: float) -> void :
	_col.size = _col.get_combined_minimum_size()
	_col.position = ((size - _col.size) * 0.5).round()


func _relabel() -> void :
	_title.text = str(TITLE[_code])
	_confirm.text = str(CONFIRM[_code])


func _pick() -> void :
	Lang.choose(_code)
	picked.emit(_code)
	var t =  create_tween()
	t.tween_property(_col, "modulate:a", 0.0, 0.22)
	t.tween_callback(queue_free)
