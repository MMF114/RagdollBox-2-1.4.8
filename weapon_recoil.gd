




















class_name WeaponRecoil
extends RefCounted

const BUILTIN_PROFILES =  {
	"AK47": {
		"back": 0.03, "lift": 0.006, "side": 0.0025, 
		"flip_deg": 4.0, "yaw_deg": 1.2, "roll_deg": 2.0, "roll_bias_deg": 0.6, 
		"pivot_back": 0.12, 
		"pos_spring": Vector2(34.0, 0.75), "rot_spring": Vector2(26.0, 0.55), 
		"punch_deg": Vector3(0.9, 0.35, 0.6), "punch_spring": Vector2(22.0, 0.7), 
		"climb_deg": 0.5, "climb_side_deg": 0.2, 
		"torso_deg": 1.8, "twist_deg": 1.2, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.0035, "bloom_max": 0.028, "bloom_recover": 5.0, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"M16": {
		"back": 0.024, "lift": 0.005, "side": 0.002, 
		"flip_deg": 3.0, "yaw_deg": 0.9, "roll_deg": 1.4, "roll_bias_deg": 0.3, 
		"pivot_back": 0.14, 
		"pos_spring": Vector2(34.0, 0.75), "rot_spring": Vector2(26.0, 0.55), 
		"punch_deg": Vector3(0.7, 0.25, 0.45), "punch_spring": Vector2(22.0, 0.7), 
		"climb_deg": 0.4, "climb_side_deg": 0.15, 
		"torso_deg": 1.4, "twist_deg": 0.9, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.0025, "bloom_max": 0.02, "bloom_recover": 5.5, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"AUG": {
		"back": 0.022, "lift": 0.004, "side": 0.002, 
		"flip_deg": 2.6, "yaw_deg": 0.9, "roll_deg": 1.3, "roll_bias_deg": 0.3, 
		"pivot_back": 0.3, 
		"pos_spring": Vector2(34.0, 0.75), "rot_spring": Vector2(26.0, 0.55), 
		"punch_deg": Vector3(0.65, 0.25, 0.4), "punch_spring": Vector2(22.0, 0.7), 
		"climb_deg": 0.36, "climb_side_deg": 0.15, 
		"torso_deg": 1.4, "twist_deg": 0.9, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.0025, "bloom_max": 0.02, "bloom_recover": 5.5, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"Glock17": {
		"back": 0.02, "lift": 0.01, "side": 0.002, 
		"flip_deg": 7.0, "yaw_deg": 0.9, "roll_deg": 1.5, "roll_bias_deg": 0.3, 
		"pivot_back": 0.05, 
		"pos_spring": Vector2(38.0, 0.75), "rot_spring": Vector2(30.0, 0.5), 
		"punch_deg": Vector3(1.1, 0.3, 0.5), "punch_spring": Vector2(24.0, 0.7), 
		"climb_deg": 0.65, "climb_side_deg": 0.18, 
		"torso_deg": 0.7, "twist_deg": 0.5, "torso_spring": Vector2(18.0, 0.6), 
		"bloom": 0.004, "bloom_max": 0.02, "bloom_recover": 6.0, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 



	"ColtPython": {
		"back": 0.028, "lift": 0.012, "side": 0.0025, 
		"flip_deg": 9.0, "yaw_deg": 1.1, "roll_deg": 1.8, "roll_bias_deg": 0.4, 
		"pivot_back": 0.06, 
		"pos_spring": Vector2(34.0, 0.72), "rot_spring": Vector2(24.0, 0.5), 
		"punch_deg": Vector3(1.5, 0.4, 0.7), "punch_spring": Vector2(22.0, 0.7), 
		"climb_deg": 0.9, "climb_side_deg": 0.22, 
		"torso_deg": 1.1, "twist_deg": 0.7, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.004, "bloom_max": 0.018, "bloom_recover": 5.0, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"DesertEagle": {
		"back": 0.034, "lift": 0.014, "side": 0.003, 
		"flip_deg": 11.0, "yaw_deg": 1.3, "roll_deg": 2.2, "roll_bias_deg": 0.5, 
		"pivot_back": 0.06, 
		"pos_spring": Vector2(32.0, 0.72), "rot_spring": Vector2(22.0, 0.5), 
		"punch_deg": Vector3(1.9, 0.5, 0.9), "punch_spring": Vector2(21.0, 0.7), 
		"climb_deg": 1.1, "climb_side_deg": 0.26, 
		"torso_deg": 1.4, "twist_deg": 0.9, "torso_spring": Vector2(15.0, 0.6), 
		"bloom": 0.005, "bloom_max": 0.02, "bloom_recover": 4.5, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"Beretta92FS": {
		"back": 0.018, "lift": 0.009, "side": 0.002, 
		"flip_deg": 6.2, "yaw_deg": 0.8, "roll_deg": 1.4, "roll_bias_deg": 0.3, 
		"pivot_back": 0.05, 
		"pos_spring": Vector2(38.0, 0.75), "rot_spring": Vector2(30.0, 0.52), 
		"punch_deg": Vector3(1.0, 0.28, 0.45), "punch_spring": Vector2(24.0, 0.7), 
		"climb_deg": 0.58, "climb_side_deg": 0.16, 
		"torso_deg": 0.7, "twist_deg": 0.5, "torso_spring": Vector2(18.0, 0.6), 
		"bloom": 0.0038, "bloom_max": 0.019, "bloom_recover": 6.0, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"M1911": {
		"back": 0.024, "lift": 0.011, "side": 0.0025, 
		"flip_deg": 8.0, "yaw_deg": 1.0, "roll_deg": 1.7, "roll_bias_deg": 0.4, 
		"pivot_back": 0.05, 
		"pos_spring": Vector2(35.0, 0.74), "rot_spring": Vector2(26.0, 0.5), 
		"punch_deg": Vector3(1.4, 0.36, 0.6), "punch_spring": Vector2(22.0, 0.7), 
		"climb_deg": 0.8, "climb_side_deg": 0.2, 
		"torso_deg": 1.0, "twist_deg": 0.7, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.0045, "bloom_max": 0.02, "bloom_recover": 5.2, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 



	"SVD": {
		"back": 0.04, "lift": 0.008, "side": 0.003, 
		"flip_deg": 6.0, "yaw_deg": 1.4, "roll_deg": 2.4, "roll_bias_deg": 0.8, 
		"pivot_back": 0.14, 
		"pos_spring": Vector2(30.0, 0.75), "rot_spring": Vector2(22.0, 0.55), 
		"punch_deg": Vector3(1.4, 0.45, 0.8), "punch_spring": Vector2(20.0, 0.7), 
		"climb_deg": 1.1, "climb_side_deg": 0.3, 
		"torso_deg": 2.4, "twist_deg": 1.5, "torso_spring": Vector2(14.0, 0.6), 
		"bloom": 0.001, "bloom_max": 0.006, "bloom_recover": 4.0, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"M870": {
		"back": 0.055, "lift": 0.011, "side": 0.004, 
		"flip_deg": 8.0, "yaw_deg": 1.8, "roll_deg": 3.0, "roll_bias_deg": 1.0, 
		"pivot_back": 0.16, 
		"pos_spring": Vector2(28.0, 0.75), "rot_spring": Vector2(20.0, 0.55), 
		"punch_deg": Vector3(2.0, 0.6, 1.0), "punch_spring": Vector2(18.0, 0.7), 
		"climb_deg": 1.4, "climb_side_deg": 0.35, 
		"torso_deg": 3.0, "twist_deg": 2.0, "torso_spring": Vector2(14.0, 0.6), 
		"bloom": 0.002, "bloom_max": 0.008, "bloom_recover": 4.0, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"CoachGun": {
		"back": 0.06, "lift": 0.014, "side": 0.005, 
		"flip_deg": 9.5, "yaw_deg": 2.2, "roll_deg": 3.4, "roll_bias_deg": 1.0, 
		"pivot_back": 0.18, 
		"pos_spring": Vector2(26.0, 0.75), "rot_spring": Vector2(18.0, 0.55), 
		"punch_deg": Vector3(2.4, 0.7, 1.2), "punch_spring": Vector2(17.0, 0.7), 
		"climb_deg": 1.7, "climb_side_deg": 0.45, 
		"torso_deg": 3.4, "twist_deg": 2.3, "torso_spring": Vector2(13.0, 0.6), 
		"bloom": 0.003, "bloom_max": 0.008, "bloom_recover": 4.0, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"AWM": {
		"back": 0.055, "lift": 0.012, "side": 0.004, 
		"flip_deg": 7.5, "yaw_deg": 1.6, "roll_deg": 2.8, "roll_bias_deg": 0.9, 
		"pivot_back": 0.16, 
		"pos_spring": Vector2(26.0, 0.72), "rot_spring": Vector2(19.0, 0.55), 
		"punch_deg": Vector3(2.0, 0.55, 1.0), "punch_spring": Vector2(16.0, 0.68), 
		"climb_deg": 1.5, "climb_side_deg": 0.35, 
		"torso_deg": 3.2, "twist_deg": 1.8, "torso_spring": Vector2(12.0, 0.6), 
		"bloom": 0.0, "bloom_max": 0.004, "bloom_recover": 4.0, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"ASVal": {
		"back": 0.024, "lift": 0.006, "side": 0.0025, 
		"flip_deg": 2.8, "yaw_deg": 1.0, "roll_deg": 1.6, "roll_bias_deg": 0.4, 
		"pivot_back": 0.1, 
		"pos_spring": Vector2(34.0, 0.74), "rot_spring": Vector2(27.0, 0.55), 
		"punch_deg": Vector3(0.8, 0.3, 0.5), "punch_spring": Vector2(22.0, 0.7), 
		"climb_deg": 0.42, "climb_side_deg": 0.2, 
		"torso_deg": 1.4, "twist_deg": 1.0, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.003, "bloom_max": 0.024, "bloom_recover": 5.0, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"AA12": {
		"back": 0.034, "lift": 0.006, "side": 0.003, 
		"flip_deg": 3.4, "yaw_deg": 1.3, "roll_deg": 2.0, "roll_bias_deg": 0.5, 
		"pivot_back": 0.2, 
		"pos_spring": Vector2(22.0, 0.8), "rot_spring": Vector2(17.0, 0.62), 
		"punch_deg": Vector3(1.2, 0.4, 0.7), "punch_spring": Vector2(16.0, 0.72), 
		"climb_deg": 0.8, "climb_side_deg": 0.3, 
		"torso_deg": 2.6, "twist_deg": 1.6, "torso_spring": Vector2(12.0, 0.62), 
		"bloom": 0.003, "bloom_max": 0.014, "bloom_recover": 3.5, 
		"ads_gun": 0.38, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"MP7": {
		"back": 0.015, "lift": 0.0035, "side": 0.0015, 
		"flip_deg": 1.3, "yaw_deg": 0.5, "roll_deg": 0.8, "roll_bias_deg": 0.2, 
		"pivot_back": 0.14, 
		"pos_spring": Vector2(38.0, 0.75), "rot_spring": Vector2(32.0, 0.62), 
		"punch_deg": Vector3(0.4, 0.15, 0.25), "punch_spring": Vector2(24.0, 0.72), 
		"climb_deg": 0.2, "climb_side_deg": 0.09, 
		"torso_deg": 0.8, "twist_deg": 0.5, "torso_spring": Vector2(17.0, 0.6), 
		"bloom": 0.0016, "bloom_max": 0.012, "bloom_recover": 6.5, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"MAC10": {
		"back": 0.022, "lift": 0.011, "side": 0.0035, 
		"flip_deg": 3.6, "yaw_deg": 1.7, "roll_deg": 2.4, "roll_bias_deg": 0.6, 
		"pivot_back": 0.06, 
		"pos_spring": Vector2(32.0, 0.7), "rot_spring": Vector2(24.0, 0.5), 
		"punch_deg": Vector3(1.0, 0.42, 0.6), "punch_spring": Vector2(21.0, 0.66), 
		"climb_deg": 0.5, "climb_side_deg": 0.34, 
		"torso_deg": 0.8, "twist_deg": 0.6, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.005, "bloom_max": 0.038, "bloom_recover": 4.5, 
		"ads_gun": 0.55, "ads_flip": 0.65, "ads_view": 0.9, "ads_body": 0.7, 
	}, 
	"RPK": {
		"back": 0.034, "lift": 0.005, "side": 0.002, 
		"flip_deg": 3.0, "yaw_deg": 0.9, "roll_deg": 1.5, "roll_bias_deg": 0.4, 
		"pivot_back": 0.16, 
		"pos_spring": Vector2(27.0, 0.72), "rot_spring": Vector2(21.0, 0.58), 
		"punch_deg": Vector3(1.05, 0.3, 0.5), "punch_spring": Vector2(18.0, 0.72), 
		"climb_deg": 0.38, "climb_side_deg": 0.14, 
		"torso_deg": 2.2, "twist_deg": 1.1, "torso_spring": Vector2(13.0, 0.62), 
		"bloom": 0.0026, "bloom_max": 0.022, "bloom_recover": 4.5, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"M249": {
		"back": 0.03, "lift": 0.004, "side": 0.0025, 
		"flip_deg": 2.6, "yaw_deg": 1.0, "roll_deg": 1.4, "roll_bias_deg": 0.35, 
		"pivot_back": 0.18, 
		"pos_spring": Vector2(24.0, 0.74), "rot_spring": Vector2(19.0, 0.6), 
		"punch_deg": Vector3(0.9, 0.3, 0.45), "punch_spring": Vector2(17.0, 0.72), 
		"climb_deg": 0.32, "climb_side_deg": 0.16, 
		"torso_deg": 2.0, "twist_deg": 1.1, "torso_spring": Vector2(12.0, 0.62), 
		"bloom": 0.0024, "bloom_max": 0.024, "bloom_recover": 4.2, 
		"ads_gun": 0.35, "ads_flip": 0.45, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"MP5K": {
		"back": 0.02, "lift": 0.008, "side": 0.003, 
		"flip_deg": 2.6, "yaw_deg": 1.2, "roll_deg": 1.9, "roll_bias_deg": 0.5, 
		"pivot_back": 0.06, 
		"pos_spring": Vector2(34.0, 0.72), "rot_spring": Vector2(28.0, 0.52), 
		"punch_deg": Vector3(0.75, 0.32, 0.5), "punch_spring": Vector2(22.0, 0.68), 
		"climb_deg": 0.34, "climb_side_deg": 0.24, 
		"torso_deg": 0.6, "twist_deg": 0.5, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.0036, "bloom_max": 0.026, "bloom_recover": 5.0, 
		"ads_gun": 0.5, "ads_flip": 0.6, "ads_view": 0.85, "ads_body": 0.65, 
	}, 
	"M32A1": {
		"back": 0.05, "lift": 0.012, "side": 0.003, 
		"flip_deg": 6.5, "yaw_deg": 1.2, "roll_deg": 2.2, "roll_bias_deg": 0.8, 
		"pivot_back": 0.2, 
		"pos_spring": Vector2(22.0, 0.72), "rot_spring": Vector2(17.0, 0.6), 
		"punch_deg": Vector3(1.8, 0.45, 0.8), "punch_spring": Vector2(15.0, 0.72), 
		"climb_deg": 1.0, "climb_side_deg": 0.25, 
		"torso_deg": 3.4, "twist_deg": 1.6, "torso_spring": Vector2(11.0, 0.62), 
		"bloom": 0.002, "bloom_max": 0.008, "bloom_recover": 3.0, 
		"ads_gun": 0.4, "ads_flip": 0.5, "ads_view": 0.8, "ads_body": 0.6, 
	}, 
	"Crossbow": {
		"back": 0.014, "lift": 0.006, "side": 0.002, 
		"flip_deg": 1.8, "yaw_deg": 0.5, "roll_deg": 0.9, "roll_bias_deg": 0.3, 
		"pivot_back": 0.16, 
		"pos_spring": Vector2(34.0, 0.5), "rot_spring": Vector2(30.0, 0.42), 
		"punch_deg": Vector3(0.6, 0.2, 0.35), "punch_spring": Vector2(26.0, 0.55), 
		"climb_deg": 0.25, "climb_side_deg": 0.08, 
		"torso_deg": 0.8, "twist_deg": 0.4, "torso_spring": Vector2(16.0, 0.6), 
		"bloom": 0.0, "bloom_max": 0.0, "bloom_recover": 4.0, 
		"ads_gun": 0.45, "ads_flip": 0.5, "ads_view": 0.7, "ads_body": 0.6, 
	}, 
}
static var PROFILES: Dictionary = BUILTIN_PROFILES.duplicate(true)



const CLIMB_RATE =  45.0

const BURST_GAP =  2.5



class _Spring:
	var x =  Vector3.ZERO
	var v =  Vector3.ZERO
	var omega: float
	var zeta: float

	var _unit_peak: float

	func _init(params: Vector2) -> void :
		omega = params.x
		zeta = params.y
		if zeta < 1.0:
			var wd =  omega * sqrt(1.0 - zeta * zeta)
			var tp =  atan2(wd, zeta * omega) / wd
			_unit_peak = exp( - zeta * omega * tp) * sin(wd * tp) / wd
		else:
			_unit_peak = 1.0 / (omega * exp(1.0))

	func kick(peak: Vector3) -> void :
		v += peak / _unit_peak


	func step(dt: float) -> void :
		var n =  maxi(1, ceili(dt * 240.0))
		var h =  dt / n
		for _i in range(n):
			v += ( - omega * omega * x - 2.0 * zeta * omega * v) * h
			x += v * h


var p: Dictionary
var rof: float
var id =  ""
var k =  1.0

var bloom =  0.0

var _gun_pos: _Spring
var _gun_rot: _Spring
var _punch: _Spring
var _torso: _Spring
var _climb_pending =  Vector2.ZERO
var _since_shot =  1.0
var _burst_n =  0
var _burst_phase =  0.0


func _init(weapon_id: String, rate_of_fire: float) -> void :
	id = weapon_id
	p = PROFILES.get(weapon_id, PROFILES["AK47"])
	rof = rate_of_fire
	_gun_pos = _Spring.new(p.pos_spring)
	_gun_rot = _Spring.new(p.rot_spring)
	_punch = _Spring.new(p.punch_spring)
	_torso = _Spring.new(p.torso_spring)


func scale(by: float) -> void :
	k = by
	if is_equal_approx(by, 1.0):
		return
	p = p.duplicate(true)
	for key in ["back", "lift", "side", "flip_deg", "yaw_deg", "roll_deg", "roll_bias_deg", "climb_deg", "climb_side_deg", 
			"torso_deg", "twist_deg"]:
		p[key] = float(p[key]) * by
	var punch: Vector3 = p.punch_deg
	p["punch_deg"] = punch * by


func retune(by: float, rate_of_fire: float, over =  {}) -> void :
	p = PROFILES.get(id, PROFILES["AK47"])
	if not over.is_empty():
		p = p.merged(over, true)
	rof = rate_of_fire
	scale(by)
	var springs =  [[_gun_pos, p.pos_spring], [_gun_rot, p.rot_spring], [_punch, p.punch_spring], [_torso, p.torso_spring]]
	for row: Array in springs:
		var fresh =  _Spring.new(row[1])
		var s: _Spring = row[0]
		s.omega = fresh.omega
		s.zeta = fresh.zeta
		s._unit_peak = fresh._unit_peak



func fire(ads_k: float, mul =  1.0) -> void :
	if _since_shot > maxf(rof * BURST_GAP, 0.3):
		_burst_n = 0
		_burst_phase = randf() * TAU
	_since_shot = 0.0

	var gun =  lerpf(1.0, float(p.ads_gun), ads_k) * mul
	var flip =  lerpf(1.0, float(p.ads_flip), ads_k) * mul
	var view =  lerpf(1.0, float(p.ads_view), ads_k) * mul
	var body =  lerpf(1.0, float(p.ads_body), ads_k) * mul

	_gun_pos.kick(Vector3(randf_range(-1.0, 1.0) * float(p.side), float(p.lift), float(p.back)) * gun)
	_gun_rot.kick(Vector3(
		float(p.flip_deg) * randf_range(0.85, 1.15), 
		randf_range(-1.0, 1.0) * float(p.yaw_deg), 
		randf_range(-1.0, 1.0) * float(p.roll_deg) - float(p.roll_bias_deg)) * deg_to_rad(1.0) * flip)
	var pd: Vector3 = p.punch_deg
	_punch.kick(Vector3(pd.x * randf_range(0.8, 1.2), randf_range(-1.0, 1.0) * pd.y, 
		randf_range(-1.0, 1.0) * pd.z) * deg_to_rad(1.0) * view)
	_torso.kick(Vector3(float(p.torso_deg), float(p.twist_deg), 0.0) * deg_to_rad(1.0) * body)



	var n =  float(_burst_n)
	var up =  float(p.climb_deg) * lerpf(1.3, 0.75, smoothstep(0.0, 12.0, n))
	var wander =  sin(n * 0.6 + _burst_phase) * minf(1.0, n / 5.0)
	var across =  float(p.climb_side_deg) * (wander * 1.2 + randf_range(-0.6, 0.6))
	_climb_pending += Vector2(across, up) * view
	_burst_n += 1

	bloom = minf(float(p.bloom_max) * mul, bloom + float(p.bloom) * mul)



func update(dt: float, player: Player) -> void :
	_since_shot += dt
	_gun_pos.step(dt)
	_gun_rot.step(dt)
	_punch.step(dt)
	_torso.step(dt)
	if _since_shot > rof * 1.5:
		bloom *= exp( - float(p.bloom_recover) * dt)

	var take =  _climb_pending * (1.0 - exp( - CLIMB_RATE * dt))
	_climb_pending -= take
	player.pitch = clampf(player.pitch + deg_to_rad(take.y), - Player.PITCH_LIMIT, Player.PITCH_LIMIT)

	player.yaw -= deg_to_rad(take.x)




func gun_offset(pivot: Vector3) -> Transform3D:
	var r =  _gun_rot.x
	var basis =  Basis.from_euler(r)
	return Transform3D(basis, _gun_pos.x + pivot - basis * pivot)



func view_punch() -> Basis:
	return Basis.from_euler(_punch.x)



func torso() -> Vector2:
	return Vector2(_torso.x.x, _torso.x.y)


func reset() -> void :
	for s in [_gun_pos, _gun_rot, _punch, _torso]:
		s.x = Vector3.ZERO
		s.v = Vector3.ZERO
	_climb_pending = Vector2.ZERO
	bloom = 0.0
