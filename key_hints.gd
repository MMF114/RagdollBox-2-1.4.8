class_name KeyHints
extends Control

const MARGIN =  24.0
const ABOVE_AMMO =  54.0
const GAP =  10.0
const LABEL_ALPHA =  0.82
const OUTLINE =  5
const ROW_GAP =  4.0

var player: Player

var _font: Font
var _shown: Array = []


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = UIStyle.display()
	get_viewport().size_changed.connect(queue_redraw)


func _process(_dt: float) -> void :
	var ok =  player != null and is_instance_valid(player)
	var live =  (GameSettings.key_hints or (ok and (player.zhold != ZombieHold.Kind.NONE or ChokeHold.of(player) != null))) and ( not TouchInput.active or Gamepad.active) and ok
	visible = live
	var rows: Array = _rows() if live else []
	if live and Gamepad.active:
		rows = _pad_rows(rows)
	if rows != _shown:
		_shown = rows
		queue_redraw()


func _rows() -> Array:
	var main =  player.get_parent()
	var timed =  main != null and main.has_method("time_controls") and bool(main.time_controls())
	var freecam: bool = main != null and main.get("_freecam_active") == true
	var out: Array = []
	if player.zhold != ZombieHold.Kind.NONE or ChokeHold.struggling(player):
		return [[Keys.short("jump"), Lang.t("连按挣脱"), true]]
	if ChokeHold.choking(player):
		var cp =  ChokeHold.of(player)
		if cp.phase != ChokeHold.Phase.HOLD:
			return []
		var rows: Array = [[Keys.short("use"), Lang.t("放倒" if cp.out or cp.dead else "松手"), false]]
		if not cp.out:
			rows.append([Keys.short("fire"), Lang.t("勒紧"), cp.squeeze])
		if ChokeHold.can_push(player):
			rows.append([Keys.short("shove"), Lang.t("推下去"), false])
		return rows
	if ChokeHold.of(player) != null:
		return []
	if player.seat != null and not freecam:
		return _car_rows()
	var cc =  player.carry_ctrl
	if cc.active():
		if not cc.carrying() or cc.fight:
			return []
		if cc.trunk_ready():
			return [[Keys.short("carry"), Lang.t("放进后备箱"), false]]
		var rows2: Array = [[Keys.short("carry"), Lang.t("放下"), false]]
		var tv =  CarTrunk.near_trunk(player)
		if tv != null and CarTrunk.refuse(tv, player) == "后备箱没开":
			rows2.append([Keys.short("use"), Lang.t("开后备箱"), false])
		return rows2
	out.append(_row("use"))
	if player.weapon is FPFists and player.weapon.equipped:
		out.append([Keys.short("shove"), Lang.t("推"), Shove.busy(player)])
	var ck =  ChokeHold.aimed(player)
	if ck >= 0:
		out.append([Keys.short("use"), Lang.t("锁喉" if ck == ChokeHold.Kind.REAR else "掐脖"), false])
	if cc.aims_at_carriable():
		out.append([Keys.short("carry"), Lang.t("取出" if cc._trunk_body() != null and cc.aimed() == null else "背起"), false])
	if player.haul.can_throw() or player.haul.phase == PlayerHaul.THROW:
		out.append([Keys.short("drop"), Lang.t("扔出"), player.haul.phase == PlayerHaul.THROW])
	else:
		out.append(_row("drop"))
	out.append(_row("spawn"))
	out.append(_row("tools", main != null and main.has_method("tools_open") and bool(main.tools_open())))
	out.append(_row("dance", player.dancing()))
	out.append(_row("knock_down"))
	if player.level_bits & Cheats.FLY != 0:
		out.append(_row("fly", player.flying))
	var lamp =  HeadLamp.of(player.ragdoll)
	if lamp != null:
		out.append(_row("headlamp", lamp.on))
	var gun =  player.weapon as FPWeapon
	if gun != null and gun.equipped and gun.has_gadget():
		out.append(_row("gadget", gun.gadget_on))
	if gun != null and gun.equipped and gun.has_magnifier():
		out.append(_row("magnifier", gun.mag_on))
	var tool =  player.weapon as FPToolGun
	if tool != null and tool.equipped and tool.mode == FPToolGun.SANDBOX:
		out.append([Keys.short("launch"), Lang.t("选择沙箱工具"), false])
		out.append([Keys.short("fire"), Lang.t(FPToolGun.SUB_FIRE_TEXT[tool.sub]), tool.trigger])
		out.append([Keys.short("aim"), Lang.t(FPToolGun.SUB_ADS_TEXT[tool.sub]), tool.ads])
	if gun != null and gun.can_zoom() and gun.ads:
		out.append(["%s / %s" % [Keys.short("prev"), Keys.short("next")], "%s  %d×" % [Lang.t("变倍"), int(gun.zoom())], false])
	if Net.active():
		out.append(_row("chat"))
	out.append(_row("camera"))
	out.append(_row("freecam", freecam))
	if freecam:
		out.append([Keys.short("inspect"), Lang.t("切换操控"), false])
	if timed:
		var gear =  int(main.slow_gear())
		var slow =  Lang.t(Keys.label("slow"))
		var claim =  ModScripts.claim_label("slow")
		if claim != "":
			slow = claim
			gear = 0
		if gear > 0:
			slow += "  %s×" % str(snappedf(float(main.slow_scale()), 0.01))
		out.append([Keys.short("slow"), slow, gear > 0])
		out.append(_row("freeze", bool(main.is_frozen())))
	if not Net.is_client():
		out.append(_row("respawn"))
	out.append(_row("clear"))
	out.append(_row("debug"))
	if Match.active():
		var off: Array = []
		for k: String in Match.hidden_keys():
			off.append(Keys.short(k))
		var kept: Array = []
		for r: Array in out:
			if not off.has(r[0]):
				kept.append(r)
		out = kept
	return out


func _pad_rows(rows: Array) -> Array:
	var own =  {}
	for a in Gamepad.ACTIONS:
		var s =  Gamepad.short(str(a[0]))
		if s != "":
			own[s] = true
	var out: Array = []
	for r: Array in rows:
		var parts =  str(r[0]).split(" / ")
		if own.has(parts[0]):
			out.append(r)
	if player.zhold == ZombieHold.Kind.NONE and Gamepad.short("wheel") != "":
		out.append([Gamepad.short("wheel"), Lang.t(Gamepad.label("wheel")), false])
	return out


func _car_rows() -> Array:
	var s =  player.seat
	var out: Array = []
	var u =  s.use_target() if not s.chase else {}
	out.append([Keys.short("use"), Lang.t("关门" if u.has("door") else ("换座位" if u.has("seat") else "下车")), false])
	if s.driver() and s.alive():
		out.append(_row("handbrake", s.car.handbrake and s.car.controlled))
		out.append(_row("horn", s.car.horn))
		out.append(_row("lights", s.car.lights))
	out.append(_row("camera", s.chase))
	return out


func _row(id: String, on =  false) -> Array:
	return [Keys.short(id), Lang.t(Keys.label(id)), on]


func _draw() -> void :
	if _shown.is_empty():
		return
	var vp =  get_viewport_rect().size
	var fs =  int(maxf(14.0, vp.y * 0.0165))
	var kfs =  int(fs * 0.9)
	var right =  vp.x - MARGIN
	var bottom =  vp.y - MARGIN - ABOVE_AMMO
	var kw =  0.0
	for r in _shown:
		kw = maxf(kw, SlantButton.key_size(str(r[0]), _font, kfs).x)
	var kh =  SlantButton.key_size("E", _font, kfs).y
	var line =  kh + ROW_GAP
	var outline =  Color(0, 0, 0, 0.85)
	var y =  bottom - float(_shown.size()) * line
	for r in _shown:
		var key =  str(r[0])
		var text =  str(r[1])
		var on =  bool(r[2])
		var cap =  Rect2(right - kw, y, kw, kh)
		SlantButton.draw_key(self, cap, key, _font, kfs, on)
		var t_w =  _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var t_at =  Vector2(cap.position.x - GAP - t_w, y + (kh + _font.get_ascent(fs) - _font.get_descent(fs)) * 0.5)
		draw_string_outline(_font, t_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUTLINE, outline)
		draw_string(_font, t_at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 1.0 if on else LABEL_ALPHA))
		y += line
