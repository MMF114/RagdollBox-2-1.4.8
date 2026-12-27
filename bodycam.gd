class_name Bodycam
extends Node

enum Mount{OFF, CHIN, SHOULDER, HELMET, TOP}
const SHADER =  preload("res://resources/fx/shaders/bodycam.gdshader")
const MOUNTS =  {
	Mount.CHIN: {"part": "head", "at": Vector3(0.0, -0.155, 0.12), "fov": 100.0, "warp": 0.55}, 
	Mount.SHOULDER: {"part": "chestU", "at": Vector3(0.13, 0.19, 0.03), "fov": 100.0, "warp": 0.55}, 
	Mount.HELMET: {"part": "head", "at": Vector3(0.158, 0.02, 0.07), "fov": 80.0, "warp": 0.35}, 
	Mount.TOP: {"part": "head", "at": Vector3(0.0, 0.165, 0.05), "fov": 95.0, "warp": 0.5}, 
}
const STAMP_SIZE =  22
const LAYER =  -5
const LAG_W =  24.0
const LAG_ZETA =  0.55
const LAG_MAX =  deg_to_rad(18.0)
const POS_K =  260.0
const POS_D =  11.0
const POS_GAIN =  0.6
const POS_MAX =  0.04
const ROT_K =  300.0
const ROT_D =  10.0
const ROT_MAX =  0.12
const ACC_MAX =  60.0
const ACC_PITCH =  0.8
const ACC_ROLL =  0.6
const ACC_YAW =  0.2
const PART_TAU =  0.25
const PART_GAIN =  1.4
const PART_MAX =  0.1
const STEP_MIN_SPEED =  0.8
const STEP_PITCH =  0.55
const STEP_ROLL =  0.35
const STEP_YAW =  0.12
const STEP_DROP =  0.22
const STEP_GAP =  0.18
const SWAY_FREQ =  0.23
const SWAY =  Vector3(0.009, 0.006, 0.007)
const JITTER_FREQ =  11.0
const JITTER =  Vector3(0.0035, 0.0025, 0.004)
const JITTER_POS =  0.0025
const JITTER_SPEED =  6.0
const SHOT_PITCH =  0.9
const SHOT_SIDE =  0.4
const SHOT_PUSH =  0.35
const FALLING =  2.5
const VEL_TAU =  0.03
const ABERRATION =  0.012
const VIGNETTE =  0.55
const GRAIN =  0.035
const FOV_RANGE =  Vector2(40.0, 150.0)
const MOUNT_NAMES =  ["下巴", "肩膀", "头盔侧", "头顶"]

static var current: Bodycam

var player: Player
var view: Camera3D
var primary =  true
var cam: Camera3D
var _layer: CanvasLayer
var _rect: ColorRect
var _mat: ShaderMaterial
var _stamp: Label
var _unit =  ""
var mount =  Mount.OFF
var _hidden: Array[CanvasLayer] = []
var _scan =  0
var _fresh =  true
var _prev_at =  Vector3.ZERO
var _vel =  Vector3.ZERO
var _off =  Vector3.ZERO
var _off_v =  Vector3.ZERO
var _rot =  Vector3.ZERO
var _rot_v =  Vector3.ZERO
var _soff =  Vector3.ZERO
var _soff_v =  Vector3.ZERO
var _srot =  Vector3.ZERO
var _srot_v =  Vector3.ZERO
var _lag =  Quaternion.IDENTITY
var _lag_w =  Vector3.ZERO
var _part_lp =  Vector3.ZERO
var _t =  0.0
var _step_side =  1.0
var _step_wait =  0.0
var _was_rising =  false
var _shot_seen =  1.0
var _noise: FastNoiseLite


func _ready() -> void :
	if primary:
		current = self
	process_priority = 50
	cam = Camera3D.new()
	cam.name = "BodycamCamera"
	cam.near = 0.005
	add_child(cam)
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	_layer.visible = false
	add_child(_layer)
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	_layer.add_child(_rect)
	_stamp = Label.new()
	_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stamp.add_theme_font_override("font", UIStyle.font(700))
	_stamp.add_theme_font_size_override("font_size", STAMP_SIZE)
	_stamp.add_theme_color_override("font_color", Color(0.95, 0.95, 0.92))
	_stamp.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_stamp.add_theme_constant_override("outline_size", 4)
	_stamp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	_stamp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_layer.add_child(_stamp)
	_unit = "X%08X" % (hash(OS.get_unique_id() + str(Time.get_ticks_usec())) & 2147483647)
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.seed = randi()


static func first_mount() -> Mount:
	return (clampi(GameSettings.bodycam_mount, 0, 3) + 1) as Mount


func cycle() -> void :
	var first =  first_mount()
	if mount == Mount.OFF:
		mount = first
	else:
		var nxt =  (int(mount) % 4 + 1) as Mount
		mount = Mount.OFF if nxt == first else nxt
	_fresh = true


func _exit_tree() -> void :
	if current == self:
		current = null


func mode() -> int:
	if player == null or (view == null and player.role != Player.Role.LOCAL):
		return Mount.OFF
	return mount


func _view() -> Camera3D:
	return view if view != null else player.camera


func live() -> bool:
	return cam != null and cam.current


func on_head() -> bool:
	return mode() != Mount.SHOULDER


func _process(dt: float) -> void :
	var m =  mode()
	if m == Mount.OFF or not MOUNTS.has(m):
		if cam.current:
			_view().current = true
		_layer.visible = false
		_show_ui()
		_fresh = true
		return
	if not (cam.current or _view().current):
		_layer.visible = false
		_show_ui()
		_fresh = true
		return
	var spec: Dictionary = MOUNTS[m]
	_place(spec, clampf(dt, 0.0, 0.05))
	cam.fov = clampf(float(spec.fov) + GameSettings.bodycam_fov, FOV_RANGE.x, FOV_RANGE.y)
	var src =  _view()
	cam.cull_mask = src.cull_mask
	cam.attributes = src.attributes
	cam.environment = src.environment
	cam.current = true
	_mat.set_shader_parameter("strength", _warp())
	_mat.set_shader_parameter("aberration", ABERRATION * GameSettings.bodycam("aberration"))
	_mat.set_shader_parameter("vignette", VIGNETTE * GameSettings.bodycam("vignette"))
	_mat.set_shader_parameter("grain", GRAIN * GameSettings.bodycam("grain"))
	_layer.visible = true
	_stamp.visible = GameSettings.bodycam_stamp
	_stamp.text = "%sZ\nRDB2 BODYCAM %s" % [Time.get_datetime_string_from_system(true, true).replace(" ", " T"), _unit]
	_hide_ui()


func _hide_ui() -> void :
	_scan -= 1
	if _scan > 0:
		return
	_scan = 15
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var l =  n as CanvasLayer
		if not l.visible or l == _layer or not is_hud(l):
			continue
		l.visible = false
		_hidden.append(l)


func _show_ui() -> void :
	_scan = 0
	for l in _hidden:
		if is_instance_valid(l):
			l.visible = true
	_hidden.clear()


static func is_hud(l: CanvasLayer) -> bool:
	if l is ChatBox:
		return not (l as ChatBox).is_open()
	return l is WeaponHUD or l is NetHUD or l is DebugHUD or l is DeathScreen or l is AcNotice


func _place(spec: Dictionary, dt: float) -> void :
	var part =  player.ragdoll.part_transform(str(spec.part))
	var basis =  part.basis.orthonormalized()
	var at =  part.origin + basis * (spec.at as Vector3)
	var worn =  basis * Basis(Vector3.UP, PI)
	var look =  _view().global_basis.orthonormalized()
	if _fresh or dt <= 0.0:
		_reset(at, look, worn)
	if player.is_down():
		_reset(at, look, worn)
		cam.global_position = at
		cam.global_basis = worn
		return
	_t += dt
	var v =  _vel.lerp((at - _prev_at) / dt, 1.0 - exp( - dt / VEL_TAU))
	var acc =  ((v - _vel) / dt).limit_length(ACC_MAX)
	_prev_at = at
	var lag =  _follow(look, dt)
	var local_acc =  lag.inverse() * acc
	var speed =  Vector2(v.x, v.z).length()
	_steps(v, speed, dt)
	_shots()
	_vel = v
	_off_v += ( - POS_K * _off - POS_D * _off_v - acc * POS_GAIN) * dt
	_off = (_off + _off_v * dt).limit_length(POS_MAX)
	var drive =  Vector3( - local_acc.y * ACC_PITCH, local_acc.x * ACC_YAW, - local_acc.x * ACC_ROLL)
	_rot_v += ( - ROT_K * _rot - ROT_D * _rot_v + drive) * dt
	_rot = (_rot + _rot_v * dt).limit_length(ROT_MAX)
	_soff_v += ( - POS_K * _soff - POS_D * _soff_v) * dt
	_soff = (_soff + _soff_v * dt).limit_length(POS_MAX)
	_srot_v += ( - ROT_K * _srot - ROT_D * _srot_v) * dt
	_srot = (_srot + _srot_v * dt).limit_length(ROT_MAX)
	var rel =  look.inverse() * worn
	var rv =  _rotvec(Quaternion(rel))
	_part_lp += (rv - _part_lp) * (1.0 - exp( - dt / PART_TAU))
	var hp =  ((rv - _part_lp) * PART_GAIN).limit_length(PART_MAX)
	var run =  clampf(speed / JITTER_SPEED, 0.0, 1.0)
	var wob =  Vector3(_n(0.0, SWAY_FREQ) * SWAY.x, _n(37.0, SWAY_FREQ) * SWAY.y, _n(71.0, SWAY_FREQ) * SWAY.z)
	wob += Vector3(_n(113.0, JITTER_FREQ) * JITTER.x, _n(151.0, JITTER_FREQ) * JITTER.y, _n(197.0, JITTER_FREQ) * JITTER.z) * run
	var ks =  GameSettings.bodycam("shake")
	var kr =  GameSettings.bodycam("recoil")
	var kl =  GameSettings.bodycam("lag")
	var shown =  lag
	if kl != 1.0:
		shown = _rotbasis(_rotvec(Quaternion(lag) * Quaternion(look).inverse()) * kl) * look
	var shake =  Basis.from_euler((_rot + wob) * ks + _srot * kr)
	var final =  shown * _rotbasis(hp * ks) * shake
	var jit =  Vector3(_n(233.0, JITTER_FREQ), _n(271.0, JITTER_FREQ), 0.0) * JITTER_POS * run * ks
	var pos =  at + _off * ks + _soff * kr + final * jit
	var k =  smoothstep(0.0, 1.0, player._recover_k)
	if k < 1.0:
		cam.global_basis = Basis(Quaternion(worn).slerp(Quaternion(final.orthonormalized()), k))
		cam.global_position = pos
	else:
		cam.global_basis = final.orthonormalized()
		cam.global_position = pos


func _reset(at: Vector3, look: Basis, worn: Basis) -> void :
	_fresh = false
	_prev_at = at
	_vel = Vector3.ZERO
	_off = Vector3.ZERO
	_off_v = Vector3.ZERO
	_rot = Vector3.ZERO
	_rot_v = Vector3.ZERO
	_soff = Vector3.ZERO
	_soff_v = Vector3.ZERO
	_srot = Vector3.ZERO
	_srot_v = Vector3.ZERO
	_lag = Quaternion(look)
	_lag_w = Vector3.ZERO
	_part_lp = _rotvec(Quaternion(look.inverse() * worn))
	_step_wait = 0.0
	_was_rising = false
	var gun =  player.weapon as FPWeapon
	_shot_seen = gun._since_shot if gun != null else 1.0


func _follow(look: Basis, dt: float) -> Basis:
	var target =  Quaternion(look)
	var e =  _rotvec(target * _lag.inverse())
	if e.length() > LAG_MAX:
		_lag = Quaternion(_rotbasis(e.normalized() * (e.length() - LAG_MAX))) * _lag
		e = e.normalized() * LAG_MAX
	_lag_w += (LAG_W * LAG_W * e - 2.0 * LAG_ZETA * LAG_W * _lag_w) * dt
	_lag = (Quaternion(_rotbasis(_lag_w * dt)) * _lag).normalized()
	return Basis(_lag)


func _steps(v: Vector3, speed: float, dt: float) -> void :
	_step_wait -= dt
	var rising =  v.y > 0.05
	if rising and not _was_rising and speed >= STEP_MIN_SPEED and _step_wait <= 0.0 and absf(v.y) < FALLING:
		_step_wait = STEP_GAP
		_step_side = - _step_side
		var k =  clampf(speed / JITTER_SPEED, 0.25, 1.2)
		_rot_v += Vector3( - STEP_PITCH * k * randf_range(0.7, 1.1), STEP_YAW * k * _step_side * randf_range(0.5, 1.0), 
			STEP_ROLL * k * _step_side * randf_range(0.6, 1.0))
		_off_v.y -= STEP_DROP * k
	_was_rising = rising


func _shots() -> void :
	var gun =  player.weapon as FPWeapon
	if gun == null:
		_shot_seen = 1.0
		return
	if gun._since_shot < _shot_seen:
		_srot_v += Vector3(SHOT_PITCH * randf_range(0.8, 1.1), SHOT_SIDE * randf_range(-1.0, 1.0), 
			SHOT_SIDE * randf_range(-1.0, 1.0))
		_soff_v += cam.global_basis.z * SHOT_PUSH
	_shot_seen = gun._since_shot


func _n(lane: float, freq: float) -> float:
	return _noise.get_noise_2d(_t * freq, lane)


static func _rotvec(q: Quaternion) -> Vector3:
	var n =  q.normalized()
	if n.w < 0.0:
		n = - n
	var s =  Vector3(n.x, n.y, n.z)
	var l =  s.length()
	if l < 1e-06:
		return s * 2.0
	return s / l * 2.0 * atan2(l, n.w)


static func _rotbasis(r: Vector3) -> Basis:
	var a =  r.length()
	if a < 1e-07:
		return Basis.IDENTITY
	return Basis(r / a, a)


func center_scale() -> float:
	var size =  get_viewport().get_visible_rect().size
	var aspect =  size.x / maxf(size.y, 1.0)
	var k =  _warp()
	return 1.0 + k * (aspect * aspect + 1.0) * 0.25


func to_screen(p: Vector2) -> Vector2:
	var rect =  get_viewport().get_visible_rect()
	var aspect =  rect.size.x / maxf(rect.size.y, 1.0)
	var k =  _warp()
	var norm =  1.0 + k * (aspect * aspect + 1.0) * 0.25
	var s =  Vector2((p.x / rect.size.x - 0.5) * aspect, p.y / rect.size.y - 0.5)
	var want =  s.length() * norm
	if want < 1e-06:
		return p
	var r =  want
	for i in 8:
		r -= (r + k * r * r * r - want) / (1.0 + 3.0 * k * r * r)
	var d =  s * (r / s.length())
	return Vector2((d.x / aspect + 0.5) * rect.size.x, (d.y + 0.5) * rect.size.y)


func _warp() -> float:
	var m =  mode()
	return float((MOUNTS[m] as Dictionary).warp) * GameSettings.bodycam("warp") if MOUNTS.has(m) else 0.0
