class_name FpsSearch
extends Control

signal hosted(entry: Dictionary)
signal closed

enum Step{IDLE, FIND, JOIN, HOST, DONE}

const MIN_SEARCH =  3.0
const PANEL_W =  620
const BARS =  5
const BAR_SIZE =  Vector2(16.0, 54.0)
const BAR_GAP =  10.0
const BAR_TIME =  1.1

var _step =  Step.IDLE
var _t =  0.0
var _queue: Array = []
var _clock: Label
var _status: Label
var _spin: Control
var _cancel: Button


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UIStyle.theme()
	var dim =  ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center =  CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel =  PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = UIStyle.PANEL_FILL
	sb.border_color = UIStyle.ACCENT
	sb.border_width_left = UIStyle.BOX_LINE * 2
	sb.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(PANEL_W, 0)
	center.add_child(panel)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	panel.add_child(col)
	col.add_child(UIStyle.title(Lang.t("随机匹配"), 48))
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 26)
	col.add_child(line)
	_spin = Control.new()
	_spin.custom_minimum_size = Vector2(BARS * (BAR_SIZE.x + BAR_GAP), BAR_SIZE.y)
	_spin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_spin.draw.connect(_draw_spin)
	line.add_child(_spin)
	_clock = UIStyle.title("0:00", 64)
	line.add_child(_clock)
	_status = UIStyle.label("", 20, UIStyle.TEXT_DIM, 600)
	col.add_child(_status)
	col.add_child(UIStyle.rule())
	_cancel = UIStyle.menu_button(Lang.t("取消"), "QuietButton")
	_cancel.custom_minimum_size = Vector2(0, 0)
	_cancel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_cancel.pressed.connect(cancel)
	col.add_child(_cancel)
	UIStyle.refont(self)
	Net.events.ended.connect(_on_ended)
	Net.events.mods_needed.connect(_on_blocked)
	Net.events.map_needed.connect(_on_blocked)
	hide()


func begin() -> void :
	show()
	_t = 0.0
	_queue = []
	_step = Step.FIND
	_status.text = Lang.t("搜索房间")
	_cancel.grab_focus()
	NetLobby.find(self, _on_rooms)


func cancel() -> void :
	if not visible:
		return
	var was =  _step
	_step = Step.DONE
	if was == Step.JOIN:
		Net.leave("")
	hide()
	closed.emit()


func _on_rooms(rooms: Array, _ok: bool, final: bool) -> void :
	if not final or _step != Step.FIND or not is_inside_tree():
		return
	var list: Array = []
	for r in FpsJoin.fps_rooms(rooms):
		if FpsJoin.state(r) == "" and str((r as Dictionary).get("ip", "")) != "":
			list.append(r)
	list.sort_custom( func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("players", 0)) > int(b.get("players", 0)))
	_queue = list
	_next()


func _next() -> void :
	if _step == Step.DONE or not visible:
		return
	if _queue.is_empty():
		_step = Step.HOST
		_status.text = Lang.t("创建房间")
		return
	var r: Dictionary = _queue.pop_front()
	_step = Step.JOIN
	_status.text = Lang.t("加入 %s") % WordFilter.other(str(r.get("name", "")))
	if FpsJoin.join(r) != OK:
		_next()


func _on_ended(_reason: String) -> void :
	if visible and _step == Step.JOIN:
		_next.call_deferred()


func _on_blocked() -> void :
	if visible and _step == Step.JOIN:
		Net.leave("")


func _process(dt: float) -> void :
	if not visible:
		return
	_t += dt
	_clock.text = "%d:%02d" % [int(_t) / 60, int(_t) % 60]
	_spin.queue_redraw()
	if _step == Step.HOST and _t >= MIN_SEARCH:
		_host()


func _host() -> void :
	_step = Step.DONE
	var rs =  FpsJoin.random_settings()
	var entry =  FpsJoin.host(str(rs[0]), rs[1], FpsJoin.PLAYERS_DEFAULT, true, "")
	if entry.is_empty():
		_status.text = Lang.t("无法创建房间")
		return
	UISound.play("fps_found")
	hide()
	hosted.emit(entry)


func _draw_spin() -> void :
	for i in BARS:
		var k =  0.5 + 0.5 * sin((_t / BAR_TIME - i * 0.16) * TAU)
		var h =  BAR_SIZE.y * lerpf(0.35, 1.0, k)
		var x =  i * (BAR_SIZE.x + BAR_GAP)
		var y =  (BAR_SIZE.y - h) * 0.5
		var lean =  BAR_SIZE.x * 0.6
		var c =  UIStyle.ACCENT.lerp(UIStyle.BOX_EDGE, 1.0 - k)
		_spin.draw_colored_polygon(PackedVector2Array([Vector2(x + lean, y), Vector2(x + lean + BAR_SIZE.x, y), 
			Vector2(x + BAR_SIZE.x, y + h), Vector2(x, y + h)]), c)


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if visible and k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		cancel()
		get_viewport().set_input_as_handled()
