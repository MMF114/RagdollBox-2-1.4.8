class_name FloatFilterCheck
extends SubViewport

enum Result{PENDING, FULL, HALF, UNKNOWN}

static var result =  Result.PENDING

const PATIENCE =  3.0
const SIZE =  8
const SHADER =  "\nshader_type canvas_item;\nuniform sampler2D tex : filter_linear, repeat_disable;\nvoid fragment() {\n\tfloat v = texture(tex, vec2(0.5, 0.5)).r;\n\tCOLOR = vec4(clamp(v, 0.0, 1.0), v != v ? 1.0 : 0.0, 0.0, 1.0);\n}\n"








static var _started =  false


static func run(tree: SceneTree) -> void :
	if _started:
		return
	_started = true
	if DisplayServer.get_name() == "headless":
		result = Result.UNKNOWN
		return
	var check =  FloatFilterCheck.new()
	check.name = "FloatFilterCheck"
	tree.root.add_child.call_deferred(check)


func _ready() -> void :
	size = Vector2i(SIZE, SIZE)
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var data =  PackedFloat32Array([0.0, 1.0])
	var img =  Image.create_from_data(2, 1, false, Image.FORMAT_RF, data.to_byte_array())
	var mat =  ShaderMaterial.new()
	var sh =  Shader.new()
	sh.code = SHADER
	mat.shader = sh
	mat.set_shader_parameter("tex", ImageTexture.create_from_image(img))
	var rect =  ColorRect.new()
	rect.size = Vector2(SIZE, SIZE)
	rect.material = mat
	add_child(rect)
	_watch()


func _watch() -> void :
	var start =  Time.get_ticks_msec()
	while true:
		await RenderingServer.frame_post_draw
		var img =  get_texture().get_image()
		var c =  img.get_pixel(SIZE / 2, SIZE / 2) if img != null else Color(0, 0, 0, 0)
		if c.a > 0.5:
			if c.r > 0.35 and c.r < 0.65 and c.g < 0.5:
				result = Result.FULL
			else:
				result = Result.HALF
				BloodTile.half = true
				push_warning("FloatFilterCheck: R32F linear filtering reads %s on %s (%s); blood film uses R16F" % [
					str(c), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name()])
			break
		if Time.get_ticks_msec() - start > int(PATIENCE * 1000.0):
			result = Result.UNKNOWN
			BloodTile.half = true
			break
	queue_free()
