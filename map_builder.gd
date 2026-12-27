






















class_name MapBuilder
extends RefCounted


const CELL =  16.0

const DYN_MASS =  Vector2(0.2, 20000.0)



const SPAWN_LIFT =  0.15
const DEFAULT_SPAWN =  Vector3(0.0, 0.89, 9.0)
const PAD_ID =  "spawnpoint"
const PAD_SIZE =  Vector3(2.08, 0.13, 2.08)
const PAD_STAND =  0.95
const PAD_COLOR =  Color("#1b2a22")
const PAD_RING =  Color("#2fd06a")





const ENV_DEFAULTS =  {
	"hemiSky": "#d8e8ff", "hemiGround": "#6b6b5a", "hemiIntensity": 0.75, 
	"ambientColor": "#ffffff", "ambientIntensity": 0.0, 
	"sunColor": "#fff2dd", "sunIntensity": 1.9, "sunDir": [18.0, 32.0, 14.0], "sunShadow": true, 
	"fog": true, "fogColor": "#bdd3e6", "fogNear": 90.0, "fogFar": 240.0, 
	"exposure": 1.0, "skyMode": "gradient", 
	"skyTop": "#2f68b0", "skyMid": "#bdd6ef", "skyBot": "#9a9482", "skyColor": "#9cbcd8", 
	"voidY": -120.0, 
}

const SKY_HAZE =  0.35
const GI_LIGHT_DROP =  0.6
const GI_LIGHT_SHARE =  0.5
const SKY_AERIAL =  0.85
const RDB2_ENV =  {
	"sunElev": 50.0, "sunAzim": -40.0, "sunEnergy": 1.1, "sunColor": "#ffffff", "sunShadow": true, 
	"ambColor": "#8c99ad", "ambEnergy": 1.0, "ambSky": 0.0, 
	"exposure": 1.0, "tonemap": "linear", "white": 1.0, 
	"sky": "atmosphere", "skyEnergy": 1.0, "clouds": 0.42, "cloudSpeed": 2.236, "cloudDir": 63.43, 
	"stars": 1.0, "sunDisc": 40.0, "sunSize": 0.45, 
	"skyTop": "#2f68b0", "skyMid": "#bdd6ef", "skyBot": "#9a9482", "skyColor": "#9cbcd8", "skyImage": "", 
	"fog": true, "fogColor": "#bdd3e6", "fogBegin": 90.0, "fogEnd": 240.0, "fogSky": 0.85, "haze": 0.35, 
}
const TONEMAPS =  {"linear": Environment.TONE_MAPPER_LINEAR, "filmic": Environment.TONE_MAPPER_FILMIC, 
	"aces": Environment.TONE_MAPPER_ACES, "agx": Environment.TONE_MAPPER_AGX}





static func build(parent: Node3D, map: Dictionary) -> Dictionary:
	var skipped =  {}
	WorldBuilder.build_lighting(parent)
	var env: Dictionary = map.get("env") if map.get("env") is Dictionary else {}
	var native: Dictionary = env.get("rdb2") if env.get("rdb2") is Dictionary else {}
	var map_assets: Dictionary = map.get("assets") if map.get("assets") is Dictionary else {}
	var sun_scale =  _apply_rdb2_env(parent, native, map_assets) if not native.is_empty() else _apply_env(parent, env, map_assets)

	var root =  Node3D.new()
	root.name = "Map"
	parent.add_child(root)
	Graphics.gi_world(parent)
	var statics =  Node3D.new()
	statics.name = "Static"
	root.add_child(statics)

	var radians =  map.has("version") or map.has("exportedAt")
	var assets: Dictionary = map.get("assets") if map.get("assets") is Dictionary else {}
	MapSounds.reset(assets)
	SurfaceFX.clear_overlays()
	var groups =  {}
	var merge: Dictionary = map.get("meshMerge") if map.get("meshMerge") is Dictionary else {}
	var opaque_cell =  maxf(num_of(merge.get("cell"), CELL), CELL) if Graphics.sdfgi_supported() else CELL
	var vertex_colors =  flag(merge.get("colors"), false)
	var shadow_mesh =  flag(merge.get("shadowMesh"), false)
	var low_poly =  flag(map.get("lowPoly"), false)
	var models =  {}
	var objects: Array = map.get("objects") if map.get("objects") is Array else []
	var grass_tops: Array = []
	var grass_blocks: Array = []
	for i in range(objects.size()):
		var obj = objects[i]
		if not (obj is Dictionary) or not (obj as Dictionary).has("type"):
			continue
		var type =  str(obj.type)
		var xf =  Transform3D(read_basis(obj, radians), vec3_of(obj.get("position"), Vector3(0, 0.5, 0)))
		var sc =  vec3_of(obj.get("scale"), Vector3.ONE)
		var solid =  _solid(obj)
		if type == "model":
			var model =  _model(obj, i, xf, sc, solid, assets, models)
			if model == null:
				_count(skipped, "模型")
			else:
				root.add_child(model)
				_doors(root, model, obj, assets, sc, models)
				MapSounds.attach(obj, model.get_node_or_null("Collider") as CollisionObject3D, root, xf.origin)
			continue
		var grass =  _grass_of(obj) if type == "box" else {}
		var look =  MapTextures.for_object(obj, assets, vertex_colors)
		if not grass.is_empty():
			look = {"key": "grass|ground", "material": GrassField.ground_material()}
		var repeat =  _repeat(obj.get("texRepeat"))
		if solid and MapBreakable.wanted(obj):
			root.add_child(MapBreakable.build(obj, xf, assets))
			continue
		if flag(obj.get("physics"), false) and solid:
			var loose =  _dynamic(obj, type, xf, sc, MapTextures.for_object(obj, assets).material if look.has("color") else look.material, repeat)
			root.add_child(loose)
			MapSounds.attach(obj, loose, root, xf.origin)
			continue
		if grass.is_empty():
			grass_blocks.append({"xf": xf, "size": sc})
		else:
			grass_tops.append({"xf": xf, "size": sc, "h": grass.h, "d": grass.d})
		var lm =  look.material as StandardMaterial3D
		var opaque =  lm == null or lm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		var cs =  opaque_cell if opaque else CELL
		var cell =  Vector2i(floori(xf.origin.x / cs), floori(xf.origin.z / cs))
		var key =  "%s#%d,%d" % [look.key, cell.x, cell.y]
		if not groups.has(key):
			var batch =  MeshBatch.new()
			batch.colored = look.has("color")
			groups[key] = {"batch": batch, "material": look.material, "shadow": opaque, "cell": "%s%d,%d" % [cs, cell.x, cell.y]}
		if look.has("color"):
			(groups[key].batch as MeshBatch).color = look.color
		_add_shape(groups[key].batch, type, xf, sc, repeat, MapShapes.params(obj), maxf(num_of(obj.get("texSize"), 0.0), 0.0), 
			str(obj.get("tex", "")) in MapTextures.GRAIN, low_poly)
		if solid:
			var body =  StaticBody3D.new()
			body.name = "%s%d" % [type.capitalize(), i]
			body.transform = xf
			var mat_key =  PhysMat.for_object(obj)
			body.physics_material_override = PhysMat.physics(mat_key)
			PhysMat.tag(body, mat_key)
			body.set_meta("surface", MapTextures.surface_of(obj))
			body.set_meta("tex", str(obj.get("tex", "")))
			if MapTextures.ground_of(obj) != "":
				body.set_meta("ground", MapTextures.ground_of(obj))
			_add_collision(body, type, sc, MapShapes.params(obj))
			statics.add_child(body)
			MapSounds.attach(obj, body, root, xf.origin)
		else:
			MapSounds.attach(obj, null, root, xf.origin)
			if type == "box":
				SurfaceFX.add_overlay(xf, sc, MapTextures.surface_of(obj))

	var meshes =  Node3D.new()
	meshes.name = "Meshes"
	Graphics.gi_keep(meshes)
	root.add_child(meshes)
	var shadow_cells =  {}
	for key in groups:
		var g: Dictionary = groups[key]
		var mesh =  ArrayMesh.new()
		(g.batch as MeshBatch).commit(mesh, g.material)
		var mi =  MeshInstance3D.new()
		mi.mesh = mesh


		mi.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if g.shadow and not shadow_mesh
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		meshes.add_child(mi)
		if shadow_mesh and g.shadow:
			if not shadow_cells.has(g.cell):
				shadow_cells[g.cell] = MeshBatch.new()
			(shadow_cells[g.cell] as MeshBatch).append_batch(g.batch)
	for c in shadow_cells:
		var sm =  ArrayMesh.new()
		(shadow_cells[c] as MeshBatch).commit(sm, null)
		var smi =  MeshInstance3D.new()
		smi.name = "ShadowCaster"
		smi.mesh = sm
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		smi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		meshes.add_child(smi)

	_build_waters(root, map.get("waters"))
	if map.get("outskirts") is Dictionary:
		var wenv: WorldEnvironment = parent.get_node_or_null("Environment")
		var fog =  wenv.environment.fog_depth_end if wenv != null and wenv.environment.fog_enabled else INF
		Graphics.gi_keep(MapOutskirts.build(root, map.outskirts, map.get("grass") if map.get("grass") is Dictionary else {}, fog))
	if not grass_tops.is_empty():
		if map.get("props") is Array:
			for d in map.props:
				if d is Dictionary and TreeKit.is_tree(str((d as Dictionary).get("id", ""))):
					var r =  TreeKit.clear_radius(str(d.id)) * clampf(num_of(d.get("s"), 1.0), 0.2, 5.0)
					if r > 0.0:
						grass_blocks.append({"at": vec3_of(d.get("p"), Vector3.ZERO), "r": r})
		GrassField.create(root, grass_tops, grass_blocks, map.get("grass") if map.get("grass") is Dictionary else {})

	if objects.is_empty():
		WorldBuilder.build_ground(parent)
		if str(map.get("build", "")) != "":
			_count(skipped, "内置地形 " + str(map.build))
	_build_lights(root, map.get("lights"), sun_scale, not native.is_empty())
	var npcs: Array = []
	_build_props(root, map.get("props"), skipped, npcs, map.get("grass") if map.get("grass") is Dictionary else {})
	_build_guns(root, map.get("guns"), skipped)
	_build_doors(root, map.get("doors"))
	_build_glass(root, map.get("glass"))
	for extra in [["saws", "电锯"]]:
		var list = map.get(extra[0])
		if list is Array and not (list as Array).is_empty():
			_count(skipped, extra[1], (list as Array).size())

	var spawns =  spawns_of(map)
	return {"spawn": spawns[0], "spawns": spawns, "spawn_random": spawns_random(map), 
		"void_y": void_y_of(map), "skipped": skipped, "npcs": npcs}


static func void_y_of(map: Dictionary) -> float:
	var env: Dictionary = map.get("env") if map.get("env") is Dictionary else {}
	if env.has("voidY"):
		return num_of(env.voidY, ENV_DEFAULTS.voidY)
	var parkour = map.get("parkour")
	if parkour is Dictionary and (parkour as Dictionary).has("killY"):
		return num_of(parkour.killY, ENV_DEFAULTS.voidY)
	return ENV_DEFAULTS.voidY


static func spawn_of(map: Dictionary) -> Vector3:
	return spawns_of(map)[0]


static func spawns_of(map: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for xf in pads_of(map):
		out.append(xf.origin + Vector3.UP * PAD_STAND)
	if not out.is_empty():
		return out
	var list = map.get("spawns")
	if list is Array:
		for p in list:
			if p is Array and (p as Array).size() >= 3:
				out.append(vec3_of(p, DEFAULT_SPAWN) + Vector3.UP * SPAWN_LIFT)
	if out.is_empty() and map.get("spawn") is Array:
		out.append(vec3_of(map.spawn, DEFAULT_SPAWN) + Vector3.UP * SPAWN_LIFT)
	if out.is_empty():
		out.append(DEFAULT_SPAWN + Vector3.UP * SPAWN_LIFT)
	return out


static func spawns_random(map: Dictionary) -> bool:
	return not pads_of(map).is_empty()


static func pads_of(map: Dictionary) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var list = map.get("props")
	if not (list is Array):
		return out
	for d in list:
		if d is Dictionary and str((d as Dictionary).get("id", "")) == PAD_ID:
			out.append(_prop_xf(d))
	return out


static func _prop_xf(d: Dictionary) -> Transform3D:
	var q =  Quaternion.IDENTITY
	if d.get("q") is Array and (d.q as Array).size() == 4:
		q = Quaternion(num_of(d.q[0], 0), num_of(d.q[1], 0), num_of(d.q[2], 0), num_of(d.q[3], 1)).normalized()
	return Transform3D(Basis(q), vec3_of(d.get("p"), Vector3(0, 1, 0)))





static func summarize(map: Dictionary) -> Dictionary:
	var radians =  map.has("version") or map.has("exportedAt")
	var lo =  Vector2(INF, INF)
	var hi =  Vector2( - INF, - INF)
	var count =  0
	var objects: Array = map.get("objects") if map.get("objects") is Array else []
	for obj in objects:
		if not (obj is Dictionary) or not (obj as Dictionary).has("type"):
			continue
		count += 1
		var b =  read_basis(obj, radians)
		var p =  vec3_of(obj.get("position"), Vector3.ZERO)
		var s =  vec3_of(obj.get("scale"), Vector3.ONE).abs() * 0.5
		for c: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
			var w =  p + b * (c * s)
			lo = Vector2(minf(lo.x, w.x), minf(lo.y, w.z))
			hi = Vector2(maxf(hi.x, w.x), maxf(hi.y, w.z))
	var props =  {}
	var missing =  {}
	if map.get("props") is Array:
		for d in map.props:
			if d is Dictionary and d.has("id"):
				var id =  str(d.id)
				if id == PAD_ID:
					continue
				if placeable(id):
					props[id] = int(props.get(id, 0)) + 1
				else:
					_count(missing, id)
	if map.get("guns") is Array:
		for d in map.guns:
			if d is Dictionary and d.has("id"):
				var gid =  str(d.id)
				if Inventory.weapon_id(gid):
					props[gid] = int(props.get(gid, 0)) + 1
				else:
					_count(missing, "枪械")
	if objects.is_empty() and str(map.get("build", "")) != "":
		_count(missing, "内置地形 " + str(map.build))
	for extra in [["saws", "电锯"]]:
		if map.get(extra[0]) is Array and not (map.get(extra[0]) as Array).is_empty():
			_count(missing, extra[1], (map.get(extra[0]) as Array).size())
	var lights: int = (map.lights as Array).size() if map.get("lights") is Array else 0
	var rect =  Rect2(lo, hi - lo) if count > 0 else Rect2()
	var spawns =  spawns_of(map)
	return {"size": rect.size, "rect": rect, "objects": count, "props": props, 
		"lights": lights, "spawn": spawns[0], "spawns": spawns, "missing": missing}






static func read_basis(obj: Dictionary, radians: bool) -> Basis:
	var q = obj.get("quaternion")
	if q is Array and (q as Array).size() == 4:
		return Basis(Quaternion(num_of(q[0], 0), num_of(q[1], 0), num_of(q[2], 0), 
			num_of(q[3], 1)).normalized())
	var rd = obj.get("rotationDeg")
	if rd is Array:
		return Basis.from_euler(vec3_of(rd, Vector3.ZERO) * (PI / 180.0), EULER_ORDER_XYZ)
	var r = obj.get("rotation")
	if r is Array:
		var e =  vec3_of(r, Vector3.ZERO)
		if not radians and (absf(e.x) > TAU + 0.001 or absf(e.y) > TAU + 0.001 or absf(e.z) > TAU + 0.001):
			e *= PI / 180.0
		return Basis.from_euler(e, EULER_ORDER_XYZ)
	for k in ["rotationYRad", "angleRad"]:
		if obj.get(k) != null:
			return Basis(Vector3.UP, num_of(obj.get(k), 0))
	for k in ["angleY", "rotationY", "angle", "yaw"]:
		if obj.get(k) != null:
			return Basis(Vector3.UP, deg_to_rad(num_of(obj.get(k), 0)))
	return Basis.IDENTITY






static func _add_shape(batch: MeshBatch, type: String, xf: Transform3D, sc: Vector3, repeat: Vector2, 
		p: Dictionary = {}, tile: float = 0.0, grain =  false, flat =  false) -> void :
	if type == "box" or not MapShapes.has(type):
		batch.add_box(xf, sc.abs(), repeat, tile, grain)
	elif flat:
		batch.add_arrays(MapShapes.faceted(type, _full(type, p)), xf, sc, repeat)
	else:
		batch.add_arrays(MapShapes.arrays(type, _full(type, p)), xf, sc, repeat)


static func _full(type: String, p: Dictionary) -> Dictionary:
	return p if not p.is_empty() or MapShapes.SPECS.get(type, {}).is_empty() else MapShapes.params_of(type, {})


static func _add_collision(body: CollisionObject3D, type: String, sc: Vector3, p: Dictionary = {}) -> void :
	var a =  sc.abs()
	p = _full(type, p)
	var shape: Shape3D
	if type == "box" or not MapShapes.has(type):
		var box =  BoxShape3D.new()
		box.size = a.max(Vector3.ONE * 0.005)
		shape = box
		WorldBuilder.add_particle_collider(body, box.size)
	elif type == "cylinder" and is_equal_approx(a.x, a.z) and p.top == 1.0 and p.bottom == 1.0 and p.arc >= MapShapes.FULL:
		var cyl =  CylinderShape3D.new()
		cyl.radius = a.x * 0.5
		cyl.height = a.y
		shape = cyl
	elif type == "sphere" and is_equal_approx(a.x, a.y) and is_equal_approx(a.y, a.z):
		var sph =  SphereShape3D.new()
		sph.radius = a.x * 0.5
		shape = sph
	else:
		for piece in MapShapes.hulls(type, p):
			var hull =  ConvexPolygonShape3D.new()
			var pts =  PackedVector3Array()
			for v in piece:
				pts.append(v * sc)
			hull.points = pts
			var hcs =  CollisionShape3D.new()
			hcs.shape = hull
			body.add_child(hcs)
		return
	var cs =  CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)


static func _dynamic(obj: Dictionary, type: String, xf: Transform3D, sc: Vector3, 
		material: Material, repeat: Vector2) -> RigidBody3D:
	var rb =  RigidBody3D.new()
	rb.name = "Loose"
	rb.transform = xf
	rb.set_meta("surface", MapTextures.surface_of(obj))
	var mat_key =  PhysMat.for_object(obj)
	PhysMat.tag(rb, mat_key)
	var p =  MapShapes.params(obj)
	_add_collision(rb, type, sc, p)
	var mass =  num_of(obj.get("mass"), PhysMat.mass(mat_key, sc, shape_volume(type, sc, p)))
	rb.mass = clampf(mass, DYN_MASS.x, DYN_MASS.y)
	var pm =  PhysicsMaterial.new()
	pm.friction = clampf(num_of(obj.get("friction"), PhysMat.friction(mat_key)), 0.0, 4.0)
	pm.bounce = clampf(num_of(obj.get("bounce"), 0.12), 0.0, 0.95)
	rb.physics_material_override = pm
	rb.linear_damp = 0.04
	rb.angular_damp = 0.25
	var batch =  MeshBatch.new()
	_add_shape(batch, type, Transform3D.IDENTITY, sc, repeat, p)
	var mesh =  ArrayMesh.new()
	batch.commit(mesh, material)
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	rb.add_child(mi)
	return rb


static func shape_volume(type: String, sc: Vector3, p: Dictionary = {}) -> float:
	var a =  sc.abs()
	return a.x * a.y * a.z * MapShapes.volume(type, _full(type, p))


static func _model(obj: Dictionary, index: int, xf: Transform3D, sc: Vector3, solid: bool, 
		assets: Dictionary, cache: Dictionary) -> Node3D:
	var meshes = obj.get("meshes")
	var shared =  ""
	if meshes is String and assets.get(meshes) is Dictionary:
		shared = meshes
		meshes = (assets[shared] as Dictionary).get("meshes")
	if not (meshes is Array) or (meshes as Array).is_empty():
		return null
	var mesh: ArrayMesh = cache.get(shared) if shared != "" and cache.has(shared) else null
	if mesh == null:
		mesh = ArrayMesh.new()
		for md in meshes:
			if md is Dictionary:
				_model_mesh(mesh, md, obj, assets)
		if shared != "":
			cache[shared] = mesh
	if mesh.get_surface_count() == 0:
		return null
	var node =  Node3D.new()
	node.name = "Model%d" % index
	node.transform = xf
	Graphics.gi_keep(node)
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = sc
	node.add_child(mi)
	if not solid:
		return node
	if str(obj.get("collider", "mesh")) != "box":
		var key =  "%s|%s" % [shared, sc] if shared != "" else ""
		var tri: ConcavePolygonShape3D = cache.get(key) if key != "" and cache.has(key) else null
		if tri == null:
			tri = _mesh_shape(mesh, sc)
			if key != "":
				cache[key] = tri
		var mbody =  StaticBody3D.new()
		mbody.name = "Collider"
		mbody.physics_material_override = PhysMat.physics(PhysMat.for_object(obj))
		PhysMat.tag(mbody, PhysMat.for_object(obj))
		mbody.set_meta("surface", MapTextures.surface_of(obj))
		mbody.set_meta("blood_mesh", true)
		var mcs =  CollisionShape3D.new()
		mcs.shape = tri
		mbody.add_child(mcs)
		node.add_child(mbody)
		return node
	var bounds: Dictionary = obj.get("bounds") if obj.get("bounds") is Dictionary else {}
	var center =  vec3_of(bounds.get("center"), Vector3.ZERO)
	var size =  vec3_of(bounds.get("size"), Vector3.ONE)
	var body =  StaticBody3D.new()
	body.name = "Collider"
	body.physics_material_override = PhysMat.physics(PhysMat.for_object(obj))
	PhysMat.tag(body, PhysMat.for_object(obj))
	body.set_meta("surface", MapTextures.surface_of(obj))
	body.set_meta("blood_mesh", true)
	var box =  BoxShape3D.new()
	box.size = (size * sc).abs().max(Vector3.ONE * 0.04)
	var cs =  CollisionShape3D.new()
	cs.shape = box
	cs.position = center * sc
	body.add_child(cs)
	node.add_child(body)
	return node


static func _doors(root: Node3D, model: Node3D, obj: Dictionary, assets: Dictionary, sc: Vector3, cache: Dictionary) -> void :
	var shared = obj.get("meshes")
	if not (shared is String) or not (assets.get(shared) is Dictionary):
		return
	var list = (assets[shared] as Dictionary).get("doors")
	if not (list is Array):
		return
	var s =  absf(sc.x)
	for def in list:
		if not (def is Dictionary):
			continue
		var b =  Basis(vec3_of(def.get("x"), Vector3.RIGHT), vec3_of(def.get("y"), Vector3.UP), 
			vec3_of(def.get("z"), Vector3.BACK)).orthonormalized()
		var frame =  model.transform * Transform3D(b, vec3_of(def.get("origin"), Vector3.ZERO) * s)
		var make =  func(md: Variant, k: float) -> ArrayMesh: return _door_mesh(md, k, obj, assets, cache)
		root.add_child(Door.build(def, frame, s, make), true)


static func _door_mesh(md: Variant, k: float, obj: Dictionary, assets: Dictionary, cache: Dictionary) -> ArrayMesh:
	if not (md is Dictionary):
		return null
	var key =  "door|%d|%s" % [(md as Dictionary).hash(), k]
	if cache.has(key):
		return cache[key]
	var scaled =  (md as Dictionary).duplicate()
	var pos: Array = []
	for v in (md as Dictionary).get("positions", []):
		pos.append(num_of(v, 0.0) * k)
	scaled["positions"] = pos
	var mesh =  ArrayMesh.new()
	_model_mesh(mesh, scaled, obj, assets)
	cache[key] = mesh
	return mesh


static func _mesh_shape(mesh: ArrayMesh, sc: Vector3) -> ConcavePolygonShape3D:
	var faces =  PackedVector3Array()
	for s in mesh.get_surface_count():
		var arrays =  mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var base =  faces.size()
		faces.resize(base + idx.size())
		for k in idx.size():
			faces[base + k] = v[idx[k]] * sc
	var shape =  ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


static func _model_mesh(mesh: ArrayMesh, md: Dictionary, obj: Dictionary, assets: Dictionary) -> void :
	var pos: Array = md.get("positions") if md.get("positions") is Array else []
	var n =  pos.size() / 3
	if n < 3:
		return
	var verts =  PackedVector3Array()
	verts.resize(n)
	for i in n:
		verts[i] = Vector3(num_of(pos[i * 3], 0), num_of(pos[i * 3 + 1], 0), num_of(pos[i * 3 + 2], 0))
	var normals =  PackedVector3Array()
	var nrm = md.get("normals")
	if nrm is Array and (nrm as Array).size() >= n * 3:
		normals.resize(n)
		for i in n:
			normals[i] = Vector3(num_of(nrm[i * 3], 0), num_of(nrm[i * 3 + 1], 1), num_of(nrm[i * 3 + 2], 0))
	var uvs =  PackedVector2Array()
	var uv = md.get("uvs")
	if uv is Array and (uv as Array).size() >= n * 2:
		uvs.resize(n)
		for i in n:
			uvs[i] = Vector2(num_of(uv[i * 2], 0), 1.0 - num_of(uv[i * 2 + 1], 0))
	var idx =  PackedInt32Array()
	var src = md.get("indices")
	if src is Array and not (src as Array).is_empty():
		for v in src:
			idx.append(clampi(int(num_of(v, 0)), 0, n - 1))
	else:
		for i in n:
			idx.append(i)
	var groups: Array = []
	if md.get("groups") is Array:
		for g in md.groups:
			if g is Dictionary:
				groups.append(g)
	if groups.is_empty():
		groups.append({"start": 0, "count": idx.size(), "materialIndex": 0})
	if normals.is_empty():
		normals.resize(n)
		for t in range(0, idx.size() - 2, 3):
			var a =  verts[idx[t]]
			var f =  (verts[idx[t + 1]] - a).cross(verts[idx[t + 2]] - a)
			for k in 3:
				normals[idx[t + k]] += f
		for i in n:
			normals[i] = normals[i].normalized() if normals[i].length_squared() > 1e-12 else Vector3.UP
	var mats: Array = []
	if md.get("materials") is Array:
		mats = md.materials
	elif md.get("material") is Dictionary:
		mats = [md.material]
	if mats.is_empty():
		mats = [{"color": str(obj.get("color", "#ffffff"))}]
	for g in groups:
		var start =  clampi(int(num_of(g.get("start"), 0)), 0, idx.size())
		var count =  clampi(int(num_of(g.get("count"), idx.size())), 0, idx.size() - start)
		count -= count % 3
		if count <= 0:
			continue
		var tri =  PackedInt32Array()
		tri.resize(count)
		for t in range(0, count, 3):
			tri[t] = idx[start + t]
			tri[t + 1] = idx[start + t + 2]
			tri[t + 2] = idx[start + t + 1]
		var arrays =  []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		if not uvs.is_empty():
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = tri
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi =  clampi(int(num_of(g.get("materialIndex"), 0)), 0, mats.size() - 1)
		var md_mat = mats[mi]
		mesh.surface_set_material(mesh.get_surface_count() - 1, 
			MapTextures.for_model(md_mat if md_mat is Dictionary else {}, assets))










static func _build_lights(root: Node3D, list: Variant, sun_scale: float, shadows: bool = false) -> void :
	if not (list is Array):
		return
	var merged =  {}
	for raw in list:
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw
		var spot =  str(d.get("type", "point")) == "spot"
		var p =  vec3_of(d.get("position"), Vector3(0, 3, 0))
		var l =  {
			"spot": spot, "p": p, "color": color_of(d.get("color"), Color.WHITE), 
			"intensity": clampf(num_of(d.get("intensity"), 6.0), 0.0, 400.0), 
			"distance": clampf(num_of(d.get("distance"), 18.0), 0.0, 400.0), 
			"decay": clampf(num_of(d.get("decay"), 2.0), 0.0, 4.0), 
			"angle": clampf(num_of(d.get("angle"), 35.0), 1.0, 89.0), 
			"penumbra": clampf(num_of(d.get("penumbra"), 0.35), 0.0, 1.0), 
			"target": vec3_of(d.get("target"), p + Vector3.DOWN * 4.0), 
			"shadow": shadows and flag(d.get("castShadow"), false), 
		}
		var key =  "%s|%s|%s|%.2f|%.2f|%.1f|%s|%s" % [spot, p.snappedf(0.001), l.color.to_html(), 
			l.distance, l.decay, l.angle, (l.target as Vector3).snappedf(0.001), l.shadow]
		if merged.has(key):
			merged[key].intensity += l.intensity
		else:
			merged[key] = l
	var lights =  Node3D.new()
	lights.name = "Lights"
	root.add_child(lights)
	for key in merged:
		var l: Dictionary = merged[key]
		var light: Light3D
		if l.spot:
			var s =  SpotLight3D.new()

			s.spot_range = l.distance if l.distance > 0.0 else 100.0
			s.spot_attenuation = l.decay
			s.spot_angle = l.angle


			s.spot_angle_attenuation = lerpf(0.05, 1.0, l.penumbra)
			light = s
		else:
			var o =  OmniLight3D.new()
			o.omni_range = l.distance if l.distance > 0.0 else 100.0
			o.omni_attenuation = l.decay
			light = o
		light.light_color = l.color
		light.light_energy = l.intensity * sun_scale
		light.shadow_enabled = l.shadow
		lights.add_child(light)
		light.position = l.p
		if l.spot and not (l.target as Vector3).is_equal_approx(l.p):
			var dir: Vector3 = ((l.target as Vector3) - (l.p as Vector3)).normalized()
			light.basis = Basis.looking_at(dir, Vector3.RIGHT if absf(dir.y) > 0.99 else Vector3.UP)
		var gi =  light.duplicate() as Light3D
		gi.light_energy = light.light_energy * GI_LIGHT_SHARE
		Graphics.gi_proxy(gi)
		light.add_child(gi)
		gi.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, - GI_LIGHT_DROP) if l.spot
			else light.basis.inverse() * Vector3(0.0, - GI_LIGHT_DROP, 0.0))


static func _build_props(root: Node3D, list: Variant, skipped: Dictionary, npcs: Array, style: Dictionary = {}) -> void :
	if not (list is Array):
		return
	var props =  Node3D.new()
	props.name = "Props"
	root.add_child(props)
	var trees =  []
	for d in list:
		if not (d is Dictionary) or not (d as Dictionary).has("id"):
			continue
		var id =  str(d.id)
		if TreeKit.is_tree(id):
			trees.append({"id": id, "xf": _prop_xf(d), "d": d})
			continue
		if id == PAD_ID:
			props.add_child(_pad(_prop_xf(d)), true)
			continue
		if SpawnCatalog.is_doll(id):
			npcs.append({"id": id, "xf": _prop_xf(d)})
			continue
		if SpawnCatalog.is_vehicle(id):
			var car =  SpawnCatalog.make_vehicle(id)
			car.transform = _prop_xf(d)
			car.paint = color_of(d.paint, Color.WHITE) if d.get("paint") != null else VehicleLook.pick_at(car.transform.origin)
			props.add_child(car, true)
			continue
		var prop =  MapProp.create(id)
		if prop == null:
			_count(skipped, id)
			continue
		prop.transform = _prop_xf(d)
		props.add_child(prop, true)
	Graphics.gi_keep(TreeField.create(root, trees, style))


static func _build_guns(root: Node3D, list: Variant, skipped: Dictionary) -> void :
	if not (list is Array):
		return
	var holder: Node3D = null
	for d in list:
		if not (d is Dictionary) or not (d as Dictionary).has("id"):
			continue
		var id =  Loadout.retired_id(str(d.id))
		var build =  Gunsmith.LEGACY_DOT if flag(d.get("optic"), false) else str(d.get("build", ""))
		var full =  DroppedWeapon.full_ammo(id)
		if id != str(d.id):
			build = Loadout.retired_build(str(d.id), build)
			full = Gunsmith.mag_of(id, build)
		var rb: DroppedWeapon = null
		if Inventory.weapon_id(id):
			rb = DroppedWeapon.build(id, int(num_of(d.get("ammo"), full)), build)
		if rb == null:
			_count(skipped, "枪械")
			continue
		if holder == null:
			holder = Node3D.new()
			holder.name = "Weapons"
			root.add_child(holder)
		rb.transform = _prop_xf(d)
		holder.add_child(rb, true)


static func _build_doors(root: Node3D, list: Variant) -> void :
	if not (list is Array):
		return
	var holder: Node3D = null
	for d in list:
		if not (d is Dictionary):
			continue
		if holder == null:
			holder = Node3D.new()
			holder.name = "Doors"
			root.add_child(holder)
		holder.add_child(DoorKit.build(d), true)


static func _build_glass(root: Node3D, list: Variant) -> void :
	if not (list is Array):
		return
	var holder: Node3D = null
	for d in list:
		if not (d is Dictionary):
			continue
		if holder == null:
			holder = Node3D.new()
			holder.name = "Glass"
			root.add_child(holder)
		holder.add_child(MapGlass.build(d), true)


static func item_name(id: String) -> String:
	if Inventory.weapon_id(id):
		return Loadout.display_name(id)
	if TreeKit.is_tree(id):
		return TreeKit.display_name(id)
	return SpawnCatalog.display_name(id)


static func placeable(id: String) -> bool:
	return MapProp.KINDS.has(id) or SpawnCatalog.is_doll(id) or SpawnCatalog.is_vehicle(id) or TreeKit.is_tree(id)


static func _pad(xf: Transform3D) -> StaticBody3D:
	var body =  StaticBody3D.new()
	body.name = "SpawnPad"
	body.transform = xf
	body.set_meta("surface", "concrete")
	var shape =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = PAD_SIZE
	shape.shape = box
	body.add_child(shape)
	var base =  MeshInstance3D.new()
	var bm =  BoxMesh.new()
	bm.size = PAD_SIZE
	bm.material = MapTextures.plain(PAD_COLOR, 0.8)
	base.mesh = bm
	body.add_child(base)
	var ring =  MeshInstance3D.new()
	var tm =  TorusMesh.new()
	tm.inner_radius = PAD_SIZE.x * 0.24
	tm.outer_radius = PAD_SIZE.x * 0.42
	tm.rings = 32
	var rm =  StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = PAD_RING
	tm.material = rm
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(1.0, 0.03, 1.0)
	ring.position.y = PAD_SIZE.y * 0.5
	body.add_child(ring)
	return body




static func _apply_env(parent: Node3D, raw: Dictionary, assets: Dictionary = {}) -> float:
	var sun: DirectionalLight3D = parent.get_node_or_null("Sun")
	var wenv: WorldEnvironment = parent.get_node_or_null("Environment")
	var base_sun =  sun.light_energy if sun != null else 1.0
	var sun_scale =  base_sun / float(ENV_DEFAULTS.sunIntensity)
	if raw.is_empty() or sun == null or wenv == null:
		return sun_scale
	var e =  wenv.environment
	var d =  ENV_DEFAULTS

	sun.light_energy = base_sun * clampf(num_of(raw.get("sunIntensity"), d.sunIntensity), 0.0, 8.0) / d.sunIntensity
	if _differs(raw, "sunColor"):
		sun.light_color = color_of(raw.sunColor, Color.WHITE)
	var dir =  vec3_of(raw.get("sunDir"), Vector3(18, 32, 14))
	if _differs(raw, "sunDir") and dir.length() > 0.0001:


		var fwd =  - dir.normalized()
		sun.basis = Basis.looking_at(fwd, Vector3.RIGHT if absf(fwd.y) > 0.99 else Vector3.UP)
	if not flag(raw.get("sunShadow"), true):
		sun.set_meta("no_shadow", true)

	var hemi =  clampf(num_of(raw.get("hemiIntensity"), d.hemiIntensity), 0.0, 6.0)
	var amb =  clampf(num_of(raw.get("ambientIntensity"), d.ambientIntensity), 0.0, 6.0)
	var total =  hemi + amb
	e.ambient_light_energy *= total / d.hemiIntensity
	if _differs(raw, "hemiSky") or _differs(raw, "hemiGround"):


		var now =  color_of(raw.get("hemiSky"), Color(d.hemiSky)).lerp(color_of(raw.get("hemiGround"), Color(d.hemiGround)), 0.5)
		var was =  Color(d.hemiSky).lerp(Color(d.hemiGround), 0.5)
		var c =  e.ambient_light_color
		e.ambient_light_color = Color(c.r * now.r / maxf(was.r, 0.01), c.g * now.g / maxf(was.g, 0.01), 
			c.b * now.b / maxf(was.b, 0.01))
	if amb > 0.0 and total > 0.0:
		e.ambient_light_color = e.ambient_light_color.lerp(color_of(raw.get("ambientColor"), Color.WHITE), amb / total)
	e.tonemap_exposure = clampf(num_of(raw.get("exposure"), d.exposure), 0.1, 4.0)

	var mode =  str(raw.get("skyMode", d.skyMode))
	if e.sky != null:
		if mode == "image" and _panorama(e, str(raw.get("skyImage", "")), assets):
			pass
		elif mode == "color":
			var c =  color_of(raw.get("skyColor"), Color(d.skyColor))
			e.sky.sky_material = WorldBuilder.gradient_sky(c, c, c)
		elif mode == "gradient" and (_differs(raw, "skyTop") or _differs(raw, "skyMid") or _differs(raw, "skyBot")):
			e.sky.sky_material = WorldBuilder.gradient_sky(color_of(raw.get("skyTop"), Color(d.skyTop)), 
				color_of(raw.get("skyMid"), Color(d.skyMid)), color_of(raw.get("skyBot"), Color(d.skyBot)))



	if flag(raw.get("fog"), d.fog):
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_light_color = color_of(raw.get("fogColor"), Color(d.fogColor))
		e.fog_light_energy = 1.0
		e.fog_density = 1.0
		e.fog_depth_begin = clampf(num_of(raw.get("fogNear"), d.fogNear), 0.0, 4000.0)
		e.fog_depth_end = maxf(e.fog_depth_begin + 1.0, clampf(num_of(raw.get("fogFar"), d.fogFar), 1.0, 8000.0))
		e.fog_depth_curve = 1.0
		e.fog_sun_scatter = 0.0
		e.fog_aerial_perspective = 0.0
		e.fog_sky_affect = 0.0
		var sm =  e.sky.sky_material as ShaderMaterial if e.sky != null else null
		if sm != null:
			sm.set_shader_parameter("haze_color", e.fog_light_color)
			sm.set_shader_parameter("haze", SKY_HAZE)
			e.fog_aerial_perspective = SKY_AERIAL
	return base_sun / float(d.sunIntensity)


static func rdb2_env(raw: Dictionary) -> Dictionary:
	var out =  RDB2_ENV.duplicate()
	for k in raw:
		if out.has(k):
			out[k] = raw[k]
	return out


static func sun_vector(elev_deg: float, azim_deg: float) -> Vector3:
	var el =  deg_to_rad(clampf(elev_deg, -90.0, 90.0))
	var az =  deg_to_rad(azim_deg)
	return Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))


static func _apply_rdb2_env(parent: Node3D, raw: Dictionary, assets: Dictionary) -> float:
	var sun: DirectionalLight3D = parent.get_node_or_null("Sun")
	var wenv: WorldEnvironment = parent.get_node_or_null("Environment")
	var base_sun =  sun.light_energy if sun != null else 1.0
	var sun_scale =  base_sun / float(ENV_DEFAULTS.sunIntensity)
	if sun == null or wenv == null:
		return sun_scale
	var r =  rdb2_env(raw)
	var e =  wenv.environment
	sun.light_energy = clampf(num_of(r.sunEnergy, 1.1), 0.0, 16.0)
	sun.light_color = color_of(r.sunColor, Color.WHITE)
	var to_sun =  sun_vector(num_of(r.sunElev, 50.0), num_of(r.sunAzim, -40.0))
	sun.basis = Basis.looking_at( - to_sun, Vector3.RIGHT if absf(to_sun.y) > 0.99 else Vector3.UP)
	if not flag(r.sunShadow, true):
		sun.set_meta("no_shadow", true)

	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = color_of(r.ambColor, Color(0.55, 0.6, 0.68))
	e.ambient_light_energy = clampf(num_of(r.ambEnergy, 1.0), 0.0, 16.0)
	e.ambient_light_sky_contribution = clampf(num_of(r.ambSky, 0.0), 0.0, 1.0)
	e.tonemap_mode = TONEMAPS.get(str(r.tonemap), Environment.TONE_MAPPER_LINEAR)
	e.tonemap_exposure = clampf(num_of(r.exposure, 1.0), 0.05, 8.0)
	e.tonemap_white = clampf(num_of(r.white, 1.0), 0.1, 16.0)
	e.background_energy_multiplier = clampf(num_of(r.skyEnergy, 1.0), 0.0, 16.0)

	var fog_color =  color_of(r.fogColor, Color(ENV_DEFAULTS.fogColor))
	var mode =  str(r.sky)
	if e.sky != null:
		var sm =  e.sky.sky_material as ShaderMaterial
		if mode == "image" and _panorama(e, str(r.skyImage), assets):
			pass
		elif mode == "color":
			var c =  color_of(r.skyColor, Color(ENV_DEFAULTS.skyColor))
			e.sky.sky_material = WorldBuilder.gradient_sky(c, c, c)
		elif mode == "gradient":
			e.sky.sky_material = WorldBuilder.gradient_sky(color_of(r.skyTop, Color(ENV_DEFAULTS.skyTop)), 
				color_of(r.skyMid, Color(ENV_DEFAULTS.skyMid)), color_of(r.skyBot, Color(ENV_DEFAULTS.skyBot)))
		elif sm != null:
			var dir =  deg_to_rad(num_of(r.cloudDir, 63.43))
			var wind =  Vector2(sin(dir), cos(dir)) * clampf(num_of(r.cloudSpeed, 2.236), 0.0, 400.0)
			sm.set_shader_parameter("cloud_coverage", clampf(num_of(r.clouds, 0.42), 0.0, 1.0))
			sm.set_shader_parameter("flat_wind", wind)
			sm.set_shader_parameter("star_gain", clampf(num_of(r.stars, 1.0), 0.0, 16.0))
			sm.set_shader_parameter("sun_disc", clampf(num_of(r.sunDisc, 40.0), 0.0, 400.0))
			sm.set_shader_parameter("sun_radius_deg", clampf(num_of(r.sunSize, 0.45), 0.05, 10.0))
			sm.set_shader_parameter("haze_color", fog_color)
			sm.set_shader_parameter("haze", clampf(num_of(r.haze, 0.35), 0.0, 1.0))

	e.fog_enabled = flag(r.fog, true)
	if e.fog_enabled:
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_light_color = fog_color
		e.fog_light_energy = 1.0
		e.fog_density = 1.0
		e.fog_depth_begin = clampf(num_of(r.fogBegin, 90.0), 0.0, 4000.0)
		e.fog_depth_end = maxf(e.fog_depth_begin + 1.0, clampf(num_of(r.fogEnd, 240.0), 1.0, 8000.0))
		e.fog_depth_curve = 1.0
		e.fog_sun_scatter = 0.0
		e.fog_sky_affect = 0.0
		var atmo =  e.sky != null and e.sky.sky_material is ShaderMaterial
		e.fog_aerial_perspective = clampf(num_of(r.fogSky, 0.85), 0.0, 1.0) if atmo else 0.0
	return sun_scale


static func _panorama(e: Environment, value: String, assets: Dictionary) -> bool:
	var url =  value
	if url.begins_with("asset:"):
		var a: Variant = assets.get(url.substr(6))
		url = str((a as Dictionary).get("url", "")) if a is Dictionary else ""
	if not url.begins_with("data:image/"):
		return false
	var tex =  MapTextures._data_url_texture(url)
	if tex == null:
		return false
	var m =  PanoramaSkyMaterial.new()
	m.panorama = tex
	e.sky.sky_material = m
	return true




static func _grass_of(obj: Dictionary) -> Dictionary:
	var g = obj.get("grass")
	if g is Dictionary:
		return {"h": num_of(g.get("height"), 1.0), "d": num_of(g.get("density"), 1.0)}
	if flag(g, false):
		return {"h": 1.0, "d": 1.0}
	return {}



static func _solid(obj: Dictionary) -> bool:
	return flag(obj.get("collide", true), true)



static func flag(v: Variant, def: bool) -> bool:
	if v is bool:
		return v
	if v is float or v is int:
		return float(v) != 0.0
	return def


static func _repeat(v: Variant) -> Vector2:
	if not (v is Array) or (v as Array).size() < 2:
		return Vector2.ONE
	var u =  num_of(v[0], 1.0)
	var w =  num_of(v[1], 1.0)
	return Vector2(u if u > 0.0 else 1.0, w if w > 0.0 else 1.0)


static func _differs(raw: Dictionary, key: String) -> bool:
	return raw.has(key) and str(raw[key]) != str(ENV_DEFAULTS[key])


static func missing_name(what: String) -> String:
	if what.begins_with("内置地形 "):
		return Lang.t("内置地形") + " " + what.substr(5)
	return Lang.t(what)


static func _count(into: Dictionary, what: String, n: int = 1) -> void :
	into[what] = int(into.get(what, 0)) + n


static func _build_waters(root: Node3D, list: Variant) -> void :
	if not (list is Array):
		return
	var holder: Node3D = null
	for d in list:
		if not (d is Dictionary):
			continue
		if holder == null:
			holder = Node3D.new()
			holder.name = "Waters"
			root.add_child(holder)
		holder.add_child(WaterBody.from_map(d), true)


static func vec3_of(v: Variant, def: Vector3) -> Vector3:
	if not (v is Array) or (v as Array).size() < 3:
		return def
	return Vector3(num_of(v[0], def.x), num_of(v[1], def.y), num_of(v[2], def.z))


static func num_of(v: Variant, def: float) -> float:
	if v is float or v is int:
		return float(v)
	return def


static func color_of(v: Variant, def: Color) -> Color:
	if v is String and Color.html_is_valid(v):
		return Color.html(v)
	return def
