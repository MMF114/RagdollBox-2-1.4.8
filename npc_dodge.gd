class_name NpcDodge
extends RefCounted

const CHECK =  0.1
const SEE =  30.0
const MIN_SPEED =  2.5
const AHEAD =  1.6
const MARGIN =  0.6
const TIME =  Vector2(0.8, 1.1)
const BRAKE_MAX =  1.2
const BRAKE_DONE =  0.3
const EXTEND =  0.2
const LONGEST =  2.2
const PANIC =  1.05
const ACCEL =  6.5
const TURN_K =  1.8
const REACT =  Vector2(0.1, 0.25)
const LEAP_ETA =  0.45
const LEAP_FACE =  deg_to_rad(45.0)
const LEAP_MIN_SPEED =  1.5
const LEAP_VY =  2.6
const LEAP_SPEED =  5.2
const LOOK_UP =  0.9
const HORN_RANGE =  20.0
const HORN_CONE =  0.82
const HORN_STEP =  Vector2(1.5, 2.5)
const HORN_SPEED =  1.4
const HORN_AGAIN =  2.0
const ROOM =  0.35

var npc: Npc
var v =  Vector2.ZERO
var urgent =  false
var dodges =  0
var yields =  0
var leaps =  0
var looking =  false

var _t =  0.0
var _wait =  0.0
var _spent =  0.0
var _check =  0.0
var _horn_cool =  0.0
var _car: Vehicle
var _pending =  Vector2.ZERO
var _leapt =  false
var _brake =  0.0


func _init(owner: Npc) -> void :
	npc = owner


func active() -> bool:
	return (_t > 0.0 and _wait <= 0.0) or _brake > 0.0


func braking() -> bool:
	return _t <= 0.0 and _brake > 0.0


func stop_brake() -> void :
	_brake = 0.0


func alarmed() -> bool:
	return (_t > 0.0 or _brake > 0.0) and is_instance_valid(_car)


func face() -> Vector3:
	return _car.global_position if is_instance_valid(_car) else Vector3.INF


func look_at_car() -> Vector3:
	return _car.global_position + Vector3.UP * LOOK_UP if is_instance_valid(_car) else Vector3.INF


func accel() -> float:
	return ACCEL if urgent else Npc.ACCEL


func turn_k() -> float:
	return TURN_K if urgent else 1.0


func wants_leap(err: float) -> bool:
	if not urgent or _leapt or not is_instance_valid(_car) or absf(err) > LEAP_FACE:
		return false
	if npc.planar_velocity().length() < LEAP_MIN_SPEED:
		return false
	return _car.moving_toward(npc.global_position, AHEAD, MARGIN + Npc.RADIUS) < LEAP_ETA


func leapt() -> void :
	_leapt = true
	leaps += 1


func tick(dt: float) -> void :
	_horn_cool = maxf(0.0, _horn_cool - dt)
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0:
			v = _pending
	elif _t > 0.0:
		_t -= dt
		_spent += dt
		if _t <= 0.0:
			_brake = BRAKE_MAX
	elif _brake > 0.0:
		_brake -= dt
	_check -= dt
	if _check > 0.0:
		return
	_check = CHECK
	if not _able():
		_t = 0.0
		_brake = 0.0
		return
	var me =  npc.global_position
	for node in npc.get_tree().get_nodes_in_group("vehicles"):
		var car =  node as Vehicle
		if car == null or not is_instance_valid(car) or car.freeze:
			continue
		if car.global_position.distance_to(me) > SEE:
			continue
		if car.linear_velocity.length() >= MIN_SPEED\
		and car.moving_toward(me, AHEAD, MARGIN + Npc.RADIUS) < INF:
			_jump(car)
			return
		if car.horn and _horn_cool <= 0.0 and _t <= 0.0 and _in_lane(car, me):
			_step_aside(car)
			return


func _able() -> bool:
	if npc.pilot != null or npc.profile == null or npc.profile.zombie or not npc.is_walking():
		return false
	return not npc.is_prone() and npc.brain != null


func _jump(car: Vehicle) -> void :
	if _t > 0.0 and _car == car and urgent:
		if _spent < LONGEST:
			_t = maxf(_t, EXTEND)
		return
	_car = car
	urgent = true
	_leapt = false
	_brake = 0.0
	var side =  _side(car, minf(npc.run_speed, npc.run_cap) * TIME.y * 0.6)
	_pending = side * minf(npc.run_speed, npc.run_cap) * PANIC
	_t = randf_range(TIME.x, TIME.y)
	_spent = 0.0
	_wait = randf_range(REACT.x, REACT.y)
	v = Vector2.ZERO
	dodges += 1
	npc.brain.startled_by_car(car)


func _step_aside(car: Vehicle) -> void :
	_car = car
	urgent = false
	_leapt = false
	_brake = 0.0
	var dist =  randf_range(HORN_STEP.x, HORN_STEP.y)
	_pending = _side(car, dist) * HORN_SPEED
	_t = dist / HORN_SPEED + 0.6
	_spent = 0.0
	_wait = randf_range(0.3, 0.6)
	v = Vector2.ZERO
	_horn_cool = HORN_AGAIN
	yields += 1


func _in_lane(car: Vehicle, me: Vector3) -> bool:
	if car.global_position.distance_to(me) > HORN_RANGE:
		return false
	var dir =  _heading(car)
	var rel =  Vector2(me.x - car.global_position.x, me.z - car.global_position.z)
	var d =  rel.length()
	if d < 0.1 or rel.dot(dir) / d < HORN_CONE:
		return false
	return absf(rel.x * dir.y - rel.y * dir.x) <= car.half_width() + MARGIN + Npc.RADIUS


func _heading(car: Vehicle) -> Vector2:
	var lv =  car.linear_velocity
	var dir =  Vector2(lv.x, lv.z)
	if dir.length() < 0.5:
		var f =  - car.global_basis.z
		dir = Vector2(f.x, f.z)
	return dir.normalized() if dir.length() > 0.0001 else Vector2(0.0, -1.0)


func _side(car: Vehicle, reach: float) -> Vector2:
	var dir =  _heading(car)
	var perp =  Vector2(dir.y, - dir.x)
	var me =  npc.global_position
	var rel =  Vector2(me.x - car.global_position.x, me.z - car.global_position.z)
	var s =  rel.x * dir.y - rel.y * dir.x
	var first =  signf(s) if absf(s) > 0.3 else (1.0 if randf() < 0.5 else -1.0)
	for k in [first, - first]:
		var goal =  me + Vector3(perp.x, 0.0, perp.y) * float(k) * reach
		var on =  npc.nav.closest(goal)
		if Vector2(on.x - goal.x, on.z - goal.z).length() <= ROOM:
			return perp * float(k)
	return perp * first
