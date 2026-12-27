

















class_name BloodSpray
extends RefCounted

const PUFF_PROCESS =  preload("res://resources/fx/shaders/puff_process.gdshader")














const ENTRY =  {
	"packets": 8, "per": 14, "fine_d": Vector2(8e-05, 0.0005), "fine_v": Vector2(3.0, 11.0), "fine_cone": 40.0, 
	"drops": 4, "d": Vector2(0.0005, 0.0015), "v": Vector2(1.5, 4.5), "cone": 35.0, 
	"big": 0, "big_d": Vector2(0.002, 0.003), "big_v": Vector2(1.0, 2.0), "big_cone": 20.0, 
	"mist": 3, "mist_size": 0.13, "mist_v": 1.4, "look": BloodDrops.SMALL, 
}
const EXIT =  {
	"packets": 18, "per": 30, "fine_d": Vector2(0.00015, 0.001), "fine_v": Vector2(5.0, 18.0), "fine_cone": 30.0, 
	"drops": 45, "d": Vector2(0.0008, 0.0045), "v": Vector2(3.0, 9.0), "cone": 22.0, 
	"big": 6, "big_d": Vector2(0.004, 0.007), "big_v": Vector2(2.5, 4.5), "big_cone": 12.0, 
	"mist": 7, "mist_size": 0.34, "mist_v": 2.5, "look": BloodDrops.BIG, 
}

const BLAST =  {
	"packets": 12, "per": 16, "fine_d": Vector2(0.00015, 0.0008), "fine_v": Vector2(2.0, 8.0), "fine_cone": 70.0, 
	"drops": 24, "d": Vector2(0.0008, 0.005), "v": Vector2(1.0, 5.0), "cone": 60.0, 
	"big": 4, "big_d": Vector2(0.004, 0.007), "big_v": Vector2(0.8, 2.5), "big_cone": 45.0, 
	"mist": 3, "mist_size": 0.2, "mist_v": 1.5, "look": BloodDrops.BIG, 
}
const STUMP =  {
	"packets": 22, "per": 26, "fine_d": Vector2(0.0002, 0.0012), "fine_v": Vector2(2.5, 9.0), "fine_cone": 80.0, 
	"drops": 60, "d": Vector2(0.001, 0.006), "v": Vector2(1.5, 6.0), "cone": 75.0, 
	"big": 10, "big_d": Vector2(0.004, 0.009), "big_v": Vector2(1.0, 3.0), "big_cone": 50.0, 
	"mist": 8, "mist_size": 0.3, "mist_v": 1.8, "look": BloodDrops.BIG, 
}
const SLASH =  {
	"packets": 7, "per": 14, "fine_d": Vector2(0.0001, 0.0006), "fine_v": Vector2(2.0, 7.0), "fine_cone": 24.0, 
	"drops": 26, "d": Vector2(0.0008, 0.0042), "v": Vector2(1.5, 5.5), "cone": 18.0, 
	"big": 5, "big_d": Vector2(0.004, 0.0065), "big_v": Vector2(1.2, 2.6), "big_cone": 12.0, 
	"mist": 2, "mist_size": 0.12, "mist_v": 1.2, "look": BloodDrops.BIG, 
}
const BLUNT =  {
	"packets": 6, "per": 12, "fine_d": Vector2(0.0001, 0.0006), "fine_v": Vector2(1.5, 5.0), "fine_cone": 70.0, 
	"drops": 22, "d": Vector2(0.0006, 0.0032), "v": Vector2(1.0, 4.0), "cone": 65.0, 
	"big": 3, "big_d": Vector2(0.0035, 0.0055), "big_v": Vector2(0.8, 2.0), "big_cone": 40.0, 
	"mist": 1, "mist_size": 0.1, "mist_v": 0.9, "look": BloodDrops.BIG, 
}
const BLUNT_WET_R =  0.07
const BLUNT_WET_K =  0.9
const BLUNT_LAC_K =  0.1
const BLUNT_MIN =  0.08
const BLUNT_BACK =  0.35
const SLASH_LEN =  0.14
const SLASH_POINTS =  3
const SLASH_ALONG =  0.85
const SLASH_OUT =  0.45
const STUMP_LIFT =  1.2



const PART_BLOOD =  {
	"head": Vector2(1.8, 1.3), "neck": Vector2(1.4, 1.4), 
	"handL": Vector2(0.6, 0.6), "handR": Vector2(0.6, 0.6), "footL": Vector2(0.6, 0.6), "footR": Vector2(0.6, 0.6), 
}



const RIFLE_POWER =  0.9
const PISTOL_POWER =  0.45
const PISTOL_EXITS =  ["neck", "head", "uarmL", "uarmR", "farmL", "farmR", "handL", "handR", 
	"thighL", "thighR", "shinL", "shinR", "footL", "footR"]
const FRAGMENT_EXITS =  ["handL", "handR", "footL", "footR"]

const BLAST_REACH =  0.3

const LEAVE =  0.004
const ROOM_SHARE =  0.5
const ROOM_MIN =  6
const GUSH_SPOTS =  5
const GUSH_R =  0.35

var fx: BloodFX
var mist: GPUParticles3D


var last_ml =  0.0
var last_drops =  0
var last_droplets =  0
var _wet =  false
var _wet_ml =  0.0
var _wet_mv =  Vector3.ZERO
var later: Array = []
static var defer =  true
const HIT_MIST =  Vector2(7.0, 5.0)
const HIT_MIST_SIZE =  Vector3(0.05, 0.28, 0.45)
static var hold =  false
static var _later_frame =  -1
static var _later_us =  0
const LATER_BUDGET_US =  1500


func _init(owner: BloodFX) -> void :
	fx = owner
	mist = FXParticles.pool(fx, "BloodMist", 384, 1.2, PUFF_PROCESS, FXParticles.puff_mesh(FXParticles.PUFF_LIT_DRAW))
	mist.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var pm =  FXParticles.process_of(mist)


	pm.set_shader_parameter("buoyancy", Vector3(0.0, -0.35, 0.0))
	pm.set_shader_parameter("drag", 4.5)
	pm.set_shader_parameter("wander", 0.12)
	FXParticles.draw_of(mist).set_shader_parameter("alpha_cut", 0.0)
	FXParticles.warm(mist)




func bullet_hit(pos: Vector3, normal: Vector3, dir: Vector3, power: float, body: Object, pellet =  false) -> void :
	var node =  body as Node3D
	if defer and hold and node != null and node.is_inside_tree():
		var inv =  node.global_transform.affine_inverse()
		later.append(_bullet_later.bind(node, inv * pos, inv.basis * normal, inv.basis * dir, power, pellet, randi()))
		return
	_bullet_now(pos, normal, dir, power, body, pellet)


func _bullet_later(body: Object, pos: Vector3, normal: Vector3, dir: Vector3, power: float, pellet: bool, spray_seed: int) -> void :
	if not is_instance_valid(body) or not (body as Node3D).is_inside_tree():
		return
	var xf =  (body as Node3D).global_transform
	var resume =  randi()
	seed(hash([spray_seed, "bullet"]))
	_bullet_now(xf * pos, xf.basis * normal, xf.basis * dir, power, body, pellet)
	seed(resume)


func _bullet_now(pos: Vector3, normal: Vector3, dir: Vector3, power: float, body: Object, pellet =  false) -> void :
	last_ml = 0.0
	last_drops = 0
	last_droplets = 0
	var d =  dir.normalized()
	var n =  normal.normalized()
	var part =  (body as DollPart).part_name if body is DollPart else ""
	var k: Vector2 = PART_BLOOD.get(part, Vector2.ONE)
	var pw =  clampf(power, 0.25, 1.8)
	var size =  pow(pw, 0.7)
	var speed =  pow(pw, 0.25)
	var carry =  _velocity(body)

	var back =  n - d
	back = back.normalized() if back.length_squared() > 0.0001 else n
	_spray(ENTRY, pos + n * LEAVE, back, n, size * k.x, speed, carry, body)
	if not exits(part, power) and not (pellet and pellet_exits(part)):
		return
	var out =  exit_of(body as CollisionObject3D, pos, d)
	if out.is_empty():
		return
	var n_out: Vector3 = out[1]
	_spray(EXIT, (out[0] as Vector3) + n_out * LEAVE, (d * 0.85 + n_out * 0.15).normalized(), n_out, 
		size * k.y, speed, carry, body)
	fx.wall_splash(out[0] as Vector3, d, size * k.y, body)


func blade_hit(pos: Vector3, normal: Vector3, dir: Vector3, power: float, body: Object, depth: float, 
		slash: bool) -> void :
	last_ml = 0.0
	last_drops = 0
	last_droplets = 0
	var n =  normal.normalized()
	var part =  (body as DollPart).part_name if body is DollPart else ""
	var k: Vector2 = PART_BLOOD.get(part, Vector2.ONE)
	var pw =  clampf(power, 0.25, 1.8)
	var size =  pow(pw, 0.7)
	var speed =  pow(pw, 0.25)
	var carry =  _velocity(body)
	if slash:
		var t =  dir - n * dir.dot(n)
		if t.length_squared() < 1e-06:
			t = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT)
		t = t.normalized()
		var axis =  (t * SLASH_ALONG + n * SLASH_OUT).normalized()
		for i in SLASH_POINTS:
			var u =  (float(i) / float(SLASH_POINTS - 1) - 0.5) * SLASH_LEN
			_spray(SLASH, pos + t * u + n * LEAVE, axis, n, size * k.x / float(SLASH_POINTS), speed, carry, body)
		return
	var d =  dir.normalized()
	var back =  n - d
	back = back.normalized() if back.length_squared() > 0.0001 else n
	_spray(ENTRY, pos + n * LEAVE, back, n, size * k.x, speed, carry, body)
	var out =  exit_of(body as CollisionObject3D, pos, d)
	if out.is_empty() or float(out[2]) > depth:
		return
	var n_out: Vector3 = out[1]
	_spray(EXIT, (out[0] as Vector3) + n_out * LEAVE, (d * 0.85 + n_out * 0.15).normalized(), n_out, 
		size * k.y, speed, carry, body)


func blunt_hit(pos: Vector3, normal: Vector3, dir: Vector3, lac: float, body: Object) -> void :
	last_ml = 0.0
	last_drops = 0
	last_droplets = 0
	var n =  normal.normalized()
	var part =  (body as DollPart).part_name if body is DollPart else ""
	var k: Vector2 = PART_BLOOD.get(part, Vector2.ONE)
	var pw =  lac * BLUNT_LAC_K + DollBleeding.wet_at(body, pos, BLUNT_WET_R) * BLUNT_WET_K
	if pw < BLUNT_MIN:
		return
	pw = clampf(pw, 0.0, 1.8)
	var axis =  (n - dir.normalized() * BLUNT_BACK).normalized()
	_spray(BLUNT, pos + n * LEAVE, axis, n, pow(pw, 0.8) * k.x, pow(pw, 0.25), _velocity(body), body)



func blast(ex: Explosion) -> void :
	DollGore.share_frames = DollGore.share
	DollGore._shared.clear()
	_blast(ex)
	DollGore.share_frames = false
	DollGore._shared.clear()


func _blast(ex: Explosion) -> void :
	var reach =  ex.tear_radius()
	if reach <= 0.0:
		return
	var near =  reach * BLAST_REACH / maxf(BLAST_REACH, ex.def.tear_reach)
	var space =  fx.get_world_3d().direct_space_state
	var seen =  {}
	var done =  {}
	for r in Explosion.query_all(space, ex.position, reach, ex._ignore):
		var part =  r.collider as DollPart
		if part == null or seen.has(part.get_instance_id()):
			continue
		seen[part.get_instance_id()] = true
		if ex.tear_at(part.global_position) <= 0.0:
			continue
		var c =  ex.cover(part)


		var s =  ex.tear_at(part.global_position, float(c.k))
		done[part.get_instance_id()] = [s if s >= 0.05 else 0.0, c]
		if s < 0.05:
			continue
		var at: Vector3 = c.point
		var face =  (ex.core() - at).normalized()
		var hurts =  part.global_position.distance_to(ex.position) <= near
		var carry =  ex.body_velocity(at, float(c.k))
		var tear_seed =  randi()
		if NetHistory.tore(part, at, face, s, hurts, carry, tear_seed):
			continue
		seed(tear_seed)
		tear(part, at, face, s, hurts, carry, false)
	var shown =  {}
	for r in Explosion.query_all(space, ex.position, ex.injury_radius(), ex._ignore):
		var part =  r.collider as DollPart
		if part == null or shown.has(part.get_instance_id()):
			continue
		shown[part.get_instance_id()] = true
		if ex.injury_at(part.global_position) <= 0.0:
			continue
		var prior: Array = done.get(part.get_instance_id(), [0.0, null])
		var c: Dictionary = prior[1] if prior[1] != null else ex.cover(part)
		var want =  minf(DollBleeding.blast_life(ex, part.global_position, float(c.k)) * DollBleeding.BLAST_SHOW, 1.0)
		var s =  want - float(prior[0])
		if s < 0.05:
			continue
		var at: Vector3 = c.point
		var face =  (ex.core() - at).normalized()
		var carry =  ex.body_velocity(at, float(c.k))
		var tear_seed =  randi()
		if NetHistory.tore(part, at, face, s, false, carry, tear_seed):
			continue
		seed(tear_seed)
		tear(part, at, face, s, false, carry, false)


func stump(at: Vector3, n: Vector3, size: float, carry: Vector3, from: Object) -> void :
	if fx._held():
		fx._pending.append(stump.bind(at, n, size, carry, from))
		return
	var after =  randi()
	var body =  from as Node3D
	if defer and body != null and body.is_inside_tree():
		var inv =  body.global_transform.affine_inverse()
		later.append(_spray_later.bind(STUMP, body, inv * (at + n * LEAVE), inv.basis * n, size, carry + Vector3.UP * STUMP_LIFT, 
			after, at + n * LEAVE, n))
	else:
		_spray(STUMP, at + n * LEAVE, n, n, size, 1.0, carry + Vector3.UP * STUMP_LIFT, from)
	seed(after)


func saw(at: Vector3, dir: Vector3, length: float, body: DollPart, spec: Dictionary = DollSaw.SPRAY) -> void :
	if fx._held():
		fx._pending.append(saw.bind(at, dir, length, body, spec))
		return
	var k: Vector2 = PART_BLOOD.get(body.part_name, Vector2.ONE)
	_spray(spec, at + dir * LEAVE, dir, dir, clampf(length / 0.14, 0.5, 1.6) * k.x, 1.0, body.linear_velocity, body)


func tear(part: DollPart, at: Vector3, face: Vector3, s: float, hurts: bool, carry: Vector3, marks_only: bool) -> void :
	if fx._held():
		fx._pending.append(tear.bind(part, at, face, s, hurts, carry, marks_only))
		return
	if hurts and not marks_only and part.ragdoll != null and part.ragdoll.limbs != null:
		part.ragdoll.limbs.blast(part.part_name, s, carry)
	var after =  randi()
	if not marks_only and GameSettings.blood_on:
		if defer:
			var inv =  part.global_transform.affine_inverse()
			later.append(_spray_later.bind(BLAST, part, inv * (at + face * LEAVE), inv.basis * face, s, carry, after, 
				at + face * LEAVE, face))
		else:
			_spray(BLAST, at + face * LEAVE, face, face, s, 1.0, carry, part)
	seed(after)

	DollWounds.blast_hit(part, at, face, s, hurts, marks_only)


func run_later(all =  false) -> void :
	var frame =  Engine.get_process_frames()
	if frame != _later_frame:
		_later_frame = frame
		_later_us = 0
	while not later.is_empty():
		if not all and not BloodFX.repeatable and _later_us >= LATER_BUDGET_US:
			return
		var t0 =  Time.get_ticks_usec()
		var c: Callable = later.pop_front()
		if c.is_valid():
			c.call()
		_later_us += Time.get_ticks_usec() - t0


func _spray_later(spec: Dictionary, body: Object, at: Vector3, axis: Vector3, size: float, carry: Vector3, spray_seed: int, 
		at_world: Vector3, n_world: Vector3) -> void :
	if not is_instance_valid(body) or not (body as Node3D).is_inside_tree():
		return
	var p =  at_world
	var n =  n_world
	if not _gone(body):
		var xf =  (body as Node3D).global_transform
		p = xf * at
		n = (xf.basis * axis).normalized()
	var resume =  randi()
	seed(hash([spray_seed, "spray"]))
	_spray(spec, p, n, n, size, 1.0, carry, body)
	seed(resume)


static func _gone(body: Object) -> bool:
	var part =  body as DollPart
	return part != null and part.ragdoll != null and part.ragdoll.gone_parts.has(part.part_name)


func burst_later(chunks: GoreChunks, rd: Ragdoll, part: String, kind: int, xf: Transform3D, push: Vector3, 
		rng: RandomNumberGenerator) -> void :
	if is_instance_valid(chunks) and is_instance_valid(rd) and chunks.is_inside_tree():
		chunks.burst(rd, part, kind, xf, push, rng)


func _gush_later(at: Vector3, ml: float, from: Object) -> void :
	_gush(at, ml, from if is_instance_valid(from) else null)





static func exit_of(co: CollisionObject3D, pos: Vector3, dir: Vector3) -> Array:
	if co == null:
		return []
	var owners =  co.get_shape_owners()
	if owners.is_empty():
		return []
	var box =  co.shape_owner_get_shape(owners[0], 0) as BoxShape3D
	if box == null:
		return []
	var xf =  co.global_transform * co.shape_owner_get_transform(owners[0])
	var inv =  xf.affine_inverse()
	var p =  inv * pos
	var d =  (inv.basis * dir).normalized()
	var half =  box.size * 0.5
	var t_out =  INF
	var axis =  -1
	for i in 3:
		if absf(d[i]) < 1e-06:
			continue
		var t =  ((half[i] if d[i] > 0.0 else - half[i]) - p[i]) / d[i]
		if t < t_out:
			t_out = t
			axis = i
	if axis < 0 or t_out <= 0.0:
		return []
	var nl =  Vector3.ZERO
	nl[axis] = signf(d[axis])
	return [xf * (p + d * t_out), (xf.basis * nl).normalized(), t_out]


static func exits(part: String, power: float) -> bool:
	if part == "":
		return false
	if power >= RIFLE_POWER:
		return true
	if power >= PISTOL_POWER:
		return part in PISTOL_EXITS
	return part in FRAGMENT_EXITS


static func exit_marks(part: String, power: float) -> bool:
	return GameSettings.gore_through and exits(part, power)


static func pellet_exits(part: String) -> bool:
	return part != "" and part in PISTOL_EXITS


static func _velocity(body: Object) -> Vector3:
	var rb =  body as RigidBody3D
	if rb == null or rb.freeze:
		return Vector3.ZERO
	return rb.linear_velocity




func _spray(spec: Dictionary, at: Vector3, axis: Vector3, n: Vector3, size: float, speed: float, 
		carry: Vector3, from: Object) -> void :
	_wet = not Waters.bodies.is_empty() and Waters.in_water(at)
	_wet_ml = 0.0
	_wet_mv = Vector3.ZERO
	var q: float = fx.quality.spray

	var vol_k =  1.0 / sqrt(q)
	var fd: Vector2 = spec.fine_d
	var fv: Vector2 = spec.fine_v
	var per =  int(spec.per)
	var packets =  _count(float(spec.packets) * size * q)
	var fit =  _fit(packets)
	var spill =  0.0
	for i in packets:
		var dd =  _diameter(fd, 1.5)
		if i >= fit:
			spill += BloodProps.ml_of_diameter(dd) * per
			continue
		var t =  log(dd / fd.x) / log(fd.y / fd.x)
		var v =  _dir(axis, float(spec.fine_cone), n) * lerpf(fv.y, fv.x, t) * randf_range(0.8, 1.15) * speed
		var ml =  BloodProps.ml_of_diameter(dd)
		_emit(at, v + carry, ml, from, per, BloodDrops.SMALL)
		last_ml += ml * per
		last_droplets += per
	var look =  int(spec.look)
	spill += _drops(int(spec.drops), spec.d, spec.v, float(spec.cone), 1.3, at, axis, n, size, speed, carry, from, q, 
		vol_k, look)
	spill += _drops(int(spec.big), spec.big_d, spec.big_v, float(spec.big_cone), 1.0, at, axis, n, size, speed, carry, 
		from, q, vol_k, look)
	if spill > 0.0:
		fx.shed(at, spill, from)
		last_ml += spill
	if _wet:
		_wet = false
		if _wet_ml > 0.0:
			WaterBlood.take(at, _wet_ml, _wet_mv / _wet_ml)
		return
	if not fx.mist_on:
		return
	_mist(spec, at, axis, n, size, speed, carry)


func mist_hit(pos: Vector3, normal: Vector3, dir: Vector3, power: float, body: Object, pellet =  false) -> void :
	var d =  dir.normalized()
	var n =  normal.normalized()
	var part =  (body as DollPart).part_name if body is DollPart else ""
	var k: Vector2 = PART_BLOOD.get(part, Vector2.ONE)
	var pw =  clampf(power, 0.25, 1.8)
	var size =  pow(pw, 0.7)
	var speed =  pow(pw, 0.25)
	var carry =  _velocity(body)
	var back =  n - d
	back = back.normalized() if back.length_squared() > 0.0001 else n
	var at =  pos + n * LEAVE
	if Waters.bodies.is_empty() or not Waters.in_water(at):
		_hit_mist(ENTRY, at, back, n, size * k.x, speed, carry)
	if not exits(part, power) and not (pellet and pellet_exits(part)):
		return
	var out =  exit_of(body as CollisionObject3D, pos, d)
	if out.is_empty():
		return
	var n_out: Vector3 = out[1]
	var at_out =  (out[0] as Vector3) + n_out * LEAVE
	if Waters.bodies.is_empty() or not Waters.in_water(at_out):
		_hit_mist(EXIT, at_out, (d * 0.85 + n_out * 0.15).normalized(), n_out, size * k.y, speed, carry)


func _mist(spec: Dictionary, at: Vector3, axis: Vector3, n: Vector3, size: float, speed: float, carry: Vector3) -> void :
	var ms: float = spec.mist_size
	var mv: float = spec.mist_v
	for i in _count(float(spec.mist) * sqrt(size)):
		var v =  _dir(axis, float(spec.fine_cone), n) * mv * randf_range(0.4, 1.3) * speed + carry * 0.5


		var tint =  Color(0.62, 0.05, 0.045, randf_range(0.35, 0.55))
		FXParticles.emit(mist, Transform3D(Basis.IDENTITY, at + v * 0.01), v, tint, 
			Color(randf_range(0.3, 0.6), ms * 0.12, ms * randf_range(0.6, 1.1) * sqrt(size), randf()), 
			FXParticles.EMIT)


func _hit_mist(spec: Dictionary, at: Vector3, axis: Vector3, n: Vector3, size: float, speed: float, carry: Vector3) -> void :
	var mv: float = spec.mist_v
	var s =  sqrt(size)
	for i in _count(HIT_MIST.x * s):
		var v =  _dir(axis, float(spec.fine_cone), n) * mv * randf_range(0.6, 2.2) * speed + carry * 0.5
		var tint =  Color(0.55, 0.035, 0.03, randf_range(0.6, 0.85))
		FXParticles.emit(mist, Transform3D(Basis.IDENTITY, at + v * 0.01), v, tint, 
			Color(randf_range(0.25, 0.5), HIT_MIST_SIZE.x * s, randf_range(HIT_MIST_SIZE.y, HIT_MIST_SIZE.z) * s, randf()), 
			FXParticles.EMIT)
	for i in _count(HIT_MIST.y * s):
		var v =  _dir(axis, float(spec.fine_cone) * 0.6, n) * mv * randf_range(2.5, 4.5) * speed + carry * 0.5
		var tint =  Color(0.5, 0.03, 0.025, randf_range(0.7, 0.9))
		FXParticles.emit(mist, Transform3D(Basis.IDENTITY, at + v * 0.01), v, tint, 
			Color(randf_range(0.15, 0.3), HIT_MIST_SIZE.x * 0.5 * s, HIT_MIST_SIZE.y * 0.6 * s, randf()), 
			FXParticles.EMIT)






func _drops(count: int, dr: Vector2, vr: Vector2, cone: float, bias: float, at: Vector3, axis: Vector3, 
		n: Vector3, size: float, speed: float, carry: Vector3, from: Object, q: float, vol_k: float, look: int) -> float:
	var want =  _count(float(count) * size * sqrt(q))
	var fit =  _fit(want)
	var spill =  0.0
	for i in want:
		var dd =  _diameter(dr, bias)
		if i >= fit:
			spill += BloodProps.ml_of_diameter(dd) * vol_k
			continue
		var t =  log(dd / dr.x) / log(dr.y / dr.x)
		var v =  _dir(axis, cone, n) * lerpf(vr.y, vr.x, t) * randf_range(0.8, 1.15) * speed
		var ml =  BloodProps.ml_of_diameter(dd) * vol_k
		_emit(at + FXParticles.unit() * 0.004, v + carry, ml, from, 1, look)
		last_ml += ml
		last_drops += 1
	return spill


func _emit(at: Vector3, v: Vector3, ml: float, from: Object, per: int, look: int) -> void :
	if _wet:
		_wet_ml += ml * per
		_wet_mv += v * ml * per
		return
	fx.drops.emit(at, v, ml, from, per, look)


func _fit(want: int) -> int:
	var room =  maxi(ROOM_MIN, int(float(fx.drops.capacity - fx.drops.count) * ROOM_SHARE))
	return want if want <= room else room


func gush(at: Vector3, ml: float, from: Object) -> void :
	if fx._held():
		fx._pending.append(gush.bind(at, ml, from))
		return
	if ml <= 0.0 or not GameSettings.blood_on:
		return
	if defer:
		later.append(_gush_later.bind(at, ml, from))
		return
	_gush(at, ml, from)


func _gush(at: Vector3, ml: float, from: Object) -> void :
	for i in GUSH_SPOTS:
		var off =  Vector2.from_angle(randf() * TAU) * GUSH_R * sqrt(randf())
		fx.shed(at + Vector3(off.x, 0.0, off.y), ml / float(GUSH_SPOTS), from)
	last_ml += ml



static func _count(x: float) -> int:
	var n =  floori(x)
	return n + (1 if randf() < x - n else 0)




static func _diameter(r: Vector2, bias: float) -> float:
	return r.x * pow(r.y / r.x, pow(randf(), bias))





static func _dir(axis: Vector3, half_deg: float, n: Vector3) -> Vector3:
	var off =  minf(absf(randfn(0.0, 0.5)), 1.0) * deg_to_rad(half_deg)
	var c =  cos(off)
	var s =  sin(off)
	var side =  axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var up =  axis.cross(side)
	var a =  randf() * TAU
	var d =  (axis * c + (side * cos(a) + up * sin(a)) * s).normalized()
	var into =  d.dot(n)
	if into < 0.15:
		d = (d + n * (0.15 - into) * 1.5).normalized()
	return d
