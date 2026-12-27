




class_name BloodPuddle
extends RefCounted


const FRONT_V =  0.07


const SPILL_V =  0.25


const OVERFLOW_ML =  0.12
const OVERFLOW_GAP =  0.08


const EDGE_MAX =  256

const UNIT0 =  0.02
static var UNIT =  UNIT0
static var ROW =  UNIT0 * 0.8660254
static var UNIT_AREA =  UNIT0 * (UNIT0 * 0.8660254)
static var CAPSULE =  UNIT0 * 0.6
const FILL_T =  0.2
const FILL_STEP =  0.32
const EDGE_K =  0.45
const JITTER =  0.35
const SPREAD =  3.0
const SPEED_K =  0.45
const PIN_K =  0.25
const SLOPE_K =  40.0
const NEAR: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), 
	Vector2i(1, -1), Vector2i(-1, 1)]
const REACH: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), 
	Vector2i(1, -1), Vector2i(-1, 1), Vector2i(2, -1), Vector2i(1, 1), Vector2i(-1, 2), Vector2i(-2, 1), 
	Vector2i(-1, -1), Vector2i(1, -2)]
const CLOSED =  0
const TAKEN =  1

static var _relief: FastNoiseLite
static var v3 =  OS.get_environment("RDB2_PUDDLE_V3") != "0"
static var ring_native =  OS.get_environment("RDB2_PUDDLE_GD") != "1"
const V3_R_MIN =  0.008

var id: int
var surface: BloodSurface
var seed_cell: Vector2i
var ml =  0.0:
	get:
		return v3c.get_ml() if v3c != null else ml
	set(value):
		if v3c != null:
			v3c.set_ml(value)
		else:
			ml = value

var laid =  0.0:
	get:
		return v3c.get_laid() if v3c != null else laid
	set(value):
		if v3c != null:
			v3c.set_laid(value)
		else:
			laid = value
var cells =  0:
	get:
		return v3c.get_cells() if v3c != null else cells
	set(value):
		if v3c != null:
			v3c.set_cells(value)
		else:
			cells = value
var units =  0
var mm: float
var lm: float
var alive =  true:
	set(value):
		alive = value
		if v3c != null:
			v3c.set_alive(value)


var edge: Array[Vector2i] = []
var _edge_set: Dictionary = {}
var tiles: Dictionary = {}
var slept_at =  -1.0
var group: Dictionary = {}

var _hc =  PackedFloat64Array()
var _hk =  PackedInt64Array()
var _units: Dictionary = {}
var _best: Dictionary = {}
var _prev: Dictionary = {}
var _speed_k: Dictionary = {}
var _pos_k: Dictionary = {}
var _done_t: Dictionary = {}
var _filling: Array = []
var _timed =  false
var _later: Array = []
var _edge_wait: Array = []
var _core: Object = null
var _front =  0.0
var _seed_pos: Vector2
var _relief_mm: float
var _carry =  0.0
var _overflow_t =  0.0:
	get:
		return v3c.get_overflow_t() if v3c != null else _overflow_t
	set(value):
		if v3c != null:
			v3c.set_overflow_t(value)
		else:
			_overflow_t = value

var _spill =  0.0:
	get:
		return v3c.get_spill() if v3c != null else _spill
	set(value):
		if v3c != null:
			v3c.set_spill(value)
		else:
			_spill = value
var shape: BloodPuddleShape = null
var v3c: Object = null
static var v3_native =  OS.get_environment("RDB2_PUDV3CORE") != "0"
static var _v3_core =  -1


static func v3_core_ok() -> bool:
	if _v3_core < 0:
		_v3_core = 1 if v3_native and ring_native and ClassDB.class_exists(&"BloodPuddleV3") else 0
	return _v3_core == 1


func _init(puddle_id: int, on: BloodSurface, at: Vector2i) -> void :
	id = puddle_id
	surface = on
	seed_cell = at
	mm = BloodProps.PUDDLE_MM * float(on.props.puddle)
	lm = mm / SPREAD
	_seed_pos = (Vector2(at) + Vector2(0.5, 0.5)) * BloodProps.cell
	_relief_mm = float(on.props.get("relief", 1.0))
	_timed = on.timed
	if v3_on(on):
		shape = BloodPuddleShape.new(_seed_pos, mm, hash(Vector3i(at.x, at.y, int(on._noise_off.x))), _down(), on.sin_a * SLOPE_K)
		cores = [shape]
		if v3_core_ok() and on.grid != null:
			v3c = ClassDB.instantiate(&"BloodPuddleV3")
			v3c.setup(on.grid, on, on.fx, tiles, edge, _edge_set, on.fx.pud_dirty, on.fx.gate_dirty, id, mm, lm, on.size, 
				on.nu, on.nv, on.ts)
			v3c.add_core(shape.key, shape.params, shape.h_mm)
		return
	if _timed and Native.puddle_core and on.grid != null and ClassDB.class_exists(&"BloodPuddleCore"):
		_core = ClassDB.instantiate(&"BloodPuddleCore")
		_core.setup(on.grid, on, id, mm, lm, _relief_mm, on._noise_off, relief(), 
			PackedFloat64Array([BloodProps.cell, UNIT, ROW, CAPSULE]), Vector2i(on.nu, on.nv), on.ts, tiles, edge, _edge_set)


static func v3_on(_on: BloodSurface) -> bool:
	return v3


static func v3_min_ml(on: BloodSurface, fx: BloodFX) -> float:
	return PI * V3_R_MIN * V3_R_MIN * BloodProps.PUDDLE_MM * float(on.props.puddle) / SPREAD * fx.cell_ml / (BloodProps.cell * BloodProps.cell)



func pending() -> float:
	if shape != null:
		return ml - laid
	return ml - laid - float(_filling.size()) * unit_ml() * 0.5


func unit_ml() -> float:
	return UNIT_AREA / (BloodProps.cell * BloodProps.cell) * lm * surface.fx.cell_ml


func start(fx: BloodFX, now: float) -> void :
	if v3c != null:
		_c_start(fx, now)
		return
	if shape != null:
		_v3_start(fx, now)
		return
	var u =  unit_at(_seed_pos)
	if _core != null:
		_drive(fx, _core.start(u.x, u.y, now, ml, laid, cells, units, _down(), surface.sin_a, fx.cell_ml, fx.keep_mm))
		return
	_reserve(fx, u.x, u.y, now, 0.0)


func _down() -> Vector2:
	return surface.downhill() if surface.sin_a > 0.0001 else Vector2.ZERO


func _drive(fx: BloodFX, out: PackedFloat64Array) -> int:
	while true:
		ml = out[2]
		laid = out[3]
		cells = int(out[4])
		units = int(out[5])
		if int(out[0]) == 0:
			return int(out[1])
		for pid in _core.pids():
			var other =  fx.puddle_of(pid)
			if other == null or other == self:
				continue
			fx.merge_puddles(self, other)
			if not alive:
				return int(out[1])
		out = _core.resume(ml, laid, cells, units)
	return 0


static func set_scale(k: float) -> void :
	UNIT = UNIT0 * k
	ROW = UNIT * 0.8660254
	UNIT_AREA = UNIT * ROW
	CAPSULE = UNIT * 0.6


static func key_of(q: int, r: int) -> int:
	return ((q + 32768) << 16) | (r + 32768)


static func centre(q: int, r: int) -> Vector2:
	return Vector2((float(q) + float(r) * 0.5) * UNIT, float(r) * ROW)


static func unit_at(p: Vector2) -> Vector2i:
	var r0 =  floori(p.y / ROW)
	var best =  Vector2i.ZERO
	var best_d =  INF
	for r in range(r0, r0 + 2):
		var q =  roundi(p.x / UNIT - float(r) * 0.5)
		for dq in range(-1, 2):
			var d =  (centre(q + dq, r) - p).length_squared()
			if d < best_d:
				best_d = d
				best = Vector2i(q + dq, r)
	return best


static func relief() -> FastNoiseLite:
	if _relief == null:
		_relief = FastNoiseLite.new()
		_relief.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_relief.frequency = 2.0
		_relief.fractal_type = FastNoiseLite.FRACTAL_FBM
		_relief.fractal_octaves = 3
		_relief.fractal_lacunarity = 2.5
		_relief.fractal_gain = 0.6
		_relief.seed = 31
	return _relief


func _pos(q: int, r: int) -> Vector2:
	var k =  key_of(q, r)
	var p: Vector2 = _pos_k.get(k, Vector2.INF)
	if p == Vector2.INF:
		var h =  hash(Vector3i(q, r, int(surface._noise_off.y)))
		var j =  Vector2(float(h & 255) / 127.5 - 1.0, float((h >> 8) & 255) / 127.5 - 1.0)
		p = centre(q, r) + j * (JITTER * UNIT)
		_pos_k[k] = p
	return p


func _speed(q: int, r: int) -> float:
	var k =  key_of(q, r)
	var v: float = _speed_k.get(k, -1.0)
	if v < 0.0:
		var c =  _pos(q, r)
		var off =  surface._noise_off * 0.01
		var h =  hash(Vector3i(q, r, int(surface._noise_off.x)))
		var pin =  float(h & 65535) / 32767.5 - 1.0
		v = exp( - SPEED_K * _relief_mm * relief().get_noise_2d(c.x + off.x, c.y + off.y)) * (1.0 + PIN_K * pin)
		_speed_k[k] = v
	return v


func _edge(ci: int, cj: int) -> void :
	var inside =  Vector2i(clampi(ci, 0, surface.nu - 1), clampi(cj, 0, surface.nv - 1))
	if edge.size() < EDGE_MAX and not _edge_set.has(inside):
		edge.append(inside)
		_edge_set[inside] = true


func _around(q: int, r: int, reach_m: float) -> Array[Vector2i]:
	var c =  _pos(q, r) / BloodProps.cell
	var reach =  reach_m / BloodProps.cell
	var out: Array[Vector2i] = []
	for cj in range(floori(c.y - reach), ceili(c.y + reach) + 1):
		for ci in range(floori(c.x - reach), ceili(c.x + reach) + 1):
			var dx =  float(ci) + 0.5 - c.x
			var dy =  float(cj) + 0.5 - c.y
			if dx * dx + dy * dy <= reach * reach:
				out.append(Vector2i(ci, cj))
	return out


func _reserve(fx: BloodFX, q: int, r: int, now: float, at: float) -> void :
	var k =  key_of(q, r)
	var to =  _pos(q, r) / BloodProps.cell
	var parent: int = _prev.get(k, -1)
	var from =  to
	var t0 =  now
	if parent >= 0:
		from = _pos((parent >> 16) - 32768, (parent & 65535) - 32768) / BloodProps.cell
		t0 = maxf(now, float(_done_t.get(parent, now)))
	var rad =  CAPSULE / BloodProps.cell
	for pid in surface.capsule_pids(from.x, from.y, to.x, to.y, rad, id, EDGE_K):
		var other =  fx.puddle_of(pid)
		if other == null or other == self:
			continue
		fx.merge_puddles(self, other)
		if not alive:
			return
	_units[k] = TAKEN
	units += 1
	_front = maxf(_front, at)
	if _timed:
		var done =  t0 + FILL_T if parent >= 0 else now
		_done_t[k] = done
		_claim(fx, from, to, now, t0, done - t0)
		for n in NEAR:
			var nk =  key_of(q + n.x, r + n.y)
			if int(_units.get(nk, -1)) == TAKEN:
				_claim(fx, to, _pos(q + n.x, r + n.y) / BloodProps.cell, now, maxf(done, float(_done_t.get(nk, done))), 0.0)
		var reach =  CAPSULE * (1.0 + EDGE_K) / BloodProps.cell + UNIT / BloodProps.cell
		if to.x < reach or to.y < reach or to.x + reach > surface.nu or to.y + reach > surface.nv:
			if done <= now:
				_edges_at(q, r)
			else:
				_edge_wait.append([done, q, r])
	elif parent < 0:
		_done_t[k] = now
		_stamp(fx, from, to, now)
		_finish(fx, q, r, now)
	else:
		_done_t[k] = t0 + FILL_T
		_filling.append([k, from, to, t0, 0.0])
	var pu =  _pos(q, r)
	var su =  _speed(q, r)
	var down =  surface.downhill() if surface.sin_a > 0.0001 else Vector2.ZERO
	for n in REACH:
		var nq =  q + n.x
		var nr =  r + n.y
		var nk =  key_of(nq, nr)
		if _units.has(nk):
			continue
		var step =  _pos(nq, nr) - pu
		var d =  step.length()
		var sp =  (su + _speed(nq, nr)) * 0.5
		if down != Vector2.ZERO:
			sp *= exp(step.dot(down) / d * surface.sin_a * SLOPE_K)
		var t =  at + d / sp
		if t < float(_best.get(nk, INF)):
			_best[nk] = t
			_prev[nk] = k
			_heap_push(t, nk)


func _stamp(fx: BloodFX, from: Vector2, to: Vector2, now: float) -> void :
	var got =  surface.claim_capsule(from.x, from.y, to.x, to.y, CAPSULE / BloodProps.cell, id, mm, lm, 
		maxf(lm, fx.keep_mm), now, EDGE_K)
	laid += got[0] * fx.cell_ml
	ml += got[1] * fx.cell_ml
	cells += int(got[2])
	if got[2] > 0.0:
		_note_tiles(from, to)


func _claim(fx: BloodFX, from: Vector2, to: Vector2, now: float, t0: float, dur: float) -> void :
	var got =  surface.claim_capsule_timed(from.x, from.y, to.x, to.y, CAPSULE / BloodProps.cell, id, mm, lm, 
		maxf(lm, fx.keep_mm), now, t0, dur, EDGE_K)
	laid += got[0] * fx.cell_ml
	ml += got[1] * fx.cell_ml
	cells += int(got[2])
	var i =  3
	while i < got.size():
		_later.append([int(got[i]), int(got[i + 1]), got[i + 2]])
		i += 3
	if got[2] > 0.0:
		_note_tiles(from, to)


func _edges_at(q: int, r: int) -> void :
	for e in _around(q, r, CAPSULE * (1.0 + EDGE_K)):
		if not surface.on_face(e.x, e.y):
			_edge(e.x, e.y)


func _due(fx: BloodFX, now: float) -> void :
	if not _later.is_empty():
		var floor_mm =  maxf(lm, fx.keep_mm)
		var j =  0
		for d in _later:
			if float(d[2]) <= now:
				var cur =  surface.claim_cell(int(d[0]), int(d[1]), id, mm, float(d[2]))
				if cur < lm:
					laid += (lm - cur) * fx.cell_ml
				elif cur > floor_mm:
					ml += (cur - floor_mm) * fx.cell_ml
			else:
				_later[j] = d
				j += 1
		_later.resize(j)
	if not _edge_wait.is_empty():
		var j =  0
		for e in _edge_wait:
			if float(e[0]) <= now:
				_edges_at(int(e[1]), int(e[2]))
			else:
				_edge_wait[j] = e
				j += 1
		_edge_wait.resize(j)


func _note_tiles(from: Vector2, to: Vector2) -> void :
	var reach =  CAPSULE * (1.0 + EDGE_K) / BloodProps.cell + 1.0
	var x0 =  clampi(floori(minf(from.x, to.x) - reach), 0, surface.nu - 1) >> surface.ts
	var y0 =  clampi(floori(minf(from.y, to.y) - reach), 0, surface.nv - 1) >> surface.ts
	var x1 =  clampi(floori(maxf(from.x, to.x) + reach), 0, surface.nu - 1) >> surface.ts
	var y1 =  clampi(floori(maxf(from.y, to.y) + reach), 0, surface.nv - 1) >> surface.ts
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			tiles[Vector2i(tx, ty)] = true


func _finish(fx: BloodFX, q: int, r: int, now: float) -> void :
	var c =  _pos(q, r) / BloodProps.cell
	for n in NEAR:
		var nk =  key_of(q + n.x, r + n.y)
		if int(_units.get(nk, -1)) == TAKEN and float(_done_t.get(nk, INF)) <= now:
			_stamp(fx, c, _pos(q + n.x, r + n.y) / BloodProps.cell, now)
	var reach =  CAPSULE * (1.0 + EDGE_K) / BloodProps.cell + UNIT / BloodProps.cell
	if c.x < reach or c.y < reach or c.x + reach > surface.nu or c.y + reach > surface.nv:
		for e in _around(q, r, CAPSULE * (1.0 + EDGE_K)):
			if not surface.on_face(e.x, e.y):
				_edge(e.x, e.y)


func _fill(fx: BloodFX, now: float) -> void :
	var i =  0
	while i < _filling.size():
		var f: Array = _filling[i]
		var t =  clampf((now - float(f[3])) / FILL_T, 0.0, 1.0)
		if t < 1.0 and t < float(f[4]) + FILL_STEP:
			i += 1
			continue
		var from: Vector2 = f[1]
		var to: Vector2 = f[2]
		_stamp(fx, from, from.lerp(to, t), now)
		f[4] = t
		if t >= 1.0:
			var k =  int(f[0])
			_filling[i] = _filling[_filling.size() - 1]
			_filling.resize(_filling.size() - 1)
			_finish(fx, (k >> 16) - 32768, (k & 65535) - 32768, now)
			continue
		i += 1




func grow(fx: BloodFX, dt: float, budget: int) -> int:
	if v3c != null:
		var now =  fx.time
		_c_step(fx, now, v3c.step_a(now, dt, true), false)
		return 0
	_overflow_t = maxf(0.0, _overflow_t - dt)
	if shape != null:
		return _v3_grow(fx, dt)
	if _core != null:
		if _core.busy():
			var mv: PackedFloat64Array = _core.due(fx.time, ml, laid, fx.cell_ml, fx.keep_mm)
			ml = mv[0]
			laid = mv[1]
	elif _timed:
		_due(fx, fx.time)
	else:
		_fill(fx, fx.time)










	if not edge.is_empty() and pending() > 0.0:
		var area =  maxf(cells, 1.0) * BloodProps.cell * BloodProps.cell
		var depth =  pending() * 1e-06 * surface.fx.size_k / area
		var head =  mm * 0.001 + depth
		var over =  SPILL_V * edge.size() * BloodProps.cell * head * dt * 1000000.0
		over = minf(over, pending())
		ml -= over
		_spill += over
	var um =  unit_ml()
	if pending() <= um * 0.5 or (_core.heap_empty() if _core != null else _hk.is_empty()):
		return 0
	var target =  maxf(1.0, ml / um)
	var left =  clampf((target - units) / maxf(units, 1.0), 0.0, 1.0)

	var speed =  FRONT_V * sqrt(maxf(left, 0.02)) * surface.fx.foot
	var perimeter =  2.0 * sqrt(PI * maxf(units, 1.0) * UNIT_AREA)
	_carry += perimeter * speed * dt / UNIT_AREA
	var allow =  mini(int(_carry), budget)
	_carry -= allow
	if _core != null:
		return _drive(fx, _core.grow(allow, um, fx.time, ml, laid, cells, units, _down(), surface.sin_a, fx.cell_ml, fx.keep_mm))
	var took =  0
	while took < allow and not _hk.is_empty() and pending() > um * 0.5:
		var t =  _hc[0]
		var k =  _heap_pop()
		if _units.has(k) or t > float(_best.get(k, INF)) + 1e-06:
			continue
		var q =  (k >> 16) - 32768
		var r =  (k & 65535) - 32768
		var c =  _pos(q, r)
		var ci =  floori(c.x / BloodProps.cell)
		var cj =  floori(c.y / BloodProps.cell)
		if not surface.on_face(ci, cj):
			_units[k] = CLOSED
			_edge(ci, cj)
			continue


		if surface.blocked(ci, cj):
			_units[k] = CLOSED
			continue
		_reserve(fx, q, r, fx.time, t)
		if not alive:
			return took
		took += 1
	return took


func settled() -> bool:
	if v3c != null:
		return v3c.settled()
	if shape != null:
		if _overflow_t > 0.0 or ( not edge.is_empty() and (pending() > 0.0 or _spill >= OVERFLOW_ML)):
			return false
		return _v <= 0.0 and not _draining()
	if not _filling.is_empty() or not _later.is_empty() or not _edge_wait.is_empty() or _overflow_t > 0.0:
		return false
	if _core != null and _core.busy():
		return false
	if not edge.is_empty() and (pending() > 0.0 or _spill >= OVERFLOW_ML):
		return false
	return pending() <= unit_ml() * 0.5 or (_core.heap_empty() if _core != null else _hk.is_empty())




func overflow() -> Array:
	if not v3c.can_overflow() if v3c != null else (edge.is_empty() or _overflow_t > 0.0 or _spill < OVERFLOW_ML):
		return []
	_overflow_t = OVERFLOW_GAP
	var best =  edge[0]
	var best_r =  INF
	for c in edge:
		var r =  surface.pin(c.x, c.y) + BloodRng.f() * 0.15
		if r < best_r:
			best_r = r
			best = c
	var out =  _spill
	_spill = 0.0
	return [best, out]



func absorb(other: BloodPuddle) -> void :
	if v3c != null and other.v3c != null:
		var now =  surface.fx.time
		v3c.absorb(other.v3c, now)
		other.alive = false
		v3c.absorb_finish(now)
		return
	if shape != null:
		_v3_absorb(other)
		return
	ml += other.ml
	laid += other.laid
	cells += other.cells
	units += other.units
	for c in other.edge:
		if edge.size() < EDGE_MAX and not _edge_set.has(c):
			edge.append(c)
			_edge_set[c] = true
	tiles.merge(other.tiles)
	if _core != null:
		_core.absorb(other._core)
		other.alive = false
		return
	for k in other._units:
		_units[k] = other._units[k]
	for k in other._done_t:
		_done_t[k] = other._done_t[k]
	for k in other._pos_k:
		_pos_k[k] = other._pos_k[k]
	_filling.append_array(other._filling)
	_later.append_array(other._later)
	_edge_wait.append_array(other._edge_wait)
	for i in other._hk.size():
		var k =  other._hk[i]
		if _units.has(k):
			continue
		var t =  _front + maxf(float(other._hc[i]) - other._front, 0.0)
		if t < float(_best.get(k, INF)):
			_best[k] = t
			_prev[k] = other._prev.get(k, -1)
			_heap_push(t, k)
	other.alive = false




func flatten() -> void :
	if v3c != null:
		v3c.drop_rows()
		if surface.valid():
			v3c.forget_all()
		return
	if shape != null:
		_v3_drop_rows()
		if _native_ring and surface.valid():
			for c in cores:
				surface.grid.pud_forget(c.key)
	if _core != null:
		_core.flatten(surface.fx.time)
		return
	for k in _units:
		if int(_units[k]) != TAKEN:
			continue
		for c in _around((k >> 16) - 32768, (k & 65535) - 32768, UNIT * 1.3):
			if surface.on_face(c.x, c.y) and surface.pid_at(c.x, c.y) == id:
				surface.set_h(c.x, c.y, minf(surface.get_h(c.x, c.y), lm), surface.fx.time)




const CORE_MAX =  8
const RAY_BINS =  512
const KEEP_MAX =  16
const PUSH_DT =  0.1
const HIDE_IN =  0.03
const LAG_MIN =  0.2
const DRAIN_V =  0.03
const DRAIN_K =  0.5
const UNBLOCK_REACH =  2
const OPEN_DR =  0.02
const OPEN_MIN =  0.02

var cores: Array[BloodPuddleShape] = []
var _native_ring =  false
var _area =  0.0
var _push_at =  0.0
var _tk =  0.0
var _v =  0.0
var _dry =  1000000000.0
var _shed_at =  0
var _fixed =  0.0
var _u_area =  0.0
var _u_t =  -1.0
var _u_dirty =  true
var _edges_dirty =  true


func area_density(fx: BloodFX) -> float:
	return lm * fx.cell_ml / (BloodProps.cell * BloodProps.cell)


func _v3_start(fx: BloodFX, now: float) -> void :
	_native_ring = ring_native and surface.grid != null and surface.grid.has_method(&"pud_lost")
	var c =  Vector2i(floori(_seed_pos.x / BloodProps.cell), floori(_seed_pos.y / BloodProps.cell))
	ml += surface.take(c.x, c.y, BloodFX.CHECK_R, fx.keep_mm)
	var a0 =  PI * pow((BloodFX.CHECK_R + 0.5) * BloodProps.cell, 2.0)
	shape.r = sqrt(minf(ml / area_density(fx), a0) / PI)
	shape.t_k = now
	_tk = now
	_v3_step(fx, now, 0.0, true)


func _c_start(fx: BloodFX, now: float) -> void :
	_native_ring = true
	var c =  Vector2i(floori(_seed_pos.x / BloodProps.cell), floori(_seed_pos.y / BloodProps.cell))
	ml += surface.take(c.x, c.y, BloodFX.CHECK_R, fx.keep_mm)
	var a0 =  PI * pow((BloodFX.CHECK_R + 0.5) * BloodProps.cell, 2.0)
	v3c.start(now, sqrt(minf(ml / area_density(fx), a0) / PI))
	_tk = now
	_c_step(fx, now, v3c.step_a(now, 0.0, false), true)


func _c_step(fx: BloodFX, now: float, others: PackedInt32Array, force: bool) -> void :
	for pid in others:
		var o =  fx.puddle_of(pid)
		if o != null and o != self and o.alive:
			fx.merge_puddles(self, o)
			return
	v3c.step_b(now, force)


func _v3_grow(fx: BloodFX, dt: float) -> int:
	var now =  fx.time
	_v3_advance(now)
	_v3_step(fx, now, dt, false)
	return 0


func _v3_advance(now: float) -> void :
	for c in cores:
		c.r = maxf(c.r + c.v * maxf(now - c.t_k, 0.0), 0.0)
		c.t_k = now
	_tk = now


func _draining() -> bool:
	for c in cores:
		if c.drain:
			return true
	return false


func _drain_r() -> float:
	return BloodPuddleShape.margin(BloodProps.cell) * 0.8


func _start_drain(c: BloodPuddleShape, now: float) -> void :
	_u_dirty = true
	_edges_dirty = true
	if not c.live and not c.drain:
		_fixed -= c.ex
	_clear_film(c)
	c.ex = 0.0
	c.live = false
	c.drain = true
	c.v = - DRAIN_V
	c.key_frame(now, PUSH_DT)


func _v3_step(fx: BloodFX, now: float, dt: float, force: bool) -> void :
	var dens =  area_density(fx)
	_area = _v3_area()
	laid = _area * dens
	if dt > 0.0 and not edge.is_empty() and pending() > 0.0:
		var depth =  pending() * 1e-06 * surface.fx.size_k / maxf(_area, 0.0001)
		var over =  minf(SPILL_V * edge.size() * BloodProps.cell * (mm * 0.001 + depth) * dt * 1000000.0, pending())
		ml -= over
		_spill += over
	var left =  (ml / dens - _area) / maxf(_area, 1e-06)
	var was =  _v
	var still =  pending() <= maxf(laid * 0.002, UNIT_AREA * dens * 0.5) and was <= 0.0
	var room =  false
	for c in cores:
		if c.live and c.a_open >= OPEN_MIN:
			room = true
	var v =  FRONT_V * surface.fx.foot * sqrt(clampf(left, 0.0, 1.0)) if left > 0.002 and not still and room else 0.0
	var dry =  _dry
	if v > 0.0:
		dry = 1000000000.0
	elif dry > 100000000.0:
		dry = now
	_v = v
	_dry = dry
	var top =  0.0
	for c in cores:
		if c.live:
			top = maxf(top, c.r)
	for c in cores:
		if c.drain:
			c.v = - DRAIN_V
		else:
			c.v = (v * maxf(c.r / top, LAG_MIN) if top > 0.0 else v) if c.live and c.a_open >= OPEN_MIN else 0.0
		c.t_dry = dry
	var other =  _v3_touching(fx, _v3_write(fx, now))
	if other != null:
		fx.merge_puddles(self, other)
		return
	if force or (v > 0.0) != (was > 0.0) or ((v > 0.0 or _draining()) and now >= _push_at):
		_push_at = now + PUSH_DT
		for c in cores:
			if c.live or c.drain:
				c.key_frame(now, PUSH_DT)
		_v3_shed(now)
		_v3_push()


func _v3_write(fx: BloodFX, now: float) -> Array[int]:
	var others: Array[int] = []
	var cell =  BloodProps.cell
	var mg =  BloodPuddleShape.margin(cell)
	var floor_mm =  maxf(lm, fx.keep_mm)
	for c in cores:
		if c.r - c.written < cell and (c.v > 0.0 or c.r - c.written < 1e-05):
			continue
		var r0 =  c.written
		c.written = c.r
		var want =  c.reach(c.r)
		if want > c.clear_r:
			c.clear_r = want * 1.5 + 0.1
			surface.scan_blocks(c.centre, c.clear_r)
		if r0 <= 0.0:
			_unblock(c)
		if _native_ring:
			var out: PackedFloat64Array = surface.grid.pud_ring(c.params, r0, c.r, mg, id, mm, floor_mm, now, c.key)
			cells += int(out[0])
			ml += out[1] * fx.cell_ml
			var n_other =  int(out[2])
			for i in range(3, 3 + n_other):
				others.append(int(out[i]))
			var g =  3 + n_other
			while g + 1 < out.size():
				var gi =  int(out[g])
				if gi >= 0:
					c.shaded = true
					surface.mark_gate(gi, int(out[g + 1]))
				else:
					surface.mark_gate(-1 - gi, int(out[g + 1]))
				g += 2
		else:
			_v3_ring_gd(fx, c, r0, now, mg, floor_mm, others)
	return others


func _unblock(c: BloodPuddleShape) -> void :
	var cell =  BloodProps.cell
	if not surface.has_blocks() or not surface.blocked_fast(floori(c.centre.x / cell), floori(c.centre.y / cell)):
		return
	var bm =  float(surface.block_div) * cell
	var b0 =  Vector2i(floori(c.centre.x / bm), floori(c.centre.y / bm))
	var inset =  Vector2(cell, cell) * 0.5
	var best =  Vector2.INF
	var best_d =  INF
	for dj in range( - UNBLOCK_REACH, UNBLOCK_REACH + 1):
		for di in range( - UNBLOCK_REACH, UNBLOCK_REACH + 1):
			var lo =  Vector2(b0 + Vector2i(di, dj)) * bm
			var p =  c.centre.clamp(lo + inset, lo + Vector2(bm, bm) - inset)
			var ci =  floori(p.x / cell)
			var cj =  floori(p.y / cell)
			if not surface.on_face(ci, cj) or surface.blocked_fast(ci, cj):
				continue
			var d =  p.distance_squared_to(c.centre)
			if d < best_d:
				best_d = d
				best = p
	if best_d < INF:
		c.move_to(best)


func _v3_ring_gd(fx: BloodFX, c: BloodPuddleShape, r0: float, now: float, mg: float, floor_mm: float, 
		others: Array[int]) -> void :
	var cell =  BloodProps.cell
	var top =  c.outer(c.r)
	var n =  maxi(ceili(TAU * top / (cell * 0.7)), 12)
	var ix =  1.0 / cell
	var use_rays =  surface.has_blocks() or not c.rays.is_empty()
	if use_rays and c.rays.is_empty():
		c.rays.resize(RAY_BINS)
		c.rays.fill(-1.0)
	var prev =  c.rays.duplicate()
	var holed =  not surface.holes.is_empty()
	for i in n:
		var th =  TAU * float(i) / float(n)
		var u =  Vector2(cos(th), sin(th))
		var e0 =  c.radius_at(th, r0) if r0 > 0.0 else 0.0
		var e1 =  c.radius_at(th, c.r)
		var bin =  _ray_bin(c, th, prev) if use_rays else 0
		for band in 2:
			var a =  e0 if band == 0 else (maxf(e0 - mg, 0.0) if r0 > 0.0 else 0.0)
			var b =  e1 if band == 0 else e1 - mg
			if b <= a:
				continue
			var steps =  ceili((b - a) / (cell * 0.7))
			for j in steps + 1:
				var p =  c.centre + u * (a + (b - a) * float(j) / float(maxi(steps, 1)))
				var ci =  floori(p.x * ix)
				var cj =  floori(p.y * ix)
				if not surface.on_face(ci, cj) or (holed and surface.hole(ci, cj)):
					continue
				if use_rays:
					var d =  p.distance_to(c.centre)
					var shade =  d >= c.rays[bin]
					if not shade and surface.blocked_fast(ci, cj):
						c.rays[bin] = d
						shade = true
					if shade:
						c.shaded = true
						if band == 0:
							var gp =  surface.pid_at(ci, cj)
							if (gp == 0 or gp == id) and not surface.gated(ci, cj):
								surface.set_gate(ci, cj, true)
						continue
				var pid =  surface.pid_at(ci, cj)
				if pid != 0 and pid != id:
					if not others.has(pid):
						others.append(pid)
					continue
				if band == 0:
					if pid == 0:
						surface.set_pid(ci, cj, id)
						if not surface._gates.is_empty() and surface._gates.has(Vector2i(ci, cj)):
							surface.set_gate(ci, cj, false)
					continue
				if pid == id and surface.get_h(ci, cj) >= mm - 1e-06:
					continue
				var cur =  surface.claim_cell(ci, cj, id, mm, now)
				cells += 1
				if cur > floor_mm:
					ml += (cur - floor_mm) * fx.cell_ml


func _v3_area() -> float:
	var clip =  0.0
	var big =  0.0
	var live: Array[BloodPuddleShape] = []
	for c in cores:
		if not c.live and not c.drain:
			continue
		live.append(c)
		var a =  _core_area(c)
		clip += PI * c.r * c.r - a
		big = maxf(big, a)
	if _edges_dirty:
		_edges_dirty = false
		edge.clear()
		_edge_set.clear()
		for c in live:
			var i =  0
			while i + 1 < c.a_edges.size():
				_edge(c.a_edges[i], c.a_edges[i + 1])
				i += 2
	var u =  0.0
	var now =  surface.fx.time
	if live.size() == 1:
		u = PI * live[0].r * live[0].r
		_u_dirty = true
	elif _u_dirty or now >= _push_at - 1e-06 or _u_t < 0.0:
		u = _union(live)
		_u_dirty = false
	else:
		u = _u_area
		for c in live:
			u += c.free * c.v * (now - _u_t)
	_u_area = u
	_u_t = now
	return maxf(_fixed + u - clip, big)


static func _union(cs: Array[BloodPuddleShape]) -> float:
	var total =  0.0
	var n =  cs.size()
	for i in n:
		var a =  cs[i]
		if a.r <= 0.0:
			continue
		var spans: Array[Vector2] = []
		var inside =  false
		for j in n:
			if j == i:
				continue
			var b =  cs[j]
			var d =  a.centre.distance_to(b.centre)
			if d >= a.r + b.r or b.r <= 0.0:
				continue
			if d + a.r <= b.r and (d + a.r < b.r or j < i):
				inside = true
				break
			if d + b.r <= a.r:
				continue
			var mid =  atan2(b.centre.y - a.centre.y, b.centre.x - a.centre.x)
			var h =  acos(clampf((a.r * a.r + d * d - b.r * b.r) / (2.0 * a.r * d), -1.0, 1.0))
			var lo =  fposmod(mid - h, TAU)
			var hi =  lo + 2.0 * h
			if hi > TAU:
				spans.append(Vector2(lo, TAU))
				spans.append(Vector2(0.0, hi - TAU))
			else:
				spans.append(Vector2(lo, hi))
		if inside:
			a.free = 0.0
			continue
		spans.sort_custom( func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
		var at =  0.0
		var free: Array[Vector2] = []
		for sp in spans:
			if sp.x > at:
				free.append(Vector2(at, sp.x))
			at = maxf(at, sp.y)
		if at < TAU:
			free.append(Vector2(at, TAU))
		a.free = 0.0
		for f in free:
			a.free += a.r * (f.y - f.x)
			total += 0.5 * (a.r * a.r * (f.y - f.x) + a.r * (a.centre.x * (sin(f.y) - sin(f.x)) - a.centre.y * (cos(f.y) - cos(f.x))))
	return total


func _own_area(c: BloodPuddleShape) -> float:
	var a =  _core_area(c)
	for o in cores:
		if o != c and (o.live or o.drain):
			a -= _lens(c.r, o.r, c.centre.distance_to(o.centre))
	return maxf(a, 0.0)


func _clear_film(c: BloodPuddleShape) -> void :
	var cell =  BloodProps.cell
	var rad =  c.outer(c.written) - BloodPuddleShape.margin(cell) + cell
	if rad <= 0.0:
		return
	for cj in range(floori((c.centre.y - rad) / cell), floori((c.centre.y + rad) / cell) + 1):
		for ci in range(floori((c.centre.x - rad) / cell), floori((c.centre.x + rad) / cell) + 1):
			if (Vector2(ci + 0.5, cj + 0.5) * cell).distance_squared_to(c.centre) > rad * rad:
				continue
			if surface.on_face(ci, cj) and surface.pid_at(ci, cj) == id:
				surface.set_h(ci, cj, 0.0, -1.0)


func _freeze(c: BloodPuddleShape, now: float) -> void :
	_u_dirty = true
	_edges_dirty = true
	c.live = false
	c.v = 0.0
	c.key_frame(now, PUSH_DT)
	c.ex = _own_area(c)
	_fixed += c.ex


func _core_area(c: BloodPuddleShape) -> float:
	var rr =  c.reach(c.r)
	var inside =  c.centre.x > rr and c.centre.y > rr and c.centre.x + rr < surface.size.x and c.centre.y + rr < surface.size.y
	if inside and not c.a_edges.is_empty():
		c.a_edges = PackedInt32Array()
		_edges_dirty = true
	var a =  PI * c.r * c.r
	if inside and not c.shaded:
		return a
	if c.a_r <= 0.0 or absf(c.r - c.a_r) > BloodProps.cell * 0.5:
		c.a_r = c.r
		if not inside:
			var out: PackedFloat64Array = surface.grid.pud_area(c.params, c.r, rr) if _native_ring else _area_gd(c, rr)
			c.a_val = out[0]
			var ed =  PackedInt32Array()
			for i in range(1, out.size()):
				ed.append(int(out[i]))
			if ed != c.a_edges:
				c.a_edges = ed
				_edges_dirty = true
		c.a_lost = _lost(c, c.r) if c.shaded else 0.0
		c.a_open = 1.0
		if c.shaded:
			var r2 =  c.r + OPEN_DR
			c.a_open = clampf(1.0 - (_lost(c, r2) - c.a_lost) / (PI * (r2 * r2 - c.r * c.r)), 0.0, 1.0)
	var k =  (c.r / c.a_r) * (c.r / c.a_r) if c.a_r > 0.0 else 1.0
	if not inside:
		a = c.a_val * k
	return maxf(a - c.a_lost * k, 0.0)


func _ray_bin(c: BloodPuddleShape, th: float, prev: PackedFloat32Array) -> int:
	var b =  posmod(floori(th / TAU * float(RAY_BINS)), RAY_BINS)
	if c.rays[b] < 0.0:
		var got =  1000000000.0
		for k in range(1, RAY_BINS / 2):
			var a =  prev[(b + k) % RAY_BINS]
			var z =  prev[(b - k + RAY_BINS) % RAY_BINS]
			if a >= 0.0 or z >= 0.0:
				got = minf(a, z) if a >= 0.0 and z >= 0.0 else (a if a >= 0.0 else z)
				break
		c.rays[b] = got
	return b


func _lost(c: BloodPuddleShape, rr: float) -> float:
	return surface.grid.pud_lost(c.key, c.params, rr) if _native_ring else _lost_gd(c, rr)


func _lost_gd(c: BloodPuddleShape, rr: float) -> float:
	if c.rays.is_empty():
		return 0.0
	var dth =  TAU / float(RAY_BINS)
	var lost =  0.0
	for b in RAY_BINS:
		var bd =  c.rays[b]
		if bd < 0.0 or bd > 100000000.0:
			continue
		var ro =  c.radius_at((float(b) + 0.5) * dth, rr)
		if bd < ro:
			lost += 0.5 * (ro * ro - bd * bd) * dth
	return lost


func _area_gd(c: BloodPuddleShape, rr: float) -> PackedFloat64Array:
	var cell =  BloodProps.cell
	var n =  clampi(ceili(TAU * rr / cell), 64, 1024)
	var fw =  surface.nu * cell
	var fh =  surface.nv * cell
	var dth =  TAU / float(n)
	var out =  PackedFloat64Array([0.0])
	var area =  0.0
	for i in n:
		var th =  dth * float(i)
		var u =  Vector2(cos(th), sin(th))
		var tx =  (fw - c.centre.x) / u.x if u.x > 1e-12 else ( - c.centre.x / u.x if u.x < -1e-12 else 1e+30)
		var ty =  (fh - c.centre.y) / u.y if u.y > 1e-12 else ( - c.centre.y / u.y if u.y < -1e-12 else 1e+30)
		var tmax =  maxf(minf(tx, ty), 0.0)
		var rad =  c.radius_at(th, c.r)
		var rc =  minf(rad, tmax)
		area += 0.5 * rc * rc * dth
		if rad >= tmax - 0.5 * cell:
			var e =  c.centre + u * tmax
			out.append(float(clampi(floori(e.x / cell), 0, surface.nu - 1)))
			out.append(float(clampi(floori(e.y / cell), 0, surface.nv - 1)))
	out[0] = area
	return out


static func _lens(a: float, b: float, d: float) -> float:
	if d >= a + b:
		return 0.0
	if d <= absf(a - b):
		return PI * minf(a, b) * minf(a, b)
	var x =  clampf((d * d + a * a - b * b) / (2.0 * d * a), -1.0, 1.0)
	var y =  clampf((d * d + b * b - a * a) / (2.0 * d * b), -1.0, 1.0)
	var k =  maxf(( - d + a + b) * (d + a - b) * (d - a + b) * (d + a + b), 0.0)
	return a * a * acos(x) + b * b * acos(y) - 0.5 * sqrt(k)


func _v3_touching(fx: BloodFX, pids: Array[int]) -> BloodPuddle:
	for pid in pids:
		var o =  fx.puddle_of(pid)
		if o != null and o != self and o.alive:
			return o
	return null


func _v3_push() -> void :
	var cell =  BloodProps.cell
	var fx =  surface.fx
	for c in cores:
		var still =  not c.live and not c.drain
		if still and c.sent_pid == id and c.sent_dry == c.t_dry:
			continue
		c.sent_pid = id if still else 0
		c.sent_dry = c.t_dry
		c.pushed = maxf(c.pushed, c.reach(maxf(c.d_cap, c.r)))
		var rr =  c.pushed
		var x0 =  clampi(floori((c.centre.x - rr) / cell), 0, surface.nu - 1) >> surface.ts
		var y0 =  clampi(floori((c.centre.y - rr) / cell), 0, surface.nv - 1) >> surface.ts
		var x1 =  clampi(floori((c.centre.x + rr) / cell), 0, surface.nu - 1) >> surface.ts
		var y1 =  clampi(floori((c.centre.y + rr) / cell), 0, surface.nv - 1) >> surface.ts
		var rows =  c.rows(id)
		var span =  float(1 << surface.ts) * cell
		for ty in range(y0, y1 + 1):
			for tx in range(x0, x1 + 1):
				var lo =  Vector2(tx, ty) * span
				if c.centre.distance_squared_to(c.centre.clamp(lo, lo + Vector2(span, span))) > rr * rr:
					continue
				var t =  surface.tile_at(tx << surface.ts, ty << surface.ts, true)
				if t == null:
					continue
				tiles[Vector2i(tx, ty)] = true
				t.touched = fx.time
				t.put_pud(c.key, rows, mm)
				fx.pud_dirty[t] = true


func _v3_take(keys: Array[int]) -> void :
	for k in tiles:
		var t: BloodTile = surface.tiles.get(k)
		if t == null:
			continue
		var changed =  false
		for key in keys:
			changed = t.take_pud(key) or changed
		if changed:
			surface.fx.pud_dirty[t] = true


func _v3_drop_rows() -> void :
	var keys: Array[int] = []
	for c in cores:
		keys.append(c.key)
	_v3_take(keys)


func _v3_absorb(other: BloodPuddle) -> void :
	var now =  surface.fx.time
	_v3_advance(now)
	ml += other.ml
	cells += other.cells
	_spill += other._spill
	if other.shape != null:
		other._v3_advance(now)
		other._v3_drop_rows()
		_v = maxf(_v, other._v)
		_fixed += other._fixed
		if _v > 0.0:
			_dry = 1000000000.0
		for c in other.cores:
			if c.t_join < -100000000.0:
				c.t_join = now
			c.r = maxf(c.r, c.written)
			cores.append(c)
		_u_dirty = true
		_edges_dirty = true
		for c in cores:
			c.t_dry = _dry
			c.key_frame(now, PUSH_DT)
	tiles.merge(other.tiles)
	other.alive = false
	_push_at = now
	var top =  0.0
	for c in cores:
		top = maxf(top, c.r)
	var dr =  _drain_r()
	for c in cores:
		if not c.drain and c.r <= dr and c.r < top * DRAIN_K:
			_start_drain(c, now)
	_v3_trim(now)
	_v3_push()


func _v3_trim(now: float) -> void :
	var live: Array[BloodPuddleShape] = []
	for c in cores:
		if c.live:
			live.append(c)
	if live.size() > CORE_MAX:
		live.sort_custom( func(a: BloodPuddleShape, b: BloodPuddleShape) -> bool: return a.r < b.r)
		for i in live.size() - CORE_MAX:
			if live[i].r <= _drain_r():
				_start_drain(live[i], now)
			else:
				_freeze(live[i], now)
	var kept =  0
	for c in cores:
		kept += 0 if c.drain else 1
	while kept > KEEP_MAX:
		var drop =  -1
		var best =  INF
		for i in cores.size():
			if not cores[i].live and not cores[i].drain and cores[i].ex < best:
				best = cores[i].ex
				drop = i
		if drop < 0:
			break
		_start_drain(cores[drop], now)
		kept -= 1


func _v3_shed(now: float) -> void :
	var dried: Array[int] = []
	var j =  0
	while j < cores.size():
		if cores[j].drain and cores[j].r <= 0.0 and cores[j].shown(now) <= 0.0 and cores.size() > 1:
			dried.append(cores[j].key)
			cores.remove_at(j)
			continue
		j += 1
	_v3_forget(dried)
	if cores.size() < 2:
		return
	var i =  _shed_at % cores.size()
	_shed_at += 1
	if _cover_frac(i, now, HIDE_IN, 24) >= 1.0:
		var key =  cores[i].key
		if not cores[i].live and not cores[i].drain:
			_fixed -= cores[i].ex
		cores.remove_at(i)
		_v3_forget([key])


func _v3_forget(gone: Array[int]) -> void :
	if gone.is_empty():
		return
	_u_dirty = true
	_edges_dirty = true
	if _native_ring:
		for k in gone:
			surface.grid.pud_forget(k)
	_v3_take(gone)
	if not cores.has(shape):
		shape = cores[0]


func _cover_frac(i: int, now: float, inset: float, n: int) -> float:
	var c =  cores[i]
	var rc =  maxf(c.d_cap, c.r)
	var hit =  0
	for k in n:
		var p =  c.edge_point(TAU * float(k) / float(n), rc)
		for j in cores.size():
			if j != i and cores[j].covers(p, minf(cores[j].shown(now), cores[j].r), - inset):
				hit += 1
				break
		if inset > 0.0 and hit <= k:
			return 0.0
	return float(hit) / float(n)


func v3_covers(p: Vector2, slack: float) -> bool:
	if v3c != null:
		return v3c.covers(p, slack, surface.fx.time)
	if shape == null:
		return false
	var dt =  maxf(surface.fx.time - _tk, 0.0)
	for c in cores:
		if c.covers(p, maxf(c.r + c.v * dt, 0.0), slack):
			return true
	return false




func _heap_push(cost: float, key: int) -> void :
	_hc.append(cost)
	_hk.append(key)
	var i =  _hc.size() - 1
	while i > 0:
		var p =  (i - 1) >> 1
		if _hc[p] <= cost:
			break
		_hc[i] = _hc[p]
		_hk[i] = _hk[p]
		i = p
	_hc[i] = cost
	_hk[i] = key


func _heap_pop() -> int:
	var top =  _hk[0]
	var last_c =  _hc[_hc.size() - 1]
	var last_k =  _hk[_hk.size() - 1]
	_hc.resize(_hc.size() - 1)
	_hk.resize(_hk.size() - 1)
	var n =  _hc.size()
	if n == 0:
		return top
	var i =  0
	while true:
		var l =  i * 2 + 1
		if l >= n:
			break
		var r =  l + 1
		var c =  l
		if r < n and _hc[r] < _hc[l]:
			c = r
		if _hc[c] >= last_c:
			break
		_hc[i] = _hc[c]
		_hk[i] = _hk[c]
		i = c
	_hc[i] = last_c
	_hk[i] = last_k
	return top
