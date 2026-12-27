class_name DollTakeoff
extends RefCounted

enum Result{FLOAT, START_PULL, PULL, CRASHED, READY}

const FLOAT_TIME =  1.0
const PULL_TIME =  1.2
const MAX_TIME =  4.0
const RISE_IN =  0.6
const RISE =  1.6
const GAIN =  2.0
const BRAKE =  25.0
const SETTLE =  0.3
const CALM =  0.7
const SPIN =  0.6
const UPRIGHT =  2.5
const LIMP =  0.35
const CRASH_SPEED =  4.0
const CONTACT =  0.15
const DONE_DEG =  12.0
const DONE_SPEED =  0.6
const TRUNK =  ["pelvis", "waist", "chestL", "chestU"]
const EXTREMITIES =  ["handL", "handR", "footL", "footR"]

var t =  0.0

var _rd: Ragdoll
var _profile: RagdollProfile
var _floor: Callable
var _hover_pelvis =  0.0
var _hold_y =  INF
var _pulling =  false


func _init(ragdoll: Ragdoll, profile: RagdollProfile, floor_y: Callable, hover_pelvis: float) -> void :
	_rd = ragdoll
	_profile = profile
	_floor = floor_y
	_hover_pelvis = hover_pelvis


func pull() -> float:
	return smoothstep(0.0, PULL_TIME, t - FLOAT_TIME)


func tick(dt: float, vigor: float) -> int:
	t += dt
	var parts =  _attached()
	var ground: float = _floor.call()
	var com: Array = _rd.center_of_mass()
	var com_v: Vector3 = com[1]
	if com_v.y < - CRASH_SPEED and _lowest(parts) - ground < CONTACT:
		return Result.CRASHED
	var h =  pull()
	_rd.set_pin(parts, h)
	_rd.set_strength(parts, lerpf(_profile.air_strength * LIMP, _profile.react_strength, h) * vigor)
	_lift(dt, parts, ground, com_v, 1.0 - h)
	if t < FLOAT_TIME:
		return Result.FLOAT
	if not _pulling:
		_pulling = true
		return Result.START_PULL
	if t - FLOAT_TIME < PULL_TIME:
		return Result.PULL
	var calm =  _rd.body("pelvis").linear_velocity.length() < DONE_SPEED
	if (calm and _rd.pose_error(EXTREMITIES) < DONE_DEG) or t >= MAX_TIME:
		return Result.READY
	return Result.PULL


func release() -> void :
	_rd.set_pin(_rd.bodies.keys(), 0.0)


func _lift(dt: float, parts: Array, ground: float, com_v: Vector3, free: float) -> void :
	if free <= 0.0:
		return
	var pelvis_y =  _rd.body("pelvis").global_position.y
	_hold_y = maxf(ground + _hover_pelvis, minf(_hold_y, pelvis_y))
	var rise =  clampf((_hold_y - pelvis_y) * GAIN, - RISE, RISE * smoothstep(0.0, RISE_IN, t))
	var dv =  Vector3(0.0, rise, 0.0) - com_v
	var need =  dv.length()
	var shift =  Vector3.ZERO
	if need > 1e-05:
		shift = dv / need * minf(need, maxf(need * (1.0 - exp( - dt / SETTLE)), BRAKE * dt)) * free
	var calm =  (1.0 - exp( - dt / CALM)) * free
	var spin =  lerpf(1.0, exp( - dt / SPIN), free)
	var base =  com_v + shift
	for part in parts:
		var b =  _rd.body(part)
		var st =  PhysicsServer3D.body_get_direct_state(b.get_rid())
		if st == null:
			continue
		var v =  st.linear_velocity - st.total_gravity * dt * free + shift
		st.linear_velocity = v - (v - base) * calm
		var w =  st.angular_velocity * spin
		if TRUNK.has(part):
			var up =  b.global_basis.y.normalized()
			var axis =  up.cross(Vector3.UP)
			if axis.length() > 0.0001:
				w += (axis.normalized() * atan2(axis.length(), up.dot(Vector3.UP)) * UPRIGHT - w) * calm
		st.angular_velocity = w


func _attached() -> Array:
	var out =  []
	for part in _rd.bodies:
		if _rd.is_dynamic(part) and not _rd.free_parts.has(part) and not _rd.gone_parts.has(part):
			out.append(part)
	return out


func _lowest(parts: Array) -> float:
	var low =  INF
	for part in parts:
		low = minf(low, _rd.body(part).global_position.y)
	return low
