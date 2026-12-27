class_name SettingsPanel
extends MenuPage

const PRIVACY_URL =  "https://modapi.riftcrown.com/privacy"
const LIST_WIDTH =  940
const CONTROL_WIDTH =  580
const ROW_HEIGHT =  50
const TOUCH_ROW_HEIGHT =  56
const TOUCH_CONTROL_HEIGHT =  44
const SLIDER_WIDTH =  360
const OPTION_FLOORS: Array[float] = [76.0, 68.0, 60.0, 52.0, 44.0, 0.0]
const OPTION_PAD =  28
const OPTION_GAP =  4
const PRESET_NOTE =  96
const LABEL_WIDTH =  292
const INDENT =  24
const ACTION_WIDTH =  180
const BIND_WIDTH =  150
const GROUP_GAP =  26
const TAB_GAP =  10
const TAB_H =  46.0
const TAB_ICONS =  {
	"视角与操作": "set_view.svg", "按键": "set_keys.svg", "手柄": "gamepad.svg", "画质": "set_graphics.svg", "物理": "set_physics.svg", 
	"声音": "set_audio.svg", "血液": "set_blood.svg", "掉落物": "set_drops.svg", "屏幕效果": "set_screen_fx.svg", 
	"联机": "online.svg", "FUN": "set_fun.svg", 
}
const BACKDROP =  Color(0.035, 0.037, 0.043)
const RENDERERS =  ["Vulkan", "OpenGL"]
const FPS_HIDDEN =  ["物理", "血液", "FUN"]

signal layout_wanted

var in_game =  false
var fps_mode =  false
var tall =  OS.has_feature("mobile")
var _refreshers: Array[Callable] = []
var _option_rows: Array = []
var _gates: Array[Dictionary] = []
var _locks: Array[Dictionary] = []
var _group_gate =  Callable()
var _resets: Array[Callable] = []
var _presets: Array[Callable] = []
var _fov_value: Label
var _tab_group =  ButtonGroup.new()
var _tabs: Array[Button] = []
var _tab_names: Array[String] = []
var _lists: Array[ScrollContainer] = []
var _tab =  0
var _list: VBoxContainer
var _active_row: PanelContainer
var _key_tab =  -1
var _key_buttons =  []
var _pad_tab =  -1
var _pad_buttons =  []
var _pad_id =  ""
var _pad_slot =  0
var _cap_id =  ""
var _cap_slot =  0


func _ready() -> void :
	_build_page("设置")
	var wash =  get_node_or_null("Wash")
	if wash != null:
		remove_child(wash)
		wash.queue_free()
	var backdrop =  ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = BACKDROP
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	move_child(backdrop, 0)
	header_extra.add_theme_constant_override("separation", TAB_GAP)

	var lists =  VBoxContainer.new()
	lists.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	lists.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lists.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(lists)

	_add_tab("视角与操作", lists, _build_view, func() -> void : GameSettings.reset_view())
	if not OS.has_feature("mobile"):
		_key_tab = _tabs.size()
		_add_tab("按键", lists, _build_keys, Callable())
	_pad_tab = _tabs.size()
	_add_tab("手柄", lists, _build_pad, func() -> void : GameSettings.reset_pad())
	_add_tab("画质", lists, _build_graphics, func() -> void : GameSettings.reset_graphics())
	_add_tab("物理", lists, _build_physics, func() -> void : GameSettings.reset_physics())
	_add_tab("声音", lists, _build_audio, func() -> void : GameSettings.reset_audio())
	_add_tab("血液", lists, _build_blood, func() -> void : GameSettings.reset_blood())
	_add_tab("掉落物", lists, _build_drops, func() -> void : GameSettings.reset_drops())
	_add_tab("屏幕效果", lists, _build_screen_fx, func() -> void : GameSettings.reset_screen_fx())
	_add_tab("联机", lists, _build_online, func() -> void : GameSettings.reset_online())
	_add_tab("FUN", lists, _build_fun, func() -> void : GameSettings.reset_fun())

	var reset =  slant("Reset", "恢复默认", "restart.svg", Vector2(210.0, SLANT_FOOT.y))
	reset.pressed.connect(_reset)
	footer_left.add_child(reset)
	slant_back()

	get_viewport().size_changed.connect(_refresh)
	_refresh()
	_apply_gates()
	_tabs[0].button_pressed = true
	hide()


func _build_view() -> void :
	_group("通用", true)
	_list.add_child(_choice("语言", 
		Lang.NAMES, 
		func() -> int: return Lang.index(), 
		func(i: int) -> void :
			Lang.choose(Lang.CODES[i])
			_refresh()))
	if Ads.available():
		var privacy =  _action("广告隐私选项", "打开", Ads.show_privacy)
		_list.add_child(privacy)
		_refreshers.append( func() -> void : privacy.visible = Ads.privacy_required())
	_list.add_child(_action("隐私政策", "打开", func() -> void : OS.shell_open(PRIVACY_URL)))

	_group("视角")
	_fov_value = UIStyle.label("", 17, UIStyle.TEXT)
	_list.add_child(_slider("视野 (FOV)", 
		GameSettings.FOV_MIN, GameSettings.FOV_MAX, 1.0, 
		func() -> float: return GameSettings.fov, 
		func(v: float) -> void : GameSettings.fov = v, 
		Callable(), _fov_value))

	_list.add_child(_slider("鼠标灵敏度", 
		GameSettings.SENSITIVITY_MIN, GameSettings.SENSITIVITY_MAX, 0.05, 
		func() -> float: return GameSettings.sensitivity, 
		func(v: float) -> void : GameSettings.sensitivity = v, 
		func(v: float) -> String: return "%.2f×" % v))

	_list.add_child(_choice("第一人称布娃娃", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.fp_ragdoll else 0, 
		func(i: int) -> void : GameSettings.fp_ragdoll = i == 1))

	_group("界面")
	_list.add_child(_choice("准星样式", 
		["各向张开", "对称十字", "跟随弹着"], 
		func() -> int: return GameSettings.crosshair, 
		func(i: int) -> void : GameSettings.crosshair = i))

	_list.add_child(_choice("霰弹枪准星", 
		WeaponHUD.ShotgunCross.NAMES, 
		func() -> int: return GameSettings.shotgun_cross, 
		func(i: int) -> void : GameSettings.shotgun_cross = i))

	_list.add_child(_gate(_choice("按键提示", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.key_hints else 0, 
		func(i: int) -> void : GameSettings.key_hints = i == 1), 
		func() -> bool: return not TouchInput.wanted()))

	_list.add_child(_choice("人偶视图", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.body_hud else 0, 
		func(i: int) -> void : GameSettings.body_hud = i == 1))
	_list.add_child(_choice("人偶衣服与肤色", Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.body_look else 0, 
		func(i: int) -> void : GameSettings.body_look = i == 1))

	_group("触屏")
	_list.add_child(_choice("触屏操作", 
		["自动", "开启", "关闭"], 
		func() -> int: return GameSettings.touch_mode, 
		func(i: int) -> void : GameSettings.touch_mode = i))

	_list.add_child(_needs(_touch_layout_row(), _touch_on))

	_list.add_child(_needs(_slider("触屏灵敏度", 
		GameSettings.TOUCH_SENSITIVITY_MIN, GameSettings.TOUCH_SENSITIVITY_MAX, 0.05, 
		func() -> float: return GameSettings.touch_sensitivity, 
		func(v: float) -> void : GameSettings.touch_sensitivity = v, 
		func(v: float) -> String: return "%.2f×" % v), _touch_on))

	_list.add_child(_needs(_choice("陀螺仪", 
		["关闭", "开镜时", "始终"], 
		func() -> int: return GameSettings.gyro, 
		func(i: int) -> void : GameSettings.gyro = i), _touch_on))

	_list.add_child(_needs(_slider("陀螺仪灵敏度", 
		GameSettings.GYRO_SENSITIVITY_MIN, GameSettings.GYRO_SENSITIVITY_MAX, 0.05, 
		func() -> float: return GameSettings.gyro_sensitivity, 
		func(v: float) -> void : GameSettings.gyro_sensitivity = v, 
		func(v: float) -> String: return "%.2f×" % v), _gyro_on))

	_list.add_child(_needs(_choice("陀螺仪方向", 
		["不反转", "上下反转", "左右反转", "全部反转"], 
		func() -> int: return GameSettings.gyro_invert, 
		func(i: int) -> void : GameSettings.gyro_invert = i), _gyro_on))

	_group("Bodycam")
	_list.add_child(_choice("默认机位", 
		Bodycam.MOUNT_NAMES, 
		func() -> int: return GameSettings.bodycam_mount, 
		func(i: int) -> void : GameSettings.bodycam_mount = i))
	_list.add_child(_slider("视野", 
		GameSettings.BODYCAM_FOV_MIN, GameSettings.BODYCAM_FOV_MAX, 1.0, 
		func() -> float: return GameSettings.bodycam_fov, 
		func(v: float) -> void : GameSettings.bodycam_fov = v, 
		func(v: float) -> String: return "%+d°" % roundi(v)))
	for pair in [["鱼眼强度", "warp"], ["色差", "aberration"], ["暗角", "vignette"], ["噪点", "grain"]]:
		_list.add_child(_bodycam_slider(str(pair[0]), str(pair[1])))
	_list.add_child(_choice("时间戳", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.bodycam_stamp else 0, 
		func(i: int) -> void : GameSettings.bodycam_stamp = i == 1))
	for pair in [["晃动强度", "shake"], ["视角跟随滞后", "lag"], ["开枪震动", "recoil"]]:
		_list.add_child(_bodycam_slider(str(pair[0]), str(pair[1])))


func _bodycam_slider(title: String, key: String) -> Control:
	return _slider(title, 0.0, GameSettings.BODYCAM_K_MAX, 0.05, 
		func() -> float: return GameSettings.bodycam(key), 
		func(v: float) -> void : GameSettings.set_bodycam(key, v), 
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0))


func _build_keys() -> void :
	var first =  true
	for g in Keys.GROUPS:
		_group(str(g[1]), first)
		first = false
		for a in Keys.ACTIONS:
			if a[1] == g[0]:
				_list.add_child(_bind_row(str(a[0]), str(a[2])))
	_refresh_keys()


func _bind_row(id: String, title: String) -> Control:
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var buttons: Array[Button] = []
	for slot in Keys.SLOTS:
		var b =  _row_button("", BIND_WIDTH)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.pressed.connect(_capture.bind(id, slot))
		b.gui_input.connect( func(e: InputEvent) -> void :
			var mb =  e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and _cap_id == "":
				Keys.assign(id, slot, 0)
				_refresh_keys()
				b.accept_event())
		row.add_child(b)
		buttons.append(b)
	_key_buttons.append([id, buttons])
	return _row(title, row, null)


func _refresh_keys() -> void :
	for entry in _key_buttons:
		var id: String = entry[0]
		var list =  Keys.codes(id)
		var buttons: Array = entry[1]
		for slot in buttons.size():
			var b =  buttons[slot] as Button
			if id == _cap_id and slot == _cap_slot:
				b.theme_type_variation = "InkRowButton"
				b.text = Lang.t("按下按键…")
				b.add_theme_color_override("font_color", Color.WHITE)
				b.add_theme_stylebox_override("normal", UIStyle.theme().get_stylebox("pressed", "InkRowButton"))
				continue
			b.remove_theme_color_override("font_color")
			b.remove_theme_stylebox_override("normal")
			b.theme_type_variation = "InkRowButton" if slot < list.size() else "InkRowGhost"
			b.text = Keys.name_of(int(list[slot])) if slot < list.size() else "—"


func _capture(id: String, slot: int) -> void :
	_cap_id = id
	_cap_slot = mini(slot, Keys.codes(id).size())
	_refresh_keys()


func _end_capture() -> void :
	_cap_id = ""
	_refresh_keys()


func _input(event: InputEvent) -> void :
	if _pad_id != "" and visible and event.device != Gamepad.DEVICE and not (event is PadEvent) and event.is_pressed()\
	and (event is InputEventKey or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		_pad_cancel()
		return
	if _cap_id == "" or not visible or event is InputEventMouseMotion:
		return
	var k =  event as InputEventKey
	var mb =  event as InputEventMouseButton
	if k == null and mb == null:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if k != null and k.keycode == KEY_ESCAPE:
		_end_capture()
		return
	var code =  Keys.code_of(event)
	if code != 0:
		Keys.assign(_cap_id, _cap_slot, code)
	_end_capture()


func _build_pad() -> void :
	_group("通用", true)
	_list.add_child(_choice("启用手柄", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.pad_on else 0, 
		func(i: int) -> void : GameSettings.pad_on = i == 1))
	_list.add_child(_needs(_choice("按键图标", 
		Gamepad.GLYPH_NAMES, 
		func() -> int: return GameSettings.pad_glyphs, 
		func(i: int) -> void :
			GameSettings.pad_glyphs = i
			_refresh_pad()), _pad_on))
	_list.add_child(_needs(_slider("震动强度", 
		0.0, 1.0, 0.05, 
		func() -> float: return GameSettings.pad_vibration, 
		func(v: float) -> void :
			GameSettings.pad_vibration = v
			Gamepad.rumble(0.5, 0.5, 0.15), 
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0)), _pad_on))

	_group("视角", false, _pad_on)
	_list.add_child(_slider("视角灵敏度", 
		GameSettings.PAD_SENSITIVITY_MIN, GameSettings.PAD_SENSITIVITY_MAX, 0.05, 
		func() -> float: return GameSettings.pad_sensitivity, 
		func(v: float) -> void : GameSettings.pad_sensitivity = v, 
		func(v: float) -> String: return "%.2f×" % v))
	_list.add_child(_slider("瞄准灵敏度", 
		GameSettings.PAD_ADS_MIN, GameSettings.PAD_ADS_MAX, 0.05, 
		func() -> float: return GameSettings.pad_ads, 
		func(v: float) -> void : GameSettings.pad_ads = v, 
		func(v: float) -> String: return "%.2f×" % v))
	_list.add_child(_choice("上下反转", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.pad_invert else 0, 
		func(i: int) -> void : GameSettings.pad_invert = i == 1))
	_list.add_child(_choice("辅助瞄准", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.pad_assist else 0, 
		func(i: int) -> void : GameSettings.pad_assist = i == 1))
	_list.add_child(_slider("左摇杆死区", 
		GameSettings.PAD_DEAD_MIN, GameSettings.PAD_DEAD_MAX, 0.01, 
		func() -> float: return GameSettings.pad_dead_left, 
		func(v: float) -> void : GameSettings.pad_dead_left = v, 
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0)))
	_list.add_child(_slider("右摇杆死区", 
		GameSettings.PAD_DEAD_MIN, GameSettings.PAD_DEAD_MAX, 0.01, 
		func() -> float: return GameSettings.pad_dead_right, 
		func(v: float) -> void : GameSettings.pad_dead_right = v, 
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0)))

	_group("操作", false, _pad_on)
	_list.add_child(_choice("蹲下方式", 
		["切换", "按住"], 
		func() -> int: return GameSettings.pad_crouch, 
		func(i: int) -> void : GameSettings.pad_crouch = i))
	_list.add_child(_choice("冲刺方式", 
		["切换", "按住"], 
		func() -> int: return GameSettings.pad_sprint, 
		func(i: int) -> void : GameSettings.pad_sprint = i))

	for g in Keys.GROUPS:
		_group(str(g[1]), false, _pad_on)
		for a in Gamepad.ACTIONS:
			if a[1] == g[0]:
				_list.add_child(_pad_row(str(a[0]), str(a[2])))
	_refresh_pad()


func _pad_row(id: String, title: String) -> Control:
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var buttons: Array[Button] = []
	for slot in Gamepad.SLOTS:
		var b =  _row_button("", BIND_WIDTH)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.pressed.connect(_pad_capture.bind(id, slot))
		b.gui_input.connect( func(e: InputEvent) -> void :
			var mb =  e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and _pad_id == "":
				Gamepad.assign(id, slot, 0)
				_refresh_pad()
				b.accept_event())
		row.add_child(b)
		buttons.append(b)
	_pad_buttons.append([id, buttons])
	return _row(title, row, null)


func _refresh_pad() -> void :
	for entry in _pad_buttons:
		var id: String = entry[0]
		var list =  Gamepad.codes(id)
		var buttons: Array = entry[1]
		for slot in buttons.size():
			var b =  buttons[slot] as Button
			if id == _pad_id and slot == _pad_slot:
				b.theme_type_variation = "InkRowButton"
				b.text = Lang.t("按下按键…")
				b.add_theme_color_override("font_color", Color.WHITE)
				b.add_theme_stylebox_override("normal", UIStyle.theme().get_stylebox("pressed", "InkRowButton"))
				continue
			b.remove_theme_color_override("font_color")
			b.remove_theme_stylebox_override("normal")
			b.theme_type_variation = "InkRowButton" if slot < list.size() else "InkRowGhost"
			b.text = Gamepad.name_of(int(list[slot])) if slot < list.size() else "—"


func _pad_capture(id: String, slot: int) -> void :
	_pad_id = id
	_pad_slot = mini(slot, Gamepad.codes(id).size())
	_refresh_pad()
	Gamepad.capture(_pad_done)


func _pad_done(code: int) -> void :
	if _pad_id != "" and code != 0:
		Gamepad.assign(_pad_id, _pad_slot, code)
	_pad_id = ""
	_refresh_pad()


func _pad_cancel() -> void :
	Gamepad.capture_end()
	_pad_id = ""
	_refresh_pad()


static func _pad_on() -> bool:
	return GameSettings.pad_on


func _build_fun() -> void :
	_list.add_child(_choice("Hide Death UI", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.ragdoll_death else 0, 
		func(i: int) -> void : GameSettings.ragdoll_death = i == 1))
	_list.add_child(_lock(_choice("Slow Motion", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.slow_motion else 0, 
		func(i: int) -> void : GameSettings.slow_motion = i == 1), _online))
	_list.add_child(_lock(_choice("Possess NPC", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.possess else 0, 
		func(i: int) -> void : GameSettings.possess = i == 1), _online))


func _build_online() -> void :
	_group("显示", true)
	_list.add_child(_choice("延迟显示", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.show_ping else 0, 
		func(i: int) -> void : GameSettings.show_ping = i == 1))

	_group("语言过滤器")
	_list.add_child(_choice("启用语言过滤器", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.chat_filter else 0, 
		func(i: int) -> void : GameSettings.chat_filter = i == 1))
	_list.add_child(_needs(_choice("屏蔽方式", 
		["部分屏蔽", "完整屏蔽"], 
		func() -> int: return GameSettings.chat_filter_mode, 
		func(i: int) -> void : GameSettings.chat_filter_mode = i), _filter_on))
	_list.add_child(_needs(_choice("屏蔽其他", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.chat_filter_other else 0, 
		func(i: int) -> void : GameSettings.chat_filter_other = i == 1), _filter_on))


static func _filter_on() -> bool:
	return GameSettings.chat_filter


func _build_graphics() -> void :
	_group("总体", true)
	_list.add_child(_preset("画质", 
		Graphics.PRESET_NAMES, 
		Graphics.preset_of, 
		Graphics.set_preset))
	_list.add_child(_bench_row())

	_group("显示")
	if OS.has_feature("pc"):
		_list.add_child(_choice("全屏", 
			Graphics.OFF_ON, 
			func() -> int: return 1 if GameSettings.fullscreen else 0, 
			func(i: int) -> void : GameSettings.fullscreen = i == 1))
	_list.add_child(_choice("渲染", 
		RENDERERS, 
		func() -> int: return 1 if CompatGuard.gl_chosen() or (CompatGuard.running_gl and not CompatGuard.vk_next) else 0, 
		func(i: int) -> void : CompatGuard.choose_renderer(i == 1, get_tree())))

	_list.add_child(_choice("垂直同步", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.vsync else 0, 
		func(i: int) -> void : GameSettings.vsync = i == 1))

	_list.add_child(_choice("帧率上限", 
		Graphics.FPS_NAMES, 
		func() -> int: return maxi(0, Graphics.FPS_VALUES.find(GameSettings.max_fps)), 
		func(i: int) -> void : GameSettings.max_fps = Graphics.FPS_VALUES[i]))

	_group("光照")
	_list.add_child(_lock(_choice("环境光遮蔽 (SSAO)", 
		Graphics.LEVELS, 
		func() -> int: return GameSettings.ao, 
		func(i: int) -> void : GameSettings.ao = i), _no_screen_space))

	_list.add_child(_needs(_lock(_choice("屏幕空间间接光 (SSIL)", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.ssil else 0, 
		func(i: int) -> void : GameSettings.ssil = i == 1), _no_screen_space), 
		func() -> bool: return GameSettings.ao > 0))

	_list.add_child(_lock(_choice("全局光照（开发中）", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.sdfgi else 0, 
		func(i: int) -> void :
			if i == 1 and not GameSettings.sdfgi:
				_ask_sdfgi()
			else:
				GameSettings.sdfgi = i == 1), _no_screen_space))

	_list.add_child(_choice("阴影质量", 
		Graphics.SHADOW_NAMES, 
		func() -> int: return GameSettings.shadows, 
		func(i: int) -> void : GameSettings.shadows = i))

	_group("图像")
	_list.add_child(_choice("抗锯齿", 
		Graphics.AA_NAMES, 
		func() -> int: return GameSettings.aa, 
		func(i: int) -> void : GameSettings.aa = i))

	_list.add_child(_slider("渲染分辨率", 
		GameSettings.RENDER_SCALE_MIN, GameSettings.RENDER_SCALE_MAX, 0.05, 
		func() -> float: return GameSettings.render_scale, 
		func(v: float) -> void : GameSettings.render_scale = v, 
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0)))

	_list.add_child(_choice("泛光 (Glow)", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.glow else 0, 
		func(i: int) -> void : GameSettings.glow = i == 1))

	_group("植被")
	_list.add_child(_choice("草丛", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.grass_on else 0, 
		func(i: int) -> void : GameSettings.grass_on = i == 1))
	_list.add_child(_needs(_choice("草地密度", 
		GrassField.DENSITY_NAMES, 
		func() -> int: return GameSettings.grass_density, 
		func(i: int) -> void : GameSettings.grass_density = i), _grass_on))
	_list.add_child(_needs(_choice("草地距离", 
		GrassField.RANGE_NAMES, 
		func() -> int: return GameSettings.grass_range, 
		func(i: int) -> void : GameSettings.grass_range = i), _grass_on))
	_list.add_child(_needs(_choice("草叶精度", 
		GrassField.DETAIL_NAMES, 
		func() -> int: return GameSettings.grass_detail, 
		func(i: int) -> void : GameSettings.grass_detail = i), _grass_on))
	_list.add_child(_needs(_choice("草地互动", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.grass_bend else 0, 
		func(i: int) -> void : GameSettings.grass_bend = i == 1), _grass_on))
	_list.add_child(_choice("树木细节", 
		TreeField.DETAIL_NAMES, 
		func() -> int: return GameSettings.tree_detail, 
		func(i: int) -> void : GameSettings.tree_detail = i))
	_list.add_child(_choice("树木距离", 
		TreeField.RANGE_NAMES, 
		func() -> int: return GameSettings.tree_range, 
		func(i: int) -> void : GameSettings.tree_range = i))
	_list.add_child(_lock(_choice("树木阴影", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.tree_shadows else 0, 
		func(i: int) -> void : GameSettings.tree_shadows = i == 1), _shadows_off))
	_list.add_child(_choice("树叶摆动", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.tree_wind else 0, 
		func(i: int) -> void : GameSettings.tree_wind = i == 1))

	_group("天空")
	_list.add_child(_choice("云层质量", 
		SkyRig.QUALITY_NAMES, 
		func() -> int: return GameSettings.clouds_quality, 
		func(i: int) -> void : GameSettings.clouds_quality = i))
	_list.add_child(_choice("体积云", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.clouds_volumetric else 0, 
		func(i: int) -> void : GameSettings.clouds_volumetric = i == 1))
	_list.add_child(_choice("天空视差 (Beta)", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.sky_parallax else 0, 
		func(i: int) -> void : GameSettings.sky_parallax = i == 1))

	_group("水")
	_list.add_child(_choice("水面质量", 
		WaterBody.QUALITY_NAMES, 
		func() -> int: return GameSettings.water_quality, 
		func(i: int) -> void : GameSettings.water_quality = i))
	_list.add_child(_choice("水中血液", 
		WaterBlood.LEVEL_NAMES, 
		func() -> int: return GameSettings.water_blood, 
		func(i: int) -> void : GameSettings.water_blood = i))


func _build_physics() -> void :
	var hz_names: Array = []
	for n in GameSettings.PHYSICS_HZ_NAMES:
		hz_names.append(n + " Hz")
	_group("模拟", true)
	_list.add_child(_lock(_choice("物理帧率", 
		hz_names, 
		func() -> int: return maxi(0, GameSettings.PHYSICS_HZ_VALUES.find(GameSettings.physics_hz)), 
		func(i: int) -> void : GameSettings.physics_hz = GameSettings.PHYSICS_HZ_VALUES[i]), _online))

	_list.add_child(_choice("每帧最大步数", 
		GameSettings.PHYSICS_BUDGET_NAMES, 
		func() -> int: return maxi(0, 
			GameSettings.PHYSICS_BUDGET_VALUES.find(GameSettings.physics_budget)), 
		func(i: int) -> void :
			GameSettings.physics_budget = GameSettings.PHYSICS_BUDGET_VALUES[i]))

	_group("碰撞")
	_list.add_child(_choice("高速碰撞检测", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.physics_ccd else 0, 
		func(i: int) -> void : GameSettings.physics_ccd = i == 1))

	_group("人偶")
	_list.add_child(_choice("站姿物理", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.stance_physics else 0, 
		func(i: int) -> void : GameSettings.stance_physics = i == 1))
	_list.add_child(_lock(_choice("夸张踉跄", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.dramatic_ragdoll else 0, 
		func(i: int) -> void : GameSettings.dramatic_ragdoll = i == 1), Net.is_client))
	_list.add_child(_choice("人偶优化", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.doll_optimize else 0, 
		func(i: int) -> void : GameSettings.doll_optimize = i == 1))
	_list.add_child(_needs(_choice("全精度人偶数", 
		GameSettings.DETAILED_DOLLS_NAMES, 
		func() -> int: return maxi(0, GameSettings.DETAILED_DOLLS_VALUES.find(GameSettings.detailed_dolls)), 
		func(i: int) -> void : GameSettings.detailed_dolls = GameSettings.DETAILED_DOLLS_VALUES[i]), 
		_optimize_on))
	_list.add_child(_needs(_choice("物理模拟人偶数", 
		GameSettings.LIVE_DOLLS_NAMES, 
		func() -> int: return maxi(0, GameSettings.LIVE_DOLLS_VALUES.find(GameSettings.live_dolls)), 
		func(i: int) -> void : GameSettings.live_dolls = GameSettings.LIVE_DOLLS_VALUES[i]), 
		_optimize_on))
	_list.add_child(_needs(_choice("远处 NPC 精度降低", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.npc_far_lod else 0, 
		func(i: int) -> void : GameSettings.npc_far_lod = i == 1), _optimize_on))
	_list.add_child(_needs(_choice("近处 NPC 动作降频", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.npc_step_pose else 0, 
		func(i: int) -> void : GameSettings.npc_step_pose = i == 1), _optimize_on))


func _build_audio() -> void :
	_group("音量", true)
	_list.add_child(_volume_slider("总音量", 
		func() -> float: return GameSettings.volume, 
		func(v: float) -> void : GameSettings.volume = v))
	_list.add_child(_volume_slider("枪械", 
		func() -> float: return GameSettings.volume_weapons, 
		func(v: float) -> void : GameSettings.volume_weapons = v))
	_list.add_child(_volume_slider("爆炸", 
		func() -> float: return GameSettings.volume_explosions, 
		func(v: float) -> void : GameSettings.volume_explosions = v))
	_list.add_child(_volume_slider("脚步与碰撞", 
		func() -> float: return GameSettings.volume_world, 
		func(v: float) -> void : GameSettings.volume_world = v))
	_list.add_child(_volume_slider("环境音", 
		func() -> float: return GameSettings.volume_ambience, 
		func(v: float) -> void : GameSettings.volume_ambience = v))
	_list.add_child(_volume_slider("界面", 
		func() -> float: return GameSettings.volume_ui, 
		func(v: float) -> void : GameSettings.volume_ui = v))

	_group("语音")
	_list.add_child(_choice("NPC 语音", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.npc_voice else 0, 
		func(i: int) -> void : GameSettings.npc_voice = i == 1))
	_list.add_child(_needs(_volume_slider("语音音量", 
		func() -> float: return GameSettings.volume_voice, 
		func(v: float) -> void : GameSettings.volume_voice = v), 
		func() -> bool: return GameSettings.npc_voice))


func _volume_slider(title: String, getter: Callable, setter: Callable) -> Control:
	return _slider(title, 0.0, 1.0, 0.01, getter, setter, 
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0))


func _build_screen_fx() -> void :
	_group("画面", true)
	_list.add_child(_fx_choice("伤情反馈", "injury"))
	for pair in [["受击闪烁", "flash"], ["头部冲击", "concussion"], ["眩晕摇晃", "dizziness"], 
			["眼部受伤", "eyes"], ["心跳脉动", "heartbeat"], ["昏迷黑幕", "knockout"], 
			["濒死渐暗", "death"], ["缺氧视野", "hypoxia"], ["脑损伤残影", "echo"]]:
		var row =  _fx_choice(str(pair[0]), str(pair[1]))
		if pair[1] == "death":
			_lock(row, _death_ui_hidden)
		_list.add_child(_needs(row, _fx_master_on))
	_list.add_child(_needs(_slider("效果强度", 
		GameSettings.FX_STRENGTH_MIN, GameSettings.FX_STRENGTH_MAX, 0.05, 
		func() -> float: return GameSettings.fx_strength, 
		func(v: float) -> void : GameSettings.fx_strength = v, 
		func(v: float) -> String: return "%d%%" % roundi(v * 100.0)), _fx_master_on))
	_group("声音")
	_list.add_child(_lock(_fx_choice("心跳声", "heartbeat_audio"), _death_ui_hidden))
	_list.add_child(_lock(_fx_choice("听觉受损", "hearing"), _death_ui_hidden))
	_list.add_child(_lock(_fx_choice("爆炸耳鸣", "tinnitus"), _death_ui_hidden))
	_group("操作")
	_list.add_child(_fx_choice("眩晕影响瞄准", "aim_sway"))
	_group("水")
	_list.add_child(_fx_choice("水下效果", "water_view"))
	_list.add_child(_fx_choice("出水水流", "water_runoff"))


func _fx_choice(title: String, key: String) -> Control:
	return _choice(title, Graphics.OFF_ON, 
		func() -> int: return 1 if bool(GameSettings.fx.get(key, true)) else 0, 
		func(i: int) -> void : GameSettings.set_fx(key, i == 1))


static func _fx_master_on() -> bool:
	return bool(GameSettings.fx.get("injury", true))


func _build_blood() -> void :
	_group("总体", true)
	_list.add_child(_choice("血腥程度", 
		["高血腥", "低血腥"], 
		func() -> int: return 1 if GameSettings.low_gore else 0, 
		func(i: int) -> void : GameSettings.low_gore = i == 1))
	_list.add_child(_choice("血液", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.blood_on else 0, 
		func(i: int) -> void : GameSettings.blood_on = i == 1))
	_list.add_child(_gate(_choice("弹孔与缺块", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.gore_on else 0, 
		func(i: int) -> void : GameSettings.gore_on = i == 1), _high_gore))
	_list.add_child(_lock(_choice("断肢", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.dismember else 0, 
		func(i: int) -> void : GameSettings.dismember = i == 1), _online))
	_list.add_child(_choice("尊重逝者", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.respect_dead else 0, 
		func(i: int) -> void :
			GameSettings.respect_dead = i == 1
			FaceMosaic.apply(get_tree())))

	_group("血液", false, _blood_on)
	_list.add_child(_preset("血液质量", 
		BloodFX.PRESET_NAMES, 
		BloodFX.preset_of, 
		BloodFX.set_preset))
	_list.add_child(_choice("低精度模式", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.blood_lowres else 0, 
		func(i: int) -> void : GameSettings.blood_lowres = i == 1))

	_list.add_child(_choice("血液类型", 
		BloodFX.TYPE_NAMES, 
		func() -> int: return GameSettings.blood_type, 
		func(i: int) -> void : GameSettings.blood_type = i))

	_list.add_child(_slider("血液大小", 
		GameSettings.BLOOD_SIZE_MIN, GameSettings.BLOOD_SIZE_MAX, 0.1, 
		func() -> float: return GameSettings.blood_size, 
		func(v: float) -> void : GameSettings.blood_size = v, 
		func(v: float) -> String: return "%.1f×" % v))

	_list.add_child(_gate(_choice("流淌方式", 
		BloodFX.FLOW_NAMES, 
		func() -> int: return GameSettings.blood_trail, 
		func(i: int) -> void : GameSettings.blood_trail = i), _high_gore))

	_list.add_child(_gate(_choice("血雾", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.blood_mist else 0, 
		func(i: int) -> void : GameSettings.blood_mist = i == 1), _high_gore))

	_list.add_child(_gate(_choice("血团", 
		["新版", "旧版"], 
		func() -> int: return 0 if GameSettings.blood_blob else 1, 
		func(i: int) -> void : GameSettings.blood_blob = i == 0), 
		func() -> bool: return not GameSettings.blood_lowres))

	_list.add_child(_choice("血液细节", 
		BloodFX.LEVEL_NAMES, 
		func() -> int: return GameSettings.blood_quality, 
		func(i: int) -> void : GameSettings.blood_quality = i))

	_list.add_child(_needs(_choice("血膜面积上限", 
		BloodFX.FILM_CAP_NAMES, 
		func() -> int: return GameSettings.blood_film, 
		func(i: int) -> void : GameSettings.blood_film = i), 
		func() -> bool: return GameSettings.blood_type != BloodFX.TYPE_DECALS))

	_group("流动模拟", false, _blood_on)
	_list.add_child(_choice("动态精度", 
		BloodFX.LEVEL_NAMES, 
		func() -> int: return GameSettings.blood_precision, 
		func(i: int) -> void : GameSettings.blood_precision = i))

	var hz_names: Array = []
	for hz in BloodFX.HZ_VALUES:
		hz_names.append("%d Hz" % hz)
	_list.add_child(_choice("动态计算频率", 
		hz_names, 
		func() -> int: return maxi(0, BloodFX.HZ_VALUES.find(GameSettings.blood_hz)), 
		func(i: int) -> void : GameSettings.blood_hz = BloodFX.HZ_VALUES[i]))

	_group("伤口", false, _gore_shown)
	_list.add_child(_choice("血腥模式", 
		["缺块", "弹孔"], 
		func() -> int: return mini(GameSettings.gore_mode, 1), 
		func(i: int) -> void : GameSettings.gore_mode = i))

	_list.add_child(_needs(_choice("缺块精度", 
		DollVoxels.LEVEL_NAMES, 
		func() -> int: return GameSettings.gore_voxel, 
		func(i: int) -> void : GameSettings.gore_voxel = i), _gore_voxel_on))

	_list.add_child(_needs(_choice("缺块平滑", 
		DollVoxels.SMOOTH_NAMES, 
		func() -> int: return GameSettings.gore_smooth, 
		func(i: int) -> void : GameSettings.gore_smooth = i), _gore_voxel_on))

	_list.add_child(_needs(_slider("身上的弹孔", 
		GameSettings.HOLE_SIZE_MIN, GameSettings.HOLE_SIZE_MAX, 0.1, 
		func() -> float: return GameSettings.hole_size, 
		func(v: float) -> void : GameSettings.hole_size = v, 
		func(v: float) -> String: return "%.1f×" % v), 
		func() -> bool: return GameSettings.gore_mode == 1))

	_list.add_child(_choice("子弹穿透", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.gore_through else 0, 
		func(i: int) -> void : GameSettings.gore_through = i == 1))

	_group("弹孔")
	_list.add_child(_slider("墙上的弹孔", 
		GameSettings.MARK_SIZE_MIN, GameSettings.MARK_SIZE_MAX, 0.1, 
		func() -> float: return GameSettings.mark_size, 
		func(v: float) -> void : GameSettings.mark_size = v, 
		func(v: float) -> String: return "%.1f×" % v))

	_list.add_child(_choice("墙上的弹孔数量", 
		WeaponFX.DECAL_COUNT_NAMES, 
		func() -> int: return GameSettings.mark_count, 
		func(i: int) -> void : GameSettings.mark_count = i))


func _build_drops() -> void :
	_group("总体", true)
	_list.add_child(_choice("他人的掉落物", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.drop_others else 0, 
		func(i: int) -> void : GameSettings.drop_others = i == 1))
	_list.add_child(_choice("显示距离", 
		GameSettings.DROP_RANGE_NAMES, 
		func() -> int: return maxi(0, GameSettings.DROP_RANGE_VALUES.find(GameSettings.drop_range)), 
		func(i: int) -> void : GameSettings.drop_range = GameSettings.DROP_RANGE_VALUES[i]))
	_list.add_child(_choice("掉落物阴影", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.drop_shadows else 0, 
		func(i: int) -> void : GameSettings.drop_shadows = i == 1))
	_list.add_child(_action("清除掉落物", "清除", func() -> void : GroundDrops.clear()))
	for pair in [["弹壳", "casing"], ["弹匣与快速装弹器", "mag"], ["手雷拉环与握片", "grenade"], ["医疗包装", "med"], 
			["可破坏物碎块", "debris"]]:
		_drop_rows(str(pair[0]), str(pair[1]))


func _drop_rows(title: String, key: String) -> void :
	_group(title)
	var shown =  func() -> bool: return GameSettings.drop_on_for(key)
	_list.add_child(_choice("显示", 
		Graphics.OFF_ON, 
		func() -> int: return 1 if GameSettings.drop_on_for(key) else 0, 
		func(i: int) -> void : GameSettings.drop_on[key] = i == 1))
	var counts: Array = GameSettings.DROP_COUNT_VALUES[key]
	var names: Array = []
	for n in counts:
		names.append("无限" if int(n) == 0 else str(n))
	_list.add_child(_needs(_choice("数量上限", 
		names, 
		func() -> int: return maxi(0, counts.find(GameSettings.drop_count_for(key))), 
		func(i: int) -> void : GameSettings.drop_count[key] = int(counts[i])), shown))
	_list.add_child(_needs(_choice("存在时间", 
		GameSettings.DROP_LIFE_NAMES, 
		func() -> int: return maxi(0, GameSettings.DROP_LIFE_VALUES.find(GameSettings.drop_life_for(key))), 
		func(i: int) -> void : GameSettings.drop_life[key] = int(GameSettings.DROP_LIFE_VALUES[i])), shown))


func open() -> void :
	super.open()
	_scroll_top.call_deferred()


func _scroll_top() -> void :
	if _tab < _lists.size():
		_lists[_tab].scroll_vertical = 0


func _opening() -> void :
	_refresh_controls()
	_refresh()
	_apply_gates()
	var cut =  fps_mode or Match.fps_room()
	for i in _tabs.size():
		_tabs[i].visible = not (cut and FPS_HIDDEN.has(_tab_names[i]))
	if not _tabs[_tab].visible:
		_tab = 0
		_tabs[0].button_pressed = true
	_show_tab(_tab)
	_fit_tabs()


func _closing() -> void :
	if _cap_id != "":
		_end_capture()
	if _pad_id != "":
		_pad_cancel()
	GameSettings.save()


func _initial_focus() -> Control:
	var row =  _first_row(_tab)
	return _first_focusable(row) if row != null else back_button


func _reset() -> void :
	if _tab == _key_tab:
		_cap_id = ""
		Keys.reset()
		_refresh_keys()
		return
	if _tab == _pad_tab:
		_pad_cancel()
		Gamepad.reset()
		_refresh_pad()
	var r =  _resets[_tab]
	if r.is_valid():
		r.call()
	_refresh_controls()
	_refresh()
	_applied()


func _refresh_controls() -> void :
	for r in _refreshers:
		r.call()


func _applied() -> void :
	Graphics.apply(get_tree())
	Audio.apply()
	GameSettings.apply_physics()
	GroundDrops.apply()
	for p in _presets:
		p.call()
	_apply_gates()
	_fit_tabs()


func _refresh() -> void :
	_fit_tabs()
	for entry in _option_rows:
		var buttons: Array[Button] = entry[0]
		_fit_options(buttons, float(entry[1]))
	if _fov_value == null:
		return
	var size =  get_viewport().get_visible_rect().size
	var aspect =  size.x / maxf(size.y, 1.0)
	_fov_value.text = Lang.t("%d°  (水平 %d°)") % [roundi(GameSettings.fov), 
		roundi(GameSettings.horizontal_fov(GameSettings.fov, aspect))]


func _add_tab(title: String, lists: VBoxContainer, build: Callable, reset: Callable) -> void :
	var i =  _tabs.size()
	_resets.append(reset)
	var tab =  slant("Tab%d" % i, title, str(TAB_ICONS.get(title, "info.svg")), Vector2(150.0, TAB_H))
	tab.toggle_mode = true
	tab.button_group = _tab_group
	tab.toggled.connect( func(on: bool) -> void :
		if on:
			_show_tab(i))
	header_extra.add_child(tab)
	_tabs.append(tab)
	_tab_names.append(title)

	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lists.add_child(scroll)
	_lists.append(scroll)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_group_gate = Callable()
	build.call()
	_group_gate = Callable()


func _show_tab(i: int) -> void :
	_tab = i
	for j in _lists.size():
		_lists[j].visible = j == i
	var row =  _first_row(i)
	if row != null:
		_light(row)


func _first_row(tab: int) -> PanelContainer:
	for c in _lists[tab].get_child(0).get_children():
		if c.has_meta("title") and (c as Control).visible:
			return c
	return null


func _first_focusable(node: Node) -> Control:
	var on =  _pressed_option(node)
	return on if on != null else _any_focusable(node)


func _pressed_option(node: Node) -> Control:
	var b =  node as BaseButton
	if b != null and b.toggle_mode and b.button_pressed and b.focus_mode != Control.FOCUS_NONE:
		return b
	for child in node.get_children():
		var f =  _pressed_option(child)
		if f != null:
			return f
	return null


func _any_focusable(node: Node) -> Control:
	var c =  node as Control
	if c != null and c.focus_mode != Control.FOCUS_NONE:
		return c
	for child in node.get_children():
		var f =  _any_focusable(child)
		if f != null:
			return f
	return null


func _light(row: PanelContainer) -> void :
	if row == _active_row:
		return
	if _active_row != null:
		_active_row.theme_type_variation = "SettingsLine"
	_active_row = row
	row.theme_type_variation = "InkLineActive"


func _watch(node: Node, row: PanelContainer) -> void :
	var c =  node as Control
	if c != null:
		c.mouse_entered.connect(_light.bind(row))
		if c.focus_mode != Control.FOCUS_NONE:
			c.focus_entered.connect(_light.bind(row))
	for child in node.get_children():
		_watch(child, row)


func _needs(row: Control, cond: Callable) -> Control:
	var m =  MarginContainer.new()
	m.add_theme_constant_override("margin_left", INDENT)
	var label: Label = row.get_meta("label") if row.has_meta("label") else null
	if label != null:
		label.custom_minimum_size.x = LABEL_WIDTH - INDENT
	m.add_child(row)
	_gates.append({"node": m, "cond": cond})
	if _group_gate.is_valid():
		_gates.append({"node": m, "cond": _group_gate})
	return m


func _lock(row: Control, cond: Callable) -> Control:
	_locks.append({"node": row, "cond": cond})
	return row


func _set_locked(node: Node, locked: bool) -> void :
	if node.has_meta("title"):
		(node as Control).modulate.a = 0.4 if locked else 1.0
	var b =  node as BaseButton
	if b != null:
		b.disabled = locked
		if b.theme_type_variation == "InkOption":
			if locked and b.button_pressed:
				b.add_theme_stylebox_override("disabled", UIStyle.theme().get_stylebox("pressed", "InkOption"))
				b.add_theme_color_override("font_disabled_color", Color.WHITE)
			else:
				b.remove_theme_stylebox_override("disabled")
				b.remove_theme_color_override("font_disabled_color")
	var sl =  node as Slider
	if sl != null:
		sl.editable = not locked
	for child in node.get_children():
		_set_locked(child, locked)


static func _online() -> bool:
	return Net.active()


func _ask_sdfgi() -> void :
	var d =  UIDialog.new("全局光照（开发中）", 620.0)
	d.text("该功能仍在开发中，部分场景可能出现光照异常，并会增加显卡开销。", 18, UIStyle.TEXT_DIM)
	d.add_button("开启", func() -> void :
		GameSettings.sdfgi = true
		d.dismiss()
		_applied()
		_refresh_controls(), true)
	d.add_button("取消", func() -> void :
		d.dismiss()
		_refresh_controls())
	add_child(d)


static func _no_screen_space() -> bool:
	return RenderingServer.get_current_rendering_method() != "forward_plus"


static func _death_ui_hidden() -> bool:
	return GameSettings.ragdoll_death


static func _optimize_on() -> bool:
	return GameSettings.doll_optimize


static func _blood_on() -> bool:
	return GameSettings.blood_on


static func _gore_shown() -> bool:
	return GameSettings.gore_on and not GameSettings.low_gore


static func _grass_on() -> bool:
	return GameSettings.grass_on


static func _shadows_off() -> bool:
	return GameSettings.shadows == 0


static func _touch_on() -> bool:
	return TouchInput.wanted()


static func _gyro_on() -> bool:
	return TouchInput.wanted() and GameSettings.gyro != GameSettings.GYRO_OFF


static func _gore_voxel_on() -> bool:
	return GameSettings.gore_mode == 0


static func _high_gore() -> bool:
	return not GameSettings.low_gore


func _gate(row: Control, cond: Callable) -> Control:
	_gates.append({"node": row, "cond": cond})
	return row


func _apply_gates() -> void :
	var shown =  {}
	for g in _gates:
		var node: Control = g.node
		if not is_instance_valid(node):
			continue
		shown[node] = bool(shown.get(node, true)) and bool((g.cond as Callable).call())
	for node: Control in shown:
		node.visible = bool(shown[node])
	for l in _locks:
		var node: Control = l.node
		if is_instance_valid(node):
			_set_locked(node, bool((l.cond as Callable).call()))


func _group(title: String, first: bool = false, cond: Callable = Callable()) -> void :
	var m =  MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_top", 0 if first else GROUP_GAP)
	m.add_theme_constant_override("margin_bottom", 6)
	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(UIStyle.label(title, 15, UIStyle.TEXT_DIM, 700))
	var rule =  UIStyle.rule()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(rule)
	m.add_child(head)
	_list.add_child(m)
	_group_gate = cond
	if cond.is_valid():
		_gates.append({"node": m, "cond": cond})


func _slider(title: String, lo: float, hi: float, step: float, 
		getter: Callable, setter: Callable, format: Callable = Callable(), 
		value_label: Label = null) -> Control:
	var label =  value_label if value_label != null else UIStyle.label("", 17, UIStyle.TEXT)
	var s =  HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = getter.call()
	s.custom_minimum_size = Vector2(SLIDER_WIDTH, 24)
	s.theme_type_variation = "InkSlider"
	var show_value =  func() -> void :
		if format.is_valid():
			label.text = str(format.call(getter.call()))
	s.value_changed.connect( func(v: float) -> void :
		setter.call(v)
		show_value.call()
		_refresh()
		_applied())
	_refreshers.append( func() -> void :
		s.set_value_no_signal(getter.call())
		show_value.call())
	show_value.call()
	return _row(title, s, label)


func _choice(title: String, options: Array, getter: Callable, setter: Callable) -> Control:
	var buttons: Array[Button] = []
	var row =  _options(options, buttons, CONTROL_WIDTH)
	for i in buttons.size():
		buttons[i].button_pressed = i == int(getter.call())
		buttons[i].toggled.connect( func(on: bool) -> void :
			_mark(buttons)
			if not on:
				return
			setter.call(i)
			_applied())
	_refreshers.append( func() -> void :
		var at =  int(getter.call())
		for i in buttons.size():
			buttons[i].set_pressed_no_signal(i == at)
		_mark(buttons))
	_mark(buttons)
	return _row(title, row, null)


func _options(names: Array, buttons: Array[Button], room: float) -> Control:
	var group =  ButtonGroup.new()
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", OPTION_GAP)
	for i in names.size():
		var b =  Button.new()
		b.text = str(names[i])
		b.theme_type_variation = "InkOption"
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.focus_mode = Control.FOCUS_ALL
		row.add_child(b)
		buttons.append(b)
	_option_rows.append([buttons, room])
	_fit_options(buttons, room)
	return row


func _mark(buttons: Array[Button]) -> void :
	for b in buttons:
		if b.button_pressed:
			b.add_theme_font_override("font", UIStyle.font(700))
		else:
			b.remove_theme_font_override("font")


func _fit_options(buttons: Array[Button], room: float) -> void :
	var font =  UIStyle.font(700)
	var count =  buttons.size()
	var gaps =  float(OPTION_GAP) * (count - 1)
	for size: int in [17, 16, 15, 14]:
		var widths: Array[float] = []
		for b in buttons:
			widths.append(ceilf(font.get_string_size(Lang.t(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + OPTION_PAD)
		for floor_w: float in OPTION_FLOORS:
			var total =  gaps
			for w in widths:
				total += maxf(w, floor_w)
			if total > room and (floor_w > 0.0 or size != 14):
				continue
			for i in count:
				buttons[i].add_theme_font_size_override("font_size", size)
				buttons[i].custom_minimum_size = Vector2(maxf(widths[i], floor_w), _control_height())
			return


func _preset(title: String, names: Array, getter: Callable, setter: Callable) -> Control:
	var buttons: Array[Button] = []
	var row =  _options(names, buttons, CONTROL_WIDTH - PRESET_NOTE)
	var custom =  Button.new()
	custom.text = "自定义"
	custom.theme_type_variation = "InkOption"
	custom.disabled = true
	custom.focus_mode = Control.FOCUS_NONE
	custom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom.add_theme_stylebox_override("disabled", UIStyle.theme().get_stylebox("pressed", "InkOption"))
	custom.add_theme_color_override("font_disabled_color", Color.WHITE)
	custom.add_theme_font_override("font", UIStyle.font(700))
	custom.custom_minimum_size = Vector2(0, _control_height())
	row.add_child(custom)
	for i in buttons.size():
		buttons[i].toggled.connect( func(on: bool) -> void :
			_mark(buttons)
			if not on:
				return
			setter.call(i)
			_refresh_controls()
			_applied())
	var show =  func() -> void :
		var at =  int(getter.call())
		for i in buttons.size():
			buttons[i].set_pressed_no_signal(i == at)
		_mark(buttons)
		custom.visible = at < 0
	_refreshers.append(show)
	_presets.append(show)
	show.call()
	return _row(title, row, null)


func _fit_tabs() -> void :
	if _tabs.is_empty() or title_label == null:
		return
	var room =  get_viewport().get_visible_rect().size.x - 2.0 * UIStyle.MARGIN_X - title_label.get_combined_minimum_size().x - 56.0
	var font =  UIStyle.display()
	var shown: Array[int] = []
	for i in _tabs.size():
		if _tabs[i].visible:
			shown.append(i)
	if shown.is_empty():
		return
	room -= float(TAB_GAP) * (shown.size() - 1)
	var h =  TAB_H
	var texts: Array[float] = []
	var over =  0.0
	var sum =  0.0
	for scale: float in [1.0, 0.9, 0.8]:
		h = roundf(TAB_H * scale)
		over = h * (SlantButton.TEXT_LEFT + SlantButton.TEXT_RIGHT) + 12.0
		texts.clear()
		sum = 0.0
		for i in shown:
			var text =  Lang.t(_tab_names[i]).to_upper()
			var latin =  true
			for c in text.length():
				if text.unicode_at(c) > 767:
					latin = false
					break
			var px =  int(h * (SlantButton.TEXT_LATIN if latin else SlantButton.TEXT_CJK))
			texts.append(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
			sum += texts[-1]
		if sum + over * shown.size() <= room:
			break
	var k =  clampf((room - over * shown.size()) / maxf(sum, 1.0), 0.3, 1.0)
	for j in shown.size():
		_tabs[shown[j]].custom_minimum_size = Vector2(floorf(texts[j] * k + over), h)


func _touch_layout_row() -> Control:
	var box =  HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	if in_game:
		var edit =  _row_button("调整", 130.0)
		edit.pressed.connect( func() -> void : layout_wanted.emit())
		box.add_child(edit)
	var reset =  _row_button("恢复默认", 130.0)
	reset.pressed.connect( func() -> void :
		GameSettings.touch_layout.clear()
		GameSettings.touch_sizes.clear()
		_applied())
	box.add_child(reset)
	return _row("按键位置", box, null)


func _row_button(text: String, width: float) -> Button:
	var b =  Button.new()
	b.text = text
	b.theme_type_variation = "InkRowButton"
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(width, _control_height())
	return b


func _control_height() -> float:
	return float(TOUCH_CONTROL_HEIGHT) if tall else 0.0


func _action(title: String, label: String, action: Callable) -> Control:
	var b =  _row_button(label, ACTION_WIDTH)
	b.pressed.connect( func() -> void :
		action.call()
		_applied())
	return _row(title, b, null)


func _bench_row() -> Control:
	var value =  UIStyle.label("", 16, UIStyle.TEXT_DIM)
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var b =  _row_button("开始检测", ACTION_WIDTH)
	var show =  func() -> void :
		var r =  DeviceBench.load_result()
		value.text = Lang.t(DeviceBench.TIER_NAMES[clampi(int(r.tier), 0, 3)]) if r.has("tier") else ""
	b.pressed.connect( func() -> void : _open_bench(b))
	_refreshers.append(show)
	show.call()
	return _row("性能检测", b, value)


func _open_bench(from: Button) -> void :
	if UIDialog.open > 0:
		return
	var d =  UIDialog.new("设备性能检测", 760.0)
	var view =  BenchView.new(700.0)
	d.content.add_child(view)
	var apply =  d.add_button("应用推荐设置", func() -> void :
		if view.result.is_empty():
			return
		DeviceBench.apply(view.result, get_tree())
		_refresh_controls()
		_applied()
		d.dismiss(), true)
	apply.disabled = true
	d.add_button("保持当前设置", func() -> void :
		view.cancel()
		d.dismiss())
	view.finished.connect( func(_r: Dictionary) -> void :
		apply.disabled = false
		apply.grab_focus()
		_refresh_controls())
	d.closed.connect( func() -> void :
		_refresh_controls()
		if is_instance_valid(from):
			from.grab_focus())
	add_child(d)
	view.run.call_deferred()


func _row(title: String, control: Control, value: Label) -> Control:
	var row =  PanelContainer.new()
	row.theme_type_variation = "SettingsLine"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.custom_minimum_size = Vector2(0, TOUCH_ROW_HEIGHT if tall else ROW_HEIGHT)
	row.set_meta("title", title)
	if _group_gate.is_valid():
		_gates.append({"node": row, "cond": _group_gate})

	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 24)
	row.add_child(line)
	var name_label =  UIStyle.label(title, 19, UIStyle.ROW_TEXT)
	name_label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(name_label)
	row.set_meta("label", name_label)

	var cell =  HBoxContainer.new()
	cell.add_theme_constant_override("separation", 16)
	cell.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(cell)
	control.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_child(control)
	if value != null:
		value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(value)

	_watch(row, row)
	return row
