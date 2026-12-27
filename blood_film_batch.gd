class_name BloodFilmBatch
extends RefCounted

const BUCKET =  8.0
const FIRST_CAP =  8
const MAX_LAYERS =  256
const PARAM_W =  228
const ABSORB =  preload("res://resources/fx/shaders/blood_film_absorb_batch.gdshader")
const LIT =  preload("res://resources/fx/shaders/blood_film_batch.gdshader")

static var on =  default_on()
static var view_end =  60.0
static var _groups =  {}
static var _gate_mark: ImageTexture

var key =  ""
var parent: Node3D
var half =  false
var mmi: MultiMeshInstance3D
var mm: MultiMesh
var mat_a: ShaderMaterial
var mat_b: ShaderMaterial
var tex_h: Texture2DArray
var tex_m: Texture2DArray
var tex_w: Texture2DArray
var tex_g: Texture2DArray
var tex_p: Texture2DArray
var lsize =  Vector2i.ZERO
var cap =  0
var tiles: Array[BloodTile] = []
var free_layers =  PackedInt32Array()


static func default_on() -> bool:
	var env =  OS.get_environment("RDB2_FILMBATCH")
	if env != "":
		return env != "0"
	return not (OS.has_feature("android") and RenderingServer.get_current_rendering_method() == "gl_compatibility")


static func gate_mark() -> ImageTexture:
	if _gate_mark == null:
		_gate_mark = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_R8))
	return _gate_mark


static func reset() -> void :
	for g in _groups.values():
		(g as BloodFilmBatch)._unlink()
	_groups.clear()


func _unlink() -> void :
	for t in tiles:
		t._fb = null
		t._fb_inst = -1
		t._fb_layer = -1
	tiles.clear()
	if mmi != null and is_instance_valid(mmi):
		mmi.queue_free()


static func switch(fx: BloodFX, want: bool) -> int:
	on = want
	var n =  0
	for surf in fx.surfaces.values():
		var s =  surf as BloodSurface
		if not s.valid():
			continue
		for k in s.tiles:
			var t =  s.tiles[k] as BloodTile
			t.free_render()
			t._fb = null
			t._mi = null
			t._mat = null
			t._lit = null
			t._tex_g = null
			var gate =  t._gate_bytes
			t.build(s.render_parent, s.render_frame, BloodSurface.LIFT, s.key, s.dry_rough, float(fx.quality.view), 
				Vector2i(s.nu, s.nv), s.size)
			t.push_pud()
			if not gate.is_empty():
				t.push_gate(gate)
			t.set_fade(t._fb_fade)
			n += 1
	if fx._step_core != null:
		fx._step_core.set_flags(BloodFX.shed_native, BloodTile.pud_fast and BloodPuddle.v3_core_ok() and not want)
	return n


static func set_view(dist: float) -> void :
	view_end = dist
	for g in _groups.values():
		var b =  g as BloodFilmBatch
		if b._alive():
			b.mat_a.set_shader_parameter(&"view_end", dist)
			b.mat_b.set_shader_parameter(&"view_end", dist)


static func verify() -> PackedStringArray:
	var bad =  PackedStringArray()
	for g in _groups.values():
		var b =  g as BloodFilmBatch
		if not b._alive():
			continue
		for i in b.tiles.size():
			var t =  b.tiles[i]
			var rows =  t.h + 2 * BloodTile.APRON
			var want =  [t._bytes(0), t._bytes(1), t._bytes(2)]
			var arrs =  [b.tex_h, b.tex_m, b.tex_w]
			var pend =  t.dirty_hm or t.dirty_w
			if t.grid != null:
				pend = int(t.grid.dirty_flags(Vector2i(t.ti, t.tj))) != 0
			for c in 3:
				var got =  RenderingServer.texture_2d_layer_get((arrs[c] as Texture2DArray).get_rid(), t._fb_layer)
				var exp =  b._fit(Image.create_from_data(t.stride, rows, false, Image.FORMAT_RF, want[c]))
				if got == null or got.get_data() != exp.get_data():
					bad.append("%s tile %d,%d layer %d chan %d%s" % [b.key, t.ti, t.tj, t._fb_layer, c, " (upload pending)" if pend else " LOST"])
			if not t._gate_bytes.is_empty():
				var gg =  RenderingServer.texture_2d_layer_get(b.tex_g.get_rid(), t._fb_layer)
				var ge =  b._fit(Image.create_from_data(t.stride, rows, false, Image.FORMAT_R8, t._gate_bytes))
				if gg == null or gg.get_data() != ge.get_data():
					bad.append("%s tile %d,%d layer %d gate" % [b.key, t.ti, t.tj, t._fb_layer])
			var pg =  RenderingServer.texture_2d_layer_get(b.tex_p.get_rid(), t._fb_layer)
			if pg == null or pg.get_data() != t._fb_row:
				bad.append("%s tile %d,%d layer %d params" % [b.key, t.ti, t.tj, t._fb_layer])
			var cd =  b.mm.get_instance_custom_data(i)
			if int(cd.r) != t._fb_layer or cd.g != t._fb_fade or cd.b != float(t._reveal_sent):
				bad.append("%s tile %d,%d inst %d custom %s want layer %d fade %f reveal %f" % [b.key, t.ti, t.tj, i, cd, t._fb_layer, t._fb_fade, t._reveal_sent])
			if b.mm.get_instance_transform(i) != t._fb_xf:
				bad.append("%s tile %d,%d inst %d transform" % [b.key, t.ti, t.tj, i])
	return bad


static func breakdown() -> String:
	var by =  {}
	for g in _groups.values():
		var b =  g as BloodFilmBatch
		if not b._alive():
			continue
		var kind =  b.parent.get_class()
		if b.parent is MeshInstance3D and b.parent.get_parent() != null:
			kind = "part mesh"
		var e: Array = by.get(kind, [0, 0, {}])
		e[0] += 1
		e[1] += b.tiles.size()
		(e[2] as Dictionary)[b.parent.get_instance_id()] = true
		by[kind] = e
	var out =  PackedStringArray()
	for k in by:
		out.append("%s: %d groups %d tiles %d parents" % [k, by[k][0], by[k][1], (by[k][2] as Dictionary).size()])
	return ", ".join(out)


static func count() -> Vector2i:
	var n =  0
	for g in _groups.values():
		n += (g as BloodFilmBatch).tiles.size()
	return Vector2i(_groups.size(), n)


static func add(tile: BloodTile, at: Node3D, xf: Transform3D) -> void :
	if BloodFX.in_job:
		tile._fb_pending = true
		BloodFX.later(_add_later.bind(tile, at, xf))
		return
	var b =  Vector3i.ZERO
	if at is CollisionObject3D:
		b = Vector3i(((xf * Vector3(0.5, 0.5, 0.0)) / BUCKET).floor())
	var base =  "%d:%d:%d:%d:%d" % [at.get_instance_id(), b.x, b.y, b.z, int(tile._half)]
	var need =  Vector2i(tile.stride, tile.h + 2 * BloodTile.APRON)
	var n =  0
	while true:
		var k =  base if n == 0 else "%s#%d" % [base, n]
		var g: BloodFilmBatch = _groups.get(k)
		if g != null and not g._alive():
			g._unlink()
			_groups.erase(k)
			g = null
		if g == null:
			g = BloodFilmBatch.new()
			g._make(k, at, tile._half)
			_groups[k] = g
		if g.tiles.size() < MAX_LAYERS:
			g._insert(tile, xf, need)
			return
		n += 1


static func _add_later(tile: BloodTile, at: Node3D, xf: Transform3D) -> void :
	if not tile._fb_pending:
		return
	tile._fb_pending = false
	if is_instance_valid(at):
		add(tile, at, xf)


static func remove(tile: BloodTile) -> void :
	if BloodFX.in_job:
		BloodFX.later(remove.bind(tile))
		return
	var g =  tile._fb as BloodFilmBatch
	tile._fb = null
	if g == null:
		return
	var i =  tile._fb_inst
	if i < 0 or i >= g.tiles.size() or g.tiles[i] != tile:
		return
	var last: BloodTile = g.tiles.back()
	g.tiles[i] = last
	last._fb_inst = i
	g.tiles.pop_back()
	g.free_layers.append(tile._fb_layer)
	tile._fb_inst = -1
	tile._fb_layer = -1
	if not g._alive() or g.tiles.is_empty():
		g._unlink()
		_groups.erase(g.key)
		return
	if last != tile:
		g._place(i)
	g.mm.visible_instance_count = g.tiles.size()


func _alive() -> bool:
	return mmi != null and is_instance_valid(mmi) and is_instance_valid(parent)


func _make(k: String, at: Node3D, is_half: bool) -> void :
	key = k
	parent = at
	half = is_half
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = BloodFX.unit_quad()
	mat_a = ShaderMaterial.new()
	mat_a.shader = ABSORB
	mat_b = ShaderMaterial.new()
	mat_b.shader = LIT
	mat_a.next_pass = mat_b
	mat_a.render_priority = -5
	mat_b.render_priority = -4
	for m in [mat_a, mat_b]:
		var sm =  m as ShaderMaterial
		sm.set_shader_parameter(&"edge_noise", BloodFX.edge_noise())
		sm.set_shader_parameter(&"view_end", view_end)
	mmi = MultiMeshInstance3D.new()
	mmi.name = "BloodFilm_%d" % (hash(k) & 2147483647)
	BloodFX.layer(mmi)
	mmi.multimesh = mm
	mmi.material_override = mat_a
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	at.add_child(mmi)


func _fmt_hm() -> Image.Format:
	return Image.FORMAT_RH if half else Image.FORMAT_RF


func _grow(want_cap: int, want_size: Vector2i) -> void :
	cap = want_cap
	lsize = want_size
	tex_h = _array(_fmt_hm(), lsize)
	tex_m = _array(_fmt_hm(), lsize)
	tex_w = _array(Image.FORMAT_RF, lsize)
	tex_g = _array(Image.FORMAT_R8, lsize)
	tex_p = _array(Image.FORMAT_RGBAF, Vector2i(PARAM_W, 1))
	for m in [mat_a, mat_b]:
		var sm =  m as ShaderMaterial
		sm.set_shader_parameter(&"height_tex", tex_h)
		sm.set_shader_parameter(&"mask_tex", tex_m)
		sm.set_shader_parameter(&"wet_tex", tex_w)
		sm.set_shader_parameter(&"gate_tex", tex_g)
		sm.set_shader_parameter(&"param_tex", tex_p)
		sm.set_shader_parameter(&"lay_size", Vector2(lsize))
	var used =  {}
	for t in tiles:
		used[t._fb_layer] = true
	free_layers = PackedInt32Array()
	for l in range(cap - 1, -1, -1):
		if not used.has(l):
			free_layers.append(l)
	mm.instance_count = 0
	mm.instance_count = cap
	for i in tiles.size():
		var t =  tiles[i]
		_place(i)
		_send(t, true, true)
		_send_gate(t)
		_send_params(t)
	mm.visible_instance_count = tiles.size()


func _array(fmt: Image.Format, size: Vector2i) -> Texture2DArray:
	var img =  Image.create_empty(size.x, size.y, false, fmt)
	var imgs: Array[Image] = []
	imgs.resize(cap)
	imgs.fill(img)
	var t =  Texture2DArray.new()
	t.create_from_images(imgs)
	return t


func _insert(tile: BloodTile, xf: Transform3D, need: Vector2i) -> void :
	tile._fb_xf = xf
	if tiles.size() >= cap or need.x > lsize.x or need.y > lsize.y:
		var c =  cap if cap > 0 else FIRST_CAP
		while c <= tiles.size():
			c *= 2
		_grow(mini(c, MAX_LAYERS), Vector2i(maxi(lsize.x, need.x), maxi(lsize.y, need.y)))
	tile._fb = self
	tile._fb_layer = free_layers[free_layers.size() - 1]
	free_layers.resize(free_layers.size() - 1)
	tile._fb_inst = tiles.size()
	tiles.append(tile)
	_place(tile._fb_inst)
	mm.visible_instance_count = tiles.size()
	_send(tile, true, true)
	_send_gate(tile)
	_send_params(tile)


func _place(i: int) -> void :
	var t =  tiles[i]
	mm.set_instance_transform(i, t._fb_xf)
	mm.set_instance_custom_data(i, Color(float(t._fb_layer), t._fb_fade, t._reveal_sent, 0.0))


func _fit(img: Image) -> Image:
	if img.get_width() == lsize.x and img.get_height() == lsize.y:
		return img
	var big =  Image.create_empty(lsize.x, lsize.y, false, img.get_format())
	big.blit_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i.ZERO)
	return big


func _send(tile: BloodTile, hm: bool, w: bool) -> void :
	var rows =  tile.h + 2 * BloodTile.APRON
	if hm:
		var bh =  tile._bytes(0)
		if bh.is_empty():
			return
		var img_h =  Image.create_from_data(tile.stride, rows, false, Image.FORMAT_RF, bh)
		var img_m =  Image.create_from_data(tile.stride, rows, false, Image.FORMAT_RF, tile._bytes(1))
		if half:
			img_h.convert(Image.FORMAT_RH)
			img_m.convert(Image.FORMAT_RH)
		tex_h.update_layer(_fit(img_h), tile._fb_layer)
		tex_m.update_layer(_fit(img_m), tile._fb_layer)
	if w:
		var bw =  tile._bytes(2)
		if bw.is_empty():
			return
		tex_w.update_layer(_fit(Image.create_from_data(tile.stride, rows, false, Image.FORMAT_RF, bw)), tile._fb_layer)


func _send_gate(tile: BloodTile) -> void :
	if tile._gate_bytes.is_empty():
		return
	var img =  Image.create_from_data(tile.stride, tile.h + 2 * BloodTile.APRON, false, Image.FORMAT_R8, tile._gate_bytes)
	tex_g.update_layer(_fit(img), tile._fb_layer)


func _send_params(tile: BloodTile) -> void :
	if tile._fb_row.size() != PARAM_W * 16:
		return
	var img =  Image.create_from_data(PARAM_W, 1, false, Image.FORMAT_RGBAF, tile._fb_row)
	tex_p.update_layer(img, tile._fb_layer)


static func upload(tile: BloodTile, hm: bool, w: bool) -> void :
	var g =  tile._fb as BloodFilmBatch
	if g == null or not g._alive():
		return
	g._send(tile, hm, w)


static func custom(tile: BloodTile) -> void :
	var g =  tile._fb as BloodFilmBatch
	if g == null or not g._alive() or tile._fb_inst < 0:
		return
	g.mm.set_instance_custom_data(tile._fb_inst, Color(float(tile._fb_layer), tile._fb_fade, tile._reveal_sent, 0.0))


static func params(tile: BloodTile) -> void :
	var g =  tile._fb as BloodFilmBatch
	if g == null or not g._alive():
		return
	g._send_params(tile)


static func gate(tile: BloodTile) -> void :
	var g =  tile._fb as BloodFilmBatch
	if g == null or not g._alive():
		return
	g._send_gate(tile)
