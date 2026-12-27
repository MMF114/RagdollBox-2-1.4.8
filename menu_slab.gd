@tool
class_name MenuSlab
extends Control

const BACK =  900.0
const TOP =  434.0
const SLOPE =  0.16
const NAV_TOP =  228.0
const NAV_PITCH =  100.0
const NAV_SIZE =  Vector2(340.0, 78.0)
const NAV_POKE =  57.0
const NAV_LIMIT =  760.0

@export var top_width =  TOP:
	set(v):
		top_width = v
		queue_redraw()
@export var slope =  SLOPE:
	set(v):
		slope = v
		queue_redraw()
@export var stripe =  93.0:
	set(v):
		stripe = v
		queue_redraw()
@export var stripe_show =  1.0:
	set(v):
		stripe_show = v
		queue_redraw()
@export var panel_color =  Color.BLACK:
	set(v):
		panel_color = v
		queue_redraw()
@export var stripe_color =  Color8(172, 172, 172):
	set(v):
		stripe_color = v
		queue_redraw()


static func nav_rect(i: int, pitch: float = NAV_PITCH, size: Vector2 = NAV_SIZE) -> Rect2:
	var top =  NAV_TOP + pitch * i
	var right =  TOP - SLOPE * (top + size.y * 0.5) + NAV_POKE
	return Rect2(Vector2(right - size.x, top), size)


static func stack(nav: Control, limit: float = NAV_LIMIT) -> void :
	var list: Array[Control] = []
	for c in nav.get_children():
		if c is BaseButton and (c as Control).visible:
			list.append(c as Control)
	if list.is_empty():
		return
	var h =  list[0].custom_minimum_size.y if list[0].custom_minimum_size.y > 0.0 else NAV_SIZE.y
	var pitch =  clampf((limit - NAV_TOP) / list.size(), h + 6.0, NAV_PITCH)
	for i in list.size():
		var r =  nav_rect(i, pitch, Vector2(NAV_SIZE.x, h))
		list[i].offset_left = r.position.x
		list[i].offset_top = r.position.y
		list[i].offset_right = r.end.x
		list[i].offset_bottom = r.end.y


func edge_x(y: float) -> float:
	return top_width - slope * y


func _draw() -> void :
	var h =  size.y
	var x0 =  top_width
	var x1 =  edge_x(h)
	var s =  stripe * stripe_show
	if s > 0.5:
		SlantButton.fill(self, PackedVector2Array([Vector2(x0 - 2.0, 0.0), Vector2(x0 + s, 0.0), 
			Vector2(x1 + s, h), Vector2(x1 - 2.0, h)]), stripe_color)
	SlantButton.fill(self, PackedVector2Array([Vector2( - BACK, 0.0), Vector2(x0, 0.0), Vector2(x1, h), 
		Vector2( - BACK, h)]), panel_color)
