class_name FXCpuParticles
extends MultiMeshInstance3D

enum Kind{SPARK, PUFF, DEBRIS, MOD}

const STRIDE =  20
const SPARK_PROCESS =  "spark_process.gdshader"
const DEBRIS_PROCESS =  "debris_process.gdshader"
const MOD_PROCESS =  "mod_fx_process.gdshader"

var pool: GPUParticles3D
var kind =  Kind.PUFF
var cap =  0

var _pos =  PackedVector3Array()
var _vel =  PackedVector3Array()
var _age =  PackedFloat32Array()
var _life =  PackedFloat32Array()
var _s0 =  PackedFloat32Array()
var _s1 =  PackedFloat32Array()
var _seed =  PackedFloat32Array()
var _col =  PackedColorArray()
var _x =  PackedVector3Array()
var _y =  PackedVector3Array()
var _z =  PackedVector3Array()
var _shape =  PackedVector3Array()
var _axis =  PackedVector3Array()
var _omega =  PackedFloat32Array()
var _alive =  PackedByteArray()
var _live =  PackedInt32Array()
var _next =  0
var _buf =  PackedFloat32Array()
var _keys =  PackedFloat64Array()
var _ray =  PhysicsRayQueryParameters3D.new()
var _solid =  {}
var _shown =  0


static func active() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func attach(p: GPUParticles3D) -> FXCpuParticles:
	var c =  FXCpuParticles.new()
	c.name = "Cpu"
	c.pool = p
	c.cap = p.amount
	var path =  (p.process_material as ShaderMaterial).shader.resource_path.get_file()
	c.kind = Kind.SPARK if path == SPARK_PROCESS else (Kind.DEBRIS if path == DEBRIS_PROCESS else (Kind.MOD if path == MOD_PROCESS else Kind.PUFF))
	c.top_level = true
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm =  MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = p.draw_pass_1
	mm.instance_count = c.cap
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB( - Vector3.ONE * FXParticles.VIS_EXTENT, Vector3.ONE * FXParticles.VIS_EXTENT * 2.0)
	c.multimesh = mm
	c.custom_aabb = mm.custom_aabb
	p.add_child(c)
	p.set_meta("cpu", c)
	return c


func _ready() -> void :
	global_transform = Transform3D.IDENTITY
	_pos.resize(cap)
	_vel.resize(cap)
	_age.resize(cap)
	_life.resize(cap)
	_s0.resize(cap)
	_s1.resize(cap)
	_seed.resize(cap)
	_col.resize(cap)
	_x.resize(cap)
	_y.resize(cap)
	_z.resize(cap)
	_shape.resize(cap)
	_axis.resize(cap)
	_omega.resize(cap)
	_alive.resize(cap)
	_buf.resize(cap * STRIDE)
	_ray.collide_with_areas = false
	set_process(false)


func _param(n: String, fallback: Variant) -> Variant:
	var v: Variant = (pool.process_material as ShaderMaterial).get_shader_parameter(n)
	return fallback if v == null else v


static func _hash3(n: float) -> Vector3:
	var a =  sin(n * 127.1) * 43758.5453
	var b =  sin(n * 311.7) * 43758.5453
	var c =  sin(n * 74.7) * 43758.5453
	return Vector3(a - floor(a), b - floor(b), c - floor(c))


func emit(xf: Transform3D, v: Vector3, color: Color, custom: Color, flags: int) -> void :
	if cap <= 0:
		return
	var i =  _next
	_next = (_next + 1) % cap
	if not (flags & GPUParticles3D.EMIT_FLAG_CUSTOM):
		custom = Color(0.3, 0.003, 0.0, 0.0) if kind == Kind.SPARK else (Color(1.0, 0.1, 0.3, 0.0) if kind == Kind.PUFF else Color(1.0, 0.0, 0.0, 0.0))
	if not (flags & GPUParticles3D.EMIT_FLAG_COLOR):
		color = Color(0.5, 0.5, 0.5, 1.0) if kind == Kind.DEBRIS else Color(1, 1, 1, 1)
	var basis =  xf.basis if flags & GPUParticles3D.EMIT_FLAG_ROTATION_SCALE else Basis.IDENTITY
	_pos[i] = xf.origin
	_vel[i] = v if flags & GPUParticles3D.EMIT_FLAG_VELOCITY else Vector3.ZERO
	_age[i] = 0.0
	_col[i] = color
	match kind:
		Kind.SPARK:
			_life[i] = minf(maxf(custom.r, 0.02), pool.lifetime)
			_s0[i] = custom.g
			_seed[i] = custom.b
		Kind.PUFF, Kind.MOD:
			_life[i] = minf(maxf(custom.r, 0.02), pool.lifetime)
			_s0[i] = custom.g
			_s1[i] = custom.b
			_seed[i] = custom.a
		Kind.DEBRIS:
			_life[i] = minf(maxf(custom.r, 0.05), pool.lifetime)
			_seed[i] = custom.b
			var h =  _hash3(custom.b * 91.3 + 0.17)
			_shape[i] = Vector3(basis.x.length(), basis.y.length(), basis.z.length())
			_x[i] = basis.x.normalized()
			_y[i] = basis.y.normalized()
			_z[i] = basis.z.normalized()
			_axis[i] = (h - Vector3(0.5, 0.5, 0.5) + Vector3(0.0001, 0.0001, 0.0001)).normalized()
			_omega[i] = float(_param("spin", 22.0)) * (0.4 + h.x)
	if _alive[i] == 0:
		_alive[i] = 1
		_live.append(i)
	set_process(true)


func _blocks(hit: Dictionary) -> bool:
	var body: Object = hit.get("collider")
	if body == null:
		return false
	var id =  body.get_instance_id()
	if not _solid.has(id):
		_solid[id] = body is Node and (body as Node).get_node_or_null("ParticleCollider") != null
	return _solid[id]


func _process(dt: float) -> void :
	if dt <= 0.0:
		return
	var space =  get_world_3d().direct_space_state
	var gravity: Vector3 = _param("gravity", Vector3(0.0, -9.8, 0.0))
	var buoyancy: Vector3 = _param("buoyancy", Vector3(0.0, 0.3, 0.0))
	var drag: float = _param("drag", 1.4 if kind == Kind.SPARK else (3.2 if kind == Kind.PUFF else 0.35))
	var bounce: float = _param("bounce", 0.38 if kind == Kind.SPARK else 0.3)
	var friction: float = clampf(_param("friction", 0.3 if kind == Kind.SPARK else 0.45), 0.0, 1.0)
	var wander: float = _param("wander", 0.25)
	var damp =  exp( - drag * dt)
	var slide_k =  2.0 / clampf(bounce + 1.0, 1.0, 2.0)
	var n =  _live.size()
	var j =  n - 1
	while j >= 0:
		var i =  _live[j]
		var age =  _age[i] + dt
		_age[i] = age
		if age >= _life[i]:
			_alive[i] = 0
			_live[j] = _live[_live.size() - 1]
			_live.resize(_live.size() - 1)
			j -= 1
			continue
		var v =  _vel[i]
		var p =  _pos[i]
		if kind == Kind.PUFF:
			v += buoyancy * dt
			v *= damp
			var ph =  _seed[i] * 43.0
			v += Vector3(sin(age * 1.7 + ph), 0.4 * sin(age * 1.3 + ph * 1.9), cos(age * 1.9 + ph * 0.7)) * wander * dt
			p += v * dt
		elif kind == Kind.MOD:
			v += gravity * dt
			v *= damp
			p += v * dt
		else:
			v += gravity * dt
			v *= damp
			var to =  p + v * dt
			_ray.from = p
			_ray.to = to
			var hit =  space.intersect_ray(_ray) if p != to else {}
			if not hit.is_empty() and _blocks(hit):
				var nrm: Vector3 = hit.normal
				var response =  nrm.dot(v)
				var bounce_on =  1.0 if absf(response) >= slide_k else 0.0
				v -= nrm * response
				v = v.lerp(Vector3.ZERO, friction)
				v -= nrm * response * bounce * bounce_on
				p = (hit.position as Vector3) + nrm * 0.002
				if kind == Kind.DEBRIS:
					_omega[i] *= 0.55
			else:
				p = to
			if kind == Kind.DEBRIS:
				var r =  Basis(_axis[i], _omega[i] * dt) * Basis(_x[i], _y[i], _z[i])
				var x =  r.x.normalized()
				var z =  x.cross(r.y).normalized()
				_x[i] = x
				_z[i] = z
				_y[i] = z.cross(x)
		_vel[i] = v
		_pos[i] = p
		j -= 1
	_write()
	if _live.is_empty():
		set_process(false)


func _write() -> void :
	var n =  _live.size()
	var order =  _live
	if n > 1 and pool.draw_order == GPUParticles3D.DRAW_ORDER_VIEW_DEPTH:
		var cam =  get_viewport().get_camera_3d()
		if cam != null:
			var eye =  cam.global_position
			_keys.resize(n)
			for k in n:
				var i =  _live[k]
				_keys[k] = floorf(minf(eye.distance_to(_pos[i]), 4000.0) * 100.0) * 8192.0 + i
			_keys.sort()
			order = PackedInt32Array()
			order.resize(n)
			for k in n:
				order[k] = int(fmod(_keys[n - 1 - k], 8192.0))
	var shutter: float = _param("shutter", 0.022)
	var max_streak: float = _param("max_streak", 0.4)
	var streak_k: float = _param("streak", 0.0) if kind == Kind.MOD else 0.0
	var o =  0
	for k in n:
		var i =  order[k]
		var life =  _life[i]
		var age =  _age[i]
		var t =  age / life
		var bx: Vector3
		var by: Vector3
		var bz: Vector3
		match kind:
			Kind.SPARK:
				var w =  _s0[i] * (1.0 - 0.5 * t)
				var streak =  _vel[i] * shutter
				var len =  streak.length()
				if len > max_streak:
					streak *= max_streak / len
				bx = Vector3(w, 0.0, 0.0)
				by = streak
				bz = Vector3(0.0, 0.0, w)
			Kind.PUFF:
				var size =  lerpf(_s0[i], _s1[i], 1.0 - pow(1.0 - t, 2.6))
				bx = Vector3(size, 0.0, 0.0)
				by = Vector3(0.0, size, 0.0)
				bz = Vector3(0.0, 0.0, size)
			Kind.MOD:
				var size =  lerpf(_s0[i], _s1[i], t)
				bx = Vector3(size, 0.0, 0.0)
				by = Vector3(0.0, size, 0.0)
				if streak_k > 0.0:
					by = _vel[i] * streak_k
					var sl =  by.length()
					if sl > max_streak:
						by *= max_streak / sl
				bz = Vector3(0.0, 0.0, size)
			_:
				var shrink =  1.0 - smoothstep(0.8, 1.0, t)
				var s =  _shape[i] * shrink
				bx = _x[i] * s.x
				by = _y[i] * s.y
				bz = _z[i] * s.z
		var p =  _pos[i]
		var c =  _col[i]
		_buf[o] = bx.x
		_buf[o + 1] = by.x
		_buf[o + 2] = bz.x
		_buf[o + 3] = p.x
		_buf[o + 4] = bx.y
		_buf[o + 5] = by.y
		_buf[o + 6] = bz.y
		_buf[o + 7] = p.y
		_buf[o + 8] = bx.z
		_buf[o + 9] = by.z
		_buf[o + 10] = bz.z
		_buf[o + 11] = p.z
		_buf[o + 12] = c.r
		_buf[o + 13] = c.g
		_buf[o + 14] = c.b
		_buf[o + 15] = c.a
		_buf[o + 16] = t
		_buf[o + 17] = _seed[i]
		_buf[o + 18] = life
		_buf[o + 19] = age
		o += STRIDE
	if n > 0:
		RenderingServer.multimesh_set_buffer(multimesh.get_rid(), _buf)
	if _shown != n:
		_shown = n
		multimesh.visible_instance_count = n
