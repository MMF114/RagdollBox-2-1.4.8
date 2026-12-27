class_name DancePanel
extends MenuPage

const LIST_WIDTH =  452
const SIDE_WIDTH =  470
const COLS =  3
const CARD =  Vector2(140, 138)
const CARD_GAP =  12
const CARD_BEVEL =  40.0
const WHEEL_SIZE =  420.0
const SPIN_RATE =  0.01
const EASE =  6.0
const CAM_YAW =  0.32
const FRAME_H =  2.5
const FILL =  0.78
const BLEND =  0.3

var _avatar: PlayerAvatar
var _cam: Camera3D
var _stage_at =  Vector3.ZERO
var _stage: Control
var _cards: Array[Button] = []
var _badges: Array[Label] = []
var _group =  ButtonGroup.new()
var _pick =  -1
var _title: Label
var _length: Label
var _wheel: Control
var _hover =  -1
var _pops: Array[float] = []
var _font: Font
var _font_bold: Font
var _spin =  0.0
var _aim =  Vector3.ZERO
var _dist =  4.0
var _snap =  true
var _t =  0.0


func setup(avatar: PlayerAvatar, cam: Camera3D, stage_at: Vector3) -> void :
	_avatar = avatar
	_cam = cam
	_stage_at = stage_at


func _ready() -> void :
	_build_page("个性化")
	_font = UIStyle.font(500)
	_font_bold = UIStyle.font(800)
	_pops.resize(Dances.SLOTS)
	_pops.fill(0.0)
	var wash =  get_node_or_null("Wash")
	if wash != null:
		remove_child(wash)
		wash.queue_free()
	var left =  UIStyle.wash(0.34, 0.5, 0.86, 0.0, "WashLeft")
	add_child(left)
	move_child(left, 0)
	var right =  UIStyle.wash(0.4, 0.55, 0.88, 0.0, "WashRight")
	right.flip_h = true
	right.anchor_left = 0.6
	right.anchor_right = 1.0
	add_child(right)
	move_child(right, 1)

	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)

	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(scroll)
	var grid =  GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	scroll.add_child(grid)
	for i in Dances.count():
		grid.add_child(_card(i))

	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_stage.gui_input.connect(_on_stage_input)
	row.add_child(_stage)

	var side =  VBoxContainer.new()
	side.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	side.add_theme_constant_override("separation", 0)
	row.add_child(side)
	_title = UIStyle.label("", 34, Color.WHITE, 700)
	side.add_child(_title)
	_length = UIStyle.label("", 20, UIStyle.TEXT, 600)
	side.add_child(_length)
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	side.add_child(gap)
	side.add_child(UIStyle.rule())
	var head =  HBoxContainer.new()
	var head_pad =  MarginContainer.new()
	head_pad.add_theme_constant_override("margin_top", 16)
	head_pad.add_child(head)
	side.add_child(head_pad)
	var wl =  UIStyle.label("轮盘", 22, Color.WHITE, 700)
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(wl)
	head.add_child(UIStyle.label(Keys.short("dance"), 18, UIStyle.ACCENT, 700))
	_wheel = Control.new()
	_wheel.name = "WheelSlots"
	_wheel.custom_minimum_size = Vector2(WHEEL_SIZE, WHEEL_SIZE)
	_wheel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	_wheel.draw.connect(_draw_wheel)
	_wheel.gui_input.connect(_on_wheel_input)
	_wheel.mouse_exited.connect( func() -> void :
		_hover = -1
		_wheel.queue_redraw())
	side.add_child(_wheel)

	var reset =  slant("Reset", "还原默认", "restart.svg", Vector2(210.0, SLANT_FOOT.y))
	reset.pressed.connect( func() -> void :
		Dances.reset()
		_refresh())
	footer_left.add_child(reset)
	slant_back()
	hide()


func _card(i: int) -> Button:
	var b =  SlantButton.new()
	b.name = "Dance%d" % i
	b.bevel = CARD_BEVEL
	b.grow_from_left = false
	b.toggle_mode = true
	b.button_group = _group
	b.custom_minimum_size = CARD
	var icon =  TextureRect.new()
	icon.name = "Icon"
	icon.texture = Dances.icon(i)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.anchor_right = 1.0
	icon.offset_left = 18.0
	icon.offset_right = -18.0
	icon.offset_top = 10.0
	icon.offset_bottom = CARD.y - 40.0
	b.add_child(icon)
	var cap =  UIStyle.label(Dances.title(i), 16, Color.WHITE, 600)
	cap.name = "Text"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap.clip_text = true
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.anchor_top = 1.0
	cap.anchor_right = 1.0
	cap.anchor_bottom = 1.0
	cap.offset_left = 8.0
	cap.offset_right = -18.0
	cap.offset_top = -38.0
	cap.offset_bottom = -10.0
	b.add_child(cap)
	var badge =  UIStyle.label("", 15, Color(0.08, 0.07, 0.05), 800)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.custom_minimum_size = Vector2(24, 24)
	badge.position = Vector2(CARD.x - 32.0, 8.0)
	badge.size = Vector2(24, 24)
	var sb =  StyleBoxFlat.new()
	sb.bg_color = UIStyle.ACCENT
	badge.add_theme_stylebox_override("normal", sb)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(badge)
	b.toggled.connect( func(on: bool) -> void :
		if on:
			_select(i))
	_cards.append(b)
	_badges.append(badge)
	return b


func _opening() -> void :
	_spin = 0.0
	_snap = true
	var first =  Dances.slot(0)
	_pick = -1
	_refresh()
	var i =  first if Dances.valid(first) else 0
	if _cards[i].button_pressed:
		_select(i)
	else:
		_cards[i].button_pressed = true
	_place_camera(1.0)


func _closing() -> void :
	Dances.save()
	if _avatar != null:
		_avatar.position = _stage_at
		_avatar.rotation.y = 0.0
		_head_free(false)
		if _avatar.anim != null and _avatar.anim.has_animation("stand"):
			_avatar.anim.play("stand", BLEND)
	if _cam != null:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0


func _head_free(on: bool) -> void :
	if _avatar != null and _avatar.head_look != null:
		_avatar.head_look.set("weight", 0.0 if on else 1.0)


func _initial_focus() -> Control:
	return _cards[maxi(_pick, 0)]


func _select(i: int) -> void :
	_pick = i
	_title.text = Dances.title(i)
	var a: Animation = _avatar.anim.get_animation(Dances.clip(i)) if _avatar != null and _avatar.anim != null\
	and _avatar.anim.has_animation(Dances.clip(i)) else null
	var secs =  a.length if a != null else 0.0
	_length.text = "%s  %d:%02d" % [Lang.t("时长"), int(secs) / 60, int(secs) % 60]
	if a != null:
		_head_free(true)
		_avatar.anim.play(Dances.clip(i), BLEND)
		_avatar.anim.seek(0.0, true)
	_wheel.queue_redraw()


func _refresh() -> void :
	var slots =  Dances.slots()
	for i in _badges.size():
		var at =  slots.find(i)
		_badges[i].text = str(at + 1) if at >= 0 else ""
		_badges[i].visible = at >= 0
	_wheel.queue_redraw()


func _on_wheel_input(event: InputEvent) -> void :
	var c =  _wheel.size * 0.5
	var outer =  _outer()
	if event is InputEventMouseMotion:
		var off =  (event as InputEventMouseMotion).position - c
		var pick =  -1
		if off.length() >= outer * DanceWheel.INNER_K and off.length() <= outer * (1.0 + DanceWheel.POP):
			var n =  Dances.SLOTS
			pick = posmod(roundi((off.angle() - DanceWheel.angle_of(0, n)) / (TAU / n)), n)
		if pick != _hover:
			_hover = pick
			if pick >= 0:
				UISound.play("ui_hover")
			_wheel.queue_redraw()
	elif event is InputEventMouseButton:
		var mb =  event as InputEventMouseButton
		if not mb.pressed or _hover < 0:
			return
		var held =  Dances.slot(_hover)
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			Dances.set_slot(_hover, -1)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if not Dances.valid(_pick):
				if Dances.valid(held):
					_cards[held].button_pressed = true
			elif held == _pick:
				Dances.set_slot(_hover, -1)
			else:
				Dances.set_slot(_hover, _pick)
		else:
			return
		UISound.play("ui_toggle")
		_refresh()
		_wheel.accept_event()


func _outer() -> float:
	return minf(_wheel.size.x, _wheel.size.y) * 0.5 / (1.0 + DanceWheel.POP + 0.08)


func _draw_wheel() -> void :
	var c =  _wheel.size * 0.5
	var outer =  _outer()
	var slots =  Dances.slots()
	DanceWheel.paint(_wheel, c, outer, slots, _hover, _pick, 1.0, _pops, _font, _font_bold, false, _t, false)
	var inner =  outer * DanceWheel.INNER_K
	var word =  ""
	if _hover >= 0:
		word = Dances.title(slots[_hover]) if Dances.valid(slots[_hover]) else Lang.t("空")
	else:
		var used =  0
		for s in slots:
			if s >= 0:
				used += 1
		word = "%d / %d" % [used, Dances.SLOTS]
	var cs =  int(inner * 0.22)
	_wheel.draw_string(_font_bold, Vector2(c.x - inner, c.y + cs * 0.36), word, HORIZONTAL_ALIGNMENT_CENTER, 
		inner * 2.0, cs, Color.WHITE)


func _on_stage_input(event: InputEvent) -> void :
	var m =  event as InputEventMouseMotion
	if m != null and (m.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_spin += m.relative.x * SPIN_RATE
		accept_event()


func _process(dt: float) -> void :
	if not visible:
		return
	_t += dt
	var moving =  false
	for i in _pops.size():
		var want =  1.0 if i == _hover else 0.0
		var v =  _pops[i] + (want - _pops[i]) * minf(1.0, DanceWheel.POP_RATE * dt)
		if absf(v - want) < 0.002:
			v = want
		moving = moving or v != _pops[i]
		_pops[i] = v
	if moving or Dances.valid(_pick):
		_wheel.queue_redraw()
	_travel()
	_place_camera(1.0 - exp( - EASE * dt))


func _travel() -> void :
	if _avatar == null or _avatar.anim == null:
		return
	_avatar.rotation.y = _spin
	var clip =  _avatar.anim.current_animation
	var a =  _avatar.anim.get_animation(clip) if clip != "" else null
	var off =  Vector3.ZERO
	if a != null and a.has_meta("root_travel") and a.length > 0.0:
		var tr: PackedVector3Array = a.get_meta("root_travel")
		if tr.size() > 1:
			var f =  clampf(_avatar.anim.current_animation_position / a.length, 0.0, 1.0) * float(tr.size() - 1)
			var i =  int(floor(f))
			var j =  mini(i + 1, tr.size() - 1)
			off = tr[i].lerp(tr[j], f - float(i))
	_avatar.position = _stage_at + _avatar.basis * off


func _place_camera(k: float) -> void :
	if _cam == null or _avatar == null:
		return
	var view =  get_viewport_rect().size
	if _stage == null or view.x <= 0.0 or view.y <= 0.0:
		return
	var r =  _stage.get_global_rect()
	var t =  tan(deg_to_rad(_cam.fov) * 0.5)
	var want_aim =  Vector3(_avatar.position.x, _stage_at.y + FRAME_H * 0.42, _avatar.position.z)
	var want_d: float = FRAME_H * 0.5 / (t * FILL * maxf(r.size.y, view.y * 0.5) / view.y)
	if _snap:
		_aim = want_aim
		_dist = want_d
		_snap = false
	else:
		_aim = _aim.lerp(want_aim, k * 0.5)
		_dist = lerpf(_dist, want_d, k)
	_cam.global_position = _aim + Vector3(sin(CAM_YAW) * _dist, 0.1 * _dist, cos(CAM_YAW) * _dist)
	_cam.look_at(_aim)
	var c =  r.get_center() if r.size.x > 0.0 else view * 0.5
	var nx =  c.x / view.x * 2.0 - 1.0
	var ny =  1.0 - c.y / view.y * 2.0
	_cam.h_offset = - nx * _dist * t * view.x / view.y
	_cam.v_offset = - ny * _dist * t
