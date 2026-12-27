class_name PropTV
extends MapProp

const KIND =  "tv"
const ROLES =  {"material_6": "screen", "material_9": "screen_b"}
const PICTURE =  "res://resources/model/props/tv_screen.png"
const WARM =  0.5
const BRIGHT =  Color(0.92, 0.92, 0.92)
const DARK =  Color(0.015, 0.016, 0.02)
const BLACK =  Color(0.008, 0.008, 0.01)
const LIFT =  0.0006
const FILL =  0.985
const CLICK =  "ui_toggle"
const CLICK_DB =  -4.0

static var _mats =  {}
static var _quad: QuadMesh

var on =  false
var _screen: MeshInstance3D
var _screen_b: MeshInstance3D
var _picture: MeshInstance3D
var _warm =  -1.0
var _fade: StandardMaterial3D


func _setup(id: String) -> void :
	super (id)
	var p =  MapProp.split(KIND, ROLES)
	_screen = _layer(p.screen)
	_screen_b = _layer(p.screen_b)
	_picture = _layer(picture_mesh())
	var rect =  (p.screen as ArrayMesh).get_aabb()
	_picture.position = Vector3(rect.get_center().x, rect.get_center().y, rect.end.z + LIFT)
	_picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_process(false)
	_show()


func _body_mesh() -> ArrayMesh:
	return MapProp.split(KIND, ROLES).body


static func picture_mesh() -> QuadMesh:
	if _quad != null:
		return _quad
	var rect =  (MapProp.split(KIND, ROLES).screen as ArrayMesh).get_aabb()
	var tex =  load(PICTURE) as Texture2D
	var aspect =  float(tex.get_width()) / maxf(float(tex.get_height()), 1.0)
	var h =  rect.size.y * FILL
	var w =  h * aspect
	if w > rect.size.x * FILL:
		w = rect.size.x * FILL
		h = w / aspect
	_quad = QuadMesh.new()
	_quad.size = Vector2(w, h)
	return _quad


static func _mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m =  StandardMaterial3D.new()
	match key:
		"glass_off":
			m.albedo_color = DARK
			m.roughness = 0.12
			m.metallic_specular = 0.7
		"glass_on":
			m.albedo_color = BLACK
			m.roughness = 0.22
			m.metallic_specular = 0.6
		"picture":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_texture = load(PICTURE) as Texture2D
			m.albedo_color = BRIGHT
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


func _show() -> void :
	var glass =  _mat("glass_on" if on else "glass_off")
	_paint(_screen, glass)
	_paint(_screen_b, glass)
	_picture.visible = on
	if on:
		_paint(_picture, _fade if _warm >= 0.0 and _fade != null else _mat("picture"))


func use(_by: Node) -> void :
	set_on( not on)
	Sfx.play_point(self, global_position, CLICK, CLICK_DB, "handling")
	NetItems.sound(self, global_position, CLICK, CLICK_DB, "handling")
	NetItems.switched(self, on)


func set_on(v: bool, animate: bool = true) -> void :
	on = v
	_warm = 0.0 if on and animate else -1.0
	if _warm >= 0.0 and _fade == null:
		_fade = _mat("picture").duplicate() as StandardMaterial3D
	set_process(_warm >= 0.0)
	_show()


func net_state() -> int:
	return 1 if on else 0


func _process(dt: float) -> void :
	if _warm < 0.0:
		set_process(false)
		return
	_warm += dt
	var t =  clampf(_warm / WARM, 0.0, 1.0)
	var flick =  1.0 if t > 0.3 else (0.35 if fmod(_warm, 0.06) < 0.03 else 0.9)
	var k =  smoothstep(0.0, 1.0, t) * flick
	_fade.albedo_color = Color.BLACK.lerp(BRIGHT, minf(1.0, k + 0.6 * (1.0 - t) * flick * float(t > 0.15)))
	if _warm >= WARM:
		_warm = -1.0
		set_process(false)
	_show()
