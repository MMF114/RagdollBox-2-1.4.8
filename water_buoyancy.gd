class_name WaterBuoyancy
extends Node

const RHO =  1000.0
const RAMP =  0.12
const CAP =  3.0
const CAP_DOLL =  1.0
const LIN =  1.0
const QUAD =  0.8
const VERT =  0.6
const ANG =  2.0
const FILL =  0.6
const FLOOD_TIME =  40.0
const FLOOD_CAP =  0.6
const CAR_CAP =  1.6
const DOLL_EVERY =  6
const DENSITY =  {"DroppedWeapon": 3200.0, "FragGrenade": 2600.0, "DollPart": 985.0}
const CRITICAL =  1.1
const WET_K =  5.0
const MASK =  4294967295
const META =  "water_buoyancy"

static var tracing =  false

const DRY_DROP =  0.5
const AREA_GROW =  0.3

var _active =  {}
var _inside =  {}
var _areas =  {}
var _poll_t =  0.0
var _g =  9.8
var last_us =  0
var _slice =  0
var _slots: Array = [[], [], [], [], [], []]
var _others: Array = []
var _fast: Array = []
var _slammed =  {}
var _clock =  0.0
var _wash =  {}
var _wash_t =  0.0
const WASH_TIME =  8.0
const WASH_DEPTH =  0.05
const SOAK_PER_PART =  25.0
const SPLASH_SPEED =  1.5
const FAST =  5.0
const SLAM_GAP =  1.0
const ENTRY_LOOKBACK =  0.05
const FAST_LIN =  0.0
const FAST_QUAD =  0.74
const FAST_VERT =  0.0
const WHOLE_WAKE =  0.6

var _dolls =  {}


static func ensure(n: Node) -> WaterBuoyancy:
	var tree =  n.get_tree()
	if tree == null:
		return null
	var scene: Node = tree.current_scene if tree.current_scene != null else tree.root
	if scene.has_meta(META):
		var found = scene.get_meta(META)
		if is_instance_valid(found):
			return found as WaterBuoyancy
	var wb =  WaterBuoyancy.new()
	wb.name = "WaterBuoyancy"
	scene.set_meta(META, wb)
	scene.add_child.call_deferred(wb)
	return wb


func _ready() -> void :
	_g = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	process_physics_priority = -10


func active_count() -> int:
	return _active.size()


func record(b: RigidBody3D) -> Dictionary:
	return _active.get(b.get_instance_id(), {})


func _physics_process(dt: float) -> void :
	var t0 =  Time.get_ticks_usec()
	_clock += dt
	_tick(dt)
	last_us = Time.get_ticks_usec() - t0


func _tick(dt: float) -> void :
	if Waters.bodies.is_empty():
		if not _active.is_empty():
			for id in _active.keys():
				_drop(id)
		return
	_watch()
	_wash_t -= dt
	if _wash_t <= 0.0:
		_wash_t = 1.0
		_wash_pass(1.0)
	_poll_t -= dt
	if _poll_t <= 0.0:
		_poll_t = 0.1
		_poll()
	var dead: Array = []
	var whole =  {}
	for rid in _dolls.keys():
		var e: Dictionary = _dolls[rid]
		if not is_instance_valid(e.rd):
			_dolls.erase(rid)
		elif _whole(e.rd as Ragdoll, e, dt):
			whole[rid] = true
	_slice = (_slice + 1) % DOLL_EVERY
	for list in [_others, _slots[_slice], _fast.duplicate()]:
		for id in list:
			var r: Dictionary = _active.get(id, {})
			if r.is_empty():
				continue
			var b =  instance_from_id(id) as RigidBody3D
			if b == null or not is_instance_valid(b) or not b.is_inside_tree() or b.freeze:
				dead.append(id)
				continue
			var w: WaterBody = r.water
			if not is_instance_valid(w) or not w.is_inside_tree():
				dead.append(id)
				continue
			if not (bool(r.doll) and whole.has(int(r.rd)) and (b as DollPart).ragdoll.is_attached((b as DollPart).part_name)):
				_step(b, r, w, dt * (DOLL_EVERY if bool(r.doll) else 1.0))
			if float(r.sub) <= 0.0:
				r.dry = float(r.get("dry", 0.0)) + dt * (DOLL_EVERY if bool(r.doll) else 1.0)
				if float(r.dry) >= DRY_DROP and not _inside.has(id):
					dead.append(id)
			else:
				r.dry = 0.0
	for id in dead:
		_drop(id)


func _drop(id: int) -> void :
	var r: Dictionary = _active.get(id, {})
	if r.is_empty():
		return
	var b =  instance_from_id(id) as RigidBody3D
	if b != null and is_instance_valid(b):
		_restore(b, r)
	if bool(r.doll):
		(_slots[int(r.slot)] as Array).erase(id)
		_fast.erase(id)
		var e: Dictionary = _dolls.get(int(r.rd), {})
		if not e.is_empty():
			e.n = int(e.n) - 1
			if int(e.n) <= 0:
				_dolls.erase(int(r.rd))
	else:
		_others.erase(id)
	_active.erase(id)


func _watch() -> void :
	for w in Waters.bodies:
		if not is_instance_valid(w) or not w.is_inside_tree() or _areas.has(w.get_instance_id()):
			continue
		var area =  Area3D.new()
		area.name = "WaterArea"
		area.monitorable = false
		area.collision_layer = 0
		area.collision_mask = 4294967295
		var cs =  CollisionShape3D.new()
		var bb =  w.box().grow(AREA_GROW)
		if w.is_round:
			var cy =  CylinderShape3D.new()
			cy.radius = maxf(w.half().x, w.half().y) + AREA_GROW
			cy.height = bb.size.y
			cs.shape = cy
		else:
			var box =  BoxShape3D.new()
			box.size = bb.size
			cs.shape = box
		area.add_child(cs)
		w.add_child(area)
		area.global_position = bb.get_center()
		area.body_entered.connect(_on_enter.bind(w))
		area.body_exited.connect(_on_exit)
		_areas[w.get_instance_id()] = area


func _on_enter(body: Node3D, w: WaterBody) -> void :
	var b =  body as RigidBody3D
	if b == null:
		return
	var v =  b.linear_velocity.length()
	if v > SPLASH_SPEED and not b.freeze and b is DollPart and b.global_position.y - b.linear_velocity.y * ENTRY_LOOKBACK > w.surface_y() - 0.6:
		_slam(b as DollPart, w)
	var id =  b.get_instance_id()
	_inside[id] = w
	_track(b, w)


func _slam(p: DollPart, w: WaterBody) -> void :
	var r =  p.ragdoll
	if r == null or r.bleeding == null or r.bleeding.dead:
		return
	var vy =  minf(0.0, p.linear_velocity.y)
	var drop =  vy * vy / (2.0 * _g)
	if drop <= PlayerSwim.ENTRY_SAFE:
		return
	var id =  r.get_instance_id()
	var now =  _clock
	if now - float(_slammed.get(id, -100.0)) < SLAM_GAP:
		return
	_slammed[id] = now
	if Waters.column_at(p.get_world_3d().direct_space_state, Vector3(p.global_position.x, w.surface_y(), p.global_position.z)) < PlayerSwim.DEEP_COLUMN:
		return
	PlayerSwim.slam_body(r.bleeding, drop)


func _on_exit(body: Node3D) -> void :
	if body != null:
		_inside.erase(body.get_instance_id())


func _wash_pass(step: float) -> void :
	var fx: BloodFX = null
	for id in _inside.keys():
		var part =  instance_from_id(id) as DollPart
		if part == null or not is_instance_valid(part):
			_wash.erase(id)
			continue
		var w: WaterBody = _inside[id]
		if not is_instance_valid(w) or w.surface_y() - part.global_position.y < WASH_DEPTH or not w.covers(part.global_position):
			_wash.erase(id)
			continue
		var t =  float(_wash.get(id, 0.0)) + step
		var b =  DollBleeding.of(part)
		if b != null and b.soaked_ml > 0.0:
			var off =  minf(b.soaked_ml, SOAK_PER_PART * minf(step, WASH_TIME - t + step) / WASH_TIME)
			b.soaked_ml -= off
			if GameSettings.blood_on:
				w.blood_add(part.global_position, off, false, part.linear_velocity)
		if t < WASH_TIME:
			_wash[id] = t
			continue
		_wash.erase(id)
		if fx == null:
			fx = BloodFX.of(self)
		fx.clear_bodies([part])


func _poll() -> void :
	for id in _inside.keys():
		if _active.has(id):
			continue
		var b =  instance_from_id(id) as RigidBody3D
		if b == null or not is_instance_valid(b):
			_inside.erase(id)
			continue
		_track(b, _inside[id])


func _track(b: RigidBody3D, w: WaterBody) -> void :
	var id =  b.get_instance_id()
	if _active.has(id) or b.freeze or not b.is_inside_tree():
		return
	var r =  _make(b)
	if r.is_empty():
		return
	r.water = w
	_active[id] = r
	if bool(r.doll):
		(_slots[int(r.slot)] as Array).append(id)
		var rd =  (b as DollPart).ragdoll
		if rd != null:
			r.rd = rd.get_instance_id()
			var e: Dictionary = _dolls.get(int(r.rd), {})
			if e.is_empty():
				e = {"rd": rd, "n": 0, "on": false, "imp": rd.get_node_or_null("Impacts") as DollImpacts}
				_dolls[int(r.rd)] = e
			e.n = int(e.n) + 1
		_doll_step(b, r, w)
	else:
		_others.append(id)


func _make(b: RigidBody3D) -> Dictionary:
	var pts =  PackedVector3Array()
	var vols =  PackedFloat32Array()
	var total =  0.0
	var doll =  b is DollPart
	for c in b.get_children():
		var cs =  c as CollisionShape3D
		if cs == null or cs.disabled or cs.shape == null:
			continue
		var local =  b.global_transform.affine_inverse() * cs.global_transform
		var got =  _sample(cs.shape, doll)
		var p: PackedVector3Array = got[0]
		var v: float = got[1]
		if v <= 0.0:
			continue
		for q in p:
			pts.append(local * q)
			vols.append(v / float(p.size()))
		total += v
	if pts.is_empty():
		return {}
	var dens =  0.0
	for k in DENSITY:
		if b.get_script() != null and (b.get_script() as Script).get_global_name() == k:
			dens = float(DENSITY[k])
	if dens > 0.0 and total > 0.0:
		var want =  b.mass / dens
		for i in vols.size():
			vols[i] *= want / total
		total = want
	var cap =  CAP_DOLL if doll else CAP
	var area =  pow(maxf(total, 1e-06), 2.0 / 3.0)
	var omega =  sqrt(RHO * _g * area / maxf(b.mass, 0.05))
	var ramp =  RAMP
	if pts.size() > 1:
		var lo =  INF
		var hi =  - INF
		for q in pts:
			lo = minf(lo, q.y)
			hi = maxf(hi, q.y)
		ramp = maxf(RAMP, (hi - lo) * 0.5)
	return {"pts": pts, "vols": vols, "volume": total, "cap": cap, "sub": 0.0, "wet": 0.0, 
		"car": b is Vehicle, "doll": doll, "omega": omega, "ramp": ramp, "next": randi() % DOLL_EVERY, 
		"g0": b.gravity_scale, "ld0": b.linear_damp, "ad0": b.angular_damp, "set": false, "slot": randi() % DOLL_EVERY, 
		"rd": 0}


func _sample(shape: Shape3D, single: bool) -> Array:
	if shape is BoxShape3D:
		var s =  (shape as BoxShape3D).size
		return [_grid(s * 0.25, single), s.x * s.y * s.z]
	if shape is SphereShape3D:
		var r =  (shape as SphereShape3D).radius
		return [_grid(Vector3.ONE * r * 0.45, single), 4.0 / 3.0 * PI * r * r * r]
	if shape is CapsuleShape3D:
		var cap =  shape as CapsuleShape3D
		var half =  maxf(0.0, cap.height * 0.5 - cap.radius)
		var v =  PI * cap.radius * cap.radius * (cap.height - 2.0 * cap.radius) + 4.0 / 3.0 * PI * pow(cap.radius, 3.0)
		if single:
			return [PackedVector3Array([Vector3.ZERO]), v]
		return [PackedVector3Array([Vector3(0, half, 0), Vector3.ZERO, Vector3(0, - half, 0)]), v]
	if shape is CylinderShape3D:
		var cy =  shape as CylinderShape3D
		return [_grid(Vector3(cy.radius * 0.5, cy.height * 0.25, cy.radius * 0.5), single), PI * cy.radius * cy.radius * cy.height]
	if shape is ConvexPolygonShape3D:
		var pts =  (shape as ConvexPolygonShape3D).points
		if pts.is_empty():
			return [PackedVector3Array(), 0.0]
		var bb =  AABB(pts[0], Vector3.ZERO)
		for p in pts:
			bb = bb.expand(p)
		var s =  bb.size
		var grid =  _grid(s * 0.25, single)
		for i in grid.size():
			grid[i] += bb.get_center()
		return [grid, s.x * s.y * s.z * FILL]
	return [PackedVector3Array(), 0.0]


static func _grid(h: Vector3, single: bool) -> PackedVector3Array:
	if single:
		return PackedVector3Array([Vector3.ZERO])
	var out =  PackedVector3Array()
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				out.append(Vector3(h.x * x, h.y * y, h.z * z))
	return out


func _restore(b: RigidBody3D, r: Dictionary) -> void :
	if not bool(r.get("set", false)):
		return
	r.set = false
	b.gravity_scale = float(r.g0)
	b.linear_damp = float(r.ld0)
	b.angular_damp = float(r.ad0)


func _doll_sub(b: RigidBody3D, r: Dictionary, w: WaterBody) -> float:
	var p =  b.global_transform * (r.pts as PackedVector3Array)[0]
	var top =  w.surface_y()
	var sub =  0.0
	if p.y >= top - w.depth - Waters.BOTTOM_SLACK and w.covers(p):
		sub = clampf((top - p.y) / float(r.ramp) + 0.5, 0.0, 1.0)
	r.sub = sub
	return sub


func _doll_wet(b: RigidBody3D, r: Dictionary, sub: float, drag: bool) -> bool:
	if sub <= 0.0:
		_restore(b, r)
		return false
	if not bool(r.set):
		r.g0 = b.gravity_scale
		r.ld0 = b.linear_damp
		r.ad0 = b.angular_damp
		r.set = true
	var lift_k =  minf(float(r.cap), RHO * float(r.volume) / maxf(b.mass, 0.01))
	b.gravity_scale = float(r.g0) * (1.0 - sub * lift_k)
	b.linear_damp = float(r.ld0) + ((LIN + VERT + QUAD * b.linear_velocity.length()) * sub if drag else 0.0)
	b.angular_damp = float(r.ad0) + ANG * sub
	return true


func _doll_step(b: RigidBody3D, r: Dictionary, w: WaterBody) -> void :
	if not _doll_wet(b, r, _doll_sub(b, r, w), true):
		return
	var id =  b.get_instance_id()
	var quick =  b.linear_velocity.length() > FAST
	if quick != bool(r.get("quick", false)):
		r.quick = quick
		if quick:
			_fast.append(id)
		else:
			_fast.erase(id)


func _step(b: RigidBody3D, r: Dictionary, w: WaterBody, dt: float) -> bool:
	var doll: bool = r.doll
	if doll:
		_doll_step(b, r, w)
		return true
	var xf =  b.global_transform
	var top =  w.surface_y()
	var floor_y =  top - w.depth - Waters.BOTTOM_SLACK
	var o =  w.global_position
	var h =  w.half()
	var rnd =  w.is_round
	var pts: PackedVector3Array = r.pts
	var vols: PackedFloat32Array = r.vols
	var ramp: float = r.ramp
	var lift =  0.0
	var at =  Vector3.ZERO
	var sub_v =  0.0
	var gk =  RHO * _g
	for i in pts.size():
		var p =  xf * pts[i]
		if p.y < floor_y or p.y > top + ramp:
			continue
		var dx =  p.x - o.x
		var dz =  p.z - o.z
		if rnd:
			if (dx * dx) / (h.x * h.x) + (dz * dz) / (h.y * h.y) > 1.0:
				continue
		elif absf(dx) > h.x or absf(dz) > h.y:
			continue
		var sk =  clampf((top - p.y) / ramp + 0.5, 0.0, 1.0)
		if sk <= 0.0:
			continue
		var f =  gk * vols[i] * sk
		lift += f
		at += p * f
		sub_v += vols[i] * sk
	var volume: float = r.volume
	var sub =  sub_v / maxf(volume, 1e-06)
	r.sub = sub
	if sub <= 0.0:
		return true
	var weight =  b.mass * _g * b.gravity_scale
	var raw =  lift
	var cap: float = r.cap
	if bool(r.car):
		if sub > 0.05:
			r.wet = float(r.wet) + dt
		cap = lerpf(CAR_CAP, FLOOD_CAP, clampf(float(r.wet) / FLOOD_TIME, 0.0, 1.0))
	if cap > 0.0 and lift > cap * weight:
		lift = cap * weight
	if b.sleeping and lift < weight * 1.01:
		return true
	if lift > 0.0 and raw > 0.0:
		b.apply_force(Vector3(0.0, lift, 0.0), at / raw - xf.origin)
	var wet =  clampf(sub * WET_K, 0.0, 1.0)
	var v =  b.linear_velocity
	var k =  1.0 / (1.0 + (LIN + QUAD * v.length()) * sub * dt)
	v *= k
	var bob =  VERT if doll else VERT + CRITICAL * float(r.omega)
	v.y /= 1.0 + bob * wet * dt
	b.linear_velocity = v
	b.angular_velocity /= 1.0 + ANG * sub * dt
	if tracing:
		print("buoy %s sub=%.2f lift=%.1f weight=%.1f v=%s" % [b.name, sub, lift, weight, str(v.snappedf(0.01))])
	return true


func _whole(rd: Ragdoll, e: Dictionary, dt: float) -> bool:
	var was: bool = e.on
	if not was:
		var pel =  rd.bodies.get("pelvis") as DollPart
		if pel == null or pel.freeze or pel.linear_velocity.length() < FAST * WHOLE_WAKE:
			return false
	var parts: Array[DollPart] = []
	var recs: Array[Dictionary] = []
	var m =  0.0
	var mom =  Vector3.ZERO
	for part in rd.bodies:
		if rd.free_parts.has(part) or rd.gone_parts.has(part):
			continue
		var b: DollPart = rd.bodies[part]
		if b.freeze:
			continue
		parts.append(b)
		recs.append(_active.get(b.get_instance_id(), {}))
		m += b.mass
		mom += b.linear_velocity * b.mass
	var vel =  mom / maxf(m, 0.01)
	var s =  vel.length()
	if parts.is_empty() or s < FAST:
		if was:
			_whole_off(e, parts, recs)
		return false
	var subs =  PackedFloat32Array()
	subs.resize(parts.size())
	var wet =  false
	for i in parts.size():
		var r =  recs[i]
		if r.is_empty() or not is_instance_valid(r.water):
			continue
		var sub =  _doll_sub(parts[i], r, r.water)
		_doll_wet(parts[i], r, sub, false)
		subs[i] = sub
		wet = wet or sub > 0.0
	if not wet:
		e.on = false
		return false
	e.on = true
	var mom2 =  Vector3.ZERO
	for i in parts.size():
		var b =  parts[i]
		var v =  b.linear_velocity
		var sub =  subs[i]
		if sub > 0.0:
			v /= 1.0 + (FAST_LIN + FAST_QUAD * v.length()) * sub * dt
			v.y /= 1.0 + FAST_VERT * sub * dt
			b.linear_velocity = v
		mom2 += v * b.mass
	var imp =  e.imp as DollImpacts
	if imp != null and is_instance_valid(imp):
		imp.water_shift(mom2 / m - vel)
	if tracing:
		print("buoy whole %s v=%.2f -> %.2f" % [rd.name, s, (mom2 / m).length()])
	return true


func _whole_off(e: Dictionary, parts: Array[DollPart], recs: Array[Dictionary]) -> void :
	e.on = false
	for i in parts.size():
		var r =  recs[i]
		if not r.is_empty() and is_instance_valid(r.water):
			_doll_step(parts[i], r, r.water)
