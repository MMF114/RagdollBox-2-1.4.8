







class_name TrainingDummy
extends Node3D

const PROFILE =  "res://resources/ragdoll/default_ragdoll.tres"

const KNOCK_OUT_TIME =  5.0
const SUPPORT_EVERY =  4
const SUPPORT_GRACE =  30
const SUPPORT_GAP =  0.25
const FALL_RAY_TOP =  0.3
const SEEN_AIR_VY =  -1.6
const SEEN_LAND_VY =  -0.4
const FEET_FAR =  40.0

var avatar: PlayerAvatar
var look: Dictionary = {}
var ragdoll: Ragdoll
var controller: RagdollController

var bleeding: DollBleeding
var breath: DollBreath



var _home: Transform3D
var _home_set =  false
var _support_t =  0
var _unsupported =  0
var _fall_on =  false
var _fall_settle =  false
var _fall_vy =  0.0
var _fall_top =  - INF
var _fall_anim: PlayerAnim
var _fall_g =  9.8
var _seen_prev =  Vector3.INF
var _seen_fall_vy =  0.0
var mod_anim =  ""
var mod_anim_speed =  1.0
var mod_anim_loop =  true
var mod_anim_done =  false


func _ready() -> void :
	add_to_group(ModApi.DOLLS)
	avatar = PlayerAvatar.new()
	avatar.name = "Avatar"
	if look.is_empty():
		look = _pick_look()
	if not look.is_empty():
		avatar.appearance = Appearance.normalize(look)
	add_child(avatar)
	FaceMosaic.attach(avatar)

	avatar.rotation.y = PI
	if avatar.anim != null and avatar.anim.has_animation("stand"):
		avatar.anim.play("stand")


	avatar.head_look.active = false
	avatar.arm_ik.active = false
	ragdoll = Ragdoll.new(avatar)
	if not (self is Npc):
		ragdoll.follow_modifiers = true
	add_child(ragdoll)
	DollImpactAudio.attach(ragdoll)
	controller = RagdollController.new(avatar, ragdoll, load(PROFILE) as RagdollProfile)
	add_child(controller)
	controller.recovered.connect(_on_recovered)
	bleeding = DollBleeding.new(ragdoll, controller)
	ragdoll.bleeding = bleeding
	add_child(bleeding)
	ragdoll.limbs = DollLimbs.new(ragdoll)
	add_child(ragdoll.limbs)
	DollImpacts.attach(ragdoll)
	DollVoice.attach(ragdoll, controller, self)


func _physics_process(dt: float) -> void :
	if not Waters.bodies.is_empty() and ragdoll != null:
		if breath == null:
			breath = DollBreath.new()
		breath.tick(dt, ragdoll, bleeding, controller)
	if not _home_set:
		_home = avatar.global_transform
		_home_set = true
	if mod_anim != "" and not (self is Npc):
		hold_mod_anim()
	if _fall_on or _fall_settle:
		if not Net.authority() or controller == null or controller.state != RagdollController.State.ANIMATED:
			_fall_on = false
			_fall_settle = false
		else:
			_fall_tick(dt)
			if _fall_on:
				return
	_support_t += 1
	if _support_t < SUPPORT_GRACE or _support_t % SUPPORT_EVERY != 0 or not Net.authority() or controller == null or controller.state != RagdollController.State.ANIMATED:
		return
	if _self_carried():
		_unsupported = 0
		return
	_unsupported = _unsupported + 1 if not _supported() else 0
	if _unsupported >= 1:
		_unsupported = 0
		_begin_fall()


func _fall_animator() -> PlayerAnim:
	if _fall_anim == null:
		_fall_anim = PlayerAnim.new(avatar.anim, avatar.skeleton, avatar.leg_walk, null, avatar.slide_pose)
	return _fall_anim


func _begin_fall() -> void :
	_fall_on = true
	_fall_settle = false
	_fall_vy = 0.0
	_fall_top = global_position.y
	_fall_g = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_fall_animator()


func _fall_tick(dt: float) -> void :
	var anim =  _fall_animator()
	if _fall_on:
		var pos =  global_position
		_fall_vy -= _fall_g * dt
		var step =  _fall_vy * dt
		var q =  PhysicsRayQueryParameters3D.create(pos + Vector3.UP * FALL_RAY_TOP, pos + Vector3.UP * (step - 0.02))
		q.exclude = ragdoll.rids()
		var hit =  get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			pos.y += step
			global_position = pos
			if _fall_top - pos.y > Player.SAFE_FALL and (bleeding == null or not bleeding.dead):
				_fall_loose()
				return
		else:
			global_position = Vector3(pos.x, (hit.position as Vector3).y, pos.z)
			_fall_on = false
			_fall_settle = true
			_land_anim(anim, _fall_top - global_position.y)
	anim.update(dt, 0.0, not _fall_on, false, _fall_vy if _fall_on else 0.0, false, 0.0)
	if _fall_settle and anim.state == PlayerAnim.State.GROUND:
		_fall_settle = false


static func _land_anim(anim: PlayerAnim, drop: float) -> void :
	if drop >= Player.HARD_LAND_DROP:
		anim.start_hard_land()
	elif drop >= Player.LOW_LAND_DROP:
		anim.start_land()


func _fall_loose() -> void :
	var fallen =  _fall_top - global_position.y
	_fall_on = false
	_fall_settle = false
	controller.knock_down()
	var want =  Vector3(0.0, - sqrt(2.0 * _fall_g * maxf(fallen, 0.0)), 0.0)
	var shift =  want - (ragdoll.center_of_mass()[1] as Vector3)
	for part in ragdoll.attached_parts():
		(ragdoll.bodies[part] as DollPart).linear_velocity += shift


func _plant_feet() -> void :
	var fg =  avatar.foot_ground
	if fg == null:
		return
	var on =  not _fall_on and mod_anim == "" and controller != null and not ragdoll.net_driven and ( not Net.authority() or controller.state == RagdollController.State.ANIMATED)
	if on:
		var cam =  get_viewport().get_camera_3d()
		on = cam == null or cam.global_position.distance_squared_to(global_position) < FEET_FAR * FEET_FAR
	fg.set("engaged", on)
	fg.set("active_ms", Time.get_ticks_msec())


func _process(dt: float) -> void :
	if not (self is Npc) and avatar != null:
		_plant_feet()
	if Net.authority() or dt <= 0.0 or controller == null or ragdoll.net_driven:
		_seen_prev = Vector3.INF
		return
	var pos =  global_position
	if _seen_prev == Vector3.INF:
		_seen_prev = pos
		return
	_seen_fall_vy += ((pos.y - _seen_prev.y) / dt - _seen_fall_vy) * minf(1.0, 12.0 * dt)
	_seen_prev = pos
	if not _fall_on:
		if _seen_fall_vy < SEEN_AIR_VY:
			_fall_on = true
			_fall_top = pos.y
		elif not _fall_settle:
			return
	else:
		_fall_top = maxf(_fall_top, pos.y)
		if _seen_fall_vy >= SEEN_LAND_VY:
			_fall_on = false
			_fall_settle = true
			_land_anim(_fall_animator(), _fall_top - pos.y)
	var anim =  _fall_animator()
	anim.update(dt, 0.0, not _fall_on, false, _seen_fall_vy if _fall_on else 0.0, false, 0.0)
	if _fall_settle and anim.state == PlayerAnim.State.GROUND:
		_fall_settle = false


func _self_carried() -> bool:
	return false


func _supported() -> bool:
	var space =  get_world_3d().direct_space_state
	var skip =  ragdoll.rids()
	var stand =  avatar.global_position
	for part in ["", "footL", "footR"]:
		var at =  stand
		if part != "":
			at = ragdoll.body(part).global_position
			at.y = stand.y
		var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * SUPPORT_GAP)
		q.exclude = skip
		if not space.intersect_ray(q).is_empty():
			return true
	return false


func play_mod_anim(clip: String, speed: float, loop: bool) -> bool:
	if avatar == null or avatar.anim == null:
		return false
	if clip == "":
		var was =  mod_anim
		mod_anim = ""
		if was != "" and not (self is Npc) and avatar.anim.has_animation("stand"):
			avatar.anim.play("stand", 0.3)
		return true
	if not avatar.anim.has_animation(clip):
		return false
	mod_anim = clip
	mod_anim_speed = clampf(speed, 0.05, 4.0)
	mod_anim_loop = loop
	mod_anim_done = false
	avatar.anim.play(clip, 0.25, mod_anim_speed)
	return true


func hold_mod_anim() -> bool:
	if mod_anim == "" or controller == null:
		return false
	if controller.state != RagdollController.State.ANIMATED or (bleeding != null and bleeding.dead):
		mod_anim = ""
		return false
	var a =  avatar.anim
	if a.current_animation != mod_anim:
		if a.assigned_animation == mod_anim and not mod_anim_loop:
			if not mod_anim_done:
				mod_anim_done = true
				ModScripts.body_event("anim_end", self, {"clip": ModAnims.short(mod_anim), "layer": "full"})
			return true
		a.play(mod_anim, 0.25, mod_anim_speed)
	elif not a.is_playing() and mod_anim_loop:
		a.play(mod_anim, 0.0, mod_anim_speed)
	return true


func is_down() -> bool:
	return controller != null and controller.is_down()


func avatar_base() -> Transform3D:
	return avatar.transform


func net_frame() -> Transform3D:
	return avatar.global_transform





func reset() -> void :
	controller.stand_at(_home if _home_set else avatar.global_transform)
	clear_body_marks()
	NetHistory.body_reset(self)


func clear_body_marks() -> void :
	if ragdoll.limbs != null:
		ragdoll.limbs.restore()
	if ragdoll.armor != null:
		ragdoll.armor.restore()
	if avatar.wounds != null:
		avatar.wounds.clear()
	if avatar.gore != null:
		avatar.gore.clear()
	if bleeding != null:
		bleeding.reset()
	StuckBolts.clear_avatar(avatar)
	var fx =  BloodFX.of(self)
	if fx != null:
		fx.clear_bodies(ragdoll.bodies.values())


func kill() -> void :

	if bleeding != null:
		bleeding.die()
	else:
		controller.kill()


func knock_out() -> void :
	controller.knock_out(KNOCK_OUT_TIME)




func _on_recovered(root: Transform3D) -> void :
	_support_t = 0
	_fall_on = false
	_fall_settle = false
	global_transform = root * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO).affine_inverse()
	avatar.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


func _pick_look() -> Dictionary:
	return {}
