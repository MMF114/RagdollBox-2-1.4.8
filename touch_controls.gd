

















class_name TouchControls
extends CanvasLayer



signal button(id: StringName, pressed: bool)

signal weapon_slot(slot: int)

const ICON_DIR =  "res://resources/ui/buttons/"




const MARGIN_B_K =  0.05
const HEADROOM_K =  0.149

const SIDE_K =  0.03


const UNIT_ROOM =  6.14
const UNIT_SPAN =  6.0
const SPAN_PAD_K =  0.028

const UNIT_MIN_K =  0.067
const UNIT_MAX_K =  0.164
const GAP_K =  0.16
const FIRE_K =  1.34
const JOY_K =  2.05


const SLOT_W_K =  2.15
const SLOT_H_K =  0.6



const TOUCH_R =  1.14


const STICK_ZONE =  Vector2(0.46, 0.22)


const RUN_AT =  0.85



const LOOK_RAD_PER_PX =  0.0066
const GYRO_DEAD =  0.004



const COL_MAIN: Array[StringName] = [&"ads", &"reload", &"fly"]



const COL_SIDE: Array[StringName] = [&"jump", &"grab", &"knock_down", &"drop"]
const COL_FAR: Array[StringName] = [&"inspect", &"lights", &"horn", &"gadget"]
const TAP_HOLD =  0.25
const SHARES =  {&"shove": &"inspect", &"headlamp": &"lights", &"zoom": &"horn", &"magnifier": &"horn", &"carry": &"drop"}

const ICON =  {
	&"fire": "fire", &"ads": "aim", &"reload": "reload", 
	&"jump": "up", &"grab": "active", &"crouch": "down", 
	&"knock_down": "ragdoll", &"panel": "wheel", &"prone": "prone", &"pause": "pause", 
	&"chat": "chat", &"spawn": "items", &"fly": "fly", 
	&"bodycam": "bodycam", &"possess": "possess", &"drop": "drop", &"inspect": "inspect", &"shove": "push", 
	&"slow": "slow", &"time_stop": "timestop", &"drag_far": "push", &"drag_near": "pull", 
	&"horn": "horn", &"lights": "light", &"dance": "dance", &"headlamp": "light", 
	&"gadget": "light", &"zoom": "zhunxing", &"magnifier": "zhunxing", &"carry": "trunk", 
}
const CONTEXT_ICONS =  ["punch", "block", "swing", "throw", "lob", "delete", "spawn", "camera", "person", "modes", 
	"drag", "freeze", "struggle", "wind", "suck"]




const MOVABLE =  {
	&"@stick": "摇杆", &"fire": "开火", &"ads": "瞄准", &"reload": "换弹", 
	&"jump": "跳", &"grab": "抓取", &"crouch": "蹲", &"prone": "趴下", &"knock_down": "布娃娃", 
	&"pause": "暂停", &"chat": "聊天", &"spawn": "生成", &"fly": "飞行", 
	&"panel": "工具", &"freecam_switch": "镜头切换", &"@slots": "武器栏", 
	&"bodycam": "Bodycam", &"possess": "附身", &"drop": "丢弃武器", &"inspect": "检视", &"shove": "推", 
	&"slow": "慢动作", &"time_stop": "时间暂停", &"drag_far": "推远", &"drag_near": "拉近", 
	&"horn": "喇叭", &"lights": "车灯", &"dance": "舞蹈", &"headlamp": "头灯", 
	&"gadget": "战术配件", &"zoom": "变倍", &"magnifier": "放大镜", &"carry": "放进后备箱", 
}

enum Kind{SHOT, HOLD, TOGGLE}
const FREECAM_OFF =  0
const FREECAM_CAMERA =  1
const FREECAM_PLAYER =  2



const STICK_GRAB =  2.2
const REPEAT_DELAY =  0.25
const REPEAT_GAP =  0.08
const MATCH_HIDE: Array[StringName] = [&"doll", &"respawn", &"spawn_menu", &"spawn", &"fly", &"freecam", &"freecam_switch", 
	&"clear_blood", &"slow", &"time_stop", &"possess", &"see_through"]
const FPS_HIDE: Array[StringName] = [&"knock_down", &"knock_out", &"drop", &"shove"]


var player: Player
var main: Node
var _grab_launch =  false
var _grab_wait =  -1.0
var wheel: ToolWheel
var dance_wheel: DanceWheel

var _face: Control
var _panel: ToolPanel

var _rects: Dictionary = {}

var _slots: Array[Rect2] = []
var _icons: Dictionary = {}
var _font: Font
var _font_bold: Font


var _down: Dictionary = {}

var _touching: Dictionary = {}
var _stick_home =  Vector2.ZERO
var _stick_base =  Vector2.ZERO
var _stick_knob =  Vector2.ZERO
var _stick_r =  1.0






var _accept_mouse =  false

var _edit =  false
var _drag_id: StringName = &""
var _edit_ui: Control
var _edit_bar: PanelContainer
var _picked: StringName = &""
var _size_name: Label
var _size_slider: HSlider
var _size_value: Label
var _unit =  40.0
var _gap =  6.0
var _shown_weapon =  -1
var _reload_spin =  0.0
var _shown_count =  -1
var _shown_state: Array = []
var freecam =  FREECAM_OFF
var lobby =  false
var cam_lock =  false
var _holding: Dictionary = {}
var _shots: Dictionary = {}
var _tools: Dictionary = {}
var _repeat =  0.0
var _mode_seen: Array = []
var _mod_keys_seen =  -1
var _pad =  false


func _ready() -> void :

	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	TouchInput.active = true
	_accept_mouse = not DisplayServer.is_touchscreen_available()
	_font = UIStyle.font(400)
	_font_bold = UIStyle.font(700)

	for icon_name in ICON.values() + CONTEXT_ICONS:
		_icons[icon_name] = _load_icon(icon_name)

	_face = Control.new()
	_face.name = "Face"
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	_face.resized.connect(_relayout)
	add_child(_face)

	_build_panel()
	_build_edit_bar()
	_relayout()


func _exit_tree() -> void :
	TouchInput.active = false
	TouchInput.clear()


static func _load_icon(icon_name: String) -> Texture2D:
	var path =  ICON_DIR + icon_name + ".png"
	if not ResourceLoader.exists(path):
		push_warning("TouchControls: missing icon %s" % path)
		return null
	return load(path) as Texture2D





func release_all() -> void :
	_grab_wait = -1.0
	for id in _holding.keys():
		_down[id] = false
		button.emit(id, false)
	_holding.clear()
	for id in _shots.keys():
		_down[id] = false
	_shots.clear()
	_touching.clear()
	_stick_knob = Vector2.ZERO
	var crouch =  TouchInput.crouch
	TouchInput.clear()
	TouchInput.crouch = crouch
	_face.queue_redraw()



func set_lobby(on: bool) -> void :
	if lobby == on:
		return
	release_all()
	_close_panel()
	lobby = on
	_face.queue_redraw()


func set_cam_lock(on: bool) -> void :
	if cam_lock == on:
		return
	release_all()
	_close_panel()
	cam_lock = on
	_face.queue_redraw()


func set_shown(on: bool) -> void :
	if visible == on:
		return
	if not on:
		release_all()
		_close_panel()
		end_layout()
	else:


		_relayout()
	visible = on




func _relayout() -> void :
	var vp =  _face.size
	if vp.x < 1.0 or vp.y < 1.0:
		return
	var side =  maxf(vp.x * SIDE_K, 12.0)
	var margin_b =  vp.y * MARGIN_B_K
	var room =  vp.y - vp.y * HEADROOM_K - margin_b
	var span =  vp.x - side * 2.0 - vp.x * SPAN_PAD_K
	_unit = clampf(minf(room / UNIT_ROOM, span / UNIT_SPAN), 
		vp.y * UNIT_MIN_K, vp.y * UNIT_MAX_K)
	_gap = maxf(_unit * GAP_K, 4.0)
	var fire =  _unit * FIRE_K
	var joy =  _unit * JOY_K
	var bottom =  vp.y - margin_b

	_rects.clear()
	_rects[&"fire"] = Rect2(vp.x - side - fire, bottom - fire, fire, fire)

	var main_x =  vp.x - side - (fire - _unit) * 0.5 - _unit
	for i in range(COL_MAIN.size()):
		var main_y =  bottom - fire - _gap - (i + 1) * _unit - i * _gap
		_rects[COL_MAIN[i]] = Rect2(main_x, main_y, _unit, _unit)
	var side_x =  vp.x - side - fire - _gap - _unit
	for i in range(COL_SIDE.size()):
		var side_y =  bottom - (i + 1) * _unit - i * _gap
		_rects[COL_SIDE[i]] = Rect2(side_x, side_y, _unit, _unit)
	var far_x =  side_x - _gap - _unit
	for i in range(COL_FAR.size()):
		_rects[COL_FAR[i]] = Rect2(far_x, bottom - (i + 1) * _unit - i * _gap, _unit, _unit)
	for id in SHARES:
		_rects[id] = _rects[SHARES[id]]

	_stick_r = joy * 0.5 * _size_of(&"@stick")
	_stick_home = Vector2(side + _stick_r, bottom - _stick_r)
	_rects[&"crouch"] = Rect2(side + _stick_r * 2.0 + _gap, bottom - _unit, _unit, _unit)

	_rects[&"prone"] = Rect2(side + _stick_r * 2.0 + _gap, bottom - _unit * 2.0 - _gap, _unit, _unit)
	var drag_x =  side + _stick_r * 2.0 + _gap * 2.0 + _unit
	_rects[&"drag_near"] = Rect2(drag_x, bottom - _unit, _unit, _unit)
	_rects[&"drag_far"] = Rect2(drag_x, bottom - _unit * 2.0 - _gap, _unit, _unit)

	var top =  maxf(_gap, vp.y * 0.012)
	var row: Array[StringName] = [&"pause", &"panel", &"spawn"]
	if Net.active():
		row.append(&"chat")
	row.append(&"bodycam")
	row.append(&"dance")
	if Possession.allowed():
		row.append(&"possess")
	if _time_controls():
		row.append_array([&"slow", &"time_stop"])
	row.append(&"freecam_switch")
	for i in row.size():
		_rects[row[i]] = Rect2(side + (_unit + _gap) * i, top, _unit, _unit)
	_mod_keys_seen = ModScripts.keys_version
	var mod_shown =  ModScripts.visible_keys()
	for k in mod_shown.size():
		_rects[StringName("mod%d" % int(mod_shown[k]))] = Rect2(vp.x - side - _unit - (_unit + _gap) * k, top, _unit, _unit)

	_slots.clear()
	var slot_w =  _unit * SLOT_W_K
	var slot_h =  _unit * SLOT_H_K
	var slot_y =  top + _unit + _gap
	var count: int = _hands().weapons.size() if player != null else 0
	for i in range(count):
		_slots.append(Rect2(side, slot_y + i * (slot_h + _gap * 0.5), slot_w, slot_h))

	_apply_sizes(vp)
	_apply_custom(vp)
	_face.queue_redraw()


func body_spot(width: float, need: float = 0.0) -> Rect2:
	var vp =  _face.size
	var side =  maxf(vp.x * SIDE_K, 12.0)
	var xs: Array[float] = [side]
	if not _slots.is_empty():
		xs.append(_slots[0].end.x + _gap)
	var best =  Rect2()
	for x in xs:
		var r =  _free_column(x, width, need, vp)
		if r.size.y >= need and need > 0.0:
			return r
		if r.size.y > best.size.y:
			best = r
	return best


func _free_column(x: float, width: float, need: float, vp: Vector2) -> Rect2:
	var lo =  vp.y * HEADROOM_K
	var hi =  vp.y - vp.y * MARGIN_B_K
	var boxes: Array[Rect2] = _slots.duplicate()
	for id in _rects:
		boxes.append(_rects[id])
	boxes.append(Rect2(_stick_home - Vector2.ONE * _stick_r, Vector2.ONE * _stick_r * 2.0))
	var spans: Array[Vector2] = []
	for r in boxes:
		if r.size.x <= 0.0 or r.end.x + _gap <= x or r.position.x >= x + width + _gap:
			continue
		spans.append(Vector2(r.position.y - _gap, r.end.y + _gap))
	spans.sort_custom( func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	spans.append(Vector2(hi, hi))
	var fit =  Vector2.ZERO
	var tallest =  Vector2.ZERO
	var cur =  lo
	for sp in spans:
		var end =  minf(sp.x, hi)
		if end > cur:
			var g =  Vector2(cur, end)
			if need > 0.0 and end - cur >= need:
				fit = g
			if end - cur > tallest.y - tallest.x:
				tallest = g
		cur = maxf(cur, sp.y)
	var pick =  fit if fit != Vector2.ZERO else tallest
	return Rect2(x, pick.x, width, maxf(pick.y - pick.x, 0.0))






func _apply_custom(vp: Vector2) -> void :
	if GameSettings.touch_layout.is_empty():
		return
	for id in _rects:
		var at: Variant = GameSettings.touch_layout.get(String(id))
		if at is Vector2:
			var r: Rect2 = _rects[id]
			r.position = _inside(at * vp, r.size, vp) - r.size * 0.5
			_rects[id] = r
	var stick: Variant = GameSettings.touch_layout.get("@stick")
	if stick is Vector2:
		_stick_home = _inside(stick * vp, Vector2(_stick_r, _stick_r) * 2.0, vp)
	var slots: Variant = GameSettings.touch_layout.get("@slots")
	if slots is Vector2 and not _slots.is_empty():


		var first: Rect2 = _slots[0]
		var move =  _inside(slots * vp, first.size, vp) - first.get_center()
		for i in _slots.size():
			_slots[i] = Rect2(_slots[i].position + move, _slots[i].size)


func _size_of(id: StringName) -> float:
	return clampf(float(GameSettings.touch_sizes.get(String(id), 1.0)), 
		GameSettings.TOUCH_SIZE_MIN, GameSettings.TOUCH_SIZE_MAX)


func _apply_sizes(vp: Vector2) -> void :
	for id in _rects:
		var k =  _size_of(id)
		if is_equal_approx(k, 1.0):
			continue
		var r: Rect2 = _rects[id]
		var size =  r.size * k
		_rects[id] = Rect2(_inside(r.get_center(), size, vp) - size * 0.5, size)
	var kb =  _size_of(&"@slots")
	if not is_equal_approx(kb, 1.0) and not _slots.is_empty():
		var o =  _slots[0].position
		for i in _slots.size():
			_slots[i] = Rect2(o + (_slots[i].position - o) * kb, _slots[i].size * kb)




static func _inside(c: Vector2, size: Vector2, vp: Vector2) -> Vector2:
	return Vector2(clampf(c.x, size.x * 0.5, vp.x - size.x * 0.5), 
		clampf(c.y, size.y * 0.5, vp.y - size.y * 0.5))






func _stick_zone(pos: Vector2) -> bool:
	if GameSettings.touch_layout.has("@stick"):
		return pos.distance_to(_stick_home) <= _stick_r * STICK_GRAB
	var vp =  _face.size
	return pos.x < vp.x * STICK_ZONE.x and pos.y > vp.y * STICK_ZONE.y




func _input(event: InputEvent) -> void :
	if Gamepad.active and not _panel.visible and not _edit_ui.visible:
		return
	if not visible or _panel.visible:
		return
	if _edit:
		_edit_input(event)
		return
	if event is InputEventScreenTouch:
		var t =  event as InputEventScreenTouch
		if t.pressed:
			_press(t.index, t.position)
		else:
			_release(t.index)
	elif event is InputEventScreenDrag:
		var d =  event as InputEventScreenDrag
		_drag(d.index, d.position, d.relative)
	elif _accept_mouse and event is InputEventMouseButton:
		var mb =  event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_press(-1, mb.position)
		else:
			_release(-1)
	elif _accept_mouse and event is InputEventMouseMotion and _touching.has(-1):
		var mm =  event as InputEventMouseMotion
		_drag(-1, mm.position, mm.relative)


func _press(index: int, pos: Vector2) -> void :
	var hit =  _button_at(pos)
	if hit != &"":
		_touching[index] = hit
		_set_down(hit, true)
		get_viewport().set_input_as_handled()
		return

	if DoorPrompt.current != null and DoorPrompt.current.tap_at(pos):
		_touching[index] = &"@door"
		if Possession.live():
			button.emit(&"door_lock", true)
		else:
			TouchInput.launch = true
		get_viewport().set_input_as_handled()
		return

	var slot =  _slot_at(pos) if _slots_live() else -1
	if slot >= 0:
		_touching[index] = &"@slot"
		var order =  WeaponSlots.order(_hands())
		weapon_slot.emit(order[slot] if slot < order.size() else slot)
		get_viewport().set_input_as_handled()
		return

	if lobby:
		return
	if _stick_live() and not _touching.values().has(&"@stick") and _stick_zone(pos):
		_touching[index] = &"@stick"


		_stick_base = pos
		_stick_knob = Vector2.ZERO
		_write_stick()
		get_viewport().set_input_as_handled()
		return

	if cam_lock:
		return
	if not _touching.values().has(&"@look"):
		_touching[index] = &"@look"
		get_viewport().set_input_as_handled()


func _drag(index: int, pos: Vector2, rel: Vector2) -> void :
	var what: StringName = _touching.get(index, &"")
	match what:
		&"":
			return
		&"@stick":
			_stick_knob = (pos - _stick_base).limit_length(_stick_r)
			_write_stick()
			_face.queue_redraw()
		&"@look":
			TouchInput.look += rel
		&"reload" when wheel != null and wheel.is_open():
			wheel.steer(rel)
		&"dance" when dance_wheel != null and dance_wheel.is_open():
			dance_wheel.steer(rel)
		_:









			TouchInput.look += rel
	get_viewport().set_input_as_handled()


func _release(index: int) -> void :
	var what: StringName = _touching.get(index, &"")
	_touching.erase(index)
	if what == &"":
		return
	if what == &"@stick":
		_stick_knob = Vector2.ZERO
		_write_stick()
		_face.queue_redraw()
	elif what == &"@door":
		TouchInput.launch = false
	elif what != &"@look" and what != &"@slot":
		_set_down(what, false)
	get_viewport().set_input_as_handled()


func _kind(id: StringName) -> int:
	var h =  _hands()
	match id:
		&"fire", &"jump", &"grab", &"drag_far", &"drag_near", &"horn", &"dance":
			return Kind.HOLD
		&"reload":
			if h != null and h.weapon is FPToolGun:
				return Kind.HOLD
		&"ads":
			if h != null and h.weapon != null and not (h.weapon is FPWeapon):
				return Kind.HOLD
			return Kind.TOGGLE
		&"crouch":
			var flying =  player != null and (player.flying or player.swimming) and not Possession.live()
			return Kind.HOLD if freecam == FREECAM_CAMERA or flying else Kind.TOGGLE
	return Kind.SHOT


func _toggled(id: StringName) -> bool:
	var h =  _hands()
	if id == &"ads" and h != null and h.weapon != null:
		return not h.weapon.ads
	if id == &"crouch":
		return not TouchInput.crouch
	return not _down.get(id, false)


func _set_down(id: StringName, pressed: bool) -> void :
	_set_down_now(id, pressed)


func _set_down_now(id: StringName, pressed: bool) -> void :
	if not pressed:
		if _holding.has(id):
			_down[id] = false
			_write(id, false)
			_holding.erase(id)
			button.emit(id, false)
		elif _shots.has(id):
			_shots.erase(id)
			_down[id] = false
			if String(id).begins_with("mod"):
				ModScripts.press(int(String(id).substr(3)), player, false)
		_face.queue_redraw()
		return

	match _kind(id):
		Kind.TOGGLE:
			_down[id] = _toggled(id)
		Kind.HOLD:
			_down[id] = true
			_holding[id] = true
			if id == &"drag_far" or id == &"drag_near":
				_repeat = - REPEAT_DELAY
		_:
			_down[id] = true
			_shots[id] = true
	var on: bool = _down[id]
	_write(id, on)
	if id == &"panel":
		_open_panel()
	elif on and String(id).begins_with("mod"):
		ModScripts.press(int(String(id).substr(3)), player)
	else:
		button.emit(id, on)
	_face.queue_redraw()


func _launching() -> bool:
	return player != null and not Possession.live() and not player.is_down() and player.weapon is FPToolGun\
	and (player.weapon as FPToolGun).dragging()


func _hands() -> Player:
	if Possession.live():
		var pos =  Possession.current
		if pos.driving and is_instance_valid(pos.npc) and pos.npc.hands != null:
			return pos.npc.hands
	return player


func _frozen() -> bool:
	return main != null and main.is_frozen()


func _time_controls() -> bool:
	return main != null and main.time_controls()


func _stick_live() -> bool:
	if _edit:
		return true
	if lobby:
		return false
	if Possession.live():
		return Possession.current.driving
	if _frozen():
		return freecam == FREECAM_CAMERA
	return true


func _write(id: StringName, on: bool) -> void :
	match id:
		&"jump":
			TouchInput.jump = on
		&"grab":
			if on and _launching():
				_grab_launch = true
				TouchInput.launch = true
			elif on and player != null and not player.carry_ctrl.active() and player.carry_ctrl.aims_at_carriable():
				_grab_wait = 0.0
			elif on:
				TouchInput.grab = true
			else:
				if _grab_wait >= 0.0 and player != null:
					player.press_carry()
				_grab_wait = -1.0
				TouchInput.launch = false
				TouchInput.grab = false
				_grab_launch = false
		&"crouch":
			if _holding.has(id) and freecam == FREECAM_CAMERA:
				TouchInput.fly_down = on
			else:
				TouchInput.crouch = on
		&"prone":
			if on:
				TouchInput.prone_tap = true
		&"horn":
			TouchInput.horn = on


func _write_stick() -> void :
	var v =  _stick_knob / _stick_r

	TouchInput.move = Vector2(v.x, - v.y)
	TouchInput.run = v.length() > RUN_AT


func _hits(id: StringName, pos: Vector2) -> bool:
	var r: Rect2 = _rects.get(id, Rect2())
	if r.size.x <= 0.0:
		return false
	return pos.distance_to(r.get_center()) <= r.size.x * 0.5 * TOUCH_R




func _button_at(pos: Vector2) -> StringName:
	var best =  &""
	var best_d =  INF
	for id in _rects:
		if not _shows(id):
			continue
		var r: Rect2 = _rects[id]
		var d =  pos.distance_to(r.get_center())
		if d <= r.size.x * 0.5 * TOUCH_R and d < best_d:
			best_d = d
			best = id
	return best


func _slot_at(pos: Vector2) -> int:
	for i in range(_slots.size()):
		if _slots[i].has_point(pos):
			return i
	return -1


func _shows(id: StringName) -> bool:
	if _edit:
		return true
	if lobby:
		return id == &"pause" or id == &"chat"
	if cam_lock:
		match id:
			&"pause", &"chat", &"jump", &"crouch", &"fire", &"ads", &"grab":
				return true
		return String(id).begins_with("mod")
	if _frozen():
		match id:
			&"pause", &"panel", &"slow", &"time_stop":
				return true
			&"freecam_switch":
				return freecam != FREECAM_OFF
			&"jump", &"crouch", &"drag_far", &"drag_near":
				return freecam == FREECAM_CAMERA
		return false
	if _match_hides(id):
		return false
	if id == &"pause" or id == &"panel" or id == &"chat" or id == &"spawn" or id == &"slow" or id == &"time_stop":
		return true
	if String(id).begins_with("mod"):
		return true
	if id == &"freecam_switch":
		return freecam != FREECAM_OFF
	if player == null:
		return true
	if Possession.live():
		return _shows_possessed(id)
	if id == &"bodycam" or id == &"possess":
		return freecam == FREECAM_OFF and not player.is_dead()
	if id == &"dance":
		return freecam != FREECAM_CAMERA and player.dance_ready()
	if id == &"headlamp":
		return player.seat == null and not player.is_dead() and HeadLamp.worn(player.ragdoll)
	if id == &"gadget":
		return freecam == FREECAM_OFF and player.seat == null and not player.is_dead() and not player.is_down()\
		and player.has_gadget()
	if id == &"magnifier":
		return freecam == FREECAM_OFF and player.seat == null and not player.is_dead() and not player.is_down() and player.has_magnifier()
	if id == &"zoom":
		var scoped =  player.weapon as FPWeapon
		return freecam == FREECAM_OFF and player.seat == null and not player.is_down() and scoped != null\
		and scoped.can_zoom() and scoped.ads
	if freecam == FREECAM_CAMERA:
		return id == &"jump" or id == &"crouch" or id == &"drag_far" or id == &"drag_near"
	if player.is_down():
		return player.is_down_awake() and (id == &"fire" or id == &"jump" or id == &"knock_down" or id == &"prone"
			or (id == &"fly" and player.level_bits & Cheats.FLY != 0))
	if id == &"horn" or id == &"lights":
		return player.seat != null and player.seat.driver()
	if player.seat != null:
		match id:
			&"crouch", &"prone", &"fly", &"drag_far", &"drag_near":
				return false
			&"fire", &"ads", &"drop", &"inspect":
				if player.seat.driver() and not player.seat.holding():
					return false
			&"reload":
				if player.seat.driver():
					return false
	match id:
		&"fly":
			return player.level_bits & Cheats.FLY != 0 or player.flying
		&"fire":
			return player.weapon != null
		&"ads":
			return (player.weapon != null and (player.weapon is FPFists
				or not (player.weapon is FPMelee) or (player.weapon as FPMelee).can_block()))
		&"reload":
			return player.weapon is FPWeapon or player.weapon is FPToolGun
		&"drop":
			return (Inventory.droppable(player.weapon) or player.haul.can_throw()) and not _carry_shown()
		&"carry":
			return _carry_shown()
		&"inspect":
			return _inspectable(player.weapon)
		&"shove":
			return (player.seat == null and player.weapon is FPFists and player.weapon.equipped) or ChokeHold.can_push(player)
		&"drag_far", &"drag_near":
			return player.weapon is FPToolGun and (player.weapon as FPToolGun).dragging()
	return true


func _carry_shown() -> bool:
	if player == null or player.seat != null or player.is_down():
		return false
	return player.carry_ctrl.trunk_ready()


func _zombie_held() -> bool:
	if Possession.live():
		var pos =  Possession.current
		return pos.driving and is_instance_valid(pos.npc) and (ZombieHold.held(pos.npc) or ChokeHold.struggling(pos.npc))
	return player != null and is_instance_valid(player) and (player.zhold != ZombieHold.Kind.NONE or ChokeHold.struggling(player))


func _match_hides(id: StringName) -> bool:
	return Match.active() and (MATCH_HIDE.has(id) or (Match.fps() and FPS_HIDE.has(id)))


func _shows_possessed(id: StringName) -> bool:
	var pos =  Possession.current
	match id:
		&"bodycam", &"possess", &"grab":
			return true
	if not pos.driving or not is_instance_valid(pos.npc):
		return false
	var npc =  pos.npc
	var h =  npc.hands
	if npc.is_down():
		return id == &"fire" or id == &"jump" or id == &"knock_down" or id == &"prone"
	match id:
		&"jump", &"crouch", &"prone", &"knock_down":
			return true
		&"fire":
			return h != null and not h.weapons.is_empty()
		&"ads":
			return (h != null and h.weapon != null and (h.weapon is FPFists
				or not (h.weapon is FPMelee) or (h.weapon as FPMelee).can_block()))
		&"reload":
			return h != null and h.weapon is FPWeapon
		&"inspect":
			return h != null and _inspectable(h.weapon)
		&"shove":
			return (h != null and h.weapon is FPFists and h.weapon.equipped) or ChokeHold.can_push(npc)
	return false


static func _inspectable(w: FPItem) -> bool:
	if w is FPWeapon:
		return w.def != null and (w as FPWeapon).can_inspect()
	return w is FPMelee and w.def != null and w.def.has_clip("inspect")


func _slots_live() -> bool:
	if _edit or player == null:
		return true
	if lobby or cam_lock:
		return false
	if _frozen():
		return false
	if Possession.live():
		var pos =  Possession.current
		return pos.driving and is_instance_valid(pos.npc) and not pos.npc.is_down()
	return not player.is_down() and freecam != FREECAM_CAMERA




func _process(dt: float) -> void :
	if _pad != Gamepad.active:
		_pad = Gamepad.active
		release_all()
		TouchInput.crouch = false
		_face.modulate.a = 0.0 if _pad else 1.0
	if _pad:
		return
	_track_mode()
	_tick_repeat(dt)
	if _grab_wait >= 0.0:
		_grab_wait += dt
		if _grab_wait >= TAP_HOLD:
			_grab_wait = -1.0
			TouchInput.grab = true
	_gyro(dt)
	if _mod_keys_seen != ModScripts.keys_version:
		_relayout()
	var h =  _hands()
	var slot: int = h.weapons.find(h.weapon) if h != null else -1
	var count: int = h.weapons.size() if h != null else 0
	if count != _shown_count:
		_shown_count = count
		_relayout()
	if slot != _shown_weapon:
		_shown_weapon = slot
		_face.queue_redraw()
	if WeaponSlots.reloading(h):
		_reload_spin = fmod(_reload_spin + TAU * WeaponHUD.ReloadIcon.TURN * dt, TAU)
		_face.queue_redraw()
	var state =  [freecam, TouchInput.crouch, TouchInput.fly_down, 
		(player.weapon as FPToolGun).face() if player != null and player.weapon is FPToolGun else -1, _launching(), 
		_mode_seen, main.slow_gear() if main != null else 0, 
		player.bodycam.mount if player != null and player.bodycam != null else 0, 
		player.seat != null and player.seat.driver() if player != null else false, 
		player.seat != null if player != null else false]
	if h != null:
		state.append_array([h.is_down(), h.is_down_awake(), h.prone, 
			h.weapon != null and h.weapon.ads, Inventory.encode(h), 
			h.weapon is FPToolGun and (h.weapon as FPToolGun).dragging(), WeaponSlots.kit_sig(h), h.weapons.find(h.weapon), 
			WeaponSlots.reloading(h), WeaponSlots.ammo_sig(h)])
	if Possession.live() and is_instance_valid(Possession.current.npc):
		var npc =  Possession.current.npc
		state.append_array([npc.is_down(), npc.is_prone(), Possession.current.view])
	if state != _shown_state:
		_shown_state = state
		_face.queue_redraw()


func _gyro(dt: float) -> void :
	if GameSettings.gyro == GameSettings.GYRO_OFF or not TouchInput.active or not visible or _frozen():
		return
	if GameSettings.gyro == GameSettings.GYRO_ADS:
		var h =  _hands()
		if h == null or h.weapon == null or not h.weapon.ads:
			return
	var g =  Input.get_gyroscope()
	if g.length_squared() < GYRO_DEAD * GYRO_DEAD:
		return
	var v =  Vector2( - g.y, - g.x)
	if GameSettings.gyro_invert & 1:
		v.y = - v.y
	if GameSettings.gyro_invert & 2:
		v.x = - v.x
	TouchInput.look += v * dt * GameSettings.gyro_sensitivity / (LOOK_RAD_PER_PX * GameSettings.touch_sensitivity)


func _track_mode() -> void :
	var live =  Possession.live()
	var mode =  [live, live and Possession.current.driving, _frozen()]
	if mode == _mode_seen:
		return
	var first =  _mode_seen.is_empty()
	_mode_seen = mode
	if first:
		return
	release_all()
	TouchInput.crouch = false
	_shown_count = -1


func _tick_repeat(dt: float) -> void :
	var id =  &"drag_far" if _holding.has(&"drag_far") else (&"drag_near" if _holding.has(&"drag_near") else &"")
	if id == &"":
		return
	var real =  dt / Engine.time_scale if Engine.time_scale > 0.0 else dt
	_repeat += real
	while _repeat >= REPEAT_GAP:
		_repeat -= REPEAT_GAP
		button.emit(id, true)


func _draw_face() -> void :
	if _stick_live():
		_draw_stick()
	for id in _rects:
		if _shows(id):
			_draw_button(id)
	_draw_slots()
	if _edit:
		_draw_edit_marks()


func _draw_button(id: StringName) -> void :
	var r: Rect2 = _rects[id]
	var on: bool = _down.get(id, false)
	var hands =  _hands()
	var npc: Npc = Possession.current.npc if Possession.live() and is_instance_valid(Possession.current.npc) else null
	match id:
		&"prone":
			if npc != null:
				on = npc.is_prone()
			else:
				on = player != null and player.prone != Player.Prone.NONE
		&"ads":
			on = hands != null and hands.weapon != null and hands.weapon.ads
		&"crouch":
			on = TouchInput.fly_down if freecam == FREECAM_CAMERA else TouchInput.crouch
		&"knock_down":
			if npc != null:
				on = on or npc.is_down()
			else:
				on = on or (player != null and player.is_down())
		&"fly":
			on = player != null and player.flying
		&"freecam_switch":
			on = freecam == FREECAM_CAMERA
		&"possess":
			on = Possession.live()
		&"bodycam":
			on = _bodycam_step() > 0
		&"dance":
			on = player != null and player.dancing()
		&"time_stop":
			on = _frozen()
		&"slow":
			on = main != null and main.slow_gear() > 0
	var c =  UIStyle.ACCENT if on else Color(1, 1, 1, 0.62)

	_face.draw_circle(r.get_center(), r.size.x * 0.5, 
		Color(0.03, 0.035, 0.04, 0.34 if on else 0.24))
	var claim =  ModScripts.claim_label(String(id)) if id == &"slow" else ""
	if String(id).begins_with("mod") or claim != "":
		var keys =  ModScripts.shown_keys()
		var i =  int(String(id).substr(3)) if claim == "" else -1
		var word =  claim if claim != "" else (str((keys[i] as Dictionary).label) if i < keys.size() else "?")
		var size =  _fit(word, int(r.size.y * 0.3), r.size.x * 0.82)
		_face.draw_string(_font_bold, Vector2(r.position.x, r.get_center().y + size * 0.36), 
			word, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, c)
		return
	var tex: Texture2D = _icons.get(_icon_for(id), null)
	if tex != null:
		_face.draw_texture_rect(tex, r, false, c)
	elif id == &"prone":

		var word =  Lang.t("趴")
		var size =  _fit(word, int(r.size.y * 0.46), r.size.x * 0.78)
		_face.draw_string(_font_bold, Vector2(r.position.x, r.get_center().y + size * 0.36), 
			word, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, c)
	elif id == &"freecam_switch":
		var word =  Lang.t("镜头" if freecam != FREECAM_PLAYER else "人物")
		var size =  _fit(word, int(r.size.y * 0.3), r.size.x * 0.82)
		_face.draw_string(_font_bold, Vector2(r.position.x, r.get_center().y + size * 0.36), 
			word, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, c)
	elif id == &"pause":
		var w =  r.size.x * 0.1
		var h =  r.size.y * 0.36
		var mid =  r.get_center()
		_face.draw_rect(Rect2(mid.x - w * 2.0, mid.y - h * 0.5, w, h), c)
		_face.draw_rect(Rect2(mid.x + w, mid.y - h * 0.5, w, h), c)
		_face.draw_arc(mid, r.size.x * 0.46, 0.0, TAU, 48, c, r.size.x * 0.035, true)
	if id == &"slow" and main != null:
		_draw_gear(r, int(main.slow_gear()), c)
	elif id == &"bodycam":
		_draw_gear(r, _bodycam_step(), c)


func _bodycam_step() -> int:
	if Possession.live():
		var pos =  Possession.current
		match pos.view:
			Possession.View.FIRST:
				return 1
			Possession.View.CAM:
				return 1 + (int(pos._bodycam.mount) if pos._bodycam != null else 0)
		return 0
	if player == null or player.bodycam == null:
		return 0
	return int(player.bodycam.mount)


func _draw_gear(r: Rect2, n: int, c: Color) -> void :
	if n <= 0:
		return
	var dot =  r.size.x * 0.035
	var step =  dot * 3.2
	var y =  r.position.y + r.size.y * 0.86
	var x0 =  r.get_center().x - step * (n - 1) * 0.5
	for i in n:
		_face.draw_circle(Vector2(x0 + step * i, y), dot, c)


func _icon_for(id: StringName) -> String:
	if id == &"freecam_switch":
		return "person" if freecam == FREECAM_PLAYER else "camera"
	if id == &"jump" and _zombie_held():
		return "struggle"
	if freecam == FREECAM_CAMERA and (id == &"drag_far" or id == &"drag_near"):
		return "faster" if id == &"drag_far" else "slower"
	var h =  _hands()
	if h == null or h.is_down() or h.weapon == null:
		return ICON.get(id, "")
	var w =  h.weapon
	if id == &"fire":
		if w is FPFists:
			return "punch"
		if w is FPGrenade:
			return "throw"
		if w is FPToolGun:
			return (w as FPToolGun).button_icon(0)
		if w is FPMelee:
			return "swing"
	elif id == &"ads":
		if w is FPMelee:
			return "block"
		if w is FPGrenade:
			return "lob"
		if w is FPToolGun:
			return (w as FPToolGun).button_icon(1)
	elif id == &"reload":
		if w is FPToolGun:
			return "modes"
	elif id == &"grab":
		if _grab_launch or _launching():
			return "throw"
	return ICON.get(id, "")


func _draw_stick() -> void :
	var held =  _touching.values().has(&"@stick")
	var base =  _stick_base if held else _stick_home
	var ring =  Color(1, 1, 1, 0.26 if held else 0.16)
	_face.draw_circle(base, _stick_r, Color(0.03, 0.035, 0.04, 0.2))
	_face.draw_arc(base, _stick_r, 0.0, TAU, 64, ring, _stick_r * 0.045, true)
	var knob_c =  UIStyle.ACCENT if TouchInput.run else Color(1, 1, 1, 0.55)
	_face.draw_circle(base + _stick_knob, _stick_r * 0.38, knob_c)


func _draw_slots() -> void :
	if player == null or not _slots_live():
		return
	var h =  _hands()
	var order =  WeaponSlots.order(h)
	for row in range(mini(_slots.size(), order.size())):
		var i: int = order[row]
		var w: FPItem = h.weapons[i]
		var here =  w == h.weapon
		var a =  WeaponSlots.slot_args(h, i)
		WeaponSlots.draw_slot(_face, _slots[row], str(h.weapon_keys[i]), 
			str(a[1]), here, _font_bold if here else _font, int(a[2]), str(a[3]), 
			_reload_spin if here and WeaponSlots.reloading(h) else -1.0)




func _build_panel() -> void :
	_panel = ToolPanel.new()
	_panel.main = main
	_panel.tool.connect( func(id: StringName, on: bool) -> void : button.emit(id, on))
	_panel.closed.connect(_on_panel_closed)
	add_child(_panel)
	_tools = _panel.tools


func back() -> bool:
	if _edit:
		end_layout()
		return true
	if _panel.visible:
		_close_panel()
		return true
	return false


func _open_panel() -> void :
	release_all()
	var states: Dictionary = main.tool_states() if main != null and main.has_method("tool_states") else {}
	_panel.open(states)
	_face.visible = false


func _close_panel() -> void :
	_panel.close()


func _on_panel_closed() -> void :
	_face.visible = true


func panel_open() -> bool:
	return _panel.visible


func toggle_panel() -> void :
	if _panel.visible:
		_close_panel()
	elif visible and not _edit:
		_open_panel()













func begin_layout() -> void :
	release_all()
	_edit = true
	_drag_id = &""
	_pick(&"")
	_edit_ui.visible = true
	_face.queue_redraw()


func end_layout() -> void :
	if not _edit:
		return
	_edit = false
	_drag_id = &""
	_edit_ui.visible = false
	GameSettings.save()
	_face.queue_redraw()



func reset_layout() -> void :
	GameSettings.touch_layout.clear()
	GameSettings.touch_sizes.clear()
	_drag_id = &""
	_pick(_picked)
	_relayout()





func _edit_input(event: InputEvent) -> void :
	if event is InputEventScreenTouch:
		var t =  event as InputEventScreenTouch
		if t.pressed:
			_edit_press(t.position)
		else:
			_drag_id = &""
	elif event is InputEventScreenDrag:
		_edit_move((event as InputEventScreenDrag).position)
	elif _accept_mouse and event is InputEventMouseButton:
		var mb =  event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_edit_press(mb.position)
		else:
			_drag_id = &""
	elif _accept_mouse and event is InputEventMouseMotion and _drag_id != &"":
		_edit_move((event as InputEventMouseMotion).position)





func _edit_press(pos: Vector2) -> void :
	if _edit_bar != null and _edit_bar.get_global_rect().has_point(pos):
		return
	_drag_id = _movable_at(pos)
	if _drag_id != &"":
		_pick(_drag_id)
		_face.queue_redraw()
		get_viewport().set_input_as_handled()


func _edit_move(pos: Vector2) -> void :
	if _drag_id == &"":
		return
	var vp =  _face.size
	if vp.x < 1.0 or vp.y < 1.0:
		return



	GameSettings.touch_layout[String(_drag_id)] = Vector2(
		clampf(pos.x / vp.x, 0.0, 1.0), clampf(pos.y / vp.y, 0.0, 1.0))
	_relayout()
	get_viewport().set_input_as_handled()





func _movable_at(pos: Vector2) -> StringName:
	for r in _slots:
		if r.has_point(pos):
			return &"@slots"
	var best =  &""
	var best_d =  INF
	for id in _rects:
		if not MOVABLE.has(id):
			continue
		var r: Rect2 = _rects[id]
		var d =  pos.distance_to(r.get_center())
		if d <= r.size.x * 0.5 * TOUCH_R and d < best_d:
			best_d = d
			best = id
	var ds =  pos.distance_to(_stick_home)
	if ds <= _stick_r and ds < best_d:
		best = &"@stick"
	return best





func _draw_edit_marks() -> void :
	var font_size =  maxf(_unit * 0.2, 11.0)
	for id in _rects:
		if MOVABLE.has(id):
			var r: Rect2 = _rects[id]
			_draw_edit_mark(r.get_center(), r.size.x * 0.5, str(MOVABLE[id]), id, font_size)
	_draw_edit_mark(_stick_home, _stick_r, str(MOVABLE[&"@stick"]), &"@stick", font_size)
	if not _slots.is_empty():
		var bar: Rect2 = _slots[0]
		_draw_edit_mark(bar.get_center(), bar.size.y * 0.5, str(MOVABLE[&"@slots"]), 
			&"@slots", font_size)


func _fit(text: String, size: int, width: float) -> int:
	var w =  _font_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size if w <= width or w <= 0.0 else maxi(int(size * width / w), 8)


func _draw_edit_mark(c: Vector2, r: float, label: String, id: StringName, font_size: float) -> void :
	var held =  id == _drag_id or id == _picked
	var col =  UIStyle.ACCENT if held else Color(1, 1, 1, 0.45)
	_face.draw_arc(c, r * TOUCH_R, 0.0, TAU, 40, col, maxf(r * 0.06, 1.5), true)
	if not held:
		return


	var below =  c.y + r * TOUCH_R + font_size * 1.4
	var y =  below if below < _face.size.y - font_size * 0.5 else c.y - r * TOUCH_R - font_size * 0.7
	_face.draw_string(_font_bold, Vector2(c.x - r * 2.0, y), Lang.t(label), 
		HORIZONTAL_ALIGNMENT_CENTER, r * 4.0, int(font_size), col)


func _build_edit_bar() -> void :
	_edit_ui = Control.new()
	_edit_ui.name = "LayoutEditor"
	_edit_ui.theme = UIStyle.theme()
	_edit_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edit_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edit_ui.visible = false
	add_child(_edit_ui)



	_edit_bar = PanelContainer.new()
	var bg =  StyleBoxFlat.new()
	bg.bg_color = UIStyle.PANEL
	bg.set_corner_radius_all(10)
	bg.set_content_margin_all(16)
	_edit_bar.add_theme_stylebox_override("panel", bg)
	_edit_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_edit_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_edit_bar.offset_top = 16
	_edit_ui.add_child(_edit_bar)

	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_edit_bar.add_child(col)
	col.add_child(UIStyle.label("自定义按键", 24, Color.WHITE, 700))

	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var sizes =  HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 12)
	col.add_child(sizes)
	_size_name = UIStyle.label("大小", 18, Color.WHITE, 700)
	_size_name.custom_minimum_size = Vector2(110, 0)
	sizes.add_child(_size_name)
	_size_slider = HSlider.new()
	_size_slider.min_value = GameSettings.TOUCH_SIZE_MIN
	_size_slider.max_value = GameSettings.TOUCH_SIZE_MAX
	_size_slider.step = 0.05
	_size_slider.value = 1.0
	_size_slider.custom_minimum_size = Vector2(300, 44)
	_size_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_size_slider.value_changed.connect(_on_size)
	sizes.add_child(_size_slider)
	_size_value = UIStyle.label("", 18, UIStyle.ACCENT)
	_size_value.custom_minimum_size = Vector2(70, 0)
	sizes.add_child(_size_value)

	var reset =  UIStyle.menu_button("恢复默认")
	reset.custom_minimum_size = Vector2(0, 0)
	reset.pressed.connect(reset_layout)
	row.add_child(reset)
	var done =  UIStyle.menu_button("完成", "PrimaryButton")
	done.custom_minimum_size = Vector2(0, 0)
	done.pressed.connect(end_layout)
	row.add_child(done)


func _pick(id: StringName) -> void :
	_picked = id
	if _size_slider == null:
		return
	_size_slider.editable = id != &""
	_size_name.text = str(MOVABLE.get(id, "大小"))
	_size_slider.set_value_no_signal(_size_of(id) if id != &"" else 1.0)
	_size_value.text = "%d%%" % roundi(_size_slider.value * 100.0) if id != &"" else ""


func _on_size(v: float) -> void :
	if _picked == &"":
		return
	if is_equal_approx(v, 1.0):
		GameSettings.touch_sizes.erase(String(_picked))
	else:
		GameSettings.touch_sizes[String(_picked)] = v
	_size_value.text = "%d%%" % roundi(v * 100.0)
	_relayout()
