class_name Ambience
extends Node

const DIR =  "res://resources/ambience/"
const BUS =  &"Ambience"
const PROFILES =  {
	"field": {"beds": {"air": -11.0, "field": 0.0}, "shots": ["birds", "chirps"]}, 
	"outdoor": {"beds": {"air": -8.0}, "shots": ["birds", "chirps"]}, 
	"town": {"beds": {"air": -13.0, "town": 0.0}, "shots": ["chirps", "doves", "cars"]}, 
	"arena": {"beds": {"air": -8.0}, "shots": ["birds_few"]}, 
}
const SHOTS =  {
	"birds": {"group": "amb_bird_song", "every": Vector2(6.0, 16.0), "dist": Vector2(14.0, 50.0), 
		"high": Vector2(3.0, 14.0), "db": -10.0}, 
	"birds_few": {"group": "amb_bird_song", "every": Vector2(16.0, 40.0), "dist": Vector2(20.0, 60.0), 
		"high": Vector2(4.0, 16.0), "db": -12.0}, 
	"chirps": {"group": "amb_bird_chirp", "every": Vector2(9.0, 24.0), "dist": Vector2(10.0, 35.0), 
		"high": Vector2(2.0, 9.0), "db": -12.0}, 
	"doves": {"group": "amb_dove", "every": Vector2(22.0, 50.0), "dist": Vector2(15.0, 40.0), 
		"high": Vector2(5.0, 12.0), "db": -13.0}, 
	"cars": {"group": "amb_car", "every": Vector2(10.0, 30.0), "flat": true, "db": -4.0}, 
}
const MAP_PROFILE =  {"meadow": "field", "town": "town", "mall": "town", "proto": "arena", "default": "outdoor", "test": "outdoor"}
const UNIT =  8.0
const FILTER_HZ =  6000.0
const FILTER_DB =  -6.0
const PITCH =  0.05
const MAX_SHOTS =  4
const FIRST_SHOT =  Vector2(2.0, 8.0)
const COVER_EVERY =  0.25
const COVER_TILT =  deg_to_rad(35.0)
const COVER_SIDES =  6
const COVER_REACH =  30.0
const COVER_LIFT =  0.4
const COVER_FREE =  2
const COVER_FULL =  6
const INDOOR_DB =  -9.0
const INDOOR_HZ =  700.0
const OPEN_HZ =  20000.0
const INDOOR_TIME =  1.2
const FADE_IN =  3.0
const SILENT_DB =  -80.0
const NONE =  "none"
const ASSET =  "asset:"
const LAYER_FADE =  4.0
const LAYER_GAIN_MAX =  4.0
const SHOT_MIN_W =  0.05

static var current: Ambience

var profile =  "outdoor"
var layers: Array = [{"amb": "outdoor", "v": 1.0, "y": - INF, "fade": 0.0}]
var inside =  0.0
var shots_played =  0

var _beds =  {}
var _zones: Array = []
var _timers =  {}
var _streams =  {}
var _live: Array = []
var _clock =  0.0
var _cover_t =  0.0
var _inside_want =  0.0
var _fade =  0.0
var hush =  0.0
var _ray =  PhysicsRayQueryParameters3D.new()


static func start(world: Node, map_id: String, map: Dictionary, force =  false) -> Ambience:
	if not force and (Net.dedicated or DisplayServer.get_name() == "headless"):
		return null
	var a =  Ambience.new()
	a.name = "Ambience"
	a.layers = layers_for(map_id, map)
	a.profile = str(a.layers[0].amb)
	world.add_child(a)
	return a


static func profile_for(map_id: String, map: Dictionary) -> String:
	if MAP_PROFILE.has(map_id):
		return MAP_PROFILE[map_id]
	return "field" if map.has("grass") else "outdoor"


static func layers_for(map_id: String, map: Dictionary) -> Array:
	var env: Dictionary = map.get("env") if map.get("env") is Dictionary else {}
	var r: Dictionary = env.get("rdb2") if env.get("rdb2") is Dictionary else {}
	var auto =  profile_for(map_id, map)
	var out: Array = [{"amb": _amb_of(r.get("amb"), auto), "v": _gain_of(r.get("ambVol")), "y": - INF, "fade": 0.0}]
	var raw: Variant = r.get("ambLayers")
	if raw is Array:
		var extra: Array = []
		for e in raw:
			if not (e is Dictionary):
				continue
			var d =  e as Dictionary
			extra.append({"amb": _amb_of(d.get("amb"), auto), "v": _gain_of(d.get("v")), 
				"y": MapBuilder.num_of(d.get("y"), 0.0), 
				"fade": clampf(MapBuilder.num_of(d.get("fade"), LAYER_FADE), 0.0, 1000.0)})
		extra.sort_custom( func(p: Dictionary, q: Dictionary) -> bool: return float(p.y) < float(q.y))
		out.append_array(extra)
	return out


static func _amb_of(raw: Variant, auto: String) -> String:
	var s =  str(raw) if raw != null else ""
	if PROFILES.has(s) or s == NONE or (s.begins_with(ASSET) and s.length() > ASSET.length()):
		return s
	return auto


static func _gain_of(raw: Variant) -> float:
	return clampf(MapBuilder.num_of(raw, 1.0), 0.0, LAYER_GAIN_MAX)


static func weights(zones: Array, y: float) -> PackedFloat32Array:
	var out =  PackedFloat32Array()
	out.resize(zones.size())
	var keep =  1.0
	for k in range(zones.size() - 1, -1, -1):
		var rise =  1.0 if k == 0 else _rise(y, float(zones[k].y), float(zones[k].fade))
		out[k] = rise * keep
		keep *= 1.0 - rise
	return out


static func _rise(y: float, h: float, fade: float) -> float:
	if fade <= 0.0:
		return 1.0 if y >= h else 0.0
	return smoothstep(h - fade * 0.5, h + fade * 0.5, y)


func _enter_tree() -> void :
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null
	Audio.set_ambience_filter(false)


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	Audio.bus_of("ambience")
	_ray.collision_mask = 1
	_ray.hit_back_faces = true
	for z in layers:
		var zone =  {"y": float(z.y), "fade": float(z.fade), "v": float(z.v), "beds": {}, "shots": []}
		var amb =  str(z.amb)
		if amb.begins_with(ASSET):
			if _bed(amb, _asset_loop(amb.substr(ASSET.length()))):
				zone.beds[amb] = 1.0
		elif PROFILES.has(amb):
			var p: Dictionary = PROFILES[amb]
			for bed in p.beds:
				if _bed(bed, _bed_stream(bed)):
					zone.beds[bed] = db_to_linear(float(p.beds[bed]))
			for key in p.shots:
				var e: Dictionary = SHOTS[key]
				var id =  "%d|%s" % [_zones.size(), key]
				_timers[id] = randf_range(FIRST_SHOT.x, FIRST_SHOT.y) if not e.get("flat", false) else randf_range(e.every.x, e.every.y)
				zone.shots.append(id)
				var group: String = e.group
				if not _streams.has(group):
					_streams[group] = _load_group(group)
		_zones.append(zone)


func _bed_stream(bed: String) -> AudioStream:
	var s =  load(DIR + "amb_%s.ogg" % bed) as AudioStreamOggVorbis
	if s != null:
		s.loop = true
	return s


func _asset_loop(key: String) -> AudioStream:
	var s =  MapSounds.stream_for(key)
	return MapSounds._looped(s) if s != null else null


func _bed(id: String, s: AudioStream) -> bool:
	if _beds.has(id):
		return true
	if s == null:
		return false
	var pl =  AudioStreamPlayer.new()
	pl.stream = s
	pl.bus = BUS
	pl.volume_db = SILENT_DB
	add_child(pl)
	pl.play(randf() * maxf(s.get_length(), 0.0))
	_beds[id] = pl
	return true


func _load_group(group: String) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for i in range(1, 33):
		var path =  DIR + "%s_%02d.ogg" % [group, i]
		if not ResourceLoader.exists(path):
			break
		var s =  load(path) as AudioStream
		if s != null:
			out.append(s)
	return out


func _process(dt: float) -> void :
	_clock += dt
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	_fade = minf(1.0, _fade + dt / FADE_IN)
	_cover_t -= dt
	if _cover_t <= 0.0 and cam != null:
		_cover_t = COVER_EVERY
		_inside_want = _covered(cam.global_position)
	inside = move_toward(inside, _inside_want, dt / INDOOR_TIME)
	var w =  weights(_zones, cam.global_position.y if cam != null else 0.0)
	_mix(w)
	for i in range(_live.size() - 1, -1, -1):
		var e: Array = _live[i]
		if not is_instance_valid(e[0]):
			_live.remove_at(i)
		elif _clock >= float(e[1]):
			(e[0] as Node).queue_free()
			_live.remove_at(i)
	if cam == null:
		return
	for k in _zones.size():
		var gain =  w[k] * float(_zones[k].v) * (1.0 - hush)
		for id in _zones[k].shots:
			_timers[id] = float(_timers[id]) - dt
			if float(_timers[id]) > 0.0:
				continue
			var e: Dictionary = SHOTS[str(id).get_slice("|", 1)]
			_timers[id] = randf_range(e.every.x, e.every.y)
			if _live.size() < MAX_SHOTS and gain >= SHOT_MIN_W:
				_shoot(e, cam.global_position, linear_to_db(gain))


func _mix(w: PackedFloat32Array) -> void :
	var fade_db =  linear_to_db(maxf(_fade * (1.0 - hush), 0.0001))
	var gains =  {}
	for k in _zones.size():
		var beds: Dictionary = _zones[k].beds
		for id in beds:
			gains[id] = float(gains.get(id, 0.0)) + w[k] * float(_zones[k].v) * float(beds[id])
	for id in _beds:
		var pl: AudioStreamPlayer = _beds[id]
		var g =  float(gains.get(id, 0.0))
		pl.volume_db = SILENT_DB if g <= 0.0001 else maxf(SILENT_DB, linear_to_db(g) + INDOOR_DB * inside + fade_db)
	var lp =  Audio.ambience_filter()
	if lp != null:
		lp.cutoff_hz = exp(lerpf(log(OPEN_HZ), log(INDOOR_HZ), inside))
	Audio.set_ambience_filter(inside > 0.01)


func _covered(at: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state if get_viewport() != null else null
	if space == null:
		return 0.0
	var from =  at + Vector3.UP * COVER_LIFT
	var hits =  0
	for k in COVER_SIDES + 1:
		var dir =  Vector3.UP
		if k > 0:
			var ang =  TAU * float(k - 1) / float(COVER_SIDES)
			dir = Vector3(sin(ang) * sin(COVER_TILT), cos(COVER_TILT), cos(ang) * sin(COVER_TILT))
		_ray.from = from
		_ray.to = from + dir * COVER_REACH
		var hit =  space.intersect_ray(_ray)
		if not hit.is_empty() and not (hit.collider is DollPart):
			hits += 1
	return clampf(float(hits - COVER_FREE) / float(COVER_FULL - COVER_FREE), 0.0, 1.0)


func _shoot(e: Dictionary, at: Vector3, gain_db =  0.0) -> void :
	var list: Array = _streams.get(e.group, [])
	if list.is_empty():
		return
	var s: AudioStream = list[randi() % list.size()]
	var node: Node
	if e.get("flat", false):
		var p =  AudioStreamPlayer.new()
		p.stream = s
		p.bus = BUS
		p.volume_db = float(e.db) + gain_db
		node = p
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	else:
		var ang =  randf() * TAU
		var d =  randf_range(e.dist.x, e.dist.y)
		var p3 =  AudioStreamPlayer3D.new()
		p3.stream = s
		p3.bus = BUS
		p3.volume_db = float(e.db) + gain_db
		p3.unit_size = UNIT
		p3.attenuation_filter_cutoff_hz = FILTER_HZ
		p3.attenuation_filter_db = FILTER_DB
		p3.pitch_scale = randf_range(1.0 - PITCH, 1.0 + PITCH)
		node = p3
		add_child(p3)
		p3.global_position = at + Vector3(sin(ang) * d, randf_range(e.high.x, e.high.y), cos(ang) * d)
		p3.play()
		p3.finished.connect(p3.queue_free)
	_live.append([node, _clock + s.get_length() + 1.0])
	shots_played += 1
