







class_name WeaponHUD
extends CanvasLayer

var player: Player



const BAR_LEN =  6.0
const GAP_MIN =  3.0
const BAR_GROW =  0.1
const BAR_MAX =  12.0
const HOLD_TIME =  0.18
const SETTLE_HZ =  5.0
const SETTLE_ZETA =  0.45
const SHOT_KICK =  240.0
const SHOT_SPREAD =  Vector4(1.0, 1.4, 1.0, 0.8)
const SHOT_LEN =  4.0
const FLASH_TIME =  0.12
const ALPHA =  0.85
const STAMINA_W =  160.0
const STAMINA_H =  4.0
const STAMINA_BG =  Color(0.0, 0.0, 0.0, 0.35)
const STAMINA_EASE =  12.0
const STAMINA_Y =  44.0
const STAMINA_HOLD =  1.0
const STAMINA_FADE =  4.0
const STAMINA_LOCKED =  Color(0.86, 0.32, 0.26)

var _cross: Control
var _bars: Array[ColorRect] = []
var _ring: ShotgunCross
var _mark: FpsHitMarker
var _ext =  Vector4(GAP_MIN, GAP_MIN, GAP_MIN, GAP_MIN)
var _hold =  Vector4.ZERO
var _vel =  Vector4.ZERO
var _flash =  0.0
var _live =  false
var _seen_item: FPItem
var _seen_shots =  0
var _center =  Vector2.ZERO
var _ammo: Label
var _ammo_box: HBoxContainer

var _hint: HintText
var _getup: GetUpPrompt
var _stam: ColorRect
var _stam_fill: ColorRect
var _stam_a =  0.0
var _stam_shown =  0.0


func _ready() -> void :
	layer = 90


	process_priority = 100

	_cross = Control.new()
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cross)
	for i in range(4):
		var bar =  ColorRect.new()
		bar.color = Color(1, 1, 1, ALPHA)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(bar)
		_bars.append(bar)
	_layout_bars(GameSettings.crosshair)
	_ring = ShotgunCross.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	_cross.add_child(_ring)
	_mark = FpsHitMarker.new()
	add_child(_mark)



	var touch =  TouchInput.active
	_ammo_box = HBoxContainer.new()
	_ammo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ammo_box.add_theme_constant_override("separation", 10)
	_ammo_box.set_anchors_preset(Control.PRESET_TOP_RIGHT if touch else Control.PRESET_BOTTOM_RIGHT)
	_ammo_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ammo_box.grow_vertical = Control.GROW_DIRECTION_END if touch else Control.GROW_DIRECTION_BEGIN
	_ammo_box.position = Vector2(-24, 20 + (74 if Net.active() else 0)) if touch else Vector2(-24, -24)
	add_child(_ammo_box)
	_ammo = Label.new()
	_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo.add_theme_font_override("font", UIStyle.display())
	_ammo.add_theme_font_size_override("font_size", 34)
	_ammo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_ammo.add_theme_constant_override("outline_size", 6)
	_ammo_box.add_child(_ammo)

	var grab_icon =  GrabIcon.new()
	grab_icon.name = "GrabIcon"
	grab_icon.player = player
	add_child(grab_icon)

	var door_prompt =  DoorPrompt.new()
	door_prompt.name = "DoorPrompt"
	door_prompt.player = player
	add_child(door_prompt)

	var slots =  WeaponSlots.new()
	slots.name = "WeaponSlots"
	slots.player = player
	add_child(slots)

	var hints =  KeyHints.new()
	hints.name = "KeyHints"
	hints.player = player
	add_child(hints)

	var body =  BodyHud.new()
	body.name = "BodyHud"
	body.player = player
	add_child(body)

	_getup = GetUpPrompt.new()
	_getup.name = "GetUpPrompt"
	add_child(_getup)

	_stam = ColorRect.new()
	_stam.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_stam.offset_left = - STAMINA_W * 0.5
	_stam.offset_right = STAMINA_W * 0.5
	_stam.offset_top = - STAMINA_Y
	_stam.offset_bottom = - STAMINA_Y + STAMINA_H
	_stam.color = STAMINA_BG
	_stam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stam.visible = false
	add_child(_stam)
	_stam_fill = ColorRect.new()
	_stam_fill.color = UIStyle.TEXT
	_stam_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stam_fill.size = Vector2(STAMINA_W, STAMINA_H)
	_stam.add_child(_stam_fill)

	_hint = HintText.new()
	_hint.name = "HintText"
	_hint.player = player
	add_child(_hint)


func _process(delta: float) -> void :
	var pc =  player != null and ( not TouchInput.active or Gamepad.active)
	_getup.getup = pc and player.can_stand_up()
	_getup.fly = pc and player.can_take_off()
	_hint.player = player

	_tick_stamina(delta)

	var w: FPItem = player.weapon if player != null else null
	var show =  w != null and w.equipped and w.visible and not player.is_down()
	_ammo_box.visible = show and w is FPToolGun
	if _ammo_box.visible:
		_ammo.text = w.hud_text()
	if player != null and player.seat != null and player.seat.driver() and player.seat.alive():
		var car =  player.seat.car
		_ammo_box.visible = true
		_ammo.text = "%d km/h  %s" % [roundi(car.speed_kmh()), "R" if car.gear < 0 else str(car.gear)]

	var cam =  player.view_camera() if player != null else null
	_place_mark(cam, w)
	var cross =  show and cam != null and w.shows_crosshair() and not cam.is_position_behind(w.aim_point)
	if cross:
		var p =  cam.unproject_position(w.aim_point)
		var worn =  player.bodycam != null and cam == player.bodycam.cam
		if worn:
			p = player.bodycam.to_screen(p)
		var rect =  get_viewport().get_visible_rect()
		cross = rect.has_point(p)
		_cross.position = p

		var px =  rect.size.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
		if worn:
			px *= player.bodycam.center_scale()
		var style =  GameSettings.crosshair
		var pattern =  _pattern(w)
		var ring =  pattern > 0.0
		_ring.visible = ring
		for bar in _bars:
			bar.visible = not ring
		var raw =  w.spread_extents()
		var s =  (raw.x + raw.z) * 0.5
		var k =  Vector2((raw.x - raw.z) * 0.5, (raw.y - raw.w) * 0.5)
		if style == 2:
			_center = _center.lerp(k, 1.0 - exp( - delta / 0.1)) if _live else k
			var rs =  s + (k - _center).length()
			raw = Vector4(rs, rs, rs, rs)
			_cross.position = p + Vector2(tan(_center.x), - tan(_center.y)) * px
		elif style != 0:
			var m =  maxf(maxf(raw.x, raw.y), maxf(raw.z, raw.w))
			raw = Vector4(m, m, m, m)
		var want =  Vector4()
		for i in 4:
			want[i] = maxf(ShotgunCross.R_MIN if ring else GAP_MIN, tan(clampf(raw[i] + pattern, 0.0, 1.2)) * px)
		if ring:
			var r =  maxf(maxf(want.x, want.y), maxf(want.z, want.w))
			want = Vector4(r, r, r, r)
		_animate(delta, w, want, style)
		if ring:
			_ring.modulate.a = lerpf(1.0, 1.0 / ALPHA, _flash)
			_ring.set_radius(_ext.x)
		else:
			_layout_bars(style)
	else:
		_live = false
	_cross.visible = cross


func _place_mark(cam: Camera3D, w: FPItem) -> void :
	var rect =  get_viewport().get_visible_rect()
	var at =  rect.size * 0.5
	if cam != null and w != null and w.equipped and not cam.is_position_behind(w.aim_point):
		var p =  cam.unproject_position(w.aim_point)
		if player.bodycam != null and cam == player.bodycam.cam:
			p = player.bodycam.to_screen(p)
		if rect.has_point(p):
			at = p
	_mark.position = at


func _animate(dt: float, w: FPItem, want: Vector4, style: int) -> void :
	var shots =  w.shot_count()
	if not _live or w != _seen_item:
		_ext = want
		_hold = want
		_vel = Vector4.ZERO
		_flash = 0.0
		_seen_item = w
		_seen_shots = shots
		_live = true
		return
	var fresh =  shots != _seen_shots
	_seen_shots = shots
	var fade =  exp( - dt / HOLD_TIME)
	for i in 4:
		_hold[i] = want[i] if want[i] >= _hold[i] else want[i] + (_hold[i] - want[i]) * fade
	if fresh:
		var power =  clampf((w as FPWeapon).shot_power(), 0.3, 1.8) if w is FPWeapon else 1.0
		_vel += (SHOT_SPREAD if style == 0 else Vector4.ONE) * SHOT_KICK * power
		_flash = 1.0 if style == 0 else 0.0
	_flash = maxf(0.0, _flash - dt / FLASH_TIME)
	var om =  TAU * SETTLE_HZ
	var n =  maxi(1, ceili(dt * 240.0))
	var h =  dt / n
	for _s in n:
		for i in 4:
			_vel[i] += (om * om * (_hold[i] - _ext[i]) - 2.0 * SETTLE_ZETA * om * _vel[i]) * h
			_ext[i] += _vel[i] * h
			if _ext[i] < _hold[i]:
				_ext[i] = _hold[i]
				_vel[i] = maxf(_vel[i], 0.0)


func _pattern(w: FPItem) -> float:
	var g =  w as FPWeapon
	if g == null or int(g.stats.get("pellets", 1)) < 2:
		return 0.0
	return float(g.stats.get("pellet_spread", 0.0))


func _tick_stamina(dt: float) -> void :
	var st: PlayerStamina = player.stamina if player != null else null
	var want =  0.0
	if st != null and player.role == Player.Role.LOCAL and not player.is_dead()\
	and (st.air < 0.999 or st.spent_t < STAMINA_HOLD):
		want = 1.0
	_stam_a = move_toward(_stam_a, want, dt * STAMINA_FADE)
	var was =  _stam.visible
	_stam.visible = _stam_a > 0.0 and st != null
	if not _stam.visible:
		return
	_stam.modulate.a = _stam_a
	var air =  clampf(st.air, 0.0, 1.0)
	_stam_shown = air if not was else lerpf(_stam_shown, air, 1.0 - exp( - STAMINA_EASE * dt))
	_stam_fill.size = Vector2(roundf(STAMINA_W * _stam_shown), STAMINA_H)
	_stam_fill.color = STAMINA_LOCKED if st.locked else UIStyle.TEXT


func _layout_bars(style: int) -> void :
	var a =  lerpf(ALPHA, 1.0, _flash)
	for i in 4:
		var e =  _ext[i]
		var l =  (BAR_LEN + minf(e * BAR_GROW, BAR_MAX - BAR_LEN) + SHOT_LEN * _flash) if style == 0 else BAR_LEN
		var bar =  _bars[i]
		bar.color.a = a
		match i:
			0:
				bar.position = Vector2(e, -1.0)
				bar.size = Vector2(l, 2.0)
			1:
				bar.position = Vector2(-1.0, - e - l)
				bar.size = Vector2(2.0, l)
			2:
				bar.position = Vector2( - e - l, -1.0)
				bar.size = Vector2(l, 2.0)
			3:
				bar.position = Vector2(-1.0, e)
				bar.size = Vector2(2.0, l)


class ShotgunCross extends Control:
	const NAMES =  ["圆环", "四角", "四点", "经典"]
	const R_MIN =  10.0
	const ARC =  0.5
	const WIDTH =  2.0
	const DOT =  1.6
	const TICK =  4.0
	const COLOR =  Color(1, 1, 1, 0.85)
	const LINE =  1.5
	const SHADE =  Color(0, 0, 0, 0.4)
	const SHADE_W =  1.5
	const CORNER =  0.38
	const PIP =  2.0

	var _r =  0.0
	var style =  -1

	func set_radius(r: float) -> void :
		var st =  GameSettings.shotgun_cross
		if absf(r - _r) < 0.05 and st == style:
			return
		_r = r
		style = st
		queue_redraw()

	func _draw() -> void :
		match style:
			0:
				_dot()
				draw_arc(Vector2.ZERO, _r, 0.0, TAU, 64, SHADE, LINE + SHADE_W * 2.0, true)
				draw_arc(Vector2.ZERO, _r, 0.0, TAU, 64, COLOR, LINE, true)
			1:
				_dot()
				var leg =  clampf(_r * CORNER, 4.0, 14.0)
				var c =  _r * 0.7071
				for pass_i in 2:
					var col =  SHADE if pass_i == 0 else COLOR
					var w =  LINE + SHADE_W * 2.0 if pass_i == 0 else LINE
					for i in 4:
						var sx =  1.0 if i == 0 or i == 3 else -1.0
						var sy =  1.0 if i < 2 else -1.0
						var at =  Vector2(c * sx, c * sy)
						draw_polyline(PackedVector2Array([at - Vector2(leg * sx, 0.0), at, at - Vector2(0.0, leg * sy)]), 
							col, w, true)
			2:
				_dot()
				for i in 4:
					var d =  Vector2.from_angle(PI * 0.5 * i) * _r
					draw_circle(d, PIP + SHADE_W, SHADE, true, -1.0, true)
					draw_circle(d, PIP, COLOR, true, -1.0, true)
			_:
				draw_circle(Vector2.ZERO, DOT, COLOR, true, -1.0, true)
				for i in 4:
					var mid =  PI * 0.25 + PI * 0.5 * i
					draw_arc(Vector2.ZERO, _r, mid - ARC, mid + ARC, 16, COLOR, WIDTH, true)
					var d =  Vector2.from_angle(PI * 0.5 * i)
					draw_line(d * (_r - TICK * 0.5), d * (_r + TICK), COLOR, WIDTH, true)

	func _dot() -> void :
		draw_circle(Vector2.ZERO, DOT + SHADE_W, SHADE, true, -1.0, true)
		draw_circle(Vector2.ZERO, DOT, COLOR, true, -1.0, true)


class ReloadIcon extends Control:
	const TURN =  1.1
	const SWEEP =  4.9
	const WIDTH =  3.0
	const OUTLINE =  2.5

	var _a =  0.0

	func turn(dt: float) -> void :
		_a = fmod(_a + TAU * TURN * dt, TAU)
		queue_redraw()

	func _draw() -> void :
		paint(self, size * 0.5, minf(size.x, size.y) * 0.5 - WIDTH - OUTLINE, _a)

	static func paint(ci: CanvasItem, c: Vector2, r: float, a: float, width: float = WIDTH, outline: float = OUTLINE) -> void :
		var a1 =  a + SWEEP
		var tip =  c + Vector2.from_angle(a1) * r
		var fwd =  Vector2.from_angle(a1 + PI * 0.5)
		var out =  Vector2.from_angle(a1)
		var head =  PackedVector2Array([tip + fwd * r * 0.62, tip + out * r * 0.55, tip - out * r * 0.55])
		var dark =  Color(0, 0, 0, 0.85)
		ci.draw_arc(c, r, a, a1, 32, dark, width + outline * 2.0, true)
		var grown =  PackedVector2Array()
		var mid =  (head[0] + head[1] + head[2]) / 3.0
		for v in head:
			grown.append(mid + (v - mid) * 1.45)
		ci.draw_colored_polygon(grown, dark)
		ci.draw_arc(c, r, a, a1, 32, Color.WHITE, width, true)
		ci.draw_colored_polygon(head, Color.WHITE)
