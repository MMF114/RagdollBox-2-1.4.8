class_name ProfilePage
extends HBoxContainer

const SIDE_WIDTH =  450
const LOOK_WIDTH =  452
const GAP =  12
const SWATCH =  50
const SWATCH_COLS =  7
const BADGE_ICON =  32
const PLATE_H =  120
const PREVIEW_PX =  22
const SAMPLE_LINES =  ["大家好", "聊天文字预览"]

var name_field: LineEdit

var _plate: Control
var _chat: RichTextLabel
var _id_value: Label
var _status: Label
var _days_box: VBoxContainer
var _ws_box: VBoxContainer
var _code: LineEdit
var _name_head: Label
var _chat_head: Label
var _fx_head: Label
var _name_swatches: Array[Button] = []
var _chat_swatches: Array[Button] = []
var _fx_buttons: Array[Button] = []
var _name_locks: Array[Control] = []
var _chat_locks: Array[Control] = []
var _fx_locks: Array[Control] = []
var _badge_rows: VBoxContainer
var _badge_head: Label
var _ws_sig =  ""
var _badge_sig =  ""


func _ready() -> void :
	add_theme_constant_override("separation", GAP)
	NetProfile.load_prefs()

	var side =  _column(SIDE_WIDTH)
	side.add_child(OnlinePanel._section("预览"))
	side.add_child(_preview())
	side.add_child(_gap(4))
	side.add_child(OnlinePanel._section("身份"))
	var name_row =  HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	side.add_child(name_row)
	var name_key =  UIStyle.label("名字", 17, UIStyle.TEXT_DIM)
	name_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(name_key)
	name_field = OnlinePanel._field(0)
	name_field.max_length = 24
	name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_field.text = OnlinePanel.saved_name()
	name_row.add_child(name_field)
	var id_row =  HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 10)
	side.add_child(id_row)
	var id_key =  UIStyle.label("玩家 ID", 17, UIStyle.TEXT_DIM)
	id_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	id_row.add_child(id_key)
	_id_value = UIStyle.label("", 18, Color.WHITE, 700)
	_id_value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_id_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_id_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_id_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	id_row.add_child(_id_value)
	var copy =  OnlinePanel._small_button("复制")
	copy.custom_minimum_size = Vector2(76, 40)
	copy.add_theme_font_size_override("font_size", 17)
	copy.pressed.connect( func() -> void : DisplayServer.clipboard_set(_id_value.text.replace(" ", "")))
	id_row.add_child(copy)
	_status = UIStyle.label("", 16, UIStyle.TEXT_DIM, 600)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_status)
	side.add_child(_gap(4))
	side.add_child(OnlinePanel._section("创意工坊"))
	_ws_box = VBoxContainer.new()
	_ws_box.add_theme_constant_override("separation", 8)
	side.add_child(_ws_box)

	var col =  _column(LOOK_WIDTH)
	var head =  OnlinePanel._section("名称颜色")
	_name_head = head.get_child(0) as Label
	col.add_child(head)
	col.add_child(_swatches(_name_swatches, _name_locks, func(i: int) -> void :
		NetProfile.set_look(i, NetProfile.chat_color, NetProfile.chat_fx, NetProfile.hidden)))
	col.add_child(_gap(6))
	head = OnlinePanel._section("聊天文字颜色")
	_chat_head = head.get_child(0) as Label
	col.add_child(head)
	col.add_child(_swatches(_chat_swatches, _chat_locks, func(i: int) -> void :
		NetProfile.set_look(NetProfile.name_color, i, NetProfile.chat_fx, NetProfile.hidden)))
	col.add_child(_gap(6))
	head = OnlinePanel._section("聊天效果")
	_fx_head = head.get_child(0) as Label
	col.add_child(head)
	col.add_child(_effects())

	var right =  _column(0)
	var bhead =  OnlinePanel._section("徽章")
	_badge_head = bhead.get_child(0) as Label
	right.add_child(bhead)
	_days_box = VBoxContainer.new()
	_days_box.add_theme_constant_override("separation", 0)
	right.add_child(_days_box)
	_badge_rows = VBoxContainer.new()
	_badge_rows.add_theme_constant_override("separation", 4)
	right.add_child(_badge_rows)

	NetProfile.events.changed.connect(_sync, CONNECT_DEFERRED)
	if name_field != null:
		name_field.text_changed.connect( func(_t: String) -> void : _sync())
	_sync()


func opening() -> void :
	if name_field != null:
		name_field.text = OnlinePanel.saved_name()
	NetProfile.refresh()
	_sync()


func closing() -> void :
	if name_field != null:
		OnlinePanel.store_name(name_field.text)


func _column(width: int) -> VBoxContainer:
	var box =  OnlinePanel._panel()
	if width > 0:
		box.custom_minimum_size = Vector2(width, 0)
	else:
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(box)
	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	return col


func _gap(h: int) -> Control:
	var g =  Control.new()
	g.custom_minimum_size = Vector2(0, h)
	return g


func _preview() -> Control:
	var box =  PanelContainer.new()
	var sb =  OnlinePanel._well()
	sb.set_content_margin_all(0)
	box.add_theme_stylebox_override("panel", sb)
	var stack =  VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	box.add_child(stack)
	_plate = Control.new()
	_plate.custom_minimum_size = Vector2(0, PLATE_H)
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_plate.draw.connect(_draw_plate)
	stack.add_child(_plate)
	var m =  MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 12)
	stack.add_child(m)
	_chat = RichTextLabel.new()
	_chat.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_chat.bbcode_enabled = true
	_chat.fit_content = true
	_chat.scroll_active = false
	_chat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat.mouse_filter = Control.MOUSE_FILTER_PASS
	_chat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_chat.add_theme_font_override("normal_font", UIStyle.font(500))
	_chat.add_theme_font_override("bold_font", UIStyle.font(700))
	_chat.add_theme_font_size_override("normal_font_size", 19)
	_chat.add_theme_font_size_override("bold_font_size", 19)
	_chat.add_theme_constant_override("outline_size", 5)
	_chat.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_chat.add_theme_constant_override("line_separation", 6)
	m.add_child(_chat)
	return box


func _shown_name() -> String:
	var n =  name_field.text.strip_edges() if name_field != null else ""
	return n if n != "" else Lang.t("玩家")


func _bits() -> int:
	return NetProfile.shown_bits()


func _draw_plate() -> void :
	var r =  _plate.get_rect()
	var top =  Color(0.16, 0.19, 0.24)
	var bottom =  Color(0.05, 0.055, 0.065)
	var bands =  24
	for i in bands:
		var y0 =  r.size.y * float(i) / bands
		var y1 =  r.size.y * float(i + 1) / bands
		_plate.draw_rect(Rect2(0, y0, r.size.x, y1 - y0 + 1.0), top.lerp(bottom, float(i) / (bands - 1)))
	var font =  UIStyle.font(700)
	var text =  _shown_name()
	var bits =  _bits()
	var bpx =  PREVIEW_PX * 1.05
	var bw =  NetProfile.badges_width(bits, bpx, 3.0)
	var w =  font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PREVIEW_PX).x
	var pos =  Vector2((r.size.x - w - bw) * 0.5, 50.0)
	NetProfile.draw_badges(_plate, Vector2(pos.x, pos.y + bpx * 0.18), bits, bpx, 3.0, 0.92)
	pos.x += bw
	NetProfile.draw_name(_plate, font, pos, text, PREVIEW_PX, NetProfile.live_name_color(), Color.WHITE, 0.92, 
		Color(0, 0, 0, 0.75))
	var head =  Vector2(r.size.x * 0.5, 84.0)
	var shade =  Color(0.02, 0.02, 0.025, 0.9)
	_plate.draw_circle(head, 15.0, shade)
	_plate.draw_rect(Rect2(head.x - 22.0, head.y + 17.0, 44.0, r.size.y - head.y - 17.0), shade)


func _process(_dt: float) -> void :
	if is_visible_in_tree() and NetProfile.live_name_color() == NetProfile.RAINBOW:
		_plate.queue_redraw()


func _swatches(list: Array[Button], locks: Array[Control], pick: Callable) -> Control:
	var grid =  GridContainer.new()
	grid.columns = SWATCH_COLS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var group =  ButtonGroup.new()
	for i in NetProfile.COLORS.size():
		var b =  Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(SWATCH, SWATCH)
		b.tooltip_text = str(NetProfile.COLOR_NAMES[i])
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, _swatch_box(i, state))
		if i == 0:
			var slash =  Control.new()
			slash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slash.draw.connect( func() -> void :
				var r =  slash.get_rect()
				var m =  float(UIStyle.BOX_LINE) + 9.0
				slash.draw_line(Vector2(m, r.size.y - m), Vector2(r.size.x - m, m), UIStyle.TEXT_DIM, 3.0, true))
			b.add_child(slash)
		elif i == NetProfile.RAINBOW or NetProfile.GRADS.has(i):
			var t =  TextureRect.new()
			t.texture = _rainbow_tex() if i == NetProfile.RAINBOW else _grad_tex(i)
			t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			t.offset_left = UIStyle.BOX_LINE + 2
			t.offset_top = UIStyle.BOX_LINE + 2
			t.offset_right = - UIStyle.BOX_LINE - 2
			t.offset_bottom = - UIStyle.BOX_LINE - 2
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(t)
		var lock =  _lock(true)
		b.add_child(lock)
		locks.append(lock)
		var idx =  i
		b.pressed.connect( func() -> void :
			if not NetProfile.color_ad_locked(idx):
				pick.call(idx)
				return
			_sync()
			Ads.unlock_offer(self, NetProfile.color_key(idx), Lang.t(str(NetProfile.COLOR_NAMES[idx])), 
				func() -> void : pick.call(idx)))
		grid.add_child(b)
		list.append(b)
	return grid


func _lock(veil: bool) -> Control:
	var c =  Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect( func() -> void :
		var r =  c.get_rect()
		var inset =  float(UIStyle.BOX_LINE)
		if veil:
			c.draw_rect(Rect2(Vector2(inset, inset), r.size - Vector2(inset, inset) * 2.0), Color(0.02, 0.022, 0.026, 0.62))
		var at =  r.size * 0.5 if veil else Vector2(r.size.x - 26.0, r.size.y * 0.5)
		var ink =  Color(0.86, 0.88, 0.91, 0.95)
		if c.get_meta("ad", false):
			c.draw_circle(at, 12.0, Color(0.0, 0.0, 0.0, 0.6))
			c.draw_arc(at, 12.0, 0.0, TAU, 24, ink, 2.0, true)
			if Ads.earns():
				c.draw_arc(at + Vector2(0.0, -2.5), 3.4, PI, TAU, 10, ink, 2.0, true)
				c.draw_rect(Rect2(at + Vector2(-5.0, -2.5), Vector2(10.0, 8.0)), ink)
				return
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0, -6.5), at + Vector2(-4.0, 6.5), 
				at + Vector2(7.0, 0.0)]), ink)
			return
		c.draw_arc(at + Vector2(0, -3.0), 5.0, PI, TAU, 12, ink, 2.6, true)
		c.draw_rect(Rect2(at + Vector2(-8.0, -3.0), Vector2(16.0, 12.0)), ink)
		c.draw_rect(Rect2(at + Vector2(-1.2, 0.5), Vector2(2.4, 4.5)), Color(0.05, 0.05, 0.06)))
	return c


func _swatch_box(i: int, state: String) -> StyleBoxFlat:
	var sb =  StyleBoxFlat.new()
	var c: Color = NetProfile.COLORS[i]
	sb.bg_color = UIStyle.BOX_FILL if i == 0 or i == NetProfile.RAINBOW else c
	var on =  state == "pressed" or state == "hover_pressed"
	var hover =  state == "hover" or state == "focus"
	sb.border_color = Color.WHITE if on else (Color(1.0, 1.0, 1.0, 0.55) if hover else UIStyle.BOX_EDGE)
	sb.set_border_width_all(UIStyle.BOX_LINE + (1 if on else 0))
	if state == "focus":
		sb.draw_center = false
	return sb


func _grad_tex(i: int) -> Texture2D:
	var stops: Array = NetProfile.GRADS[i]
	var g =  Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([stops[0], stops[1], stops[2]])
	var t =  GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(1, 1)
	t.width = 64
	t.height = 64
	return t


func _rainbow_tex() -> Texture2D:
	var g =  Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PackedColorArray([Color.from_hsv(0.0, 0.62, 1.0), Color.from_hsv(0.16, 0.62, 1.0), 
		Color.from_hsv(0.33, 0.62, 1.0), Color.from_hsv(0.55, 0.62, 1.0), Color.from_hsv(0.72, 0.62, 1.0), 
		Color.from_hsv(0.9, 0.62, 1.0)])
	var t =  GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(1, 1)
	t.width = 64
	t.height = 64
	return t


func _effects() -> Control:
	var grid =  GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var group =  ButtonGroup.new()
	for i in NetProfile.FX_NAMES.size():
		var b =  Button.new()
		b.text = str(NetProfile.FX_NAMES[i])
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(0, 46)
		b.theme_type_variation = "InkTile"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 19)
		var lock =  _lock(false)
		b.add_child(lock)
		_fx_locks.append(lock)
		var idx =  i
		b.pressed.connect( func() -> void :
			var wear =  func() -> void :
				NetProfile.set_look(NetProfile.name_color, NetProfile.chat_color, idx, NetProfile.hidden)
			if not NetProfile.fx_ad_locked(idx):
				wear.call()
				return
			_sync()
			Ads.unlock_offer(self, NetProfile.fx_key(idx), Lang.t(str(NetProfile.FX_NAMES[idx])), wear))
		grid.add_child(b)
		_fx_buttons.append(b)
	return grid


func _sync() -> void :
	if not is_inside_tree():
		return
	var bits =  NetProfile.earned()
	var nc =  NetProfile.live_name_color()
	var cc =  NetProfile.live_chat_color()
	var fx =  NetProfile.live_fx()
	for i in _name_swatches.size():
		_set_open(_name_swatches[i], _name_locks[i], NetProfile.color_open(i, bits), i == nc, 
			str(NetProfile.COLOR_NAMES[i]), int(NetProfile.COLOR_NEED[i]))
	for i in _chat_swatches.size():
		_set_open(_chat_swatches[i], _chat_locks[i], NetProfile.color_open(i, bits), i == cc, 
			str(NetProfile.COLOR_NAMES[i]), int(NetProfile.COLOR_NEED[i]))
	for i in _fx_buttons.size():
		_set_open(_fx_buttons[i], _fx_locks[i], NetProfile.fx_open(i, bits), i == fx, 
			str(NetProfile.FX_NAMES[i]), int(NetProfile.FX_NEED[i]))
	_name_head.text = "%s  ·  %s" % [Lang.t("名称颜色"), Lang.t(str(NetProfile.COLOR_NAMES[nc]))]
	_chat_head.text = "%s  ·  %s" % [Lang.t("聊天文字颜色"), Lang.t(str(NetProfile.COLOR_NAMES[cc]))]
	_fx_head.text = "%s  ·  %s" % [Lang.t("聊天效果"), Lang.t(str(NetProfile.FX_NAMES[fx]))]
	_id_value.text = NetProfile.player_id()
	_plate.queue_redraw()
	_fill_chat()
	_fill_days()
	_fill_status()
	_fill_workshop()
	_fill_badges()


func _set_open(b: Button, lock: Control, open: bool, on: bool, title: String, need: int) -> void :
	var ad =  need == NetProfile.AD and not open
	b.disabled = not open and not ad
	b.set_pressed_no_signal(on)
	b.focus_mode = Control.FOCUS_ALL if open or ad else Control.FOCUS_NONE
	lock.visible = not open
	if bool(lock.get_meta("ad", false)) != ad:
		lock.set_meta("ad", ad)
		lock.queue_redraw()
	b.tooltip_text = Lang.t(title) if open else """%s
%s""" %[Lang.t(title), NetProfile.need_text(need)]


func _fill_chat() -> void :
	var who =  ChatBox._escape(_shown_name()) + ":"
	var parts =  PackedStringArray()
	for line in SAMPLE_LINES:
		parts.append("%s[b]%s[/b] %s" % [NetProfile.badges_bbcode(_bits(), 21, 1.0), 
			NetProfile.name_bbcode(who, NetProfile.live_name_color(), UIStyle.ACCENT, 1.0), 
			NetProfile.text_bbcode(ChatBox._escape(Lang.t(line)), NetProfile.live_chat_color(), NetProfile.live_fx(), 
				ChatBox.TEXT_COLOR, UIStyle.ACCENT, 1.0)])
	_chat.text = "\n".join(parts)


func _fill_days() -> void :
	OnlinePanel._clear(_days_box)
	var i =  NetProfile.info
	var has =  not i.is_empty()
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_days_box.add_child(row)
	var first =  str(i.get("first", ""))
	for pair in [["累计天数", str(int(i.get("days", 0))) if has else "—"], 
			["当前连续", str(int(i.get("streak", 0))) if has else "—"], 
			["最长连续", str(int(i.get("best", 0))) if has else "—"], 
			["首次游玩", first if first != "" else "—"]]:
		var tile =  PanelContainer.new()
		var sb =  OnlinePanel._well()
		sb.content_margin_top = 6
		sb.content_margin_bottom = 8
		tile.add_theme_stylebox_override("panel", sb)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_stretch_ratio = 1.7 if pair[0] == "首次游玩" else 1.0
		row.add_child(tile)
		var v =  VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		tile.add_child(v)
		var k =  UIStyle.label(str(pair[0]), 14, UIStyle.TEXT_DIM, 600)
		k.clip_text = true
		k.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(k)
		var n =  UIStyle.label(str(pair[1]), 19 if pair[0] == "首次游玩" else 22, Color.WHITE, 800)
		n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		n.clip_text = true
		v.add_child(n)


func _fill_status() -> void :
	var text =  ""
	var c =  UIStyle.TEXT_DIM
	match NetProfile.state:
		NetProfile.State.BUSY:
			text = Lang.t("同步中…")
		NetProfile.State.FAILED:
			text = Lang.t("无法连接服务器，当前显示上次同步的数据")
			c = Color(0.95, 0.62, 0.35)
		NetProfile.State.KEY:
			text = Lang.t("身份密钥与服务器记录不一致，徽章已停用")
			c = Color(0.95, 0.45, 0.35)
	if not NetProfile.has_key() and NetProfile.state != NetProfile.State.KEY:
		text = Lang.t("正在生成身份密钥…")
	_status.text = text
	_status.add_theme_color_override("font_color", c)
	_status.visible = text != ""


func _fill_workshop() -> void :
	var ws =  str(NetProfile.info.get("ws", ""))
	var sig =  ws + "|" + NetProfile.link_error + "|" + str(NetProfile.state == NetProfile.State.BUSY)\
	+ "|%d|%d" % [NetAccount.state, NetAccount.synced_at]
	if sig == _ws_sig:
		return
	_ws_sig = sig
	var typed =  _code.text if is_instance_valid(_code) else ""
	OnlinePanel._clear(_ws_box)
	_code = null
	if ws != "":
		var row =  HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_ws_box.add_child(row)
		var k =  UIStyle.label("已关联", 17, UIStyle.TEXT_DIM)
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(k)
		var v =  UIStyle.label(ws, 19, Color.WHITE, 700)
		v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.clip_text = true
		v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(v)
		var off =  OnlinePanel._small_button("解除关联")
		off.custom_minimum_size = Vector2(110, 40)
		off.add_theme_font_size_override("font_size", 17)
		off.disabled = NetProfile.state == NetProfile.State.BUSY
		off.pressed.connect( func() -> void : NetProfile.unlink())
		row.add_child(off)
		var note =  UIStyle.label(_account_text(), 15, UIStyle.TEXT_DIM)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ws_box.add_child(note)
		return
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_ws_box.add_child(row)
	_code = OnlinePanel._field(0)
	_code.placeholder_text = Lang.t("关联码")
	_code.max_length = 9
	_code.text = typed
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_code.text_submitted.connect( func(t: String) -> void : _link(t))
	row.add_child(_code)
	var go =  UIStyle.menu_button("关联")
	go.alignment = HORIZONTAL_ALIGNMENT_CENTER
	go.custom_minimum_size = Vector2(110, 44)
	go.add_theme_font_size_override("font_size", 19)
	go.disabled = NetProfile.state == NetProfile.State.BUSY or not NetProfile.has_key()
	go.pressed.connect( func() -> void : _link(_code.text if is_instance_valid(_code) else ""))
	row.add_child(go)
	var hint =  UIStyle.label("mods.riftcrown.com  ·  " + Lang.t("我的") + "  ·  " + Lang.t("关联码"), 15, 
		UIStyle.TEXT_DIM)
	hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_ws_box.add_child(hint)
	if NetProfile.link_error != "":
		var e =  UIStyle.label(_link_error_text(NetProfile.link_error), 16, Color(0.95, 0.45, 0.35), 600)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ws_box.add_child(e)


func _account_text() -> String:
	match NetAccount.state:
		NetAccount.State.BUSY:
			return Lang.t("账号存档同步中…")
		NetAccount.State.FAILED:
			return Lang.t("账号存档同步失败，稍后自动重试。")
	if NetAccount.synced_at > 0:
		var t =  Time.get_datetime_dict_from_unix_time(NetAccount.synced_at + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
		return Lang.t("外观、已解锁物品、联机资料和成就已保存到此账号（%02d:%02d 同步）。") % [int(t.hour), int(t.minute)]
	return Lang.t("外观、已解锁物品、联机资料和成就会保存到此账号，在其他设备关联同一账号即可恢复。")


func _link(code: String) -> void :
	if code.strip_edges() == "" or NetProfile.state == NetProfile.State.BUSY:
		return
	NetProfile.link_error = ""
	WorkshopSocial.sign_in(self, code, func(d: Dictionary) -> void :
		if bool(d.get("ok", false)):
			return
		var err =  str(d.get("err", ""))
		if err == "old":
			NetProfile.link(code)
			return
		NetProfile.link_error = "net" if err == "net" else ("limit" if err == "rate" else "code")
		NetProfile.events.changed.emit())


func _link_error_text(err: String) -> String:
	match err:
		"limit":
			return Lang.t("操作过于频繁，请稍后再试")
		"workshop", "net":
			return Lang.t("无法连接创意工坊")
	return Lang.t("关联码无效或已过期")


func _progress(b: int) -> String:
	var i =  NetProfile.info
	var have =  NetProfile.earned() & (1 << b) != 0
	var need: Dictionary = i.get("need", {}) if i.get("need", {}) is Dictionary else {}
	var tiers: Array = need.get("days", [7, 30, 128, 356])
	match b:
		NetProfile.ADMIN, NetProfile.STAFF:
			return Lang.t("已授予") if have else Lang.t("官方授予")
		NetProfile.CREATOR:
			if str(i.get("ws", "")) == "":
				return Lang.t("未关联创意工坊")
			return Lang.t("最高下载 %d / %d") % [int(i.get("dl", 0)), int(need.get("creator", 10))]
		NetProfile.FAME:
			if str(i.get("ws", "")) == "":
				return Lang.t("未关联创意工坊")
			return Lang.t("下载 %d · 需超过 %d") % [int(i.get("dl", 0)), int(need.get("fame", 500))]
		NetProfile.KILLS13, NetProfile.KILLS100, NetProfile.KILLS1000:
			var goals: Array = need.get("kills", [13, 100, 1000])
			var k =  NetProfile.KILL_TIERS.size() - 1 - NetProfile.KILL_TIERS.find(b)
			var goal =  int(goals[k]) if k < goals.size() else 0
			var ach =  Achievements.for_badge(b)
			if not ach.is_empty():
				return Lang.t("成就「%s」 · 对战击杀 %d · 需超过 %d") % [Achievements.title(ach), int(i.get("kills", 0)), goal]
			return Lang.t("对战击杀 %d · 需超过 %d") % [int(i.get("kills", 0)), goal]
		NetProfile.NEW:
			var first =  str(i.get("first", ""))
			return (Lang.t("首次游玩 %s") % first) if first != "" else "—"
		NetProfile.STREAK7:
			return Lang.t("最长连续 %d / %d 天") % [int(i.get("best", 0)), int(need.get("streak", 7))]
	var tier =  b - NetProfile.DAYS7
	var goal =  int(tiers[tier]) if tier >= 0 and tier < tiers.size() else 0
	return Lang.t("累计 %d / %d 天") % [int(i.get("days", 0)), goal]


func _fill_badges() -> void :
	var sig =  str([NetProfile.earned(), NetProfile.hidden, NetProfile.info.hash(), Lang.current])
	_badge_head.text = "%s  ·  %s %d / %d" % [Lang.t("徽章"), Lang.t("显示"), NetProfile.shown(NetProfile.shown_bits()).size(), 
		NetProfile.SHOW_MAX]
	if sig == _badge_sig:
		return
	_badge_sig = sig
	OnlinePanel._clear(_badge_rows)
	var order =  [NetProfile.ADMIN, NetProfile.STAFF, NetProfile.CREATOR, NetProfile.FAME, NetProfile.NEW, NetProfile.STREAK7, 
		NetProfile.DAYS7, NetProfile.DAYS30, NetProfile.DAYS128, NetProfile.DAYS356, NetProfile.KILLS13, NetProfile.KILLS100, 
		NetProfile.KILLS1000]
	for b: int in order:
		var have =  NetProfile.earned() & (1 << b) != 0
		var row =  PanelContainer.new()
		var sb =  OnlinePanel._well()
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		if have:
			sb.border_color = Color(1.0, 1.0, 1.0, 0.55)
		row.add_theme_stylebox_override("panel", sb)
		_badge_rows.add_child(row)
		var line =  HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		row.add_child(line)
		var icon =  TextureRect.new()
		icon.texture = NetProfile.icon(b)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(BADGE_ICON, BADGE_ICON)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.modulate = Color.WHITE if have else Color(0.55, 0.55, 0.58, 0.55)
		line.add_child(icon)
		var title =  UIStyle.label(NetProfile.badge_name(b), 18, Color.WHITE if have else UIStyle.TEXT, 700)
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(title)
		var p =  UIStyle.label(_progress(b), 15, UIStyle.TEXT_DIM)
		p.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.clip_text = true
		p.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.add_child(p)
		if have:
			var shown_now =  NetProfile.shown_bits()
			var on =  shown_now & (1 << b) != 0
			var swap =  shown_now & NetProfile.tier_mask(b) != 0
			var show =  CheckBox.new()
			show.tooltip_text = "显示"
			show.focus_mode = Control.FOCUS_ALL
			show.button_pressed = on
			show.disabled = not on and not swap and NetProfile.shown(shown_now).size() >= NetProfile.SHOW_MAX
			show.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var bit =  b
			show.toggled.connect( func(want: bool) -> void : NetProfile.toggle_shown(bit, want))
			line.add_child(show)
		else:
			var lock =  UIStyle.label("未获得", 16, UIStyle.TEXT_DIM, 600)
			lock.custom_minimum_size = Vector2(60, 0)
			lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(lock)
