




















class_name WeaponScope
extends Node3D

const SHADER =  preload("res://resources/fx/shaders/scope_lens.gdshader")



const BUILTIN_OPTICS =  {
	"SVD": {

		"magnification": 4.0, 
		"ocular": Vector3(-0.0162, 0.063, 0.3768), 
		"ocular_radius": 0.0165, 
		"objective": Vector3(-0.0162, 0.063, 0.0737), 
		"reticle": "res://resources/weapons/SVD/pso1_reticle.png", 

		"reticle_mrad": 52.36, 
	}, 
	"AUG": {
		"magnification": 1.5, 
		"ocular": Vector3(0.0, 0.0697, 0.0355), 
		"ocular_radius": 0.0089, 
		"objective": Vector3(0.0, 0.0697, -0.16), 
		"reticle": "res://resources/weapons/AUG/aug_reticle.png", 
		"reticle_mrad": 8.0, 
		"lens_lift": 0.0112, 
	}, 
	"AWM": {
		"magnification": 4.0, 
		"zoom": [4.0, 8.0, 12.0], 
		"ocular": Vector3(0.0, 0.074, 0.4441), 
		"ocular_radius": 0.0165, 
		"objective": Vector3(0.0, 0.074, -0.006), 
		"reticle": "res://resources/weapons/AWM/awm_reticle.png", 
		"reticle_mrad": 40.0, 
		"lens_lift": 0.0012, 
	}, 
	"Crossbow": {
		"magnification": 4.0, 
		"ocular": Vector3(0.0, 0.05145, 0.114), 
		"ocular_radius": 0.0168, 
		"objective": Vector3(0.0, 0.05145, -0.088), 
		"reticle": "res://resources/weapons/Crossbow/crossbow_reticle.png", 
		"reticle_mrad": 48.0, 
		"lens_lift": 0.0012, 
	}, 
	"M32A1": {
		"magnification": 1.0, 
		"ocular": Vector3(0.0, 0.130275, 0.0), 
		"ocular_radius": 0.0202, 
		"objective": Vector3(0.0, 0.130275, -0.132), 
		"reticle": "res://resources/weapons/M32A1/m2a1_reticle.png", 
		"reticle_mrad": 160.0, 
		"lens_lift": 0.001, 
		"resolution": 640, 
		"field_fill": 1.7, 
		"reticle_color": Color(1.0, 0.09, 0.05), 
		"reticle_energy": 1.6, 
		"tint": Color(0.97, 1.0, 0.98), 
		"distortion": 0.0, 
		"aberration": 0.0, 
		"vignette": 0.0, 
		"clear_radius": 2.6, 
		"shadow_shift": 0.1, 
		"eye_lock": 0.0, 
	}, 
}
const SHADER_KEYS =  ["reticle_color", "reticle_energy", "tint", "distortion", "aberration", "vignette", 
	"clear_radius", "shadow_shift", "field_fill", "eye_lock"]
static var OPTICS: Dictionary = BUILTIN_OPTICS.duplicate(true)

const RESOLUTION =  1024
const RES_STEP =  32
const RES_MIN =  128



const FP_LAYER =  2




const FIELD_FILL =  1.04


const FIELD_MARGIN =  1.03
const TUNED_MARGIN =  1.12






const NEAR =  0.04




const BLOCK_NEAR =  0.015
const BLOCK_FAR =  0.055

const PROBE =  0.09




const LENS_LIFT =  0.0071

var magnification =  4.0


var exclude: Array[RID] = []

var _o: Dictionary
var _sight: Transform3D
var _viewport: SubViewport
var _camera: Camera3D
var _lens: MeshInstance3D
var _mat: ShaderMaterial
var _active =  false
var _field_tan =  0.0
var _enabled =  true
var _margin =  FIELD_MARGIN
var _res_cap =  RESOLUTION
var _fit =  0


static func has_optic(weapon_id: String) -> bool:
	return OPTICS.has(weapon_id)




func setup(weapon_id: String, weapon: Node3D, sight: Transform3D, eye_relief: float) -> void :
	setup_with(OPTICS[weapon_id], weapon, sight, eye_relief)


func set_magnification(m: float) -> void :
	magnification = maxf(m, 1.0)
	var camera_tan =  _field_tan / magnification * _margin
	_camera.fov = rad_to_deg(2.0 * atan(camera_tan))
	_mat.set_shader_parameter("magnification", magnification)
	_mat.set_shader_parameter("camera_tan", camera_tan)


func setup_with(optic: Dictionary, weapon: Node3D, sight: Transform3D, eye_relief: float, carrier: Node3D = null) -> void :
	_o = optic
	_sight = Transform3D(sight.basis.orthonormalized(), sight.origin)
	magnification = float(_o.magnification)
	name = "Scope"

	_viewport = SubViewport.new()
	_viewport.name = "ScopeView"
	_res_cap = int(_o.get("resolution", RESOLUTION))
	_viewport.size = Vector2i(_res_cap, _res_cap)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)



	var ocular: Vector3 = _o.ocular
	var relief =  eye_relief + (_sight.basis.inverse() * (_sight.origin - ocular)).z
	var lift =  float(_o.get("lens_lift", LENS_LIFT))
	var lens_tan =  float(_o.ocular_radius) / (relief - lift)
	var field_tan =  lens_tan * float(_o.get("field_fill", FIELD_FILL))
	_field_tan = field_tan
	_margin = _field_margin()
	var camera_tan =  field_tan / magnification * _margin

	_camera = Camera3D.new()
	_camera.name = "ScopeCamera"
	_camera.near = NEAR



	_camera.set_cull_mask_value(FP_LAYER, false)
	_camera.fov = rad_to_deg(2.0 * atan(camera_tan))
	_viewport.add_child(_camera)
	_camera.current = true

	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("magnification", magnification)
	_mat.set_shader_parameter("camera_tan", camera_tan)
	_mat.set_shader_parameter("field_tan", field_tan)
	_mat.set_shader_parameter("reticle_tan", tan(float(_o.reticle_mrad) * 0.001))
	_mat.set_shader_parameter("design_relief", relief)
	_mat.set_shader_parameter("lens_tan", lens_tan)
	_mat.set_shader_parameter("lens_radius", float(_o.ocular_radius))
	_mat.set_shader_parameter("reticle", _reticle_texture(str(_o.reticle)))
	_mat.set_shader_parameter("image_k", 0.0)
	for k: String in SHADER_KEYS:
		if _o.has(k) and k != "field_fill":
			var val: Variant = _o[k]
			_mat.set_shader_parameter(k, Vector3(val.r, val.g, val.b) if k == "tint" and val is Color else val)

	_lens = MeshInstance3D.new()
	_lens.name = "ScopeLens"
	_lens.mesh = _disc(float(_o.ocular_radius), 48)
	_lens.material_override = _mat
	_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder: Node3D = carrier if carrier != null else weapon
	var rest =  Transform3D.IDENTITY
	var n: Node3D = holder
	while n != null and n != weapon:
		rest = n.transform * rest
		n = n.get_parent() as Node3D
	_lens.transform = rest.affine_inverse() * Transform3D(_sight.basis, ocular + _sight.basis.z * lift)
	holder.add_child(_lens)
	hide_from_optics(weapon)


func _ready() -> void :
	_mat.set_shader_parameter("scope_view", _viewport.get_texture())


	var env =  get_world_3d().environment
	if env != null:
		var own =  env.duplicate() as Environment
		own.glow_enabled = false
		own.sdfgi_enabled = false
		_camera.environment = own





func set_enabled(on: bool) -> void :
	_enabled = on
	if _lens != null:
		_lens.visible = on


func update(aim: float, weapon_global: Transform3D, view: Camera3D, aim_fov =  0.0) -> void :
	var on =  aim > 0.0 and view != null and _enabled
	if on:
		_fit_view(view, aim_fov)
	if on != _active:
		_active = on
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		_mat.set_shader_parameter("image_k", 1.0 if on else 0.0)
	if not on:
		return

	var sight =  weapon_global * _sight
	var sight_basis =  sight.basis.orthonormalized()
	var back =  sight_basis.z


	var up =  view.global_basis.y - back * view.global_basis.y.dot(back)
	if up.length_squared() < 1e-06:
		up = sight_basis.y
	up = up.normalized()
	var scope_basis =  Basis(up.cross(back), up, back)
	_camera.global_transform = Transform3D(scope_basis, weapon_global * (_o.objective as Vector3))

	_mat.set_shader_parameter("blocked", 
		_blocked(weapon_global * (_o.ocular as Vector3), _camera.global_position, - back))
	_mat.set_shader_parameter("axis_origin", weapon_global * (_o.ocular as Vector3))
	_mat.set_shader_parameter("world_to_scope", scope_basis.inverse())
	_mat.set_shader_parameter("world_to_reticle", sight_basis.inverse())


func _field_margin() -> float:
	var d =  float(_o.get("distortion", _shader_default("distortion")))
	var ab =  float(_o.get("aberration", _shader_default("aberration")))
	return maxf(1.0, 1.0 + d) * (1.0 + absf(ab)) * FIELD_MARGIN


static func _shader_default(key: String) -> float:
	var v: Variant = RenderingServer.shader_get_parameter_default(SHADER.get_rid(), key)
	return float(v) if v is float or v is int else 0.0


func _fit_view(view: Camera3D, aim_fov: float) -> void :
	var vp =  view.get_viewport()
	if vp == null:
		return
	var px =  Vector2(vp.get_texture().get_size()) * vp.scaling_3d_scale
	var span =  px.x if view.keep_aspect == Camera3D.KEEP_WIDTH else px.y
	var fov =  view.fov if aim_fov <= 0.0 else minf(view.fov, aim_fov)
	var want =  span * _field_tan * _margin / tan(deg_to_rad(fov) * 0.5)
	var res =  clampi(ceili(want / RES_STEP) * RES_STEP, RES_MIN, _res_cap)
	if res == _fit:
		return
	_fit = res
	_viewport.size = Vector2i(res, res)
	var over =  float(_res_cap) * _margin / (res * TUNED_MARGIN)
	_viewport.texture_mipmap_bias = - clampf(log(over) / log(2.0), 0.0, 1.0)
	_viewport.msaa_3d = Viewport.MSAA_4X if over * over >= 1.5 else Viewport.MSAA_2X






func _blocked(ocular: Vector3, objective: Vector3, axis: Vector3) -> float:
	var q =  PhysicsRayQueryParameters3D.create(ocular, objective + axis * PROBE)
	q.exclude = exclude


	q.hit_from_inside = true
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return 0.0
	return 1.0 - smoothstep(BLOCK_NEAR, BLOCK_FAR, ((hit.position as Vector3) - objective).dot(axis))





static func hide_from_optics(root: Node) -> void :
	_set_layer(root, 1 << (FP_LAYER - 1))


static func show_to_optics(root: Node) -> void :
	_set_layer(root, 1)


static func _set_layer(root: Node, layers: int) -> void :
	var vi =  root as VisualInstance3D
	if vi != null:
		vi.layers = layers
	for c in root.get_children():
		_set_layer(c, layers)


func _reticle_texture(path: String) -> Texture2D:
	var src =  load(path) as Texture2D if path.begins_with("res://") else ModAssets.texture(path, false)
	if src == null:
		push_warning("WeaponScope: no reticle at %s" % path)
		return null


	var img =  src.get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _disc(radius: float, segments: int) -> ArrayMesh:
	var verts =  PackedVector3Array()
	var normals =  PackedVector3Array()
	for i in range(segments):
		var a0 =  TAU * i / segments
		var a1 =  TAU * (i + 1) / segments
		verts.append(Vector3.ZERO)
		verts.append(Vector3(cos(a1), sin(a1), 0.0) * radius)
		verts.append(Vector3(cos(a0), sin(a0), 0.0) * radius)
		for _k in range(3):
			normals.append(Vector3.BACK)
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
