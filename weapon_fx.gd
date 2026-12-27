

















class_name WeaponFX
extends Node3D

const GROUP =  &"weapon_fx"
const WATER_DRAG =  120.0
const WATER_SPLASH =  0.5
const TEX =  "res://resources/fx/textures/"

const SPARK_PROCESS =  preload("res://resources/fx/shaders/spark_process.gdshader")
const DEBRIS_PROCESS =  preload("res://resources/fx/shaders/debris_process.gdshader")
const PUFF_PROCESS =  preload("res://resources/fx/shaders/puff_process.gdshader")
const TRACER =  preload("res://resources/fx/shaders/tracer.gdshader")

const EMIT =  FXParticles.EMIT





const DECAL_COUNTS =  [80, 160, 320, 640]
const DECAL_COUNT_NAMES =  ["少", "中", "多", "极多"]

const HOT_ENERGY =  6.0
const HOT_TIME =  0.9
const DECAL_DEPTH =  0.1
const DECAL_FADE_BEGIN =  30.0
const DECAL_FADE_LENGTH =  12.0

const TRACER_POOL =  32


const TRACER_GAP =  1.0
const LIGHT_POOL =  6
const LIGHT_TIME =  0.08

var sparks: GPUParticles3D
var debris: GPUParticles3D
var puffs: GPUParticles3D
var glints: GPUParticles3D

var _tracers: Array[Dictionary] = []
var _lights: Array[Dictionary] = []
var _light_next =  0
var _decals: Array[Decal] = []
var _hot: Array[Dictionary] = []
var _rounds: Array[Dictionary] = []
var _decal_tex: Dictionary = {}


const ARMOR_FX =  ["armor_soft", "armor_plate", "metal"]
const ARMOR_SOUND =  ["body_hit", "melee_hit_metal", "melee_hit_metal"]


static func of(n: Node) -> WeaponFX:
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as WeaponFX
	if fx == null:
		fx = WeaponFX.new()
		fx.name = "WeaponFX"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


func _ready() -> void :
	add_to_group(GROUP)


	process_priority = 50

	sparks = FXParticles.pool(self, "Sparks", 768, 1.0, SPARK_PROCESS, FXParticles.spark_mesh())
	debris = FXParticles.pool(self, "Debris", 512, 2.0, DEBRIS_PROCESS, FXParticles.chip_mesh())
	puffs = FXParticles.pool(self, "Puffs", 512, 2.5, PUFF_PROCESS, FXParticles.puff_mesh())
	puffs.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	glints = FXParticles.pool(self, "Glints", 96, 0.2, PUFF_PROCESS, FXParticles.glint_mesh())

	var tracer_mat =  ShaderMaterial.new()
	tracer_mat.shader = TRACER
	var strip =  _strip_mesh()
	for i in range(TRACER_POOL):
		var mi =  MeshInstance3D.new()
		mi.name = "Tracer%d" % i
		mi.mesh = strip
		mi.material_override = tracer_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_tracers.append({"mi": mi, "active": false})

	for i in range(LIGHT_POOL):
		var l =  OmniLight3D.new()
		l.name = "ImpactLight%d" % i
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append({"light": l, "t": LIGHT_TIME, "e0": 0.0})

	_warm_up()


func _process(dt: float) -> void :
	_tick_rounds(dt)
	_tick_tracers(dt)
	_tick_lights(dt)
	_tick_hot(dt)








func fire_round(muzzle: Vector3, dir: Vector3, hit: Dictionary, speed: float, trail: float, 
		impulse: float, power: float, range_m: float, tracer_dist =  -1.0, hit_seed =  0, shooter =  1, 
		pellet =  false, pen =  -1.0) -> float:
	dir = dir.normalized()
	var power_in =  power
	var vk =  1.0
	if DollArmor.is_armor_hit(hit) and is_inside_tree():
		hit = DollArmor.past(get_world_3d().direct_space_state, 
			PhysicsRayQueryParameters3D.create(muzzle, muzzle + dir * range_m), hit)
	var dist =  range_m if tracer_dist < 0.0 else tracer_dist
	if not hit.is_empty():
		dist = maxf(0.0, ((hit.position as Vector3) - muzzle).dot(dir))
	var dry_from =  0.0
	var dry_to =  dist
	if not Waters.bodies.is_empty():
		var spans =  Waters.ray_under(muzzle, dir, dist)
		var under =  0.0
		var stop =  speed / WATER_DRAG
		var rounds =  WaterRounds.of(self)
		var p0 =  power
		for s in spans:
			var t0: float = s[0]
			var t1: float = s[1]
			var w: WaterBody = s[2]
			var top =  w.surface_y()
			var entry =  muzzle + dir * t0
			if t0 > 0.001 and absf(entry.y - top) < 0.03:
				WaterFX.splash_at(self, entry, WATER_SPLASH * clampf(power, 0.3, 2.0), dir, WaterFX.Kind.BULLET)
			if t0 <= 0.001:
				dry_from = t1
				dry_to = dist
			elif dry_to > t0:
				dry_to = t0
			var stopped =  under + (t1 - t0) >= stop
			var end =  t0 + (stop - under) if stopped else t1
			if rounds != null:
				rounds.trail(entry, muzzle + dir * end, p0, 1.0 - under / stop, 1.0 - (under + end - t0) / stop)
			if stopped:
				dist = end
				hit = {}
				if rounds != null:
					rounds.slug(muzzle + dir * end, dir, speed)
				break
			if t1 < dist - 0.001 and (muzzle + dir * t1).y >= top - 0.05:
				WaterFX.splash_at(self, muzzle + dir * t1, WATER_SPLASH * 0.6, dir, WaterFX.Kind.BULLET)
			under += t1 - t0
		if not hit.is_empty() and under > 0.0:
			var k =  clampf(1.0 - under / stop, 0.0, 1.0)
			power *= k * k
			impulse *= k
			vk = k
	var layers: Array = []
	if not hit.is_empty() and pen != 0.0 and is_inside_tree():
		var s =  (pen if pen > 0.0 else PhysMat.from_power(power_in)) * vk
		layers = RoundPierce.chain(get_world_3d().direct_space_state, muzzle, dir, hit, s, power, range_m, 
			Net.is_client())
	var reach =  dist
	if not layers.is_empty():
		var tail: Dictionary = (layers[-1] as Dictionary).hit
		reach = ((tail.position as Vector3) - muzzle).dot(dir) if not tail.is_empty() else range_m
	var tracer_end =  reach if dry_to >= dist - 0.001 else minf(dry_to, dist)
	if tracer_end > dry_from + 0.05 and dry_from < tracer_end:
		_spawn_tracer(muzzle + dir * dry_from, dir, tracer_end - dry_from, speed, trail, power)
	if hit.is_empty():
		return reach
	if Net.is_host() and hit_seed == 0:
		hit_seed = randi() | 1
	var first_keep =  (layers[0] as Dictionary).k_out as float if not layers.is_empty() else 0.0
	_rounds.append(_round(hit.collider, hit.position, hit.normal, muzzle, dir, speed, impulse * (1.0 - first_keep), 
		power, hit_seed, shooter, pellet, false))
	for i in layers.size():
		var layer: Dictionary = layers[i]
		var k_out: float = layer.k_out
		var layer_seed =  (hit_seed + 7919 * (2 * i + 1)) | 1 if hit_seed != 0 else 0
		if not bool(layer.flesh):
			_rounds.append(_round(layer.body, layer.exit, layer.exit_n, muzzle, dir, speed, 0.0, power * k_out, 
				layer_seed, shooter, pellet, true))
		var nh: Dictionary = layer.hit
		if nh.is_empty():
			continue
		var keep =  (layers[i + 1] as Dictionary).k_out as float if i + 1 < layers.size() else 0.0
		var next_seed =  (hit_seed + 7919 * (2 * i + 2)) | 1 if hit_seed != 0 else 0
		_rounds.append(_round(nh.collider, nh.position, nh.normal, muzzle, dir, speed, impulse * (k_out - keep), 
			power * k_out, next_seed, shooter, pellet, false))
	return reach


func _round(body: Object, pos: Vector3, normal: Vector3, muzzle: Vector3, dir: Vector3, speed: float, impulse: float, 
		power: float, hit_seed: int, shooter: int, pellet: bool, exit_only: bool) -> Dictionary:
	var r =  {
		"t": maxf(0.0, (pos - muzzle).dot(dir)) / maxf(speed, 1.0), 
		"dir": dir, 
		"impulse": impulse, 
		"power": power, 
		"surface": SurfaceFX.of(body), 
		"id": body.get_instance_id() if body != null else 0, 
		"p": pos, 
		"n": normal, 
		"seed": hit_seed, 
		"shooter": shooter, 
		"pellet": pellet, 
		"exit": exit_only, 
		"cause": ModScripts.cause, 
		"weapon": ModScripts.cause_weapon, 
		"by": AchCredit.id(), 
		"shot": AchCredit.shot, 
		"from": muzzle, 
		"gun": AchCredit.gun, 
	}
	if body is Node3D:

		var inv =  (body as Node3D).global_transform.affine_inverse()
		r.p = inv * pos
		r.n = inv.basis * normal
	return r


func _tick_rounds(dt: float) -> void :
	var i =  0
	while i < _rounds.size():
		var r: Dictionary = _rounds[i]
		r.t -= dt
		if r.t > 0.0:
			i += 1
			continue
		_rounds.remove_at(i)
		var body: Object = instance_from_id(r.id) if r.id != 0 else null
		var pos: Vector3 = r.p
		var normal: Vector3 = r.n
		if body is Node3D:
			var xf =  (body as Node3D).global_transform
			pos = xf * pos
			normal = (xf.basis * normal).normalized()
		elif r.id != 0:
			continue
		if Match.shields(int(r.shooter), body) or NetCombat.pvp_blocked(int(r.shooter), body):
			continue
		var cause_was =  ModScripts.cause_in(str(r.cause), str(r.weapon))
		var credit_was =  AchCredit.keep(int(r.by), int(r.shot), r.from, bool(r.gun))
		if bool(r.exit):
			pass
		elif body != null and body.has_method("take_round"):
			body.take_round(pos, r.dir, float(r.impulse))
		elif body != null and body.has_method("take_hit"):



			body.take_hit(pos, r.dir, float(r.impulse))
		elif body is RigidBody3D:
			var rb =  body as RigidBody3D
			rb.apply_impulse(r.dir * float(r.impulse), pos - rb.global_position)
		land_hit(int(r.shooter), body, pos, normal, r.dir, r.surface, r.power, int(r.seed), 1.0, false, -1.0, r.pellet)
		AchCredit.pop(credit_was)
		ModScripts.cause_out(cause_was)


func land_hit(shooter: int, body: Object, pos: Vector3, normal: Vector3, dir: Vector3, surface: String, power: float, 
		hit_seed: int, decal_scale =  1.0, blunt =  false, blade_depth =  -1.0, pellet =  false, fragment =  false, 
		slash =  false, fist =  false, armor_pre =  {}, pierce =  false, lac =  0.0, face =  0.0, marks =  0) -> Dictionary:
	if Match.landed(shooter, body, fragment, (blade_depth >= 0.0 and not pierce) or slash or fist):
		return {}
	var armor =  armor_pre
	if surface == "flesh" and not blunt and not pierce and Net.authority() and body is DollPart:
		var a =  DollArmor.of(body)
		if a != null:
			armor = a.decide(body as DollPart, pos, dir, power, blade_depth >= 0.0)
	elif body is PropArmor and not blunt and not pierce:
		(body as PropArmor).struck(pos, dir, power, blade_depth >= 0.0)
	var flesh =  power
	if not armor.is_empty() and int(armor.out) != DollArmor.Out.STOP:
		flesh = float(armor.power)
	if Net.is_host() and NetCombat.land(shooter, body, pos, normal, dir, surface, flesh, hit_seed, decal_scale, blunt, 
			blade_depth, pellet, fragment, slash, fist, armor, pierce, lac, face, marks):
		return armor
	if hit_seed != 0:
		seed(hit_seed)
	impact(pos, normal, dir, surface, flesh, body as Node, decal_scale, false, blunt, blade_depth, pellet, fragment, 
		slash, fist, armor, pierce, lac, face, marks)
	return armor


func _spawn_tracer(from: Vector3, dir: Vector3, dist: float, speed: float, trail: float, power: float) -> void :

	var best: Dictionary = _tracers[0]
	for tr in _tracers:
		if not tr.active:
			best = tr
			break
		if tr.t > best.t:
			best = tr
	best.active = true
	best.from = from
	best.dir = dir
	best.dist = dist
	best.speed = speed
	best.len = trail
	best.t = 0.0
	(best.mi as MeshInstance3D).set_instance_shader_parameter("energy", 3.5 * clampf(power, 0.5, 1.5))


func _tick_tracers(dt: float) -> void :
	for tr in _tracers:
		if not tr.active:
			continue
		var mi: MeshInstance3D = tr.mi
		tr.t += dt
		var head: float = tr.speed * tr.t
		var tail: float = head - tr.len
		if tail >= tr.dist:
			tr.active = false
			mi.visible = false
			continue
		var gap =  minf(TRACER_GAP, tr.dist * 0.5)
		if head <= gap:
			mi.visible = false
			continue
		var a: Vector3 = tr.from + tr.dir * clampf(tail, gap, tr.dist)
		var b: Vector3 = tr.from + tr.dir * minf(head, tr.dist)
		mi.set_instance_shader_parameter("tail", a)
		mi.set_instance_shader_parameter("head", b)
		mi.custom_aabb = AABB(a, Vector3.ZERO).expand(b).grow(0.1)
		mi.visible = true












func impact(pos: Vector3, normal: Vector3, dir: Vector3, surface: String, power: float, onto: Node = null, 
		decal_scale: float = 1.0, marks_only =  false, blunt =  false, blade_depth =  -1.0, pellet =  false, 
		fragment =  false, slash =  false, fist =  false, armor =  {}, pierce =  false, lac =  0.0, face =  0.0, 
		marks =  0) -> void :
	if surface == "flesh" and not armor.is_empty() and _armor_hit(pos, normal, dir, power, onto, armor, marks_only, 
			blade_depth >= 0.0 and not pierce):
		return
	if surface == "flesh" and pierce:
		if not marks_only:
			BloodFX.of(self).blade_hit(pos, normal, dir, power, onto, maxf(blade_depth, 0.0), false)
			DollBleeding.on_hit(onto, pos, normal, dir, power, false, maxf(blade_depth, 0.0), true)
			GoreAudio.bolt(onto as DollPart, pos, power)
		return
	if surface == "flesh" and blade_depth >= 0.0:
		var after =  randi()
		if not marks_only:
			BloodFX.of(self).blade_hit(pos, normal, dir, power, onto, blade_depth, slash)
			DollBleeding.on_hit(onto, pos, normal, - normal if slash else dir, power, false, blade_depth)
			var limbs =  DollLimbs.of(onto)
			if slash and limbs != null:
				limbs.chop((onto as DollPart).part_name, pos, dir, power, normal)
		seed(after)
		DollWounds.blade_hit(onto, pos, normal, dir, power, blade_depth, slash)
		return
	if surface == "flesh" and blunt and slash:
		var after =  randi()
		if not marks_only:
			BloodFX.of(self).blunt_hit(pos, normal, dir, lac, onto)
			DollBleeding.on_blunt(onto, pos, normal, lac, marks)
		seed(after)
		DollWounds.blunt_hit(onto, pos, normal, dir, power, lac, face)
		return
	if surface == "flesh" and blunt:
		if not marks_only:
			BloodFX.of(self).bullet_hit(pos, normal, dir, power, onto)
			DollBleeding.on_hit(onto, pos, normal, dir, power, true)
		return
	if surface == "flesh":
		var after =  randi()
		if not marks_only:
			BloodFX.of(self).bullet_hit(pos, normal, dir, power, onto, pellet)
		seed(after)


		DollWounds.bullet_hit(onto, pos, normal, dir, power, marks_only, fragment)
		return
	if onto is Vehicle and is_instance_valid(onto) and (onto as Vehicle).soft_at(pos, dir):
		surface = "fabric"
	var p =  SurfaceFX.preset(surface)
	var n =  normal.normalized()
	var d =  dir.normalized()
	var mark_seed =  randi()
	var wet =  _wet(pos + n * 0.02)
	if not marks_only and not wet:
		_impact_fx(p, pos, n, d, power, fist)
	seed(mark_seed)
	var mark =  p
	var mark_on =  onto
	if onto is Vehicle and is_instance_valid(onto):
		var part =  (onto as Vehicle).mark_node(pos, d)
		if part != null:
			mark = SurfaceFX.CAR_PAINT if surface != "fabric" else p
			mark_on = part
	var names: Array = mark.decals
	if mark_on != null and is_instance_valid(mark_on) and mark_on.has_meta("own_marks"):
		names = []
	if not names.is_empty() and decal_scale > 0.0:
		_spawn_decal(mark, names[randi() % names.size()], pos, n, mark_on, decal_scale)
	if not marks_only and not blunt:
		if wet:
			if Sfx.spaced("water_bullet", 0.03):
				Sfx.play_point(self, pos, "water_bullet", lerpf(-11.0, -3.0, clampf(power, 0.0, 1.0)), "hit")
		else:
			SurfaceAudio.bullet(self, pos, surface, power)


func _armor_hit(pos: Vector3, normal: Vector3, dir: Vector3, power: float, onto: Node, armor: Dictionary, 
		marks_only: bool, blade: bool) -> bool:
	var stop =  int(armor.out) == DollArmor.Out.STOP
	var a =  DollArmor.of(onto)
	if a == null or marks_only:
		return stop
	var piece =  a.worn(int(armor.slot))
	if piece.is_empty():
		return stop
	armor.power = power
	a.apply(armor)
	if int(armor.out) == DollArmor.Out.OPEN or int(armor.out) == DollArmor.Out.BROKEN:
		return false
	var mat =  int(ArmorKit.def(str(piece.id)).mat)
	var at =  pos - dir.normalized() * float(armor.back)
	var k =  power if stop else power * 0.5
	if not blade or mat != ArmorKit.Mat.SOFT:
		_impact_fx(SurfaceFX.preset(ARMOR_FX[mat]), at, normal, dir, k)
	if Sfx.spaced("armor_hit", 0.03):
		Sfx.play_point(self, at, ARMOR_SOUND[mat], lerpf(-12.0, -2.0, clampf(k, 0.0, 1.0)), "impact", 
			randf_range(0.9, 1.1))
	if not stop:
		return false
	var b =  DollBleeding.of(onto)
	var part =  onto as DollPart
	if b != null and b.authority and part != null:
		var base =  DollBleeding._base(part.part_name)
		var t =  float(armor.get("trauma", clampf(power, 0.0, 2.0) * DollArmor.BLUNT_K))
		b.bruise(part.part_name, DollBleeding.DAMAGE_PER_HIT * float(DollBleeding.DAMAGE.get(base, 0.6)) * t, 1.0)
		if bool(armor.get("rib", false)) and base in DollArmor.RIBS:
			b.fracture(part.part_name)
	return true


func _impact_fx(p: Dictionary, pos: Vector3, n: Vector3, d: Vector3, power: float, fist =  false) -> void :
	var refl =  (d - 2.0 * d.dot(n) * n).normalized()
	var pw =  clampf(power, 0.35, 2.0)
	var at =  pos + n * 0.012

	var glint: float = 0.0 if fist else float(p.glint)
	if glint > 0.0:
		var g =  sqrt(glint)
		FXParticles.emit(glints, Transform3D(Basis.IDENTITY, at), Vector3.ZERO, 
			Color(1.0, 0.82, 0.55, glint * pw), Color(0.07, 0.06 * g, 0.12 * g, randf()), EMIT)
	var light: float = 0.0 if fist else float(p.light)
	if light > 0.0:
		_flash_light(at + n * 0.15, light * pw, Color(1.0, 0.72, 0.42), 2.5)


	var spark_axis =  refl.lerp(n, 0.35).normalized()
	for i in range(0 if fist else FXParticles.roll(p.sparks, pw)):
		var v =  FXParticles.jitter(spark_axis, 0.55) * randf_range(p.spark_speed.x, p.spark_speed.y)
		if v.dot(n) < 0.0:
			v -= 2.0 * v.dot(n) * n
		FXParticles.emit(sparks, Transform3D(Basis.IDENTITY, at), v, Color(1, 1, 1, randf_range(0.6, 1.25)), 
			Color(randf_range(p.spark_life.x, p.spark_life.y), randf_range(0.0012, 0.0024), randf(), 0.0), EMIT)


	var shape: Vector3 = p.chip_shape
	var chip_color: Color = p.chip_color
	for i in range(FXParticles.roll(p.chips, pw)):
		var cdir =  (n + refl * 0.55 + FXParticles.unit() * 0.8).normalized()
		if cdir.dot(n) < 0.15:
			cdir = (cdir + n * 0.6).normalized()
		var s: float = randf_range(p.chip_size.x, p.chip_size.y)
		var jitter =  Vector3(randf_range(0.7, 1.3), randf_range(0.7, 1.3), randf_range(0.7, 1.3))
		var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(shape * jitter * s)
		var tint =  chip_color * randf_range(0.75, 1.2)
		tint.a = 1.0
		FXParticles.emit(debris, Transform3D(basis, at), cdir * randf_range(p.chip_speed.x, p.chip_speed.y) * sqrt(pw), 
			tint, Color(randf_range(p.chip_life.x, p.chip_life.y), 0.0, randf(), 0.0), EMIT)


	var dust: Color = p.dust_color
	var ds: float = p.dust_size
	var da: float = p.dust_alpha
	for i in range(int(p.jets)):
		var v =  (n + refl * 0.45 + FXParticles.unit() * 0.3).normalized() * randf_range(1.2, 2.6) * sqrt(pw)
		FXParticles.emit(puffs, Transform3D(Basis.IDENTITY, at), v, Color(dust.r, dust.g, dust.b, da * randf_range(0.7, 1.0)), 
			Color(randf_range(0.35, 0.6), 0.015 * ds, randf_range(0.07, 0.13) * ds * sqrt(pw), randf()), EMIT)
	for i in range(int(p.clouds)):
		var v =  n * randf_range(0.12, 0.45) + FXParticles.unit() * 0.18
		var tint =  dust * randf_range(0.9, 1.05)
		FXParticles.emit(puffs, Transform3D(Basis.IDENTITY, at + FXParticles.unit() * 0.02), v, Color(tint.r, tint.g, tint.b, da * 0.4), 
			Color(randf_range(0.8, 1.4), 0.03 * ds, randf_range(0.14, 0.24) * ds * sqrt(pw), randf()), EMIT)


static func _wet(p: Vector3) -> bool:
	return not Waters.bodies.is_empty() and Waters.in_water(p)



func muzzle_smoke(pos: Vector3, dir: Vector3, carry: Vector3, amount: float) -> void :
	if _wet(pos):
		return
	for i in range(int(round(randf_range(1.5, 3.0) * clampf(amount, 0.3, 2.0)))):
		var v =  dir * randf_range(0.6, 2.0) + FXParticles.unit() * 0.25 + Vector3(0.0, 0.12, 0.0) + carry
		FXParticles.emit(puffs, Transform3D(Basis.IDENTITY, pos + dir * randf_range(0.02, 0.1)), v, 
			Color(0.8, 0.79, 0.77, randf_range(0.12, 0.22)), 
			Color(randf_range(0.55, 1.0), 0.02, randf_range(0.1, 0.18) * amount, randf()), EMIT)



func wisp(pos: Vector3, carry: Vector3, strength: float) -> void :
	if _wet(pos):
		return
	var v =  Vector3(0.0, randf_range(0.15, 0.35), 0.0) + carry + FXParticles.unit() * 0.04
	FXParticles.emit(puffs, Transform3D(Basis.IDENTITY, pos), v, Color(0.85, 0.85, 0.85, 0.07 * clampf(strength, 0.0, 1.0)), 
		Color(randf_range(0.8, 1.4), 0.012, randf_range(0.05, 0.09), randf()), EMIT)



func muzzle_sparks(pos: Vector3, dir: Vector3, carry: Vector3, count: int) -> void :
	if _wet(pos):
		return
	for i in range(count):
		var v =  FXParticles.jitter(dir, 0.18) * randf_range(8.0, 20.0) + carry
		FXParticles.emit(sparks, Transform3D(Basis.IDENTITY, pos), v, Color(1, 1, 1, randf_range(0.35, 0.7)), 
			Color(randf_range(0.04, 0.12), randf_range(0.0008, 0.0015), randf(), 0.0), EMIT)



func eject_puff(pos: Vector3, dir: Vector3, carry: Vector3) -> void :
	if _wet(pos):
		return
	FXParticles.emit(puffs, Transform3D(Basis.IDENTITY, pos), dir * randf_range(0.3, 0.7) + carry, 
		Color(0.8, 0.79, 0.77, 0.09), Color(randf_range(0.35, 0.6), 0.01, 0.06, randf()), EMIT)


func _spawn_decal(p: Dictionary, key: String, pos: Vector3, n: Vector3, onto: Node, scale: float) -> void :
	var tex =  _textures(key)
	var dec =  Decal.new()


	var s: float = randf_range(p.decal_size.x, p.decal_size.y) * scale * GameSettings.mark_size
	dec.size = Vector3(s, DECAL_DEPTH, s)
	dec.texture_albedo = tex.albedo
	dec.texture_normal = tex.get("normal")
	dec.texture_orm = tex.get("orm")


	dec.normal_fade = 0.35
	dec.distance_fade_enabled = true
	dec.distance_fade_begin = DECAL_FADE_BEGIN
	dec.distance_fade_length = DECAL_FADE_LENGTH
	if bool(p.decal_hot) and tex.has("emission"):
		dec.texture_emission = tex.emission
		dec.emission_energy = HOT_ENERGY
		_hot.append({"decal": dec, "t": 0.0})
	var parent: Node = onto if (onto is Node3D and is_instance_valid(onto)) else self
	parent.add_child(dec)

	var t =  n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var basis =  Basis(n, randf() * TAU) * Basis(t, n, t.cross(n))
	dec.global_transform = Transform3D(basis, pos)
	if FXCpuParticles.active():
		FXDecalQuad.attach(dec)
	_decals.append(dec)
	var cap: int = DECAL_COUNTS[clampi(GameSettings.mark_count, 0, DECAL_COUNTS.size() - 1)]
	while _decals.size() > cap:

		var old = _decals.pop_front()
		if is_instance_valid(old):
			(old as Decal).queue_free()


func clear_decals() -> void :
	StuckBolts.clear_world()
	for d in _decals:
		if is_instance_valid(d):
			(d as Decal).queue_free()
	_decals.clear()
	_hot.clear()


func _textures(key: String) -> Dictionary:
	if not _decal_tex.has(key):
		var t =  {}
		for m in ["albedo", "normal", "orm", "emission"]:
			var path =  TEX + "%s_%s.png" % [key, m]
			if ResourceLoader.exists(path):
				t[m] = load(path)
		_decal_tex[key] = t
	return _decal_tex[key]


func _flash_light(pos: Vector3, energy: float, color: Color, reach: float) -> void :
	var l: Dictionary = _lights[_light_next]
	_light_next = (_light_next + 1) % LIGHT_POOL
	var light: OmniLight3D = l.light
	light.global_position = pos
	light.light_color = color
	light.omni_range = reach
	light.light_energy = energy
	light.visible = true
	l.e0 = energy
	l.t = 0.0


func _tick_lights(dt: float) -> void :
	for l in _lights:
		if l.t >= LIGHT_TIME:
			continue
		l.t += dt
		var k =  clampf(1.0 - l.t / LIGHT_TIME, 0.0, 1.0)
		var light: OmniLight3D = l.light
		light.light_energy = l.e0 * k * k
		light.visible = k > 0.0


func _tick_hot(dt: float) -> void :
	var i =  0
	while i < _hot.size():
		var h: Dictionary = _hot[i]
		h.t += dt



		if not is_instance_valid(h.decal) or h.t >= HOT_TIME:
			if is_instance_valid(h.decal):
				(h.decal as Decal).emission_energy = 0.0
				(h.decal as Decal).texture_emission = null
			_hot.remove_at(i)
			continue
		var dec: Decal = h.decal
		var k: float = 1.0 - float(h.t) / HOT_TIME
		dec.emission_energy = HOT_ENERGY * k * k * k
		i += 1





func _strip_mesh() -> Mesh:
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 2, 1, 3])
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh




func _warm_up() -> void :
	var away =  Vector3(0.0, -200.0, 0.0)
	var clear =  Color(0, 0, 0, 0)
	FXParticles.emit(sparks, Transform3D(Basis.IDENTITY, away), Vector3.ZERO, clear, Color(0.05, 0.001, 0.0, 0.0), EMIT)
	FXParticles.emit(debris, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), away), Vector3.ZERO, clear, Color(0.05, 0.0, 0.0, 0.0), EMIT)
	FXParticles.emit(puffs, Transform3D(Basis.IDENTITY, away), Vector3.ZERO, clear, Color(0.05, 0.01, 0.01, 0.0), EMIT)
	FXParticles.emit(glints, Transform3D(Basis.IDENTITY, away), Vector3.ZERO, clear, Color(0.05, 0.01, 0.01, 0.0), EMIT)
	var warm: Array[Node] = []
	for key in ["hole_concrete_0", "hole_concrete_1", "hole_concrete_2", "hole_wood_0", "hole_wood_1", "hole_metal_0", "hole_metal_1", 
			"hole_car_0", "hole_car_1"]:
		var tex =  _textures(key)
		var dec =  Decal.new()
		dec.size = Vector3(0.01, 0.01, 0.01)
		dec.texture_albedo = tex.get("albedo")
		dec.texture_normal = tex.get("normal")
		dec.texture_orm = tex.get("orm")
		dec.texture_emission = tex.get("emission")
		dec.position = away
		add_child(dec)
		warm.append(dec)
	await get_tree().process_frame
	await get_tree().process_frame
	for n in warm:
		n.queue_free()
