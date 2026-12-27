class_name FleshStalker
extends CharacterBody3D

const DIR =  "res://resources/world/secret/"
const SCREAMS =  5
const SPEED =  17.0
const SPEED_MAX =  32.0
const SPEED_UP =  1.1
const TURN =  14.0
const GRAVITY =  22.0
const RADIUS =  0.28
const HEIGHT =  1.7
const CATCH =  1.15
const CATCH_CAR =  2.6
const RISE =  1.7
const STUCK_AFTER =  0.35
const GHOST_TIME =  1.4
const RUN_PACE =  5.2
const RUN_RATE_MAX =  3.6
const HEAD_SIZE =  Vector2(0.5, 0.56)
const HEAD_LIFT =  Vector3(0.0, 0.02, 0.03)
const GLOW_RANGE =  4.5
const GLOW =  1.0
const TWITCH =  0.09
const INTERP =  14.0
const CARVES =  [["pelvis", 2], ["waist", 2], ["chestL", 3], ["chestU", 3], ["uarmL", 1], ["uarmR", 1], ["farmL", 1], ["farmR", 1], 
	["thighL", 2], ["thighR", 2], ["shinL", 1], ["shinR", 1]]
const CARVE_FORCE =  0.75

var authority =  true
var prey: Node3D
var awake =  false
var yaw =  0.0
var speed =  SPEED
var avatar: PlayerAvatar
var net_at =  Vector3.ZERO
var net_yaw =  0.0
var net_awake =  false

var _head: ShaderMaterial
var _quad: MeshInstance3D
var _glow: OmniLight3D
var _voice: AudioStreamPlayer3D
var _last_scream =  -1
var _clock =  0.0
var _burst =  0.0
var _twitch_t =  0.0
var _stuck =  0.0
var _ghost =  0.0
var _vy =  0.0
var _clip =  ""
var _pace =  0.0
var _seen =  Vector3.INF
var _on =  false


func _init() -> void :
	name = "FleshStalker"
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(58.0)
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	var cs =  CollisionShape3D.new()
	var cap =  CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	cs.shape = cap
	cs.position.y = HEIGHT * 0.5 + 0.02
	add_child(cs)


func _ready() -> void :
	if Net.dedicated:
		return
	avatar = build_body(self)
	_quad = avatar.get_meta("mosaic") as MeshInstance3D
	_head = _quad.material_override as ShaderMaterial
	_glow = avatar.get_meta("glow") as OmniLight3D
	play("zombie_idle_l", 0.6)
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = Audio.bus_of("shout")
	_voice.unit_size = 14.0
	_voice.max_db = 3.0
	_voice.max_distance = 400.0
	_voice.attenuation_filter_cutoff_hz = 20500.0
	_voice.position.y = 1.6
	add_child(_voice)
	_voice.finished.connect(_scream)


static func build_body(parent: Node) -> PlayerAvatar:
	var body =  PlayerAvatar.new()
	body.appearance = Appearance.DEFAULT.duplicate()
	body.rotation.y = PI
	parent.add_child(body)
	var n =  0
	for part in DollGeometry.PARTS:
		n += 1
		var mi =  body.part(part)
		if mi == null:
			continue
		if part == "head":
			mi.visible = false
			continue
		var spec: Dictionary = DollGeometry.PARTS[part]
		var box: Vector3 = spec.size
		var along =  Vector3.ZERO
		along[(box.max_axis_index())] = 1.0
		if part in ["pelvis", "waist", "chestL", "chestU", "neck"]:
			along = Vector3.UP
		var mat =  ShaderMaterial.new()
		mat.shader = load(DIR + "flesh.gdshader")
		mat.set_shader_parameter("half_size", box * 0.5)
		mat.set_shader_parameter("along", along)
		mat.set_shader_parameter("seed", float(n) * 1.37)
		mat.set_shader_parameter("lump", 0.05 * minf(box.x, minf(box.y, box.z)) + 0.008)
		mi.material_override = mat
	var rng =  RandomNumberGenerator.new()
	rng.seed = 4407
	for row: Array in CARVES:
		var mi =  body.part(str(row[0]))
		if mi == null:
			continue
		for i in int(row[1]):
			var dir =  Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 0.5), rng.randf_range(-1.0, 1.0)).normalized()
			body.gore.blast(str(row[0]), mi.global_position + dir * 0.1, dir, CARVE_FORCE, rng.randi() & 2147483647)
	var quad =  MeshInstance3D.new()
	quad.name = "Mosaic"
	var qm =  QuadMesh.new()
	qm.size = HEAD_SIZE
	quad.mesh = qm
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var face =  ShaderMaterial.new()
	face.shader = load(DIR + "mosaic.gdshader")
	quad.material_override = face
	var head =  body.part("head")
	head.get_parent().add_child(quad)
	quad.position = head.position + HEAD_LIFT
	body.set_meta("mosaic", quad)
	var glow =  OmniLight3D.new()
	glow.omni_range = GLOW_RANGE
	glow.light_energy = GLOW
	glow.shadow_enabled = false
	glow.position = quad.position + Vector3(0.0, -0.02, 0.28)
	head.get_parent().add_child(glow)
	body.set_meta("glow", glow)
	return body


static func scream(i: int) -> AudioStream:
	return load(DIR + "scream_%d.ogg" % clampi(i, 1, SCREAMS)) as AudioStream


func howl() -> void :
	_on = true
	_scream()


func _scream() -> void :
	if not _on or _voice == null or not is_inside_tree():
		return
	var i =  randi_range(1, SCREAMS)
	if i == _last_scream:
		i = i % SCREAMS + 1
	_last_scream = i
	_voice.stream = scream(i)
	_voice.volume_db = 4.0
	_voice.play()


func hush() -> void :
	_on = false
	if _voice != null:
		_voice.stop()


func play(clip: String, rate: float) -> void :
	if avatar == null or avatar.anim == null or not avatar.anim.has_animation(clip):
		return
	if _clip != clip:
		_clip = clip
		avatar.anim.play(clip, 0.12)
	avatar.anim.speed_scale = rate


func face_to(at: Vector3) -> void :
	var d =  at - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		yaw = atan2( - d.x, - d.z)
		rotation.y = yaw


func touching(body: Node3D) -> bool:
	if body == null or not is_instance_valid(body):
		return false
	var car =  Bodies.car_of(body)
	var reach =  CATCH_CAR if car != null else CATCH
	var feet =  Bodies.feet(body)
	var d =  feet - global_position
	return Vector2(d.x, d.z).length() <= reach and d.y < 2.1 and d.y > -2.1


func _physics_process(dt: float) -> void :
	if not authority:
		global_position = global_position.lerp(net_at, 1.0 - exp( - INTERP * dt))
		yaw = lerp_angle(yaw, net_yaw, 1.0 - exp( - INTERP * dt))
		rotation.y = yaw
		awake = net_awake
		return
	if prey == null or not is_instance_valid(prey):
		return
	if not awake:
		face_to(Bodies.feet(prey))
		return
	_chase(dt)


func _chase(dt: float) -> void :
	speed = minf(SPEED_MAX, speed + SPEED_UP * dt)
	var feet =  Bodies.feet(prey)
	var to =  feet - global_position
	var flat =  Vector3(to.x, 0.0, to.z)
	var gap =  flat.length()
	if gap > 0.05:
		yaw = lerp_angle(yaw, atan2( - flat.x, - flat.z), 1.0 - exp( - TURN * dt))
		rotation.y = yaw
	if _ghost <= 0.0 and (absf(to.y) > RISE and gap < 6.0 or global_position.y < feet.y - 12.0):
		_ghost = GHOST_TIME
	if _ghost > 0.0:
		_ghost -= dt
		_burst = 1.0
		collision_mask = 0
		_vy = 0.0
		var step =  minf(speed * dt, maxf(0.0, to.length() - 0.4))
		global_position += to.normalized() * step
		return
	collision_mask = 1
	_vy = -1.0 if is_on_floor() else _vy - GRAVITY * dt
	var dir =  flat / maxf(gap, 0.01)
	velocity = dir * minf(speed, gap / maxf(dt, 0.001)) + Vector3.UP * _vy
	var was =  global_position
	move_and_slide()
	var made =  (global_position - was).dot(dir)
	if gap > CATCH and made < speed * dt * 0.3:
		_stuck += dt
		if _stuck > STUCK_AFTER:
			_stuck = 0.0
			_ghost = GHOST_TIME
	else:
		_stuck = maxf(0.0, _stuck - dt * 2.0)


func _process(dt: float) -> void :
	_clock += dt
	if avatar == null:
		return
	_burst = maxf(0.0, _burst - dt * 2.5)
	_head.set_shader_parameter("clock", fposmod(_clock, 600.0))
	_twitch_t -= dt
	if _twitch_t <= 0.0:
		_twitch_t = TWITCH * randf_range(0.5, 2.2)
		if randf() < 0.22:
			_burst = maxf(_burst, randf_range(0.2, 0.8))
		var jerk =  0.035 if awake else 0.06
		avatar.position = Vector3(randf_range( - jerk, jerk), 0.0, randf_range( - jerk, jerk)) if randf() < 0.45 else Vector3.ZERO
		avatar.rotation = Vector3(0.0, PI + (randf_range(-0.35, 0.35) if randf() < 0.3 else 0.0), randf_range(-0.12, 0.12) if randf() < 0.25 else 0.0)
		_glow.light_color = Color.from_hsv(randf(), randf_range(0.15, 0.55), 1.0)
		_glow.light_energy = GLOW * randf_range(0.6, 1.3)
	_head.set_shader_parameter("burst", _burst)
	if _seen == Vector3.INF:
		_seen = global_position
	var v =  global_position - _seen
	_seen = global_position
	var now =  Vector2(v.x, v.z).length() / maxf(dt, 0.0001)
	_pace = lerpf(_pace, minf(now, SPEED_MAX), 1.0 - exp(-8.0 * dt))
	if awake:
		play("run", clampf(_pace / RUN_PACE, 1.4, RUN_RATE_MAX))
	else:
		play("zombie_idle_l", randf_range(0.2, 1.6) if randf() < 0.1 else avatar.anim.speed_scale)
