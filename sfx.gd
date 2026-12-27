



















class_name Sfx
extends RefCounted

const DIR =  "res://resources/sfx/"
const MAX_VARIANTS =  24
const RANDOM_PITCH =  1.03
const RANDOM_VOLUME_DB =  1.0
const POLYPHONY =  32



const RANGES =  {

	"gunshot": {"unit_size": 30.0, "max_distance": 0.0}, 
	"suppressed": {"unit_size": 9.0, "max_distance": 0.0}, 

	"handling": {"unit_size": 1.5, "max_distance": 30.0}, 
	"bow": {"unit_size": 5.0, "max_distance": 120.0}, 
	"step": {"unit_size": 2.0, "max_distance": 45.0}, 
	"stomp": {"unit_size": 5.0, "max_distance": 70.0}, 

	"impact": {"unit_size": 1.5, "max_distance": 25.0}, 
	"hit": {"unit_size": 4.0, "max_distance": 70.0}, 

	"explosion": {"unit_size": 50.0, "max_distance": 0.0}, 

	"debris": {"unit_size": 8.0, "max_distance": 90.0}, 

	"body": {"unit_size": 2.0, "max_distance": 40.0}, 


	"gore": {"unit_size": 2.0, "max_distance": 40.0}, 

	"drip": {"unit_size": 0.8, "max_distance": 14.0}, 
	"tool": {"unit_size": 2.5, "max_distance": 40.0}, 
	"voice": {"unit_size": 4.5, "max_distance": 45.0}, 
	"shout": {"unit_size": 10.0, "max_distance": 120.0}, 
}

const GUNSHOT_DB =  5.0
const LOUD_REACHES =  ["gunshot", "suppressed"]


const GROUP_DB =  {


	"wpn_svd_fire": -4.0, 
	"wpn_svd_fire_sup": -4.0, 
	"wpn_m870_fire": -6.0, 
	"wpn_m32_fire": -4.0, 
}



static var trace: Array = []
static var tracing =  false

static var _streams: Dictionary = {}
static var _lengths: Dictionary = {}
static var _mod: Dictionary = {}
const VOICE_TAIL =  0.5


const POINT_HOSTS =  16
const UNRECORDED: Array[String] = [
	"wpn_crowbar_draw", "wpn_crowbar_holster", 
	"grenade_bounce", "med_cap_off", "med_cap_click", "door_latch", 
]
static var _points: Array[Node3D] = []
static var _point_next =  0

static var _last: Dictionary = {}
static var _picked: Dictionary = {}


const WARM_SKIP =  ["veh_", "tool_", "ui_", "slide_"]
static var _warm: Array[Resource] = []
static var _warm_task =  -1


static func prewarm() -> void :
	if _warm_task != -1 or silent or Net.dedicated or DisplayServer.get_name() == "headless":
		return
	var paths =  PackedStringArray()
	for f in DirAccess.get_files_at(DIR):
		var name =  f.trim_suffix(".import").trim_suffix(".remap")
		if not (name.ends_with(".wav") or name.ends_with(".mp3")) or paths.has(DIR + name):
			continue
		var skip =  false
		for p: String in WARM_SKIP:
			if name.begins_with(p):
				skip = true
		if not skip:
			paths.append(DIR + name)
	_warm_task = WorkerThreadPool.add_task(_warm_load.bind(paths), false, "Sfx prewarm")


static func _warm_load(paths: PackedStringArray) -> void :
	var got: Array[Resource] = []
	for path in paths:
		if ResourceLoader.exists(path):
			var r =  load(path)
			if r != null:
				got.append(r)
	_warm = got



static func stream(id: String) -> AudioStreamRandomizer:
	if _streams.has(id):
		return _streams[id]
	if _warm_task >= 0 and WorkerThreadPool.is_task_completed(_warm_task):
		WorkerThreadPool.wait_for_task_completion(_warm_task)
		_warm_task = -2
	var r =  AudioStreamRandomizer.new()
	r.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	r.random_pitch = RANDOM_PITCH
	r.random_volume_offset_db = RANDOM_VOLUME_DB
	if _mod.has(id):
		for file in (_mod[id] as Dictionary).files:
			var ms =  ModAssets.sound(str(file))
			if ms != null and r.streams_count < MAX_VARIANTS:
				r.add_stream(-1, ms)
	for i in range(1, MAX_VARIANTS + 1 if not _mod.has(id) else 1):
		var path =  DIR + "%s_%02d.wav" % [id, i]
		if not ResourceLoader.exists(path):
			path = DIR + "%s_%02d.mp3" % [id, i]
		if not ResourceLoader.exists(path):
			break
		r.add_stream(-1, load(path) as AudioStream)
	if r.streams_count == 0:
		if not id in UNRECORDED:
			push_warning("Sfx: no files for '%s' in %s" % [id, DIR])
		r = null
	elif r.streams_count == 1:

		r.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM
	_streams[id] = r
	return r



static func play_at(host: Node3D, id: String, volume_db: float = 0.0, reach: String = "handling", pitch =  1.0, which =  -1) -> int:
	if silent or Net.dedicated:
		return -1
	var voice_name =  "SfxVoice_" + reach
	var voice =  host.get_node_or_null(voice_name) as AudioStreamPlayer3D
	if voice == null:
		var r: Dictionary = RANGES.get(reach, RANGES.handling)
		voice = AudioStreamPlayer3D.new()
		voice.name = voice_name
		voice.stream = _polyphonic()

		voice.bus = Audio.bus_of(reach)
		voice.unit_size = float(r.unit_size)
		voice.max_distance = float(r.max_distance)


		voice.max_db = 0.0
		host.add_child(voice)
	var s =  stream(id)
	if s == null or not voice.is_inside_tree():
		return -1
	if not voice.playing:
		voice.play()
	var pb =  voice.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if pb == null:
		return -1
	var db =  volume_db + trim_db(id) + (GUNSHOT_DB if LOUD_REACHES.has(reach) else 0.0)
	var one: AudioStream = s
	if which >= 0 and which < s.streams_count:
		one = s.get_stream(which)
		pitch *= pow(RANDOM_PITCH, randf_range(-1.0, 1.0))
		db += randf_range( - RANDOM_VOLUME_DB, RANDOM_VOLUME_DB)
	var sid =  pb.play_stream(one, 0.0, db, pitch)
	_stop_after(voice, _length(id, s) / maxf(pitch, 0.1))
	if tracing:
		trace.append([Engine.get_process_frames(), id, db, host.global_position])
	return sid


static func _playback(host: Node3D, reach: String) -> AudioStreamPlaybackPolyphonic:
	if host == null or not is_instance_valid(host):
		return null
	var voice =  host.get_node_or_null("SfxVoice_" + reach) as AudioStreamPlayer3D
	if voice == null or not voice.playing:
		return null
	return voice.get_stream_playback() as AudioStreamPlaybackPolyphonic


static func playing(host: Node3D, reach: String, sid: int) -> bool:
	if sid < 0:
		return false
	var pb =  _playback(host, reach)
	return pb != null and pb.is_stream_playing(sid)


static func hush(host: Node3D, reach: String, sid: int) -> void :
	if sid < 0:
		return
	var pb =  _playback(host, reach)
	if pb != null:
		pb.stop_stream(sid)


static func use_mods(groups: Dictionary) -> void :
	for id: String in _mod:
		_streams.erase(id)
		_lengths.erase(id)
	_mod = groups
	for id: String in _mod:
		_streams.erase(id)
		_lengths.erase(id)


static func trim_db(id: String) -> float:
	if _mod.has(id):
		return float((_mod[id] as Dictionary).db)
	return float(GROUP_DB.get(id, 0.0))


static func _length(id: String, s: AudioStreamRandomizer) -> float:
	if _lengths.has(id):
		return _lengths[id]
	var longest =  0.0
	for i in s.streams_count:
		var one =  s.get_stream(i)
		if one != null:
			longest = maxf(longest, one.get_length())
	longest = longest * RANDOM_PITCH + VOICE_TAIL
	_lengths[id] = longest
	return longest


static func _stop_after(voice: AudioStreamPlayer3D, secs: float) -> void :
	var until =  Time.get_ticks_msec() + ceili(secs * 1000.0)
	if until <= int(voice.get_meta(&"sfx_until", 0)):
		return
	voice.set_meta(&"sfx_until", until)
	voice.get_tree().create_timer(secs, false).timeout.connect(_stop_idle.bind(voice.get_instance_id(), until))


static func _stop_idle(voice_id: int, until: int) -> void :
	var voice =  instance_from_id(voice_id) as AudioStreamPlayer3D
	if voice != null and int(voice.get_meta(&"sfx_until", 0)) == until:
		voice.stop()







static func play_point(from: Node, pos: Vector3, id: String, volume_db: float = 0.0, reach: String = "impact", 
		pitch =  1.0, which =  -1) -> void :
	if from == null or not from.is_inside_tree():
		return
	var host =  _point_host(from)
	host.global_position = pos
	play_at(host, id, volume_db, reach, pitch, which)


static func pick(id: String) -> int:
	if silent or Net.dedicated:
		return -1
	var s =  stream(id)
	if s == null:
		return -1
	var n =  s.streams_count
	if n <= 1:
		return 0
	var last =  int(_picked.get(id, -1))
	var i =  randi() % (n - 1 if last >= 0 else n)
	if last >= 0 and i >= last:
		i += 1
	_picked[id] = i
	return i


static func modded(id: String) -> bool:
	return _mod.has(id)









static var silent =  false



static func clock() -> float:
	if silent:
		return Engine.get_process_frames() / 60.0
	return Time.get_ticks_msec() * 0.001





static func spaced(key: String, gap: float) -> bool:
	var now =  clock()
	if now - float(_last.get(key, -1000000000.0)) < gap:
		return false
	_last[key] = now
	return true


static func _point_host(from: Node) -> Node3D:
	var i =  _point_next % POINT_HOSTS
	_point_next = i + 1
	if i < _points.size() and is_instance_valid(_points[i]) and _points[i].is_inside_tree():
		return _points[i]
	var host =  Node3D.new()
	host.name = "SfxPoint%d" % i
	var tree =  from.get_tree()
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(host)
	if i < _points.size():
		_points[i] = host
	else:
		_points.append(host)
	return host


static func _polyphonic() -> AudioStreamPolyphonic:
	var p =  AudioStreamPolyphonic.new()
	p.polyphony = POLYPHONY
	return p
