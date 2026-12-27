class_name VehicleFX
extends Node3D

const GROUP =  "vehicle_fx"
const SHADER =  "res://resources/fx/shaders/tire_mark.gdshader"
const MARK_MAX =  3000
const MARK_MIN =  0.12
const STEP =  0.22
const BEND =  0.985
const BREAK =  2.5
const LIFT =  0.008
const PATCH =  0.17
const TAPER_MIN =  0.08
const SMOKE_EVERY =  0.05

var _mm: MultiMesh
var _mat: ShaderMaterial
var _next =  0
var _serial =  0
var _strips =  {}
var _smoke_t =  {}


static func of(n: Node) -> VehicleFX:
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as VehicleFX
	if fx == null:
		fx = VehicleFX.new()
		fx.name = "VehicleFX"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


func _ready() -> void :
	add_to_group(GROUP)
	var quad =  ArrayMesh.new()
	var arr =  []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 2, 1, 3])
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER) as Shader
	_mat.set_shader_parameter("span", float(MARK_MAX))
	quad.surface_set_material(0, _mat)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = quad
	_mm.instance_count = MARK_MAX
	_mm.visible_instance_count = 0
	var mmi =  MultiMeshInstance3D.new()
	mmi.name = "Skids"
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB( - Vector3.ONE * 4000.0, Vector3.ONE * 8000.0)
	add_child(mmi)


func clear() -> void :
	_next = 0
	_serial = 0
	_mm.visible_instance_count = 0
	_strips.clear()
	_mat.set_shader_parameter("head", 0.0)


func mark(key: int, at: Vector3, n: Vector3, travel: Vector3, heading: Vector3, width: float, s: float, soft: bool) -> void :
	if s < MARK_MIN:
		end(key)
		return
	var d =  travel - n * travel.dot(n)
	var h =  heading - n * heading.dot(n)
	if h.length_squared() < 1e-06:
		end(key)
		return
	h = h.normalized()
	var dir =  d.normalized() if d.length() > 0.3 else h
	var cos_a =  absf(h.dot(dir))
	var eff =  width * cos_a + PATCH * sqrt(maxf(1.0 - cos_a * cos_a, 0.0))
	var side =  n.cross(dir).normalized()
	var st: Dictionary = _strips.get(key, {})
	if not st.is_empty():
		if bool(st.soft) != soft:
			end(key)
			st = {}
		elif (st.side as Vector3).dot(side) < 0.0:
			side = - side
	var p =  at + n * LIFT
	var l =  p - side * eff * 0.5
	var r =  p + side * eff * 0.5
	var k =  clampf(s, 0.0, 1.0)
	if st.is_empty():
		st = {"al": l, "ar": r, "v": 0.0, "a": 0.0, "pos": p, "side": side, "soft": soft, "i": _alloc(), "sn": _serial}
		_strips[key] = st
		_write(st, l, r, 0.0, k)
		return
	var dist =  p.distance_to(st.pos)
	if dist > BREAK:
		end(key)
		mark(key, at, n, travel, heading, width, s, soft)
		return
	_write(st, l, r, dist, k)
	if dist >= STEP or (dist > 0.05 and (st.side as Vector3).dot(side) < BEND):
		st.al = l
		st.ar = r
		st.v = float(st.v) + dist
		st.a = k
		st.pos = p
		st.side = side
		st.i = _alloc()
		st.sn = _serial
		_write(st, l, r, 0.0, k)


func end(key: int) -> void :
	var st: Dictionary = _strips.get(key, {})
	if st.is_empty():
		return
	_strips.erase(key)
	var i =  int(st.i)
	var xf =  _mm.get_instance_transform(i)
	var len =  xf.basis.z.distance_to(xf.basis.x)
	if len > TAPER_MIN:
		var c =  _mm.get_instance_color(i)
		c.g = 0.0
		_mm.set_instance_color(i, c)


func _alloc() -> int:
	var i =  _next
	_next = (_next + 1) % MARK_MAX
	_serial += 1
	_mm.visible_instance_count = mini(_serial, MARK_MAX)
	_mat.set_shader_parameter("head", float(_serial))
	return i


func _write(st: Dictionary, l: Vector3, r: Vector3, dist: float, k: float) -> void :
	var i =  int(st.i)
	_mm.set_instance_transform(i, Transform3D(Basis(st.al, st.ar, l), r))
	_mm.set_instance_custom_data(i, Color(float(st.v), float(st.v) + dist, float(st.sn), 0.0))
	var a0 =  _dark(float(st.a), bool(st.soft))
	_mm.set_instance_color(i, Color(a0, _dark(k, bool(st.soft)), 1.0 if st.soft else 0.0, 1.0))


static func _dark(k: float, soft: bool) -> float:
	if k <= 0.0:
		return 0.0
	return lerpf(0.45, 0.8, k) if soft else lerpf(0.3, 0.95, k)


func smoke(key: int, at: Vector3, ground_v: Vector3, skid: float, slide_v: float) -> void :
	if slide_v <= 3.0 or skid <= 0.35:
		return
	var t =  float(_smoke_t.get(key, 0.0))
	var now =  Time.get_ticks_msec() / 1000.0
	if now - t > SMOKE_EVERY / clampf(skid, 0.3, 1.0):
		_smoke_t[key] = now
		_smoke(at, ground_v * 0.3, skid)


func _smoke(at: Vector3, v: Vector3, s: float) -> void :
	var ex =  ExplosionFX.of(self)
	if ex == null or ex.smoke == null:
		return
	var g =  randf_range(0.7, 0.85)
	var vel =  v + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 0.9), randf_range(-0.4, 0.4))
	FXParticles.emit(ex.smoke, Transform3D(Basis.IDENTITY, at), vel, Color(g, g, g, randf_range(0.18, 0.32) * s), 
		Color(randf_range(1.6, 2.8), 0.35, randf_range(1.2, 2.0), randf()), FXParticles.EMIT)


func sparks(at: Vector3, v: Vector3, count: int) -> void :
	var ex =  ExplosionFX.of(self)
	if ex == null or ex.sparks == null:
		return
	for i in count:
		var vel =  v * 0.6 + Vector3(randf_range(-1.5, 1.5), randf_range(0.5, 2.5), randf_range(-1.5, 1.5))
		FXParticles.emit(ex.sparks, Transform3D(Basis.IDENTITY, at), vel, Color(1, 1, 1, randf_range(0.6, 1.2)), 
			Color(randf_range(0.15, 0.5), randf_range(0.002, 0.004), randf(), 0.0), FXParticles.EMIT)
