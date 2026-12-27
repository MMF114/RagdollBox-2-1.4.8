class_name AcNotice
extends CanvasLayer

const SHOW_TIME =  6.0
const FADE =  0.4

var _label: Label
var _t =  -1.0


func _ready() -> void :
	layer = 104
	process_mode = Node.PROCESS_MODE_ALWAYS
	var top =  MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_top", 120)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_label = UIStyle.label("", 30, Color(0.95, 0.3, 0.22), 800)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 8)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.modulate.a = 0.0
	top.add_child(_label)


func show_text(text: String) -> void :
	_label.text = Lang.t(text)
	_t = 0.0


func _process(dt: float) -> void :
	if _t < 0.0:
		return
	_t += dt
	var a =  minf(_t / FADE, 1.0) * clampf((SHOW_TIME - _t) / FADE, 0.0, 1.0)
	_label.modulate.a = a
	if _t >= SHOW_TIME:
		_t = -1.0
		_label.modulate.a = 0.0
