class_name WindAudio
extends Node

const RATE =  16000.0
const START =  8.0
const FULL =  80.0
const PEAK_DB =  -20.0
const LOW_HZ =  200.0
const HIGH_HZ =  850.0
const DC_HZ =  35.0
const GUST_HZ =  0.5
const GUST =  Vector2(0.8, 1.1)
const BUFFET_HZ =  9.0
const BUFFET =  0.4
const SMOOTH =  4.0
const TELEPORT =  300.0

var player: Player

var _out: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback
var _from =  Vector3.INF
var _was_down =  false
var _speed =  0.0
var _lp1 =  PackedFloat32Array([0.0, 0.0])
var _lp2 =  PackedFloat32Array([0.0, 0.0])
var _dc =  PackedFloat32Array([0.0, 0.0])
var _buf_a =  PackedFloat32Array([0.5, 0.5])
var _buf_b =  PackedFloat32Array([0.5, 0.5])
var _buf_t =  PackedFloat32Array([0.0, 0.0])
var _gust_a =  PackedFloat32Array([1.0, 1.0])
var _gust_b =  PackedFloat32Array([1.0, 1.0])
var _gust_t =  PackedFloat32Array([0.0, 0.5])
var _gust_now =  PackedFloat32Array([1.0, 1.0])
var _amp =  0.0
var _fc =  LOW_HZ


func _ready() -> void :
	var gen =  AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.15
	_out = AudioStreamPlayer.new()
	_out.stream = gen
	_out.bus = Audio.bus_of("body")
	add_child(_out)


func _physics_process(dt: float) -> void :
	if player == null or dt <= 0.0:
		return
	var down =  player.is_down()
	var at =  player.ragdoll.body("pelvis").global_position if down else player.global_position
	if down != _was_down:
		_from = Vector3.INF
		_was_down = down
	if _from != Vector3.INF:
		var v =  at.distance_to(_from) / dt
		if v < TELEPORT:
			_speed = lerpf(_speed, v, 1.0 - exp( - SMOOTH * dt))
	_from = at


func _process(dt: float) -> void :
	if player == null or dt <= 0.0:
		return
	var k =  clampf((_speed - START) / (FULL - START), 0.0, 1.0)
	if k <= 0.0 and _amp <= 0.0005:
		if _out.playing:
			_out.stop()
			_pb = null
			_lp1.fill(0.0)
			_lp2.fill(0.0)
			_dc.fill(0.0)
		return
	if not _out.playing:
		_out.play()
		_pb = _out.get_stream_playback() as AudioStreamGeneratorPlayback
	if _pb == null:
		return
	_fill(dt, k)


func _fill(dt: float, k: float) -> void :
	var n =  _pb.get_frames_available()
	if n > 0:
		_pb.push_buffer(synth(n, dt, k))


func synth(n: int, dt: float, k: float) -> PackedVector2Array:
	for c in 2:
		_gust_t[c] += dt * GUST_HZ * (1.0 + 0.3 * c)
		if _gust_t[c] >= 1.0:
			_gust_t[c] -= 1.0
			_gust_a[c] = _gust_b[c]
			_gust_b[c] = randf_range(GUST.x, GUST.y)
	var gust =  PackedFloat32Array([
		lerpf(_gust_a[0], _gust_b[0], smoothstep(0.0, 1.0, _gust_t[0])), 
		lerpf(_gust_a[1], _gust_b[1], smoothstep(0.0, 1.0, _gust_t[1])), 
	])
	var amp_to =  db_to_linear(PEAK_DB) * pow(k, 1.2)
	var fc_to =  lerpf(LOW_HZ, HIGH_HZ, k)
	var depth =  BUFFET * pow(k, 1.5)
	var dc_a =  1.0 - exp( - TAU * DC_HZ / RATE)
	var step =  BUFFET_HZ / RATE
	var a0 =  PackedFloat32Array()
	var a1 =  PackedFloat32Array()
	for c in 2:
		a0.append(1.0 - exp( - TAU * _fc * (0.85 + 0.25 * _gust_now[c]) / RATE))
		a1.append(1.0 - exp( - TAU * fc_to * (0.85 + 0.25 * gust[c]) / RATE))
	var buf =  PackedVector2Array()
	buf.resize(n)
	var inv =  1.0 / float(n)
	for i in n:
		var s =  float(i) * inv
		var amp =  lerpf(_amp, amp_to, s)
		var out =  Vector2.ZERO
		for c in 2:
			var g =  lerpf(_gust_now[c], gust[c], s)
			var a =  lerpf(a0[c], a1[c], s)
			_lp1[c] += (randf() * 2.0 - 1.0 - _lp1[c]) * a
			_lp2[c] += (_lp1[c] - _lp2[c]) * a
			_dc[c] += (_lp2[c] - _dc[c]) * dc_a
			_buf_t[c] += step * (1.0 + 0.23 * c)
			if _buf_t[c] >= 1.0:
				_buf_t[c] -= 1.0
				_buf_a[c] = _buf_b[c]
				_buf_b[c] = randf()
			var flutter =  lerpf(_buf_a[c], _buf_b[c], smoothstep(0.0, 1.0, _buf_t[c]))
			var y =  (_lp2[c] - _dc[c]) * (2.0 - a) / a * amp * g * (1.0 + depth * (flutter * 2.0 - 1.0))
			if c == 0:
				out.x = y
			else:
				out.y = y
		buf[i] = out
	_amp = amp_to
	_fc = fc_to
	_gust_now = gust
	return buf
