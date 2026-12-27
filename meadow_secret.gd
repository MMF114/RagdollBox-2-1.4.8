class_name MeadowSecret
extends Node

enum Op{BEGIN, RISE, MOVE, CAUGHT, END}
enum State{IDLE, DARK, HUNT, CAUGHT}

const DIR =  "res://resources/world/secret/"
const MAP =  "meadow"
const STONE =  Vector3(-45.0, 0.2, -35.0)
const STONE_NEAR =  1.5
const BUTTON_Y =  0.36
const DARK_TIME =  3.0
const BODY_AT =  3.2
const EYE_AT =  4.2
const EYE_OPEN =  2.4
const EYE_FAR =  2400.0
const EYE_FAR_K =  0.72
const EYE_WIDE =  deg_to_rad(92.0)
const EYE_ASPECT =  1500.0 / 850.0
const RISE_AT =  Vector2(14.0, 18.0)
const RISE_DIST =  Vector2(24.0, 32.0)
const RISE_TRIES =  14
const RISE_ARC =  deg_to_rad(75.0)
const WAKE =  2.2
const CAUGHT_HOLD =  10.0
const LIGHT_BACK =  4.0
const COOLDOWN =  45.0
const SEND_EVERY =  2
const EDGE =  112.0
const AMBIENT =  Color(0.34, 0.26, 0.3)
const AMBIENT_ENERGY =  0.13

static var current: MeadowSecret

var main: Node3D
var button: SecretButton
var stalker: FleshStalker
var state =  State.IDLE
var victim =  0
var t =  0.0
var dark =  0.0
var scare: SecretScare

var _rise_t =  0.0
var _wake_t =  0.0
var _end_t =  0.0
var _cool =  0.0
var _seq =  0
var _got_seq =  -1
var _tick =  0
var _env: Environment
var _sun: DirectionalLight3D
var _base =  {}
var _eye: MeshInstance3D
var _eye_mat: ShaderMaterial
var _eye_dir =  Vector3.UP
var _gaze =  Vector2.ZERO
var _gaze_to =  Vector2.ZERO
var _gaze_t =  0.0
var _blink =  0.0
var _blink_t =  0.0
var _rage =  0.0
var _backdrops: Array[MapBackdrop] = []


static func setup(world: Node3D, map_id: String, map: Dictionary) -> MeadowSecret:
	if map_id != MAP:
		return null
	var xf =  button_xf(map)
	if xf == Transform3D():
		return null
	var s =  MeadowSecret.new()
	s.name = "MeadowSecret"
	s.main = world
	s.button = SecretButton.new()
	s.button.transform = xf
	s.button.pressed.connect(s.press)
	world.add_child(s.button)
	world.add_child(s)
	return s


static func button_xf(map: Dictionary) -> Transform3D:
	var radians =  map.has("version") or map.has("exportedAt")
	var objects: Array = map.get("objects") if map.get("objects") is Array else []
	for obj in objects:
		if not (obj is Dictionary) or str((obj as Dictionary).get("type", "")) != "box":
			continue
		var at =  MapBuilder.vec3_of(obj.get("position"), Vector3.ZERO)
		if at.distance_to(STONE) > STONE_NEAR:
			continue
		var b =  MapBuilder.read_basis(obj, radians)
		var half =  MapBuilder.vec3_of(obj.get("scale"), Vector3.ONE).abs() * 0.5
		var away =  (STONE - MapBuilder.spawn_of(map)) * Vector3(1.0, 0.0, 1.0)
		away = away.normalized()
		var best =  - INF
		var n =  Vector3.ZERO
		var reach =  0.0
		for a: int in [0, 2]:
			for sg: float in [-1.0, 1.0]:
				var v: Vector3 = b[a] * sg
				var score =  v.dot(away) - absf(v.y)
				if score > best:
					best = score
					n = v
					reach = half[a]
		var up =  (Vector3.UP - n * n.y).normalized()
		var p =  at + n * (reach + SecretButton.depth() * 0.5)
		p += up * ((BUTTON_Y - p.y) / maxf(up.y, 0.2))
		return Transform3D(Basis(up.cross(n).normalized(), up, n), p)
	return Transform3D()


func _ready() -> void :
	current = self
	process_priority = 20
	if Net.is_client():
		Net.on(Net.Msg.SECRET, _on_net)
	if Net.active():
		Net.events.peer_ready.connect(_on_peer_ready)
	_env = (main.get_node("Environment") as WorldEnvironment).environment if main.has_node("Environment") else null
	_sun = main.get_node_or_null("Sun") as DirectionalLight3D


func _exit_tree() -> void :
	if current == self:
		current = null
	if Net.events != null and Net.events.peer_ready.is_connected(_on_peer_ready):
		Net.events.peer_ready.disconnect(_on_peer_ready)


func active() -> bool:
	return state != State.IDLE


func press(by: Player) -> void :
	if Net.is_client() or state != State.IDLE or _cool > 0.0 or Match.active() or dark > 0.0:
		return
	_begin(by.peer if Net.active() and by.role == Player.Role.REMOTE else 1, 0.0)
	_send(_begin_msg())


func _begin(peer: int, since: float) -> void :
	victim = peer
	t = since
	state = State.DARK
	_rise_t = randf_range(RISE_AT.x, RISE_AT.y)
	button.push()
	if Net.dedicated:
		return
	if mine():
		Achievements.secret_seen()
	_remember()


func _player() -> Player:
	if not Net.active():
		return main.get("player") as Player
	return NetPlayers.current.player_of(victim) if is_instance_valid(NetPlayers.current) else null


func _prey() -> Node3D:
	var p =  _player()
	if p != null and p.role == Player.Role.LOCAL and Possession.live() and is_instance_valid(Possession.current.npc):
		return Possession.current.npc
	return p


func mine() -> bool:
	return not Net.dedicated and victim == (Net.local_id() if Net.active() else 1)


func _physics_process(dt: float) -> void :
	_cool = maxf(0.0, _cool - dt)
	if button != null and button.visible == Match.on:
		button.set_shown( not Match.on)
	if state == State.IDLE:
		return
	t += dt
	if Net.is_client():
		return
	var prey =  _prey()
	if prey == null or Match.active():
		if state != State.CAUGHT or _end_t < CAUGHT_HOLD - 1.0:
			_finish()
			_send(_op_msg(Op.END))
		return
	match state:
		State.DARK:
			if t >= _rise_t:
				var at =  _rise_point(prey)
				_rise(at)
				_send(_rise_msg(at))
		State.HUNT:
			stalker.prey = prey
			_wake_t -= dt
			if _wake_t <= 0.0:
				stalker.awake = true
			_tick += 1
			if Net.is_host() and _tick % SEND_EVERY == 0:
				_send(_move_msg(), false)
			if stalker.awake and stalker.touching(prey):
				_caught()
				_send(_op_msg(Op.CAUGHT))
		State.CAUGHT:
			_end_t -= dt
			if _end_t <= 0.0:
				_finish()
				_send(_op_msg(Op.END))


func _rise_point(prey: Node3D) -> Vector3:
	var feet =  Bodies.feet(prey)
	var view =  Bodies.view(prey)
	var back =  atan2( - view.z, - view.x) if Vector2(view.x, view.z).length() > 0.05 else randf() * TAU
	var space =  main.get_world_3d().direct_space_state
	var best =  feet + Vector3(cos(back), 0.0, sin(back)) * RISE_DIST.x
	best.y = 0.05
	for i in RISE_TRIES:
		var ang =  back + randf_range( - RISE_ARC, RISE_ARC)
		var at =  feet + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(RISE_DIST.x, RISE_DIST.y)
		at.x = clampf(at.x, - EDGE, EDGE)
		at.z = clampf(at.z, - EDGE, EDGE)
		var from =  Vector3(at.x, maxf(feet.y, 0.0) + 14.0, at.z)
		var q =  PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (from.y + 20.0), 1)
		var hit =  space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.8 or not (hit.collider is StaticBody3D):
			continue
		best = hit.position
		if Vector2(best.x - feet.x, best.z - feet.z).length() >= RISE_DIST.x * 0.6:
			break
	return best


func _body() -> void :
	if stalker != null and is_instance_valid(stalker):
		return
	stalker = FleshStalker.new()
	stalker.authority = not Net.is_client()
	stalker.process_mode = Node.PROCESS_MODE_DISABLED if Net.dedicated else Node.PROCESS_MODE_INHERIT
	main.add_child(stalker)
	stalker.visible = false
	stalker.hush()
	stalker.set_physics_process(false)
	stalker.global_position = Vector3(0.0, -60.0, 0.0)


func _rise(at: Vector3) -> void :
	_body()
	state = State.HUNT
	_wake_t = WAKE
	stalker.process_mode = Node.PROCESS_MODE_INHERIT
	stalker.set_physics_process(true)
	stalker.global_position = at
	stalker.net_at = at
	stalker.reset_physics_interpolation()
	stalker.visible = true
	stalker.prey = _prey()
	if stalker.prey != null:
		stalker.face_to(Bodies.feet(stalker.prey))
	stalker.net_yaw = stalker.yaw
	stalker.howl()


func _caught() -> void :
	state = State.CAUGHT
	_end_t = CAUGHT_HOLD
	if stalker != null:
		stalker.set_physics_process(false)
		stalker.awake = false
	if mine() and scare == null:
		scare = SecretScare.start(main, stalker)


func _finish() -> void :
	state = State.IDLE
	victim = 0
	_cool = COOLDOWN
	_got_seq = -1
	if stalker != null and is_instance_valid(stalker):
		stalker.queue_free()
	stalker = null


func _process(dt: float) -> void :
	if Net.dedicated:
		return
	if state == State.IDLE:
		if dark > 0.0:
			dark = maxf(0.0, dark - dt / LIGHT_BACK)
			_shade()
			_look(dt)
			if dark <= 0.0:
				_restore()
		return
	dark = clampf(t / DARK_TIME, 0.0, 1.0)
	_shade()
	if t >= BODY_AT:
		_body()
	_look(dt)


func _remember() -> void :
	if not _base.is_empty() or _env == null:
		return
	_base = {"sky": _env.background_energy_multiplier, "amb": _env.ambient_light_color, "amb_e": _env.ambient_light_energy, 
		"amb_sky": _env.ambient_light_sky_contribution, "fog": _env.fog_light_color, "fog_e": _env.fog_light_energy, 
		"scatter": _env.fog_sun_scatter, "sun": _sun.light_energy if _sun != null else 0.0, 
		"shadow": _sun.shadow_enabled if _sun != null else false, 
		"gi": _env.sdfgi_energy}
	_eye_dir = _sun.global_basis.z.normalized() if _sun != null else Vector3(0.0, 0.6, -0.8)
	_backdrops.clear()
	for n in main.find_children("*", "MapBackdrop", true, false):
		_backdrops.append(n as MapBackdrop)


func _shade() -> void :
	if _base.is_empty() or _env == null:
		return
	var k =  smoothstep(0.0, 1.0, dark)
	var w =  1.0 - k
	_env.background_energy_multiplier = float(_base.sky) * w
	_env.ambient_light_color = (_base.amb as Color).lerp(AMBIENT, k)
	_env.ambient_light_energy = lerpf(float(_base.amb_e), AMBIENT_ENERGY, k)
	_env.ambient_light_sky_contribution = float(_base.amb_sky) * w
	_env.fog_light_color = (_base.fog as Color).lerp(Color.BLACK, k)
	_env.fog_light_energy = float(_base.fog_e) * w
	_env.fog_sun_scatter = float(_base.scatter) * w
	_env.sdfgi_energy = float(_base.gi) * w
	if _sun != null:
		_sun.light_energy = float(_base.sun) * w
		_sun.shadow_enabled = bool(_base.shadow) and w > 0.02
	for b in _backdrops:
		if is_instance_valid(b):
			b.dim(k)
	if Ambience.current != null and is_instance_valid(Ambience.current):
		Ambience.current.hush = k


func _restore() -> void :
	dark = 0.0
	_shade()
	_base.clear()
	if _eye != null:
		_eye.queue_free()
		_eye = null


func _look(dt: float) -> void :
	var cam =  get_viewport().get_camera_3d()
	if cam == null or (t < EYE_AT and state != State.IDLE):
		return
	if _eye == null:
		_make_eye()
	var far =  minf(EYE_FAR, cam.far * EYE_FAR_K)
	var wide =  2.0 * far * tan(EYE_WIDE * 0.5)
	var at =  cam.global_position + _eye_dir * far
	var side =  Vector3.UP.cross( - _eye_dir).normalized()
	_eye.global_transform = Transform3D(Basis(side * wide, ( - _eye_dir).cross(side) * wide / EYE_ASPECT, - _eye_dir), at)
	var age =  t - EYE_AT
	var open =  smoothstep(0.0, EYE_OPEN, age)
	if age < EYE_OPEN:
		open = minf(open, 0.16 + 0.1 * sin(age * 9.0)) if age < EYE_OPEN * 0.45 else open
	_blink_t -= dt
	if _blink_t <= 0.0 and age > EYE_OPEN:
		_blink_t = randf_range(2.4, 6.5)
		_blink = 1.0
	_blink = maxf(0.0, _blink - dt / 0.26)
	var lid =  sin(_blink * PI)
	_gaze_t -= dt
	if _gaze_t <= 0.0:
		_gaze_t = randf_range(0.12, 0.9)
		var most =  0.035 if state == State.HUNT else 0.075
		_gaze_to = Vector2(randf_range( - most, most) * 1.5, randf_range( - most * 0.4, most * 0.5))
	_gaze = _gaze.lerp(_gaze_to, 1.0 - exp(-22.0 * dt))
	_rage = move_toward(_rage, 1.0 if state == State.HUNT or state == State.CAUGHT else 0.0, dt / 1.2)
	_eye_mat.set_shader_parameter("shut", maxf(1.0 - open, lid))
	_eye_mat.set_shader_parameter("gaze", _gaze)
	_eye_mat.set_shader_parameter("rage", _rage)
	_eye_mat.set_shader_parameter("dilate", clampf(0.25 + 0.08 * sin(t * 1.7) + 0.6 * _rage, 0.0, 1.0))
	_eye_mat.set_shader_parameter("fade", smoothstep(0.0, 1.2, age) * (dark if state == State.IDLE else 1.0))


func _make_eye() -> void :
	_eye = MeshInstance3D.new()
	_eye.name = "SkyEye"
	_eye.mesh = QuadMesh.new()
	_eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_eye.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_eye.extra_cull_margin = 16384.0
	_eye_mat = ShaderMaterial.new()
	_eye_mat.shader = load(DIR + "sky_eye.gdshader")
	_eye_mat.set_shader_parameter("lids", load(DIR + "eye_lids.png"))
	_eye_mat.set_shader_parameter("iris", load(DIR + "eye_iris.png"))
	_eye.material_override = _eye_mat
	main.add_child(_eye)


func _send(bytes: PackedByteArray, reliable =  true) -> void :
	if Net.is_host():
		Net.send_all(bytes, reliable)


func _op_msg(op: Op) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.SECRET)
	w.u8(op)
	return w.bytes()


func _begin_msg() -> PackedByteArray:
	if state == State.IDLE:
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.SECRET)
	w.u8(Op.BEGIN)
	w.u32(victim)
	w.u16(clampi(roundi(t * 10.0), 0, 65535))
	return w.bytes()


func _rise_msg(at: Vector3) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.SECRET)
	w.u8(Op.RISE)
	w.pos(at)
	return w.bytes()


func _move_msg() -> PackedByteArray:
	_seq = (_seq + 1) & 65535
	var w =  NetWriter.new(Net.Msg.SECRET)
	w.u8(Op.MOVE)
	w.u16(_seq)
	w.pos(stalker.global_position)
	w.angle(stalker.yaw)
	w.boolean(stalker.awake)
	return w.bytes()


func _on_peer_ready(peer: int) -> void :
	if not Net.is_host() or state == State.IDLE:
		return
	Net.join_push(peer, _begin_msg)
	if state == State.HUNT:
		Net.join_push(peer, func() -> PackedByteArray:
			return _rise_msg(stalker.global_position) if is_instance_valid(stalker) else PackedByteArray())


func _on_net(_from: int, r: NetReader) -> void :
	match r.u8():
		Op.BEGIN:
			var peer =  r.u32()
			var since =  float(r.u16()) / 10.0
			if r.ok:
				_begin(peer, since)
		Op.RISE:
			var at =  r.pos()
			if r.ok and state != State.IDLE:
				_rise(at)
		Op.MOVE:
			var seq =  r.u16()
			var at =  r.pos()
			var ang =  r.angle()
			var up =  r.boolean()
			if not r.ok or state != State.HUNT or stalker == null:
				return
			if _got_seq >= 0 and ((seq - _got_seq) & 65535) > 32767:
				return
			_got_seq = seq
			stalker.net_at = at
			stalker.net_yaw = ang
			stalker.net_awake = up
		Op.CAUGHT:
			if r.ok and state != State.IDLE:
				_caught()
		Op.END:
			if state != State.IDLE:
				_finish()
