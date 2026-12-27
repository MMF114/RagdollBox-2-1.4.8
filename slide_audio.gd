class_name SlideAudio
extends Node3D

const LOOP =  "res://resources/sfx/slide_loop_01.wav"
const START =  "slide_start"
const MIN_SPEED =  1.5
const FULL_SPEED =  8.0
const LOOP_DB =  0.0
const LOW_DB =  -14.0
const FADE_IN =  0.08
const FADE_OUT =  0.18
const PITCH =  Vector2(0.86, 1.1)

static var _loop: AudioStreamWAV

var pose: SlidePose

var _voice: AudioStreamPlayer3D
var _was =  false
var _gain =  0.0


func _ready() -> void :
	if Net.dedicated:
		set_process(false)
		return
	_voice = AudioStreamPlayer3D.new()
	_voice.name = "SlideLoop"
	_voice.stream = _loop_stream()
	_voice.bus = Audio.bus_of("step")
	var r: Dictionary = Sfx.RANGES.step
	_voice.unit_size = float(r.unit_size)
	_voice.max_distance = float(r.max_distance)
	_voice.max_db = 0.0
	add_child(_voice)


static func _loop_stream() -> AudioStreamWAV:
	if _loop == null and ResourceLoader.exists(LOOP):
		_loop = load(LOOP) as AudioStreamWAV
	return _loop


func _process(dt: float) -> void :
	if pose == null or _voice == null:
		return
	var on =  pose.on and not Sfx.silent
	if on and not _was:
		Sfx.play_at(self, START, 0.0, "step")
		if _voice.stream != null:
			_voice.play(randf() * maxf(_voice.stream.get_length() - 0.1, 0.0))
	_was = on
	var k =  clampf((pose.speed - MIN_SPEED) / (FULL_SPEED - MIN_SPEED), 0.0, 1.0)
	_gain = move_toward(_gain, 1.0 if on else 0.0, dt / (FADE_IN if on else FADE_OUT))
	if _gain <= 0.0:
		if _voice.playing:
			_voice.stop()
		return
	_voice.volume_db = linear_to_db(_gain) + lerpf(LOW_DB, LOOP_DB, k)
	_voice.pitch_scale = lerpf(PITCH.x, PITCH.y, k)
