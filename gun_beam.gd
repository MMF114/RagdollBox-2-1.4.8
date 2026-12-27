class_name GunBeam
extends MeshInstance3D

const LIVE_MAX =  128
const SEGMENTS =  12

static var _live: Array = []
static var made =  0
static var _mat: StandardMaterial3D

var a =  Vector3.ZERO
var b =  Vector3.ZERO
var life =  0.06
var age =  0.0
var width =  0.025
var core_width =  0.3
var color =  Color(1.0, 0.15, 0.1)
var core =  Color(1.0, 0.95, 0.9)
var glow =  3.0
var scroll =  0.0
var jitter =  0.0
var _im =  ImmediateMesh.new()
var _light: OmniLight3D
var _light_energy =  0.0
var _seed =  0.0


static func draw(ctx: Node, from: Vector3, to: Vector3, spec: Dictionary) -> GunBeam:
	if Net.dedicated or ctx == null or not ctx.is_inside_tree() or from.distance_to(to) < 0.01:
		return null
	_live = _live.filter( func(n: Variant) -> bool: return is_instance_valid(n))
	if _live.size() >= LIVE_MAX:
		(_live.pop_front() as Node).queue_free()
	var g =  GunBeam.new()
	made += 1
	g.a = from
	g.b = to
	g.life = float(spec.get("life", g.life))
	g.width = float(spec.get("width", g.width))
	g.core_width = float(spec.get("core_width", g.core_width))
	g.color = spec.get("color", g.color)
	g.core = spec.get("core", g.core)
	g.glow = float(spec.get("glow", g.glow))
	g.scroll = float(spec.get("scroll", 0.0))
	g.jitter = float(spec.get("jitter", 0.0))
	g._seed = randf() * 100.0
	var tree =  ctx.get_tree()
	var root: Node = tree.current_scene if tree.current_scene != null else tree.root
	root.add_child(g)
	g.global_transform = Transform3D.IDENTITY
	var le =  float(spec.get("light", 0.0))
	if le > 0.0:
		g._light = OmniLight3D.new()
		g._light.light_color = g.color
		g._light.omni_range = float(spec.get("light_range", 3.0))
		g._light.shadow_enabled = false
		g._light_energy = le
		g._light.light_energy = le
		g.add_child(g._light)
		g._light.global_position = from.lerp(to, minf(1.0, 0.6 / maxf(0.01, from.distance_to(to))))
	_live.append(g)
	return g


func _ready() -> void :
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = _material()
	extra_cull_margin = 4.0
	_build()


static func _material() -> StandardMaterial3D:
	if _mat != null:
		return _mat
	var grad =  Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.5, Color(1, 1, 1, 1))
	grad.add_point(0.3, Color(1, 1, 1, 0.35))
	grad.add_point(0.7, Color(1, 1, 1, 0.35))
	var tex =  GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 64
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.albedo_texture = tex
	_mat.texture_repeat = false
	return _mat


func _process(dt: float) -> void :
	age += dt
	if age >= life:
		queue_free()
		return
	if _light != null:
		_light.light_energy = _light_energy * (1.0 - age / life)
	_build()


func _build() -> void :
	_im.clear_surfaces()
	var cam =  get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var axis =  b - a
	var length =  axis.length()
	if length < 0.001:
		return
	var dir =  axis / length
	var fade =  clampf(1.0 - age / life, 0.0, 1.0)
	fade *= fade
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(cam, dir, length, width, Color(color.r, color.g, color.b, fade) * Color(glow, glow, glow, 1.0))
	if core_width > 0.0:
		_strip(cam, dir, length, width * core_width, Color(core.r, core.g, core.b, fade) * Color(glow, glow, glow, 1.0))
	_im.surface_end()


func _strip(cam: Camera3D, dir: Vector3, length: float, w: float, c: Color) -> void :
	var prev_l =  Vector3.ZERO
	var prev_r =  Vector3.ZERO
	var t_off =  age * scroll
	for i in SEGMENTS + 1:
		var u =  float(i) / float(SEGMENTS)
		var p =  a + dir * length * u
		var to_cam =  (cam.global_position - p).normalized()
		var side =  dir.cross(to_cam)
		if side.length_squared() < 1e-08:
			side = dir.cross(Vector3.UP)
		side = side.normalized()
		if jitter > 0.0 and i > 0 and i < SEGMENTS:
			var n =  sin(u * 37.0 + _seed + age * 60.0) * cos(u * 13.0 - _seed * 0.7 + age * 41.0)
			p += side * n * jitter * w * 4.0
		var l =  p - side * w * 0.5
		var r =  p + side * w * 0.5
		if i > 0:
			var u0 =  float(i - 1) / float(SEGMENTS) * length + t_off
			var u1 =  u * length + t_off
			_im.surface_set_color(c)
			_im.surface_set_uv(Vector2(u0, 0.0))
			_im.surface_add_vertex(prev_l)
			_im.surface_set_uv(Vector2(u1, 0.0))
			_im.surface_add_vertex(l)
			_im.surface_set_uv(Vector2(u1, 1.0))
			_im.surface_add_vertex(r)
			_im.surface_set_uv(Vector2(u0, 0.0))
			_im.surface_add_vertex(prev_l)
			_im.surface_set_uv(Vector2(u1, 1.0))
			_im.surface_add_vertex(r)
			_im.surface_set_uv(Vector2(u0, 1.0))
			_im.surface_add_vertex(prev_r)
		prev_l = l
		prev_r = r
