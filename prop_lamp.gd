class_name PropLamp
extends MapProp

const KIND =  "lamp"
const ROLES =  {"material_0": "shade", "material_1": "bulb"}
const LIGHT =  Color(1.0, 0.8, 0.56)
const ENERGY =  1.8
const RANGE =  7.5
const ATTENUATION =  1.3
const SHADE_GLOW =  0.75
const BULB_GLOW =  5.0
const CLICK =  "ui_toggle"
const CLICK_DB =  -4.0

static var _mats =  {}

var on =  true
var _shade: MeshInstance3D
var _bulb: MeshInstance3D
var _light: OmniLight3D


func _setup(id: String) -> void :
	super (id)
	var p =  MapProp.split(KIND, ROLES)
	_shade = _layer(p.shade)
	_bulb = _layer(p.bulb)
	_light = OmniLight3D.new()
	_light.light_color = LIGHT
	_light.light_energy = ENERGY
	_light.omni_range = RANGE
	_light.omni_attenuation = ATTENUATION
	_light.shadow_enabled = false
	_light.position = (p.bulb as ArrayMesh).get_aabb().get_center()
	add_child(_light)
	_show()


func _body_mesh() -> ArrayMesh:
	return MapProp.split(KIND, ROLES).body


static func _lit(role: String, mesh: ArrayMesh) -> Material:
	if _mats.has(role):
		return _mats[role]
	var base =  mesh.surface_get_material(0) as StandardMaterial3D if mesh.get_surface_count() > 0 else null
	var m =  base.duplicate() as StandardMaterial3D if base != null else StandardMaterial3D.new()
	m.emission_enabled = true
	if role == "bulb":
		m.emission = Color(1.0, 0.9, 0.74)
		m.emission_energy_multiplier = BULB_GLOW
	else:
		m.emission = m.albedo_color * LIGHT
		m.emission_energy_multiplier = SHADE_GLOW
	_mats[role] = m
	return m


func _show() -> void :
	_paint(_shade, _lit("shade", _shade.mesh as ArrayMesh) if on else null)
	_paint(_bulb, _lit("bulb", _bulb.mesh as ArrayMesh) if on else null)
	_light.visible = on


func use(_by: Node) -> void :
	set_on( not on)
	Sfx.play_point(self, global_position, CLICK, CLICK_DB, "handling")
	NetItems.sound(self, global_position, CLICK, CLICK_DB, "handling")
	NetItems.switched(self, on)


func set_on(v: bool, _animate: bool = true) -> void :
	on = v
	_show()


func net_state() -> int:
	return 1 if on else 0
