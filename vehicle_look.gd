class_name VehicleLook
extends RefCounted

const LAMP_FRONT_ON =  Color(1.0, 0.95, 0.82)
const LAMP_TAIL =  Color(1.0, 0.08, 0.04)
const PAINTS =  [
	[24, Color8(236, 237, 236)], [6, Color8(214, 212, 204)], 
	[14, Color8(22, 23, 25)], [5, Color8(42, 44, 48)], 
	[10, Color8(158, 162, 166)], [8, Color8(98, 102, 107)], [5, Color8(64, 67, 71)], 
	[4, Color8(28, 48, 92)], [3, Color8(52, 86, 140)], [2, Color8(110, 150, 190)], 
	[4, Color8(150, 18, 22)], [2, Color8(96, 16, 24)], 
	[2, Color8(112, 92, 70)], [2, Color8(178, 162, 132)], 
	[2, Color8(34, 62, 44)], [1, Color8(92, 110, 82)], 
	[1, Color8(214, 160, 30)], [1, Color8(196, 88, 26)], 
]

static var _mats =  {}
static var _rng: RandomNumberGenerator


static func pick(n: int) -> Color:
	var total =  0
	for p: Array in PAINTS:
		total += int(p[0])
	var k =  posmod(n, total)
	for p: Array in PAINTS:
		k -= int(p[0])
		if k < 0:
			return p[1]
	return PAINTS[0][1]


static func pick_random() -> Color:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	return pick(_rng.randi())


static func pick_at(at: Vector3) -> Color:
	var n =  roundi(at.x * 10.0) * 73856093 ^ roundi(at.y * 10.0) * 19349663 ^ roundi(at.z * 10.0) * 83492791
	return pick(absi(n) % 100003)


static func repaint(root: Node, paint: Color) -> void :
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			if kind_of(mi.mesh, i) == "paint":
				mi.set_surface_override_material(i, material("paint", paint))


static func material(kind: String, paint =  Color(0, 0, 0, 0)) -> Material:
	if kind == "paint" and paint.a > 0.0:
		var pk =  "paint@" + paint.to_html(false)
		if _mats.has(pk):
			return _mats[pk]
		var pm =  (material("paint") as StandardMaterial3D).duplicate() as StandardMaterial3D
		pm.vertex_color_use_as_albedo = false
		pm.albedo_color = Color(paint, 1.0)
		_mats[pk] = pm
		return pm
	if _mats.has(kind):
		return _mats[kind]
	var m =  StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	match kind:
		"paint":
			m.roughness = 0.4
			m.metallic = 0.05
			m.clearcoat_enabled = true
			m.clearcoat = 0.55
			m.clearcoat_roughness = 0.18
		"chrome":
			m.metallic = 0.85
			m.roughness = 0.22
		"rim":
			m.metallic = 0.6
			m.roughness = 0.35
		"mirror":
			m.metallic = 1.0
			m.roughness = 0.04
		"glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.82, 0.9, 0.95, 0.3)
			m.metallic = 0.3
			m.roughness = 0.04
		"fabric", "rubber":
			m.roughness = 0.95
		"lamp_front", "lamp_rear":
			m.roughness = 0.2
		"lamp_broken":
			m.albedo_color = Color(0.16, 0.15, 0.15)
			m.roughness = 0.55
			m.metallic = 0.3
		"bay_carpet":
			m.albedo_texture = load("res://resources/world/textures/map_fabric.png") as Texture2D
			m.normal_enabled = true
			m.normal_texture = load("res://resources/world/textures/map_fabric_n.png") as Texture2D
			m.normal_scale = 0.8
			m.roughness = 1.0
		"bay_plastic":
			m.normal_enabled = true
			m.normal_texture = _grain("plastic", 0.09, 1.2, FastNoiseLite.TYPE_SIMPLEX)
			m.normal_scale = 0.35
			m.roughness = 0.68
			m.uv1_scale = Vector3(3.0, 3.0, 1.0)
		"bay_metal":
			m.normal_enabled = true
			m.normal_texture = _grain("cast", 0.035, 2.5, FastNoiseLite.TYPE_CELLULAR)
			m.normal_scale = 0.45
			m.metallic = 0.55
			m.roughness = 0.5
			m.uv1_scale = Vector3(2.0, 2.0, 1.0)
		"bay_rubber":
			m.normal_enabled = true
			m.normal_texture = _grain("plastic", 0.09, 1.2, FastNoiseLite.TYPE_SIMPLEX)
			m.normal_scale = 0.2
			m.roughness = 0.9
		"bay_fins":
			m.albedo_texture = _fins()
			m.metallic = 0.45
			m.roughness = 0.45
			m.uv1_scale = Vector3(1.6, 1.6, 1.0)
		_:
			m.roughness = 0.75
	_mats[kind] = m
	return m


static func _grain(key: String, freq: float, bump: float, type: int) -> Texture2D:
	var k =  "tex:" + key
	if _mats.has(k):
		return _mats[k]
	var n =  FastNoiseLite.new()
	n.noise_type = type as FastNoiseLite.NoiseType
	n.frequency = freq
	n.seed = 7
	var img =  n.get_seamless_image(128, 128)
	img.convert(Image.FORMAT_RGBA8)
	img.bump_map_to_normal_map(bump)
	img.generate_mipmaps()
	var t =  ImageTexture.create_from_image(img)
	_mats[k] = t
	return t


static func _fins() -> Texture2D:
	if _mats.has("tex:fins"):
		return _mats["tex:fins"]
	var img =  Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var v =  0.55 if x % 2 == 0 else 0.3
			if y % 16 < 3:
				v = 0.75 if y % 16 == 1 else 0.6
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	var t =  ImageTexture.create_from_image(img)
	_mats["tex:fins"] = t
	return t


static func lamp(kind: String, energy: float) -> Material:
	if energy <= 0.0:
		return material(kind)
	var key =  "%s@%.2f" % [kind, energy]
	if _mats.has(key):
		return _mats[key]
	var m =  (material(kind) as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.emission_enabled = true
	m.emission = LAMP_FRONT_ON if kind == "lamp_front" else LAMP_TAIL
	m.emission_energy_multiplier = energy
	if kind == "lamp_rear":
		m.albedo_color = Color(1.0, 0.35, 0.3)
	_mats[key] = m
	return m


static func kind_of(mesh: Mesh, surface: int) -> String:
	var src =  mesh.surface_get_material(surface)
	return src.resource_name if src != null else "trim"


static func apply(root: Node, paint =  Color(0, 0, 0, 0)) -> void :
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, material(kind_of(mi.mesh, i), paint))
