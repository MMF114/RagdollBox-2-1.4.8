class_name ToolPanel
extends Control

signal tool(id: StringName, on: bool)
signal closed

const ICON_DIR =  "res://resources/ui/buttons/"
const FROZEN_TOOLS: Array[StringName] = [&"freecam", &"real_fp", &"debug_hud", &"see_through"]



const TOOLS =  [
	[&"doll", "spawn", "放置人偶", false], 
	[&"spawn_menu", "items", "生成", false], 
	[&"body", "person", "身体检查器", false], 
	[&"knock_out", "freeze", "昏迷", false], 
	[&"clear_blood", "delete", "清除血迹", false], 
	[&"respawn", "home", "回到出生点", false], 
	[&"freecam", "fly", "自由视角", true], 
	[&"real_fp", "eye", "固定眼位", true], 
	[&"debug_hud", "stats", "调试信息", true], 
	[&"see_through", "bones", "内脏骨骼", true], 
	[&"room", "room", "房间", false], 
]

var main: Node
var tools: Dictionary = {}
var _grid: GridContainer


func _ready() -> void :
	name = "ToolPanel"
	theme = UIStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


	var shade =  Button.new()
	shade.flat = true
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.modulate = Color(1, 1, 1, 0)
	shade.focus_mode = Control.FOCUS_NONE
	shade.pressed.connect(close)
	add_child(shade)

	var box =  PanelContainer.new()
	var bg =  StyleBoxFlat.new()
	bg.bg_color = UIStyle.PANEL
	bg.set_corner_radius_all(10)
	bg.set_content_margin_all(22)
	box.add_theme_stylebox_override("panel", bg)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(box)

	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	box.add_child(col)
	col.add_child(UIStyle.label("工具", 30, Color.WHITE, 700))

	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	col.add_child(_grid)

	for row in TOOLS:
		var id: StringName = row[0]
		if id == &"room" and not Net.active():
			continue
		var b =  Button.new()
		b.text = row[2]
		b.toggle_mode = row[3]
		b.custom_minimum_size = Vector2(128, 118)
		b.add_theme_font_size_override("font_size", 17)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.expand_icon = true
		if row[1] != "":
			var path =  ICON_DIR + str(row[1]) + ".png"
			if ResourceLoader.exists(path):
				b.icon = load(path) as Texture2D
		var flat =  StyleBoxFlat.new()
		flat.bg_color = Color(1, 1, 1, 0.06)
		flat.set_corner_radius_all(8)


		flat.set_content_margin_all(10)
		var lit =  StyleBoxFlat.new()
		lit.bg_color = Color(1, 1, 1, 0.16)
		lit.set_corner_radius_all(8)
		lit.set_content_margin_all(10)
		b.add_theme_stylebox_override("normal", flat)
		b.add_theme_stylebox_override("hover", lit)
		b.add_theme_stylebox_override("pressed", lit)
		b.add_theme_stylebox_override("focus", flat)
		b.pressed.connect(_on_tool.bind(id, b))
		_grid.add_child(b)
		tools[id] = b

	var close_b =  UIStyle.menu_button("关闭", "QuietButton")
	close_b.pressed.connect(close)
	col.add_child(close_b)


func is_open() -> bool:
	return visible


func open(states: Dictionary = {}) -> void :
	var frozen: bool = main != null and main.is_frozen()
	var possessed =  Possession.live()
	for id in tools:
		var b: Button = tools[id]
		b.disabled = (frozen and not FROZEN_TOOLS.has(id)) or (possessed and id == &"freecam")
		b.visible = not match_hides(id)
		if b.toggle_mode and states.has(id):
			b.set_pressed_no_signal(bool(states[id]))
	visible = true


func close() -> void :
	if not visible:
		return
	visible = false
	closed.emit()


static func match_hides(id: StringName) -> bool:
	return Match.active() and (TouchControls.MATCH_HIDE.has(id) or (Match.fps() and TouchControls.FPS_HIDE.has(id)))


func _on_tool(id: StringName, b: Button) -> void :
	tool.emit(id, b.button_pressed if b.toggle_mode else true)
	if not b.toggle_mode:
		close()


func _input(event: InputEvent) -> void :
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventMouseButton):
		return
	var k =  event as InputEventKey
	if (k != null and k.keycode == KEY_ESCAPE) or Keys.matches(event, "tools"):
		close()
		get_viewport().set_input_as_handled()
	elif k != null:
		get_viewport().set_input_as_handled()
