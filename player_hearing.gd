class_name PlayerHearing
extends Node

const OPEN_HZ =  20500.0
const MUFFLE_HZ =  500.0
const MUFFLE_RES =  0.78
const OPEN_RES =  0.5
const BRAIN_HZ =  3000.0
const BRAIN_DRIVE =  0.4
const BRAIN_CHORUS =  0.6
const LFO_HZ =  1.2
const LFO_CUTOFF =  0.5
const LFO_DRIVE =  0.5
const BLOW_OVER =  0.25
const BLOW_UP =  30.0
const BLOW_DOWN =  0.5
const BLOW_DRIVE =  0.3
const BLOW_CUTOFF =  0.6
const BLOW_AVG =  2.0
const EASE =  8.0
const REST =  0.01
const MUFFLE_DB =  -8.0
const GONE_TIME =  4.0
const BACK_TIME =  1.0
const GONE_HZ =  200.0
const GONE_DB =  -40.0

const HEART_DB =  -6.0

const UNDER_HZ =  520.0
const UNDER_RES =  1.1
const UNDER_DB =  -5.0
const UNDER_WET =  0.3
const UNDER_EASE =  14.0

const RING_SPL =  150.0
const RING_SPAN =  35.0
const RING_TIME =  Vector2(1.5, 20.0)
const RING_DB =  -10.0
const RING_ATTACK =  0.08
const TTS_HZ =  1100.0
const TTS_DB =  -16.0

var vitals: PlayerVitals

var _ring: AudioStreamPlayer
var _heart: AudioStreamPlayer
var _cut =  OPEN_HZ
var _res =  OPEN_RES
var _drive =  0.0
var _wet =  0.0
var _amp =  0.0
var _blow =  0.0
var _avg =  0.0
var _t =  0.0
var _ring_left =  0.0
var _ring_len =  1.0
var _ring_level =  0.0
var _ring_age =  0.0
var _gone =  0.0
var _held =  0.0
var _under =  0.0
var _rv_wet =  0.0


func _ready() -> void :
	Audio.bus_of("vitals")
	_ring = _loop("vitals_tinnitus")
	_heart = AudioStreamPlayer.new()
	_heart.bus = &"Vitals"
	var poly =  AudioStreamPolyphonic.new()
	poly.polyphony = 4
	_heart.stream = poly
	add_child(_heart)
	if vitals != null:
		vitals.heartbeat.connect(_on_beat)
		vitals.blast_heard.connect(_on_blast)


func _loop(id: String) -> AudioStreamPlayer:
	var p =  AudioStreamPlayer.new()
	p.bus = &"Vitals"
	var path =  Sfx.DIR + id + ".wav"
	if ResourceLoader.exists(path):
		var wav =  (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(roundi(wav.get_length() * wav.mix_rate) - 1, 1)
		p.stream = wav
	p.volume_db = -80.0
	add_child(p)
	return p


func _audible(key: String) -> bool:
	return not GameSettings.ragdoll_death and GameSettings.fx_on(key, false) and not Possession.live()


func _on_beat(strength: float) -> void :
	if not _audible("heartbeat_audio") or vitals == null:
		return
	var k =  vitals.beat_audible() * strength
	if k <= 0.02:
		return
	if not _heart.playing:
		_heart.play()
	var pb =  _heart.get_stream_playback() as AudioStreamPlaybackPolyphonic
	var s =  Sfx.stream("vitals_heart")
	if pb == null or s == null:
		return
	pb.play_stream(s, 0.0, HEART_DB + linear_to_db(k), lerpf(1.0, 1.08, clampf((vitals.heart_rate - 90.0) / 60.0, 0.0, 1.0)))


func _on_blast(spl: float, _kpa: float) -> void :
	if not _audible("tinnitus"):
		return
	var k =  clampf((spl - RING_SPL) / RING_SPAN, 0.0, 1.0)
	if spl < RING_SPL:
		return
	var dur =  lerpf(RING_TIME.x, RING_TIME.y, pow(k, 1.3))
	var level =  lerpf(0.3, 1.0, k)
	var now =  _ring_level * _ring_env()
	if level >= now:
		_ring_len = dur
		_ring_left = dur
		_ring_level = level
		_ring_age = 0.0
		_ring.pitch_scale = randf_range(0.94, 1.06)


func _ring_env() -> float:
	if _ring_left <= 0.0:
		return 0.0
	var attack =  clampf(_ring_age / RING_ATTACK, 0.0, 1.0)
	return attack * pow(clampf(_ring_left / _ring_len, 0.0, 1.0), 0.8)


func _process(dt: float) -> void :
	if vitals == null:
		return
	_t += dt
	if _ring_left > 0.0:
		_ring_left -= dt
		_ring_age += dt
	var ring =  _ring_level * _ring_env()
	var hearing =  _audible("hearing")
	var dead =  vitals.bleeding != null and vitals.bleeding.dead
	var gone_to =  1.0 if dead and hearing else 0.0
	_gone = move_toward(_gone, gone_to, dt / (GONE_TIME if gone_to > 0.0 else BACK_TIME))
	var g =  smoothstep(0.0, 1.0, _gone)
	var m =  0.0
	if hearing:
		if dead:
			m = _held
		else:
			m = vitals.muffle()
			_held = m
	m = maxf(m, g)
	var b =  0.0 if dead or not hearing else vitals.brain_level()
	_tick_blowout(dt, b)
	var lfo =  0.5 - 0.5 * sin(_t * TAU * LFO_HZ)
	var cut =  exp(lerpf(log(OPEN_HZ), log(MUFFLE_HZ), m))
	cut = minf(cut, exp(lerpf(log(OPEN_HZ), log(BRAIN_HZ), b)))
	cut *= 1.0 - LFO_CUTOFF * b * BRAIN_DRIVE * lfo
	cut *= 1.0 - BLOW_CUTOFF * _blow * b
	cut = minf(cut, exp(lerpf(log(OPEN_HZ), log(TTS_HZ), ring)))
	cut = minf(cut, exp(lerpf(log(OPEN_HZ), log(GONE_HZ), g)))
	var res =  lerpf(OPEN_RES, MUFFLE_RES, m)
	var drive =  BRAIN_DRIVE * b * (1.0 - LFO_DRIVE * lfo) + BLOW_DRIVE * _blow * b
	var wet =  BRAIN_CHORUS * b
	_under = move_toward(_under, WaterView.listener_under(self), UNDER_EASE * dt)
	var u =  smoothstep(0.0, 1.0, _under)
	cut = minf(cut, exp(lerpf(log(OPEN_HZ), log(UNDER_HZ), u)))
	res = maxf(res, lerpf(OPEN_RES, UNDER_RES, u))
	var amp =  MUFFLE_DB * m + TTS_DB * ring + GONE_DB * g + UNDER_DB * u
	_rv_wet = UNDER_WET * u
	var e =  1.0 - exp( - EASE * dt)
	_cut = exp(lerpf(log(_cut), log(cut), e))
	_res = lerpf(_res, res, e)
	_drive = lerpf(_drive, drive, e)
	_wet = lerpf(_wet, wet, e)
	_amp = lerpf(_amp, amp, e)
	_apply()
	_set_level(_ring, ring * db_to_linear(RING_DB) if _audible("tinnitus") else 0.0)


func _tick_blowout(dt: float, b: float) -> void :
	var i =  AudioServer.get_bus_index(&"Hearing")
	if i < 0:
		return
	var peak =  maxf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(i, 0)), 
		db_to_linear(AudioServer.get_bus_peak_volume_right_db(i, 0)))
	_avg = lerpf(_avg, peak, 1.0 - exp( - dt / BLOW_AVG))
	var want =  clampf((peak - _avg) / BLOW_OVER, 0.0, 1.0) if b > REST else 0.0
	if want > _blow:
		_blow = move_toward(_blow, want, BLOW_UP * dt)
	else:
		_blow = move_toward(_blow, want, BLOW_DOWN * dt)


func _apply() -> void :
	var lp =  Audio.hearing_effect("low_pass") as AudioEffectLowPassFilter
	var dist =  Audio.hearing_effect("distortion") as AudioEffectDistortion
	var ch =  Audio.hearing_effect("chorus") as AudioEffectChorus
	var amp =  Audio.hearing_effect("amplify") as AudioEffectAmplify
	var filtered =  _cut < OPEN_HZ * 0.97
	if lp != null:
		lp.cutoff_hz = _cut
		lp.resonance = _res
	Audio.set_hearing_effect("low_pass", filtered)
	if dist != null:
		dist.drive = clampf(_drive, 0.0, 0.95)
	Audio.set_hearing_effect("distortion", _drive > REST)
	if ch != null:
		ch.wet = clampf(_wet, 0.0, 1.0)
	Audio.set_hearing_effect("chorus", _wet > REST)
	if amp != null:
		amp.volume_db = _amp
	Audio.set_hearing_effect("amplify", _amp < -0.05)
	var rv =  Audio.hearing_effect("reverb") as AudioEffectReverb
	if rv != null:
		rv.wet = _rv_wet
	Audio.set_hearing_effect("reverb", _rv_wet > REST)


func _set_level(p: AudioStreamPlayer, k: float) -> void :
	if p == null or p.stream == null:
		return
	if k <= REST:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(k)
	if not p.playing:
		p.play(randf() * maxf(0.0, p.stream.get_length() - 0.1))


func _exit_tree() -> void :
	for n in ["low_pass", "distortion", "chorus", "amplify", "reverb"]:
		Audio.set_hearing_effect(n, false)
