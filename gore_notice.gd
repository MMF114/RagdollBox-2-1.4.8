








class_name GoreNotice
extends CanvasLayer


signal agreed

signal declined

const BODY =  [
	"本作是一款以枪械创伤为核心的暴力沙盒。游戏中会持续出现写实的血腥内容："
	+ "枪击与爆炸造成的创伤、组织缺损与断肢、持续的出血，以及会流淌、积聚、"
	+ "并留在场景里的血迹。", 
	"可在「设置 › 血液」中切换为低血腥，或单独调低、关闭相关内容。", 
	"本作不适合未成年人，也不适合对血腥内容感到不适的人。", 
	"请在确认自己已达到所在地区的法定年龄、并且清楚以上内容之后再继续。", 
]
const WIDTH =  880

var _blocking =  false
var _confirm: Button


func _ready() -> void :

	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS





func open() -> bool:
	if GameSettings.gore_ack:
		queue_free()
		return false
	_blocking = true
	_build_full()
	get_tree().paused = true
	return true



func blocking() -> bool:
	return _blocking


func _build_full() -> void :
	var root =  Control.new()
	root.theme = UIStyle.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)


	var shade =  ColorRect.new()
	shade.color = Color(0.02, 0.023, 0.028, 0.96)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)

	var centre =  CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(centre)

	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.custom_minimum_size = Vector2(WIDTH, 0)
	centre.add_child(col)

	col.add_child(UIStyle.label("内容提示", 40, Color.WHITE, 700))
	col.add_child(UIStyle.rule())
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	col.add_child(gap)

	for line in BODY:
		var text =  UIStyle.label(str(line), 19)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(WIDTH, 0)
		col.add_child(text)

	var foot_gap =  Control.new()
	foot_gap.custom_minimum_size = Vector2(0, 14)
	col.add_child(foot_gap)
	col.add_child(UIStyle.rule())

	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	col.add_child(row)
	_confirm = UIStyle.menu_button("我已阅读，确认并同意", "PrimaryButton")
	_confirm.custom_minimum_size = Vector2(0, 0)
	_confirm.pressed.connect(_on_confirm)
	row.add_child(_confirm)
	var spacer =  Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var back =  UIStyle.menu_button("不同意，返回主菜单", "QuietButton")
	back.custom_minimum_size = Vector2(0, 0)
	back.pressed.connect(_on_decline)
	row.add_child(back)

	_confirm.grab_focus()


func _on_confirm() -> void :
	GameSettings.gore_ack = true
	GameSettings.save()
	_blocking = false
	agreed.emit()
	queue_free()


func _on_decline() -> void :
	_blocking = false
	declined.emit()





func _unhandled_key_input(event: InputEvent) -> void :
	if not _blocking:
		return
	var k =  event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_SPACE:
		_on_confirm()
	get_viewport().set_input_as_handled()




func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _blocking:
		_on_decline()
