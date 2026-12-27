class_name GunsmithView
extends Control

signal changed(build: String)
signal weapon_picked(id: String)

const WEAPON =  ""
const ROW_ORDER =  ["optic", "magnifier", "tactical", "mag", "under", "stock", "fire", "muzzle"]
const LOCKED_ALPHA =  0.4
const THUMB_SIZE =  Vector2i(216, 132)
const THUMB_FILL =  1.1
const STAGE_LIGHTS =  [[Vector3(-0.5, -0.75, -0.45), 1.5, Color(1.0, 0.97, 0.92)], [Vector3(0.7, -0.2, 0.6), 0.55, Color(0.75, 0.84, 1.0)], 
	[Vector3(0.1, 0.6, 0.8), 0.9, Color(1.0, 0.82, 0.6)], [Vector3(-0.9, 0.1, 0.2), 0.5, Color(0.9, 0.93, 1.0)]]
const MAG_ANCHOR =  Vector3(0.0, 0.03, 0.1)
const SCROLL_BAR =  4
const ICON_LIFT =  Color(1.35, 1.35, 1.35)
const CHIP_FAR =  190.0
const CHIP_CLEAR =  14.0
const CHIP_EDGE =  6.0
const MARK_HIT =  18.0
const CLICK_SLOP =  6.0
const FOV =  26.0
const ROW_BIAS =  0.1
const ROW_BELOW =  ["mag", "under", "stock"]
const STOCK_ANCHOR =  Vector3(0.0, -0.02, 0.12)
const ROW_ABOVE =  ["optic", "magnifier", "muzzle"]
const YAW_REST =  0.42
const PITCH_REST =  -0.16
const PITCH_LIMIT =  0.9
const DRAG =  0.0065
const EASE =  7.0
const ZOOM_MIN =  0.7
const ZOOM_MAX =  2.6
const GAIN =  Color(0.42, 0.82, 0.45)
const LOSS =  Color(0.88, 0.36, 0.3)
const PAD =  14.0
const INFO =  Vector2(560.0, 104.0)
const ICON =  20.0
const STUDIO =  Color(0.045, 0.047, 0.054)
const VIGNETTE =  "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tvec2 d = (UV - vec2(0.56, 0.48)) * vec2(1.5, 1.0);\n\tCOLOR = vec4(c.rgb * (1.0 - 0.6 * smoothstep(0.3, 1.0, length(d))), 1.0);\n}\n"
const PANEL_CUT =  22.0
const PANEL_LINE =  2.0
const PANEL_FILL =  Color(0.0, 0.0, 0.0, 0.8)
const STAT_ROWS =  [["recoil", "后坐力控制"], ["ads", "举镜速度"], ["handling", "操控速度"], ["reload", "换弹速度"], ["hip", "腰射精度"], ["steady", "持枪稳定"]]

var weapon_id =  ""
var build =  ""
var locked =  false
var looks_only =  false
var choices =  {}
var choice_label =  ""
var desc =  ""

var _row_gap =  - UIStyle.BOX_LINE
var _weapon_h =  40.0
var _weapon_h_touch =  48.0
var _part_h =  52.0
var _stage_gap =  14.0
var _chip_h =  30.0
var _chip_h_touch =  40.0
var _chip_gap =  8.0
var _chip_near =  44.0
var _chip_top =  80.0
var _look_room =  40.0
var _look_drop =  0.0
var _stat_band =  58.0
var _stat_gap =  28.0
var _stat_air =  14.0
var _stat_text =  26.0
var _stat_bar =  Vector2(36.0, 4.0)
var _row_pad =  Vector4(10.0, 12.0, 4.0, 12.0)
var _icon_w =  72.0
var _group_h =  28.0
var _side_sep =  10
var _side_w =  300.0
var _fit =  Vector2(1.0, 1.4)
var _num_font =  Vector2i(13, 20)
var _stat_font =  13
var _title_sizes =  Vector3i(40, 34, 28)
var _sub_font =  15
var _name_font =  16
var _boxes: Array[Rect2] = []
var _frames: Control
var _bound =  Rect2()
var _frame =  Rect2()
var content =  Rect2()
var corner =  Vector2(-1.0, -1.0)
var side_top =  -1.0
var _info =  Rect2()
var _bars =  Rect2()
var _focus_pull =  0.55
var _focus_zoom =  1.7
var _floor: MeshInstance3D
var _pool: SpotLight3D

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _model: Node3D
var _view: TextureRect
var _lines: Control
var _chips =  {}
var _order: Array[String] = []
var _looks: Array[String] = []
var _marks =  {}
var _slot =  ""
var _hover: Variant = null
var _side: VBoxContainer
var _head: HBoxContainer
var _head_label: Label
var _back: Button
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _list_tag =  ""
var _weapon_rows =  {}
var _stats: Control
var _title: Label
var _sub: Label
var _empty: Label
var _yaw =  YAW_REST
var _pitch =  PITCH_REST
var _zoom =  1.0
var _zoom_to =  1.0
var _center =  Vector3.ZERO
var _focus =  Vector3.ZERO
var _focus_to =  Vector3.ZERO
var _span =  Vector3.ONE
var _dragging =  false
var _moved =  0.0
var _hot =  ""
var _shown =  ""
var _anchors =  {}
var _spin =  0.0
var _thumb_jobs: Array = []
var _stale =  false


func _init() -> void :
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void :
	_vp = SubViewport.new()
	_vp.name = "Stage"
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	_vp.size = Vector2i(1280, 720)
	add_child(_vp)
	_studio(_light_stage(_vp))
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.02
	_cam.far = 20.0
	_vp.add_child(_cam)
	_cam.current = true

	_view = TextureRect.new()
	_view.name = "Preview"
	_view.texture = _vp.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.gui_input.connect(_on_view_input)
	_view.mouse_exited.connect( func() -> void :
		_hot = ""
		_lines.queue_redraw())
	var fade =  Shader.new()
	fade.code = VIGNETTE
	var fade_mat =  ShaderMaterial.new()
	fade_mat.shader = fade
	_view.material = fade_mat
	add_child(_view)

	_frames = Control.new()
	_frames.name = "Frames"
	_frames.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frames.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frames.draw.connect(_draw_frames)
	add_child(_frames)

	_lines = Control.new()
	_lines.name = "Marks"
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_marks)
	add_child(_lines)

	_title = UIStyle.title("", 52)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.clip_text = true
	_title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_sub = UIStyle.label("", _sub_font, UIStyle.TEXT_DIM, 400)
	_sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_sub.clip_text = true
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sub)
	_empty = UIStyle.label("未携带特殊道具", 26, UIStyle.TEXT_DIM, 500)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty.visible = false
	add_child(_empty)

	_stats = Control.new()
	_stats.name = "Stats"
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.draw.connect(_draw_stats)
	add_child(_stats)

	_build_side()

	resized.connect(_layout)
	_rebuild_chips()
	if not _chips.has(_slot):
		_slot = ""
	_fill_list()
	_refresh()
	_layout()


func _build_side() -> void :
	_side = VBoxContainer.new()
	_side.name = "Side"
	_side.add_theme_constant_override("separation", _side_sep)
	add_child(_side)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 10)
	_side.add_child(_head)
	var indent =  Control.new()
	indent.custom_minimum_size.x = PAD - 10.0
	indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(indent)
	_head_label = UIStyle.label("", 22, Color.WHITE, 700)
	_head_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_head_label.clip_text = true
	_head_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head_label.add_theme_font_override("font", UIStyle.display())
	_head_label.custom_minimum_size.y = 37.0
	_head.add_child(_head_label)
	_back = Button.new()
	_back.theme_type_variation = "InkRowButton"
	_back.focus_mode = Control.FOCUS_ALL
	_back.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_back.pressed.connect(select.bind(""))
	_head.add_child(_back)
	_list_scroll = ScrollContainer.new()
	_list_scroll.name = "Options"
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.follow_focus = true
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bar =  _list_scroll.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(SCROLL_BAR, 0)
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for state in [["grabber", 0.16], ["grabber_highlight", 0.3], ["grabber_pressed", 0.4]]:
		var grab =  StyleBoxFlat.new()
		grab.bg_color = Color(1, 1, 1, float(state[1]))
		bar.add_theme_stylebox_override(str(state[0]), grab)
	_side.add_child(_list_scroll)
	var pad =  MarginContainer.new()
	pad.add_theme_constant_override("margin_right", 0)
	pad.add_theme_constant_override("margin_top", 1)
	pad.add_theme_constant_override("margin_bottom", 1)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", _row_gap)
	pad.add_child(_list)


func _studio(env: WorldEnvironment) -> void :
	_vp.transparent_bg = false
	var e =  env.environment
	e.background_color = STUDIO
	e.ambient_light_energy = 0.8
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = STUDIO
	e.fog_light_energy = 1.0
	e.fog_density = 1.0
	e.fog_depth_begin = 4.5
	e.fog_depth_end = 12.0
	for c in _vp.get_children():
		if c is DirectionalLight3D:
			(c as DirectionalLight3D).shadow_enabled = true
			break
	_floor = MeshInstance3D.new()
	var plane =  PlaneMesh.new()
	plane.size = Vector2(40.0, 40.0)
	_floor.mesh = plane
	var mat =  StandardMaterial3D.new()
	mat.albedo_color = Color(0.035, 0.036, 0.042)
	mat.roughness = 0.9
	_floor.material_override = mat
	_vp.add_child(_floor)
	_pool = SpotLight3D.new()
	_pool.spot_range = 4.0
	_pool.spot_angle = 26.0
	_pool.light_energy = 1.4
	_pool.light_color = Color(1.0, 0.96, 0.9)
	_vp.add_child(_pool)


func _light_stage(vp: SubViewport) -> WorldEnvironment:
	var env =  WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.66, 0.74)
	env.environment.ambient_light_energy = 1.05
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	for row: Array in STAGE_LIGHTS:
		var light =  DirectionalLight3D.new()
		light.light_energy = float(row[1])
		light.light_color = row[2]
		vp.add_child(light)
		light.basis = Basis.looking_at((row[0] as Vector3).normalized())
	return env


func _notification(what: int) -> void :
	if what == NOTIFICATION_VISIBILITY_CHANGED and _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED


func stage_left() -> float:
	return minf(_side_w, size.x * 0.24) + _stage_gap


func set_content(r: Rect2) -> void :
	content = r
	_layout()


func set_choices(table: Dictionary, label: String) -> void :
	choices = table
	choice_label = label
	_stale = true


func set_weapon(id: String, mods: String) -> void :
	var same =  id == weapon_id and not _stale
	_stale = false
	weapon_id = id
	build = Gunsmith.clean(id, mods) if id != "" else ""
	_hover = null
	if not same:
		_slot = ""
		_yaw = YAW_REST
		_pitch = PITCH_REST
		_zoom = 1.0
		_zoom_to = 1.0
		_focus = Vector3.ZERO
	if is_inside_tree():
		if not same:
			_rebuild_chips()
		if not same or _slot in Gunsmith.LOOKS:
			_fill_list()
		_refresh()
		_layout()


func set_build(mods: String) -> void :
	var clean =  Gunsmith.clean(weapon_id, mods)
	if clean == build:
		return
	build = clean
	if is_inside_tree():
		if _slot in Gunsmith.LOOKS:
			_fill_list()
		_refresh()


func select(slot: String) -> void :
	_slot = slot if _chips.has(slot) else ""
	_hover = null
	_zoom_to = _focus_zoom if _slot != "" and not (_slot in Gunsmith.LOOKS) else 1.0
	_fill_list()
	_refresh()
	_layout()


func set_locked(on: bool) -> void :
	if locked == on:
		return
	locked = on
	_hover = null
	if is_inside_tree() and _slot != "":
		_fill_list()
		_refresh()


func preview_build() -> String:
	if _slot != "" and _hover != null:
		return Gunsmith.with_part(weapon_id, build, _slot, str(_hover))
	return build


func weapon_row(id: String) -> Button:
	return _weapon_rows.get(id) as Button


func _slots() -> Array[String]:
	var out: Array[String] = []
	for slot: String in Gunsmith.slots_for(weapon_id):
		if not looks_only or slot in Gunsmith.LOOKS:
			out.append(slot)
	return out


func _rebuild_chips() -> void :
	for slot: String in _chips:
		(_chips[slot] as Button).queue_free()
	_chips.clear()
	_order.clear()
	_looks.clear()
	_marks.clear()
	if weapon_id == "":
		return
	var slots =  _slots()
	for slot: String in ROW_ORDER:
		if slot in slots:
			_order.append(slot)
	for slot in slots:
		if slot in Gunsmith.LOOKS:
			_looks.append(slot)
		elif not (slot in _order):
			_order.append(slot)
	for slot in _order + _looks:
		_chips[slot] = _chip(slot)


func _chip(slot: String) -> Button:
	var b =  Button.new()
	b.name = "Chip_" + slot
	b.theme_type_variation = "InkChip"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.visible = slot in _looks
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.draw.connect(_draw_plus.bind(b))
	b.pressed.connect(_on_chip.bind(slot))
	add_child(b)
	return b


func _on_chip(slot: String) -> void :
	select("" if _slot == slot else slot)


func _fill_list() -> void :
	_back.visible = _slot != ""
	if _slot != "":
		_head_label.text = Gunsmith.slot_name(_slot, weapon_id)
		_back.text = Lang.t("返回") if choices.is_empty() else Lang.t("武器列表")
	else:
		_head_label.text = choice_label
	var tag =  "|" + ",".join(choices.keys()) if _slot == "" and not choices.is_empty() else ""
	if tag != "" and tag == _list_tag:
		for id: String in _weapon_rows:
			var row: Button = _weapon_rows[id]
			row.set_pressed_no_signal(id == weapon_id)
			_tint(row.find_child("Name", true, false) as Label, id == weapon_id)
		return
	_list_tag = tag
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_thumb_jobs.clear()
	_weapon_rows.clear()
	_list_scroll.scroll_vertical = 0
	var group =  ButtonGroup.new()
	if _slot == "":
		var groups =  {"": []}
		var names =  {}
		for id: String in choices:
			var c =  ModWeapons.category_of(id)
			var key =  str(c.get("key", ""))
			if not groups.has(key):
				groups[key] = []
				names[key] = str(c.name)
			(groups[key] as Array).append(id)
		for key: String in groups:
			if key != "" and not (groups[key] as Array).is_empty():
				var head =  UIStyle.label(str(names[key]), 14, UIStyle.TEXT_DIM, 700)
				head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				head.custom_minimum_size.y = _group_h
				head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
				_list.add_child(head)
			for id: String in groups[key]:
				var row =  _weapon_row(id, id == weapon_id, group)
				_list.add_child(row)
				_weapon_rows[id] = row
		return
	var current =  Gunsmith.part_in(build, _slot)
	var ids: Array[String] = [""]
	ids.append_array(Gunsmith.options(weapon_id, _slot))
	for id in ids:
		_list.add_child(_row(id, id == current, group))


func _tint(l: Label, on: bool) -> void :
	l.add_theme_color_override("font_color", Color.WHITE if on else UIStyle.TEXT)
	l.add_theme_font_override("font", UIStyle.font(700 if on else 500))


func _option(on: bool, group: ButtonGroup, height: float) -> Button:
	var b =  Button.new()
	b.theme_type_variation = "InkTile"
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, height)
	b.clip_contents = true
	b.z_index = 1 if on else 0
	b.toggled.connect( func(pressed: bool) -> void : b.z_index = 1 if pressed else 0)
	b.mouse_entered.connect( func() -> void : b.z_index = 2)
	b.mouse_exited.connect( func() -> void : b.z_index = 1 if b.button_pressed else 0)
	var row =  HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = _row_pad.x
	row.offset_right = - _row_pad.y
	row.offset_top = _row_pad.z
	row.offset_bottom = - _row_pad.z
	row.add_theme_constant_override("separation", int(_row_pad.w))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	return b


func _weapon_row(id: String, on: bool, group: ButtonGroup) -> Button:
	var b =  _option(on, group, _weapon_h_touch if TouchInput.active else _weapon_h)
	var row =  b.get_node("Row") as HBoxContainer
	var icon =  TextureRect.new()
	icon.custom_minimum_size = Vector2(_icon_w, 0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = ModWeapons.icon(id) if id != "" else null
	icon.modulate = ICON_LIFT
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var name_label =  UIStyle.label(Loadout.display_name(id) if id != "" else Lang.t("无"), _name_font)
	name_label.name = "Name"
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.clip_text = true
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tint(name_label, on)
	row.add_child(name_label)
	b.toggled.connect( func(pressed: bool) -> void :
		_tint(name_label, pressed)
		if pressed:
			weapon_picked.emit(id))
	return b


func _row(id: String, on: bool, group: ButtonGroup) -> Button:
	var b =  _option(on, group, _part_h)
	b.disabled = locked
	var row =  b.get_node("Row") as HBoxContainer
	var icon =  TextureRect.new()
	icon.custom_minimum_size = Vector2(_icon_w, 0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _slot in Gunsmith.LOOKS or Gunsmith.posed(weapon_id, _slot):
		_thumb_jobs.append([icon, Gunsmith.with_part(weapon_id, build, _slot, id)])
	else:
		icon.texture = Gunsmith.icon(id) if id != "" else null
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var name_label =  UIStyle.label(Gunsmith.part_name(id) if id != "" else Gunsmith.slot_none(_slot, weapon_id), _name_font)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tint(name_label, on)
	row.add_child(name_label)
	if id != "" and GunSkin.locked(id):
		row.add_child(Ads.tag(false))
		b.disabled = b.disabled or (Ads.in_game() and not Ads.earns())
	b.toggled.connect( func(pressed: bool) -> void : _tint(name_label, pressed))
	b.mouse_entered.connect(_on_hover.bind(id))
	b.focus_entered.connect(_on_hover.bind(id))
	b.mouse_exited.connect(_on_unhover.bind(id))
	b.pressed.connect(_on_pick.bind(id))
	return b


func _on_hover(id: String) -> void :
	if locked or _slot == WEAPON:
		return
	_hover = id
	_refresh()


func _on_unhover(id: String) -> void :
	if _hover != null and str(_hover) == id:
		_hover = null
		_refresh()


func _on_pick(id: String) -> void :
	if locked or _slot == "" or _slot == WEAPON:
		return
	if GunSkin.locked(id):
		var slot =  _slot
		_repress()
		Ads.unlock_offer(self, GunSkin.ad_key(GunSkin.look_of(id)), Gunsmith.part_name(id), func() -> void :
			if _slot != slot or not is_inside_tree():
				return
			var keep =  _list_scroll.scroll_vertical
			_fill_list()
			_list_scroll.set_deferred("scroll_vertical", keep)
			_on_pick(id)
			_repress())
		return
	var next =  Gunsmith.with_part(weapon_id, build, _slot, id)
	_hover = null
	if next == build:
		_refresh()
		return
	build = next
	_refresh()
	Achievements.modded(_slot)
	changed.emit(build)


func _repress() -> void :
	var ids: Array[String] = [""]
	ids.append_array(Gunsmith.options(weapon_id, _slot))
	var at =  ids.find(Gunsmith.part_in(build, _slot))
	if at >= 0 and at < _list.get_child_count():
		(_list.get_child(at) as Button).button_pressed = true


func _refresh() -> void :
	if _stage == null:
		return
	var has =  weapon_id != ""
	_empty.visible = not has
	_view.visible = has
	_stats.visible = has and FPWeapon.STATS.has(weapon_id)
	_title.visible = has
	_sub.visible = has
	var skin_on =  has and Gunsmith.skin_locked(build)
	if skin_on and _slot in GunSkin.LAYERS:
		select("")
		return
	if has:
		var want =  preview_build()
		var key =  weapon_id + "|" + want
		if key != _shown or _model == null:
			_shown = key
			_build_model(want)
		_title.text = Loadout.display_name(weapon_id)
		var long =  _title.text.length()
		_title.add_theme_font_size_override("font_size", _title_sizes.x if long <= 7 else (_title_sizes.y if long <= 10 else _title_sizes.z))
		var slots =  _slots()
		var parts =  Gunsmith.unpack(build)
		for look: String in Gunsmith.LOOKS:
			slots.erase(look)
			parts.erase(look)
		_sub.text = desc if desc != "" else (Lang.t("无可用配件") if slots.is_empty()\
		else "%s  %d / %d" % [Lang.t("已装配件"), parts.size(), slots.size()])
	elif _model != null:
		_model.queue_free()
		_model = null
		_shown = ""
		_anchors.clear()
	for slot: String in _chips:
		var b: Button = _chips[slot]
		var id =  Gunsmith.part_in(build, slot)
		var look: bool = slot in Gunsmith.LOOKS
		b.text = Gunsmith.slot_name(slot, weapon_id) if look or id == "" else Gunsmith.part_name(id)
		b.add_theme_color_override("font_color", Color.WHITE if look or id != "" else Color(1.0, 1.0, 1.0, 0.62))
		b.tooltip_text = Gunsmith.slot_name(slot, weapon_id) if not look and id != "" else ""
		b.set_meta("filled", id != "" and not look)
		if slot in GunSkin.LAYERS:
			b.disabled = skin_on
			b.modulate.a = LOCKED_ALPHA if skin_on else 1.0
		b.size = Vector2(ceilf(b.get_combined_minimum_size().x), _chip_h_touch if TouchInput.active else _chip_h)
		b.set_pressed_no_signal(slot == _slot)
	_stats.queue_redraw()
	_lines.queue_redraw()


func _make_model(mods: String) -> Node3D:
	var def =  WeaponDef.load_weapon(weapon_id)
	if def == null or def.fp_scene == null:
		return null
	var inst =  def.fp_scene.instantiate()
	var model =  inst.get_node_or_null("FP_Root/" + def.root_name) as Node3D
	if model == null:
		inst.free()
		return null
	model.get_parent().remove_child(model)
	inst.free()
	model.transform = Transform3D.IDENTITY
	for n in model.find_children("*", "Node3D", true, false):
		var node =  n as Node3D
		for key in DroppedWeapon.HIDDEN:
			if node.name.begins_with(key):
				node.visible = false
		if node.name.begins_with("Round_New"):
			node.visible = false
	Gunsmith.dress(model, weapon_id, mods)
	return model


func _bounds(model: Node3D) -> AABB:
	var box =  AABB()
	var first =  true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b =  mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _make_thumb(icon: TextureRect, mods: String) -> void :
	var model =  _make_model(mods)
	if model == null:
		return
	var vp =  SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = THUMB_SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	icon.add_child(vp)
	_light_stage(vp)
	vp.add_child(model)
	var box =  _bounds(model)
	var cam =  Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(box.size.y, box.size.z * float(THUMB_SIZE.y) / float(THUMB_SIZE.x)) * THUMB_FILL
	cam.near = 0.02
	cam.far = 20.0
	vp.add_child(cam)
	cam.global_position = box.get_center() + Vector3(2.0 + box.size.x, 0.0, 0.0)
	cam.look_at(box.get_center(), Vector3.UP)
	cam.current = true
	icon.texture = vp.get_texture()


func _build_model(mods: String) -> void :
	if _model != null:
		_model.queue_free()
		_model = null
	_anchors.clear()
	var model =  _make_model(mods)
	if model == null:
		return
	_stage.add_child(model)
	_model = model
	var box =  _bounds(model)
	_center = box.get_center()
	_span = box.size.max(Vector3.ONE * 0.05)
	if _floor != null:
		_floor.position = Vector3(_center.x, box.position.y - 0.05, _center.z)
		_pool.position = Vector3(_center.x, box.end.y + 1.6, _center.z)
		_pool.basis = Basis.looking_at(Vector3.DOWN, Vector3.FORWARD)
	for slot in _slots():
		if slot in Gunsmith.LOOKS:
			continue
		var s =  Gunsmith.socket(weapon_id, slot)
		var at: Vector3 = s.get("pos", Vector3.ZERO)
		if slot == "magnifier":
			at = Gunsmith.socket(weapon_id, "optic").get("pos", Vector3.ZERO) + MAG_ANCHOR
			if Gunsmith.part_in(mods, "magnifier") != "":
				at = Gunsmith.magnifier_xf(weapon_id, mods) * Vector3(0.0, 0.03, 0.0)
		if slot == "stock":
			at += STOCK_ANCHOR
		var parent =  str(s.get("parent", ""))
		if slot == "mag" and parent != "":
			var node =  model.find_child(parent, true, false) as Node3D
			if node != null:
				at = node.global_position + model.global_basis * (at + Vector3(0.0, -0.05, 0.0))
		_anchors[slot] = at
	_focus_to = _focus_point()
	if _focus == Vector3.ZERO:
		_focus = _focus_to


func _focus_point() -> Vector3:
	if _slot != "" and _anchors.has(_slot):
		return _center.lerp(_anchors[_slot], _focus_pull)
	return _center


func _process(dt: float) -> void :
	if _cam == null or not is_visible_in_tree():
		return
	if not _thumb_jobs.is_empty():
		var job: Array = _thumb_jobs.pop_front()
		if is_instance_valid(job[0]):
			_make_thumb(job[0] as TextureRect, str(job[1]))
	_focus_to = _focus_point()
	var k =  1.0 - exp( - EASE * dt)
	_focus = _focus.lerp(_focus_to, k)
	_zoom = lerpf(_zoom, _zoom_to, k)
	if not _dragging:
		_spin += dt
	var yaw =  _yaw + sin(_spin * 0.35) * 0.03
	var aspect =  float(_vp.size.x) / float(maxi(_vp.size.y, 1))
	var tan_v =  tan(deg_to_rad(FOV) * 0.5)
	var tan_h =  tan_v * aspect
	var wide =  maxf(_span.z, _span.x)
	var dist =  maxf(wide * 0.5 / tan_h * _fit.x, _span.y * 0.5 / tan_v * _fit.y) / _zoom + _span.x
	var shift =  Vector2.ZERO
	if _frame.has_area() and _view.size.y > 0.0:
		var rw =  tan_v * _frame.size.x / _view.size.y
		var rh =  tan_v * _frame.size.y / _view.size.y
		dist = maxf(wide * 0.5 / rw * _fit.x, _span.y * 0.5 / rh * _fit.y) / _zoom + _span.x
		shift = (_frame.get_center() - _view.position - _view.size * 0.5) * (2.0 * dist * tan_v / _view.size.y)
	var dir =  Vector3(cos(_pitch) * cos(yaw), - sin(_pitch), cos(_pitch) * sin(yaw))
	_cam.global_position = _focus + dir * dist
	_cam.look_at(_focus, Vector3.UP)
	_cam.h_offset = - shift.x
	_cam.v_offset = shift.y
	_place_chips()
	_lines.queue_redraw()


func _place_chips() -> void :
	_marks.clear()
	var live =  _model != null and _view.visible and _vp.size.x > 0
	var area =  Rect2(_view.position, _view.size)
	var bound =  _bound if _bound.has_area() else area
	var x =  bound.position.x
	for slot in _looks:
		var lb: Button = _chips[slot]
		lb.position = Vector2(x, bound.end.y - lb.size.y - _look_drop)
		x += lb.size.x + _chip_gap
	if not live:
		for slot in _order:
			(_chips[slot] as Button).visible = false
		return
	var k =  area.size / Vector2(_vp.size)
	var top =  INF
	var bottom =  - INF
	for i in 8:
		var corner =  _center + _span * 0.5 * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		var cy =  area.position.y + _cam.unproject_position(corner).y * k.y
		top = minf(top, cy)
		bottom = maxf(bottom, cy)
	var rows: Array = [[], []]
	for slot in _order:
		var b: Button = _chips[slot]
		if not _anchors.has(slot) or _cam.is_position_behind(_anchors[slot]):
			b.visible = false
			continue
		b.visible = true
		var world: Vector3 = _anchors[slot]
		var at =  area.position + _cam.unproject_position(world) * k
		if not bound.grow(-8.0).has_point(at):
			b.visible = false
			continue
		_marks[slot] = at
		var up: bool = slot in ROW_ABOVE or ( not (slot in ROW_BELOW) and world.y >= _center.y - _span.y * ROW_BIAS)
		var away =  clampf((at.y - top if up else bottom - at.y) + CHIP_CLEAR, _chip_near, CHIP_FAR)
		(rows[0 if up else 1] as Array).append([at.x, at.y - away - b.size.y if up else at.y + away, b])
	var lo =  bound.position.x + 4.0
	var hi =  bound.end.x - 4.0
	var looks_end =  x + 6.0 if not _looks.is_empty() else - INF
	for row: Array in rows:
		row.sort_custom( func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
		var edge =  lo
		for item: Array in row:
			var half =  (item[2] as Button).size.x * 0.5
			item[0] = maxf(float(item[0]), edge + half)
			edge = float(item[0]) + half + _chip_gap
		edge = hi
		for i in range(row.size() - 1, -1, -1):
			var item: Array = row[i]
			var half =  (item[2] as Button).size.x * 0.5
			item[0] = minf(float(item[0]), edge - half)
			edge = float(item[0]) - half - _chip_gap
		for item: Array in row:
			var b =  item[2] as Button
			var bx =  float(item[0]) - b.size.x * 0.5
			var roof =  bound.position.y + CHIP_EDGE
			if bx + b.size.x > _info.position.x and bx < _info.end.x:
				roof = maxf(roof, _info.end.y + 8.0)
			var floor_y =  bound.end.y - (_look_room if bx < looks_end else CHIP_EDGE)
			b.position = Vector2(bx, clampf(float(item[1]), roof, maxf(roof, floor_y - b.size.y)))
		var level =  - INF if row == rows[0] else INF
		for item: Array in row:
			var y =  (item[2] as Button).position.y
			level = maxf(level, y) if row == rows[0] else minf(level, y)
		for item: Array in row:
			(item[2] as Button).position.y = level


func _mark_at(at: Vector2) -> String:
	var best =  ""
	var near =  MARK_HIT
	for slot: String in _marks:
		var d =  (_marks[slot] as Vector2).distance_to(at)
		if d <= near:
			near = d
			best = slot
	return best


func _on_view_input(event: InputEvent) -> void :
	var mb =  event as InputEventMouseButton
	if mb != null:
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_moved = 0.0
			elif _dragging and _moved < CLICK_SLOP:
				var slot =  _mark_at(_view.position + mb.position)
				if slot != "":
					_on_chip(slot)
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_to = clampf(_zoom_to * 1.12, ZOOM_MIN, ZOOM_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_to = clampf(_zoom_to / 1.12, ZOOM_MIN, ZOOM_MAX)
		return
	var mm =  event as InputEventMouseMotion
	if mm == null:
		return
	if _dragging:
		_moved += mm.relative.length()
		_yaw -= mm.relative.x * DRAG
		_pitch = clampf(_pitch - mm.relative.y * DRAG, - PITCH_LIMIT, PITCH_LIMIT)
	var hot =  _mark_at(_view.position + mm.position) if not _dragging or _moved < CLICK_SLOP else ""
	if hot != _hot:
		_hot = hot
		_view.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hot != "" else Control.CURSOR_ARROW
		_lines.queue_redraw()


func _layout() -> void :
	if _view == null:
		return
	var c =  content if content.has_area() else Rect2(Vector2.ZERO, size)
	var side_w =  minf(_side_w, size.x * 0.24)
	var x0 =  side_w + _stage_gap
	var w =  maxf(120.0, c.end.x - x0)
	var stats =  Rect2(x0, c.end.y - _stat_band, w, _stat_band)
	_boxes = [Rect2(0.0, - PANEL_CUT, side_w, size.y + PANEL_CUT * 2.0)]
	var top =  side_top if side_top >= 0.0 else c.position.y + PAD
	_side.position = Vector2(0.0, top)
	_side.size = Vector2(side_w - PANEL_LINE, c.end.y - top - PANEL_LINE)
	var area =  Rect2(x0, c.position.y, w, maxf(80.0, c.size.y - _stat_band - _stat_air))
	_bound = area
	var tr =  corner if corner.x >= 0.0 else Vector2(c.end.x, c.position.y)
	_info = Rect2(tr.x - INFO.x, tr.y, INFO.x, INFO.y)
	_bars = Rect2(x0 + PAD, stats.position.y, w - PAD * 2.0, _stat_band)
	_frame = Rect2(x0, area.position.y + _chip_top, size.x - x0 - PAD, area.size.y - _chip_top - _look_room)
	_view.position = Vector2.ZERO
	_view.size = size
	var scale =  1.0 if size.y <= 900.0 else 900.0 / size.y
	_vp.size = Vector2i(maxi(64, int(size.x * scale)), maxi(64, int(size.y * scale)))
	_stats.position = Vector2.ZERO
	_stats.size = size
	_empty.position = area.position
	_empty.size = area.size
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title.position = _info.position + Vector2(0.0, -8.0)
	_title.size = Vector2(INFO.x, 50.0)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sub.position = _info.position + Vector2(0.0, 44.0)
	_sub.size = Vector2(INFO.x, 22.0)
	_frames.queue_redraw()
	_place_chips()
	_lines.queue_redraw()
	_stats.queue_redraw()


func _draw_frames() -> void :
	for box in _boxes:
		var r =  box.grow( - PANEL_LINE * 0.5)
		var c =  PANEL_CUT
		if r.size.x <= c * 2.0 or r.size.y <= c * 2.0:
			continue
		var left =  r.position.x - c - PANEL_LINE * 2.0 if box.position.x <= 0.0 else r.position.x
		var pts =  PackedVector2Array([Vector2(left + c, r.position.y), Vector2(r.end.x, r.position.y), 
			Vector2(r.end.x, r.end.y - c * 0.75), Vector2(r.end.x - c, r.end.y), Vector2(left, r.end.y), 
			Vector2(left, r.position.y + c * 0.75)])
		_frames.draw_colored_polygon(pts, PANEL_FILL)
		SlantButton.edge(_frames, pts, Color.WHITE, PANEL_LINE)


func _draw_marks() -> void :
	for slot: String in _marks:
		var b: Button = _chips.get(slot)
		if b == null or not b.visible:
			continue
		var at: Vector2 = _marks[slot]
		var on =  slot == _slot
		var hot =  slot == _hot or b.is_hovered()
		var rect =  Rect2(b.position, b.size)
		var tip =  Vector2(rect.position.x + 17.0, rect.end.y if rect.end.y < at.y else rect.position.y)
		if not rect.has_point(at):
			_lines.draw_line(tip, at, Color(1, 1, 1, 0.9 if on else (0.6 if hot else 0.3)), 1.5 if on else 1.0, true)
		_lines.draw_circle(at, 6.0 if on or hot else 4.5, Color(0.0, 0.0, 0.0, 0.7))
		_lines.draw_circle(at, 3.5 if on or hot else 2.5, Color.WHITE)


func _draw_plus(b: Button) -> void :
	var c =  Vector2(17.0, b.size.y * 0.5)
	var col =  Color.BLACK if b.button_pressed else Color.WHITE
	b.draw_arc(c, 9.0, 0.0, TAU, 32, col, 1.6, true)
	if b.get_meta("filled", false):
		b.draw_circle(c, 4.5, col)
	else:
		b.draw_line(c - Vector2(4.5, 0.0), c + Vector2(4.5, 0.0), col, 1.6, true)
		b.draw_line(c - Vector2(0.0, 4.5), c + Vector2(0.0, 4.5), col, 1.6, true)


func _draw_stats() -> void :
	if weapon_id == "":
		return
	var font =  UIStyle.font(500)
	var bold =  UIStyle.font(700)
	var base =  Gunsmith.summary(weapon_id, "")
	var now =  Gunsmith.summary(weapon_id, preview_build())
	var stats: Dictionary = FPWeapon.STATS.get(weapon_id, {})
	_draw_info(base, now, bold)
	_draw_bars(base, now, stats, font)


func _draw_info(base: Dictionary, now: Dictionary, bold: Font) -> void :
	var items =  [[0, str(int(now.mag)), int(now.mag) - int(base.mag)], 
		[1, _zoom_text(now), float(now.zoom_hi) - float(base.zoom_hi)], 
		[2, "%.2f kg" % float(now.kg), float(base.kg) - float(now.kg)]]
	var x =  _info.end.x
	var y =  _info.position.y + 94.0
	for i in range(items.size() - 1, -1, -1):
		var item: Array = items[i]
		var delta =  float(item[2])
		var color =  Color.WHITE if absf(delta) < 0.005 else (GAIN if delta > 0.0 else LOSS)
		var tw =  bold.get_string_size(str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, _num_font.y).x
		x -= tw
		_stats.draw_string(bold, Vector2(x, y), str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, _num_font.y, color)
		x -= 6.0 + ICON
		_draw_icon(int(item[0]), Vector2(x + ICON * 0.5, y - _num_font.y * 0.36), ICON, Color(1, 1, 1, 0.85))
		x -= 22.0


func _draw_icon(kind: int, c: Vector2, s: float, col: Color) -> void :
	match kind:
		0:
			_stats.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.18, -0.1) * s, c + Vector2(0.18, -0.1) * s, 
				c + Vector2(0.1, -0.36) * s, c + Vector2(0.0, -0.5) * s, c + Vector2(-0.1, -0.36) * s]), col)
			_stats.draw_rect(Rect2(c + Vector2(-0.18, -0.04) * s, Vector2(0.36, 0.44) * s), col)
			_stats.draw_rect(Rect2(c + Vector2(-0.22, 0.42) * s, Vector2(0.44, 0.08) * s), col)
		1:
			_stats.draw_arc(c, 0.4 * s, 0.0, TAU, 32, col, 1.8, true)
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				_stats.draw_line(c + d * 0.14 * s, c + d * 0.52 * s, col, 1.6, true)
		_:
			_stats.draw_arc(c + Vector2(0.0, -0.3) * s, 0.15 * s, 0.0, TAU, 24, col, 1.8, true)
			_stats.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.26, -0.12) * s, c + Vector2(0.26, -0.12) * s, 
				c + Vector2(0.4, 0.48) * s, c + Vector2(-0.4, 0.48) * s]), col)


func _draw_bars(base: Dictionary, now: Dictionary, stats: Dictionary, font: Font) -> void :
	var n =  STAT_ROWS.size()
	var bw =  (_bars.size.x - _stat_gap * (n - 1)) / n
	var y =  _bars.position.y
	for i in n:
		var row: Array = STAT_ROWS[i]
		var key =  str(row[0])
		var a =  _bar(key, base, stats)
		var b =  _bar(key, now, stats)
		var x =  _bars.position.x + (bw + _stat_gap) * i
		_stats.draw_string(font, Vector2(x, y + _stat_text), Lang.t(str(row[1])), HORIZONTAL_ALIGNMENT_LEFT, bw, _stat_font, UIStyle.TEXT)
		_stats.draw_rect(Rect2(x, y + _stat_bar.x, bw, _stat_bar.y), Color(1, 1, 1, 0.08))
		_stats.draw_rect(Rect2(x, y + _stat_bar.x, bw * minf(a, b), _stat_bar.y), Color(0.86, 0.88, 0.91, 0.9))
		if absf(b - a) > 0.004:
			_stats.draw_rect(Rect2(x + bw * minf(a, b), y + _stat_bar.x, bw * absf(b - a), _stat_bar.y), GAIN if b > a else LOSS)


func _zoom_text(s: Dictionary) -> String:
	var lo =  float(s.zoom_lo)
	var hi =  float(s.zoom_hi)
	if is_equal_approx(lo, hi):
		return "%s×" % _num(lo)
	return "%s–%s×" % [_num(lo), _num(hi)]


func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


func _bar(key: String, s: Dictionary, stats: Dictionary) -> float:
	match key:
		"recoil":
			return clampf((float(s.recoil) - 0.45) / 1.25, 0.04, 1.0)
		"ads":
			return clampf(0.115 / float(s.ads_time), 0.04, 1.0)
		"handling":
			return clampf(float(s.handling) - 0.32, 0.04, 1.0)
		"reload":
			return clampf(float(s.reload) - 0.32, 0.04, 1.0)
		"hip":
			return clampf(1.0 - float(stats.get("spread", 0.01)) / float(s.hip) * 38.0, 0.04, 1.0)
		"steady":
			return clampf(float(s.steady) * 0.68, 0.04, 1.0)
	return 0.5
