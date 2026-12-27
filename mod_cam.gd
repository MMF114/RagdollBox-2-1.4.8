class_name ModCam
extends Node

const SHADER =  preload("res://resources/fx/shaders/mod_screen.gdshader")
const BAR =  0.12
const BACK_MAX =  20.0
const SHOTS_MAX =  32
const FLOATS =  ["vignette", "blur", "desaturate", "letterbox", "noise", "scanlines", "distort", "sepia", "edge_blur"]
const LOOK_HZ =  15.0
const LOOK_MIN =  0.0015
const COLORS =  ["tint", "fade", "vignette_color"]
const OFFSET_MAX =  0.5
const OFFSET_DEG =  30.0

static var current: ModCam
static var pending: Array = []
static var fov_from =  0.0
static var fov_target =  0.0
static var fov_t =  1.0
static var fov_len =  0.0
static var slow_from =  1.0
static var slow_to =  1.0
static var slow_t0 =  0
static var slow_ramp =  0.0
static var slow_end =  0
static var slow_on =  false
static var looks =  {}
static var keys =  {}
static var offset_pos =  Vector3.ZERO
static var offset_rot =  Vector3.ZERO
static var offset_tau =  0.05
static var off_pos =  Vector3.ZERO
static var off_rot =  Vector3.ZERO

var cam: Camera3D
var mode =  ""
var spec =  {}
var third =  {}
var shots: Array = []
var shot_i =  0
var shot_t =  0.0
var blend =  1.0
var blend_len =  0.0
var from_xf =  Transform3D.IDENTITY
var from_fov =  70.0
var releasing =  false
var prev: Camera3D
var hidden_hud: Array = []
var locked =  false
var cut_screen =  false
var cut_skip =  false
var free =  {}
var look =  Vector2.ZERO
var _bank =  Vector2.ZERO
var _look_sent =  Vector2(INF, INF)
var _look_t =  0.0
var _keys_sent =  -1
var _move_sent =  Vector2.ZERO
var _lo: CanvasLayer
var _hi: CanvasLayer
var _fx: ColorRect
var _mat: ShaderMaterial
var _flash: ColorRect
var _fade: ColorRect
var _bars: Array[ColorRect] = []
var _now =  {"vignette": 0.0, "blur": 0.0, "desaturate": 0.0, "letterbox": 0.0, "noise": 0.0, "scanlines": 0.0, "distort": 0.0, "sepia": 0.0, "edge_blur": 0.0, 
	"tint": Color(1, 1, 1, 0), 
	"fade": Color(0, 0, 0, 0), "vignette_color": Color.BLACK}
var _from =  {}
var _to =  {}
var _st =  1.0
var _slen =  0.0
var _flash_t =  1.0
var _flash_len =  0.0
var _flash_c =  Color.WHITE


static func node() -> ModCam:
	if current != null and is_instance_valid(current) and current.is_inside_tree():
		return current
	if not ModScripts.live() or Net.dedicated:
		return null
	current = ModCam.new()
	current.name = "ModCam"
	ModScripts.world.add_child(current)
	return current


static func stop() -> void :
	if current != null and is_instance_valid(current):
		current.clear_all()
		current.queue_free()
	current = null
	pending.clear()
	looks.clear()
	keys.clear()
	fov_len = 0.0
	fov_t = 1.0
	GameSettings.fov_override = 0.0
	if slow_on:
		slow_on = false
		Engine.time_scale = 1.0
		AudioServer.playback_speed_scale = 1.0


func _ready() -> void :
	process_priority = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	cam = Camera3D.new()
	cam.name = "ModCamera"
	cam.near = 0.02
	cam.far = 4000.0
	add_child(cam)
	_lo = CanvasLayer.new()
	_lo.layer = 79
	add_child(_lo)
	_fx = ColorRect.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_fx.material = _mat
	_fx.visible = false
	_lo.add_child(_fx)
	_hi = CanvasLayer.new()
	_hi.layer = 92
	add_child(_hi)
	_fade = _rect(Color(0, 0, 0, 0))
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in 2:
		var b =  _rect(Color.BLACK)
		b.anchor_left = 0.0
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if i == 0 else 1.0
		b.anchor_bottom = 0.0 if i == 0 else 1.0
		_bars.append(b)
	_flash = _rect(Color(1, 1, 1, 0))
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)


func _rect(c: Color) -> ColorRect:
	var r =  ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	_hi.add_child(r)
	return r


static func apply(a: Array) -> void :
	var n =  node()
	if n == null or a.size() < 2:
		return
	var d: Dictionary = a[1] if a[1] is Dictionary else {}
	match str(a[0]):
		"set":
			n.begin(d)
		"third":
			n.third = {"distance": clampf(float(d.get("distance", 3.0)), 0.5, BACK_MAX), 
				"height": clampf(float(d.get("height", 0.3)), -2.0, 4.0), "side": clampf(float(d.get("side", 0.45)), -4.0, 4.0)}
			if n.mode == "" or n.mode == "third":
				n.mode = "third"
				n.take_over(float(d.get("time", 0.35)))
		"first":
			n.third = {}
			if n.mode == "third":
				n.release(float(d.get("time", 0.35)))
		"release":
			n.release(float(d.get("time", 0.6)))
		"cut":
			n.begin_cut(d)


func begin(d: Dictionary) -> void :
	var had =  mode == "set" and not free.is_empty() and cam.current and not releasing
	spec = d
	shots.clear()
	mode = "set"
	free = d.get("free_look", {}) if d.get("free_look") is Dictionary else {}
	if free.is_empty():
		_end_look()
	elif not had:
		look = Vector2(float(free.get("yaw0", 0.0)), float(free.get("pitch0", 0.0)))
		_bank = Vector2.ZERO
	look = _clamp_look(look)
	take_over(float(d.get("time", 0.6)))
	_hud( not d.has("hud") or bool(d.hud))
	_lock(bool(d.get("lock", false)))


func begin_cut(d: Dictionary) -> void :
	var list: Array = d.get("shots", []) if d.get("shots", []) is Array else []
	if list.is_empty():
		return
	_end_look()
	shots = list.slice(0, SHOTS_MAX)
	shot_i = 0
	shot_t = 0.0
	spec = shots[0] if shots[0] is Dictionary else {}
	mode = "cut"
	take_over(float(spec.get("time", 0.0)))
	_hud(bool(d.get("hud", false)))
	_lock(bool(d.get("lock", true)))
	cut_skip = bool(d.get("skip", true))
	cut_screen = bool(d.get("letterbox", true))
	if cut_screen:
		set_screen({"letterbox": 1.0, "time": 0.45})


func take_over(time: float) -> void :
	var vp =  get_viewport()
	var c =  vp.get_camera_3d() if vp != null else null
	if c != cam:
		prev = c
		if c != null:
			from_xf = c.global_transform
			from_fov = c.fov
	else:
		from_xf = cam.global_transform
		from_fov = cam.fov
	blend = 0.0 if time > 0.0 else 1.0
	blend_len = maxf(time, 0.0)
	releasing = false


func release(time: float) -> void :
	if mode == "" and not cam.current:
		return
	if mode == "cut" and cut_screen:
		set_screen({"letterbox": 0.0, "time": 0.45})
	mode = "third" if not third.is_empty() and mode != "third" else ""
	shots.clear()
	_end_look()
	if mode == "third":
		take_over(time)
		_hud(true)
		_lock(false)
		return
	releasing = true
	from_xf = cam.global_transform
	from_fov = cam.fov
	blend = 0.0 if time > 0.0 else 1.0
	blend_len = maxf(time, 0.0)


func _give_back() -> void :
	releasing = false
	mode = ""
	_end_look()
	var p =  ModNet.local_player()
	var back: Camera3D = prev if is_instance_valid(prev) and prev.is_inside_tree() and prev != cam else null
	if back == null and p != null:
		back = p.view_camera()
	if back != null:
		back.current = true
	cam.current = false
	_hud(true)
	_lock(false)


func clear_all() -> void :
	third = {}
	if mode != "" or cam.current:
		_give_back()
	set_screen({})


func _hud(on: bool) -> void :
	if on:
		for l: Variant in hidden_hud:
			if is_instance_valid(l):
				if l is TouchControls:
					(l as TouchControls).set_cam_lock(false)
				else:
					(l as CanvasLayer).visible = true
		hidden_hud.clear()
		return
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var l =  n as CanvasLayer
		if l.visible and (Bodycam.is_hud(l) or (l is TouchControls and free.is_empty())) and not hidden_hud.has(l):
			if l is TouchControls:
				(l as TouchControls).set_cam_lock(true)
			else:
				l.visible = false
			hidden_hud.append(l)


func _lock(on: bool) -> void :
	var p =  ModNet.local_player()
	if p == null or on == locked:
		return
	locked = on
	p.input_enabled = not on
	if on:
		if p.weapon != null:
			p.weapon.trigger = false
			p.weapon.ads = false
		_keys_sent = -1
		return
	p.swallow_use()
	_keys_sent = -1
	_move_sent = Vector2.ZERO
	ModNet.wish(ModNet.Wish.KEYS, [0, 0.0, 0.0, 0])


func _end_look() -> void :
	if free.is_empty() and _look_sent == Vector2(INF, INF):
		return
	free = {}
	look = Vector2.ZERO
	_bank = Vector2.ZERO
	if _look_sent != Vector2(INF, INF):
		_look_sent = Vector2(INF, INF)
		ModNet.wish(ModNet.Wish.LOOK, [0.0, 0.0, 0])


func _clamp_look(v: Vector2) -> Vector2:
	if free.is_empty():
		return Vector2.ZERO
	var ym =  float(free.get("yaw", 0.0))
	var x =  wrapf(v.x, - PI, PI) if ym >= PI - 0.001 else clampf(v.x, - ym, ym)
	return Vector2(x, clampf(v.y, - float(free.get("down", 0.0)), float(free.get("up", 0.0))))


func _looking() -> bool:
	return mode == "set" and not free.is_empty() and cam.current and not releasing


func _unhandled_input(event: InputEvent) -> void :
	if not _looking() or TouchInput.active or not (event is InputEventMouseMotion) or get_tree().paused:
		return
	var p =  ModNet.local_player()
	if p == null or not p._mouse_captured:
		return
	var mm =  event as InputEventMouseMotion
	var sens =  p.mouse_sensitivity * GameSettings.sensitivity * float(free.get("speed", 1.0))
	look = _clamp_look(look - mm.relative * sens)


func _tick_look(dt: float) -> void :
	if not _looking():
		return
	_bank += TouchInput.take_look()
	var pad =  Gamepad.turn(dt)
	if not pad.is_zero_approx():
		look = _clamp_look(look - pad * float(free.get("speed", 1.0)))
	if not _bank.is_zero_approx():
		var step =  _bank * (1.0 - exp( - dt / Player.LOOK_SMOOTH_TAU))
		_bank -= step
		look = _clamp_look(look - step * TouchControls.LOOK_RAD_PER_PX * GameSettings.touch_sensitivity * float(free.get("speed", 1.0)))
	_look_t += dt
	if _look_t >= 1.0 / LOOK_HZ and (_look_sent == Vector2(INF, INF) or (look - _look_sent).length() > LOOK_MIN):
		_look_t = 0.0
		_look_sent = look
		ModNet.wish(ModNet.Wish.LOOK, [rad_to_deg(look.x), rad_to_deg(look.y), 1])


func _apply_look(want: Array) -> Array:
	var xf: Transform3D = want[0]
	var e =  xf.basis.get_euler()
	var b =  Basis.from_euler(Vector3(clampf(e.x + look.y, -1.553, 1.553), e.y + look.x, e.z))
	var eye: Vector3 = free.get("eye", Vector3.ZERO)
	return [Transform3D(b, xf.origin + b * eye), want[1]]


func _tick_keys() -> void :
	if not locked:
		return
	var p =  ModNet.local_player()
	var bits =  0
	var mv =  Vector2.ZERO
	if p != null and p._mouse_captured and not get_tree().paused:
		bits = held_bits()
		mv = Vector2((1.0 if Keys.held("right") else 0.0) - (1.0 if Keys.held("left") else 0.0) + TouchInput.move.x, 
			(1.0 if Keys.held("back") else 0.0) - (1.0 if Keys.held("forward") else 0.0) - TouchInput.move.y).limit_length(1.0)
		mv = (mv * 32.0).round() / 32.0
	if bits == _keys_sent and mv == _move_sent:
		return
	_keys_sent = bits
	_move_sent = mv
	ModNet.wish(ModNet.Wish.KEYS, [bits, mv.x, mv.y, 1])


static func held_bits() -> int:
	var b =  0
	if Keys.held("jump") or TouchInput.jump:
		b |= NetCmd.JUMP
	if Keys.held("crouch") or TouchInput.crouch:
		b |= NetCmd.CROUCH
	if Keys.held("prone"):
		b |= NetCmd.PRONE
	if Keys.held("sprint") or TouchInput.run:
		b |= NetCmd.RUN
	if Keys.held("fire") or TouchInput.fire:
		b |= NetCmd.FIRE
	if Keys.held("aim") or TouchInput.aim:
		b |= NetCmd.ADS
	if Keys.held("use") or TouchInput.grab:
		b |= NetCmd.USE
	if Keys.held("reload"):
		b |= NetCmd.RELOAD
	if Keys.held("launch") or TouchInput.launch:
		b |= NetCmd.LAUNCH
	return b


static func got_look(p: Player, a: Array) -> void :
	var iid =  p.get_instance_id()
	if int(a[2]) == 0:
		looks.erase(iid)
		return
	looks[iid] = Vector2(clampf(ModApi._num(a[0], 0.0), -360.0, 360.0), clampf(ModApi._num(a[1], 0.0), -90.0, 90.0))


static func got_keys(p: Player, a: Array) -> void :
	var iid =  p.get_instance_id()
	if a.size() < 4 or int(a[3]) == 0:
		keys.erase(iid)
		return
	keys[iid] = [int(a[0]), Vector2(clampf(ModApi._num(a[1], 0.0), -1.0, 1.0), clampf(ModApi._num(a[2], 0.0), -1.0, 1.0))]


static func locked_input(p: Player) -> Array:
	return keys.get(p.get_instance_id(), []) if p != null else []


static func look_of(p: Player) -> Variant:
	return looks.get(p.get_instance_id()) if p != null else null


static func _yaw_of(n: Node3D) -> float:
	if n is Player:
		return (n as Player).yaw
	if n is TrainingDummy:
		return n.global_rotation.y
	return n.global_rotation.y


static func center_of(n: Node3D) -> Vector3:
	var rd =  Bodies.ragdoll_of(n) if not (n is RigidBody3D) else null
	if rd != null:
		for part in ["chestU", "chestL", "pelvis", "head"]:
			if rd.bodies.has(part) and not rd.gone_parts.has(part):
				return (rd.bodies[part] as DollPart).global_position
	return n.global_position


func _target(d: Dictionary) -> Array:
	var view =  ModNet.local_player()
	var fov =  float(d.get("fov", GameSettings.view_fov()))
	var follow: Node3D = null
	if d.get("follow") is Array:
		follow = ModLooks.resolve(d.follow[0], d.follow[1])
	var pos: Vector3 = d.get("pos", Vector3.INF)
	if follow != null:
		var off: Vector3 = d.get("offset", Vector3(0.0, 1.8, 3.2))
		var base =  ModLooks.point_of(follow, str(d.get("part", "")), Vector3.ZERO) if str(d.get("part", "")) != "" else center_of(follow)
		pos = base + (Basis(Vector3.UP, _yaw_of(follow)) * off if bool(d.get("turn", true)) else off)
	if pos == Vector3.INF:
		pos = cam.global_position if cam.current else (view.view_camera().global_position if view != null else Vector3.ZERO)
	var look =  Vector3.INF
	if d.get("look_at") is Array:
		var lb =  ModLooks.resolve(d.look_at[0], d.look_at[1])
		if lb != null:
			look = ModLooks.point_of(lb, str(d.get("look_part", "")), Vector3.ZERO) if str(d.get("look_part", "")) != "" else center_of(lb)
	elif d.get("look") is Vector3:
		look = d.look
	elif follow != null and not (d.get("rot") is Quaternion):
		look = center_of(follow)
	var basis: Basis
	if look != Vector3.INF and look.distance_to(pos) > 0.01:
		var dir =  (look - pos).normalized()
		basis = Basis.looking_at(dir, Vector3.RIGHT if absf(dir.y) > 0.999 else Vector3.UP)
	elif d.get("rot") is Quaternion:
		basis = Basis(d.rot as Quaternion)
	else:
		basis = cam.global_basis if cam.current else from_xf.basis
	var roll =  deg_to_rad(float(d.get("roll", 0.0)))
	if roll != 0.0:
		basis = basis * Basis(Vector3.BACK, roll)
	return [Transform3D(basis.orthonormalized(), pos), fov]


func _third_target() -> Variant:
	var p =  ModNet.local_player()
	if p == null or p.seat != null or not p.is_inside_tree():
		return null
	var pivot: Vector3
	if p.is_down():
		pivot = p.ragdoll.part_position("chestU") + Vector3.UP * 0.3
	else:
		pivot = Bodies.eye(p) + Vector3.UP * float(third.get("height", 0.3))
	var basis =  Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0))
	var want =  pivot + basis * Vector3(float(third.get("side", 0.45)), 0.0, float(third.get("distance", 3.0)))
	var q =  PhysicsRayQueryParameters3D.create(pivot, want)
	var skip =  p.ragdoll.rids().duplicate()
	skip.append(p.get_rid())
	q.exclude = skip
	var hit =  p.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = (hit.position as Vector3) - (want - pivot).normalized() * 0.2
	return [Transform3D(basis, want), GameSettings.view_fov()]


func _process(dt: float) -> void :
	_tick_fov(dt)
	_tick_slow()
	_tick_screen(dt)
	_tick_look(dt)
	_tick_cam(dt)
	_tick_keys()


func _tick_cam(dt: float) -> void :
	var want: Variant = null
	match mode:
		"set":
			want = _target(spec)
			if not free.is_empty():
				want = _apply_look(want)
		"cut":
			var hold =  float(spec.get("hold", 2.0))
			shot_t += dt
			if shot_t >= float(spec.get("time", 0.0)) + hold:
				shot_i += 1
				if shot_i >= shots.size():
					release(float(spec.get("out", 0.5)))
					return
				spec = shots[shot_i] if shots[shot_i] is Dictionary else {}
				shot_t = 0.0
				take_over(float(spec.get("time", 0.0)))
			want = _target(spec)
		"third":
			want = _third_target()
	if releasing:
		var p =  ModNet.local_player()
		var back: Camera3D = prev if is_instance_valid(prev) and prev.is_inside_tree() and prev != cam else (p.view_camera() if p != null else null)
		if back == null:
			_give_back()
			return
		want = [back.global_transform, back.fov]
	if want == null:
		if cam.current:
			_give_back()
		return
	if blend < 1.0:
		blend = minf(1.0, blend + dt / maxf(blend_len, 0.0001))
	var k =  smoothstep(0.0, 1.0, blend) if str(spec.get("ease", "smooth")) != "linear" else blend
	var to: Transform3D = (want as Array)[0]
	var xf =  from_xf.interpolate_with(to, k)
	var smooth =  clampf(float(spec.get("smooth", 0.0)), 0.0, 0.98) if mode == "set" or mode == "cut" else 0.0
	if blend >= 1.0 and smooth > 0.0 and cam.current and not releasing:
		xf = cam.global_transform.interpolate_with(to, 1.0 - pow(smooth, dt * 60.0))
	cam.global_transform = xf
	cam.fov = lerpf(from_fov, float((want as Array)[1]), k)
	if not cam.current:
		cam.current = true
	if releasing and blend >= 1.0:
		_give_back()


static func fov_to(deg: float, time: float) -> void :
	if time <= 0.0:
		GameSettings.fov_override = deg
		fov_len = 0.0
		fov_t = 1.0
		return
	if node() == null:
		GameSettings.fov_override = deg
		return
	fov_from = GameSettings.view_fov()
	fov_target = deg
	fov_t = 0.0
	fov_len = time


static func _tick_fov(dt: float) -> void :
	if fov_t >= 1.0 or fov_len <= 0.0:
		return
	fov_t = minf(1.0, fov_t + dt / fov_len)
	var to =  fov_target if fov_target > 0.0 else GameSettings.fov
	GameSettings.fov_override = lerpf(fov_from, to, smoothstep(0.0, 1.0, fov_t))
	if fov_t >= 1.0 and fov_target <= 0.0:
		GameSettings.fov_override = 0.0


static func slowmo(k: float, seconds: float, ramp: float) -> bool:
	if Net.active():
		return false
	slow_from = Engine.time_scale
	slow_to = clampf(k, 0.05, 4.0)
	slow_t0 = Time.get_ticks_msec()
	slow_ramp = clampf(ramp, 0.0, 5.0)
	slow_end = slow_t0 + int(clampf(seconds, 0.0, 600.0) * 1000.0) if seconds > 0.0 else -1
	slow_on = true
	ModApiExt.time_changed = true
	if node() == null:
		Engine.time_scale = slow_to
		AudioServer.playback_speed_scale = slow_to
	return true


static func _tick_slow() -> void :
	if not slow_on:
		return
	var now =  Time.get_ticks_msec()
	if slow_end >= 0 and now >= slow_end:
		slow_from = Engine.time_scale
		slow_to = 1.0
		slow_t0 = now
		slow_end = -2
	var k =  1.0 if slow_ramp <= 0.0 else clampf((now - slow_t0) / (slow_ramp * 1000.0), 0.0, 1.0)
	var s =  lerpf(slow_from, slow_to, smoothstep(0.0, 1.0, k))
	Engine.time_scale = s
	AudioServer.playback_speed_scale = s
	if slow_end == -2 and k >= 1.0:
		slow_on = false
		Engine.time_scale = 1.0
		AudioServer.playback_speed_scale = 1.0


static func screen(d: Dictionary) -> void :
	var n =  node()
	if n != null:
		n.set_screen(d)


func set_screen(d: Dictionary) -> void :
	_from = _now.duplicate()
	_to = _now.duplicate()
	if d.is_empty():
		for k in FLOATS:
			_to[k] = 0.0
		_to.tint = Color(1, 1, 1, 0)
		_to.fade = Color(0, 0, 0, 0)
	for k in FLOATS:
		if d.has(k):
			_to[k] = clampf(float(d[k]), 0.0, 1.0)
	for k in COLORS:
		if d.get(k) is Color:
			_to[k] = d[k]
	_st = 0.0
	_slen = clampf(float(d.get("time", 0.3)), 0.0, 30.0)
	if d.get("flash") is Color:
		_flash_c = d.flash
		_flash_len = clampf(float(d.get("flash_time", 0.35)), 0.02, 10.0)
		_flash_t = 0.0


func _tick_screen(dt: float) -> void :
	if _st < 1.0:
		_st = minf(1.0, _st + dt / maxf(_slen, 0.0001)) if _slen > 0.0 else 1.0
		var k =  smoothstep(0.0, 1.0, _st)
		for key in FLOATS:
			_now[key] = lerpf(float(_from[key]), float(_to[key]), k)
		for key in COLORS:
			_now[key] = (_from[key] as Color).lerp(_to[key] as Color, k)
	var tint: Color = _now.tint
	var on =  float(_now.vignette) > 0.002 or float(_now.blur) > 0.002 or float(_now.desaturate) > 0.002 or tint.a > 0.002\
	or float(_now.noise) > 0.002 or float(_now.scanlines) > 0.002 or float(_now.distort) > 0.002\
	or float(_now.sepia) > 0.002 or float(_now.edge_blur) > 0.002
	_fx.visible = on
	if on:
		_mat.set_shader_parameter("noise", _now.noise)
		_mat.set_shader_parameter("scanlines", _now.scanlines)
		_mat.set_shader_parameter("distort", _now.distort)
		_mat.set_shader_parameter("vignette", _now.vignette)
		_mat.set_shader_parameter("vignette_color", _now.vignette_color)
		_mat.set_shader_parameter("tint", tint)
		_mat.set_shader_parameter("blur", _now.blur)
		_mat.set_shader_parameter("desaturate", _now.desaturate)
		_mat.set_shader_parameter("sepia", _now.sepia)
		_mat.set_shader_parameter("edge_blur", _now.edge_blur)
	var fade: Color = _now.fade
	_fade.visible = fade.a > 0.002
	_fade.color = fade
	var h =  float(_now.letterbox) * BAR * get_viewport().get_visible_rect().size.y
	for i in 2:
		var b =  _bars[i]
		b.visible = h > 0.5
		b.offset_top = 0.0 if i == 0 else - h
		b.offset_bottom = h if i == 0 else 0.0
	if _flash_t < 1.0:
		_flash_t = minf(1.0, _flash_t + dt / _flash_len)
		var c =  _flash_c
		c.a *= (1.0 - _flash_t) * (1.0 - _flash_t)
		_flash.color = c
		_flash.visible = c.a > 0.002
	elif _flash.visible:
		_flash.visible = false


func screen_state() -> Dictionary:
	var out =  _now.duplicate()
	out.flash = _flash.color.a if _flash.visible else 0.0
	out.camera = mode if cam.current else ""
	out.camera_pos = cam.global_position
	out.camera_basis = cam.global_basis
	out.look = look
	out.locked = locked
	return out


static func clear_offset() -> void :
	offset_pos = Vector3.ZERO
	offset_rot = Vector3.ZERO
	off_pos = Vector3.ZERO
	off_rot = Vector3.ZERO
	offset_tau = 0.05


static func set_offset(pos: Vector3, rot_deg: Vector3, tau: float) -> void :
	offset_pos = pos.limit_length(OFFSET_MAX)
	var m =  OFFSET_DEG
	offset_rot = Vector3(deg_to_rad(clampf(rot_deg.x, - m, m)), deg_to_rad(clampf(rot_deg.y, - m, m)), deg_to_rad(clampf(rot_deg.z, - m, m)))
	offset_tau = clampf(tau, 0.0, 2.0)


static func step_offset(dt: float) -> void :
	if offset_pos == Vector3.ZERO and offset_rot == Vector3.ZERO and off_pos.is_zero_approx() and off_rot.is_zero_approx():
		off_pos = Vector3.ZERO
		off_rot = Vector3.ZERO
		return
	var k =  1.0 if offset_tau <= 0.0 else 1.0 - exp( - dt / offset_tau)
	off_pos += (offset_pos - off_pos) * k
	off_rot += (offset_rot - off_rot) * k


static func tick_pending() -> void :
	if pending.is_empty():
		return
	for i in range(pending.size() - 1, -1, -1):
		var row: Array = pending[i]
		if ModScripts.clock >= float(row[2]):
			pending.remove_at(i)
			var r =  row[0] as ModLua
			if r != null and r.running():
				ModScripts.emit_to(r, "cutscene", {"player": row[1], "done": true, "tag": row[3]})
