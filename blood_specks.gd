













class_name BloodSpecks
extends RefCounted

const CHUNK =  256

const STRIDE =  20


const LIFT =  0.0009



const PRIORITY =  -6
const LIT_PRIORITY =  -3

const SHADER_ABSORB =  preload("res://resources/fx/shaders/blood_speck_absorb.gdshader")
const SHADER_LIT =  preload("res://resources/fx/shaders/blood_speck.gdshader")
const SPLATS =  preload("res://resources/fx/textures/blood_splats.png")

const EXT =  Vector2(3.0, 2.0)
const FILM_E_MAX =  1.8
const FILM_ROUND =  1.25

class Chunk:
	var parent_id =  0
	var mmi: MultiMeshInstance3D
	var mm: MultiMesh
	var buf =  PackedFloat32Array()
	var count =  0
	var pending =  false
	var films: Dictionary = {}


var fx: BloodFX
var cap =  12288
var count =  0
var view =  60.0

var _chunks: Array[Chunk] = []

var _open: Dictionary = {}
var _dirty: Dictionary = {}
var _mat: ShaderMaterial
var _quad: ArrayMesh


func _init(owner: BloodFX) -> void :
	fx = owner
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER_ABSORB
	_mat.render_priority = PRIORITY
	var lit =  ShaderMaterial.new()
	lit.shader = SHADER_LIT
	lit.render_priority = LIT_PRIORITY
	_mat.next_pass = lit
	_mat.set_shader_parameter("splat_tex", SPLATS)
	lit.set_shader_parameter("splat_tex", SPLATS)
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(-1, 1, 0), Vector3(1, 1, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 2, 3, 1])
	_quad = ArrayMesh.new()
	_quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)






func add(surf: BloodSurface, s: float, t: float, ang: float, ra: float, rb: float, mm: float, 
		tail: float, spines: float, hole: bool, film: bool = false, pattern: bool = false) -> bool:
	if s < 0.0 or t < 0.0 or s >= surf.size.x or t >= surf.size.y:
		return false
	if fx.blood_type == BloodFX.TYPE_UNITS and not film and not pattern:
		return false
	if surf.hole_at(s, t):
		return false
	var parent =  surf.render_parent
	if not is_instance_valid(parent):
		return false
	if film and rb > 0.0:
		var e =  ra / rb
		if e > FILM_E_MAX:
			var area =  ra * rb
			ra = sqrt(area * FILM_E_MAX)
			rb = sqrt(area / FILM_E_MAX)
		elif e < FILM_ROUND:
			ang = BloodRng.f() * TAU
		tail = 0.0
	var c =  _chunk_for(parent, surf._rp_id) if BloodFX.in_job else _chunk_for(parent)


	var f =  surf.render_frame
	var ca =  cos(ang)
	var sa =  sin(ang)
	var along =  f.basis.x * ca + f.basis.y * sa
	var across =  f.basis.y * ca - f.basis.x * sa
	var bx =  along * (ra * EXT.x)
	var by =  across * (rb * EXT.y)
	var bz =  f.basis.z
	var o =  f * Vector3(s, t, LIFT)
	var clips =  _clips(Vector2(s, t), Vector2(ca, sa) * (ra * EXT.x), Vector2( - sa, ca) * (rb * EXT.y), surf.size)
	var i =  c.count * STRIDE
	var b =  c.buf
	b[i] = bx.x
	b[i + 1] = by.x
	b[i + 2] = bz.x
	b[i + 3] = o.x
	b[i + 4] = bx.y
	b[i + 5] = by.y
	b[i + 6] = bz.y
	b[i + 7] = o.y
	b[i + 8] = bx.z
	b[i + 9] = by.z
	b[i + 10] = bz.z
	b[i + 11] = o.z
	b[i + 12] = tail
	b[i + 13] = spines
	b[i + 14] = surf.dry_rough
	b[i + 15] = 2.0 if pattern else (1.0 if hole else 0.0)
	b[i + 16] = mm
	b[i + 17] = fx.time
	b[i + 18] = clips.x
	b[i + 19] = clips.y
	c.count += 1
	count += 1
	_dirty[c] = true
	if film:
		_keep_film(c, surf, s, t, maxf(ra * EXT.x, rb * EXT.y))
	if c.count >= CHUNK:
		_open.erase(c.parent_id)
	return true


func _keep_film(c: Chunk, surf: BloodSurface, s: float, t: float, r: float) -> void :
	var id =  surf.get_instance_id()
	var e: Array = c.films.get(id, [])
	if e.is_empty():
		e = [weakref(surf), PackedFloat32Array()]
		c.films[id] = e
	var pts: PackedFloat32Array = e[1]
	pts.append(s)
	pts.append(t)
	pts.append(r)
	e[1] = pts


func _release_films(c: Chunk) -> void :
	for id in c.films:
		var e: Array = c.films[id]
		var w: WeakRef = e[0]
		var surf: BloodSurface = w.get_ref()
		if surf == null or not surf.stamp_mark_ok():
			continue
		surf.grid.release_stamps(e[1])
	c.films.clear()


func add_free(parent: Node3D, frame: Transform3D, ang: float, ra: float, rb: float, mm: float, 
		tail: float, spines: float, rough: float) -> bool:
	if not is_instance_valid(parent):
		return false
	var c =  _chunk_for(parent)
	var ca =  cos(ang)
	var sa =  sin(ang)
	var along =  frame.basis.x * ca + frame.basis.y * sa
	var across =  frame.basis.y * ca - frame.basis.x * sa
	var bx =  along * (ra * EXT.x)
	var by =  across * (rb * EXT.y)
	var bz =  frame.basis.z
	var o =  frame.origin + bz * LIFT
	var i =  c.count * STRIDE
	var b =  c.buf
	b[i] = bx.x
	b[i + 1] = by.x
	b[i + 2] = bz.x
	b[i + 3] = o.x
	b[i + 4] = bx.y
	b[i + 5] = by.y
	b[i + 6] = bz.y
	b[i + 7] = o.y
	b[i + 8] = bx.z
	b[i + 9] = by.z
	b[i + 10] = bz.z
	b[i + 11] = o.z
	b[i + 12] = tail
	b[i + 13] = spines
	b[i + 14] = rough
	b[i + 15] = 0.0
	b[i + 16] = mm
	b[i + 17] = fx.time
	b[i + 18] = -1.0
	b[i + 19] = -1.0
	c.count += 1
	count += 1
	_dirty[c] = true
	if c.count >= CHUNK:
		_open.erase(c.parent_id)
	return true








static func _clips(c: Vector2, ax: Vector2, ay: Vector2, size: Vector2) -> Vector2:
	var cuts: Array = []
	var normals: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
	var offsets: Array[float] = [0.0, size.x, 0.0, size.y]
	for e in 4:
		var n =  normals[e]
		var d0 =  n.dot(c) + offsets[e]
		var gx =  n.dot(ax)
		var gy =  n.dot(ay)
		var reach =  absf(gx) + absf(gy)
		if d0 < reach:
			cuts.append([d0 - reach, d0, gx, gy, reach])
	if cuts.is_empty():
		return Vector2(-1.0, -1.0)
	cuts.sort_custom( func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out =  Vector2(-1.0, -1.0)
	for k in mini(cuts.size(), 2):
		var cut: Array = cuts[k]
		var r: float = maxf(cut[4], 1e-09)
		var qa =  clampi(roundi(float(cut[1]) / r * 255.0), 0, 255)
		var qb =  clampi(roundi((float(cut[2]) / r * 0.5 + 0.5) * 255.0), 0, 255)
		var qc =  clampi(roundi((float(cut[3]) / r * 0.5 + 0.5) * 255.0), 0, 255)
		out[k] = float(qa * 65536 + qb * 256 + qc)
	return out





func cull(surf: BloodSurface) -> void :
	if not is_instance_valid(surf.render_parent):
		return
	var id =  surf.render_parent.get_instance_id()
	var inv =  surf.render_frame.affine_inverse()
	var n =  surf.render_frame.basis.z
	for c in _chunks:
		if c.parent_id != id:
			continue
		var b =  c.buf
		var changed =  false
		for k in c.count:
			var i =  k * STRIDE

			if b[i + 2] * n.x + b[i + 6] * n.y + b[i + 10] * n.z < 0.9:
				continue
			var p =  inv * Vector3(b[i + 3], b[i + 7], b[i + 11])
			if not surf.hole_at(p.x, p.y):
				continue
			for j in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
				b[i + j] = 0.0
			changed = true
		if changed:
			c.buf = b
			_dirty[c] = true



func flush() -> void :
	while count > cap and not _chunks.is_empty():
		_drop(_chunks[0])
	for each in _dirty:
		var c =  each as Chunk
		if not is_instance_valid(c.mmi):
			continue
		c.mm.buffer = c.buf
		c.mm.visible_instance_count = c.count
	_dirty.clear()


func set_view(dist: float) -> void :
	view = dist
	for c in _chunks:
		if is_instance_valid(c.mmi):
			c.mmi.visibility_range_end = view


func clear() -> void :
	for c in _chunks:
		if is_instance_valid(c.mmi):
			c.mmi.queue_free()
	_chunks.clear()
	_open.clear()
	_dirty.clear()
	count = 0


func drop_parents(ids: Dictionary) -> void :
	var kept: Array[Chunk] = []
	for c in _chunks:
		if not ids.has(c.parent_id):
			kept.append(c)
			continue
		count -= c.count
		_dirty.erase(c)
		if is_instance_valid(c.mmi):
			c.mmi.queue_free()
	_chunks = kept
	for id in ids:
		_open.erase(id)


func adopt(parent: Node3D, data: PackedFloat32Array, n: int) -> void :
	if n <= 0 or n > CHUNK or data.size() < n * STRIDE or not is_instance_valid(parent):
		return
	var c =  _make_chunk(parent)
	data.resize(CHUNK * STRIDE)
	c.buf = data
	c.count = n
	count += n
	_dirty[c] = true
	var born =  data[17]
	var at =  _chunks.size()
	for i in _chunks.size():
		if _chunks[i].count > 0 and _chunks[i].buf[17] > born:
			at = i
			break
	_chunks.insert(at, c)


func _chunk_for(parent: Node3D, known_id =  0) -> Chunk:
	var id =  known_id if known_id != 0 else parent.get_instance_id()
	var c: Chunk = _open.get(id)
	if c != null and (c.pending or is_instance_valid(c.mmi)):
		return c
	c = _make_chunk(parent, id)
	_chunks.append(c)
	_open[id] = c
	return c


func _make_chunk(parent: Node3D, known_id =  0) -> Chunk:
	var c =  Chunk.new()
	c.parent_id = known_id if known_id != 0 else parent.get_instance_id()
	c.buf.resize(CHUNK * STRIDE)
	if BloodFX.in_job:
		c.pending = true
		BloodFX.later(_attach.bind(c, parent))
		return c
	_build_chunk(c, parent)
	return c


func _build_chunk(c: Chunk, parent: Node3D) -> void :
	c.mm = MultiMesh.new()
	c.mm.transform_format = MultiMesh.TRANSFORM_3D
	c.mm.use_colors = true
	c.mm.use_custom_data = true
	c.mm.mesh = _quad
	c.mm.instance_count = CHUNK
	c.mm.visible_instance_count = 0
	c.mmi = MultiMeshInstance3D.new()
	c.mmi.name = "BloodSpecks"
	BloodFX.layer(c.mmi)
	c.mmi.multimesh = c.mm
	c.mmi.material_override = _mat
	c.mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.mmi.visibility_range_end = view
	parent.add_child(c.mmi)


func _attach(c: Chunk, parent: Node3D) -> void :
	c.pending = false
	if not _chunks.has(c) or not is_instance_valid(parent):
		return
	_build_chunk(c, parent)
	if c.count > 0:
		c.mm.buffer = c.buf
		c.mm.visible_instance_count = c.count


func _drop(c: Chunk) -> void :
	if not c.films.is_empty():
		_release_films(c)
	count -= c.count
	_chunks.erase(c)
	_dirty.erase(c)
	if _open.get(c.parent_id) == c:
		_open.erase(c.parent_id)
	if is_instance_valid(c.mmi):
		BloodFX.later(c.mmi.queue_free)
