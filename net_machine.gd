class_name NetMachine
extends NetBody

const EPS =  1.0 / 400.0

var machine: PropMachine
var _sent_bits =  -1
var _sent_vals =  PackedFloat32Array()
var _pose: Array = []


func _init(m: PropMachine) -> void :
	super (m)
	machine = m


func _changed() -> bool:
	if machine.net_bits() != _sent_bits:
		return true
	var vals =  machine.net_vals()
	if vals.size() != _sent_vals.size():
		return true
	for i in vals.size():
		if absf(vals[i] - _sent_vals[i]) > EPS:
			return true
	return false


func needs_send(tick: int) -> bool:
	if _changed():
		tail = TAIL
		return true
	return super (tick)


func weight() -> float:
	return 1.0 if _changed() else super ()


func write_state(w: NetWriter) -> void :
	super (w)
	_sent_bits = machine.net_bits()
	_sent_vals = machine.net_vals()
	w.u16(_sent_bits)
	for v in _sent_vals:
		w.u16(clampi(roundi(v * 65535.0), 0, 65535))


func read_state(tick: int, r: NetReader) -> void :
	super (tick, r)
	var bits =  r.u16()
	var vals =  PackedFloat32Array()
	for i in machine.net_vals().size():
		vals.append(float(r.u16()) / 65535.0)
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
			_pose.insert(i, [hold, prev[1], prev[2]])
			i += 1
	_pose.insert(i, [tick, bits, vals])
	while _pose.size() > HISTORY:
		_pose.pop_front()


func present(t: float) -> void :
	super (t)
	if _pose.is_empty() or not is_instance_valid(machine):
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
	var va: PackedFloat32Array = a[2]
	var vb: PackedFloat32Array = b[2]
	var vals =  PackedFloat32Array()
	for i in va.size():
		vals.append(lerpf(va[i], vb[i], k))
	machine.net_show(int(a[1]), vals)
