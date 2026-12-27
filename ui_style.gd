






class_name UIStyle
extends RefCounted

const ACCENT =  Color(0.93, 0.66, 0.26)
const TEXT =  Color(0.86, 0.88, 0.91)
const TEXT_DIM =  Color(0.6, 0.63, 0.68)
const PANEL =  Color(0.075, 0.085, 0.1, 0.94)

const BOX_FILL =  Color(0.07, 0.075, 0.09, 0.92)
const BOX_FILL_HOVER =  Color(0.11, 0.115, 0.135, 0.95)
const BOX_EDGE =  Color(0.2, 0.21, 0.24)
const BOX_OFF =  Color(0.06, 0.065, 0.075, 0.6)
const BOX_EDGE_OFF =  Color(0.13, 0.14, 0.16, 0.8)
const BOX_ON =  Color(0.17, 0.18, 0.21, 0.96)
const BOX_ON_HOVER =  Color(0.21, 0.22, 0.25, 0.97)
const BOX_DOWN =  Color(0.11, 0.115, 0.13, 0.98)
const BOX_LINE =  3
const PANEL_FILL =  Color(0.02, 0.022, 0.026, 0.9)
const PANEL_EDGE =  Color(0.15, 0.16, 0.18)
const OPTION_TEXT =  Color(0.72, 0.75, 0.8)
const PLAIN_FILL =  Color(0.0, 0.0, 0.0, 0.82)
const PLAIN_ON =  Color(0.12, 0.12, 0.12, 0.92)
const PLAIN_EDGE =  Color(1.0, 1.0, 1.0, 0.2)
const PLAIN_HOT =  Color(1.0, 1.0, 1.0, 0.6)
const ROW_TEXT =  Color(0.95, 0.96, 0.98)

const FONT_DIR =  "res://resources/fonts/"
const FONT_BODY =  FONT_DIR + "NotoSansSC-Regular.otf"
const FONT_BOLD =  FONT_DIR + "NotoSansSC-Bold.otf"
const FONT_DISPLAY =  FONT_DIR + "SmileySans-Oblique.otf"
const DISPLAY_NAME =  "Smiley Sans"
const FONT_NAMES =  [
	"Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", 
	"Source Han Sans SC", "WenQuanYi Micro Hei", "sans-serif", 
]



const MARGIN_X =  96
const MARGIN_TOP =  64
const MARGIN_BOTTOM =  56


const NAV_BOTTOM =  120
const NAV_WIDTH =  480
const RULE =  Color(1, 1, 1, 0.1)

const FX_HOVER_SCALE =  1.02
const FX_PRESS_SCALE =  0.97
const FX_IN =  0.12
const FX_OUT =  0.16
const FX_SHEEN_TIME =  0.42
const FX_SHEEN_WIDTH =  0.28
const FX_SHEEN_ALPHA =  0.1
const FX_FLASH =  Color(1.25, 1.25, 1.25)
const TEX_W =  64
const TEX_H =  48
const GRAIN =  0.012

static var _theme: Theme
static var _fonts =  {}
static var _display: Font
static var _system: SystemFont
static var _hooked =  false
static var _box_tex =  {}
static var _ticks =  {}
static var _ink_ticks =  {}


static func _fallback() -> SystemFont:
	if _system == null:
		_system = SystemFont.new()
		_system.font_names = PackedStringArray(FONT_NAMES)
		_system.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _system


static func _file(path: String, fallback: Font) -> Font:
	var f =  load(path) as FontFile
	if f == null:
		return fallback
	f = f.duplicate() as FontFile
	f.fallbacks = [fallback] as Array[Font]
	return f



static func font(weight: int = 400) -> Font:
	var bold =  weight >= 600
	if _fonts.has(bold):
		return _fonts[bold]
	var f =  _file(FONT_BOLD if bold else FONT_BODY, _fallback())
	_fonts[bold] = f
	return f



static func display() -> Font:
	if _display == null:
		_display = _file(FONT_DISPLAY, font(700))
	return _display


static func display_marker() -> SystemFont:
	var f =  SystemFont.new()
	f.font_names = PackedStringArray([DISPLAY_NAME, "sans-serif"])
	f.font_italic = true
	f.font_weight = 700
	return f



static func title(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l =  Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", display())
	return l





static func refont(root: Node) -> void :
	var c =  root as Control
	if c != null and c.has_theme_font_override("font"):
		var f =  c.get_theme_font("font")
		if f is SystemFont:
			if c.name in ["Game", "Gen", "Paused"] or (f as SystemFont).font_names.has(DISPLAY_NAME):
				c.add_theme_font_override("font", display())
			else:
				c.add_theme_font_override("font", font((f as SystemFont).font_weight))
	for child in root.get_children():
		refont(child)


static func theme() -> Theme:
	_hook_buttons()
	if _theme != null:
		return _theme
	var t =  Theme.new()
	t.default_font = font(400)
	t.default_font_size = 20

	t.set_color("font_color", "Label", TEXT)

	for state in [
			["normal", _gb_box(BOX_FILL, BOX_EDGE)], 
			["hover", _gb_box(BOX_FILL_HOVER, ACCENT)], 
			["pressed", _gb_box(BOX_DOWN, ACCENT)], 
			["hover_pressed", _gb_box(BOX_ON, ACCENT)], 
			["focus", _gb_outline(ACCENT)], 
			["disabled", _gb_box(BOX_OFF, BOX_EDGE_OFF)]]:
		t.set_stylebox(state[0], "Button", state[1])
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(TEXT_DIM, 0.45))
	t.set_font_size("font_size", "Button", 24)
	t.set_font("font", "Button", font(700))

	t.set_type_variation("PrimaryButton", "Button")
	for state in [
			["normal", _gb_box(BOX_ON, ACCENT)], 
			["hover", _gb_box(BOX_ON_HOVER, Color(1.0, 0.8, 0.45))], 
			["pressed", _gb_box(BOX_DOWN, ACCENT)], 
			["hover_pressed", _gb_box(BOX_DOWN, Color(1.0, 0.8, 0.45))], 
			["focus", _gb_outline(Color(1, 0.88, 0.62))], 
			["disabled", _gb_box(BOX_OFF, BOX_EDGE_OFF)]]:
		t.set_stylebox(state[0], "PrimaryButton", state[1])
	t.set_font_size("font_size", "PrimaryButton", 34)
	t.set_font("font", "PrimaryButton", font(700))
	t.set_color("font_color", "PrimaryButton", Color.WHITE)

	t.set_type_variation("QuietButton", "Button")
	for state in [
			["normal", _gb_box(Color(BOX_FILL, 0.78), BOX_EDGE)], 
			["hover", _gb_box(BOX_FILL_HOVER, ACCENT)], 
			["pressed", _gb_box(BOX_DOWN, ACCENT)], 
			["hover_pressed", _gb_box(BOX_ON, ACCENT)], 
			["focus", _gb_outline(ACCENT)], 
			["disabled", _gb_box(BOX_OFF, BOX_EDGE_OFF)]]:
		t.set_stylebox(state[0], "QuietButton", state[1])
	t.set_font_size("font_size", "QuietButton", 20)
	t.set_color("font_color", "QuietButton", TEXT)

	t.set_type_variation("TabButton", "Button")
	for state in [
			["normal", _gb_box(BOX_FILL, BOX_EDGE, 22)], 
			["hover", _gb_box(BOX_FILL_HOVER, ACCENT, 22)], 
			["disabled", _gb_box(BOX_OFF, BOX_EDGE_OFF, 22)], 
			["pressed", _gb_box(BOX_ON, ACCENT, 22)], 
			["hover_pressed", _gb_box(BOX_ON_HOVER, ACCENT, 22)], 
			["focus", _gb_outline(ACCENT)]]:
		t.set_stylebox(state[0], "TabButton", state[1])
	t.set_color("font_color", "TabButton", TEXT_DIM)
	t.set_font_size("font_size", "TabButton", 22)

	t.set_type_variation("InkTile", "Button")
	for state in [
			["normal", _gb_box(Color(0.0, 0.0, 0.0, 0.82), Color(1.0, 1.0, 1.0, 0.22), 4.0)], 
			["hover", _gb_box(Color(0.0, 0.0, 0.0, 0.88), Color(1.0, 1.0, 1.0, 0.7), 4.0)], 
			["disabled", _gb_box(BOX_OFF, BOX_EDGE_OFF, 4.0)], 
			["pressed", _gb_box(Color(0.0, 0.0, 0.0, 0.88), Color.WHITE, 4.0)], 
			["hover_pressed", _gb_box(Color(0.0, 0.0, 0.0, 0.92), Color.WHITE, 4.0)], 
			["focus", _gb_outline(Color(1.0, 1.0, 1.0, 0.7))]]:
		t.set_stylebox(state[0], "InkTile", state[1])

	t.set_type_variation("InkChip", "Button")
	for state in [["normal", Color(0.0, 0.0, 0.0, 0.0)], ["hover", Color(0.0, 0.0, 0.0, 0.6)], ["disabled", Color(0.0, 0.0, 0.0, 0.0)], 
			["pressed", Color.WHITE], ["hover_pressed", Color.WHITE]]:
		var chip =  StyleBoxFlat.new()
		chip.bg_color = state[1]
		chip.content_margin_left = 34.0
		chip.content_margin_right = 12.0
		chip.content_margin_top = 4.0
		chip.content_margin_bottom = 4.0
		t.set_stylebox(state[0], "InkChip", chip)
	t.set_stylebox("focus", "InkChip", _gb_outline(Color(1.0, 1.0, 1.0, 0.7)))
	t.set_font("font", "InkChip", font(500))
	t.set_font_size("font_size", "InkChip", 15)
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(c, "InkChip", Color.WHITE)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(c, "InkChip", Color.BLACK)
	t.set_color("font_disabled_color", "InkChip", Color(1.0, 1.0, 1.0, 0.4))
	t.set_constant("outline_size", "InkChip", 4)
	t.set_color("font_outline_color", "InkChip", Color(0.0, 0.0, 0.0, 0.55))

	t.set_type_variation("CardButton", "Button")
	var card_focus =  _gb_outline(Color(1, 1, 1, 0.5))
	card_focus.set_border_width_all(1)
	for state in [
			["normal", _gb_card(Color(0.04, 0.045, 0.055, 0.88), BOX_EDGE)], 
			["hover", _gb_card(Color(0.07, 0.075, 0.09, 0.92), Color(0.34, 0.36, 0.4))], 
			["disabled", _gb_card(Color(0.04, 0.045, 0.055, 0.6), BOX_EDGE_OFF)], 
			["pressed", _gb_card(Color(0.06, 0.065, 0.08, 0.94), ACCENT)], 
			["hover_pressed", _gb_card(Color(0.08, 0.085, 0.1, 0.95), ACCENT)], 
			["focus", card_focus]]:
		t.set_stylebox(state[0], "CardButton", state[1])

	for state in [["checked", true, false], ["unchecked", false, false], 
			["checked_disabled", true, true], ["unchecked_disabled", false, true]]:
		t.set_icon(state[0], "CheckBox", _switch(state[1], state[2]))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	var check_focus =  _gb_outline(ACCENT)
	check_focus.set_border_width_all(2)
	check_focus.expand_margin_left = 3
	check_focus.expand_margin_right = 3
	check_focus.expand_margin_top = 3
	check_focus.expand_margin_bottom = 3
	t.set_stylebox("focus", "CheckBox", check_focus)


	t.set_type_variation("SettingsRow", "PanelContainer")
	t.set_stylebox("panel", "SettingsRow", _row(Color(0, 0, 0, 0), 0))
	t.set_type_variation("SettingsRowActive", "PanelContainer")
	t.set_stylebox("panel", "SettingsRowActive", _row(Color(1, 1, 1, 0.05), 3))

	t.set_type_variation("SettingsLine", "PanelContainer")
	t.set_stylebox("panel", "SettingsLine", _line(Color(0, 0, 0, 0), 0))
	t.set_type_variation("SettingsLineActive", "PanelContainer")
	t.set_stylebox("panel", "SettingsLineActive", _line(Color(1, 1, 1, 0.05), 3))

	t.set_type_variation("ChoiceOption", "Button")
	for state in [
			["normal", _padded(_textured(BOX_FILL, BOX_EDGE), 14.0, 6.0)], 
			["hover", _padded(_textured(BOX_FILL_HOVER, ACCENT), 14.0, 6.0)], 
			["pressed", _padded(_textured(BOX_ON, ACCENT), 14.0, 6.0)], 
			["hover_pressed", _padded(_textured(BOX_ON, ACCENT), 14.0, 6.0)], 
			["disabled", _padded(_textured(BOX_OFF, BOX_EDGE_OFF), 14.0, 6.0)], 
			["focus", _gb_outline(ACCENT)]]:
		t.set_stylebox(state[0], "ChoiceOption", state[1])
	t.set_color("font_color", "ChoiceOption", OPTION_TEXT)
	t.set_color("font_disabled_color", "ChoiceOption", OPTION_TEXT)
	t.set_font_size("font_size", "ChoiceOption", 17)
	t.set_font("font", "ChoiceOption", font(400))

	t.set_type_variation("ChoiceTab", "Button")
	for state in [
			["normal", _blank(18.0, 10.0)], 
			["hover", _gb_box(BOX_FILL_HOVER, ACCENT)], 
			["pressed", _gb_box(BOX_ON, ACCENT)], 
			["hover_pressed", _gb_box(BOX_ON_HOVER, ACCENT)], 
			["disabled", _blank(18.0, 10.0)], 
			["focus", _gb_outline(ACCENT)]]:
		t.set_stylebox(state[0], "ChoiceTab", state[1])
	t.set_color("font_color", "ChoiceTab", TEXT_DIM)
	t.set_font_size("font_size", "ChoiceTab", 22)

	t.set_type_variation("RowButton", "Button")
	for state in [
			["normal", _padded(_textured(BOX_FILL, BOX_EDGE), 16.0, 6.0)], 
			["hover", _padded(_textured(BOX_FILL_HOVER, ACCENT), 16.0, 6.0)], 
			["pressed", _padded(_textured(BOX_DOWN, ACCENT), 16.0, 6.0)], 
			["hover_pressed", _padded(_textured(BOX_ON, ACCENT), 16.0, 6.0)], 
			["focus", _gb_outline(ACCENT)], 
			["disabled", _padded(_textured(BOX_OFF, BOX_EDGE_OFF), 16.0, 6.0)]]:
		t.set_stylebox(state[0], "RowButton", state[1])
	t.set_font_size("font_size", "RowButton", 17)

	t.set_type_variation("RowGhost", "Button")
	for state in [
			["normal", _blank(16.0, 6.0)], 
			["hover", _padded(_textured(BOX_FILL_HOVER, ACCENT), 16.0, 6.0)], 
			["pressed", _padded(_textured(BOX_DOWN, ACCENT), 16.0, 6.0)], 
			["hover_pressed", _padded(_textured(BOX_ON, ACCENT), 16.0, 6.0)], 
			["focus", _gb_outline(ACCENT)], 
			["disabled", _blank(16.0, 6.0)]]:
		t.set_stylebox(state[0], "RowGhost", state[1])
	t.set_font_size("font_size", "RowGhost", 17)
	t.set_color("font_color", "RowGhost", TEXT_DIM)

	var ink_off =  Color(1.0, 1.0, 1.0, 0.22)
	var ink_hot =  Color(1.0, 1.0, 1.0, 0.7)
	var ink_fill =  Color(0.0, 0.0, 0.0, 0.82)
	var ink_on =  Color(0.0, 0.0, 0.0, 0.9)
	t.set_type_variation("InkOption", "Button")
	for state in [
			["normal", _padded(_textured(ink_fill, ink_off), 14.0, 6.0)], 
			["hover", _padded(_textured(ink_fill, ink_hot), 14.0, 6.0)], 
			["pressed", _padded(_textured(ink_on, Color.WHITE), 14.0, 6.0)], 
			["hover_pressed", _padded(_textured(ink_on, Color.WHITE), 14.0, 6.0)], 
			["disabled", _padded(_textured(BOX_OFF, BOX_EDGE_OFF), 14.0, 6.0)], 
			["focus", _gb_outline(ink_hot)]]:
		t.set_stylebox(state[0], "InkOption", state[1])
	t.set_font_size("font_size", "InkOption", 17)
	t.set_font("font", "InkOption", font(400))
	for kind in ["InkRowButton", "InkRowGhost"]:
		t.set_type_variation(kind, "Button")
		var ghost: bool = kind == "InkRowGhost"
		for state in [
				["normal", _blank(16.0, 6.0) if ghost else _padded(_textured(ink_fill, ink_off), 16.0, 6.0)], 
				["hover", _padded(_textured(ink_fill, ink_hot), 16.0, 6.0)], 
				["pressed", _padded(_textured(ink_on, Color.WHITE), 16.0, 6.0)], 
				["hover_pressed", _padded(_textured(ink_on, Color.WHITE), 16.0, 6.0)], 
				["focus", _gb_outline(ink_hot)], 
				["disabled", _blank(16.0, 6.0) if ghost else _padded(_textured(BOX_OFF, BOX_EDGE_OFF), 16.0, 6.0)]]:
			t.set_stylebox(state[0], kind, state[1])
		t.set_font_size("font_size", kind, 17)
	for kind in ["InkOption", "InkRowButton", "InkRowGhost"]:
		t.set_color("font_color", kind, TEXT_DIM if kind == "InkRowGhost" else OPTION_TEXT)
		t.set_color("font_disabled_color", kind, OPTION_TEXT)
		for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(c, kind, Color.WHITE)
	t.set_type_variation("InkLineActive", "PanelContainer")
	var ink_line =  _line(Color(1, 1, 1, 0.05), 3)
	ink_line.border_color = Color.WHITE
	t.set_stylebox("panel", "InkLineActive", ink_line)
	t.set_type_variation("InkSlider", "HSlider")
	t.set_stylebox("slider", "InkSlider", _slider_box(_slider_well()))
	t.set_stylebox("grabber_area", "InkSlider", _slider_box(_slider_fill(Color(0.86, 0.86, 0.86))))
	t.set_stylebox("grabber_area_highlight", "InkSlider", _slider_box(_slider_fill(Color.WHITE)))
	t.set_icon("grabber", "InkSlider", _grabber(Color(0.86, 0.86, 0.86), Color(0.0, 0.0, 0.0, 0.92)))
	t.set_icon("grabber_highlight", "InkSlider", _grabber(Color.WHITE, Color(0.12, 0.12, 0.12, 0.95)))
	t.set_icon("grabber_disabled", "InkSlider", _grabber(BOX_EDGE_OFF, BOX_OFF))
	t.set_type_variation("InkField", "LineEdit")
	t.set_stylebox("normal", "InkField", _padded(_textured(ink_fill, ink_off), 14.0, 8.0))
	t.set_stylebox("focus", "InkField", _padded(_textured(ink_on, Color.WHITE), 14.0, 8.0))
	t.set_stylebox("read_only", "InkField", _padded(_textured(Color(ink_fill, 0.5), Color(ink_off, 0.1)), 14.0, 8.0))
	t.set_color("font_color", "InkField", Color.WHITE)
	t.set_color("font_placeholder_color", "InkField", Color(1.0, 1.0, 1.0, 0.38))
	t.set_color("caret_color", "InkField", Color.WHITE)
	t.set_color("selection_color", "InkField", Color(1.0, 1.0, 1.0, 0.3))
	t.set_color("clear_button_color", "InkField", Color(1.0, 1.0, 1.0, 0.6))
	t.set_color("clear_button_color_pressed", "InkField", Color.WHITE)
	t.set_type_variation("InkCheckBox", "CheckBox")
	for state in [["checked", true, false], ["unchecked", false, false], 
			["checked_disabled", true, true], ["unchecked_disabled", false, true]]:
		t.set_icon(state[0], "InkCheckBox", ink_switch(state[1], state[2]))
	var ink_check_focus =  _gb_outline(ink_hot)
	ink_check_focus.set_border_width_all(2)
	ink_check_focus.expand_margin_left = 3
	ink_check_focus.expand_margin_right = 3
	ink_check_focus.expand_margin_top = 3
	ink_check_focus.expand_margin_bottom = 3
	t.set_stylebox("focus", "InkCheckBox", ink_check_focus)
	t.set_type_variation("InkKey", "Button")
	for state in [
			["normal", Color(0.0, 0.0, 0.0, 0.84), Color(1.0, 1.0, 1.0, 0.34)], 
			["hover", Color(0.13, 0.13, 0.13, 0.92), Color.WHITE], 
			["pressed", Color(0.95, 0.95, 0.95), Color.WHITE], 
			["hover_pressed", Color.WHITE, Color.WHITE], 
			["disabled", Color(0.0, 0.0, 0.0, 0.5), Color(1.0, 1.0, 1.0, 0.12)]]:
		t.set_stylebox(state[0], "InkKey", _padded(_key_box(state[1], state[2]), 16.0, 4.0))
	t.set_stylebox("focus", "InkKey", StyleBoxEmpty.new())
	t.set_font("font", "InkKey", display())
	t.set_font_size("font_size", "InkKey", 22)
	t.set_constant("icon_max_width", "InkKey", 26)
	t.set_constant("h_separation", "InkKey", 12)
	for c in ["font_color", "font_hover_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_focus_color"]:
		t.set_color(c, "InkKey", Color.WHITE)
	for c in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		t.set_color(c, "InkKey", Color.BLACK)
	t.set_color("font_disabled_color", "InkKey", Color(1.0, 1.0, 1.0, 0.32))
	t.set_color("icon_disabled_color", "InkKey", Color(1.0, 1.0, 1.0, 0.32))
	var plain_focus =  StyleBoxFlat.new()
	plain_focus.draw_center = false
	plain_focus.border_color = Color(1.0, 1.0, 1.0, 0.7)
	plain_focus.set_border_width_all(2)
	var plain_pad =  {"PlainKey": Vector2(16.0, 4.0), "PlainTile": Vector2(4.0, 10.0), 
		"PlainRow": Vector2(16.0, 6.0), "PlainOption": Vector2(14.0, 6.0)}
	for kind in plain_pad:
		var pad: Vector2 = plain_pad[kind]
		t.set_type_variation(kind, "Button")
		for state in [
				["normal", PLAIN_FILL, PLAIN_EDGE], 
				["hover", PLAIN_FILL, PLAIN_HOT], 
				["pressed", PLAIN_ON, Color.WHITE], 
				["hover_pressed", PLAIN_ON, Color.WHITE], 
				["disabled", Color(0.0, 0.0, 0.0, 0.5), Color(1.0, 1.0, 1.0, 0.08)]]:
			t.set_stylebox(state[0], kind, plain_box(state[1], state[2], pad.x, pad.y))
		t.set_stylebox("focus", kind, plain_focus)
		t.set_font("font", kind, font(700 if kind == "PlainKey" else 400))
		t.set_font_size("font_size", kind, 20 if kind == "PlainKey" else 17)
		t.set_color("font_color", kind, TEXT if kind == "PlainKey" else OPTION_TEXT)
		for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(c, kind, Color.WHITE)
		t.set_color("font_disabled_color", kind, Color(1.0, 1.0, 1.0, 0.32))
	t.set_type_variation("PlainField", "LineEdit")
	t.set_stylebox("normal", "PlainField", plain_box(PLAIN_FILL, PLAIN_EDGE, 14.0, 8.0))
	t.set_stylebox("focus", "PlainField", plain_box(PLAIN_FILL, Color.WHITE, 14.0, 8.0))
	t.set_stylebox("read_only", "PlainField", plain_box(Color(0.0, 0.0, 0.0, 0.4), Color(1.0, 1.0, 1.0, 0.06), 14.0, 8.0))
	t.set_color("font_color", "PlainField", Color.WHITE)
	t.set_color("font_placeholder_color", "PlainField", Color(1.0, 1.0, 1.0, 0.38))
	t.set_color("caret_color", "PlainField", Color.WHITE)
	t.set_color("selection_color", "PlainField", Color(1.0, 1.0, 1.0, 0.3))
	t.set_color("clear_button_color", "PlainField", Color(1.0, 1.0, 1.0, 0.6))
	t.set_color("clear_button_color_pressed", "PlainField", Color.WHITE)
	t.set_type_variation("PlainDrop", "OptionButton")
	for state in [
			["normal", PLAIN_FILL, PLAIN_EDGE], 
			["hover", PLAIN_FILL, PLAIN_HOT], 
			["pressed", PLAIN_ON, Color.WHITE], 
			["hover_pressed", PLAIN_ON, Color.WHITE], 
			["disabled", Color(0.0, 0.0, 0.0, 0.5), Color(1.0, 1.0, 1.0, 0.08)]]:
		t.set_stylebox(state[0], "PlainDrop", plain_box(state[1], state[2], 14.0, 6.0))
	t.set_stylebox("focus", "PlainDrop", plain_focus)
	t.set_font("font", "PlainDrop", font(400))
	t.set_font_size("font_size", "PlainDrop", 18)
	t.set_icon("arrow", "PlainDrop", drop_mark(false))
	t.set_constant("arrow_margin", "PlainDrop", 14)
	t.set_constant("modulate_arrow", "PlainDrop", 1)
	t.set_color("font_color", "PlainDrop", ROW_TEXT)
	for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "PlainDrop", Color.WHITE)
	t.set_color("font_disabled_color", "PlainDrop", Color(1.0, 1.0, 1.0, 0.32))
	t.set_type_variation("PlainPopup", "PopupMenu")
	t.set_stylebox("panel", "PlainPopup", plain_box(Color(0.02, 0.02, 0.025, 0.98), PLAIN_HOT, 4.0, 4.0))
	var drop_hot =  StyleBoxFlat.new()
	drop_hot.bg_color = Color(1.0, 1.0, 1.0, 0.13)
	t.set_stylebox("hover", "PlainPopup", drop_hot)
	t.set_font("font", "PlainPopup", font(400))
	t.set_font_size("font_size", "PlainPopup", 18)
	t.set_color("font_color", "PlainPopup", OPTION_TEXT)
	t.set_color("font_hover_color", "PlainPopup", Color.WHITE)
	t.set_color("font_disabled_color", "PlainPopup", Color(1.0, 1.0, 1.0, 0.32))
	t.set_constant("v_separation", "PlainPopup", 10)
	t.set_constant("h_separation", "PlainPopup", 10)
	t.set_constant("item_start_padding", "PlainPopup", 10)
	t.set_constant("item_end_padding", "PlainPopup", 18)
	t.set_icon("radio_checked", "PlainPopup", drop_mark(true))
	t.set_icon("radio_unchecked", "PlainPopup", drop_mark(true, true))
	for kind in ["InkButton", "InkButtonMain"]:
		t.set_type_variation(kind, "Button")
		var main: bool = kind == "InkButtonMain"
		for state in [
				["normal", Color(0.0, 0.0, 0.0, 0.84), Color.WHITE if main else Color(1.0, 1.0, 1.0, 0.34)], 
				["hover", Color(0.95, 0.95, 0.95), Color.WHITE], 
				["pressed", Color(0.78, 0.78, 0.78), Color.WHITE], 
				["hover_pressed", Color(0.78, 0.78, 0.78), Color.WHITE], 
				["disabled", Color(0.0, 0.0, 0.0, 0.5), Color(1.0, 1.0, 1.0, 0.12)]]:
			t.set_stylebox(state[0], kind, _padded(_key_box(state[1], state[2]), 18.0, 6.0))
		var ring =  _key_box(Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.55))
		ring.set_expand_margin_all(6.0)
		t.set_stylebox("focus", kind, ring)
		t.set_font("font", kind, display())
		t.set_font_size("font_size", kind, 34 if main else 20)
		t.set_constant("icon_max_width", kind, 26)
		t.set_constant("h_separation", kind, 12)
		for c in ["font_color", "font_focus_color", "icon_normal_color", "icon_focus_color"]:
			t.set_color(c, kind, Color.WHITE)
		for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			t.set_color(c, kind, Color.BLACK)
		t.set_color("font_disabled_color", kind, Color(1.0, 1.0, 1.0, 0.32))
		t.set_color("icon_disabled_color", kind, Color(1.0, 1.0, 1.0, 0.32))

	t.set_stylebox("slider", "HSlider", _slider_box(_slider_well()))
	t.set_stylebox("grabber_area", "HSlider", _slider_box(_slider_fill(ACCENT)))
	t.set_stylebox("grabber_area_highlight", "HSlider", _slider_box(_slider_fill(Color(1.0, 0.78, 0.42))))
	t.set_icon("grabber", "HSlider", _grabber(TEXT, BOX_ON))
	t.set_icon("grabber_highlight", "HSlider", _grabber(ACCENT, BOX_ON_HOVER))
	t.set_icon("grabber_disabled", "HSlider", _grabber(BOX_EDGE_OFF, BOX_OFF))

	var panel =  StyleBoxFlat.new()
	panel.bg_color = PANEL
	panel.border_color = Color(1, 1, 1, 0.08)
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(6)
	panel.set_content_margin_all(32)
	t.set_stylebox("panel", "PanelContainer", panel)

	var pop =  StyleBoxFlat.new()
	pop.bg_color = Color(0.055, 0.06, 0.07, 0.98)
	pop.border_color = BOX_EDGE
	pop.set_border_width_all(1)
	pop.set_corner_radius_all(4)
	pop.set_content_margin_all(6)
	t.set_stylebox("panel", "PopupMenu", pop)
	var pop_hover =  StyleBoxFlat.new()
	pop_hover.bg_color = Color(ACCENT, 0.22)
	pop_hover.border_color = ACCENT
	pop_hover.border_width_left = 3
	pop_hover.set_corner_radius_all(2)
	t.set_stylebox("hover", "PopupMenu", pop_hover)
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_disabled_color", "PopupMenu", Color(TEXT_DIM, 0.45))
	t.set_font_size("font_size", "PopupMenu", 18)
	t.set_constant("v_separation", "PopupMenu", 10)
	t.set_constant("h_separation", "PopupMenu", 10)
	t.set_constant("item_start_padding", "PopupMenu", 12)
	t.set_constant("item_end_padding", "PopupMenu", 12)

	_theme = t
	return t


static func _gb_box(bg: Color, edge: Color, pad_x: float = 18.0) -> StyleBox:
	var b =  _textured(bg, edge)
	b.content_margin_left = pad_x
	b.content_margin_right = pad_x
	b.content_margin_top = 10.0
	b.content_margin_bottom = 10.0
	return b


static func _padded(b: StyleBox, x: float, y: float) -> StyleBox:
	b.content_margin_left = x
	b.content_margin_right = x
	b.content_margin_top = y
	b.content_margin_bottom = y
	return b


static func _blank(x: float, y: float) -> StyleBox:
	return _padded(StyleBoxEmpty.new(), x, y)


static func _line(bg: Color, bar: int) -> StyleBoxFlat:
	var b =  _row(bg, bar)
	b.content_margin_top = 4.0
	b.content_margin_bottom = 4.0
	return b


static func _textured(bg: Color, edge: Color) -> StyleBoxTexture:
	var b =  StyleBoxTexture.new()
	b.texture = _surface(bg, edge)
	b.texture_margin_left = BOX_LINE
	b.texture_margin_right = BOX_LINE
	b.texture_margin_top = BOX_LINE + 1
	b.texture_margin_bottom = BOX_LINE + 1
	b.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	b.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return b


static func _key_box(bg: Color, edge: Color, cut: int = 11) -> StyleBoxTexture:
	var line =  2
	var key =  [bg, edge, cut]
	var tex: ImageTexture = _box_tex.get(key)
	if tex == null:
		var n =  maxi(48, (cut + line) * 2 + 8)
		var img =  Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		var top =  bg.lerp(Color(1, 1, 1, bg.a), 0.06)
		var bottom =  bg.lerp(Color(0, 0, 0, bg.a), 0.28)
		var s =  sqrt(2.0)
		for y in n:
			var row =  top.lerp(bottom, clampf(float(y - line) / float(n - line * 2 - 1), 0.0, 1.0))
			for x in n:
				var d_a =  (float(x + y) + 1.0 - cut) / s
				var d_b =  (float((n - 1 - x) + (n - 1 - y)) + 1.0 - cut) / s
				var d =  minf(minf(d_a, d_b), float(mini(mini(x, y), mini(n - 1 - x, n - 1 - y))) + 0.5)
				if d <= -0.5:
					continue
				var c =  row
				if d < float(line):
					c = edge
				else:
					var g =  (float(hash(y * 7919) % 1000) / 999.0 - 0.5) * 2.0 * GRAIN
					c = Color(clampf(c.r + g, 0.0, 1.0), clampf(c.g + g, 0.0, 1.0), clampf(c.b + g, 0.0, 1.0), c.a)
				c.a *= clampf(d + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, c)
		tex = ImageTexture.create_from_image(img)
		_box_tex[key] = tex
	var b =  StyleBoxTexture.new()
	b.texture = tex
	b.set_texture_margin_all(cut + line)
	return b


static func plain_box(bg: Color, edge: Color, x: float, y: float) -> StyleBoxFlat:
	var b =  StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = edge
	b.set_border_width_all(2)
	b.content_margin_left = x
	b.content_margin_right = x
	b.content_margin_top = y
	b.content_margin_bottom = y
	return b


static func ink_panel(bg: Color, edge: Color, pad: float, cut: int = 16) -> StyleBoxTexture:
	var b =  _key_box(bg, edge, cut)
	b.set_content_margin_all(pad)
	return b


static func _surface(bg: Color, edge: Color) -> ImageTexture:
	var key =  [bg, edge]
	if _box_tex.has(key):
		return _box_tex[key]
	var img =  Image.create_empty(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	var top =  bg.lerp(Color(1, 1, 1, bg.a), 0.06)
	var bottom =  bg.lerp(Color(0, 0, 0, bg.a), 0.28)
	for y in TEX_H:
		var k =  float(y - BOX_LINE) / float(TEX_H - BOX_LINE * 2 - 1)
		var row =  top.lerp(bottom, clampf(k, 0.0, 1.0))
		for x in TEX_W:
			var c =  row
			if x < BOX_LINE or x >= TEX_W - BOX_LINE or y < BOX_LINE or y >= TEX_H - BOX_LINE:
				c = edge
			else:
				var h =  hash(y * 7919) % 1000
				var g =  (float(h) / 999.0 - 0.5) * 2.0 * GRAIN
				c = Color(clampf(c.r + g, 0.0, 1.0), clampf(c.g + g, 0.0, 1.0), clampf(c.b + g, 0.0, 1.0), c.a)
				if y == BOX_LINE:
					c = c.lerp(Color(1, 1, 1, c.a), 0.09)
				elif y == TEX_H - BOX_LINE - 1:
					c = c.lerp(Color(0, 0, 0, c.a), 0.3)
			img.set_pixel(x, y, c)
	var tex =  ImageTexture.create_from_image(img)
	_box_tex[key] = tex
	return tex


static func _slider_box(tex: ImageTexture) -> StyleBoxTexture:
	var b =  StyleBoxTexture.new()
	b.texture = tex
	b.set_texture_margin_all(2)
	b.content_margin_top = 4
	b.content_margin_bottom = 4
	b.content_margin_left = 0
	b.content_margin_right = 0
	return b


static func _slider_well() -> ImageTexture:
	var w =  16
	var h =  8
	var img =  Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row =  UIMeter.WELL_TOP.lerp(UIMeter.WELL_BOTTOM, float(y) / float(h - 1))
		for x in w:
			var c =  row
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				c = UIMeter.EDGE
			elif y == 1:
				c = Color(0, 0, 0, 0.95)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _slider_fill(c: Color) -> ImageTexture:
	var w =  16
	var h =  8
	var img =  Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var top =  c.lerp(Color.WHITE, 0.32)
	var bottom =  c.lerp(Color.BLACK, 0.38)
	for y in h:
		var k =  float(y - 1) / float(h - 3)
		var row =  top.lerp(c, clampf(k / 0.45, 0.0, 1.0)) if k < 0.45 else c.lerp(bottom, clampf((k - 0.45) / 0.55, 0.0, 1.0))
		for x in w:
			var px =  row
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				px = c.lerp(Color.BLACK, 0.55)
			elif y == 1:
				px = row.lerp(Color.WHITE, 0.3)
			img.set_pixel(x, y, px)
	return ImageTexture.create_from_image(img)


static func _grabber(edge: Color, fill: Color) -> ImageTexture:
	var w =  14
	var h =  24
	var img =  Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var top =  fill.lerp(Color(1, 1, 1, fill.a), 0.1)
	var bottom =  fill.lerp(Color(0, 0, 0, fill.a), 0.3)
	for y in h:
		var row =  top.lerp(bottom, float(y) / float(h - 1))
		for x in w:
			var c =  row
			if x < 2 or y < 2 or x >= w - 2 or y >= h - 2:
				c = edge
			elif (x == 5 or x == 8) and y >= 7 and y <= h - 8:
				c = Color(edge, 0.55)
			elif y == 2:
				c = row.lerp(Color.WHITE, 0.12)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _gb_outline(edge: Color) -> StyleBoxFlat:
	var b =  StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = edge
	b.set_border_width_all(BOX_LINE)
	return b


static func _gb_card(bg: Color, edge: Color) -> StyleBox:
	return _textured(bg, edge)


static func box(bg: Color, edge: Color) -> StyleBox:
	return _textured(bg, edge)


static func _switch(on: bool, off: bool) -> ImageTexture:
	var w =  46
	var h =  24
	var img =  Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var edge =  ACCENT if on else BOX_EDGE
	var fill =  BOX_ON if on else Color(0.03, 0.033, 0.04, 0.95)
	var knob =  Color.WHITE if on else Color(0.5, 0.52, 0.56)
	if off:
		edge = Color(edge, 0.45)
		fill = Color(fill, 0.45)
		knob = Color(knob, 0.45)
	img.fill(fill)
	for y in h:
		for x in w:
			if x < 2 or y < 2 or x >= w - 2 or y >= h - 2:
				img.set_pixel(x, y, edge)
	var k =  14
	var kx =  w - k - 5 if on else 5
	var ky =  (h - k) / 2
	for y in k:
		for x in k:
			var rim =  x < 2 or y < 2 or x >= k - 2 or y >= k - 2
			img.set_pixel(kx + x, ky + y, knob if rim else Color(0.05, 0.05, 0.06))
	return ImageTexture.create_from_image(img)


static func tick(on: bool, off: bool) -> ImageTexture:
	var key =  (2 if on else 0) + (1 if off else 0)
	if _ticks.has(key):
		return _ticks[key]
	var n =  30
	var img =  Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var edge =  ACCENT if on else BOX_EDGE
	var fill =  BOX_ON if on else Color(0.03, 0.033, 0.04, 0.95)
	var mark =  Color.WHITE
	if off:
		edge = Color(edge, 0.45)
		fill = Color(fill, 0.45)
		mark = Color(mark, 0.45)
	img.fill(fill)
	var a =  Vector2(8.0, 15.5)
	var b =  Vector2(13.0, 20.5)
	var c =  Vector2(22.5, 10.0)
	for y in n:
		for x in n:
			if x < BOX_LINE or y < BOX_LINE or x >= n - BOX_LINE or y >= n - BOX_LINE:
				img.set_pixel(x, y, edge)
			elif on:
				var p =  Vector2(x + 0.5, y + 0.5)
				var d =  minf(p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)), 
					p.distance_to(Geometry2D.get_closest_point_to_segment(p, b, c)))
				if d <= 1.6:
					img.set_pixel(x, y, mark)
	var tex =  ImageTexture.create_from_image(img)
	_ticks[key] = tex
	return tex


static func ink_switch(on: bool, off: bool) -> ImageTexture:
	var w =  46
	var h =  24
	var img =  Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var edge =  Color.WHITE if on else Color(1.0, 1.0, 1.0, 0.3)
	var fill =  Color(0.0, 0.0, 0.0, 0.9)
	var knob =  Color.WHITE if on else Color(1.0, 1.0, 1.0, 0.45)
	if off:
		edge = Color(edge, edge.a * 0.45)
		fill = Color(fill, 0.45)
		knob = Color(knob, knob.a * 0.45)
	img.fill(fill)
	for y in h:
		for x in w:
			if x < 2 or y < 2 or x >= w - 2 or y >= h - 2:
				img.set_pixel(x, y, edge)
	var k =  14
	var kx =  w - k - 5 if on else 5
	var ky =  (h - k) / 2
	for y in k:
		for x in k:
			img.set_pixel(kx + x, ky + y, knob)
	return ImageTexture.create_from_image(img)


static func drop_mark(tick: bool, blank: bool = false) -> ImageTexture:
	var key =  "drop_%s_%s" % [tick, blank]
	if _ink_ticks.has(key):
		return _ink_ticks[key]
	var w =  14 if tick else 12
	var h =  14 if tick else 8
	var img =  Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 1.0, 1.0, 0.0))
	var pts =  [Vector2(1.5, 7.5), Vector2(5.5, 11.5), Vector2(12.5, 3.0)] if tick else [Vector2(1.0, 1.5), Vector2(6.0, 6.5), Vector2(11.0, 1.5)]
	if not blank:
		for y in h:
			for x in w:
				var p =  Vector2(x + 0.5, y + 0.5)
				var d =  minf(p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[0], pts[1])), 
					p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[1], pts[2])))
				var a =  clampf(1.9 - d, 0.0, 1.0)
				if a > 0.0:
					img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	var tex =  ImageTexture.create_from_image(img)
	_ink_ticks[key] = tex
	return tex


static func ink_tick(on: bool, off: bool) -> ImageTexture:
	var key =  (2 if on else 0) + (1 if off else 0)
	if _ink_ticks.has(key):
		return _ink_ticks[key]
	var n =  30
	var img =  Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var edge =  Color.WHITE if on else Color(1.0, 1.0, 1.0, 0.3)
	var fill =  Color(0.0, 0.0, 0.0, 0.9)
	var mark =  Color.WHITE
	if off:
		edge = Color(edge, edge.a * 0.45)
		fill = Color(fill, 0.45)
		mark = Color(mark, 0.45)
	img.fill(fill)
	var a =  Vector2(8.0, 15.5)
	var b =  Vector2(13.0, 20.5)
	var c =  Vector2(22.5, 10.0)
	for y in n:
		for x in n:
			if x < BOX_LINE or y < BOX_LINE or x >= n - BOX_LINE or y >= n - BOX_LINE:
				img.set_pixel(x, y, edge)
			elif on:
				var p =  Vector2(x + 0.5, y + 0.5)
				var d =  minf(p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)), 
					p.distance_to(Geometry2D.get_closest_point_to_segment(p, b, c)))
				if d <= 1.6:
					img.set_pixel(x, y, mark)
	var tex =  ImageTexture.create_from_image(img)
	_ink_ticks[key] = tex
	return tex




static func _row(bg: Color, bar: int) -> StyleBoxFlat:
	var b =  StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = ACCENT
	b.border_width_left = bar
	b.content_margin_left = 18.0
	b.content_margin_right = 18.0
	b.content_margin_top = 8.0
	b.content_margin_bottom = 8.0
	return b


static func menu_button(text: String, variation: String = "") -> Button:
	var b =  Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(300, 0)
	return b




static func wash(width: float, hold: float, alpha: float, end_alpha: float = 0.0, 
		node_name: String = "Wash") -> TextureRect:
	var dark =  Color(0.03, 0.035, 0.045)
	var grad =  Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, hold, 1.0])
	grad.colors = PackedColorArray([Color(dark, alpha), Color(dark, alpha), Color(dark, end_alpha)])
	var tex =  GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(1.0, 0.0)
	var r =  TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.anchor_bottom = 1.0
	r.anchor_right = width
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.name = node_name
	return r


static func rule() -> ColorRect:
	var r =  ColorRect.new()
	r.color = RULE
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r







static func front_column(parent: Control, title: Control) -> Array:
	var col =  Control.new()
	col.name = "Front"
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(col)
	col.add_child(wash(0.58, 0.35, 0.88))

	title.name = "Title"
	title.position = Vector2(MARGIN_X, MARGIN_TOP)
	col.add_child(title)

	var nav =  VBoxContainer.new()
	nav.name = "Nav"
	nav.add_theme_constant_override("separation", 8)
	nav.anchor_top = 1.0
	nav.anchor_bottom = 1.0
	nav.offset_left = MARGIN_X
	nav.offset_bottom = - NAV_BOTTOM
	nav.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.add_child(nav)
	return [col, nav]





static func nav_button(nav: Control, text: String, variation: String = "", 
		node_name: String = "") -> Button:
	var b =  menu_button(text, variation)
	b.custom_minimum_size = Vector2(NAV_WIDTH, 0)
	if node_name != "":
		b.name = node_name
	nav.add_child(b)
	return b



static func nav_gap(nav: Control, height: int = 22, node_name: String = "Gap") -> void :
	var gap =  Control.new()
	gap.name = node_name
	gap.custom_minimum_size = Vector2(0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_child(gap)


static func label(text: String, size: int, color: Color = TEXT, weight: int = 400) -> Label:
	var l =  Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if weight != 400:
		l.add_theme_font_override("font", font(weight))
	return l


static func _hook_buttons() -> void :
	if _hooked:
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_hooked = true
	tree.node_added.connect(_on_node_added)


static func _on_node_added(n: Node) -> void :
	var b =  n as Button
	if b == null or b is CheckBox or b is CheckButton or b.flat or b.has_meta(&"fx"):
		return
	var p =  b.get_parent()
	while p != null:
		var sc: Script = p.get_script()
		if sc != null and sc.get_global_name() == &"TouchControls":
			return
		p = p.get_parent()
	b.set_meta(&"fx", true)
	b.set_meta(&"fx_sheen", -1.0)
	b.mouse_entered.connect(_fx_hover.bind(b, true))
	b.mouse_exited.connect(_fx_hover.bind(b, false))
	b.focus_entered.connect(_fx_hover.bind(b, true))
	b.focus_exited.connect(_fx_hover.bind(b, false))
	b.button_down.connect(_fx_press.bind(b, true))
	b.button_up.connect(_fx_press.bind(b, false))
	b.resized.connect(_fx_pivot.bind(b))
	b.draw.connect(_fx_draw.bind(b))
	_fx_pivot(b)


static func _fx_pivot(b: Button) -> void :
	if not is_instance_valid(b):
		return
	var left =  b.alignment == HORIZONTAL_ALIGNMENT_LEFT
	b.pivot_offset = Vector2(0.0 if left else b.size.x * 0.5, b.size.y * 0.5)


static func _fx_tween(b: Button) -> Tween:
	var old: Tween = b.get_meta(&"fx_tw") if b.has_meta(&"fx_tw") else null
	if old != null and old.is_valid():
		old.kill()
	var t =  b.create_tween()
	b.set_meta(&"fx_tw", t)
	return t


static func _fx_hover(b: Button, on: bool) -> void :
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	if on and b.disabled:
		return
	if not on and (b.has_focus() or b.is_hovered()):
		return
	var t =  _fx_tween(b)
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "scale", Vector2.ONE * (FX_HOVER_SCALE if on else 1.0), FX_IN if on else FX_OUT)
	if on:
		var s =  b.create_tween()
		s.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		s.tween_method(_fx_sheen.bind(b), 0.0, 1.0, FX_SHEEN_TIME)
		s.tween_callback(_fx_sheen.bind(-1.0, b))


static func _fx_press(b: Button, down: bool) -> void :
	if not is_instance_valid(b) or not b.is_inside_tree() or b.disabled:
		return
	var t =  _fx_tween(b)
	if down:
		t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(b, "scale", Vector2.ONE * FX_PRESS_SCALE, 0.06)
		b.self_modulate = FX_FLASH
		t.parallel().tween_property(b, "self_modulate", Color.WHITE, 0.22)
	else:
		var hold =  b.is_hovered() or b.has_focus()
		t.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(b, "scale", Vector2.ONE * (FX_HOVER_SCALE if hold else 1.0), 0.18)


static func _fx_sheen(k: float, b: Button) -> void :
	if not is_instance_valid(b):
		return
	b.set_meta(&"fx_sheen", k)
	b.queue_redraw()


static func _fx_draw(b: Button) -> void :
	var k: float = b.get_meta(&"fx_sheen", -1.0)
	if k < 0.0:
		return
	var half =  b.size.x * FX_SHEEN_WIDTH * 0.5
	var cx =  lerpf( - half, b.size.x + half, k)
	var peak =  FX_SHEEN_ALPHA * sin(k * PI)
	var xs =  [clampf(cx - half, 0.0, b.size.x), clampf(cx, 0.0, b.size.x), clampf(cx + half, 0.0, b.size.x)]
	var h =  b.size.y
	for i in 2:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 0.5:
			continue
		var c0 =  Color(1, 1, 1, peak * maxf(0.0, 1.0 - absf(x0 - cx) / half))
		var c1 =  Color(1, 1, 1, peak * maxf(0.0, 1.0 - absf(x1 - cx) / half))
		b.draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, h), Vector2(x0, h)]), 
			PackedColorArray([c0, c1, c1, c0]))
