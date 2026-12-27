




class_name BloodPuddleShape
extends RefCounted

const HARM =  5
const AMP: Array[float] = [0.11, 0.085, 0.06, 0.045, 0.035]
const AMP_LO =  0.45
const AMP_HI =  1.6
const OMEGA =  0.35
const R_LOBE =  0.03
const R_REF =  0.01
const NOISE_IN =  0.007
const NOISE_OUT =  0.016
const MENISCUS_W =  0.0045

static var _next_key =  1

var key: int
var centre: Vector2
var r =  0.0
var v =  0.0
var t_k =  0.0
var t_dry =  1000000000.0
var t_join =  -1000000000.0
var live =  true
var ex =  0.0
var pushed =  0.0
var drain =  false
var free =  0.0
var sent_pid =  0
var sent_dry =  -1.0
var down =  Vector2.ZERO
var tilt =  0.0
var tilt_n =  1.0
var clear_r =  0.0
var shaded =  false
var rays =  PackedFloat32Array()
var a_r =  -1.0
var a_val =  0.0
var a_lost =  0.0
var a_open =  1.0
var a_edges =  PackedInt32Array()
var h_mm: float
var amp =  PackedFloat32Array()
var ph =  PackedFloat32Array()
var om =  PackedFloat32Array()
var written =  0.0
var d_r =  0.0
var d_v =  0.0
var d_t =  -1000000000.0
var d_cap =  0.0
var params =  PackedFloat64Array()
var _sum =  0.0


func _init(at: Vector2, mm: float, seed_i: int, dn =  Vector2.ZERO, slope_k =  0.0) -> void :
	key = _next_key
	_next_key += 1
	centre = at
	h_mm = mm
	var rng =  RandomNumberGenerator.new()
	rng.seed = seed_i
	for k in HARM:
		amp.append(AMP[k] * rng.randf_range(AMP_LO, AMP_HI))
		ph.append(rng.randf() * TAU)
		om.append(rng.randf_range( - OMEGA, OMEGA))
		_sum += amp[k]
	if dn != Vector2.ZERO and slope_k > 0.0:
		down = dn.normalized()
		tilt = slope_k
		tilt_n = 1.0 / sqrt(_i0(2.0 * slope_k))
	params.append(centre.x)
	params.append(centre.y)
	for arr in [amp, ph, om]:
		for j in HARM:
			params.append((arr as PackedFloat32Array)[j])
	params.append(down.x)
	params.append(down.y)
	params.append(tilt)
	params.append(tilt_n)


func move_to(p: Vector2) -> void :
	centre = p
	params[0] = p.x
	params[1] = p.y


static func _i0(x: float) -> float:
	var q =  x * x * 0.25
	var t =  1.0
	var total =  1.0
	for m in range(1, 40):
		t *= q / float(m * m)
		total += t
		if t < total * 1e-12:
			break
	return total


func tilt_at(th: float) -> float:
	if tilt <= 0.0:
		return 1.0
	return exp(tilt * (cos(th) * down.x + sin(th) * down.y)) * tilt_n


func radius_at(th: float, rr: float) -> float:
	var s =  rr / (rr + R_LOBE)
	var lr =  log(maxf(rr, R_REF) / R_REF)
	var g =  1.0
	var e =  0.0
	for k in HARM:
		var a =  amp[k] * s
		g += a * cos(float(k + 2) * th + ph[k] + om[k] * lr)
		e += a * a
	return rr * g / sqrt(1.0 + 0.5 * e) * tilt_at(th)


func outer(rr: float) -> float:
	return rr * (1.0 + _sum * rr / (rr + R_LOBE)) * (exp(tilt) * tilt_n if tilt > 0.0 else 1.0)


func reach(rr: float) -> float:
	return outer(rr) + NOISE_OUT + 0.004


static func margin(cell: float) -> float:
	return NOISE_IN + MENISCUS_W + 2.5 * cell + 0.006


func covers(p: Vector2, rr: float, slack: float) -> bool:
	var q =  p - centre
	var d =  q.length()
	if d > outer(rr) + slack:
		return false
	return d <= radius_at(atan2(q.y, q.x), rr) + slack


func edge_point(th: float, rr: float) -> Vector2:
	return centre + Vector2(cos(th), sin(th)) * radius_at(th, rr)


func shown(now: float) -> float:
	if d_t < -100000000.0:
		return r
	var x =  d_r + d_v * maxf(now - d_t, 0.0)
	return maxf(x, d_cap) if d_v < 0.0 else minf(x, d_cap)


func key_frame(now: float, ahead: float) -> void :
	var at =  shown(now)
	if v < 0.0:
		d_v = v
		d_cap = minf(maxf(r + v * ahead * 2.0, 0.0), at)
	elif v > 0.0:
		var target =  r + v * ahead
		d_v = maxf((target - at) / ahead, 0.0)
		d_cap = maxf(target + v * ahead, at)
	else:
		d_v = maxf((r - at) / ahead, 0.0)
		d_cap = maxf(r, at)
	d_r = at
	d_t = now


func rows(pid: int) -> Array[Vector4]:
	return [Vector4(centre.x, centre.y, d_r, d_v), Vector4(d_t, t_dry, d_cap, float(pid)), 
		Vector4(amp[0], amp[1], amp[2], amp[3]), Vector4(ph[0], ph[1], ph[2], ph[3]), 
		Vector4(om[0], om[1], om[2], om[3]), Vector4(amp[4], ph[4], om[4], t_join), Vector4(down.x, down.y, tilt, tilt_n)]
