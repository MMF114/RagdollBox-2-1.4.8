class_name GrassField
extends Node3D

const SHADER =  preload("res://resources/fx/shaders/grass.gdshader")
const GROUND_SHADER =  preload("res://resources/fx/shaders/grass_ground.gdshader")

const CHUNK =  8.0
const RES =  0.25
const MAP_MAX =  1024
const LEVELS =  7
const BLADES =  6
const SEGMENTS =  4
const SEGMENTS_FAR =  2
const FAR_LEVEL =  2
const HEIGHT =  0.55
const TALL =  1.3
const SLOPE_COS =  0.766
const BLOCK_MARGIN =  0.12
const LOD_POWER =  1.5
const LOD_EVERY =  1.0 / 15.0
const SCAN_EVERY =  1.0 / 20.0
const QUALITY_HIGH =  {"density": 32.0, "near": 8.0, "far": 65.0}
const QUALITY_LOW =  {"density": 12.0, "near": 5.0, "far": 38.0}
const WIND =  Vector2(0.85, 0.53)
const GROUP =  &"grass_fields"
const DENSITY_NAMES =  ["低", "中", "高", "极高"]
const DENSITY_K =  [0.4, 0.65, 1.0, 1.4]
const RANGE_NAMES =  ["近", "中", "远", "极远"]
const RANGE_K =  [0.55, 0.75, 1.0, 1.4]
const DETAIL_NAMES =  ["低", "高"]

static var _tuft: ArrayMesh
static var _tuft_lo: ArrayMesh
static var _wind_tex: ImageTexture
static var _field_tex: ImageTexture
static var _ground_mat: ShaderMaterial

var y_lo =  0.0
var y_hi =  0.0
var height_scale =  1.0

var _material: ShaderMaterial
var _levels: Array[MultiMesh] = []
var _counts =  PackedInt32Array()
var _chunks: Array[Dictionary] = []
var _ground: Image
var _ground_tex: ImageTexture
var _origin =  Vector2.ZERO
var _res =  RES
var _size =  Vector2i.ZERO
var _bend: GrassBend
var _quality: Dictionary
var _full =  0
var _coarse =  false
var _lod_t =  0.0
var _scan_acc =  0.0


static func create(parent: Node3D, surfaces: Array, blockers: Array, style: Dictionary) -> GrassField:
	var faces: Array[Dictionary] = []
	for s in surfaces:
		var f =  _face(s)
		if not f.is_empty():
			faces.append(f)
	if faces.is_empty() or DisplayServer.get_name() == "headless":
		return null
	var g =  GrassField.new()
	g.name = "Grass"
	g._setup(faces, blockers, style)
	parent.add_child(g)
	return g


static func ground_material() -> ShaderMaterial:
	if _ground_mat != null:
		return _ground_mat
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = GROUND_SHADER
	_ground_mat.set_shader_parameter("field_noise", _field_noise())
	return _ground_mat


static func quality() -> Dictionary:
	var light =  OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var base: Dictionary = QUALITY_LOW if light else QUALITY_HIGH
	var dk: float = DENSITY_K[clampi(GameSettings.grass_density, 0, DENSITY_K.size() - 1)]
	var rk: float = RANGE_K[clampi(GameSettings.grass_range, 0, RANGE_K.size() - 1)]
	return {"density": float(base.density) * dk, "near": float(base.near) * minf(rk, 1.0), "far": float(base.far) * rk}


static func apply_settings(scene: Node) -> void :
	if scene == null or not scene.is_inside_tree():
		return
	for n in scene.get_tree().get_nodes_in_group(GROUP):
		(n as GrassField)._apply_settings()


func _apply_settings() -> void :
	visible = GameSettings.grass_on
	var q =  quality()
	var full =  roundi(float(q.density) * CHUNK * CHUNK)
	var coarse =  GameSettings.grass_detail == 0
	if full != _full or coarse != _coarse:
		_build_levels(full, coarse)
		for c in _chunks:
			(c.node as MultiMeshInstance3D).multimesh = _levels[int(c.level)]
	_quality = q
	_material.set_shader_parameter("tufts", float(_full))
	_material.set_shader_parameter("lod_near", float(_quality.near))
	_material.set_shader_parameter("lod_far", float(_quality.far))
	var gm =  ground_material()
	gm.set_shader_parameter("lod_near", float(_quality.near))
	gm.set_shader_parameter("lod_far", float(_quality.far))
	_lod_t = 0.0


func _build_levels(full: int, coarse: bool) -> void :
	_full = full
	_coarse = coarse
	_levels.clear()
	_counts = PackedInt32Array()
	for k in LEVELS:
		var n =  maxi(1, ceili(float(_full) / float(1 << k)))
		var mm =  MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tuft_mesh(coarse or k >= FAR_LEVEL)
		mm.instance_count = n
		mm.buffer = _identity(n)
		_levels.append(mm)
		_counts.append(n)


func ground_at(x: float, z: float) -> Color:
	var i =  floori((x - _origin.x) / _res)
	var j =  floori((z - _origin.y) / _res)
	if i < 0 or j < 0 or i >= _size.x or j >= _size.y:
		return Color(0.0, 0.0, 0.0, 0.0)
	return _ground.get_pixel(i, j)


func bend() -> GrassBend:
	return _bend


func on_explosion(ex: Explosion) -> void :
	if not visible or not GameSettings.grass_bend:
		return
	var g =  ground_at(ex.position.x, ex.position.z)
	if g.a <= 0.0:
		return
	_bend.blast(ex.position, ex.def.radius, g.r)


func _setup(faces: Array[Dictionary], blockers: Array, style: Dictionary) -> void :
	_quality = quality()
	height_scale = clampf(MapBuilder.num_of(style.get("height"), HEIGHT) / HEIGHT, 0.2, 4.0)
	_build_ground(faces)
	for b in blockers:
		_block(b)
	for w in Waters.bodies:
		_drown(w)
	_ground_tex = ImageTexture.create_from_image(_ground)
	_bend = GrassBend.new()
	_build_levels(roundi(float(_quality.density) * CHUNK * CHUNK), GameSettings.grass_detail == 0)

	var wind =  WIND
	if style.get("wind") is Array and (style.wind as Array).size() >= 2:
		var w =  Vector2(MapBuilder.num_of(style.wind[0], WIND.x), MapBuilder.num_of(style.wind[1], WIND.y))
		if w.length() > 0.01:
			wind = w.normalized()
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("ground_map", _ground_tex)
	_material.set_shader_parameter("ground_rect", Vector4(_origin.x, _origin.y, 
		1.0 / (_size.x * _res), 1.0 / (_size.y * _res)))
	_material.set_shader_parameter("wind_noise", _wind_noise())
	_material.set_shader_parameter("field_noise", _field_noise())
	_material.set_shader_parameter("bend_map", _bend.texture)
	_material.set_shader_parameter("chunk_size", CHUNK)
	_material.set_shader_parameter("tufts", float(_full))
	_material.set_shader_parameter("lod_near", float(_quality.near))
	_material.set_shader_parameter("lod_far", float(_quality.far))
	_material.set_shader_parameter("lod_power", LOD_POWER)
	_material.set_shader_parameter("height", HEIGHT * height_scale)
	_material.set_shader_parameter("wind_dir", wind)
	var gm =  ground_material()
	gm.set_shader_parameter("lod_near", float(_quality.near))
	gm.set_shader_parameter("lod_far", float(_quality.far))
	if style.has("dry"):
		var dry =  clampf(MapBuilder.num_of(style.dry, 0.5), 0.0, 1.0)
		_material.set_shader_parameter("dryness", dry)
		ground_material().set_shader_parameter("dryness", dry)

	var cells =  {}
	for f in faces:
		var c0 =  Vector2i(floori(f.lo.x / CHUNK), floori(f.lo.y / CHUNK))
		var c1 =  Vector2i(floori(f.hi.x / CHUNK), floori(f.hi.y / CHUNK))
		for cz in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				var key =  Vector2i(cx, cz)
				var r: Vector2 = cells.get(key, Vector2(INF, - INF))
				cells[key] = Vector2(minf(r.x, f.ylo), maxf(r.y, f.yhi))
	var top =  HEIGHT * height_scale * TALL * 1.4 + 0.6
	for key: Vector2i in cells:
		var yr: Vector2 = cells[key]
		var node =  MultiMeshInstance3D.new()
		node.name = "Grass%d_%d" % [key.x, key.y]
		node.position = Vector3(key.x * CHUNK, 0.0, key.y * CHUNK)
		node.multimesh = _levels[LEVELS - 1]
		node.material_override = _material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		node.custom_aabb = AABB(Vector3(-0.8, yr.x - 0.3, -0.8), Vector3(CHUNK + 1.6, yr.y - yr.x + top, CHUNK + 1.6))
		node.visible = false
		add_child(node)
		_chunks.append({"node": node, "level": LEVELS - 1, 
			"lo": Vector3(key.x * CHUNK, yr.x, key.y * CHUNK), 
			"hi": Vector3((key.x + 1) * CHUNK, yr.y + HEIGHT * height_scale, (key.y + 1) * CHUNK)})


func _ready() -> void :
	add_to_group(Explosion.LISTENERS)
	add_to_group(GROUP)
	visible = GameSettings.grass_on
	var cam =  get_viewport().get_camera_3d()
	if cam != null:
		_update_lod(cam.global_position)


func _process(dt: float) -> void :
	if not visible:
		return
	var cam =  get_viewport().get_camera_3d()
	if cam == null:
		return
	var p =  cam.global_position
	_bend.follow(p)
	_material.set_shader_parameter("bend_rect", Vector4(_bend.center.x, _bend.center.y, 
		1.0 / (GrassBend.SIZE * GrassBend.CELL), GrassBend.REACH))
	_lod_t -= dt
	if _lod_t <= 0.0:
		_lod_t = LOD_EVERY
		_update_lod(p)


func _physics_process(dt: float) -> void :
	_scan_acc += dt
	if _scan_acc < SCAN_EVERY:
		return
	if visible and GameSettings.grass_bend:
		_bend.scan(get_world_3d().direct_space_state, self, _scan_acc)
	_bend.decay(_scan_acc)
	_scan_acc = 0.0


func _update_lod(p: Vector3) -> void :
	var near =  float(_quality.near)
	var far =  float(_quality.far)
	for c in _chunks:
		var node: MultiMeshInstance3D = c.node
		var d =  maxf(p.distance_to(p.clamp(c.lo, c.hi)) - 1.5, 0.0)
		if d > far:
			if node.visible:
				node.visible = false
			continue
		var need =  minf(1.0, pow(near / maxf(d, near), LOD_POWER)) * _full
		var k =  0
		while k < LEVELS - 1 and _counts[k + 1] >= need:
			k += 1
		if int(c.level) != k:
			node.multimesh = _levels[k]
			c.level = k
		if not node.visible:
			node.visible = true


func _build_ground(faces: Array[Dictionary]) -> void :
	var lo =  Vector2(INF, INF)
	var hi =  Vector2( - INF, - INF)
	y_lo = INF
	y_hi = - INF
	for f in faces:
		lo = lo.min(f.lo)
		hi = hi.max(f.hi)
		y_lo = minf(y_lo, f.ylo)
		y_hi = maxf(y_hi, f.yhi)
	lo -= Vector2.ONE * 0.5
	hi += Vector2.ONE * 0.5
	var span =  hi - lo
	_res = maxf(RES, maxf(span.x, span.y) / MAP_MAX)
	_size = Vector2i(maxi(1, ceili(span.x / _res)), maxi(1, ceili(span.y / _res)))
	_origin = lo
	_ground = Image.create_empty(_size.x, _size.y, false, Image.FORMAT_RGBAH)
	faces.sort_custom( func(a: Dictionary, b: Dictionary) -> bool: return a.ylo < b.ylo)
	for f in faces:
		_raster(f)


func _raster(f: Dictionary) -> void :
	var i0 =  maxi(0, ceili((f.lo.x - _origin.x) / _res - 0.5))
	var i1 =  mini(_size.x - 1, floori((f.hi.x - _origin.x) / _res - 0.5))
	var j0 =  maxi(0, ceili((f.lo.y - _origin.y) / _res - 0.5))
	var j1 =  mini(_size.y - 1, floori((f.hi.y - _origin.y) / _res - 0.5))
	if i1 < i0 or j1 < j0:
		return
	if f.flat:
		_ground.fill_rect(Rect2i(i0, j0, i1 - i0 + 1, j1 - j0 + 1), Color(f.c.y, f.d, f.h, 1.0))
		return
	var c: Vector3 = f.c
	var n: Vector3 = f.n
	var u: Vector3 = f.u
	var v: Vector3 = f.v
	for j in range(j0, j1 + 1):
		var z =  _origin.y + (float(j) + 0.5) * _res
		for i in range(i0, i1 + 1):
			var x =  _origin.x + (float(i) + 0.5) * _res
			var y =  c.y - (n.x * (x - c.x) + n.z * (z - c.z)) / n.y
			var rel =  Vector3(x, y, z) - c
			if absf(rel.dot(u)) <= f.eu and absf(rel.dot(v)) <= f.ev:
				_ground.set_pixel(i, j, Color(y, f.d, f.h, 1.0))


func _block(b: Dictionary) -> void :
	if b.has("r"):
		_clear(b.at, float(b.r))
		return
	var xf: Transform3D = b.xf
	var half: Vector3 = (b.size as Vector3).abs() * 0.5
	var lo =  Vector3(INF, INF, INF)
	var hi =  - lo
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var w =  xf * (half * Vector3(sx, sy, sz))
				lo = lo.min(w)
				hi = hi.max(w)
	if hi.y < y_lo - 0.1 or lo.y > y_hi + HEIGHT * height_scale * TALL:
		return
	var inv =  xf.affine_inverse()
	var m =  half + Vector3.ONE * BLOCK_MARGIN
	var i0 =  maxi(0, floori((lo.x - BLOCK_MARGIN - _origin.x) / _res))
	var i1 =  mini(_size.x - 1, floori((hi.x + BLOCK_MARGIN - _origin.x) / _res))
	var j0 =  maxi(0, floori((lo.z - BLOCK_MARGIN - _origin.y) / _res))
	var j1 =  mini(_size.y - 1, floori((hi.z + BLOCK_MARGIN - _origin.y) / _res))
	var probes =  [0.05, 0.25, HEIGHT * height_scale]
	for j in range(j0, j1 + 1):
		var z =  _origin.y + (float(j) + 0.5) * _res
		for i in range(i0, i1 + 1):
			var g =  _ground.get_pixel(i, j)
			if g.a <= 0.0 or g.g <= 0.0:
				continue
			var x =  _origin.x + (float(i) + 0.5) * _res
			for hy: float in probes:
				var l =  inv * Vector3(x, g.r + hy, z)
				if absf(l.x) <= m.x and absf(l.y) <= m.y and absf(l.z) <= m.z:
					g.g = 0.0
					_ground.set_pixel(i, j, g)
					break


func _clear(at: Vector3, r: float) -> void :
	var i0 =  maxi(0, floori((at.x - r - _origin.x) / _res))
	var i1 =  mini(_size.x - 1, floori((at.x + r - _origin.x) / _res))
	var j0 =  maxi(0, floori((at.z - r - _origin.y) / _res))
	var j1 =  mini(_size.y - 1, floori((at.z + r - _origin.y) / _res))
	for j in range(j0, j1 + 1):
		var z =  _origin.y + (float(j) + 0.5) * _res
		for i in range(i0, i1 + 1):
			var g =  _ground.get_pixel(i, j)
			if g.a <= 0.0 or g.g <= 0.0 or absf(g.r - at.y) > 1.0:
				continue
			var x =  _origin.x + (float(i) + 0.5) * _res
			var d =  Vector2(x - at.x, z - at.z).length() / r
			var n =  fposmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)
			if d < 0.7 + 0.3 * n:
				g.g = g.g * clampf((d - 0.55) / 0.45, 0.0, 1.0) if d > 0.55 else 0.0
				_ground.set_pixel(i, j, g)


func _drown(w: WaterBody) -> void :
	var bb =  w.box()
	if bb.end.y < y_lo - 0.1 or bb.position.y > y_hi:
		return
	var i0 =  maxi(0, floori((bb.position.x - _origin.x) / _res))
	var i1 =  mini(_size.x - 1, floori((bb.end.x - _origin.x) / _res))
	var j0 =  maxi(0, floori((bb.position.z - _origin.y) / _res))
	var j1 =  mini(_size.y - 1, floori((bb.end.z - _origin.y) / _res))
	for j in range(j0, j1 + 1):
		var z =  _origin.y + (float(j) + 0.5) * _res
		for i in range(i0, i1 + 1):
			var g =  _ground.get_pixel(i, j)
			if g.a <= 0.0 or g.g <= 0.0:
				continue
			var x =  _origin.x + (float(i) + 0.5) * _res
			var p =  Vector3(x, g.r + 0.02, z)
			if w.covers(p) and p.y <= w.surface_y() and p.y >= w.floor_at(p) - Waters.BOTTOM_SLACK:
				g.g = 0.0
				_ground.set_pixel(i, j, g)


static func _face(s: Dictionary) -> Dictionary:
	var xf: Transform3D = s.xf
	var size: Vector3 = (s.size as Vector3).abs()
	var axes =  [xf.basis.x.normalized(), xf.basis.y.normalized(), xf.basis.z.normalized()]
	var best =  0
	for a in 3:
		if absf((axes[a] as Vector3).y) > absf((axes[best] as Vector3).y):
			best = a
	if absf((axes[best] as Vector3).y) < SLOPE_COS:
		return {}
	var n: Vector3 = axes[best] * signf((axes[best] as Vector3).y)
	var a1 =  (best + 1) % 3
	var a2 =  (best + 2) % 3
	var u: Vector3 = axes[a1]
	var v: Vector3 = axes[a2]
	var eu =  size[a1] * 0.5
	var ev =  size[a2] * 0.5
	var c =  xf.origin + n * size[best] * 0.5
	var lo =  Vector2(INF, INF)
	var hi =  - lo
	var ylo =  INF
	var yhi =  - INF
	for su in [-1.0, 1.0]:
		for sv in [-1.0, 1.0]:
			var w: Vector3 = c + u * eu * su + v * ev * sv
			lo = lo.min(Vector2(w.x, w.z))
			hi = hi.max(Vector2(w.x, w.z))
			ylo = minf(ylo, w.y)
			yhi = maxf(yhi, w.y)
	var flat =  n.y > 0.9999 and (absf(u.x) > 0.9999 or absf(u.z) > 0.9999)
	return {"c": c, "n": n, "u": u, "v": v, "eu": eu, "ev": ev, "lo": lo, "hi": hi, 
		"ylo": ylo, "yhi": yhi, "flat": flat, 
		"h": clampf(float(s.get("h", 1.0)), 0.1, 4.0), "d": clampf(float(s.get("d", 1.0)), 0.0, 1.0)}


static func tuft_mesh(far =  false) -> ArrayMesh:
	if far and _tuft_lo != null:
		return _tuft_lo
	if not far and _tuft != null:
		return _tuft
	var segs =  SEGMENTS_FAR if far else SEGMENTS
	var rng =  RandomNumberGenerator.new()
	rng.seed = 7071
	var verts =  PackedVector3Array()
	var normals =  PackedVector3Array()
	var uvs =  PackedVector2Array()
	var uv2s =  PackedVector2Array()
	var colors =  PackedColorArray()
	var idx =  PackedInt32Array()
	for b in BLADES:
		var ang =  TAU * (float(b) + rng.randf_range(-0.35, 0.35)) / float(BLADES)
		var out =  Vector3(cos(ang), 0.0, sin(ang))
		var root =  out * rng.randf_range(0.0, 0.07)
		var face =  rng.randf() * TAU
		var side =  Vector3(cos(face), 0.0, sin(face))
		var nrm =  Vector3( - side.z, 0.0, side.x)
		var lean_dir =  (out + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4))).normalized()
		var lean =  rng.randf_range(0.04, 0.24)
		var hb =  rng.randf_range(0.6, 1.0)
		var hw =  rng.randf_range(0.016, 0.026)
		var br =  rng.randf()
		var base =  verts.size()
		for k in segs:
			var t =  float(k) / float(segs)
			var spine =  root + Vector3.UP * hb * t + lean_dir * lean * t * t
			var w =  hw * pow(1.0 - t, 0.75)
			for sgn in [-1.0, 1.0]:
				var off: Vector3 = side * w * sgn
				verts.append(spine + off)
				normals.append((nrm + side * 0.35 * sgn).normalized())
				uvs.append(Vector2(0.5 + 0.5 * sgn, t))
				uv2s.append(Vector2(off.x, off.z))
				colors.append(Color(br, 0.0, 0.0, 1.0))
		verts.append(root + Vector3.UP * hb + lean_dir * lean)
		normals.append(nrm)
		uvs.append(Vector2(0.5, 1.0))
		uv2s.append(Vector2.ZERO)
		colors.append(Color(br, 0.0, 0.0, 1.0))
		for k in segs - 1:
			var a =  base + k * 2
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
		var last =  base + (segs - 1) * 2
		idx.append_array([last, last + 2, last + 1])
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if far:
		_tuft_lo = mesh
	else:
		_tuft = mesh
	return mesh


static func _identity(n: int) -> PackedFloat32Array:
	var one =  PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0])
	var out =  PackedFloat32Array()
	for i in n:
		out.append_array(one)
	return out


static func _wind_noise() -> ImageTexture:
	if _wind_tex == null:
		_wind_tex = _noise(4127, 0.018, 2)
	return _wind_tex


static func _field_noise() -> ImageTexture:
	if _field_tex == null:
		_field_tex = _noise(9311, 0.02, 4)
	return _field_tex


static func _noise(seed_value: int, freq: float, octaves: int) -> ImageTexture:
	var n =  FastNoiseLite.new()
	n.seed = seed_value
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	var img =  n.get_seamless_image(256, 256, false, false, 0.1, true)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
