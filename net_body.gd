class_name NetBody
extends NetEntity

const MOVE_EPS =  0.0005
const TURN_EPS =  0.002
const KEEPALIVE =  60
const HISTORY =  24

var body: RigidBody3D
var _scale =  Vector3.ONE
var _sent_pos =  Vector3.INF
var _sent_rot =  Quaternion.IDENTITY
var _samples: Array = []
var read_gap =  0


func _init(rb: RigidBody3D) -> void :
	body = rb
	node = rb
	_scale = rb.global_transform.basis.get_scale()


func make_replica() -> void :
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	body.set_physics_process(false)
	body.set_meta("net_replica", true)


func needs_send(tick: int) -> bool:
	if ( not body.sleeping or body.freeze) and _moved():
		tail = TAIL
		return true
	if tail > 0:
		tail -= 1
		return true
	rest_tick = tick
	return tick - sent_tick >= KEEPALIVE


func _moved() -> bool:
	var xf =  body.global_transform
	return xf.origin.distance_squared_to(_sent_pos) > MOVE_EPS * MOVE_EPS or xf.basis.get_rotation_quaternion().angle_to(_sent_rot) > TURN_EPS


func weight() -> float:
	return 0.2 if body.sleeping and not (body.freeze and tail > 0) else 1.0


func write_state(w: NetWriter) -> void :
	var xf =  body.global_transform
	var gap =  resume_gap()
	_sent_pos = xf.origin
	_sent_rot = xf.basis.get_rotation_quaternion()
	w.u8(gap)
	w.pos(_sent_pos)
	w.quat(_sent_rot)


func read_state(tick: int, r: NetReader) -> void :
	var gap =  r.u8()
	var p =  r.pos()
	var q =  r.quat()
	read_gap = gap
	if not r.ok:
		return
	var i =  _samples.size()
	while i > 0 and int(_samples[i - 1][0]) > tick:
		i -= 1
	if i > 0 and int(_samples[i - 1][0]) == tick:
		return
	if gap > 0 and i > 0:
		var prev: Array = _samples[i - 1]
		var hold =  tick - gap
		if hold > int(prev[0]):
			_samples.insert(i, [hold, prev[1], prev[2]])
			i += 1
	_samples.insert(i, [tick, p, q])
	while _samples.size() > HISTORY:
		_samples.pop_front()


func present(t: float) -> void :
	if _samples.is_empty():
		return
	var p: Vector3
	var q: Quaternion
	var first: Array = _samples[0]
	var last: Array = _samples[-1]
	if t <= float(first[0]):
		p = first[1]
		q = first[2]
	elif t >= float(last[0]):
		p = last[1]
		q = last[2]
	else:
		var j =  1
		while float(_samples[j][0]) < t:
			j += 1
		var a: Array = _samples[j - 1]
		var b: Array = _samples[j]
		var k =  (t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1e-06)
		p = (a[1] as Vector3).lerp(b[1], k)
		q = (a[2] as Quaternion).slerp(b[2], k)
	body.global_transform = Transform3D(Basis(q) * Basis.from_scale(_scale), p)


func set_scale(k: float) -> void :
	_scale = Vector3.ONE * k
	var xf =  body.global_transform
	body.global_transform = Transform3D(xf.basis.orthonormalized() * Basis.from_scale(_scale), xf.origin)
