class_name FXDecalQuad
extends MeshInstance3D

const LIFT =  0.003

var _dec: Decal
var _mat: BaseMaterial3D


static func attach(dec: Decal) -> FXDecalQuad:
	var q =  FXDecalQuad.new()
	q.name = "CompatQuad"
	q._dec = dec
	var mesh =  QuadMesh.new()
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.size = Vector2(dec.size.x, dec.size.z)
	q.mesh = mesh
	var m: BaseMaterial3D = ORMMaterial3D.new() if dec.texture_orm != null else StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = dec.texture_albedo
	m.albedo_color = dec.modulate
	if dec.texture_normal != null:
		m.normal_enabled = true
		m.normal_texture = dec.texture_normal
	if m is ORMMaterial3D:
		(m as ORMMaterial3D).orm_texture = dec.texture_orm
	else:
		m.roughness = 0.9
	if dec.texture_emission != null:
		m.emission_enabled = true
		m.emission = Color.WHITE
		m.emission_texture = dec.texture_emission
		m.emission_energy_multiplier = dec.emission_energy
	q._mat = m
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	q.position = Vector3(0.0, LIFT, 0.0)
	if dec.distance_fade_enabled:
		q.visibility_range_end = dec.distance_fade_begin + dec.distance_fade_length
	dec.add_child(q)
	q.set_process(m.emission_enabled)
	return q


func _process(_dt: float) -> void :
	if not is_instance_valid(_dec) or _dec.texture_emission == null:
		_mat.emission_enabled = false
		set_process(false)
		return
	_mat.emission_energy_multiplier = _dec.emission_energy
