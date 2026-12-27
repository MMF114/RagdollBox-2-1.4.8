class_name MapBackdrop
extends MeshInstance3D

const SHADER =  preload("res://resources/world/backdrop.gdshader")
const OUTER =  3600.0
const RINGS =  26
const SEGMENTS =  192
const SINK =  6.0
const RISE =  1100.0
const HILL =  75.0
const WAVE =  950.0
const BROAD =  2600.0
const FOREST_WAVE =  380.0
const SKIRT =  400.0
const HAZE_PER_FOG =  4.0
const HAZE_MIN =  900.0
const HAZE_MAX =  2600.0
const GRASS =  Color(0.24, 0.31, 0.13)
const DRY =  Color(0.38, 0.36, 0.2)
const FOREST =  Color(0.09, 0.15, 0.065)

var _mat =  ShaderMaterial.new()
var _lit =  {}
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ShaderMaterial
var _last_sun =  Transform3D()
var _last_km =  -1.0


static func create(parent: Node3D, data: Dictionary, centre: Vector2, ground_y: float, inner: float) -> MapBackdrop:
	if DisplayServer.get_name() == "headless":
		return null
	var b =  MapBackdrop.new()
	b.name = "Backdrop"
	b._setup(data, centre, ground_y, inner)
	parent.add_child(b)
	return b


func _setup(data: Dictionary, centre: Vector2, ground_y: float, inner: float) -> void :
	var height_k =  clampf(MapBuilder.num_of(data.get("height"), 1.0), 0.2, 3.0)
	var forest =  clampf(MapBuilder.num_of(data.get("forest"), 0.5), 0.0, 1.0)
	var n =  FastNoiseLite.new()
	n.seed = int(MapBuilder.num_of(data.get("seed"), 1.0)) * 97
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 5
	n.frequency = 1.0 / WAVE
	var broad =  FastNoiseLite.new()
	broad.seed = n.seed + 13
	broad.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	broad.fractal_octaves = 2
	broad.frequency = 1.0 / BROAD
	var fm =  FastNoiseLite.new()
	fm.seed = n.seed + 29
	fm.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fm.fractal_octaves = 3
	fm.frequency = 1.0 / FOREST_WAVE
	var r0 =  maxf(inner, 100.0)
	var radii =  PackedFloat32Array()
	for i in RINGS:
		radii.append(r0 * pow(OUTER / r0, float(i) / float(RINGS - 1)))
	var verts =  PackedVector3Array()
	var colors =  PackedColorArray()
	for i in RINGS + 1:
		var r =  radii[mini(i, RINGS - 1)]
		var skirt =  i == RINGS
		for j in SEGMENTS:
			var a =  TAU * float(j) / float(SEGMENTS)
			var x =  centre.x + cos(a) * r
			var z =  centre.y + sin(a) * r
			var env =  smoothstep(0.0, RISE, r - r0)
			var hn =  clampf(0.5 + n.get_noise_2d(x, z) * 0.8, 0.0, 1.0)
			var hb =  clampf(0.5 + broad.get_noise_2d(x, z) * 0.9, 0.0, 1.0)
			var y =  ground_y - SINK + env * (SINK + HILL * height_k * hn * (0.45 + 0.55 * hb))
			if skirt:
				y = ground_y - SKIRT
			verts.append(Vector3(x, y, z))
			var wood =  smoothstep(0.42, 0.62, 0.5 + fm.get_noise_2d(x, z) * 0.9 + (forest - 0.5) * 0.6)
			var c =  GRASS.lerp(DRY, clampf(0.5 - hb * 0.6 + hn * 0.25, 0.0, 1.0) * 0.6).lerp(FOREST, wood * 0.85)
			colors.append(c)
	var idx =  PackedInt32Array()
	var normals =  PackedVector3Array()
	normals.resize(verts.size())
	for i in RINGS:
		for j in SEGMENTS:
			var a =  i * SEGMENTS + j
			var b =  i * SEGMENTS + (j + 1) % SEGMENTS
			var c =  a + SEGMENTS
			var d =  b + SEGMENTS
			for tri in [[a, d, b], [a, c, d]]:
				idx.append_array(tri)
				var nrm =  (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
				for k in tri:
					normals[k] += nrm
	for k in normals.size():
		normals[k] = normals[k].normalized() if normals[k].length_squared() > 0.0 else Vector3.UP
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var m =  ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, _mat)
	mesh = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mat.shader = SHADER
	_mat.set_shader_parameter("ground_y", ground_y)


func _ready() -> void :
	var world =  get_parent()
	while world != null and world.get_node_or_null("Sun") == null:
		world = world.get_parent()
	if world != null:
		_sun = world.get_node_or_null("Sun") as DirectionalLight3D
		var we =  world.get_node_or_null("Environment") as WorldEnvironment
		_env = we.environment if we != null else null
	var fog =  Color(MapBuilder.ENV_DEFAULTS.fogColor)
	var fog_end =  240.0
	if _env != null:
		if _env.fog_enabled:
			fog = _env.fog_light_color
			fog_end = _env.fog_depth_end
		_mat.set_shader_parameter("sky_energy", _env.background_energy_multiplier)
		_mat.set_shader_parameter("aerial", _env.fog_aerial_perspective if _env.fog_enabled else 1.0)
		_sky = _env.sky.sky_material as ShaderMaterial if _env.sky != null else null
	_mat.set_shader_parameter("fog_color", fog)
	_mat.set_shader_parameter("haze_m", clampf(fog_end * HAZE_PER_FOG, HAZE_MIN, HAZE_MAX))
	var atmo =  _sky != null and _sky.get_shader_parameter("sky_view") != null
	_mat.set_shader_parameter("use_sky", atmo)
	if atmo:
		_mat.set_shader_parameter("sky_view", _sky.get_shader_parameter("sky_view"))
		_mat.set_shader_parameter("shoulder", _sky.get_shader_parameter("shoulder"))
		_mat.set_shader_parameter("sky_haze", _sky.get_shader_parameter("haze"))
		_mat.set_shader_parameter("haze_color", _sky.get_shader_parameter("haze_color"))
	_sync_sun()


func _sync_sun() -> void :
	if _sun == null:
		return
	_last_sun = _sun.global_transform
	_mat.set_shader_parameter("sun_dir", _sun.global_basis.z.normalized())


func _process(_dt: float) -> void :
	if _sun != null and _sun.global_transform != _last_sun:
		_sync_sun()
	if _sky != null:
		var km =  float(_sky.get_shader_parameter("view_km"))
		if km != _last_km:
			_last_km = km
			_mat.set_shader_parameter("view_km", km)


func dim(k: float) -> void :
	if _lit.is_empty():
		for key in ["sky_energy", "fog_color", "haze_color"]:
			_lit[key] = _mat.get_shader_parameter(key)
	var w =  1.0 - clampf(k, 0.0, 1.0)
	for key in _lit:
		var v: Variant = _lit[key]
		if v is float:
			_mat.set_shader_parameter(key, float(v) * w)
		elif v is Color:
			_mat.set_shader_parameter(key, Color((v as Color).r * w, (v as Color).g * w, (v as Color).b * w))
	visible = w > 0.01
