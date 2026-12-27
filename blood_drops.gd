











class_name BloodDrops
extends RefCounted

const MAX_LIFE =  8.0

const GRACE =  0.06
const STRIDE =  16
enum {BIG, SMALL}
const BLOB_R: Array[float] = [0.01, 0.0065]
const BLOB_SHADER =  preload("res://resources/fx/shaders/blood_drop.gdshader")
const STREAK_SHADER =  preload("res://resources/fx/shaders/blood_drop_streak.gdshader")

var fx: BloodFX
var count =  0
var capacity =  0

var _pos =  PackedVector3Array()
var _vel =  PackedVector3Array()
var _ml =  PackedFloat32Array()
var _life =  PackedFloat32Array()
var _ignore =  PackedInt64Array()
var _n =  PackedInt32Array()
var _flown =  PackedFloat32Array()



var _k =  PackedFloat64Array()
var _r =  PackedFloat64Array()
var _mm: MultiMesh
var _buf =  PackedFloat32Array()

var _victim =  0
var _core: Object
var _f1 =  PackedFloat32Array([0.0])
var _lag =  PackedFloat32Array()
var _pending =  0.0
var _core_pending =  false
var _mat: ShaderMaterial
var blob =  true
var one_r =  0.0


func _init(owner: BloodFX, max_drops: int) -> void :
	fx = owner
	var quad =  QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = quad
	var mmi =  MultiMeshInstance3D.new()
	mmi.name = "BloodDrops"
	BloodFX.layer(mmi)
	mmi.multimesh = _mm
	mmi.top_level = true
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB( - Vector3.ONE * FXParticles.VIS_EXTENT, Vector3.ONE * FXParticles.VIS_EXTENT * 2.0)
	var mat =  ShaderMaterial.new()
	mat.shader = BLOB_SHADER
	mmi.material_override = mat
	_mat = mat
	fx.add_child(mmi)
	_core = Native.make(&"BloodDropsCore") if Native.drops else null
	if _core != null:
		_core.setup(fx, _mm, fx._query)
		_core_pending = _core.has_method(&"set_pending")
	set_capacity(max_drops)




func set_capacity(max_drops: int) -> void :
	if max_drops == capacity:
		return
	if _core != null:
		_core.set_capacity(max_drops)
		capacity = max_drops
		count = _core.get_count()
		return
	capacity = max_drops
	count = mini(count, capacity)
	_victim = 0
	for a in [_pos, _vel, _ml, _life, _ignore, _n, _flown, _k, _r, _lag]:
		a.resize(capacity)
	_buf.resize(capacity * STRIDE)
	_mm.instance_count = capacity
	_mm.visible_instance_count = 0





func emit(pos: Vector3, vel: Vector3, ml: float, from: Object = null, n: int = 1, look: int = BIG) -> void :
	if not Waters.bodies.is_empty() and WaterBlood.take(pos, ml * float(n), vel):
		return
	if _core != null:
		_f1[0] = ml
		var m =  _f1[0]
		var r: float = one_r if one_r > 0.0 else (BLOB_R[look] if blob else BloodProps.drop_radius(m))
		_core.emit(pos, vel, ml, from.get_instance_id() if from != null else 0, n, r, BloodProps.drag_k(m))
		count = _core.get_count()
		return
	var i =  count
	if i >= capacity:

		i = _victim
		_victim = (_victim + 1) % capacity
	else:
		count += 1
	_pos[i] = pos
	_vel[i] = vel
	_ml[i] = ml
	_life[i] = 0.0
	_ignore[i] = from.get_instance_id() if from != null else 0
	_n[i] = n
	_flown[i] = 0.0
	_r[i] = one_r if one_r > 0.0 else (BLOB_R[look] if blob else BloodProps.drop_radius(_ml[i]))
	_k[i] = BloodProps.drag_k(_ml[i])
	_lag[i] = _pending


func emit_id(pos: Vector3, vel: Vector3, ml: float, from_id: int, n: int = 1, look: int = BIG) -> void :
	_f1[0] = ml
	var m =  _f1[0]
	var r: float = one_r if one_r > 0.0 else (BLOB_R[look] if blob else BloodProps.drop_radius(m))
	_core.emit(pos, vel, ml, from_id, n, r, BloodProps.drag_k(m))
	count = _core.get_count()


func set_blob(on: bool, one_size =  false) -> void :
	blob = on
	_mat.shader = BLOB_SHADER if on else STREAK_SHADER
	_mat.set_shader_parameter(&"vary", 0.0 if one_size else 1.0)


func set_pending(t: float) -> void :
	if _core != null:
		if _core_pending:
			_core.set_pending(t)
		return
	_pending = t


func step(dt: float) -> void :
	if _core != null:
		_core.step(dt, BloodProps.G)
		count = _core.get_count()
		return
	var i =  0
	while i < count:
		var d =  dt - _lag[i]
		_lag[i] = 0.0
		if d <= 0.0:
			i += 1
			continue
		var v =  _vel[i]



		v = v / (1.0 + _k[i] * v.length() * d) + Vector3(0.0, - BloodProps.G, 0.0) * d
		var p0 =  _pos[i]
		var p1 =  p0 + v * d
		_life[i] += d
		var skip: Object = null
		if _life[i] < GRACE and _ignore[i] != 0:
			skip = instance_from_id(_ignore[i])
		var hit =  fx.ray(p0, p1, skip)
		if not hit.is_empty():
			fx.land(hit, v, _ml[i], _n[i], _flown[i] + p0.distance_to(hit.position))
			_remove(i)
			continue
		if _life[i] > MAX_LIFE or p1.y < -50.0:
			_remove(i)
			continue
		_flown[i] += v.length() * d
		_pos[i] = p1
		_vel[i] = v
		i += 1


func draw() -> void :
	_mat.set_shader_parameter(&"step_time", fx.time)
	if _core != null:
		_core.draw()
		return
	for i in count:
		var p =  _pos[i]
		var v =  _vel[i]
		var o =  i * STRIDE


		_buf[o] = float(_n[i])
		_buf[o + 1] = 0.0
		_buf[o + 2] = 0.0
		_buf[o + 3] = p.x
		_buf[o + 4] = _k[i]
		_buf[o + 5] = 1.0
		_buf[o + 6] = 0.0
		_buf[o + 7] = p.y
		_buf[o + 8] = 0.0
		_buf[o + 9] = 0.0
		_buf[o + 10] = 1.0
		_buf[o + 11] = p.z
		_buf[o + 12] = v.x
		_buf[o + 13] = v.y
		_buf[o + 14] = v.z
		_buf[o + 15] = _r[i]
	if count > 0:
		_mm.buffer = _buf
	_mm.visible_instance_count = count


func clear() -> void :
	count = 0
	if _core != null:
		_core.clear()
		return
	_mm.visible_instance_count = 0


func pos_at(i: int) -> Vector3:
	return _core.pos_at(i) if _core != null else _pos[i]


func ml_at(i: int) -> float:
	return _core.ml_at(i) if _core != null else float(_ml[i])


func _remove(i: int) -> void :
	count -= 1
	if i != count:
		_pos[i] = _pos[count]
		_vel[i] = _vel[count]
		_ml[i] = _ml[count]
		_life[i] = _life[count]
		_ignore[i] = _ignore[count]
		_n[i] = _n[count]
		_flown[i] = _flown[count]
		_k[i] = _k[count]
		_r[i] = _r[count]
		_lag[i] = _lag[count]
