class_name MenuRoom
extends Node3D

const SCENE =  "res://resources/model/menu/look_room.scn"
const PLINTH_TOP =  0.191
const CITY_SEED =  3517
const GROUND_Y =  -0.03
const GROUND_SIZE =  900.0
const GRASS_TILE =  5.0
const ROAD_LEN =  520.0
const ROAD_Y =  -0.012
const WALK_TOP =  0.12
const WALK_NEAR =  Vector2(-6.0, -7.81)
const ROAD_NEAR =  Vector2(-7.81, -12.4)
const ROAD_FAR =  Vector2(-14.34, -18.93)
const WALK_FAR =  Vector2(-18.93, -20.75)
const CURB_W =  0.18
const HOUSE_FRONT =  -21.5
const HOUSE_SCALE =  1.65
const HOUSE_SPAN =  82.0
const HOUSE_GAP =  Vector2(2.0, 5.5)
const BACK_ROW =  -43.0
const HOUSE_TINTS =  [[0.0, 1.0, 1.0], [0.0, 1.0, 1.0], [0.11, 0.62, 1.04], [-0.33, 0.5, 1.1], 
	[-0.42, 0.6, 1.02], [-0.2, 0.42, 1.02], [0.0, 0.1, 1.15]]
const FACES =  [
	[Vector3.RIGHT, Vector3.UP, Vector3.BACK], 
	[Vector3.LEFT, Vector3.BACK, Vector3.UP], 
	[Vector3.UP, Vector3.BACK, Vector3.RIGHT], 
	[Vector3.BACK, Vector3.RIGHT, Vector3.UP], 
	[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT], 
]
const LAMP_STEP =  24.0
const LAMP_H =  7.2
const FLOOR_H =  3.0
const BLOCK_ROWS =  [
	[-74.0, -66.0, 115.0, Vector2i(3, 6), Vector2(12.0, 24.0), true], 
	[-112.0, -92.0, 175.0, Vector2i(5, 10), Vector2(14.0, 28.0), true], 
	[-205.0, -150.0, 260.0, Vector2i(8, 17), Vector2(16.0, 30.0), false], 
]
const WALLS =  ["b8b5ad", "d1c3a4", "a3b5c2", "e0d9c2", "9e5c4a", "8db8a8", "dcdcd6", "6b7884", "c9b49a"]
const GLASS =  Color(0.15, 0.19, 0.24)
const GLASS_LIT =  Color(0.46, 0.53, 0.6)
const CONCRETE =  Color(0.64, 0.64, 0.61)
const CURB =  Color(0.78, 0.78, 0.75)
const POLE =  Color(0.36, 0.38, 0.4)
const LAMP_GLASS =  Color(0.9, 0.9, 0.84)
const TREE_BANDS =  [[-37.0, -28.0, 70.0, 26, ["tree_broadleaf", "tree_birch", "tree_broadleaf", "tree_spruce"]], 
	[-55.0, -47.0, 110.0, 22, ["tree_broadleaf", "tree_spruce", "tree_birch"]], 
	[-14.0, -12.7, 60.0, 8, ["tree_shrub"]]]
const TREE_SIZE =  [Vector2(0.8, 1.15), Vector2(0.8, 1.15), Vector2(0.5, 0.75)]
const TREE_LOD_Z =  -30.0
const CAR_SPAN =  120.0
const CAR_SPEED =  Vector2(8.5, 13.0)
const CAR_EVERY =  Vector2(1.5, 4.5)
const CAR_FOLLOW =  12.0
const CAR_PAINT =  ["e8e8e4", "1d1f22", "8c9296", "a4202a", "1f3f73", "c9c2b0", "3d5a45", "d8d0c0", "5a6470", "e2e2dc"]
const CARS_MAX =  7
const WALKERS =  8
const WALKERS_MOBILE =  4
const WALK_SPAN =  34.0
const WALK_RATE =  Vector2(0.88, 1.12)
const WALK_SPEED =  1.4

var _rng =  RandomNumberGenerator.new()
var _house_mesh: ArrayMesh
var _paint: StandardMaterial3D
var _lanes: Array = []
var _cars: Array = []
var _spare: Array = []
var _car_def: VehicleDef
var _walkers: Array = []
var _walker_lanes: Array = []
var _walkers_due =  0
var _paints =  {}
var _built =  false


func show_room(on: bool) -> void :
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if on and not _built:
		_build()


func _build() -> void :
	_built = true
	_rng.randomize()
	var city =  RandomNumberGenerator.new()
	city.seed = CITY_SEED
	_build_room()
	_build_ground()
	_build_city(city)
	_build_houses(city)
	_build_trees(city)
	_build_traffic()
	for walk: Vector2 in [WALK_NEAR, WALK_FAR]:
		var mid =  (walk.x + walk.y) * 0.5
		_walker_lanes.append([mid + 0.42, 1.0])
		_walker_lanes.append([mid - 0.42, -1.0])
	_walkers_due = WALKERS_MOBILE if OS.has_feature("mobile") else WALKERS


func stand_point() -> Vector3:
	return global_position + Vector3(0.0, PLINTH_TOP, 0.0)


func _build_room() -> void :
	var ps =  load(SCENE) as PackedScene
	if ps == null:
		push_error("MenuRoom: cannot load " + SCENE)
		return
	var scene =  ps.instantiate() as Node3D
	var house =  scene.get_node_or_null("House") as MeshInstance3D
	if house != null:
		_house_mesh = house.mesh as ArrayMesh
		scene.remove_child(house)
		house.free()
	var room =  scene.get_node_or_null("Room") as MeshInstance3D
	if room != null:
		_paint = room.mesh.surface_get_material(0) as StandardMaterial3D
	add_child(scene)


func _build_ground() -> void :
	var grass =  _textured("grass", Vector3(GROUND_SIZE / GRASS_TILE, GROUND_SIZE / GRASS_TILE, 1.0))
	_plane(Vector3(0.0, GROUND_Y, 0.0), Vector2(GROUND_SIZE, GROUND_SIZE), 0.0, grass)
	for road: Vector2 in [ROAD_NEAR, ROAD_FAR]:
		var w =  absf(road.x - road.y)
		var mat =  _textured("road", Vector3(1.0, ROAD_LEN / w, 1.0))
		_plane(Vector3(0.0, ROAD_Y, (road.x + road.y) * 0.5), Vector2(w, ROAD_LEN), PI * 0.5, mat)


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


func _plane(at: Vector3, size: Vector2, yaw: float, mat: Material) -> void :
	var pm =  PlaneMesh.new()
	pm.size = size
	var mi =  MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position = at
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_city(rng: RandomNumberGenerator) -> void :
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half =  ROAD_LEN * 0.5
	for walk: Vector2 in [WALK_NEAR, WALK_FAR]:
		var z0 =  maxf(walk.x, walk.y)
		var z1 =  minf(walk.x, walk.y)
		_slab(st, Vector3( - half, GROUND_Y, z1), Vector3(half, WALK_TOP, z0), CONCRETE)
		var edge =  z1 if walk == WALK_NEAR else z0
		var inward =  1.0 if walk == WALK_NEAR else -1.0
		_slab(st, Vector3( - half, GROUND_Y, minf(edge, edge + inward * CURB_W)), 
			Vector3(half, WALK_TOP + 0.005, maxf(edge, edge + inward * CURB_W)), CURB)
	var median_near =  minf(ROAD_NEAR.x, ROAD_NEAR.y)
	var median_far =  maxf(ROAD_FAR.x, ROAD_FAR.y)
	_slab(st, Vector3( - half, GROUND_Y, median_near - CURB_W), Vector3(half, WALK_TOP, median_near), CURB)
	_slab(st, Vector3( - half, GROUND_Y, median_far), Vector3(half, WALK_TOP, median_far + CURB_W), CURB)
	var mid =  (median_near + median_far) * 0.5
	var x =  -3.5 * LAMP_STEP
	while x <= 3.5 * LAMP_STEP:
		_lamp(st, Vector3(x, 0.0, mid))
		x += LAMP_STEP
	for row: Array in BLOCK_ROWS:
		_block_row(st, rng, row)
	st.set_material(_city_paint())
	var mi =  MeshInstance3D.new()
	mi.name = "City"
	mi.mesh = st.commit()
	add_child(mi)


func _city_paint() -> StandardMaterial3D:
	if _paint != null:
		return _paint
	_paint = StandardMaterial3D.new()
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.85
	return _paint


func _lamp(st: SurfaceTool, at: Vector3) -> void :
	_cube(st, at + Vector3(0.0, LAMP_H * 0.5, 0.0), Vector3(0.16, LAMP_H, 0.16), POLE)
	_cube(st, at + Vector3(0.0, LAMP_H - 0.15, 0.0), Vector3(0.1, 0.1, 2.7), POLE)
	for side in [-1.0, 1.0]:
		_cube(st, at + Vector3(0.0, LAMP_H - 0.27, side * 1.2), Vector3(0.34, 0.14, 0.6), POLE)
		_cube(st, at + Vector3(0.0, LAMP_H - 0.35, side * 1.2), Vector3(0.26, 0.03, 0.46), LAMP_GLASS)


func _block_row(st: SurfaceTool, rng: RandomNumberGenerator, row: Array) -> void :
	var span: float = row[2]
	var floors: Vector2i = row[3]
	var widths: Vector2 = row[4]
	var fine: bool = row[5]
	var x =  - span + rng.randf_range(0.0, 10.0)
	while x < span:
		var w =  rng.randf_range(widths.x, widths.y)
		var d =  rng.randf_range(10.0, 16.0)
		var n =  rng.randi_range(floors.x, floors.y)
		var z =  rng.randf_range(float(row[0]), float(row[1]))
		var wall =  Color(WALLS[rng.randi() % WALLS.size()])
		_block(st, rng, Vector3(x + w * 0.5, 0.0, z), Vector3(w, n * FLOOR_H + 1.2, d), wall, n, fine)
		x += w + rng.randf_range(4.0, 14.0)


func _block(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, size: Vector3, wall: Color, floors: int, 
		fine: bool) -> void :
	_cube(st, at + Vector3(0.0, size.y * 0.5, 0.0), size, wall)
	_cube(st, at + Vector3(0.0, size.y + 0.2, 0.0), Vector3(size.x + 0.3, 0.4, size.z + 0.3), wall.darkened(0.18))
	for i in rng.randi_range(1, 2):
		var s =  Vector3(rng.randf_range(2.0, 4.5), rng.randf_range(1.5, 3.0), rng.randf_range(2.0, 4.0))
		var off =  Vector3(rng.randf_range(-0.3, 0.3) * size.x, size.y + 0.4 + s.y * 0.5, rng.randf_range(-0.3, 0.3) * size.z)
		_cube(st, at + off, s, wall.darkened(0.3))
	var front =  at.z + size.z * 0.5 + 0.03
	for f in floors:
		var y =  at.y + 1.0 + f * FLOOR_H + 1.35
		if fine:
			_windows(st, rng, Vector3(at.x, y, front), size.x, Vector3.RIGHT, Vector3(0.0, 0.0, 0.06))
			for side in [-1.0, 1.0]:
				_windows(st, rng, Vector3(at.x + side * (size.x * 0.5 + 0.03), y, at.z), size.z, Vector3.BACK, 
					Vector3(0.06, 0.0, 0.0))
		else:
			_cube(st, Vector3(at.x, y, front), Vector3(size.x - 1.2, 1.4, 0.06), GLASS)
			for side in [-1.0, 1.0]:
				_cube(st, Vector3(at.x + side * (size.x * 0.5 + 0.03), y, at.z), Vector3(0.06, 1.4, size.z - 1.2), GLASS)


func _windows(st: SurfaceTool, rng: RandomNumberGenerator, centre: Vector3, length: float, along: Vector3, 
		thick: Vector3) -> void :
	var count =  int((length - 1.0) / 2.6)
	if count <= 0:
		return
	var start =  - (count - 1) * 1.3
	for i in count:
		var c =  GLASS_LIT if rng.randf() < 0.22 else GLASS
		_cube(st, centre + along * (start + i * 2.6), along.abs() * 1.4 + Vector3(0.0, 1.5, 0.0) + thick, c)


func _slab(st: SurfaceTool, lo: Vector3, hi: Vector3, c: Color) -> void :
	_cube(st, (lo + hi) * 0.5, hi - lo, c)


func _cube(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void :
	var h =  s * 0.5
	st.set_color(col)
	for f: Array in FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1] * h
		var v: Vector3 = f[2] * h
		var o =  c + n * h
		var a =  o - u - v
		var b =  o + u - v
		var cc =  o + u + v
		var d =  o - u + v
		st.set_normal(n)
		for p in [a, cc, b, a, d, cc]:
			st.add_vertex(p)


func _build_houses(rng: RandomNumberGenerator) -> void :
	if _house_mesh == null:
		return
	var variants: Array[ArrayMesh] = []
	for t: Array in HOUSE_TINTS:
		variants.append(_tinted(_house_mesh, t))
	var aabb =  _house_mesh.get_aabb()
	var w =  aabb.size.x * HOUSE_SCALE
	var d =  aabb.size.z * HOUSE_SCALE
	for row in [[HOUSE_FRONT - d * 0.5, 0.0], [BACK_ROW, PI]]:
		var x =  - HOUSE_SPAN + rng.randf_range(0.0, 4.0)
		while x < HOUSE_SPAN:
			var mi =  MeshInstance3D.new()
			mi.mesh = variants[rng.randi() % variants.size()]
			mi.scale = Vector3.ONE * HOUSE_SCALE * rng.randf_range(0.96, 1.04)
			mi.position = Vector3(x + w * 0.5, 0.0, float(row[0]) + rng.randf_range(-0.3, 0.3) * (0.0 if row[1] == 0.0 else 4.0))
			mi.rotation.y = float(row[1])
			add_child(mi)
			x += w + rng.randf_range(HOUSE_GAP.x, HOUSE_GAP.y)


func _tinted(src: ArrayMesh, t: Array) -> ArrayMesh:
	if float(t[0]) == 0.0 and float(t[1]) == 1.0 and float(t[2]) == 1.0:
		return src
	var arr =  src.surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in cols.size():
		var c =  cols[i]
		if c.s > 0.5:
			cols[i] = Color.from_hsv(wrapf(c.h + float(t[0]), 0.0, 1.0), clampf(c.s * float(t[1]), 0.0, 1.0), 
				clampf(c.v * float(t[2]), 0.0, 1.0), c.a)
	arr[Mesh.ARRAY_COLOR] = cols
	var m =  ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, src.surface_get_material(0))
	return m


func _build_trees(rng: RandomNumberGenerator) -> void :
	for b in TREE_BANDS.size():
		var band: Array = TREE_BANDS[b]
		var size: Vector2 = TREE_SIZE[b]
		var kinds: Array = band[4]
		var span: float = band[2]
		for i in int(band[3]):
			var mi =  MeshInstance3D.new()
			var z =  rng.randf_range(float(band[0]), float(band[1]))
			var lod =  1 if z < TREE_LOD_Z else 0
			mi.mesh = TreeKit.mesh(str(kinds[rng.randi() % kinds.size()]), rng.randi() % TreeKit.VARIANTS, lod)
			mi.position = Vector3(rng.randf_range( - span, span), 0.0, z)
			mi.rotation.y = rng.randf() * TAU
			mi.scale = Vector3.ONE * rng.randf_range(size.x, size.y)
			mi.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			add_child(mi)


func _build_traffic() -> void :
	_car_def = VehicleDef.get_def("Sedan")
	if _car_def == null or _car_def.scene == null:
		return
	_lanes = [{"z": (ROAD_NEAR.x + ROAD_NEAR.y) * 0.5, "dir": 1.0, "wait": 0.0}, 
		{"z": (ROAD_FAR.x + ROAD_FAR.y) * 0.5, "dir": -1.0, "wait": 0.0}]
	for i in _lanes.size():
		var lane: Dictionary = _lanes[i]
		var x =  - CAR_SPAN + _rng.randf_range(0.0, 30.0)
		while x < CAR_SPAN and _cars.size() < CARS_MAX - 1:
			_spawn(i, x * float(lane.dir))
			x += _rng.randf_range(35.0, 80.0)
		lane.wait = _rng.randf_range(CAR_EVERY.x, CAR_EVERY.y)


func _spawn(li: int, x: float) -> void :
	var lane: Dictionary = _lanes[li]
	var car: Dictionary = _spare.pop_back() if not _spare.is_empty() else _new_car()
	if car.is_empty():
		return
	var node =  car.node as Node3D
	node.position = Vector3(x, 0.0, float(lane.z))
	node.rotation.y = - PI * 0.5 * float(lane.dir)
	node.visible = true
	car.lane = li
	car.speed = _rng.randf_range(CAR_SPEED.x, CAR_SPEED.y)
	car.cruise = car.speed
	_repaint(node, Color(CAR_PAINT[_rng.randi() % CAR_PAINT.size()]))
	_cars.append(car)


func _new_car() -> Dictionary:
	var model =  _car_def.scene.instantiate() as Node3D
	model.name = "Car"
	add_child(model)
	VehicleLook.apply(model)
	for n in model.find_children("*_Fine", "MeshInstance3D", true, false):
		(n as Node3D).visible = false
	var wheels: Array[Node3D] = []
	var radius =  0.41
	for w: Dictionary in _car_def.wheels():
		var node =  model.get_node_or_null(str(w.name)) as Node3D
		if node != null:
			wheels.append(node)
			radius = float(w.get("radius", radius))
	return {"node": model, "wheels": wheels, "radius": radius, "spin": 0.0, "speed": 0.0, "cruise": 0.0}


func _repaint(model: Node3D, colour: Color) -> void :
	var key =  colour.to_html(false)
	if not _paints.has(key):
		var m =  (VehicleLook.material("paint") as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.vertex_color_use_as_albedo = false
		m.albedo_color = colour
		_paints[key] = m
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			if VehicleLook.kind_of(mi.mesh, i) == "paint":
				mi.set_surface_override_material(i, _paints[key])


func _add_walker() -> void :
	var i =  _walkers.size()
	var lane: Array = _walker_lanes[i % _walker_lanes.size()]
	var av =  PlayerAvatar.new()
	av.name = "Walker%d" % i
	av.appearance = Appearance.random(_rng)
	add_child(av)
	var w =  {"node": av, "z": float(lane[0]), "dir": float(lane[1]), "speed": WALK_SPEED, "rate": 1.0}
	_walkers.append(w)
	_start_walk(w, _rng.randf_range( - WALK_SPAN, WALK_SPAN), false)


func _start_walk(w: Dictionary, x: float, fresh: bool) -> void :
	var av =  w.node as PlayerAvatar
	if fresh:
		av.set_appearance(Appearance.random(_rng))
	av.position = Vector3(x, WALK_TOP, float(w.z) + _rng.randf_range(-0.12, 0.12))
	av.rotation.y = PI * 0.5 * float(w.dir)
	w.rate = _rng.randf_range(WALK_RATE.x, WALK_RATE.y)
	var stride =  WALK_SPEED
	if av.anim != null and av.anim.has_animation("walk"):
		var clip =  av.anim.get_animation("walk")
		stride = maxf(float(clip.get_meta("root_speed", WALK_SPEED)), 0.5)
		av.anim.play("walk")
		av.anim.speed_scale = float(w.rate)
		av.anim.seek(_rng.randf() * clip.length, true)
	w.speed = stride * float(w.rate)


func _process(dt: float) -> void :
	if _walkers_due > 0:
		_walkers_due -= 1
		_add_walker()
	_drive_cars(dt)
	for w: Dictionary in _walkers:
		var av =  w.node as Node3D
		av.position.x += float(w.dir) * float(w.speed) * dt
		if av.position.x * float(w.dir) > WALK_SPAN:
			_start_walk(w, - WALK_SPAN * float(w.dir) - _rng.randf_range(0.0, 6.0) * float(w.dir), true)


func _drive_cars(dt: float) -> void :
	for li in _lanes.size():
		var lane: Dictionary = _lanes[li]
		lane.wait = float(lane.wait) - dt
		if float(lane.wait) <= 0.0 and _cars.size() < CARS_MAX:
			var from =  - CAR_SPAN * float(lane.dir)
			if _clear(li, from):
				_spawn(li, from)
				lane.wait = _rng.randf_range(CAR_EVERY.x, CAR_EVERY.y)
			else:
				lane.wait = 0.5
	var gone: Array = []
	for car: Dictionary in _cars:
		var node =  car.node as Node3D
		var dir =  float((_lanes[int(car.lane)] as Dictionary).dir)
		var ahead =  _gap_ahead(car)
		var want: float = float(car.cruise) if ahead > CAR_FOLLOW else float(car.cruise) * clampf((ahead - 6.0) / (CAR_FOLLOW - 6.0), 0.0, 1.0)
		car.speed = move_toward(float(car.speed), want, 6.0 * dt)
		var step =  float(car.speed) * dt
		node.position.x += dir * step
		car.spin = wrapf(float(car.spin) - step / float(car.radius), - PI, PI)
		for wheel: Node3D in car.wheels:
			wheel.basis = Basis(Vector3.RIGHT, float(car.spin))
		if node.position.x * dir > CAR_SPAN:
			gone.append(car)
	for car: Dictionary in gone:
		_cars.erase(car)
		(car.node as Node3D).visible = false
		_spare.append(car)


func _gap_ahead(car: Dictionary) -> float:
	var dir =  float((_lanes[int(car.lane)] as Dictionary).dir)
	var x =  (car.node as Node3D).position.x
	var best =  INF
	for other: Dictionary in _cars:
		if is_same(other, car) or int(other.lane) != int(car.lane):
			continue
		var d =  ((other.node as Node3D).position.x - x) * dir
		if d > 0.0:
			best = minf(best, d)
	return best


func _clear(li: int, x: float) -> bool:
	for car: Dictionary in _cars:
		if int(car.lane) == li and absf((car.node as Node3D).position.x - x) < CAR_FOLLOW * 1.5:
			return false
	return true
