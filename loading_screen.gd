

























class_name LoadingScreen
extends CanvasLayer


const LAYER =  128


const HOLD_FRAMES =  10


const MIN_TIME =  0.7
const FADE_TIME =  0.3



const LOAD_TO =  0.78
const BACKDROP_ZOOM =  0.018
const BG_DIR =  "res://resources/ui/loading/"
const BG_LEFT =  290.0
const LOGO =  "res://resources/ui/menu/logo.png"
const LOGO_POS =  Vector2(34.0, 66.0)
const LOGO_H =  86.0
const NAME_SIZE =  72
const NAME_WIDTH =  600.0
const BAR_RECT =  Rect2(46.0, -104.0, 324.0, 18.0)
const SLIDE =  0.45


enum State{PAINT, LOAD, SWAP, HOLD, FADE}

var _tree: SceneTree
var _path =  ""
var _backdrop_tex: Texture2D
var _caption =  ""
var _backdrop: TextureRect
var _state =  State.PAINT
var _frames =  0
var _hold =  0
var _age =  0.0
var _fade =  0.0
var _k =  0.0
var _packed: PackedScene
var _boot =  false
var _threaded =  true
var _expected =  15.0
var _load_start =  0
var _load_ms =  0

static var pick =  -1
static var _last =  -1

var _root: Control
var _bar: SlantBar
var _phase: Label
var _percent: Label




static func to_scene(tree: SceneTree, path: String, backdrop: Texture2D = null, 
		caption: String = "") -> LoadingScreen:
	var ls =  LoadingScreen.new()
	ls.name = "LoadingScreen"
	ls._tree = tree
	ls._path = path
	ls._backdrop_tex = backdrop
	ls._caption = caption
	tree.root.add_child(ls)
	return ls


static func boot(tree: SceneTree, path: String, threaded: bool, expected_ms: int) -> LoadingScreen:
	var ls =  LoadingScreen.new()
	ls.name = "BootScreen"
	ls._tree = tree
	ls._path = path
	ls._boot = true
	ls._threaded = threaded
	ls._expected = maxf(float(expected_ms) / 1000.0, 1.0)
	tree.root.add_child.call_deferred(ls)
	return ls


func _ready() -> void :
	layer = LAYER


	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void :
	_root = Control.new()
	_root.name = "Root"
	_root.theme = UIStyle.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)

	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var back =  ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(back)
	var tex =  _background()
	if tex == null:
		tex = _backdrop_tex
	if tex != null:
		_backdrop = TextureRect.new()
		_backdrop.texture = tex
		_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		_backdrop.offset_left = BG_LEFT
		_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_backdrop)

	var slab =  MenuSlab.new()
	slab.name = "Slab"
	slab.anchor_bottom = 1.0
	slab.offset_right = slab.top_width + slab.stripe + 40.0
	slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(slab)

	var logo_tex =  load(LOGO) as Texture2D
	if logo_tex != null:
		var logo =  TextureRect.new()
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo.position = LOGO_POS
		logo.size = Vector2(LOGO_H * logo_tex.get_width() / float(logo_tex.get_height()), LOGO_H)
		slab.add_child(logo)

	if _caption != "":
		var title =  UIStyle.title(_caption, NAME_SIZE, Color.WHITE)
		title.add_theme_color_override("font_outline_color", Color.BLACK)
		title.add_theme_constant_override("outline_size", 10)
		title.anchor_top = 1.0
		title.anchor_bottom = 1.0
		title.offset_left = BAR_RECT.position.x + 6.0
		title.offset_right = title.offset_left + NAME_WIDTH
		title.offset_top = BAR_RECT.position.y - 150.0
		title.offset_bottom = BAR_RECT.position.y - 64.0
		title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var f =  title.get_theme_font("font")
		var px =  NAME_SIZE
		while f != null and px > 24 and f.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > NAME_WIDTH:
			px -= 2
		title.add_theme_font_size_override("font_size", px)
		slab.add_child(title)

	var head =  HBoxContainer.new()
	head.anchor_top = 1.0
	head.anchor_bottom = 1.0
	head.offset_left = BAR_RECT.position.x + BAR_RECT.size.y * SlantButton.SLANT
	head.offset_right = BAR_RECT.end.x
	head.offset_top = BAR_RECT.position.y - 52.0
	head.offset_bottom = BAR_RECT.position.y - 8.0
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slab.add_child(head)
	_phase = UIStyle.label("准备中", 20, Color(0.78, 0.78, 0.78))
	_phase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phase.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_phase)
	_percent = UIStyle.title("0%", 34, Color.WHITE)
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_percent.size_flags_vertical = Control.SIZE_SHRINK_END
	_percent.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(_percent)

	_bar = SlantBar.new()
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_left = BAR_RECT.position.x
	_bar.offset_right = BAR_RECT.end.x
	_bar.offset_top = BAR_RECT.position.y
	_bar.offset_bottom = BAR_RECT.end.y
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slab.add_child(_bar)

	slab.position.x = - slab.offset_right
	var t =  slab.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(slab, "position:x", 0.0, SLIDE)


static func _background() -> Texture2D:
	var files: Array[String] = []
	for f in ResourceLoader.list_directory(BG_DIR):
		if f.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
			files.append(f)
	if files.is_empty():
		return null
	files.sort()
	var i =  pick % files.size() if pick >= 0 else randi() % files.size()
	if pick < 0 and files.size() > 1 and i == _last:
		i = (i + 1) % files.size()
	_last = i
	return load(BG_DIR + files[i]) as Texture2D


class SlantBar extends Control:
	var k =  0.0

	func set_k(v: float) -> void :
		if absf(v - k) > 0.0005:
			k = v
			queue_redraw()

	func _draw() -> void :
		var w =  size.x
		var h =  size.y
		if w < 4.0 or h < 2.0:
			return
		var pts =  SlantButton.shape(w, h)
		SlantButton.fill(self, pts, Color.WHITE)
		var inner =  Geometry2D.offset_polygon(pts, - maxf(1.5, h * 0.14), Geometry2D.JOIN_MITER)
		if inner.is_empty():
			return
		SlantButton.fill(self, inner[0], Color.BLACK)
		var cut =  PackedVector2Array([Vector2( - h, - h), Vector2(w * clampf(k, 0.0, 1.0), - h), 
			Vector2(w * clampf(k, 0.0, 1.0), h * 2.0), Vector2( - h, h * 2.0)])
		for part in Geometry2D.intersect_polygons(inner[0], cut):
			SlantButton.fill(self, part, Color.WHITE)


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _boot:
		BootGuard.closed(int(_age * 1000.0))


func _process(dt: float) -> void :
	_age += dt
	if _backdrop != null:
		_backdrop.pivot_offset = _backdrop.size * 0.5
		_backdrop.scale = Vector2.ONE * (1.0 + _age * BACKDROP_ZOOM)
	match _state:
		State.PAINT:


			_frames += 1
			if _frames >= 2:
				_begin_load()
		State.LOAD:
			_poll_load()
		State.SWAP:
			if _age >= MIN_TIME:
				_swap()
		State.HOLD:
			_k = minf(1.0, _k + dt * 4.0)
			_hold -= 1
			if _hold <= 0:
				_state = State.FADE
		State.FADE:
			_fade += dt / FADE_TIME
			_root.modulate.a = 1.0 - clampf(_fade, 0.0, 1.0)
			if _fade >= 1.0:
				if _boot:
					BootGuard.done(_load_ms)
				queue_free()
				return
	_draw_bar()


func _begin_load() -> void :
	_load_start = Time.get_ticks_msec()
	if not _threaded:
		_packed = load(_path) as PackedScene
		_load_ms = Time.get_ticks_msec() - _load_start
		_k = LOAD_TO
		_state = State.SWAP
		return
	var err =  ResourceLoader.load_threaded_request(_path, "PackedScene")
	if err != OK:

		push_warning("LoadingScreen: threaded load of %s refused (%d)" % [_path, err])
		_packed = load(_path) as PackedScene
		_state = State.SWAP
		return
	_phase.text = "载入资源"
	_state = State.LOAD


func _poll_load() -> void :
	var progress: Array = []
	match ResourceLoader.load_threaded_get_status(_path, progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var p: float = float(progress[0]) if not progress.is_empty() else 0.0
			if _boot:
				var t =  float(Time.get_ticks_msec() - _load_start) / 1000.0
				p = maxf(p, 1.0 - exp(-1.6 * t / _expected))
			_k = maxf(_k, 0.04 + (LOAD_TO - 0.04) * p)
		ResourceLoader.THREAD_LOAD_LOADED:
			_packed = ResourceLoader.load_threaded_get(_path) as PackedScene
			_load_ms = Time.get_ticks_msec() - _load_start
			_k = maxf(_k, LOAD_TO)
			_state = State.SWAP
		_:
			push_error("LoadingScreen: cannot load %s" % _path)
			_packed = load(_path) as PackedScene
			_state = State.SWAP




func _swap() -> void :
	_phase.text = "构建场地"
	_k = maxf(_k, LOAD_TO + 0.06)
	if _packed != null:
		_tree.change_scene_to_packed(_packed)
	else:
		_tree.change_scene_to_file(_path)

	_tree.paused = false
	_hold = HOLD_FRAMES
	_state = State.HOLD


func _draw_bar() -> void :
	if _bar == null:
		return
	_bar.set_k(_k)
	_percent.text = "%d%%" % roundi(clampf(_k, 0.0, 1.0) * 100.0)
	if _state == State.HOLD and _k > 0.98:
		_phase.text = "就绪"
