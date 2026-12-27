class_name LookPanel
extends MenuPage

const CATS =  [
	["上衣", "top", ["chestU", "chestL", "waist", "uarmL", "uarmR"], 0.35], 
	["裤子", "pants", ["pelvis", "thighL", "thighR", "shinL", "shinR", "footL", "footR"], 0.3], 
	["手部", "hands", ["handL", "handR", "farmL"], 0.45], 
	["肤色", "skin", [], 0.3], 
	["头发", "hair", ["head"], 0.3], 
	["胡子", "beard", ["head"], 0.18], 
	["眼睛", "eyes", ["head"], 0.14], 
	["眉毛", "brows", ["head"], 0.1], 
	["眼睛表情", "eye_expr", ["head"], 0.14], 
	["嘴部表情", "mouth_expr", ["head"], 0.14], 
	["饰品", "acc", ["head"], 0.5], 
]
const CAT_WIDTH =  220
const CAT_HEIGHT =  42.0
const SIDE_WIDTH =  480
const SWATCH =  50
const ICON_DIR =  "res://resources/ui/look/"
const ICON_COLS =  4
const ICON_CELL =  108
const ACC_COLS =  5
const ACC_CELL =  86
const FILL =  0.8
const CAM_YAW =  0.32
const SPIN_RATE =  0.01
const EASE =  7.0

var _avatar: PlayerAvatar
var _cam: Camera3D
var _stage_at =  Vector3.ZERO
var _look: Dictionary = {}
var _cat =  0
var _cat_buttons: Array[Button] = []
var _side_title: Label
var _side: VBoxContainer
var _stage: Control
var _spin =  0.0
var _acc_buttons =  {}
var _acc_tints: VBoxContainer
var _acc_name: Label
var _aim =  Vector3.ZERO
var _dist =  4.0
var _snap =  true
var _pre_suit =  {}


func setup(avatar: PlayerAvatar, cam: Camera3D, stage_at: Vector3) -> void :
	_avatar = avatar
	_cam = cam
	_stage_at = stage_at


func _ready() -> void :
	_build_page("个性化")
	var wash =  get_node_or_null("Wash")
	if wash != null:
		remove_child(wash)
		wash.queue_free()
	var left =  UIStyle.wash(0.3, 0.5, 0.82, 0.0, "WashLeft")
	add_child(left)
	move_child(left, 0)
	var right =  UIStyle.wash(0.42, 0.55, 0.88, 0.0, "WashRight")
	right.flip_h = true
	right.anchor_left = 0.58
	right.anchor_right = 1.0
	add_child(right)
	move_child(right, 1)

	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)

	var cats =  VBoxContainer.new()
	cats.add_theme_constant_override("separation", 10)
	cats.custom_minimum_size = Vector2(CAT_WIDTH, 0)
	row.add_child(cats)
	var group =  ButtonGroup.new()
	for i in CATS.size():
		var b =  slant("Cat%d" % i, CATS[i][0], "look_%s.svg" % CATS[i][1], Vector2(CAT_WIDTH, CAT_HEIGHT))
		b.toggle_mode = true
		b.button_group = group
		b.toggled.connect( func(on: bool) -> void :
			if on:
				_pick_cat(i))
		cats.add_child(b)
		_cat_buttons.append(b)

	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_stage.gui_input.connect(_on_stage_input)
	row.add_child(_stage)

	var side_wrap =  VBoxContainer.new()
	side_wrap.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	side_wrap.add_theme_constant_override("separation", 0)
	row.add_child(side_wrap)
	_side_title = UIStyle.label("", 34, Color.WHITE, 700)
	side_wrap.add_child(_side_title)
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	side_wrap.add_child(gap)
	side_wrap.add_child(UIStyle.rule())
	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_wrap.add_child(scroll)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 0)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_side)

	var reset =  slant("Reset", "还原默认", "restart.svg", Vector2(210.0, SLANT_FOOT.y))
	reset.pressed.connect( func() -> void :
		_look = Appearance.DEFAULT.duplicate()
		_commit()
		_fill_side())
	footer_left.add_child(reset)
	slant_back()
	hide()


func _opening() -> void :
	_look = Appearance.current()
	_spin = 0.0
	if _cat_buttons[_cat].button_pressed:
		_pick_cat(_cat)
	else:
		_cat_buttons[_cat].button_pressed = true
	_snap = true
	_place_camera(1.0)


func _closing() -> void :
	Appearance.set_current(_look)
	if _avatar != null:
		_avatar.rotation.y = 0.0
	if _cam != null:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0


func _initial_focus() -> Control:
	return _cat_buttons[_cat]


func _pick_cat(i: int) -> void :
	_cat = i
	_fill_side()


func _fill_side() -> void :
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	_side_title.text = CATS[_cat][0]
	match CATS[_cat][1]:
		"top":
			var suit =  clampi(int(_look.get("suit", 0)), 0, Appearance.SUITS.size() - 1)
			var tops =  [["长袖", "long", "top_long"], ["短袖", "short", "top_short"], ["背心", "vest", "top_vest"]]
			var locked =  []
			for i in range(1, Appearance.SUITS.size()):
				var sid: String = Appearance.SUIT_IDS[i]
				tops.append([Appearance.SUITS[i], sid, "top_" + sid])
				if Appearance.SUIT_AD[i] and not Ads.owns(Appearance.suit_key(i)):
					locked.append(sid)
			_icons("款式", tops, Appearance.SUIT_IDS[suit] if suit > 0 else _look.get("top_sleeve"), _pick_top, locked)
			var colours: Array = Appearance.TOP_COLORS.duplicate()
			if suit > 0 and not colours.has(Appearance.SUIT_TOPS[suit]):
				colours.append(Appearance.SUIT_TOPS[suit])
			_swatches("颜色", colours, "top_color")
		"pants":
			var suit =  int(_look.get("suit", 0)) > 0
			_icons("款式", [["长裤", true, "pants_long"], ["短裤", false, "pants_short"]], 
				null if suit else _look.get("pants_long"), _pick_pants)
			if not suit:
				_swatches("颜色", Appearance.PANTS_COLORS, "pants_color")
		"hands":
			_icons("款式", [["手套", true, "hands_gloves"], ["裸手", false, "hands_bare"]], _look.get("gloves"), 
				_setter("gloves"))
			_swatches("颜色", Appearance.GLOVE_COLORS, "glove_color")
		"skin":
			_swatches("颜色", Appearance.SKIN_COLORS, "skin_color")
		"eyes":
			_icons("款式", [["普通", false, "eyes_normal"], ["全白", true, "eyes_white"]], _look.get("eye_all_white"), 
				_setter("eye_all_white"))
			_swatches("颜色", Appearance.EYE_COLORS, "eye_color")
		"hair":
			_icons("发型", _indexed("hair_style"), _look.get("hair_style"), _setter("hair_style"))
			_swatches("颜色", Appearance.HAIR_COLORS, "hair_color")
		"beard", "brows", "eye_expr", "mouth_expr":
			var key: String = CATS[_cat][1]
			_icons("款式", _indexed(key), _look.get(key), _setter(key))
		"acc":
			_accessories()


func _setter(key: String) -> Callable:
	return func(v: Variant) -> void :
		if _look.get(key) != v:
			_look[key] = v
			_commit()


func _pick_top(v: Variant) -> void :
	var suit =  int(_look.get("suit", 0)) > 0
	var want =  Appearance.SUIT_IDS.find(str(v)) if str(v).begins_with("suit") else 0
	if want > 0:
		if int(_look.get("suit", 0)) == want:
			return
		if Appearance.SUIT_AD[want] and not Ads.owns(Appearance.suit_key(want)):
			_fill_side.call_deferred()
			Ads.unlock_offer(self, Appearance.suit_key(want), Lang.t(str(Appearance.SUITS[want])), _wear_suit.bind(want))
			return
		_wear_suit(want)
		return
	if suit:
		_take_off_suit()
		_look["top_sleeve"] = v
		_commit()
		_fill_side.call_deferred()
		return
	if _look.get("top_sleeve") != v:
		_look["top_sleeve"] = v
		_commit()


func _wear_suit(i: int) -> void :
	if int(_look.get("suit", 0)) == 0:
		_pre_suit = {"top_sleeve": _look.top_sleeve, "pants_long": _look.pants_long, 
			"top_color": _look.top_color, "pants_color": _look.pants_color, 
			"gloves": _look.gloves, "glove_color": _look.glove_color}
	_look["suit"] = i
	_look["top_color"] = Appearance.hex(Appearance.SUIT_TOPS[i])
	_look["gloves"] = true
	_look["glove_color"] = Appearance.hex(Appearance.SUIT_GLOVES)
	_commit()
	_fill_side.call_deferred()


func _pick_pants(v: Variant) -> void :
	if int(_look.get("suit", 0)) > 0:
		_take_off_suit()
		_look["pants_long"] = v
		_commit()
		_fill_side.call_deferred()
		return
	if _look.get("pants_long") != v:
		_look["pants_long"] = v
		_commit()


func _take_off_suit() -> void :
	_look["suit"] = 0
	for k in _pre_suit:
		_look[k] = _pre_suit[k]
	_pre_suit = {}


func _icon(id: String) -> Texture2D:
	var path =  ICON_DIR + id + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _icon_button(id: String, tip: String, cell: int) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "InkTile"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(cell, cell)
	var pic =  TextureRect.new()
	pic.texture = _icon(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 5
	pic.offset_top = 5
	pic.offset_right = -5
	pic.offset_bottom = -5
	b.add_child(pic)
	if pic.texture == null:
		b.text = tip
	return b


func _icons(title: String, choices: Array, current: Variant, pick: Callable, locked: Array = []) -> void :
	var name_label =  _section(title)
	var grid =  GridContainer.new()
	grid.columns = ICON_COLS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_side.add_child(grid)
	var group =  ButtonGroup.new()
	for c in choices:
		var tip =  str(c[0])
		var b =  _icon_button(str(c[2]), tip, ICON_CELL)
		b.button_group = group
		var v: Variant = c[1]
		if current != null and current == v:
			b.button_pressed = true
			name_label.text = tip
		if locked.has(v):
			b.add_child(Ads.tag())
		b.toggled.connect( func(on: bool) -> void :
			if on:
				name_label.text = tip
				pick.call(v))
		grid.add_child(b)


func _indexed(key: String) -> Array:
	var out =  []
	var names =  Appearance.choices(key)
	for i in names.size():
		out.append([names[i], i, "%s_%d" % [key, i]])
	return out


func _accessories() -> void :
	_acc_name = _section("饰品")
	var grid =  GridContainer.new()
	grid.columns = ACC_COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_side.add_child(grid)
	_acc_buttons.clear()
	var chosen: Array = _look.get("accessories", [])
	for item in Appearance.ACCESSORIES:
		var id: String = item[0]
		var tip: String = item[1]
		var b =  _icon_button("acc_" + id, tip, ACC_CELL)
		b.button_pressed = chosen.has(id)
		if Appearance.acc_locked(id):
			b.add_child(Ads.tag())
		b.toggled.connect( func(on: bool) -> void :
			_acc_name.text = tip
			if on and Appearance.acc_locked(id):
				b.set_pressed_no_signal(false)
				Ads.unlock_offer(self, Appearance.acc_key(id), Lang.t(tip), func() -> void :
					_toggle_acc(id, true)
					_fill_side.call_deferred())
				return
			_toggle_acc(id, on))
		b.mouse_entered.connect( func() -> void : _acc_name.text = tip)
		b.mouse_exited.connect( func() -> void : _acc_name.text = "")
		grid.add_child(b)
		_acc_buttons[id] = b
	_acc_tints = VBoxContainer.new()
	_acc_tints.add_theme_constant_override("separation", 0)
	_side.add_child(_acc_tints)
	_refresh_acc()


func _toggle_acc(id: String, on: bool) -> void :
	var ids: Array = (_look.get("accessories", []) as Array).duplicate()
	if on and not ids.has(id) and ids.size() < Appearance.MAX_ACCESSORIES:
		ids.append(id)
	elif not on:
		ids.erase(id)
	_look["accessories"] = ids
	_commit()
	_refresh_acc()


func _refresh_acc() -> void :
	var ids: Array = _look.get("accessories", [])
	var full =  ids.size() >= Appearance.MAX_ACCESSORIES
	for id in _acc_buttons:
		var b: Button = _acc_buttons[id]
		b.set_pressed_no_signal(ids.has(id))
		b.disabled = full and not ids.has(id)
	for c in _acc_tints.get_children():
		_acc_tints.remove_child(c)
		c.queue_free()
	for id in ids:
		var name_text: String = Appearance.ACCESSORIES[Appearance.acc_index(id)][1]
		var m =  MarginContainer.new()
		m.add_theme_constant_override("margin_top", 22)
		m.add_theme_constant_override("margin_bottom", 12)
		var row =  HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var pic =  TextureRect.new()
		pic.texture = _icon("acc_" + str(id))
		pic.tooltip_text = name_text
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.custom_minimum_size = Vector2(40, 40)
		row.add_child(pic)
		var cl =  UIStyle.label("颜色", 18, UIStyle.TEXT_DIM, 700)
		cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cl)
		m.add_child(row)
		_acc_tints.add_child(m)
		_acc_tints.add_child(_tint_row(id))


func _tint_row(id: String) -> HFlowContainer:
	var flow =  HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	var group =  ButtonGroup.new()
	var tints: Dictionary = _look.get("acc_tints", {})
	var now =  (tints[id] as Color).to_html(false) if tints.has(id) else ""
	var cells: Array = [null]
	cells.append_array(Appearance.ACC_COLORS)
	for hexv in cells:
		var b =  Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(SWATCH, SWATCH)
		b.theme_type_variation = "InkTile"
		var col =  Appearance.hex(int(hexv)) if hexv != null else Color.TRANSPARENT
		if hexv == null:
			var orig =  Label.new()
			orig.text = "原色"
			orig.add_theme_font_size_override("font_size", 15)
			orig.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			orig.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			orig.set_anchors_preset(Control.PRESET_FULL_RECT)
			orig.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(orig)
		else:
			var chip =  ColorRect.new()
			chip.color = col
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.set_anchors_preset(Control.PRESET_FULL_RECT)
			chip.offset_left = 7
			chip.offset_top = 7
			chip.offset_right = -7
			chip.offset_bottom = -7
			b.add_child(chip)
		b.button_pressed = (hexv == null and now == "") or (hexv != null and col.to_html(false) == now)
		b.toggled.connect( func(on: bool) -> void :
			if not on:
				return
			var t: Dictionary = (_look.get("acc_tints", {}) as Dictionary).duplicate()
			if hexv == null:
				t.erase(id)
			else:
				t[id] = col
			_look["acc_tints"] = t
			_commit())
		flow.add_child(b)
	return flow


func _section(title: String) -> Label:
	var m =  MarginContainer.new()
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 12)
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UIStyle.label(title, 18, UIStyle.TEXT_DIM, 700))
	var pick =  UIStyle.label("", 18, UIStyle.TEXT, 700)
	pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pick)
	m.add_child(row)
	_side.add_child(m)
	return pick


func _swatches(title: String, colours: Array, key: String) -> void :
	_section(title)
	var flow =  HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_side.add_child(flow)
	var group =  ButtonGroup.new()
	var now =  (_look.get(key, Color.BLACK) as Color).to_html(false)
	for hexv in colours:
		var col =  Appearance.hex(int(hexv))
		var b =  Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(SWATCH, SWATCH)
		b.theme_type_variation = "InkTile"
		var chip =  ColorRect.new()
		chip.color = col
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.set_anchors_preset(Control.PRESET_FULL_RECT)
		chip.offset_left = 7
		chip.offset_top = 7
		chip.offset_right = -7
		chip.offset_bottom = -7
		b.add_child(chip)
		b.button_pressed = col.to_html(false) == now
		b.toggled.connect( func(on: bool) -> void :
			if on and (_look.get(key, Color.BLACK) as Color).to_html(false) != col.to_html(false):
				_look[key] = col
				_commit())
		flow.add_child(b)


func _commit() -> void :
	_look = Appearance.normalize(_look)
	Appearance.set_current(_look)
	if _avatar != null:
		_avatar.set_appearance(_look)


func _on_stage_input(event: InputEvent) -> void :
	var m =  event as InputEventMouseMotion
	if m != null and (m.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_spin += m.relative.x * SPIN_RATE
		accept_event()


func _process(dt: float) -> void :
	if not visible:
		return
	_place_camera(1.0 - exp( - EASE * dt))


func _place_camera(k: float) -> void :
	if _cam == null or _avatar == null:
		return
	_avatar.rotation.y = lerp_angle(_avatar.rotation.y, _spin, k)
	var view =  get_viewport_rect().size
	if _stage == null or view.x <= 0.0 or view.y <= 0.0:
		return
	var r =  _stage.get_global_rect()
	var t =  tan(deg_to_rad(_cam.fov) * 0.5)
	var frame =  _frame()
	var want_d: float = frame[1] * 0.5 / (t * FILL * maxf(r.size.y, view.y * 0.5) / view.y)
	if _snap:
		_aim = frame[0]
		_dist = want_d
		_snap = false
	else:
		_aim = _aim.lerp(frame[0], k)
		_dist = lerpf(_dist, want_d, k)
	var target =  _aim
	var d =  _dist
	_cam.global_position = target + Vector3(sin(CAM_YAW) * d, 0.08 * d, cos(CAM_YAW) * d)
	_cam.look_at(target)
	var c =  r.get_center() if r.size.x > 0.0 else view * 0.5
	var nx =  c.x / view.x * 2.0 - 1.0
	var ny =  1.0 - c.y / view.y * 2.0
	_cam.h_offset = - nx * d * t * view.x / view.y
	_cam.v_offset = - ny * d * t


func _frame() -> Array:
	var names: Array = CATS[_cat][2]
	if names.is_empty():
		names = DollGeometry.PARTS.keys()
	var lo =  INF
	var hi =  - INF
	var mid =  Vector3.ZERO
	var n =  0
	for part_name in names:
		var mi =  _avatar.part(part_name)
		if mi == null:
			continue
		var half =  ((DollGeometry.PARTS[part_name].size as Vector3).y) * 0.5
		var at =  mi.global_position
		lo = minf(lo, at.y - half)
		hi = maxf(hi, at.y + half)
		mid += at
		n += 1
	if n == 0:
		return [_stage_at + Vector3(0.0, 1.0, 0.0), 2.3]
	mid /= float(n)
	var centre =  Vector3(_stage_at.x, (lo + hi) * 0.5, _stage_at.z) if names.size() > 1 else mid
	return [centre, hi - lo + float(CATS[_cat][3])]
