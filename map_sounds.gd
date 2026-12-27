class_name MapSounds
extends RefCounted

const META =  "map_sounds"
const PREFIX =  "map:"
const GAME =  "game:"
const TRIGGERS =  ["fist", "melee", "blunt", "gun", "collide", "step", "loop", "break"]
const FROMS =  ["any", "doll", "prop", "gun"]
const RADIUS =  Vector2(1.0, 300.0)
const PITCH =  Vector2(0.2, 4.0)
const COLLIDE_MARGIN =  0.25
const COLLIDE_SILENT =  1.0
const COLLIDE_FULL =  4.0
const COLLIDE_QUIET =  0.3
const POOL =  16
const QUERY_R =  0.05
const REACH =  "impact"

static var _assets =  {}
static var _streams =  {}
static var _guns =  false
static var _pool: Array[AudioStreamPlayer3D] = []
static var _next =  0
static var tracing =  false
static var trace: Array = []


static func reset(assets: Dictionary) -> void :
	_assets = assets
	_streams.clear()
	_guns = false


static func has_guns() -> bool:
	return _guns


static func entries_of(obj: Dictionary) -> Array:
	var out: Array = []
	var raw: Variant = obj.get("sounds")
	if not (raw is Array):
		return out
	for e in raw:
		if not (e is Dictionary):
			continue
		var d =  e as Dictionary
		var t =  str(d.get("t", ""))
		var a =  str(d.get("a", ""))
		if not TRIGGERS.has(t) or a == "":
			continue
		var from =  str(d.get("from", "any"))
		out.append({
			"a": a, "t": t, "from": from if FROMS.has(from) else "any", 
			"v": clampf(MapBuilder.num_of(d.get("v"), 1.0), 0.0, 4.0), 
			"r": clampf(MapBuilder.num_of(d.get("r"), 22.0), RADIUS.x, RADIUS.y), 
			"cd": clampf(MapBuilder.num_of(d.get("cd"), 0.12), 0.0, 30.0), 
			"p": clampf(MapBuilder.num_of(d.get("p"), 1.0), PITCH.x, PITCH.y), 
		})
	return out


static func attach(obj: Dictionary, body: CollisionObject3D, root: Node3D, at: Vector3) -> void :
	var list =  entries_of(obj)
	if list.is_empty():
		return
	var collide =  false
	for e in list:
		if e.t == "gun":
			_guns = true
		elif e.t == "collide":
			collide = true
		elif e.t == "loop":
			if body is RigidBody3D:
				_loop(e, body as Node3D, Vector3.ZERO)
			else:
				_loop(e, root, at)
	if body == null:
		return
	body.set_meta(META, list)
	if collide and not Net.is_client():
		ensure_sensor(body)


static func find(collider: Object, t: String, from =  "") -> Array:
	var out: Array = []
	if collider == null or not is_instance_valid(collider) or not collider.has_meta(META):
		return out
	for e in collider.get_meta(META):
		if e.t != t:
			continue
		if t == "collide" and from != "" and e.from != "any" and e.from != from:
			continue
		out.append(e)
	return out


static func trigger(collider: Object, t: String, at: Vector3, from =  "", gain_db =  0.0, broadcast =  false) -> bool:
	var hits =  find(collider, t, from)
	if hits.is_empty():
		return false
	var id =  collider.get_instance_id()
	for e in hits:
		if not Sfx.spaced("mapsnd|%d|%s|%s" % [id, t, e.a], float(e.cd)):
			continue
		var db =  linear_to_db(maxf(float(e.v), 0.0001)) + gain_db
		play(collider as Node, at, str(e.a), db, float(e.r), float(e.p))
		if broadcast:
			NetItems.sound_at(at, "%s%s@%s@%s" % [PREFIX, e.a, str(snappedf(float(e.r), 0.1)), str(snappedf(float(e.p), 0.01))], db, REACH)
	return true


static func trigger_at(from: Node, pos: Vector3, t: String, gain_db =  0.0) -> bool:
	var n3 =  from as Node3D
	if n3 == null or not n3.is_inside_tree():
		return false
	var q =  PhysicsShapeQueryParameters3D.new()
	var s =  SphereShape3D.new()
	s.radius = QUERY_R
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, pos)
	q.collide_with_areas = false
	for hit in n3.get_world_3d().direct_space_state.intersect_shape(q, 8):
		if trigger(hit.collider, t, pos, "", gain_db, false):
			return true
	return false


static func remote(from: Node, at: Vector3, id: String, db: float) -> void :
	var parts =  id.substr(PREFIX.length()).rsplit("@", true, 2)
	if parts.size() < 3:
		return
	play(from, at, parts[0], db, clampf(parts[1].to_float(), RADIUS.x, RADIUS.y), clampf(parts[2].to_float(), PITCH.x, PITCH.y))


static func play(from: Node, at: Vector3, a: String, db: float, radius: float, pitch: float) -> void :
	if tracing:
		trace.append([a, snappedf(db, 0.01), radius, pitch, at])
	if Sfx.silent or Net.dedicated or DisplayServer.get_name() == "headless":
		return
	if from == null or not from.is_inside_tree():
		return
	var s =  stream_for(a)
	if s == null:
		return
	var p =  _voice(from)
	if p == null:
		return
	p.stop()
	p.stream = s
	p.global_position = at
	p.volume_db = db
	p.max_distance = radius
	p.unit_size = clampf(radius * 0.12, 1.0, 20.0)
	p.pitch_scale = pitch
	p.play()


static func stream_for(a: String) -> AudioStream:
	if _streams.has(a):
		return _streams[a]
	var s: AudioStream = null
	if a.begins_with(GAME):
		s = Sfx.stream(a.substr(GAME.length()))
	else:
		var asset: Variant = _assets.get(a)
		if asset is Dictionary:
			s = _decode(str((asset as Dictionary).get("url", "")))
	_streams[a] = s
	return s


static func _decode(url: String) -> AudioStream:
	var comma =  url.find(",")
	if not url.begins_with("data:audio") or comma < 0:
		return null
	var head =  url.substr(0, comma).to_lower()
	var bytes =  Marshalls.base64_to_raw(url.substr(comma + 1))
	if bytes.is_empty():
		return null
	if head.contains("ogg"):
		return AudioStreamOggVorbis.load_from_buffer(bytes)
	if head.contains("mpeg") or head.contains("mp3"):
		var m =  AudioStreamMP3.new()
		m.data = bytes
		return m
	if head.contains("wav"):
		return AudioStreamWAV.load_from_buffer(bytes)
	push_warning("MapSounds: unsupported audio %s" % head)
	return null


static func _looped(s: AudioStream) -> AudioStream:
	var src =  s
	if src is AudioStreamRandomizer:
		var r =  src as AudioStreamRandomizer
		if r.streams_count == 0:
			return null
		src = r.get_stream(0)
	if src == null:
		return null
	var c =  src.duplicate() as AudioStream
	if c is AudioStreamOggVorbis:
		(c as AudioStreamOggVorbis).loop = true
	elif c is AudioStreamMP3:
		(c as AudioStreamMP3).loop = true
	elif c is AudioStreamWAV:
		var w =  c as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	return c


static func _loop(e: Dictionary, parent: Node3D, at: Vector3) -> void :
	if parent == null or Net.dedicated or DisplayServer.get_name() == "headless":
		return
	var s =  stream_for(str(e.a))
	if s == null:
		return
	var looped =  _looped(s)
	if looped == null:
		return
	var p =  AudioStreamPlayer3D.new()
	p.name = "MapLoop"
	p.stream = looped
	p.position = at
	p.volume_db = linear_to_db(maxf(float(e.v), 0.0001))
	p.max_distance = float(e.r)
	p.unit_size = clampf(float(e.r) * 0.12, 1.0, 20.0)
	p.pitch_scale = float(e.p)
	p.max_db = 0.0
	p.bus = Audio.bus_of(REACH)
	p.autoplay = true
	parent.add_child(p)


static func _voice(from: Node) -> AudioStreamPlayer3D:
	var i =  _next % POOL
	_next = i + 1
	if i < _pool.size() and is_instance_valid(_pool[i]) and _pool[i].is_inside_tree():
		return _pool[i]
	var p =  AudioStreamPlayer3D.new()
	p.name = "MapSound%d" % i
	p.max_db = 0.0
	p.bus = Audio.bus_of(REACH)
	var tree =  from.get_tree()
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(p)
	if i < _pool.size():
		_pool[i] = p
	else:
		_pool.append(p)
	return p


static func ensure_sensor(body: CollisionObject3D) -> void :
	if body == null or Net.is_client() or body.get_node_or_null("MapSoundSensor") != null:
		return
	var box =  AABB()
	var first =  true
	for c in body.get_children():
		var cs =  c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var b =  cs.transform * cs.shape.get_debug_mesh().get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var area =  MapSoundSensor.new()
	area.name = "MapSoundSensor"
	area.host = body
	area.box = box
	area.monitorable = false
	area.collision_layer = 0
	area.collision_mask = 4294967295
	var shape =  CollisionShape3D.new()
	var bs =  BoxShape3D.new()
	bs.size = box.size + Vector3.ONE * COLLIDE_MARGIN * 2.0
	shape.shape = bs
	shape.position = box.get_center()
	area.add_child(shape)
	body.add_child(area)


static func collided(host: CollisionObject3D, other: Node, lost: float) -> void :
	var from =  "any"
	if other is DollPart:
		from = "doll"
	elif other is DroppedWeapon:
		from = "gun"
	elif other != null:
		from = "prop"
	var at =  (other as Node3D).global_position if other is Node3D else host.global_position
	var gain =  linear_to_db(clampf(lost / COLLIDE_FULL, COLLIDE_QUIET, 1.0))
	trigger(host, "collide", at, from, gain, true)
