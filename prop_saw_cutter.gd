class_name PropSawCutter
extends PropMachine

const KIND =  "saw_cutter"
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
const CUT_SPIN =  0.25
const DRAG_DOWN =  0.18
const FEED =  0.3
const AREA_RATE =  0.085
const BONE_K =  0.6
const ARMOR_K =  0.5
const ENTER_MAX =  0.09
const BITE_EVERY =  0.11
const IDLE =  0.4
const KICK_AFTER =  0.3
const KICK_RAMP =  0.25
const KICK_FORCE =  1500.0
const KICK_SPEED =  2.5
const KICK_MASS =  30.0
const KICK_OUT =  0.65
const KICK_SIDE =  1.0
const KICK_FLAT =  0.08
const KICK_LIFT =  0.25
const IDLE_LOAD =  0.3
const RIM_FORCE =  25.0
const RIM_SPEED =  5.0
const HURT =  0.45
const NICK_POWER =  0.5
const FALL_DEPTH =  0.03
const NEAR =  2.6
const STAND_NEAR =  1.2
const STAND_OPEN =  0.22
const CLOSE_SPEED =  0.5
const PAINT =  Vector2i(1536, 176)
const PAINT_R =  0.53
const PAINT_EVERY =  0.08
const PAINT_SIDE =  0.03
const PAINT_OWED =  45.0
const PAINT_FULL =  24

const SHAPES =  PropShredder.SHAPES

var on =  true
var spin =  0.0
var load =  0.0
var blood =  0.0

var _angle =  0.0
var _bite =  {}
var _cuts =  {}
var _drum: CylinderShape3D
var _stand: Array[Shape3D] = []
var _contact =  0.0
var _blade: Node3D
var _blood_paint: BloodPaint
var _paint_t =  0.0
var _face =  0
var _owed =  0
var _marks =  0


func floor_y() -> float:
	return FLOOR


static func register() -> void :
	MapProp.KINDS[KIND] = {"name": "粉碎器", "mass": 600.0, "surface": "metal", "build": KIND, "shapes": SHAPES}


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
		elif cs != null and cs.shape is ConvexPolygonShape3D:
			_stand.append(cs.shape)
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
	_release()


func _exit_tree() -> void :
	_release()


func _release() -> void :
	for c: SawCut in _cuts.values():
		c.drop(self)
	_cuts.clear()


func _physics_process(dt: float) -> void :
	var top =  SPIN * (1.0 - DRAG_DOWN * load) if on else 0.0
	spin = move_toward(spin, top, SPIN / (SPIN_UP if on else SPIN_DOWN) * dt)
	load = move_toward(load, 0.0, dt * 3.0)
	_open(dt)
	var k =  spin / SPIN
	var live =  spin > SPIN * CUT_SPIN
	if not live and _cuts.is_empty():
		return
	var size =  global_basis.get_scale().x
	var hub =  global_transform * HUB
	var axis =  global_basis.x.normalized()
	var r =  R * size
	var seen =  {}
	for rd in PropMachine.ragdolls(get_tree()):
		if rd.bleeding != null and rd.bleeding.immortal:
			continue
		if not rd.is_cut() and rd.bodies.has("pelvis") and rd.body("pelvis").global_position.distance_squared_to(hub) > NEAR * NEAR * size * size:
			continue
		for part: String in rd.bodies:
			if rd.gone_parts.has(part):
				continue
			var body =  rd.body(part)
			var id =  body.get_instance_id()
			var to =  body.global_position - hub
			var reach =  rd.full_box(part).length() * 0.5
			if not _cuts.has(id) and (absf(to.dot(axis)) > reach or to.length() > r + reach + SawCut.LEAVE_GAP):
				continue
			seen[id] = true
			_work(rd, part, body, id, hub, axis, r, size, k, live, dt)
	for id: int in _cuts.keys():
		var c: SawCut = _cuts[id]
		if not c.alive() or not seen.has(id):
			c.drop(self)
			_cuts.erase(id)
			_bite.erase(id)


func _work(rd: Ragdoll, part: String, body: DollPart, id: int, hub: Vector3, axis: Vector3, r: float, size: float, k: float, live: bool, 
		dt: float) -> void :
	var c: SawCut = _cuts.get(id)
	if c == null:
		if not live:
			return
		c = SawCut.new(rd, part)
		if not c.look(hub, axis, r, HALF * size):
			return
		if c.depth_now() > ENTER_MAX * size:
			if not c.in_kerf():
				return
			c.seat()
		_cuts[id] = c
	elif not c.look(hub, axis, r, HALF * size):
		c.gone_t += dt
		if c.gone_t > SawCut.LEAVE_TIME:
			c.drop(self)
			_cuts.erase(id)
		return
	c.gone_t = 0.0
	if not live and not c.engaged():
		c.drop(self)
		_cuts.erase(id)
		return
	if c._d < r or c.hard:
		c.scan()
	var feed =  0.0
	if live and (c.fresh > 0 or c.hard):
		feed = minf(FEED, AREA_RATE / maxf(c.length, 0.02)) * size * k
		if c.bone:
			feed *= BONE_K
		if c.hard:
			feed *= ARMOR_K
	c.hold(self, HUB, size, feed * dt, HALF, _stand)
	c.wall(axis, dt)
	if not live or not c.touching():
		return
	c.idle += dt
	var limbs =  rd.limbs
	if limbs != null and limbs.active():
		for s in c.finished():
			s.tries += 1
			var plane =  c.kerf_plane(s, s.hub, s.axis)
			if limbs.saw_split(s.part, s.id, plane[0], plane[1]):
				c.idle = 0.0
				return
	if c.idle > KICK_AFTER:
		_kick(c, body, hub, axis, k, dt)
	if c.fresh == 0 and not c.hard:
		return
	load = maxf(load, 1.0 if c.idle < IDLE else IDLE_LOAD)
	if c.fresh == 0:
		return
	_drag(c, body, k, dt)
	for line: Array in c.advance():
		c.idle = 0.0
		var s: SawCut.Solid = line[0]
		var bite_seed =  randi()
		if not NetHistory.sawed(rd.body(s.part), s.id, line[1], line[2], s.bone, bite_seed):
			DollSaw.bite(rd, s.part, s.id, line[1], line[2], s.bone, bite_seed, false)
	if not is_instance_valid(body) or rd.gone_parts.has(part):
		return
	if c.idle > IDLE:
		return
	var wait =  float(_bite.get(id, 0.0)) - dt
	if wait <= 0.0:
		wait = BITE_EVERY * randf_range(0.8, 1.25)
		_chew(c, body, k)
	_bite[id] = wait


func _kick(c: SawCut, body: DollPart, hub: Vector3, axis: Vector3, k: float, dt: float) -> void :
	if not c.rd.is_dynamic(c.part) or body.freeze:
		return
	if c.rd.grip_part != "" or c.rd.gib_grip != "" or not c.rd.nails.is_empty():
		c.idle = minf(c.idle, KICK_AFTER)
		return
	var away =  c.away(hub, axis)
	var long =  c.idle - KICK_AFTER - KICK_RAMP
	var dir =  (away * KICK_OUT + axis.cross(away) * (1.0 - KICK_OUT)).normalized()
	if away.y < 0.0:
		var flat =  body.global_position - hub
		flat -= axis * flat.dot(axis)
		flat.y = 0.0
		if flat.length() < KICK_FLAT:
			flat = c.rd.body(c.rd.piece_root(c.part)).global_position - hub
			flat -= axis * flat.dot(axis)
			flat.y = 0.0
		dir = (flat.normalized() + Vector3.UP * KICK_LIFT).normalized()
	if long > KICK_SIDE:
		var off =  axis.dot(c.rd.body(c.rd.piece_root(c.part)).global_position - hub)
		dir = (dir + axis * (1.0 if off > 0.0 else -1.0)).normalized()
	var ramp =  (clampf((c.idle - KICK_AFTER) / KICK_RAMP, 0.0, 1.0) + clampf(long, 0.0, 1.0)) * k
	var push =  minf(KICK_FORCE * ramp * dt, maxf(0.0, KICK_SPEED - body.linear_velocity.dot(dir)) * KICK_MASS)
	if push <= 0.0:
		return
	body.sleeping = false
	body.apply_central_impulse(dir * push)
	c.rd.stir()
	load = maxf(load, IDLE_LOAD)


func _drag(c: SawCut, body: DollPart, k: float, dt: float) -> void :
	if not c.rd.is_dynamic(c.part) or body.freeze:
		return
	var arm =  c.at - body.global_position
	var along =  (body.linear_velocity + body.angular_velocity.cross(arm)).dot(c.exit_dir)
	var push =  minf(maxf(body.mass, 0.5) * (RIM_SPEED * k - along), RIM_FORCE * dt)
	if push <= 0.0:
		return
	body.sleeping = false
	body.apply_impulse(c.exit_dir * push, arm)
	c.rd.stir()


func _chew(c: SawCut, body: DollPart, k: float) -> void :
	var rd =  c.rd
	_blame(body)
	blood = minf(1.0, blood + 0.035)
	var b =  rd.bleeding
	var cause_was =  ModScripts.cause_in("crush")
	if b != null:
		b.open(c.part, c.exit_at, c.exit_dir, NICK_POWER * k)
		if c.bone and c.depth_now() > 0.02:
			b.fracture(c.part)
		if rd.is_attached(c.part):
			b.hurt(c.part, HURT)
	ModScripts.cause_out(cause_was)
	if not rd.is_dynamic(c.part) or rd.on_feet:
		rd.part_hit(body, c.at, c.exit_dir, 14.0)
		var ctrl =  b.controller if b != null else null
		if ctrl != null and c.deep + c.depth_now() > FALL_DEPTH and not rd.is_dynamic(c.part):
			ctrl.knock_down()


func _open(dt: float) -> void :
	var want =  R
	if spin > SPIN * CUT_SPIN:
		var hub =  global_transform * HUB
		var near =  STAND_NEAR * global_basis.get_scale().x
		for rd in PropMachine.ragdolls(get_tree()):
			if rd.bleeding != null and rd.bleeding.immortal:
				continue
			if rd.on_feet and not rd.is_dynamic("pelvis") and rd.get_parent() is Node3D:
				var to =  (rd.get_parent() as Node3D).global_position - hub
				to.y = 0.0
				if to.length() < near:
					want = R - STAND_OPEN
					break
	if want < _drum.radius:
		_drum.radius = want
	elif _drum.radius < want:
		_drum.radius = minf(want, _drum.radius + CLOSE_SPEED * dt)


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
	if replica():
		_open(dt)
	var k =  spin / SPIN
	_contact = lerpf(_contact, load, minf(1.0, dt * 14.0))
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
			var axis_l =  (l.basis.inverse() * Vector3.RIGHT).normalized()
			var f =  SawCut.frame(axis_l)
			var b =  SawCut.box_of(body)
			var poly =  SawCut.section(b[0], b[1], [], l.affine_inverse() * HUB, axis_l, f[0], f[1])
			if poly.size() < 3:
				continue
			var d =  SawCut.reach(poly)
			var mid =  Vector2.ZERO
			for q in poly:
				mid += q
			mid /= poly.size()
			var dir =  (l.basis * ((f[0] as Vector3) * mid.x + (f[1] as Vector3) * mid.y)).normalized()
			var depth =  R - d
			if depth > best:
				best = depth
				out = Vector2(atan2(dir.z, dir.y), clampf(R - depth, 0.16, R - 0.04))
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
