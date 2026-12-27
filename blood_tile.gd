







class_name BloodTile
extends RefCounted

const APRON =  2









const EDGE_BLEED =  0.003

const NEVER =  -1000000.0




const MASK_MM =  0.025
static var mask_mm =  MASK_MM
static var h_floor =  0.0

static var half =  false

const FILM_ABSORB =  preload("res://resources/fx/shaders/blood_film_absorb.gdshader")
const FILM_LIT =  preload("res://resources/fx/shaders/blood_film.gdshader")


var ti: int
var tj: int
var ci0: int
var cj0: int

var w: int
var h: int
var stride: int
var height: PackedFloat32Array
var mask: PackedFloat32Array
var wet: PackedFloat32Array

var pid: PackedInt32Array


var uploaded_at =  -1000000000.0
var touched =  0.0





var near_count =  0



var dirty_hm =  false
var dirty_w =  false

var surface_key =  ""

var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _lit: ShaderMaterial
var _tex_h: ImageTexture
var _tex_m: ImageTexture
var _tex_w: ImageTexture
var _half =  false
var grid: Object
var reveal_until =  -1000000000.0
var _reveal_native =  false
var _reveal_sent =  -1000000000.0
var pud: Dictionary = {}
const PUD_MAX =  32
const PUD_KEEP =  0.02
const PUD_ROWS =  7
var pud_mm =  0.0
var _pud_shown: Dictionary = {}
var _tex_g: ImageTexture = null
static var pud_fast =  OS.get_environment("RDB2_PUDFAST") != "0"
var _fb: RefCounted = null
var _fb_pending =  false
var _fb_layer =  -1
var _fb_inst =  -1
var _fb_xf =  Transform3D.IDENTITY
var _fb_fade =  1.0
var _fb_row =  PackedByteArray()
var _gate_bytes =  PackedByteArray()
var _pud_sent: Array = [null, null, null]


func _init(tile_i: int, tile_j: int, cells_w: int, cells_h: int, native: Object = null) -> void :
	ti = tile_i
	tj = tile_j
	ci0 = ti << BloodProps.tile_shift
	cj0 = tj << BloodProps.tile_shift
	w = cells_w
	h = cells_h
	stride = w + 2 * APRON
	grid = native
	if grid != null:
		_reveal_native = grid.has_method(&"tile_reveal")
		return
	var n =  stride * (h + 2 * APRON)
	height.resize(n)
	mask.resize(n)
	wet.resize(n)
	wet.fill(NEVER)




func idx(x: int, y: int) -> int:
	return (y + APRON) * stride + x + APRON




func put(i: int, mm: float) -> void :
	height[i] = mm
	mask[i] = minf(mm / mask_mm, 1.0)
	dirty_hm = true


func pid_at(x: int, y: int) -> int:
	if pid.is_empty():
		return 0
	return pid[y * w + x]


func set_pid(x: int, y: int, id: int) -> void :
	if pid.is_empty():
		pid.resize(w * h)
	pid[y * w + x] = id






func build(parent: Node3D, face: Transform3D, lift: float, key: String, dry_rough: float, 
		view: float, grid: Vector2i, face_size: Vector2) -> void :
	if BloodFX.in_job and not BloodFilmBatch.on:
		BloodFX.later(build.bind(parent, face, lift, key, dry_rough, view, grid, face_size))
		return
	var cell =  BloodProps.cell
	_half = half
	if BloodFilmBatch.on:
		_build_batch(parent, face, lift, dry_rough, grid, face_size, cell)
		return
	var imgs =  _fill_images()
	_tex_h = ImageTexture.create_from_image(imgs[0])
	_tex_m = ImageTexture.create_from_image(imgs[1])
	_tex_w = ImageTexture.create_from_image(imgs[2])
	dirty_hm = false
	dirty_w = false

	_reveal_sent = _reveal()
	_mat = ShaderMaterial.new()
	_mat.shader = FILM_ABSORB
	var lit =  ShaderMaterial.new()
	lit.shader = FILM_LIT
	_mat.next_pass = lit
	_lit = lit
	if self.grid != null and self.grid.has_method(&"set_mats"):
		self.grid.set_mats(Vector2i(ti, tj), _mat.get_rid(), lit.get_rid())
	for m in [_mat, lit]:
		var sm =  m as ShaderMaterial
		sm.set_shader_parameter("height_tex", _tex_h)
		sm.set_shader_parameter("mask_tex", _tex_m)
		sm.set_shader_parameter("wet_tex", _tex_w)
		sm.set_shader_parameter("tex_size", Vector2(stride, h + 2 * APRON))
		sm.set_shader_parameter("cells", Vector2(w, h))
		sm.set_shader_parameter("cell_m", cell)
		sm.set_shader_parameter("tile_origin", Vector2(ci0, cj0) * cell)
		sm.set_shader_parameter("edge_noise", BloodFX.edge_noise())
		sm.set_shader_parameter("h_floor", h_floor)
		sm.set_shader_parameter("reveal_until", _reveal_sent)
	lit.set_shader_parameter("dry_roughness", dry_rough)




	_mat.render_priority = -5
	lit.render_priority = -4

	_mi = MeshInstance3D.new()
	_mi.name = "BloodTile_%s_%d_%d" % [key.replace(":", "_"), ti, tj]
	BloodFX.layer(_mi)
	_mi.mesh = BloodFX.unit_quad()
	_mi.material_override = _mat
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mi.visibility_range_end = view
	parent.add_child(_mi)


	var x0 =  - EDGE_BLEED if ci0 == 0 else ci0 * cell
	var y0 =  - EDGE_BLEED if cj0 == 0 else cj0 * cell
	var x1 =  face_size.x + EDGE_BLEED if ci0 + w >= grid.x else (ci0 + w) * cell
	var y1 =  face_size.y + EDGE_BLEED if cj0 + h >= grid.y else (cj0 + h) * cell

	for m in [_mat, lit]:
		var sm =  m as ShaderMaterial
		sm.set_shader_parameter("uv_scale", Vector2((x1 - x0) / (w * cell), (y1 - y0) / (h * cell)))
		sm.set_shader_parameter("uv_bias", Vector2((x0 / cell - ci0) / w, (y0 / cell - cj0) / h))
	var corner =  face * Vector3(x0, y0, lift)
	_mi.transform = Transform3D(Basis(face.basis.x * (x1 - x0), face.basis.y * (y1 - y0), face.basis.z), corner)


func _build_batch(parent: Node3D, face: Transform3D, lift: float, dry_rough: float, grid_n: Vector2i, 
		face_size: Vector2, cell: float) -> void :
	dirty_hm = false
	dirty_w = false
	_reveal_sent = _reveal()
	var x0 =  - EDGE_BLEED if ci0 == 0 else ci0 * cell
	var y0 =  - EDGE_BLEED if cj0 == 0 else cj0 * cell
	var x1 =  face_size.x + EDGE_BLEED if ci0 + w >= grid_n.x else (ci0 + w) * cell
	var y1 =  face_size.y + EDGE_BLEED if cj0 + h >= grid_n.y else (cj0 + h) * cell
	var uvs =  Vector2((x1 - x0) / (w * cell), (y1 - y0) / (h * cell))
	var uvb =  Vector2((x0 / cell - ci0) / w, (y0 / cell - cj0) / h)
	var origin =  Vector2(ci0, cj0) * cell
	_fb_row = PackedFloat32Array([stride, h + 2 * APRON, w, h, origin.x, origin.y, uvs.x, uvs.y, uvb.x, uvb.y, 
		dry_rough, 0.0, 0.0, 2.3, h_floor, cell]).to_byte_array()
	_fb_row.resize(BloodFilmBatch.PARAM_W * 16)
	var corner =  face * Vector3(x0, y0, lift)
	BloodFilmBatch.add(self, parent, Transform3D(Basis(face.basis.x * (x1 - x0), face.basis.y * (y1 - y0), face.basis.z), corner))




func _bytes(which: int) -> PackedByteArray:
	if grid != null:
		return grid.tile_bytes(Vector2i(ti, tj), which)
	return (height if which == 0 else (mask if which == 1 else wet)).to_byte_array()


func _reveal() -> float:
	if grid == null:
		return reveal_until
	if _reveal_native:
		return grid.tile_reveal(Vector2i(ti, tj))
	return -1000000000.0


func hash_bytes() -> Array:
	if grid != null:
		return [_bytes(0), _bytes(1), _bytes(2), grid.pid_bytes(Vector2i(ti, tj))]
	return [height.to_byte_array(), mask.to_byte_array(), wet.to_byte_array(), pid.to_byte_array()]


func upload(now: float) -> bool:
	if grid != null:
		var f: int = grid.dirty_flags(Vector2i(ti, tj))
		dirty_hm = (f & 1) != 0
		dirty_w = (f & 2) != 0
	if not dirty_hm and not dirty_w:
		return false
	uploaded_at = now
	if _fb != null or _fb_pending:
		BloodFilmBatch.upload(self, dirty_hm, dirty_w)
		if dirty_w:
			var rb =  _reveal()
			if rb != _reveal_sent:
				_reveal_sent = rb
				BloodFilmBatch.custom(self)
		dirty_hm = false
		dirty_w = false
		if grid != null:
			grid.clear_dirty(Vector2i(ti, tj))
		return true
	if _mi == null or not is_instance_valid(_mi):
		return true
	var rows =  h + 2 * APRON
	if dirty_hm:
		var img_h =  Image.create_from_data(stride, rows, false, Image.FORMAT_RF, _bytes(0))
		var img_m =  Image.create_from_data(stride, rows, false, Image.FORMAT_RF, _bytes(1))
		if _half:
			img_h.convert(Image.FORMAT_RH)
			img_m.convert(Image.FORMAT_RH)
		_tex_h.update(img_h)
		_tex_m.update(img_m)
	if dirty_w:
		_tex_w.update(Image.create_from_data(stride, rows, false, Image.FORMAT_RF, _bytes(2)))
		var rv =  _reveal()
		if rv != _reveal_sent:
			_reveal_sent = rv
			_mat.set_shader_parameter(&"reveal_until", rv)
			_lit.set_shader_parameter(&"reveal_until", rv)
	dirty_hm = false
	dirty_w = false
	if grid != null:
		grid.clear_dirty(Vector2i(ti, tj))
	return true









func _fill_images() -> Array[Image]:
	var rows =  h + 2 * APRON
	var img_h =  Image.create_from_data(stride, rows, false, Image.FORMAT_RF, _bytes(0))
	var img_m =  Image.create_from_data(stride, rows, false, Image.FORMAT_RF, _bytes(1))
	var img_w =  Image.create_from_data(stride, rows, false, Image.FORMAT_RF, _bytes(2))
	if _half:
		img_h.convert(Image.FORMAT_RH)
		img_m.convert(Image.FORMAT_RH)
	return [img_h, img_m, img_w]


func put_pud(key: int, rows: Array[Vector4], mm: float) -> void :
	pud[key] = rows
	pud_mm = mm


func take_pud(key: int) -> bool:
	return pud.erase(key)


func has_pud() -> bool:
	if not pud.is_empty():
		return true
	return grid != null and BloodPuddle.v3_core_ok() and grid.pud_has(Vector2i(ti, tj))


func push_pud() -> void :
	if _fb != null or _fb_pending:
		_push_pud_batch()
		return
	if _mat == null:
		return
	if grid != null and BloodPuddle.v3_core_ok():
		if pud_fast and grid.has_method(&"pud_push"):
			grid.pud_push(Vector2i(ti, tj))
			return
		var pk: Array = grid.pud_pack(Vector2i(ti, tj))
		if pk.is_empty():
			return
		for m in [_mat, _lit]:
			var sm =  m as ShaderMaterial
			sm.set_shader_parameter(&"pud_n", pk[0])
			sm.set_shader_parameter(&"pud_h", pk[1])
			sm.set_shader_parameter(&"pud", pk[2])
		return
	var keys =  pud.keys()
	if keys.size() > PUD_MAX:
		var score =  {}
		for k in keys:
			score[k] = (pud[k][1] as Vector4).z + (PUD_KEEP if _pud_shown.has(k) else 0.0)
		keys.sort_custom( func(a: int, b: int) -> bool: return float(score[a]) > float(score[b]))
		keys.resize(PUD_MAX)
	_pud_shown.clear()
	for k in keys:
		_pud_shown[k] = true
	keys.sort_custom( func(a: int, b: int) -> bool:
		var ra: Array[Vector4] = pud[a]
		var rb: Array[Vector4] = pud[b]
		if ra[1].w != rb[1].w:
			return ra[1].w < rb[1].w
		return ra[5].w < rb[5].w)
	var data =  PackedVector4Array()
	data.resize(maxi(keys.size(), 1) * PUD_ROWS)
	for n in keys.size():
		var rows: Array[Vector4] = pud[keys[n]]
		for c in PUD_ROWS:
			data[n * PUD_ROWS + c] = rows[c]
	for m in [_mat, _lit]:
		var sm =  m as ShaderMaterial
		sm.set_shader_parameter(&"pud_n", keys.size())
		sm.set_shader_parameter(&"pud_h", pud_mm)
		sm.set_shader_parameter(&"pud", data)


func _push_pud_batch() -> void :
	var pn =  0
	var ph =  pud_mm
	var data =  PackedVector4Array()
	if grid != null and BloodPuddle.v3_core_ok():
		var pk: Array = grid.pud_pack(Vector2i(ti, tj))
		if pk.is_empty():
			return
		pn = pk[0]
		ph = pk[1]
		data = pk[2]
	else:
		var keys =  pud.keys()
		if keys.size() > PUD_MAX:
			var score =  {}
			for k in keys:
				score[k] = (pud[k][1] as Vector4).z + (PUD_KEEP if _pud_shown.has(k) else 0.0)
			keys.sort_custom( func(a: int, b: int) -> bool: return float(score[a]) > float(score[b]))
			keys.resize(PUD_MAX)
		_pud_shown.clear()
		for k in keys:
			_pud_shown[k] = true
		keys.sort_custom( func(a: int, b: int) -> bool:
			var ra: Array[Vector4] = pud[a]
			var rb: Array[Vector4] = pud[b]
			if ra[1].w != rb[1].w:
				return ra[1].w < rb[1].w
			return ra[5].w < rb[5].w)
		data.resize(maxi(keys.size(), 1) * PUD_ROWS)
		for n in keys.size():
			var rows: Array[Vector4] = pud[keys[n]]
			for c in PUD_ROWS:
				data[n * PUD_ROWS + c] = rows[c]
		pn = keys.size()
	_pud_sent = [pn, ph, data]
	var row =  _fb_row.slice(0, 64)
	row.encode_float(48, pn)
	row.encode_float(52, ph)
	row.append_array(data.to_byte_array())
	row.resize(BloodFilmBatch.PARAM_W * 16)
	_fb_row = row
	BloodFilmBatch.params(self)


func push_gate(bytes: PackedByteArray) -> void :
	if _fb != null or _fb_pending:
		if bytes.size() != stride * (h + 2 * APRON):
			return
		_gate_bytes = bytes
		if _tex_g == null:
			_tex_g = BloodFilmBatch.gate_mark()
			_fb_row.encode_float(44, 1.0)
			BloodFilmBatch.params(self)
		BloodFilmBatch.gate(self)
		return
	if _mat == null or bytes.size() != stride * (h + 2 * APRON):
		return
	if BloodFX.in_job and _tex_g == null:
		BloodFX.later(push_gate.bind(bytes))
		return
	_gate_bytes = bytes
	var img =  Image.create_from_data(stride, h + 2 * APRON, false, Image.FORMAT_R8, bytes)
	if _tex_g == null:
		_tex_g = ImageTexture.create_from_image(img)
		for m in [_mat, _lit]:
			var sm =  m as ShaderMaterial
			sm.set_shader_parameter(&"gate_tex", _tex_g)
			sm.set_shader_parameter(&"gate_on", true)
	else:
		_tex_g.update(img)


func has_gate() -> bool:
	return _tex_g != null


func set_view(dist: float) -> void :
	if _mi != null and is_instance_valid(_mi):
		_mi.visibility_range_end = dist



func set_fade(k: float) -> void :
	if _fb != null or _fb_pending:
		_fb_fade = k
		BloodFilmBatch.custom(self)
		return
	_fb_fade = k
	if _mat == null:
		return
	_mat.set_shader_parameter("fade", k)
	_lit.set_shader_parameter("fade", k)


func free_render() -> void :
	_fb_pending = false
	if _fb != null:
		BloodFilmBatch.remove(self)
	if _mi != null and is_instance_valid(_mi):
		BloodFX.later(_mi.queue_free)
	_mi = null
