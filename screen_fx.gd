class_name ScreenFX
extends CanvasLayer

const SHADER =  preload("res://resources/fx/shaders/screen_vitals.gdshader")
const EASE =  8.0
const EYE_LOSS_IN =  1.6
const ZOMBIE_KEEP =  ["flash", "death", "speed"]

var player: Player
var echo: ScreenEcho
var _rect: ColorRect
var _mat: ShaderMaterial
var _t =  0.0
var _vals: Dictionary = {}
var _gone =  Vector2.ZERO
var _lid =  Vector2.ZERO


func _ready() -> void :
	layer = 80
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)
	if player != null and player.camera != null and RenderingServer.get_rendering_device() != null:
		echo = ScreenEcho.new()
		var comp =  player.camera.compositor if player.camera.compositor != null else Compositor.new()
		var effects =  comp.compositor_effects
		effects.append(echo)
		comp.compositor_effects = effects
		player.camera.compositor = comp


func _process(dt: float) -> void :
	_t += dt
	var v: PlayerVitals = player.vitals if player != null else null
	var live =  v != null and player.camera != null and player.camera.current
	var s =  GameSettings.fx_strength
	var want =  {
		"flash": _ch(live, "flash", v.flash if live else 0.0, s), 
		"concussion": _ch(live, "concussion", v.concussion() if live else 0.0, s), 
		"dizziness": _ch(live, "dizziness", v.dizzy_level() if live else 0.0, s), 
		"hypoxia": _ch(live, "hypoxia", maxf(v.hypoxia, v.breath_blur()) if live else 0.0, s), 
		"pulse": _ch(live, "heartbeat", v.pulse() if live else 0.0, s), 
		"knockout": _ch(live, "knockout", v.knockout() if live else 0.0, 1.0), 
		"death": _ch(live, "death", v.dying() if live else 0.0, 1.0), 
		"photophobia": _ch(live, "echo", v.brain_level() if live else 0.0, s), 
		"echo": _ch(live, "echo", v.brain_level() if live else 0.0, s), 
		"speed": player.boost_k() if live else 0.0, 
	}
	var zombie =  live and player.zombie
	if zombie:
		for key in want:
			if not ZOMBIE_KEEP.has(key):
				want[key] = 0.0
	var any =  0.0
	for key in want:
		var target: float = want[key]
		var now: float = _vals.get(key, 0.0)
		if key == "flash" or key == "pulse" or key == "knockout":
			now = target
		else:
			now = lerpf(now, target, 1.0 - exp( - EASE * dt))
			if absf(now - target) < 0.001:
				now = target
		_vals[key] = now
		if key != "echo":
			_mat.set_shader_parameter(key, now)
		any = maxf(any, now)
	var eyes_on =  live and not zombie and GameSettings.fx_on("eyes")
	var eye_damage: Vector2 = v.eye_hurt() if eyes_on else Vector2.ZERO
	var eye_blood: Vector2 = v.eye_blood if eyes_on else Vector2.ZERO
	var lost: Vector2 = v.eye_lost if eyes_on else Vector2.ZERO
	for side in 2:
		_gone[side] = move_toward(_gone[side], lost[side], EYE_LOSS_IN * dt) if lost[side] > _gone[side] else lost[side]
	_tick_lids(eye_damage, v.beat if eyes_on else 0.0)
	_mat.set_shader_parameter("eye_damage", eye_damage)
	_mat.set_shader_parameter("eye_blood", eye_blood)
	_mat.set_shader_parameter("eye_gone", _gone)
	_mat.set_shader_parameter("eye_lid", _lid)
	if eyes_on and player.avatar != null:
		_mat.set_shader_parameter("nose_color", player.avatar.appearance.get("skin_color", Color(0.84, 0.67, 0.56)))
	any = maxf(any, maxf(eye_damage.x, eye_damage.y))
	any = maxf(any, maxf(eye_blood.x, eye_blood.y))
	any = maxf(any, maxf(_gone.x, _gone.y))
	_mat.set_shader_parameter("fx_time", _t)
	_rect.visible = any > 0.002
	if echo != null:
		echo.strength = float(_vals.get("echo", 0.0))
		echo.frame_dt = dt


func _tick_lids(hurt: Vector2, beat: float) -> void :
	for side in 2:
		var h =  hurt[side] * (1.0 - _gone[side])
		_lid[side] = 0.0 if h < 0.05 else clampf(0.08 + h * h * 0.45 + beat * 0.08 * h, 0.0, 1.0)


func _ch(live: bool, key: String, value: float, scale: float) -> float:
	if not live or not GameSettings.fx_on(key):
		return 0.0
	return clampf(value * scale, 0.0, 1.0)
