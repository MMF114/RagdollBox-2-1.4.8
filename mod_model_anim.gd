class_name ModModelAnim
extends RefCounted

const ROOT =  "ModelAnim"
const FILE_META =  "mod_model_file"
const CHANNEL_META =  "rdb_channel"
const LIB =  &"rdb_loop"
const CHANNELS_MAX =  8
const SPECS_MAX =  8
const EVENTS_MAX =  64
const QUEUE_MAX =  16
const NAME_MAX =  64
const PLAYER_MAX =  32
const SPEED_MAX =  20.0
const BLEND_MAX =  10.0
const HITS_MAX =  4
const SWEEP_TICKS =  120
const SEND_GAP =  0.05
const PENDING_MS =  6000
const LOOP_NAMES =  {"none": 0, "once": 0, "loop": 1, "pingpong": 2}

static var rows =  {}
static var sent =  0
static var _info =  {}
static var _variants =  {}
static var _watch =  {}
static var _dirty =  {}
static var _pending: Array = []
static var _now =  0.0
static var _ticks =  0


class Row extends RefCounted:
	var key =  ""
	var target: Variant
	var node_id =  0
	var att =  0
	var file =  ""
	var player =  ""
	var clip =  ""
	var speed =  1.0
	var loop =  1
	var from =  0.0
	var t0 =  0.0
	var length =  0.0
	var blend =  0.0
	var events: Array = []
	var queue: Array = []
	var last =  0.0
	var fresh =  true
	var ended =  false
	var stopped =  false
	var gen =  0
	var sent_at =  - INF
	var sent_clip =  ""
	var cont =  false


static func start() -> void :
	_variants.clear()
	_pending.clear()
	_sweep()


static func stop() -> void :
	for key: String in rows.keys():
		if (rows[key] as Row).att != 0:
			_drop(key)
	_pending.clear()


static func info(file: String) -> Dictionary:
	if file == "":
		return {}
	var ps =  ModAssets.scene(file)
	var had: Variant = _info.get(file)
	if had is Dictionary and (had as Dictionary).get("ps") == ps:
		return had
	var out =  {"ps": ps, "players": {}, "box": AABB()}
	if ps != null:
		var root =  ps.instantiate() as Node3D
		if root != null:
			out.box = MapProp.rest_box(root)
			for n in _imported(root):
				var ap =  n as AnimationPlayer
				var clips =  {}
				for c in ap.get_animation_list():
					var a =  ap.get_animation(c)
					if a != null:
						clips[String(c)] = [a.length, int(a.loop_mode)]
				if not clips.is_empty():
					(out.players as Dictionary)[String(ap.name)] = clips
			root.free()
	_info[file] = out
	return out


static func animated(file: String) -> bool:
	return not (info(file).get("players", {}) as Dictionary).is_empty()


static func file_of(mod_id: String, what: String) -> String:
	if MapProp.KINDS.has(what):
		return str((MapProp.KINDS[what] as Dictionary).get("mod_model", ""))
	var p =  Mods.find(mod_id)
	return p.path(what) if p != null else ""


static func prop_visual(kind: String) -> Node3D:
	var k: Dictionary = MapProp.KINDS.get(kind, {})
	var file =  str(k.get("mod_model", ""))
	if not animated(file):
		return null
	var root =  ModAssets.instance(file)
	if root == null:
		return null
	root.name = ROOT
	root.transform = MapProp.fit(k, info(file).box)
	MapProp.dress(root, kind)
	prepare(root, file)
	return root


static func prepare(root: Node, file: String) -> void :
	root.set_meta(FILE_META, file)
	for n in _imported(root):
		(n as AnimationPlayer).deterministic = false


static func _imported(root: Node) -> Array:
	var out =  []
	for n in root.find_children("*", "AnimationPlayer", true, false):
		if not n.has_meta(CHANNEL_META):
			out.append(n)
	return out


static func root_of(n: Node) -> Node3D:
	if n == null:
		return null
	if n.has_meta(FILE_META):
		return n as Node3D
	return n.get_node_or_null(ROOT) as Node3D


static func loop_of(v: Variant, fallback: int) -> int:
	if v is bool:
		return 1 if v else 0
	if v is String and LOOP_NAMES.has(str(v)):
		return int(LOOP_NAMES[str(v)])
	if v is int or v is float:
		return clampi(int(v), 0, 2)
	return fallback


static func loop_name(loop: int) -> Variant:
	return "pingpong" if loop == 2 else loop == 1


static func spec(v: Variant) -> Dictionary:
	var d: Dictionary = {}
	if v is String:
		d = {"clip": v}
	elif v is Dictionary:
		d = v
	else:
		return {}
	var clip =  str(d.get("clip", "")).strip_edges()
	var player =  str(d.get("player", "")) if d.get("player") != null else ""
	if clip == "" or clip.length() > NAME_MAX or player.length() > PLAYER_MAX or player.validate_node_name() != player:
		return {}
	var from: Variant = d.get("from")
	return {"clip": clip, "player": player, "loop": loop_of(d.get("loop"), 1), 
		"speed": clampf(ModApi._num(d.get("speed"), 1.0), - SPEED_MAX, SPEED_MAX), 
		"from": maxf(0.0, float(from)) if from is float or from is int else -1.0, 
		"blend": clampf(ModApi._num(d.get("blend"), 0.0), 0.0, BLEND_MAX), "events": events_of(d.get("events"))}


static func specs(v: Variant) -> Array:
	var out =  []
	if v is Array:
		for x: Variant in (v as Array).slice(0, SPECS_MAX):
			var s =  spec(x)
			if s.is_empty():
				return []
			out.append(s)
		return out
	var one =  spec(v)
	return [one] if not one.is_empty() else []


static func events_of(v: Variant) -> Array:
	var out =  []
	if not v is Array:
		return out
	for e: Variant in (v as Array).slice(0, EVENTS_MAX):
		var t: Variant = null
		var nm: Variant = null
		if e is Dictionary:
			t = (e as Dictionary).get("t", (e as Dictionary).get(1))
			nm = (e as Dictionary).get("name", (e as Dictionary).get(2))
		elif e is Array and (e as Array).size() >= 2:
			t = e[0]
			nm = e[1]
		if (t is float or t is int) and nm != null:
			out.append([maxf(0.0, float(t)), str(nm).left(NAME_MAX)])
	out.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out


static func missing(file: String, list: Array) -> Array:
	var out =  []
	for s: Dictionary in list:
		if not clips_of(file, str(s.player)).has(str(s.clip)):
			out.append(str(s.clip))
	return out


static func clips_of(file: String, player: String) -> Dictionary:
	var ps: Dictionary = info(file).get("players", {})
	if ps.has(player):
		return ps[player]
	var out =  {}
	if player != "":
		return ps[ps.keys()[0]] if not ps.is_empty() else out
	for name: String in ps:
		out.merge(ps[name] as Dictionary)
	return out


static func players(root: Node, player: String, create =  false) -> Array:
	var out =  []
	if root == null:
		return out
	var all =  root.find_children("*", "AnimationPlayer", true, false)
	if player == "":
		for n in all:
			if not n.has_meta(CHANNEL_META):
				out.append(n)
		return out
	var channels =  0
	var base: AnimationPlayer = null
	for n in all:
		if String(n.name) == player:
			return [n]
		if n.has_meta(CHANNEL_META):
			channels += 1
		elif base == null:
			base = n as AnimationPlayer
	if not create or base == null or channels >= CHANNELS_MAX:
		return out
	var ch =  AnimationPlayer.new()
	ch.name = player
	ch.set_meta(CHANNEL_META, true)
	ch.deterministic = false
	for lib in base.get_animation_library_list():
		if lib != LIB:
			ch.add_animation_library(lib, base.get_animation_library(lib))
	base.get_parent().add_child(ch)
	ch.root_node = base.root_node
	return [ch]


static func autoplay(root: Node3D, list: Array) -> void :
	if root == null or list.is_empty() or Net.dedicated:
		return
	if not root.is_inside_tree():
		root.tree_entered.connect( func() -> void : autoplay(root, list), CONNECT_ONE_SHOT)
		return
	for s: Dictionary in list:
		play_on(root, str(s.player), str(s.clip), float(s.speed), int(s.loop), float(s.from), 0.0)


static func play_on(root: Node, player: String, clip: String, speed: float, loop: int, at: float, blend: float, late =  0.0) -> bool:
	var done =  false
	for n in players(root, player, true):
		var ap =  n as AnimationPlayer
		if not ap.has_animation(clip) or clip.begins_with(String(LIB) + "/"):
			continue
		var name =  _variant(ap, clip, loop)
		var a =  ap.get_animation(name)
		var pos =  clampf(at, 0.0, a.length) if at >= 0.0 else (a.length if speed < 0.0 else 0.0)
		if late > 0.0 and speed != 0.0 and a.length > 0.0:
			pos = _folded(pos + speed * late, a.length, loop)
		var fade =  blend if blend > 0.0 and speed != 0.0 else 0.0
		ap.play(name, fade, 1.0, speed < 0.0)
		ap.speed_scale = speed
		ap.seek(pos, fade <= 0.0)
		if speed == 0.0:
			ap.pause()
		done = true
	return done


static func _variant(ap: AnimationPlayer, clip: String, loop: int) -> String:
	var a =  ap.get_animation(clip)
	if a == null or int(a.loop_mode) == loop:
		return clip
	var per: Dictionary = _variants.get(a, {})
	var v: Animation = per.get(loop)
	if v == null:
		v = a.duplicate() as Animation
		v.loop_mode = Animation.LOOP_NONE if loop == 0 else (Animation.LOOP_LINEAR if loop == 1 else Animation.LOOP_PINGPONG)
		per[loop] = v
		_variants[a] = per
	var lib: AnimationLibrary = ap.get_animation_library(LIB) if ap.has_animation_library(LIB) else null
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library(LIB, lib)
	var vname =  "%d_%s" % [loop, clip.replace("/", "~")]
	if not lib.has_animation(vname):
		lib.add_animation(vname, v)
	return "%s/%s" % [LIB, vname]


static func _folded(u: float, length: float, loop: int) -> float:
	match loop:
		0:
			return clampf(u, 0.0, length)
		1:
			return fposmod(u, length)
	var m =  fposmod(u, 2.0 * length)
	return m if m <= length else 2.0 * length - m


static func _clip_of(name: String) -> Array:
	var lib =  String(LIB) + "/"
	if not name.begins_with(lib):
		return [name, -1]
	var v =  name.substr(lib.length())
	return [v.substr(2).replace("~", "/"), int(v.left(1))]


static func live_state(root: Node, player: String) -> Dictionary:
	for n in players(root, player):
		var ap =  n as AnimationPlayer
		var name =  String(ap.assigned_animation)
		if name == "" or not ap.has_animation(name):
			continue
		var a =  ap.get_animation(name)
		var c =  _clip_of(name)
		var playing =  ap.is_playing()
		var sp =  ap.speed_scale if playing else 0.0
		if a.loop_mode == Animation.LOOP_PINGPONG:
			sp = absf(sp)
		return {"clip": c[0], "t": ap.current_animation_position, "length": a.length, 
			"speed": sp, "loop": loop_name(int(a.loop_mode)), "playing": playing, 
			"player": String(ap.name)}
	return {}


static func born(prop: Node3D, root: Node3D, list: Variant) -> void :
	var specs_v: Array = list if list is Array else []
	if specs_v.is_empty():
		return
	autoplay(root, specs_v)
	if Net.is_client():
		return
	var file =  str(root.get_meta(FILE_META, ""))
	for s: Dictionary in specs_v:
		var r =  _row("n%d|%s" % [prop.get_instance_id(), str(s.player)], prop.get_instance_id(), prop.get_instance_id(), 0, file, str(s.player))
		_begin(r, s, _now)


static func attached(id: int, file: String, list: Array) -> void :
	for s: Dictionary in list:
		var r =  _row("a%d|%s" % [id, str(s.player)], id, 0, id, file, str(s.player))
		_begin(r, s, _now)
		_send(r)


static func forget_att(id: int) -> void :
	var tag =  "a%d|" % id
	for key: String in rows.keys():
		if key.begins_with(tag):
			_drop(key)


static func _row(key: String, target: Variant, node_id: int, att: int, file: String, player: String) -> Row:
	var r: Row = rows.get(key)
	if r != null:
		rows.erase(key)
	else:
		r = Row.new()
		r.key = key
	r.target = target
	r.node_id = node_id
	r.att = att
	r.file = file
	r.player = player
	rows[key] = r
	return r


static func _drop(key: String) -> void :
	rows.erase(key)
	_watch.erase(key)
	_dirty.erase(key)


static func _alive(r: Row) -> bool:
	if r.att != 0:
		return ModLooks.rows.has("att%d" % r.att)
	if not is_instance_id_valid(r.node_id):
		return false
	var n =  instance_from_id(r.node_id) as Node
	return n != null and not n.is_queued_for_deletion()


static func _sweep() -> void :
	for key: String in rows.keys():
		if not _alive(rows[key] as Row):
			_drop(key)


static func _length(r: Row) -> float:
	var c: Variant = clips_of(r.file, r.player).get(r.clip)
	return float((c as Array)[0]) if c is Array else 0.0


static func _begin(r: Row, s: Dictionary, t0: float) -> void :
	r.gen += 1
	r.clip = str(s.clip)
	r.speed = float(s.speed)
	r.loop = int(s.loop)
	r.length = _length(r)
	var f =  float(s.get("from", -1.0))
	r.from = clampf(f, 0.0, r.length) if f >= 0.0 else (r.length if r.speed < 0.0 else 0.0)
	r.blend = float(s.get("blend", 0.0))
	r.events = s.get("events", [])
	r.t0 = t0
	r.last = r.from
	r.fresh = true
	r.ended = false
	r.stopped = false
	r.cont = false
	_rewatch(r)


static func _rewatch(r: Row) -> void :
	if r.speed != 0.0 and r.length > 0.0 and not r.stopped and not r.ended\
	and (r.loop == 0 or not r.events.is_empty() or not r.queue.is_empty()):
		_watch[r.key] = true
	else:
		_watch.erase(r.key)


static func _unwrapped(r: Row) -> float:
	if r.stopped:
		return r.from
	return r.from + (_now - r.t0) * r.speed


static func pos_of(r: Row) -> float:
	var L =  r.length
	if L <= 0.0:
		return 0.0
	if r.stopped:
		return clampf(r.from, 0.0, L)
	if r.ended:
		return L if r.speed > 0.0 else 0.0
	return _folded(_unwrapped(r), L, r.loop)


static func _args(r: Row, blend: float) -> Array:
	var head =  [1, 0, 0, r.att]
	if r.att == 0:
		var n =  instance_from_id(r.node_id) as Node if is_instance_id_valid(r.node_id) else null
		head = [0] + ModLooks.ref(n) + [0]
	var sp =  0.0 if r.ended or r.stopped else r.speed
	if r.loop == 2 and sp != 0.0 and r.length > 0.0 and fposmod(_unwrapped(r), 2.0 * r.length) > r.length:
		sp = - sp
	return head + [r.player, r.clip, sp, r.loop, pos_of(r), blend]


static func _send(r: Row) -> void :
	if _held(r):
		_dirty[r.key] = true
		return
	_dirty.erase(r.key)
	_out(r)


static func _held(r: Row) -> bool:
	return r.cont and r.clip == r.sent_clip and _now - r.sent_at < SEND_GAP


static func _out(r: Row) -> void :
	if not _alive(r):
		_drop(r.key)
		return
	r.sent_at = _now
	r.sent_clip = r.clip
	sent += 1
	ModNet.send(ModNet.Op.MANIM, _args(r, 0.0 if r.cont else r.blend))


static func flush() -> void :
	if _dirty.is_empty():
		return
	for key: String in _dirty.keys():
		var r: Row = rows.get(key)
		if r == null:
			_dirty.erase(key)
			continue
		if _held(r):
			continue
		_dirty.erase(key)
		_out(r)


static func joined(peer: int) -> void :
	_sweep()
	for key: String in rows:
		var r: Row = rows[key]
		Net.join_push(peer, func() -> PackedByteArray:
			if not _alive(r) or not rows.has(r.key):
				return PackedByteArray()
			return ModNet._do_bytes(ModNet.Op.MANIM, _args(r, 0.0)))


static func tick(dt: float) -> void :
	_now += dt
	if not _pending.is_empty():
		_retry()
	if rows.is_empty():
		return
	_ticks += 1
	if _ticks % SWEEP_TICKS == 0:
		_sweep()
	for key: String in _watch.keys():
		var r: Row = rows.get(key)
		if r == null:
			_watch.erase(key)
			continue
		_advance(r)
	flush()


static func _advance(r: Row) -> void :
	if r.stopped or r.ended or r.speed == 0.0 or r.length <= 0.0:
		_watch.erase(r.key)
		return
	if not _alive(r):
		_drop(r.key)
		return
	var u =  _unwrapped(r)
	var prev =  r.last
	r.last = u
	var L =  r.length
	var period =  L if r.loop != 2 else 2.0 * L
	var end_u =  INF
	if r.loop == 0:
		if (r.speed > 0.0 and u >= L) or (r.speed < 0.0 and u <= 0.0):
			end_u = L if r.speed > 0.0 else 0.0
	elif not r.queue.is_empty():
		if r.speed > 0.0 and floorf(u / period) != floorf(prev / period):
			end_u = (floorf(prev / period) + 1.0) * period
		elif r.speed < 0.0 and ceilf(u / period) != ceilf(prev / period):
			end_u = (ceilf(prev / period) - 1.0) * period
	var gen =  r.gen
	if not r.events.is_empty() and ModScripts.wants("model_anim_event"):
		var from =  prev - signf(r.speed) * 1e-05 if r.fresh else prev
		_fire(r, from, u if end_u == INF else end_u)
		if r.gen != gen or not rows.has(r.key):
			return
	r.fresh = false
	if end_u == INF:
		return
	var t_end =  r.t0 + (end_u - r.from) / r.speed
	var was =  r.clip
	if r.queue.is_empty():
		r.ended = true
		_watch.erase(r.key)
	else:
		var next: Dictionary = r.queue.pop_front()
		_begin(r, next, t_end)
		_send(r)
	if ModScripts.wants("model_anim_end"):
		ModScripts.emit("model_anim_end", {"target": r.target, "clip": was, "player": r.player})


static func _fire(r: Row, prev: float, u: float) -> void :
	var L =  r.length
	var fwd =  r.speed > 0.0
	for e: Array in r.events.duplicate():
		var a =  clampf(float(e[0]), 0.0, L)
		var n =  0
		match r.loop:
			0:
				n = 1 if (fwd and prev < a and a <= minf(u, L)) or ( not fwd and maxf(u, 0.0) <= a and a < prev) else 0
			1:
				n = _hits(prev, u, a, L, fwd)
			_:
				n = _hits(prev, u, a, 2.0 * L, fwd)
				if a > 0.0 and a < L:
					n += _hits(prev, u, 2.0 * L - a, 2.0 * L, fwd)
		for i in mini(n, HITS_MAX):
			ModScripts.emit("model_anim_event", {"target": r.target, "clip": r.clip, "name": str(e[1]), "t": a, "player": r.player})


static func _hits(prev: float, u: float, a: float, period: float, fwd: bool) -> int:
	if period <= 0.0:
		return 0
	if fwd:
		return maxi(0, int(floorf((u - a) / period)) - int(floorf((prev - a) / period)))
	return maxi(0, int(ceilf((prev - a) / period)) - int(ceilf((u - a) / period)))


static func net_apply(a: Array) -> void :
	if a.size() < 10:
		return
	if not _apply(a) and Net.is_client():
		_pending.append([a, Time.get_ticks_msec() + PENDING_MS, Time.get_ticks_msec()])


static func _apply(a: Array, late =  0.0) -> bool:
	var root: Node3D = null
	if int(a[0]) == 1:
		var live: Variant = ModLooks.live.get("att%d" % int(a[3]))
		root = live as Node3D if is_instance_valid(live) else null
	else:
		root = root_of(ModLooks.resolve(a[1], a[2]))
	if root == null or not root.is_inside_tree():
		return false
	play_on(root, str(a[4]), str(a[5]), float(a[6]), int(a[7]), float(a[8]), float(a[9]), late)
	return true


static func _retry() -> void :
	var now =  Time.get_ticks_msec()
	var keep =  []
	for row: Array in _pending:
		if not _apply(row[0], (now - int(row[2])) / 1000.0 * Engine.time_scale) and now < int(row[1]):
			keep.append(row)
	_pending = keep


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	var a0: Variant = ModApi._arg(args, 0)
	match name:
		"model_anim":
			return _play(lua, a0, ModApi._arg(args, 1), ModApi._arg(args, 2, {}))
		"model_anims":
			return _list(lua, a0, ModApi._arg(args, 1))
		"model_anim_state":
			return _state(lua, a0, ModApi._arg(args, 1))
	return lua.bad("rdb.%s ?" % name)


static func _target(id: Variant) -> Dictionary:
	var n =  ModApi.node(id)
	if n != null:
		var root =  root_of(n)
		if root == null:
			return {}
		return {"base": "n%d" % n.get_instance_id(), "node": n.get_instance_id(), "att": 0, 
			"file": str(root.get_meta(FILE_META, "")), "root": root, "target": id}
	if not (id is int or id is float):
		return {}
	var att =  int(id)
	var live: Variant = ModLooks.live.get("att%d" % att)
	var lroot: Node3D = live as Node3D if is_instance_valid(live) else null
	var file =  str(lroot.get_meta(FILE_META, "")) if lroot != null else ""
	if file == "" and ModLooks.rows.has("att%d" % att):
		var a: Array = (ModLooks.rows["att%d" % att] as Array)[1]
		file = file_of(str(a[4]), str(a[5]))
	if file == "" and lroot == null:
		return {}
	return {"base": "a%d" % att, "node": 0, "att": att, "file": file, "root": lroot, "target": att}


static func _player_of(v: Variant) -> String:
	if v is String:
		return str(v)
	if v is Dictionary:
		var p: Variant = (v as Dictionary).get("player")
		return str(p) if p != null else ""
	return ""


static func _list(lua: ModLua, id: Variant, o: Variant) -> Variant:
	var t =  _target(id)
	if t.is_empty():
		return null
	var player =  _player_of(o)
	var out =  []
	var root: Node3D = t.root
	if root != null:
		for n in players(root, player):
			for c in (n as AnimationPlayer).get_animation_list():
				var s =  String(c)
				if not s.begins_with(String(LIB) + "/") and not out.has(s):
					out.append(s)
		if not out.is_empty() or player == "":
			return out
	for c: String in clips_of(str(t.file), player):
		out.append(c)
	return out


static func _state(lua: ModLua, id: Variant, o: Variant) -> Variant:
	var t =  _target(id)
	if t.is_empty():
		return null
	var player =  _player_of(o)
	var r: Row = rows.get("%s|%s" % [t.base, player])
	if Net.is_client() or lua.client:
		var ls =  live_state(t.root, player)
		if not ls.is_empty():
			return ls
	if r == null:
		return {"clip": null, "t": 0.0, "length": 0.0, "speed": 0.0, "loop": false, "playing": false, "queued": 0, "player": player}
	var playing =  not r.ended and not r.stopped and r.speed != 0.0
	return {"clip": r.clip, "t": pos_of(r), "length": r.length, "speed": r.speed if playing else 0.0, "loop": loop_name(r.loop), 
		"playing": playing, "queued": r.queue.size(), "player": r.player, "ended": r.ended}


static func _play(lua: ModLua, id: Variant, clip: Variant, o: Variant) -> Variant:
	var usage =  "rdb.model_anim(prop | attachment, clip | nil, {speed, loop, from, blend, queue, events, player})"
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能播放模型动画（只能用 rdb.model_anims / rdb.model_anim_state 读取）"))
	var t =  _target(id)
	if t.is_empty():
		if ModApi.node(id) == null:
			return false
		return lua.bad(Lang.t("该对象没有可播放的模型动画（需要模组道具或挂件，且 glb 里带动画）：%s") % usage)
	var opts: Dictionary = o if o is Dictionary else {}
	var player =  _player_of(opts)
	if player.length() > PLAYER_MAX or player.validate_node_name() != player:
		return lua.bad(Lang.t("player 只能是节点名（不含 . : / 等字符，最长 %d 个字）") % PLAYER_MAX)
	var base =  str(t.base)
	if clip == null:
		return _stop(base, player, opts)
	var clips =  clips_of(str(t.file), player)
	if clips.is_empty():
		return lua.bad(Lang.t("该模型没有动画：%s") % usage)
	var cname =  str(clip)
	if not clips.has(cname):
		return lua.bad(Lang.t("模型里没有动画「%s」（可用：%s）") % [cname, ", ".join(clips.keys())])
	var key =  "%s|%s" % [base, player]
	var r: Row = rows.get(key)
	var src =  opts.duplicate()
	src.clip = cname
	src.player = player
	var s =  spec(src)
	if s.is_empty():
		return lua.bad(usage)
	var live =  r != null and not r.ended and not r.stopped
	if bool(opts.get("queue", false)) and live:
		if r.queue.size() >= QUEUE_MAX:
			return lua.bad(Lang.t("动画队列最多 %d 段") % QUEUE_MAX)
		r.queue.append(s)
		_rewatch(r)
		return true
	var cont =  r != null and r.clip == cname and not opts.has("from") and not r.ended
	if cont:
		if r.speed == float(s.speed) and r.loop == int(s.loop) and not r.stopped:
			r.events = s.events
			_rewatch(r)
			return true
		s.from = pos_of(r)
	elif r != null:
		r.queue.clear()
	r = _row(key, t.target, int(t.node), int(t.att), str(t.file), player)
	_begin(r, s, _now)
	r.cont = cont
	_send(r)
	return true


static func _stop(base: String, player: String, opts: Dictionary) -> bool:
	var any =  false
	for key: String in rows.keys():
		var r: Row = rows[key]
		if not key.begins_with(base + "|") or (player != "" and r.player != player):
			continue
		var at: Variant = opts.get("from")
		r.from = clampf(float(at), 0.0, r.length) if at is float or at is int else pos_of(r)
		r.t0 = _now
		r.stopped = true
		r.ended = false
		r.cont = false
		r.queue.clear()
		r.gen += 1
		_watch.erase(key)
		_send(r)
		any = true
	return any
