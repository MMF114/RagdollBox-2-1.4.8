class_name Keys
extends RefCounted

const PATH =  "user://keys.cfg"
const SLOTS =  2

const GROUPS =  [
	["move", "移动"], 
	["combat", "战斗"], 
	["slots", "物品栏"], 
	["body", "身体"], 
	["vehicle", "载具"], 
	["game", "界面与其他"], 
]

const ACTIONS =  [
	["forward", "move", "前进", [KEY_W]], 
	["back", "move", "后退", [KEY_S]], 
	["left", "move", "左移", [KEY_A]], 
	["right", "move", "右移", [KEY_D]], 
	["sprint", "move", "冲刺", [KEY_SHIFT]], 
	["jump", "move", "跳跃", [KEY_SPACE]], 
	["crouch", "move", "蹲下 / 滑铲", [KEY_CTRL, KEY_C]], 
	["prone", "move", "趴下", [KEY_Z]], 
	["fire", "combat", "开火", [ - MOUSE_BUTTON_LEFT]], 
	["aim", "combat", "瞄准", [ - MOUSE_BUTTON_RIGHT]], 
	["reload", "combat", "换弹", [KEY_R]], 
	["inspect", "combat", "检视", [KEY_I]], 
	["use", "combat", "使用 / 抓取", [KEY_E]], 
	["launch", "combat", "发射 / 上锁", [KEY_F]], 
	["drop", "combat", "丢弃武器", [KEY_G]], 
	["shove", "combat", "推（拳头）", [KEY_X]], 
	["gadget", "combat", "战术灯 / 激光", [KEY_U]], 
	["magnifier", "combat", "放大镜", [KEY_J]], 
	["next", "slots", "下一个", [ - MOUSE_BUTTON_WHEEL_DOWN]], 
	["prev", "slots", "上一个", [ - MOUSE_BUTTON_WHEEL_UP]], 
	["slot1", "slots", "物品栏 1", [KEY_1]], 
	["slot2", "slots", "物品栏 2", [KEY_2]], 
	["slot3", "slots", "物品栏 3", [KEY_3]], 
	["slot4", "slots", "物品栏 4", [KEY_4]], 
	["slot5", "slots", "物品栏 5", [KEY_5]], 
	["slot6", "slots", "物品栏 6", [KEY_6]], 
	["slot7", "slots", "物品栏 7", [KEY_7]], 
	["knock_down", "body", "倒地", [KEY_Q]], 
	["knock_out", "body", "昏迷", [KEY_K]], 
	["fly", "body", "飞行", [KEY_V]], 
	["headlamp", "body", "头灯", [KEY_L]], 
	["possess", "body", "附身", [ - MOUSE_BUTTON_MIDDLE]], 
	["carry", "body", "背起 / 放下", [KEY_H]], 
	["handbrake", "vehicle", "手刹", [KEY_SPACE]], 
	["horn", "vehicle", "喇叭", [KEY_H]], 
	["lights", "vehicle", "车灯", [KEY_L]], 
	["spawn", "game", "生成菜单", [KEY_B]], 
	["body", "game", "身体检查器", [KEY_TAB]], 
	["tools", "game", "工具箱", [KEY_M]], 
	["dance", "game", "舞蹈", [KEY_T]], 
	["chat", "game", "聊天", [KEY_ENTER, KEY_Y]], 
	["camera", "game", "切换视角", [KEY_F2]], 
	["freecam", "game", "自由视角", [KEY_F1]], 
	["slow", "game", "慢动作", [KEY_F4]], 
	["freeze", "game", "时间暂停", [KEY_F5]], 
	["debug", "game", "调试信息", [KEY_F3]], 
	["respawn", "game", "重生", [KEY_F7]], 
	["clear", "game", "清除血迹", [KEY_N]], 
]

const MOUSE_NAMES =  {
	MOUSE_BUTTON_LEFT: "鼠标左键", 
	MOUSE_BUTTON_RIGHT: "鼠标右键", 
	MOUSE_BUTTON_MIDDLE: "鼠标中键", 
	MOUSE_BUTTON_WHEEL_UP: "滚轮上", 
	MOUSE_BUTTON_WHEEL_DOWN: "滚轮下", 
	MOUSE_BUTTON_WHEEL_LEFT: "滚轮左", 
	MOUSE_BUTTON_WHEEL_RIGHT: "滚轮右", 
	MOUSE_BUTTON_XBUTTON1: "鼠标侧键 1", 
	MOUSE_BUTTON_XBUTTON2: "鼠标侧键 2", 
}
const SHORT_MOUSE =  {
	MOUSE_BUTTON_LEFT: "LMB", 
	MOUSE_BUTTON_RIGHT: "RMB", 
	MOUSE_BUTTON_MIDDLE: "MMB", 
	MOUSE_BUTTON_WHEEL_UP: "WHL↑", 
	MOUSE_BUTTON_WHEEL_DOWN: "WHL↓", 
	MOUSE_BUTTON_WHEEL_LEFT: "WHL←", 
	MOUSE_BUTTON_WHEEL_RIGHT: "WHL→", 
	MOUSE_BUTTON_XBUTTON1: "M4", 
	MOUSE_BUTTON_XBUTTON2: "M5", 
}

static var bind =  {}
static var _loaded =  false
static var _labels =  {}
static var _key_names =  {}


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
		if not cfg.has_section_key("keys", id):
			continue
		var raw = cfg.get_value("keys", id, [])
		if not (raw is Array):
			continue
		var codes: Array[int] = []
		for c in raw:
			if (c is int or c is float) and int(c) != 0 and codes.size() < SLOTS:
				codes.append(int(c))
		bind[id] = codes


static func save() -> void :
	ensure()
	var cfg =  ConfigFile.new()
	for a in ACTIONS:
		var id: String = a[0]
		cfg.set_value("keys", id, (bind.get(id, []) as Array).duplicate())
	var err =  cfg.save(PATH)
	if err != OK:
		push_warning("Keys: cannot write %s (%d)" % [PATH, err])


static func reset() -> void :
	_loaded = true
	_defaults()
	save()


static func _defaults() -> void :
	bind.clear()
	for a in ACTIONS:
		var codes: Array[int] = []
		for c in a[3]:
			codes.append(int(c))
		bind[str(a[0])] = codes


static func codes(id: String) -> Array:
	ensure()
	return bind.get(id, [])


static func assign(id: String, slot: int, code: int) -> void :
	ensure()
	if not bind.has(id):
		return
	if code != 0:
		for other in bind:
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


static func held(id: String) -> bool:
	if Gamepad.holds(id):
		return true
	for c in codes(id):
		var code =  int(c)
		if code > 0:
			if Input.is_key_pressed(code as Key):
				return true
		elif code < 0:
			if Input.is_mouse_button_pressed(( - code) as MouseButton):
				return true
	return false


static func code_of(event: InputEvent) -> int:
	var pe =  event as PadEvent
	if pe != null and not pe.ids.is_empty():
		for c: int in codes(pe.ids[0]):
			if c > 0:
				return c
		return 0
	var k =  event as InputEventKey
	if k != null:
		var kc =  k.keycode
		if kc == KEY_NONE:
			kc = k.physical_keycode
		if kc == KEY_KP_ENTER:
			kc = KEY_ENTER
		return int(kc)
	var mb =  event as InputEventMouseButton
	if mb != null:
		return - int(mb.button_index)
	return 0


static func matches(event: InputEvent, id: String) -> bool:
	var pe =  event as PadEvent
	if pe != null:
		return pe.ids.has(id)
	var code =  code_of(event)
	return code != 0 and codes(id).has(code)


static func pressed(event: InputEvent, id: String) -> bool:
	if not matches(event, id):
		return false
	var k =  event as InputEventKey
	if k != null:
		return k.pressed and not k.echo
	var mb =  event as InputEventMouseButton
	return mb != null and mb.pressed


static func released(event: InputEvent, id: String) -> bool:
	if not matches(event, id):
		return false
	var k =  event as InputEventKey
	if k != null:
		return not k.pressed
	var mb =  event as InputEventMouseButton
	return mb != null and not mb.pressed


static func action_of(event: InputEvent, prefix: String) -> int:
	if event is PadEvent:
		return -1
	var code =  code_of(event)
	if code == 0:
		return -1
	for a in ACTIONS:
		var id: String = a[0]
		if id.begins_with(prefix) and codes(id).has(code):
			return int(id.substr(prefix.length())) - 1
	return -1


static func is_wheel(code: int) -> bool:
	return code in [ - MOUSE_BUTTON_WHEEL_UP, - MOUSE_BUTTON_WHEEL_DOWN, - MOUSE_BUTTON_WHEEL_LEFT, - MOUSE_BUTTON_WHEEL_RIGHT]


static func name_of(code: int) -> String:
	if code < 0:
		return Lang.t(str(MOUSE_NAMES[ - code])) if MOUSE_NAMES.has( - code) else Lang.t("鼠标 %d") % - code
	if code == 0:
		return ""
	return OS.get_keycode_string(code as Key)


static func short(id: String) -> String:
	if Gamepad.active:
		var pad =  Gamepad.short(id)
		if pad != "":
			return pad
	var list =  codes(id)
	if list.is_empty():
		return ""
	var code =  int(list[0])
	if code < 0:
		return str(SHORT_MOUSE.get( - code, "M%d" % - code))
	var known: Variant = _key_names.get(code)
	if known != null:
		return known
	var s =  OS.get_keycode_string(code as Key)
	s = s.to_upper() if s.length() <= 2 else s
	_key_names[code] = s
	return s


static func label(id: String) -> String:
	if _labels.is_empty():
		for a in ACTIONS:
			if not _labels.has(a[0]):
				_labels[a[0]] = str(a[2])
	return str(_labels.get(id, id))
