




















class_name BloodRuns
extends RefCounted

enum {MOVING, HANGING}

class Run:
	var surface: BloodSurface
	var s =  0.0
	var t =  0.0
	var ml =  0.0

	var rad =  0.0
	var dir =  Vector2.ZERO
	var u =  0.0


	var u_film =  0.0
	var state =  MOVING
	var trail =  Vector2.ZERO
	var age =  0.0
	var idle =  0.0
	var drip_at =  BloodProps.DRIP_ML

	var start =  Vector3.ZERO
	var dist =  0.0

	var clock =  0.0
	var every =  1

	var ps =  0.0
	var pt =  0.0
	var psurf: BloodSurface


	var fresh =  true



	var grew =  false



const STEER =  1.6
const STEER_CHANNEL =  12.0


const TURN =  8.0
const TURN_WET =  30.0
const MIN_ML =  0.002


const TRAIL_HALF_MAX =  0.0025





const TRAIL_HALF_BODY =  0.004



const TRAIL_BODY_KNEE =  0.85
const HANG_IDLE =  20.0
const RAY_LIFT =  0.0015

const HANG_GN =  0.5 * BloodProps.G

const TURNS_3 =  [-0.5, 0.0, 0.5]
const TURNS_5 =  [-0.5, -0.25, 0.0, 0.25, 0.5]



const BUCKET =  0.025


const NONE: Array = []
const OFF_HZ =  15.0
const FAR_HZ =  30.0
const FAR_M =  25.0
const ZOOM_FOV =  40.0
const LOD_TICKS =  6
const LOD_PER_TICK =  12
const LOD_MARGIN =  0.3
static var lod_on =  true
var _planes: Array[Plane] = []
var _eye =  Vector3.ZERO
var _zoomed =  false
var _lod_live =  false
var _lod_left =  0
var _k_off =  1
var _k_far =  1

var fx: BloodFX
var runs: Array[Run] = []

var capacity =  0




var sub_step =  0.006
var max_sub =  6
var ways =  3

var log: Array[Dictionary] = []
var keep_log =  false

var _mm: MultiMesh
var _buf =  PackedFloat32Array()
var dirty =  false
var _mat: ShaderMaterial

var _on: Dictionary = {}



var _grid: Dictionary = {}
var _rot3 =  PackedFloat32Array()
var _rot5 =  PackedFloat32Array()
var core = null
var _sids: Dictionary = {}
var _surfs: Array = []
var _ex_n =  -1
var _query_set =  false
var _cur_i =  -1


func _init(owner: BloodFX) -> void :
	fx = owner
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _bead_mesh()
	var mmi =  MultiMeshInstance3D.new()
	mmi.name = "BloodBeads"
	BloodFX.layer(mmi)
	mmi.multimesh = _mm
	mmi.top_level = true
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB( - Vector3.ONE * FXParticles.VIS_EXTENT, Vector3.ONE * FXParticles.VIS_EXTENT * 2.0)
	var mat =  ShaderMaterial.new()
	mat.shader = preload("res://resources/fx/shaders/blood_bead.gdshader")
	mmi.material_override = mat
	_mat = mat
	fx.add_child(mmi)
	for turn in TURNS_3:
		var v =  Vector2.RIGHT.rotated(turn)
		_rot3.append(v.x)
		_rot3.append(v.y)
	for turn in TURNS_5:
		var v =  Vector2.RIGHT.rotated(turn)
		_rot5.append(v.x)
		_rot5.append(v.y)
	if Native.runs_core:
		core = Native.make(&"BloodRunsCore")
		if core != null:
			core.setup(fx, _rot3, _rot5)
	set_capacity(160)



func set_capacity(n: int) -> void :
	if n == capacity:
		return
	capacity = n
	if _on_core():
		while core.count() > capacity:
			var low: int = core.smallest()
			_lay_down(_pull(low))
			core.remove_at(low)
	while runs.size() > capacity:
		var small =  0
		for i in runs.size():
			if runs[i].ml < runs[small].ml:
				small = i
		_lay_down(runs[small])
		runs.remove_at(small)
	_buf.resize(capacity * 16)
	_mm.instance_count = capacity
	_mm.visible_instance_count = 0
	dirty = true





func spawn(surface: BloodSurface, s: float, t: float, ml: float, dir: Vector2 = Vector2.ZERO, state =  MOVING) -> Run:
	dirty = true

	if surface.hole_at(s, t):
		surface.refresh(fx.tick)
		var out =  surface.out_of_hole(s, t, dir)
		if out.x < 0.0:
			return null
		s = out.x
		t = out.y
	if count() >= capacity:
		if feed(surface, s, t, ml, INF):
			return null
		if _on_core():
			var low: int = core.smallest()
			_lay_down(_pull(low))
			core.remove_at(low)
		else:
			var small =  0
			for i in runs.size():
				if runs[i].ml < runs[small].ml:
					small = i
			_lay_down(runs[small])
			runs.remove_at(small)
	var r =  Run.new()
	r.surface = surface
	r.s = s
	r.t = t
	r.ps = s
	r.pt = t
	r.psurf = surface
	r.ml = ml
	r.rad = BloodProps.bead(ml).x
	r.trail = Vector2(s, t)
	surface.refresh(fx.tick)
	r.dir = dir.normalized() if dir.length_squared() > 1e-08 else surface.downhill()
	if r.dir.length_squared() < 1e-06:
		r.dir = Vector2.RIGHT
	r.start = surface.to_world(s, t)
	r.drip_at = BloodProps.DRIP_ML * BloodRng.r(0.8, 1.3)

	r.clock = BloodRng.f() / fx.sim_hz
	r.state = state
	if _on_core():
		core.add(_pack(r), _sid(surface), _sid(surface))
	else:
		runs.append(r)
	return r




func spill(surface: BloodSurface, cell: Vector2i, ml: float, out: Vector2) -> void :
	var c =  (Vector2(cell) + Vector2(0.5, 0.5)) * BloodProps.cell
	var r =  spawn(surface, c.x, c.y, ml, out)
	if r == null:
		return
	r.u = 0.05

	if out.x > 0.0:
		r.s = surface.size.x + 0.0005
	elif out.x < 0.0:
		r.s = -0.0005
	if out.y > 0.0:
		r.t = surface.size.y + 0.0005
	elif out.y < 0.0:
		r.t = -0.0005
	if _on_core():
		var i: int = core.count() - 1
		_cur_i = i
		var keep =  _cross_edge(r)
		_cur_i = -1
		if keep:
			_push(i, r)
		else:
			core.remove_at(i)
		return
	if not _cross_edge(r):
		runs.erase(r)




func feed(surface: BloodSurface, s: float, t: float, ml: float, reach: float) -> bool:
	if _on_core():
		var sid: int = _sids.get(surface, -1)
		return sid >= 0 and core.feed(sid, s, t, ml, reach)
	var best: Run = null
	var best_d =  INF
	if reach < BUCKET * 0.5:
		var cells: Dictionary = _grid.get(surface, {})
		if cells.is_empty():
			return false
		var k =  Vector2i(floori(s / BUCKET), floori(t / BUCKET))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for each in cells.get(k + Vector2i(dx, dy), NONE):
					var r =  each as Run
					if r.state != MOVING or r.ml <= 0.0:
						continue
					var d =  Vector2(r.s - s, r.t - t).length() - r.rad
					if d < reach and d < best_d:
						best_d = d
						best = r
	else:
		for each in _on.get(surface, []):
			var r =  each as Run
			if r.state != MOVING or r.ml <= 0.0:
				continue
			var d =  Vector2(r.s - s, r.t - t).length() - r.rad
			if d < reach and d < best_d:
				best_d = d
				best = r
	if best == null:
		return false
	best.ml += ml
	best.rad = BloodProps.bead(best.ml).x
	best.fresh = true
	return true




func step(tick_dt: float, dt: float) -> void :
	if BloodFX.in_job:
		_lod_left = LOD_PER_TICK
	else:
		_lod_begin(dt)
	if _on_core():
		_step_core(tick_dt, dt)
		return
	var i =  0
	while i < runs.size():
		var r =  runs[i]
		r.clock += tick_dt
		var k =  _lod(r.surface) if _lod_live else 1
		var sd =  dt * k
		if r.clock < sd - 1e-05:
			i += 1
			continue

		r.clock = fmod(r.clock - sd, dt)
		r.every = k
		r.fresh = true
		r.ps = r.s
		r.pt = r.t
		r.psurf = r.surface
		r.age += sd
		var keep =  false
		if r.surface.valid():
			r.surface.refresh(fx.tick)
			keep = _hang(r, sd) if r.state == HANGING else _move(r, sd)
		if keep:
			i += 1
		else:
			runs.remove_at(i)
	_group_and_merge()


func _lod_begin(dt: float) -> void :
	var cam: Camera3D = fx.get_viewport().get_camera_3d() if lod_on and not BloodFX.repeatable and fx.is_inside_tree() else null
	_lod_live = cam != null
	if not _lod_live:
		return
	_planes = cam.get_frustum()
	_eye = cam.global_position
	_lod_left = LOD_PER_TICK
	var hz =  1.0 / maxf(dt, 0.0001)
	_k_off = maxi(1, roundi(hz / OFF_HZ))
	_k_far = maxi(1, roundi(hz / FAR_HZ))
	_zoomed = cam.fov < ZOOM_FOV
	if not _zoomed:
		var n: Node = cam.get_parent()
		while n != null and not (n is Player):
			n = n.get_parent()
		var g =  (n as Player).weapon as FPWeapon if n != null else null
		_zoomed = g != null and g.scope != null and g.ads


func lod_prep(dt: float) -> void :
	_lod_begin(dt)


func lod_of(surf: BloodSurface) -> int:
	return _lod(surf) if _lod_live else 1


func _lod(surf: BloodSurface) -> int:
	if fx.tick - surf.lod_tick < LOD_TICKS or _lod_left <= 0:
		return surf.lod_k
	_lod_left -= 1
	surf.lod_tick = fx.tick
	if not surf.valid():
		surf.lod_k = 1
		return 1
	surf.refresh(fx.tick)
	var c0 =  surf.to_world(0.0, 0.0)
	var c1 =  surf.to_world(surf.size.x, 0.0)
	var c2 =  surf.to_world(0.0, surf.size.y)
	var c3 =  surf.to_world(surf.size.x, surf.size.y)
	for pl in _planes:
		if pl.distance_to(c0) > LOD_MARGIN and pl.distance_to(c1) > LOD_MARGIN and pl.distance_to(c2) > LOD_MARGIN and pl.distance_to(c3) > LOD_MARGIN:
			surf.lod_k = _k_off
			return surf.lod_k
	var far =  _eye.distance_to((c0 + c3) * 0.5) - surf.size.length() * 0.5 > FAR_M
	surf.lod_k = _k_far if far and not _zoomed else 1
	return surf.lod_k


func _on_core() -> bool:
	return core != null and not keep_log


func count() -> int:
	return core.count() if _on_core() else runs.size()


func all() -> Array[Run]:
	if not _on_core():
		return runs
	var out: Array[Run] = []
	for i in core.count():
		out.append(_pull(i))
	return out


func _sid(surf: BloodSurface) -> int:
	if surf == null:
		return -1
	var sid: int = _sids.get(surf, -1)
	if sid < 0:
		if BloodFX.in_job:
			sid = core.add_surface_id(surf._body_id, surf._body_rid, surf.owner_id, surf.box, surf.local_frame, surf.size, surf.dcos, 
				surf.res_mult, surf.grid)
		else:
			sid = core.add_surface(surf.body, surf.owner_id, surf.box, surf.local_frame, surf.size, surf.dcos, surf.res_mult, surf.grid)
		_sids[surf] = sid
		while _surfs.size() <= sid:
			_surfs.append(null)
		_surfs[sid] = surf
	return sid


func _pack(r: Run) -> PackedFloat64Array:
	return PackedFloat64Array([r.s, r.t, r.ml, r.rad, r.dir.x, r.dir.y, r.u, r.u_film, r.state, r.trail.x, r.trail.y, 
		r.age, r.idle, r.drip_at, r.start.x, r.start.y, r.start.z, r.dist, r.clock, r.every, r.ps, r.pt, 
		1.0 if r.fresh else 0.0, 1.0 if r.grew else 0.0])


func _pull(i: int) -> Run:
	var st: PackedFloat64Array = core.get_state(i)
	var r =  Run.new()
	r.surface = _surfs[core.sid_at(i)]
	var ps: int = core.psid_at(i)
	r.psurf = _surfs[ps] if ps >= 0 and ps < _surfs.size() else null
	r.s = st[0]
	r.t = st[1]
	r.ml = st[2]
	r.rad = st[3]
	r.dir = Vector2(st[4], st[5])
	r.u = st[6]
	r.u_film = st[7]
	r.state = int(st[8])
	r.trail = Vector2(st[9], st[10])
	r.age = st[11]
	r.idle = st[12]
	r.drip_at = st[13]
	r.start = Vector3(st[14], st[15], st[16])
	r.dist = st[17]
	r.clock = st[18]
	r.every = int(st[19])
	r.ps = st[20]
	r.pt = st[21]
	r.fresh = st[22] != 0.0
	r.grew = st[23] != 0.0
	return r


func _push(i: int, r: Run) -> void :
	core.set_state(i, _pack(r), _sid(r.surface), _sid(r.psurf))


func _step_core(tick_dt: float, dt: float) -> void :
	if not _query_set and fx._query != null:
		core.set_query(fx._query)
		_query_set = true
	core.params(PackedFloat64Array([sub_step, max_sub, ways, fx.size_k, fx.trail_mm, fx.unit_r, BloodProps.cell, 
		fx.cell_ml, fx.keep_mm, fx.time, fx.foot]))
	if fx._exclude.size() != _ex_n:
		_ex_n = fx._exclude.size()
		core.set_exclude(fx._exclude)
	core.view(_planes if _lod_live else [], _eye, _k_off, _k_far, _zoomed, _lod_live)
	core.refresh(fx.tick)
	core.begin(tick_dt, dt)
	while true:
		var ev: int = core.next()
		if ev == 0:
			break
		var i: int = core.cursor()
		var r =  _pull(i)
		_cur_i = i
		r.surface.refresh(fx.tick)
		var keep =  false
		if ev == 1:
			var sd =  dt * r.every
			keep = _hang(r, sd) if r.state == HANGING else _move(r, sd)
		else:
			keep = _cross_edge(r)
		_cur_i = -1
		if keep:
			_push(i, r)
		core.done(keep)
	core.merge()


func clear() -> void :
	dirty = true
	if core != null:
		core.clear_all()
		_sids.clear()
		_surfs.clear()
		_ex_n = -1
	runs.clear()
	_on.clear()
	_grid.clear()


func drop_surfaces(gone: Dictionary) -> void :
	dirty = true
	if _on_core():
		var ids =  PackedInt32Array()
		for surf in gone:
			var sid: int = _sids.get(surf, -1)
			if sid >= 0:
				ids.append(sid)
				_sids.erase(surf)
				_surfs[sid] = null
				core.drop_surface(sid)
		core.drop_on(ids)
		return
	var kept: Array[Run] = []
	for r in runs:
		if not gone.has(r.surface):
			kept.append(r)
	runs = kept
	for surf in gone:
		_on.erase(surf)
		_grid.erase(surf)





func drop_in_holes(surface: BloodSurface) -> void :
	dirty = true
	if _on_core():
		var sid: int = _sids.get(surface, -1)
		if sid >= 0:
			if surface.grid != null:
				core.drop_in_holes(sid)
			else:
				for i in core.count():
					if core.sid_at(i) != sid:
						continue
					var st: PackedFloat64Array = core.get_state(i)
					if st[2] > 0.0 and surface.hole_at(st[0], st[1]):
						st[2] = 0.0
						core.set_state(i, st, sid, core.psid_at(i))
		log.clear()
		_mm.visible_instance_count = 0
		return
	for r in runs:
		if r.surface == surface and r.ml > 0.0 and surface.hole_at(r.s, r.t):
			r.ml = 0.0
	log.clear()
	_mm.visible_instance_count = 0






func _group_and_merge() -> void :
	_on.clear()
	_grid.clear()
	for r in runs:
		var group: Array = _on.get(r.surface, [])
		if group.is_empty():
			_on[r.surface] = group
		group.append(r)
	var gone =  false
	for surf in _on:
		var down =  (surf as BloodSurface).downhill()
		var cells =  {}
		for each in _on[surf]:
			var a =  each as Run
			if a.ml <= 0.0 or a.state != MOVING:
				continue
			var k =  Vector2i(floori(a.s / BUCKET), floori(a.t / BUCKET))
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					for other in cells.get(k + Vector2i(dx, dy), NONE):
						var b =  other as Run
						if b.ml <= 0.0 or a.ml <= 0.0:
							continue




						if not a.fresh and not b.fresh:
							continue
						var reach =  (a.rad + b.rad) * 0.75
						var ds =  a.s - b.s
						var dt_ =  a.t - b.t
						if ds * ds + dt_ * dt_ > reach * reach:
							continue

						var front =  a if Vector2(a.s, a.t).dot(down) >= Vector2(b.s, b.t).dot(down) else b
						var back =  b if front == a else a
						front.ml += back.ml
						front.rad = BloodProps.bead(front.ml).x
						front.fresh = true
						front.grew = true
						_finish(back, 0.0)
						gone = true
			if a.ml > 0.0:
				var bucket: Array = cells.get(k, [])
				if bucket.is_empty():
					cells[k] = bucket
				bucket.append(a)
		_grid[surf] = cells
	for r in runs:
		r.fresh = r.grew
		r.grew = false
	if gone:
		var kept: Array[Run] = []
		for r in runs:
			if r.ml > 0.0:
				kept.append(r)
		runs = kept
		for surf in _on:
			_on[surf] = (_on[surf] as Array).filter( func(r: Run) -> bool: return r.ml > 0.0)




func _move(r: Run, dt: float) -> bool:
	var surf =  r.surface
	if surf.gn > HANG_GN:
		r.state = HANGING
		return _join_hanging(r)
	var ci =  floori(r.s / BloodProps.cell)
	var cj =  floori(r.t / BloodProps.cell)
	var puddle =  fx.puddle_at(surf, ci, cj)
	if puddle != null:
		fx.feed_puddle(puddle, r.ml)
		_finish(r, 0.0)
		return false

	var bead =  BloodProps.bead(r.ml)
	r.rad = bead.x
	var w =  bead.z


	var front =  Vector2(r.s, r.t) + r.dir * bead.x
	var wet =  surf.wet_k(front.x, front.y)
	var ci_f =  floori(front.x / BloodProps.cell)
	var cj_f =  floori(front.y / BloodProps.cell)
	var dcos =  lerpf(surf.dcos * surf.pin(ci_f, cj_f), BloodProps.DCOS_WET, wet)
	var fg =  BloodProps.drive(r.ml, surf.sin_a)
	var fp =  BloodProps.pinning(w, dcos)
	if fg <= BloodProps.K_DYN * fp or r.ml < MIN_ML:
		_lay_down(r)
		return false
	var k_diss =  lerpf(BloodProps.K_DISS, BloodProps.K_DISS_WET, wet)
	var ut =  clampf((fg - BloodProps.K_DYN * fp) / (k_diss * BloodProps.MU * w), 0.0, BloodProps.U_MAX)
	r.u += (ut - r.u) * (1.0 - exp( - dt / 0.05))
	r.u_film += (r.u - r.u_film) * (1.0 - exp( - dt / 0.4))


	var travel =  r.u * dt
	if travel < 1e-06:
		return true
	match _obstacle(r, r.dir * travel, bead):
		1:
			return true
		2:
			return true
		3:
			_lay_down(r)
			return false
		4:
			return false




	var down =  surf.downhill()
	var n =  clampi(ceili(travel / sub_step), 1, max_sub * r.every)
	var sub =  travel / n
	var turn_k =  1.0 - exp( - dt / n * lerpf(TURN, TURN_WET, wet))
	if surf.grid != null and Native.runs:
		return _slide(r, surf, down, bead, w, n, sub, turn_k)
	for k in n:
		_steer(r, surf, down, bead, sub, turn_k)
		var step =  r.dir * sub
		r.s += step.x
		r.t += step.y
		r.dist += sub
		if r.s < 0.0 or r.t < 0.0 or r.s >= surf.size.x or r.t >= surf.size.y:
			return _cross_edge(r)
		if surf.hole_at(r.s, r.t):


			_stamp_to(r, surf, w, r.s, r.t, false)
			return _finish(r, 0.0)



		var here =  Vector2(r.s, r.t)
		var moved =  here.distance_to(r.trail)
		if moved >= BloodProps.cell * 0.75:
			_stamp_to(r, surf, w, r.s, r.t, moved < BloodProps.cell * 6.0)
	return r.ml >= MIN_ML or _finish(r, 0.0)


func _slide(r: Run, surf: BloodSurface, down: Vector2, bead: Vector3, w: float, n: int, sub: float, turn_k: float) -> bool:
	var film =  BloodProps.residual_mm(r.u_film, surf.res_mult)
	var half =  minf(w * 0.28, TRAIL_HALF_MAX) * fx.size_k
	var draw =  film
	var draw_half =  half
	var knee =  0.3
	if fx.trail_mm > 0.0:
		draw = maxf(film, fx.trail_mm)
		draw_half = maxf(half, minf(w * 0.5, TRAIL_HALF_BODY) * fx.size_k)
		knee = TRAIL_BODY_KNEE
	if fx.unit_r > 0.0:
		if fx.trail_mm <= 0.0:
			draw = film * half / fx.unit_r
		draw_half = fx.unit_r
	var res: PackedFloat64Array = surf.grid.slide(
		PackedFloat64Array([r.s, r.t, r.ml, r.dist, r.dir.x, r.dir.y, r.trail.x, r.trail.y]), 
		PackedFloat64Array([n, sub, turn_k, down.x, down.y, bead.x, surf.size.x, surf.size.y, draw, draw_half, 
			knee, film * half / (draw * draw_half), fx.time, fx.cell_ml, fx.keep_mm, fx.trail_mm, STEER, STEER_CHANNEL]), 
		_rot5 if ways >= 5 else _rot3)
	r.s = res[0]
	r.t = res[1]
	r.ml = res[2]
	r.dist = res[3]
	r.dir = Vector2(res[4], res[5])
	r.trail = Vector2(res[6], res[7])
	match int(res[8]):
		1:
			return _cross_edge(r)
		2:
			return _finish(r, 0.0)
	return r.ml >= MIN_ML or _finish(r, 0.0)










func _stamp_to(r: Run, surf: BloodSurface, w: float, s1: float, t1: float, 
		skip_in_channel: bool) -> void :


	var film =  BloodProps.residual_mm(r.u_film, surf.res_mult)
	var half =  minf(w * 0.28, TRAIL_HALF_MAX) * fx.size_k






	var draw =  film
	var draw_half =  half
	var knee =  0.3
	if fx.trail_mm > 0.0:
		draw = maxf(film, fx.trail_mm)
		draw_half = maxf(half, minf(w * 0.5, TRAIL_HALF_BODY) * fx.size_k)
		knee = TRAIL_BODY_KNEE
	if fx.unit_r > 0.0:
		if fx.trail_mm <= 0.0:
			draw = film * half / fx.unit_r
		draw_half = fx.unit_r
	if skip_in_channel:
		var under =  surf.get_h(floori(s1 / BloodProps.cell), floori(t1 / BloodProps.cell))
		if under >= draw * 0.8 and under <= draw * 1.5:
			return
	r.ml -= surf.stamp_trail(r.trail.x, r.trail.y, s1, t1, draw_half, draw, fx.time, 
		film * half / (draw * draw_half), knee)
	r.trail = Vector2(s1, t1)








func _steer(r: Run, surf: BloodSurface, down: Vector2, bead: Vector3, sub: float, turn_k: float) -> void :
	var reach =  maxf(maxf(bead.x * 1.3, BloodProps.cell * 2.0), sub * 1.5)
	var best =  r.dir
	var best_score =  INF
	var best_p =  Vector2(r.s, r.t)
	for turn in (TURNS_5 if ways >= 5 else TURNS_3):
		var d: Vector2 = r.dir.rotated(turn)
		var along_d =  d.dot(down)
		if along_d < 0.2:
			continue
		var p =  Vector2(r.s, r.t) + d * reach
		var score =  surf.resistance(p.x, p.y) / (0.6 + 0.4 * along_d)
		if score < best_score:
			best_score = score
			best = d
			best_p = p
	var steer =  lerpf(STEER, STEER_CHANNEL, surf.wet_k(best_p.x, best_p.y))
	var want =  (best * steer + down).normalized()
	r.dir = r.dir.lerp(want, turn_k).normalized()
	var along =  r.dir.dot(down)
	if along < 0.3:
		r.dir = (r.dir + down * (0.3 - along) * 2.0).normalized()







func _obstacle(r: Run, step: Vector2, bead: Vector3) -> int:
	var surf =  r.surface
	var p0 =  surf.to_world(r.s, r.t, RAY_LIFT)
	var sw =  surf.dir_to_world(step)
	var len =  sw.length()
	var hit: Dictionary = fx._space.ray(p0, p0 + sw / len * (len + bead.x * 0.8), surf._body_id) if BloodFX.in_job\
	else fx.ray(p0, p0 + sw / len * (len + bead.x * 0.8), surf.body)
	if hit.is_empty():
		return 0
	var n2: Vector3 = hit.normal
	if n2.y > 0.5:
		var nxt: BloodSurface = fx.surface_job(int(hit.collider_id), int(hit.shape), n2) if BloodFX.in_job else fx.surface_for(hit.collider, int(hit.shape), n2)
		if nxt == null:
			if BloodFX.in_job and fx.surf_wait:
				return 2
			return 3
		nxt.refresh(fx.tick)
		var at =  nxt.to_face(hit.position)
		r.surface = nxt
		r.s = clampf(at.x, 0.0, nxt.size.x - 0.0001)
		r.t = clampf(at.y, 0.0, nxt.size.y - 0.0001)
		r.psurf = nxt
		r.ps = r.s
		r.pt = r.t
		r.trail = Vector2(r.s, r.t)
		var d2 =  nxt.dir_to_face(sw)
		r.dir = d2.normalized() if d2.length_squared() > 1e-10 else nxt.downhill()
		if r.dir.length_squared() < 1e-06:
			r.dir = Vector2.RIGHT
		if nxt.sin_a < BloodProps.SIN_FLAT:
			fx.pool(nxt, r.s, r.t, r.ml, r.dir)
			_finish(r, r.ml)
			return 4
		r.u *= 0.6
		return 1

	var along =  sw - n2 * sw.dot(n2)
	var d2 =  surf.dir_to_face(along)
	if d2.length_squared() > 1e-10 and d2.normalized().dot(surf.downhill()) > 0.15:
		r.dir = d2.normalized()
		r.u *= 0.7
		return 2
	return 3




func _cross_edge(r: Run) -> bool:
	var surf =  r.surface
	var fb =  surf.frame_shape.basis
	var out =  Vector3.ZERO
	var over =  0.0
	if r.s < 0.0:
		over = - r.s
		out = - fb.x
	if r.s >= surf.size.x and r.s - surf.size.x > over:
		over = r.s - surf.size.x
		out = fb.x
	if r.t < 0.0 and - r.t > over:
		over = - r.t
		out = - fb.y
	if r.t >= surf.size.y and r.t - surf.size.y > over:
		out = fb.y
	var cs =  clampf(r.s, 0.0, surf.size.x - 0.0001)
	var ct =  clampf(r.t, 0.0, surf.size.y - 0.0001)
	if out == Vector3.ZERO:

		r.s = cs
		r.t = ct
		return true



	if r.trail.distance_squared_to(Vector2(cs, ct)) > 1e-08:
		_stamp_to(r, surf, BloodProps.bead(r.ml).z, cs, ct, false)
	var nxt: BloodSurface = fx.face_job(surf._body_id, surf.owner_id, BloodSurface.face_index_of(out)) if BloodFX.in_job else fx.surface_of_face(surf.body, surf.owner_id, surf.box, BloodSurface.face_index_of(out))
	if nxt == null:
		r.s = cs
		r.t = ct
		if BloodFX.in_job and fx.surf_wait:
			return true
		_lay_down(r)
		return false
	nxt.refresh(fx.tick)
	if nxt.gn > HANG_GN:

		r.s = cs
		r.t = ct
		r.state = HANGING
		return _join_hanging(r)
	if r.u > BloodProps.U_DETACH:
		var v =  surf.dir_to_world(r.dir) * r.u
		if BloodFX.in_job:
			fx.fling_id(surf.to_world(cs, ct, 0.001), v, r.ml, surf._body_id)
		else:
			fx.fling(surf.to_world(cs, ct, 0.001), v, r.ml, surf.body)
		return _finish(r, 0.0)


	var p =  surf.frame_shape * Vector3(cs, ct, 0.0)
	var local =  nxt.frame_shape.affine_inverse() * p
	var away =  - fb.z
	var d_shape =  fb.x * r.dir.x + fb.y * r.dir.y
	var d_along =  d_shape - out * d_shape.dot(out)
	var d_new =  d_along + away * absf(d_shape.dot(out))
	var nb =  nxt.frame_shape.basis
	var away2 =  Vector2(away.dot(nb.x), away.dot(nb.y))
	r.surface = nxt
	r.s = clampf(local.x + away2.x * 0.002, 0.0, nxt.size.x - 0.0001)
	r.t = clampf(local.y + away2.y * 0.002, 0.0, nxt.size.y - 0.0001)
	r.psurf = nxt
	r.ps = r.s
	r.pt = r.t



	r.trail = Vector2(clampf(local.x, 0.0, nxt.size.x), clampf(local.y, 0.0, nxt.size.y))
	r.dir = Vector2(d_new.dot(nb.x), d_new.dot(nb.y)).normalized()
	r.u *= 0.8
	return true





func _join_hanging(r: Run) -> bool:
	if _on_core():
		var sid: int = _sids.get(r.surface, -1)
		if sid >= 0 and core.join_hanging(_cur_i, sid, r.s, r.t, r.ml):
			return _finish(r, 0.0)
		r.u = 0.0
		return true
	for o in runs:
		if o != r and o.state == HANGING and o.surface == r.surface\
		and Vector2(o.s - r.s, o.t - r.t).length() < 0.012:
			o.ml += r.ml
			o.idle = 0.0
			return _finish(r, 0.0)
	r.u = 0.0
	return true


func _hang(r: Run, dt: float) -> bool:
	var surf =  r.surface
	r.idle += dt
	if r.ml >= r.drip_at:
		var down =  Vector3.DOWN
		var p =  surf.to_world(r.s, r.t) + down * BloodProps.bead(r.drip_at).x
		if BloodFX.in_job:
			fx.fling_id(p, Vector3(BloodRng.r(-0.02, 0.02), -0.05, BloodRng.r(-0.02, 0.02)), r.drip_at, surf._body_id)
		else:
			fx.fling(p, Vector3(BloodRng.r(-0.02, 0.02), -0.05, BloodRng.r(-0.02, 0.02)), r.drip_at, surf.body)
		r.ml -= r.drip_at
		r.drip_at = BloodProps.DRIP_ML * BloodRng.r(0.8, 1.3)
		r.idle = 0.0
	if r.idle > HANG_IDLE or r.ml < MIN_ML:
		_lay_down(r)
		return false
	return true





func _lay_down(r: Run) -> void :
	if r.ml > 0.0 and r.surface.valid():
		if fx.unit_r > 0.0:
			r.surface.stamp_blob(r.s, r.t, fx.unit_r, fx.unit_r, r.dir.angle(), r.ml, 0.15, fx.time)
		else:
			var b =  BloodProps.bead(r.ml) * fx.foot
			r.surface.stamp_blob(r.s, r.t, b.x * 1.15, b.x * 0.9, r.dir.angle(), r.ml, 0.15, fx.time)
	_finish(r, r.ml)


func _finish(r: Run, left: float) -> bool:
	if keep_log:
		log.append({"start": r.start, "end": r.surface.to_world(r.s, r.t) if r.surface.valid() else r.start, 
			"dist": r.dist, "age": r.age, "ml_left": left, "surface": r.surface.kind})
	r.ml = 0.0
	return false






func draw(since: float, sim_dt: float) -> void :
	dirty = false
	_mat.set_shader_parameter(&"built_at", fx.time)
	_mat.set_shader_parameter(&"sim_dt", sim_dt)
	if _on_core():
		var drawn: int = core.draw(since, sim_dt, fx.foot, fx.unit_r, capacity)
		if drawn > 0:
			_mm.buffer = core.buffer()
		_mm.visible_instance_count = drawn
		return
	var n =  0
	for r in runs:
		var surf =  r.surface
		if not surf.valid() or r.ml <= 0.0:
			continue
		var frac =  clampf((r.clock + since) / (sim_dt * r.every), 0.0, 0.999) + 2.0 * (r.every - 1)

		var b =  BloodProps.bead(r.ml) * Vector3(fx.foot, 1.0, fx.foot)
		if fx.unit_r > 0.0:
			b = Vector3(fx.unit_r, b.y, fx.unit_r)
		var p =  surf.to_world(r.s, r.t, 0.0003)
		var back =  surf.to_world(r.ps, r.pt, 0.0003) - p if r.psurf == surf else Vector3.ZERO
		var nrm =  surf.world.basis.z
		var bx: Vector3
		var by: Vector3
		var bz: Vector3
		if r.state == HANGING:

			var fill =  clampf(r.ml / r.drip_at, 0.2, 1.0)
			var r0 =  fx.unit_r if fx.unit_r > 0.0 else BloodProps.bead(r.drip_at).x * fx.foot
			var side =  nrm.cross(Vector3.DOWN)
			if side.length_squared() < 1e-06:
				side = Vector3.RIGHT
			side = side.normalized()
			bx = side * r0 * 0.8
			by = Vector3.DOWN * r0 * (0.6 + 1.1 * fill)
			bz = side.cross(Vector3.DOWN).normalized() * r0 * 0.8
			p += Vector3.DOWN * r0 * 0.1
		else:
			var d =  surf.dir_to_world(r.dir).normalized()
			var across =  nrm.cross(d).normalized()
			var k =  clampf(r.u / 0.25, 0.0, 1.0)
			bx = d * b.x * (1.0 + 0.35 * k)
			by = nrm * b.y
			bz = across * b.x * (1.0 - 0.25 * k)
		var o =  n * 16
		_buf[o] = bx.x
		_buf[o + 1] = by.x
		_buf[o + 2] = bz.x
		_buf[o + 3] = p.x
		_buf[o + 4] = bx.y
		_buf[o + 5] = by.y
		_buf[o + 6] = bz.y
		_buf[o + 7] = p.y
		_buf[o + 8] = bx.z
		_buf[o + 9] = by.z
		_buf[o + 10] = bz.z
		_buf[o + 11] = p.z
		_buf[o + 12] = back.x
		_buf[o + 13] = back.y
		_buf[o + 14] = back.z
		_buf[o + 15] = frac
		n += 1
		if n >= capacity:
			break
	if n > 0:
		_mm.buffer = _buf
	_mm.visible_instance_count = n




static func _bead_mesh() -> ArrayMesh:
	var rings =  7
	var segs =  28
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	for i in range(rings + 1):
		var rho =  float(i) / rings
		for j in range(segs):
			var a =  TAU * j / segs
			var ca =  cos(a)
			var x =  ca * rho * (1.0 if ca >= 0.0 else 1.9)
			var z =  sin(a) * rho
			var hgt =  pow(maxf(0.0, 1.0 - rho * rho), 0.62) * (1.0 - 0.45 * maxf(0.0, - ca) * rho)
			pts.append(Vector3(x, hgt, z))
	for i in range(rings):
		for j in range(segs):
			var a =  i * segs + j
			var b =  i * segs + (j + 1) % segs
			var c =  (i + 1) * segs + j
			var d =  (i + 1) * segs + (j + 1) % segs
			for tri in [[a, c, b], [b, c, d]]:
				for k in tri:
					st.add_vertex(pts[k])
	st.index()
	st.generate_normals()
	var mesh =  st.commit()
	return mesh
