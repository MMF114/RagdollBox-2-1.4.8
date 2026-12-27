class_name WeaponsPanel
extends GunsmithPage

const TAB_MIN =  140.0
const TAB_IN =  0.4
const TAB_OUT =  0.55
const GLYPH =  Vector2(52.0, 20.0)
const INFO =  Vector2(62.0, 46.0)
const HINT =  "自定义配件只带入单人模式，涂装和皮肤联机也生效；联机时需要在改装台改装手中的武器"
const SLOTS =  [
	["2", "主武器", "primary"], 
	["3", "副武器", "secondary"], 
	["4", "特殊道具", "special"], 
]

var _first: Button
var _slot_buttons: Array[Button] = []
var _slot =  0


func _ready() -> void :
	_build_gunsmith("武器")
	header_extra.add_theme_constant_override("separation", - int(roundf(TAB_HEIGHT * SlantButton.SLANT)))
	var group =  ButtonGroup.new()
	for i in SLOTS.size():
		var b =  _slot_tab(i, group)
		header_extra.add_child(b)
		_slot_buttons.append(b)
		if _first == null:
			_first = b
	_view.changed.connect(_on_build)
	_view.weapon_picked.connect(_on_weapon)
	var info =  SlantButton.make("Info", HINT, "info.svg", INFO, false)
	info.pressed.connect(_show_hint)
	footer_left.add_child(info)
	_pick_slot(0)
	hide()


func _opening() -> void :
	_refresh_slots()
	_view.set_choices(_choices(_slot), Lang.t(str(SLOTS[_slot][1])))
	_show_weapon()


func _initial_focus() -> Control:
	return _slot_buttons[_slot] if _slot < _slot_buttons.size() else _first


func _closing() -> void :
	Loadout.save()


func _choices(i: int) -> Dictionary:
	match str(SLOTS[i][2]):
		"primary":
			return Loadout.PRIMARY
		"secondary":
			return Loadout.SECONDARY
	return Loadout.SPECIAL


func _current(i: int) -> String:
	match str(SLOTS[i][2]):
		"primary":
			return Loadout.primary
		"secondary":
			return Loadout.secondary
	return Loadout.special


func _set_current(i: int, id: String) -> void :
	match str(SLOTS[i][2]):
		"primary":
			Loadout.primary = id
		"secondary":
			Loadout.secondary = id
		_:
			Loadout.special = id


func _slot_tab(i: int, group: ButtonGroup) -> Button:
	var b =  SlantButton.new()
	b.name = "Slot%d" % i
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = Vector2(TAB_MIN, TAB_HEIGHT)
	var row =  HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = TAB_HEIGHT * TAB_IN
	row.offset_right = - TAB_HEIGHT * TAB_OUT
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var glyph =  TextureRect.new()
	glyph.name = "Glyph"
	glyph.custom_minimum_size = GLYPH
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(glyph)
	var name_label =  UIStyle.label("", 19, Color.WHITE)
	name_label.name = "Name"
	name_label.add_theme_font_override("font", UIStyle.display())
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_vertical = Control.SIZE_FILL
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(name_label)
	b.tooltip_text = str(SLOTS[i][1])
	b.inked.connect( func(ink: Color, _hot: float) -> void :
		glyph.self_modulate = ink
		name_label.add_theme_color_override("font_color", ink))
	b.toggled.connect( func(on: bool) -> void :
		if on:
			_pick_slot(i))
	return b


func _refresh_slots() -> void :
	for i in _slot_buttons.size():
		var b =  _slot_buttons[i] as SlantButton
		var id =  _current(i)
		var name_label =  b.find_child("Name", true, false) as Label
		name_label.text = Loadout.display_name(id) if id != "" else Lang.t("无")
		var glyph =  b.find_child("Glyph", true, false) as TextureRect
		glyph.texture = ModWeapons.icon(id, true) if id != "" else null
		glyph.visible = glyph.texture != null
		b.custom_minimum_size.x = maxf(TAB_MIN, (b.get_node("Row") as Control).get_combined_minimum_size().x + TAB_HEIGHT * (TAB_IN + TAB_OUT))
		b.set_pressed_no_signal(i == _slot)
		b.sync_state()


func _pick_slot(i: int) -> void :
	_slot = i
	_refresh_slots()
	if _view != null:
		_view.set_choices(_choices(i), Lang.t(str(SLOTS[i][1])))
	_show_weapon()


func _show_weapon() -> void :
	if _view == null:
		return
	var id =  _current(_slot)
	var info: Dictionary = _choices(_slot).get(id, {})
	_view.desc = Lang.t(str(info.get("desc", "")))
	_view.set_weapon(id, Loadout.build_of(id) if id != "" else "")


func _on_weapon(id: String) -> void :
	if id == _current(_slot):
		return
	_set_current(_slot, id)
	_refresh_slots()
	_show_weapon()


func _on_build(mods: String) -> void :
	var id =  _current(_slot)
	if id == "":
		return
	Loadout.set_build(id, mods)


func _show_hint() -> void :
	var d =  UIDialog.new("说明")
	d.text(HINT)
	d.add_button("确定", d.dismiss, true)
	add_child(d)
