













class_name BloodAudio
extends RefCounted

const CELL =  0.5
const SPLASH_ML =  1.0
const SPLASH_TAU =  0.15
const SPLASH_GAP =  0.9

const SPLASH_FULL_ML =  8.0
const SPLASH_DB =  Vector2(-10.0, 0.0)


const DRIP_ML =  0.02
const DRIP_HEIGHT =  0.2
const DRIP_SPEED =  2.0


const DRIP_GAP =  Vector2(0.2, 0.5)
const DRIP_GAP_ALL =  0.07


const DRIP_FULL_ML =  0.25
const DRIP_DB =  Vector2(-10.0, 0.0)
const DRIP_FULL_SPEED =  4.0
const DRIP_SLOW_DB =  5.0

const STREAM_ML =  0.25

const MAX_CELLS =  512



var _cells: Dictionary = {}
var _drip_next =  0.0




func landed(fx: Node, pos: Vector3, collider: Object, speed: float, ml: float, n: int) -> void :
	if n > 1 or collider is DollPart:
		return
	var now =  _now()
	var c =  _cell(pos)
	_splash(fx, c, pos, ml, now)
	if ml >= DRIP_ML and speed >= DRIP_SPEED:
		var db =  lerpf(DRIP_DB.x, DRIP_DB.y, clampf(inverse_lerp(DRIP_ML, DRIP_FULL_ML, ml), 0.0, 1.0))
		db -= DRIP_SLOW_DB * (1.0 - clampf(speed / DRIP_FULL_SPEED, 0.0, 1.0))
		_drip(fx, c, pos, db, now)




func poured(fx: Node, pos: Vector3, fall: float, ml: float) -> void :
	var now =  _now()
	var c =  _cell(pos)
	_splash(fx, c, pos, ml, now)
	if fall < DRIP_HEIGHT:
		return
	c.stream = float(c.stream) + ml
	if float(c.stream) >= STREAM_ML:
		c.stream = 0.0
		_drip(fx, c, pos, lerpf(DRIP_DB.x, DRIP_DB.y, 0.5), now)


func clear() -> void :
	_cells.clear()


func _splash(fx: Node, c: Dictionary, pos: Vector3, ml: float, now: float) -> void :
	c.acc = float(c.acc) * exp( - (now - float(c.t)) / SPLASH_TAU) + ml
	c.t = now
	if float(c.acc) < SPLASH_ML or now < float(c.splash):
		return
	var k =  clampf(inverse_lerp(SPLASH_ML, SPLASH_FULL_ML, float(c.acc)), 0.0, 1.0)
	c.acc = 0.0
	c.splash = now + SPLASH_GAP

	c.drip = maxf(float(c.drip), now + DRIP_GAP.y)
	BloodFX.later(Sfx.play_point.bind(fx, pos, "blood_splash", lerpf(SPLASH_DB.x, SPLASH_DB.y, k), "gore"))


func _drip(fx: Node, c: Dictionary, pos: Vector3, db: float, now: float) -> void :
	if now < float(c.drip) or now < _drip_next:
		return
	c.drip = now + BloodRng.r(DRIP_GAP.x, DRIP_GAP.y)
	_drip_next = now + DRIP_GAP_ALL
	BloodFX.later(Sfx.play_point.bind(fx, pos, "blood_drip", db, "drip"))


func _cell(pos: Vector3) -> Dictionary:
	var key =  Vector3i((pos / CELL).floor())
	var c: Dictionary = _cells.get(key, {})
	if c.is_empty():
		if _cells.size() >= MAX_CELLS:
			_cells.clear()
		c = {"acc": 0.0, "t": 0.0, "splash": 0.0, "drip": 0.0, "stream": 0.0}
		_cells[key] = c
	return c


static func _now() -> float:
	return BloodFX.clock_at if BloodFX.in_job else Sfx.clock()
