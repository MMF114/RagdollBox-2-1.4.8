class_name BodyInspector
extends CanvasLayer

signal closed

const MARGIN =  Vector2(56, 40)
const SIDE_W =  380.0
const REFRESH =  0.1
const METER_H =  4.0
const PAD =  20.0
const BLOOD_BAR =  Color(0.86, 0.16, 0.12)
const GOOD =  Color(0.86, 0.88, 0.91, 0.9)
const WARN =  Color(0.94, 0.62, 0.24)
const BAD =  Color(0.92, 0.3, 0.24)
const STUDIO =  Color(0.045, 0.047, 0.054)
const POOL =  Color(0.25, 0.265, 0.3)
const ICON =  18.0

var player: Player

var _root: Control
var _fig: BodyFigure
var _vitals: VBoxContainer
var _status: VBoxContainer
var _armor_head: Control
var _armor: VBoxContainer
var _detail: VBoxContainer
var _rows: Dictionary = {}
var _detail_rows: Dictionary = {}
var _detail_sig =  ""
var _status_sig =  ""
var _armor_sig =  ""
var _wait =  0.0
var _flow: Dictionary = {}
var _last_ml =  -1.0
var _last_us =  0


func _ready() -> void :
	layer = 105
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UIStyle.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim =  ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = STUDIO
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var pool =  TextureRect.new()
	pool.set_anchors_preset(Control.PRESET_FULL_RECT)
	pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pool.stretch_mode = TextureRect.STRETCH_SCALE
	pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad =  Gradient.new()
	grad.set_color(0, POOL)
	grad.set_color(1, Color(STUDIO, 0.0))
	grad.add_point(0.55, Color(POOL.lerp(STUDIO, 0.6), 0.85))
	var tex =  GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.46)
	tex.fill_to = Vector2(0.5, 1.08)
	tex.width = 256
	tex.height = 256
	pool.texture = tex
	_root.add_child(pool)

	var margin =  MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(MARGIN.x))
	margin.add_theme_constant_override("margin_right", int(MARGIN.x))
	margin.add_theme_constant_override("margin_top", int(MARGIN.y))
	margin.add_theme_constant_override("margin_bottom", int(MARGIN.y))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	var page =  VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	page.add_child(head)
	var title =  UIStyle.title("身体检查器", 40)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var fill =  Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(fill)
	var shut =  Button.new()
	shut.theme_type_variation = "InkKey"
	shut.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	shut.text = Lang.t("返回") if TouchInput.active else Lang.t("返回") + "  " + Keys.short("body")
	shut.focus_mode = Control.FOCUS_NONE
	shut.add_theme_font_size_override("font_size", 20)
	shut.custom_minimum_size = Vector2(0, 46)
	shut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shut.pressed.connect(close)
	head.add_child(shut)
	page.add_child(_line(2.0, 0.85))

	var cols =  HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 28)
	page.add_child(cols)
	cols.add_child(_build_left())
	var mid =  Control.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(mid)
	_fig = BodyFigure.new()
	_fig.name = "Figure"
	_fig.interactive = true
	_fig.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fig.picked.connect(_on_pick)
	mid.add_child(_fig)
	cols.add_child(_build_right())
	visible = false


func _panel() -> Array:
	var panel =  InkPanel.new()
	panel.custom_minimum_size = Vector2(SIDE_W, 0)
	var margin =  MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(PAD))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)
	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar =  scroll.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(4, 0)
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for state in [["grabber", 0.16], ["grabber_highlight", 0.3], ["grabber_pressed", 0.4]]:
		var grab =  StyleBoxFlat.new()
		grab.bg_color = Color(1, 1, 1, float(state[1]))
		bar.add_theme_stylebox_override(str(state[0]), grab)
	margin.add_child(scroll)
	return [panel, scroll]


func _build_left() -> Control:
	var built =  _panel()
	var scroll: ScrollContainer = built[1]
	var col =  VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	scroll.add_child(col)
	col.add_child(_section("生命体征"))
	_vitals = VBoxContainer.new()
	_vitals.add_theme_constant_override("separation", 12)
	col.add_child(_vitals)
	for row in [["life", "生命"], ["blood", "血量"], ["flow", "失血速度"], ["pressure", "血压"], ["heart", "心率"], 
			["mind", "意识"], ["pain", "疼痛"], ["air", "体力"]]:
		var r =  _readout(str(row[1]))
		_vitals.add_child(r.root)
		_rows[row[0]] = r
	(_rows.blood.meter as InkBar).color = BLOOD_BAR
	col.add_child(_gap(6))
	col.add_child(_section("状况"))
	_status = VBoxContainer.new()
	_status.add_theme_constant_override("separation", 4)
	col.add_child(_status)
	col.add_child(_gap(6))
	_armor_head = _section("护甲")
	col.add_child(_armor_head)
	_armor = VBoxContainer.new()
	_armor.add_theme_constant_override("separation", 12)
	col.add_child(_armor)
	return built[0]


func _build_right() -> Control:
	var built =  _panel()
	var scroll: ScrollContainer = built[1]
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 12)
	scroll.add_child(_detail)
	return built[0]


func _section(text: String) -> Control:
	var box =  VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l =  UIStyle.title(text, 21)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	box.add_child(_line(1.0, 0.3))
	return box


func _line(h: float, a: float) -> ColorRect:
	var r =  ColorRect.new()
	r.color = Color(1.0, 1.0, 1.0, a)
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _gap(h: float) -> Control:
	var c =  Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _readout(text: String, meter =  true) -> Dictionary:
	var root =  VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line =  HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(line)
	var name_l =  UIStyle.label(text, 17, UIStyle.TEXT_DIM, 500)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(name_l)
	var value =  UIStyle.label("", 19, Color.WHITE, 700)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(value)
	var bar: InkBar = null
	if meter:
		bar = InkBar.new()
		bar.custom_minimum_size = Vector2(0, METER_H)
		bar.color = GOOD
		root.add_child(bar)
	return {"root": root, "name": name_l, "value": value, "meter": bar}


func _show(r: Dictionary, text: String, v: float, color =  Color(0, 0, 0, 0)) -> void :
	(r.value as Label).text = text
	var bar =  r.meter as InkBar
	if bar != null:
		if color.a > 0.0:
			bar.color = color
		bar.set_value(clampf(v, 0.0, 1.0), not visible)


func is_open() -> bool:
	return visible


func open() -> void :
	if visible:
		return
	_fig.selected = ""
	_fig.hover = ""
	_detail_sig = "-"
	_flow.clear()
	_last_ml = -1.0
	visible = true
	_wait = 0.0
	_refresh()


func close() -> void :
	if not visible:
		return
	visible = false
	closed.emit()


func body() -> Ragdoll:
	if Possession.live() and Possession.current != null and is_instance_valid(Possession.current.npc):
		return Possession.current.npc.ragdoll
	if player == null or not is_instance_valid(player):
		return null
	return player.ragdoll


func _own() -> bool:
	return not Possession.live() and player != null and is_instance_valid(player)


func _input(event: InputEvent) -> void :
	if not visible:
		return
	var k =  event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif Keys.pressed(event, "body"):
		close()
		get_viewport().set_input_as_handled()


func _on_pick(_part: String) -> void :
	_wait = 0.0


func _process(dt: float) -> void :
	if not visible:
		return
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = REFRESH
	_refresh()


func _refresh() -> void :
	var rd =  body()
	_fig.ragdoll = rd
	if not BodyFigure.live(rd):
		return
	_smooth_flow(rd)
	_fill_vitals(rd)
	_fill_status(rd)
	_fill_armor(rd)
	if _fig.selected != "":
		_fill_part(rd, _fig.selected)
	else:
		_fill_list(rd)


func _smooth_flow(rd: Ragdoll) -> void :
	var now =  {}
	var bl =  rd.bleeding
	if bl != null:
		var us =  Time.get_ticks_usec()
		var lost =  0.0
		if _last_ml >= 0.0 and us > _last_us:
			lost = maxf(_last_ml - bl.blood_ml, 0.0) / (float(us - _last_us) * 1e-06)
		_last_ml = bl.blood_ml
		_last_us = us
		var weights =  {}
		var sum =  0.0
		for w in bl.wounds:
			var p =  str(w.part)
			var f =  BodyFigure.flow_of(w)
			if f >= 0.0:
				now[p] = float(now.get(p, 0.0)) + f
				continue
			var k =  float(w.rate) * (1.0 + 3.0 * float(w.get("arterial", 0.0)))
			weights[p] = float(weights.get(p, 0.0)) + k
			sum += k
		for p in weights:
			now[p] = float(now.get(p, 0.0)) + lost * float(weights[p]) / maxf(sum, 1e-06)
	for p in now.keys() + _flow.keys():
		var was =  float(_flow.get(p, 0.0))
		var v =  lerpf(was, float(now.get(p, 0.0)), 0.35)
		if v < 0.02 and not now.has(p):
			_flow.erase(p)
		else:
			_flow[p] = v


func _flow_total() -> float:
	var t =  0.0
	for p in _flow:
		t += float(_flow[p])
	return t


func _fill_vitals(rd: Ragdoll) -> void :
	var bl =  rd.bleeding
	var vit: PlayerVitals = player.vitals if _own() else null
	var dead =  bl != null and bl.dead
	if bl != null:
		var life =  clampf(bl.life, 0.0, 1.0)
		_show(_rows.life, "%d%%" % roundi(life * 100.0), life, _tone(life, 0.6, 0.3))
		var left =  1.0 - bl.lost_fraction()
		_show(_rows.blood, "%d ml" % roundi(bl.blood_ml), left)
		var flow =  _flow_total()
		_show(_rows.flow, "%.1f ml/s" % flow, flow / DollBleeding.OUT_MAX, BAD if flow > 6.0 else WARN)
		var mm =  bl.map_mmhg()
		_show(_rows.pressure, "%d mmHg" % roundi(mm), mm / (DollBleeding.MAP_REST * 1.1), 
			_tone(mm / DollBleeding.MAP_REST, 0.75, 0.45))
	for key in ["life", "blood", "flow", "pressure"]:
		(_rows[key].root as Control).visible = bl != null
	var has_vit =  vit != null
	(_rows.heart.root as Control).visible = has_vit
	(_rows.mind.root as Control).visible = has_vit
	(_rows.pain.root as Control).visible = has_vit
	(_rows.air.root as Control).visible = _own()
	if has_vit:
		var hr =  0.0 if dead else vit.heart_rate
		_show(_rows.heart, "%d bpm" % roundi(hr), (hr - 40.0) / 140.0, _tone(1.0 - absf(hr - PlayerVitals.HR_REST) / 80.0, 0.6, 0.3))
		var mind =  0.0 if dead else clampf(vit.consciousness, 0.0, 1.0)
		_show(_rows.mind, "%d%%" % roundi(mind * 100.0), mind, _tone(mind, 0.8, 0.45))
		var pain =  clampf(vit.felt_pain(), 0.0, 1.0)
		_show(_rows.pain, "%d%%" % roundi(pain * 100.0), pain, _tone(1.0 - pain, 0.6, 0.3))
	if _own():
		var air =  clampf(player.stamina.air, 0.0, 1.0)
		_show(_rows.air, "%d%%" % roundi(air * 100.0), air, _tone(air, PlayerStamina.UNLOCK_ABOVE, PlayerStamina.LOCK_BELOW))


func _tone(v: float, warn: float, bad: float) -> Color:
	if v <= bad:
		return BAD
	if v <= warn:
		return WARN
	return GOOD


func _fill_status(rd: Ragdoll) -> void :
	var lines: Array = []
	var bl =  rd.bleeding
	var lb =  rd.limbs
	if bl != null:
		if bl.dead:
			lines.append([Lang.t("死亡"), BAD])
		elif bl.dying:
			lines.append([Lang.t("濒死") + "  %d s" % ceili(maxf(bl.dying_len - bl.dying_t, 0.0)), BAD])
		if bl.spine_cut:
			lines.append([Lang.t("脊髓断裂") + ("  " + BodyFigure.part_name(bl.spine_level) if bl.spine_level != "" else ""), BAD])
		var art =  false
		for w in bl.wounds:
			if float(w.get("arterial", 0.0)) > 0.3 and BodyFigure.running(w):
				art = true
		if art:
			lines.append([Lang.t("动脉出血"), BAD])
		var lost =  bl.lost_fraction()
		if lost >= 0.3:
			lines.append([Lang.t("重度失血"), BAD])
		elif lost >= 0.15:
			lines.append([Lang.t("中度失血"), WARN])
		var broken: Array = []
		for part in BodyFigure.ORDER:
			if bl.bone_broken.has(part) and BodyFigure.whole(rd, part):
				broken.append(BodyFigure.part_name(part))
		if not broken.is_empty():
			lines.append([Lang.t("骨折") + "  " + "、".join(broken), WARN])
	var ctrl =  _ctrl(rd)
	if bl != null and not bl.dead:
		if ctrl != null and ctrl.unconscious():
			lines.append([Lang.t("失去意识"), BAD])
		if ctrl != null and ctrl.injury != null and not ctrl.injury.can_stand():
			lines.append([Lang.t("无法站立"), BAD])
		elif ctrl != null and ctrl.injury != null and ctrl.injury.leg_broken():
			lines.append([Lang.t("跛行"), WARN])
	if lb != null:
		for side in ["L", "R"]:
			var arm =  "右臂" if side == "L" else "左臂"
			if not lb.arm_ok(side):
				lines.append([Lang.t(arm + "缺失"), BAD])
			elif not lb.arm_works(side):
				lines.append([Lang.t(arm + "失能"), WARN])
		for side in ["L", "R"]:
			if not lb.leg_ok(side):
				lines.append([Lang.t(("右腿" if side == "L" else "左腿") + "缺失"), BAD])
	if _own() and player.vitals != null and bl != null and not bl.dead:
		var vit =  player.vitals
		if vit.concussion() > 0.15:
			lines.append([Lang.t("脑震荡"), WARN])
		if vit.asphyxia > 0.05:
			lines.append([Lang.t("窒息"), BAD])
		if vit.eye_lost.y >= 1.0:
			lines.append([Lang.t("右眼失明"), BAD])
		if vit.eye_lost.x >= 1.0:
			lines.append([Lang.t("左眼失明"), BAD])
	if lines.is_empty():
		lines.append([Lang.t("无异常"), UIStyle.TEXT_DIM])
	var sig =  str(lines)
	if sig == _status_sig:
		return
	_status_sig = sig
	for c in _status.get_children():
		c.queue_free()
	for row in lines:
		var l =  UIStyle.label(str(row[0]), 18, row[1], 700 if row[1] == BAD else 500)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_status.add_child(l)


static func _ctrl(rd: Ragdoll) -> RagdollController:
	if rd.bleeding != null and rd.bleeding.controller != null:
		return rd.bleeding.controller
	return null


func _fill_armor(rd: Ragdoll) -> void :
	var arm =  DollArmor.of_ragdoll(rd)
	var worn: Array = []
	if arm != null:
		for p in arm.pieces:
			if p != null and not (p as Dictionary).is_empty():
				worn.append(p)
	var sig =  ""
	for p in worn:
		sig += str(p.id) + ";"
	if sig != _armor_sig:
		_armor_sig = sig
		for c in _armor.get_children():
			c.queue_free()
		for p in worn:
			var r =  _readout(str(ArmorKit.def(str(p.id)).get("name", p.id)))
			(r.root as Control).set_meta(&"id", str(p.id))
			_armor.add_child(r.root)
	_armor_head.visible = not worn.is_empty()
	var i =  0
	for p in worn:
		if i >= _armor.get_child_count():
			break
		var root =  _armor.get_child(i)
		i += 1
		var mx =  maxf(float(p.max), 0.001)
		var hp =  float(p.hp)
		var r =  {"value": root.get_child(0).get_child(1), "meter": root.get_child(1)}
		_show(r, "%d / %d" % [ceili(hp), roundi(mx)], hp / mx, _tone(hp / mx, 0.5, 0.2))


func _clear_detail() -> void :
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_detail_rows.clear()


func _injured(rd: Ragdoll) -> Array:
	var out: Array = []
	var bl =  rd.bleeding
	for part in BodyFigure.ORDER:
		var st =  BodyFigure.stage_of(rd, part)
		var broken =  bl != null and bl.bone_broken.has(part)
		var flow =  float(_flow.get(part, 0.0))
		var half =  rd.half_at.has(part)
		var organ_hurt =  false
		if bl != null:
			for o in BodyFigure.organs_in(part):
				if bl.organ_health(o) < 0.999:
					organ_hurt = true
		if st == DollLimbs.Stage.HEALTHY and not broken and flow <= 0.02 and not half and not organ_hurt:
			continue
		var f =  BodyFigure.hp_frac(rd, part)
		var rank =  float(st) * 10.0 + (1.0 - f) * 5.0 + (3.0 if broken else 0.0) + minf(flow, 5.0)
		out.append([part, rank])
	out.sort_custom( func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	return out.map( func(a: Array) -> String: return str(a[0]))


func _fill_list(rd: Ragdoll) -> void :
	var parts =  _injured(rd)
	var sig =  "list:" + ",".join(parts)
	if sig != _detail_sig:
		_detail_sig = sig
		_clear_detail()
		_detail.add_child(_section("伤情"))
		if parts.is_empty():
			var l =  UIStyle.label(Lang.t("全身完好"), 18, UIStyle.TEXT_DIM, 500)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_detail.add_child(l)
		var rows =  VBoxContainer.new()
		rows.add_theme_constant_override("separation", -2)
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_detail.add_child(rows)
		for part in parts:
			var b =  Button.new()
			b.theme_type_variation = "InkTile"
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 50)
			b.pressed.connect(_select.bind(part))
			b.mouse_entered.connect( func() -> void : b.z_index = 1)
			b.mouse_exited.connect( func() -> void : b.z_index = 0)
			var row =  HBoxContainer.new()
			row.set_anchors_preset(Control.PRESET_FULL_RECT)
			row.offset_left = 14
			row.offset_right = -14
			row.add_theme_constant_override("separation", 10)
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(row)
			var swatch =  ColorRect.new()
			swatch.custom_minimum_size = Vector2(4, 24)
			swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(swatch)
			var n =  UIStyle.label(BodyFigure.part_name(part), 19, Color.WHITE, 500)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(n)
			var bleed =  _glyph(BodyFigure.ICON_BLEED)
			row.add_child(bleed)
			var bone =  _glyph(BodyFigure.ICON_BONE)
			bone.modulate = BodyFigure.BONE
			row.add_child(bone)
			var stage =  UIStyle.label("", 17, UIStyle.TEXT, 500)
			stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(stage)
			rows.add_child(b)
			_detail_rows[part] = {"swatch": swatch, "bleed": bleed, "bone": bone, "stage": stage}
	var bl =  rd.bleeding
	for part in parts:
		var r: Dictionary = _detail_rows.get(part, {})
		if r.is_empty():
			continue
		var st =  BodyFigure.stage_of(rd, part)
		var f =  BodyFigure.hp_frac(rd, part)
		var col =  BodyFigure.stage_color(st, f)
		(r.swatch as ColorRect).color = col
		var stage_l =  r.stage as Label
		stage_l.text = BodyFigure.stage_name(st)
		stage_l.add_theme_color_override("font_color", col)
		var bleed =  BodyFigure.bleeding(rd, part)
		var drop =  r.bleed as TextureRect
		drop.visible = bleed > 0
		drop.modulate = BodyFigure.DROP_ART if bleed > 1 else BodyFigure.DROP
		(r.bone as TextureRect).visible = bl != null and bl.bone_broken.has(part) and BodyFigure.whole(rd, part)


func _glyph(tex: Texture2D) -> TextureRect:
	var t =  TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(ICON, ICON)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.visible = false
	return t


func _select(part: String) -> void :
	_fig.selected = part
	_fig.queue_redraw()
	_wait = 0.0


func _fill_part(rd: Ragdoll, part: String) -> void :
	var bl =  rd.bleeding
	var lb =  rd.limbs
	var organs =  BodyFigure.organs_in(part)
	var pieces: Array = []
	var arm =  DollArmor.of_ragdoll(rd)
	if arm != null:
		for p in arm.pieces:
			if p != null and not (p as Dictionary).is_empty() and (ArmorKit.def(str(p.id)).get("parts", []) as Array).has(part):
				pieces.append(p)
	var has_joint =  DollRig.PARENT.has(part)
	var sig =  "part:%s:%s:%d" % [part, ",".join(organs), pieces.size()]
	if sig != _detail_sig:
		_detail_sig = sig
		_clear_detail()
		var back =  Button.new()
		back.theme_type_variation = "InkKey"
		back.focus_mode = Control.FOCUS_NONE
		back.text = "全部伤情"
		back.add_theme_font_size_override("font_size", 18)
		back.custom_minimum_size = Vector2(0, 40)
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		back.pressed.connect(_select.bind(""))
		_detail.add_child(back)
		var top =  HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_detail.add_child(top)
		var name_l =  UIStyle.title(BodyFigure.part_name(part), 36)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_l)
		var stage =  UIStyle.label("", 20, UIStyle.TEXT, 700)
		stage.size_flags_vertical = Control.SIZE_SHRINK_END
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(stage)
		_detail_rows.stage = stage
		_detail.add_child(_line(1.0, 0.3))
		var hp =  _readout("完整度")
		_detail.add_child(hp.root)
		_detail_rows.hp = hp
		if has_joint:
			var j =  _readout("关节连接")
			_detail.add_child(j.root)
			_detail_rows.joint = j
		var bone =  _readout("骨骼", false)
		_detail.add_child(bone.root)
		_detail_rows.bone = bone
		var bleed =  _readout("出血", false)
		_detail.add_child(bleed.root)
		_detail_rows.bleed = bleed
		if not organs.is_empty():
			_detail.add_child(_gap(4))
			_detail.add_child(_section("内脏"))
			for o in organs:
				var r =  _readout(str(DollAnatomy.ORGAN_NAMES.get(o, o)))
				_detail.add_child(r.root)
				_detail_rows["organ:" + str(o)] = r
		if not pieces.is_empty():
			_detail.add_child(_gap(4))
			_detail.add_child(_section("护甲"))
			for i in pieces.size():
				var r =  _readout(str(ArmorKit.def(str(pieces[i].id)).get("name", pieces[i].id)))
				_detail.add_child(r.root)
				_detail_rows["armor:%d" % i] = r
	var st =  BodyFigure.stage_of(rd, part)
	var f =  BodyFigure.hp_frac(rd, part)
	var col =  BodyFigure.stage_color(st, f)
	var stage_l =  _detail_rows.stage as Label
	stage_l.text = BodyFigure.stage_name(st)
	stage_l.add_theme_color_override("font_color", col)
	if lb != null:
		_show(_detail_rows.hp, "%d / %d" % [ceili(lb.hp_of(part)), roundi(lb.hp_max(part))], f, col)
	else:
		_show(_detail_rows.hp, "—", 1.0, col)
	if has_joint:
		var jt =  lb.joint_of(part) if lb != null else 1.0
		var jtext =  "%d%%" % roundi(maxf(jt, 0.0) * 100.0)
		if rd.half_at.has(part):
			jtext = Lang.t("部分撕裂") + "  " + jtext
		_show(_detail_rows.joint, jtext, maxf(jt, 0.0), _tone(jt, 0.6, 0.3))
	var gone =  not BodyFigure.whole(rd, part)
	var broken =  bl != null and bl.bone_broken.has(part)
	var bone_l =  _detail_rows.bone.value as Label
	bone_l.text = Lang.t("缺失") if gone else (Lang.t("骨折") if broken else Lang.t("完好"))
	bone_l.add_theme_color_override("font_color", BAD if gone or broken else Color.WHITE)
	var count =  0
	var art =  false
	if bl != null:
		for w in bl.wounds:
			if str(w.part) == part:
				count += 1
				if float(w.get("arterial", 0.0)) > 0.3:
					art = true
	var flow =  float(_flow.get(part, 0.0))
	var bleed_l =  _detail_rows.bleed.value as Label
	if count == 0:
		bleed_l.text = Lang.t("无")
		bleed_l.add_theme_color_override("font_color", Color.WHITE)
	else:
		var kind =  Lang.t("动脉") if art else Lang.t("伤口 %d 处") % count
		bleed_l.text = "%s  %.1f ml/s" % [kind, flow]
		bleed_l.add_theme_color_override("font_color", BAD if art or flow > 2.0 else WARN)
	for o in organs:
		var r: Dictionary = _detail_rows.get("organ:" + str(o), {})
		if r.is_empty():
			continue
		var h =  bl.organ_health(o) if bl != null else 1.0
		_show(r, "%d%%" % roundi(h * 100.0), h, _tone(h, 0.6, 0.25))
	for i in pieces.size():
		var r: Dictionary = _detail_rows.get("armor:%d" % i, {})
		if r.is_empty():
			continue
		var mx =  maxf(float(pieces[i].max), 0.001)
		var hpv =  float(pieces[i].hp)
		_show(r, "%d / %d" % [ceili(hpv), roundi(mx)], hpv / mx, _tone(hpv / mx, 0.5, 0.2))


class InkPanel extends Control:
	const CUT =  22.0
	const LINE =  2.0
	const FILL =  Color(0.0, 0.0, 0.0, 0.8)

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(queue_redraw)

	func _draw() -> void :
		var r =  Rect2(Vector2.ZERO, size).grow( - LINE * 0.5)
		if r.size.x <= CUT * 2.0 or r.size.y <= CUT * 2.0:
			return
		var pts =  PackedVector2Array([Vector2(r.position.x + CUT, r.position.y), Vector2(r.end.x, r.position.y), 
			Vector2(r.end.x, r.end.y - CUT * 0.75), Vector2(r.end.x - CUT, r.end.y), Vector2(r.position.x, r.end.y), 
			Vector2(r.position.x, r.position.y + CUT * 0.75)])
		draw_colored_polygon(pts, FILL)
		SlantButton.edge(self, pts, Color.WHITE, LINE)


class InkBar extends Control:
	const BACK =  Color(1.0, 1.0, 1.0, 0.08)
	const EASE =  9.0

	var color =  Color.WHITE
	var value =  0.0
	var _shown =  0.0

	func _ready() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func set_value(v: float, snap: bool) -> void :
		value = v
		if snap:
			_shown = v
		queue_redraw()

	func _process(dt: float) -> void :
		if absf(_shown - value) < 0.001:
			return
		_shown = lerpf(_shown, value, 1.0 - exp( - EASE * dt))
		queue_redraw()

	func _draw() -> void :
		draw_rect(Rect2(Vector2.ZERO, size), BACK)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * clampf(_shown, 0.0, 1.0), size.y)), color)
