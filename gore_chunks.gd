class_name GoreChunks
extends Node3D

const GROUP =  "gore_chunks"
const MAX =  120
const LIFE =  30.0
const FADE =  3.0
const SHRINK =  0.6
const GRAVITY =  9.81
const BOUNCE =  0.15
const FRICTION =  0.5
const REST =  0.35
const FLOOR_Y =  0.6
const SUPPORT =  0.05
const CHECKS =  8
const STUCK =  3.0
const DRAG =  0.4
const SPEED =  Vector2(2.0, 6.0)
const LIFT =  1.5
const SIZE =  Vector2(0.012, 0.032)
const PER_LITRE =  2200.0
const COUNT =  Vector2i(5, 14)
const BRAIN =  Color8(212, 167, 167)
const FLESH_COLS =  [Color8(118, 5, 5), Color8(109, 28, 27), Color8(79, 16, 15), Color8(63, 13, 18)]
const POOL =  32
const POOL_KEYS =  16
const DRAW_RANGE =  60.0
const PIECE_SHAPES =  5
const PIECE_SPIN =  5.0
const PIECE_REST =  0.45
const PIECE_BONE =  Color8(242, 241, 230)
const PIECE_MARROW =  Color8(106, 43, 42)
const PIECE_LIP =  0.18
const WATER_G =  0.06
const WATER_DRAG =  6.0
const WATER_SPIN =  4.0
const BLEED_ML =  1.5
const BLEED_MAX =  6.0
const BLEED_TAU =  4.0
const BLEED_STEP =  0.1
const LAND_SOUND =  "gore_land"
const LAND_MIN =  1.2
const LAND_DB =  Vector2(-10.0, 0.0)
const LAND_GAP =  0.045
const LAND_SIZE =  0.03

static var _pools =  {}
static var _pool_rng: RandomNumberGenerator
static var _shapes: Array = []

var _live: Array = []
var _moving =  0
var _watch =  0
var _check_i =  0
var _clock =  0.0


static func of(n: Node) -> GoreChunks:
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as GoreChunks
	if fx == null:
		fx = GoreChunks.new()
		fx.name = "GoreChunks"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


func _init() -> void :
	add_to_group(GROUP)
	top_level = true


static func allowed() -> bool:
	if Net.dedicated:
		return false
	return (RoomRules.chunks and not FpsRules.on) if Net.active() else true


func burst(rd: Ragdoll, part: String, kind: int, xf: Transform3D, push: Vector3, rng: RandomNumberGenerator) -> void :
	var size =  rd.full_box(part)
	var litres =  size.x * size.y * size.z * 1000.0
	var n =  clampi(roundi(litres * PER_LITRE / 1000.0 * 2.0), COUNT.x, COUNT.y)
	if kind == DollLimbs.Cut.BURST:
		n = COUNT.y
	var skin =  rd.avatar.part_colour(part) if rd.avatar != null else Color.WHITE
	for i in n:
		var key: Variant = "flesh"
		var cols: Array = FLESH_COLS
		var roll =  rng.randf()
		if kind == DollLimbs.Cut.BURST and roll < 0.35:
			key = "brain"
			cols = [BRAIN, BRAIN.darkened(0.15), FLESH_COLS[0]]
		elif roll < 0.25:
			key = skin
			cols = [skin, skin.darkened(0.2), FLESH_COLS[0]]
		var local =  Vector3(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.5, 0.5) * size.y, 
			rng.randf_range(-0.5, 0.5) * size.z)
		_spawn(_pooled(key, cols, rng), xf * local, push, rng)
	var u =  rd.stump_axis(part).normalized()
	var ax =  DollStumps._dominant(u)
	var half: float = size[ax] * 0.5
	var pieces =  2 if kind == DollLimbs.Cut.BURST else 3
	var axis =  Vector3.ZERO
	axis[ax] = 1.0
	for k in pieces:
		var from =  lerpf( - half - 0.1, half + 0.1, float(k) / pieces)
		var to =  lerpf( - half - 0.1, half + 0.1, float(k + 1) / pieces)
		var sl =  DollBones.slab(part, axis, from, to)
		if sl.is_empty():
			continue
		var buf =  DollBones.Buf.new()
		var c: Vector3 = sl[2]
		DollBones.emit(buf, sl[0], - c, rng)
		for loop in sl[1]:
			DollBones.cap(buf, loop[2], loop[0], - c)
		_spawn(buf.commit(), xf * c, push, rng)


static func _pooled(key: Variant, cols: Array, rng: RandomNumberGenerator) -> ArrayMesh:
	if not _pools.has(key):
		if _pools.size() >= POOL_KEYS:
			_pools.clear()
		var fresh: Array = []
		fresh.resize(POOL)
		_pools[key] = fresh
	var pool: Array = _pools[key]
	var slot =  rng.randi() % POOL
	if pool[slot] == null:
		if _pool_rng == null:
			_pool_rng = RandomNumberGenerator.new()
			_pool_rng.randomize()
		pool[slot] = _lump(_pool_rng.randf_range(SIZE.x, SIZE.y), cols, _pool_rng)
	return pool[slot]


static func _lump(r: float, cols: Array, rng: RandomNumberGenerator) -> ArrayMesh:
	var axes =  [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	var pts: Array[Vector3] = []
	for a in axes:
		pts.append((a as Vector3) * r * rng.randf_range(0.6, 1.3))
	var faces =  [[0, 2, 4], [0, 4, 3], [0, 3, 5], [0, 5, 2], [1, 4, 2], [1, 3, 4], [1, 5, 3], [1, 2, 5]]
	var buf =  DollBones.Buf.new()
	for f in faces:
		var a =  pts[f[0]]
		var b =  pts[f[1]]
		var c =  pts[f[2]]
		var out =  (a + b + c).normalized()
		buf.tri(a, b, c, out, cols[rng.randi() % cols.size()] as Color)
	return buf.commit()


func piece(shape: int, size: Vector3, axes: Basis, at: Vector3, skin: Color, v: Vector3, 
		rng: RandomNumberGenerator) -> void :
	var w =  Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * PIECE_SPIN
	var thin =  minf(size.x, minf(size.y, size.z))
	_add(piece_mesh(shape, size, skin), Transform3D(axes, at), v, w, thin * PIECE_REST)


static func piece_mesh(shape: int, size: Vector3, skin: Color) -> ArrayMesh:
	if _shapes.is_empty():
		_shapes = _make_shapes()
	var s: Array = _shapes[posmod(shape, _shapes.size())]
	var lo =  0
	for a in 3:
		if size[a] < size[lo]:
			lo = a
	var ax_u =  (lo + 1) % 3
	var ax_v =  (lo + 2) % 3
	var top: Array[Vector3] = []
	var bot: Array[Vector3] = []
	for p: Vector3 in s[0]:
		top.append(_place(p, size, lo, ax_u, ax_v))
	for p: Vector3 in s[1]:
		bot.append(_place(p, size, lo, ax_u, ax_v))
	var up =  Vector3.ZERO
	up[lo] = 1.0
	var buf =  DollBones.Buf.new()
	var n =  top.size()
	var mid_top =  Vector3.ZERO
	var mid_bot =  Vector3.ZERO
	for i in n:
		mid_top += top[i]
		mid_bot += bot[i]
	mid_top /= n
	mid_bot /= n
	var lip: Array[Vector3] = []
	for i in n:
		lip.append(top[i].lerp(bot[i], PIECE_LIP))
	for i in n:
		var j =  (i + 1) % n
		_tri(buf, mid_top, top[i], top[j], up, skin)
		var side =  ((top[i] + top[j] + bot[i] + bot[j]) * 0.25 - (mid_top + mid_bot) * 0.5)
		_tri(buf, top[i], top[j], lip[j], side, skin)
		_tri(buf, top[i], lip[j], lip[i], side, skin)
		var flesh: Color = FLESH_COLS[(i + shape) % 3]
		_tri(buf, lip[i], lip[j], bot[j], side, flesh)
		_tri(buf, lip[i], bot[j], bot[i], side, flesh)
		_tri(buf, mid_bot, bot[j], bot[i], - up, FLESH_COLS[3])
	if bool(s[2]):
		_bone(buf, size, lo, ax_u, ax_v)
	return buf.commit()


static func _place(p: Vector3, size: Vector3, lo: int, ax_u: int, ax_v: int) -> Vector3:
	var out =  Vector3.ZERO
	out[ax_u] = p.x * size[ax_u]
	out[lo] = p.y * size[lo]
	out[ax_v] = p.z * size[ax_v]
	return out


static func _tri(buf: DollBones.Buf, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color) -> void :
	if (b - a).cross(c - a).length_squared() < 1e-12:
		return
	buf.tri(a, b, c, out, col)


static func _bone(buf: DollBones.Buf, size: Vector3, lo: int, ax_u: int, ax_v: int) -> void :
	var r =  0.16 * minf(size[ax_u], size[ax_v])
	var y =  -0.1 * size[lo]
	var from =  -0.3 * size[ax_u]
	var to =  0.68 * size[ax_u]
	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for i in 6:
		var t =  TAU * i / 6.0
		var pa =  Vector3.ZERO
		pa[ax_u] = from
		pa[lo] = y + cos(t) * r
		pa[ax_v] = sin(t) * r
		var pb =  pa
		pb[ax_u] = to
		ring_a.append(pa)
		ring_b.append(pb)
	var end =  Vector3.ZERO
	end[ax_u] = to
	end[lo] = y
	var along =  Vector3.ZERO
	along[ax_u] = 1.0
	for i in 6:
		var j =  (i + 1) % 6
		var out =  (ring_a[i] + ring_a[j]) * 0.5
		out[ax_u] = 0.0
		out[lo] -= y
		_tri(buf, ring_a[i], ring_b[i], ring_b[j], out, PIECE_BONE)
		_tri(buf, ring_a[i], ring_b[j], ring_a[j], out, PIECE_BONE)
		_tri(buf, end, ring_b[i], ring_b[j], along, PIECE_MARROW if i % 2 == 0 else PIECE_BONE)


static func _make_shapes() -> Array:
	var out =  []
	out.append([_ring(5, 0.5, [1.0, 0.86, 0.97, 0.8, 0.92], 0.0, Vector2.ZERO, 0.5), 
		_ring(5, 0.33, [0.9, 1.0, 0.75, 1.0, 0.85], 0.4, Vector2(0.06, -0.04), -0.5), false])
	out.append([[Vector3(-0.5, 0.5, -0.45), Vector3(0.5, 0.5, -0.4), Vector3(0.46, 0.5, 0.45), Vector3(-0.48, 0.5, 0.42)], 
		[Vector3(-0.4, -0.5, 0.0), Vector3(0.42, -0.5, 0.04), Vector3(0.42, -0.5, 0.04), Vector3(-0.4, -0.5, 0.0)], false])
	out.append([_ring(6, 0.5, [1.0, 0.78, 0.95, 0.88, 1.0, 0.72], 0.3, Vector2.ZERO, 0.5), 
		_ring(6, 0.3, [0.8, 1.0, 0.7, 1.0, 0.9, 1.0], 0.9, Vector2(-0.08, 0.05), -0.5), false])
	out.append([_ring(3, 0.55, [1.0, 0.9, 0.95], 0.2, Vector2.ZERO, 0.5), 
		_ring(3, 0.3, [0.85, 1.0, 0.9], 1.1, Vector2(0.05, 0.05), -0.5), false])
	out.append([_ring(5, 0.5, [0.9, 1.0, 0.82, 0.95, 0.88], 0.6, Vector2.ZERO, 0.5), 
		_ring(5, 0.36, [1.0, 0.8, 0.95, 0.85, 1.0], 0.2, Vector2(-0.04, 0.03), -0.5), true])
	return out


static func _ring(n: int, r: float, k: Array, turn: float, shift: Vector2, y: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in n:
		var t =  turn + TAU * i / n
		out.append(Vector3(cos(t) * r * float(k[i]) + shift.x, y, sin(t) * r * float(k[i]) + shift.y))
	return out


func fling(mesh: Mesh, at: Vector3, push: Vector3, rng: RandomNumberGenerator) -> void :
	_spawn(mesh, at, push, rng)


func bits(key: String, cols: Array, at: Vector3, push: Vector3, n: int, rng: RandomNumberGenerator) -> void :
	for _i in n:
		_spawn(_pooled(key, cols, rng), at, push, rng)


func _spawn(mesh: Mesh, at: Vector3, push: Vector3, rng: RandomNumberGenerator) -> void :
	var dir =  Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.2, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
	var v =  dir * rng.randf_range(SPEED.x, SPEED.y) + Vector3.UP * LIFT + push * 0.6
	var w =  Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 14.0
	_add(mesh, Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0)), at), v, w, 0.01)


func _add(mesh: Mesh, xf: Transform3D, v: Vector3, w: Vector3, r: float) -> void :
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = DollStumps.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = DRAW_RANGE
	add_child(mi)
	mi.global_transform = xf
	var sz =  mesh.get_aabb().size.length() if mesh != null else 0.04
	var ml =  clampf(BLEED_ML * pow(sz / 0.04, 2.0), 0.2, BLEED_MAX) if GameSettings.blood_on else 0.0
	_live.append({"mi": mi, "v": v, "w": w, "on": true, "watch": false, "born": _clock, "r": r, "ml": ml, "acc": 0.0, "wet": false, "sz": sz})
	_moving += 1
	while _live.size() > MAX:
		var old: Dictionary = _live.pop_front()
		_drop(old)
		(old.mi as Node).queue_free()
	set_physics_process(true)
	set_process(true)


func _process(dt: float) -> void :
	if _live.is_empty():
		set_process(false)
		return
	if not allowed():
		clear()
		return
	_clock += dt
	var gone =  0
	for c in _live:
		var t =  _clock - float(c.born)
		if t <= LIFE:
			break
		var mi: MeshInstance3D = c.mi
		if t >= LIFE + FADE:
			_drop(c)
			mi.queue_free()
			gone += 1
			continue
		var k =  (t - LIFE) / FADE
		mi.transparency = k
		mi.scale = Vector3.ONE * (1.0 - SHRINK * k)
	if gone > 0:
		_live = _live.slice(gone)


func _drop(c: Dictionary) -> void :
	if bool(c.on):
		_moving -= 1
	if bool(c.watch):
		_watch -= 1


func _physics_process(dt: float) -> void :
	if _moving <= 0 and _watch <= 0:
		set_physics_process(false)
		return
	var space =  get_world_3d().direct_space_state
	if _watch > 0:
		_check_support(space)
	if _moving <= 0:
		return
	var waters =  not Waters.bodies.is_empty()
	for c in _live:
		if not bool(c.on):
			continue
		var mi: MeshInstance3D = c.mi
		var v: Vector3 = c.v
		var p =  mi.global_position
		if waters and Waters.in_water(p):
			_in_water(c, p, v, dt)
			v = c.v
		else:
			v.y -= GRAVITY * dt
			v *= 1.0 - DRAG * dt
		var to =  p + v * dt
		var rest: float = c.r
		var q =  PhysicsRayQueryParameters3D.create(p, to + v.normalized() * rest)
		q.collision_mask = 1
		var hit =  space.intersect_ray(q)
		if not hit.is_empty():
			var nrm: Vector3 = hit.normal
			to = (hit.position as Vector3) + nrm * rest
			var vn =  nrm * v.dot(nrm)
			_land(c, to, - v.dot(nrm))
			v = (v - vn) * FRICTION - vn * BOUNCE
			c.w = (c.w as Vector3) * 0.5
			if v.length() < REST and (nrm.y >= FLOOR_Y or _clock - float(c.born) > STUCK):
				c.on = false
				_moving -= 1
				if not (hit.collider is StaticBody3D):
					c.watch = true
					_watch += 1
		var w: Vector3 = c.w
		var basis =  mi.global_basis
		if w.length_squared() > 1e-06:
			basis = Basis(w.normalized(), w.length() * dt) * basis
		mi.global_transform = Transform3D(basis.orthonormalized(), to)
		c.v = v


func _land(c: Dictionary, at: Vector3, speed: float) -> void :
	var sz =  float(c.sz)
	if speed < LAND_MIN or sz < LAND_SIZE or not Sfx.spaced(LAND_SOUND, LAND_GAP):
		return
	var k =  clampf((speed - LAND_MIN) / 6.0, 0.0, 1.0)
	Sfx.play_point(self, at, LAND_SOUND, lerpf(LAND_DB.x, LAND_DB.y, k), "gore", clampf(sqrt(0.08 / sz), 0.85, 1.2))


func _in_water(c: Dictionary, p: Vector3, v: Vector3, dt: float) -> void :
	if not bool(c.wet):
		c.wet = true
		Waters.ripple(p, clampf(0.03 + v.length() * 0.01, 0.0, 0.12))
	v.y -= GRAVITY * WATER_G * dt
	v *= exp( - WATER_DRAG * dt)
	c.v = v
	c.w = (c.w as Vector3) * exp( - WATER_SPIN * dt)
	var ml =  float(c.ml)
	if ml <= 0.01:
		return
	var out =  ml * (1.0 - exp( - dt / BLEED_TAU))
	c.ml = ml - out
	var acc =  float(c.acc) + out
	if acc >= BLEED_STEP:
		WaterBlood.take(p, acc, v)
		acc = 0.0
	c.acc = acc


func _check_support(space: PhysicsDirectSpaceState3D) -> void :
	var n =  _live.size()
	var done =  0
	var steps =  0
	while done < CHECKS and steps < n:
		_check_i = (_check_i + 1) % n
		steps += 1
		var c: Dictionary = _live[_check_i]
		if not bool(c.watch):
			continue
		done += 1
		var p =  (c.mi as MeshInstance3D).global_position
		var q =  PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.01, p - Vector3.UP * SUPPORT)
		q.collision_mask = 1
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			c.watch = false
			_watch -= 1
			c.on = true
			c.v = Vector3.ZERO
			_moving += 1
		elif hit.collider is StaticBody3D:
			c.watch = false
			_watch -= 1


func clear() -> void :
	for c in _live:
		(c.mi as Node).queue_free()
	_live.clear()
	_moving = 0
	_watch = 0
