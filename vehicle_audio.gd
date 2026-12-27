class_name VehicleAudio
extends Node3D

const DIR =  "res://resources/sfx/"
const LOW_RPM =  1000.0
const HIGH_RPM =  4000.0
const BLEND =  Vector2(1800.0, 3400.0)
const ENGINE_DB =  -6.0
const LOAD_DB =  5.0
const IDLE_DB =  -4.0
const SKID_DB =  -3.0
const HORN_DB =  0.0
const HORN_RELEASE =  0.06
const RUN_AFTER =  4.0
const REACH =  {"unit_size": 4.0, "max_distance": 120.0}

static var _loops =  {}

var car: Vehicle
var _low: AudioStreamPlayer3D
var _high: AudioStreamPlayer3D
var _skid: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _fire: AudioStreamPlayer3D
var _run =  0.0
var _was_driven =  false
var _load =  0.0
var _skid_gain =  0.0
var _horn_gain =  0.0


static func loop(id: String) -> AudioStreamWAV:
	if _loops.has(id):
		return _loops[id]
	var path =  DIR + id + "_01.wav"
	var s: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		s = (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
		if s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
	_loops[id] = s
	return s


func _ready() -> void :
	if Net.dedicated:
		set_process(false)
		return
	_low = _voice("EngineLow", "veh_engine_low")
	_high = _voice("EngineHigh", "veh_engine_high")
	_skid = _voice("Skid", "veh_skid")
	_horn = _voice("Horn", "veh_horn")
	_fire = _voice("Fire", "veh_fire")


func _voice(n: String, id: String) -> AudioStreamPlayer3D:
	var v =  AudioStreamPlayer3D.new()
	v.name = n
	v.stream = loop(id)
	v.bus = Audio.bus_of("hit")
	v.unit_size = float(REACH.unit_size)
	v.max_distance = float(REACH.max_distance)
	v.max_db = 0.0
	add_child(v)
	return v


func _process(dt: float) -> void :
	if car == null or Sfx.silent:
		return
	var driven =  car.controlled
	if driven and not _was_driven and _run <= 0.0:
		Sfx.play_at(car, "veh_start", -2.0, "hit")
	_was_driven = driven
	_run = RUN_AFTER if driven else maxf(_run - dt, 0.0)
	_engine(dt, _run > 0.0 and not car.wrecked)
	_tires(dt)
	_horn_mix(dt, car.horn and not car.wrecked)
	_mix(_fire, car.burning, 0.0, 1.0)


func _engine(dt: float, on: bool) -> void :
	if not on:
		_mix(_low, false, 0.0, 1.0)
		_mix(_high, false, 0.0, 1.0)
		return
	_load = move_toward(_load, car.throttle, dt * 4.0)
	var rpm =  car.rpm
	var k =  smoothstep(BLEND.x, BLEND.y, rpm)
	var base =  ENGINE_DB + lerpf(IDLE_DB, LOAD_DB, _load)
	_mix(_low, k < 0.999, base + linear_to_db(maxf(1.0 - k, 0.001)), clampf(rpm / LOW_RPM, 0.5, 3.5))
	_mix(_high, k > 0.001, base + linear_to_db(maxf(k, 0.001)), clampf(rpm / HIGH_RPM, 0.4, 1.8))


func _tires(dt: float) -> void :
	var s =  0.0
	var v =  0.0
	for w in car.wheels:
		if w.grounded:
			s = maxf(s, w.skid)
			v = maxf(v, w.slide_v)
	var want =  s * clampf(v / 6.0, 0.0, 1.0)
	_skid_gain = move_toward(_skid_gain, want, dt * 5.0)
	var on =  _skid_gain > 0.02
	if on or _skid != null and _skid.playing:
		_mix(_skid, on, SKID_DB + linear_to_db(maxf(_skid_gain, 0.001)), lerpf(0.85, 1.1, clampf(v / 15.0, 0.0, 1.0)))


func _horn_mix(dt: float, on: bool) -> void :
	if _horn == null or _horn.stream == null:
		return
	if on:
		_horn_gain = 1.0
		_horn.volume_db = HORN_DB
		if not _horn.playing:
			_horn.play(0.0)
		return
	if not _horn.playing:
		return
	_horn_gain = move_toward(_horn_gain, 0.0, dt / HORN_RELEASE)
	if _horn_gain <= 0.0:
		_horn.stop()
	else:
		_horn.volume_db = HORN_DB + linear_to_db(_horn_gain)


func _mix(v: AudioStreamPlayer3D, on: bool, db: float, pitch: float) -> void :
	if v == null or v.stream == null:
		return
	if not on:
		if v.playing:
			v.stop()
		return
	v.volume_db = db
	v.pitch_scale = pitch
	if not v.playing:
		v.play(randf() * maxf(v.stream.get_length() - 0.05, 0.0))
