class_name TreeField
extends Node3D

const GROUP =  &"tree_fields"
const DETAIL_NAMES =  ["低", "中", "高"]
const RANGE_NAMES =  ["近", "中", "远", "极远"]
const RANGE_K =  [0.6, 0.8, 1.0, 1.4]
const NEAR =  [0.0, 18.0, 30.0]
const MID =  [45.0, 65.0, 90.0]
const NEAR_MARGIN =  4.0
const MID_MARGIN =  10.0
const LIGHT_K =  0.7

var count =  0
var far_shadows =  true
var build_ms =  0.0
var _lods: Array[MeshInstance3D] = []
var _lod_level =  PackedInt32Array()
var _lod_id =  PackedStringArray()
var _impostors: Array[MultiMeshInstance3D] = []
var _bodies =  0


static func create(parent: Node3D, list: Array, style: Dictionary) -> TreeField:
	if list.is_empty():
		return null
	var f =  TreeField.new()
	f.name = "Trees"
	f.add_to_group(GROUP)
	parent.add_child(f)
	f._setup(list, style)
	return f


static func apply_settings(scene: Node) -> void :
	if scene == null or not scene.is_inside_tree():
		return
	for n in scene.get_tree().get_nodes_in_group(GROUP):
		(n as TreeField)._apply_settings()


static func ranges() -> Dictionary:
	var light =  OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var detail =  clampi(GameSettings.tree_detail, 0, NEAR.size() - 1)
	var k: float = RANGE_K[clampi(GameSettings.tree_range, 0, RANGE_K.size() - 1)] * (LIGHT_K if light else 1.0)
	return {"detail": detail, "near": float(NEAR[detail]) * k, "mid": float(MID[detail]) * k, "k": k}


func _setup(list: Array, style: Dictionary) -> void :
	var t0 =  Time.get_ticks_usec()
	var wind =  GrassField.WIND
	if style.get("wind") is Array and (style.wind as Array).size() >= 2:
		var w =  Vector2(MapBuilder.num_of(style.wind[0], wind.x), MapBuilder.num_of(style.wind[1], wind.y))
		if w.length() > 0.01:
			wind = w.normalized()
	TreeKit.set_wind(wind, GameSettings.tree_wind)
	var visuals =  DisplayServer.get_name() != "headless"
	var phys =  PhysMat.physics("wood")
	var by_kind =  {}
	for t in list:
		var id =  str(t.id)
		var d: Dictionary = t.d
		var src: Transform3D = t.xf
		var yaw =  atan2(src.basis.z.x, src.basis.z.z)
		var s =  clampf(MapBuilder.num_of(d.get("s"), 1.0), 0.2, 5.0)
		var origin =  src.origin
		var v =  TreeKit.variant_of(id, origin, d)
		var basis =  Basis(Vector3.UP, yaw)
		var xf =  Transform3D(basis.scaled(Vector3.ONE * s), origin)
		count += 1
		var caps =  TreeKit.capsules(id, v) if MapBuilder.flag(d.get("solid"), true) else []
		if not caps.is_empty():
			add_child(_body(id, v, Transform3D(basis, origin), s, caps, phys))
			_bodies += 1
		if not visuals:
			continue
		for lod in 2:
			var m =  TreeKit.mesh(id, v, lod)
			if m == null:
				continue
			var mi =  MeshInstance3D.new()
			mi.mesh = m
			mi.transform = xf
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(mi)
			_lods.append(mi)
			_lod_level.append(lod)
			_lod_id.append(id)
		if not by_kind.has(id):
			by_kind[id] = []
		(by_kind[id] as Array).append([origin, s, yaw, v])
	if visuals:
		for id in by_kind:
			_add_impostors(str(id), by_kind[id])
	_apply_settings()
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0


func _body(id: String, v: int, xf: Transform3D, s: float, caps: Array, phys: PhysicsMaterial) -> StaticBody3D:
	var body =  StaticBody3D.new()
	body.name = "Tree%d" % count
	body.transform = xf
	body.physics_material_override = phys
	PhysMat.tag(body, "wood")
	body.set_meta("surface", TreeKit.SURFACE)
	body.set_meta("tree", id)
	for c in caps:
		var a =  Vector3(float(c[0]), float(c[1]), float(c[2])) * s
		var b =  Vector3(float(c[3]), float(c[4]), float(c[5])) * s
		var r =  float(c[6]) * s
		var span =  a.distance_to(b)
		if span < 0.01:
			continue
		var cap =  CapsuleShape3D.new()
		cap.radius = r
		cap.height = span + 2.0 * r
		var cs =  CollisionShape3D.new()
		cs.shape = cap
		var dir =  (b - a) / span
		var ref =  Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD
		var xa =  ref.cross(dir).normalized()
		var za =  xa.cross(dir).normalized()
		cs.transform = Transform3D(Basis(xa, dir, za), (a + b) * 0.5)
		body.add_child(cs)
	return body


func _add_impostors(id: String, rows: Array) -> void :
	var imp =  TreeKit.impostor(id)
	if imp.is_empty():
		return
	var mm =  MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = imp.mesh
	mm.instance_count = rows.size()
	for i in rows.size():
		var r: Array = rows[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, r[0]))
		mm.set_instance_custom_data(i, Color(float(r[3]), float(r[1]), float(r[2]), 0.0))
	var mmi =  MultiMeshInstance3D.new()
	mmi.name = "Far_" + id
	mmi.set_meta("kind", id)
	mmi.multimesh = mm
	add_child(mmi)
	_impostors.append(mmi)


func _apply_settings() -> void :
	var q =  ranges()
	var detail =  int(q.detail)
	var on =  GameSettings.tree_shadows
	for i in _lods.size():
		var mi =  _lods[i]
		var id =  _lod_id[i]
		var lk =  TreeKit.lod_scale(id)
		var near =  float(q.near) * lk
		var mid =  float(q.mid) * lk
		mi.cast_shadow = _shadow(on and TreeKit.shadows(id) and (far_shadows or _lod_level[i] == 0))
		if _lod_level[i] == 0:
			mi.visible = detail > 0
			mi.visibility_range_begin = 0.0
			mi.visibility_range_begin_margin = 0.0
			mi.visibility_range_end = near
			mi.visibility_range_end_margin = NEAR_MARGIN * lk
		else:
			mi.visible = true
			mi.visibility_range_begin = near if detail > 0 else 0.0
			mi.visibility_range_begin_margin = NEAR_MARGIN * lk if detail > 0 else 0.0
			mi.visibility_range_end = mid
			mi.visibility_range_end_margin = MID_MARGIN * lk
	for mmi in _impostors:
		var id =  str(mmi.get_meta("kind"))
		var lk =  TreeKit.lod_scale(id)
		mmi.cast_shadow = _shadow(on and TreeKit.shadows(id) and far_shadows)
		var mat =  (mmi.multimesh.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
		mat.set_shader_parameter("fade_begin", float(q.mid) * lk)
		mat.set_shader_parameter("fade_margin", MID_MARGIN * lk)
		mat.set_shader_parameter("fade_end", TreeKit.cull(id) * float(q.k))
	TreeKit.set_wind(Vector2.ZERO, GameSettings.tree_wind)


static func _shadow(on: bool) -> GeometryInstance3D.ShadowCastingSetting:
	return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func bodies() -> int:
	return _bodies


func lod_nodes() -> Array[MeshInstance3D]:
	return _lods
