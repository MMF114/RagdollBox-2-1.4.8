class_name NavWorld
extends Node3D

const META =  "nav_world"
const TILE =  16.0
const BORDER_CELLS =  16.0
const CELL =  0.1
const CELL_H =  0.05
const WATER_CELL =  0.5
const WATER_HEAD =  0.05
const RADIUS =  0.4
const HEIGHT =  1.85
const CLIMB =  0.25
const SLOPE =  45.0
const EDGE_ERROR =  0.3
const INVOKER_RADIUS =  40.0
const MAX_BAKES =  2
const SCAN_EVERY =  0.25
const FIND_EVERY =  1.0
const STILL_TIME =  0.5
const STILL_SPEED =  0.05
const MOVER_SPEED =  0.3
const MOVER_MIN_RADIUS =  0.15
const MOVE_THRESHOLD =  0.1
const TURN_THRESHOLD =  0.15
const KICK_SIZE =  0.25
const WALL_CELL =  2.0
const WALL_HEIGHT =  1.2
const MAX_WALLS =  8
const SNAP =  0.01
const REACH =  0.5
const NEIGHBOUR_HEIGHT =  1.6
const BODY_RADIUS =  0.5
const PUBLISH_TIMES =  2
const PROBE =  1.0
const PREBAKE_AREA =  300.0 * 300.0
const DROP_MIN =  0.4
const DROP_MAX =  3.5
const DROP_STEP =  1.2
const DROP_OUT =  0.85
const DROP_LAND =  1.15
const DROP_FLAT =  0.3
const DROP_WALL =  0.5
const DROP_COST =  4.0
const DROP_COST_M =  2.0
const DROP_MATCH =  0.45
const FLIP_TOUCH =  0.03
const FLIP_BELOW =  0.02
const FLIP_NEED =  2
const FLIP_AREA =  0.1
const FLIP_BUDGET_US =  1500
const LAND_BUDGET_US =  2000
const WARM_FRAMES =  4
const SRC_LIVE =  0
const SRC_CLEAN =  1
const SRC_EARLY =  2
const SRC_CACHE =  3
const SRC_FILL =  4

enum Kind{BODY, DOLL}

var map: RID
var rev =  0
var agents: Array[Npc] = []
var players: Array[Player] = []
var movers: Array = []
var parse_ms =  0.0
var geom_ms =  0.0
var source_ms =  0.0
var source_builds =  0
var baked_ms =  0.0
var tile_sig =  {}
var frame_us =  {}
static var profile =  false
static var path_us =  0
static var path_n =  0
var bakes_done =  0
var flipped =  0
var _flip_k =  -1
var _flip_any: PhysicsRayQueryParameters3D
var _flip_front: PhysicsRayQueryParameters3D

var _static_vertices =  PackedFloat32Array()
var _static_indices =  PackedInt32Array()
var _bounds =  AABB()
var _parsed =  false
var _source_dirty =  true
var _obst: Array = []
var _bins =  {}
var _cands =  PackedInt32Array()
var _prep_task =  -1
var _prep =  {}
var _jobs: Array[int] = []
var prep_ms =  0.0
var _landed: Array = []
var _added: Array[Node] = []
var _walked =  false
var _flip_tiles: Array = []
var _water_holes: Array = []
var _water_scanned =  false
var _regions =  {}
var _live =  {}
var _tile_rev =  {}
var _walls =  {}
var _links =  {}
var _queue =  {}
var _baking =  {}
var _again =  {}
var _pending =  {}
var _seen_iter =  -1
var _entries =  {}
var _scan_t =  0.0
var _find_t =  0.0
var _shape_boxes =  {}
var _prebaked =  false
var core: Object = Native.make(&"NavCore")
var mod_blocks =  {}
var mod_links =  {}
var _fast =  false
var _route =  false
var _reach =  false
static var drops =  OS.get_environment("RDB2_NAV_DROPS") != "0"
var wanted =  false
var cache_key =  ""
var cache_file =  ""
var cache_hits =  0
var fill_done =  false
var filled =  0
var _begun =  false
var _wait_frames =  0
var _cache =  {}
var _meshes =  {}
var _cache_task =  -1
var _cache_out =  {}
var _cache_dirty =  false
var _flips =  PackedInt32Array()
var _flip_list =  PackedInt32Array()
var _static_obst: Array = []
var _cooking =  0
var _fill_list: Array = []
var _fill_i =  0
var _fill_live =  0
var _early =  {}
var _save_task =  -1
var _save_t =  NavCache.SAVE_EVERY


static func of(node: Node) -> NavWorld:
	var tree =  node.get_tree()
	var scene: Node = tree.current_scene if tree.current_scene != null else tree.root
	var nw =  _held(scene)
	if nw == null:
		nw = NavWorld.new()
		nw.name = "NavWorld"
		scene.set_meta(META, nw)
		scene.add_child.call_deferred(nw)
	if not nw.wanted:
		nw.wanted = true
		nw._find_t = 0.0
	return nw


static func warm(scene: Node) -> void :
	if NavCache.get_mode() == NavCache.Mode.OFF or _held(scene) != null:
		return
	var nw =  NavWorld.new()
	nw.name = "NavWorld"
	nw._wait_frames = WARM_FRAMES
	scene.set_meta(META, nw)
	scene.add_child.call_deferred(nw)


static func _held(scene: Node) -> NavWorld:
	if scene.has_meta(META):
		var found = scene.get_meta(META)
		if is_instance_valid(found):
			return found as NavWorld
	return null


static func new_mesh() -> NavigationMesh:
	var nm =  NavigationMesh.new()
	nm.cell_size = CELL
	nm.cell_height = CELL_H
	nm.agent_radius = RADIUS
	nm.agent_height = HEIGHT
	nm.agent_max_climb = CLIMB
	nm.agent_max_slope = SLOPE
	nm.edge_max_error = EDGE_ERROR
	nm.border_size = nm.cell_size * BORDER_CELLS
	return nm


func _ready() -> void :
	if core != null:
		core.setup(self, Player.FOOT_DROP, NpcMover.SHARE, NpcMover.PERSON_RADIUS, NEIGHBOUR_HEIGHT, NpcBrain.Mode.SURRENDER)
	map = get_world_3d().navigation_map
	get_tree().node_added.connect(_on_node_added)
	NavigationServer3D.map_set_cell_size(map, CELL)
	NavigationServer3D.map_set_cell_height(map, CELL_H)
	NavigationServer3D.map_set_use_edge_connections(map, false)
	if core != null and Native.nav_fast and core.has_method("fast_setup"):
		core.fast_setup(map)
		_fast = core.fast_on()
		_route = _fast and core.has_method(&"path")
		_reach = _route and core.has_method(&"may_reach")
	set_process(_wait_frames > 0)
	if _wait_frames <= 0:
		_begin.call_deferred()


func _process(_dt: float) -> void :
	_wait_frames -= 1
	if _begun or wanted or _wait_frames <= 0:
		set_process(false)
		_begin()


func _begin() -> void :
	if _begun:
		return
	_begun = true
	_parse()


func _exit_tree() -> void :
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	_added.clear()
	if _prep_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_prep_task)
		_prep_task = -1
	if _cache_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_cache_task)
		_cache_task = -1
	for j in _jobs:
		WorkerThreadPool.wait_for_task_completion(j)
	_jobs.clear()
	if _save_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_save_task)
		_save_task = -1
	if _savable():
		NavCache.write(NavCache.path_for(cache_key), _snapshot())
		_cache_dirty = false
	if _fast:
		_fast = false
		core.fast_reset()
	for t in _regions:
		NavigationServer3D.free_rid(_regions[t])
	_regions.clear()
	for t in _links:
		for l in _links[t]:
			NavigationServer3D.free_rid(l[0])
	_links.clear()
	for id in mod_links:
		NavigationServer3D.free_rid(mod_links[id].rid)
	mod_links.clear()
	_live.clear()
	var scene =  get_parent()
	if scene != null and scene.has_meta(META) and scene.get_meta(META) == self:
		scene.remove_meta(META)


func _parse() -> void :
	var t0 =  Time.get_ticks_usec()
	var settings =  NavigationMesh.new()
	settings.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	settings.geometry_collision_mask = 1
	settings.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	var src =  NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(settings, src, get_parent())
	geom_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	_static_vertices = src.get_vertices()
	_static_indices = src.get_indices()
	_bounds = src.get_bounds()
	if MapOutskirts.active():
		var r =  MapOutskirts.rect.grow(1.0)
		var lo =  Vector2(maxf(_bounds.position.x, r.position.x), maxf(_bounds.position.z, r.position.y))
		var hi =  Vector2(minf(_bounds.end.x, r.end.x), minf(_bounds.end.z, r.end.y))
		_bounds = AABB(Vector3(lo.x, _bounds.position.y, lo.y), Vector3(maxf(hi.x - lo.x, 0.0), _bounds.size.y, maxf(hi.y - lo.y, 0.0)))
	flipped = 0
	_flip_k = 0
	_flip_any = PhysicsRayQueryParameters3D.new()
	_flip_any.collision_mask = 1
	_flip_any.hit_back_faces = true
	_flip_front = PhysicsRayQueryParameters3D.new()
	_flip_front.collision_mask = 1
	_flip_front.hit_back_faces = false
	parse_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	_flip_k = -1
	_prep = {}
	_prep_task = WorkerThreadPool.add_task(_prep_job.bind(_static_vertices, _static_indices, _prep, 
		NavCache.get_mode() != NavCache.Mode.OFF), false, "NavWorld prep")


static func _prep_job(v: PackedFloat32Array, idx: PackedInt32Array, out: Dictionary, digest: bool) -> void :
	var t0 =  Time.get_ticks_usec()
	var floor_y =  cos(deg_to_rad(SLOPE))
	var pad =  CELL * BORDER_CELLS + CELL
	var lists =  {}
	var cands =  PackedInt32Array()
	var n =  idx.size() - 2
	var k =  0
	while k < n:
		var a =  Vector3(v[idx[k] * 3], v[idx[k] * 3 + 1], v[idx[k] * 3 + 2])
		var b =  Vector3(v[idx[k + 1] * 3], v[idx[k + 1] * 3 + 1], v[idx[k + 1] * 3 + 2])
		var c =  Vector3(v[idx[k + 2] * 3], v[idx[k + 2] * 3 + 1], v[idx[k + 2] * 3 + 2])
		var nrm =  (b - a).cross(c - a)
		if nrm.length() * 0.5 >= FLIP_AREA and nrm.normalized().y <= - floor_y:
			cands.append(k)
		var tx0 =  floori((minf(a.x, minf(b.x, c.x)) - pad) / TILE)
		var tx1 =  floori((maxf(a.x, maxf(b.x, c.x)) + pad) / TILE)
		var tz0 =  floori((minf(a.z, minf(b.z, c.z)) - pad) / TILE)
		var tz1 =  floori((maxf(a.z, maxf(b.z, c.z)) + pad) / TILE)
		for tx in range(tx0, tx1 + 1):
			for tz in range(tz0, tz1 + 1):
				var key =  Vector2i(tx, tz)
				if not lists.has(key):
					lists[key] = []
				(lists[key] as Array).append(k)
		k += 3
	var bins =  {}
	for key in lists:
		bins[key] = PackedInt32Array(lists[key])
	out.bins = bins
	out.cands = cands
	if digest:
		out.geo = NavCache.geo_digest(v, idx)
	out.ms = float(Time.get_ticks_usec() - t0) / 1000.0


func _prep_done() -> bool:
	if _cache_task >= 0:
		if not WorkerThreadPool.is_task_completed(_cache_task):
			return false
		WorkerThreadPool.wait_for_task_completion(_cache_task)
		_cache_task = -1
		_go_live()
		return true
	if _prep_task < 0:
		return true
	if not WorkerThreadPool.is_task_completed(_prep_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_prep_task)
	_prep_task = -1
	_bins = _prep.get("bins", {})
	_cands = _prep.get("cands", PackedInt32Array())
	prep_ms = float(_prep.get("ms", 0.0))
	var geo: PackedByteArray = _prep.get("geo", PackedByteArray())
	_prep = {}
	_water_scanned = true
	_water_holes = _deep_water_holes()
	_static_obst = _fixed_obst()
	if not geo.is_empty():
		var ver =  Engine.get_version_info()
		cache_key = NavCache.key_of(geo, [NavCache.VERSION, ver.major, ver.minor, ver.patch, TILE, BORDER_CELLS, CELL, 
			CELL_H, RADIUS, HEIGHT, CLIMB, SLOPE, EDGE_ERROR, SNAP, _bounds, _static_obst])
		_cache_out = {}
		_cache_task = WorkerThreadPool.add_task(NavCache.read.bind(cache_key, _cache_out), false, "NavWorld cache")
		return false
	_go_live()
	return true


func _go_live() -> void :
	_cache = _cache_out.get("tiles", {})
	cache_file = str(_cache_out.get("path", ""))
	var flips: Variant = _cache_out.get("flips", null)
	_cache_out = {}
	_flip_tiles = []
	_flip_list = PackedInt32Array()
	if flips is PackedInt32Array:
		_flips = flips
		for k in _flips:
			var s =  _static_indices[k + 1]
			_static_indices[k + 1] = _static_indices[k + 2]
			_static_indices[k + 2] = s
		flipped = _flips.size()
		_flip_k = -1
	else:
		_flip_k = 0
	_parsed = true
	_source_dirty = true
	if wanted:
		_find_bodies()
	_invoke()


func _flip_step() -> void :
	var t0 =  Time.get_ticks_usec()
	var done =  _flip_upturned(t0 + FLIP_BUDGET_US)
	parse_ms += float(Time.get_ticks_usec() - t0) / 1000.0
	if not done:
		return
	_flip_k = -1
	_flips = _flip_list
	if not _flip_tiles.is_empty():
		_dirty(_flip_tiles)
	for t in _early:
		if not _flip_tiles.has(t):
			_cache_put(t, _early[t])
	_early = {}
	_flip_tiles = []


func _flip_upturned(until_us: int) -> bool:
	if not is_inside_tree():
		return true
	var v =  _static_vertices
	var space =  get_world_3d().direct_space_state
	var idx =  _static_indices
	while _flip_k < _cands.size():
		if Time.get_ticks_usec() >= until_us:
			return false
		var k =  _cands[_flip_k]
		_flip_k += 1
		var a =  Vector3(v[idx[k] * 3], v[idx[k] * 3 + 1], v[idx[k] * 3 + 2])
		var b =  Vector3(v[idx[k + 1] * 3], v[idx[k + 1] * 3 + 1], v[idx[k + 1] * 3 + 2])
		var c =  Vector3(v[idx[k + 2] * 3], v[idx[k + 2] * 3 + 1], v[idx[k + 2] * 3 + 2])
		var mid =  (a + b + c) / 3.0
		var passed =  0
		var left =  4
		for p in [mid, (a + mid) * 0.5, (b + mid) * 0.5, (c + mid) * 0.5]:
			if passed + left < FLIP_NEED:
				break
			left -= 1
			var at: Vector3 = p
			_flip_any.from = at + Vector3.UP * HEIGHT
			_flip_any.to = at + Vector3.DOWN * 0.1
			var hit =  space.intersect_ray(_flip_any)
			if hit.is_empty() or absf((hit.position as Vector3).y - at.y) > FLIP_TOUCH:
				continue
			_flip_front.from = _flip_any.from
			_flip_front.to = _flip_any.to
			var top =  space.intersect_ray(_flip_front)
			if top.is_empty() or (top.position as Vector3).y < at.y - FLIP_BELOW:
				passed += 1
		if passed >= FLIP_NEED:
			var t =  _static_indices[k + 1]
			_static_indices[k + 1] = _static_indices[k + 2]
			_static_indices[k + 2] = t
			flipped += 1
			_flip_list.append(k)
			var lo =  Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
			var hi =  Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
			_flip_tiles.append_array(_tiles_over(AABB(Vector3(lo.x, 0.0, lo.y), Vector3(hi.x - lo.x, 0.0, hi.y - lo.y))))
	return true


func is_parsed() -> bool:
	return _parsed


func add_agent(npc: Npc) -> void :
	if not agents.has(npc):
		agents.append(npc)
		if _parsed:
			_invoke()


func remove_agent(npc: Npc) -> void :
	agents.erase(npc)


func _physics_process(dt: float) -> void :
	var t0 =  Time.get_ticks_usec() if profile else 0
	if profile:
		frame_us = {}
	_reap()
	if not _begun:
		return
	if not _parsed and not _prep_done():
		return
	if _flip_k >= 0:
		_flip_step()
	var t1 =  Time.get_ticks_usec() if profile else 0
	_land()
	var t2 =  Time.get_ticks_usec() if profile else 0
	if _fast:
		core.fast_watch()
	var t3 =  Time.get_ticks_usec() if profile else 0
	_publish()
	if wanted:
		_scan_t -= dt
		if _scan_t <= 0.0:
			_scan_t = SCAN_EVERY
			_scan(SCAN_EVERY)
	var t4 =  Time.get_ticks_usec() if profile else 0
	if wanted:
		_find_t -= dt
		if _find_t <= 0.0:
			_find_t = FIND_EVERY
			_find_bodies()
			_invoke()
	var t5 =  Time.get_ticks_usec() if profile else 0
	_dispatch()
	_keep(dt)
	if profile:
		frame_us.merge({"flip": t1 - t0, "land": t2 - t1, "watch": t3 - t2, "scan": t4 - t3, "find": t5 - t4, 
			"dispatch": Time.get_ticks_usec() - t5}, true)


func tile_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.z / TILE))


func ready_at(p: Vector3) -> bool:
	return _live.has(tile_of(p))


func busy() -> bool:
	return not _queue.is_empty() or not _baking.is_empty()


func tiles_live() -> int:
	return _live.size()


func closest(p: Vector3) -> Vector3:
	if _fast:
		return core.closest(p)
	return NavigationServer3D.map_get_closest_point(map, p)


func below(p: Vector3) -> Vector3:
	if _fast:
		return core.below(p)
	return NavigationServer3D.map_get_closest_point_to_segment(map, p + Vector3.UP * PROBE, p + Vector3.DOWN * PROBE)


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if profile:
		var t0 =  Time.get_ticks_usec()
		var r: PackedVector3Array = core.path(from, to) if _route else NavigationServer3D.map_get_path(map, from, to, true)
		path_us += Time.get_ticks_usec() - t0
		path_n += 1
		return r
	if _route:
		return core.path(from, to)
	return NavigationServer3D.map_get_path(map, from, to, true)


func may_reach(from: Vector3, to: Vector3) -> bool:
	if _reach:
		return core.may_reach(from, to, REACH)
	return true


func random_point() -> Vector3:
	return NavigationServer3D.map_get_random_point(map, 1, true)


func reaches(route: PackedVector3Array, goal: Vector3) -> bool:
	return route.size() >= 2 and route[route.size() - 1].distance_to(goal) <= REACH


func tile_rev_of(t: Vector2i) -> int:
	return int(_tile_rev.get(t, 0))


func path_dirty(route: PackedVector3Array, from_idx: int, since: int) -> bool:
	if rev == since:
		return false
	var step =  TILE * 0.5
	for i in range(maxi(from_idx - 1, 0), route.size()):
		if tile_rev_of(tile_of(route[i])) > since:
			return true
		if i + 1 < route.size():
			var a =  route[i]
			var b =  route[i + 1]
			var n =  int(ceilf(a.distance_to(b) / step))
			for k in range(1, n):
				if tile_rev_of(tile_of(a.lerp(b, float(k) / float(n)))) > since:
					return true
	return false


func _invoke() -> void :
	if _bounds.size == Vector3.ZERO:
		return
	if wanted and DollLod.on() and not _prebaked and _bounds.size.x * _bounds.size.z <= PREBAKE_AREA:
		_prebaked = true
		var b =  CELL * BORDER_CELLS
		for tx in range(floori((_bounds.position.x - b) / TILE), floori((_bounds.end.x + b) / TILE) + 1):
			for tz in range(floori((_bounds.position.z - b) / TILE), floori((_bounds.end.z + b) / TILE) + 1):
				var t =  Vector2i(tx, tz)
				if _tile_in_bounds(t) and not _regions.has(t) and not _baking.has(t):
					_queue[t] = true
	var span =  int(ceilf(INVOKER_RADIUS / TILE))
	for npc in agents:
		if not is_instance_valid(npc):
			continue
		var c =  tile_of(npc.global_position)
		for dx in range( - span, span + 1):
			for dz in range( - span, span + 1):
				var t =  c + Vector2i(dx, dz)
				if _regions.has(t) or _baking.has(t) or _queue.has(t) or not _tile_in_bounds(t):
					continue
				var centre =  Vector2((t.x + 0.5) * TILE, (t.y + 0.5) * TILE)
				if centre.distance_to(Vector2(npc.global_position.x, npc.global_position.z)) > INVOKER_RADIUS + TILE * 0.71:
					continue
				_queue[t] = true


func _tile_in_bounds(t: Vector2i) -> bool:
	var b =  CELL * BORDER_CELLS
	var x0 =  t.x * TILE - b
	var z0 =  t.y * TILE - b
	var x1 =  x0 + TILE + b * 2.0
	var z1 =  z0 + TILE + b * 2.0
	return x1 > _bounds.position.x and x0 < _bounds.end.x and z1 > _bounds.position.z and z0 < _bounds.end.z


func _tile_box(t: Vector2i) -> AABB:
	var y0 =  _bounds.position.y - 1.0
	return AABB(Vector3(t.x * TILE, y0, t.y * TILE), Vector3(TILE, _bounds.size.y + 2.0 + HEIGHT, TILE))


func _dispatch() -> void :
	if not _cache.is_empty() and not _queue.is_empty():
		_take_cached()
	while _cooking < MAX_BAKES and not _queue.is_empty():
		var t =  _next_tile()
		_queue.erase(t)
		_bake(t)
	_fill()


func _take_cached() -> void :
	var touched =  _touched()
	var hits: Array = []
	var near =  {}
	for t in _queue:
		if _cache.has(t) and not touched.has(t):
			hits.append(t)
			near[t] = _near(t)
	if hits.is_empty():
		return
	hits.sort_custom( func(a, b): return float(near[a]) < float(near[b]))
	for t in hits:
		_queue.erase(t)
		var rec: Array = _cache[t]
		var nm: NavigationMesh = _meshes.get(t)
		if nm == null:
			nm = NavCache.mesh(rec[0], rec[1])
			_meshes[t] = nm
		_baking[t] = nm
		_landed.append([t, nm, rec[2], rec[3], int(rec[4]), SRC_CACHE])
		cache_hits += 1


func _near(t: Vector2i) -> float:
	var centre =  Vector2((t.x + 0.5) * TILE, (t.y + 0.5) * TILE)
	var best =  INF
	for npc in agents:
		if is_instance_valid(npc):
			best = minf(best, centre.distance_squared_to(Vector2(npc.global_position.x, npc.global_position.z)))
	return best


func _touched() -> Dictionary:
	var out =  {}
	for id in _entries:
		var e: Dictionary = _entries[id]
		if e.carved:
			for t in e.tiles:
				out[t] = true
	for id in mod_blocks:
		var b: Dictionary = mod_blocks[id]
		for t in b.tiles:
			out[t] = true
	return out


func _cache_live() -> bool:
	return cache_key != "" and NavCache.writes()


func _cache_put(t: Vector2i, rec: Array, keep: bool = true) -> void :
	if not _cache_live():
		return
	var nm: NavigationMesh = rec[0]
	_cache[t] = [nm.get_vertices(), nm.get("polygons"), rec[1], rec[2], rec[3]]
	if keep:
		_meshes[t] = nm
	_cache_dirty = true


func _fill() -> void :
	if fill_done or not _cache_live() or not _parsed or _flip_k >= 0:
		return
	var build =  NavCache.get_mode() == NavCache.Mode.BUILD or NavCache.fast_fill
	if not build and ( not _queue.is_empty() or _cooking > 0):
		return
	if _fill_list.is_empty():
		_fill_list = _fill_order()
		if _fill_list.size() > NavCache.FILL_MAX and not build:
			fill_done = true
			return
	var most =  maxi(OS.get_processor_count() - 1, 1) if build else NavCache.FILL_JOBS
	while _fill_live < most:
		while _fill_i < _fill_list.size() and _cache.has(_fill_list[_fill_i]):
			_fill_i += 1
		if _fill_i >= _fill_list.size():
			if _fill_live == 0:
				fill_done = true
			return
		var t: Vector2i = _fill_list[_fill_i]
		_fill_i += 1
		_fill_live += 1
		_start_job(t, _static_obst, SRC_FILL)


func _fill_order() -> Array:
	var from =  Vector2(_bounds.get_center().x, _bounds.get_center().z)
	var cam =  get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		from = Vector2(cam.global_position.x, cam.global_position.z)
	var out: Array = []
	var b =  CELL * BORDER_CELLS
	for tx in range(floori((_bounds.position.x - b) / TILE), floori((_bounds.end.x + b) / TILE) + 1):
		for tz in range(floori((_bounds.position.z - b) / TILE), floori((_bounds.end.z + b) / TILE) + 1):
			var t =  Vector2i(tx, tz)
			if _tile_in_bounds(t):
				out.append(t)
	out.sort_custom( func(p: Vector2i, q: Vector2i) -> bool:
		return Vector2((p.x + 0.5) * TILE, (p.y + 0.5) * TILE).distance_squared_to(from)\
		< Vector2((q.x + 0.5) * TILE, (q.y + 0.5) * TILE).distance_squared_to(from))
	return out


func _savable() -> bool:
	return _cache_dirty and _cache_live() and _flip_k < 0 and _parsed


func _keep(dt: float) -> void :
	if _save_task >= 0:
		if not WorkerThreadPool.is_task_completed(_save_task):
			return
		WorkerThreadPool.wait_for_task_completion(_save_task)
		_save_task = -1
	_save_t -= dt
	if _savable() and (fill_done or _save_t <= 0.0):
		_save_t = NavCache.SAVE_EVERY
		_cache_dirty = false
		_save_task = WorkerThreadPool.add_task(NavCache.write.bind(NavCache.path_for(cache_key), _snapshot()), false, 
			"NavWorld save")


func cache_settled() -> bool:
	return fill_done and not _cache_dirty and _save_task < 0


func _snapshot() -> Dictionary:
	return {"v": NavCache.VERSION, "key": cache_key, "flips": _flips, "tiles": _cache.duplicate()}


func _next_tile() -> Vector2i:
	var best: Vector2i = _queue.keys()[0]
	var best_d =  INF
	for t in _queue:
		var centre =  Vector3((t.x + 0.5) * TILE, 0.0, (t.y + 0.5) * TILE)
		for npc in agents:
			if not is_instance_valid(npc):
				continue
			var p =  npc.global_position
			var d =  Vector2(centre.x - p.x, centre.z - p.z).length_squared()
			if d < best_d:
				best_d = d
				best = t
	return best


func _bake(t: Vector2i) -> void :
	if _source_dirty:
		_rebuild_source()
	var src =  SRC_LIVE
	if _cache_live() and not _touched().has(t):
		src = SRC_EARLY if _flip_k >= 0 else SRC_CLEAN
	_cooking += 1
	_baking[t] = _start_job(t, _obst, src)


func _start_job(t: Vector2i, obst: Array, src: int) -> NavigationMesh:
	var nm =  new_mesh()
	nm.filter_baking_aabb = _tile_box(t).grow(nm.border_size)
	var tris: PackedInt32Array = _bins.get(t, PackedInt32Array())
	_jobs.append(WorkerThreadPool.add_task(_bake_job.bind(get_instance_id(), t, nm, tris, _static_vertices, 
		_static_indices, obst, src), false, "NavWorld tile"))
	return nm


static func _bake_job(owner_id: int, t: Vector2i, nm: NavigationMesh, tris: PackedInt32Array, 
		v: PackedFloat32Array, idx: PackedInt32Array, obst: Array, kind: int) -> void :
	var src =  NavigationMeshSourceGeometryData3D.new()
	if not tris.is_empty():
		var verts =  PackedFloat32Array()
		verts.resize(tris.size() * 9)
		var ind =  PackedInt32Array()
		ind.resize(tris.size() * 3)
		var o =  0
		for i in tris.size():
			var k =  tris[i]
			for j in 3:
				var vi =  idx[k + j] * 3
				verts[o * 3] = v[vi]
				verts[o * 3 + 1] = v[vi + 1]
				verts[o * 3 + 2] = v[vi + 2]
				ind[o] = o
				o += 1
		src.append_arrays(verts, ind)
		for q in obst:
			src.add_projected_obstruction(q[0], q[1], q[2], false)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var verts_out =  nm.get_vertices()
	for i in verts_out.size():
		verts_out[i] = verts_out[i].snappedf(SNAP)
	nm.set_vertices(verts_out)
	var walls =  _walls_of(t, nm)
	_baked_main.call_deferred(owner_id, [t, nm, walls[0], walls[1], hash([verts_out, nm.get_polygon_count()]), kind])


static func _baked_main(owner_id: int, done: Array) -> void :
	var nw =  instance_from_id(owner_id) as NavWorld
	if nw != null:
		nw._landed.append(done)


func _land() -> void :
	if _landed.is_empty():
		return
	var until =  Time.get_ticks_usec() + LAND_BUDGET_US
	while not _landed.is_empty():
		var d: Array = _landed.pop_front()
		_on_baked(d[0], d[1], d[2], d[3], int(d[4]), int(d[5]))
		if Time.get_ticks_usec() >= until:
			break


func _reap() -> void :
	var i =  _jobs.size() - 1
	while i >= 0:
		if WorkerThreadPool.is_task_completed(_jobs[i]):
			WorkerThreadPool.wait_for_task_completion(_jobs[i])
			_jobs.remove_at(i)
		i -= 1


func _on_baked(t: Vector2i, nm: NavigationMesh, cells: Dictionary, rims: Array, sig: int, src: int) -> void :
	var t0 =  Time.get_ticks_usec()
	_on_baked_now(t, nm, cells, rims, sig, src)
	baked_ms = maxf(baked_ms, float(Time.get_ticks_usec() - t0) / 1000.0)


func _on_baked_now(t: Vector2i, nm: NavigationMesh, cells: Dictionary, rims: Array, sig: int, src: int) -> void :
	if src == SRC_FILL:
		_fill_live -= 1
		filled += 1
		_cache_put(t, [nm, cells, rims, sig], false)
		return
	if src != SRC_CACHE:
		_cooking -= 1
	if _baking.get(t) == nm:
		_baking.erase(t)
	if not is_inside_tree():
		return
	if src != SRC_CACHE:
		bakes_done += 1
	if src == SRC_CLEAN:
		_cache_put(t, [nm, cells, rims, sig])
	elif src == SRC_EARLY:
		_early[t] = [nm, cells, rims, sig]
	tile_sig[t] = sig
	nm.filter_baking_aabb = AABB()
	var rid: RID = _regions.get(t, RID())
	if not rid.is_valid():
		rid = NavigationServer3D.region_create()
		NavigationServer3D.region_set_map(rid, map)
		NavigationServer3D.region_set_use_edge_connections(rid, false)
		NavigationServer3D.region_set_enabled(rid, true)
		_regions[t] = rid
	NavigationServer3D.region_set_navigation_mesh(rid, nm)
	if _fast:
		core.tile_mesh(t, rid, nm)
	_walls[t] = cells
	if core != null:
		core.set_tile(t, cells)
	_drop_links(t, rims)
	_pending[t] = PUBLISH_TIMES
	if _again.has(t):
		_again.erase(t)
		_queue[t] = true


func _publish() -> void :
	var id =  NavigationServer3D.map_get_iteration_id(map)
	if id == _seen_iter:
		return
	_seen_iter = id
	if _pending.is_empty():
		return
	rev += 1
	for t in _pending.keys():
		_tile_rev[t] = rev
		_live[t] = true
		_pending[t] -= 1
		if int(_pending[t]) <= 0:
			_pending.erase(t)


func _rebuild_source() -> void :
	var t0 =  Time.get_ticks_usec()
	_rebuild_source_now()
	source_builds += 1
	source_ms = maxf(source_ms, float(Time.get_ticks_usec() - t0) / 1000.0)


func _rebuild_source_now() -> void :
	_source_dirty = false
	if not _water_scanned:
		_water_scanned = true
		_water_holes = _deep_water_holes()
		_static_obst = _fixed_obst()
	var obst: Array = _static_obst.duplicate()
	for id in _entries:
		var e: Dictionary = _entries[id]
		if e.carved:
			obst.append([e.hull, e.elev, e.height])
	for id in mod_blocks:
		var b: Dictionary = mod_blocks[id]
		obst.append([b.hull, b.elev, b.height])
	_obst = obst


func _fixed_obst() -> Array:
	var obst: Array = []
	for h in _water_holes:
		obst.append([h[0], h[1], h[2]])
	if MapOutskirts.active():
		var r =  MapOutskirts.rect
		var far =  MapOutskirts.REACH + 100.0
		for q in [Rect2(r.position.x - far, r.position.y - far, far, r.size.y + far * 2.0), 
				Rect2(r.end.x, r.position.y - far, far, r.size.y + far * 2.0), 
				Rect2(r.position.x, r.position.y - far, r.size.x, far), 
				Rect2(r.position.x, r.end.y, r.size.x, far)]:
			obst.append([PackedVector3Array([Vector3(q.position.x, 0.0, q.position.y), 
				Vector3(q.end.x, 0.0, q.position.y), Vector3(q.end.x, 0.0, q.end.y), 
				Vector3(q.position.x, 0.0, q.end.y)]), _bounds.position.y - 50.0, _bounds.size.y + 100.0])
	return obst


func _deep_water_holes() -> Array:
	var out: Array = []
	var space =  get_world_3d().direct_space_state
	for w: WaterBody in Waters.bodies:
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var b =  w.box()
		var top =  w.surface_y()
		var low =  top - w.depth - 0.5
		var nx =  ceili(b.size.x / WATER_CELL)
		var nz =  ceili(b.size.z / WATER_CELL)
		for j in nz:
			var run =  -1
			for i in nx + 1:
				var deep =  false
				if i < nx:
					var c =  Vector3(b.position.x + (i + 0.5) * WATER_CELL, top, b.position.z + (j + 0.5) * WATER_CELL)
					deep = w.covers(c) and Waters.column_at(space, c) >= PlayerSwim.ENTER
				if deep and run < 0:
					run = i
				elif not deep and run >= 0:
					var x0 =  b.position.x + run * WATER_CELL
					var x1 =  b.position.x + i * WATER_CELL
					var z0 =  b.position.z + j * WATER_CELL
					var z1 =  z0 + WATER_CELL
					out.append([PackedVector3Array([Vector3(x0, low, z0), Vector3(x1, low, z0), Vector3(x1, low, z1), Vector3(x0, low, z1)]), 
						low, top + WATER_HEAD - low])
					run = -1
	return out


func _dirty(tiles: Array) -> void :
	_source_dirty = true
	for t in tiles:
		if _baking.has(t):
			_again[t] = true
		elif _regions.has(t):
			_queue[t] = true


func _tiles_over(box: AABB) -> Array:
	var out =  []
	var g =  box.grow(RADIUS + CELL * BORDER_CELLS)
	for x in range(floori(g.position.x / TILE), floori(g.end.x / TILE) + 1):
		for z in range(floori(g.position.z / TILE), floori(g.end.z / TILE) + 1):
			out.append(Vector2i(x, z))
	return out


static func _walls_of(t: Vector2i, nm: NavigationMesh) -> Array:
	var verts =  nm.get_vertices()
	var edges =  {}
	for i in nm.get_polygon_count():
		var poly =  nm.get_polygon(i)
		var n =  poly.size()
		for k in n:
			var a =  poly[k]
			var b =  poly[(k + 1) % n]
			var key =  Vector2i(mini(a, b), maxi(a, b))
			if edges.has(key):
				edges[key] = -1
			else:
				edges[key] = i
	var x0 =  t.x * TILE
	var z0 =  t.y * TILE
	var x1 =  x0 + TILE
	var z1 =  z0 + TILE
	var eps =  CELL * 0.5
	var cells =  {}
	var rims: Array = []
	for key in edges:
		var owner_poly: int = edges[key]
		if owner_poly < 0:
			continue
		var pa =  verts[key.x]
		var pb =  verts[key.y]
		if _on_line(pa.x, pb.x, x0, eps) or _on_line(pa.x, pb.x, x1, eps)\
		or _on_line(pa.z, pb.z, z0, eps) or _on_line(pa.z, pb.z, z1, eps):
			continue
		var poly =  nm.get_polygon(owner_poly)
		var c =  Vector3.ZERO
		for idx in poly:
			c += verts[idx]
		c /= float(poly.size())
		if tri_area(c, pa, pb) < 0.0:
			var sw =  pa
			pa = pb
			pb = sw
		rims.append([pa, pb, c])
		var cx0 =  floori(minf(pa.x, pb.x) / WALL_CELL)
		var cx1 =  floori(maxf(pa.x, pb.x) / WALL_CELL)
		var cz0 =  floori(minf(pa.z, pb.z) / WALL_CELL)
		var cz1 =  floori(maxf(pa.z, pb.z) / WALL_CELL)
		for cx in range(cx0, cx1 + 1):
			for cz in range(cz0, cz1 + 1):
				var cell =  Vector2i(cx, cz)
				var arr: PackedVector3Array = cells.get(cell, PackedVector3Array())
				arr.append(pa)
				arr.append(pb)
				cells[cell] = arr
	return [cells, rims]


func _drop_links(t: Vector2i, rims: Array) -> void :
	for l in _links.get(t, []):
		if _route:
			core.link_remove(l[0])
		NavigationServer3D.free_rid(l[0])
	_links.erase(t)
	if not drops:
		return
	var made: Array = []
	var space =  get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	for rim in rims:
		var pa: Vector3 = rim[0]
		var pb: Vector3 = rim[1]
		var c: Vector3 = rim[2]
		var e =  Vector2(pb.x - pa.x, pb.z - pa.z)
		var length =  e.length()
		if length < DROP_STEP * 0.5:
			continue
		var n2 =  Vector2(e.y, - e.x) / length
		var mid =  (pa + pb) * 0.5
		if n2.dot(Vector2(c.x - mid.x, c.z - mid.z)) > 0.0:
			n2 = - n2
		var n =  Vector3(n2.x, 0.0, n2.y)
		var count =  maxi(1, int(length / DROP_STEP))
		for k in count:
			var top =  pa.lerp(pb, (float(k) + 0.5) / float(count))
			var link =  _drop_from(space, q, top, n)
			if link.is_empty():
				continue
			var rid =  NavigationServer3D.link_create()
			NavigationServer3D.link_set_map(rid, map)
			NavigationServer3D.link_set_bidirectional(rid, false)
			NavigationServer3D.link_set_start_position(rid, link[0])
			NavigationServer3D.link_set_end_position(rid, link[1])
			NavigationServer3D.link_set_enter_cost(rid, DROP_COST + float(link[2]) * DROP_COST_M)
			NavigationServer3D.link_set_enabled(rid, true)
			if _route:
				core.link_add(rid, link[0], link[1], false, DROP_COST + float(link[2]) * DROP_COST_M, 1.0)
			made.append([rid, link[0], link[1]])
	_links[t] = made


func _drop_from(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, top: Vector3, n: Vector3) -> Array:
	q.from = top + Vector3.UP * DROP_WALL
	q.to = top + n * (RADIUS + DROP_OUT) + Vector3.UP * DROP_WALL
	if not space.intersect_ray(q).is_empty():
		return []
	var out =  top + n * DROP_OUT
	q.from = out + Vector3.UP * 0.3
	q.to = out + Vector3.DOWN * (DROP_MAX + 0.3)
	var hit =  space.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y < cos(deg_to_rad(SLOPE)):
		return []
	var drop =  top.y - (hit.position as Vector3).y
	if drop < DROP_MIN or drop > DROP_MAX:
		return []
	var land =  top + n * DROP_LAND
	q.from = land + Vector3.UP * 0.3
	q.to = land + Vector3.DOWN * (DROP_MAX + 0.6)
	var hit2 =  space.intersect_ray(q)
	if hit2.is_empty() or absf((hit2.position as Vector3).y - (hit.position as Vector3).y) > DROP_FLAT:
		return []
	return [top - n * 0.05, hit2.position as Vector3, drop]


func is_drop(a: Vector3, b: Vector3) -> bool:
	var c =  tile_of(a)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for l in _links.get(c + Vector2i(dx, dz), []):
				if (l[1] as Vector3).distance_to(a) <= DROP_MATCH and (l[2] as Vector3).distance_to(b) <= DROP_MATCH * 2.0:
					return true
	return false


func drop_count() -> int:
	var n =  0
	for t in _links:
		n += (_links[t] as Array).size()
	return n


static func _on_line(a: float, b: float, line: float, eps: float) -> bool:
	return absf(a - line) < eps and absf(b - line) < eps


static func tri_area(a: Vector3, b: Vector3, c: Vector3) -> float:
	return (c.x - a.x) * (b.z - a.z) - (b.x - a.x) * (c.z - a.z)


func walls_near(pos: Vector3, reach: float) -> Array:
	if core != null:
		return core.walls_near(pos, reach)
	var found =  []
	var seen =  {}
	var c0x =  floori((pos.x - reach) / WALL_CELL)
	var c1x =  floori((pos.x + reach) / WALL_CELL)
	var c0z =  floori((pos.z - reach) / WALL_CELL)
	var c1z =  floori((pos.z + reach) / WALL_CELL)
	var p2 =  Vector2(pos.x, pos.z)
	for cx in range(c0x, c1x + 1):
		for cz in range(c0z, c1z + 1):
			var cell =  Vector2i(cx, cz)
			var t =  Vector2i(floori(cx * WALL_CELL / TILE), floori(cz * WALL_CELL / TILE))
			var cells: Dictionary = _walls.get(t, {})
			if not cells.has(cell):
				continue
			var arr: PackedVector3Array = cells[cell]
			for i in range(0, arr.size(), 2):
				var a =  arr[i]
				var b =  arr[i + 1]
				if absf((a.y + b.y) * 0.5 - pos.y) > WALL_HEIGHT:
					continue
				var key =  Vector4(a.x, a.z, b.x, b.z)
				if seen.has(key):
					continue
				seen[key] = true
				var a2 =  Vector2(a.x, a.z)
				var b2 =  Vector2(b.x, b.z)
				var d =  p2.distance_to(Geometry2D.get_closest_point_to_segment(p2, a2, b2))
				if d <= reach:
					found.append([d, a2, b2])
	found.sort_custom( func(l, r): return l[0] < r[0])
	if found.size() > MAX_WALLS:
		found.resize(MAX_WALLS)
	return found


func add_block(id: int, hull: PackedVector3Array, elev: float, height: float) -> void :
	remove_block(id)
	var box =  AABB(Vector3(hull[0].x, elev, hull[0].z), Vector3(0.0, height, 0.0))
	for p in hull:
		box = box.expand(Vector3(p.x, elev, p.z))
	mod_blocks[id] = {"hull": hull, "elev": elev, "height": height, "tiles": _tiles_over(box)}
	_dirty(mod_blocks[id].tiles)


func remove_block(id: int) -> bool:
	if not mod_blocks.has(id):
		return false
	var tiles: Array = mod_blocks[id].tiles
	mod_blocks.erase(id)
	_dirty(tiles)
	return true


func rebake(box: AABB) -> int:
	var tiles =  _tiles_over(box)
	_dirty(tiles)
	return tiles.size()


func add_link(id: int, a: Vector3, b: Vector3, both: bool, cost: float, kind: String) -> void :
	remove_link(id)
	var rid =  NavigationServer3D.link_create()
	NavigationServer3D.link_set_map(rid, map)
	NavigationServer3D.link_set_bidirectional(rid, both)
	NavigationServer3D.link_set_start_position(rid, a)
	NavigationServer3D.link_set_end_position(rid, b)
	NavigationServer3D.link_set_enter_cost(rid, cost)
	if kind == "teleport":
		NavigationServer3D.link_set_travel_cost(rid, 0.0)
	NavigationServer3D.link_set_enabled(rid, true)
	if _route:
		core.link_add(rid, a, b, both, cost, 0.0 if kind == "teleport" else 1.0)
	mod_links[id] = {"rid": rid, "a": a, "b": b, "both": both, "cost": cost, "kind": kind}


func remove_link(id: int) -> bool:
	if not mod_links.has(id):
		return false
	if _route:
		core.link_remove(mod_links[id].rid)
	NavigationServer3D.free_rid(mod_links[id].rid)
	mod_links.erase(id)
	return true


func mod_link_at(a: Vector3, b: Vector3) -> Array:
	for id in mod_links:
		var l: Dictionary = mod_links[id]
		if (l.a as Vector3).distance_to(a) <= DROP_MATCH * 2.0 and (l.b as Vector3).distance_to(b) <= DROP_MATCH * 2.0:
			return [id, l.a, l.b, l.kind]
		if bool(l.both) and (l.b as Vector3).distance_to(a) <= DROP_MATCH * 2.0 and (l.a as Vector3).distance_to(b) <= DROP_MATCH * 2.0:
			return [id, l.b, l.a, l.kind]
	return []


func fully_baked() -> bool:
	return _prebaked and _queue.is_empty() and _baking.is_empty()


func crosses_wall(a: Vector3, b: Vector3) -> bool:
	if core != null:
		return core.crosses_wall(a, b)
	var a2 =  Vector2(a.x, a.z)
	var b2 =  Vector2(b.x, b.z)
	var y =  (a.y + b.y) * 0.5
	for cx in range(floori(minf(a.x, b.x) / WALL_CELL), floori(maxf(a.x, b.x) / WALL_CELL) + 1):
		for cz in range(floori(minf(a.z, b.z) / WALL_CELL), floori(maxf(a.z, b.z) / WALL_CELL) + 1):
			var cell =  Vector2i(cx, cz)
			var t =  Vector2i(floori(cx * WALL_CELL / TILE), floori(cz * WALL_CELL / TILE))
			var cells: Dictionary = _walls.get(t, {})
			if not cells.has(cell):
				continue
			var arr: PackedVector3Array = cells[cell]
			for i in range(0, arr.size(), 2):
				var p =  arr[i]
				var q =  arr[i + 1]
				if absf((p.y + q.y) * 0.5 - y) > WALL_HEIGHT:
					continue
				if Geometry2D.segment_intersects_segment(a2, b2, Vector2(p.x, p.z), Vector2(q.x, q.z)) != null:
					return true
	return false


func neighbours(me: Npc, pos: Vector3, reach: float, most: int) -> Array:
	if core != null:
		return core.neighbours(me, pos, reach, most)
	var found =  []
	var p2 =  Vector2(pos.x, pos.z)
	for n in agents:
		if n == me or not is_instance_valid(n) or not n.is_walking():
			continue
		var f =  n.global_position
		if absf(f.y - pos.y) > NEIGHBOUR_HEIGHT:
			continue
		var q =  Vector2(f.x, f.z)
		var r =  NpcMover.radius_of(n)
		var d =  p2.distance_to(q) - r
		if d <= reach:
			found.append([d, q, r, n.planar_velocity(), n.desired_velocity(), NpcMover.SHARE if NpcMover.yields(n) else 1.0, 
				n.get_instance_id()])
	for pl in players:
		if not is_instance_valid(pl) or pl.is_down():
			continue
		var f =  pl.global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)
		if absf(f.y - pos.y) > NEIGHBOUR_HEIGHT:
			continue
		var q =  Vector2(f.x, f.z)
		var d =  p2.distance_to(q) - NpcMover.PERSON_RADIUS
		if d <= reach:
			var v =  Vector2(pl.velocity.x, pl.velocity.z)
			found.append([d, q, NpcMover.PERSON_RADIUS, v, v, 1.0, pl.get_instance_id()])
	for m in movers:
		var f: Vector3 = m[0]
		if absf(f.y - pos.y) > NEIGHBOUR_HEIGHT * 1.5:
			continue
		var q =  Vector2(f.x, f.z)
		var d =  p2.distance_to(q) - float(m[1])
		if d <= reach:
			found.append([d, q, float(m[1]), m[2], m[2], 1.0, m[3]])
	found.sort_custom( func(l, r): return l[0] < r[0])
	if found.size() > most:
		found.resize(most)
	return found


func ragdolls() -> Array[Ragdoll]:
	var out: Array[Ragdoll] = []
	for id in _entries:
		var e: Dictionary = _entries[id]
		if e.kind == Kind.DOLL and is_instance_valid(e.node):
			out.append(e.node as Ragdoll)
	return out


func _on_node_added(n: Node) -> void :
	if _walked and (n is Ragdoll or n is Player or (n is RigidBody3D and not (n is DollPart))):
		_added.append(n)


func _find_bodies() -> void :
	if not _walked:
		_walked = true
		_added.clear()
		_walk_bodies()
		return
	var i =  players.size() - 1
	while i >= 0:
		var pl =  players[i]
		if not is_instance_valid(pl) or not pl.is_inside_tree():
			players.remove_at(i)
		i -= 1
	if _added.is_empty():
		return
	var scene =  get_parent()
	for n in _added:
		if not is_instance_valid(n) or not n.is_inside_tree() or not scene.is_ancestor_of(n) or _hidden_under(n, scene):
			continue
		if n is Player and not (n is NpcHands):
			if not players.has(n as Player):
				players.append(n as Player)
		elif n is Ragdoll:
			_track(n, Kind.DOLL)
		elif n is RigidBody3D:
			_track(n, Kind.BODY)
	_added.clear()


static func _hidden_under(n: Node, scene: Node) -> bool:
	var p =  n.get_parent()
	while p != null and p != scene:
		if p is CanvasItem or p is CanvasLayer or p is Ragdoll:
			return true
		p = p.get_parent()
	return false


func _walk_bodies() -> void :
	players.clear()
	var stack: Array[Node] = [get_parent()]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem or n is CanvasLayer:
			continue
		if n is Player and not (n is NpcHands):
			players.append(n as Player)
		if n is Ragdoll:
			_track(n, Kind.DOLL)
			continue
		if n is RigidBody3D and not (n is DollPart):
			_track(n, Kind.BODY)
		stack.append_array(n.get_children())


func _track(n: Node, kind: int) -> void :
	var id =  n.get_instance_id()
	if _entries.has(id):
		return
	var e =  {"node": n, "kind": kind, "still": 0.0, "carved": false, "small": false, 
		"at": Vector3.INF, "rot": Basis(), "hull": PackedVector3Array(), "elev": 0.0, "height": 0.0, 
		"tiles": [], "r": -1.0}
	e.last = _centre(e)
	_entries[id] = e


func _centre(e: Dictionary) -> Vector3:
	if e.kind == Kind.DOLL:
		return (e.node as Ragdoll).part_position("pelvis")
	return (e.node as Node3D).global_position


func _relevant(e: Dictionary) -> bool:
	if e.kind == Kind.BODY:
		var rb =  e.node as RigidBody3D
		if rb is Door:
			return (rb as Door).nav_blocks()
		return rb.collision_layer & 1 != 0
	var rd =  e.node as Ragdoll
	var owner_node =  rd.get_parent()
	var down =  rd.is_any_dynamic()
	if owner_node is TrainingDummy:
		var dc =  (owner_node as TrainingDummy).controller
		if dc != null and dc.clutching_only():
			down = false
		down = down or (owner_node as TrainingDummy).is_down()
		if owner_node is Npc:
			return down and not (owner_node as Npc).is_walking()
		return true
	if owner_node is Player:
		return (owner_node as Player).is_down()
	return down


func _scan(dt: float) -> void :
	movers.clear()
	for id in _entries.keys():
		var e: Dictionary = _entries[id]
		if not is_instance_valid(e.node) or (e.node as Node).is_queued_for_deletion() or not (e.node as Node).is_inside_tree():
			if e.carved:
				_dirty(e.tiles)
			_entries.erase(id)
			continue
		if not _relevant(e):
			if e.carved:
				_uncarve(e)
			e.still = 0.0
			e.last = _centre(e)
			continue
		var c =  _centre(e)
		var vel =  (c - (e.last as Vector3)) / dt
		e.last = c
		var speed =  vel.length()
		if e.kind == Kind.BODY:
			var rb =  e.node as RigidBody3D
			if not rb.freeze:
				speed = maxf(speed, rb.linear_velocity.length())
		if speed > STILL_SPEED:
			e.still = 0.0
			if e.carved and _moved(e, c):
				_uncarve(e)
			if (speed > MOVER_SPEED or e.kind == Kind.DOLL) and not (e.node is Door):
				var r =  _radius_of(e)
				if r >= MOVER_MIN_RADIUS:
					movers.append([c, r, Vector2(vel.x, vel.z), id])
			continue
		e.still += dt
		if e.still < STILL_TIME:
			if e.kind == Kind.DOLL and not e.carved:
				movers.append([c, _radius_of(e), Vector2.ZERO, id])
			continue
		if (e.carved or e.small) and not _moved(e, c):
			continue
		_carve(e, c)


func _moved(e: Dictionary, c: Vector3) -> bool:
	if (e.at as Vector3) == Vector3.INF:
		return true
	if c.distance_to(e.at) > MOVE_THRESHOLD:
		return true
	if e.kind == Kind.BODY:
		var b =  (e.node as Node3D).global_basis.get_rotation_quaternion()
		return b.angle_to((e.rot as Basis).get_rotation_quaternion()) > TURN_THRESHOLD
	return false


func _carve(e: Dictionary, c: Vector3) -> void :
	var pts =  _footprint(e)
	e.at = c
	if e.kind == Kind.BODY:
		e.rot = (e.node as Node3D).global_basis.orthonormalized()
	var old: Array = e.tiles if e.carved else []
	if pts.is_empty():
		e.small = true
		if e.carved:
			e.carved = false
			_dirty(old)
		return
	var lo =  INF
	var hi =  - INF
	var flat =  PackedVector2Array()
	for p in pts:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
		flat.append(Vector2(p.x, p.z))
	var hull =  Geometry2D.convex_hull(flat)
	var box =  Rect2(flat[0], Vector2.ZERO)
	for q in flat:
		box = box.expand(q)
	if hi - lo <= CLIMB or maxf(box.size.x, box.size.y) < KICK_SIZE:
		e.small = true
		if e.carved:
			e.carved = false
			_dirty(old)
		return
	e.small = false
	var outline =  PackedVector3Array()
	for i in range(hull.size() - 1):
		outline.append(Vector3(hull[i].x, lo, hull[i].y))
	e.hull = outline
	e.elev = lo
	e.height = hi - lo
	e.carved = true
	var aabb =  AABB(Vector3(box.position.x, lo, box.position.y), Vector3(box.size.x, hi - lo, box.size.y))
	e.tiles = _tiles_over(aabb)
	var all =  old.duplicate()
	for t in e.tiles:
		if not all.has(t):
			all.append(t)
	_dirty(all)


func _uncarve(e: Dictionary) -> void :
	e.carved = false
	e.small = false
	e.at = Vector3.INF
	_dirty(e.tiles)


func _footprint(e: Dictionary) -> PackedVector3Array:
	var pts =  PackedVector3Array()
	if e.kind == Kind.DOLL:
		var rd =  e.node as Ragdoll
		for part in rd.bodies:
			_add_shape_corners(rd.bodies[part] as Node3D, pts)
		return pts
	_add_shape_corners(e.node as Node3D, pts)
	return pts


func _add_shape_corners(body: Node3D, pts: PackedVector3Array) -> void :
	for child in body.get_children():
		var cs =  child as CollisionShape3D
		if cs == null or cs.disabled or cs.shape == null:
			continue
		var box =  _shape_box(cs.shape)
		var xf =  cs.global_transform
		for i in 8:
			pts.append(xf * box.get_endpoint(i))


func _radius_of(e: Dictionary) -> float:
	if float(e.r) >= 0.0:
		return e.r
	if e.kind == Kind.DOLL:
		e.r = BODY_RADIUS
		return e.r
	var r =  0.0
	var body =  e.node as Node3D
	for child in body.get_children():
		var cs =  child as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var box =  _shape_box(cs.shape)
		var s =  box.size * cs.global_basis.get_scale()
		r = maxf(r, Vector2(s.x, s.z).length() * 0.5 + Vector2(cs.position.x, cs.position.z).length())
	e.r = r
	return r


func _shape_box(shape: Shape3D) -> AABB:
	var id =  shape.get_instance_id()
	if _shape_boxes.has(id):
		return _shape_boxes[id]
	var box =  AABB()
	if shape is BoxShape3D:
		var s =  (shape as BoxShape3D).size
		box = AABB( - s * 0.5, s)
	elif shape is SphereShape3D:
		var r =  (shape as SphereShape3D).radius
		box = AABB(Vector3.ONE * - r, Vector3.ONE * r * 2.0)
	elif shape is CapsuleShape3D:
		var cap =  shape as CapsuleShape3D
		box = AABB(Vector3( - cap.radius, - cap.height * 0.5, - cap.radius), Vector3(cap.radius * 2.0, cap.height, cap.radius * 2.0))
	elif shape is CylinderShape3D:
		var cyl =  shape as CylinderShape3D
		box = AABB(Vector3( - cyl.radius, - cyl.height * 0.5, - cyl.radius), Vector3(cyl.radius * 2.0, cyl.height, cyl.radius * 2.0))
	elif shape is ConvexPolygonShape3D:
		var pts =  (shape as ConvexPolygonShape3D).points
		if not pts.is_empty():
			box = AABB(pts[0], Vector3.ZERO)
			for p in pts:
				box = box.expand(p)
	else:
		var mesh =  shape.get_debug_mesh()
		if mesh != null:
			box = mesh.get_aabb()
	_shape_boxes[id] = box
	return box
