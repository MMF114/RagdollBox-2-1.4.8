class_name SecretScare
extends CanvasLayer

const DIR =  "res://resources/world/secret/"
const LAYER =  117
const LOUDEST =  2
const VOLUME_DB =  6.0
const FOV =  72.0
const FAR_FROM =  2.4
const NEAR_TO =  0.47
const RUSH =  0.17
const LUNGE_EVERY =  Vector2(0.45, 1.0)
const LUNGE_FROM =  0.95
const LUNGE_TIME =  0.1
const VIEW_SCALE =  0.75
const CHAT_AT =  1.7
const CHAT_GROW_AT =  3.4
const CHAT_FROM =  0.15
const CHAT_TO =  0.006
const QUIT_AT =  7.6
const REDS =  ["e80014", "ff1420", "d00010", "ff0a0a", "c2000e"]
const NOBODY =  "???"
const LINES =  [
	"IT SEES YOU", "YOU PRESSED THE BUTTON", "WHY DID YOU PRESS IT", "THE SUN IS NOT COMING BACK", "I HAVE NO FACE", 
	"GIVE ME YOUR FACE", "YOU CANNOT LEAVE", "NO ONE IS COMING", "DO NOT LOOK AT THE EYE", "THE EYE IS OPEN", "IT IS BEHIND YOU", 
	"TURN AROUND", "LET ME IN", "LET ME OUT", "YOU LET IT OUT", "MY SKIN IS GONE", "IT HURTS IT HURTS IT HURTS", "I CAN HEAR YOU BREATHING", 
	"RUN RUN RUN RUN RUN RUN", "THIS IS NOT A GAME ANYMORE", "IT KNOWS WHERE YOU ARE", "WE ARE ALL STILL SCREAMING", 
	"DO YOU HEAR IT TOO", "IT IS WEARING US", "THERE IS NOTHING UNDER THE COLORS", "IT IS ALREADY IN THE ROOM", 
]

static var dry =  false

var t =  0.0
var done =  false
var chat: ChatBox
var said =  0

var _main: Node
var _vp: SubViewport
var _cam: Camera3D
var _body: PlayerAvatar
var _quad: MeshInstance3D
var _face: ShaderMaterial
var _lamp: OmniLight3D
var _post: ShaderMaterial
var _voice: AudioStreamPlayer
var _lunge_t =  0.0
var _lunge =  1.0
var _shake =  Vector3.ZERO
var _next_line =  0.0


static func start(main: Node, stalker: FleshStalker) -> SecretScare:
	var s =  SecretScare.new()
	s.name = "SecretScare"
	s._main = main
	if stalker != null and is_instance_valid(stalker):
		stalker.hush()
		stalker.set_process(false)
		s._body = stalker.avatar
	main.add_child(s)
	return s


func _ready() -> void :
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	_take_input()
	var black =  ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)
	_stage()
	var pic =  TextureRect.new()
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture = _vp.get_texture()
	add_child(pic)
	var post =  ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = load(DIR + "scare.gdshader")
	post.material = _post
	add_child(post)
	_voice = AudioStreamPlayer.new()
	_voice.stream = FleshStalker.scream(LOUDEST)
	_voice.bus = Audio.bus_of("shout")
	_voice.volume_db = VOLUME_DB
	add_child(_voice)
	_voice.play()
	_pose()


func _take_input() -> void :
	var p =  _main.get("player") as Player
	if p != null and is_instance_valid(p):
		p.set_mouse_captured(false)
		p.input_enabled = false
	if not TouchInput.active and not BackgroundRun.active():
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _stage() -> void :
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	var env =  Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.1, 0.08)
	env.ambient_light_energy = 0.25
	env.glow_enabled = true
	env.glow_hdr_threshold = 0.95
	env.glow_intensity = 0.5
	var we =  WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.02
	_cam.far = 20.0
	_cam.position = Vector3(0.0, 1.6, 0.0)
	_vp.add_child(_cam)
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 5.0
	_lamp.position = Vector3(0.25, 2.1, 0.1)
	_vp.add_child(_lamp)
	if _body != null and is_instance_valid(_body):
		_body.reparent(_vp, false)
		_body.visible = true
	else:
		_body = FleshStalker.build_body(_vp)
	_body.rotation = Vector3.ZERO
	_body.position = Vector3(0.0, 0.0, - FAR_FROM)
	_quad = _body.get_meta("mosaic") as MeshInstance3D
	_face = _quad.material_override as ShaderMaterial
	_body.anim.play("zgrab_push_z")
	_body.anim.speed_scale = 2.2
	_body.process_mode = Node.PROCESS_MODE_ALWAYS


func _pose() -> void :
	var size =  Vector2i((get_viewport().get_visible_rect().size * VIEW_SCALE).max(Vector2(64, 64)))
	if _vp.size != size:
		_vp.size = size
	var d =  lerpf(FAR_FROM, NEAR_TO, pow(clampf(t / RUSH, 0.0, 1.0), 2.4))
	if t > RUSH:
		d = lerpf(LUNGE_FROM, NEAR_TO, pow(_lunge, 1.6))
	var want =  _cam.position + Vector3(_shake.x, _shake.y, - d)
	_body.global_position += want - _quad.global_position
	_cam.rotation = Vector3(_shake.y * 0.35, _shake.x * 0.35, _shake.z)


func _process(dt: float) -> void :
	if done:
		return
	dt = minf(dt, 0.1)
	t += dt
	_lunge_t -= dt
	_lunge = minf(1.0, _lunge + dt / LUNGE_TIME)
	if _lunge_t <= 0.0 and t > RUSH:
		if t > 0.8:
			_lunge = 0.0
		_lunge_t = randf_range(LUNGE_EVERY.x, LUNGE_EVERY.y)
	var hard =  1.0 if t < 0.9 else 0.6
	_shake = Vector3(randf_range(-0.035, 0.035), randf_range(-0.03, 0.03), randf_range(-0.2, 0.2)) * hard
	_face.set_shader_parameter("clock", t * 1.6 + 3.0)
	_face.set_shader_parameter("burst", clampf(randf_range(-0.2, 0.8) + (1.0 - _lunge), 0.0, 1.0))
	_face.set_shader_parameter("gain", 1.15)
	_lamp.light_energy = randf_range(0.6, 4.2)
	_lamp.light_color = Color(1.0, 0.25, 0.18) if randf() < 0.65 else Color(0.85, 0.9, 1.0)
	_post.set_shader_parameter("clock", t)
	_post.set_shader_parameter("shock", clampf(maxf(1.0 - t / 0.7, 0.45 * (1.0 - _lunge)) + 0.25 * randf() * float(randf() < 0.15), 0.0, 1.0))
	_pose()
	if t >= CHAT_AT:
		_flood(dt)
	if t >= QUIT_AT:
		_quit()


func _flood(_dt: float) -> void :
	if chat == null:
		chat = _main.get("_chat") as ChatBox
		if chat == null or not is_instance_valid(chat):
			chat = ChatBox.new()
			chat.name = "ChatBox"
			_main.add_child(chat)
		chat.process_mode = Node.PROCESS_MODE_ALWAYS
		chat.layer = LAYER + 1
		chat.visible = true
		chat.possess()
		_next_line = t
	var k =  clampf((t - CHAT_AT) / (QUIT_AT - CHAT_AT), 0.0, 1.0)
	var n =  0
	while _next_line <= t and n < 8:
		_next_line += lerpf(CHAT_FROM, CHAT_TO, pow(k, 0.28))
		n += 1
		_say(k)
	_next_line = maxf(_next_line, t - 0.05)
	var full =  chat.get_viewport().get_visible_rect().size.y - 20.0
	var g =  smoothstep(CHAT_GROW_AT, QUIT_AT - 0.6, t)
	chat.possess_height(lerpf(chat.possess_min(), full, g))


func _say(k: float) -> void :
	said += 1
	var line: String = LINES[randi() % LINES.size()]
	if randf() < 0.18 + 0.4 * k:
		var one =  line
		for i in randi_range(1, 3):
			line += "  " + one
	var red: String = REDS[randi() % REDS.size()]
	chat.possessed_line("[outline_color=#000000e0][color=#%s][b]%s:[/b] %s[/color][/outline_color]" % [
		red, ChatBox._escape(_who()), line], (LINES[randi() % LINES.size()] as String).left(randi_range(4, 26)))


func _who() -> String:
	return NOBODY if Net.local_name in ["", "玩家"] else Net.local_name


func _input(event: InputEvent) -> void :
	if event is InputEventKey or event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag\
	or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func _quit() -> void :
	done = true
	if dry:
		return
	get_tree().quit()
