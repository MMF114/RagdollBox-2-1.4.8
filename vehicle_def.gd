class_name VehicleDef
extends RefCounted

static var _cache =  {}

var id =  ""
var data =  {}
var fit =  {}
var scene: PackedScene

var mass =  1300.0
var com =  Vector3(0.0, 0.55, -0.07)
var inertia_k =  0.8
var drive_front =  false
var drive_rear =  true
var idle_rpm =  800.0
var redline_rpm =  6500.0
var torque_curve =  [[0.0, 90.0], [800.0, 120.0], [2000.0, 160.0], [4000.0, 185.0], [5500.0, 170.0], [6500.0, 140.0], [7000.0, 0.0]]
var gears =  [3.5, 2.1, 1.4, 1.0, 0.8]
var reverse_gear =  3.3
var final_drive =  3.9
var drivetrain_eff =  0.85
var shift_up_rpm =  5600.0
var shift_down_rpm =  2000.0
var shift_time =  0.25
var brake_force =  11500.0
var brake_front =  0.65
var handbrake_force =  7000.0
var steer_max =  deg_to_rad(35.0)
var steer_slip_k =  1.2
var steer_rate =  2.5
var steer_return =  4.0
var cd =  0.35
var frontal_area =  2.2
var rolling =  0.012
var mu_peak =  1.0
var slide_ratio =  0.81
var slip_angle_peak =  deg_to_rad(7.0)
var rear_slip_k =  0.55
var slip_v_min =  4.0
var spring_hz_front =  1.4
var spring_hz_rear =  1.5
var damp_bump =  0.3
var damp_rebound =  0.45
var bump_travel =  0.07
var arb_front =  0.5
var arb_rear =  0.3
var wheel_mass =  22.0
var air_torque =  1800.0


static func get_def(vid: String) -> VehicleDef:
	if _cache.has(vid):
		return _cache[vid]
	var d =  VehicleDef.new()
	d.id = vid
	var base =  "res://resources/vehicles/%s/%s" % [vid, vid.to_lower()]
	var f =  FileAccess.open(base + ".json", FileAccess.READ)
	if f != null:
		d.data = JSON.parse_string(f.get_as_text())
	d.scene = load(base + ".glb") as PackedScene
	var ff =  FileAccess.open(base.get_base_dir() + "/seat_fit.json", FileAccess.READ)
	if ff != null:
		d.fit = JSON.parse_string(ff.get_as_text())
	_cache[vid] = d
	return d


static func v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func points(a) -> PackedVector3Array:
	var out =  PackedVector3Array()
	for p in a:
		out.append(v3(p))
	return out


func wheels() -> Array:
	return data.get("wheels", [])


func seats() -> Array:
	return data.get("seats", [])


func doors() -> Array:
	return data.get("doors", [])


func lids() -> Array:
	return data.get("lids", [])


func bumpers() -> Array:
	return data.get("bumpers", [])


func hulls() -> Array:
	return data.get("hulls", [])


func glass() -> Array:
	return data.get("glass", [])


func seat(name: String) -> Dictionary:
	for s in seats():
		if s["name"] == name:
			return s
	return {}


func seat_fit(seat_name: String) -> Vector3:
	if fit.has(seat_name):
		return v3(fit[seat_name])
	return Vector3.ZERO


static func rear_seat(seat_name: String) -> bool:
	return seat_name.begins_with("rear")


func torque_at(rpm: float) -> float:
	var c =  torque_curve
	if rpm <= float(c[0][0]):
		return float(c[0][1])
	for i in range(1, c.size()):
		if rpm <= float(c[i][0]):
			var a: Array = c[i - 1]
			var b: Array = c[i]
			return lerpf(float(a[1]), float(b[1]), (rpm - float(a[0])) / (float(b[0]) - float(a[0])))
	return 0.0
