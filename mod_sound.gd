class_name ModSound
extends RefCounted

enum Side{HOST, CLIENT, MENU}

const PER_MOD =  48
const TOTAL =  192
const FADE_MAX =  30.0
const SILENT_DB =  -60.0
const DB =  Vector2(-60.0, 20.0)
const PITCH =  Vector2(0.1, 4.0)
const RANGE_MAX =  2000.0
const BUSES =  {"world": &"World", "weapons": &"Weapons", "explosions": &"Explosions", "ui": &"UI", "ambience": &"Ambience", 
	"music": &"Ambience", "voices": &"Voices", "voice": &"Voices", "master": &"Master"}
const SET_KEYS =  ["db", "pitch", "paused", "pos", "follow", "part", "offset", "fade"]

static var rows =  {}
static var voices =  {}
static var music =  {}
static var _seq =  0
static var _local =  0
static var _loops =  {}
static var _groups =  PackedStringArray()
static var _grouped =  false


static func side_of(lua: ModLua) -> int:
	return Side.MENU if lua.menu else (Side.CLIENT if lua.client else Side.HOST)


static func now_of(side: int) -> float:
	return ModMenu.clock if side == Side.MENU else ModScripts.clock


static func _num(v: Variant, fallback: float, lo: float, hi: float) -> float:
	return clampf(float(v), lo, hi) if v is float or v is int else fallback


static func _ok_bus(name: String, fallback: StringName) -> StringName:
	var b: StringName = BUSES.get(name.to_lower(), fallback) if name != "" else fallback
	return b if AudioServer.get_bus_index(b) >= 0 else &"Master"


static func play(lua: ModLua, args: Array, force: Dictionary = {}) -> Variant:
	var g =  str(ModApi._arg(args, 0, ""))
	var where: Variant = ModApi._arg(args, 1)
	var o =  ModApiExt._opts(args, 2)
	o.merge(force, true)
	var usage =  "rdb.sound(group, [pos | body], {db, pitch, loop, follow, part, offset, flat, bus, reach, near, range, from, fade, player})"
	if g == "":
		return lua.bad(usage)
	if not ModContent.sound_exists(g):
		return lua.bad(Lang.t("未找到音效「%s」") % g)
	var r =  Sfx.stream(g)
	if r == null or r.streams_count == 0:
		return lua.bad(Lang.t("未找到音效「%s」") % g)
	if not lua.spend(1.0, "fx"):
		return lua.bad(Lang.t("音效调用过于频繁"))
	var side =  side_of(lua)
	var follow: Node3D = null
	var fv: Variant = o.get("follow", where if where is int else null)
	if fv != null and not (fv is bool and not bool(fv)):
		follow = ModApi.node(fv) as Node3D
		if follow == null:
			return lua.bad(Lang.t("rdb.sound：follow 不是有效的物体"))
	var at: Variant = ModApi.vec(where) if not where is int else null
	if where != null and not where is int and at == null:
		return lua.bad(usage)
	var flat =  side == Side.MENU or bool(o.get("flat", o.get("ui", false))) or (at == null and follow == null)
	var target: Player = null
	if o.get("player") != null and side == Side.HOST:
		target = ModApi.node(o.get("player")) as Player
		if target == null:
			return false
	var part =  str(o.get("part", ""))
	if part != "" and follow != null:
		var rd =  Bodies.ragdoll_of(follow) if not follow is RigidBody3D else null
		if rd == null or not rd.bodies.has(part):
			return lua.bad(Lang.t("未找到部位「%s」") % part)
	var v =  randi() % r.streams_count
	var one =  r.get_stream(v)
	var length =  one.get_length() if one != null else 0.0
	var loop =  bool(o.get("loop", false))
	var pitch =  _num(o.get("pitch"), 1.0, PITCH.x, PITCH.y)
	var reach =  str(o.get("reach", "hit"))
	var spec =  {"g": g, "mod": lua.pack.id, "v": v, "db": _num(o.get("db", o.get("volume")), 0.0, DB.x, DB.y), "pitch": pitch, 
		"reach": reach if Sfx.RANGES.has(reach) else "hit", "loop": loop, "flat": flat, "bus": str(o.get("bus", "")), 
		"near": _num(o.get("near"), 0.0, 0.0, RANGE_MAX), "range": _num(o.get("range"), -1.0, 0.0, RANGE_MAX), 
		"from": _num(o.get("from"), 0.0, 0.0, maxf(length, 0.0)), "fade": _num(o.get("fade"), 0.0, 0.0, FADE_MAX), 
		"part": part, "off": ModApi.vec(o.get("offset")) if ModApi.vec(o.get("offset")) != null else Vector3.ZERO, 
		"pos": at if at != null else Vector3.ZERO, "ref": ModLooks.ref(follow) if follow != null else []}
	if not _room(lua.pack.id, side):
		return lua.bad(Lang.t("同时播放的音效过多（每个模组 %d 个），请先用 rdb.sound_stop 停掉") % PER_MOD)
	var id =  0
	if side == Side.HOST:
		_seq += 1
		id = _seq
	else:
		_local += 1
		id = - _local
	var now =  now_of(side)
	rows[id] = {"id": id, "mod": lua.pack.id, "side": side, "spec": spec, "target": target.get_instance_id() if target != null else 0, 
		"pos0": float(spec.from), "t0": now, "paused": false, "len": length, "loop": loop, "follow": follow != null}
	if side == Side.HOST:
		ModNet.send(ModNet.Op.SND, [id, spec], target)
	else:
		_start(id, spec, follow, side)
	return id


static func _room(mod_id: String, side: int) -> bool:
	prune()
	var mine: Array = []
	var total =  0
	for id: int in rows:
		var row: Dictionary = rows[id]
		if int(row.side) != side:
			continue
		total += 1
		if str(row.mod) == mod_id:
			mine.append(row)
	if mine.size() < PER_MOD and total < TOTAL:
		return true
	var oldest: Dictionary = {}
	for row: Dictionary in mine:
		if not bool(row.loop) and (oldest.is_empty() or float(row.t0) < float(oldest.t0)):
			oldest = row
	if oldest.is_empty():
		return false
	_end_row(int(oldest.id), 0.0)
	return true


static func position_of(row: Dictionary) -> float:
	if bool(row.paused):
		return float(row.pos0)
	return float(row.pos0) + (now_of(int(row.side)) - float(row.t0)) * float(row.spec.pitch)


static func alive(row: Dictionary) -> bool:
	if bool(row.follow) and _resolve(row.spec.ref, int(row.side)) == null:
		return false
	if int(row.target) != 0 and not is_instance_id_valid(int(row.target)):
		return false
	return bool(row.loop) or position_of(row) < float(row.len) + 0.05


static func prune() -> void :
	for id: int in rows.keys():
		if not alive(rows[id]):
			rows.erase(id)
	for id: int in voices.keys():
		if not is_instance_valid(voices[id]):
			voices.erase(id)


static func _resolve(ref: Variant, side: int) -> Node3D:
	if not ref is Array or (ref as Array).size() < 2:
		return null
	if side != Side.HOST:
		var iid =  int(ref[1])
		if iid != 0 and is_instance_id_valid(iid):
			var o =  instance_from_id(iid)
			return o as Node3D if o is Node3D and (o as Node3D).is_inside_tree() else null
		return null
	return ModLooks.resolve(ref[0], ref[1])


static func _own(lua: ModLua, id: Variant) -> Dictionary:
	if not (id is int):
		return {}
	var row: Dictionary = rows.get(int(id), {})
	if row.is_empty() or str(row.mod) != lua.pack.id or int(row.side) != side_of(lua):
		return {}
	if not alive(row):
		rows.erase(int(id))
		return {}
	return row


static func _matching(lua: ModLua, what: Variant) -> Array:
	var out =  []
	if what is int:
		if not _own(lua, what).is_empty():
			out.append(int(what))
		return out
	prune()
	var side =  side_of(lua)
	for id: int in rows:
		var row: Dictionary = rows[id]
		if str(row.mod) == lua.pack.id and int(row.side) == side and (what == null or str(row.spec.g) == str(what)):
			out.append(id)
	return out


static func stop(lua: ModLua, what: Variant, fade: Variant) -> Variant:
	if what == null:
		return lua.bad("rdb.sound_stop(handle | group, [fade_seconds])")
	var f =  _num(fade, 0.0, 0.0, FADE_MAX)
	var ids =  _matching(lua, what)
	for id: int in ids:
		_end_row(id, f)
	return ( not ids.is_empty()) if what is int else ids.size()


static func stop_all(lua: ModLua, fade: Variant) -> Variant:
	var f =  _num(fade, 0.0, 0.0, FADE_MAX)
	var ids =  _matching(lua, null)
	for id: int in ids:
		_end_row(id, f)
	return ids.size()


static func _end_row(id: int, fade: float) -> void :
	var row: Dictionary = rows.get(id, {})
	rows.erase(id)
	if row.is_empty():
		return
	for k: String in music.keys():
		if int(music[k]) == id:
			music.erase(k)
	if int(row.side) == Side.HOST:
		var who =  _target(row)
		if int(row.target) != 0 and who == null:
			return
		if ModScripts.live():
			ModNet.send(ModNet.Op.SND_STOP, [id, fade], who)
	else:
		halt(id, fade)


static func _target(row: Dictionary) -> Player:
	var t =  int(row.target)
	if t == 0 or not is_instance_id_valid(t):
		return null
	return instance_from_id(t) as Player


static func set_props(lua: ModLua, id: Variant, o: Variant) -> Variant:
	var row =  _own(lua, id)
	if row.is_empty():
		return false
	if not o is Dictionary:
		return lua.bad("rdb.sound_set(handle, {db, pitch, paused, pos, follow, part, offset, fade})")
	var d: Dictionary = o
	var ch =  {}
	var spec: Dictionary = row.spec
	var side =  int(row.side)
	var now =  now_of(side)
	var follow: Node3D = null
	if d.has("db") or d.has("volume"):
		ch.db = _num(d.get("db", d.get("volume")), float(spec.db), DB.x, DB.y)
		spec.db = ch.db
	if d.has("fade"):
		ch.fade = _num(d.fade, 0.0, 0.0, FADE_MAX)
	if d.has("pitch"):
		row.pos0 = position_of(row)
		row.t0 = now
		ch.pitch = _num(d.pitch, float(spec.pitch), PITCH.x, PITCH.y)
		spec.pitch = ch.pitch
	if d.has("paused") and bool(d.paused) != bool(row.paused):
		row.pos0 = position_of(row)
		row.t0 = now
		row.paused = bool(d.paused)
		ch.paused = row.paused
	if d.has("pos") and ModApi.vec(d.pos) != null:
		ch.pos = ModApi.vec(d.pos)
		spec.pos = ch.pos
	if d.has("offset") and ModApi.vec(d.offset) != null:
		ch.off = ModApi.vec(d.offset)
		spec.off = ch.off
	if d.has("follow"):
		if d.follow == null or (d.follow is bool and not bool(d.follow)):
			ch.ref = []
			row.follow = false
		else:
			follow = ModApi.node(d.follow) as Node3D
			if follow == null:
				return lua.bad(Lang.t("rdb.sound：follow 不是有效的物体"))
			ch.ref = ModLooks.ref(follow)
			row.follow = true
		spec.ref = ch.ref
		ch.part = str(d.get("part", ""))
		spec.part = ch.part
	elif d.has("part"):
		ch.part = str(d.part)
		spec.part = ch.part
		ch.ref = spec.ref
	if ch.is_empty():
		return true
	if side == Side.HOST:
		var who =  _target(row)
		ModNet.send(ModNet.Op.SND_SET, [int(row.id), ch], who)
	else:
		adjust(int(row.id), ch, side, follow)
	return true


static func info(lua: ModLua, id: Variant) -> Variant:
	var row =  _own(lua, id)
	if row.is_empty():
		return null
	var spec: Dictionary = row.spec
	var p =  position_of(row)
	var length =  float(row.len)
	return {"group": spec.g, "playing": not bool(row.paused), "paused": bool(row.paused), 
		"time": fposmod(p, length) if bool(row.loop) and length > 0.0 else minf(p, length), "length": length, 
		"loop": bool(row.loop), "db": float(spec.db), "pitch": float(spec.pitch), "flat": bool(spec.flat), 
		"follow": ModApi.id_of(_resolve(spec.ref, int(row.side))) if bool(row.follow) else null}


static func playing(lua: ModLua, id: Variant) -> bool:
	var row =  _own(lua, id)
	return not row.is_empty() and not bool(row.paused)


static func list(lua: ModLua) -> Array:
	return _matching(lua, null)


static func length_of(g: String) -> Variant:
	if not ModContent.sound_exists(g):
		return null
	var r =  Sfx.stream(g)
	if r == null:
		return null
	var longest =  0.0
	for i in r.streams_count:
		var s =  r.get_stream(i)
		if s != null:
			longest = maxf(longest, s.get_length())
	return longest


static func groups(prefix: String) -> Array:
	if not _grouped:
		_grouped = true
		var seen =  {}
		for f in DirAccess.get_files_at(Sfx.DIR):
			var n =  f.trim_suffix(".import").trim_suffix(".remap")
			var ext =  n.get_extension().to_lower()
			if ext != "wav" and ext != "mp3":
				continue
			var base =  n.get_basename()
			var cut =  base.rfind("_")
			if cut <= 0 or not base.substr(cut + 1).is_valid_int():
				continue
			seen[base.left(cut)] = true
		_groups = PackedStringArray(seen.keys())
	var all =  {}
	for g in _groups:
		all[g] = true
	for g: String in ModContent.sounds:
		all[g] = true
	var out =  []
	for g: String in all:
		if prefix == "" or g.begins_with(prefix):
			out.append(g)
	out.sort()
	return out


static func play_music(lua: ModLua, args: Array) -> Variant:
	var key =  "%s|%d" % [lua.pack.id, side_of(lua)]
	var g: Variant = ModApi._arg(args, 0)
	var o =  ModApiExt._opts(args, 1)
	var fade =  _num(o.get("fade"), 1.0, 0.0, FADE_MAX)
	if music.has(key):
		var old =  int(music[key])
		music.erase(key)
		if rows.has(old):
			_end_row(old, fade)
	if g == null or str(g) == "":
		return true
	var force =  {"flat": true, "loop": bool(o.get("loop", true)), "bus": str(o.get("bus", "music")), "fade": fade}
	var id: Variant = play(lua, [str(g), null, o], force)
	if id is int:
		music[key] = int(id)
	return id


static func net_play(a: Array) -> void :
	if a.size() < 2 or not a[0] is int or not a[1] is Dictionary:
		return
	var spec: Dictionary = a[1]
	var node =  _resolve(spec.get("ref", []), Side.HOST)
	if (spec.get("ref", []) as Array).size() >= 2 and node == null:
		return
	_start(int(a[0]), spec, node, Side.HOST)


static func net_set(a: Array) -> void :
	if a.size() < 2 or not a[0] is int or not a[1] is Dictionary:
		return
	var ch: Dictionary = a[1]
	adjust(int(a[0]), ch, Side.HOST, _resolve(ch.get("ref", []), Side.HOST) if ch.has("ref") else null)


static func net_stop(a: Array) -> void :
	if a.size() < 1 or not a[0] is int:
		return
	halt(int(a[0]), float(a[1]) if a.size() > 1 and (a[1] is float or a[1] is int) else 0.0)


static func _stream(spec: Dictionary) -> AudioStream:
	var r =  Sfx.stream(str(spec.g))
	if r == null or r.streams_count == 0:
		return null
	var v =  clampi(int(spec.get("v", 0)), 0, r.streams_count - 1)
	var one =  r.get_stream(v)
	if one == null or not bool(spec.get("loop", false)):
		return one
	var key =  "%s#%d#%d" % [spec.g, v, one.get_instance_id()]
	if _loops.has(key):
		return _loops[key]
	var out: AudioStream = one
	if one is AudioStreamWAV:
		var w =  (one as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = maxi(1, int(one.get_length() * float(w.mix_rate)))
		out = w
	elif one is AudioStreamOggVorbis or one is AudioStreamMP3:
		out = one.duplicate()
		out.set("loop", true)
	_loops[key] = out
	return out


static func _host_node(side: int) -> Node:
	if side == Side.MENU:
		return ModMenu.current if ModMenu.current != null and is_instance_valid(ModMenu.current) else null
	return ModScripts.world if ModScripts.live() else null


static func _anchor(node: Node3D, part: String) -> Node3D:
	if node == null:
		return null
	if part != "":
		var rd =  Bodies.ragdoll_of(node) if not node is RigidBody3D else null
		if rd != null and rd.bodies.has(part) and is_instance_valid(rd.bodies[part]):
			return rd.bodies[part] as Node3D
	return node


static func _start(id: int, spec: Dictionary, node: Node3D, side: int) -> void :
	if Sfx.silent or Net.dedicated:
		return
	halt(id, 0.0)
	var host =  _host_node(side)
	var s =  _stream(spec)
	if host == null or s == null:
		return
	var db =  float(spec.get("db", 0.0)) + Sfx.trim_db(str(spec.g))
	var reach =  str(spec.get("reach", "hit"))
	var bus =  _ok_bus(str(spec.get("bus", "")), &"UI" if side == Side.MENU else Audio.bus_of(reach))
	var p: Node
	var parent: Node = host
	if bool(spec.get("flat", false)):
		var a =  AudioStreamPlayer.new()
		a.stream = s
		a.bus = bus
		a.volume_db = db
		a.pitch_scale = float(spec.get("pitch", 1.0))
		p = a
	else:
		var r: Dictionary = Sfx.RANGES.get(reach, Sfx.RANGES.hit)
		var a3 =  AudioStreamPlayer3D.new()
		a3.stream = s
		a3.bus = bus
		a3.volume_db = db
		a3.max_db = maxf(0.0, db)
		a3.pitch_scale = float(spec.get("pitch", 1.0))
		a3.unit_size = float(spec.near) if float(spec.get("near", 0.0)) > 0.0 else float(r.unit_size)
		a3.max_distance = float(spec.range) if float(spec.get("range", -1.0)) >= 0.0 else float(r.max_distance)
		var anchor =  _anchor(node, str(spec.get("part", "")))
		if anchor != null:
			parent = anchor
		p = a3
	p.name = "ModSound%d" % absi(id)
	parent.add_child(p)
	if p is AudioStreamPlayer3D:
		if parent == host:
			(p as Node3D).global_position = spec.get("pos", Vector3.ZERO)
		else:
			(p as Node3D).position = spec.get("off", Vector3.ZERO)
	p.call("play", float(spec.get("from", 0.0)))
	if Sfx.tracing:
		Sfx.trace.append([Engine.get_process_frames(), str(spec.g), db, (p as Node3D).global_position if p is Node3D else Vector3.ZERO])
	if not bool(spec.get("loop", false)):
		p.connect("finished", _ended.bind(id, p.get_instance_id()))
	var fade =  float(spec.get("fade", 0.0))
	if fade > 0.0:
		p.set("volume_db", SILENT_DB)
		p.create_tween().tween_property(p, "volume_db", db, fade)
	voices[id] = p


static func _ended(id: int, inst: int) -> void :
	var p: Variant = voices.get(id)
	if is_instance_valid(p) and (p as Object).get_instance_id() == inst:
		voices.erase(id)
		(p as Node).queue_free()


static func halt(id: int, fade: float) -> void :
	var p: Variant = voices.get(id)
	voices.erase(id)
	if not is_instance_valid(p):
		return
	var n =  p as Node
	if fade <= 0.0 or not n.is_inside_tree():
		n.queue_free()
		return
	var t =  n.create_tween()
	t.tween_property(n, "volume_db", SILENT_DB, fade)
	t.tween_callback(n.queue_free)


static func adjust(id: int, ch: Dictionary, side: int, follow: Node3D) -> void :
	var p: Variant = voices.get(id)
	if not is_instance_valid(p):
		return
	var n =  p as Node
	var row: Dictionary = rows.get(id, {})
	var g =  str((row.spec as Dictionary).g) if not row.is_empty() else str(n.get_meta(&"g", ""))
	if ch.has("db"):
		var db =  float(ch.db) + Sfx.trim_db(g)
		var fade =  float(ch.get("fade", 0.0))
		if n is AudioStreamPlayer3D:
			(n as AudioStreamPlayer3D).max_db = maxf(0.0, db)
		if fade > 0.0:
			n.create_tween().tween_property(n, "volume_db", db, fade)
		else:
			n.set("volume_db", db)
	if ch.has("pitch"):
		n.set("pitch_scale", float(ch.pitch))
	if ch.has("paused"):
		n.set("stream_paused", bool(ch.paused))
	if not n is AudioStreamPlayer3D:
		return
	var n3 =  n as Node3D
	if ch.has("ref"):
		var target: Node3D = follow if follow != null else _resolve(ch.ref, side)
		var anchor =  _anchor(target, str(ch.get("part", "")))
		var host =  _host_node(side)
		var to: Node = anchor if anchor != null else host
		if to != null and to != n3.get_parent():
			var keep =  n3.global_position
			n3.reparent(to, false)
			if to == host:
				n3.global_position = ch.get("pos", keep)
			else:
				n3.position = ch.get("off", Vector3.ZERO)
	if ch.has("pos") and n3.get_parent() == _host_node(side):
		n3.global_position = ch.pos
	if ch.has("off") and n3.get_parent() != _host_node(side):
		n3.position = ch.off


static func lua_stopped(lua: ModLua) -> void :
	var side =  side_of(lua)
	for id: int in rows.keys():
		var row: Dictionary = rows[id]
		if str(row.mod) == lua.pack.id and int(row.side) == side:
			_end_row(id, 0.2)


static func joined(peer: int) -> void :
	prune()
	for id: int in rows:
		var row: Dictionary = rows[id]
		if int(row.side) != Side.HOST:
			continue
		var t =  _target(row)
		if int(row.target) != 0 and (t == null or ModNet.peer_of(t) != peer):
			continue
		var spec: Dictionary = (row.spec as Dictionary).duplicate()
		var p =  position_of(row)
		var length =  float(row.len)
		spec.from = clampf(fposmod(p, length) if bool(row.loop) and length > 0.0 else p, 0.0, maxf(length, 0.0))
		spec.fade = 0.0
		var args =  [id, spec]
		Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.SND, args))
		if bool(row.paused):
			Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.SND_SET, [id, {"paused": true}]))


static func reset(menu =  false) -> void :
	for id: int in rows.keys():
		if (int((rows[id] as Dictionary).side) == Side.MENU) == menu:
			rows.erase(id)
	for k: String in music.keys():
		if k.ends_with("|%d" % Side.MENU) == menu:
			music.erase(k)
	for id: int in voices.keys():
		var p: Variant = voices[id]
		if not is_instance_valid(p):
			voices.erase(id)
			continue
		var in_menu =  ModMenu.current != null and is_instance_valid(ModMenu.current) and (ModMenu.current as Node).is_ancestor_of(p as Node)
		if in_menu == menu:
			voices.erase(id)
			(p as Node).queue_free()
