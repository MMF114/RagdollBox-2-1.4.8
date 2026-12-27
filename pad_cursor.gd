class_name PadCursor
extends CanvasLayer

const SPEED =  1.25
const CURVE =  1.7
const OVER =  0.55
const SCROLL_GAP =  0.06
const SCROLL_STEP =  0.55
const REPEAT_IN =  0.36
const REPEAT =  0.1
const ECHO_MS =  300
const ECHO_PX =  4.0
const DOUBLE_MS =  350
const COVER =  0.9
const NAV =  [Gamepad.UP, Gamepad.DOWN, Gamepad.LEFT, Gamepad.RIGHT]
const DIRS =  {Gamepad.UP: Vector2.UP, Gamepad.DOWN: Vector2.DOWN, Gamepad.LEFT: Vector2.LEFT, Gamepad.RIGHT: Vector2.RIGHT}
const TABS =  ["TabButton", "ChoiceTab"]

var at =  Vector2.ZERO

var _mask =  0
var _warps: Array = []
var _scroll =  0.0
var _nav_code =  0
var _nav_t =  0.0
var _click_ms =  0
var _click_at =  Vector2.ZERO
var _pending: Control
var _face: Control
var _items: Array = []
var _blocks: Array = []
var _idx =  0


func _ready() -> void :
	layer = 127
	process_mode = Node.PROCESS_MODE_ALWAYS
	_face = Control.new()
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_draw_face)
	add_child(_face)
	visible = false


func _drawn() -> bool:
	return BackgroundRun.active() or not DisplayServer.has_feature(DisplayServer.FEATURE_MOUSE) or OS.has_feature("mobile")


func _size() -> Vector2:
	return get_viewport().get_visible_rect().size


func enter() -> void :
	var vp =  _size()
	visible = _drawn()
	var f =  get_viewport().gui_get_focus_owner()
	if f != null and f.is_visible_in_tree():
		at = _rect(f).get_center()
	elif _drawn():
		if at == Vector2.ZERO:
			at = vp * 0.5
	else:
		at = get_viewport().get_mouse_position()
	if not Rect2(Vector2.ZERO, vp).has_point(at):
		at = vp * 0.5
	_nav_code = 0
	_move_to(at, true)


func leave() -> void :
	drop()
	visible = false
	_pending = null


func drop() -> void :
	if _mask & MOUSE_BUTTON_MASK_LEFT:
		_button(MOUSE_BUTTON_LEFT, false)
	if _mask & MOUSE_BUTTON_MASK_RIGHT:
		_button(MOUSE_BUTTON_RIGHT, false)
	_mask = 0


func is_echo(mm: InputEventMouseMotion) -> bool:
	if _drawn():
		return false
	var now =  Time.get_ticks_msec()
	while not _warps.is_empty() and now - int(_warps[0][1]) > ECHO_MS:
		_warps.pop_front()
	for w: Array in _warps:
		if (w[0] as Vector2).distance_to(mm.position) <= ECHO_PX:
			return true
	return false


func tick(real: float, stick: Vector2, scroll: Vector2, down: Dictionary) -> void :
	if _pending != null:
		var c =  _pending
		_pending = null
		if is_instance_valid(c) and c.is_visible_in_tree():
			_move_to(_rect(c).get_center(), true)
	var l =  stick.length()
	if l > 0.0:
		var k =  SPEED * _size().y * pow(l, CURVE) * real
		if _mask == 0 and _clickable(get_viewport().gui_get_hovered_control()):
			k *= OVER
		_move_to(at + stick / l * k)
	if absf(scroll.y) > 0.0:
		_scroll -= real
		if _scroll <= 0.0:
			_scroll = SCROLL_GAP
			_wheel(MOUSE_BUTTON_WHEEL_DOWN if scroll.y > 0.0 else MOUSE_BUTTON_WHEEL_UP, SCROLL_STEP * absf(scroll.y))
			_motion.call_deferred(Vector2.ZERO)
	else:
		_scroll = 0.0
	if _nav_code != 0:
		if not down.has(_nav_code):
			_nav_code = 0
		else:
			_nav_t -= real
			if _nav_t <= 0.0:
				_nav_t = REPEAT
				nav(DIRS[_nav_code])


func press(code: int) -> void :
	if code in NAV:
		_nav_code = code
		_nav_t = REPEAT_IN
		nav(DIRS[code])
		return
	var kb =  Gamepad.current.keyboard
	if kb.is_open():
		match code:
			Gamepad.X:
				kb.erase()
				return
			Gamepad.Y:
				kb.put(" ")
				return
			Gamepad.B:
				kb.close()
				return
			Gamepad.START:
				kb.submit()
				return
	match code:
		Gamepad.A:
			_button(MOUSE_BUTTON_LEFT, true)
		Gamepad.X:
			_button(MOUSE_BUTTON_RIGHT, true)
		Gamepad.B, Gamepad.START:
			Gamepad.current.back()
		Gamepad.BACK:
			Gamepad.current.run_entry("spawn")
		Gamepad.LB:
			tab(-1)
		Gamepad.RB:
			tab(1)


func release(code: int) -> void :
	match code:
		Gamepad.A:
			if _mask & MOUSE_BUTTON_MASK_LEFT:
				_button(MOUSE_BUTTON_LEFT, false)
				Gamepad.current.keyboard.open_for_focus.call_deferred()
		Gamepad.X:
			if _mask & MOUSE_BUTTON_MASK_RIGHT:
				_button(MOUSE_BUTTON_RIGHT, false)


func _move_to(to: Vector2, force =  false) -> void :
	var vp =  _size()
	to = Vector2(clampf(to.x, 0.0, vp.x - 1.0), clampf(to.y, 0.0, vp.y - 1.0))
	var rel =  to - at
	if rel.is_zero_approx() and not force:
		return
	at = to
	if not _drawn():
		_warps.append([at, Time.get_ticks_msec()])
		if _warps.size() > 12:
			_warps.pop_front()
		get_viewport().warp_mouse(at)
	else:
		_face.queue_redraw()
	_motion(rel)


func _motion(rel: Vector2) -> void :
	var ev =  InputEventMouseMotion.new()
	ev.device = Gamepad.DEVICE
	ev.position = at
	ev.global_position = at
	ev.relative = rel
	ev.screen_relative = rel
	ev.button_mask = _mask
	get_tree().root.push_input(ev, true)


func _button(index: MouseButton, on: bool, where =  Vector2.INF) -> void :
	var bit =  1 << (index - 1)
	_mask = (_mask | bit) if on else (_mask & ~ bit)
	var ev =  InputEventMouseButton.new()
	ev.device = Gamepad.DEVICE
	ev.button_index = index
	ev.pressed = on
	ev.position = at if where == Vector2.INF else where
	ev.global_position = ev.position
	ev.button_mask = _mask
	if on and index == MOUSE_BUTTON_LEFT:
		var now =  Time.get_ticks_msec()
		if now - _click_ms < DOUBLE_MS and _click_at.distance_to(ev.position) < 12.0:
			ev.double_click = true
			_click_ms = 0
		else:
			_click_ms = now
		_click_at = ev.position
	get_tree().root.push_input(ev, true)


func _wheel(index: MouseButton, factor: float) -> void :
	for on: bool in [true, false]:
		var ev =  InputEventMouseButton.new()
		ev.device = Gamepad.DEVICE
		ev.button_index = index
		ev.pressed = on
		ev.factor = factor
		ev.position = at
		ev.global_position = at
		ev.button_mask = _mask
		get_tree().root.push_input(ev, true)


static func _rect(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)


static func _clickable(c: Control) -> bool:
	if c == null or c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if c is BaseButton:
		return not (c as BaseButton).disabled
	if c is Slider:
		return (c as Slider).editable
	if c is ScrollBar:
		return false
	return c is LineEdit or c is TextEdit or c is ItemList or c is Tree or c is TabBar or c is SpinBox\
	or c.focus_mode == Control.FOCUS_ALL


func _gather() -> void :
	_items.clear()
	_blocks.clear()
	_idx = 0
	_walk(get_tree().root, 0, 0, 0)
	if _blocks.is_empty():
		return
	var top: Array = _blocks[0]
	for b: Array in _blocks:
		if _before(top, b):
			top = b
	var kept: Array = []
	for it: Array in _items:
		if _before(top, it):
			kept.append(it)
	_items = kept


static func _before(a: Array, b: Array) -> bool:
	for i in 3:
		if int(a[i]) != int(b[i]):
			return int(a[i]) < int(b[i])
	return false


func _walk(n: Node, lay: int, z: int, deep: int) -> void :
	if n == self or n == Gamepad.current.wheel or (n is Viewport and n != get_tree().root):
		return
	if n is CanvasLayer:
		if not (n as CanvasLayer).visible:
			return
		lay = (n as CanvasLayer).layer
		z = 0
	elif n is Node3D:
		if deep >= 2 or not (n as Node3D).visible:
			return
		deep += 1
	elif n is CanvasItem:
		var ci =  n as CanvasItem
		if not ci.visible:
			return
		z = z + ci.z_index if ci.z_as_relative else ci.z_index
		var c =  n as Control
		if c != null:
			_idx += 1
			if _clickable(c) and c.size.x >= 4.0 and c.size.y >= 4.0:
				_items.append([lay, z, _idx, c])
			elif c.mouse_filter == Control.MOUSE_FILTER_STOP:
				var vp =  _size()
				var r =  _rect(c)
				if r.size.x >= vp.x * COVER and r.size.y >= vp.y * COVER:
					_blocks.append([lay, z, _idx])
	for child in n.get_children():
		_walk(child, lay, z, deep)


static func _scroll_of(c: Control) -> ScrollContainer:
	var n =  c.get_parent_control()
	while n != null:
		if n is ScrollContainer:
			return n as ScrollContainer
		n = n.get_parent_control()
	return null


static func _shown(c: Control, vp: Vector2) -> Rect2:
	var r =  _rect(c).intersection(Rect2(Vector2.ZERO, vp))
	var n =  c.get_parent_control()
	while n != null:
		if n.clip_contents or n is ScrollContainer:
			r = r.intersection(_rect(n))
		n = n.get_parent_control()
	return r


func nav(dir: Vector2) -> void :
	var hot =  get_viewport().gui_get_hovered_control()
	while hot != null and not _clickable(hot):
		hot = hot.get_parent_control()
	if hot is Slider and (hot as Slider).editable:
		var s =  hot as Slider
		var across =  dir.x if s is HSlider else - dir.y
		if absf(across) > 0.5:
			s.value += across * maxf(s.step, (s.max_value - s.min_value) / 25.0)
			return
	_gather()
	var vp =  _size()
	var from =  _shown(hot, vp) if hot != null else Rect2(at, Vector2.ZERO)
	if not from.has_area():
		from = Rect2(at, Vector2.ZERO)
	var home =  _scroll_of(hot) if hot != null else null
	var best: Control = null
	var best_s =  INF
	var inner: Control = null
	var inner_s =  INF
	for it: Array in _items:
		var c: Control = it[3]
		if c == hot or (hot != null and hot.is_ancestor_of(c)):
			continue
		var r =  _shown(c, vp)
		if r.size.x < 3.0 or r.size.y < 3.0:
			if home == null or _scroll_of(c) != home:
				continue
			r = _rect(c)
		var s =  _score(from, r, dir)
		if s < best_s:
			best_s = s
			best = c
		if home != null and s < inner_s and _scroll_of(c) == home:
			inner_s = s
			inner = c
	if inner != null and absf(dir.y) > 0.5:
		best = inner
	if best == null:
		return
	var sc =  _scroll_of(best)
	if sc != null:
		sc.ensure_control_visible(best)
		_pending = best
	else:
		_move_to(_rect(best).get_center())


static func _score(a: Rect2, b: Rect2, dir: Vector2) -> float:
	var d =  b.get_center() - a.get_center()
	var along =  d.dot(dir)
	if along < 3.0:
		return INF
	var x =  absf(dir.x) > 0.5
	var gap =  0.0
	var off =  0.0
	var lean =  0.0
	if x:
		gap = maxf(0.0, (b.position.x - a.end.x) if dir.x > 0.0 else (a.position.x - b.end.x))
		off = maxf(0.0, maxf(b.position.y - a.end.y, a.position.y - b.end.y))
		lean = absf(d.y)
	else:
		gap = maxf(0.0, (b.position.y - a.end.y) if dir.y > 0.0 else (a.position.y - b.end.y))
		off = maxf(0.0, maxf(b.position.x - a.end.x, a.position.x - b.end.x))
		lean = absf(d.x)
	return gap + off * 3.0 + lean * 0.25 + along * 0.08


func tab(step: int) -> void :
	_gather()
	var groups =  {}
	for it: Array in _items:
		var b =  it[3] as BaseButton
		if b == null or not b.toggle_mode or b.button_group == null:
			continue
		if not (b.has_meta(&"pad_tab") or b is SlantButton or TABS.has(String(b.theme_type_variation))):
			continue
		if not groups.has(b.button_group):
			groups[b.button_group] = []
		(groups[b.button_group] as Array).append(b)
	var best: Array = []
	var best_y =  INF
	for g: ButtonGroup in groups:
		var list: Array = groups[g]
		if list.size() < 2:
			continue
		var y =  _rect(list[0]).position.y
		if y < best_y:
			best_y = y
			best = list
	if best.is_empty():
		return
	var i =  0
	for j in best.size():
		if (best[j] as BaseButton).button_pressed:
			i = j
	var to: BaseButton = best[clampi(i + step, 0, best.size() - 1)]
	if to.button_pressed:
		return
	var keep =  at
	at = _rect(to).get_center()
	_motion(at - keep)
	_button(MOUSE_BUTTON_LEFT, true)
	_button(MOUSE_BUTTON_LEFT, false)
	_click_ms = 0
	at = keep
	_motion(keep - _rect(to).get_center())


func _draw_face() -> void :
	var s =  maxf(_size().y / 900.0, 0.7)
	var pts =  PackedVector2Array([Vector2(0, 0), Vector2(0, 22), Vector2(5.6, 17.4), Vector2(9.6, 25.6), Vector2(13.4, 23.8), 
		Vector2(9.6, 15.8), Vector2(16.6, 15.2)])
	for i in pts.size():
		pts[i] = at + pts[i] * s
	_face.draw_colored_polygon(pts, Color.WHITE)
	var ring =  pts.duplicate()
	ring.append(pts[0])
	_face.draw_polyline(ring, Color(0.02, 0.02, 0.03), 1.6 * s, true)
