class_name WaterSim
extends Node

const SHADER_PATH =  "res://resources/fx/shaders/water_sim.glsl"
const META =  "water_sim"
const KERNEL_R =  6
const TILE =  16
const STEP_HZ =  120.0
const MAX_SUB =  4
const MAX_DT =  0.1
const SPAN =  19.2
const GRID =  320
const GRID_MOBILE =  192
const ALPHA =  0.8
const SRC_K =  0.6
const FOAM_TAU =  1.4
const FOAM_K =  3.0
const EDGE =  20.0
const MAX_BODIES =  48
const MAX_WATERS =  8
const MAX_IMPULSES =  8
const DEPTH_FALL =  0.25
const SAME_LEVEL =  0.05
const REACH =  40.0
const TELEPORT =  2.0
const VISCOSITY =  0.01

static var enabled =  true
static var _kernel_cache =  PackedFloat32Array()
static var _live: WaterSim

var steps =  0
var bodies_sent =  0
var readout =  {}
var _rd: RenderingDevice
var _shader =  RID()
var _pipeline =  RID()
var _state: Array[RID] = [RID(), RID()]
var _sets: Array[RID] = [RID(), RID()]
var _out =  RID()
var _kernel =  RID()
var _buf =  RID()
var _cur =  0
var _n =  0
var _dx =  0.1
var _built_n =  0
var _gen =  0
var _gen_built =  -1
var _tex_ready: Texture2DRD
var _tex: Texture2DRD
var _tex_bound =  false
var _origin =  Vector2i.ZERO
var _have_origin =  false
var _group: Array[WaterBody] = []
var _anchor: WaterBody
var _prev =  {}
var _usable =  false
var _mobile =  false
var _kernel_data =  PackedFloat32Array()
var _impulses: Array[Vector4] = []


static func ensure(n: Node) -> WaterSim:
	if DisplayServer.get_name() == "headless":
		return null
	var tree =  n.get_tree()
	if tree == null:
		return null
	var scene: Node = tree.current_scene if tree.current_scene != null else tree.root
	if is_instance_valid(_live) and not _live.is_queued_for_deletion():
		return _live
	if scene.has_meta(META):
		var found = scene.get_meta(META)
		if is_instance_valid(found):
			return found as WaterSim
	var ws =  WaterSim.new()
	_live = ws
	ws.name = "WaterSim"
	scene.set_meta(META, ws)
	scene.add_child.call_deferred(ws)
	return ws


static func of(_n: Node) -> WaterSim:
	if is_instance_valid(_live) and not _live.is_queued_for_deletion():
		return _live
	return null


static func covers(w: WaterBody) -> bool:
	var s =  of(w)
	return s != null and s._usable and s._tex_bound and w in s._group


func _ready() -> void :
	_mobile = OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "mobile"
	_usable = enabled and RenderingServer.get_rendering_device() != null and ResourceLoader.exists(SHADER_PATH)
	if not _usable:
		set_process(false)
		return
	if _kernel_cache.is_empty():
		_kernel_cache = _make_kernel()
	_kernel_data = _kernel_cache


func _exit_tree() -> void :
	if _live == self:
		_live = null
	_unbind()
	if _rd != null:
		RenderingServer.call_on_render_thread(WaterSim._free_rids.bind(_rd, _rids()))
		_clear_rids()


func _process(dt: float) -> void :
	if not _usable:
		return
	if not is_instance_valid(_live):
		_live = self
	var want_n: int = GRID_MOBILE if _mobile else GRID
	if want_n != _n:
		_n = want_n
		_dx = SPAN / float(_n)
		_unbind()
		_anchor = null
		_have_origin = false
		_prev.clear()
		_gen += 1
		RenderingServer.call_on_render_thread(_build_rd.bind(_n, _kernel_data, _gen))
		return
	if not _tex_bound:
		if _gen_built == _gen and _tex_ready != null and _built_n == _n:
			_tex = _tex_ready
			_tex_ready = null
			_tex_bound = true
		else:
			return
	var cam =  get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam == null or dt <= 0.0:
		return
	var anchor =  _pick_anchor(cam.global_position)
	var clear =  false
	if anchor != _anchor:
		var g: Array[WaterBody] = []
		if anchor != null:
			g = _same_level(anchor)
		_set_group(g)
		_anchor = anchor
		_prev.clear()
		clear = true
	if anchor == null:
		return
	var center =  Vector2i(roundi(cam.global_position.x / _dx), roundi(cam.global_position.z / _dx))
	var origin =  center - Vector2i(_n / 2, _n / 2)
	var shift =  Vector2i.ZERO
	if _have_origin:
		shift = origin - _origin
		if absi(shift.x) >= _n or absi(shift.y) >= _n:
			clear = true
			shift = Vector2i.ZERO
	_origin = origin
	_have_origin = true
	var ow =  Vector2(origin) * _dx
	var bytes =  PackedByteArray()
	bytes.resize((MAX_BODIES * 3 + MAX_WATERS + MAX_IMPULSES) * 16)
	var nb =  _gather(ow, bytes, minf(dt, MAX_DT))
	var nw =  0
	for w in _group:
		if nw >= MAX_WATERS or not is_instance_valid(w):
			continue
		var h =  w.half()
		var c =  Vector2(w.global_position.x, w.global_position.z) - ow
		_put(bytes, nb * 3 + nw, Vector4(c.x, c.y, h.x, - h.y if w.is_round else h.y))
		nw += 1
	var ni =  0
	for im in _impulses:
		_put(bytes, nb * 3 + nw + ni, Vector4(im.x - ow.x, im.y - ow.y, im.z, im.w))
		ni += 1
	_impulses.clear()
	var sub =  clampi(ceili(minf(dt, MAX_DT) * STEP_HZ - 0.01), 1, MAX_SUB)
	var sub_dt =  minf(dt, MAX_DT) / float(sub)
	bodies_sent = nb
	steps += sub
	RenderingServer.call_on_render_thread(_step.bind(bytes, sub, sub_dt, shift, Vector3i(nb, nw, ni), clear))
	var rect =  Vector4(ow.x, ow.y, SPAN, SPAN)
	for w in _group:
		if is_instance_valid(w) and w.surface_mat != null:
			w.surface_mat.set_shader_parameter("sim_rect", rect)


func _pick_anchor(cam: Vector3) -> WaterBody:
	var best: WaterBody = null
	var best_d =  REACH
	for w in Waters.bodies:
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var h =  w.half()
		var o =  w.global_position
		var dxz =  Vector2(maxf(absf(cam.x - o.x) - h.x, 0.0), maxf(absf(cam.z - o.z) - h.y, 0.0)).length()
		var dy =  cam.y - w.surface_y()
		var d =  Vector2(dxz, dy * 2.0 if dy < 0.0 else dy).length()
		if d < best_d:
			best_d = d
			best = w
	return best


func _same_level(anchor: WaterBody) -> Array[WaterBody]:
	var out: Array[WaterBody] = [anchor]
	for w in Waters.bodies:
		if w != anchor and is_instance_valid(w) and absf(w.surface_y() - anchor.surface_y()) < SAME_LEVEL:
			out.append(w)
	return out


func _set_group(g: Array[WaterBody]) -> void :
	for w in _group:
		if is_instance_valid(w) and w.surface_mat != null and not (w in g):
			w.surface_mat.set_shader_parameter("sim_on", 0.0)
	_group = g
	if not _tex_bound:
		return
	for w in _group:
		if w.surface_mat != null:
			w.surface_mat.set_shader_parameter("sim_tex", _tex)
			w.surface_mat.set_shader_parameter("sim_on", 1.0)


func _unbind() -> void :
	for w in Waters.bodies:
		if is_instance_valid(w) and w.surface_mat != null:
			w.surface_mat.set_shader_parameter("sim_on", 0.0)
			w.surface_mat.set_shader_parameter("sim_tex", null)
	var none: Array[WaterBody] = []
	_group = none
	_tex_bound = false
	if _tex != null:
		_tex.texture_rd_rid = RID()
	_tex = null


func impulse(at: Vector3, radius: float, depth: float) -> void :
	if _impulses.size() < MAX_IMPULSES:
		_impulses.append(Vector4(at.x, at.z, radius, - depth))


func apply_to(w: WaterBody) -> void :
	if w.surface_mat == null:
		return
	var on =  _tex_bound and w in _group
	w.surface_mat.set_shader_parameter("sim_on", 1.0 if on else 0.0)
	if on:
		w.surface_mat.set_shader_parameter("sim_tex", _tex)


func _gather(ow: Vector2, bytes: PackedByteArray, dt: float) -> int:
	var stir =  WaterStir.ensure(self)
	var cam =  get_viewport().get_camera_3d()
	var cp =  cam.global_position if cam != null else Vector3.ZERO
	var found: Array = []
	var seen =  {}
	for w in _group:
		if not is_instance_valid(w):
			continue
		var s =  w.surface_y()
		var inside: Dictionary = stir.near(w) if stir != null else {}
		for id: int in inside.keys():
			if seen.has(id):
				continue
			var co =  instance_from_id(id) as CollisionObject3D
			if co == null or not is_instance_valid(co) or not co.is_inside_tree() or co is Player:
				continue
			var bb =  WaterStir._body_box(co)
			if bb.size == Vector3.ZERO:
				continue
			var e =  _thickness(bb.position.y, bb.end.y, s)
			var c =  bb.get_center()
			var box =  Vector4(c.x, c.z, bb.size.x * 0.5, bb.size.z * 0.5)
			seen[id] = true
			var old: Array = _prev.get(id, [])
			var obox =  box
			var oe =  0.0
			if not old.is_empty():
				obox = old[0]
				oe = old[1]
				if Vector2(obox.x, obox.y).distance_to(Vector2(box.x, box.y)) > TELEPORT:
					obox = box
					oe = e
				elif co is DollPart and (co as DollPart).freeze:
					var o =  WaterStir._owner(co)
					var v =  Bodies.velocity(o) if o != null else Vector3.ZERO
					obox = Vector4(box.x - v.x * dt, box.y - v.z * dt, box.z, box.w)
			_prev[id] = [box, e]
			if e <= 0.0005 and oe <= 0.0005:
				continue
			found.append([Vector2(c.x - cp.x, c.z - cp.z).length_squared(), box, obox, e, oe])
	for id in _prev.keys():
		if seen.has(id):
			continue
		var old: Array = _prev[id]
		_prev.erase(id)
		if float(old[1]) > 0.0005:
			var b: Vector4 = old[0]
			found.append([0.0, b, b, 0.0, float(old[1])])
	found.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var n =  mini(found.size(), MAX_BODIES)
	var shift =  Vector4(ow.x, ow.y, 0.0, 0.0)
	for i in n:
		var f: Array = found[i]
		_put(bytes, i * 3, (f[1] as Vector4) - shift)
		_put(bytes, i * 3 + 1, (f[2] as Vector4) - shift)
		_put(bytes, i * 3 + 2, Vector4(f[3], f[4], 1.0, 0.0))
	return n


func _thickness(y0: float, y1: float, s: float) -> float:
	var top =  minf(y1, s)
	if top <= y0:
		return 0.0
	return DEPTH_FALL * (exp( - (s - top) / DEPTH_FALL) - exp( - (s - y0) / DEPTH_FALL))


static func _put(bytes: PackedByteArray, slot: int, v: Vector4) -> void :
	var o =  slot * 16
	bytes.encode_float(o, v.x)
	bytes.encode_float(o + 4, v.y)
	bytes.encode_float(o + 8, v.z)
	bytes.encode_float(o + 12, v.w)


static func _make_kernel() -> PackedFloat32Array:
	var k =  2 * KERNEL_R + 1
	var n =  32
	var quad =  []
	var a =  []
	for x in n:
		var kx =  TAU * float(x) / float(n)
		var row =  PackedFloat64Array()
		row.resize(KERNEL_R + 1)
		for y in n:
			var ky =  TAU * float(y) / float(n)
			var sv =  sqrt(maxf(4.0 - 2.0 * cos(kx) - 2.0 * cos(ky), 0.0))
			for jj in KERNEL_R + 1:
				row[jj] += sv * cos(ky * jj)
		a.append(row)
	for ii in KERNEL_R + 1:
		var line =  PackedFloat64Array()
		line.resize(KERNEL_R + 1)
		for jj in KERNEL_R + 1:
			var acc =  0.0
			for x in n:
				acc += cos(TAU * float(x) / float(n) * ii) * (a[x] as PackedFloat64Array)[jj]
			line[jj] = acc / float(n * n)
		quad.append(line)
	var out =  PackedFloat32Array()
	out.resize(k * k)
	var total =  0.0
	for j in range( - KERNEL_R, KERNEL_R + 1):
		for i in range( - KERNEL_R, KERNEL_R + 1):
			var v: float = (quad[absi(i)] as PackedFloat64Array)[absi(j)]
			out[(j + KERNEL_R) * k + i + KERNEL_R] = v
			total += v
	out[KERNEL_R * k + KERNEL_R] -= total
	return out


func _build_rd(n: int, kernel: PackedFloat32Array, gen: int) -> void :
	_gen_built = -1
	_tex_ready = null
	_free_rd()
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	var file =  load(SHADER_PATH) as RDShaderFile
	if file == null:
		return
	var spirv =  file.get_spirv()
	if spirv == null or spirv.compile_error_compute != "":
		push_warning("WaterSim shader: %s" % (spirv.compile_error_compute if spirv != null else "missing"))
		return
	_shader = _rd.shader_create_from_spirv(spirv)
	if not _shader.is_valid():
		return
	_pipeline = _rd.compute_pipeline_create(_shader)
	var tf =  RDTextureFormat.new()
	tf.format = RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT
	tf.width = n
	tf.height = n
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT\
	| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT\
	| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	for i in 2:
		_state[i] = _rd.texture_create(tf, RDTextureView.new(), [])
		_rd.texture_clear(_state[i], Color(0, 0, 0, 0), 0, 1, 0, 1)
	var of =  RDTextureFormat.new()
	of.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	of.width = n
	of.height = n
	of.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT\
	| RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	_out = RID()
	var out =  _rd.texture_create(of, RDTextureView.new(), [])
	_rd.texture_clear(out, Color(0, 0, 0, 0), 0, 1, 0, 1)
	var kb =  kernel.to_byte_array()
	_kernel = _rd.storage_buffer_create(kb.size(), kb)
	var bb =  PackedByteArray()
	bb.resize((MAX_BODIES * 3 + MAX_WATERS + MAX_IMPULSES) * 16)
	_buf = _rd.storage_buffer_create(bb.size(), bb)
	for i in 2:
		var u: Array[RDUniform] = []
		for spec: Array in [[0, _state[i], RenderingDevice.UNIFORM_TYPE_IMAGE], [1, _state[1 - i], RenderingDevice.UNIFORM_TYPE_IMAGE], 
				[2, out, RenderingDevice.UNIFORM_TYPE_IMAGE], [3, _kernel, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER], 
				[4, _buf, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER]]:
			var ru =  RDUniform.new()
			ru.binding = spec[0]
			ru.uniform_type = spec[2]
			ru.add_id(spec[1])
			u.append(ru)
		_sets[i] = _rd.uniform_set_create(u, _shader, 0)
	_cur = 0
	_built_n = n
	_out = out
	var tex =  Texture2DRD.new()
	tex.texture_rd_rid = out
	_tex_ready = tex
	_gen_built = gen


func _step(bytes: PackedByteArray, sub: int, sub_dt: float, shift: Vector2i, counts: Vector3i, clear: bool) -> void :
	if _rd == null or not _pipeline.is_valid() or not _sets[0].is_valid():
		return
	if clear:
		for i in 2:
			_rd.texture_clear(_state[i], Color(0, 0, 0, 0), 0, 1, 0, 1)
	_rd.buffer_update(_buf, 0, bytes.size(), bytes)
	var groups =  ceili(float(_built_n) / float(TILE))
	var decay =  exp( - sub_dt / FOAM_TAU)
	for i in sub:
		var pc =  PackedByteArray()
		pc.resize(80)
		pc.encode_float(0, float(_built_n))
		pc.encode_float(4, SPAN / float(_built_n))
		pc.encode_float(8, sub_dt)
		pc.encode_float(12, 9.8 / (SPAN / float(_built_n)))
		pc.encode_float(16, ALPHA)
		pc.encode_float(20, SRC_K)
		pc.encode_float(24, decay)
		pc.encode_float(28, EDGE)
		pc.encode_s32(32, counts.x)
		pc.encode_s32(36, counts.y)
		pc.encode_s32(40, shift.x if i == 0 else 0)
		pc.encode_s32(44, shift.y if i == 0 else 0)
		pc.encode_float(48, FOAM_K)
		pc.encode_float(52, float(i) / float(sub))
		pc.encode_float(56, float(i + 1) / float(sub))
		pc.encode_float(60, VISCOSITY * sub_dt * STEP_HZ)
		pc.encode_s32(64, counts.z)
		pc.encode_s32(68, 0)
		pc.encode_s32(72, 0)
		pc.encode_s32(76, 0)
		var cl =  _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(cl, _pipeline)
		_rd.compute_list_bind_uniform_set(cl, _sets[_cur], 0)
		_rd.compute_list_set_push_constant(cl, pc, pc.size())
		_rd.compute_list_dispatch(cl, groups, groups, 1)
		_rd.compute_list_end()
		_cur = 1 - _cur


func rebuild() -> void :
	_n = 0


func read_back() -> void :
	RenderingServer.call_on_render_thread(_read_back)


func _read_back() -> void :
	if _rd == null or not _out.is_valid() or not _state[_cur].is_valid():
		return
	var st =  _rd.texture_get_data(_state[_cur], 0)
	var bad =  0
	var top =  0.0
	var foam =  0.0
	for i in range(0, st.size(), 16):
		var h =  st.decode_float(i)
		var f =  st.decode_float(i + 8)
		if is_nan(h) or is_inf(h) or is_nan(f) or is_inf(f):
			bad += 1
			continue
		top = maxf(top, absf(h))
		foam = maxf(foam, f)
	readout = {"bad": bad, "max_h": top, "max_foam": foam, "cells": st.size() / 16}


func _free_rd() -> void :
	if _rd == null:
		return
	WaterSim._free_rids(_rd, _rids())
	_clear_rids()


func _rids() -> Array[RID]:
	return [_sets[0], _sets[1], _pipeline, _shader, _state[0], _state[1], _out, _kernel, _buf]


func _clear_rids() -> void :
	_sets = [RID(), RID()]
	_state = [RID(), RID()]
	_pipeline = RID()
	_shader = RID()
	_out = RID()
	_kernel = RID()
	_buf = RID()
	_built_n = 0


static func _free_rids(rd: RenderingDevice, rids: Array[RID]) -> void :
	for r in rids:
		if r.is_valid():
			rd.free_rid(r)
