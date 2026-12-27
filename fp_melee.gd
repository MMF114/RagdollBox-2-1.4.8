class_name FPMelee
extends FPItem

const ATTACKS =  ["chop", "backhand", "overhead", "rising"]
const CLAV_FWD =  ["Clav_R.fwd", "Clav_L.fwd"]
const CLAV_UP =  ["Clav_R.up", "Clav_L.up"]
const HIT_SOCKETS =  ["Hit_Claw", "Hit_Neck", "Hit_Bar", "Hit_Tip", "Hit_Edge"]
const HIT_RADIUS =  0.1
const HIT_POWER =  0.7
const AIM_RANGE =  2.5
const FADE =  0.1
const HOLD_PITCH_FOLLOW =  0.6
const SWING_PITCH_FOLLOW =  0.9
const VIEW_REACH =  1.0
const DEFAULT_IMPACT =  {"impulse": 34.0, "hitstop": 0.08, "kick": [0.5, 0.0, 0.0], "lift": 0.0, "shake": 0.06}
const PARRY_IN =  "block_in"
const PARRY_HOLD =  "block"
const PARRY_HIT =  "block_hit"
const PARRY_DOWN =  0.8
const PARRY_PITCH_FOLLOW =  0.85
const PARRY_STOP =  0.14
const PARRY_KICK =  Vector3(-0.9, 0.35, 0.5)
const PARRY_SHAKE =  0.07
const PARRY_TAKE_KICK =  Vector3(0.6, 0.0, 0.25)
const PARRY_TAKE_SHAKE =  0.05
const PARRY_POWER =  0.6
const BREAK_LOCK =  0.9
const CLEAR_PARTS =  ["chestU", "chestL", "waist", "pelvis", "thighL", "thighR"]
const CLEAR_MARGIN =  0.02
const CLEAR_SHOULDER =  0.18
const CLEAR_ITERS =  4
const CLEAR_POLE_AXIS =  0.35
const CLEAR_SOFT =  0.06
const CLEAR_MAX =  0.5
const CLEAR_REACH =  1.02
const CLEAR_DONE =  0.004
const CLEAR_IN =  15.0
const CLEAR_OUT =  10.0
const PERFECT_POWER =  1.6
const PERFECT_KICK =  1.8
const PERFECT_FADE =  0.25
const BREAK_POWER =  0.7
const BREAK_KICK =  Vector3(1.6, -0.5, 0.9)
const BREAK_SHAKE =  0.12
const HEAVY_WIND =  "heavy_wind"
const HEAVY =  "heavy"
const HOLD_T =  0.18
const LIGHT_CATCHUP =  0.08
const TAP_FADE =  0.06
const MORPH_FADE =  0.16
const CHARGE_TREMBLE =  0.0025
const INSPECT_FADE =  0.22
const SPECIAL_PARRY_DOWN =  3.0
const CAST_TIME =  0.32
const CAST_ML =  2.6
const CAST_MIN_SPEED =  1.2
const CAST_SPACING =  0.035
const CAST_MAX =  4
const CAST_DROP =  Vector2(0.03, 0.14)
const CAST_KEEP =  Vector2(0.75, 1.05)
const CAST_JITTER =  0.25
const BLOOD_PER_HIT =  0.34
const BLOOD_DRY =  40.0
const BLOOD_TICK =  0.25
const BLUNT_BLOOD =  preload("res://resources/fx/shaders/blunt_blood.gdshader")
const BLUNT_BLOOD_REACH =  Vector3(0.25, 0.07, 0.16)
const BLUNT_CAST_REACH =  1.2
const FACE_R =  0.022
const SPLIT_LINE =  Vector2(0.02, 0.05)
const SPLIT_WIDTH =  Vector2(0.003, 0.005)

static var parries =  0
static var breaks =  0

const SOUNDS =  {
	"draw": "wpn_crowbar_draw", 
	"holster": "wpn_crowbar_holster", 
	"swing": "fist_swing", 
	"hit_flesh": "melee_hit_flesh", 
	"hit_metal": "melee_hit_metal", 
	"hit_concrete": "melee_hit_concrete", 
	"hit_wood": "melee_hit_wood", 
	"inspect_grip": "wpn_glock17_draw", 
	"inspect_spin": "fist_swing", 
}

var carry: WeaponCarry
var act_code =  0

var _grip_local: Array[Transform3D] = []
var _heads: Array[Node3D] = []
var _head_prev: Array[Vector3] = []
var _hit_now =  false
var _snapped =  false
var _fit_tried =  false

var _prev_clip =  ""
var _turns: Array[int] = []
var _prev_t =  0.0
var _fade_k =  1.0
var _fade_time =  FADE
var _can_chain =  false
var _queued =  false
var _was_trigger =  false
var _last_attack =  ""
var _stop_t =  0.0
var _kick =  Vector3.ZERO
var _kick_v =  Vector3.ZERO
var _kick_spring =  Vector2(30.0, 0.45)
var _view =  Vector3.ZERO
var _guard: Dictionary = {}
var _aim_k =  0.0
var _aim_time =  0.16
var _active =  false
var _landed_now =  false
var _driving =  false
var _sway =  Transform3D.IDENTITY
var charge =  0.0
var _press_t =  0.0
var _held_for =  0.0
var _pending =  false
var _release_pending =  false
var _par_p =  0.0
var _par_clip =  PARRY_HOLD
var _par_t =  0.0
var _par_lock =  0.0
var _par_want =  false
var _par_clean =  false
var _par_rise =  0.0
var _tremble_s =  0.0
var _clear =  Vector3.ZERO
static var body_clear =  OS.get_environment("RDB2_MELEE_CLEAR") != "0"
var _cast_t =  0.0
var _cast_ml =  0.0
var _blood =  0.0
var _blood_age =  0.0
var _blood_tick =  0.0
var _blood_mats: Array[ShaderMaterial] = []
var _cast_heads: Array[int] = []


func setup(item_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	super.setup(item_def, owner_player, arm_ik)
	_guard = def.sidecar.get("hold", {}).get("body", {})
	for key in WeaponDef.HAND_KEYS:
		_grip_local.append(def.sockets.get("IK_Grip_" + key, Transform3D.IDENTITY))
	_build_visual()
	var slot =  WeaponCarry.slot_for(def.id)
	if slot != "":
		carry = WeaponCarry.new(slot, _grip_local[0], _hand_offset[0])
		_fit_carry()


func _build_visual() -> void :
	var inst =  def.fp_scene.instantiate()
	weapon = inst.get_node("FP_Root/" + def.root_name) as Node3D
	_clear_owner(weapon)
	weapon.get_parent().remove_child(weapon)
	inst.free()
	add_child(weapon)
	weapon.transform = Transform3D.IDENTITY
	if build != "":
		Gunsmith.dress(weapon, def.id, build)
	for key in HIT_SOCKETS:
		var n =  weapon.get_node_or_null(NodePath(key)) as Node3D
		if n != null:
			_heads.append(n)
			_head_prev.append(Vector3.ZERO)
	if _heads.is_empty():
		push_warning("FPMelee: %s has none of %s to strike with" % [def.id, HIT_SOCKETS])
	for i in _heads.size():
		_cast_heads.append(i)
	if melee_kind() == "blunt":
		_blunt_blood()


func _in_weapon(n: Node) -> Transform3D:
	var xf =  Transform3D.IDENTITY
	var up =  n
	while up != weapon and up != null:
		if up is Node3D:
			xf = (up as Node3D).transform * xf
		up = up.get_parent()
	return xf


func _blunt_blood() -> void :
	var grip =  weapon.get_node_or_null("IK_Grip_R") as Node3D
	if grip == null or _heads.is_empty():
		return
	var g =  _in_weapon(grip).origin
	var centre =  g
	for h in _heads:
		var at =  _in_weapon(h).origin
		if at.distance_to(g) > centre.distance_to(g):
			centre = at
	var reach =  clampf(BLUNT_BLOOD_REACH.x * centre.distance_to(g), BLUNT_BLOOD_REACH.y, BLUNT_BLOOD_REACH.z)
	_cast_heads.clear()
	for i in _heads.size():
		if _in_weapon(_heads[i]).origin.distance_to(centre) <= reach * BLUNT_CAST_REACH:
			_cast_heads.append(i)
	var look =  randf() * 10.0
	var stack: Array[Node] = [weapon]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi =  n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var inv =  _in_weapon(mi).affine_inverse()
		var m =  ShaderMaterial.new()
		m.shader = BLUNT_BLOOD
		m.set_shader_parameter("centre", inv * centre)
		m.set_shader_parameter("reach", reach * inv.basis.get_scale().x)
		m.set_shader_parameter("seed", look)
		mi.material_overlay = m
		_blood_mats.append(m)


func bloodied() -> void :
	_cast_t = CAST_TIME
	_cast_ml = CAST_ML
	_blood = minf(1.0, _blood + BLOOD_PER_HIT)
	_blood_age = 0.0
	_set_blood()


func _set_blood() -> void :
	var dry =  clampf(_blood_age / BLOOD_DRY, 0.0, 1.0)
	for m in _blood_mats:
		m.set_shader_parameter("amount", _blood)
		m.set_shader_parameter("dry", dry)


func _tick_blood(dt: float) -> void :
	if _blood <= 0.0 or _blood_age >= BLOOD_DRY:
		return
	_blood_age += dt
	_blood_tick -= dt
	if _blood_tick <= 0.0:
		_blood_tick = BLOOD_TICK
		_set_blood()


func hit_radius() -> float:
	return HIT_RADIUS


func perm_for(button: int) -> String:
	return "melee" if button == 0 else ""


func _attacks() -> Array:
	var own: Array = def.sidecar.get("attacks", [])
	return own if not own.is_empty() else ATTACKS


func _view_reach() -> float:
	return float(def.sidecar.get("melee", {}).get("reach", VIEW_REACH))


static func blow(body: Object, point: Vector3, dir: Vector3, impulse: float) -> void :
	var rd =  (body as DollPart).ragdoll if body is DollPart else null
	if rd != null:
		rd.blow = true
	body.take_hit(point, dir, impulse)
	if rd != null:
		rd.blow = false


static func scrape(body: Object, point: Vector3, normal: Vector3, dir: Vector3, impulse: float, damage =  1.0, 
		heft =  0.0) -> Dictionary:
	var part =  body as DollPart
	if part == null or part.ragdoll == null:
		return {}
	var impacts =  part.ragdoll.get_node_or_null("Impacts") as DollImpacts
	if impacts == null:
		return {}
	return impacts.melee(part.part_name, point, normal, dir, impulse, damage, heft)


func heft() -> float:
	if def == null or melee_kind() != "blunt":
		return 0.0
	return float(DroppedWeapon.MASS.get(def.id, DroppedWeapon.MASS_DEFAULT))


func face_radius() -> float:
	return FACE_R * pow(maxf(heft(), 0.1), 1.0 / 3.0)


func _crush(body: Object, point: Vector3, normal: Vector3, dir: Vector3, hurt: Dictionary) -> bool:
	var part =  body as DollPart
	var armor =  DollArmor.of(body)
	if part == null or (armor != null and armor.covers(part, point, - normal)):
		return false
	var lac =  float(hurt.get("lac", 0.0))
	var cave =  float(hurt.get("cave", 0.0))
	var marks =  int(hurt.get("marks", 0))
	var wet =  DollBleeding.wet_at(body, point, BloodSpray.BLUNT_WET_R) > 0.0
	if lac <= 0.0 and cave <= 0.0 and marks == 0 and not wet:
		return false
	if lac > 0.0:
		var impacts =  part.ragdoll.get_node_or_null("Impacts") as DollImpacts
		var along =  normal.cross(dir - normal * dir.dot(normal))
		if impacts != null and along.length_squared() > 1e-08:
			impacts.cut(part.part_name, point, normal, along.normalized(), lerpf(SPLIT_LINE.x, SPLIT_LINE.y, lac), 
				lerpf(SPLIT_WIDTH.x, SPLIT_WIDTH.y, lac), true)
	var hit_seed =  randi() | 1
	WeaponFX.of(self).land_hit(0, body, point, normal, dir, "flesh", cave, hit_seed, 0.0, true, -1.0, false, false, true, 
		false, {}, false, lac, face_radius(), marks)
	if wet:
		bloodied()
	return wet


func _play(clip_name: String) -> void :
	var from =  clip
	var from_t =  clip_t
	super._play(clip_name)
	if clip != clip_name:
		return
	_turns.append(_windows(clip_name))
	if _turns.size() > 2:
		_turns.pop_front()
	if clip_name == HEAVY:
		charge = _charge_of(from_t) if from == HEAVY_WIND else 0.0
	elif clip_name == HEAVY_WIND:
		_release_pending = false
		charge = 0.0
	_can_chain = false
	_active = false
	_landed_now = false
	if from != "":
		_prev_clip = from
		_prev_t = from_t
		_fade_k = 0.0
		_fade_time = FADE
		var t0 =  float((def.sidecar.clips[clip_name] as Dictionary).get("from", {}).get(from, 0.0))
		if t0 > 0.0:
			_seek(t0)
	var idx: int = (def.sidecar.clips.keys() as Array).find(clip_name)
	if idx >= 0 and idx < 31:
		act_code = ((clip_serial & 7) << 5) | (idx + 1)


func _windows(clip_name: String) -> int:
	var n =  0
	for ev in def.clip_events(clip_name):
		var kind =  str((ev as Dictionary).get("type", ""))
		if kind == "hit_on" or kind == "attack_hit":
			n += 1
	return n


func take_turn() -> bool:
	for i in _turns.size():
		if _turns[i] > 0:
			_turns[i] -= 1
			return true
	return false


func play_code(code: int) -> void :
	var idx =  (code & 31) - 1
	var names: Array = def.sidecar.clips.keys()
	if idx >= 0 and idx < names.size() and equipped:
		play_remote(str(names[idx]))


func _fit_carry() -> void :
	var claw =  weapon.get_node_or_null("Hit_Claw") as Node3D
	var chisel =  weapon.get_node_or_null("Hit_Chisel") as Node3D
	var shaft =  weapon.get_node_or_null("Hit_Bar") as Node3D
	if claw == null or chisel == null or shaft == null:
		var tip =  weapon.get_node_or_null("Hit_Tip") as Node3D
		var butt =  weapon.get_node_or_null("Butt") as Node3D
		if tip != null and butt != null:
			carry.fit_long_weapon(tip.position - butt.position, Vector3.UP, (tip.position + butt.position) * 0.5)
			return
		push_warning("FPMelee: %s has no Hit_Claw/Hit_Chisel/Hit_Bar to hang it by" % def.id)
		return
	var length =  claw.position - chisel.position
	var normal =  (claw.position - shaft.position).cross(chisel.position - shaft.position)
	carry.fit_long_weapon(length, normal.cross(length), (claw.position + chisel.position) * 0.5)


func update(dt: float, eye: Vector3, view_pitch: float, yaw: float, body: Transform3D) -> void :
	if def == null:
		return
	if not _fit_tried:
		_fit_to_mount()
	dt = minf(dt, 1.0 / 30.0)
	if reholding():
		trigger = false
		ads = false
	if trigger:
		_press_t += dt
		_held_for = _press_t
	else:
		_press_t = 0.0
	if is_inspecting() and (ads or (player != null and player.is_sprinting())):
		cancel_inspect()
	_tick_parry(dt)
	var e =  _tick_melee(dt)
	ik.arm_weight = 1.0 if carry != null else e
	ik.twist_weight = e if def.sidecar.hold.two_handed else 0.0
	if not visible:
		aim_valid = false
		return

	var rest_follow =  lerpf(HOLD_PITCH_FOLLOW, PARRY_PITCH_FOLLOW, smoothstep(0.0, 1.0, parry_k()))
	var hold =  _hold_frame(eye, view_pitch, yaw, rest_follow, SWING_PITCH_FOLLOW)
	var w_fp =  _sample("weapon")
	if carry == null:
		w_fp = _holster_drop(e) * w_fp
	_sway = motion.update(dt, player, view_pitch, yaw, 0.0, true, _special_playing(), w_fp * _grip_local[0].origin)
	w_fp = _sway * w_fp

	_place_hands(dt, hold, body, w_fp)
	w_fp.origin += _relief

	var g =  hold * w_fp
	if carry != null and _equip_k < 1.0:
		g = carry.pose(_equip_k, carry.frame(player.avatar), g, ik, def.sidecar.hold.two_handed)
	g = _rehold(dt, g)
	global_transform = g
	follow_loose_hand()

	_tick_hits()
	_tick_castoff(dt)
	_remember_heads()
	_update_aim_point()


func _tick_castoff(dt: float) -> void :
	_tick_blood(dt)
	if _cast_t <= 0.0 or _cast_ml <= 0.0 or dt <= 0.0:
		return
	_cast_t -= dt
	if _stop_t > 0.0:
		return
	var fx =  BloodFX.of(self)
	if fx == null:
		return
	for i in _cast_heads:
		var now =  _heads[i].global_position
		var step =  now - _head_prev[i]
		var v =  step / dt
		var sp =  v.length()
		if sp < CAST_MIN_SPEED or _head_prev[i] == Vector3.ZERO:
			continue
		var count =  mini(CAST_MAX, BloodSpray._count(step.length() / CAST_SPACING))
		for c in count:
			if _cast_ml <= 0.0:
				return
			var ml =  minf(_cast_ml, randf_range(CAST_DROP.x, CAST_DROP.y))
			_cast_ml -= ml
			var at =  _head_prev[i].lerp(now, randf())
			var vel =  v * randf_range(CAST_KEEP.x, CAST_KEEP.y) + FXParticles.unit() * CAST_JITTER
			fx.castoff(at, vel, ml, player)


func inspect() -> void :
	if clip != "" or not equipped or _equip_k < 1.0 or reholding() or parry_k() > 0.0 or not def.has_clip("inspect"):
		return
	if player != null and player.is_sprinting():
		return
	_play("inspect")
	if clip == "inspect":
		_can_chain = true


func cancel_inspect() -> void :
	if not is_inspecting():
		return
	_prev_clip = clip
	_prev_t = clip_t
	_fade_k = 0.0
	_fade_time = INSPECT_FADE
	clip = ""


func _on_clip_end() -> void :
	if clip == HEAVY_WIND:
		clip_t = def.clip_duration(HEAVY_WIND)
		return
	super._on_clip_end()


func can_block() -> bool:
	return not (self is FPFists) and def != null and def.has_clip(PARRY_IN)


func parry_k() -> float:
	if not can_block():
		return 0.0
	return _par_p / maxf(def.clip_duration(PARRY_IN), 0.01)


func blocking() -> bool:
	return can_block() and equipped and visible and parry_k() > 0.5 and player != null and not player.is_down()


func _tick_parry(dt: float) -> void :
	if not can_block():
		return
	_par_lock = maxf(0.0, _par_lock - dt)
	var want =  ads and equipped and _equip_k >= 1.0 and _par_lock <= 0.0 and not MeleeGuard.locked(player)\
	and (clip == "" or _can_chain or clip == HEAVY_WIND)
	if want and not _par_want:
		_par_clean = _par_p <= 0.0
		_par_rise = 0.0
	_par_want = want
	if want:
		_par_rise += dt
	var dur =  def.clip_duration(PARRY_IN)
	_par_p = clampf(_par_p + dt * (1.0 if want else - (SPECIAL_PARRY_DOWN if _special_playing() else PARRY_DOWN)), 0.0, dur)
	if player != null and player.melee_guard != null:
		player.melee_guard.hold(blocking())
	_par_t += dt
	if _par_clip == PARRY_HOLD:
		if def.has_clip(PARRY_HOLD):
			_par_t = fmod(_par_t, def.clip_duration(PARRY_HOLD))
	elif not def.has_clip(_par_clip) or _par_t >= def.clip_duration(_par_clip):
		_par_clip = PARRY_HOLD
		_par_t = 0.0
	if want and clip != "" and _par_p >= dur:
		_prev_clip = clip
		_prev_t = clip_t
		_fade_k = 0.0
		_fade_time = FADE
		clip = ""
		clip_t = 0.0
		_active = false
		_release_pending = false


func perfect_window() -> bool:
	return _par_clean and _par_want and _par_rise <= MeleeGuard.PERFECT_WINDOW


func parry_hit(perfect =  false) -> void :
	if not blocking():
		return
	if def.has_clip(PARRY_HIT):
		_par_clip = PARRY_HIT
		_par_t = 0.0
	_kick_v += PARRY_TAKE_KICK * (0.5 if perfect else 1.0)
	if player.role == Player.Role.LOCAL:
		player.shake.add(PARRY_TAKE_SHAKE)


func guard_break(lock =  BREAK_LOCK) -> void :
	if not can_block():
		return
	_par_lock = maxf(_par_lock, lock)
	_par_want = false
	_par_p *= 0.35
	_par_clip = PARRY_HOLD
	_kick_v += BREAK_KICK
	if player.role == Player.Role.LOCAL:
		player.shake.add(BREAK_SHAKE)


func guard_segment() -> Array:
	if weapon == null:
		return []
	var a =  weapon.global_position
	var b =  a
	var far =  -1.0
	for h in _heads:
		var d =  a.distance_to(h.global_position)
		if d > far:
			far = d
			b = h.global_position
	if far <= 0.01:
		return []
	return [a, b]


func parry_point(near: Vector3) -> Vector3:
	if weapon == null:
		return near
	var a =  weapon.global_position
	var b =  a
	var far =  -1.0
	for h in _heads:
		var d =  a.distance_to(h.global_position)
		if d > far:
			far = d
			b = h.global_position
	var ab =  b - a
	var k =  clampf((near - a).dot(ab) / maxf(ab.length_squared(), 1e-06), 0.0, 1.0)
	return a + ab * k


func _charge_of(t: float) -> float:
	if not def.has_clip(HEAVY_WIND):
		return 0.0
	var cock =  float((def.sidecar.clips[HEAVY_WIND] as Dictionary).get("cock", 0.35))
	var dur =  def.clip_duration(HEAVY_WIND)
	return clampf((t - cock) / maxf(dur - cock, 0.01), 0.0, 1.0)


func charging() -> float:
	return _charge_of(clip_t) if clip == HEAVY_WIND else -1.0


func _drives_clips() -> bool:
	if player == null:
		return false
	return player is NpcHands or player.role == Player.Role.LOCAL


func _tick_heavy() -> bool:
	if not def.has_clip(HEAVY_WIND) or not _drives_clips():
		return false
	var pressed =  trigger and not _was_trigger
	_was_trigger = trigger
	_queued = false
	if clip == HEAVY_WIND:
		_pending = false
		if not trigger:
			_release_pending = true
		var cock =  float((def.sidecar.clips[HEAVY_WIND] as Dictionary).get("cock", 0.35))
		if _release_pending and clip_t >= cock:
			_play(HEAVY)
			_swung()
		return true
	if pressed:
		_pending = true
	if not _pending:
		return true
	if not equipped or _equip_k < 1.0 or _winded():
		_pending = false
		return true
	var busy =  clip != "" and not _can_chain
	if trigger:
		if _press_t >= HOLD_T and not busy:
			_pending = false
			var from =  clip
			_play(HEAVY_WIND)
			if from != "":
				_fade_time = MORPH_FADE
		return true
	if busy:
		return true
	_pending = false
	var from_idle =  clip == ""
	_start_attack()
	if from_idle and clip != "":
		_seek(minf(_held_for, LIGHT_CATCHUP))
		_prev_clip = ""
		_prev_t = 0.0
		_fade_k = 0.0
		_fade_time = TAP_FADE
	return true


func _swung() -> void :
	if player != null and player.camera != null:
		NpcEvents.swung(player, player.camera.global_position, - player.camera.global_basis.z, _view_reach())


func _tick_melee(dt: float) -> float:
	_tremble_s = fmod(_tremble_s + dt, 600.0)
	_tick_equip(dt)
	_tick_attack()
	if _stop_t > 0.0:
		_stop_t -= dt
	else:
		_tick_clip(dt)
		if _fade_k < 1.0:
			_fade_k = minf(1.0, _fade_k + dt / _fade_time)
			_prev_t = minf(_prev_t + dt, def.clip_duration(_prev_clip) if def.has_clip(_prev_clip) else 0.0)
	_tick_kick(dt)
	_aim_k = move_toward(_aim_k, 1.0 if clip != "" and not _can_chain else 0.0, dt / _aim_time)
	var e =  smoothstep(0.0, 1.0, _equip_k)
	_apply_body(e * _rehold_u())
	return e


func _apply_body(e: float) -> void :
	_driving = true
	ik.head_steady = e
	ik.body_hips = _float("Body.hips") * e
	ik.body_twist = _float("Body.twist") * e
	ik.body_lean = _float("Body.lean") * e
	ik.body_side = _float("Body.side") * e
	for i in 2:
		ik.clav_fwd[i] = _float(CLAV_FWD[i]) * e
		ik.clav_up[i] = _float(CLAV_UP[i]) * e
	_view = Vector3(_float("View.pitch"), _float("View.yaw"), _float("View.roll")) * e


func _hold_frame(eye: Vector3, view_pitch: float, yaw: float, rest_follow: float, swing_follow: float) -> Transform3D:
	var follow =  lerpf(rest_follow, swing_follow, smoothstep(0.0, 1.0, _aim_k))
	return Transform3D(Basis.from_euler(Vector3(hold_pitch(view_pitch * follow), yaw, 0.0)), eye)


func _rest_hand(i: int) -> Transform3D:
	return _grip_local[i]


func _update_relief(dt: float, hold: Transform3D, hands_w: Array[Transform3D], spaces: Array[float]) -> void :
	super._update_relief(dt, hold, hands_w, spaces)
	var want =  _body_clear(hold, hands_w, spaces) if body_clear else Vector3.ZERO
	_clear = _clear.lerp(want, 1.0 - exp( - (CLEAR_IN if want.length_squared() > _clear.length_squared() else CLEAR_OUT) * dt))
	if _clear.length_squared() > 1e-08:
		_relief += hold.basis.inverse() * _clear


static func _elbow_at(s: Vector3, wrist: Vector3, pole_w: Vector3, l: float, fwd: Vector3) -> Vector3:
	var d =  wrist - s
	var dist =  d.length()
	if dist < 0.0001 or l < 0.0001:
		return s
	var dir =  d / dist
	var dist_c =  clampf(dist, 0.01, l * 2.0 * 0.9995)
	var pole =  pole_w.normalized()
	var along =  pole.dot(dir)
	pole -= dir * along
	var near_axis =  1.0 - smoothstep(0.0, CLEAR_POLE_AXIS, pole.length())
	if near_axis > 0.0:
		var limit =  - fwd * along
		pole += (limit - dir * limit.dot(dir)) * near_axis
	if pole.length_squared() < 1e-08:
		return s + dir * l
	var cos_a =  clampf(dist_c / (2.0 * l), -1.0, 1.0)
	return s + dir * (cos_a * l) + pole.normalized() * (sqrt(1.0 - cos_a * cos_a) * l)


func _body_clear(hold: Transform3D, hands_w: Array[Transform3D], spaces: Array[float]) -> Vector3:
	if player == null or player.avatar == null or ik == null:
		return Vector3.ZERO
	var boxes: Array = []
	for part_name in CLEAR_PARTS:
		var mi =  player.avatar.part(part_name)
		if mi != null and mi.mesh != null:
			boxes.append([mi.global_transform.affine_inverse(), mi.mesh.get_aabb().grow(CLEAR_MARGIN)])
	if boxes.is_empty():
		return Vector3.ZERO
	var lift =  hold.basis * _relief
	var yb =  _yaw_basis(hold)
	var fwd =  - yb.z
	var cap =  CLEAR_MAX
	var arms: Array = []
	for i in 2:
		var sh: Vector3 = ik.shoulder_world[i]
		if spaces[i] >= 0.5 or sh == Vector3.ZERO:
			continue
		var hand =  hold * hands_w[i]
		var wrist =  hand * _wrist_in_socket[i] + lift
		var reach =  float(ik.arm_reach[i])
		var v =  wrist - sh
		var far =  maxf(reach * CLEAR_REACH, v.length())
		var b =  v.dot(fwd)
		cap = minf(cap, maxf(0.0, - b + sqrt(maxf(0.0, b * b - v.length_squared() + far * far))))
		arms.append([sh, hand.origin + lift, wrist, ik.pole_dirs[i], reach * 0.5])
	if arms.is_empty() or cap <= 0.0:
		return Vector3.ZERO
	var push =  0.0
	for _it in CLEAR_ITERS:
		var need =  _clear_need(boxes, arms, yb, fwd * push)
		if need < CLEAR_DONE:
			break
		push += need
		if push >= cap:
			break
	return fwd * minf(push, cap)


func _clear_need(boxes: Array, arms: Array, yb: Basis, off: Vector3) -> float:
	var fwd =  - yb.z
	var pts: Array[Vector3] = []
	for a in arms:
		var sh: Vector3 = a[0]
		var wrist: Vector3 = a[2] + off
		var elbow =  _elbow_at(sh, wrist, a[3], a[4], fwd)
		pts.append(a[1] + off)
		pts.append(wrist)
		pts.append(wrist.lerp(elbow, 0.5))
		pts.append(elbow)
		var up =  sh.distance_to(elbow)
		if up > CLEAR_SHOULDER:
			pts.append(sh + (elbow - sh) * (1.0 - CLEAR_SHOULDER * 0.5 / up))
	var need =  0.0
	for bx in boxes:
		var inv: Transform3D = bx[0]
		var box: AABB = bx[1]
		var f =  inv.basis * fwd
		var r =  inv.basis * yb.x
		var u =  inv.basis * Vector3.UP
		for p in pts:
			var lp =  inv * p
			if not box.has_point(lp):
				continue
			var inset =  minf(minf(_exit(box, lp, r), _exit(box, lp, - r)), minf(_exit(box, lp, u), _exit(box, lp, - u)))
			need = maxf(need, _exit(box, lp, f) * smoothstep(0.0, CLEAR_SOFT, inset))
	return need


static func _exit(box: AABB, p: Vector3, d: Vector3) -> float:
	var t =  INF
	for k in 3:
		if absf(d[k]) > 1e-06:
			t = minf(t, ((box.end[k] if d[k] > 0.0 else box.position[k]) - p[k]) / d[k])
	return t


func put_away() -> void :
	trigger = false
	ads = false
	if equipped:
		toggle_equip()


func toggle_equip() -> void :
	if equipped and clip != "":
		_prev_clip = clip
		_prev_t = clip_t
		_fade_k = 0.0
		_fade_time = maxf(FADE, _holster_time() / _handling())
		_active = false
	super.toggle_equip()


func update_stowed() -> void :
	_release_body()
	if carry == null:
		super.update_stowed()
		return
	visible = true
	aim_valid = false
	set_carried(true)
	global_transform = carry.mount(carry.frame(player.avatar))
	if not _snapped and not carry.handed():
		_snapped = carry.snap_to_body(self, player.avatar)
		if _snapped:
			global_transform = carry.mount(carry.frame(player.avatar))
	_follow_body(carry)
	_remember_heads()


func _held_pose() -> void :
	_release_body()
	_prev_clip = ""
	_fade_k = 1.0
	_stop_t = 0.0
	_queued = false
	_active = false
	_remember_heads()


func _rehold_time() -> float:
	return carry.draw_time * (1.0 - carry.reach) if carry != null else EQUIP_TIME


func _rehold_support() -> float:
	return (carry.support - carry.reach) / (1.0 - carry.reach) if carry != null else 0.5


func _release_body() -> void :
	if ik == null or not _driving:
		return
	_driving = false
	ik.head_steady = 0.0
	ik.body_hips = 0.0
	ik.body_twist = 0.0
	ik.body_lean = 0.0
	ik.body_side = 0.0
	ik.clav_fwd = [0.0, 0.0] as Array[float]
	ik.clav_up = [0.0, 0.0] as Array[float]


func stow_now() -> void :
	super.stow_now()
	_prev_clip = ""
	_fade_k = 1.0
	_stop_t = 0.0
	_queued = false
	_active = false
	_par_p = 0.0
	_par_clip = PARRY_HOLD
	_par_want = false
	_par_clean = false
	_release_pending = false
	_pending = false


func _fit_to_mount() -> void :
	_fit_tried = true
	if carry == null or _snapped:
		return
	var shown =  visible
	visible = true
	set_carried(true)
	global_transform = carry.body_mount(carry.frame(player.avatar))
	_snapped = carry.snap_to_body(self, player.avatar)
	set_carried(false)
	visible = shown


func view_kick() -> Vector3:
	if player == null or player.weapon != self:
		return Vector3.ZERO
	return _view + _kick * smoothstep(0.0, 1.0, _equip_k)


func _sample(key: String) -> Transform3D:
	var a =  def.sample(clip, key, clip_t)
	if _fade_k < 1.0:
		var b =  def.sample(_prev_clip, key, _prev_t)
		a = b.interpolate_with(a, smoothstep(0.0, 1.0, _fade_k))
	if clip == HEAVY_WIND and clip_t >= def.clip_duration(HEAVY_WIND) - 0.0001 and (key == "weapon" or key.begins_with("IK_Hand_")):
		var t =  _tremble_s
		a.origin += Vector3(sin(t * 47.0) + sin(t * 29.0) * 0.6, sin(t * 53.0) * 0.8 + sin(t * 23.0) * 0.4, 
			sin(t * 37.0) * 0.5) * float(def.sidecar.get("tremble", CHARGE_TREMBLE))
	return _parry_layer(key, a)


func _parry_layer(key: String, a: Transform3D) -> Transform3D:
	if _par_p <= 0.0 or not can_block():
		return a
	var dur =  def.clip_duration(PARRY_IN)
	var f =  smoothstep(0.0, 1.0, _par_p / dur)
	var g =  def.sample("", key, 0.0)
	var path =  def.sample(PARRY_IN, key, _par_p)
	var top =  def.sample(PARRY_IN, key, dur)
	var held =  def.sample(_par_clip, key, _par_t) if def.has_clip(_par_clip) else top
	var lift =  Quaternion.IDENTITY.slerp((held.basis * top.basis.inverse()).get_rotation_quaternion(), f)
	var target =  Transform3D(Basis(lift) * path.basis, path.origin + (held.origin - top.origin) * f)
	var layered =  Transform3D(target.basis * g.basis.inverse() * a.basis, a.origin + target.origin - g.origin)
	return layered.interpolate_with(target, f)


func _float(channel: String) -> float:
	var fallback =  float(_guard.get(channel, 0.0))
	var a =  def.channel_float(clip, channel, clip_t, fallback)
	if _fade_k < 1.0:
		var b =  def.channel_float(_prev_clip, channel, _prev_t, fallback)
		a = lerpf(b, a, smoothstep(0.0, 1.0, _fade_k))
	if _par_p <= 0.0 or not can_block():
		return a
	var dur =  def.clip_duration(PARRY_IN)
	var f =  smoothstep(0.0, 1.0, _par_p / dur)
	var path =  def.channel_float(PARRY_IN, channel, _par_p, fallback)
	var top =  def.channel_float(PARRY_IN, channel, dur, fallback)
	var held =  def.channel_float(_par_clip, channel, _par_t, top) if def.has_clip(_par_clip) else top
	var target =  path + (held - top) * f
	return lerpf(a + target - fallback, target, f)


func _place_hands(dt: float, hold: Transform3D, body: Transform3D, w_fp: Transform3D) -> void :
	if _par_p <= 0.0 or not can_block():
		super._place_hands(dt, hold, body, w_fp)
		return
	var dur =  def.clip_duration(PARRY_IN)
	var f =  smoothstep(0.0, 1.0, _par_p / dur)
	var w_clip =  def.sample(clip, "weapon", clip_t)
	var pw =  def.sample(PARRY_IN, "weapon", _par_p)
	var hands_w: Array[Transform3D] = []
	var spaces: Array[float] = [0.0, 0.0]
	for i in 2:
		var key: String = WeaponDef.HAND_KEYS[i]
		var rel =  w_clip.affine_inverse() * def.sample(clip, "IK_Hand_" + key, clip_t) if clip != "" else _rest_hand(i)
		var prel =  pw.affine_inverse() * def.sample(PARRY_IN, "IK_Hand_" + key, _par_p)
		hands_w.append(w_fp * rel.interpolate_with(prel, f) * _hand_offset[i])
	_update_relief(dt, hold, hands_w, spaces)
	for i in 2:
		var key: String = WeaponDef.HAND_KEYS[i]
		hands_w[i].origin += _relief
		ik.hand_sockets[i] = hold * hands_w[i]
		var pa =  def.sample(clip, "IK_Pole_" + key, clip_t).origin
		var pb =  def.sample(PARRY_IN, "IK_Pole_" + key, _par_p).origin
		ik.pole_dirs[i] = _pole_basis(hold) * (pa.lerp(pb, f) - _shoulder_author[i])


func _tick_attack() -> void :
	if can_block() and ads and equipped:
		var counter =  trigger and not _was_trigger
		_was_trigger = trigger
		_queued = false
		_pending = false
		var sp =  _special("block")
		if counter and sp != "" and _equip_k >= 1.0 and not _winded() and (clip == "" or _can_chain):
			_last_attack = sp
			_play(sp)
			_swung()
		return
	if _tick_heavy():
		return
	var pressed =  trigger and not _was_trigger
	_was_trigger = trigger
	if pressed:
		_queued = true
	if not equipped or _equip_k < 1.0 or _winded():
		_queued = false
		return
	if not (trigger or _queued):
		return
	if clip != "" and not _can_chain:
		return
	_queued = false
	_start_attack()


func _special(kind: String) -> String:
	var name =  str((def.sidecar.get("specials", {}) as Dictionary).get(kind, ""))
	return name if name != "" and def.has_clip(name) else ""


func _special_playing() -> bool:
	return clip != "" and not _can_chain and (def.sidecar.get("specials", {}) as Dictionary).values().has(clip)


func _start_attack() -> void :
	var dash =  _special("sprint")
	if dash != "" and clip == "" and player != null and player.is_sprinting():
		_last_attack = dash
		_play(dash)
		_swung()
		return
	var all: Array = _attacks().filter( func(n): return def.has_clip(n))
	var pool: Array = all.filter( func(n): return n != _last_attack)
	if pool.is_empty():
		pool = all
	if clip != "":
		var links: Array = (def.sidecar.clips[clip] as Dictionary).get("next", [])
		var linked =  pool.filter( func(n): return n in links)
		if not linked.is_empty():
			pool = linked
	if pool.is_empty():
		return
	_last_attack = pool[randi() % pool.size()]
	_play(_last_attack)
	_swung()


func _winded() -> bool:
	return player != null and (player.stamina.locked or MeleeGuard.shaken(player))


func _on_event(ev: Dictionary) -> void :
	match ev.type:
		"hit_on":
			_active = true
			_landed_now = false
		"hit_off":
			if _active and not _landed_now:
				_view_hit()
			_active = false
		"chain":
			_can_chain = true
		"swing":
			_sound("swing")
		"sfx":
			_sound(str(ev.get("key", "")), float(ev.get("db", 0.0)))
		_:
			pass


func _tick_hits() -> void :
	if not _active or _landed_now or not player.detects_hits():
		return
	var best =  {}
	var best_frac =  2.0
	var best_dir =  Vector3.ZERO
	for i in _heads.size():
		var from =  _head_prev[i]
		var to =  _heads[i].global_position
		var step =  to - from
		if step.length() < 0.0001:
			continue
		var info =  _cast(from, step, HIT_RADIUS)
		if info.is_empty():
			continue
		var frac =  from.distance_to(info.point) / step.length()
		if frac < best_frac:
			best_frac = frac
			best = info
			best_dir = step.normalized()
	if best.is_empty():
		return
	_land(best, best_dir)


func _view_hit() -> void :
	if not player.detects_hits():
		return
	var eye =  player.camera.global_position
	var fwd =  - player.camera.global_basis.z
	var info =  _cast(eye, fwd * _view_reach(), hit_radius())
	if info.is_empty():
		return
	var dir =  fwd
	if not _heads.is_empty():
		var step =  _heads[0].global_position - _head_prev[0]
		if step.length() > 0.0001:
			dir = step.normalized()
	_land(info, dir)


func _land(info: Dictionary, dir: Vector3) -> void :
	_landed_now = true
	_active = false
	_landed()
	if Net.is_client():
		NetItems.send_melee(self, info.point, dir)
		return
	strike_as(instance_from_id(info.collider_id), info.point, info.normal, dir)


func _cast(from: Vector3, motion_v: Vector3, radius: float) -> Dictionary:
	var shape =  SphereShape3D.new()
	shape.radius = radius
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = motion_v
	var skip =  player.self_rids()
	q.exclude = skip
	var space =  get_world_3d().direct_space_state
	for _i in 8:
		var frac =  space.cast_motion(q)
		if frac.is_empty() or frac[1] >= 1.0:
			return {}
		var at =  q.transform
		at.origin = from + motion_v * frac[1]
		var probe =  PhysicsShapeQueryParameters3D.new()
		probe.shape = shape
		probe.transform = at
		probe.exclude = skip
		var info =  space.get_rest_info(probe)
		if info.is_empty():
			return {}
		if instance_from_id(info.collider_id) is CharacterBody3D:
			skip.append(info.rid)
			q.exclude = skip
			continue
		return info
	return {}


func _impact() -> Dictionary:
	var c: Dictionary = def.sidecar.clips.get(clip, {})
	var imp: Dictionary = c.get("impact", DEFAULT_IMPACT)
	if clip != HEAVY or not imp.has("charged"):
		return imp
	var out =  imp.duplicate(true)
	var ch: Dictionary = imp.charged
	for k in ch:
		if ch[k] is Dictionary and out.get(k) is Dictionary:
			var sub: Dictionary = out[k]
			var csub: Dictionary = ch[k]
			for f in csub:
				sub[f] = lerpf(float(sub.get(f, 0.0)), float(csub[f]), charge)
		else:
			out[k] = lerpf(float(out.get(k, 0.0)), float(ch[k]), charge)
	return out


func _fx_power() -> float:
	return HIT_POWER


func _parried(at: Vector3, body: Object, stop =  PARRY_STOP, shaken =  0.0, perfect =  false, mat =  "metal") -> void :
	recoiled(stop, shaken, perfect)
	if player.role == Player.Role.LOCAL:
		player.shake.add(PARRY_SHAKE)
	_clash_fx(at, PARRY_POWER * (PERFECT_POWER if perfect else 1.0), mat)
	NpcEvents.struck(player, body, at)
	NetItems.recoiled(player, stop, shaken, perfect)


func recoiled(stop: float, shaken: float, perfect: bool) -> void :
	_stop_t = maxf(_stop_t, stop)
	_kick_v += PARRY_KICK * (PERFECT_KICK if perfect else 1.0)
	_active = false
	if player != null:
		MeleeGuard.of(player).shake_for(shaken)
	if perfect and clip != "":
		_prev_clip = clip
		_prev_t = clip_t
		_fade_k = 0.0
		_fade_time = PERFECT_FADE
		clip = ""
		clip_t = 0.0
		_release_pending = false
		_pending = false


func _clashed(at: Vector3, mat =  "metal") -> void :
	_clash_fx(at, PARRY_POWER * BREAK_POWER, mat)


func _clash_fx(at: Vector3, power: float, mat =  "metal") -> void :
	_sound("hit_" + mat)
	NetItems.melee_landed(self, mat)
	if mat == "flesh":
		return
	var dir =  - player.camera.global_basis.z if player.camera != null else Vector3.FORWARD
	var normal =  - dir
	var hit_seed =  randi() | 1
	if not NetCombat.land(0, null, at, normal, dir, mat, power, hit_seed, 0.0, true):
		seed(hit_seed)
		WeaponFX.of(self).impact(at, normal, dir, mat, power, null, 0.0, false, true)


func stabbing() -> bool:
	var c: Dictionary = def.sidecar.clips.get(clip, {}) if def != null else {}
	var cut: Dictionary = (c.get("impact", {}) as Dictionary).get("cut", {})
	return str(cut.get("kind", "slash")) == "stab"


func strike_as(body: Object, point: Vector3, normal: Vector3, dir: Vector3) -> void :
	if def != null and not ModPlayer.melee_hit(self, body, point, dir):
		return
	var cause_was =  ModScripts.cause_in("melee", def.id if def != null else "")
	strike(body, point, normal, dir)
	ModScripts.cause_out(cause_was)


func strike(body: Object, point: Vector3, normal: Vector3, dir: Vector3) -> void :
	if Match.struck(player, body, def.id if def != null else ""):
		return
	var g =  MeleeGuard.resolve(self, body, point)
	var out =  int(g.out)
	if out == MeleeGuard.Out.BLOCKED or out == MeleeGuard.Out.PERFECT:
		return
	var k =  float(g.k)
	var push =  k
	var hurt =  1.0
	var bl: DollBleeding = g.get("bleeding")
	var was =  bl != null and bl.guard
	if out == MeleeGuard.Out.ARM:
		push = FPFists.GUARD_IMPULSE
		if bool(g.get("soft", false)):
			hurt = FPFists.GUARD_IMPULSE
		elif bl != null:
			bl.guard = false
	_strike_part(body, point, normal, dir, k, push, hurt)
	if bl != null and is_instance_valid(bl):
		bl.guard = was
	var behind: Object = g.get("behind")
	if behind != null and is_instance_valid(behind):
		var bk =  float(g.behind_k)
		_strike_part(behind, g.behind_at, g.behind_n, dir, bk, bk, 1.0)


func _strike_part(body: Object, point: Vector3, normal: Vector3, dir: Vector3, k =  1.0, push =  1.0, 
		hurt_k =  1.0) -> void :
	var imp =  _impact()
	var arm =  Bodies.strength(player)
	var impulse =  float(imp.impulse) * push * arm
	var damage =  float(imp.get("damage", 1.0)) * k
	dir = (dir + Vector3.UP * float(imp.lift)).normalized()
	if body != null and body.has_method("take_hit"):
		blow(body, point, dir, impulse)
		NpcEvents.struck(player, body, point)
	elif body is RigidBody3D:
		var rb =  body as RigidBody3D
		rb.apply_impulse(dir * impulse, point - rb.global_position)
		if body is Vehicle:
			(body as Vehicle).melee_hit(point, dir, impulse)
	var surface =  SurfaceFX.of(body)
	var flesh =  surface == "flesh"
	var bled =  false
	if flesh:
		var hurt =  scrape(body, point, normal, dir, float(imp.impulse) * hurt_k * arm, damage, heft())
		if not hurt.is_empty():
			bled = _crush(body, point, normal, dir, hurt)
		var zombie =  ZombieBite.zombie_of(player)
		if zombie != null:
			ZombieBite.claw(zombie, body, point, normal, dir)
	else:
		var hit_seed =  randi() | 1
		var fist =  self is FPFists
		if not NetCombat.land(0, body, point, normal, dir, surface, _fx_power(), hit_seed, 0.0, true, -1.0, false, false, 
				false, fist):
			seed(hit_seed)
			WeaponFX.of(self).impact(point, normal, dir, surface, _fx_power(), body as Node, 0.0, false, true, -1.0, false, 
				false, false, fist)
	if MapSounds.trigger(body, melee_kind(), point, "", 0.0, true):
		NetItems.melee_landed(self, SurfaceAudio.NONE, bled)
		return
	_sound(SurfaceAudio.melee_key(surface))
	NetItems.melee_landed(self, surface, bled)


func melee_kind() -> String:
	if self is FPFists:
		return "fist"
	if self is FPKnife:
		return "melee"
	return "blunt"


func _landed() -> void :
	var imp =  _impact()
	_stop_t = float(imp.hitstop)
	var k: Array = imp.kick
	_kick_v += Vector3(float(k[0]), float(k[1]), float(k[2]))
	player.shake.add(float(imp.shake))


func _tick_kick(dt: float) -> void :
	var om =  _kick_spring.x
	var ze =  _kick_spring.y
	_kick_v += ( - om * om * _kick - 2.0 * ze * om * _kick_v) * dt
	_kick += _kick_v * dt


func _remember_heads() -> void :
	for i in _heads.size():
		_head_prev[i] = _heads[i].global_position


func _update_aim_point() -> void :
	if not player.shows_aim():
		aim_valid = false
		return
	var cam =  player.camera
	var from =  cam.global_position
	var to =  from - cam.global_basis.z * AIM_RANGE
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = player.self_rids()
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	aim_point = hit.position if not hit.is_empty() else to
	aim_valid = true


func _draw_time() -> float:
	return carry.draw_time if carry != null else EQUIP_TIME


func _holster_time() -> float:
	return carry.holster_time if carry != null else EQUIP_TIME


func _carried() -> bool:
	return carry != null


func _grab_k() -> float:
	return carry.reach if carry != null else -1.0


func shows_crosshair() -> bool:
	return aim_valid and clip == "" and _equip_k >= 1.0 and parry_k() < 0.5


func _sound(key: String, volume_db: float = 0.0) -> void :
	var id =  _own_sound(key, SOUNDS)
	if id != "":
		Sfx.play_at(self, id, volume_db, "impact" if key.begins_with("hit") else "handling")
