class_name SecretButton
extends StaticBody3D

signal pressed(by: Player)

const KIND =  "button"
const CAP_RED =  0.15
const TRAVEL =  0.006
const PRESS_IN =  0.07
const PRESS_OUT =  0.25

var _cap: MeshInstance3D
var _busy =  false


func _init() -> void :
	name = "SecretButton"
	set_meta("surface", "metal")
	set_meta("net_skip", true)
	var size: Vector3 = (MapProp.KINDS[KIND] as Dictionary).box
	var cs =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	if Net.dedicated:
		return
	var plate =  MeshInstance3D.new()
	plate.mesh = MapProp._merged(KIND, func(m: Material) -> bool: return not _is_cap(m))
	add_child(plate)
	_cap = MeshInstance3D.new()
	_cap.mesh = MapProp._merged(KIND, _is_cap)
	add_child(_cap)


static func depth() -> float:
	return ((MapProp.KINDS[KIND] as Dictionary).box as Vector3).z


static func _is_cap(m: Material) -> bool:
	var sm =  m as BaseMaterial3D
	return sm != null and sm.albedo_color.r - sm.albedo_color.g > CAP_RED


func set_shown(on: bool) -> void :
	visible = on
	collision_layer = 1 if on else 0


func use(by: Node) -> void :
	var p =  by as Player
	if p != null and is_instance_valid(p) and visible:
		pressed.emit(p)


func push() -> void :
	if _cap == null or _busy:
		return
	_busy = true
	Sfx.play_point(self, global_position, "wpn_crossbow_latch", 0.0, "handling", 0.7)
	var t =  create_tween()
	t.tween_property(_cap, "position:z", - TRAVEL, PRESS_IN)
	t.tween_interval(0.1)
	t.tween_property(_cap, "position:z", 0.0, PRESS_OUT)
	t.tween_callback( func() -> void : _busy = false)
