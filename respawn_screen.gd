class_name RespawnScreen
extends CanvasLayer

const SHADER =  preload("res://resources/fx/shaders/screen_respawn.gdshader")
const GROUP =  &"respawn_screen"
const LIFE =  1.25
const LAYER =  81

var _rect: ColorRect
var _mat: ShaderMaterial
var _t =  0.0


static func play(from: Node) -> void :
	if from == null or not from.is_inside_tree():
		return
	var tree =  from.get_tree()
	var old =  tree.get_first_node_in_group(GROUP) as RespawnScreen
	if old != null:
		old._t = 0.0
		return
	var s =  RespawnScreen.new()
	s.name = "RespawnScreen"
	s.add_to_group(GROUP)
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(s)


func _ready() -> void :
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)
	_apply()


func _process(dt: float) -> void :
	_t += dt
	_apply()
	if _t >= LIFE:
		queue_free()


func _apply() -> void :
	var vp =  get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("t", clampf(_t / LIFE, 0.0, 1.0))
	_mat.set_shader_parameter("aspect", vp.x / maxf(vp.y, 1.0))
