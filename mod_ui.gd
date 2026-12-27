class_name ModUI
extends RefCounted

const PANELS_MAX =  32
const ITEMS_MAX =  40
const HUD_MAX =  128
const TEXT_MAX =  400
const ANCHORS =  {"top_left": Control.PRESET_TOP_LEFT, "top": Control.PRESET_CENTER_TOP, "top_right": Control.PRESET_TOP_RIGHT, 
	"left": Control.PRESET_CENTER_LEFT, "center": Control.PRESET_CENTER, "right": Control.PRESET_CENTER_RIGHT, 
	"bottom_left": Control.PRESET_BOTTOM_LEFT, "bottom": Control.PRESET_CENTER_BOTTOM, "bottom_right": Control.PRESET_BOTTOM_RIGHT}

static var panels =  {}
static var huds =  {}
static var _released =  false


static func reset() -> void :
	for k: String in panels.keys():
		_free(panels[k])
	panels.clear()
	for k: String in huds.keys():
		_free(huds[k])
	huds.clear()
	_recapture()


static func clear_mod(mod_id: String) -> void :
	for k: String in panels.keys():
		if k.begins_with(mod_id + "/"):
			_free(panels[k])
			panels.erase(k)
	for k: String in huds.keys():
		if k.begins_with(mod_id + "/"):
			_free(huds[k])
			huds.erase(k)
	_recapture()


static func _free(n: Variant) -> void :
	if is_instance_valid(n):
		(n as Node).queue_free()


static func _layer() -> CanvasLayer:
	var h =  ModScripts.hud
	return h if h != null and is_instance_valid(h) else null


static func _player() -> Player:
	return ModNet.local_player()


static func open_count() -> int:
	var n =  0
	for k: String in panels:
		if is_instance_valid(panels[k]):
			n += 1
	return n


static func open(mod_id: String, client_side: bool, id: String, spec: Dictionary) -> void :
	var layer =  _layer()
	if layer == null:
		return
	var key =  mod_id + "/" + id
	if panels.has(key):
		_free(panels[key])
		panels.erase(key)
	elif open_count() >= PANELS_MAX:
		return
	var root =  PanelContainer.new()
	root.name = "ModPanel_" + id.validate_node_name()
	root.theme = UIStyle.theme()
	root.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.PANEL_FILL, UIStyle.PANEL_EDGE))
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("mod", mod_id)
	root.set_meta("client", client_side)
	root.set_meta("id", id)
	var width =  clampf(ModApi._num(spec.get("width"), 380.0), 160.0, 1200.0) * (1.25 if TouchInput.active else 1.0)
	root.custom_minimum_size = Vector2(width, 0.0)
	var margin =  MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	root.add_child(margin)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	var head =  HBoxContainer.new()
	col.add_child(head)
	var title =  UIStyle.label(str(spec.get("title", "")).left(80), 24, UIStyle.TEXT, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if bool(spec.get("close", true)):
		var x =  Button.new()
		x.text = "×"
		x.custom_minimum_size = Vector2(44, 44) * (1.3 if TouchInput.active else 1.0)
		x.pressed.connect( func() -> void : _closed(root, true))
		head.add_child(x)
	head.visible = title.text != "" or bool(spec.get("close", true))
	var items: Variant = spec.get("items", [])
	if items is Dictionary:
		items = (items as Dictionary).values()
	var n =  0
	for it: Variant in (items as Array) if items is Array else []:
		if n >= ITEMS_MAX:
			break
		if it is Dictionary:
			var c =  _item(root, it)
			if c != null:
				col.add_child(c)
				n += 1
	layer.add_child(root)
	var anchor =  str(spec.get("anchor", "center"))
	_place(root, anchor, ModApi._num(spec.get("x"), 0.0), ModApi._num(spec.get("y"), 0.0))
	panels[key] = root
	if bool(spec.get("modal", true)):
		root.set_meta("modal", true)
		var p =  _player()
		if p != null:
			p.set_mouse_captured(false)
			_released = true
		_touch(false)


static func _place(c: Control, anchor: String, x: float, y: float) -> void :
	var keep =  c.size.x > 1.0 and c.size.y > 1.0
	c.set_anchors_and_offsets_preset(ANCHORS.get(anchor, Control.PRESET_CENTER), Control.PRESET_MODE_KEEP_SIZE if keep else Control.PRESET_MODE_MINSIZE, 24)
	c.position += Vector2(x, y)
	c.reset_size.call_deferred()


static func _item(root: Control, it: Dictionary) -> Control:
	var type =  str(it.get("type", "text"))
	var wid =  str(it.get("id", ""))
	var label =  str(it.get("text", "")).left(TEXT_MAX)
	var tall =  52.0 if TouchInput.active else 40.0
	match type:
		"text":
			var l =  UIStyle.label(label, int(clampf(ModApi._num(it.get("size"), 18.0), 10.0, 48.0)), UIStyle.TEXT_DIM if bool(it.get("dim", false)) else UIStyle.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var c: Variant = ModFX.color(it.get("color"))
			if c != null:
				l.add_theme_color_override("font_color", c)
			return l
		"button":
			var b =  Button.new()
			b.text = label
			b.custom_minimum_size = Vector2(0, tall)
			b.pressed.connect( func() -> void : _event(root, wid, true))
			return b
		"toggle":
			var t =  CheckButton.new()
			t.text = label
			t.button_pressed = bool(it.get("value", false))
			t.custom_minimum_size = Vector2(0, tall)
			t.toggled.connect( func(on: bool) -> void : _event(root, wid, on))
			return t
		"slider":
			var box =  VBoxContainer.new()
			var top =  HBoxContainer.new()
			var name_l =  UIStyle.label(label, 17)
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var val_l =  UIStyle.label("", 17, UIStyle.ACCENT, 600)
			top.add_child(name_l)
			top.add_child(val_l)
			box.add_child(top)
			var s =  HSlider.new()
			s.min_value = ModApi._num(it.get("min"), 0.0)
			s.max_value = maxf(s.min_value + 0.0001, ModApi._num(it.get("max"), 1.0))
			s.step = maxf(0.0, ModApi._num(it.get("step"), 0.0)) if ModApi._num(it.get("step"), 0.0) > 0.0 else 0.0
			s.value = ModApi._num(it.get("value"), s.min_value)
			s.custom_minimum_size = Vector2(0, tall * 0.7)
			var fmt =  func(v: float) -> void : val_l.text = str(snappedf(v, 0.01)) if s.step < 1.0 else str(int(v))
			fmt.call(s.value)
			s.value_changed.connect( func(v: float) -> void :
				fmt.call(v)
				if not s.has_meta("drag"):
					_event(root, wid, v))
			s.drag_started.connect( func() -> void : s.set_meta("drag", true))
			s.drag_ended.connect( func(_changed: bool) -> void :
				s.remove_meta("drag")
				_event(root, wid, s.value))
			box.add_child(s)
			return box
		"list":
			var o =  OptionButton.new()
			var opts: Variant = it.get("items", [])
			for x: Variant in (opts as Array) if opts is Array else []:
				o.add_item(str(x).left(60))
			o.selected = clampi(int(ModApi._num(it.get("value"), 1.0)) - 1, 0, maxi(0, o.item_count - 1))
			o.custom_minimum_size = Vector2(0, tall)
			o.item_selected.connect( func(i: int) -> void : _event(root, wid, i + 1))
			return o
		"input":
			var e =  LineEdit.new()
			e.placeholder_text = label
			e.text = str(it.get("value", "")).left(TEXT_MAX)
			e.max_length = TEXT_MAX
			e.custom_minimum_size = Vector2(0, tall)
			e.text_submitted.connect( func(t: String) -> void : _event(root, wid, t))
			e.focus_exited.connect( func() -> void : _event(root, wid, e.text))
			return e
		"image":
			var tex =  _texture(str(root.get_meta("mod")), str(it.get("image", "")))
			if tex == null:
				return null
			var r =  TextureRect.new()
			r.texture = tex
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			r.custom_minimum_size = Vector2(0, clampf(ModApi._num(it.get("height"), 96.0), 8.0, 600.0))
			return r
		"bar":
			return _bar_control(it)
		"row":
			var row =  HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var sub: Variant = it.get("items", [])
			for x: Variant in (sub as Array) if sub is Array else []:
				if x is Dictionary:
					var c =  _item(root, x)
					if c != null:
						c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						row.add_child(c)
			return row
	return null


static func _bar_control(it: Dictionary) -> Control:
	var box =  VBoxContainer.new()
	var text =  str(it.get("text", ""))
	if text != "":
		box.add_child(UIStyle.label(text.left(80), 16))
	var p =  ProgressBar.new()
	p.min_value = 0.0
	p.max_value = 1.0
	p.step = 0.0
	p.value = clampf(ModApi._num(it.get("value"), 0.0), 0.0, 1.0)
	p.show_percentage = false
	p.custom_minimum_size = Vector2(ModApi._num(it.get("width"), 0.0), clampf(ModApi._num(it.get("height"), 12.0), 4.0, 60.0))
	var bg =  StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.border_color = UIStyle.BOX_EDGE
	bg.set_border_width_all(1)
	var fill =  StyleBoxFlat.new()
	var c: Variant = ModFX.color(it.get("color", "#e9a843"))
	fill.bg_color = c if c != null else UIStyle.ACCENT
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fill)
	box.add_child(p)
	box.set_meta("bar", p)
	return box


static func _texture(mod_id: String, rel: String) -> Texture2D:
	var p =  Mods.find(mod_id)
	if p == null or rel == "":
		return null
	var file =  p.path(rel)
	if file == "" or not ModAssets.exists(file):
		return null
	return ModAssets.texture(file)


static func _event(root: Control, wid: String, value: Variant) -> void :
	if not is_instance_valid(root) or wid == "":
		return
	var mod_id =  str(root.get_meta("mod"))
	var id =  str(root.get_meta("id"))
	if bool(root.get_meta("client")):
		ModScripts.ui_event(mod_id, true, id, wid, value, _player())
	else:
		ModNet.wish(ModNet.Wish.UI, [mod_id, id, wid, value])


static func _closed(root: Control, notify: bool) -> void :
	if not is_instance_valid(root):
		return
	var key =  str(root.get_meta("mod")) + "/" + str(root.get_meta("id"))
	if notify:
		_event(root, "close", true)
	panels.erase(key)
	root.queue_free()
	_recapture()


static func close(mod_id: String, _client_side: bool, id: String) -> void :
	var key =  mod_id + "/" + id
	if panels.has(key):
		var root: Variant = panels[key]
		panels.erase(key)
		_free(root)
	_recapture()


static func close_top() -> bool:
	var keys =  panels.keys()
	for i in range(keys.size() - 1, -1, -1):
		var root: Variant = panels[keys[i]]
		if is_instance_valid(root) and bool((root as Control).get_meta("modal", false)):
			_closed(root as Control, true)
			return true
	return false


static func release(hide_touch: bool) -> void :
	var p =  _player()
	if p != null and is_instance_valid(p):
		p.set_mouse_captured(false)
	_released = true
	_touch( not hide_touch)


static func recapture() -> void :
	_recapture()


static func _recapture() -> void :
	if not _released:
		return
	for k: String in panels:
		var r: Variant = panels[k]
		if is_instance_valid(r) and not (r as Node).is_queued_for_deletion() and bool((r as Control).get_meta("modal", false)):
			return
	if ModGui.holds_mouse():
		_touch( not ModGui.has_modal())
		return
	_released = false
	_touch(true)
	var p =  _player()
	if p != null and is_instance_valid(p) and p.is_inside_tree() and not p.get_tree().paused:
		p.set_mouse_captured(true)


static func _touch(on: bool) -> void :
	if not ModScripts.live():
		return
	var tc: Variant = ModScripts.world.get("_touch")
	if tc is TouchControls and is_instance_valid(tc):
		(tc as TouchControls).set_shown(on)


static func modal_open() -> bool:
	if ModGui.holds_mouse():
		return true
	for k: String in panels:
		var r: Variant = panels[k]
		if is_instance_valid(r) and not (r as Node).is_queued_for_deletion() and bool((r as Control).get_meta("modal", false)):
			return true
	return false


static func image(mod_id: String, key: String, rel: String, opts: Dictionary) -> void :
	var layer =  _layer()
	if layer == null:
		return
	var k =  mod_id + "/" + key
	if rel == "":
		if huds.has(k):
			_free(huds[k])
			huds.erase(k)
		return
	var tex =  _texture(mod_id, rel)
	if tex == null:
		return
	var r: TextureRect = huds.get(k) as TextureRect if huds.has(k) and huds[k] is TextureRect and is_instance_valid(huds[k]) else null
	if r == null:
		if huds.size() >= HUD_MAX:
			return
		if huds.has(k):
			_free(huds[k])
		r = TextureRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		layer.add_child(r)
		huds[k] = r
	r.texture = tex
	var c: Variant = ModFX.color(opts.get("color"))
	r.modulate = c if c != null else Color.WHITE
	if bool(opts.get("fill", false)):
		r.custom_minimum_size = Vector2.ZERO
		r.stretch_mode = TextureRect.STRETCH_TILE if bool(opts.get("tile", false)) else TextureRect.STRETCH_SCALE
		r.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if bool(opts.get("tile", false)) else CanvasItem.TEXTURE_REPEAT_PARENT_NODE
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var size =  Vector2(clampf(ModApi._num(opts.get("w"), 96.0), 4.0, 2048.0), clampf(ModApi._num(opts.get("h"), 96.0), 4.0, 2048.0))
	r.custom_minimum_size = size
	r.size = size
	_place(r, str(opts.get("anchor", "top_left")), ModApi._num(opts.get("x"), 0.0), ModApi._num(opts.get("y"), 0.0))


static func progress(mod_id: String, spec: Dictionary) -> void :
	var layer =  _layer()
	var k =  mod_id + "/@ring"
	var cur: Variant = huds.get(k)
	var r: Ring = cur as Ring if is_instance_valid(cur) and cur is Ring else null
	if spec.is_empty():
		if r != null:
			r.finish(false)
		huds.erase(k)
		return
	if layer == null:
		return
	if r == null:
		if huds.size() >= HUD_MAX:
			return
		r = Ring.new()
		layer.add_child(r)
		huds[k] = r
	r.setup(spec)


static func ring_value(mod_id: String) -> float:
	var r: Variant = huds.get(mod_id + "/@ring")
	return (r as Ring).fill() if is_instance_valid(r) and r is Ring else -1.0


static func text(mod_id: String, key: String, words: String, opts: Dictionary) -> void :
	var layer =  _layer()
	if layer == null:
		return
	var k =  mod_id + "/" + key
	if words == "":
		if huds.has(k):
			_free(huds[k])
			huds.erase(k)
		return
	var cur: Variant = huds.get(k)
	var l: Label = cur as Label if is_instance_valid(cur) and cur is Label else null
	if l == null:
		if huds.size() >= HUD_MAX:
			return
		if huds.has(k):
			_free(huds[k])
		l = Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(l)
		huds[k] = l
	l.text = words.left(TEXT_MAX)
	var size =  int(clampf(ModApi._num(opts.get("size"), 20.0), 8.0, 96.0))
	l.add_theme_font_size_override("font_size", size)
	var face =  str(opts.get("font", "ui"))
	l.add_theme_font_override("font", _mono() if face == "mono" else (UIStyle.display() if face == "display" else UIStyle.font(int(ModApi._num(opts.get("weight"), 500.0)))))
	var c: Variant = ModFX.color(opts.get("color"))
	l.add_theme_color_override("font_color", c if c != null else Color.WHITE)
	var oc: Variant = ModFX.color(opts.get("outline", "#000000c0"))
	l.add_theme_color_override("font_outline_color", oc if oc != null else Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", int(clampf(ModApi._num(opts.get("outline_size"), maxf(2.0, size / 8.0)), 0.0, 16.0)))
	var anchor =  str(opts.get("anchor", "top_left"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if anchor.ends_with("right") else (HORIZONTAL_ALIGNMENT_LEFT if anchor.ends_with("left") else HORIZONTAL_ALIGNMENT_CENTER)
	l.size = Vector2.ZERO
	_place(l, anchor, ModApi._num(opts.get("x"), 0.0), ModApi._num(opts.get("y"), 0.0))


static func text_of(mod_id: String, key: String) -> String:
	var l: Variant = huds.get(mod_id + "/" + key)
	return (l as Label).text if is_instance_valid(l) and l is Label else ""


static var _mono_font: Font


static func _mono() -> Font:
	if _mono_font == null:
		var f =  SystemFont.new()
		f.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "DejaVu Sans Mono", "Droid Sans Mono", "monospace"])
		f.fallbacks = [UIStyle.font(500)] as Array[Font]
		_mono_font = f
	return _mono_font


class Ring extends Control:
	const RADIUS =  24.0
	const WIDTH =  4.0
	const OUT =  0.22
	var length =  0.6
	var t =  0.0
	var delay =  0.0
	var fixed =  -1.0
	var tint =  Color(1, 1, 1)
	var caption =  ""
	var ending =  -1.0
	var done =  false

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		process_mode = Node.PROCESS_MODE_ALWAYS

	func setup(spec: Dictionary) -> void :
		ending = -1.0
		done = false
		var c: Variant = ModFX.color(spec.get("color"))
		tint = c if c != null else Color(1, 1, 1)
		caption = str(spec.get("text", "")).left(60)
		if spec.has("value"):
			fixed = clampf(ModApi._num(spec.value, 0.0), 0.0, 1.0)
		else:
			fixed = -1.0
			length = clampf(ModApi._num(spec.get("time"), 0.6), 0.05, 60.0)
			delay = clampf(ModApi._num(spec.get("delay"), 0.0), 0.0, 5.0)
			t = 0.0
		modulate.a = 1.0
		queue_redraw()

	func fill() -> float:
		return fixed if fixed >= 0.0 else clampf((t - delay) / maxf(length - delay, 0.001), 0.0, 1.0)

	func finish(full: bool) -> void :
		if ending < 0.0:
			ending = 0.0
			done = full

	func _process(dt: float) -> void :
		if fixed < 0.0:
			t += dt
			if t >= length and ending < 0.0:
				finish(true)
		if ending >= 0.0:
			ending += dt
			modulate.a = clampf(1.0 - ending / OUT, 0.0, 1.0)
			if ending >= OUT:
				queue_free()
				return
		elif fixed < 0.0 and delay > 0.0:
			modulate.a = clampf(t / maxf(delay, 0.001), 0.0, 1.0)
		queue_redraw()

	func _draw() -> void :
		var k =  1.35 if TouchInput.active else 1.0
		var r =  RADIUS * k
		var w =  WIDTH * k
		var mid =  size * 0.5
		draw_arc(mid, r, 0.0, TAU, 64, Color(0, 0, 0, 0.45), w + 3.0, true)
		draw_arc(mid, r, 0.0, TAU, 64, Color(1, 1, 1, 0.16), w, true)
		var f =  1.0 if done else fill()
		if f > 0.001:
			draw_arc(mid, r, - PI * 0.5, - PI * 0.5 + TAU * f, maxi(8, int(64 * f)), tint, w, true)
		if caption != "":
			var font =  UIStyle.font(500)
			var fs =  int(16 * k)
			var tw =  font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at =  mid + Vector2( - tw * 0.5, r + 12.0 * k + fs)
			draw_string_outline(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.7))
			draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95))


static func bar(mod_id: String, key: String, value: Variant, opts: Dictionary) -> void :
	var layer =  _layer()
	if layer == null:
		return
	var k =  mod_id + "/" + key
	if value == null:
		if huds.has(k):
			_free(huds[k])
			huds.erase(k)
		return
	var box: Control = huds.get(k) as Control if huds.has(k) and is_instance_valid(huds[k]) and (huds[k] as Node).has_meta("bar") else null
	var spec =  opts.duplicate()
	spec.value = value
	if not spec.has("width"):
		spec.width = 260.0
	if box == null:
		if huds.size() >= HUD_MAX:
			return
		if huds.has(k):
			_free(huds[k])
		box = _bar_control(spec)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(box)
		huds[k] = box
	var p: ProgressBar = box.get_meta("bar")
	p.value = clampf(ModApi._num(value, 0.0), 0.0, 1.0)
	var c: Variant = ModFX.color(opts.get("color"))
	if c != null:
		(p.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = c
	if box.get_child_count() > 1 and opts.has("text"):
		(box.get_child(0) as Label).text = str(opts.text).left(80)
	_place(box, str(opts.get("anchor", "bottom")), ModApi._num(opts.get("x"), 0.0), ModApi._num(opts.get("y"), -140.0))


static func bar_value(mod_id: String, key: String) -> float:
	var k =  mod_id + "/" + key
	if not huds.has(k) or not is_instance_valid(huds[k]):
		return -1.0
	return ((huds[k] as Control).get_meta("bar") as ProgressBar).value


static func panel_of(mod_id: String, id: String) -> Control:
	var r: Variant = panels.get(mod_id + "/" + id)
	return r as Control if is_instance_valid(r) else null
