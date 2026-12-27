





























class_name BloodStains
extends RefCounted

enum {CREEP, POOL}

class Stain:
	var surface: BloodSurface
	var kind =  CREEP

	var s =  0.0
	var t =  0.0


	var origin =  Vector2.ZERO

	var from =  Vector2.ZERO
	var radius =  0.0



	var ml =  0.0

	var half =  0.0


	var moved =  0.0
	var spill_t =  0.0

	var idle =  0.0
	var age =  0.0




	var solved_for =  PackedFloat64Array()
	var solved_r =  0.0
	var solved_ml =  0.0



const CREEP_V =  0.16




const HALF_MIN =  0.0025
const HALF_MAX =  0.02
const HALF_OF_FACE =  0.3



const KNEE =  0.75


const MEANDER =  0.6
const WAVER =  0.22



const STAMP_STEP =  BloodProps.CELL * 6.0



const SPILL_ML =  0.8
const SPILL_GAP =  0.1

const POOL_V =  0.07

const JOIN_R =  0.035

const NONE: Array = []

const IDLE_MAX =  2.0

const MIN_ML =  0.0015


const MAX_STAINS =  192


const NEAR =  0.06
const FALL =  6.0

var fx: BloodFX
var stains: Array[Stain] = []


var _on: Dictionary = {}

var laid_ml =  0.0

var _budget =  0

var cost_creep =  0
var cost_pool =  0
var cost_feed =  0


func _init(owner: BloodFX) -> void :
	fx = owner


func count() -> int:
	return stains.size()


func clear() -> void :
	stains.clear()
	_on.clear()


func drop_surfaces(gone: Dictionary) -> void :
	var kept: Array[Stain] = []
	for st in stains:
		if not gone.has(st.surface):
			kept.append(st)
	stains = kept
	for surf in gone:
		_on.erase(surf)










func feed(surf: BloodSurface, at: Vector2, ml: float, seed_half: float = 0.0) -> void :
	if ml <= 0.0 or not surf.valid():
		return
	surf.refresh(fx.tick)

	at = surf.out_of_hole(at.x, at.y)
	if at.x < 0.0:
		return
	var near =  _near(surf, at)
	if near != null:
		near.ml += ml
		near.idle = 0.0
		return
	if stains.size() >= MAX_STAINS:
		_drop_smallest()
	var st =  Stain.new()
	st.surface = surf
	st.s = at.x
	st.t = at.y
	st.from = at
	st.origin = at
	st.ml = ml
	st.kind = POOL if surf.sin_a < BloodProps.SIN_FLAT else CREEP
	st.half = clampf(seed_half, HALF_MIN * fx.foot, HALF_MAX * fx.foot)\
	if seed_half > 0.0 and st.kind == CREEP else HALF_MIN * fx.foot
	if fx.unit_r > 0.0:
		st.half = fx.unit_r
	stains.append(st)
	var group: Array = _on.get(surf, [])
	if group.is_empty():
		_on[surf] = group
	group.append(st)



func drip(surf: BloodSurface, at: Vector2, ml: float) -> void :
	if ml <= 0.0 or not surf.valid():
		return
	surf.refresh(fx.tick)
	_fall(surf.to_world(at.x, at.y, 0.002), surf.world.basis.z, ml, surf.body)




func land(at: Vector3, normal: Vector3, ml: float, body: CollisionObject3D) -> void :
	if ml <= 0.0 or body == null or not is_instance_valid(body):
		return
	var owners =  body.get_shape_owners()
	if owners.is_empty():
		return
	var owner_id: int = owners[0]
	var box =  body.shape_owner_get_shape(owner_id, 0) as BoxShape3D
	if box == null:
		return
	var xf =  body.global_transform * body.shape_owner_get_transform(owner_id)
	var face =  BloodSurface.face_index_of(xf.basis.inverse() * normal)
	var surf =  fx.surface_of_face(body, owner_id, box, face)
	if surf == null:
		return
	surf.refresh(fx.tick)
	feed(surf, surf.to_face(at), ml)




func step(dt: float) -> void :
	laid_ml = 0.0
	cost_creep = 0
	cost_pool = 0
	cost_feed = 0





	_budget = maxi(int(float(fx.precision.puddle_cells) * dt), 256)
	var i =  0
	while i < stains.size():
		var st =  stains[i]


		if not st.surface.valid() or st.idle > IDLE_MAX:
			_forget(st)
			stains.remove_at(i)
			continue
		st.surface.refresh(fx.tick)
		st.age += dt
		if st.kind == CREEP and st.ml < MIN_ML:
			st.idle += dt
			i += 1
			continue
		if st.kind == POOL:
			_grow_pool(st, dt)
		else:
			_creep(st, dt)
		i += 1





func _creep(st: Stain, dt: float) -> void :
	var surf =  st.surface
	if surf.gn > BloodRuns.HANG_GN:

		_fall(surf.to_world(st.s, st.t, 0.002), surf.world.basis.z, st.ml, surf.body, st.half)
		st.ml = 0.0
		st.idle = 0.0
		return
	if surf.sin_a < BloodProps.SIN_FLAT:

		st.kind = POOL
		st.radius = 0.0
		st.moved = 0.0
		_grow_pool(st, dt)
		return
	var down =  surf.downhill()
	if down == Vector2.ZERO:
		return



	var wob =  surf.pin(floori(st.s / BloodProps.cell), floori(st.t / BloodProps.cell)) - 1.0
	var across =  Vector2( - down.y, down.x)
	var way =  (down + across * wob * MEANDER).normalized()
	var film =  maxf(fx.trail_mm, BloodProps.KEEP_MM)
	var travel =  CREEP_V * surf.sin_a * dt
	var step_v =  way * travel
	var ns =  st.s + step_v.x
	var nt =  st.t + step_v.y
	var out =  Vector3.ZERO
	var fb =  surf.frame_shape.basis
	if ns < 0.0:
		out = - fb.x
	elif ns >= surf.size.x:
		out = fb.x
	elif nt < 0.0:
		out = - fb.y
	elif nt >= surf.size.y:
		out = fb.y
	var off =  out != Vector3.ZERO
	if off:
		ns = clampf(ns, 0.0, surf.size.x - 0.0001)
		nt = clampf(nt, 0.0, surf.size.y - 0.0001)


	st.moved += Vector2(ns - st.s, nt - st.t).length()
	st.s = ns
	st.t = nt
	st.spill_t += dt















	if st.moved >= STAMP_STEP or (off and st.moved > 0.0):




		if st.moved >= STAMP_STEP:
			var per_m2 =  film * 1000.0 / fx.size_k
			var widest =  minf(HALF_MAX * fx.foot, HALF_OF_FACE * minf(surf.size.x, surf.size.y))
			var want =  clampf(st.ml / maxf(2.0 * st.moved * per_m2, 1e-06), HALF_MIN * fx.foot, widest)
			st.half = lerpf(st.half, want, 0.5) if st.half > 0.0 else want
			if fx.unit_r > 0.0:
				st.half = minf(fx.unit_r, HALF_OF_FACE * minf(surf.size.x, surf.size.y))
		var wide =  st.half if fx.unit_r > 0.0 else st.half * (1.0 + WAVER * wob)
		var spent =  surf.stamp_trail(st.from.x, st.from.y, ns, nt, wide, film, fx.time, 1.0, KNEE, false)
		st.ml = maxf(0.0, st.ml - spent)
		laid_ml += maxf(spent, 0.0)
		st.from = Vector2(ns, nt)
		st.moved = 0.0
		st.idle = 0.0
	if st.spill_t < SPILL_GAP:
		return
	st.spill_t = 0.0
	if off:

		_over_edge(surf, Vector2(ns, nt), out, st.ml, st.half)
		st.ml = 0.0
		st.idle = 0.0
	elif st.ml > SPILL_ML:

		var over =  st.ml - SPILL_ML * 0.5
		st.ml -= over
		_fall(surf.to_world(ns, nt, 0.002), surf.world.basis.z, over, surf.body, st.half)
















func _grow_pool(st: Stain, dt: float) -> void :
	var surf =  st.surface
	if surf.sin_a >= BloodProps.SIN_FLAT:



		st.kind = CREEP
		st.from = Vector2(st.s, st.t)
		st.ml = minf(st.ml, SPILL_ML * 2.0)
		st.radius = 0.0
		st.moved = 0.0
		st.idle = 0.0
		return
	var mm =  BloodProps.PUDDLE_MM * float(surf.props.puddle)
	var fb =  surf.frame_shape.basis
	var dl =  st.s
	var dr =  surf.size.x - st.s
	var dt_ =  st.t
	var db =  surf.size.y - st.t



	var corner =  sqrt(maxf(dl, dr) ** 2 + maxf(dt_, db) ** 2)
	var asked =  PackedFloat64Array([st.ml, st.s, st.t, mm, fx.size_k, surf.size.x, surf.size.y])









	var full: float
	var held: float


	if asked == st.solved_for:
		full = st.solved_r
		held = st.solved_ml
	else:
		full = _solve_radius(dl, dr, dt_, db, st.ml, mm, corner)
		held = _rect_ml(dl, dr, dt_, db, full, mm)
		st.solved_for = asked
		st.solved_r = full
		st.solved_ml = held
	if st.ml > held + 0.001:
		var over =  st.ml - held
		st.ml = held



		var d =  [dl, dr, dt_, db]
		var near_k =  -1
		var near_d =  INF
		for k in 4:
			if full > float(d[k]) - 1e-05 and float(d[k]) < near_d:
				near_d = float(d[k])
				near_k = k
		if near_k < 0:
			near_k = 0
			for k in 4:
				if float(d[k]) < float(d[near_k]):
					near_k = k
		var p =  Vector2(st.s, st.t)
		match near_k:
			0: p.x = 0.0
			1: p.x = surf.size.x - 0.0001
			2: p.y = 0.0
			3: p.y = surf.size.y - 0.0001
		_over_edge(surf, p, [ - fb.x, fb.x, - fb.y, fb.y][near_k], over)
		st.idle = 0.0



	st.moved += POOL_V * fx.foot * dt
	if full <= st.radius + BloodProps.CELL or st.moved < BloodProps.CELL:
		st.idle += dt
		return
	if _budget <= 0:
		st.idle += dt
		return
	var r1 =  minf(full, st.radius + st.moved)
	st.moved = 0.0


	var lobe =  minf(0.16 * r1 / BloodProps.cell, 1.5)
	_budget -= int(TAU * r1 / BloodProps.cell * ((r1 - st.radius) / BloodProps.cell + 2.0 * lobe + 1.0))
	laid_ml += maxf(surf.stamp_ring(st.s, st.t, st.radius, r1, mm, fx.time), 0.0)
	st.radius = r1
	st.idle = 0.0








static func _quad_area(w: float, h: float, r: float) -> float:
	if w <= 0.0 or h <= 0.0 or r <= 0.0:
		return 0.0
	if w * w + h * h <= r * r:
		return w * h
	var xw =  minf(w, r)


	var x_h =  sqrt(maxf(r * r - h * h, 0.0)) if r > h else 0.0
	x_h = minf(x_h, xw)
	var area =  x_h * h
	if xw > x_h:
		area += _circle_int(xw, r) - _circle_int(x_h, r)
	return area



static func _circle_int(x: float, r: float) -> float:
	var xc =  clampf(x, - r, r)
	return 0.5 * (xc * sqrt(maxf(r * r - xc * xc, 0.0)) + r * r * asin(xc / r))






func _rect_ml(dl: float, dr: float, dt: float, db: float, r: float, mm: float) -> float:
	var area =  _quad_area(dr, dt, r) + _quad_area(dr, db, r) + _quad_area(dl, dt, r) + _quad_area(dl, db, r)
	return area * mm * 1000.0 / fx.size_k







func _solve_radius(dl: float, dr: float, dt: float, db: float, ml: float, mm: float, corner: float) -> float:
	if ml <= 0.0:
		return 0.0
	if _rect_ml(dl, dr, dt, db, corner, mm) <= ml:
		return corner
	var lo =  0.0
	var hi =  corner
	for _i in 24:
		var mid =  (lo + hi) * 0.5
		if _rect_ml(dl, dr, dt, db, mid, mm) < ml:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5












func _over_edge(surf: BloodSurface, at: Vector2, out: Vector3, ml: float, seed_half: float = 0.0) -> void :
	if ml <= MIN_ML:
		return
	var nxt =  fx.surface_of_face(surf.body, surf.owner_id, surf.box, 
		BloodSurface.face_index_of(out))
	if nxt == null:
		_fall(surf.to_world(at.x, at.y, 0.002), surf.world.basis.z, ml, surf.body, seed_half)
		return
	nxt.refresh(fx.tick)
	if nxt.gn > BloodRuns.HANG_GN:
		_fall(surf.to_world(at.x, at.y, 0.002), surf.world.basis.z, ml, surf.body, seed_half)
		return

	var p =  surf.frame_shape * Vector3(at.x, at.y, 0.0)
	var local =  nxt.frame_shape.affine_inverse() * p
	var away =  - surf.frame_shape.basis.z
	var nb =  nxt.frame_shape.basis
	var step_in =  Vector2(away.dot(nb.x), away.dot(nb.y)) * 0.002
	var land =  Vector2(clampf(local.x + step_in.x, 0.0, nxt.size.x - 0.0001), 
		clampf(local.y + step_in.y, 0.0, nxt.size.y - 0.0001))
	if seed_half > 0.0 and nxt.sin_a >= BloodProps.SIN_FLAT:





		nxt.stamp_trail(land.x, land.y, land.x, land.y, seed_half, 
			maxf(fx.trail_mm, BloodProps.KEEP_MM), fx.time, 1.0, KNEE, false)
	feed(nxt, land, ml, seed_half)
















const BACK_OFF =  [0.0, 0.03]








func _fall(from: Vector3, normal: Vector3, ml: float, own: Object, seed_half: float = 0.0) -> void :
	if ml <= MIN_ML:
		return
	var flat =  Vector3(normal.x, 0.0, normal.z)
	flat = flat.normalized() if flat.length_squared() > 1e-06 else Vector3.ZERO




	for i in 3:
		var top: Vector3 = from - flat * (BACK_OFF[i] if i < 2 else 0.0) + Vector3(0.0, 0.012, 0.0)
		var reach: float = NEAR if i < 2 else FALL
		var hit =  fx.ray(top, top + Vector3(0.0, - reach, 0.0), own)
		if hit.is_empty():
			continue
		var surf =  fx.surface_for(hit.collider, int(hit.shape), hit.normal)
		if surf == null:
			continue
		surf.refresh(fx.tick)
		var at =  surf.to_face(hit.position)
		if seed_half > 0.0 and surf.sin_a >= BloodProps.SIN_FLAT:
			surf.stamp_trail(at.x, at.y, at.x, at.y, seed_half, 
				maxf(fx.trail_mm, BloodProps.KEEP_MM), fx.time, 1.0, KNEE, false)
		feed(surf, at, ml, seed_half)
		return










func _near(surf: BloodSurface, at: Vector2) -> Stain:
	var best: Stain = null
	var best_d =  INF
	for each in _on.get(surf, NONE):
		var st =  each as Stain
		var d: float
		if st.kind == POOL:
			d = Vector2(st.s - at.x, st.t - at.y).length() - st.radius
		else:
			var head =  Vector2(st.s, st.t)
			var span =  head - st.origin
			var k =  clampf((at - st.origin).dot(span) / maxf(span.length_squared(), 1e-09), 0.0, 1.0)
			d = (at - (st.origin + span * k)).length() - st.half
		if d < JOIN_R and d < best_d:
			best_d = d
			best = st
	return best


func _drop_smallest() -> void :
	var small =  0
	for i in stains.size():
		if stains[i].ml < stains[small].ml:
			small = i
	_forget(stains[small])
	stains.remove_at(small)



func _forget(st: Stain) -> void :
	var group: Array = _on.get(st.surface, NONE)
	if group.is_empty():
		return
	group.erase(st)
	if group.is_empty():
		_on.erase(st.surface)
