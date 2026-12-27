












class_name ExplosionFX
extends Node3D

const GROUP =  &"explosion_fx"

const PUFF_PROCESS =  preload("res://resources/fx/shaders/puff_process.gdshader")
const SPARK_PROCESS =  preload("res://resources/fx/shaders/spark_process.gdshader")
const DEBRIS_PROCESS =  preload("res://resources/fx/shaders/debris_process.gdshader")
const FIRE_DRAW =  preload("res://resources/fx/shaders/fire_draw.gdshader")
const SHOCKWAVE =  preload("res://resources/fx/shaders/shockwave.gdshader")

const EMIT =  FXParticles.EMIT

const SCORCH_VARIANTS =  2
const MAX_SCORCH =  32

const EMBER_ENERGY =  4.0
const EMBER_TIME =  2.5
const SCORCH_DEPTH =  0.6

const LIGHT_POOL =  2


const LIGHT_SPIKE =  0.06
const LIGHT_TIME =  0.7
const HE_SPIKE =  0.022
const HE_TIME =  0.2
const HE_SPARKS =  0.3
const SMOKE_LAYERS =  2.0
const SOOT =  Color(0.07, 0.064, 0.058)
const DUST_LIGHT =  Color(0.66, 0.62, 0.56)
const SOIL =  {"grass": Color(0.27, 0.22, 0.16), "ground": Color(0.36, 0.29, 0.21), "dirt": Color(0.38, 0.3, 0.22), 
	"sand": Color(0.7, 0.62, 0.47)}

const WARM_WAIT =  600
const WARM_FRAMES =  4
const WARM_REACH =  14.0
const WARM_DEPTH =  8.0

const SHOCK_POOL =  2
const SHOCK_TIME =  0.18

const SHOCK_REACH =  0.8


const VOICE_TIME =  8.0


const DEBRIS_SOUND =  "explosion_debris"
const WET_DB =  -8.0
const WET_PITCH =  0.62
const DEBRIS_SOUND_DELAY =  0.45

var fire: GPUParticles3D
var smoke: GPUParticles3D
var dust: GPUParticles3D
var sparks: GPUParticles3D
var debris: GPUParticles3D
var cloud: GPUParticles3D
var dirt: GPUParticles3D

var _lights: Array[Dictionary] = []
var _light_next =  0
var _shocks: Array[Dictionary] = []
var _shock_next =  0
var _scorches: Array[Decal] = []
var _embers: Array[Dictionary] = []
var _scorch_tex: Array[Dictionary] = []


static func of(n: Node) -> ExplosionFX:
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as ExplosionFX
	if fx == null:
		fx = ExplosionFX.new()
		fx.name = "ExplosionFX"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


func _ready() -> void :
	add_to_group(GROUP)

	fire = FXParticles.pool(self, "Fire", 256, 1.6, PUFF_PROCESS, FXParticles.puff_mesh(FIRE_DRAW))
	_params(FXParticles.process_of(fire), {"buoyancy": Vector3(0.0, 3.0, 0.0), "drag": 5.0, "wander": 0.8})

	FXParticles.draw_of(fire).render_priority = 1

	smoke = FXParticles.pool(self, "Smoke", 384, 8.0, PUFF_PROCESS, FXParticles.puff_mesh())
	smoke.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	_params(FXParticles.process_of(smoke), {"buoyancy": Vector3(0.0, 0.55, 0.0), "drag": 1.6, "wander": 0.4})
	_params(FXParticles.draw_of(smoke), {"soft_distance": 0.8, "near_fade_start": 0.3, "near_fade_end": 1.5, "spin": 0.25})

	dust = FXParticles.pool(self, "Dust", 256, 3.5, PUFF_PROCESS, FXParticles.puff_mesh())
	dust.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	_params(FXParticles.process_of(dust), {"buoyancy": Vector3(0.0, 0.12, 0.0), "drag": 2.4, "wander": 0.3})
	_params(FXParticles.draw_of(dust), {"soft_distance": 0.4, "near_fade_start": 0.2, "near_fade_end": 1.0, "spin": 0.3})

	sparks = FXParticles.pool(self, "Sparks", 512, 1.5, SPARK_PROCESS, FXParticles.spark_mesh())
	_params(FXParticles.process_of(sparks), {"drag": 0.9, "bounce": 0.3})

	debris = FXParticles.pool(self, "Debris", 384, 3.0, DEBRIS_PROCESS, FXParticles.chip_mesh())

	cloud = FXParticles.pool(self, "Cloud", 256, 6.5, PUFF_PROCESS, FXParticles.puff_mesh())
	cloud.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	_params(FXParticles.process_of(cloud), {"buoyancy": Vector3(0.0, 0.3, 0.0), "drag": 6.0, "wander": 0.5})
	_params(FXParticles.draw_of(cloud), {"soft_distance": 0.8, "near_fade_start": 0.3, "near_fade_end": 1.5, "spin": 0.3})

	dirt = FXParticles.pool(self, "Dirt", 256, 2.6, PUFF_PROCESS, FXParticles.puff_mesh())
	dirt.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	_params(FXParticles.process_of(dirt), {"buoyancy": Vector3(0.0, -6.5, 0.0), "drag": 1.3, "wander": 0.2})
	_params(FXParticles.draw_of(dirt), {"soft_distance": 0.3, "near_fade_start": 0.2, "near_fade_end": 1.0, "spin": 0.4})

	for i in range(LIGHT_POOL):
		var l =  OmniLight3D.new()
		l.name = "FlashLight%d" % i
		l.shadow_enabled = not CompatGuard.blast_safe
		l.omni_attenuation = 1.2
		l.visible = false
		add_child(l)
		_lights.append({"light": l, "t": LIGHT_TIME, "e0": 0.0, "spike": LIGHT_SPIKE, "time": LIGHT_TIME})

	var shell =  SphereMesh.new()
	shell.radius = 1.0
	shell.height = 2.0
	shell.radial_segments = 32
	shell.rings = 16
	var shock_mat =  ShaderMaterial.new()
	shock_mat.shader = SHOCKWAVE

	shock_mat.render_priority = 2
	for i in range(SHOCK_POOL):
		var mi =  MeshInstance3D.new()
		mi.name = "Shockwave%d" % i
		mi.mesh = shell
		mi.material_override = shock_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_shocks.append({"mi": mi, "t": SHOCK_TIME, "reach": 1.0})

	for i in range(SCORCH_VARIANTS):
		_scorch_tex.append({
			"albedo": load(FXParticles.TEX + "scorch_%d_albedo.png" % i), 
			"emission": load(FXParticles.TEX + "scorch_%d_emission.png" % i), 
		})

	_warm_up()


func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		CompatGuard.blast_clear()


func _process(dt: float) -> void :
	_tick_lights(dt)
	_tick_shocks(dt)
	_tick_embers(dt)



func play(ex: Explosion, marks_only =  false) -> void :
	var d =  ex.def
	var s =  d.fireball
	var c =  ex.core()
	var n =  ex.normal
	var grounded =  not ex.ground.is_empty()
	var surface =  SurfaceFX.preset(SurfaceFX.of(ex.ground.get("collider")) if grounded else SurfaceFX.DEFAULT)
	var mark_seed =  randi()
	var wet =  Waters.depth_at(c) if not Waters.bodies.is_empty() else 0.0
	if wet > 0.3:
		if not marks_only:
			_flash(c, d.flash * 0.3, d.radius * 0.5)
			var w =  Waters.body_at(c)
			var reach =  clampf(1.0 - wet / 6.0, 0.0, 1.0)
			if w != null and reach > 0.0:
				var top =  Vector3(c.x, w.surface_y(), c.z)
				WaterFX.splash_at(self, top, 2.0 * reach * clampf(s, 0.5, 2.0), Vector3.ZERO, WaterFX.Kind.BLAST)
			_sound(ex, true)
		return
	if not marks_only:
		CompatGuard.blast_begin(get_tree())
		var soil =  _soil(ex)
		if d.fueled() >= 0.5:
			_flash(c + n * 0.4 * s, d.flash, d.radius)
			_fireball(c, n, s, grounded)
			_smoke(c, n, s, d.smoke, grounded)
			_sparks(c, n, d.sparks, grounded)
		else:
			_flash(c + n * 0.3 * s, d.flash, d.radius, HE_SPIKE, HE_TIME)
			_core(c, n, s)
			_cloud(c, n, s, d.smoke, grounded, surface, soil)
			_haze(c, n, s, d.smoke, surface, soil)
			_sparks(c, n, d.sparks * HE_SPARKS, grounded, 0.35)
			if grounded:
				_dirt_jets(c, n, s * d.debris, surface, soil)
		if grounded:
			_dust_skirt(ex.ground.position, n, s, surface, soil)
			_ground_debris(c, n, s * d.debris, surface, soil)
		if d.shockwave and not CompatGuard.blast_safe:
			_shock(c, d.radius)
		_sound(ex)
		if d.has_meta(Blasts.FX):
			for id: String in d.get_meta(Blasts.FX):
				ModFX.burst(self, id, c, n, ex.intensity())
	if grounded:
		seed(mark_seed)
		_scorch(ex)







func _fireball(c: Vector3, n: Vector3, s: float, grounded: bool) -> void :
	for i in range(3):
		FXParticles.emit(fire, Transform3D(Basis.IDENTITY, c + FXParticles.unit() * 0.1 * s), n * 0.5 + FXParticles.unit() * 0.4, 
			Color(1.3, 0, 0, 1.0), Color(randf_range(0.14, 0.22), 0.4 * s, randf_range(1.4, 1.8) * s, randf()), EMIT)
	for i in range(26):
		var u =  _outward(n, grounded)
		var v =  u * randf_range(2.0, 6.5) * s + n * randf_range(1.0, 2.6)
		FXParticles.emit(fire, Transform3D(Basis.IDENTITY, c + u * randf_range(0.0, 0.4) * s), v, 
			Color(randf_range(0.8, 1.1), 0, 0, randf_range(0.75, 1.0)), 
			Color(randf_range(0.7, 1.45), 0.3 * s, randf_range(0.9, 1.5) * s, randf()), EMIT)




func _smoke(c: Vector3, n: Vector3, s: float, amount: float, grounded: bool) -> void :
	for i in range(int(round(18 * amount / SMOKE_LAYERS))):
		var u =  _outward(n, grounded)
		var v =  u * randf_range(0.6, 2.4) * s + n * randf_range(1.2, 3.2)
		var g =  randf_range(0.035, 0.09)
		FXParticles.emit(smoke, Transform3D(Basis.IDENTITY, c + u * randf_range(0.1, 0.6) * s + n * randf_range(0.2, 1.0) * s), v, 
			Color(g, g * 0.96, g * 0.92, 1.0 - pow(1.0 - randf_range(0.5, 0.8), SMOKE_LAYERS)), 
			Color(randf_range(4.5, 7.5), 0.5 * s, randf_range(1.5, 2.6) * s, randf()), EMIT)



func _dust_skirt(at: Vector3, n: Vector3, s: float, surface: Dictionary, soil =  Color(0, 0, 0, 0)) -> void :
	var t =  n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
	var b =  n.cross(t)
	var col: Color = surface.dust_color if soil.a <= 0.0 else soil.lerp(Color(0.62, 0.58, 0.52), 0.35)
	var thick =  float(surface.dust_alpha) if soil.a <= 0.0 else 0.8
	var count =  32
	for i in range(count):
		var a =  TAU * (i + randf()) / count
		var dir =  t * cos(a) + b * sin(a)
		FXParticles.emit(dust, Transform3D(Basis.IDENTITY, at + n * 0.1 + dir * randf_range(0.2, 0.5) * s), dir * randf_range(5.0, 12.0) * s + n * randf_range(0.2, 0.8), 
			Color(col.r, col.g, col.b, randf_range(0.2, 0.38) * thick), 
			Color(randf_range(1.4, 3.0), 0.3 * s, randf_range(1.0, 1.9) * s, randf()), EMIT)



func _ground_debris(c: Vector3, n: Vector3, amount: float, surface: Dictionary, soil =  Color(0, 0, 0, 0)) -> void :
	var shape: Vector3 = surface.chip_shape if soil.a <= 0.0 else Vector3(1.0, 0.8, 0.9)
	var tint: Color = surface.chip_color if soil.a <= 0.0 else soil * 0.75
	for i in range(int(round(40 * amount))):
		var u =  FXParticles.jitter(n, 1.1)
		if u.dot(n) < 0.1:
			u = (u + n * 0.6).normalized()
		var size =  randf_range(0.008, 0.035)
		var jitter =  Vector3(randf_range(0.7, 1.3), randf_range(0.7, 1.3), randf_range(0.7, 1.3))
		var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(shape * jitter * size)
		var col =  tint * randf_range(0.6, 1.1)
		col.a = 1.0
		FXParticles.emit(debris, Transform3D(basis, c + u * 0.1), u * randf_range(4.0, 14.0), col, 
			Color(randf_range(1.5, 2.8), 0.0, randf(), 0.0), EMIT)




func _sparks(c: Vector3, n: Vector3, amount: float, grounded: bool, life =  1.0) -> void :
	for i in range(int(round(70 * amount))):
		var u =  _outward(n, grounded)
		FXParticles.emit(sparks, Transform3D(Basis.IDENTITY, c + u * 0.1), u * randf_range(8.0, 30.0) / sqrt(life), 
			Color(1, 1, 1, randf_range(0.6, 1.4)), 
			Color(randf_range(0.15, 0.9) * life, randf_range(0.002, 0.004), randf(), 0.0), EMIT)


func _core(c: Vector3, n: Vector3, s: float) -> void :
	for i in range(5):
		FXParticles.emit(fire, Transform3D(Basis.IDENTITY, c + FXParticles.unit() * 0.08 * s + n * 0.1 * s), 
			n * randf_range(0.5, 2.0) + FXParticles.unit() * randf_range(1.0, 3.0), 
			Color(1.4, 0, 0, 1.0), Color(randf_range(0.07, 0.13), 0.25 * s, randf_range(0.8, 1.3) * s, randf()), EMIT)


func _cloud(c: Vector3, n: Vector3, s: float, amount: float, grounded: bool, surface: Dictionary, soil: Color) -> void :
	var dust_col: Color = surface.dust_color if soil.a <= 0.0 else soil.lerp(DUST_LIGHT, 0.4)
	for i in range(int(round(16 * amount))):
		var u =  (_outward(n, grounded) + n * 0.35).normalized()
		var base =  dust_col.lerp(SOOT, randf_range(0.3, 0.6))
		var k =  randf_range(0.85, 1.1)
		FXParticles.emit(cloud, Transform3D(Basis.IDENTITY, c + u * randf_range(0.05, 0.25) * s), u * randf_range(4.0, 10.0) * s, 
			Color(base.r * k, base.g * k, base.b * k, randf_range(0.5, 0.75)), 
			Color(randf_range(3.0, 5.0), 0.45 * s, randf_range(0.95, 1.5) * s, randf()), EMIT)


func _haze(c: Vector3, n: Vector3, s: float, amount: float, surface: Dictionary, soil: Color) -> void :
	var dust_col: Color = surface.dust_color if soil.a <= 0.0 else soil.lerp(DUST_LIGHT, 0.5)
	var col =  dust_col.lerp(SOOT, 0.15)
	for i in range(int(round(6 * amount))):
		var u =  FXParticles.jitter(n, 0.9)
		FXParticles.emit(smoke, Transform3D(Basis.IDENTITY, c + u * randf_range(0.3, 0.9) * s), n * randf_range(0.3, 0.9) + u * 0.5, 
			Color(col.r, col.g, col.b, randf_range(0.15, 0.28)), 
			Color(randf_range(6.0, 8.0), 0.8 * s, randf_range(2.0, 2.8) * s, randf()), EMIT)


func _dirt_jets(c: Vector3, n: Vector3, s: float, surface: Dictionary, soil: Color) -> void :
	var soft =  soil.a > 0.0
	var col: Color = (soil if soft else surface.dust_color) * 0.85
	var thick =  0.8 if soft else float(surface.dust_alpha) * 0.6
	var shape: Vector3 = Vector3(1.0, 0.8, 0.9) if soft else surface.chip_shape
	var tint: Color = soil * 0.65 if soft else surface.chip_color
	var jets =  (7 if soft else 4) if s >= 0.5 else 3
	for j in range(jets):
		var dir =  FXParticles.jitter(n, 0.75)
		if dir.dot(n) < 0.45:
			dir = (dir + n * 0.8).normalized()
		var reach =  randf_range(0.7, 1.1) * sqrt(maxf(s, 0.1))
		for i in range(6):
			var t =  (i + randf()) / 6.0
			FXParticles.emit(dirt, Transform3D(Basis.IDENTITY, c + dir * 0.05), dir * lerpf(2.0, 9.5, t) * reach, 
				Color(col.r, col.g, col.b, randf_range(0.5, 0.8) * thick), 
				Color(randf_range(1.4, 2.4), 0.1 * s, lerpf(0.75, 0.3, t) * s, randf()), EMIT)
		for i in range(5 if soft else 3):
			var size =  randf_range(0.01, 0.04)
			var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(shape * size)
			var tc =  tint * randf_range(0.7, 1.1)
			tc.a = 1.0
			FXParticles.emit(debris, Transform3D(basis, c + dir * 0.1), FXParticles.jitter(dir, 0.15) * randf_range(4.0, 11.0) * reach, tc, 
				Color(randf_range(1.5, 2.6), 0.0, randf(), 0.0), EMIT)


func _soil(ex: Explosion) -> Color:
	var g: Object = ex.ground.get("collider")
	if g is Node and is_instance_valid(g):
		var key =  str((g as Node).get_meta("ground", ""))
		if SOIL.has(key):
			return SOIL[key]
	return Color(0, 0, 0, 0)



static func _outward(n: Vector3, grounded: bool) -> Vector3:
	var u =  FXParticles.unit()
	if grounded and u.dot(n) < 0.0:
		u -= 2.0 * u.dot(n) * n
	return u




func _flash(pos: Vector3, energy: float, radius: float, spike =  LIGHT_SPIKE, time =  LIGHT_TIME) -> void :
	if CompatGuard.blast_lite:
		return
	var l: Dictionary = _lights[_light_next]
	_light_next = (_light_next + 1) % LIGHT_POOL
	var light: OmniLight3D = l.light
	light.global_position = pos
	light.omni_range = radius * 2.2
	light.light_energy = energy
	light.visible = true
	l.e0 = energy
	l.t = 0.0
	l.spike = spike
	l.time = time


func _tick_lights(dt: float) -> void :
	for l in _lights:
		var time: float = l.time
		if l.t >= time:
			continue
		l.t += dt
		var t: float = l.t
		var light: OmniLight3D = l.light
		var glow =  1.0 - smoothstep(0.0, time, t)
		light.light_energy = float(l.e0) * (0.8 * exp( - t / float(l.spike)) + 0.2 * glow)
		light.light_color = Color(1.0, 0.82, 0.55).lerp(Color(1.0, 0.45, 0.15), smoothstep(0.0, 0.3 * time / LIGHT_TIME, t))
		light.visible = t < time


func _shock(c: Vector3, radius: float) -> void :
	var sh: Dictionary = _shocks[_shock_next]
	_shock_next = (_shock_next + 1) % SHOCK_POOL
	var mi: MeshInstance3D = sh.mi
	mi.global_position = c
	sh.t = 0.0
	sh.reach = radius * SHOCK_REACH
	_tick_shock(sh)
	mi.visible = true


func _tick_shocks(dt: float) -> void :
	for sh in _shocks:
		if sh.t >= SHOCK_TIME:
			continue
		sh.t += dt
		_tick_shock(sh)


func _tick_shock(sh: Dictionary) -> void :
	var mi: MeshInstance3D = sh.mi
	var k =  clampf(float(sh.t) / SHOCK_TIME, 0.0, 1.0)

	var r =  lerpf(0.3, float(sh.reach), 1.0 - pow(1.0 - k, 2.0))
	mi.scale = Vector3.ONE * r
	mi.set_instance_shader_parameter("strength", pow(1.0 - k, 1.5))
	mi.visible = k < 1.0


func _scorch(ex: Explosion) -> void :
	var size =  ex.def.scorch * randf_range(0.85, 1.15)
	if size <= 0.0:
		return
	var tex: Dictionary = _scorch_tex[randi() % _scorch_tex.size()]
	if ex.def.has_meta(Blasts.SCORCH):
		tex = {"albedo": ModAssets.texture(str(ex.def.get_meta(Blasts.SCORCH))), "emission": null}
	var dec =  Decal.new()
	dec.size = Vector3(size, SCORCH_DEPTH, size)
	dec.texture_albedo = tex.albedo
	dec.texture_emission = tex.emission
	dec.emission_energy = EMBER_ENERGY
	dec.cull_mask &= ~ (1 << (BloodFX.RENDER_LAYER - 1))
	dec.normal_fade = 0.3
	dec.upper_fade = 0.4
	dec.lower_fade = 0.4
	dec.distance_fade_enabled = true
	dec.distance_fade_begin = WeaponFX.DECAL_FADE_BEGIN * 2.0
	dec.distance_fade_length = WeaponFX.DECAL_FADE_LENGTH * 2.0

	var onto: Object = ex.ground.get("collider")
	var parent: Node = onto if (onto is Node3D and is_instance_valid(onto)) else self
	parent.add_child(dec)
	var n =  ex.normal
	var t =  n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
	dec.global_transform = Transform3D(Basis(n, randf() * TAU) * Basis(t, n, t.cross(n)), ex.ground.position)
	if FXCpuParticles.active():
		FXDecalQuad.attach(dec)
	_embers.append({"decal": dec, "t": 0.0})
	_scorches.append(dec)
	while _scorches.size() > MAX_SCORCH:

		var old = _scorches.pop_front()
		if is_instance_valid(old):
			(old as Decal).queue_free()


func clear_scorches() -> void :
	for i in _scorches.size():
		var d = _scorches[i]
		if is_instance_valid(d):
			(d as Decal).queue_free()
	_scorches.clear()
	_embers.clear()


func _tick_embers(dt: float) -> void :
	var i =  0
	while i < _embers.size():
		var e: Dictionary = _embers[i]
		e.t += dt

		if not is_instance_valid(e.decal) or e.t >= EMBER_TIME:
			if is_instance_valid(e.decal):
				(e.decal as Decal).texture_emission = null
			_embers.remove_at(i)
			continue
		var dec: Decal = e.decal
		var k: float = 1.0 - float(e.t) / EMBER_TIME

		dec.emission_energy = EMBER_ENERGY * k * k * (0.8 + 0.2 * sin(float(e.t) * 23.0))
		i += 1


func _sound(ex: Explosion, wet =  false) -> void :
	if ex.def.sound == "":
		return
	var host =  Node3D.new()
	host.name = "ExplosionVoice"
	add_child(host)
	host.global_position = ex.position
	Sfx.play_at(host, ex.def.sound, WET_DB if wet else 0.0, "explosion", WET_PITCH if wet else 1.0)
	if not ex.ground.is_empty() and not wet:

		get_tree().create_timer(DEBRIS_SOUND_DELAY).timeout.connect( func() -> void :
			if is_instance_valid(host) and host.is_inside_tree():
				Sfx.play_at(host, DEBRIS_SOUND, 0.0, "debris"))
	get_tree().create_timer(VOICE_TIME).timeout.connect(host.queue_free)




static func _params(mat: ShaderMaterial, values: Dictionary) -> void :
	for key in values:
		mat.set_shader_parameter(key, values[key])




func _warm_up() -> void :
	for p in [fire, smoke, dust, sparks, debris, cloud, dirt]:
		FXParticles.warm(p)
	var cam: Camera3D = null
	for _i in WARM_WAIT:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		cam = get_viewport().get_camera_3d()
		if cam != null and BodyWarm.running == 0:
			break
	if cam == null:
		return
	CompatGuard.blast_begin(get_tree())
	var eye =  cam.global_position
	var pools: Array[GPUParticles3D] = [fire, smoke, dust, sparks, debris, cloud, dirt]
	var wfx =  get_tree().get_first_node_in_group(WeaponFX.GROUP) as WeaponFX
	if wfx != null:
		pools.append_array([wfx.sparks, wfx.debris, wfx.puffs, wfx.glints])
	var dec =  Decal.new()
	dec.size = Vector3(WARM_REACH * 2.0, WARM_DEPTH, WARM_REACH * 2.0)
	dec.texture_albedo = _scorch_tex[0].albedo
	dec.texture_emission = _scorch_tex[0].emission
	dec.albedo_mix = 0.0
	dec.emission_energy = 0.0
	add_child(dec)
	dec.global_position = eye
	var wreck =  VehicleDamage.warm_mesh()
	add_child(wreck)
	wreck.global_position = eye - cam.global_transform.basis.z * 0.5
	var mi: MeshInstance3D = _shocks[0].mi
	if not CompatGuard.blast_safe:
		mi.global_position = eye - cam.global_transform.basis.z
		mi.scale = Vector3.ONE * 0.05
		mi.set_instance_shader_parameter("strength", 0.0)
		mi.visible = true
	var phases =  1 if CompatGuard.blast_lite else LIGHT_POOL + 1
	for phase in phases:
		for i in LIGHT_POOL:
			var l: OmniLight3D = _lights[i].light
			if _lights[i].t < _lights[i].time:
				continue
			l.visible = i < phase
			l.global_position = eye
			l.omni_range = WARM_REACH
			l.light_energy = 0.0
		for p in pools:
			if p != null:
				FXParticles.warm(p)
		for _f in WARM_FRAMES:
			await get_tree().process_frame
	for i in LIGHT_POOL:
		if _lights[i].t >= _lights[i].time:
			(_lights[i].light as OmniLight3D).visible = false
	if _shocks[0].t >= SHOCK_TIME:
		mi.visible = false
	dec.queue_free()
	wreck.queue_free()
	CompatGuard.blast_clear()
