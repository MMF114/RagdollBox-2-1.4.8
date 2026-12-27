class_name ToolFX
extends Node3D

const GROUP =  &"tool_fx"
const BEAM_SHADER =  preload("res://resources/fx/shaders/tool_beam.gdshader")
const DISSOLVE_SHADER =  preload("res://resources/fx/shaders/tool_dissolve.gdshader")
const RIM_SHADER =  preload("res://resources/fx/shaders/tool_freeze_rim.gdshader")
const EMIT =  FXParticles.EMIT
const BODY_SHADERS =  ["body_part.gdshader", "body_part_intact.gdshader", "body_part_head.gdshader", "maw.gdshader"]

enum {SPAWN, DELETE, DRAG}

const BEAM_POOL =  6
const BEAM_SEGMENTS =  96
const BEAM_SPEED =  340.0
const BEAM_HOLD =  0.045
const BEAM_DECAY =  0.18
const LIGHT_POOL =  10
const SAMPLES =  160

const CORE =  [Color(0.84, 0.93, 1.0), Color(1.0, 0.9, 0.76), Color(0.86, 1.0, 0.97)]
const GLOW =  [Color(0.26, 0.55, 1.0), Color(1.0, 0.34, 0.07), Color(0.1, 0.85, 0.72)]
const EDGE_HOT =  [Color(0.8, 0.92, 1.0), Color(1.0, 0.84, 0.55)]
const EDGE_COOL =  [Color(0.12, 0.38, 1.0), Color(1.0, 0.2, 0.02)]
const LIGHT =  [Color(0.52, 0.72, 1.0), Color(1.0, 0.52, 0.22), Color(0.35, 1.0, 0.85)]
const ICE =  Color(0.62, 0.86, 1.0)
const THAW =  Color(1.0, 0.74, 0.4)
const RIM_TIME =  0.7
const FREEZE_DB =  -6.0
const THAW_DB =  -8.0
const EDGE_ENERGY =  [4.5, 7.0]
const SPREAD =  [1.9, 2.1]
const TIME_MIN =  [0.55, 0.5]
const TIME_MAX =  [1.1, 1.1]
const SPAWN_DB =  -11.0
const BURN_DB =  -9.0

var _beams: Array[Dictionary] = []
var _lights: Array[Dictionary] = []
var _light_next =  0
var _jobs: Array[Dictionary] = []
var _converted =  {}
var _samples =  {}
var _hidden: ShaderMaterial
var _rims: Array[Dictionary] = []


static func of(n: Node) -> ToolFX:
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as ToolFX
	if fx == null:
		fx = ToolFX.new()
		fx.name = "ToolFX"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


func _ready() -> void :
	add_to_group(GROUP)
	process_priority = 60
	var mat =  ShaderMaterial.new()
	mat.shader = BEAM_SHADER
	var strip =  _strip_mesh()
	for i in range(BEAM_POOL):
		var mi =  MeshInstance3D.new()
		mi.name = "Beam%d" % i
		mi.mesh = strip
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_beams.append({"mi": mi, "active": false, "t": 0.0})
	for i in range(LIGHT_POOL):
		var l =  OmniLight3D.new()
		l.name = "ToolLight%d" % i
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append({"light": l, "t": 1.0, "life": 1.0, "e0": 0.0})
	var hide =  Shader.new()
	hide.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() { discard; }\n"
	_hidden = ShaderMaterial.new()
	_hidden.shader = hide
	_warm_up()


func _warm_up() -> void :
	var away =  Vector3(0.0, -200.0, 0.0)
	var box =  MeshInstance3D.new()
	var bm =  BoxMesh.new()
	bm.size = Vector3.ONE * 0.01
	box.mesh = bm
	box.material_override = _new_dissolve()
	box.position = away
	add_child(box)
	var b: Dictionary = _beams[0]
	(b.mi as MeshInstance3D).visible = true
	b.from = away
	b.to = away + Vector3.FORWARD
	_place_beam(b, 1.0, 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	box.queue_free()
	if not b.active:
		(b.mi as MeshInstance3D).visible = false


func _process(dt: float) -> void :
	_tick_beams(dt)
	_tick_jobs(dt)
	_tick_lights(dt)
	_tick_rims(dt)


func beam(source: Node3D, to: Vector3, kind: int, arrive: Callable = Callable()) -> void :
	var best: Dictionary = _beams[0]
	for b in _beams:
		if not b.active:
			best = b
			break
		if b.t > best.t:
			best = b
	var from =  source.global_position
	best.active = true
	best.source = source
	best.from = from
	best.to = to
	best.kind = kind
	best.t = 0.0
	best.travel = maxf(from.distance_to(to) / BEAM_SPEED, 0.012)
	best.arrived = false
	best.since = 0.0
	best.arrive = arrive
	var mi: MeshInstance3D = best.mi
	mi.set_instance_shader_parameter("core_color", CORE[kind])
	mi.set_instance_shader_parameter("glow_color", GLOW[kind])
	_place_beam(best, 0.0, 1.0)
	mi.visible = true
	flash(from, LIGHT[kind], 2.2, 2.4, 0.14)


func _tick_beams(dt: float) -> void :
	for b in _beams:
		if not b.active:
			continue
		b.t += dt
		if is_instance_valid(b.source):
			b.from = (b.source as Node3D).global_position
		var reach =  clampf(b.t / float(b.travel), 0.0, 1.0)
		var fade =  1.0
		if reach >= 1.0 and not b.arrived:
			b.arrived = true
			_land(b.to, b.from, int(b.kind))
			var cb: Callable = b.arrive
			if cb.is_valid():
				cb.call()
		if b.arrived:
			b.since += dt
			var over: float = b.since - BEAM_HOLD
			if over > 0.0:
				fade = exp(-3.0 * over / BEAM_DECAY)
			if over > BEAM_DECAY:
				b.active = false
				(b.mi as MeshInstance3D).visible = false
				continue
		_place_beam(b, reach, fade)


func _place_beam(b: Dictionary, reach: float, fade: float) -> void :
	var mi: MeshInstance3D = b.mi
	var a: Vector3 = b.from
	var z: Vector3 = b.to
	mi.set_instance_shader_parameter("tail", a)
	mi.set_instance_shader_parameter("head", z)
	mi.set_instance_shader_parameter("reach", reach)
	mi.set_instance_shader_parameter("fade", fade)
	mi.set_instance_shader_parameter("seed", randf())
	mi.custom_aabb = AABB(a, Vector3.ZERO).expand(z).grow(0.3)


func _land(at: Vector3, from: Vector3, kind: int) -> void :
	var wfx =  WeaponFX.of(self)
	var back =  (from - at).normalized()
	var p =  at + back * 0.02
	var c: Color = CORE[kind]
	FXParticles.emit(wfx.glints, Transform3D(Basis.IDENTITY, p), Vector3.ZERO, 
		Color(c.r, c.g, c.b, 1.4), Color(0.12, 0.05, 0.16, randf()), EMIT)
	flash(p + back * 0.12, LIGHT[kind], 3.0, 3.0, 0.16)
	for i in range(6 if kind == DELETE else 3):
		var v =  FXParticles.jitter(back, 0.9) * randf_range(1.5, 4.5)
		FXParticles.emit(wfx.sparks, Transform3D(Basis.IDENTITY, p), v, Color(1, 1, 1, randf_range(0.5, 1.0)), 
			Color(randf_range(0.12, 0.35), randf_range(0.0007, 0.0013), randf(), 0.0), EMIT)


func muzzle(at: Vector3, dir: Vector3, carry: Vector3, kind: int) -> void :
	var wfx =  WeaponFX.of(self)
	for i in range(3):
		var v =  FXParticles.jitter(dir, 0.35) * randf_range(2.0, 5.0) + carry
		FXParticles.emit(wfx.sparks, Transform3D(Basis.IDENTITY, at), v, Color(1, 1, 1, randf_range(0.3, 0.6)), 
			Color(randf_range(0.04, 0.1), randf_range(0.0005, 0.0009), randf(), 0.0), EMIT)
	FXParticles.emit(wfx.puffs, Transform3D(Basis.IDENTITY, at), dir * 0.25 + carry + Vector3(0.0, 0.08, 0.0), 
		Color(0.75, 0.78, 0.82, 0.05 if kind == SPAWN else 0.08), 
		Color(randf_range(0.4, 0.7), 0.008, 0.05, randf()), EMIT)


func flash(pos: Vector3, color: Color, energy: float, reach: float, life: float) -> void :
	var l: Dictionary = _lights[_light_next]
	_light_next = (_light_next + 1) % LIGHT_POOL
	var light: OmniLight3D = l.light
	light.global_position = pos
	light.light_color = color
	light.omni_range = reach
	light.omni_attenuation = 1.6
	light.light_energy = energy
	light.visible = true
	l.e0 = energy
	l.t = 0.0
	l.life = life
	l.follow = null


func _tick_lights(dt: float) -> void :
	for l in _lights:
		if l.t >= l.life:
			continue
		l.t += dt
		var k =  clampf(1.0 - float(l.t) / float(l.life), 0.0, 1.0)
		var light: OmniLight3D = l.light
		light.light_energy = float(l.e0) * k * k
		light.visible = k > 0.0


func grab_burst(at: Vector3, from: Vector3) -> void :
	_land(at, from, DRAG)


func freeze(at: Vector3, on: bool, target: Node3D = null) -> void :
	var c =  ICE if on else THAW
	var wfx =  WeaponFX.of(self)
	flash(at, c, 4.0 if on else 2.6, 3.4, 0.3 if on else 0.2)
	FXParticles.emit(wfx.glints, Transform3D(Basis.IDENTITY, at), Vector3.ZERO, 
		Color(c.r, c.g, c.b, 1.6), Color(0.16, 0.06, 0.2, randf()), EMIT)
	for i in range(14 if on else 7):
		var a =  TAU * (float(i) + randf() * 0.5) / (14.0 if on else 7.0)
		var v =  Vector3(cos(a), randf_range(-0.35, 0.6), sin(a)).normalized() * randf_range(1.2, 3.2)
		FXParticles.emit(wfx.sparks, Transform3D(Basis.IDENTITY, at), v, Color(1, 1, 1, randf_range(0.5, 1.0)), 
			Color(randf_range(0.1, 0.3), randf_range(0.0006, 0.0011), randf(), 0.0), EMIT)
	Sfx.play_point(self, at, "tool_freeze" if on else "tool_unfreeze", FREEZE_DB if on else THAW_DB, "tool")
	if target == null:
		target = _target_at(at)
	if target != null:
		_rim(target, c)


func _target_at(at: Vector3) -> Node3D:
	var shape =  SphereShape3D.new()
	shape.radius = 0.06
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, at)
	for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if h.collider is DollPart or h.collider is RigidBody3D:
			return h.collider as Node3D
	return null


func _rim(target: Node3D, c: Color) -> void :
	var meshes: Array = []
	if target is DollPart:
		var part =  target as DollPart
		if part.ragdoll != null and part.ragdoll.avatar != null:
			var mi =  part.ragdoll.avatar.part(part.part_name)
			if mi != null:
				meshes.append(mi)
	else:
		meshes = target.find_children("*", "MeshInstance3D", true, false)
	for n in meshes:
		var mi =  n as MeshInstance3D
		if mi == null or not mi.visible or mi.has_meta(BloodMeshStains.META):
			continue
		var old =  -1
		for i in _rims.size():
			if _rims[i].mi == mi:
				old = i
		var m =  ShaderMaterial.new()
		m.shader = RIM_SHADER
		m.set_shader_parameter("tint", c)
		if old >= 0:
			_rims[old].mat = m
			_rims[old].t = 0.0
		else:
			_rims.append({"mi": mi, "mat": m, "t": 0.0, "was": mi.material_overlay})
		mi.material_overlay = m


func _tick_rims(dt: float) -> void :
	var i =  0
	while i < _rims.size():
		var r: Dictionary = _rims[i]
		r.t += dt
		var mi = r.mi
		if not is_instance_valid(mi):
			_rims.remove_at(i)
			continue
		var k =  clampf(1.0 - float(r.t) / RIM_TIME, 0.0, 1.0)
		if k <= 0.0:
			(mi as MeshInstance3D).material_overlay = r.was
			_rims.remove_at(i)
			continue
		(r.mat as ShaderMaterial).set_shader_parameter("amount", k * k)
		i += 1




func materialize(node: Node3D, origin: Vector3) -> void :
	if node == null or not is_instance_valid(node):
		return
	var job =  _job(node, origin, SPAWN, false)
	Sfx.play_point(self, node.global_position, "tool_spawn", SPAWN_DB, "tool")
	if node is RigidBody3D and not node.has_meta("net_replica"):
		var rb =  node as RigidBody3D
		rb.freeze = true
		job.body = rb
	_jobs.append(job)


func dematerialize(node: Node3D, origin: Vector3) -> void :
	if node == null or not is_instance_valid(node):
		return
	var i =  0
	while i < _jobs.size():
		var old: Dictionary = _jobs[i]
		if old.kind == SPAWN and old.node == node:
			_finish(old)
			_jobs.remove_at(i)
			continue
		i += 1
	var job =  _job(node, origin, DELETE, true)
	Sfx.play_point(self, node.global_position, "tool_burn", BURN_DB, "tool")
	_jobs.append(job)
	_remove(node)


func _remove(node: Node3D) -> void :
	var bodies: Array = [node]
	if node is TrainingDummy and (node as TrainingDummy).ragdoll != null:
		bodies = (node as TrainingDummy).ragdoll.bodies.values()
	var blood =  get_tree().get_first_node_in_group(BloodFX.GROUP) as BloodFX
	if blood != null and not bodies.is_empty():
		blood.clear_bodies(bodies)
	node.queue_free()


func _job(node: Node3D, origin: Vector3, kind: int, copy: bool) -> Dictionary:
	var job =  {"kind": kind, "origin": origin, "t": 0.0, "meshes": [], "saved": [], "samples": [], 
		"body": null, "holder": null, "reach": 0.0, "center": node.global_position, "node": node}
	var holder: Node3D = null
	if copy:
		holder = Node3D.new()
		holder.name = "Dissolve"
		add_child(holder)
		job.holder = holder
	var box =  AABB()
	var first =  true
	var raw: Array = []
	for n in [node] + node.find_children("*", "MeshInstance3D", true, false):
		var src =  n as MeshInstance3D
		if src == null or src.mesh == null or not src.is_visible_in_tree():
			continue
		var mi =  src
		if copy:
			mi = MeshInstance3D.new()
			mi.mesh = src.mesh
			mi.cast_shadow = src.cast_shadow
			holder.add_child(mi)
			mi.global_transform = src.global_transform
			job.saved.append({"mi": mi, "v": _velocity_of(src)})
		var any =  false
		for s in range(src.mesh.get_surface_count()):
			var mat =  _dissolve_for(src.get_active_material(s))
			if not copy:
				job.saved.append({"mi": mi, "s": s, "old": src.get_surface_override_material(s)})
			mi.set_surface_override_material(s, mat if mat != null else _hidden)
			any = any or mat != null
		if not any:
			continue
		mi.set_instance_shader_parameter("origin", origin)
		mi.set_instance_shader_parameter("radius", 0.0)
		mi.set_instance_shader_parameter("mode", float(kind))
		mi.set_instance_shader_parameter("edge_hot", EDGE_HOT[kind])
		mi.set_instance_shader_parameter("edge_cool", EDGE_COOL[kind])
		mi.set_instance_shader_parameter("edge_energy", EDGE_ENERGY[kind])
		job.meshes.append(mi)
		var b: AABB = mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
		raw.append(mi)
	var far =  0.0
	for i in range(8):
		far = maxf(far, origin.distance_to(box.get_endpoint(i)))
	job.reach = far + 0.12
	job.center = box.get_center()
	var dur: float = clampf(float(job.reach) / float(SPREAD[kind]), TIME_MIN[kind], TIME_MAX[kind])
	job.dur = dur
	job.size = box.size.length()
	for mi in raw:
		var own: Array = _samples_for(mi)
		var take =  maxi(4, SAMPLES / maxi(raw.size(), 1))
		for i in range(mini(take, own.size())):
			var s: Array = own[randi() % own.size()]
			job.samples.append([mi, s[0], s[1]])
	var light =  OmniLight3D.new()
	light.shadow_enabled = false
	light.visible = false
	light.omni_attenuation = 1.4
	light.light_color = LIGHT[kind]
	add_child(light)
	job.light = light
	return job


func _samples_for(mi: MeshInstance3D) -> Array:
	var mesh =  mi.mesh
	if _samples.has(mesh):
		return _samples[mesh]
	var out: Array = []
	var mat =  mesh.surface_get_material(0) if mesh.get_surface_count() > 0 else null
	if mat == null:
		mat = mi.get_active_material(0)
	if mat is ShaderMaterial or mesh.get_surface_count() == 0:
		var box =  mesh.get_aabb()
		for i in range(24):
			var axis =  randi() % 3
			var side =  1.0 if randf() < 0.5 else -1.0
			var p =  box.position + Vector3(randf(), randf(), randf()) * box.size
			var n =  Vector3.ZERO
			n[axis] = side
			p[axis] = box.position[axis] + (box.size[axis] if side > 0.0 else 0.0)
			out.append([p, n])
		return out
	for sidx in range(mesh.get_surface_count()):
		var arrays =  mesh.surface_get_arrays(sidx)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals = arrays[Mesh.ARRAY_NORMAL]
		if verts.is_empty():
			continue
		for i in range(maxi(6, 48 / mesh.get_surface_count())):
			var j =  randi() % verts.size()
			var n =  Vector3.UP
			if normals != null and (normals as PackedVector3Array).size() > j:
				n = (normals as PackedVector3Array)[j]
			out.append([verts[j], n])
	if _samples.size() >= 64:
		_samples.clear()
	_samples[mesh] = out
	return out


func _velocity_of(n: Node) -> Vector3:
	var c =  n
	while c != null:
		if c is RigidBody3D:
			return (c as RigidBody3D).linear_velocity
		c = c.get_parent()
	return Vector3.ZERO


func _tick_jobs(dt: float) -> void :
	var i =  0
	while i < _jobs.size():
		var job: Dictionary = _jobs[i]
		job.t += dt
		var k =  clampf(float(job.t) / float(job.dur), 0.0, 1.0)
		var kind: int = job.kind
		var eased =  1.0 - pow(1.0 - k, 1.6) if kind == SPAWN else smoothstep(0.0, 1.0, k)
		var r: float = eased * float(job.reach)
		for mi in job.meshes:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).set_instance_shader_parameter("radius", r)
		if kind == DELETE:
			for s in job.saved:
				if is_instance_valid(s.mi) and s.has("v"):
					s.v = (s.v as Vector3) * exp(-4.0 * dt)
					(s.mi as MeshInstance3D).global_position += (s.v as Vector3) * dt
		_edge_fx(job, r, dt, k)
		if k >= 1.0:
			_finish(job)
			_jobs.remove_at(i)
			continue
		i += 1


func _edge_fx(job: Dictionary, r: float, dt: float, k: float) -> void :
	var kind: int = job.kind
	var origin: Vector3 = job.origin
	var band =  0.1
	var wfx =  WeaponFX.of(self)
	var size =  clampf(float(job.size), 0.3, 3.0)
	var rate =  (70.0 if kind == SPAWN else 260.0) * size
	var want =  int(rate * dt + randf())
	var puffs =  int((0.0 if kind == SPAWN else 34.0 * size) * dt + randf())
	var sum =  Vector3.ZERO
	var hits =  0
	var tries =  mini(job.samples.size(), 48)
	for t in range(tries):
		var s: Array = job.samples[randi() % job.samples.size()]
		if not is_instance_valid(s[0]):
			continue
		var mi: MeshInstance3D = s[0]
		var w: Vector3 = mi.global_transform * (s[1] as Vector3)
		if absf(w.distance_to(origin) - r) > band:
			continue
		sum += w
		hits += 1
		var nrm: Vector3 = (mi.global_transform.basis * (s[2] as Vector3)).normalized()
		if want > 0:
			want -= 1
			if kind == SPAWN:
				var v =  nrm * randf_range(0.2, 0.7) + FXParticles.unit() * 0.4
				FXParticles.emit(wfx.sparks, Transform3D(Basis.IDENTITY, w + nrm * 0.004), v, 
					Color(1, 1, 1, randf_range(0.25, 0.55)), 
					Color(randf_range(0.12, 0.3), randf_range(0.0005, 0.0009), randf(), 0.0), EMIT)
			else:
				var out =  (w - (job.center as Vector3)).normalized()
				var v =  (nrm * 0.6 + out * 0.4 + FXParticles.unit() * 0.5).normalized() * randf_range(1.2, 3.8)\
				+ Vector3(0.0, randf_range(0.4, 1.6), 0.0)
				FXParticles.emit(wfx.sparks, Transform3D(Basis.IDENTITY, w + nrm * 0.006), v, 
					Color(1, 1, 1, randf_range(0.6, 1.25)), 
					Color(randf_range(0.35, 0.95), randf_range(0.0008, 0.0017), randf(), 0.0), EMIT)
		if puffs > 0:
			puffs -= 1
			var sv =  nrm * randf_range(0.1, 0.35) + Vector3(0.0, randf_range(0.25, 0.6), 0.0) + FXParticles.unit() * 0.08
			var g =  randf_range(0.12, 0.22)
			FXParticles.emit(wfx.puffs, Transform3D(Basis.IDENTITY, w), sv, Color(g, g * 0.97, g * 0.94, randf_range(0.1, 0.2)), 
				Color(randf_range(0.9, 1.7), 0.03, randf_range(0.16, 0.3), randf()), EMIT)
	var light: OmniLight3D = job.light
	var bell =  sin(PI * clampf(k * 1.08, 0.0, 1.0))
	light.visible = bell > 0.01
	if light.visible:
		light.global_position = (sum / hits) if hits > 0 else (job.center as Vector3)
		light.omni_range = 1.0 + size * 0.9
		light.light_energy = (1.6 if kind == SPAWN else 2.6) * bell


func _finish(job: Dictionary) -> void :
	(job.light as OmniLight3D).queue_free()
	if job.kind == DELETE:
		if is_instance_valid(job.holder):
			(job.holder as Node).queue_free()
		return
	for s in job.saved:
		if is_instance_valid(s.mi) and s.has("s"):
			(s.mi as MeshInstance3D).set_surface_override_material(int(s.s), s.old)
	var rb = job.body
	if rb != null and is_instance_valid(rb) and not (rb as RigidBody3D).has_meta(ToolDrag.FROZEN):
		(rb as RigidBody3D).freeze = false
		(rb as RigidBody3D).sleeping = false


func _dissolve_for(mat: Material) -> ShaderMaterial:
	if mat == null:
		return null
	if _converted.has(mat):
		return _converted[mat]
	var out: ShaderMaterial = null
	if mat is BaseMaterial3D:
		var bm =  mat as BaseMaterial3D
		out = _new_dissolve()
		out.set_shader_parameter("albedo", bm.albedo_color)
		if bm.albedo_texture != null:
			out.set_shader_parameter("albedo_tex", bm.albedo_texture)
			out.set_shader_parameter("use_tex", true)
		out.set_shader_parameter("use_vcol", bm.vertex_color_use_as_albedo)
		out.set_shader_parameter("roughness", bm.roughness)
		out.set_shader_parameter("metallic", bm.metallic)
	elif mat is ShaderMaterial and (mat as ShaderMaterial).shader != null\
	and (mat as ShaderMaterial).shader.resource_path.get_file() in BODY_SHADERS:
		out = _new_dissolve()
		out.set_shader_parameter("use_vcol", true)
		out.set_shader_parameter("roughness", 0.9)
	_converted[mat] = out
	return out


func _new_dissolve() -> ShaderMaterial:
	var m =  ShaderMaterial.new()
	m.shader = DISSOLVE_SHADER
	return m


func _strip_mesh() -> Mesh:
	var verts =  PackedVector3Array()
	var uvs =  PackedVector2Array()
	var idx =  PackedInt32Array()
	for i in range(BEAM_SEGMENTS + 1):
		var y =  float(i) / float(BEAM_SEGMENTS)
		verts.append(Vector3(0, y, 0))
		verts.append(Vector3(1, y, 0))
		uvs.append(Vector2(0, y))
		uvs.append(Vector2(1, y))
		if i < BEAM_SEGMENTS:
			var b =  i * 2
			idx.append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3])
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
