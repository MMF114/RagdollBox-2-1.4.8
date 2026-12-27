class_name TouchScroll
extends Node

const DEADZONE =  16


static func install(tree: SceneTree) -> void :
	if not DisplayServer.is_touchscreen_available() or tree.root.has_node("TouchScroll"):
		return
	var n =  TouchScroll.new()
	n.name = "TouchScroll"
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(n)


func _input(event: InputEvent) -> void :
	var mb =  event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	prepare(get_viewport().gui_get_hovered_control())


static func prepare(from: Control) -> ScrollContainer:
	var chain: Array[Control] = []
	var outer: ScrollContainer = null
	var outer_at =  -1
	var c =  from
	while c != null and _passive(c):
		chain.append(c)
		if c is ScrollContainer:
			outer = c as ScrollContainer
			outer_at = chain.size() - 1
		if c.top_level:
			break
		c = c.get_parent_control()
	if outer == null:
		return null
	for i in outer_at:
		var n =  chain[i]
		if n is ScrollContainer:
			(n as ScrollContainer).scroll_deadzone = DEADZONE
		if n.mouse_filter == Control.MOUSE_FILTER_STOP:
			n.mouse_filter = Control.MOUSE_FILTER_PASS
		var b =  n as BaseButton
		if b != null and b.action_mode == BaseButton.ACTION_MODE_BUTTON_PRESS:
			b.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	outer.scroll_deadzone = DEADZONE
	outer.mouse_filter = Control.MOUSE_FILTER_STOP
	return outer


static func _passive(c: Control) -> bool:
	if c is BaseButton:
		return true
	if c.get_script() != null:
		return false
	return c is Container or c is Panel or c is Label or c is TextureRect or c is ColorRect\
	or c is NinePatchRect or c.get_class() == "Control"
