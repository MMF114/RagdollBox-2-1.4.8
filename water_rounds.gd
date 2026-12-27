class_name WaterRounds
extends Node3D

const SHADER =  preload("res://resources/fx/shaders/water_cavity.gdshader")
const TRAILS =  40
const SLUGS =  16
const ROWS =  48
const LIFE =  3.0
const SINK =  1.3
const SLOW_TAU =  0.12
const REST =  8.0
const SLUG_FADE =  1.5
const PRIORITY =  110

var _trails: Array[MeshInstance3D] = []
var _tmats: Array[ShaderMaterial] = []
var _tlive: Array = []
var _tnext =  0
var _slugs: Array[MeshInstance3D] = []
var _slive: Array = []
var _snext =  0


static func of(n: Node) -> WaterRounds:
	if DisplayServer.get_name() == "headless" or n == null or not n.is_inside_tree():
		return null
	var fx =  WeaponFX.of(n)
	if fx == null:
		return null
	var w =  fx.get_node_or_null("WaterRounds") as WaterRounds
	if w == null:
		w = WaterRounds.new()
		w.name = "WaterRounds"
		fx.add_child(w)
	return w


func _ready() -> void :
	var strip =  _strip()
	var mobile =  OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() != "forward_plus"
	for i in TRAILS:
		var m =  ShaderMaterial.new()
		m.shader = SHADER
		m.render_priority = PRIORITY
		m.set_shader_parameter("noise_tex", WaterBody.WAVE_TEX)
		m.set_shader_parameter("bend", 0.0 if mobile else 1.0)
		var mi =  MeshInstance3D.new()
		mi.name = "Cavity%d" % i
		mi.mesh = strip
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visible = false
		add_child(mi)
		_trails.append(mi)
		_tmats.append(m)
	var cap =  CapsuleMesh.new()
	cap.radius = 0.0046
	cap.height = 0.021
	cap.radial_segments = 8
	cap.rings = 3
	var mat =  StandardMaterial3D.new()
	mat.albedo_color = Color(0.74, 0.5, 0.27)
	mat.metallic = 0.85
	mat.roughness = 0.38
	for i in SLUGS:
		var mi =  MeshInstance3D.new()
		mi.name = "Slug%d" % i
		mi.mesh = cap
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_slugs.append(mi)
	set_process(false)


func trail(a: Vector3, b: Vector3, power: float, v0: float, v1: float) -> void :
	var length =  a.distance_to(b)
	if length < 0.03:
		return
	var i =  _tnext
	_tnext = (_tnext + 1) % TRAILS
	for e in _tlive:
		if int(e[0]) == i:
			_tlive.erase(e)
			break
	var m =  _tmats[i]
	m.set_shader_parameter("a_pos", a)
	m.set_shader_parameter("b_pos", b)
	m.set_shader_parameter("length_m", length)
	m.set_shader_parameter("v_start", clampf(v0, 0.0, 1.0))
	m.set_shader_parameter("v_end", clampf(v1, 0.0, 1.0))
	m.set_shader_parameter("radius", 0.005 + 0.007 * clampf(power, 0.2, 1.6))
	m.set_shader_parameter("amount", clampf(0.45 + 0.55 * power, 0.4, 1.4))
	m.set_shader_parameter("drag", WeaponFX.WATER_DRAG)
	m.set_shader_parameter("age", 0.0)
	m.set_shader_parameter("seed", randf() * 10.0)
	var w =  Waters.body_at(a.lerp(b, 0.5), 0.1)
	if w != null:
		m.set_shader_parameter("surface_y", w.surface_y())
		m.set_shader_parameter("shallow_color", w.shallow)
		m.set_shader_parameter("deep_color", w.deep)
		m.set_shader_parameter("density", WaterView.DENSITY.x + WaterView.DENSITY.y * w.opacity)
		m.set_shader_parameter("opacity", w.opacity)
	m.set_shader_parameter("extinction", WaterView.EXTINCTION)
	m.set_shader_parameter("light_floor", WaterView.LIGHT_FLOOR)
	m.set_shader_parameter("sun_level", WaterView.light_level(self))
	var vp =  get_viewport()
	if vp != null:
		m.set_shader_parameter("view_h", float(vp.get_visible_rect().size.y) * vp.scaling_3d_scale)
	var mi =  _trails[i]
	mi.custom_aabb = AABB(a, Vector3.ZERO).expand(b).grow(0.3)
	mi.visible = true
	_tlive.append([i, 0.0, LIFE])
	set_process(true)


func slug(at: Vector3, dir: Vector3, speed: float) -> void :
	var w =  Waters.body_at(at)
	if w == null:
		return
	var floor_y =  w.surface_y() - w.depth
	if is_inside_tree():
		var q =  PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * (w.depth + 1.0), 1)
		var hit =  get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			floor_y = (hit.position as Vector3).y
	var i =  _snext
	_snext = (_snext + 1) % SLUGS
	for e in _slive:
		if int(e.i) == i:
			_slive.erase(e)
			break
	var mi =  _slugs[i]
	mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), at)
	mi.visible = true
	var axis =  Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	_slive.append({"i": i, "v": dir * minf(speed * 0.004, 2.5), "axis": axis.normalized() if axis.length() > 0.1 else Vector3.RIGHT, 
		"spin": randf_range(8.0, 18.0), "floor": floor_y + 0.0046, "rest": -1.0})
	set_process(true)


func _process(dt: float) -> void :
	var keep: Array = []
	for e in _tlive:
		e[1] = float(e[1]) + dt
		var mi =  _trails[int(e[0])]
		if float(e[1]) >= float(e[2]):
			mi.visible = false
			continue
		_tmats[int(e[0])].set_shader_parameter("age", float(e[1]))
		keep.append(e)
	_tlive = keep
	var skeep: Array = []
	for e: Dictionary in _slive:
		var mi =  _slugs[int(e.i)]
		var rest: float = e.rest
		if rest >= 0.0:
			rest += dt
			e.rest = rest
			if rest >= REST + SLUG_FADE:
				mi.visible = false
				continue
			if rest > REST:
				mi.scale = Vector3.ONE * (1.0 - (rest - REST) / SLUG_FADE)
			skeep.append(e)
			continue
		var v: Vector3 = e.v
		var k =  exp( - dt / SLOW_TAU)
		var flat =  Vector3(v.x, 0.0, v.z) * k
		var vy =  lerpf( - SINK, v.y, k)
		v = Vector3(flat.x, vy, flat.z)
		e.v = v
		var p =  mi.global_position + v * dt
		var spin: float = e.spin
		spin *= exp( - dt * 0.5)
		e.spin = spin
		var b =  mi.global_transform.basis.rotated(e.axis, spin * dt).orthonormalized()
		var fl: float = e.floor
		if p.y <= fl:
			p.y = fl
			b = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
			e.rest = 0.0
		mi.global_transform = Transform3D(b, p)
		mi.scale = Vector3.ONE
		skeep.append(e)
	_slive = skeep
	if _tlive.is_empty() and _slive.is_empty():
		set_process(false)


func _strip() -> ArrayMesh:
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ROWS:
		var v0 =  float(j) / ROWS
		var v1 =  float(j + 1) / ROWS
		for c: Vector2 in [Vector2(0.0, v0), Vector2(1.0, v0), Vector2(1.0, v1), Vector2(0.0, v0), Vector2(1.0, v1), Vector2(0.0, v1)]:
			st.set_uv(c)
			st.add_vertex(Vector3(c.x - 0.5, 0.0, - c.y))
	return st.commit()
