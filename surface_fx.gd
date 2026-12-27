







class_name SurfaceFX
extends RefCounted

const DEFAULT =  "concrete"

const PRESETS =  {
	"concrete": {

		"decals": ["hole_concrete_0", "hole_concrete_1", "hole_concrete_2"], 
		"decal_size": Vector2(0.085, 0.12), 
		"decal_hot": false, 
		"glint": 0.55, 
		"light": 0.5, 
		"sparks": Vector2i(2, 5), 
		"spark_speed": Vector2(3.0, 9.0), 
		"spark_life": Vector2(0.08, 0.26), 
		"chips": Vector2i(8, 13), 
		"chip_size": Vector2(0.003, 0.011), 
		"chip_shape": Vector3(1.0, 0.65, 0.9), 
		"chip_color": Color(0.5, 0.49, 0.47), 
		"chip_speed": Vector2(1.5, 5.5), 
		"chip_life": Vector2(0.9, 1.7), 
		"dust_color": Color(0.7, 0.68, 0.64), 
		"jets": 3, 
		"clouds": 3, 
		"dust_size": 1.0, 
		"dust_alpha": 0.75, 
	}, 
	"wood": {

		"decals": ["hole_wood_0", "hole_wood_1"], 
		"decal_size": Vector2(0.065, 0.09), 
		"decal_hot": false, 
		"glint": 0.0, 
		"light": 0.0, 
		"sparks": Vector2i(0, 0), 
		"spark_speed": Vector2(0.0, 0.0), 
		"spark_life": Vector2(0.1, 0.1), 
		"chips": Vector2i(6, 10), 
		"chip_size": Vector2(0.003, 0.007), 
		"chip_shape": Vector3(0.35, 0.3, 3.2), 
		"chip_color": Color(0.66, 0.5, 0.31), 
		"chip_speed": Vector2(1.5, 4.5), 
		"chip_life": Vector2(0.9, 1.6), 
		"dust_color": Color(0.62, 0.5, 0.35), 
		"jets": 2, 
		"clouds": 2, 
		"dust_size": 0.8, 
		"dust_alpha": 0.5, 
	}, 
	"metal": {

		"decals": ["hole_metal_0", "hole_metal_1"], 
		"decal_size": Vector2(0.05, 0.065), 
		"decal_hot": true, 
		"glint": 1.6, 
		"light": 2.4, 
		"sparks": Vector2i(16, 28), 
		"spark_speed": Vector2(4.0, 15.0), 
		"spark_life": Vector2(0.15, 0.55), 
		"chips": Vector2i(1, 3), 
		"chip_size": Vector2(0.002, 0.005), 
		"chip_shape": Vector3(1.0, 0.15, 0.8), 
		"chip_color": Color(0.24, 0.24, 0.26), 
		"chip_speed": Vector2(2.0, 5.0), 
		"chip_life": Vector2(0.6, 1.0), 
		"dust_color": Color(0.52, 0.52, 0.54), 
		"jets": 1, 
		"clouds": 1, 
		"dust_size": 0.6, 
		"dust_alpha": 0.35, 
	}, 
	"glass": {
		"decals": ["hole_glass_0", "hole_glass_1"], 
		"decal_size": Vector2(0.12, 0.18), 
		"decal_hot": false, 
		"glint": 1.1, 
		"light": 0.0, 
		"sparks": Vector2i(0, 0), 
		"spark_speed": Vector2(0.0, 0.0), 
		"spark_life": Vector2(0.1, 0.1), 
		"chips": Vector2i(10, 18), 
		"chip_size": Vector2(0.002, 0.008), 
		"chip_shape": Vector3(1.0, 0.12, 0.8), 
		"chip_color": Color(0.8, 0.87, 0.9), 
		"chip_speed": Vector2(1.5, 5.0), 
		"chip_life": Vector2(0.6, 1.2), 
		"dust_color": Color(0.86, 0.89, 0.9), 
		"jets": 1, 
		"clouds": 1, 
		"dust_size": 0.4, 
		"dust_alpha": 0.22, 
	}, 
	"fabric": {
		"decals": ["hole_fabric_0", "hole_fabric_1"], 
		"decal_size": Vector2(0.03, 0.045), 
		"decal_hot": false, 
		"glint": 0.0, 
		"light": 0.0, 
		"sparks": Vector2i(0, 0), 
		"spark_speed": Vector2(0.0, 0.0), 
		"spark_life": Vector2(0.1, 0.1), 
		"chips": Vector2i(6, 12), 
		"chip_size": Vector2(0.002, 0.006), 
		"chip_shape": Vector3(0.3, 0.3, 2.2), 
		"chip_color": Color(0.86, 0.83, 0.76), 
		"chip_speed": Vector2(0.8, 3.0), 
		"chip_life": Vector2(0.6, 1.2), 
		"dust_color": Color(0.72, 0.7, 0.66), 
		"jets": 1, 
		"clouds": 2, 
		"dust_size": 0.5, 
		"dust_alpha": 0.35, 
	}, 
	"armor_soft": {
		"decals": [], 
		"decal_size": Vector2(0.0, 0.0), 
		"decal_hot": false, 
		"glint": 0.0, 
		"light": 0.0, 
		"sparks": Vector2i(0, 0), 
		"spark_speed": Vector2(0.0, 0.0), 
		"spark_life": Vector2(0.1, 0.1), 
		"chips": Vector2i(5, 9), 
		"chip_size": Vector2(0.002, 0.005), 
		"chip_shape": Vector3(0.3, 0.25, 2.6), 
		"chip_color": Color(0.72, 0.6, 0.3), 
		"chip_speed": Vector2(1.0, 3.0), 
		"chip_life": Vector2(0.5, 1.0), 
		"dust_color": Color(0.5, 0.5, 0.45), 
		"jets": 1, 
		"clouds": 2, 
		"dust_size": 0.55, 
		"dust_alpha": 0.45, 
	}, 
	"armor_plate": {
		"decals": [], 
		"decal_size": Vector2(0.0, 0.0), 
		"decal_hot": false, 
		"glint": 0.6, 
		"light": 0.6, 
		"sparks": Vector2i(3, 7), 
		"spark_speed": Vector2(3.0, 9.0), 
		"spark_life": Vector2(0.08, 0.25), 
		"chips": Vector2i(6, 11), 
		"chip_size": Vector2(0.002, 0.006), 
		"chip_shape": Vector3(1.0, 0.6, 0.9), 
		"chip_color": Color(0.82, 0.81, 0.78), 
		"chip_speed": Vector2(1.5, 4.5), 
		"chip_life": Vector2(0.6, 1.2), 
		"dust_color": Color(0.8, 0.79, 0.76), 
		"jets": 2, 
		"clouds": 2, 
		"dust_size": 0.7, 
		"dust_alpha": 0.6, 
	}, 
	"flesh": {



		"decals": [], 
		"decal_size": Vector2(0.0, 0.0), 
		"decal_hot": false, 
		"glint": 0.0, 
		"light": 0.0, 
		"sparks": Vector2i(0, 0), 
		"spark_speed": Vector2(0.0, 0.0), 
		"spark_life": Vector2(0.1, 0.1), 
		"chips": Vector2i(0, 0), 
		"chip_size": Vector2(0.002, 0.006), 
		"chip_shape": Vector3(1.0, 1.0, 1.0), 
		"chip_color": Color(0.3, 0.015, 0.015), 
		"chip_speed": Vector2(1.0, 4.0), 
		"chip_life": Vector2(0.6, 1.1), 
		"dust_color": Color(0.42, 0.04, 0.035), 
		"jets": 0, 
		"clouds": 0, 
		"dust_size": 0.7, 
		"dust_alpha": 0.55, 
	}, 
}


const CAR_PAINT =  {
	"decals": ["hole_car_0", "hole_car_1"], 
	"decal_size": Vector2(0.075, 0.09), 
	"decal_hot": true, 
}


static func of(collider: Object) -> String:
	if collider is Node and (collider as Node).has_meta("surface"):
		var key =  str((collider as Node).get_meta("surface"))
		if PRESETS.has(key):
			return key
	if collider is RigidBody3D and (collider as Node).get_parent() is Ragdoll:
		return "flesh"
	return DEFAULT


const OVERLAY_BELOW =  0.08
const OVERLAY_ABOVE =  0.04

static var _overlays: Array = []


static func clear_overlays() -> void :
	_overlays.clear()


static func add_overlay(xf: Transform3D, size: Vector3, surface: String) -> void :
	if not PRESETS.has(surface) or xf.basis.y.normalized().y < 0.97 or size.x < 0.3 or size.z < 0.3:
		return
	_overlays.append([xf.affine_inverse(), size.abs() * 0.5, surface])


static func under_feet(at: Vector3, collider: Object) -> String:
	var best =  of(collider) if collider != null else DEFAULT
	var best_y =  - INF
	for o in _overlays:
		var l: Vector3 = (o[0] as Transform3D) * at
		var h: Vector3 = o[1]
		var up =  l.y - h.y
		if absf(l.x) <= h.x and absf(l.z) <= h.z and up >= - OVERLAY_BELOW and up <= OVERLAY_ABOVE and - up > best_y:
			best_y = - up
			best = str(o[2])
	return best


static func preset(key: String) -> Dictionary:
	return PRESETS.get(key, PRESETS[DEFAULT])
