class_name DollFace
extends Node3D

const EYE_ORIGIN =  Vector3(0.064, 0.012, 0.14)
const MOUTH_ORIGIN =  Vector3(0.0, -0.076, 0.14)
const EYE_EXTENT =  Vector2(0.032, 0.056)
const MOUTH_EXTENT =  Vector2(0.034, 0.036)
const IRIS =  Color8(91, 53, 24)

const P_FEAR =  Vector4(0.7, -0.6, 0.6, 0.18)
const P_SHOCK =  Vector4(0.9, -0.2, 0.9, 0.45)
const P_PAIN =  Vector4(-0.6, 0.8, -0.75, 0.35)
const P_AIR =  Vector4(0.35, -0.3, 0.1, 0.5)
const P_DAZE =  Vector4(-0.15, -0.1, -0.45, 0.12)
const P_FURY =  Vector4(-0.8, 0.9, 0.35, 0.0)
const P_FAINT =  Vector4(0.15, -0.2, -0.85, 0.15)
const P_WEARY =  Vector4(0.1, -0.55, -0.3, 0.05)
const P_SLACK =  Vector4(0.0, 0.0, 0.0, 0.18)
const C_FEAR =  -0.15
const C_PAIN =  -0.35
const C_AIR =  -0.1
const C_DAZE =  -0.1
const C_FURY =  -0.25
const C_WEARY =  -0.4
const C_SLACK =  -0.1

const SQUINT_UP =  0.6
const SQUINT_LO =  0.3
const CLOSED_LID =  0.85
const LID_TAU =  0.15
const LOOK_MIN_GAP =  0.55
const LOOK_GAP_SPAN =  1.4
const LOOK_AMP =  Vector2(0.01, 0.006)
const LOOK_LIMIT =  Vector2(0.016, 0.004)
const PANIC_MUL =  1.65
const FEAR_GAZE_FASTER =  0.6
const GAZE_ON =  0.75
const GAZE_GAIN =  Vector2(0.01, 0.006)
const GAZE_MAX =  0.7
const DRIFT =  Vector2(0.00035, 0.00025)
const WANDER =  0.004
const ROLL_UP =  0.0035
const DEAD_LOOK_DECAY =  0.9
const BLINK_GAP =  Vector2(2.5, 6.0)
const BLINK_LEN =  0.16
const BLINK_CLOSE =  0.4
const BLINK_SHOCK_OFF =  0.6
const BREATH_HZ =  Vector2(0.25, 0.7)
const BREATH_IN =  0.4
const BREATH_GAPE =  0.3
const BREATH_AIR_GAPE =  0.12
const BREATH_LID =  0.025
const TREMBLE =  0.06
const PUPIL_FEAR =  0.25
const PUPIL_SHOCK =  0.35
const PUPIL_MIN =  0.55
const PUPIL_DEAD =  1.58
const PUPIL_BLOWN =  1.6
const SHOCK_HOLD =  0.25
const SHOCK_DECAY =  1.2
const WINCE_DECAY =  0.9
const DEATH_HOLD =  0.5
const DEATH_SETTLE =  3.0
const KO_SETTLE =  0.8
const GLINT_FADE =  1.5
const GLINT_SHOCK =  0.3
const FAR =  25.0
const REST_EYE =  [
	[Vector4.ZERO, 0.0], 
	[Vector4(-0.15, 0.0, 0.0, 0.0), 0.38], 
	[Vector4(-0.35, 0.55, -0.25, 0.0), 0.0], 
	[Vector4(0.25, -0.5, 0.0, 0.0), 0.15], 
	[Vector4(0.45, 0.0, 0.45, 0.0), 0.0], 
	[Vector4(0.0, 0.0, -0.55, 0.0), 0.0], 
]
const REST_MOUTH =  [
	[0.0, 0.0, 0.0], 
	[0.45, 0.0, 0.0], 
	[-0.4, 0.0, 0.0], 
	[0.1, 0.45, 0.0], 
	[0.0, 0.0, 0.15], 
]
const MAX_BANK =  0.25
const MARKS =  4
const MARK_GROW =  6.0
const RACCOON_GROW =  40.0
const ZOMBIE_LID =  [0.0, 0.0, 0.3, 0.45]
const ZOMBIE_GAPE =  [0.0, 0.3, 0.3, 0.45]
const ZOMBIE_CURVE =  -0.15
const ZOMBIE_BLINK_SLOW =  3.0
const ZOMBIE_LOOK_SLOW =  2.0
enum Mood{NONE, PAIN, FEAR, FURY}
const TALK_OPEN =  0.025
const TALK_CLOSE =  0.07
const TALK_FLUTTER =  0.35
const MOOD_PAIN =  Vector2(0.35, 0.5)
const MOOD_FEAR =  0.75
const MOOD_FURY =  0.85

var alive =  true
var eyes_closed =  false
var stare =  false
var dead =  false
var lid =  0.0
var fear =  0.0
var gaze_at =  Vector3.INF
var paused =  false
var iris_color: Color = IRIS:
	set(v):
		iris_color = v
		_push_iris()
var all_white =  false:
	set(v):
		all_white = v
		_push_iris()
var eye_red =  false:
	set(v):
		eye_red = v
		_push_iris()
var brow_style =  0:
	set(v):
		brow_style = v
		_push_iris()
var zombie =  0
var snap =  0.0
var bite =  0.0

var _rest_pose =  Vector4.ZERO
var _rest_curve =  0.0
var _rest_lid =  0.0
var _rest_skew =  0.0
var _skew_shown =  0.0

var ctrl: RagdollController
var vitals: PlayerVitals
var stamina: PlayerStamina
var net_driven =  false
var hits =  0
var hit_power =  0.0

var _head: MeshInstance3D
var _gore: DollFaceGore
var _seed =  0.0
var _blown_side =  0
var _time =  0.0
var _bank =  0.0

var _t_ache =  0.0
var _t_weary =  0.0
var _t_faint =  0.0
var _t_daze =  0.0
var _t_fury =  0.0
var _t_air =  0.0
var _t_shock =  0.0
var _t_brain =  0.0
var _spike =  0.0
var _spike_hold =  0.0
var _wince_t =  0.0

var _ache =  0.0
var _weary =  0.0
var _faint =  0.0
var _daze =  0.0
var _fury =  0.0
var _air =  0.0
var _shock =  0.0
var _brain =  0.0
var _wince =  0.0

var _look =  Vector2.ZERO
var _look_next_t =  0.0
var _lid_shown =  0.0
var _blink_at =  0.0
var _blink_age =  1.0
var _breath =  0.0
var _down =  false
var _down_t =  0.0
var _down_pose =  Vector4.ZERO
var _down_curve =  0.0
var _glint =  1.0
var _net_hits =  -1
var _say_env =  PackedByteArray()
var _say_hz =  30.0
var _say_t =  0.0
var _say_len =  0.0
var _say_pitch =  1.0
var _say_gape =  0.0
var _say_mood =  Mood.NONE
var _say_level =  0.0
var _talk =  0.0
var _vfear =  0.0
var _vfury =  0.0

var _p_lid =  Vector4(-1.0, 0.0, 0.0, 0.0)
var _p_brow =  Vector4(-1.0, 0.0, 0.0, 0.0)
var _p_eye =  Vector4(-1.0, 0.0, 0.0, 0.0)
var _p_face =  Vector4(-1.0, 0.0, 0.0, 0.0)
var _p_iris =  Vector4(-1.0, 0.0, 0.0, 0.0)
var _p_style =  Vector4(-1.0, 0.0, 0.0, 0.0)
var _marks: Array = []
var _marking =  false
var _raccoon =  0.0
var _raccoon_t =  0.0


func set_rest(eye_expr: int, mouth_expr: int) -> void :
	var e: Array = REST_EYE[clampi(eye_expr, 0, REST_EYE.size() - 1)]
	var m: Array = REST_MOUTH[clampi(mouth_expr, 0, REST_MOUTH.size() - 1)]
	_rest_pose = e[0]
	_rest_lid = e[1]
	_rest_pose.w = m[2]
	_rest_curve = m[0]
	_rest_skew = m[1]
	if zombie > 0:
		var z =  clampi(zombie, 0, ZOMBIE_LID.size() - 1)
		_rest_lid = maxf(_rest_lid, ZOMBIE_LID[z])
		_rest_pose.w = maxf(_rest_pose.w, ZOMBIE_GAPE[z])
		_rest_curve = ZOMBIE_CURVE
		_rest_skew = 0.0
	_skew_shown = _rest_skew
	_push_iris()


func _ready() -> void :
	_head = get_parent() as MeshInstance3D
	_seed = randf() * 100.0
	_blown_side = randi() % 2
	_blink_at = randf_range(BLINK_GAP.x, BLINK_GAP.y)
	_breath = randf()
	_gore = DollFaceGore.new()
	_gore.name = "Gore"
	add_child(_gore)
	_push_iris()


func _notification(what: int) -> void :
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		_push_iris()


func seat_gore(cuts: Array, box: Vector3) -> void :
	if _gore != null:
		_gore.seat(cuts, box)


func hurt(seconds: float) -> void :
	var p =  clampf(0.2 + 0.25 * seconds, 0.0, 1.0)
	_kick(p)
	hits = (hits + 1) & 255
	hit_power = p


func speak(env: PackedByteArray, hz: float, seconds: float, gape: float, mood: int, pitch: float) -> void :
	_say_env = env
	_say_hz = hz
	_say_t = 0.0
	_say_len = seconds
	_say_pitch = maxf(pitch, 0.1)
	_say_gape = gape
	_say_mood = mood


func silence() -> void :
	_say_len = 0.0
	_say_level = 0.0


func _tick_talk(dt: float) -> void :
	var t =  _say_t
	var level =  0.0
	if t < _say_len:
		if _say_env.is_empty():
			level = 1.0 - TALK_FLUTTER + TALK_FLUTTER * sin(t * 17.0 + _seed) * sin(t * 6.1 + _seed * 0.7)
		else:
			var i =  int(t * _say_pitch * _say_hz)
			level = float(_say_env[i]) / 255.0 if i < _say_env.size() else 0.0
	else:
		_say_len = 0.0
	_say_level = level
	var want =  level * _say_gape
	_talk += (want - _talk) * minf(dt / (TALK_OPEN if want > _talk else TALK_CLOSE), 1.0)
	var on =  _say_len > 0.0
	var fear_t =  MOOD_FEAR if on and _say_mood == Mood.FEAR else 0.0
	var fury_t =  MOOD_FURY if on and _say_mood == Mood.FURY else 0.0
	_vfear += (fear_t - _vfear) * minf(dt / (0.06 if fear_t > _vfear else 0.8), 1.0)
	_vfury += (fury_t - _vfury) * minf(dt / (0.06 if fury_t > _vfury else 0.8), 1.0)
	if on and _say_mood == Mood.PAIN:
		_wince_t = maxf(_wince_t, MOOD_PAIN.x + MOOD_PAIN.y * level)


func _kick(p: float) -> void :
	_spike = maxf(_spike, p)
	_spike_hold = SHOCK_HOLD
	_wince_t = maxf(_wince_t, clampf(0.3 + 0.6 * p, 0.0, 1.0))


func mark(local: Vector3, radius: float, deep: bool) -> void :
	_marks.append([local, radius, 0.0])
	while _marks.size() > MARKS:
		_marks.pop_front()
	if deep:
		_raccoon_t = 1.0
	_marking = true
	_push_marks()


func reborn() -> void :
	silence()
	_say_env = PackedByteArray()
	_say_t = 0.0
	_say_gape = 0.0
	_say_mood = Mood.NONE
	_talk = 0.0
	_vfear = 0.0
	_vfury = 0.0
	fear = 0.0
	paused = false
	snap = 0.0
	bite = 0.0
	hit_power = 0.0
	gaze_at = Vector3.INF
	_t_ache = 0.0
	_t_weary = 0.0
	_t_faint = 0.0
	_t_daze = 0.0
	_t_fury = 0.0
	_t_air = 0.0
	_t_shock = 0.0
	_t_brain = 0.0
	_spike = 0.0
	_spike_hold = 0.0
	_wince_t = 0.0
	_ache = 0.0
	_weary = 0.0
	_faint = 0.0
	_daze = 0.0
	_fury = 0.0
	_air = 0.0
	_shock = 0.0
	_brain = 0.0
	_wince = 0.0
	_blown_side = 0
	_down = false
	_down_t = 0.0
	_down_pose = Vector4.ZERO
	_down_curve = 0.0
	_glint = 1.0
	_look = Vector2.ZERO
	_lid_shown = 0.0
	_blink_age = 1.0
	_blink_at = randf_range(BLINK_GAP.x, BLINK_GAP.y)


func clear_marks() -> void :
	if _marks.is_empty() and _raccoon <= 0.0 and _raccoon_t <= 0.0:
		return
	_marks.clear()
	_raccoon = 0.0
	_raccoon_t = 0.0
	_marking = false
	_push_marks()


func _tick_marks(dt: float) -> void :
	var more =  false
	for m: Array in _marks:
		if float(m[2]) < MARK_GROW:
			m[2] = minf(float(m[2]) + dt, MARK_GROW)
			more = true
	if _raccoon < _raccoon_t:
		_raccoon = minf(_raccoon + dt / RACCOON_GROW, _raccoon_t)
		more = true
	_marking = more
	_push_marks()


func _push_marks() -> void :
	var mat =  _head.material_override as ShaderMaterial if _head != null else null
	if mat == null:
		return
	var hits =  PackedVector4Array()
	hits.resize(MARKS)
	var amount =  Vector4.ZERO
	for i in _marks.size():
		var m: Array = _marks[i]
		var p: Vector3 = m[0]
		hits[i] = Vector4(p.x, p.y, p.z, float(m[1]))
		amount[i] = smoothstep(0.0, MARK_GROW, float(m[2]))
	mat.set_shader_parameter(&"fe_hit", hits)
	mat.set_shader_parameter(&"fe_mark", amount)
	mat.set_shader_parameter(&"fe_raccoon", smoothstep(0.0, 1.0, _raccoon))


func _process(dt: float) -> void :
	if paused or _head == null or not is_visible_in_tree():
		return
	if _say_len > 0.0:
		_say_t += dt
	if _marking:
		_tick_marks(dt)
	if dead and _down and _down_t > DEATH_HOLD + DEATH_SETTLE + 0.5 and _glint <= 0.0 and absf(_lid_shown - (CLOSED_LID if eyes_closed else lid)) < 0.001 and _look.length_squared() < 1e-12 and _say_len <= 0.0 and _talk < 0.001:
		return
	var cam =  get_viewport().get_camera_3d()
	if cam != null:
		var at =  global_position
		if cam.global_position.distance_squared_to(at) > FAR * FAR or not cam.is_position_in_frustum(at):
			_bank = minf(_bank + dt, MAX_BANK)
			return
	dt += _bank
	_bank = 0.0
	_time += dt
	if not net_driven:
		_read_sources()
	_tick_talk(dt)
	_ease_drives(dt)

	var fr =  maxf(fear, _vfear)
	var fu =  maxf(_fury, _vfury)
	var pose =  (P_FEAR * fr + P_SHOCK * _shock + P_PAIN * maxf(_ache * 0.75, _wince)
		+ P_AIR * _air + P_DAZE * _daze + P_FURY * fu + P_FAINT * _faint + P_WEARY * _weary)
	var curve =  (C_FEAR * fr + C_PAIN * maxf(_ache * 0.75, _wince) + C_AIR * _air
		+ C_DAZE * _daze + C_FURY * fu + C_WEARY * _weary)
	pose += _rest_pose
	curve += _rest_curve
	pose = pose.clamp(Vector4(-1.0, -1.0, -1.0, 0.0), Vector4.ONE)
	curve = clampf(curve, -1.0, 1.0)

	if alive:
		_down = false
	else:
		if not _down:
			_down = true
			_down_t = 0.0
			_down_pose = pose
			_down_curve = curve
		_down_t += dt
		var k =  smoothstep(DEATH_HOLD, DEATH_HOLD + DEATH_SETTLE, _down_t) if dead else smoothstep(0.0, KO_SETTLE, _down_t)
		pose = _down_pose.lerp(P_SLACK, k)
		curve = lerpf(_down_curve, C_SLACK, k)

	var want =  CLOSED_LID if ( not alive and eyes_closed) else lid
	_lid_shown += (want - _lid_shown) * (1.0 - exp( - dt / LID_TAU))

	var look =  _tick_gaze(dt)

	var eo =  pose.z
	var up =  maxf( - eo, 0.0) * SQUINT_UP
	var lo =  maxf( - eo, 0.0) * SQUINT_LO
	var wide =  maxf(eo, 0.0)
	var gape =  pose.w
	var raise_l =  pose.x
	var raise_r =  pose.x
	if alive:
		var distress =  maxf(maxf(_ache, _air), maxf(fear * 0.6, _shock * 0.5))
		_breath = fmod(_breath + dt * lerpf(BREATH_HZ.x, BREATH_HZ.y, distress), 1.0)
		var w =  sin(_breath / BREATH_IN * PI * 0.5) if _breath < BREATH_IN else cos((_breath - BREATH_IN) / (1.0 - BREATH_IN) * PI * 0.5)
		gape = gape * (1.0 - BREATH_GAPE + BREATH_GAPE * w) + _air * BREATH_AIR_GAPE * w
		up += BREATH_LID * (1.0 - w) * distress
		if _shock > 0.01:
			var tr =  _shock * TREMBLE
			raise_l += sin(_time * 31.0 + _seed) * tr
			raise_r += sin(_time * 27.3 + _seed * 1.7) * tr
			gape += sin(_time * 23.0 + _seed) * tr * 0.5 * gape
		up = maxf(up, _tick_blink(dt))
		up = maxf(up, _rest_lid)
		gape = maxf(gape, maxf(snap, bite))
	gape = maxf(gape, _talk)
	up = maxf(up, _lid_shown)
	var skew =  _rest_skew
	if not alive:
		skew = lerpf(_rest_skew, 0.0, smoothstep(DEATH_HOLD, DEATH_HOLD + DEATH_SETTLE, _down_t) if dead else smoothstep(0.0, KO_SETTLE, _down_t))
	if skew != _skew_shown:
		_skew_shown = skew
		_push_style()

	var pupil =  maxf((1.0 - PUPIL_FEAR * fear) * (1.0 - PUPIL_SHOCK * _shock), PUPIL_MIN)
	var pupil_l =  pupil
	var pupil_r =  pupil
	if stare and not alive:
		pupil_l = PUPIL_DEAD
		pupil_r = PUPIL_DEAD
	elif _brain > 0.5:
		var blown =  lerpf(pupil, PUPIL_BLOWN, smoothstep(0.5, 1.0, _brain))
		if _blown_side == 0:
			pupil_l = blown
		else:
			pupil_r = blown

	if dead:
		_glint = maxf(0.0, _glint - dt / GLINT_FADE)
	else:
		_glint = 1.0
	var glint =  _glint * (1.0 - GLINT_SHOCK * _shock)

	_set4(&"fe_lid", Vector4(up, up, lo, lo), 0)
	_set4(&"fe_brow", Vector4(raise_l, raise_r, pose.y, pose.y), 1)
	_set4(&"fe_eye", Vector4(look.x, look.y, pupil_l, pupil_r), 2)
	_set4(&"fe_face", Vector4(clampf(gape, 0.0, 1.0), curve, glint, wide), 3)


func _read_sources() -> void :
	var b: DollBleeding = ctrl.ragdoll.bleeding if ctrl != null and ctrl.ragdoll != null else null
	var vig =  ctrl.vigor if ctrl != null else 1.0
	var life =  b.life if b != null else 1.0
	_t_ache = maxf(clampf((1.0 - life) * 1.3, 0.0, 1.0), clampf((0.95 - vig) / 0.55, 0.0, 1.0))
	_t_weary = clampf((0.75 - vig) / 0.5, 0.0, 1.0)
	_t_faint = b.dying_share() if b != null and b.dying else 0.0
	_t_shock = 0.0
	if vitals != null:
		_t_ache = maxf(_t_ache, vitals.felt_pain())
		_t_shock = vitals.shock
		_t_fury = clampf((vitals.adrenaline - 0.5) * 2.0, 0.0, 1.0)
		_t_daze = clampf(vitals.dizziness, 0.0, 1.0)
		_t_faint = maxf(_t_faint, clampf((0.6 - vitals.consciousness) / 0.6, 0.0, 1.0))
		_t_brain = vitals.brain
	if stamina != null:
		_t_air = stamina.breathless()


func _ease_drives(dt: float) -> void :
	if _spike_hold > 0.0:
		_spike_hold -= dt
	else:
		_spike = maxf(0.0, _spike - SHOCK_DECAY * dt)
	_wince_t = maxf(0.0, _wince_t - WINCE_DECAY * dt)
	if not alive:
		_spike = 0.0
		_wince_t = 0.0
	var shock_t =  maxf(_t_shock, _spike)
	_shock += (shock_t - _shock) * minf(dt / (0.03 if shock_t > _shock else 0.6), 1.0)
	_wince += (_wince_t - _wince) * minf(dt / (0.04 if _wince_t > _wince else 0.3), 1.0)
	_ache += (_t_ache - _ache) * minf(dt / (0.3 if _t_ache > _ache else 2.5), 1.0)
	_weary += (_t_weary - _weary) * minf(dt / (1.5 if _t_weary > _weary else 3.0), 1.0)
	_faint += (_t_faint - _faint) * minf(dt / (1.0 if _t_faint > _faint else 1.5), 1.0)
	_daze += (_t_daze - _daze) * minf(dt / (0.8 if _t_daze > _daze else 1.5), 1.0)
	_fury += (_t_fury - _fury) * minf(dt / (0.15 if _t_fury > _fury else 1.5), 1.0)
	_air += (_t_air - _air) * minf(dt / (0.4 if _t_air > _air else 0.8), 1.0)
	_brain += (_t_brain - _brain) * minf(dt / 2.0, 1.0)


func _tick_gaze(dt: float) -> Vector2:
	if not alive:
		_look *= pow(DEAD_LOOK_DECAY, dt * 60.0)
		return _look
	if _time >= _look_next_t:
		var panic =  PANIC_MUL if _ache > 0.2 or _wince > 0.2 or fear > 0.3 else 1.0
		_look = Vector2((randf() - 0.5) * LOOK_AMP.x, (randf() - 0.5) * LOOK_AMP.y) * panic
		if gaze_at != Vector3.INF and randf() < GAZE_ON + 0.3 * _ache:
			_gaze()
		_look_next_t = _time + (LOOK_MIN_GAP + randf() * LOOK_GAP_SPAN) * (1.0 - FEAR_GAZE_FASTER * fear)\
		* (ZOMBIE_LOOK_SLOW if zombie > 0 else 1.0)
	var look =  _look + Vector2(sin(_time * 7.3 + _seed) * DRIFT.x, sin(_time * 5.1 + _seed * 2.0) * DRIFT.y)
	var lost =  maxf(_daze, _faint)
	if lost > 0.01:
		var wander =  Vector2(sin(_time * 0.7 + _seed), sin(_time * 0.53 + _seed * 1.7)) * WANDER
		look = look.lerp(wander, lost * 0.8)
		look.y += ROLL_UP * _faint
	var freeze =  clampf((_shock - 0.6) / 0.3, 0.0, 1.0)
	if freeze > 0.0:
		look = look.lerp(Vector2.ZERO, freeze)
	return look.clamp( - LOOK_LIMIT, LOOK_LIMIT)


func _gaze() -> void :
	var l =  global_transform.affine_inverse() * gaze_at
	if l.z < 0.05:
		return
	var lim =  LOOK_AMP * GAZE_MAX
	_look.x = clampf(l.x / l.z * GAZE_GAIN.x, - lim.x, lim.x)
	_look.y = clampf(l.y / l.z * GAZE_GAIN.y, - lim.y, lim.y)


func _tick_blink(dt: float) -> float:
	if stare or _shock > BLINK_SHOCK_OFF or zombie >= 2:
		_blink_age = 1.0
		return 0.0
	_blink_at -= dt
	if _blink_at <= 0.0:
		_blink_at = randf_range(BLINK_GAP.x, BLINK_GAP.y) * (ZOMBIE_BLINK_SLOW if zombie > 0 else 1.0)
		_blink_age = 0.0
	if _blink_age >= BLINK_LEN:
		return 0.0
	_blink_age += dt
	var k =  _blink_age / BLINK_LEN
	return clampf(k / BLINK_CLOSE if k < BLINK_CLOSE else 1.0 - (k - BLINK_CLOSE) / (1.0 - BLINK_CLOSE), 0.0, 1.0)


func _push_iris() -> void :
	if _head == null:
		return
	var c =  iris_color.srgb_to_linear()
	var flags =  (1 if is_visible_in_tree() else 0) | (2 if all_white else 0) | (4 if eye_red else 0)
	_set4(&"fe_iris", Vector4(c.r, c.g, c.b, flags), 4)
	_push_style()


func _push_style() -> void :
	if _head == null:
		return
	_set4(&"fe_style", Vector4(float(brow_style), _skew_shown, 0.0, 0.0), 5)


func _set4(param: StringName, v: Vector4, slot: int) -> void :
	match slot:
		0:
			if v == _p_lid:
				return
			_p_lid = v
		1:
			if v == _p_brow:
				return
			_p_brow = v
		2:
			if v == _p_eye:
				return
			_p_eye = v
		3:
			if v == _p_face:
				return
			_p_face = v
		4:
			if v == _p_iris:
				return
			_p_iris = v
		5:
			if v == _p_style:
				return
			_p_style = v
	var mat =  _head.material_override as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter(param, v)


func write_net(w: NetWriter) -> void :
	var b =  w.buf
	b.put_u8(1 | (2 if alive else 0) | (4 if eyes_closed else 0) | (8 if stare else 0) | (16 if dead else 0))
	b.put_u8(clampi(roundi(lid * 255.0), 0, 255))
	b.put_u8(_nib(_t_ache) | (_nib(_t_weary) << 4))
	b.put_u8(_nib(_t_faint) | (_nib(_t_daze) << 4))
	b.put_u8(_nib(_t_fury) | (_nib(_t_air) << 4))
	b.put_u8(_nib(maxf(_t_shock, 0.0)) | (_nib(_t_brain) << 4))
	b.put_u8(hits)
	b.put_u8(clampi(roundi(hit_power * 255.0), 0, 255))


static func write_none(w: NetWriter) -> void :
	w.buf.put_u64(0)


static func read_net(r: NetReader, face: DollFace) -> void :
	var b =  PackedByteArray()
	for i in 8:
		b.append(r.u8())
	if not r.ok or face == null or b[0] & 1 == 0:
		return
	face.net_driven = true
	face.alive = b[0] & 2 != 0
	face.eyes_closed = b[0] & 4 != 0
	face.stare = b[0] & 8 != 0
	face.dead = b[0] & 16 != 0
	face.lid = float(b[1]) / 255.0
	face._t_ache = float(b[2] & 15) / 15.0
	face._t_weary = float(b[2] >> 4) / 15.0
	face._t_faint = float(b[3] & 15) / 15.0
	face._t_daze = float(b[3] >> 4) / 15.0
	face._t_fury = float(b[4] & 15) / 15.0
	face._t_air = float(b[4] >> 4) / 15.0
	face._t_shock = float(b[5] & 15) / 15.0
	face._t_brain = float(b[5] >> 4) / 15.0
	if face._net_hits >= 0 and b[6] != face._net_hits:
		face._kick(float(b[7]) / 255.0)
	face._net_hits = b[6]


static func _nib(v: float) -> int:
	return clampi(roundi(v * 15.0), 0, 15)
