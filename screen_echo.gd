class_name ScreenEcho
extends CompositorEffect

const HALF_TIME =  0.3
const DRIFT =  0.12
const ROT_DEG =  4.0
const TINT =  Color(0.84, 0.76, 0.96)
const TINT_RATE =  1.0
const MIX =  0.75
const OVERLAP =  0.5
const DOWNSAMPLE =  2

const UPDATE_SRC =  "\r\n#version 450\r\nlayout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;\r\nlayout(rgba16f, set = 0, binding = 0) uniform restrict readonly image2D color_image;\r\nlayout(set = 0, binding = 1) uniform sampler2D prev_hist;\r\nlayout(rgba16f, set = 0, binding = 2) uniform restrict writeonly image2D next_hist;\r\nlayout(push_constant, std430) uniform Params {\r\n\tvec2 full;\r\n\tvec2 hsize;\r\n\tfloat keep;\r\n\tfloat rot;\r\n\tfloat grow;\r\n\tfloat tint_k;\r\n\tvec4 tint;\r\n\tfloat strength;\r\n\tfloat mix_k;\r\n\tfloat overlap;\r\n\tfloat pad;\r\n} p;\r\nvoid main() {\r\n\tivec2 id = ivec2(gl_GlobalInvocationID.xy);\r\n\tif (id.x >= int(p.hsize.x) || id.y >= int(p.hsize.y)) {\r\n\t\treturn;\r\n\t}\r\n\tvec2 uv = (vec2(id) + 0.5) / p.hsize;\r\n\tivec2 hi = ivec2(p.full) - 1;\r\n\tivec2 b = ivec2(uv * p.full - 0.5);\r\n\tvec3 cur = imageLoad(color_image, clamp(b, ivec2(0), hi)).rgb;\r\n\tcur += imageLoad(color_image, clamp(b + ivec2(1, 0), ivec2(0), hi)).rgb;\r\n\tcur += imageLoad(color_image, clamp(b + ivec2(0, 1), ivec2(0), hi)).rgb;\r\n\tcur += imageLoad(color_image, clamp(b + ivec2(1, 1), ivec2(0), hi)).rgb;\r\n\tcur *= 0.25;\r\n\tif (any(isnan(cur)) || any(isinf(cur))) {\r\n\t\tcur = vec3(0.0);\r\n\t}\r\n\tfloat asp = p.full.x / p.full.y;\r\n\tvec2 d = uv - 0.5;\r\n\td.x *= asp;\r\n\tfloat cs = cos(p.rot);\r\n\tfloat sn = sin(p.rot);\r\n\td = vec2(cs * d.x - sn * d.y, sn * d.x + cs * d.y) / p.grow;\r\n\td.x /= asp;\r\n\tvec2 src = d + 0.5;\r\n\tvec3 old = cur;\r\n\tif (p.keep > 0.0 && src.x >= 0.0 && src.y >= 0.0 && src.x <= 1.0 && src.y <= 1.0) {\r\n\t\told = texture(prev_hist, src).rgb;\r\n\t}\r\n\tif (any(isnan(old)) || any(isinf(old))) {\r\n\t\told = cur;\r\n\t}\r\n\tfloat l = dot(old, vec3(0.299, 0.587, 0.114));\r\n\told = mix(old, p.tint.rgb * l, p.tint_k);\r\n\timageStore(next_hist, id, vec4(mix(cur, old, p.keep), 1.0));\r\n}\r\n"























































const COMPOSITE_SRC =  "\r\n#version 450\r\nlayout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;\r\nlayout(rgba16f, set = 0, binding = 0) uniform restrict image2D color_image;\r\nlayout(set = 0, binding = 1) uniform sampler2D hist;\r\nlayout(push_constant, std430) uniform Params {\r\n\tvec2 full;\r\n\tvec2 hsize;\r\n\tfloat keep;\r\n\tfloat rot;\r\n\tfloat grow;\r\n\tfloat tint_k;\r\n\tvec4 tint;\r\n\tfloat strength;\r\n\tfloat mix_k;\r\n\tfloat overlap;\r\n\tfloat pad;\r\n} p;\r\nvoid main() {\r\n\tivec2 id = ivec2(gl_GlobalInvocationID.xy);\r\n\tif (id.x >= int(p.full.x) || id.y >= int(p.full.y)) {\r\n\t\treturn;\r\n\t}\r\n\tvec2 uv = (vec2(id) + 0.5) / p.full;\r\n\tvec4 c = imageLoad(color_image, id);\r\n\tvec3 h = texture(hist, uv).rgb;\r\n\tif (any(isnan(h)) || any(isinf(h)) || any(isnan(c.rgb)) || any(isinf(c.rgb))) {\r\n\t\treturn;\r\n\t}\r\n\tvec3 e = mix(max(c.rgb, h), mix(c.rgb, h, 0.5), p.overlap);\r\n\tc.rgb = mix(c.rgb, e, clamp(p.strength * p.mix_k, 0.0, 1.0));\r\n\timageStore(color_image, id, c);\r\n}\r\n"


































var strength =  0.0
var frame_dt =  1.0 / 60.0

var _rd: RenderingDevice
var _update_shader: RID
var _update_pipe: RID
var _comp_shader: RID
var _comp_pipe: RID
var _sampler: RID
var _hist: Array[RID] = []
var _hist_size =  Vector2i.ZERO
var _flip =  0
var _fresh =  true


func _init() -> void :
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	_rd = RenderingServer.get_rendering_device()
	if _rd != null:
		RenderingServer.call_on_render_thread(_build)


func _notification(what: int) -> void :
	if what != NOTIFICATION_PREDELETE or _rd == null:
		return
	var rids: Array[RID] = []
	rids.append_array(_hist)
	rids.append_array([_update_shader, _comp_shader, _sampler])
	RenderingServer.call_on_render_thread(ScreenEcho._free_rids.bind(_rd, rids))
	_hist.clear()


static func _free_rids(rd: RenderingDevice, rids: Array[RID]) -> void :
	for rid in rids:
		if rid.is_valid():
			rd.free_rid(rid)


func _build() -> void :
	_update_shader = _compile(UPDATE_SRC)
	_comp_shader = _compile(COMPOSITE_SRC)
	if _update_shader.is_valid():
		_update_pipe = _rd.compute_pipeline_create(_update_shader)
	if _comp_shader.is_valid():
		_comp_pipe = _rd.compute_pipeline_create(_comp_shader)
	var ss =  RDSamplerState.new()
	ss.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	ss.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	ss.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	ss.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE
	_sampler = _rd.sampler_create(ss)


func _compile(src: String) -> RID:
	var s =  RDShaderSource.new()
	s.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	s.source_compute = src
	var spirv =  _rd.shader_compile_spirv_from_source(s)
	if spirv.compile_error_compute != "":
		push_error("ScreenEcho: " + spirv.compile_error_compute)
		return RID()
	return _rd.shader_create_from_spirv(spirv)


func _free_hist() -> void :
	for rid in _hist:
		if rid.is_valid():
			_rd.free_rid(rid)
	_hist.clear()
	_hist_size = Vector2i.ZERO


func _ensure_hist(size: Vector2i) -> void :
	if size == _hist_size and _hist.size() == 2:
		return
	_free_hist()
	var fmt =  RDTextureFormat.new()
	fmt.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	fmt.width = size.x
	fmt.height = size.y
	fmt.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	for i in 2:
		var tex =  _rd.texture_create(fmt, RDTextureView.new())
		_rd.texture_clear(tex, Color(0, 0, 0, 1), 0, 1, 0, 1)
		_hist.append(tex)
	_hist_size = size
	_fresh = true


func _render_callback(callback_type: int, render_data: RenderData) -> void :
	if callback_type != EFFECT_CALLBACK_TYPE_POST_TRANSPARENT or _rd == null:
		return
	if strength <= 0.002 or not _update_pipe.is_valid() or not _comp_pipe.is_valid():
		_fresh = true
		return
	var buffers =  render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null:
		return
	var full =  buffers.get_internal_size()
	if full.x <= 0 or full.y <= 0:
		return
	var hsize =  Vector2i(maxi(1, full.x / DOWNSAMPLE), maxi(1, full.y / DOWNSAMPLE))
	_ensure_hist(hsize)
	var dt =  clampf(frame_dt, 0.0, 0.1)
	var s =  clampf(strength, 0.0, 1.0)
	var keep =  0.0 if _fresh else pow(0.5, dt / HALF_TIME)
	var params =  PackedFloat32Array([
		full.x, full.y, hsize.x, hsize.y, 
		keep, deg_to_rad(ROT_DEG) * dt * s, 1.0 + DRIFT * 2.0 * dt * s, 1.0 - exp( - TINT_RATE * dt), 
		TINT.r, TINT.g, TINT.b, 1.0, 
		s, MIX, OVERLAP, 0.0, 
	]).to_byte_array()
	for view in buffers.get_view_count():
		var color =  buffers.get_color_layer(view)
		if _rd.texture_get_format(color).format != RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT:
			return
		var prev =  _hist[_flip]
		var next =  _hist[1 - _flip]
		var u_set =  UniformSetCacheRD.get_cache(_update_shader, 0, [
			_image(0, color), _sampled(1, prev), _image(2, next)])
		var cl =  _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(cl, _update_pipe)
		_rd.compute_list_bind_uniform_set(cl, u_set, 0)
		_rd.compute_list_set_push_constant(cl, params, params.size())
		_rd.compute_list_dispatch(cl, ceili(hsize.x / 8.0), ceili(hsize.y / 8.0), 1)
		_rd.compute_list_end()
		var c_set =  UniformSetCacheRD.get_cache(_comp_shader, 0, [_image(0, color), _sampled(1, next)])
		cl = _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(cl, _comp_pipe)
		_rd.compute_list_bind_uniform_set(cl, c_set, 0)
		_rd.compute_list_set_push_constant(cl, params, params.size())
		_rd.compute_list_dispatch(cl, ceili(full.x / 8.0), ceili(full.y / 8.0), 1)
		_rd.compute_list_end()
	_flip = 1 - _flip
	_fresh = false


func _image(binding: int, rid: RID) -> RDUniform:
	var u =  RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.binding = binding
	u.add_id(rid)
	return u


func _sampled(binding: int, rid: RID) -> RDUniform:
	var u =  RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	u.binding = binding
	u.add_id(_sampler)
	u.add_id(rid)
	return u
