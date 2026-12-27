class_name FirstRun
extends Control

signal finished

const PREFS =  "user://net.cfg"
const BG =  Color(0.02, 0.022, 0.026, 1.0)
const ABOUT =  "关于此游戏"
const LINES =  [
	[ABOUT, "RagdollBox 2 与 GoreBox 系列游戏及 F2 工作室没有任何关联。", 0.0], 
	[ABOUT, "此游戏由 bilibili@小金和小小 制作。", 0.0], 
	[ABOUT, "RagdollBox 2 的制作包括 AI 辅助，部分模型为 AI 建模。", 0.5], 
	[ABOUT, "注意：此游戏还有其他制作成员，包括但不限于模型制作者。", 0.0], 
	["", "此游戏不适合心理承受能力差的人群游玩，其中包含血腥、残暴的画面以及描述。", 0.6], 
]
const ASK =  "您的名字是什么？"
const WELCOME =  ["欢迎来到 RagdollBox 2。", "要记得在多人游戏中友善对待他人。"]
const LEAD_IN =  1.4
const READ_BASE =  1.5
const READ_PER_CHAR =  0.12
const READ_MIN =  2.8
const READ_MAX =  6.5
const LINE_IN =  0.6
const LINE_OUT =  0.35
const REVEAL_PER_CHAR =  0.022
const RISE =  16.0
const SKIP_AFTER =  0.5
const LINE_SIZE =  26
const CAPTION_SIZE =  15
const CAPTION_GAP =  16.0
const LINE_Y =  0.47
const WRAP =  1000.0
const DIM =  Color(0.6, 0.6, 0.6)
const BOX =  Vector2(460.0, 56.0)
const BUTTON =  Vector2(250.0, 58.0)
const LEAVE =  0.8
const BENCH_WAIT =  8.0
const GRAIN =  "\r\nshader_type canvas_item;\r\nuniform vec3 base : source_color = vec3(0.028, 0.028, 0.031);\r\nuniform float grain = 0.032;\r\nuniform float vignette = 0.6;\r\nuniform float haze = 0.014;\r\n\r\nfloat hash(vec2 p) {\r\n\tvec3 q = fract(vec3(p.xyx) * 0.1031);\r\n\tq += dot(q, q.yzx + 33.33);\r\n\treturn fract((q.x + q.y) * q.z);\r\n}\r\n\r\nfloat soft(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tf = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat t = mod(floor(TIME * 24.0), 241.0);\r\n\tfloat n = hash(floor(FRAGCOORD.xy / 1.5) + vec2(t * 7.13, t * 3.71)) - 0.5;\r\n\tvec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);\r\n\tfloat h = soft(UV * aspect * 3.0 + vec2(TIME * 0.03, TIME * 0.017)) - 0.5;\r\n\tfloat v = 1.0 - vignette * smoothstep(0.2, 0.95, distance(UV, vec2(0.5)));\r\n\tvec3 c = base * v + vec3(h * haze * v) + vec3(n * grain * (0.45 + 0.55 * v));\r\n\tCOLOR = vec4(max(c, vec3(0.0)), 1.0);\r\n}\r\n"






























var _phase =  ""
var _idx =  -1
var _wait =  0.0
var _since =  0.0
var _line: Label
var _caption: HBoxContainer
var _caption_text =  ""
var _caption_label: Label
var _ask: VBoxContainer
var _box: NameBox
var _ok: SlantButton
var _edit: LineEdit
var _name =  ""
var _rise =  0.0
var _line_rise =  0.0
var _line_w =  WRAP
var _done_t =  0.0
var _bench: DeviceBench
var _bench_done =  false
var _leaving =  false


class Mark extends Control:
	func _draw() -> void :
		SlantButton.fill(self, SlantButton.para(Rect2(Vector2.ZERO, size), SlantButton.SLANT * 2.0), Color.WHITE)


class NameBox extends Control:
	var lit =  0.0

	func _draw() -> void :
		var pts =  SlantButton.para(Rect2(Vector2.ZERO, size), SlantButton.SLANT)
		SlantButton.fill(self, pts, Color(0.0, 0.0, 0.0, 0.55))
		SlantButton.edge(self, pts, Color(1.0, 1.0, 1.0, 0.55 + 0.45 * lit), 2.0)


func _ready() -> void :
	theme = UIStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shader =  Shader.new()
	shader.code = GRAIN
	var mat =  ShaderMaterial.new()
	mat.shader = shader
	var bg =  ColorRect.new()
	bg.color = BG
	bg.material = mat
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_caption = HBoxContainer.new()
	_caption.add_theme_constant_override("separation", 12)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.modulate.a = 0.0
	var mark =  Mark.new()
	mark.custom_minimum_size = Vector2(24.0, 10.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_child(mark)
	_caption_label = _text("", CAPTION_SIZE, DIM)
	_caption.add_child(_caption_label)
	add_child(_caption)
	_name = _saved_name()
	_phase = "lines"
	_wait = LEAD_IN
	_start_bench.call_deferred()


func _text(s: String, fs: int, c: Color) -> Label:
	var l =  Label.new()
	l.text = s
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UIStyle.display())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	return l


func _start_bench() -> void :
	_bench = DeviceBench.new()
	_bench.name = "Bench"
	add_child(_bench)
	_bench.done.connect( func(r: Dictionary) -> void :
		_bench_done = true
		DeviceBench.apply(r, get_tree()))
	_bench.start()


func _process(dt: float) -> void :
	_since += dt
	if _phase == "lines" or _phase == "welcome":
		_wait -= dt
		if _wait <= 0.0:
			_next()
	elif _phase == "done" and not _leaving:
		_done_t += dt
		if _bench_done or _bench == null or _done_t > BENCH_WAIT:
			_leave()
	_layout()


func _layout() -> void :
	if is_instance_valid(_line):
		_line.size = Vector2(minf(_line_w, size.x - 64.0), 0.0)
		_line.size = Vector2(_line.size.x, _line.get_combined_minimum_size().y)
		_line.position = Vector2(roundf((size.x - _line.size.x) * 0.5), roundf(size.y * LINE_Y + _line_rise))
	_caption.size = _caption.get_combined_minimum_size()
	var top =  size.y * LINE_Y - CAPTION_GAP - _caption.size.y
	_caption.position = Vector2(roundf((size.x - _caption.size.x) * 0.5), roundf(top))
	if is_instance_valid(_ask):
		var lift =  0.0
		var kb =  DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
		var want =  _ask.get_combined_minimum_size()
		if kb > 0 and is_instance_valid(_edit) and _edit.has_focus():
			var k =  size.y / maxf(1.0, float(DisplayServer.window_get_size().y))
			var bottom =  (size.y + want.y) * 0.5
			lift = minf(0.0, size.y - float(kb) * k - 24.0 - bottom)
			lift = maxf(lift, - (size.y - want.y) * 0.5 + 24.0)
		_ask.size = want
		_ask.position = ((size - want) * 0.5).round() + Vector2(0.0, roundf(_rise + lift))



func _next() -> void :
	_idx += 1
	if _phase == "lines":
		if _idx >= LINES.size():
			_drop_line()
			_set_caption("")
			_wait = INF
			get_tree().create_timer(LINE_OUT + 0.25).timeout.connect(_show_ask)
			return
		var row: Array = LINES[_idx]
		_set_caption(str(row[0]))
		_say(str(row[1]), float(row[2]))
	elif _phase == "welcome":
		if _idx >= WELCOME.size():
			_drop_line()
			_phase = "done"
			return
		_say(str(WELCOME[_idx]), 0.0)


func _say(s: String, pause: float) -> void :
	var had =  is_instance_valid(_line)
	_drop_line()
	var text =  Lang.t(s)
	var l =  _text(text, LINE_SIZE, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate.a = 0.0
	l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	l.visible_ratio = 0.0
	add_child(l)
	_line = l
	_line_rise = RISE
	var full =  UIStyle.display().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE).x
	var rows =  ceilf(full / minf(WRAP, size.x - 64.0))
	_line_w = minf(WRAP, full / maxf(rows, 1.0) + LINE_SIZE * 2.0)
	var delay =  (LINE_OUT if had else 0.0) + pause
	var reveal =  clampf(text.length() * REVEAL_PER_CHAR, 0.25, 0.9)
	var t =  l.create_tween().set_parallel()
	t.tween_property(l, "modulate:a", 1.0, LINE_IN).set_delay(delay).set_trans(Tween.TRANS_SINE)
	t.tween_property(l, "visible_ratio", 1.0, reveal).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_line_rise", 0.0, LINE_IN).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_wait = delay + LINE_IN + _read_time(text)
	_since = - delay


func _read_time(text: String) -> float:
	var n =  0.0
	for i in text.length():
		n += 1.0 if text.unicode_at(i) > 11904 else 0.4
	return clampf(READ_BASE + n * READ_PER_CHAR, READ_MIN, READ_MAX)


func _drop_line() -> void :
	if not is_instance_valid(_line):
		return
	var old =  _line
	_line = null
	var top =  old.position.y
	var t =  old.create_tween().set_parallel()
	t.tween_property(old, "modulate:a", 0.0, LINE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(old, "position:y", top - 10.0, LINE_OUT).set_trans(Tween.TRANS_SINE)
	t.chain().tween_callback(old.queue_free)


func _set_caption(s: String) -> void :
	if s == _caption_text:
		return
	_caption_text = s
	var t =  _caption.create_tween()
	if _caption.modulate.a > 0.0:
		t.tween_property(_caption, "modulate:a", 0.0, LINE_OUT).set_trans(Tween.TRANS_SINE)
	if s == "":
		return
	t.tween_callback( func() -> void : _caption_label.text = Lang.t(s))
	t.tween_property(_caption, "modulate:a", 1.0, LINE_IN).set_trans(Tween.TRANS_SINE)


func _show_ask() -> void :
	_phase = "ask"
	_ask = VBoxContainer.new()
	_ask.alignment = BoxContainer.ALIGNMENT_CENTER
	_ask.add_theme_constant_override("separation", 26)
	_ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ask.modulate.a = 0.0
	var q =  _text(Lang.t(ASK), LINE_SIZE, Color.WHITE)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ask.add_child(q)
	_box = NameBox.new()
	_box.custom_minimum_size = BOX
	_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ask.add_child(_box)
	_edit = LineEdit.new()
	_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_edit.max_length = NetNames.NAME_MAX
	_edit.text = _name
	_edit.placeholder_text = Lang.t("玩家")
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edit.offset_left = BOX.y * SlantButton.SLANT
	_edit.offset_right = - BOX.y * SlantButton.SLANT
	_edit.add_theme_font_override("font", UIStyle.display())
	_edit.add_theme_font_size_override("font_size", 24)
	_edit.add_theme_color_override("font_color", Color.WHITE)
	_edit.add_theme_color_override("font_placeholder_color", Color(1.0, 1.0, 1.0, 0.3))
	_edit.add_theme_color_override("caret_color", Color.WHITE)
	_edit.add_theme_color_override("selection_color", Color(1.0, 1.0, 1.0, 0.25))
	for slot in ["normal", "focus", "read_only"]:
		_edit.add_theme_stylebox_override(slot, StyleBoxEmpty.new())
	_edit.text_changed.connect(_on_name_changed)
	_edit.text_submitted.connect( func(_t: String) -> void : _confirm())
	_edit.focus_entered.connect( func() -> void : _lit(1.0))
	_edit.focus_exited.connect( func() -> void : _lit(0.0))
	_box.add_child(_edit)
	_ok = SlantButton.make("Confirm", Lang.t("确认"), "play.png", BUTTON, true)
	_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ok.pressed.connect(_confirm)
	_ask.add_child(_ok)
	add_child(_ask)
	_on_name_changed(_name)
	_rise = RISE
	var t =  create_tween().set_parallel()
	t.tween_property(_ask, "modulate:a", 1.0, LINE_IN).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_rise", 0.0, LINE_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.chain().tween_callback( func() -> void :
		if is_instance_valid(_edit):
			_edit.grab_focus()
			_edit.caret_column = _edit.text.length())


func _lit(v: float) -> void :
	if not is_instance_valid(_box):
		return
	var box =  _box
	box.create_tween().tween_method( func(x: float) -> void :
		box.lit = x
		box.queue_redraw(), box.lit, v, 0.15)


func _on_name_changed(t: String) -> void :
	_name = t
	if is_instance_valid(_ok):
		_ok.modulate.a = 1.0 if t.strip_edges() != "" else 0.4


func _confirm() -> void :
	if _phase != "ask" or _name.strip_edges() == "":
		return
	_phase = "welcome"
	_save_name(_name.strip_edges())
	var old =  _ask
	_ask = null
	_edit = null
	_ok = null
	_box = null
	old.release_focus()
	var t =  old.create_tween()
	t.tween_property(old, "modulate:a", 0.0, LINE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(old.queue_free)
	_idx = -1
	_wait = LINE_OUT + 0.3


func _leave() -> void :
	_leaving = true
	GameSettings.onboarded = true
	GameSettings.save()
	var t =  create_tween()
	t.tween_property(self, "modulate:a", 0.0, LEAVE).set_trans(Tween.TRANS_SINE)
	t.tween_callback( func() -> void :
		finished.emit()
		queue_free())


func _gui_input(event: InputEvent) -> void :
	var mb =  event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_skip()


func _skip() -> void :
	if (_phase == "lines" or _phase == "welcome") and _since > LINE_IN + SKIP_AFTER and _wait < INF:
		_wait = 0.0


static func _saved_name() -> String:
	var cfg =  ConfigFile.new()
	if cfg.load(PREFS) != OK:
		return ""
	var n =  str(cfg.get_value("net", "name", "")).strip_edges()
	return "" if n == "玩家" else n.left(NetNames.NAME_MAX)


static func _save_name(n: String) -> void :
	var cfg =  ConfigFile.new()
	cfg.load(PREFS)
	cfg.set_value("net", "name", n)
	cfg.save(PREFS)
	Net.local_name = n


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
	elif k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_skip()
		get_viewport().set_input_as_handled()
