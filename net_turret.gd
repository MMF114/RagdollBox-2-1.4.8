class_name NetTurret
extends NetBody

const ANGLE_EPS =  0.2
const MAST_EPS =  0.004

var turret: PropTurret
var _sent =  []
var _pose: Array = []


func _init(t: PropTurret) -> void :
	super (t)
	turret = t


func _now() -> Array:
	return [int(turret.state), turret.net_flags(), int(roundf(clampf(turret.health / PropTurret.MAX_HP, 0.0, 1.0) * 255.0)), 
		turret.yaw, turret.pitch, turret.mast]


func _changed() -> bool:
	if _sent.is_empty():
		return true
	var now =  _now()
	if int(now[0]) != int(_sent[0]) or int(now[1]) != int(_sent[1]) or int(now[2]) != int(_sent[2]):
		return true
	return absf(PropTurret._wrap(float(now[3]) - float(_sent[3]))) > ANGLE_EPS\
	or absf(float(now[4]) - float(_sent[4])) > ANGLE_EPS or absf(float(now[5]) - float(_sent[5])) > MAST_EPS


func needs_send(tick: int) -> bool:
	if _changed():
		tail = TAIL
		return true
	return super (tick)


func weight() -> float:
	return 1.0 if _changed() else super ()


func write_state(w: NetWriter) -> void :
	super (w)
	_sent = _now()
	w.u8(int(_sent[0]))
	w.u8(int(_sent[1]))
	w.u8(int(_sent[2]))
	w.s16(clampi(roundi(PropTurret._wrap(float(_sent[3])) * 100.0), -18000, 18000))
	w.s16(clampi(roundi(float(_sent[4]) * 100.0), -9000, 9000))
	w.u8(clampi(roundi(float(_sent[5]) * 255.0), 0, 255))


func read_state(tick: int, r: NetReader) -> void :
	super (tick, r)
	var st =  r.u8()
	var flags =  r.u8()
	var hp =  r.u8()
	var y =  float(r.s16()) / 100.0
	var p =  float(r.s16()) / 100.0
	var m =  float(r.u8()) / 255.0
	if not r.ok:
		return
	var i =  _pose.size()
	while i > 0 and int(_pose[i - 1][0]) > tick:
		i -= 1
	if i > 0 and int(_pose[i - 1][0]) == tick:
		return
	if read_gap > 0 and i > 0:
		var prev: Array = _pose[i - 1]
		var hold =  tick - read_gap
		if hold > int(prev[0]):
			var held =  prev.duplicate()
			held[0] = hold
			_pose.insert(i, held)
			i += 1
	_pose.insert(i, [tick, y, p, m, st, flags, float(hp) / 255.0])
	while _pose.size() > HISTORY:
		_pose.pop_front()


func present(t: float) -> void :
	super (t)
	if _pose.is_empty() or not is_instance_valid(turret):
		return
	var a: Array = _pose[0]
	var b: Array = a
	var k =  0.0
	if t >= float((_pose[-1] as Array)[0]):
		a = _pose[-1]
		b = a
	elif t > float(a[0]):
		var j =  1
		while float((_pose[j] as Array)[0]) < t:
			j += 1
		a = _pose[j - 1]
		b = _pose[j]
		k = (t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1e-06)
	var y =  rad_to_deg(lerp_angle(deg_to_rad(float(a[1])), deg_to_rad(float(b[1])), k))
	turret.net_status(int(a[4]), int(a[5]), float(a[6]))
	turret.net_pose(y, lerpf(float(a[2]), float(b[2]), k), lerpf(float(a[3]), float(b[3]), k))
