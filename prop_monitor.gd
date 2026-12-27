class_name PropMonitor
extends MapProp

const KIND =  "monitor"
const WARM =  0.45
const GLOW =  Color(0.92, 0.95, 1.0)
const GLOW_ENERGY =  0.9
const DARK =  Color(0.018, 0.02, 0.024)
const LED =  Color(0.95, 0.2, 0.13)
const CLICK =  "ui_toggle"
const CLICK_DB =  -4.0

static var _parts =  {}
static var _mats =  {}

var on =  true
var _screen: MeshInstance3D
var _text: MeshInstance3D
var _led: MeshInstance3D
var _warm =  -1.0
var _fade: StandardMaterial3D


func _setup(id: String) -> void :
	super (id)
	var p =  parts()
	_screen = _layer(p.screen)
	_text = _layer(p.text)
	_led = _layer(p.led)
	set_process(false)
	_show()


func _body_mesh() -> ArrayMesh:
	return parts().body


static func parts() -> Dictionary:
	if _parts.is_empty():
		for role in ["", "screen", "text", "led"]:
			_parts["body" if role == "" else role] = MapProp._merged(KIND, func(m: Material) -> bool: return _role(m) == role)
	return _parts


static func _role(mat: Material) -> String:
	var sm =  mat as StandardMaterial3D
	if sm == null:
		return ""
	var c =  sm.albedo_color
	if c.r > 0.95 and c.g > 0.95 and c.b > 0.95:
		return "screen"
	if c.r < 0.02 and c.g < 0.02 and c.b < 0.02:
		return "text"
	if c.r > 0.5 and c.r > c.g * 1.6:
		return "led"
	return ""


static func _mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m =  StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	match key:
		"screen_on":
			m.albedo_color = GLOW
			m.roughness = 0.3
			m.emission_enabled = true
			m.emission = GLOW
			m.emission_energy_multiplier = GLOW_ENERGY
		"screen_off":
			m.albedo_color = DARK
			m.roughness = 0.12
			m.metallic_specular = 0.7
		"text":
			m.albedo_color = Color(0.02, 0.02, 0.025)
			m.roughness = 0.5
		"led_on":
			m.albedo_color = LED
			m.emission_enabled = true
			m.emission = LED
			m.emission_energy_multiplier = 2.2
		"led_off":
			m.albedo_color = Color(0.22, 0.07, 0.05)
			m.roughness = 0.4
	_mats[key] = m
	return m


func _show() -> void :
	var warming =  _warm >= 0.0
	_paint(_screen, _fade if warming and _fade != null else _mat("screen_on" if on else "screen_off"))
	_paint(_text, _mat("text"))
	_text.visible = on and ( not warming or _warm > WARM * 0.5)
	_paint(_led, _mat("led_on" if on else "led_off"))


func use(_by: Node) -> void :
	set_on( not on)
	Sfx.play_point(self, global_position, CLICK, CLICK_DB, "handling")
	NetItems.sound(self, global_position, CLICK, CLICK_DB, "handling")
	NetItems.switched(self, on)


func set_on(v: bool, animate: bool = true) -> void :
	on = v
	_warm = 0.0 if on and animate else -1.0
	if _warm >= 0.0 and _fade == null:
		_fade = _mat("screen_on").duplicate() as StandardMaterial3D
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
	_fade.albedo_color = DARK.lerp(GLOW, k)
	_fade.emission_energy_multiplier = GLOW_ENERGY * (k + 0.6 * (1.0 - t) * flick * float(t > 0.15))
	if _warm >= WARM:
		_warm = -1.0
		set_process(false)
	_show()
