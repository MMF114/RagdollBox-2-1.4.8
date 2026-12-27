class_name AchToast
extends CanvasLayer

const SIZE =  Vector2(468.0, 104.0)
const EMBLEM =  84.0
const TOP =  0.21
const EDGE_X =  22.0
const SLIDE =  0.42
const HOLD =  4.2
const OUT =  0.32
const GAP =  0.25
const STACK_MAX =  3
const FILL =  Color(0.0, 0.0, 0.0, 0.86)
const LINE =  Color(1.0, 1.0, 1.0, 0.22)

var _queue: Array[String] = []
var _card: Control
var _busy =  false
var _summed =  false


func _ready() -> void :
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func push(id: String) -> void :
	_queue.append(id)
	if not _busy:
		_next()


func _next() -> void :
	if _queue.is_empty():
		_busy = false
		_summed = false
		return
	_busy = true
	if _queue.size() > STACK_MAX and not _summed:
		_summed = true
		var n =  _queue.size()
		var last =  _queue[-1]
		_queue.clear()
		_play(_build(Achievements.def(last), n))
		return
	_play(_build(Achievements.def(_queue.pop_front()), 1))


func _play(card: Control) -> void :
	if is_instance_valid(_card):
		_card.queue_free()
	_card = card
	var root =  Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIStyle.theme()
	add_child(root)
	root.add_child(card)
	card.anchor_top = TOP
	card.anchor_bottom = TOP
	card.offset_top = 0.0
	card.offset_bottom = SIZE.y
	card.offset_left = - SIZE.x - 40.0
	card.offset_right = -40.0
	UISound.play("fps_levelup")
	var t =  card.create_tween()
	t.tween_method(_place.bind(card), - SIZE.x - 40.0, EDGE_X, SLIDE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(card.get_node("Sheen"), "position:x", SIZE.x + 80.0, 0.9).from(-160.0)\
	.set_delay(SLIDE * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(HOLD)
	t.tween_method(_place.bind(card), EDGE_X, - SIZE.x - 40.0, OUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(card, "modulate:a", 0.0, OUT)
	t.tween_interval(GAP)
	t.tween_callback( func() -> void :
		root.queue_free()
		_next())


func _place(x: float, card: Control) -> void :
	card.offset_left = x
	card.offset_right = x + SIZE.x


func _build(d: Dictionary, many: int) -> Control:
	var tint =  Achievements.tier_color(d)
	var card =  Control.new()
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.clip_contents = true
	card.custom_minimum_size = SIZE

	var panel =  Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UIStyle.ink_panel(FILL, LINE, 0.0))
	card.add_child(panel)

	var stripe =  Control.new()
	stripe.set_anchors_preset(Control.PRESET_FULL_RECT)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripe.draw.connect( func() -> void :
		var h =  SIZE.y
		stripe.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(16 - h * 0.16, h), 
			Vector2(0, h)]), tint)
		var glow =  Color(tint, 0.16)
		stripe.draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(SIZE.x * 0.55, 0), 
			Vector2(SIZE.x * 0.55 - h * 0.16, h), Vector2(16 - h * 0.16, h)]), 
			glow)
		stripe.draw_rect(Rect2(0, h - 3, SIZE.x, 3), Color(tint, 0.85)))
	card.add_child(stripe)

	var sheen =  Control.new()
	sheen.name = "Sheen"
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheen.position = Vector2(-160.0, 0.0)
	sheen.size = Vector2(70.0, SIZE.y)
	sheen.draw.connect( func() -> void :
		var h =  SIZE.y
		sheen.draw_colored_polygon(PackedVector2Array([Vector2(h * 0.3, 0), Vector2(h * 0.3 + 34, 0), Vector2(34, h), 
			Vector2(0, h)]), Color(1, 1, 1, 0.13)))
	card.add_child(sheen)

	var row =  HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 28.0
	row.offset_right = -16.0
	row.offset_top = 10.0
	row.offset_bottom = -12.0
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var emblem =  TextureRect.new()
	emblem.texture = Achievements.icon(str(d.get("id", "")))
	emblem.custom_minimum_size = Vector2(EMBLEM, EMBLEM)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(emblem)

	var col =  VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var head =  Achievements.tr2("成就解锁", "ACHIEVEMENT UNLOCKED")
	if many > 1:
		head = Achievements.tr2("解锁了 %d 项成就", "%d ACHIEVEMENTS UNLOCKED") % many
	var top =  _text("%s  ·  %s" % [head, Achievements.tier_name(d)], 14, tint, UIStyle.font(700))
	col.add_child(top)
	var name_label =  _text(Achievements.title(d), 27, Color.WHITE, UIStyle.display())
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(name_label)
	var sub =  Achievements.how(d) if many <= 1 else Achievements.tr2("在主菜单的成就页查看全部。", 
		"See them all on the Achievements page.")
	var how_label =  _text(sub, 14, UIStyle.TEXT_DIM, UIStyle.font(400))
	how_label.clip_text = true
	how_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(how_label)
	return card


static func _text(s: String, px: int, c: Color, f: Font) -> Label:
	var l =  Label.new()
	l.text = s
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	return l
