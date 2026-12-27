











class_name WeaponMotion
extends RefCounted


const HANDLING_DEFAULT =  {
	"sprint": "rifle", 
	"sprint_in": 8.0, "sprint_out": 13.0, 
	"bob_rate": 1.0, "bob_amp": 0.011, 
	"sway_amp": 1.0, "sway_rate": 1.0, 
	"hip_sway": 1.0, "ads_sway": 0.4, 
	"sway_smooth": 0.05, 
}
const BUILTIN_HANDLING =  {
	"AK47": {
		"sprint": "rifle", 
		"sprint_in": 8.0, "sprint_out": 12.5, 
		"bob_rate": 0.96, "bob_amp": 0.0118, 
		"sway_amp": 1.08, "sway_rate": 0.94, 
		"hip_sway": 1.0, "ads_sway": 0.44, 
	}, 
	"M16": {
		"sprint": "rifle", 
		"sprint_in": 8.5, "sprint_out": 13.0, 
		"bob_rate": 0.98, "bob_amp": 0.0114, 
		"sway_amp": 1.04, "sway_rate": 0.96, 
		"hip_sway": 1.0, "ads_sway": 0.42, 
	}, 
	"AUG": {
		"sprint": "rifle", 
		"sprint_in": 9.0, "sprint_out": 13.5, 
		"bob_rate": 1.0, "bob_amp": 0.0112, 
		"sway_amp": 0.98, "sway_rate": 1.0, 
		"hip_sway": 1.0, "ads_sway": 0.4, 
	}, 
	"Glock17": {
		"sprint": "pistol", 
		"sprint_in": 13.0, "sprint_out": 18.0, 
		"bob_rate": 1.18, "bob_amp": 0.0092, 
		"sway_amp": 0.78, "sway_rate": 1.35, 
		"hip_sway": 1.0, "ads_sway": 0.34, 
	}, 


	"ColtPython": {
		"sprint": "pistol", 
		"sprint_in": 11.0, "sprint_out": 16.0, 
		"bob_rate": 1.08, "bob_amp": 0.0102, 
		"sway_amp": 0.88, "sway_rate": 1.18, 
		"hip_sway": 1.0, "ads_sway": 0.32, 
	}, 
	"DesertEagle": {
		"sprint": "pistol", 
		"sprint_in": 10.0, "sprint_out": 15.0, 
		"bob_rate": 1.04, "bob_amp": 0.0106, 
		"sway_amp": 0.92, "sway_rate": 1.12, 
		"hip_sway": 1.0, "ads_sway": 0.33, 
	}, 
	"Beretta92FS": {
		"sprint": "pistol", 
		"sprint_in": 12.0, "sprint_out": 17.0, 
		"bob_rate": 1.14, "bob_amp": 0.0096, 
		"sway_amp": 0.84, "sway_rate": 1.26, 
		"hip_sway": 1.0, "ads_sway": 0.33, 
	}, 
	"M1911": {
		"sprint": "pistol", 
		"sprint_in": 11.5, "sprint_out": 16.5, 
		"bob_rate": 1.1, "bob_amp": 0.0099, 
		"sway_amp": 0.86, "sway_rate": 1.22, 
		"hip_sway": 1.0, "ads_sway": 0.33, 
	}, 


	"Grenade": {
		"sprint": "pistol", 
		"sprint_in": 14.0, "sprint_out": 19.0, 
		"bob_rate": 1.2, "bob_amp": 0.0088, 
		"sway_amp": 0.7, "sway_rate": 1.4, 
		"hip_sway": 1.0, "ads_sway": 0.4, 
	}, 


	"Crowbar": {
		"sprint": "rifle", 
		"sprint_in": 7.0, "sprint_out": 11.5, 
		"bob_rate": 0.92, "bob_amp": 0.0126, 
		"sway_amp": 1.14, "sway_rate": 0.88, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"Knife": {
		"sprint": "pistol", 
		"sprint_in": 14.0, "sprint_out": 19.0, 
		"bob_rate": 1.2, "bob_amp": 0.009, 
		"sway_amp": 0.72, "sway_rate": 1.38, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"Machete": {
		"sprint": "pistol", 
		"sprint_in": 13.0, "sprint_out": 18.0, 
		"bob_rate": 1.15, "bob_amp": 0.0095, 
		"sway_amp": 0.8, "sway_rate": 1.28, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"Kukri": {
		"sprint": "pistol", 
		"sprint_in": 12.5, "sprint_out": 17.5, 
		"bob_rate": 1.13, "bob_amp": 0.01, 
		"sway_amp": 0.84, "sway_rate": 1.22, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"Hatchet": {
		"sprint": "pistol", 
		"sprint_in": 12.0, "sprint_out": 17.0, 
		"bob_rate": 1.12, "bob_amp": 0.0102, 
		"sway_amp": 0.86, "sway_rate": 1.2, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"PipeWrench": {
		"sprint": "pistol", 
		"sprint_in": 12.0, "sprint_out": 17.0, 
		"bob_rate": 1.12, "bob_amp": 0.0104, 
		"sway_amp": 0.88, "sway_rate": 1.18, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"Sledgehammer": {
		"sprint": "rifle", 
		"sprint_in": 7.0, "sprint_out": 11.0, 
		"bob_rate": 0.9, "bob_amp": 0.013, 
		"sway_amp": 1.15, "sway_rate": 0.85, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"BaseballBat": {
		"sprint": "rifle", 
		"sprint_in": 8.0, "sprint_out": 12.5, 
		"bob_rate": 0.95, "bob_amp": 0.012, 
		"sway_amp": 1.05, "sway_rate": 0.92, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"Dagger": {
		"sprint": "pistol", 
		"sprint_in": 16.0, "sprint_out": 21.0, 
		"bob_rate": 1.26, "bob_amp": 0.0082, 
		"sway_amp": 0.62, "sway_rate": 1.5, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 
	"ToolGun": {
		"sprint": "pistol", 
		"sprint_in": 12.0, "sprint_out": 17.0, 
		"bob_rate": 1.12, "bob_amp": 0.0098, 
		"sway_amp": 0.84, "sway_rate": 1.25, 
		"hip_sway": 1.0, "ads_sway": 1.0, 
	}, 

	"SVD": {
		"sprint": "heavy", 
		"sprint_in": 6.5, "sprint_out": 11.0, 
		"bob_rate": 0.9, "bob_amp": 0.013, 
		"sway_amp": 1.2, "sway_rate": 0.84, 
		"hip_sway": 1.0, "ads_sway": 0.26, 
	}, 
	"M870": {
		"sprint": "rifle", 
		"sprint_in": 7.5, "sprint_out": 12.0, 
		"bob_rate": 0.94, "bob_amp": 0.0122, 
		"sway_amp": 1.1, "sway_rate": 0.92, 
		"hip_sway": 1.0, "ads_sway": 0.46, 
	}, 
	"CoachGun": {
		"sprint": "rifle", 
		"sprint_in": 8.5, "sprint_out": 13.0, 
		"bob_rate": 0.98, "bob_amp": 0.0116, 
		"sway_amp": 1.04, "sway_rate": 0.98, 
		"hip_sway": 1.0, "ads_sway": 0.5, 
	}, 
	"AWM": {
		"sprint": "heavy", 
		"sprint_in": 5.6, "sprint_out": 9.5, 
		"bob_rate": 0.86, "bob_amp": 0.0142, 
		"sway_amp": 1.3, "sway_rate": 0.8, 
		"hip_sway": 1.15, "ads_sway": 0.22, 
	}, 
	"ASVal": {
		"sprint": "rifle", 
		"sprint_in": 8.5, "sprint_out": 13.0, 
		"bob_rate": 0.98, "bob_amp": 0.0112, 
		"sway_amp": 1.0, "sway_rate": 0.96, 
		"hip_sway": 0.95, "ads_sway": 0.4, 
	}, 
	"AA12": {
		"sprint": "heavy", 
		"sprint_in": 6.0, "sprint_out": 10.0, 
		"bob_rate": 0.88, "bob_amp": 0.0136, 
		"sway_amp": 1.24, "sway_rate": 0.82, 
		"hip_sway": 1.1, "ads_sway": 0.4, 
	}, 
	"MP7": {
		"sprint": "rifle", 
		"sprint_in": 9.5, "sprint_out": 14.0, 
		"bob_rate": 1.02, "bob_amp": 0.0106, 
		"sway_amp": 0.92, "sway_rate": 1.04, 
		"hip_sway": 0.9, "ads_sway": 0.34, 
	}, 
	"MAC10": {
		"sprint": "rifle", 
		"sprint_in": 10.5, "sprint_out": 15.5, 
		"bob_rate": 1.06, "bob_amp": 0.0116, 
		"sway_amp": 1.12, "sway_rate": 1.12, 
		"hip_sway": 1.15, "ads_sway": 0.62, 
	}, 
	"RPK": {
		"sprint": "heavy", 
		"sprint_in": 5.8, "sprint_out": 9.5, 
		"bob_rate": 0.86, "bob_amp": 0.014, 
		"sway_amp": 1.28, "sway_rate": 0.8, 
		"hip_sway": 1.1, "ads_sway": 0.34, 
	}, 
	"M249": {
		"sprint": "heavy", 
		"sprint_in": 5.0, "sprint_out": 8.5, 
		"bob_rate": 0.82, "bob_amp": 0.015, 
		"sway_amp": 1.35, "sway_rate": 0.76, 
		"hip_sway": 1.15, "ads_sway": 0.36, 
	}, 
	"MP5K": {
		"sprint": "rifle", 
		"sprint_in": 11.0, "sprint_out": 16.0, 
		"bob_rate": 1.08, "bob_amp": 0.011, 
		"sway_amp": 1.06, "sway_rate": 1.14, 
		"hip_sway": 1.1, "ads_sway": 0.56, 
	}, 
	"M32A1": {
		"sprint": "heavy", 
		"sprint_in": 5.2, "sprint_out": 8.8, 
		"bob_rate": 0.84, "bob_amp": 0.0145, 
		"sway_amp": 1.32, "sway_rate": 0.78, 
		"hip_sway": 1.12, "ads_sway": 0.36, 
	}, 
	"Crossbow": {
		"sprint": "rifle", 
		"sprint_in": 8.5, "sprint_out": 13.0, 
		"bob_rate": 0.96, "bob_amp": 0.0125, 
		"sway_amp": 1.12, "sway_rate": 0.9, 
		"hip_sway": 1.05, "ads_sway": 0.3, 
	}, 
}
static var HANDLING: Dictionary = BUILTIN_HANDLING.duplicate(true)


const SPRINT_POSES =  {
	"rifle": {"p": Vector3(0.05, -0.09, 0.06), "r": Vector3(0.38, 0.62, 0.18)}, 
	"heavy": {"p": Vector3(0.04, -0.12, 0.09), "r": Vector3(0.52, 0.45, 0.26)}, 
	"sniper": {"p": Vector3(0.1, -0.1, 0.13), "r": Vector3(0.3, 0.82, 0.28)}, 
	"lmg": {"p": Vector3(0.07, -0.18, 0.12), "r": Vector3(-0.48, 0.3, 0.3)}, 
	"pistol": {"p": Vector3(0.02, -0.3, 0.0), "r": Vector3(-0.75, 0.3, 0.35), "free_left": true}, 
}

const SPRINT_PITCH_HOLD =  0.65

const SPRINT_PITCH_FLOOR =  -0.6


const SPRINT_FIRE_OUT =  30.0
const SLIDE_POSE =  {"p": Vector3(0.015, -0.035, 0.02), "r": Vector3(-0.1, 0.12, 0.42)}
const SLIDE_IN =  9.0
const SLIDE_OUT =  7.0
const SLIDE_FIRING =  0.35
const ARM_SWAY_PITCH =  0.022
const ARM_SWAY_YAW =  0.028
const ARM_SWAY_ADS =  0.7

var h: Dictionary

var sprint_k =  0.0
var slide_k =  0.0
var free_left =  0.0
var _bob_phase =  0.0
var _bob_amp =  0.0
var _last_yaw =  0.0
var _last_pitch =  0.0
var _has_last =  false
var _sway =  Vector2.ZERO
var _sway_v =  Vector2.ZERO
var _look_rate =  Vector2.ZERO
var _lean =  0.0
var _air_pos =  0.0
var _air_vel =  0.0
var _was_grounded =  true
var _prev_vy =  0.0
var _time =  0.0


func _init(weapon_id: String) -> void :
	retune(weapon_id, 1.0)


func retune(weapon_id: String, sway: float, over =  {}) -> void :
	h = HANDLING_DEFAULT.duplicate()
	h.merge(HANDLING.get(weapon_id, {}), true)
	h.merge(over, true)
	h["hip_sway"] = float(h.hip_sway) * sway
	h["ads_sway"] = float(h.ads_sway) * sway


static func sprint_pose(row: Dictionary) -> Dictionary:
	var pose: Dictionary = SPRINT_POSES.get(str(row.get("sprint", "rifle")), SPRINT_POSES.rifle)
	var out =  {"p": pose.p, "r": pose.r, "free_left": bool(pose.get("free_left", false))}
	if row.get("sprint_pos") is Vector3:
		out.p = row.sprint_pos
	if row.get("sprint_rot") is Vector3:
		out.r = (row.sprint_rot as Vector3) * deg_to_rad(1.0)
	if row.get("sprint_free_left") is bool:
		out.free_left = row.sprint_free_left
	return out


static func slide_pose(row: Dictionary) -> Dictionary:
	var out =  {"p": SLIDE_POSE.p, "r": SLIDE_POSE.r}
	if row.get("slide_pos") is Vector3:
		out.p = row.slide_pos
	if row.get("slide_rot") is Vector3:
		out.r = (row.slide_rot as Vector3) * deg_to_rad(1.0)
	return out





func update(dt: float, player: Player, pitch: float, yaw: float, ads_k: float, 
		blocked: bool, firing: bool, pivot: Vector3) -> Transform3D:
	_time += dt
	var sdt =  minf(dt, 1.0 / 30.0)
	var sat =  func(v: float, m: float) -> float: return m * tanh(v / m)
	var aim_ease =  smoothstep(0.0, 1.0, ads_k)
	var sway_k =  lerpf(float(h.hip_sway), float(h.ads_sway), aim_ease) * player.sway_mul()

	var vel =  player.velocity
	var grounded =  player.weapon_grounded()
	var sp =  Vector2(vel.x, vel.z).length()
	var sp_n =  minf(sp / Player.SPEED_RUN, 1.0)
	var move_n =  sp_n * sp_n * (3.0 - 2.0 * sp_n)


	var want =  player.is_sprinting() and pitch > SPRINT_PITCH_FLOOR and not blocked and aim_ease < 0.05
	var rate: float = SPRINT_FIRE_OUT if firing else (float(h.sprint_in) if want and not firing else float(h.sprint_out))
	sprint_k += ((1.0 if want and not firing else 0.0) - sprint_k) * (1.0 - exp( - rate * dt))
	if sprint_k < 0.001:
		sprint_k = 0.0
	var s_e =  sprint_k * sprint_k * (3.0 - 2.0 * sprint_k)


	_bob_phase += dt * lerpf(5.2, 8.4, move_n) * float(h.bob_rate)
	var bob_target =  (1.0 if grounded else 0.0) * move_n * float(h.bob_amp) * sway_k * (1.0 + s_e * 0.5)
	_bob_amp += (bob_target - _bob_amp) * (1.0 - exp(-9.0 * dt))
	var bob_x =  sin(_bob_phase) * _bob_amp
	var footstep =  absf(cos(_bob_phase))
	var bob_y =  - (footstep * footstep) * _bob_amp * 0.85
	var bob_rz =  sin(_bob_phase) * _bob_amp * 3.0
	var bob_rx =  sin(_bob_phase * 2.0 + 0.6) * _bob_amp * 1.5


	if not _has_last:
		_last_yaw = yaw
		_last_pitch = pitch
		_has_last = true
	var lag_k =  sway_k * float(h.sway_amp)
	var look =  Vector2( - angle_difference(_last_yaw, yaw), pitch - _last_pitch)
	var smooth =  float(h.get("sway_smooth", 0.0))
	if smooth > 0.0 and dt > 0.0:
		_look_rate = _look_rate.lerp(look / dt, 1.0 - exp( - dt / smooth))
		look = _look_rate * dt
	_sway.x += look.x * 0.9 * lag_k
	_sway.y += look.y * 0.75 * lag_k
	_last_yaw = yaw
	_last_pitch = pitch
	var om =  21.0 * float(h.sway_rate)
	var ze =  0.62
	_sway_v += ( - om * om * _sway - 2.0 * ze * om * _sway_v) * sdt
	_sway.x = sat.call(_sway.x + _sway_v.x * sdt, 0.075 * float(h.sway_amp))
	_sway.y = sat.call(_sway.y + _sway_v.y * sdt, 0.065 * float(h.sway_amp))


	var lat_v =  vel.x * cos(yaw) - vel.z * sin(yaw)
	var lean_target: float = sat.call(lat_v * 0.0105, 0.055) * sway_k
	_lean += (lean_target - _lean) * (1.0 - exp(-7.0 * dt))


	var vy =  vel.y
	var air_drift: float = 0.0 if grounded else sat.call( - vy * 0.007, 0.05) * sway_k
	if _was_grounded and not grounded and vy > 1.0:
		_air_vel -= 0.34
	elif not _was_grounded and grounded:
		var fall =  maxf(0.0, - _prev_vy)
		if fall > 1.2:
			var impact =  minf(1.0, maxf(0.0, fall - 2.5) / 11.0)
			_air_vel -= 0.2 + impact * 1.55
	_was_grounded = grounded
	_prev_vy = vy
	var air_om =  15.0
	var air_ze =  0.5
	_air_vel += ( - air_om * air_om * (_air_pos - air_drift) - 2.0 * air_ze * air_om * _air_vel) * sdt
	_air_pos += _air_vel * sdt
	var air_y: float = sat.call(_air_pos, 0.11)
	var air_rx =  air_y * 1.4


	var breathe =  sin(_time * 1.7) * 0.0028 * sway_k
	var breathe_x =  sin(_time * 0.85) * 0.0016 * sway_k

	var pos =  Vector3(
		breathe_x + bob_x + _sway.x * 0.35 - _lean * 0.22, 
		breathe + bob_y + air_y + _sway.y * 0.3, 
		0.0)
	var rot =  Vector3(_sway.y + bob_rx + air_rx, _sway.x, _sway.x * 0.6 + bob_rz + _lean)
	var arm =  player.arm_sway() * lerpf(1.0, ARM_SWAY_ADS, aim_ease)
	if arm > 0.0:
		rot.x += (sin(_time * 1.31) * 0.6 + sin(_time * 2.87 + 1.1) * 0.4) * ARM_SWAY_PITCH * arm
		rot.y += (sin(_time * 1.07 + 2.3) * 0.6 + sin(_time * 2.21 + 0.4) * 0.4) * ARM_SWAY_YAW * arm

	var slide_want =  0.0
	if player.sliding and not blocked and aim_ease < 0.05:
		slide_want = SLIDE_FIRING if firing else 1.0
	slide_k += (slide_want - slide_k) * (1.0 - exp( - (SLIDE_IN if slide_want > slide_k else SLIDE_OUT) * dt))
	if slide_k < 0.001:
		slide_k = 0.0
	if slide_k > 0.0:
		var sl =  slide_k * slide_k * (3.0 - 2.0 * slide_k)
		var spose =  slide_pose(h) if h.has("slide_pos") or h.has("slide_rot") else SLIDE_POSE
		pos += (spose.p as Vector3) * sl
		rot += (spose.r as Vector3) * sl

	free_left = 0.0
	if s_e > 0.001:
		var pose: Dictionary = sprint_pose(h) if h.has("sprint_pos") or h.has("sprint_rot") or h.has("sprint_free_left") else SPRINT_POSES.get(h.sprint, SPRINT_POSES.rifle)
		pos += (pose.p as Vector3) * s_e
		rot += (pose.r as Vector3) * s_e
		rot.x -= minf(0.0, pitch) * SPRINT_PITCH_HOLD * s_e
		if bool(pose.get("free_left", false)):
			free_left = s_e



	var basis =  Basis.from_euler(rot, EULER_ORDER_XYZ)
	return Transform3D(basis, pos + pivot - basis * pivot)



func reset() -> void :
	_sway = Vector2.ZERO
	_sway_v = Vector2.ZERO
	_look_rate = Vector2.ZERO
	_air_pos = 0.0
	_air_vel = 0.0
	_has_last = false
