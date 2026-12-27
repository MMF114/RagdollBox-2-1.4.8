class_name FaceMosaic
extends MeshInstance3D

const GROUP =  &"face_mosaic"
const SHADER =  preload("res://resources/fx/shaders/face_mosaic.gdshader")
const CENTER =  Vector3(0.0, -0.02, 0.14)
const SIZE =  0.24

static var _mesh: QuadMesh
static var _mat: ShaderMaterial

var skin_color =  Color(0.85, 0.67, 0.55)
var hair_color =  Color(0.1, 0.08, 0.07)


static func attach(avatar: PlayerAvatar) -> void :
	if avatar == null or avatar.face == null:
		return
	var head =  avatar.face.get_parent() as Node3D
	if head == null or head.has_node("FaceMosaic"):
		return
	var m =  FaceMosaic.new()
	m.name = "FaceMosaic"
	var a =  avatar.appearance
	if a.has("skin_color"):
		m.skin_color = a["skin_color"]
	if a.has("hair_color"):
		m.hair_color = a["hair_color"]
	head.add_child(m)


static func apply(tree: SceneTree) -> void :
	if tree != null:
		tree.call_group(GROUP, &"refresh")


func _ready() -> void :
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2(SIZE, SIZE)
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter(&"size", SIZE)
		_mat.render_priority = 1
	mesh = _mesh
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		var own =  _mat.duplicate() as ShaderMaterial
		var s =  skin_color.srgb_to_linear()
		var h =  hair_color.srgb_to_linear()
		own.set_shader_parameter(&"skin", Vector3(s.r, s.g, s.b))
		own.set_shader_parameter(&"hair", Vector3(h.r, h.g, h.b))
		own.set_shader_parameter(&"seed", float(get_instance_id() % 997))
		material_override = own
	else:
		material_override = _mat
	position = CENTER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	extra_cull_margin = 0.4
	add_to_group(GROUP)
	refresh()


func refresh() -> void :
	visible = GameSettings.respect_dead
