class_name ModBodyAnim
extends RefCounted

const FULL =  "full"
const LAYERED =  ["layer", "mask", "weight", "blend", "from", "additive", "ik", "hold"]
const LAYERS_MAX =  16
const EVENTS_MAX =  64
const SPEED_MAX =  4.0
const BLEND_MAX =  10.0
const KEY_MAX =  32
const RETRY_GAP =  0.25
const RETRY_TRIES =  16
const MOVES =  ["stand", "walk", "walk_fast", "jog", "run", "back", "crouch", "crouch_still", "injured_back", "injured_run", 
	"prone_static", "prone_crawl", "prone_crawl_back", "prone_crawl_left", "prone_crawl_right", "tread", "fall", "fly"]
const MOVE_ALIAS =  {"prone": "prone_static", "swim": "tread", "idle": "stand"}
const USAGE =  "rdb.anim(body, clip | nil, {layer, mask, weight, blend, speed, loop, hold, from, additive, move, ik, events})"
const SET_USAGE =  "rdb.anim_set(player | npc, {walk = clip, run = clip, stand = clip, …} | nil)"

static var _moves =  {}


static func layered(o: Dictionary) -> bool:
	for k: String in LAYERED:
		if o.has(k):
			return true
	return o.get("move") is bool and bool(o.get("move"))


static func key_of(o: Dictionary) -> String:
	if o.has("layer") and o.layer != null and str(o.layer) != "":
		return str(o.layer).left(KEY_MAX)
	var m: Variant = o.get("mask")
	if m is String and BodyLayers.MASKS.has(str(m)):
		return str(m)
	return FULL


static func _sm(n: Node) -> PlayerAnim:
	if n is Player:
		return (n as Player)._anim_sm
	if n is Npc:
		return (n as Npc)._walk
	return null


static func _events(v: Variant, length: float) -> Variant:
	if v == null:
		return []
	if not v is Array:
		return "events = {{t = 0.4, name = \"step\"}, …}"
	var out =  []
	for e: Variant in v:
		var t: Variant = null
		var nm: Variant = null
		if e is Dictionary:
			t = (e as Dictionary).get("t")
			nm = (e as Dictionary).get("name")
		elif e is Array and (e as Array).size() >= 2:
			t = (e as Array)[0]
			nm = (e as Array)[1]
		if not (t is float or t is int) or nm == null:
			return "events = {{t = 0.4, name = \"step\"}, …}"
		out.append([clampf(float(t), 0.0, length), str(nm).left(64)])
		if out.size() >= EVENTS_MAX:
			break
	out.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out


static func _send(op: int, args: Array) -> void :
	ModNet.send(op, args)
	if not Net.dedicated:
		return
	if op == ModNet.Op.LAYER:
		net_layer(args)
	else:
		net_moves(args)


static func play(lua: ModLua, n: Node, name: String, o: Dictionary) -> Variant:
	var av =  BodyLayers.avatar_of(n)
	if av == null or av.anim == null or av.skeleton == null:
		return lua.bad(USAGE)
	var clip =  ModAnims.resolve(ModPlayer.mods_of(lua), name, av.anim)
	if clip == "":
		return lua.bad(Lang.t("未找到动画「%s」（列表见 rdb.anims(身体)；模组动画放在 anims/ 下）") % name)
	var mask: Variant = o.get("mask", FULL)
	var test: Variant = BodyLayers.mask_of(av.skeleton, mask)
	if not test is PackedFloat32Array:
		return lua.bad(Lang.t("未知的遮罩「%s」（可用：%s，或骨骼名 / 部位名的列表，名字后加 * 包含子骨骼）") % [str(test), ", ".join(BodyLayers.MASKS)])
	var key =  key_of(o)
	var bl =  BodyLayers.of(n, true)
	if bl == null:
		return false
	if bl.find(key) == null and bl.count() >= LAYERS_MAX:
		return lua.bad(Lang.t("动画层数超过上限（每个身体 %d 层）") % LAYERS_MAX)
	var a =  av.anim.get_animation(clip)
	var length =  a.length if a != null else 0.0
	if length <= 0.0:
		return false
	var events: Variant = _events(o.get("events"), length)
	if events is String:
		return lua.bad(str(events))
	var speed =  clampf(ModApi._num(o.get("speed"), 1.0), - SPEED_MAX, SPEED_MAX)
	var norm =  {"mask": mask, "weight": clampf(ModApi._num(o.get("weight"), 1.0), 0.0, 1.0), 
		"blend": clampf(ModApi._num(o.get("blend"), 0.2), 0.0, BLEND_MAX), "speed": speed, "loop": bool(o.get("loop", false)), 
		"hold": bool(o.get("hold", false)), "additive": bool(o.get("additive", false)), "ik": bool(o.get("ik", false))}
	var old =  bl.find(key)
	var t =  length if speed < 0.0 else 0.0
	if o.has("from"):
		t = clampf(ModApi._num(o.get("from"), 0.0), 0.0, length)
	elif old != null and old.clip == clip and not old.stopping and not old.done:
		t = old.t
	if key == FULL:
		_stop_takeover(lua, n)
	_send(ModNet.Op.LAYER, ModLooks.ref(n) + [key, clip, norm, t])
	var now =  bl.find(key)
	if now == null:
		return false
	now.events = events
	return true


static func _stop_takeover(lua: ModLua, n: Node) -> void :
	if n is Player:
		var p =  n as Player
		if p.dance.active() and p.dance.index == Dances.MOD:
			ModPlayer.anim(lua, p, "", {})
	elif n is TrainingDummy and (n as TrainingDummy).mod_anim != "":
		var td =  n as TrainingDummy
		td.play_mod_anim("", 1.0, true)
		ModNet.send(ModNet.Op.ANIM, ModLooks.ref(td) + ["", 1.0, true])
		ModLooks.forget("anm%d" % td.get_instance_id())


static func watch(lua: ModLua, n: Node, clip: String, o: Dictionary) -> Variant:
	if not o.has("events") or not Net.authority():
		return null
	var av =  BodyLayers.avatar_of(n)
	var resolved =  ModAnims.resolve(ModPlayer.mods_of(lua), clip, av.anim) if av != null else ""
	if resolved == "" or not av.anim.has_animation(resolved):
		return null
	var events: Variant = _events(o.get("events"), av.anim.get_animation(resolved).length)
	if events is String:
		return lua.bad(str(events))
	var bl =  BodyLayers.of(n, true)
	if bl != null:
		bl.watch(resolved, 1 if n is Player else 2, events)
	return null


static func stop(n: Node, key: String, o: Dictionary = {}) -> bool:
	var bl =  BodyLayers.of(n, false)
	if bl == null:
		return false
	var any =  bl.has_any(key)
	if not any and key != FULL and key != "":
		return false
	var norm =  {}
	if o.has("blend"):
		norm.blend = clampf(ModApi._num(o.get("blend"), 0.2), 0.0, BLEND_MAX)
	if any:
		_send(ModNet.Op.LAYER, ModLooks.ref(n) + [key, "", norm, 0.0])
	else:
		bl.stop(key)
	return any


static func net_layer(a: Array, tries: int = 0) -> void :
	if a.size() < 6:
		return
	var n =  ModLooks.resolve(a[0], a[1])
	if n == null:
		_retry(a, tries, net_layer)
		return
	var key =  str(a[2])
	var clip =  str(a[3])
	var o: Dictionary = a[4] if a[4] is Dictionary else {}
	if clip == "":
		var have =  BodyLayers.of(n, false)
		if have != null:
			have.stop(key, o.get("blend"))
		return
	var av =  BodyLayers.avatar_of(n)
	if av == null or not _ensure(clip, av.anim):
		return
	var bl =  BodyLayers.of(n, true)
	if bl != null:
		bl.start(key, clip, o, float(a[5]) if a[5] is float or a[5] is int else 0.0)


static func _retry(a: Array, tries: int, fn: Callable) -> void :
	if not Net.is_client() or tries >= RETRY_TRIES:
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	tree.create_timer(RETRY_GAP).timeout.connect( func() -> void : fn.call(a, tries + 1))


static func _ensure(clip: String, anim: AnimationPlayer) -> bool:
	if anim == null:
		return false
	var head =  String(ModAnims.LIB) + "/"
	if clip.begins_with(head):
		var key =  clip.substr(head.length())
		if not ModAnims.ensure(key):
			return false
		ModAnims.attach(anim)
	return anim.has_animation(clip)


static func cleared(n: Node) -> void :
	if not Net.authority() or not Net.active():
		return
	ModNet.send(ModNet.Op.LAYER, ModLooks.ref(n) + ["", "", {}, 0.0])


static func set_moves(lua: ModLua, n: Node, v: Variant) -> Variant:
	var sm =  _sm(n)
	var av =  BodyLayers.avatar_of(n)
	if sm == null or av == null:
		return lua.bad(SET_USAGE)
	var iid =  n.get_instance_id()
	var row: Dictionary = _moves.get(iid, {})
	var map: Dictionary = (row.get("map", {}) as Dictionary).duplicate()
	if v == null or (v is bool and not bool(v)):
		map.clear()
	elif v is Dictionary:
		for k: Variant in v:
			var key =  str(MOVE_ALIAS.get(str(k), str(k)))
			if not MOVES.has(key):
				return lua.bad(Lang.t("未知的动作「%s」（可用：%s）") % [str(k), ", ".join(MOVES)])
			var c: Variant = (v as Dictionary)[k]
			if c == null or (c is bool and not bool(c)) or str(c) == "":
				map.erase(key)
				continue
			var clip =  ModAnims.resolve(ModPlayer.mods_of(lua), str(c), av.anim)
			if clip == "":
				return lua.bad(Lang.t("未找到动画「%s」（列表见 rdb.anims(身体)；模组动画放在 anims/ 下）") % str(c))
			map[key] = clip
	else:
		return lua.bad(SET_USAGE)
	_send(ModNet.Op.MOVES, ModLooks.ref(n) + [map])
	return true


static func preset_moves(npc: Npc, anims: Dictionary, mod_id: String) -> void :
	var av =  npc.avatar
	if av == null or av.anim == null or anims.is_empty():
		return
	var mods =  [mod_id]
	var pk =  Mods.find(mod_id)
	if pk != null:
		for l: Variant in pk.layers:
			mods.append((l as ModPack).id)
	var map =  {}
	for k: Variant in anims:
		var key =  str(MOVE_ALIAS.get(str(k), str(k)))
		if not MOVES.has(key):
			continue
		var clip =  ModAnims.resolve(mods, str(anims[k]), av.anim)
		if clip != "":
			map[key] = clip
	apply_moves(npc, map, true)


static func net_moves(a: Array, tries: int = 0) -> void :
	if a.size() < 3:
		return
	var n =  ModLooks.resolve(a[0], a[1])
	if n == null:
		_retry(a, tries, net_moves)
		return
	apply_moves(n, a[2] if a[2] is Dictionary else {}, false)


static func apply_moves(n: Node, map: Dictionary, preset: bool) -> void :
	var sm =  _sm(n)
	var av =  BodyLayers.avatar_of(n)
	if sm == null or av == null:
		return
	var out =  {}
	var keep =  {}
	for k: Variant in map:
		var key =  str(k)
		if not MOVES.has(key):
			continue
		var clip =  str(map[k])
		if not _ensure(clip, av.anim):
			continue
		keep[key] = clip
		out[PlayerAvatar.FLY_HOVER if key == "fly" else key] = ModAnims.looped(av.anim, clip)
	sm.mod_remap = out
	var iid =  n.get_instance_id()
	if keep.is_empty():
		_moves.erase(iid)
	else:
		_moves[iid] = {"map": keep, "preset": preset}


static func moves_of(n: Node) -> Dictionary:
	var row: Dictionary = _moves.get(n.get_instance_id(), {})
	var out =  {}
	var map: Dictionary = row.get("map", {})
	for k: String in map:
		out[k] = ModAnims.short(str(map[k]))
	return out


static func state(lua: ModLua, n: Node) -> Variant:
	var av =  BodyLayers.avatar_of(n)
	if av == null or av.anim == null:
		return lua.bad("rdb.anim_state(body)")
	var bl =  BodyLayers.of(n, false)
	var out =  {"layers": bl.rows() if bl != null else [], "locomotion": "", "set": moves_of(n), "full": ""}
	var sm =  _sm(n)
	if sm != null:
		out.locomotion = ModAnims.short(sm._clip)
	else:
		out.locomotion = ModAnims.short(String(av.anim.current_animation))
	if n is Player:
		var p =  n as Player
		if p.dance.active():
			out.full = ModAnims.short(p.dance.clip())
	elif n is TrainingDummy:
		out.full = ModAnims.short((n as TrainingDummy).mod_anim)
	return out


static func joined(peer: int) -> void :
	for iid: int in BodyLayers.live.keys():
		var bl: Variant = BodyLayers.live[iid]
		if not is_instance_valid(bl):
			BodyLayers.live.erase(iid)
			continue
		var b =  bl as BodyLayers
		if b.body == null or not is_instance_valid(b.body):
			continue
		var body =  b.body
		for row: Array in b.net_rows():
			var key =  str(row[0])
			var clip =  str(row[1])
			Net.join_push(peer, func() -> PackedByteArray:
				if not is_instance_valid(b) or not is_instance_valid(body):
					return PackedByteArray()
				var l =  b.find(key)
				if l == null or l.clip != clip or l.stopping:
					return PackedByteArray()
				return ModNet._do_bytes(ModNet.Op.LAYER, ModLooks.ref(body) + [key, clip, row[2], l.t]))
	for iid: int in _moves.keys():
		if not is_instance_id_valid(iid):
			_moves.erase(iid)
			continue
		var n =  instance_from_id(iid) as Node
		var map: Dictionary = (_moves[iid] as Dictionary).get("map", {})
		if n == null or map.is_empty():
			continue
		var args =  ModLooks.ref(n) + [map.duplicate()]
		Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.MOVES, args))


static func reset() -> void :
	for iid: int in BodyLayers.live.keys():
		var bl: Variant = BodyLayers.live[iid]
		if is_instance_valid(bl):
			(bl as BodyLayers).clear()
	for iid: int in _moves.keys():
		var row: Dictionary = _moves[iid]
		if bool(row.get("preset", false)) or not is_instance_id_valid(iid):
			continue
		var n =  instance_from_id(iid) as Node
		var sm =  _sm(n) if n != null else null
		if sm != null:
			sm.mod_remap = {}
		_moves.erase(iid)


static func reset_body(n: Node) -> void :
	if BodyLayers.of(n, false) != null:
		stop(n, "")
	if _moves.has(n.get_instance_id()) and not bool((_moves[n.get_instance_id()] as Dictionary).get("preset", false)):
		_send(ModNet.Op.MOVES, ModLooks.ref(n) + [{}])
