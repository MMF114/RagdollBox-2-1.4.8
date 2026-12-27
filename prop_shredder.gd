class_name PropShredder
extends PropMachine

const KIND =  "shredder"
const BASE =  "shredder_base.gltf"
const BLADE =  "shredder_blade.gltf"
const BASE_SIZE =  0.86
const BLADE_SIZE =  1.04
const FLOOR =  -0.39
const HUB =  Vector3(0.0, 0.36, 0.0)
const R =  0.522
const HALF =  0.008
const SPIN =  29.0
const SPIN_UP =  1.1
const SPIN_DOWN =  2.6
const BITE_EVERY =  0.11
const JET_EVERY =  0.035
const JET_MAX =  2
const JET_LEN =  0.17
const JET_OUT =  0.22
const JET =  {
	"packets": 9, "per": 16, "fine_d": Vector2(0.0001, 0.0008), "fine_v": Vector2(6.0, 14.0), "fine_cone": 10.0, 
	"drops": 12, "d": Vector2(0.0008, 0.0042), "v": Vector2(4.0, 10.0), "cone": 9.0, 
	"big": 2, "big_d": Vector2(0.0035, 0.0065), "big_v": Vector2(2.5, 5.5), "big_cone": 7.0, 
	"mist": 3, "mist_size": 0.2, "mist_v": 3.2, "look": BloodDrops.BIG, 
}
const WET_UP =  2.5
const WET_DRY =  0.3
const FLING_EVERY =  0.04
const FLING_D =  Vector2(0.001, 0.0032)
const FLING_SPEED =  Vector2(0.35, 0.7)
const BITE =  Vector2(0.24, 0.4)
const FEED =  0.3
const AREA_RATE =  0.065
const BONE_K =  0.6
const RIM_FORCE =  45.0
const RIM_SPEED =  5.0
const RESIST =  900.0
const KERF =  0.02
const HURT =  0.45
const CONTACT =  0.01
const CORE =  0.13
const OPEN_SPIN =  0.3
const OPEN_GAP =  0.12
const OPEN_TIME =  0.35
const CLOSE_SPEED =  0.5
const MIN_DEPTH =  0.004
const HOLD_K =  8.0
const NEAR =  2.6
const PAINT =  Vector2i(1536, 176)
const PAINT_R =  0.53
const PAINT_EVERY =  0.08
const PAINT_SIDE =  0.03
const PAINT_OWED =  45.0
const PAINT_FULL =  24

const SHAPES =  [
	{"hull": [
		Vector3(0.202, -0.39, 0.429), Vector3(0.202, -0.39, -0.429), Vector3(0.202, -0.373, 0.43), 
		Vector3(0.202, -0.373, -0.43), Vector3(0.195, -0.304, 0.414), Vector3(0.195, -0.304, -0.414), 
		Vector3(0.167, -0.274, 0.355), Vector3(0.167, -0.274, -0.355), Vector3(-0.202, -0.39, 0.429), 
		Vector3(-0.202, -0.39, -0.429), Vector3(-0.202, -0.373, 0.43), Vector3(-0.202, -0.373, -0.43), 
		Vector3(-0.195, -0.304, 0.414), Vector3(-0.195, -0.304, -0.414), Vector3(-0.167, -0.274, 0.355), 
		Vector3(-0.167, -0.274, -0.355)]}, 
	{"hull": [
		Vector3(0.018, -0.288, 0.19), Vector3(0.018, -0.288, -0.19), Vector3(0.105, -0.286, 0.19), 
		Vector3(0.105, -0.286, -0.19), Vector3(0.064, -0.172, 0.114), Vector3(0.064, -0.172, -0.114), 
		Vector3(0.018, -0.172, 0.13), Vector3(0.018, -0.172, -0.13)]}, 
	{"hull": [
		Vector3(0.018, -0.172, 0.114), Vector3(0.018, -0.172, -0.114), Vector3(0.064, -0.172, 0.114), 
		Vector3(0.064, -0.172, -0.114), Vector3(0.042, -0.047, 0.112), Vector3(0.042, -0.047, -0.112), 
		Vector3(0.048, 0.306, 0.085), Vector3(0.048, 0.306, -0.085), Vector3(0.018, 0.308, 0.085), 
		Vector3(0.018, 0.308, -0.085), Vector3(0.018, 0.332, 0.082), Vector3(0.018, 0.332, -0.082), 
		Vector3(0.036, 0.332, 0.082), Vector3(0.036, 0.332, -0.082), Vector3(0.035, 0.375, 0.038), 
		Vector3(0.035, 0.375, -0.038), Vector3(0.018, 0.39, 0.038), Vector3(0.018, 0.39, -0.038)]}, 
	{"hull": [
		Vector3(-0.018, -0.288, 0.19), Vector3(-0.018, -0.288, -0.19), Vector3(-0.105, -0.286, 0.19), 
		Vector3(-0.105, -0.286, -0.19), Vector3(-0.064, -0.172, 0.114), Vector3(-0.064, -0.172, -0.114), 
		Vector3(-0.018, -0.172, 0.13), Vector3(-0.018, -0.172, -0.13)]}, 
	{"hull": [
		Vector3(-0.018, -0.172, 0.114), Vector3(-0.018, -0.172, -0.114), Vector3(-0.064, -0.172, 0.114), 
		Vector3(-0.064, -0.172, -0.114), Vector3(-0.042, -0.047, 0.112), Vector3(-0.042, -0.047, -0.112), 
		Vector3(-0.048, 0.306, 0.085), Vector3(-0.048, 0.306, -0.085), Vector3(-0.018, 0.308, 0.085), 
		Vector3(-0.018, 0.308, -0.085), Vector3(-0.018, 0.332, 0.082), Vector3(-0.018, 0.332, -0.082), 
		Vector3(-0.036, 0.332, 0.082), Vector3(-0.036, 0.332, -0.082), Vector3(-0.035, 0.375, 0.038), 
		Vector3(-0.035, 0.375, -0.038), Vector3(-0.018, 0.39, 0.038), Vector3(-0.018, 0.39, -0.038)]}, 
	{"drum": Vector2(0.18, 0.045), "at": Vector3(0.0, 0.36, 0.0), "rot": Vector3(0.0, 0.0, 90.0)}, 
	{"drum": Vector2(0.024, 0.522), "at": Vector3(0.0, 0.36, 0.0), "rot": Vector3(0.0, 0.0, 90.0)}, 
]

var on =  true
var spin =  0.0
var load =  0.0
var blood =  0.0

var _angle =  0.0
var _bite =  {}
var _jets: Array = []
var _jet_t =  0.0
var _wet =  0.0
var _fling_t =  0.0
var _drum: CylinderShape3D
var _open_t =  0.0
var _contact =  0.0
var _blade: Node3D
var _blood_paint: BloodPaint
var _paint_t =  0.0
var _face =  0
var _owed =  0
var _marks =  0


func floor_y() -> float:
	return FLOOR


static func still() -> ArrayMesh:
	return MachineKit.still([[MachineKit.whole(BASE, BASE_SIZE), Transform3D.IDENTITY], 
		[MachineKit.whole(BLADE, BLADE_SIZE), Transform3D(Basis.IDENTITY, HUB)]])


func _setup(id: String) -> void :
	super (id)
	for c in get_children():
		var cs =  c as CollisionShape3D
		if cs != null and cs.shape is CylinderShape3D and (cs.shape as CylinderShape3D).radius > 0.2:
			_drum = cs.shape.duplicate() as CylinderShape3D
			cs.shape = _drum
		elif c is GPUParticlesCollisionBox3D:
			(c as GPUParticlesCollisionBox3D).size = Vector3(0.404, 0.116, 0.86)
			(c as GPUParticlesCollisionBox3D).position = Vector3(0.0, -0.332, 0.0)
	_blade = Node3D.new()
	_blade.position = HUB
	add_child(_blade)
	var mi =  _layer_at(_blade, MachineKit.whole(BLADE, BLADE_SIZE))
	_blood_paint = BloodPaint.new(mi, PAINT.x, PAINT.y, true, Vector4(PAINT_R, 0.0, 0.0, 0.0))


func wash() -> void :
	blood = 0.0
	_owed = 0
	_marks = 0
	if _blood_paint != null:
		_blood_paint.wash()


func _body_mesh() -> ArrayMesh:
	return MachineKit.whole(BASE, BASE_SIZE)


func press() -> void :
	on = not on
	_sound("wpn_akm_selector", Vector3(0.0, -0.3, 0.3), 0.0, 0.8, "handling")


func restore(xf: Transform3D) -> void :
	super (xf)
	on = true
	_bite.clear()
	_jets.clear()
	_wet = 0.0


func _physics_process(dt: float) -> void :
	spin = move_toward(spin, SPIN if on else 0.0, SPIN / (SPIN_UP if on else SPIN_DOWN) * dt)
	load = move_toward(load, 0.0, dt * 3.0)
	_open_t -= dt
	_jet_t -= dt
	_jets.clear()
	if _open_t > 0.0 and spin > SPIN * OPEN_SPIN:
		_drum.radius = CORE
	elif _drum.radius < R:
		_drum.radius = minf(R, _drum.radius + CLOSE_SPEED * dt)
	if spin < SPIN * 0.12:
		return
	var k =  spin / SPIN
	var inv =  global_transform.affine_inverse()
	var size =  global_basis.get_scale().x
	var hub =  global_transform * HUB
	for rd in PropMachine.ragdolls(get_tree()):
		if not rd.is_cut() and rd.bodies.has("pelvis") and rd.body("pelvis").global_position.distance_squared_to(hub) > NEAR * NEAR * size * size:
			continue
		if not rd.is_dynamic("pelvis") and not rd.is_free("pelvis") and rd.get_parent() is Node3D and rd.on_feet:
			_graze(rd, inv, k, dt)
			continue
		for part: String in rd.bodies:
			if rd.gone_parts.has(part):
				continue
			var body =  rd.body(part)
			if body.global_position.distance_to(hub) > (R + 0.7) * size:
				continue
			_touch(rd, part, body, inv, k, dt)
	_jet(k)


func _jet(k: float) -> void :
	if _jets.is_empty() or _jet_t > 0.0:
		return
	var fx =  BloodFX.of(self)
	if fx == null:
		return
	_jet_t = JET_EVERY * randf_range(0.8, 1.2)
	var hub =  global_transform * HUB
	for i in mini(JET_MAX, _jets.size()):
		var j: Array = _jets.pop_at(randi() % _jets.size())
		var at: Vector3 = j[0]
		var out =  (at - hub).normalized()
		fx.spray.saw(at, ((j[1] as Vector3) + out * JET_OUT).normalized(), JET_LEN * k, j[2], JET)


func _graze(rd: Ragdoll, inv: Transform3D, k: float, dt: float) -> void :
	var best =  ""
	var best_gap =  CONTACT
	for part: String in rd.bodies:
		if rd.gone_parts.has(part) or rd.is_free(part):
			continue
		var l =  inv * rd.body(part).global_transform
		var half =  rd.full_box(part) * 0.5
		var c =  l.origin - HUB
		var ex =  absf(l.basis.x.x) * half.x + absf(l.basis.y.x) * half.y + absf(l.basis.z.x) * half.z
		var flat =  Vector3(0.0, c.y, c.z)
		var dir =  flat.normalized() if flat.length() > 0.01 else Vector3.UP
		var reach =  absf(l.basis.x.dot(dir)) * half.x + absf(l.basis.y.dot(dir)) * half.y + absf(l.basis.z.dot(dir)) * half.z
		var gap =  maxf(absf(c.x) - ex - HALF, flat.length() - reach - R)
		if gap < best_gap:
			best_gap = gap
			best = part
	if best == "":
		return
	var body =  rd.body(best)
	var away =  body.global_position - global_transform * HUB
	var tangent =  global_basis * Vector3.RIGHT.cross((inv.basis * away).normalized())
	_mangle(rd, best, body, body.global_position - away.normalized() * 0.05, tangent.normalized(), k, dt)


func _touch(rd: Ragdoll, part: String, body: DollPart, inv: Transform3D, k: float, dt: float) -> void :
	var l =  inv * body.global_transform
	var half =  rd.full_box(part) * 0.5
	var c =  l.origin - HUB
	var ex =  absf(l.basis.x.x) * half.x + absf(l.basis.y.x) * half.y + absf(l.basis.z.x) * half.z
	var gap =  absf(c.x) - ex - HALF
	if gap > OPEN_GAP:
		return
	var flat =  Vector3(0.0, c.y, c.z)
	var d =  flat.length()
	var dir =  flat / d if d > 0.01 else Vector3.UP
	var reach =  absf(l.basis.x.dot(dir)) * half.x + absf(l.basis.y.dot(dir)) * half.y + absf(l.basis.z.dot(dir)) * half.z
	var depth =  R - (d - reach)
	if depth < - OPEN_GAP:
		return
	_open_t = OPEN_TIME
	if depth < MIN_DEPTH or gap > 0.0:
		return
	var along =  maxf(0.0, d - reach)
	var local =  HUB + dir * minf(along + minf(maxf(depth, 0.0), reach) * 0.5, maxf(d, along))
	var at =  global_transform * local
	var tangent =  (global_basis * Vector3.RIGHT.cross(dir)).normalized()
	var sawn =  0.0
	if rd.limbs != null:
		sawn = clampf(float(rd.limbs.load_of.get(part, 0.0)) / float(DollLimbs.CAP.get(part, DollLimbs.REF_CAP)), 0.0, 1.0)
	_feel(rd, part, body, (global_basis * dir).normalized(), c.x, ex, depth - 2.0 * reach * sawn, dt)
	_drag(rd, part, body, at, tangent, k, dt)
	_mangle(rd, part, body, at, tangent, k, dt)


func _mangle(rd: Ragdoll, part: String, body: DollPart, at: Vector3, tangent: Vector3, k: float, dt: float) -> void :
	load = 1.0
	var id =  body.get_instance_id()
	var wait =  float(_bite.get(id, 0.0)) - dt
	if wait <= 0.0:
		wait = BITE_EVERY * randf_range(0.8, 1.25)
		_chew(rd, part, body, at, tangent, k)
	_bite[id] = wait
	if GameSettings.blood_on and (rd.bleeding == null or not rd.bleeding.immortal):
		_jets.append([at, tangent, body])
	var limbs =  rd.limbs
	if limbs != null:
		var cap =  float(DollLimbs.CAP.get(part, DollLimbs.REF_CAP))
		limbs.grind(part, cap * _rate(rd, part, body) * k * dt)


func _rate(rd: Ragdoll, part: String, body: DollPart) -> float:
	var s =  _section(rd, part, body)
	return _speed(part, s) / maxf(s.x, 0.02)


func _speed(part: String, s: Vector2) -> float:
	return minf(FEED, AREA_RATE / maxf(s.y, 0.02)) * (BONE_K if DollTissue.bone_radius(part) > 0.0 else 1.0)


func _section(rd: Ragdoll, part: String, body: DollPart) -> Vector2:
	var l =  global_transform.affine_inverse() * body.global_transform
	var half =  rd.full_box(part) * 0.5
	var c =  l.origin - HUB
	var flat =  Vector3(0.0, c.y, c.z)
	var dir =  flat.normalized() if flat.length() > 0.01 else Vector3.UP
	var side =  Vector3.RIGHT.cross(dir)
	var deep =  2.0 * (absf(l.basis.x.dot(dir)) * half.x + absf(l.basis.y.dot(dir)) * half.y + absf(l.basis.z.dot(dir)) * half.z)
	var wide =  2.0 * (absf(l.basis.x.dot(side)) * half.x + absf(l.basis.y.dot(side)) * half.y + absf(l.basis.z.dot(side)) * half.z)
	return Vector2(deep, wide)


func _drag(rd: Ragdoll, part: String, body: DollPart, at: Vector3, tangent: Vector3, k: float, dt: float) -> void :
	if not rd.is_dynamic(part) or body.freeze:
		return
	var arm =  at - body.global_position
	var along =  (body.linear_velocity + body.angular_velocity.cross(arm)).dot(tangent)
	var push =  minf(maxf(body.mass, 0.5) * (RIM_SPEED * k - along), RIM_FORCE * dt)
	if push <= 0.0:
		return
	body.sleeping = false
	body.apply_impulse(tangent * push, arm)
	rd.stir()


func _feel(rd: Ragdoll, part: String, body: DollPart, out: Vector3, off: float, half_x: float, over: float, dt: float) -> void :
	if not rd.is_dynamic(part) or body.freeze:
		return
	var v =  body.linear_velocity
	var m =  maxf(body.mass, 0.5)
	var cap =  RESIST * dt
	if half_x > absf(off) + HALF:
		var push =  maxf(0.0, over) * HOLD_K - v.dot(out)
		if push > 0.0:
			body.apply_central_impulse(out * m * push)
	elif absf(off) > maxf(KERF, half_x * 0.35):
		var side =  global_basis.x.normalized() * signf(off)
		var cross =  - v.dot(side)
		if cross > 0.0:
			body.apply_central_impulse(side * minf(m * cross, cap))


func _chew(rd: Ragdoll, part: String, body: DollPart, at: Vector3, tangent: Vector3, k: float) -> void :
	var b =  rd.bleeding
	if b != null and b.immortal:
		return
	_blame(body)
	blood = minf(1.0, blood + 0.035)
	var s =  randf_range(BITE.x, BITE.y) * lerpf(0.6, 1.0, k)
	var face =  (at - body.global_position)
	face = face.normalized() if face.length_squared() > 1e-05 else tangent
	var carry =  body.linear_velocity + tangent * 3.2 * k
	var cause_was =  ModScripts.cause_in("crush")
	var tear_seed =  randi()
	if not NetHistory.tore(body, at, face, s, false, carry, tear_seed):
		var resume =  randi()
		seed(tear_seed)
		BloodFX.of(self).spray.tear(body, at, face, s, false, carry, false)
		seed(resume)
	if b != null and rd.is_attached(part):
		b.hurt(part, HURT)
	ModScripts.cause_out(cause_was)
	if not rd.is_dynamic(part) or rd.on_feet:
		rd.part_hit(body, at, tangent, 14.0)


func net_bits() -> int:
	return 1 if on else 0


func net_vals() -> PackedFloat32Array:
	return PackedFloat32Array([clampf(spin / SPIN, 0.0, 1.0), clampf(load, 0.0, 1.0), blood])


func net_show(bits: int, vals: PackedFloat32Array) -> void :
	var was =  on
	on = bits & 1 != 0
	if on != was and not _first:
		_sound("wpn_akm_selector", Vector3(0.0, -0.3, 0.3), 0.0, 0.8, "handling")
	spin = vals[0] * SPIN
	load = vals[1]
	if _first:
		_owed = roundi(vals[2] * PAINT_OWED)
	blood = vals[2]
	_first = false


func _process(dt: float) -> void :
	if Net.dedicated:
		return
	_angle = fposmod(_angle + spin * dt, TAU)
	_blade.rotation = Vector3(_angle, 0.0, 0.0)
	_stain(dt)
	var k =  spin / SPIN
	_contact = lerpf(_contact, load, minf(1.0, dt * 14.0))
	_fling(dt, k)
	_loop("mach_saw_loop", k, lerpf(0.35, 1.0, k) * lerpf(1.0, 0.88, _contact), -8.0, dt)
	_loop("mach_saw_cut_loop", _contact * k, 1.0, -2.0, dt)


func _stain(dt: float) -> void :
	if not GameSettings.blood_on:
		return
	_paint_t -= dt
	if _owed > 0:
		for i in mini(_owed, 2):
			_owed -= 1
			_smear(Vector2(randf_range( - PI, PI), randf_range(0.2, R - 0.06)))
	elif load > 0.25 and spin > SPIN * 0.12 and _paint_t <= 0.0:
		_paint_t = PAINT_EVERY
		_smear(_where())
	var fx =  BloodFX.of(self)
	if fx != null:
		_blood_paint.flush(fx.time)


func _fling(dt: float, k: float) -> void :
	_wet = clampf(_wet + (_contact * k * WET_UP - WET_DRY) * dt, 0.0, 1.0)
	_fling_t -= dt
	if _wet <= 0.02 or k < 0.3 or _fling_t > 0.0 or not GameSettings.blood_on:
		return
	_fling_t = FLING_EVERY / _wet * randf_range(0.6, 1.4)
	var fx =  BloodFX.of(self)
	if fx == null:
		return
	var a =  randf() * TAU
	var radial =  Vector3(0.0, cos(a), sin(a))
	var side =  randf_range(-1.0, 1.0) * HALF
	var pos =  global_transform * (HUB + radial * (R + 0.012) + Vector3(side, 0.0, 0.0))
	var vel =  global_basis * (Vector3.RIGHT.cross(radial) * spin * R * randf_range(FLING_SPEED.x, FLING_SPEED.y)
		+ radial * randf_range(0.3, 1.2) + Vector3(signf(side) * randf_range(0.0, 0.6), 0.0, 0.0))
	fx.fling(pos, vel, BloodProps.ml_of_diameter(randf_range(FLING_D.x, FLING_D.y)) * lerpf(0.6, 1.0, _wet), self)


func _where() -> Vector2:
	var inv =  global_transform.affine_inverse()
	var hub =  global_transform * HUB
	var near =  NEAR * global_basis.get_scale().x
	var best =  0.0
	var out =  Vector2(randf_range(-0.4, 0.4), R - 0.05)
	for rd in PropMachine.ragdolls(get_tree()):
		for part: String in rd.bodies:
			if rd.gone_parts.has(part):
				continue
			var body =  rd.body(part)
			if body.global_position.distance_squared_to(hub) > near * near:
				continue
			var l =  inv * body.global_transform
			var half =  rd.full_box(part) * 0.5
			var c =  l.origin - HUB
			var ex =  absf(l.basis.x.x) * half.x + absf(l.basis.y.x) * half.y + absf(l.basis.z.x) * half.z
			if absf(c.x) - ex > HALF + PAINT_SIDE:
				continue
			var d =  Vector2(c.y, c.z).length()
			var dir =  Vector3(0.0, c.y, c.z) / maxf(d, 0.01)
			var reach =  absf(l.basis.x.dot(dir)) * half.x + absf(l.basis.y.dot(dir)) * half.y + absf(l.basis.z.dot(dir)) * half.z
			var depth =  R - (d - reach)
			if depth > best:
				best = depth
				out = Vector2(atan2(c.z, c.y), clampf(R - depth, 0.16, R - 0.04))
	return out


func _smear(at: Vector2) -> void :
	_face = 1 - _face
	_marks += 1
	var u =  ((at.x - _angle) / TAU + 0.5) * PAINT.x
	var wide =  PAINT.x * 0.07
	var rim =  R - 0.01
	_dab("smear", u + randf_range( - wide, wide), lerpf(at.y, rim, sqrt(randf())))
	if randf() < 0.3:
		_dab("smear", u + randf_range( - wide, wide), lerpf(at.y, rim, randf()))
	if _marks > PAINT_FULL:
		for i in 2:
			_dab("scrape", u + randf_range( - wide, wide), lerpf(at.y, rim, randf()))
	_dab("spatter", u + randf_range( - wide, wide), randf_range(at.y - 0.05, rim))
	if randf() < 0.35:
		_blood_paint.put("fling", _face, Vector2i(roundi(u + randf_range( - wide, wide)), roundi(randf_range(at.y - 0.03, rim - 0.12) / PAINT_R * PAINT.y)))
	if randf() < 0.3:
		_dab("specks", u + randf_range( - wide, wide) * 3.0, randf_range(0.14, rim))


func _dab(kind: String, u: float, r: float) -> void :
	_blood_paint.put_at(kind, _face, Vector2(u, r / PAINT_R * PAINT.y))
