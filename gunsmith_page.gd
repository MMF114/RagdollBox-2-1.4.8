class_name GunsmithPage
extends MenuPage

const EDGE =  16
const TAB_HEIGHT =  46.0
const DIM =  Color(0.03, 0.035, 0.045, 0.8)

var _view: GunsmithView
var _indent: Control


func _build_gunsmith(title: String) -> void :
	_build_page(title)
	var dim =  ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	move_child(dim, 1)
	header_extra.custom_minimum_size.y = TAB_HEIGHT
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col =  body.get_parent().get_parent() as Control
	(col.get_parent() as MarginContainer).add_theme_constant_override("margin_left", EDGE)
	title_label.hide()
	_indent = Control.new()
	_indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_extra.get_parent().add_child(_indent)
	header_extra.get_parent().move_child(_indent, 0)
	for c in col.get_children():
		if c is ColorRect:
			(c as ColorRect).hide()
	var stage =  Control.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(stage)
	for n: Control in [col, header_extra.get_parent(), header_extra, body, stage, footer_left.get_parent(), footer_left]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = GunsmithView.new()
	add_child(_view)
	move_child(_view, dim.get_index() + 1)
	stage.item_rect_changed.connect( func() -> void :
		_view.side_top = UIStyle.MARGIN_TOP
		_view.corner = Vector2(size.x - UIStyle.MARGIN_X, UIStyle.MARGIN_TOP)
		_view.set_content(Rect2(stage.global_position - global_position, stage.size))
		_fit_header())
	resized.connect(_fit_header)
	slant_back()


func _fit_header() -> void :
	(header_extra.get_parent() as HBoxContainer).add_theme_constant_override("separation", 0)
	_indent.custom_minimum_size.x = maxf(0.0, _view.stage_left() - EDGE)
