class_name ModNav
extends RefCounted

const NAMES =  ["nav_below", "nav_distance", "nav_reachable", "nav_random", "nav_line", "nav_ready", "nav_info", "nav_block", 
	"nav_unblock", "nav_link", "nav_unlink", "nav_links", "nav_rebake", "nav_path"]
const HOST_ONLY =  ["nav_block", "nav_unblock", "nav_link", "nav_unlink", "nav_rebake"]
const LINK_KINDS =  ["walk", "jump", "teleport", "script"]
const BLOCK_MAX =  256
const LINK_MAX =  256
const RANDOM_TRIES =  24

static var _seq =  0
static var _owner =  {}
static var _ready_was =  false


static func reset() -> void :
	var nav =  _nav()
	for id: int in _owner.keys():
		if nav != null:
			nav.remove_block(id)
			nav.remove_link(id)
	_owner.clear()
	_ready_was = false


static func tick() -> void :
	if not ModScripts.wants("nav_ready"):
		return
	var nav =  _nav()
	var now =  nav != null and nav.is_parsed() and nav.fully_baked()
	if now and not _ready_was:
		ModScripts.emit("nav_ready", {"tiles": nav.tiles_live()})
	_ready_was = now


static func _nav() -> NavWorld:
	if not ModScripts.live():
		return null
	var nav =  NavWorld.of(ModScripts.world)
	return nav if nav != null and nav.map.is_valid() else null


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	if lua.client and name in HOST_ONLY:
		return lua.bad(Lang.t("客户端脚本不能调用 rdb.%s（导航由主机计算）") % name)
	var a0: Variant = ModApi._arg(args, 0)
	var nav =  _nav()
	match name:
		"nav_below":
			var p: Variant = ModApi.vec(a0)
			if p == null:
				return lua.bad("rdb.nav_below(pos)")
			if nav == null:
				return null
			var q =  nav.below(p)
			return q if q.distance_to(p) <= NavWorld.PROBE * 1.5 else null
		"nav_path":
			return _path(lua, nav, args)
		"nav_distance":
			var r: Variant = _path(lua, nav, args)
			return r.length if r is Dictionary else null
		"nav_reachable":
			var r: Variant = _path(lua, nav, args)
			return r is Dictionary and bool(r.reached)
		"nav_random":
			return _random(lua, nav, args)
		"nav_line":
			var a: Variant = ModApi.vec(a0)
			var b: Variant = ModApi.vec(ModApi._arg(args, 1))
			if a == null or b == null:
				return lua.bad("rdb.nav_line(from, to)")
			if nav == null:
				return false
			var ca =  nav.closest(a)
			var cb =  nav.closest(b)
			return ca.distance_to(a) <= 1.0 and cb.distance_to(b) <= 1.0 and not nav.crosses_wall(ca, cb)
		"nav_ready":
			if nav == null or not nav.is_parsed():
				return false
			var at: Variant = ModApi.vec(a0)
			return nav.ready_at(at) if at != null else nav.fully_baked()
		"nav_info":
			if nav == null:
				return {"ready": false, "tiles": 0, "busy": false, "drops": 0, "blocks": 0, "links": 0}
			return {"ready": nav.is_parsed() and nav.fully_baked(), "tiles": nav.tiles_live(), "busy": nav.busy(), 
				"drops": nav.drop_count(), "blocks": nav.mod_blocks.size(), "links": nav.mod_links.size()}
		"nav_block":
			return _block(lua, nav, a0, ModApi._arg(args, 1))
		"nav_unblock":
			var id =  int(ModApi._num(a0, 0.0))
			if nav == null or _owner.get(id) != lua.pack.id:
				return false
			_owner.erase(id)
			return nav.remove_block(id)
		"nav_link":
			return _link(lua, nav, args)
		"nav_unlink":
			var lid =  int(ModApi._num(a0, 0.0))
			if nav == null or _owner.get(lid) != lua.pack.id:
				return false
			_owner.erase(lid)
			return nav.remove_link(lid)
		"nav_links":
			var out =  []
			if nav != null:
				for id: int in nav.mod_links:
					var l: Dictionary = nav.mod_links[id]
					out.append({"id": id, "from": l.a, "to": l.b, "both": l.both, "cost": l.cost, "kind": l.kind, 
						"mine": _owner.get(id) == lua.pack.id})
			return out
		"nav_rebake":
			if nav == null:
				return 0
			var c: Variant = ModApi.vec(a0)
			var rad =  clampf(ModApi._num(ModApi._arg(args, 1), 8.0), 0.5, 200.0)
			if c == null:
				return lua.bad("rdb.nav_rebake(pos, [radius])")
			return nav.rebake(AABB((c as Vector3) - Vector3.ONE * rad, Vector3.ONE * rad * 2.0))
	return null


static func _path(lua: ModLua, nav: NavWorld, args: Array) -> Variant:
	var from: Variant = ModApi.vec(ModApi._arg(args, 0))
	var to: Variant = ModApi.vec(ModApi._arg(args, 1))
	if from == null or to == null:
		return lua.bad("rdb.nav_path(from, to)")
	if nav == null:
		return null
	var pts =  nav.path(from, to)
	if pts.is_empty():
		return null
	var length =  0.0
	var jumps =  []
	for i in range(1, pts.size()):
		length += pts[i - 1].distance_to(pts[i])
		if nav.is_drop(pts[i - 1], pts[i]):
			jumps.append({"from": pts[i - 1], "to": pts[i], "kind": "drop"})
		elif not nav.mod_links.is_empty():
			var ml =  nav.mod_link_at(pts[i - 1], pts[i])
			if not ml.is_empty():
				jumps.append({"from": ml[1], "to": ml[2], "kind": ml[3], "link": ml[0]})
	var goal =  nav.closest(to)
	return {"points": Array(pts), "length": length, "reached": pts[pts.size() - 1].distance_to(goal) <= NavWorld.REACH, 
		"end": pts[pts.size() - 1], "links": jumps}


static func _random(lua: ModLua, nav: NavWorld, args: Array) -> Variant:
	if nav == null or not nav.is_parsed():
		return null
	var c: Variant = ModApi.vec(ModApi._arg(args, 0))
	if c == null:
		var any =  nav.random_point()
		return any if any != Vector3.ZERO or nav.tiles_live() > 0 else null
	var rad =  clampf(ModApi._num(ModApi._arg(args, 1), 10.0), 0.5, 500.0)
	var reach =  bool((ModApi._arg(args, 2, {}) as Dictionary).get("reachable", true)) if ModApi._arg(args, 2, {}) is Dictionary else true
	var start =  nav.closest(c)
	for i in RANDOM_TRIES:
		var a =  randf() * TAU
		var r =  rad * sqrt(randf())
		var q =  nav.closest((c as Vector3) + Vector3(cos(a) * r, 0.0, sin(a) * r))
		if Vector2(q.x - (c as Vector3).x, q.z - (c as Vector3).z).length() > rad:
			continue
		if reach and not nav.reaches(nav.path(start, q), q):
			continue
		return q
	return null


static func _block(lua: ModLua, nav: NavWorld, what: Variant, on: Variant) -> Variant:
	var usage =  "rdb.nav_block(body | {pos, size = {x, y, z}, yaw}) -> id"
	if nav == null:
		return null
	if _owner.size() >= BLOCK_MAX + LINK_MAX:
		return lua.bad(Lang.t("导航障碍和连接数量超过上限"))
	var hull =  PackedVector3Array()
	var elev =  0.0
	var height =  0.0
	var n =  ModApi.node(what)
	if n is Node3D:
		var box: AABB = ModApiPhys.world_aabb(n)
		hull = PackedVector3Array([Vector3(box.position.x, 0, box.position.z), Vector3(box.end.x, 0, box.position.z), 
			Vector3(box.end.x, 0, box.end.z), Vector3(box.position.x, 0, box.end.z)])
		elev = box.position.y
		height = box.size.y
	elif what is Dictionary:
		var d: Dictionary = what
		var p: Variant = ModApi.vec(d.get("pos"))
		var s: Variant = ModApi.vec(d.get("size"))
		if p == null or s == null:
			return lua.bad(usage)
		var half =  Vector3(absf((s as Vector3).x), absf((s as Vector3).y), absf((s as Vector3).z)) * 0.5
		var b =  Basis(Vector3.UP, deg_to_rad(ModApi._num(d.get("yaw"), 0.0)))
		for corner in [Vector3( - half.x, 0, - half.z), Vector3(half.x, 0, - half.z), Vector3(half.x, 0, half.z), Vector3( - half.x, 0, half.z)]:
			hull.append((p as Vector3) + b * corner)
		elev = (p as Vector3).y - half.y
		height = half.y * 2.0
	else:
		return lua.bad(usage)
	if height <= 0.01 or on is bool and not bool(on):
		return lua.bad(usage)
	_seq += 1
	var id =  1000000 + _seq
	nav.add_block(id, hull, elev, height)
	_owner[id] = lua.pack.id
	return id


static func _link(lua: ModLua, nav: NavWorld, args: Array) -> Variant:
	var a: Variant = ModApi.vec(ModApi._arg(args, 0))
	var b: Variant = ModApi.vec(ModApi._arg(args, 1))
	var o: Dictionary = ModApi._arg(args, 2, {}) if ModApi._arg(args, 2, {}) is Dictionary else {}
	if a == null or b == null:
		return lua.bad("rdb.nav_link(from, to, {both = true, cost = 1, kind = \"walk\" | \"jump\" | \"teleport\" | \"script\"}) -> id")
	var kind =  str(o.get("kind", "walk"))
	if not kind in LINK_KINDS:
		return lua.bad("kind = " + " | ".join(LINK_KINDS))
	if nav == null:
		return null
	if _owner.size() >= BLOCK_MAX + LINK_MAX:
		return lua.bad(Lang.t("导航障碍和连接数量超过上限"))
	_seq += 1
	var id =  2000000 + _seq
	nav.add_link(id, nav.closest(a), nav.closest(b), bool(o.get("both", true)), clampf(ModApi._num(o.get("cost"), 1.0), 0.0, 1000.0), kind)
	_owner[id] = lua.pack.id
	return id
