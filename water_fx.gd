class_name WaterFX
extends Node3D

enum Kind{BODY, BULLET, BLAST, STEP, EXIT}

const GROUP =  "water_fx"
const FOAM_MIN =  0.3
const SOUND_MIN =  0.25
const SOUND_MID =  0.6
const SOUND_BIG =  1.25
const RING_PER_SPEED =  0.185
const BULLET_RING =  0.55
const STEP_RING =  0.3
const BLAST_RINGS =  3
const BLAST_GAP =  0.22
const SIM_R =  0.25
const SIM_R_K =  0.25
const SIM_DEPTH =  0.02
const SIM_DEPTH_K =  0.08
const MIST_SHADER =  preload("res://resources/fx/shaders/water_hit.gdshader")
const HITS =  32
const PER_MIST =  8
const HIT_SPAN =  2.6
const STEEP_LO =  25.0
const STEEP_HI =  65.0
const LIFT_DRAG =  1.4
const G =  9.8

var _hit_o =  PackedVector4Array()
var _hit_d =  PackedVector4Array()
var _hit_f =  PackedVector4Array()
var _hit_end =  PackedFloat32Array()
var _mist: MultiMeshInstance3D
var _mist_mat: ShaderMaterial
var _now =  0.0
var _rng =  RandomNumberGenerator.new()


static func of(n: Node) -> WaterFX:
	if DisplayServer.get_name() == "headless" or n == null or n.get_tree() == null:
		return null
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as WaterFX
	if fx == null:
		fx = WaterFX.new()
		fx.name = "WaterFX"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


static func splash_at(n: Node, pos: Vector3, strength: float, along =  Vector3.ZERO, kind =  Kind.BODY, ring =  -1.0) -> void :
	var w =  surface_of(n, pos)
	if w == null:
		return
	strength = clampf(strength, 0.0, 2.0)
	if ring < 0.0:
		ring = ring_for(strength, along, kind)
	var at =  Vector3(pos.x, w.surface_y(), pos.z)
	match kind:
		Kind.BLAST:
			for i in BLAST_RINGS:
				w.ripple(at, 1.0, BLAST_GAP * i)
			w.foam(at, strength * 1.6)
		_:
			var sim =  WaterSim.of(w) if (kind == Kind.BODY or kind == Kind.EXIT) and WaterSim.covers(w) else null
			if sim != null:
				sim.impulse(at, SIM_R + SIM_R_K * strength, SIM_DEPTH + SIM_DEPTH_K * ring)
			else:
				w.ripple(at, ring)
			if kind != Kind.BULLET and kind != Kind.STEP and strength >= FOAM_MIN:
				w.foam(at, strength * (0.6 if kind == Kind.EXIT else 1.0))
	var fx =  of(n)
	if fx != null:
		if kind == Kind.BULLET:
			fx._bullet(w, at, strength, along)
		fx._sound(at, strength, kind, along)


static func ring_for(strength: float, along: Vector3, kind: Kind) -> float:
	match kind:
		Kind.BULLET:
			return BULLET_RING * clampf(strength / 0.5, 0.6, 1.6)
		Kind.STEP:
			return clampf(STEP_RING * strength / 0.25, 0.1, 0.5)
		Kind.BLAST:
			return 1.0
	if along.length() > 0.01:
		return clampf(RING_PER_SPEED * along.length(), 0.0, 1.0)
	return clampf(0.2 + strength * 0.4, 0.0, 1.0)


static func surface_of(n: Node, pos: Vector3) -> WaterBody:
	var w =  Waters.body_at(pos - Vector3(0.0, 0.05, 0.0), 0.3)
	if w == null or absf(pos.y - w.surface_y()) > 0.35:
		return null
	if n == null or not n.is_inside_tree() or not (n is Node3D):
		return w
	var q =  PhysicsPointQueryParameters3D.new()
	q.position = Vector3(pos.x, w.surface_y() + 0.03, pos.z)
	q.collision_mask = 1
	q.collide_with_areas = false
	for hit in (n as Node3D).get_world_3d().direct_space_state.intersect_point(q, 4):
		if hit.collider is StaticBody3D:
			return null
	return w


func _ready() -> void :
	add_to_group(GROUP)
	set_process(false)


func _build() -> void :
	for arr: PackedVector4Array in [_hit_o, _hit_d, _hit_f]:
		arr.resize(HITS)
	for i in HITS:
		_hit_o[i] = Vector4(0.0, -10000.0, 0.0, -10000.0)
	_hit_end.resize(HITS)
	_hit_end.fill(-1.0)
	var puff =  SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 14
	puff.rings = 7
	_mist_mat = ShaderMaterial.new()
	_mist_mat.shader = MIST_SHADER
	_mist_mat.render_priority = 10
	_mist_mat.set_shader_parameter("wave_tex", WaterBody.WAVE_TEX)
	_mist_mat.set_shader_parameter("per", PER_MIST)
	var count =  HITS * PER_MIST
	var mm =  MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = puff
	mm.instance_count = count
	var buf =  PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0])
	while buf.size() < count * 12:
		buf.append_array(buf)
	buf.resize(count * 12)
	mm.buffer = buf
	_mist = MultiMeshInstance3D.new()
	_mist.name = "HitMist"
	_mist.multimesh = mm
	_mist.material_override = _mist_mat
	_mist.top_level = true
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mist.custom_aabb = AABB(Vector3(-10000.0, -10000.0, -10000.0), Vector3(20000.0, 20000.0, 20000.0))
	_mist.visible = false
	add_child(_mist)
	_mist.global_transform = Transform3D.IDENTITY
	_upload()


func _upload() -> void :
	_mist_mat.set_shader_parameter("hit_o", _hit_o)
	_mist_mat.set_shader_parameter("hit_d", _hit_d)
	_mist_mat.set_shader_parameter("hit_f", _hit_f)
	_mist_mat.set_shader_parameter("now", _now)


static func steepness(along: Vector3) -> float:
	var d =  along.normalized() if along.length() > 0.01 else Vector3.DOWN
	return smoothstep(deg_to_rad(STEEP_LO), deg_to_rad(STEEP_HI), asin(clampf( - d.y, 0.0, 1.0)))


static func apex(v: float, b: float) -> float:
	return v / b - G / (b * b) * log(1.0 + b * v / G)


static func launch_speed(h: float, b: float) -> float:
	var v =  sqrt(2.0 * G * maxf(h, 0.01))
	for _i in 8:
		var e =  apex(v, b) - h
		var de =  1.0 / b - G / (b * (G + b * v))
		v = maxf(v - e / maxf(de, 0.0001), 0.1)
	return v


static func land_time(vy: float, drag: float) -> float:
	var t =  2.0 * vy / G
	for _i in 6:
		var e =  exp( - drag * t)
		var y =  (vy + G / drag) * (1.0 - e) / drag - G * t / drag
		var dy =  (vy + G / drag) * e - G / drag
		if absf(dy) < 0.0001:
			break
		t -= y / dy
	return maxf(t, 0.05)


func _bullet(w: WaterBody, at: Vector3, k: float, along: Vector3) -> void :
	if _mist == null:
		_build()
	var d =  along.normalized() if along.length() > 0.01 else Vector3.DOWN
	var flat =  Vector2(d.x, d.z)
	var fwd =  flat.normalized() if flat.length() > 0.001 else Vector2(1.0, 0.0)
	fwd = fwd.rotated(_rng.randf_range(-0.2, 0.2))
	var steep =  steepness(d)
	var slot =  0
	var least =  INF
	for i in HITS:
		var left =  _hit_end[i] - _now
		if left < least:
			least = left
			slot = i
	var fw3 =  Vector3(fwd.x, 0.0, fwd.y)
	var tilt =  lerpf(0.8, 0.05, steep) + _rng.randf_range(-0.08, 0.08)
	var axis =  (Vector3.UP * cos(tilt) + fw3 * sin(tilt)).normalized()
	var h =  (0.25 + 1.5 * k) * _rng.randf_range(0.85, 1.15)
	var vmax =  launch_speed(h, LIFT_DRAG)
	_hit_o[slot] = Vector4(at.x, at.y, at.z, _now)
	_hit_d[slot] = Vector4(axis.x, axis.y, axis.z, k)
	_hit_f[slot] = Vector4(fwd.x, fwd.y, steep, vmax)
	_hit_end[slot] = _now + HIT_SPAN
	_upload()
	_mist.visible = true
	if w != null:
		var v_lean =  vmax * 0.6
		var tl =  land_time(v_lean * axis.y, LIFT_DRAG)
		var reach =  fw3 * v_lean * sin(tilt) * (1.0 - exp( - LIFT_DRAG * tl)) / LIFT_DRAG
		if reach.length() > 0.08:
			w.ripple(at + reach, 0.16 + 0.2 * k, tl)
		w.foam(at + fw3 * (1.0 - steep) * 0.15 * h, 0.12 + 0.3 * k)
	set_process(true)


func _process(dt: float) -> void :
	_now += dt
	_mist_mat.set_shader_parameter("now", _now)
	for i in HITS:
		if _hit_end[i] > _now:
			return
	_mist.visible = false
	set_process(false)


func _sound(pos: Vector3, k: float, kind: Kind, along: Vector3) -> void :
	match kind:
		Kind.BULLET:
			if not Sfx.spaced("water_bullet", 0.02):
				return
			var steep =  absf(along.normalized().y) if along.length() > 0.01 else 1.0
			var db =  lerpf(-2.0, 4.0, clampf(k / 0.6, 0.0, 1.0)) - 3.0 * (1.0 - steep)
			Sfx.play_point(self, pos, "water_bullet", db, "hit")
		Kind.BODY:
			if k < SOUND_MIN:
				return
			var id =  "water_enter_small" if k < SOUND_MID else ("water_enter_mid" if k < SOUND_BIG else "water_enter_big")
			Sfx.play_point(self, pos, id, lerpf(-6.0, 0.0, clampf(k / 1.2, 0.0, 1.0)), "body")
		Kind.EXIT:
			if k < SOUND_MIN or not Sfx.spaced("water_exit", 0.3):
				return
			Sfx.play_point(self, pos, "water_exit", lerpf(-12.0, -3.0, clampf(k / 1.2, 0.0, 1.0)), "body")
