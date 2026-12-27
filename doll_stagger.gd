







































class_name DollStagger
extends RefCounted

enum Result{STAGGERING, FELL, STEADY}

const SIDES =  ["L", "R"]
const SPINE =  ["waist", "chestL", "chestU"]
const LEGS =  ["thighL", "shinL", "footL", "thighR", "shinR", "footR"]
const ARMS =  ["uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]


const LOOK_MAX =  35.0
const AIR_GAP =  0.3
const LAND_SPEED =  3.6
const PEDAL_HZ =  1.4
const PEDAL_R =  0.14
const PEDAL_REACH =  0.7
const AIR_BEND =  25.0
const AIR_HIP =  35.0
const AIR_TUCK =  20.0
const AIR_TONE =  0.6
const AIR_DROP_V =  0.5
const DROP_H =  0.35
const FALL_V =  0.5
const FALL_GAP =  0.12
const LEVEL_BACK =  0.06
const LEVEL_WIDTH =  0.06
const LEVEL_ALONG =  [0.15, -0.15, 0.28, -0.28]
const FOOT_PROBE =  0.15
const STALL_T =  0.5
const TWIST_MAX =  35.0
const GIVE_BEND =  25.0
const GIVE_ARMS =  70.0
const LIFT_DOWN =  0.65
const NEAR_LAND =  0.08
const FLEX_SOFT =  8.0 / 13.0

var rd: Ragdoll
var p: RagdollProfile

var posture: DollPosture

var steps =  0

var swing =  ""

var debug =  {}
var impact =  false
var tone =  {}
var never_steady =  false
var severity =  0.0
var _slump =  -1.0

var _t =  0.0
var _swing_t =  0.0

var _lifted =  false
var _off_t =  -1.0
var _lift_from =  Vector3.ZERO
var _land =  Vector3.ZERO
var _double_t =  0.0
var _steady_t =  0.0
var _l1 =  {}
var _l2 =  {}
var _ankle_h =  0.1
var _foot_half =  0.05
var _hip_half =  0.09


var _out =  {}
var _ankle_off =  {}
var _dir =  {}
var _height0 =  0.9
var _phase =  0.0
var _com_flat =  Vector3.ZERO


var _on =  false
var _up_pelvis =  Vector3.UP
var _up_chest =  Vector3.UP


var _held_t =  0.0
var _air_t =  0.0
var _fall_v =  0.0
var _stall =  0.0
var _air_fwd =  Vector3.FORWARD
var _cap =  Vector3.ZERO
var _falling =  false
var _clear =  false
var _ray_clear =  false
var _hang =  {"L": false, "R": false}
var _foot_q: PhysicsShapeQueryParameters3D
var _vy =  0.0
var _air_clear =  false
var _ground_hi =  0.0
var _land_grace =  0.0
var _low_t =  0.0
var _reacting =  false
var _closing =  false
var _absorb =  {"L": -1.0, "R": -1.0}
var _absorb_k =  {"L": 0.0, "R": 0.0}
var _face =  Vector3.FORWARD
var _face0 =  Vector3.FORWARD
var _turn_sign =  0.0
var _lean =  0.0
var _lean_dir =  Vector3.FORWARD
var _step_t =  0.3
var _h =  1.0
var _brake =  false
var _failing =  0
var _give_up =  -1.0
var _give_steps =  0
var _why =  ""
var _hit_t =  -1.0
var _lift_t =  0.0
var _drag_t =  0.0
var _held =  false
var _last =  ""
var _grade =  0.0
var _last_n =  Vector3.UP
var _land_n =  Vector3.UP
var _foot_n =  {"L": Vector3.UP, "R": Vector3.UP}


func _init(ragdoll: Ragdoll, profile: RagdollProfile) -> void :
	rd = ragdoll
	p = profile
	for side in SIDES:
		var thigh: String = "thigh" + side
		var shin: String = "shin" + side
		var foot: String = "foot" + side
		var hip_t =  rd.joint_offset(thigh, thigh)
		var knee_t =  rd.joint_offset(shin, thigh)
		var knee_s =  rd.joint_offset(shin, shin)
		var ankle_s =  rd.joint_offset(foot, shin)
		_l1[side] = hip_t.distance_to(knee_t)
		_l2[side] = knee_s.distance_to(ankle_s)
		_dir[thigh] = rd.rest_rotation(thigh) * (knee_t - hip_t).normalized()
		_dir[shin] = rd.rest_rotation(shin) * (ankle_s - knee_s).normalized()
		var ankle_f =  rd.joint_offset(foot, foot)
		_ankle_off[side] = rd.rest_rotation(foot) * ankle_f
		_foot_half = (DollGeometry.PARTS[foot].size as Vector3).y * 0.5
		_ankle_h = ankle_f.y + _foot_half
		_out[side] = signf(rd.joint_offset(thigh, "pelvis").x)
		var uarm: String = "uarm" + side
		_dir[uarm] = rd.rest_rotation(uarm) * (rd.joint_offset("farm" + side, uarm) - rd.joint_offset(uarm, uarm)).normalized()
	_hip_half = absf(rd.joint_offset("thighL", "pelvis").x)
	var pelvis =  rd.body("pelvis").global_position
	_height0 = maxf(0.5, pelvis.y - _ground_under(pelvis))
	var f0 =  rd.body("pelvis").global_basis.z
	f0.y = 0.0
	if f0.length() > 0.2:
		_air_fwd = f0.normalized()
	_face = _air_fwd
	_face0 = _air_fwd
	_phase = randf() * TAU
	rd.set_legs_collide(false)





func hit(impulse: float, dir: Vector3, dip =  true) -> void :
	var back =  1.0
	if dir.length() > 0.001:
		var d =  Vector3(dir.x, 0.0, dir.z)
		if d.length() > 0.001:
			back = lerpf(1.0, p.stagger_back_k, clampf( - d.normalized().dot(_face), 0.0, 1.0))
	severity = clampf(severity + impulse * back / p.stagger_severity_ref, 0.0, 1.0)
	if dip:
		_hit_t = _t


func give_up(why: String) -> void :
	if _give_up < 0.0:
		_give_up = _t
		_give_steps = steps
		_why = why



func tick(dt: float, strength: float, air =  false) -> int:
	_t += dt
	var cm: Array = rd.center_of_mass()
	var com: Vector3 = cm[0]
	var vel: Vector3 = cm[1]
	var pelvis =  rd.body("pelvis")
	var contact =  {}
	var ground_sum =  0.0
	var off_ground =  true
	var clear =  true
	var ray_clear =  true
	var rays =  {}
	_ground_hi = - INF
	for side in SIDES:
		var foot =  rd.body("foot" + side)
		var ray_g =  _ground_under(foot.global_position)
		_foot_n[side] = _last_n
		rays[side] = ray_g
		var gy =  _foot_ground(foot, ray_g)
		ray_clear = ray_clear and foot.global_position.y - _foot_half - ray_g > FALL_GAP
		ground_sum += gy
		_ground_hi = maxf(_ground_hi, gy)
		var gap =  foot.global_position.y - _foot_half - gy
		contact[side] = gap < p.stagger_contact
		off_ground = off_ground and gap > AIR_GAP
		clear = clear and gap > FALL_GAP
	_clear = clear
	for side in SIDES:
		_hang[side] = not contact[side] and float(rays[side]) < _ground_hi - DROP_H
	_ray_clear = ray_clear
	_vy = vel.y
	_falling = clear and vel.y < - FALL_V
	_land_grace = maxf(0.0, _land_grace - dt)
	_held = rd.held()
	if _held:
		_held_t += dt
		_lift_t = _lift_t + dt if clear else 0.0
		_drag_t = _drag_t + dt if rd.grip_strain >= 1.0 else 0.0
		if _lift_t > p.stagger_lift_time or _drag_t > p.stagger_drag_time:
			debug["why"] = "lifted" if _lift_t > p.stagger_lift_time else "dragged"
			return Result.FELL
	else:
		_lift_t = 0.0
		_drag_t = 0.0
	if _air_t > 0.0:
		if clear:
			_air_clear = true
		if clear or ( not _air_clear and _over_drop()):
			return _tick_air(dt, strength, vel)
		var hard =  _fall_v >= LAND_SPEED and _air_clear
		_air_t = 0.0
		_fall_v = 0.0
		_stall = 0.0
		_air_clear = false
		if hard:
			debug["why"] = "hard landing"
			return Result.FELL
		_land_grace = p.stagger_land_grace
	elif clear and not _held and (air or off_ground or vel.y < - AIR_DROP_V):
		_air_clear = true
		return _tick_air(dt, strength, vel)
	var fwd =  _facing(pelvis)
	if fwd.length() < 0.2:
		return _tick_air(dt, strength, vel) if _dropping(air) else Result.FELL
	fwd = fwd.normalized()
	_air_fwd = fwd
	var a_left =  Vector3.UP.cross(fwd)
	var flat_v =  Vector3(vel.x, 0.0, vel.z)
	var spd =  flat_v.length()
	_on = posture != null and posture.active()
	_steer(dt, flat_v)
	var face =  _face
	var left =  Vector3.UP.cross(face)
	var heading =  Basis(left, Vector3.UP, face).get_rotation_quaternion()

	var ground =  ground_sum / SIDES.size()
	var height =  pelvis.global_position.y - ground
	var ahead =  com + flat_v * p.stagger_look_ahead
	ahead.y = ground
	_com_flat = Vector3(com.x, ground, com.z)
	_h = maxf(0.3, com.y - ground)
	_cap = _com_flat + flat_v * _ipm_time(_h, spd)
	_reacting = _t < p.stagger_react_time and spd > p.stagger_step_speed and not never_steady
	_grade = _downhill(com, flat_v)
	_brake = never_steady or steps >= _carry_steps() or _grade > p.stagger_grade_brake or _weak_side() != ""
	if spd > 0.05:
		_lean_dir = flat_v / spd
	_lean = move_toward(_lean, _lean_want(flat_v), deg_to_rad(p.stagger_lean_rate) * dt)
	for side in SIDES:
		if float(_absorb[side]) >= 0.0:
			_absorb[side] = float(_absorb[side]) + dt
			if float(_absorb[side]) > p.stagger_absorb_time * 3.0:
				_absorb[side] = -1.0



	if _on:
		_posture_ups(left, face)
	var tilt =  rad_to_deg(pelvis.global_basis.y.angle_to(_up_pelvis if _on else Vector3.UP))
	var chest_tilt =  rad_to_deg(rd.body("chestU").global_basis.y.angle_to(_up_chest if _on else Vector3.UP))
	var mid =  (rd.body("footL").global_position + rd.body("footR").global_position) * 0.5
	var lean_r =  _beyond_feet(com, flat_v) / _h
	var leaving =  spd > p.stagger_step_speed
	debug = {"height": height / _height0, "tilt": tilt, "chest_tilt": chest_tilt, 
		"ahead": Vector2((ahead - mid).dot(left), (ahead - mid).dot(face)), 
		"speed": spd, "contact": contact.duplicate(), "react": _reacting, 
		"severity": severity, "brake": _brake, "lean": lean_r, "legs": _legs_k(), "why": _why, 
		"face": rad_to_deg(_face0.signed_angle_to(face, Vector3.UP)), "act": rad_to_deg(_face0.signed_angle_to(fwd, Vector3.UP))}
	var upright =  tilt < p.stagger_low_tilt and chest_tilt < p.stagger_low_tilt * 1.3 and not never_steady
	var low =  height < _height0 * p.stagger_fall_height
	_low_t = _low_t + dt if low else 0.0
	var floor_h =  p.stagger_low_height if upright or _land_grace > 0.0 else p.stagger_fall_height
	var sunk =  height < _height0 * floor_h or (low and upright and _low_t > p.stagger_low_time and _land_grace <= 0.0)
	var over =  tilt > p.stagger_fall_tilt or chest_tilt > p.stagger_fall_tilt * 1.2
	var limit =  steps > p.stagger_max_steps or _t - _held_t > p.stagger_max_time
	if over or limit or (_give_up >= 0.0 and _t - _give_up > p.stagger_give_up_time):
		if _dropping(air):
			return _tick_air(dt, strength, vel)
		var tipped =  over or sunk or _give_up >= 0.0
		if not tipped and not never_steady and (contact["L"] or contact["R"]) and spd < p.stagger_steady_speed * 3.0 and tilt < p.stagger_steady_tilt * 1.5 and _t - _held_t < p.stagger_max_time + 1.0:
			debug["why"] = "timed out standing"
			return Result.STEADY
		debug["why"] = "%s tilt %.0f chest %.0f height %.2f steps %d t %.1f" % [_why, tilt, chest_tilt, height / _height0, steps, _t]
		return Result.FELL
	if _give_up < 0.0:
		var why =  ""
		if tilt > p.stagger_give_tilt or chest_tilt > p.stagger_give_tilt * 1.35:
			why = "tipped"
		elif sunk:
			why = "sunk"
		elif lean_r > p.stagger_abort_lean and leaving and not _on and swing.is_empty() and not never_steady:
			why = "leaned out"
		elif _failing >= 2 and not never_steady:
			why = "steps failed"
		elif _legs_k() * _tone("legs") < p.stagger_legs_gone and not never_steady:
			why = "legs gone"
		if why != "":
			if _dropping(air):
				return _tick_air(dt, strength, vel)
			_give_up = _t
			_give_steps = steps
			_why = why

	if swing.is_empty():
		_double_t += dt
		var standing: Array = SIDES.filter( func(s): return contact[s])
		var inside =  _inside(ahead, standing if not standing.is_empty() else SIDES, fwd, a_left)
		var moving =  spd > p.stagger_step_speed and (spd > p.stagger_drift_speed or not inside or never_steady)
		if _on and posture.no_step > 0.0:


			inside = _inside(_com_flat, standing if not standing.is_empty() else SIDES, fwd, a_left)
			moving = false
		elif _on and posture.hold:



			moving = false
		var go =  ( not inside or moving) and _double_t >= (0.0 if moving else p.stagger_min_double)
		if go and _reacting and not _urgent():
			go = false
		if go and _give_up >= 0.0 and steps > _give_steps:
			go = false
		var closing =  false
		if not go and inside and not moving and standing.size() == 2 and _double_t >= p.stagger_min_double\
		and _apart() > p.stagger_apart_restep and not (_on and posture.no_step > 0.0) and not never_steady and _give_up < 0.0:
			go = true
			closing = true
		if go:
			go = _start_step(com, flat_v, face, left, heading, closing, not inside)
		if go:
			_steady_t = 0.0
		elif _on and posture.hold and inside and not moving and _planted(standing):


			_held_t += dt
			_steady_t = 0.0
		elif inside and not moving and spd < p.stagger_steady_speed\
		and tilt < p.stagger_steady_tilt and height > _height0 * p.stagger_steady_height\
		and _planted(standing) and _give_up < 0.0:
			_steady_t += dt
			if _steady_t >= p.stagger_steady_time and not never_steady:
				return Result.STEADY
		else:
			_steady_t = 0.0
	else:
		_swing_t += dt
		if _off_t < 0.0 and ( not contact[swing] or _swing_t >= (p.stagger_unload_max if spd > p.stagger_drift_speed else p.stagger_unload_slow)):
			_off_t = _swing_t
		var s =  _swing_s()
		if s < 0.85:
			_land = _step_target(swing, flat_v, face, left, heading, s)



		var other =  "R" if swing == "L" else "L"
		var sideways =  absf(flat_v.dot(a_left)) > absf(flat_v.dot(fwd)) * p.stagger_sideways
		if not _lifted and not _closing and contact[swing] and not contact[other] and s < 0.5 and not sideways:
			swing = other
			_swing_t = 0.0
			_off_t = -1.0
			_lift_from = rd.joint_position("foot" + swing)
			_land = _step_target(swing, flat_v, face, left, heading, 0.0)
		_lifted = _lifted or not contact[swing]
		var left_d =  _flat(rd.joint_position("foot" + swing)).distance_to(_flat(_land))
		var near =  left_d < NEAR_LAND
		var there =  left_d < maxf(NEAR_LAND, _flat(_lift_from).distance_to(_flat(_land)) * p.stagger_land_left)
		if (_lifted and contact[swing] and ((s > p.stagger_land_s and there) or s > 1.0 or (s > 0.45 and near))) or s > 1.5:
			_touchdown(com, flat_v)

	if impact and steps >= p.heavy_slump_steps:
		_slump = p.heavy_slump_drop if _slump < 0.0 else _slump + p.heavy_slump_rate * dt
	_pose(heading, face, left, com, flat_v)
	_strengths(strength)
	var up_k =  0.0 if _give_up >= 0.0 else strength * _slump_k() * _tone("upright") * _step_k() * (p.stagger_react_upright if _reacting else 1.0)
	_stay_upright(dt, contact, up_k, flat_v, _h)
	_yaw(dt, contact, strength * _step_k())
	for side in SIDES:
		rd.set_friction("foot" + side, p.stagger_swing_friction if side == swing else p.stagger_stance_friction)
	return Result.STAGGERING




func _posture_ups(left: Vector3, fwd: Vector3) -> void :
	var q_hip =  _lean_q() * Quaternion(left, deg_to_rad(posture.hip))
	_up_pelvis = q_hip * Vector3.UP
	_up_chest = q_hip * Quaternion(Vector3.UP, deg_to_rad(posture.twist))\
	* Quaternion(left, deg_to_rad(posture.flex)) * Quaternion(fwd, deg_to_rad( - posture.side)) * Vector3.UP



func release() -> void :
	rd.pose_override.clear()
	rd.set_legs_collide(true)
	for side in SIDES:
		rd.set_friction("foot" + side, Ragdoll.FRICTION)
	rd.set_response(rd.bodies.keys(), Ragdoll.MUSCLE_RESPONSE)




func _steer(dt: float, flat_v: Vector3) -> void :
	var spd =  flat_v.length()
	if spd < p.stagger_turn_speed or never_steady or (_on and (posture.hold or posture.no_step > 0.0)):
		return
	var a =  _face0.signed_angle_to(flat_v / spd, Vector3.UP)
	if absf(a) > deg_to_rad(150.0):
		if _turn_sign == 0.0:
			_turn_sign = signf(a) if absf(a) < PI - 0.05 else (1.0 if randf() < 0.5 else -1.0)
		a = absf(a) * _turn_sign
	var lim =  deg_to_rad(p.stagger_turn_max)
	var want =  _face0.rotated(Vector3.UP, clampf(a, - lim, lim))
	var k =  clampf((spd - p.stagger_turn_speed) / p.stagger_turn_speed, 0.0, 1.0)
	var d =  _face.signed_angle_to(want, Vector3.UP)
	var rate =  deg_to_rad(p.stagger_turn_rate) * k * dt
	_face = _face.rotated(Vector3.UP, clampf(d, - rate, rate)).normalized()


func _lean_want(flat_v: Vector3) -> float:
	var spd =  flat_v.length()
	if _brake or spd < p.stagger_step_speed or never_steady:
		return 0.0
	var mx =  p.stagger_lean_back if flat_v.dot(_face) < 0.0 else p.stagger_lean_fwd
	return deg_to_rad(minf(mx, spd * p.stagger_lean_per_speed))


func _carry_steps() -> int:
	return int(round(severity * p.stagger_carry_max))


func _step_k() -> float:
	var red =  lerpf(p.stagger_per_step, p.stagger_per_step_hard, severity)
	var full =  int(round(lerpf(float(p.stagger_steps_full), float(p.stagger_steps_full_hard), severity)))
	return pow(red, maxi(0, steps - full))


func _legs_k() -> float:
	var k =  _step_k()
	if _hit_t >= 0.0 and _t - _hit_t < p.stagger_hit_dip_time:
		k *= 1.0 - p.stagger_hit_leg_dip
	if _give_up >= 0.0:
		k *= lerpf(1.0, p.stagger_give_up_legs, clampf((_t - _give_up) / p.stagger_give_up_time, 0.0, 1.0))
	return k


func _downhill(com: Vector3, flat_v: Vector3) -> float:
	var spd =  flat_v.length()
	if spd < p.stagger_step_speed:
		return 0.0
	var vd =  flat_v / spd
	return (_ground_under(com - vd * 0.5) - _ground_under(com + vd * 0.5))


func _beyond_feet(com: Vector3, flat_v: Vector3) -> float:
	if flat_v.length() < 0.05:
		return 0.0
	var vd =  flat_v.normalized()
	var front =  - INF
	for side in SIDES:
		front = maxf(front, rd.body("foot" + side).global_position.dot(vd))
	return maxf(0.0, com.dot(vd) - front)






func _start_step(com: Vector3, flat_v: Vector3, face: Vector3, left: Vector3, heading: Quaternion, 
		closing =  false, need =  true) -> bool:
	var lateral =  flat_v.dot(left)
	var d =  {}
	for side in SIDES:
		d[side] = _flat(rd.body("foot" + side).global_position).distance_to(_flat(com))
	var pick =  ""
	_closing = false
	_step_t = lerpf(p.stagger_step_time, p.stagger_step_time_fast, clampf(flat_v.length() / p.stagger_step_fast_speed, 0.0, 1.0))
	if closing:
		pick = "L" if d["L"] > d["R"] else "R"
	else:
		var go =  {}
		for side in SIDES:
			go[side] = _flat(_step_target(side, flat_v, face, left, heading, 0.0)).distance_to(_flat(rd.joint_position("foot" + side)))
		var weak =  _weak_side()
		if weak != "" and float(go[weak]) > float(go["R" if weak == "L" else "L"]) * 0.5:
			pick = weak
		elif absf(float(go["L"]) - float(go["R"])) > p.stagger_load_margin * 2.5:
			pick = "L" if float(go["L"]) > float(go["R"]) else "R"
		elif _last != "":
			pick = "R" if _last == "L" else "L"
		else:
			pick = "L" if signf(lateral) == _out["L"] else "R"
	_closing = closing
	var target =  _step_target(pick, flat_v, face, left, heading, 0.0)
	var reach =  _flat(target).distance_to(_flat(rd.joint_position("foot" + pick)))
	var moving =  flat_v.length() > p.stagger_step_speed
	if not closing and not never_steady and not moving and reach < p.stagger_step_min * (0.5 if need else 1.0):
		_closing = false
		return false
	swing = pick
	_last = pick
	_absorb[swing] = -1.0
	_swing_t = 0.0
	_off_t = -1.0
	_lifted = false
	_lift_from = rd.joint_position("foot" + swing)
	_land = target
	return true


func _touchdown(com: Vector3, flat_v: Vector3) -> void :
	var spd =  flat_v.length()
	if not _closing:
		_absorb[swing] = 0.0
		_absorb_k[swing] = clampf(spd / p.stagger_absorb_speed, 0.0, 1.0)
		if spd > p.stagger_fail_speed:
			var vd =  flat_v / spd
			var ahead =  (com - rd.joint_position("foot" + swing)).dot(vd)
			var pitch =  rd.body("chestU").angular_velocity.dot(Vector3.UP.cross(vd))
			_failing = _failing + 1 if ahead > p.stagger_fail_ahead and pitch > deg_to_rad(p.stagger_fail_pitch) else 0
		else:
			_failing = 0
	swing = ""
	_closing = false
	steps += 1
	_double_t = 0.0


func _swing_s() -> float:
	return 0.0 if _off_t < 0.0 else (_swing_t - _off_t) / _step_t


func _weak_side() -> String:
	var a =  float(rd.strength.get("shinL", 0.0))
	var b =  float(rd.strength.get("shinR", 0.0))
	if a < b * p.stagger_weak_ratio:
		return "L"
	if b < a * p.stagger_weak_ratio:
		return "R"
	return ""


func _ipm_time(h: float, v: float) -> float:
	var g =  9.81
	return sqrt(h / g + v * v / (4.0 * g * g))


func _urgent() -> bool:
	for side in SIDES:
		if _flat(rd.body("foot" + side).global_position).distance_to(_flat(_cap)) < p.stagger_step_max:
			return false
	return true


func _apart() -> float:
	var a =  _flat(rd.body("footL").global_position)
	var b =  _flat(rd.body("footR").global_position)
	return a.distance_to(b) - _hip_half * 2.0


func _absorb_stretch(side: String) -> float:
	var t: float = _absorb[side]
	var k: float = _absorb_k[side]
	if t < 0.0 or k <= 0.0:
		return 1.0
	var tt =  p.stagger_absorb_time
	var a =  smoothstep(0.0, tt, t) if t < tt else 1.0 - smoothstep(tt, tt * 3.0, t)
	return lerpf(1.0, p.stagger_absorb_stretch / p.stagger_leg_stretch, a * k)


func _reach_cap(delta: Vector3, face: Vector3, left: Vector3) -> Vector3:
	var n =  delta.length()
	if n < 0.001:
		return delta
	var cf =  delta.dot(face) / n
	var cs =  delta.dot(left) / n
	var a =  p.stagger_step_max if cf > 0.0 else p.stagger_step_back_max
	var b =  p.stagger_step_side_max
	var lim =  1.0 / sqrt((cf / a) * (cf / a) + (cs / b) * (cs / b))
	return delta.limit_length(lim)





func _step_target(side: String, flat_v: Vector3, face: Vector3, left: Vector3, heading: Quaternion, s: float) -> Vector3:
	var other =  "R" if side == "L" else "L"
	var sign: float = _out[side]
	var st =  rd.body("foot" + other).global_position
	var centre: Vector3
	if _closing:
		centre = _on_level(st + left * sign * maxf(p.stagger_step_width, _hip_half * 2.0), st, left, sign)
	else:
		var gain =  (1.0 if never_steady else p.stagger_brake_gain) if _brake else p.stagger_carry_gain
		var rem =  _step_t * (1.0 - clampf(s, 0.0, 1.0)) * p.stagger_predict
		centre = _com_flat + flat_v * rem + flat_v * _ipm_time(_h, flat_v.length()) * gain + left * sign * _hip_half
		var delta =  centre - st
		delta.y = 0.0
		var across =  delta.dot(left) * sign
		if across < p.stagger_step_width:
			delta += left * sign * (p.stagger_step_width - across)
		delta = _reach_cap(delta, face, left)
		var level =  _on_level(st + delta, st, left, sign)
		if level.distance_to(st + delta) > 0.01 and not _brake:
			_brake = true
			delta = (_com_flat + flat_v * _ipm_time(_h, flat_v.length()) * p.stagger_brake_gain + left * sign * _hip_half) - st
			delta.y = 0.0
			level = _on_level(st + _reach_cap(delta, face, left), st, left, sign)
		centre = level
	var off: Vector3 = heading * (_ankle_off[side] as Vector3)
	var ankle =  centre + Vector3(off.x, 0.0, off.z)
	ankle.y = _ground_under(centre) + _ankle_h
	_land_n = _last_n
	return ankle




func _pose(heading: Quaternion, fwd: Vector3, left: Vector3, com: Vector3, flat_v: Vector3) -> void :
	var want =  {}
	var pelvis =  rd.body("pelvis")
	var lean_q =  Quaternion(Vector3.UP.cross(_lean_dir).normalized(), _lean) if _lean > 0.0 else Quaternion.IDENTITY
	want["pelvis"] = lean_q * heading * rd.rest_rotation("pelvis")
	var give =  clampf((_t - _give_up) / p.stagger_give_up_time, 0.0, 1.0) if _give_up >= 0.0 else 0.0




	var along =  flat_v.dot(fwd)
	var bend =  0.0
	if p.stagger_bend_forward_always:
		bend = clampf(absf(along) * p.stagger_bend_per_speed, 0.0, p.stagger_bend_fwd if along > 0.0 else p.stagger_bend_back)
	else:
		bend = clampf(along * p.stagger_bend_per_speed, - p.stagger_bend_back, p.stagger_bend_fwd)
	bend += GIVE_BEND * give
	var side_bend =  clampf(flat_v.dot(left) * p.stagger_bend_per_speed, - p.stagger_bend_back, p.stagger_bend_back)
	var chest_lean: Quaternion
	if _on:
		chest_lean = _posture_trunk(want, heading, fwd, left, bend, side_bend)
	else:
		for i in range(SPINE.size()):
			var k =  float(i + 1) / SPINE.size()
			var lean =  Quaternion(left, deg_to_rad(bend * k)) * Quaternion(fwd, deg_to_rad( - side_bend * k))
			want[SPINE[i]] = lean_q * lean * heading * rd.rest_rotation(SPINE[i])
		chest_lean = lean_q * Quaternion(left, deg_to_rad(bend)) * Quaternion(fwd, deg_to_rad( - side_bend))
		for part in ["neck", "head"]:
			want[part] = chest_lean * heading * rd.rest_rotation(part)


	var basis =  Basis(want["pelvis"] as Quaternion)
	var support =  Vector3.ZERO
	var stance =  0
	for side in SIDES:
		if side != swing:
			support += rd.body("foot" + side).global_position
			stance += 1
	support /= maxi(1, stance)
	var weak =  clampf((p.stagger_weak_from - _legs_k()) / p.stagger_weak_from, 0.0, 1.0)
	var vd =  flat_v.normalized() if flat_v.length() > 0.05 else fwd
	for side in SIDES:
		var hip: Vector3 = pelvis.global_position + basis * rd.joint_offset("thigh" + side, "pelvis")
		var ankle: Vector3
		var leg_q =  heading
		var leg_fwd =  fwd
		if side == swing:
			var s =  clampf(_swing_s(), 0.0, 1.0)

			ankle = _lift_from.lerp(_land, s * (2.0 - s))
			var lift =  minf(1.0, _swing_t / 0.08) * (1.0 - smoothstep(LIFT_DOWN, 1.0, s))
			ankle.y = lerpf(_lift_from.y, _land.y, s) + p.stagger_step_lift * lift


			var st =  rd.joint_position("foot" + ("R" if side == "L" else "L"))
			var sign: float = _out[side]
			var across =  (ankle - st).dot(left) * sign
			if across < p.stagger_step_width:
				ankle += left * sign * (p.stagger_step_width - across)
			if _swing_s() > 1.0:

				ankle.y -= minf(0.1, (_swing_s() - 1.0) * _step_t * 0.5)
		else:
			ankle = rd.joint_position("foot" + side)
			if p.stagger_stance_twist > 0.0:
				leg_q = _foot_heading(side, fwd)
				leg_fwd = leg_q * Vector3.BACK
			var off =  com - support
			off.y = 0.0
			var lean_k =  0.0 if _reacting or not _brake else p.stagger_ankle_lean
			var line =  (hip - ankle) - off * lean_k
			var stretch =  lerpf(p.stagger_stance_stretch, p.stagger_weak_stretch, weak) * _absorb_stretch(side)
			if not _brake and _give_up < 0.0 and (com - ankle).dot(vd) > p.stagger_push_off:
				stretch = maxf(stretch, p.stagger_leg_stretch)
			if _on and posture.knee > 0.0:


				stretch = minf(stretch, cos(deg_to_rad(posture.knee) * 0.5))
			hip = ankle + line.normalized() * (_l1[side] + _l2[side]) * stretch
		_leg(want, side, hip, ankle, leg_q, leg_fwd)
		if side == swing:
			var toe =  Quaternion(left, deg_to_rad( - p.stagger_swing_toe))
			var s_land =  smoothstep(0.7, 1.0, _swing_s())
			want["foot" + side] = toe.slerp(_flat_q(_land_n), s_land) * heading * rd.rest_rotation("foot" + side)
		else:
			want["foot" + side] = _flat_q(_foot_n[side]) * (want["foot" + side] as Quaternion)


	_arms(want, chest_lean, heading, fwd, left, clampf(flat_v.length() / p.stagger_arm_speed, 0.0, 1.0), give)




	_apply(want)


func _foot_heading(side: String, face: Vector3) -> Quaternion:
	var q =  rd.body("foot" + side).global_basis.get_rotation_quaternion() * rd.rest_rotation("foot" + side).inverse()
	var f =  q * Vector3.BACK
	f.y = 0.0
	if f.length() < 0.2:
		f = face
	f = f.normalized()
	var d =  face.signed_angle_to(f, Vector3.UP)
	var lim =  deg_to_rad(TWIST_MAX)
	if absf(d) > lim:
		f = face.rotated(Vector3.UP, clampf(d, - lim, lim))
	return Basis(Vector3.UP.cross(f), Vector3.UP, f).get_rotation_quaternion()


func airborne() -> bool:
	return _air_t > 0.0


func _dropping(_air: bool) -> bool:
	if _t - _held_t > p.stagger_max_time:
		return false
	return _clear or _over_drop() or (_ray_clear and _vy < - FALL_V)


func _on_level(centre: Vector3, st: Vector3, left: Vector3, sign: float) -> Vector3:
	var floor_y =  _foot_ground(rd.body("foot" + ("R" if sign == _out["L"] else "L")))
	if _ground_under(centre) >= floor_y - DROP_H:
		return centre
	var delta =  centre - st
	delta.y = 0.0
	var back =  delta.normalized() * LEVEL_BACK if delta.length() > LEVEL_BACK else Vector3.ZERO
	for width in [p.stagger_step_width, LEVEL_WIDTH]:
		for k in range(1, 6):
			var c =  st + delta * (1.0 - 0.2 * k)
			var across =  (c - st).dot(left) * sign
			if across < width:
				c += left * sign * (float(width) - across)
			if _ground_under(c) >= floor_y - DROP_H:
				return c - back
	var ahead =  left.cross(Vector3.UP)
	for off in LEVEL_ALONG:
		var c =  st + ahead * float(off) + left * sign * LEVEL_WIDTH
		if _ground_under(c) >= floor_y - DROP_H:
			return c
	return st + left * sign * LEVEL_WIDTH


func _planted(standing: Array) -> bool:
	if standing.size() == 2:
		return true
	return standing.size() == 1 and _hang["R" if standing[0] == "L" else "L"]


func _over_drop() -> bool:
	return _ground_under(rd.body("chestU").global_position) < _ground_hi - DROP_H


func _foot_ground(foot: DollPart, ray_g =  - INF) -> float:
	var gy =  ray_g if ray_g > - INF else _ground_under(foot.global_position)
	if _foot_q == null:
		var box =  BoxShape3D.new()
		box.size = (DollGeometry.PARTS["footL"].size as Vector3) * Vector3(0.9, 1.0, 0.9)
		_foot_q = PhysicsShapeQueryParameters3D.new()
		_foot_q.shape = box
		_foot_q.motion = Vector3.DOWN * FOOT_PROBE
		_foot_q.collision_mask = 1
		_foot_q.exclude = rd.rids()
	_foot_q.transform = foot.global_transform
	var hit =  rd.get_world_3d().direct_space_state.cast_motion(_foot_q)
	if hit[0] < 1.0:
		gy = maxf(gy, foot.global_position.y - _foot_half - hit[0] * FOOT_PROBE)
	return gy


func _tick_air(dt: float, strength: float, vel: Vector3) -> int:
	_stall = _stall + dt if vel.y > - AIR_DROP_V else 0.0
	if _t - _held_t > p.stagger_max_time or _stall > STALL_T:
		debug["why"] = "air stall %.2f" % _stall if _stall > STALL_T else "air time"
		return Result.FELL
	_air_t += dt
	_fall_v = maxf(_fall_v, - vel.y)
	swing = ""
	var pelvis =  rd.body("pelvis")
	var fwd =  pelvis.global_basis.z
	fwd.y = 0.0
	if fwd.length() >= 0.2:
		_air_fwd = fwd.normalized()
	fwd = _air_fwd
	var left =  Vector3.UP.cross(fwd)
	var heading =  Basis(left, Vector3.UP, fwd).get_rotation_quaternion()
	var want =  {}
	want["pelvis"] = heading * rd.rest_rotation("pelvis")
	for i in range(SPINE.size()):
		var k =  float(i + 1) / SPINE.size()
		want[SPINE[i]] = Quaternion(left, deg_to_rad(AIR_BEND * k)) * heading * rd.rest_rotation(SPINE[i])
	var chest_lean =  Quaternion(left, deg_to_rad(AIR_BEND))
	want["neck"] = chest_lean * Quaternion(left, deg_to_rad(AIR_TUCK * 0.5)) * heading * rd.rest_rotation("neck")
	want["head"] = chest_lean * Quaternion(left, deg_to_rad(AIR_TUCK)) * heading * rd.rest_rotation("head")
	var basis =  Basis(want["pelvis"] as Quaternion)
	var down =  Vector3.DOWN * cos(deg_to_rad(AIR_HIP)) + fwd * sin(deg_to_rad(AIR_HIP))
	for side in SIDES:
		var hip: Vector3 = pelvis.global_position + basis * rd.joint_offset("thigh" + side, "pelvis")
		var ph =  TAU * PEDAL_HZ * _t + _phase + (0.0 if side == "L" else PI)
		var reach =  (float(_l1[side]) + float(_l2[side])) * PEDAL_REACH
		var ankle =  hip + down * reach + (fwd * sin(ph) + Vector3.UP * cos(ph)) * PEDAL_R
		_leg(want, side, hip, ankle, heading, fwd)
	_arms(want, chest_lean, heading, fwd, left, 1.0)
	_apply(want)
	_strengths(strength * AIR_TONE)
	return Result.STAGGERING


func _arms(want: Dictionary, chest_lean: Quaternion, heading: Quaternion, fwd: Vector3, left: Vector3, k: float, give =  0.0) -> void :
	var w =  TAU * p.stagger_windmill_hz * _t + _phase
	for side in SIDES:
		var sign: float = _out[side]
		var ph =  w + (0.0 if side == "L" else PI)
		var counter =  0.0
		if not swing.is_empty():
			counter = p.stagger_arm_counter * k * (1.0 if side != swing else -0.5)
		var spin =  p.stagger_windmill * k * (1.0 - give)
		var abduct =  deg_to_rad(p.stagger_arm_out * (0.3 + 0.7 * k) + spin * sin(ph))
		var raise =  deg_to_rad(lerpf(p.stagger_arm_forward * (0.3 + 0.7 * k) + counter, GIVE_ARMS, give) + spin * cos(ph))
		var swing_q =  Quaternion(fwd, abduct * sign) * Quaternion(left, - raise)
		var uarm: String = "uarm" + side
		var q_uarm: Quaternion = chest_lean * swing_q * heading * rd.rest_rotation(uarm)
		want[uarm] = q_uarm
		var arm_dir: Vector3 = q_uarm * rd.rest_rotation(uarm).inverse() * (_dir[uarm] as Vector3)
		var axis =  arm_dir.cross(fwd)
		var elbow =  Quaternion.IDENTITY
		if axis.length() > 0.05:
			elbow = Quaternion(axis.normalized(), deg_to_rad(p.stagger_elbow))
		var q_farm: Quaternion = elbow * q_uarm * rd.rest_rotation(uarm).inverse() * rd.rest_rotation("farm" + side)
		want["farm" + side] = q_farm
		want["hand" + side] = q_farm * rd.rest_rotation("farm" + side).inverse() * rd.rest_rotation("hand" + side)


func _apply(want: Dictionary) -> void :
	var pelvis =  rd.body("pelvis")
	for child in DollRig.PARENT:
		var parent: Quaternion = want[DollRig.PARENT[child]]
		if not swing.is_empty() and child == "thigh" + swing:
			parent = pelvis.global_basis.get_rotation_quaternion()
		rd.pose_override[child] = parent.inverse() * (want[child] as Quaternion)







func _posture_trunk(want: Dictionary, heading: Quaternion, fwd: Vector3, left: Vector3, 
		bend: float, side_bend: float) -> Quaternion:
	var q_hip =  _lean_q() * Quaternion(left, deg_to_rad(posture.hip))
	want["pelvis"] = q_hip * heading * rd.rest_rotation("pelvis")
	var chest =  Quaternion.IDENTITY
	for i in range(SPINE.size()):
		var k =  float(i + 1) / SPINE.size()
		chest = q_hip * Quaternion(Vector3.UP, deg_to_rad(posture.twist * k))\
		* Quaternion(left, deg_to_rad((bend + posture.flex) * k))\
		* Quaternion(fwd, deg_to_rad( - (side_bend + posture.side) * k))
		want[SPINE[i]] = chest * heading * rd.rest_rotation(SPINE[i])
	want["neck"] = chest * Quaternion(left, deg_to_rad(posture.neck * 0.55)) * heading * rd.rest_rotation("neck")
	want["head"] = chest * Quaternion(left, deg_to_rad(posture.neck)) * heading * rd.rest_rotation("head")
	if posture.look_k > 0.0:





		var frame =  Basis(chest * heading)
		var to =  frame.inverse() * (posture.look - rd.body("head").global_position)
		if to.length() > 0.05 and to.z > 0.0:
			var k =  clampf(posture.look_k, 0.0, 1.0)
			var lim =  deg_to_rad(LOOK_MAX)
			var yaw =  clampf(atan2(to.x, to.z), - lim, lim) * k
			var nod =  clampf(atan2( - to.y, Vector2(to.x, to.z).length()), - lim, lim) * k
			var c_up =  frame * Vector3.UP
			var c_left =  frame * Vector3.RIGHT
			var turn =  Quaternion(c_up.normalized(), yaw) * Quaternion(c_left.normalized(), nod)
			want["neck"] = Quaternion.IDENTITY.slerp(turn, 0.5) * (want["neck"] as Quaternion)
			want["head"] = turn * (want["head"] as Quaternion)
	return chest




func _leg(want: Dictionary, side: String, hip: Vector3, ankle: Vector3, heading: Quaternion, fwd: Vector3) -> void :
	var thigh: String = "thigh" + side
	var shin: String = "shin" + side
	var foot: String = "foot" + side
	var l1: float = _l1[side]
	var l2: float = _l2[side]
	var v =  ankle - hip
	var d =  clampf(v.length(), 0.1, (l1 + l2) * 0.999)
	var u =  v.normalized() if v.length() > 0.001 else Vector3.DOWN
	var bend =  fwd - u * fwd.dot(u)
	bend = bend.normalized() if bend.length() > 0.01 else Vector3.UP.cross(u).normalized()
	var a =  (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var knee =  hip + u * a + bend * sqrt(maxf(0.0, l1 * l1 - a * a))
	var reach =  hip + u * d
	want[thigh] = Quaternion(heading * (_dir[thigh] as Vector3), (knee - hip).normalized())\
	* (heading * rd.rest_rotation(thigh))
	want[shin] = Quaternion(heading * (_dir[shin] as Vector3), (reach - knee).normalized())\
	* (heading * rd.rest_rotation(shin))
	want[foot] = heading * rd.rest_rotation(foot)








func _stay_upright(dt: float, contact: Dictionary, strength: float, flat_v =  Vector3.ZERO, h =  1.0) -> void :
	var feet: Array = SIDES.filter( func(s): return contact[s] and s != swing)
	if feet.is_empty() or p.stagger_upright <= 0.0 or strength <= 0.0:
		return
	var total =  Vector3.ZERO
	var lean_up =  Vector3.UP
	if _lean > 0.0:
		lean_up = Vector3.UP.rotated(Vector3.UP.cross(_lean_dir).normalized(), _lean)
	for part in ["pelvis", "chestU"]:
		var share: float = p.stagger_upright_chest if part == "chestU" else 1.0 - p.stagger_upright_chest
		var b =  rd.body(part)
		var up =  b.global_basis.y

		var aim =  lean_up
		if _on:
			aim = _up_chest if part == "chestU" else _up_pelvis
		var axis =  up.cross(aim)
		var tilt =  axis.normalized() * up.angle_to(aim) if axis.length() > 0.0001 else Vector3.ZERO
		var spin =  b.angular_velocity
		spin -= Vector3.UP * spin.dot(Vector3.UP)
		var tau =  (tilt * p.stagger_upright - spin * p.stagger_upright_damp) * share * strength
		tau = tau.limit_length(p.stagger_upright_max * share * strength)
		b.apply_torque_impulse(tau * dt)
		total += tau
	if p.stagger_vt > 0.0 and not never_steady and _brake:
		var vt =  (Vector3.UP.cross( - flat_v * p.stagger_vt) * h).limit_length(p.stagger_vt_max) * strength
		rd.body("pelvis").apply_torque_impulse(vt * (1.0 - p.stagger_upright_chest) * dt)
		rd.body("chestU").apply_torque_impulse(vt * p.stagger_upright_chest * dt)
		total += vt
		debug["vt"] = vt.length()
	for side in feet:
		rd.body("foot" + side).apply_torque_impulse( - total * dt / feet.size())
	debug["upright"] = total.length()


func _yaw(dt: float, contact: Dictionary, strength: float) -> void :
	var feet: Array = SIDES.filter( func(s): return contact[s] and s != swing)
	if feet.is_empty() or p.stagger_yaw_k <= 0.0 or strength <= 0.0 or never_steady:
		return
	var pelvis =  rd.body("pelvis")
	var f =  _facing(pelvis)
	if f.length() < 0.2:
		return
	var err =  f.normalized().signed_angle_to(_face, Vector3.UP)
	var wz =  (pelvis.angular_velocity.y + rd.body("chestU").angular_velocity.y) * 0.5
	var tau =  clampf(err * p.stagger_yaw_k - wz * p.stagger_yaw_damp, - p.stagger_yaw_max, p.stagger_yaw_max) * strength
	pelvis.apply_torque_impulse(Vector3.UP * tau * 0.6 * dt)
	rd.body("chestU").apply_torque_impulse(Vector3.UP * tau * 0.4 * dt)
	for side in feet:
		rd.body("foot" + side).apply_torque_impulse(Vector3.DOWN * tau * dt / feet.size())
	debug["yaw"] = tau





func _strengths(strength: float) -> void :
	var k =  _legs_k()
	var legs =  strength * p.stagger_leg_strength * k
	if impact and _t < p.heavy_react_time:
		legs *= 1.0 - p.heavy_leg_weak
	legs *= _slump_k()
	rd.set_strength(LEGS, legs * _tone("legs"))
	rd.set_response(["thighL", "thighR", "shinL", "shinR"], p.stagger_leg_response * lerpf(FLEX_SOFT, 1.0, clampf(k, 0.0, 1.0)))
	rd.set_response(["footL", "footR"], p.stagger_foot_response)
	var upper =  p.heavy_loose_strength if impact and _t < p.heavy_loose_time else 1.0
	rd.set_strength(SPINE, strength * upper * _tone("trunk"))
	rd.set_response(SPINE, p.stagger_spine_response)
	rd.set_strength(["neck", "head"], strength * minf(p.stagger_head_strength, upper) * _tone("head"))
	rd.set_response(["neck", "head"], p.stagger_head_response)
	var loose =  clampf(_t / p.stagger_arm_loose_time, 0.0, 1.0)
	rd.set_strength(ARMS, strength * minf(upper, lerpf(p.stagger_arm_strength_start, p.stagger_arm_strength, loose)) * _tone("arms"))


func _lean_q() -> Quaternion:
	var a =  posture.lean.length()
	if a < 0.01:
		return Quaternion.IDENTITY
	return Quaternion(Vector3.UP.cross(posture.lean / a).normalized(), deg_to_rad(a))


func _tone(group: String) -> float:
	return float(tone.get(group, 1.0))


func _slump_k() -> float:
	return 1.0 if _slump < 0.0 else maxf(0.0, 1.0 - _slump)






func _inside(point: Vector3, feet: Array, fwd: Vector3, left: Vector3) -> bool:
	var lo =  Vector2(INF, INF)
	var hi =  Vector2( - INF, - INF)
	for side in feet:
		var c =  rd.body("foot" + side).global_position
		var local =  Vector2(c.dot(left), c.dot(fwd))
		lo = lo.min(local - Vector2(p.stagger_support_side, p.stagger_support_back))
		hi = hi.max(local + Vector2(p.stagger_support_side, p.stagger_support_front))
	var q =  Vector2(point.dot(left), point.dot(fwd))
	return q.x > lo.x and q.x < hi.x and q.y > lo.y and q.y < hi.y


func _ground_under(at: Vector3) -> float:
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 2.0)
	q.exclude = rd.rids()
	q.collision_mask = 1
	var hit =  rd.get_world_3d().direct_space_state.intersect_ray(q)
	_last_n = (hit.normal as Vector3) if not hit.is_empty() else Vector3.UP
	return (hit.position as Vector3).y if not hit.is_empty() else at.y - 1.0


func _flat_q(n: Vector3) -> Quaternion:
	if n.dot(Vector3.UP) < 0.5:
		return Quaternion.IDENTITY
	var q =  Quaternion(Vector3.UP, n.normalized())
	var a =  q.get_angle()
	var lim =  deg_to_rad(p.stagger_foot_tilt)
	return Quaternion.IDENTITY.slerp(q, lim / a) if a > lim else q


static func _facing(b: Node3D) -> Vector3:
	var bz =  b.global_basis.z
	var f =  Vector3(bz.x, 0.0, bz.z) + b.global_basis.x.cross(Vector3.UP)
	f.y = 0.0
	return f * 0.5


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
