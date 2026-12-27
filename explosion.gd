




















class_name Explosion
extends RefCounted

const LISTENERS =  &"explosion_listeners"



const PROP_PUSH =  0.5
const PROP_LIFT =  0.5



const BODY_LIFT =  0.4
const BODY_PUSH =  Vector2(0.11, 0.24)



const SHAKE_REACH =  2.6
const SHAKE_GAIN =  0.03
const SHAKE_MAX =  0.5



const CORE_LIFT =  0.15

const GROUND_PROBE =  0.8
const MAX_BODIES =  256
const MAX_PASSES =  64

const MAX_SEE_THROUGH =  8

const ATM_KPA =  101.325
const GROUND_REFLECT =  1.8
const NEAREST =  0.05
const P_TEAR =  Vector2(122.0, 5090.0)
const P_INJURY =  Vector2(200.0, 700.0)
const TEAR_AUTO =  0.3
const AIR_RHO =  1.225
const FRAG_CD =  1.2
const FRAG_SHAPE =  0.00379
const FRAG_WOUND_J =  79.0
const FRAG_RIFLE_J =  2000.0
const FRAG_MIN_J =  2.0
const FRAG_SHOWN =  6
const FRAG_SHOWN_ALL =  36
const FRAG_INSET =  0.02
const FRAG_PER_TICK =  6

static var _z_tear =  -1.0
static var _due: Array = []
static var _drain_tree: SceneTree
static var _drain_cb =  Callable()
static var _z_injury =  -1.0

var position: Vector3
var def: ExplosionDef

var instigator: Node
static var blaming: Node = null

var normal: Vector3 = Vector3.UP


var ground: Dictionary = {}

var _space: PhysicsDirectSpaceState3D
var _ignore: Array[RID] = []
var _claimed: Dictionary = {}
var _w3 =  -1.0
var fragment_seed =  0
var ach_key =  0
var ach_gun =  false
var struck =  0
var struck_hidden =  0




static func detonate(context: Node3D, at: Vector3, explosion_def: ExplosionDef, by: Node = null, 
		ignore: Array[RID] = []) -> Explosion:
	var ex =  Explosion.new()
	ex.position = at
	ex.def = explosion_def
	ex.instigator = by
	ex._space = context.get_world_3d().direct_space_state
	ex._ignore = ignore
	ex._probe_ground()
	var fx_seed =  randi()
	ex.fragment_seed = fx_seed
	NetCombat.exploded(at, explosion_def, fx_seed)
	blaming = by
	var cause_was =  ModScripts.cause_in("blast", Blasts.id_of(explosion_def))
	var credit_was =  AchCredit.push(by, at, 0, context is LauncherGrenade) if is_instance_valid(by) or AchCredit.by == null\
	else AchCredit.keep(AchCredit.id(), AchCredit.shot, at, AchCredit.gun)
	ex.ach_key = AchCredit.shot
	ex.ach_gun = AchCredit.gun
	ex._blast()
	ModScripts.cause = "fragment"
	var held =  BloodSpray.hold
	BloodSpray.hold = true
	ex._fragments(context)
	AchCredit.pop(credit_was)
	ModScripts.cause_out(cause_was)
	blaming = null
	seed(fx_seed)
	ExplosionFX.of(context).play(ex)
	context.get_tree().call_group(LISTENERS, "on_explosion", ex)
	BloodSpray.hold = held
	if ModScripts.wants("explosion"):
		ModScripts.exploded(at, explosion_def, by)
	return ex


static func echo(context: Node3D, at: Vector3, explosion_def: ExplosionDef) -> Explosion:
	var ex =  Explosion.new()
	ex.position = at
	ex.def = explosion_def
	ex._space = context.get_world_3d().direct_space_state
	ex._probe_ground()
	return ex






func claim(receiver: Object) -> bool:
	var id =  receiver.get_instance_id()
	if _claimed.has(id):
		return false
	_claimed[id] = true
	return true



func falloff(point: Vector3) -> float:
	return clampf(1.0 - position.distance_to(point) / def.radius, 0.0, 1.0)



func core() -> Vector3:
	return position + normal * CORE_LIFT






func cover(body: CollisionObject3D) -> Dictionary:
	var to =  body.global_position
	var q =  PhysicsRayQueryParameters3D.create(core(), to)
	var skip =  _ignore.duplicate()
	for _i in range(MAX_SEE_THROUGH):
		q.exclude = skip
		var hit =  _space.intersect_ray(q)
		if hit.is_empty():
			return {"k": 1.0, "point": to}
		var c: Object = hit.collider
		if c == body:
			return {"k": 1.0, "point": hit.position}
		if not _is_loose(c):
			return {"k": def.cover_factor, "point": to}
		skip.append(hit.rid)
	return {"k": 1.0, "point": to}



func prop_velocity(point: Vector3, k: float = 1.0) -> Vector3:
	return (_away(point) + Vector3.UP * PROP_LIFT) * def.shove() * falloff(point) * k * PROP_PUSH



func body_velocity(point: Vector3, k: float = 1.0) -> Vector3:
	var d =  (_away(point) + Vector3.UP * BODY_LIFT).normalized()
	var s =  def.shove() * falloff(point) * k
	return Vector3(d.x * BODY_PUSH.x, d.y * BODY_PUSH.y, d.z * BODY_PUSH.x) * s




func damage(point: Vector3, k: float = 1.0) -> float:
	return def.power * falloff(point) * k


static func kinney_kpa(z: float) -> float:
	var a =  z / 4.5
	var b =  z / 0.048
	var c =  z / 0.32
	var d =  z / 1.35
	return ATM_KPA * 808.0 * (1.0 + a * a) / sqrt((1.0 + b * b) * (1.0 + c * c) * (1.0 + d * d))


static func z_at(kpa: float) -> float:
	var lo =  0.01
	var hi =  200.0
	for _i in 60:
		var mid =  sqrt(lo * hi)
		if kinney_kpa(mid) > kpa:
			lo = mid
		else:
			hi = mid
	return sqrt(lo * hi)


static func z_tear() -> float:
	if _z_tear < 0.0:
		_z_tear = z_at(P_TEAR.x)
	return _z_tear


static func z_injury() -> float:
	if _z_injury < 0.0:
		_z_injury = z_at(P_INJURY.x)
	return _z_injury


static func auto_charge(d: ExplosionDef) -> float:
	var r =  d.radius * maxf(TEAR_AUTO, d.tear_reach)
	return pow(r / z_tear(), 3.0) / GROUND_REFLECT


static func charge_of(d: ExplosionDef) -> float:
	var ref =  _ref_of(d)
	var own =  d.charge if d.charge > 0.0 else auto_charge(d)
	if ref == null:
		return own
	var same =  (d.charge <= 0.0 and ref.charge <= 0.0 and is_equal_approx(d.tear_reach, ref.tear_reach))\
	or (d.charge > 0.0 and is_equal_approx(d.charge, ref.charge))
	if not same:
		return own
	var w =  charge_of(ref)
	if ref.power > 0.0:
		w *= maxf(d.power, 0.0) / ref.power
	if ref.radius > 0.0:
		w *= pow(d.radius / ref.radius, 3.0)
	return w


static func _ref_of(d: ExplosionDef) -> ExplosionDef:
	if d.has_meta("base"):
		var t =  Blasts.tuned_from(d)
		if t != null and t != d:
			return t
	var root =  Blasts.builtin(Blasts.root_of(d))
	return root if root != null and root != d else null


func charge() -> float:
	return charge_of(def) * (GROUND_REFLECT if not ground.is_empty() else 1.0)


func _cube() -> float:
	if _w3 < 0.0:
		_w3 = pow(maxf(charge(), 1e-06), 1.0 / 3.0)
	return _w3


func pressure_at(point: Vector3, k: float = 1.0) -> float:
	if def.power <= 0.0:
		return 0.0
	return kinney_kpa(maxf(position.distance_to(point), NEAREST) / _cube()) * k


func injury_at(point: Vector3, k: float = 1.0) -> float:
	return maxf(pressure_at(point, k) - P_INJURY.x, 0.0) / (P_INJURY.y - P_INJURY.x)


func tear_at(point: Vector3, k: float = 1.0) -> float:
	var p =  pressure_at(point, k)
	if p <= P_TEAR.x:
		return 0.0
	return clampf(log(p / P_TEAR.x) / log(P_TEAR.y / P_TEAR.x), 0.0, 1.0)


func tear_radius() -> float:
	return z_tear() * _cube() if def.power > 0.0 else 0.0


func injury_radius() -> float:
	return z_injury() * _cube() if def.power > 0.0 else 0.0


func fragment_count() -> float:
	return maxf(def.fragments, 0) * maxf(def.fragment_yield, 0.0)


func fragment_speed_at(d: float) -> float:
	var m =  maxf(def.fragment_mass, 1e-06)
	var reach =  2.0 * m / (AIR_RHO * FRAG_CD * FRAG_SHAPE * pow(m, 2.0 / 3.0))
	var v0 =  def.fragment_speed
	var src =  _ref_of(def)
	if src != null and src.power > 0.0 and is_equal_approx(src.fragment_speed, def.fragment_speed):
		v0 *= sqrt(maxf(def.power, 0.0) / src.power)
	return v0 * exp( - d / reach)


func fragment_energy_at(d: float) -> float:
	var v =  fragment_speed_at(d)
	return 0.5 * def.fragment_mass * v * v


static func fragment_power(joules: float) -> float:
	var p =  sqrt(maxf(joules, 0.0) / FRAG_RIFLE_J)
	if joules >= FRAG_WOUND_J:
		p = clampf(p, DollAnatomy.BLUNT_POWER + 0.01, BloodSpray.PISTOL_POWER - 0.01)
	return p



func shake_at(point: Vector3) -> float:
	var reach =  maxf(1.0, def.radius * SHAKE_REACH)
	var d =  position.distance_to(point)
	if d >= reach:
		return 0.0
	var f =  1.0 - d / reach
	return minf(SHAKE_MAX, def.power * SHAKE_GAIN * f * f) * def.shake




func throw_body(rb: RigidBody3D) -> void :
	if falloff(rb.global_position) <= 0.0:
		return
	var c =  cover(rb)
	var v =  prop_velocity(rb.global_position, c.k)
	rb.apply_impulse(v * rb.mass, (c.point as Vector3) - rb.global_position)




func _probe_ground() -> void :
	var q =  PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.1, position - Vector3.UP * GROUND_PROBE)
	q.exclude = _ignore
	var hit =  _space.intersect_ray(q)
	if not hit.is_empty() and not _is_loose(hit.collider):
		ground = hit
		normal = (hit.normal as Vector3).normalized()


static func query_all(space: PhysicsDirectSpaceState3D, at: Vector3, r: float, ignore: Array[RID]) -> Array[Dictionary]:
	var sphere =  SphereShape3D.new()
	sphere.radius = r
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = sphere
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.collide_with_areas = false
	var skip =  ignore.duplicate()
	var out: Array[Dictionary] = []
	for pass_i in MAX_PASSES:
		q.exclude = skip
		var found =  space.intersect_shape(q, MAX_BODIES)
		for f in found:
			skip.append(f.rid)
			out.append(f)
		if found.size() < MAX_BODIES:
			break
	return out


func intensity() -> float:
	if def == null or not def.has_meta("base"):
		return 1.0
	var src =  Blasts.tuned_from(def)
	if src == null or src.power <= 0.0:
		return 1.0
	return pow(maxf(def.power, 0.0) / src.power, 1.0 / 3.0)


func _blast() -> void :
	var bodies: Array[Object] = []
	var seen =  {}
	for r in query_all(_space, position, maxf(def.radius, injury_radius()), _ignore):
		var c: Object = r.collider
		if c == null or seen.has(c.get_instance_id()):
			continue
		seen[c.get_instance_id()] = true
		var up =  (c as Node).get_parent() if c is Node else null
		if not (c is StaticBody3D and not c.has_method("take_explosion") and not (up != null and up.has_method("take_explosion"))):
			bodies.append(c)
	for c in bodies:

		if not is_instance_valid(c):
			continue
		var parent =  (c as Node).get_parent()
		if c.has_method("take_explosion"):
			c.take_explosion(self)
		elif parent != null and parent.has_method("take_explosion"):
			parent.take_explosion(self)
		elif c is RigidBody3D:
			throw_body(c as RigidBody3D)





func _fragments(context: Node) -> void :
	if def.fragments <= 0:
		return
	var fx =  WeaponFX.of(context)
	var from =  core()
	var src =  Blasts.tuned_from(def)
	var hurt =  def.fragment_power
	var hit_k =  def.fragment_impulse
	var kick =  def.fragment_impulse
	if src != null:
		var k =  maxf(def.power, 0.0) / src.power if src.power > 0.0 else 1.0
		hurt *= k
		hit_k *= k
		kick *= maxf(def.shove(), 0.0) / src.shove() if src.shove() > 0.0 else 1.0
	for i in range(def.fragments):
		var dir =  FXParticles.unit()
		var q =  PhysicsRayQueryParameters3D.create(from, from + dir * def.fragment_range)
		var skip =  _ignore.duplicate()
		q.exclude = skip
		var hit =  DollArmor.past(_space, q, _space.intersect_ray(q))
		while not hit.is_empty() and hit.collider is CharacterBody3D and skip.size() < _ignore.size() + 4:
			skip.append(hit.rid)
			q.exclude = skip
			hit = DollArmor.past(_space, q, _space.intersect_ray(q))
		if hit.is_empty() or hit.collider is CharacterBody3D:
			continue
		var body: Object = hit.collider
		if body is DollPart and (body as DollPart).ragdoll != null and (body as DollPart).ragdoll.is_attached((body as DollPart).part_name):
			continue
		var pos: Vector3 = hit.position
		if Match.shields(Match.peer_of(instigator), body) or NetCombat.pvp_spares(instigator, body):
			continue
		if body != null and body.has_method("take_hit"):
			if hit_k > 0.0:
				body.take_hit(pos, dir, hit_k)
		elif body is RigidBody3D:
			var rb =  body as RigidBody3D
			rb.apply_impulse(dir * kick, pos - rb.global_position)
		var pit =  def.fragment_decal if pos.distance_to(position) > def.scorch * 0.5 else 0.0
		var hit_seed =  randi() | 1
		fx.land_hit(1, body, pos, hit.normal, dir, SurfaceFX.of(body), hurt, hit_seed, pit, false, -1.0, 
			false, true)
	_strike(fx, from)


func _strike(fx: WeaponFX, from: Vector3) -> void :
	var n =  fragment_count()
	if n <= 0.0 or def.fragment_mass <= 0.0 or def.fragment_speed <= 0.0:
		return
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([fragment_seed, position])
	var peer =  Match.peer_of(instigator)
	var reach =  def.fragment_range
	var victims: Array = []
	for rd in DollLod.ragdolls:
		if not is_instance_valid(rd) or not rd.is_inside_tree() or rd.bodies.is_empty():
			continue
		var hits: Array = []
		for part: String in rd.bodies:
			if not rd.is_attached(part):
				continue
			var body: DollPart = rd.bodies[part]
			if _ignore.has(body.get_rid()) or Match.shields(peer, body) or NetCombat.pvp_spares(instigator, body):
				continue
			var box =  _box_of(body)
			if box.is_empty():
				continue
			var xf: Transform3D = box.xf
			var to =  xf.origin - from
			var d =  to.length()
			if d > reach or d < 0.001:
				continue
			if fragment_energy_at(d) < FRAG_MIN_J:
				continue
			var u =  to / d
			var area =  _seen_area(xf.basis, box.size, u)
			var lam =  n * minf(area / (d * d), PI * 2.0) / (PI * 4.0)
			for _i in _poisson(rng, lam):
				hits.append(body)
		if hits.is_empty():
			continue
		for i in range(hits.size() - 1, 0, -1):
			var j =  rng.randi_range(0, i)
			var t: DollPart = hits[i]
			hits[i] = hits[j]
			hits[j] = t
		victims.append([rd, hits, 0])
	var budget =  FRAG_SHOWN_ALL
	var more =  true
	while budget > 0 and more:
		more = false
		for v: Array in victims:
			if budget <= 0:
				break
			if int(v[2]) < mini((v[1] as Array).size(), FRAG_SHOWN):
				v[2] = int(v[2]) + 1
				budget -= 1
				more = true
	for v: Array in victims:
		var rd: Ragdoll = v[0]
		var hits: Array = v[1]
		var shown: int = v[2]
		var rays =  {}
		var open =  {}
		for i in range(shown):
			var body: DollPart = hits[i]
			var id =  body.get_instance_id()
			rays[id] = int(rays.get(id, 0)) + 1
			var aim =  _aim(from, body, rng)
			if aim.is_empty():
				continue
			_due.append([self, aim])
			if not bool(aim.covered):
				open[id] = int(open.get(id, 0)) + 1
		var extra =  {}
		for i in range(shown, hits.size()):
			var body: DollPart = hits[i]
			var id =  body.get_instance_id()
			if not rays.has(id):
				rays[id] = 1
				var box =  _box_of(body)
				if not box.is_empty():
					var c =  (box.xf as Transform3D).origin
					var armor =  DollArmor.of(body)
					if _reaches(from, body, c) and (armor == null or not armor.covers(body, c, (c - from).normalized())):
						open[id] = 1
			if rng.randf() < float(open.get(id, 0)) / float(rays[id]):
				extra[body] = int(extra.get(body, 0)) + 1
		var b =  rd.bleeding
		if b == null:
			continue
		for body: DollPart in extra:
			if is_instance_valid(body) and rd.is_attached(body.part_name):
				b.pepper(body.part_name, fragment_power(fragment_energy_at(from.distance_to(body.global_position))), extra[body])
				struck_hidden += int(extra[body])
	_drain()
	_drain_later(fx.get_tree())


func _aim(from: Vector3, body: DollPart, rng: RandomNumberGenerator) -> Dictionary:
	var box =  _box_of(body)
	if box.is_empty():
		return {}
	var xf: Transform3D = box.xf
	var size: Vector3 = box.size
	var u =  (xf.origin - from).normalized()
	var w =  Vector3.ZERO
	for i in 3:
		var ax =  xf.basis[i].normalized()
		w[i] = absf(u.dot(ax)) * size[(i + 1) % 3] * size[(i + 2) % 3]
	var pick =  rng.randf() * (w.x + w.y + w.z)
	var f =  0 if pick < w.x else (1 if pick < w.x + w.y else 2)
	var axis =  xf.basis[f].normalized()
	var face =  - axis if u.dot(axis) > 0.0 else axis
	var p =  xf.origin + face * size[f] * 0.5
	for i in 3:
		if i != f:
			p += xf.basis[i].normalized() * size[i] * rng.randf_range(-0.5, 0.5)
	var dir =  (p - from).normalized()
	var hit =  _first_hit(from, p + dir * FRAG_INSET)
	var pos =  p
	var normal =  face
	if not hit.is_empty():
		if hit.collider != body:
			return {}
		pos = hit.position
		normal = hit.normal
	var d =  from.distance_to(pos)
	var e =  fragment_energy_at(d)
	if e < FRAG_MIN_J:
		return {}
	var armor =  DollArmor.of(body)
	var inv =  body.global_transform.affine_inverse()
	return {"body": body, "pos": inv * pos, "normal": inv.basis * normal, "dir": inv.basis * dir, 
		"power": fragment_power(e), "impulse": def.fragment_mass * fragment_speed_at(d), "seed": rng.randi() | 1, 
		"covered": armor != null and armor.covers(body, pos, dir)}


func _land(aim: Dictionary) -> void :
	var o = aim.get("body")
	if not is_instance_valid(o):
		return
	var body =  o as DollPart
	if not body.is_inside_tree() or body.ragdoll == null or not body.ragdoll.is_attached(body.part_name):
		return
	var xf =  body.global_transform
	var pos: Vector3 = xf * (aim.pos as Vector3)
	var normal: Vector3 = (xf.basis * (aim.normal as Vector3)).normalized()
	var dir: Vector3 = (xf.basis * (aim.dir as Vector3)).normalized()
	var blamed =  blaming
	blaming = instigator
	var was =  ModScripts.cause_in("fragment", Blasts.id_of(def))
	var credit_was =  AchCredit.push(instigator, position, ach_key, ach_gun)
	body.take_hit(pos, dir, float(aim.impulse))
	WeaponFX.of(body).land_hit(1, body, pos, normal, dir, SurfaceFX.of(body), float(aim.power), int(aim.seed), 
		def.fragment_decal, false, -1.0, false, true)
	AchCredit.pop(credit_was)
	ModScripts.cause_out(was)
	blaming = blamed
	struck += 1


static func _drain() -> void :
	var n =  0
	while not _due.is_empty() and n < FRAG_PER_TICK:
		var it: Array = _due.pop_front()
		(it[0] as Explosion)._land(it[1])
		n += 1
	if _due.is_empty() and _drain_tree != null and _drain_cb.is_valid() and _drain_tree.physics_frame.is_connected(_drain_cb):
		_drain_tree.physics_frame.disconnect(_drain_cb)


static func _drain_later(tree: SceneTree) -> void :
	if _due.is_empty() or tree == null:
		return
	if not _drain_cb.is_valid():
		_drain_cb = func() -> void : Explosion._drain()
	if _drain_tree != null and _drain_tree != tree and _drain_tree.physics_frame.is_connected(_drain_cb):
		_drain_tree.physics_frame.disconnect(_drain_cb)
	_drain_tree = tree
	if not tree.physics_frame.is_connected(_drain_cb):
		tree.physics_frame.connect(_drain_cb)


func _reaches(from: Vector3, body: DollPart, at: Vector3) -> bool:
	var hit =  _first_hit(from, at + (at - from).normalized() * FRAG_INSET)
	return hit.is_empty() or hit.collider == body


func _first_hit(from: Vector3, to: Vector3) -> Dictionary:
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	var skip =  _ignore.duplicate()
	q.exclude = skip
	var hit =  DollArmor.past(_space, q, _space.intersect_ray(q))
	while not hit.is_empty() and hit.collider is CharacterBody3D and skip.size() < _ignore.size() + 4:
		skip.append(hit.rid)
		q.exclude = skip
		hit = DollArmor.past(_space, q, _space.intersect_ray(q))
	if not hit.is_empty() and hit.collider is CharacterBody3D:
		return {}
	return hit


static func _box_of(co: CollisionObject3D) -> Dictionary:
	var owners =  co.get_shape_owners()
	if owners.is_empty():
		return {}
	var box =  co.shape_owner_get_shape(owners[0], 0) as BoxShape3D
	if box == null:
		return {}
	return {"xf": co.global_transform * co.shape_owner_get_transform(owners[0]), "size": box.size}


static func _seen_area(b: Basis, size: Vector3, u: Vector3) -> float:
	return absf(u.dot(b.x.normalized())) * size.y * size.z + absf(u.dot(b.y.normalized())) * size.x * size.z\
	+ absf(u.dot(b.z.normalized())) * size.x * size.y


static func _poisson(rng: RandomNumberGenerator, lam: float) -> int:
	if lam <= 0.0:
		return 0
	if lam > 30.0:
		return maxi(0, roundi(rng.randfn(lam, sqrt(lam))))
	var limit =  exp( - lam)
	var k =  0
	var p =  rng.randf()
	while p > limit:
		k += 1
		p *= rng.randf()
	return k


func _away(point: Vector3) -> Vector3:
	var d =  point - position
	var dist =  d.length()

	return d / dist if dist > 0.01 else Vector3.ZERO


static func _is_loose(c: Object) -> bool:
	if c is MapBreakable:
		return not (c as MapBreakable).freeze
	return c is RigidBody3D or c is CharacterBody3D or (c != null and c.has_method("take_explosion"))
