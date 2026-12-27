class_name WaterBlood
extends RefCounted

const SLOTS =  16
const SLOTS_MOBILE =  8
const SLOTS_LOW =  6
const SIM_DT =  0.1
const SIM_DT_LOW =  0.2
const LEVEL_NAMES =  ["关闭", "低", "高"]
const AMBIENT_GONE =  0.03
const BOX_K =  4.0
const SEEP_R =  0.03
const BURST_R =  0.12
const OPEN_TIME =  0.5
const OPEN_LEN =  0.3
const JOIN =  0.12
const SIZE_K =  0.03
const SPLIT_ML =  8.0
const CELL =  0.2
const CELL_FULL =  0.6
const SPLIT_V =  0.3
const STOP =  0.06
const STOP_MAX =  0.35
const CARRY =  0.04
const CARRY_TAU =  0.4
const K_BG =  0.0004
const K_STIR =  0.01
const K_JET =  0.003
const K_BURST =  0.01
const JET_TAU =  1.2
const SINK_K =  0.00037
const SINK_MAX =  0.03
const DRIFT =  0.012
const DRIFT_SCALE =  2.5
const DRIFT_PERIOD =  40.0
const WAKE_R =  0.7
const WAKE_K =  1.6
const WAKE_MIN =  0.3
const DISSOLVE =  2.0
const FOLD_TAU =  20.0
const FADE_COL =  0.6
const MERGE_K =  0.75
const MERGE_RATIO =  3.0
const MERGE_GAP =  0.25
const CROWD =  0.75
const CLEAR_TAU =  150.0
const AMBIENT_CAP =  60.0
const GAUSS_NORM =  15.7496

static var _noise: NoiseTexture3D
static var _rng =  RandomNumberGenerator.new()
static var off =  false
static var add_us =  0
static var add_calls =  0
static var busy_us =  0

class Puff:
	var p =  Vector3.ZERO
	var start =  Vector3.ZERO
	var v =  Vector3.ZERO
	var xx =  0.0
	var xy =  0.0
	var xz =  0.0
	var yy =  0.0
	var yz =  0.0
	var zz =  0.0
	var ml =  0.0
	var age =  0.0
	var open =  0.0
	var k =  0.0
	var noise =  0.0
	var t =  0.0
	var dead =  false

	func iso(r: float) -> void :
		xx = r * r
		yy = r * r
		zz = r * r
		xy = 0.0
		xz = 0.0
		yz = 0.0

	func sigma() -> float:
		return sqrt((xx + yy + zz) / 3.0)

	func sigma_h() -> float:
		return sqrt((xx + zz) * 0.5)

	func absorb(q: Vector3, m2: float, sxx: float, sxy: float, sxz: float, syy: float, syz: float, szz: float) -> void :
		var m1 =  ml
		var m =  m1 + m2
		var c =  (p * m1 + q * m2) / m
		var d1 =  p - c
		var d2 =  q - c
		xx = (m1 * (xx + d1.x * d1.x) + m2 * (sxx + d2.x * d2.x)) / m
		xy = (m1 * (xy + d1.x * d1.y) + m2 * (sxy + d2.x * d2.y)) / m
		xz = (m1 * (xz + d1.x * d1.z) + m2 * (sxz + d2.x * d2.z)) / m
		yy = (m1 * (yy + d1.y * d1.y) + m2 * (syy + d2.y * d2.y)) / m
		yz = (m1 * (yz + d1.y * d1.z) + m2 * (syz + d2.y * d2.z)) / m
		zz = (m1 * (zz + d1.z * d1.z) + m2 * (szz + d2.z * d2.z)) / m
		p = c
		ml = m

	func absorb_point(q: Vector3, m2: float, r: float) -> void :
		absorb(q, m2, r * r, 0.0, 0.0, r * r, 0.0, r * r)

	func flatten(room: float) -> void :
		var allow =  maxf(room / 1.5, 0.015)
		if yy <= allow * allow:
			return
		var ratio =  allow * allow / yy
		var f =  sqrt(ratio)
		yy *= ratio
		xy *= f
		yz *= f
		xx /= f
		zz /= f
		xz /= f


var water: WaterBody
var clouds: Array[Puff] = []
var ambient_ml =  0.0
var _clock =  0.0
var _merge_t =  0.0
var _movers: Array = []
var _cap =  SLOTS
var _sim_dt =  SIM_DT
var _acc =  0.0
var _cursor =  0
var _phase =  0
var _span =  0.0
var _gather =  0
var version =  0
var _pushed =  {}
var _n =  0
var _lo =  Vector3.ZERO
var _hi =  Vector3.ZERO
var last_us =  0
var _pending =  {}
var _opens: Array[Puff] = []
var _np =  PackedVector3Array()
var _ns =  PackedFloat32Array()
var _pa =  PackedVector4Array()
var _pb =  PackedVector4Array()
var _pc =  PackedVector4Array()


func _init(w: WaterBody) -> void :
	water = w
	_tune()
	_pa.resize(SLOTS)
	_pb.resize(SLOTS)
	_pc.resize(SLOTS)


static func mobile() -> bool:
	return OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func level() -> int:
	return 0 if off else GameSettings.water_blood


static func wisps() -> float:
	return 1.0 if level() >= 2 and not mobile() else 0.0


func _tune() -> void :
	var high =  level() >= 2
	_cap = SLOTS_LOW if not high else (SLOTS_MOBILE if mobile() else SLOTS)
	_sim_dt = SIM_DT if high else SIM_DT_LOW


func _shrink() -> void :
	while clouds.size() > _cap:
		var least =  0
		for i in clouds.size():
			if clouds[i].ml < clouds[least].ml:
				least = i
		var b =  clouds[least]
		clouds.remove_at(least)
		var best =  0
		var bd =  INF
		for i in clouds.size():
			var d =  clouds[i].p.distance_squared_to(b.p)
			if d < bd:
				bd = d
				best = i
		_merge(clouds[best], b)


static func noise_tex() -> NoiseTexture3D:
	if _noise == null:
		var n =  FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.12
		n.fractal_octaves = 3
		_noise = NoiseTexture3D.new()
		_noise.width = 32
		_noise.height = 32
		_noise.depth = 32
		_noise.seamless = true
		_noise.noise = n
	return _noise


static func take(pos: Vector3, ml: float, vel =  Vector3.ZERO) -> bool:
	if ml <= 0.0 or Waters.bodies.is_empty():
		return false
	var w =  Waters.body_at(pos, 0.0)
	if w == null:
		return false
	w.blood_add(pos, ml, false, vel)
	return true


static func catch_fall(from: Vector3, to: Vector3, ml: float) -> bool:
	if ml <= 0.0 or Waters.bodies.is_empty():
		return false
	for w in Waters.bodies:
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var top =  w.surface_y()
		if from.y < top or to.y > top:
			continue
		var k =  (from.y - top) / maxf(from.y - to.y, 1e-06)
		var at =  from.lerp(to, k)
		if w.covers(at):
			w.blood_add(at + Vector3(0.0, -0.05, 0.0), ml, false, Vector3(0.0, -3.0, 0.0))
			Waters.ripple(at, clampf(0.05 + ml * 0.05, 0.0, 0.4))
			return true
	return false


func volume() -> float:
	var s =  water.size
	var v =  s.x * s.y * water.depth
	return v * (PI * 0.25) if water.is_round else v


func concentration() -> float:
	return minf(ambient_ml / maxf(volume(), 0.5), AMBIENT_CAP)


func add(pos: Vector3, ml: float, burst: bool, vel =  Vector3.ZERO) -> void :
	if ml <= 0.0:
		return
	var t0 =  Time.get_ticks_usec()
	var q =  pos + (vel * STOP).limit_length(STOP_MAX) - water.global_position
	var cell =  CELL if clouds.size() < _cap else CELL_FULL
	var key =  Vector3i(floori(q.x / cell), floori(q.y / cell), floori(q.z / cell))
	var e: Array = _pending.get(key, [])
	if e.is_empty():
		_pending[key] = [ml, q * ml, vel * ml, burst]
	else:
		e[0] = float(e[0]) + ml
		e[1] = (e[1] as Vector3) + q * ml
		e[2] = (e[2] as Vector3) + vel * ml
		e[3] = bool(e[3]) or burst
	add_us += Time.get_ticks_usec() - t0
	add_calls += 1


func _flush() -> void :
	if _pending.is_empty():
		return
	_opens.clear()
	_np.resize(clouds.size())
	_ns.resize(clouds.size())
	for i in clouds.size():
		var c =  clouds[i]
		if c.open > 0.0 and not c.dead:
			_opens.append(c)
		_np[i] = c.p
		_ns[i] = INF if c.dead else 1.0 / maxf((c.xx + c.yy + c.zz) / 3.0, 0.0001)
	for e: Array in _pending.values():
		var m =  float(e[0])
		_deposit(_inside((e[1] as Vector3) / m), m, bool(e[3]), (e[2] as Vector3) / m)
	_pending.clear()


func _deposit(q: Vector3, ml: float, burst: bool, vel: Vector3) -> void :
	var r0 =  maxf(BURST_R if burst else SEEP_R, SIZE_K * pow(ml, 1.0 / 3.0))
	var best: Puff = null
	var bd =  INF
	for c in _opens:
		if c.open <= 0.0:
			continue
		var d =  c.p.distance_to(q)
		if d < maxf(JOIN, 2.0 * c.sigma()) and d < bd:
			bd = d
			best = c
	if best != null:
		best.v = (best.v * best.ml + vel * CARRY * ml) / (best.ml + ml)
		best.k = maxf(best.k, _jet(vel, burst))
		best.absorb_point(q, ml, r0)
		if best.p.distance_to(best.start) > OPEN_LEN:
			best.open = 0.0
		return
	var parts =  3 if ml >= SPLIT_ML else 1
	for i in parts:
		var at =  q
		var v =  vel * CARRY
		var r =  r0
		if parts > 1:
			var dir =  Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.0, 1.0)).normalized()
			at = _inside(q + dir * r0 * 0.8)
			v += dir * SPLIT_V * _rng.randf_range(0.5, 1.0)
			r = r0 * 0.7
		if clouds.size() >= _cap:
			_nearest(at).absorb_point(at, ml / float(parts), r)
			continue
		var c =  Puff.new()
		c.p = at
		c.start = at
		c.v = v
		c.iso(r)
		c.ml = ml / float(parts)
		c.open = OPEN_TIME if parts == 1 else 0.0
		c.k = _jet(vel, burst) + (K_BURST if parts > 1 else 0.0)
		c.noise = _rng.randf() * 64.0
		c.t = _clock
		clouds.append(c)
		if c.open > 0.0:
			_opens.append(c)


static func _jet(vel: Vector3, burst: bool) -> float:
	return K_JET * minf(vel.length(), 6.0) + (K_BURST if burst else 0.0)


func radius(c: Puff) -> float:
	return c.sigma()


func strength(c: Puff) -> float:
	var sh =  maxf(c.sigma_h(), 0.01)
	return c.ml / (TAU * sh * sh)


func _merge(a: Puff, b: Puff) -> void :
	var m =  maxf(a.ml + b.ml, 1e-06)
	a.v = (a.v * a.ml + b.v * b.ml) / m
	a.age = (a.age * a.ml + b.age * b.ml) / m
	a.k = maxf(a.k, b.k)
	a.open = 0.0
	a.absorb(b.p, b.ml, b.xx, b.xy, b.xz, b.yy, b.yz, b.zz)


func _nearest(q: Vector3) -> Puff:
	var best =  0
	var bd =  INF
	var n =  mini(_np.size(), clouds.size())
	for i in n:
		var g =  _np[i].distance_squared_to(q) * _ns[i]
		if g < bd:
			bd = g
			best = i
	return clouds[best]


func _coalesce() -> void :
	var room =  int(float(_cap) * CROWD)
	if clouds.size() <= room:
		return
	var sig =  PackedFloat32Array()
	for c in clouds:
		sig.append(c.sigma())
	var i =  0
	while i < clouds.size() and clouds.size() > room:
		var a =  clouds[i]
		if a.open > 0.0:
			i += 1
			continue
		var j =  i + 1
		while j < clouds.size():
			var b =  clouds[j]
			var ra =  sig[i]
			var rb =  sig[j]
			if b.open <= 0.0 and a.p.distance_squared_to(b.p) < MERGE_K * MERGE_K * (ra * ra + rb * rb) and maxf(ra, rb) < MERGE_RATIO * minf(ra, rb):
				_merge(a, b)
				clouds.remove_at(j)
				sig.remove_at(j)
				sig[i] = a.sigma()
				if clouds.size() <= room:
					return
				continue
			j += 1
		i += 1


func _inside(q: Vector3) -> Vector3:
	var h =  water.half() - Vector2(0.05, 0.05)
	q.y = clampf(q.y, - water.depth + 0.02, -0.02)
	if water.is_round:
		var e =  Vector2(q.x / maxf(h.x, 0.01), q.z / maxf(h.y, 0.01))
		if e.length_squared() > 1.0:
			e = e.normalized()
			q.x = e.x * h.x
			q.z = e.y * h.y
	else:
		q.x = clampf(q.x, - h.x, h.x)
		q.z = clampf(q.z, - h.y, h.y)
	return q


func _drift(p: Vector3) -> Vector3:
	var k =  TAU / (DRIFT_SCALE * 2.0)
	var wt =  TAU / DRIFT_PERIOD * _clock
	var ax =  p.x * k + wt
	var az =  p.z * k * 0.8 - wt * 0.7
	var bx =  (p.x + p.z) * k * 1.7 + wt * 1.3
	var vx =  - sin(ax) * sin(az) * 0.8 + 0.5 * 1.7 * cos(bx)
	var vz =  - cos(ax) * cos(az) - 0.5 * 1.7 * cos(bx)
	var vy =  0.25 * sin(p.x * k * 1.3 - wt) * cos(p.z * k * 1.1 + wt * 0.5)
	return Vector3(vx, vy, vz) * (DRIFT / 2.2)


func _gather_movers() -> void :
	_movers.clear()
	var stir =  WaterStir.ensure(water)
	if stir == null:
		return
	var o =  water.global_position
	for id: int in stir.near(water).keys():
		var co =  instance_from_id(id) as Node3D
		if co == null or not is_instance_valid(co):
			continue
		var v =  Vector3.ZERO
		if co is RigidBody3D:
			v = (co as RigidBody3D).linear_velocity
		elif co is CharacterBody3D:
			v = (co as CharacterBody3D).velocity
		if v.length() < WAKE_MIN:
			continue
		_movers.append([co.global_position - o, v])


func _wake(p: Vector3) -> Vector3:
	var acc =  Vector3.ZERO
	var wsum =  0.0
	for m: Array in _movers:
		var d =  p.distance_to(m[0])
		if d >= WAKE_R:
			continue
		var f =  1.0 - d / WAKE_R
		acc += (m[1] as Vector3) * f
		wsum += f
	return acc / maxf(wsum, 1.0)


func active() -> bool:
	return not clouds.is_empty() or not _pending.is_empty() or ambient_ml > 0.0


func tick(dt: float) -> void :
	var t0 =  Time.get_ticks_usec()
	_clock += dt
	_acc += dt
	var n =  clouds.size()
	if n > 0:
		var share =  mini(ceili(float(n) * dt / _sim_dt), n)
		var floor_y =  - water.depth
		var dissolve =  minf(DISSOLVE, 0.3 * minf(water.size.x, water.size.y))
		for j in share:
			if _cursor >= clouds.size():
				_cursor = 0
			var c =  clouds[_cursor]
			_cursor += 1
			var step =  _clock - c.t
			c.t = _clock
			if step > 0.0 and not c.dead:
				_evolve(c, step, floor_y, dissolve)
	if _phase == 0 and _acc >= _sim_dt:
		_span = _acc
		_acc = 0.0
		_tune()
		_flush()
		var i =  0
		while i < clouds.size():
			if clouds[i].dead:
				clouds.remove_at(i)
				continue
			i += 1
		_merge_t -= _span
		if _merge_t <= 0.0:
			_merge_t = MERGE_GAP
			_coalesce()
		_shrink()
		_phase = 1
	elif _phase == 1:
		_gather += 1
		if _gather % 2 == 0:
			_gather_movers()
		ambient_ml *= exp( - _span / CLEAR_TAU)
		if clouds.is_empty() and concentration() < AMBIENT_GONE:
			ambient_ml = 0.0
		_phase = 2
	elif _phase == 2:
		_pack()
		version += 1
		_phase = 0
	last_us = Time.get_ticks_usec() - t0
	busy_us += last_us


func _evolve(c: Puff, dt: float, floor_y: float, dissolve: float) -> void :
	c.age += dt
	c.open -= dt
	var kk =  K_BG + c.k * exp( - c.age / JET_TAU)
	var v =  c.v
	var p =  c.p
	if not _movers.is_empty():
		var wv =  _wake(p)
		if wv != Vector3.ZERO:
			v = v.lerp(wv, 1.0 - exp( - WAKE_K * dt))
			kk += K_STIR * minf(wv.length(), 2.0)
	var grow =  2.0 * kk * dt
	c.xx += grow
	c.yy += grow
	c.zz += grow
	v *= exp( - dt / CARRY_TAU)
	c.v = v
	var sink =  minf(SINK_K * sqrt(c.ml) / maxf(c.sigma(), 0.01), SINK_MAX)
	p = _inside(p + (v + _drift(p) + Vector3(0.0, - sink, 0.0)) * dt)
	c.p = p
	c.flatten( - p.y)
	c.flatten(p.y - floor_y)
	if c.sigma_h() > dissolve:
		var fold =  c.ml * (1.0 - exp( - dt / FOLD_TAU))
		c.ml -= fold
		ambient_ml += fold
	if c.age > 2.0 and strength(c) < FADE_COL:
		ambient_ml += c.ml
		c.ml = 0.0
		c.dead = true


func _pack() -> void :
	_n = clouds.size()
	var o =  water.global_position
	_lo = Vector3.INF
	_hi = - Vector3.INF
	for i in _n:
		var c =  clouds[i]
		var a =  c.xx
		var b =  c.xy
		var cc =  c.xz
		var d =  c.yy
		var e =  c.yz
		var f =  c.zz
		var c00 =  d * f - e * e
		var c01 =  cc * e - b * f
		var c02 =  b * e - cc * d
		var det =  maxf(a * c00 + b * c01 + cc * c02, 1e-12)
		var inv =  1.0 / det
		var p =  c.p
		var wisp =  (0.45 + 0.4 * smoothstep(0.0, 3.0, c.age)) * (1.0 - 0.7 * smoothstep(60.0, 200.0, c.age))
		_pa[i] = Vector4(p.x, p.y, p.z, c.ml / (GAUSS_NORM * sqrt(det)))
		_pb[i] = Vector4(c00 * inv, c01 * inv, c02 * inv, (a * f - cc * cc) * inv)
		_pc[i] = Vector4((b * cc - a * e) * inv, (a * d - b * b) * inv, c.noise, wisp)
		var ext =  Vector3(sqrt(a), sqrt(d), sqrt(f)) * BOX_K
		_lo = _lo.min(o + p - ext)
		_hi = _hi.max(o + p + ext)


func push(m: ShaderMaterial, force =  false) -> void :
	var id =  m.get_instance_id()
	if not force and int(_pushed.get(id, -1)) == version:
		return
	_pushed[id] = version
	var t0 =  Time.get_ticks_usec()
	m.set_shader_parameter("blood_a", _pa)
	m.set_shader_parameter("blood_b", _pb)
	m.set_shader_parameter("blood_c", _pc)
	m.set_shader_parameter("blood_n", _n)
	m.set_shader_parameter("blood_lo", _lo)
	m.set_shader_parameter("blood_hi", _hi)
	m.set_shader_parameter("blood_ambient", concentration())
	m.set_shader_parameter("blood_origin", water.global_position)
	m.set_shader_parameter("blood_clock", _clock)
	busy_us += Time.get_ticks_usec() - t0


static func push_none(m: ShaderMaterial) -> void :
	m.set_shader_parameter("blood_n", 0)
	m.set_shader_parameter("blood_ambient", 0.0)


func describe() -> String:
	var line =  "clouds=%d tick=%dus ambient_ml=%.1f conc=%.2f ml/m3" % [clouds.size(), last_us, ambient_ml, concentration()]
	var total =  0.0
	for c in clouds:
		total += c.ml
	line += " in_clouds=%.1f ml" % total
	var big =  clouds.duplicate()
	big.sort_custom( func(x: Puff, y: Puff) -> bool: return x.ml > y.ml)
	for c: Puff in big.slice(0, 3):
		line += "  [ml=%.1f sh=%.2f sv=%.2f y=%.2f age=%.0f]" % [c.ml, c.sigma_h(), sqrt(c.yy), c.p.y, c.age]
	return line
