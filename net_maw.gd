class_name NetMaw
extends NetBody

const NONE =  255

var maw: PropMaw
var _sent =  []
var _state: Array = []


func _init(m: PropMaw) -> void :
	super (m)
	maw = m


func _sig() -> Array:
	var out =  [int(maw.state), int(maw.kill), maw.phase, maw.net_target(), maw.side + (2 if maw.raging else 0)]
	for g: Variant in maw.grips:
		out.append(PropMaw.HOLD_PARTS.find(str((g as Array)[0])) if g != null else NONE)
	return out


func _changed() -> bool:
	return _sent.is_empty() or _sig() != _sent


func needs_send(tick: int) -> bool:
	if _changed():
		tail = TAIL
		return true
	return super (tick)


func weight() -> float:
	return 1.0 if _changed() else super ()


func write_state(w: NetWriter) -> void :
	super (w)
	_sent = _sig()
	w.u8(int(_sent[0]))
	w.u8(int(_sent[1]))
	w.u8(int(_sent[2]))
	w.u16(clampi(roundi(maw.phase_t * 100.0), 0, 65535))
	w.u16(int(_sent[3]))
	w.u8(int(_sent[4]))
	for h in 3:
		var idx =  int(_sent[5 + h])
		w.u8(idx)
		if idx == NONE:
			continue
		var g: Transform3D = (maw.grips[h] as Array)[1]
		w.s16(clampi(roundi(g.origin.x * 1000.0), -32000, 32000))
		w.s16(clampi(roundi(g.origin.y * 1000.0), -32000, 32000))
		w.s16(clampi(roundi(g.origin.z * 1000.0), -32000, 32000))
		w.quat(g.basis.get_rotation_quaternion())


func read_state(tick: int, r: NetReader) -> void :
	super (tick, r)
	var st =  r.u8()
	var k =  r.u8()
	var ph =  r.u8()
	var t =  float(r.u16()) / 100.0
	var ent =  r.u16()
	var sd =  r.u8()
	var rg =  sd >= 2
	sd = sd & 1
	var grips: Array = [null, null, null]
	for h in 3:
		var idx =  r.u8()
		if idx == NONE or idx >= PropMaw.HOLD_PARTS.size():
			continue
		var o =  Vector3(float(r.s16()), float(r.s16()), float(r.s16())) / 1000.0
		var q =  r.quat()
		grips[h] = [PropMaw.HOLD_PARTS[idx], Transform3D(Basis(q), o)]
	if not r.ok:
		return
	var i =  _state.size()
	while i > 0 and int(_state[i - 1][0]) > tick:
		i -= 1
	if i > 0 and int(_state[i - 1][0]) == tick:
		return
	_state.insert(i, [tick, st, k, ph, t, ent, sd, grips, rg])
	while _state.size() > HISTORY:
		_state.pop_front()


func present(t: float) -> void :
	super (t)
	if _state.is_empty() or not is_instance_valid(maw):
		return
	var s: Array = _state[0]
	for one: Array in _state:
		if float(one[0]) <= t:
			s = one
	var gone =  maxf(t - float(s[0]), 0.0) / float(Net.TICK_RATE)
	maw.net_apply(int(s[1]), int(s[2]), int(s[3]), float(s[4]) + gone, int(s[5]), int(s[6]), s[7] as Array, bool(s[8]))
