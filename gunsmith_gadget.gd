class_name GunsmithGadget
extends Node3D

const LIGHT_COLOR =  Color(1.0, 0.96, 0.88)
const LIGHT_ENERGY =  5.5
const LIGHT_RANGE =  46.0
const LIGHT_ANGLE =  20.0
const LIGHT_ANGLE_ATT =  0.7
const LIGHT_ATT =  1.2
const FLARE_RADIUS =  0.0105
const LASER_RANGE =  160.0
const LASER_COLOR =  Color(0.14, 1.0, 0.24)
const BEAM_SHADER =  preload("res://resources/fx/shaders/laser_beam.gdshader")
const DOT_SHADER =  preload("res://resources/fx/shaders/laser_dot.gdshader")
const BEAM_WIDTH =  0.003
const BEAM_PER_M =  0.0034
const DOT_CORE =  0.45
const DOT_HALO =  0.3
const DOT_RADIUS =  0.0015
const DOT_SPREAD =  0.00025
const DOT_SEEN_MIN =  0.011
const DOT_STRETCH_MAX =  4.0
const DOT_LIFT =  0.004
const SPILL_ENERGY =  0.5
const SPILL_RANGE =  0.03
const SPILL_RANGE_PER_M =  0.001
const SPILL_RANGE_MAX =  0.08
const DOT_LIFT_PER_M =  0.0015
const CLICK_DB =  -8.0

var on =  false
var has_light =  false
var has_laser =  false
var exclude: Array[RID] = []
var _shown =  true
var _light: SpotLight3D
var _flare: MeshInstance3D
var _beam: MeshInstance3D
var _dot: MeshInstance3D
var _spill: OmniLight3D
var _laser_at =  Transform3D.IDENTITY
var _beam_mat: ShaderMaterial


func setup(light_at: Variant, laser_at: Variant, lumen: float) -> void :
	if light_at is Transform3D:
		has_light = true
		var at: Transform3D = light_at
		_light = SpotLight3D.new()
		_light.name = "Beam"
		_light.light_color = LIGHT_COLOR
		_light.light_energy = LIGHT_ENERGY * lumen
		_light.spot_range = LIGHT_RANGE * sqrt(lumen)
		_light.spot_angle = LIGHT_ANGLE
		_light.spot_angle_attenuation = LIGHT_ANGLE_ATT
		_light.spot_attenuation = LIGHT_ATT
		_light.shadow_enabled = true
		_light.shadow_bias = 0.04
		_light.transform = Transform3D(at.basis, at.origin - at.basis.z * 0.004)
		add_child(_light)
		_flare = MeshInstance3D.new()
		_flare.name = "Flare"
		_flare.mesh = _disc(FLARE_RADIUS, 20)
		var fm =  StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = Color(1.0, 0.98, 0.92)
		fm.emission_enabled = true
		fm.emission = Color(1.0, 0.97, 0.9)
		fm.emission_energy_multiplier = 6.0
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flare.material_override = fm
		_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flare.transform = Transform3D(at.basis, at.origin - at.basis.z * 0.0006)
		add_child(_flare)
	if laser_at is Transform3D:
		has_laser = true
		_laser_at = laser_at
		_beam_mat = ShaderMaterial.new()
		_beam_mat.shader = BEAM_SHADER
		_beam_mat.set_shader_parameter("tint", Vector3(LASER_COLOR.r, LASER_COLOR.g, LASER_COLOR.b))
		_beam = MeshInstance3D.new()
		_beam.name = "LaserBeam"
		_beam.mesh = _beam_mesh()
		_beam.material_override = _beam_mat
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beam.extra_cull_margin = LASER_RANGE
		_beam.top_level = true
		add_child(_beam)
		var dm =  ShaderMaterial.new()
		dm.shader = DOT_SHADER
		dm.set_shader_parameter("tint", Vector3(LASER_COLOR.r, LASER_COLOR.g, LASER_COLOR.b))
		dm.set_shader_parameter("core", DOT_CORE)
		dm.set_shader_parameter("halo", DOT_HALO)
		_dot = MeshInstance3D.new()
		_dot.name = "LaserDot"
		var quad =  QuadMesh.new()
		quad.size = Vector2.ONE
		_dot.mesh = quad
		_dot.material_override = dm
		_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dot.top_level = true
		add_child(_dot)
		if not OS.has_feature("mobile"):
			_spill = OmniLight3D.new()
			_spill.name = "LaserSpill"
			_spill.light_color = LASER_COLOR
			_spill.light_energy = SPILL_ENERGY
			_spill.light_specular = 0.0
			_spill.omni_attenuation = 0.0
			_spill.shadow_enabled = false
			_spill.top_level = true
			add_child(_spill)
	_apply()


func world_layers() -> void :
	if _light != null:
		_light.layers = 1
	if _beam != null:
		_beam.layers = 1
	if _dot != null:
		_dot.layers = 1
	if _spill != null:
		_spill.layers = 1


func set_on(value: bool, click =  true) -> void :
	if on == value:
		return
	on = value
	if click and is_inside_tree():
		Sfx.play_point(self, global_position, HeadLamp.CLICK, CLICK_DB, "handling")
	_apply()


func set_shown(value: bool) -> void :
	if _shown == value:
		return
	_shown = value
	_apply()


func lit() -> bool:
	return on and _shown


func _apply() -> void :
	var live =  on and _shown
	if _light != null:
		_light.visible = live
	if _flare != null:
		_flare.visible = live
	if _beam != null:
		_beam.visible = live
	if _dot != null:
		_dot.visible = live
	if _spill != null:
		_spill.visible = live
	set_process(live and has_laser)


func _process(_dt: float) -> void :
	if _beam == null:
		return
	if not is_visible_in_tree():
		_dot.visible = false
		if _spill != null:
			_spill.visible = false
		return
	var from =  global_transform * _laser_at.origin
	var dir =  - (global_basis.orthonormalized() * _laser_at.basis.orthonormalized()).z
	var q =  PhysicsRayQueryParameters3D.create(from, from + dir * LASER_RANGE)
	q.exclude = exclude
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	var dist =  LASER_RANGE
	var cam =  get_viewport().get_camera_3d()
	if not hit.is_empty():
		var at: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		dist = from.distance_to(at)
		var seen =  cam.global_position.distance_to(at) if cam != null else dist
		var size =  maxf(2.0 * (DOT_RADIUS + dist * DOT_SPREAD) / DOT_CORE, seen * DOT_SEEN_MIN)
		var along_face =  dir - normal * dir.dot(normal)
		if along_face.length_squared() < 1e-08:
			along_face = normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT)
		along_face = along_face.normalized()
		var stretch =  minf(1.0 / maxf(absf(dir.dot(normal)), 0.001), DOT_STRETCH_MAX)
		_dot.visible = true
		_dot.global_transform = Transform3D(
			Basis(along_face * size * stretch, normal.cross(along_face).normalized() * size, normal * size), 
			at + normal * (DOT_LIFT + seen * DOT_LIFT_PER_M))
		if _spill != null:
			_spill.visible = true
			_spill.omni_range = minf(SPILL_RANGE + dist * SPILL_RANGE_PER_M, SPILL_RANGE_MAX)
			_spill.global_position = at + normal * _spill.omni_range * 0.25
	else:
		_dot.visible = false
		if _spill != null:
			_spill.visible = false
	var eye =  cam.global_position if cam != null else from + Vector3.UP
	var along =  clampf((eye - from).dot(dir), 0.0, dist)
	var side =  dir.cross(eye - (from + dir * along))
	if side.length_squared() < 1e-10:
		side = dir.cross(Vector3.UP)
	side = side.normalized()
	_beam.global_transform = Transform3D(Basis(side, dir.cross(side).normalized(), dir * dist), from)
	_beam_mat.set_shader_parameter("span", dist)
	_beam_mat.set_shader_parameter("width_near", maxf(BEAM_WIDTH, eye.distance_to(from) * BEAM_PER_M))
	_beam_mat.set_shader_parameter("width_far", maxf(BEAM_WIDTH, eye.distance_to(from + dir * dist) * BEAM_PER_M))


static func _beam_mesh() -> ArrayMesh:
	var h =  0.5
	var verts =  PackedVector3Array([Vector3( - h, 0, 0), Vector3(h, 0, 0), Vector3(h, 0, 1), Vector3( - h, 0, 0), Vector3(h, 0, 1), 
		Vector3( - h, 0, 1)])
	var uvs =  PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _disc(radius: float, segments: int) -> ArrayMesh:
	var verts =  PackedVector3Array()
	for i in range(segments):
		var a0 =  TAU * i / segments
		var a1 =  TAU * (i + 1) / segments
		verts.append(Vector3.ZERO)
		verts.append(Vector3(cos(a1), sin(a1), 0.0) * radius)
		verts.append(Vector3(cos(a0), sin(a0), 0.0) * radius)
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
