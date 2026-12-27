class_name MenuDrive
extends Node3D

const SPEED =  17.0
const ROAD_W =  7.6
const SHOULDER_W =  1.6
const LANE_X =  1.9
const LENGTH =  720.0
const GRASS_TILE =  5.0
const DIRT_TILE =  2.6
const TREE_COUNT =  44
const TREE_KINDS =  ["tree_broadleaf", "tree_birch", "tree_spruce", "tree_broadleaf", "tree_bush", "tree_shrub", "tree_birch"]
const TREE_NEAR =  9.5
const TREE_FAR =  75.0
const TREE_LOD_X =  28.0
const LOOP_FRONT =  -320.0
const LOOP_BACK =  60.0
const POST_STEP =  25.0
const POST_X =  ROAD_W * 0.5 + 0.9
const POLE_STEP =  45.0
const POLE_X =  -9.0
const POLE_H =  8.6
const FOG_COLOR =  Color("c3d6e6")
const FOG_NEAR =  70.0
const FOG_FAR =  360.0
const BACKDROP_INNER =  330.0
const SHOT_TIME =  7.0
const SHOTS =  [
	[Vector3(3.7, 1.05, -6.4), Vector3(0.1, 0.75, -0.3), Vector3(0.0, 0.0, 1.1)], 
	[Vector3(6.8, 1.3, -0.7), Vector3(0.0, 0.8, -0.1), Vector3(0.0, 0.0, -1.0)], 
	[Vector3(-1.7, 2.2, 8.0), Vector3(0.4, 1.0, -4.0), Vector3(0.6, 0.0, 0.0)], 
	[Vector3(2.7, 0.5, -7.6), Vector3(-0.2, 0.8, 0.8), Vector3(-0.6, 0.0, 0.0)], 
]
const SHAKE_POS =  Vector3(0.04, 0.035, 0.025)
const SHAKE_ROT =  Vector3(0.55, 0.65, 0.85)
const SHAKE_FREQ =  0.55
const BUZZ =  0.004
const BUZZ_FREQ =  9.0
const BOB =  0.012
const TAIL_GLOW =  0.8
const SWAY =  0.22

var car: Node3D
var driver: PlayerAvatar

var _speed =  SPEED
var _road_mat: StandardMaterial3D
var _dirt_mat: StandardMaterial3D
var _grass_mat: StandardMaterial3D
var _trees: Array[MeshInstance3D] = []
var _movers: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _radius =  0.41
var _spin =  0.0
var _dist =  0.0
var _t =  0.0
var _shot =  0
var _shot_t =  0.0
var _noise =  FastNoiseLite.new()
var _rng =  RandomNumberGenerator.new()


func _ready() -> void :
	_rng.randomize()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_octaves = 2
	_noise.frequency = 1.0
	_noise.seed = _rng.randi()
	_shot = _rng.randi() % SHOTS.size()
	_build_ground()
	_build_roadside()
	_build_trees()
	_build_car()
	_fog()


func _build_ground() -> void :
	_road_mat = _textured("road", Vector3(1.0, LENGTH / ROAD_W, 1.0))
	_strip(Vector3(0.0, 0.02, 0.0), Vector2(ROAD_W, LENGTH), _road_mat)
	_dirt_mat = _textured("dirt", Vector3(SHOULDER_W / DIRT_TILE, LENGTH / DIRT_TILE, 1.0))
	for side in [-1.0, 1.0]:
		_strip(Vector3(side * (ROAD_W + SHOULDER_W) * 0.5, 0.012, 0.0), Vector2(SHOULDER_W, LENGTH), _dirt_mat)
	_grass_mat = _textured("grass", Vector3(LENGTH / GRASS_TILE, LENGTH / GRASS_TILE, 1.0))
	_strip(Vector3.ZERO, Vector2(LENGTH, LENGTH), _grass_mat)


func _textured(tex: String, uv: Vector3) -> StandardMaterial3D:
	var m =  StandardMaterial3D.new()
	m.albedo_texture = MapTextures.texture(tex)
	var n =  MapTextures.normal_texture(tex)
	if n != null:
		m.normal_enabled = true
		m.normal_texture = n
	m.roughness = float(MapTextures.ROUGH.get(tex, 0.92))
	m.uv1_scale = uv
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _strip(at: Vector3, size: Vector2, mat: Material) -> void :
	var pm =  PlaneMesh.new()
	pm.size = size
	var mi =  MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_roadside() -> void :
	var white =  MapTextures.plain(Color(0.92, 0.92, 0.9), 0.7)
	var band =  MapTextures.plain(Color(0.08, 0.08, 0.08), 0.8)
	var amber =  MapTextures.plain(Color(0.95, 0.55, 0.1), 0.5)
	var post_mesh =  BoxMesh.new()
	post_mesh.size = Vector3(0.1, 1.0, 0.1)
	var band_mesh =  BoxMesh.new()
	band_mesh.size = Vector3(0.105, 0.16, 0.105)
	var eye_mesh =  BoxMesh.new()
	eye_mesh.size = Vector3(0.11, 0.08, 0.04)
	var z =  LOOP_FRONT
	while z < LOOP_BACK:
		for side in [-1.0, 1.0]:
			var post =  Node3D.new()
			post.position = Vector3(side * POST_X, 0.0, z + (POST_STEP * 0.5 if side > 0.0 else 0.0))
			add_child(post)
			_part(post, post_mesh, white, Vector3(0.0, 0.5, 0.0))
			_part(post, band_mesh, band, Vector3(0.0, 0.82, 0.0))
			_part(post, eye_mesh, amber, Vector3(0.0, 0.82, 0.04 * side))
			_movers.append(post)
		z += POST_STEP
	var wood =  MapTextures.plain(Color(0.36, 0.27, 0.19), 0.9, 0.0, "wood")
	var pole_mesh =  CylinderMesh.new()
	pole_mesh.top_radius = 0.11
	pole_mesh.bottom_radius = 0.14
	pole_mesh.height = POLE_H
	pole_mesh.radial_segments = 8
	var arm_mesh =  BoxMesh.new()
	arm_mesh.size = Vector3(2.0, 0.12, 0.12)
	z = LOOP_FRONT
	while z < LOOP_BACK:
		var pole =  Node3D.new()
		pole.position = Vector3(POLE_X, 0.0, z)
		add_child(pole)
		_part(pole, pole_mesh, wood, Vector3(0.0, POLE_H * 0.5, 0.0))
		_part(pole, arm_mesh, wood, Vector3(0.0, POLE_H - 0.5, 0.0))
		_movers.append(pole)
		z += POLE_STEP
	var wire =  MapTextures.plain(Color(0.06, 0.06, 0.06), 0.6)
	var wire_mesh =  CylinderMesh.new()
	wire_mesh.top_radius = 0.012
	wire_mesh.bottom_radius = 0.012
	wire_mesh.height = LENGTH
	wire_mesh.radial_segments = 4
	for wx in [-0.85, 0.0, 0.85]:
		var w =  MeshInstance3D.new()
		w.mesh = wire_mesh
		w.material_override = wire
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		w.position = Vector3(POLE_X + wx, POLE_H - 0.42 + (0.2 if wx == 0.0 else 0.0), 0.0)
		add_child(w)


func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> void :
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)


func _build_trees() -> void :
	for i in TREE_COUNT:
		var mi =  MeshInstance3D.new()
		add_child(mi)
		_trees.append(mi)
		_place_tree(mi, _rng.randf_range(LOOP_FRONT, LOOP_BACK))


func _place_tree(mi: MeshInstance3D, z: float) -> void :
	var kind: String = TREE_KINDS[_rng.randi() % TREE_KINDS.size()]
	var side =  -1.0 if _rng.randf() < 0.5 else 1.0
	var x =  side * (TREE_NEAR + pow(_rng.randf(), 1.6) * (TREE_FAR - TREE_NEAR))
	if side < 0.0 and absf(x - POLE_X) < 2.0:
		x -= 2.5
	var lod =  0 if absf(x) < TREE_LOD_X else 1
	mi.mesh = TreeKit.mesh(kind, _rng.randi() % TreeKit.VARIANTS, lod)
	mi.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	mi.position = Vector3(x, 0.0, z)
	mi.rotation = Vector3(0.0, _rng.randf() * TAU, 0.0)
	mi.scale = Vector3.ONE * _rng.randf_range(0.8, 1.15)


func _build_car() -> void :
	var def =  VehicleDef.get_def("Sedan")
	if def == null or def.scene == null:
		return
	car = Node3D.new()
	car.name = "Car"
	car.position = Vector3(LANE_X, 0.0, 0.0)
	add_child(car)
	var model =  def.scene.instantiate() as Node3D
	model.name = "Model"
	car.add_child(model)
	VehicleLook.apply(model)
	for n in model.find_children("*_Fine", "MeshInstance3D", true, false):
		(n as Node3D).visible = false
	for pair in [["Lamp_Front", "lamp_front", 0.0], ["Lamp_Rear", "lamp_rear", TAIL_GLOW]]:
		var lamp =  model.get_node_or_null(str(pair[0])) as MeshInstance3D
		if lamp != null and lamp.mesh != null:
			lamp.material_override = VehicleLook.lamp(str(pair[1]), float(pair[2]))
	for w: Dictionary in def.wheels():
		var node =  model.get_node_or_null(str(w.name)) as Node3D
		if node != null:
			_wheels.append(node)
			_radius = float(w.get("radius", _radius))
	var s =  def.seat("driver")
	if s.is_empty():
		return
	driver = PlayerAvatar.new()
	driver.name = "Driver"
	driver.appearance = Appearance.current()
	car.add_child(driver)
	var hip =  VehicleDef.v3(s["hip"])
	var seat =  Vector3(hip.x, float(s["cushion_top"]), hip.z) + def.seat_fit("driver")
	driver.transform = Transform3D(Basis(Vector3.UP, PI), seat)
	if driver.anim != null and driver.anim.has_animation("stand"):
		driver.anim.play("stand")
	if driver.seat_pose != null:
		driver.seat_pose.use(false)
		driver.seat_pose.arms = true
		driver.seat_pose.on = true
		driver.seat_pose.snap(true)


func _fog() -> void :
	var world =  get_parent()
	var we =  world.get_node_or_null("Environment") as WorldEnvironment if world != null else null
	if we == null or we.environment == null:
		return
	var e =  we.environment
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = FOG_COLOR
	e.fog_light_energy = 1.0
	e.fog_density = 1.0
	e.fog_depth_begin = FOG_NEAR
	e.fog_depth_end = FOG_FAR
	e.fog_depth_curve = 1.0
	e.fog_sun_scatter = 0.0
	e.fog_aerial_perspective = 0.0
	e.fog_sky_affect = 0.0
	var sm =  e.sky.sky_material as ShaderMaterial if e.sky != null else null
	if sm != null:
		sm.set_shader_parameter("haze_color", FOG_COLOR)
		sm.set_shader_parameter("haze", MapBuilder.SKY_HAZE)
		e.fog_aerial_perspective = MapBuilder.SKY_AERIAL
	MapBackdrop.create(world as Node3D, {"seed": 5}, Vector2.ZERO, 0.0, BACKDROP_INNER)


func set_look(a: Dictionary) -> void :
	if driver != null and driver.has_method("set_appearance"):
		driver.call("set_appearance", a)


func _process(dt: float) -> void :
	_t += dt
	var step =  _speed * dt
	_dist += step
	_road_mat.uv1_offset.y = wrapf( - _dist / ROAD_W, 0.0, 1.0)
	_dirt_mat.uv1_offset.y = wrapf( - _dist / DIRT_TILE, 0.0, 1.0)
	_grass_mat.uv1_offset.y = wrapf( - _dist / GRASS_TILE, 0.0, 1.0)
	var span =  LOOP_BACK - LOOP_FRONT
	for m in _movers:
		m.position.z += step
		if m.position.z > LOOP_BACK:
			m.position.z -= span
	for tree in _trees:
		tree.position.z += step
		if tree.position.z > LOOP_BACK:
			_place_tree(tree, tree.position.z - span)
	_spin = wrapf(_spin - step / _radius, - PI, PI)
	for w in _wheels:
		w.basis = Basis(Vector3.RIGHT, _spin)
	if car != null:
		var k =  _speed / SPEED
		car.position = Vector3(LANE_X + SWAY * sin(_t * 0.17) * k, BOB * _noise.get_noise_2d(_t * 2.3, 11.0) * k, 0.0)
		car.rotation = Vector3(0.004 * _noise.get_noise_2d(_t * 1.7, 23.0) * k, 0.012 * cos(_t * 0.17) * k, 
			0.006 * _noise.get_noise_2d(_t * 2.1, 37.0) * k)
	_shot_t += dt
	if _shot_t >= SHOT_TIME:
		_shot_t = 0.0
		_shot = (_shot + 1 + _rng.randi() % (SHOTS.size() - 1)) % SHOTS.size()


func place(cam: Camera3D, frame_x: float) -> void :
	if car == null:
		return
	var shot: Array = SHOTS[_shot]
	var drift: Vector3 = shot[2]
	var pos: Vector3 = shot[0] + drift * (_shot_t / SHOT_TIME - 0.5)
	var at: Vector3 = shot[1]
	var root =  Transform3D(Basis(), car.position * Vector3(1.0, 0.0, 1.0))
	var eye =  root * pos
	var target =  root * at
	var f =  _t * SHAKE_FREQ
	eye += Vector3(SHAKE_POS.x * _noise.get_noise_2d(f, 101.0), SHAKE_POS.y * _noise.get_noise_2d(f, 202.0), 
		SHAKE_POS.z * _noise.get_noise_2d(f, 303.0))
	eye.y += BUZZ * sin(_t * TAU * BUZZ_FREQ) * (_speed / SPEED)
	var xf =  Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)
	var wob =  Vector3(deg_to_rad(SHAKE_ROT.x) * _noise.get_noise_2d(f, 404.0), 
		deg_to_rad(SHAKE_ROT.y) * _noise.get_noise_2d(f, 505.0), deg_to_rad(SHAKE_ROT.z) * _noise.get_noise_2d(f, 606.0))
	xf.basis = xf.basis * Basis.from_euler(wob)
	cam.global_transform = global_transform * xf
	var view =  cam.get_viewport().get_visible_rect().size
	cam.h_offset = - frame_x * eye.distance_to(target) * tan(deg_to_rad(cam.fov) * 0.5) * view.x / maxf(view.y, 1.0)
	cam.v_offset = 0.0
