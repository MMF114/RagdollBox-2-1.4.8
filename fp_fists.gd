class_name FPFists
extends FPMelee

const PUNCHES =  ["cross", "hook", "swing", "uppercut"]
const PUNCH_RADIUS =  0.15
const PUNCH_REACH =  0.9
const GUARD_PITCH_FOLLOW =  0.35
const PUNCH_PITCH_FOLLOW =  0.9
const AIM_TIME =  0.14
const PUNCH_POWER =  0.45
const KICK_SPRING =  Vector2(34.0, 0.42)
const KNUCKLE =  Vector3(0.0, 0.0, -0.06)
const BLOCK_CLIP =  "block"
const BLOCK_IN_CLIP =  "block_in"
const BLOCK_IN =  0.42
const BLOCK_DOWN =  0.8
const BLOCK_PITCH_FOLLOW =  1.0
const HURT_SLOW =  1.1
const HURT_DOWN_SLOW =  0.5
const HURT_DROP =  Vector3(0.012, -0.068, 0.028)
const HURT_TILT =  -0.42
const HURT_POLE =  Vector3(0.04, -0.06, 0.05)
const HURT_CLAV_UP =  -0.22
const HURT_CLAV_FWD =  -0.1
const HURT_HIT =  0.8
const HURT_TREMBLE =  0.0035
const ARM_BASES =  ["uarm", "farm", "hand"]
const ARM_WOUND_WEAK =  0.5
const ARM_WOUND_MAX =  0.6
const GUARD_KICK =  Vector3(0.75, 0.3, 0.35)
const GUARD_SHAKE =  0.05
const GUARD_IMPULSE =  0.5
const SWEEP_THIN =  0.05
const ARM_PARTS =  ["uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]
const RUN_IN =  0.25
const RUN_OUT =  0.08
const Z_GUARD =  "z_guard"
const Z_ATTACKS =  ["z_claw_R", "z_claw_L", "z_lunge", "z_grab_bite"]
const Z_BITES =  ["z_bite_down", "z_bite_tear"]
const Z_HOLD_BITE =  "z_grab_bite"
const Z_FADE_IN =  0.12
const Z_FADE_OUT =  0.18
const Z_GUARD_FOLLOW =  0.5
const Z_HEAD_STEADY =  0.35
const Z_BITE_REACH =  0.85
const Z_BITE_RADIUS =  0.1
const Z_MAUL_LOOK =  1.3
const Z_PILOT_BITE_PITCH =  -0.75

const FIST_SOUNDS =  {
	"swing": "fist_swing", 
	"hit": "fist_hit", 
	"hit_flesh": "fist_hit", 
}

var _hit_hand =  0
var _block_k =  0.0
var _block_p: Array[float] = [0.0, 0.0]
var _hurt: Array[float] = [0.0, 0.0]
var _tremble_t =  0.0
var _block_clip =  BLOCK_CLIP
var _block_t =  0.0
var _run_k =  0.0
var zombie =  false
var bite_down =  false
var hold_bite =  false
var _zg_t =  0.0
var _bite_now =  false


func setup(item_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	super.setup(item_def, owner_player, arm_ik)
	_aim_time = AIM_TIME
	_kick_spring = KICK_SPRING
	var hands =  owner_player as NpcHands
	zombie = def.has_clip(Z_GUARD) and hands != null and hands.npc != null and hands.npc.profile != null and hands.npc.profile.zombie


func _build_visual() -> void :
	weapon = Node3D.new()
	weapon.name = def.root_name
	add_child(weapon)
	for key in WeaponDef.HAND_KEYS:
		var n =  Node3D.new()
		n.name = "Fist_" + key
		add_child(n)
		n.top_level = true
		_heads.append(n)
		_head_prev.append(Vector3.ZERO)


func hit_radius() -> float:
	return PUNCH_RADIUS


func _attacks() -> Array:
	var pool: Array = PUNCHES
	if zombie:
		pool = Z_BITES if bite_down else ([Z_HOLD_BITE] if hold_bite else Z_ATTACKS)
		if pool == Z_ATTACKS and _target_rising():
			pool = Z_ATTACKS.filter( func(n: String) -> bool: return n != Z_HOLD_BITE)
	if player == null or not player.one_handed():
		return pool
	return pool.filter( func(n: String) -> bool: return _punch_hand(n) == "R")


func _player_maul(clip_name: String) -> void :
	if player == null or not player.zombie:
		return
	var kind =  ZombieMaul.Kind.STAND if clip_name == Z_HOLD_BITE else (ZombieMaul.Kind.KNEEL if clip_name in Z_BITES else -1)
	if kind < 0:
		if ZombieMaul.busy(player):
			ZombieMaul.stop(player)
		return
	var anim =  ZombieMaul.clip_of(player, kind)
	if anim == null:
		return
	var victim: Node3D = null
	var part =  ""
	var info =  _cast(player.camera.global_position, - player.camera.global_basis.z * (Z_BITE_REACH + Z_MAUL_LOOK), Z_BITE_RADIUS)
	if not info.is_empty():
		victim = NpcEvents.victim_of(instance_from_id(int(info.collider_id)))
		var rd =  Bodies.ragdoll_of(victim) if victim != null and victim != player else null
		if rd != null:
			part = ZombieBite.nearest_part(rd, info.point)
		else:
			victim = null
	var speed =  1.0
	var bites: PackedFloat32Array = anim.get_meta("bites", PackedFloat32Array())
	var at =  _event_time(clip_name, "bite")
	if not bites.is_empty() and at > 0.0:
		speed = clampf(bites[0] / at, 0.6, 1.6)
	ZombieMaul.start(player, kind, victim, part, speed)


func _event_time(clip_name: String, kind: String) -> float:
	for ev in def.clip_events(clip_name):
		var e =  ev as Dictionary
		if str(e.get("type", "")) == kind:
			return float(e.get("t", -1.0))
	return -1.0


func _target_rising() -> bool:
	var hands =  player as NpcHands
	if hands == null or hands.npc == null or hands.npc.brain == null:
		return false
	var t =  hands.npc.brain.combat.target
	return t != null and is_instance_valid(t) and Bodies.getting_up(t)


func _punch_hand(clip_name: String) -> String:
	if def == null or not def.has_clip(clip_name):
		return "R"
	for ev in def.clip_events(clip_name):
		if (ev as Dictionary).has("hand"):
			return str(ev.hand)
	return "R"


func _fx_power() -> float:
	return PUNCH_POWER


func update(dt: float, eye: Vector3, view_pitch: float, yaw: float, _body: Transform3D) -> void :
	if def == null:
		return
	dt = minf(dt, 1.0 / 30.0)
	if zombie:
		_zupdate(dt, eye, view_pitch, yaw)
		return
	_tick_block(dt)
	_tick_run(dt)
	var e =  _tick_melee(dt)
	var held =  1.0 - _run_w()
	ik.arm_weight = e * held
	ik.twist_weight = e * held
	if not visible:
		aim_valid = false
		return

	var hold =  _hold_frame(eye, view_pitch, yaw, lerpf(GUARD_PITCH_FOLLOW, BLOCK_PITCH_FOLLOW, smoothstep(0.0, 1.0, _block_k)), PUNCH_PITCH_FOLLOW)
	var hands: Array[Transform3D] = [_hand(0), _hand(1)]
	var pivot =  (hands[0].origin + hands[1].origin) * 0.5
	var w =  motion.update(dt, player, view_pitch, yaw, 0.0, true, clip != "", pivot) * _holster_drop(e)
	var hands_w: Array[Transform3D] = [w * hands[0], w * hands[1]]
	var spaces: Array[float] = [0.0, 0.0]
	_update_relief(dt, hold, hands_w, spaces)
	for i in 2:
		hands_w[i].origin += _relief
		ik.hand_sockets[i] = hold * hands_w[i]
		var pole =  _sample("IK_Pole_" + WeaponDef.HAND_KEYS[i]).origin - _shoulder_author[i]
		ik.pole_dirs[i] = _pole_basis(hold) * pole
		_heads[i].global_position = ik.hand_sockets[i] * KNUCKLE
	global_transform = hold

	if _hit_now:
		_hit_now = false
		_swing_hit()
	_remember_heads()
	_update_aim_point()


func _zupdate(dt: float, eye: Vector3, view_pitch: float, yaw: float) -> void :
	ads = false
	_tick_run(dt)
	_zg_t = fmod(_zg_t + dt, def.clip_duration(Z_GUARD))
	var e =  _tick_melee(dt)
	ik.arm_weight = e * (1.0 - _run_w())
	ik.twist_weight = 0.0
	var face =  player.avatar.face if player != null and player.avatar != null else null
	if not visible:
		aim_valid = false
		if face != null:
			face.snap = 0.0
		return
	if face != null:
		face.snap = clampf(_float("Face.gape"), 0.0, 1.0) * e
	var follow =  PUNCH_PITCH_FOLLOW
	if clip != "":
		follow = float((def.sidecar.clips[clip] as Dictionary).get("follow", PUNCH_PITCH_FOLLOW))
	var hold =  _hold_frame(eye, view_pitch, yaw, Z_GUARD_FOLLOW, follow)
	var hands: Array[Transform3D] = [_hand(0), _hand(1)]
	var pivot =  (hands[0].origin + hands[1].origin) * 0.5
	var w =  motion.update(dt, player, view_pitch, yaw, 0.0, true, clip != "", pivot) * _holster_drop(e)
	var hands_w: Array[Transform3D] = [w * hands[0], w * hands[1]]
	var spaces: Array[float] = [0.0, 0.0]
	_update_relief(dt, hold, hands_w, spaces)
	for i in 2:
		hands_w[i].origin += _relief
		ik.hand_sockets[i] = hold * hands_w[i]
		var pole =  _sample("IK_Pole_" + WeaponDef.HAND_KEYS[i]).origin - _shoulder_author[i]
		ik.pole_dirs[i] = _pole_basis(hold) * pole
		_heads[i].global_position = ik.hand_sockets[i] * KNUCKLE
	global_transform = hold
	if _hit_now:
		_hit_now = false
		_swing_hit()
	if _bite_now:
		_bite_now = false
		_bite()
	_remember_heads()
	_update_aim_point()


func _try_grab(body: Object) -> void :
	var hands =  player as NpcHands
	var victim =  NpcEvents.victim_of(body)
	if hands == null or hands.npc == null or victim == null or victim == hands.npc:
		return
	var vp =  victim as Player
	if vp != null and vp.weapon is FPFists and (vp.weapon as FPFists).blocking():
		return
	ZombieHold.grab(hands.npc, victim)


func _bite() -> void :
	var hands =  player as NpcHands
	var biter: Node3D = hands.npc if hands != null else player
	if biter == null or not Net.authority():
		return
	if not player.detects_hits() and not (Net.is_host() and player.role == Player.Role.REMOTE):
		return
	var eye =  player.camera.global_position
	var info =  _cast(eye, - player.camera.global_basis.z * Z_BITE_REACH, Z_BITE_RADIUS)
	if info.is_empty():
		return
	var victim =  NpcEvents.victim_of(instance_from_id(int(info.collider_id)))
	if victim == null or victim == biter:
		return
	if not ZombieBite.bite(biter, victim, info.point):
		return
	if hands != null and hands.npc.brain is ZombieBrain:
		(hands.npc.brain as ZombieBrain).bites += 1
		if clip == Z_HOLD_BITE and not bite_down:
			_try_grab(instance_from_id(int(info.collider_id)))


func _play(clip_name: String) -> void :
	var was =  clip
	super._play(clip_name)
	if zombie and was == "" and clip == clip_name:
		_prev_clip = ""
		_fade_k = 0.0
		_fade_time = Z_FADE_IN
	if zombie and clip == clip_name:
		_maul(clip_name)


func _maul(clip_name: String) -> void :
	var hands =  player as NpcHands
	if hands == null:
		_player_maul(clip_name)
		return
	if not Net.authority() or hands.npc == null or hands.npc.pilot != null:
		return
	var n =  hands.npc
	if clip_name == Z_HOLD_BITE:
		var t: Node3D = n.brain.combat.target if n.brain != null else null
		if t != null and is_instance_valid(t):
			ZombieMaul.start(n, ZombieMaul.Kind.STAND, t)
		return
	var r =  ZombieMaul.of(n)
	if r != null and r.kind == ZombieMaul.Kind.STAND:
		ZombieMaul.stop(n)


func _on_clip_end() -> void :
	if zombie and clip != "":
		_prev_clip = clip
		_prev_t = clip_t
		_fade_k = 0.0
		_fade_time = Z_FADE_OUT
	super._on_clip_end()


func _zsample(key: String) -> Transform3D:
	var a =  def.sample(clip, key, clip_t) if clip != "" else def.sample(Z_GUARD, key, _zg_t)
	if _fade_k >= 1.0:
		return a
	var b =  def.sample(_prev_clip, key, _prev_t) if _prev_clip != "" else def.sample(Z_GUARD, key, _zg_t)
	return b.interpolate_with(a, smoothstep(0.0, 1.0, _fade_k))


func _zfloat(channel: String) -> float:
	var g =  def.channel_float(Z_GUARD, channel, _zg_t, 0.0)
	var a =  def.channel_float(clip, channel, clip_t, g) if clip != "" else g
	if _fade_k >= 1.0:
		return a
	var b =  def.channel_float(_prev_clip, channel, _prev_t, g) if _prev_clip != "" else g
	return lerpf(b, a, smoothstep(0.0, 1.0, _fade_k))


func _tick_run(dt: float) -> void :
	var want =  player != null and player.is_sprinting() and clip == "" and not trigger and _block_k <= 0.0
	_run_k = move_toward(_run_k, 1.0 if want else 0.0, dt / (RUN_IN if want else RUN_OUT))


func _run_w() -> float:
	return smoothstep(0.0, 1.0, _run_k)


func _apply_body(e: float) -> void :
	super._apply_body(e * (1.0 - _run_w()))
	if zombie:
		ik.head_steady *= Z_HEAD_STEADY


func _hand(i: int) -> Transform3D:
	return _sample("IK_Hand_" + WeaponDef.HAND_KEYS[i])


func _on_event(ev: Dictionary) -> void :
	match ev.type:
		"attack_hit":
			_hit_now = true
			_hit_hand = 1 if str(ev.get("hand", "R")) == "L" else 0
		"chain":
			_can_chain = true
		"swing":
			_sound("swing")
		"bite":
			_bite_now = true
		_:
			pass


func _swing_hit() -> void :
	if not player.detects_hits():
		return
	var i =  _hit_hand
	var fist =  _heads[i].global_position
	var dir =  fist - _head_prev[i]
	dir = dir.normalized() if dir.length() > 0.0001 else - player.camera.global_basis.z
	var eye =  player.camera.global_position
	var info =  _sweep(eye, (fist - eye).normalized())
	if info.is_empty():
		info = _sweep(eye, - player.camera.global_basis.z)
	if info.is_empty():
		return
	_landed()
	if Net.is_client():
		NetItems.send_melee(self, info.point, dir)
		return
	var body =  instance_from_id(info.collider_id)
	strike_as(body, info.point, info.normal, dir)
	if zombie and clip in ZombieHold.GRAB_CLIPS and not FpsRules.on:
		_try_grab(body)


func _sweep(from: Vector3, along: Vector3) -> Dictionary:
	var thin =  _cast(from, along * PUNCH_REACH, SWEEP_THIN)
	if not thin.is_empty():
		return thin
	return _cast(from, along * PUNCH_REACH, PUNCH_RADIUS)


func shows_crosshair() -> bool:
	return aim_valid and _equip_k >= 1.0 and _block_k < 0.5


func blocking() -> bool:
	return not zombie and equipped and visible and _block_k > 0.5 and not player.is_down() and not _shoving()


func stow_now() -> void :
	super.stow_now()
	_block_k = 0.0
	_block_p = [0.0, 0.0]
	_block_clip = BLOCK_CLIP
	_block_t = 0.0


func try_shove() -> bool:
	if zombie or not equipped or _equip_k < 1.0 or not (clip == "" or _can_chain) or not Shove.can_drive(player):
		return false
	var victim =  Shove.target_for(player)
	return victim != null and Shove.request(player, victim)


func shove_started() -> void :
	_queued = false
	if clip != "":
		_prev_clip = clip
		_prev_t = clip_t
		_fade_k = 0.0
		_fade_time = FADE
		clip = ""
		clip_t = 0.0


func _shoving() -> bool:
	return player != null and Shove.busy(Shove.body_of(player))


func _tick_block(dt: float) -> void :
	var want =  ads and equipped and _equip_k >= 1.0 and (clip == "" or _can_chain) and not _shoving()\
	and not MeleeGuard.locked(player)
	var dur =  _block_in_dur()
	for i in 2:
		_hurt[i] = _arm_hurt(i)
		var rate =  1.0 / (1.0 + HURT_SLOW * _hurt[i]) if want else - BLOCK_DOWN / (1.0 + HURT_DOWN_SLOW * _hurt[i])
		_block_p[i] = clampf(_block_p[i] + dt * rate, 0.0, dur)
	_block_k = (_block_p[0] + _block_p[1]) * 0.5 / dur
	if player != null and player.melee_guard != null:
		player.melee_guard.hold(blocking())
	_tremble_t = fmod(_tremble_t + dt, 600.0)
	_block_t += dt
	if _block_clip == BLOCK_CLIP:
		var d =  def.clip_duration(BLOCK_CLIP) if def.has_clip(BLOCK_CLIP) else 1.0
		_block_t = fmod(_block_t, d)
	elif _block_t >= def.clip_duration(_block_clip):
		_block_clip = BLOCK_CLIP
		_block_t = 0.0
	if want and clip != "" and _block_k >= 1.0:
		clip = ""
		clip_t = 0.0


func _block_in_dur() -> float:
	return def.clip_duration(BLOCK_IN_CLIP) if def != null and def.has_clip(BLOCK_IN_CLIP) else BLOCK_IN


func _arm_hurt(i: int) -> float:
	if player == null:
		return 0.0
	var side =  "L" if i == 0 else "R"
	if player.ragdoll != null and player.ragdoll.limbs != null and not player.ragdoll.limbs.arm_ok(side):
		return 1.0
	var b =  player.bleeding
	if b == null:
		return 0.0
	for base in ARM_BASES:
		if b.bone_broken.has(base + side):
			return 1.0
	var k =  0.0
	for w in b.wounds:
		var part =  str(w.part)
		if not part.ends_with(side):
			continue
		var base =  DollBleeding._base(part)
		if base in ARM_BASES:
			k = maxf(k, float(w.rate) / float(DollBleeding.BLEED.get(base, 1.0)))
	return clampf(k * ARM_WOUND_WEAK, 0.0, ARM_WOUND_MAX)


static func _hand_of(key: String) -> int:
	if key.ends_with("_R") or key.begins_with("Clav_R"):
		return 0
	if key.ends_with("_L") or key.begins_with("Clav_L"):
		return 1
	return -1


func _block_at(i: int) -> float:
	return _block_p[i] if i >= 0 else (_block_p[0] + _block_p[1]) * 0.5


func _hurt_at(i: int) -> float:
	return _hurt[i] if i >= 0 else (_hurt[0] + _hurt[1]) * 0.5


func _tick_attack() -> void :
	if zombie:
		var hands =  player as NpcHands
		if (hands != null and hands.npc != null and hands.npc.pilot != null) or hands == null:
			bite_down = player.pitch < Z_PILOT_BITE_PITCH
	if (ads and equipped) or _shoving():
		_was_trigger = trigger
		_queued = false
		return
	super._tick_attack()


func _sample(key: String) -> Transform3D:
	if zombie:
		return _zsample(key)
	var a =  super._sample(key)
	var i =  _hand_of(key)
	var p =  _block_at(i)
	if p <= 0.0 or not def.has_clip(BLOCK_IN_CLIP):
		return a
	var dur =  def.clip_duration(BLOCK_IN_CLIP)
	var f =  smoothstep(0.0, 1.0, p / dur)
	var g =  def.sample("", key, 0.0)
	var path =  def.sample(BLOCK_IN_CLIP, key, p)
	var top =  def.sample(BLOCK_IN_CLIP, key, dur)
	var held =  top
	if def.has_clip(_block_clip):
		held = def.sample(_block_clip, key, _block_t)
		if _block_clip != BLOCK_CLIP:
			var base =  def.sample(BLOCK_CLIP, key, 0.0)
			held.origin = base.origin + (held.origin - base.origin) * (1.0 + HURT_HIT * _hurt_at(i))
	var lift =  Quaternion.IDENTITY.slerp((held.basis * top.basis.inverse()).get_rotation_quaternion(), f)
	var target =  Transform3D(Basis(lift) * path.basis, path.origin + (held.origin - top.origin) * f)
	var layered =  Transform3D(target.basis * g.basis.inverse() * a.basis, a.origin + target.origin - g.origin)
	var out =  layered.interpolate_with(target, f)
	var h =  _hurt_at(i) * f
	if i < 0 or h <= 0.0:
		return out
	var x =  1.0 if i == 0 else -1.0
	if key.begins_with("IK_Hand_"):
		var t =  _tremble_t + i * 1.7
		var shake =  Vector3(sin(t * 53.0) * 0.6 + sin(t * 31.0) * 0.4, sin(t * 47.0) * 0.7 + sin(t * 23.0) * 0.3, sin(t * 37.0) * 0.4)
		out.origin += Vector3(HURT_DROP.x * x, HURT_DROP.y, HURT_DROP.z) * h + shake * HURT_TREMBLE * h
		out.basis = Basis(Vector3.RIGHT, HURT_TILT * h) * out.basis
	elif key.begins_with("IK_Pole_"):
		out.origin += Vector3(HURT_POLE.x * x, HURT_POLE.y, HURT_POLE.z) * h
	return out


func _float(channel: String) -> float:
	if zombie:
		return _zfloat(channel)
	var a =  super._float(channel)
	var i =  _hand_of(channel)
	var p =  _block_at(i)
	if p <= 0.0 or not def.has_clip(BLOCK_IN_CLIP):
		return a
	var dur =  def.clip_duration(BLOCK_IN_CLIP)
	var f =  smoothstep(0.0, 1.0, p / dur)
	var g =  float(_guard.get(channel, 0.0))
	var path =  def.channel_float(BLOCK_IN_CLIP, channel, p, g)
	var top =  def.channel_float(BLOCK_IN_CLIP, channel, dur, g)
	var held =  def.channel_float(_block_clip, channel, _block_t, top) if def.has_clip(_block_clip) else top
	var target =  path + (held - top) * f
	var out =  lerpf(a + target - g, target, f)
	if i >= 0:
		var h =  _hurt[i] * f
		if channel.ends_with(".up"):
			out += HURT_CLAV_UP * h
		elif channel.ends_with(".fwd"):
			out += HURT_CLAV_FWD * h
	return out


func guard_hit(part: String) -> void :
	if not blocking():
		return
	var side =  "L" if part.ends_with("L") else "R"
	var hit_clip =  "block_hit_" + side
	if def.has_clip(hit_clip):
		_block_clip = hit_clip
		_block_t = 0.0
	var s =  1.0 if side == "L" else -1.0
	var amp =  1.0 + HURT_HIT * _hurt[0 if side == "L" else 1]
	_kick_v += Vector3(GUARD_KICK.x, - GUARD_KICK.y * s, - GUARD_KICK.z * s) * amp
	if player.role == Player.Role.LOCAL:
		player.shake.add(GUARD_SHAKE)


func guard_broken() -> void :
	_block_p = [_block_p[0] * 0.35, _block_p[1] * 0.35]
	_block_k *= 0.35


static func guards(part: String) -> bool:
	return part in ARM_PARTS


func _sound(key: String, volume_db: float = 0.0) -> void :
	var id: String = FIST_SOUNDS.get(key, FIST_SOUNDS.hit if key.begins_with("hit") else "")
	if id != "":
		Sfx.play_at(self, id, volume_db, "impact" if key.begins_with("hit") else "handling")
