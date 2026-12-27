class_name NetSim
extends RefCounted

var delay_ms =  0.0
var jitter_ms =  0.0
var loss =  0.0
var bw_kbps =  0.0
var buffer_ms =  1500.0
var dropped =  0

var _rng =  RandomNumberGenerator.new()
var _queue: Array = []
var _link_free =  0


func _init() -> void :
	_rng.seed = 7


func enabled() -> bool:
	return delay_ms > 0.0 or jitter_ms > 0.0 or loss > 0.0 or bw_kbps > 0.0


func configure(spec: String) -> void :
	var p =  spec.split(",")
	delay_ms = maxf(0.0, float(p[0])) if p.size() > 0 else 0.0
	jitter_ms = maxf(0.0, float(p[1])) if p.size() > 1 else 0.0
	loss = clampf(float(p[2]) / 100.0, 0.0, 1.0) if p.size() > 2 else 0.0
	bw_kbps = maxf(0.0, float(p[3])) if p.size() > 3 else 0.0
	buffer_ms = maxf(1.0, float(p[4])) if p.size() > 4 else 1500.0


func describe() -> String:
	return "%d±%d ms, %.1f%%%s" % [roundi(delay_ms), roundi(jitter_ms), loss * 100.0, 
		(", %.0f kbps" % bw_kbps) if bw_kbps > 0.0 else ""]


func push(item: Array, reliable: bool) -> void :
	if not reliable and loss > 0.0 and _rng.randf() < loss:
		dropped += 1
		return
	var now =  Time.get_ticks_usec()
	var start =  now
	if bw_kbps > 0.0 and int(item[0]) == 1:
		var free =  maxi(_link_free, now)
		if not reliable and free - now > int(buffer_ms * 1000.0):
			dropped += 1
			return
		_link_free = free + int(float((item[2] as PackedByteArray).size() + 28) * 8000.0 / bw_kbps)
		start = _link_free
	var d =  delay_ms
	if not reliable and jitter_ms > 0.0:
		d += _rng.randf_range( - jitter_ms, jitter_ms)
	var at =  start + int(maxf(d, 0.0) * 1000.0)
	var i =  _queue.size()
	while i > 0 and int(_queue[i - 1][0]) > at:
		i -= 1
	_queue.insert(i, [at, item])


func due() -> Array:
	var now =  Time.get_ticks_usec()
	var out: Array = []
	while not _queue.is_empty() and int(_queue[0][0]) <= now:
		out.append(_queue.pop_front()[1])
	return out


func clear() -> void :
	_queue.clear()
	_link_free = 0
