class_name Gamepad
extends Node

const PATH =  "user://pad.cfg"
const DEVICE =  4812
const SLOTS =  2
const BTN =  1000
const LT =  1100
const RT =  1101
const HOLD =  5000
const HOLD_TIME =  0.32
const PULSE =  0.07
const TRIGGER_ON =  0.4
const TRIGGER_OFF =  0.28
const TRIGGER_DEAD =  0.08
const STICK_WAKE =  0.5
const CURVE =  1.8
const TURN =  deg_to_rad(160.0)
const PITCH_K =  0.68
const BOOST =  0.55
const BOOST_AT =  0.94
const BOOST_IN =  0.28
const SPRINT_DROP =  0.35
const WAKE_MOUSE =  14.0
const CAR_IDS: Array[String] = ["gas", "brake", "handbrake", "horn", "lights", "car_fire", "car_aim"]
const CAR_ALIAS =  {"car_fire": "fire", "car_aim": "aim"}
const INSTANT: Array[String] = ["crouch", "fire", "aim", "use", "jump", "launch"]

const A =  BTN + JOY_BUTTON_A
const B =  BTN + JOY_BUTTON_B
const X =  BTN + JOY_BUTTON_X
const Y =  BTN + JOY_BUTTON_Y
const BACK =  BTN + JOY_BUTTON_BACK
const START =  BTN + JOY_BUTTON_START
const L3 =  BTN + JOY_BUTTON_LEFT_STICK
const R3 =  BTN + JOY_BUTTON_RIGHT_STICK
const LB =  BTN + JOY_BUTTON_LEFT_SHOULDER
const RB =  BTN + JOY_BUTTON_RIGHT_SHOULDER
const UP =  BTN + JOY_BUTTON_DPAD_UP
const DOWN =  BTN + JOY_BUTTON_DPAD_DOWN
const LEFT =  BTN + JOY_BUTTON_DPAD_LEFT
const RIGHT =  BTN + JOY_BUTTON_DPAD_RIGHT

const ACTIONS =  [
	["sprint", "move", "冲刺", [L3]], 
	["jump", "move", "跳跃", [A]], 
	["crouch", "move", "蹲下 / 滑铲", [B]], 
	["prone", "move", "趴下", [HOLD + B]], 
	["fire", "combat", "开火", [RT]], 
	["aim", "combat", "瞄准", [LT]], 
	["reload", "combat", "换弹", [Y]], 
	["inspect", "combat", "检视", [HOLD + Y]], 
	["use", "combat", "使用 / 抓取", [X]], 
	["launch", "combat", "发射 / 上锁", [LB]], 
	["drop", "combat", "丢弃武器", [HOLD + LEFT]], 
	["shove", "combat", "推（拳头）", [R3]], 
	["gadget", "combat", "战术灯 / 激光", [RIGHT]], 
	["magnifier", "combat", "放大镜", []], 
	["next", "slots", "下一个", [RB]], 
	["prev", "slots", "上一个", [LEFT]], 
	["knock_down", "body", "倒地", [DOWN]], 
	["knock_out", "body", "昏迷", []], 
	["fly", "body", "飞行", [UP]], 
	["headlamp", "body", "头灯", [HOLD + RIGHT]], 
	["possess", "body", "附身", []], 
	["carry", "body", "背起 / 放下", [HOLD + DOWN]], 
	["gas", "vehicle", "油门", [RT]], 
	["brake", "vehicle", "刹车 / 倒车", [LT]], 
	["handbrake", "vehicle", "手刹", [A]], 
	["horn", "vehicle", "喇叭", [R3]], 
	["lights", "vehicle", "车灯", [RIGHT]], 
	["car_fire", "vehicle", "开火", [RB]], 
	["car_aim", "vehicle", "瞄准", [LB]], 
	["wheel", "game", "功能轮盘", [HOLD + BACK]], 
	["spawn", "game", "生成菜单", [BACK]], 
	["body", "game", "身体检查器", []], 
	["dance", "game", "舞蹈", [HOLD + UP]], 
	["chat", "game", "聊天", []], 
	["camera", "game", "切换视角", []], 
	["freecam", "game", "自由视角", []], 
	["slow", "game", "慢动作", []], 
	["freeze", "game", "时间暂停", []], 
	["respawn", "game", "重生", []], 
	["clear", "game", "清除血迹", []], 
	["debug", "game", "调试信息", []], 
]

const WHEEL =  [
	["camera", "bodycam"], ["freecam", "camera"], ["headlamp", "light"], ["magnifier", "zhunxing"], ["possess", "possess"], 
	["chat", "chat"], ["slow", "slow"], ["freeze", "timestop"], ["knock_out", "freeze"], ["respawn", "home"], 
	["clear", "delete"], ["debug", "stats"], ["body", "person"], 
]

const GLYPH_AUTO =  0
const GLYPH_XBOX =  1
const GLYPH_PS =  2
const GLYPH_NINTENDO =  3
const GLYPH_NAMES =  ["自动", "Xbox", "PlayStation", "Switch"]

const NAMES =  {
	A: ["A", "×", "B"], B: ["B", "○", "A"], X: ["X", "□", "Y"], Y: ["Y", "△", "X"], 
	BACK: ["View", "Create", "-"], START: ["Menu", "Options", "+"], 
	BTN + JOY_BUTTON_GUIDE: ["Guide", "PS", "Home"], 
	L3: ["LS", "L3", "LS"], R3: ["RS", "R3", "RS"], 
	LB: ["LB", "L1", "L"], RB: ["RB", "R1", "R"], LT: ["LT", "L2", "ZL"], RT: ["RT", "R2", "ZR"], 
	UP: ["↑", "↑", "↑"], DOWN: ["↓", "↓", "↓"], LEFT: ["←", "←", "←"], RIGHT: ["→", "→", "→"], 
	BTN + JOY_BUTTON_MISC1: ["Share", "Mic", "Capture"], 
	BTN + JOY_BUTTON_PADDLE1: ["P1", "P1", "P1"], BTN + JOY_BUTTON_PADDLE2: ["P2", "P2", "P2"], 
	BTN + JOY_BUTTON_PADDLE3: ["P3", "P3", "P3"], BTN + JOY_BUTTON_PADDLE4: ["P4", "P4", "P4"], 
	BTN + JOY_BUTTON_TOUCHPAD: ["Pad", "Touchpad", "Pad"], 
}

static var active =  false
static var current: Gamepad
static var bind =  {}
static var move =  Vector2.ZERO
static var look =  Vector2.ZERO
static var test_device =  -1
static var last_rumble =  Vector3.ZERO

static var _loaded =  false
static var _held =  {}
static var _labels =  {}
static var _main: Node

var cursor: PadCursor
var wheel: PadWheel
var keyboard: PadKeyboard
var assist =  PadAssist.new()

var _dev =  -1
var _down =  {}
var _queue: Array = []
var _fired =  {}
var _wait =  {}
var _pulse =  {}
var _game =  false
var _focused =  true
var _sprint =  false
var _sprint_raw =  false
var _crouch =  false
var _crouch_raw =  false
var _latched =  false
var _boost =  0.0
var _mouse_sum =  0.0
var _mouse_ms =  0
var _capture =  Callable()
var _cap_code =  0
var _cap_at =  0.0
var _clock =  0.0
var _cap_skip =  {}
var _scroll_t =  0.0
var _rumble_ms =  0
var _rumble_k =  0.0
var _shake =  0.0
var _hit_from: Ragdoll
var _brand =  0


static func install(tree: SceneTree) -> void :
	if DisplayServer.get_name() == "headless" and not BackgroundRun.active():
		return
	if current != null and is_instance_valid(current):
		return
	current = Gamepad.new()
	current.name = "Gamepad"
	tree.root.add_child.call_deferred(current)


static func bind_world(m: Node) -> void :
	_main = m


static func player() -> Player:
	if _main == null or not is_instance_valid(_main) or not _main.is_inside_tree():
		return null
	var p: Variant = _main.get("player")
	return p as Player if p is Player and is_instance_valid(p) else null


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	process_physics_priority = -1000
	ensure()
	cursor = PadCursor.new()
	cursor.name = "Cursor"
	add_child(cursor)
	wheel = PadWheel.new()
	wheel.name = "Wheel"
	add_child(wheel)
	keyboard = PadKeyboard.new()
	keyboard.name = "Keyboard"
	add_child(keyboard)
	Input.joy_connection_changed.connect(_on_connection)


func _exit_tree() -> void :
	_release_all()
	if current == self:
		current = null
		active = false


func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		_release_all()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true


static func ensure() -> void :
	if _loaded:
		return
	_loaded = true
	_defaults()
	var cfg =  ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for a in ACTIONS:
		var id: String = a[0]
		if not cfg.has_section_key("pad", id):
			continue
		var raw: Variant = cfg.get_value("pad", id, [])
		if not (raw is Array):
			continue
		var out: Array[int] = []
		for c: Variant in raw:
			if (c is int or c is float) and known(int(c)) and out.size() < SLOTS:
				out.append(int(c))
		bind[id] = out


static func known(code: int) -> bool:
	return NAMES.has(code - HOLD if code >= HOLD else code)


static func save() -> void :
	ensure()
	var cfg =  ConfigFile.new()
	for a in ACTIONS:
		cfg.set_value("pad", str(a[0]), (bind.get(a[0], []) as Array).duplicate())
	var err =  cfg.save(PATH)
	if err != OK:
		push_warning("Gamepad: cannot write %s (%d)" % [PATH, err])


static func reset() -> void :
	_loaded = true
	_defaults()
	save()


static func _defaults() -> void :
	bind.clear()
	for a in ACTIONS:
		var out: Array[int] = []
		for c: int in a[3]:
			out.append(c)
		bind[str(a[0])] = out


static func codes(id: String) -> Array:
	ensure()
	return bind.get(id, [])


static func assign(id: String, slot: int, code: int) -> void :
	ensure()
	if not bind.has(id):
		return
	var car =  CAR_IDS.has(id)
	if code != 0:
		for other: String in bind:
			if CAR_IDS.has(other) != car:
				continue
			var list: Array = bind[other]
			var at =  list.find(code)
			if at >= 0 and not (other == id and at == slot):
				list.remove_at(at)
	var mine: Array = bind[id]
	if slot < mine.size():
		if code == 0:
			mine.remove_at(slot)
		else:
			mine[slot] = code
	elif code != 0:
		mine.append(code)
	save()


static func label(id: String) -> String:
	if _labels.is_empty():
		for a in ACTIONS:
			_labels[a[0]] = str(a[2])
	return str(_labels.get(id, id))


static func brand() -> int:
	if GameSettings.pad_glyphs != GLYPH_AUTO:
		return GameSettings.pad_glyphs - 1
	return current._brand if current != null else 0


static func _brand_of(dev: int) -> int:
	var n =  Input.get_joy_name(dev).to_lower()
	for w in ["playstation", "dualsense", "dualshock", "ps3", "ps4", "ps5", "sony"]:
		if n.contains(w):
			return GLYPH_PS - 1
	for w in ["nintendo", "switch", "joy-con", "joycon"]:
		if n.contains(w):
			return GLYPH_NINTENDO - 1
	return GLYPH_XBOX - 1


static func name_of(code: int) -> String:
	if code >= HOLD:
		return Lang.t("按住 %s") % name_of(code - HOLD)
	var row: Variant = NAMES.get(code)
	return str((row as Array)[brand()]) if row != null else ""


static func short(id: String) -> String:
	var list =  codes(id)
	if driving():
		for car: String in CAR_ALIAS:
			if CAR_ALIAS[car] == id:
				list = codes(car)
	return name_of(int(list[0])) if not list.is_empty() else ""


static func holds(id: String) -> bool:
	return _held.has(id)


static func live() -> bool:
	return active and current != null and current._game


static func driving() -> bool:
	var p =  player()
	return p != null and p.seat != null and p.seat.alive() and p.seat.driver()


static func analog_steer() -> bool:
	return live() and driving()


static func crouch_down() -> bool:
	return current != null and current._crouch_raw


static func sprinting() -> bool:
	return current != null and (current._sprint or current._sprint_raw)


static func typing() -> void :
	if active and current != null:
		current.keyboard.open_for_focus.call_deferred()


static func turn(dt: float) -> Vector2:
	if not live() or current.wheel.busy():
		return Vector2.ZERO
	var v =  look
	if v.is_zero_approx():
		return Vector2.ZERO
	var real =  dt / Engine.time_scale if Engine.time_scale > 0.001 else dt
	var rate =  TURN * GameSettings.pad_sensitivity * real
	var y =  v.y * PITCH_K * (-1.0 if GameSettings.pad_invert else 1.0)
	return Vector2(v.x * (1.0 + BOOST * current._boost), y) * rate


static func aim_scale(w: FPItem) -> float:
	if w == null:
		return 1.0
	return w.look_sensitivity() * (GameSettings.pad_ads if w.ads else 1.0)


static func player_turn(p: Player, dt: float) -> Vector2:
	if not live():
		return Vector2.ZERO
	var d =  turn(dt) * aim_scale(p.weapon)
	return current.assist.apply(p, d, dt)


static func wheel_stick() -> Vector2:
	if current == null:
		return Vector2.ZERO
	var l =  current._stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, 0.3)
	var r =  current._stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, 0.3)
	return r if r.length_squared() >= l.length_squared() else l


static func rumble(weak: float, strong: float, secs: float) -> void :
	if not active or current == null or GameSettings.pad_vibration <= 0.0:
		return
	var k =  maxf(weak, strong)
	var now =  Time.get_ticks_msec()
	if now < current._rumble_ms and k < current._rumble_k:
		return
	current._rumble_ms = now + int(secs * 1000.0)
	current._rumble_k = k
	last_rumble = Vector3(weak, strong, secs)
	if BackgroundRun.active():
		return
	var v =  GameSettings.pad_vibration
	Input.start_joy_vibration(current._dev, clampf(weak * v, 0.0, 1.0), clampf(strong * v, 0.0, 1.0), secs)


static func shot(p: Player, power: float) -> void :
	if p == null or not live() or (p != player() and not _piloted(p)):
		return
	var k =  clampf(power * 0.5, 0.15, 1.0)
	rumble(0.25 + 0.45 * k, 0.12 + 0.6 * k, 0.07 + 0.07 * k)


static func _piloted(p: Player) -> bool:
	if not Possession.live() or not Possession.current.driving:
		return false
	var n =  Possession.current.npc
	return n != null and is_instance_valid(n) and n.hands == p


static func feel_shake(amount: float) -> void :
	if current == null:
		return
	var up =  amount - current._shake
	current._shake = amount
	if up > 0.015 and live():
		var k =  clampf(amount / ViewShake.MAX, 0.0, 1.0)
		rumble(0.3 * k + 0.1, 0.15 + 0.85 * k, 0.12 + 0.35 * k)


static func capture(to: Callable) -> void :
	if current == null:
		return
	current._capture = to
	current._cap_code = 0
	current._cap_skip = current._down.duplicate()


static func capture_end() -> void :
	if current != null:
		current._capture = Callable()
		current._cap_code = 0


func game() -> bool:
	return _game


func _accepts(dev: int) -> bool:
	if not GameSettings.pad_on or not _focused:
		return false
	return dev == test_device if BackgroundRun.active() else true


func _input(event: InputEvent) -> void :
	if event.device == DEVICE or event is PadEvent:
		return
	if event is InputEventJoypadButton:
		var jb =  event as InputEventJoypadButton
		if not _accepts(jb.device):
			return
		_wake(jb.device)
		_queue.append([BTN + int(jb.button_index), jb.pressed])
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion:
		var jm =  event as InputEventJoypadMotion
		if not _accepts(jm.device):
			return
		if absf(jm.axis_value) > STICK_WAKE:
			_wake(jm.device)
		get_viewport().set_input_as_handled()
	elif not active:
		return
	elif event is InputEventMouseMotion:
		var mm =  event as InputEventMouseMotion
		if cursor.is_echo(mm):
			get_viewport().set_input_as_handled()
			return
		var now =  Time.get_ticks_msec()
		if now - _mouse_ms > 250:
			_mouse_sum = 0.0
		_mouse_ms = now
		_mouse_sum += mm.relative.length()
		if _mouse_sum > WAKE_MOUSE:
			_sleep()
	elif (event is InputEventKey and event.is_pressed()) or event is InputEventMouseButton or event is InputEventScreenTouch:
		_sleep()


func _wake(dev: int) -> void :
	if dev != _dev:
		_dev = dev
		_brand = _brand_of(dev)
	_mouse_sum = 0.0
	if not active:
		active = true
		if not _in_game():
			cursor.enter()


func _sleep() -> void :
	if not active:
		return
	_release_all()
	active = false
	cursor.leave()
	keyboard.close()
	wheel.close(false)


func _on_connection(dev: int, on: bool) -> void :
	if on or dev != _dev or not active:
		return
	var was =  _game
	_sleep()
	_dev = -1
	if was and _main != null and is_instance_valid(_main) and _main.has_method("_open_pause") and not BackgroundRun.active():
		_main.call("_open_pause")


func _in_game() -> bool:
	var p =  player()
	if p == null:
		return false
	return p._mouse_captured or bool(_main.call("pad_freecam"))


func _physics_process(_dt: float) -> void :
	_flush()


func _process(dt: float) -> void :
	var real =  dt / Engine.time_scale if Engine.time_scale > 0.001 else dt
	_clock += real
	_flush()
	if not active:
		return
	var game =  _in_game()
	if game != _game:
		_release_all()
		_game = game
		if game:
			cursor.leave()
			keyboard.close()
		else:
			cursor.enter()
	for code: int in _pulse.keys():
		if _clock >= float(_pulse[code]):
			_pulse.erase(code)
			_lift(code)
	if _capture.is_valid():
		if _cap_code != 0 and _clock - _cap_at >= HOLD_TIME * 1.3:
			_deliver(_cap_code + HOLD)
		return
	for code: int in _wait.keys():
		if _clock - float(_wait[code]) >= HOLD_TIME:
			_wait.erase(code)
			_long(code)
	if _game:
		_play(real)
	else:
		move = Vector2.ZERO
		look = Vector2.ZERO
		var lv =  _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, GameSettings.pad_dead_left)
		var rv =  _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, GameSettings.pad_dead_right)
		cursor.tick(real, lv, rv, _down)


func _play(real: float) -> void :
	var p =  player()
	var lv =  _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, GameSettings.pad_dead_left)
	var rv =  _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, GameSettings.pad_dead_right)
	var m =  rv.length()
	look = rv.normalized() * pow(m, CURVE) if m > 0.0 else Vector2.ZERO
	_boost = move_toward(_boost, 1.0 if m > BOOST_AT else 0.0, real / BOOST_IN)
	if wheel.is_open():
		wheel.steer(wheel_stick())
	var busy =  wheel.busy()
	move = Vector2.ZERO if busy else Vector2(lv.x, - lv.y)
	if driving() and not busy:
		TouchInput.move = Vector2(lv.x, _value("gas") - _value("brake"))
	else:
		TouchInput.move = move
	_run_crouch(p)
	_scroll_drag(p, real)
	if p != null and p.ragdoll != _hit_from:
		_watch(p)


func _watch(p: Player) -> void :
	if _hit_from != null and is_instance_valid(_hit_from) and _hit_from.hit.is_connected(_on_hit):
		_hit_from.hit.disconnect(_on_hit)
	_hit_from = p.ragdoll
	_shake = 0.0
	if _hit_from != null:
		_hit_from.hit.connect(_on_hit)


func _on_hit(_part: String, _pos: Vector3, _dir: Vector3, impulse: float) -> void :
	if live():
		var k =  clampf(impulse / 12.0, 0.2, 1.0)
		rumble(0.2 + 0.4 * k, 0.25 + 0.6 * k, 0.1 + 0.1 * k)


func _value(id: String) -> float:
	var out =  0.0
	for c: int in codes(id):
		if c == LT or c == RT:
			var raw =  Input.get_joy_axis(_dev, JOY_AXIS_TRIGGER_LEFT if c == LT else JOY_AXIS_TRIGGER_RIGHT)
			out = maxf(out, clampf((raw - TRIGGER_DEAD) / (1.0 - TRIGGER_DEAD), 0.0, 1.0))
		elif _down.has(c):
			out = 1.0
	return out


func _run_crouch(p: Player) -> void :
	var free =  p == null or p.flying or p.swimming or p.seat != null or p.is_down() or p.prone != Player.Prone.NONE
	if GameSettings.pad_sprint == 1:
		_sprint = false
	elif _sprint and (TouchInput.move.length() < SPRINT_DROP or (p != null and p.is_down())):
		_sprint = false
	TouchInput.run = _sprint or _sprint_raw
	if _latched and not TouchInput.crouch:
		_crouch = false
	if free or GameSettings.pad_crouch == 1:
		_crouch = false
	_latched = _crouch
	TouchInput.crouch = _crouch or (_crouch_raw and (free or GameSettings.pad_crouch == 1))


func _scroll_drag(p: Player, real: float) -> void :
	var tool =  p.weapon as FPToolGun if p != null else null
	if tool == null or tool.mode != FPToolGun.DRAG or not tool.trigger:
		_scroll_t = 0.0
		return
	var dir =  (1 if _down.has(UP) else 0) - (1 if _down.has(DOWN) else 0)
	if dir == 0:
		_scroll_t = 0.0
		return
	_scroll_t -= real
	if _scroll_t <= 0.0:
		_scroll_t += 0.09
		tool.scroll(dir)


func _dragging() -> bool:
	var p =  player()
	var tool =  p.weapon as FPToolGun if p != null else null
	return tool != null and tool.mode == FPToolGun.DRAG and tool.trigger


func _stick(ax: JoyAxis, ay: JoyAxis, dead: float) -> Vector2:
	if _dev < 0:
		return Vector2.ZERO
	var v =  Vector2(Input.get_joy_axis(_dev, ax), Input.get_joy_axis(_dev, ay))
	var l =  v.length()
	if l <= dead:
		return Vector2.ZERO
	return v / l * clampf((l - dead) / maxf(0.95 - dead, 0.05), 0.0, 1.0)


func _flush() -> void :
	if _dev < 0 or not _focused:
		_queue.clear()
		return
	for pair in [[LT, JOY_AXIS_TRIGGER_LEFT], [RT, JOY_AXIS_TRIGGER_RIGHT]]:
		var code: int = pair[0]
		var raw =  Input.get_joy_axis(_dev, pair[1] as JoyAxis)
		if _down.has(code):
			if raw < TRIGGER_OFF:
				_queue.append([code, false])
		elif raw > TRIGGER_ON and active:
			_queue.append([code, true])
	if not _queue.is_empty():
		var list =  _queue
		_queue = []
		for e: Array in list:
			_edge(int(e[0]), bool(e[1]))
	for code: int in _down.keys():
		if code < LT and not Input.is_joy_button_pressed(_dev, (code - BTN) as JoyButton):
			_edge(code, false)


func _edge(code: int, on: bool) -> void :
	if on:
		if _down.has(code):
			return
		_down[code] = true
		if _capture.is_valid():
			if _cap_code == 0 and known(code):
				_cap_code = code
				_cap_at = _clock
			return
		if not active:
			return
		if _game and _in_game():
			_press(code)
		else:
			cursor.press(code)
		return
	if not _down.has(code):
		return
	_down.erase(code)
	if _capture.is_valid():
		if code == _cap_code:
			_deliver(code)
		return
	if wheel.is_open() and wheel.code == code:
		wheel.close(true)
		return
	if _wait.has(code):
		_wait.erase(code)
		if not _fired.has(code):
			_fire(code, resolve(code))
			_pulse[code] = _clock + PULSE
			return
	if _fired.has(code) and not _pulse.has(code):
		_lift(code)
	cursor.release(code)


func _deliver(code: int) -> void :
	var to =  _capture
	capture_end()
	if code == START or code == HOLD + START:
		code = 0
	to.call(code)


func resolve(code: int) -> PackedStringArray:
	var out =  PackedStringArray()
	var car =  driving()
	if car:
		for id in CAR_IDS:
			if codes(id).has(code):
				if id != "gas" and id != "brake":
					out.append(str(CAR_ALIAS.get(id, id)))
				else:
					out.append(id)
		if not out.is_empty():
			return out
	for id: String in bind:
		if CAR_IDS.has(id) or not (bind[id] as Array).has(code):
			continue
		out.append(id)
	return out


func _press(code: int) -> void :
	if wheel.is_open():
		if code == B:
			wheel.close(false)
		return
	if code == START:
		_send_key(KEY_ESCAPE)
		return
	if _dragging() and (code == UP or code == DOWN):
		return
	var dance =  _dance_wheel()
	if dance != null and code == B:
		dance.close()
		return
	var ids =  resolve(code)
	var long =  resolve(code + HOLD)
	if long.is_empty() or _whole(ids):
		_fire(code, ids)
		return
	_wait[code] = _clock
	for id in ids:
		if INSTANT.has(id):
			_fire(code, ids)
			return


func _whole(ids: PackedStringArray) -> bool:
	var p =  player()
	return ids.has("reload") and p != null and p.weapon is FPToolGun


func _dance_wheel() -> DanceWheel:
	var w: Variant = _main.get("_dance_wheel") if _main != null and is_instance_valid(_main) else null
	var d =  w as DanceWheel if w is DanceWheel and is_instance_valid(w) else null
	return d if d != null and d.is_open() else null


func _long(code: int) -> void :
	if not _down.has(code):
		return
	var ids =  resolve(code + HOLD)
	if _fired.has(code):
		var was: PackedStringArray = _fired[code]
		if was.has("crouch"):
			_crouch = false
		_lift(code)
	if ids.has("wheel"):
		wheel.open(code, _entries())
		return
	_fire(code, ids)


func _entries() -> Array:
	var p =  player()
	var out: Array = []
	if p == null:
		return out
	var timed =  bool(_main.call("time_controls"))
	var gun =  p.weapon as FPWeapon
	var hidden: Array = Match.hidden_keys() if Match.active() else []
	for row: Array in WHEEL:
		var id =  str(row[0])
		if hidden.has(id) or not codes(id).is_empty():
			continue
		match id:
			"headlamp":
				if p.seat != null or not HeadLamp.worn(p.ragdoll):
					continue
			"magnifier":
				if gun == null or not gun.has_magnifier():
					continue
			"possess":
				if not GameSettings.possess or Net.active():
					continue
			"chat":
				if not Net.active():
					continue
			"slow", "freeze":
				if not timed:
					continue
			"respawn":
				if Net.is_client() or Match.active():
					continue
		out.append([id, str(row[1]), label(id)])
	return out


func run_entry(id: String) -> void :
	var ids =  PackedStringArray([id])
	_send(ids, true)
	_send(ids, false)


func _fire(code: int, ids: PackedStringArray) -> void :
	if ids.is_empty():
		return
	var p =  player()
	if ids.has("jump") and not driving() and _crouch and GameSettings.pad_crouch == 0 and p != null and p.is_on_floor():
		_crouch = false
		TouchInput.crouch = false
		return
	var sent =  PackedStringArray()
	for id in ids:
		match id:
			"sprint":
				if GameSettings.pad_sprint == 1 or (p != null and (p.flying or p.swimming)):
					_sprint_raw = true
				else:
					_sprint = not _sprint
				if _crouch:
					_crouch = false
			"crouch":
				_crouch_raw = true
				_crouch = not _crouch
				TouchInput.crouch = _crouch
				_latched = _crouch
			"gas", "brake", "wheel":
				pass
			_:
				sent.append(id)
				_held[id] = true
	_fired[code] = ids
	if not sent.is_empty():
		_send(sent, true)


func _lift(code: int) -> void :
	if not _fired.has(code):
		return
	var ids: PackedStringArray = _fired[code]
	_fired.erase(code)
	var sent =  PackedStringArray()
	for id in ids:
		match id:
			"sprint":
				_sprint_raw = false
			"crouch":
				_crouch_raw = false
			"gas", "brake", "wheel":
				pass
			_:
				sent.append(id)
				_held.erase(id)
	if not sent.is_empty():
		_send(sent, false)


func _send(ids: PackedStringArray, on: bool) -> void :
	get_tree().root.push_input(PadEvent.make(ids, on), true)


func _send_key(code: Key) -> void :
	get_tree().root.push_input(PadEvent.key(code, true), true)
	get_tree().root.push_input(PadEvent.key(code, false), true)


func back() -> void :
	_send_key(KEY_ESCAPE)


func _release_all() -> void :
	for code: int in _fired.keys():
		if is_inside_tree():
			_lift(code)
	_fired.clear()
	_wait.clear()
	_pulse.clear()
	_held.clear()
	_sprint = false
	_sprint_raw = false
	_crouch_raw = false
	if active:
		TouchInput.move = Vector2.ZERO
		TouchInput.run = false
		if _latched or _crouch:
			TouchInput.crouch = false
	_crouch = false
	_latched = false
	move = Vector2.ZERO
	look = Vector2.ZERO
	if wheel != null:
		wheel.close(false)
	if cursor != null:
		cursor.drop()
