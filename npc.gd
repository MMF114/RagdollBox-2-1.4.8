class_name Npc
extends TrainingDummy

const RADIUS =  0.3
const BODY_HEIGHT =  1.7
const STEP =  0.25
const SNAP =  0.45
const ACCEL =  2.5
const RUN_ACCEL =  5.0
const RUN_RANGE =  Vector2(4.8, 5.8)
const TURN_RATE =  deg_to_rad(200.0)
const TURN_WIND =  0.25
const TURN_ACCEL =  TURN_RATE / TURN_WIND
const FACE_COS =  cos(deg_to_rad(75.0))
const BACK_DOT =  cos(deg_to_rad(110.0))
const BACK_SPEED =  0.6
const BACK_COMBAT =  1.0
const BACK_RANGE =  15.0
const FOOT_ACCEL =  7.0
const COMBAT_TAU =  0.08
const SMOOTH_SNAP =  0.5
const FACE_SLOW =  1.0
const CLEAR_PROBE =  1.5
const CLEAR_EPS =  0.05
const LOOK_YAW =  deg_to_rad(70.0)
const LOOK_PITCH =  0.6
const LOOK_REACH =  deg_to_rad(110.0)
const LOOK_TAU =  0.12
const SPEED_RANGE =  Vector2(1.27, 1.46)
const THINK_BUSY =  1.0 / 30.0
const PUSH =  2.0
const STEP_RATE =  2.5
const SLOPE_RISE =  1.25
const RAY_TOP =  0.6
const CLAMP_EPS =  0.005
const OFF_MESH =  0.35
const REPLICA_SMOOTH =  12.0
const RESCUE_SPEED =  1.0
const SLIDE_TRIES =  [20.0, -20.0, 40.0, -40.0, 60.0, -60.0]
const SURRENDER_CLIP =  "surrender"
const SURRENDER_CLOSE_CLIP =  "surrender_close"
const EVAC_RUN_SEEN =  2.3
const SURRENDER_BLEND =  0.35
const SURRENDER_BRAKE =  8.0
const DUCK_COMBAT =  0.3
const DUCK_STILL =  Vector2(0.3, 0.7)
const FLINCH_TIME =  0.2
const FLINCH =  Vector4(0.6, 0.1, 0.0, 0.07)
const CROUCH_PACE =  1.1
const SURRENDER_STILL =  0.4
const SQUAT_CLIP =  "ground_squat"
const SQUAT_BLEND =  0.3
const REMOTE_CROUCH_WALK =  0.12
const FEAR_FADE =  1.0
const DOWN_CLIP =  "prone_down"
const UP_CLIP =  "prone_up"
const CRAWL_NO_LEGS =  0.6
const CRAWL_TURN =  deg_to_rad(90.0)
const CRAWL_ACCEL =  2.0
const PRONE_HEADINGS =  [0.0, PI * 0.5, - PI * 0.5, PI]
const PRONE_RETRY =  0.5
const PRONE_FACE_TOL =  deg_to_rad(10.0)
const PRONE_ASK =  0.5
const PRONE_FALL_T =  0.25
const DYING_CRAWL =  0.75
const HURT_PRONE =  Vector2(0.45, 0.1)
const HURT_MORE =  0.1
const DOWN_WAIT =  Vector2(2.5, 7.0)
const DOWN_WAIT_LONG =  Vector2(8.0, 16.0)
const DOWN_WAIT_URGENT =  Vector2(0.6, 1.6)
const DOWN_WAIT_ZOMBIE =  Vector2(0.8, 2.0)
const DOWN_QUICK =  0.2
const DOWN_STAY =  0.3
const DOWN_STAY_DYING =  0.6
const LIE_TIME =  Vector2(6.0, 14.0)
const UP_DELAY =  Vector2(2.5, 5.0)
const UP_URGENT =  0.6
const UP_RETRY =  1.0
const PRONE_AIM_HEIGHT =  0.3
const TILT_RANGE =  0.75
const DOOR_LOOK =  2.0
const DOOR_BRAKE =  0.8
const DOOR_WAIT =  4.0
const DOOR_SCAN =  0.1
const DOOR_NEAR =  1.2
const DROP_TRIGGER =  0.5
const DROP_GIVE_UP =  1.5
const DROP_SPEED =  2.2
const DROP_DONE =  0.25
const DROP_COOL =  3.0
const REMOTE_AIR_VY =  -1.6
const REMOTE_LAND_VY =  -0.4

enum Posture{STAND, CROUCH, PRONE_DOWN, PRONE, SQUAT, PRONE_UP, SLIDE, SWIM, CLIMB, HIDE}

static var all: Array[Npc] = []
static var half_step =  OS.get_environment("RDB2_HALFSTEP") != "0"
static var half_unseen =  true
static var _half_next =  0

var preset =  NpcProfile.DEFAULT
var profile: NpcProfile
var mod_goal: Variant = null
var mod_run =  false
var _order_tries =  0
var hands: NpcHands
var combat_back =  false
var combat_face =  Vector3.INF
var combat_back_goal =  false
var step_want =  Vector2.INF
var melee_step =  Vector2.INF
var combat_crouch =  false
var combat_squat =  false
var crouch_walk =  -1.0

var speed =  1.35
var _door: Door
var _door_scan =  0.0
var _door_wait =  0.0
var nav: NavWorld
var mover: NpcMover
var wander: NpcWander
var yaw =  0.0
var velocity =  Vector3.ZERO
var wall_hits =  0
var body_hits =  0
var downs =  0
var brain: NpcBrain
var running =  false
var run_speed =  5.3
var run_cap =  INF
var fear_pace =  0.0
var gun_up =  false
var combat_pace =  0.0
var face_at =  Vector3.INF
var look_point =  Vector3.INF
var remote_mode =  0
var remote_fear =  0.0
var remote_posture =  0
var remote_tilt =  Vector2.ZERO
var remote_close =  false
var remote_run =  false
var remote_head =  Vector2.INF
var lod_tier =  0
var posture =  Posture.STAND
var tilt =  Vector2.ZERO
var pilot: NpcPilot
var dodge: NpcDodge
var match_id =  0

var _walk: PlayerAnim
var crouch_anim: NpcCrouchAnim
var visual: NpcVisualRate
var _vy =  0.0
var _grounded =  true
var swim: NpcSwim
var climb: NpcClimb
var _started =  false
var _prev =  Vector3.ZERO
var _shape: CapsuleShape3D
var _query: PhysicsShapeQueryParameters3D
var _ray: PhysicsRayQueryParameters3D
var _offset =  Vector3.ZERO
var _seen_speed =  0.0
var _seen_fwd =  0.0
var _seen_side =  0.0
var _gravity =  9.8
var _yaw_rate =  0.0
var _vis_prev =  Transform3D()
var _vis_curr =  Transform3D()
var _vis_base =  Transform3D()
var _vis_shifted =  false
var _vis_tick =  0
var _vis_span =  1
var _vis_last =  Transform3D()
var _vis_shown =  -1.0
var _vis_shown_tick =  -1
var _half_slot =  -1
var _slow_ok =  false
var _skip_dt =  0.0
var _head_yaw =  0.0
var _head_pitch =  0.0
var _bend: CrouchBend = null
var _think_t =  0.0
var _clear_at =  Vector3.INF
var _clear_r =  0.0
var _clear_rev =  -1
var _tilt_want =  Vector2.ZERO
var _lie_shape: CapsuleShape3D
var _lie_query: PhysicsShapeQueryParameters3D
var _prone_t =  0.0
var _prone_travel =  Vector3.ZERO
var _prone_retry =  0.0
var _prone_face =  INF
var _prone_ask =  0.0
var _prone_air =  0.0
var _duck_t =  0.0
var _duck_held =  0.0
var _duck_still =  0.0
var _duck_walk =  false
var _flinch_t =  0.0
var _flinch_side =  0.0
var _flinch_on =  false
var _flinch_seen =  false
var _remote_was =  0
var _hips_stand =  0.92
var _hips_prone =  0.145
var _death_noted =  false
var _jumping =  false
var _air_top =  - INF
var _drop_to =  Vector3.INF
var _drop_t =  0.0
var _drop_cool =  0.0
var _seen_vy =  0.0
var _seen_air =  false
var _seen_top =  - INF
var _seen_y =  0.0
var _crouch_was =  false
var _slide_air =  0.0
var _slide_mu =  0.53
var _carry_air =  false
var _slide_rearm =  0.0
var _follow_was =  false
var _hurt_lies =  -1
var _hurt_at =  1.0
var _soft_down =  false
var _lie_left =  0.0
var _lain =  0.0
var _up_retry =  0.0


const ORDER_NEAR =  0.9
const ORDER_TRIES =  3


func order_go(at: Vector3, run: bool) -> bool:
	if mover == null or brain == null:
		return false
	var goal =  mover.nav.closest(at) if mover.nav != null else at
	if brain.mode == NpcBrain.Mode.COMBAT:
		brain.combat._target_gone()
	if brain.mode != NpcBrain.Mode.CALM:
		brain._calm()
	mod_goal = goal
	mod_run = run
	_order_tries = 0
	wander.hurry = run
	return mover.go(goal)


func order_attack(who: Node3D) -> bool:
	if brain == null or who == null or who == self:
		return false
	mod_goal = null
	brain.combat.provoke(who)
	brain.retarget(who)
	return true


func order_stop() -> void :
	mod_goal = null
	if brain == null:
		return
	if brain.mode == NpcBrain.Mode.COMBAT:
		brain.combat._target_gone()
	mover.stop()
	wander.rest()


func _mod_order() -> bool:
	if mod_goal == null:
		return false
	var goal: Vector3 = mod_goal
	var feet =  Bodies.feet(self)
	var near =  Vector2(feet.x - goal.x, feet.z - goal.z).length() < ORDER_NEAR
	if mover.status == NpcMover.Status.ARRIVED or near:
		mod_goal = null
		wander.hurry = false
		mover.stop()
		ModWorld.npc_arrived(self)
		return false
	if mover.status != NpcMover.Status.MOVING:
		_order_tries += 1
		if mover.status == NpcMover.Status.FAILED or _order_tries > ORDER_TRIES:
			mod_goal = null
			wander.hurry = false
			ModWorld.npc_blocked(self, goal)
			return false
		wander.hurry = mod_run
		mover.go(goal)
	return true


func _ready() -> void :
	if profile == null:
		profile = NpcProfile.roll(preset)
	preset = profile.preset
	super._ready()
	if bleeding != null:
		bleeding.mod_health = profile.health
	speed = profile.walk if profile.walk > 0.0 else randf_range(SPEED_RANGE.x, SPEED_RANGE.y)
	run_speed = profile.run if profile.run > 0.0 else randf_range(RUN_RANGE.x, RUN_RANGE.y)
	_walk = PlayerAnim.new(avatar.anim, avatar.skeleton, avatar.leg_walk, null, avatar.slide_pose, avatar.dir_blend, 
		avatar.turn_feet)
	_walk.always_fast = true
	_walk.swim = avatar.swim_pose
	crouch_anim = NpcCrouchAnim.new(self)
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	controller.went_down.connect(_on_went_down)
	controller.laid_prone.connect(_on_laid_prone)
	controller.swam.connect(_on_swam)
	controller.swim_recover = true
	controller.crawl_weak = true
	if match_id != 0:
		controller.profile = controller.profile.duplicate()
		controller.profile.hit_react = false
		controller.profile.stagger = false
	if avatar.anim.has_animation("stand"):
		_hips_stand = _walk.hips_y_at("stand", 0.0)
	if avatar.anim.has_animation(RagdollController.PRONE_CLIP):
		_hips_prone = _walk.hips_y_at(RagdollController.PRONE_CLIP, 0.0)
	avatar.head_look.active = true
	avatar.head_look.anchor = 1.0
	avatar.head_look.weight = 0.0
	if profile.zombie:
		ZombieBrain.tune(self)
		_walk.remap = ZombieMotion.clips(avatar.appearance)
		_walk.always_fast = false
	if not profile.anims.is_empty():
		ModBodyAnim.preset_moves(self, profile.anims, profile.anim_mod)
	hands = NpcHands.new()
	hands.attach(self, profile.items())
	visual = NpcVisualRate.new(self)
	if profile.voice != "" and DollVoice.of(ragdoll) != null:
		DollVoice.of(ragdoll).prefix = profile.voice
	if not Net.authority():
		return
	if not profile.armor.is_empty():
		DollArmor.ensure(ragdoll).set_worn(profile.armor)
	if (NpcProfile.PRESETS.get(preset, {}) as Dictionary).has("body"):
		get_tree().create_timer(0.2).timeout.connect(ModNpcs.dress.bind(self))
	_shape = CapsuleShape3D.new()
	_shape.radius = RADIUS
	_shape.height = BODY_HEIGHT - STEP
	_offset = Vector3(0.0, STEP + _shape.height * 0.5, 0.0)
	_query = PhysicsShapeQueryParameters3D.new()
	_query.shape = _shape
	_query.collision_mask = 1
	_query.exclude = ragdoll.rids()
	_lie_shape = CapsuleShape3D.new()
	_lie_shape.radius = Player.PRONE_TEST_RADIUS
	_lie_shape.height = Player.PRONE_LENGTH - 2.0 * (Player.PRONE_RADIUS - Player.PRONE_TEST_RADIUS)
	_lie_query = PhysicsShapeQueryParameters3D.new()
	_lie_query.shape = _lie_shape
	_lie_query.collision_mask = 1
	_lie_query.exclude = ragdoll.rids()
	_ray = PhysicsRayQueryParameters3D.new()
	_ray.collision_mask = 1
	_ray.exclude = ragdoll.rids()
	nav = NavWorld.of(self)
	nav.add_agent(self)
	mover = NpcMover.new(self, nav)
	if mover._m != null:
		mover._m.setup_body(_query, _ray, _offset, _gravity, DollPart)
	wander = NpcWander.new(self, mover, nav)
	brain = ZombieBrain.new(self, nav) if profile.zombie else NpcBrain.new(self, nav)
	dodge = NpcDodge.new(self)
	add_to_group(Explosion.LISTENERS)
	if not all.has(self):
		all.append(self)


func _exit_tree() -> void :
	all.erase(self)
	if nav != null and is_instance_valid(nav):
		nav.remove_agent(self)


func reborn(at: Vector3, face_yaw: float, p: NpcProfile) -> void :
	profile = p
	speed = p.walk if p.walk > 0.0 else randf_range(SPEED_RANGE.x, SPEED_RANGE.y)
	run_speed = p.run if p.run > 0.0 else randf_range(RUN_RANGE.x, RUN_RANGE.y)
	_unshift()
	if climb != null:
		climb.cancel()
		climb = null
	swim = null
	if hands != null:
		hands.reach.stop(avatar.arm_ik)
		if hands.door_hand.busy():
			hands.door_hand.abort(hands)
	if brain != null and brain.combat.target != null:
		NpcSquads.release_melee(brain.combat.target if is_instance_valid(brain.combat.target) else null, self)
	clear_body_marks()
	bleeding.mod_health = p.health
	breath = null
	mod_anim = ""
	mod_goal = null
	NetHistory.body_reset(self)
	ragdoll.wake()
	ragdoll.idle = false
	ragdoll._gap.clear()
	controller.stand_at(Transform3D(Basis(Vector3.UP, face_yaw + PI), at))
	controller.reborn()
	if avatar.face != null:
		avatar.face.reborn()
	if DollVoice.of(ragdoll) != null:
		DollVoice.of(ragdoll).reborn()
	bleeding.cause_now = ""
	bleeding.weapon_now = ""
	bleeding.why = ""
	bleeding.last_track = []
	_walk = PlayerAnim.new(avatar.anim, avatar.skeleton, avatar.leg_walk, null, avatar.slide_pose, avatar.dir_blend, 
		avatar.turn_feet)
	_walk.always_fast = not p.zombie
	_walk.swim = avatar.swim_pose
	ragdoll.pose_every = 1
	if not p.armor.is_empty():
		DollArmor.ensure(ragdoll).set_worn(p.armor)
	elif ragdoll.armor != null:
		ragdoll.armor.clear()
	_home = avatar.global_transform
	_support_t = 0
	_unsupported = 0
	_death_noted = false
	_grounded = true
	_jumping = false
	_air_top = - INF
	_drop_to = Vector3.INF
	_drop_t = 0.0
	_drop_cool = 0.0
	_think_t = 0.0
	_skip_dt = 0.0
	_slow_ok = false
	_flinch_t = 0.0
	_flinch_side = 0.0
	_flinch_on = false
	if avatar.clutch_lean != null:
		avatar.clutch_lean.flinch = Vector4.ZERO
	_hurt_lies = -1
	_hurt_at = 1.0
	_soft_down = false
	_carry_air = false
	_slide_air = 0.0
	_slide_rearm = 0.0
	_prone_t = 0.0
	_prone_retry = 0.0
	_prone_ask = 0.0
	_lie_left = 0.0
	_lain = 0.0
	_up_retry = 0.0
	_door = null
	_door_wait = 0.0
	_door_scan = 0.0
	_clear_at = Vector3.INF
	_clear_r = 0.0
	_clear_rev = -1
	_order_tries = 0
	_head_yaw = 0.0
	_head_pitch = 0.0
	_yaw_rate = 0.0
	tilt = Vector2.ZERO
	downs = 0
	wall_hits = 0
	body_hits = 0
	running = false
	run_cap = INF
	fear_pace = 0.0
	gun_up = false
	combat_pace = 0.0
	combat_back = false
	combat_back_goal = false
	combat_crouch = false
	crouch_walk = -1.0
	combat_face = Vector3.INF
	face_at = Vector3.INF
	look_point = Vector3.INF
	step_want = Vector2.INF
	melee_step = Vector2.INF
	crouch_anim.reset()
	if hands != null:
		hands.fit(p.loadout)
	if not Net.authority():
		return
	NpcSquads.reborn(self)
	mover = NpcMover.new(self, nav)
	if mover._m != null:
		mover._m.setup_body(_query, _ray, _offset, _gravity, DollPart)
	wander = NpcWander.new(self, mover, nav)
	brain = ZombieBrain.new(self, nav) if p.zombie else NpcBrain.new(self, nav)
	dodge = NpcDodge.new(self)


func pace() -> float:
	if is_prone():
		return crawl_speed()
	var run =  combat_pace if combat_pace > 0.0 else (fear_pace if fear_pace > 0.0 else run_speed)
	var walk =  maxf(speed, fear_pace) if fear_pace > 0.0 else speed
	var p =  (minf(run, run_cap) if running else walk) * ArmorKit.speed_mul(DollArmor.kg_of(ragdoll)) * FpsRules.speed_k(self)
	if step_want != Vector2.INF and step_want == melee_step:
		p = maxf(p, step_want.length())
	return p


func hands_free() -> bool:
	return _upright() and (pilot != null or not is_prone()) and not ZombieGrapple.busy(self) and not ChokeHold.busy(self) and not (climb != null and climb.hands_busy())


func ragdolled() -> bool:
	return not _upright()


func on_ground() -> bool:
	return _grounded


func is_prone() -> bool:
	return lying_posture(posture)


static func lying_posture(p: int) -> bool:
	return p == Posture.PRONE or p == Posture.PRONE_DOWN or p == Posture.PRONE_UP


func needs_prone() -> bool:
	if bleeding.dying:
		return false
	if not controller.can_stand():
		return true
	if controller.vigor >= RagdollController.WOUNDED or (profile != null and profile.zombie) or match_id != 0:
		_hurt_lies = -1
		_hurt_at = 1.0
		return false
	return _lies_when_hurt() and not _danger_near()


func _lies_when_hurt() -> bool:
	if _hurt_lies < 0 or controller.vigor < _hurt_at - HURT_MORE:
		_hurt_at = controller.vigor
		var b =  profile.bravery if profile != null else 0.0
		_hurt_lies = 1 if randf() < lerpf(HURT_PRONE.x, HURT_PRONE.y, b) else 0
	return _hurt_lies == 1


func _danger_near() -> bool:
	return brain != null and brain.prone_urgent()


func _down_wait() -> float:
	if profile != null and profile.zombie:
		return randf_range(DOWN_WAIT_ZOMBIE.x, DOWN_WAIT_ZOMBIE.y)
	if _danger_near() or randf() < DOWN_QUICK:
		return randf_range(DOWN_WAIT_URGENT.x, DOWN_WAIT_URGENT.y)
	var stay =  DOWN_STAY_DYING if bleeding.dying else DOWN_STAY
	if not controller.can_stand() and randf() < stay:
		return randf_range(DOWN_WAIT_LONG.x, DOWN_WAIT_LONG.y)
	return randf_range(DOWN_WAIT.x, DOWN_WAIT.y)


func can_crawl() -> bool:
	if bleeding.dead or controller.unconscious():
		return false
	if bleeding.dying and bleeding.dying_share() >= DYING_CRAWL:
		return false
	return ragdoll.limbs == null or ragdoll.limbs.can_crawl()


func crawl_speed() -> float:
	var k =  clampf(controller.vigor / RagdollController.WOUNDED, 0.0, 1.0)
	if ragdoll.limbs != null and ragdoll.limbs.arms_left() == 1:
		k *= Player.CRAWL_ONE_ARM
	if not controller.injury.can_stand():
		k *= CRAWL_NO_LEGS
	return Player.SPEED_PRONE * k * ArmorKit.speed_mul(DollArmor.kg_of(ragdoll))


func aim_height() -> float:
	return PRONE_AIM_HEIGHT if is_prone() else NpcBrain.CHEST


func duck(secs: float) -> void :
	if (posture == Posture.STAND or _duck_t > 0.0) and _upright():
		if _duck_t <= 0.0:
			_duck_held = 0.0
			_duck_still = randf_range(DUCK_STILL.x, DUCK_STILL.y)
			_duck_walk = false
		_duck_t = maxf(_duck_t, secs)


func _duck_moves(want: Vector2) -> bool:
	if _duck_t <= 0.0 or brain.wants_crouch():
		return false
	if _duck_walk:
		return true
	if not brain.fleeing() or crouch_anim.phase != NpcCrouchAnim.Phase.HOLD or _duck_held < _duck_still:
		return false
	if mover.status != NpcMover.Status.MOVING or want.length() < NpcCrouchAnim.WALK_MIN:
		return false
	_duck_walk = true
	return true


func ducking() -> bool:
	return _duck_t > 0.0


func stop_duck() -> void :
	_duck_t = 0.0
	_duck_walk = false


func flinch(from: Vector3) -> void :
	if posture != Posture.STAND or not is_walking() or ragdoll.is_any_dynamic() or pilot != null:
		return
	var to =  Vector2(from.x - global_position.x, from.z - global_position.z)
	start_flinch(signf(facing().angle_to(to.normalized())) if to.length() > 0.1 else 0.0)


func start_flinch(side =  0.0) -> void :
	_flinch_t = FLINCH_TIME
	_flinch_side = side
	_flinch_on = true


func see_flinch(on: bool) -> void :
	if on and not _flinch_seen:
		start_flinch()
	_flinch_seen = on


func flinching() -> bool:
	return _flinch_t > 0.0


func _tick_flinch(dt: float) -> void :
	var lean: ClutchLean = avatar.clutch_lean
	_flinch_t = maxf(0.0, _flinch_t - dt)
	if lean == null or not _upright() or ragdoll.is_any_dynamic():
		_flinch_t = 0.0
	_flinch_on = _flinch_t > 0.0
	if lean != null:
		lean.flinch = Vector4(FLINCH.x, FLINCH.y * _flinch_side, FLINCH.z, FLINCH.w) if _flinch_on else Vector4.ZERO
		if _flinch_on:
			ragdoll.follow_lean = true


func avatar_base() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


func net_frame() -> Transform3D:
	return global_transform * avatar_base()


func mode() -> int:
	return brain.mode if brain != null else remote_mode


func on_explosion(ex: Explosion) -> void :
	if brain != null and not bleeding.dead:
		brain.on_explosion(ex)


func is_walking() -> bool:
	return mover != null and _upright()


func planar_velocity() -> Vector2:
	return Vector2(velocity.x, velocity.z)


func facing() -> Vector2:
	return Vector2( - sin(yaw), - cos(yaw))


func desired_velocity() -> Vector2:
	return mover.desired if mover != null else Vector2.ZERO


func _upright() -> bool:
	return controller.state == RagdollController.State.ANIMATED and not bleeding.dead\
	and ( not ragdoll.is_any_dynamic() or controller.reacting() or controller.clutching_only())


func _physics_process(dt: float) -> void :
	_unshift()
	if _death_noted and ragdoll.idle:
		return
	super._physics_process(dt)
	if _flinch_on:
		_tick_flinch(dt)
	var f =  Engine.get_physics_frames()
	if _skip_dt == 0.0 and _slow_ok and half_step and _half_ok() and (f + _half_slot) & 1 == 1 and GameSettings.npc_far_lod and DollLod.on() and _upright():
		_skip_dt = dt
		return
	_step(dt + _skip_dt)
	_skip_dt = 0.0
	_vis_prev = _vis_curr
	_vis_curr = global_transform
	_vis_span = 2 if f - _vis_tick == 2 else 1
	_vis_tick = f
	_vis_last = _vis_prev


func _half_ok() -> bool:
	if lod_tier != DollLod.Tier.NEAR:
		return true
	return half_unseen and visual != null and visual.throttled and not visual.on_screen\
	and not DollLod.remote_near(global_position)


func _step(dt: float) -> void :
	if not _started:
		_begin()
	if hands != null:
		hands.door_hand.tick(hands, dt)
		if hands.door_hand.owns_body():
			_slow_ok = false
			_animate(dt)
			return
	_slow_ok = false
	if crouch_anim.phase != NpcCrouchAnim.Phase.IN:
		_duck_t = maxf(0.0, _duck_t - dt)
	if crouch_anim.phase == NpcCrouchAnim.Phase.HOLD and _duck_t > 0.0:
		_duck_held += dt
	if _duck_t <= 0.0:
		_duck_walk = false
	if crouch_anim.phase == NpcCrouchAnim.Phase.HOLD and brain != null and brain.mode == NpcBrain.Mode.COMBAT:
		_duck_t = minf(_duck_t, DUCK_COMBAT)
	_drop_cool = maxf(0.0, _drop_cool - dt)
	if not _death_noted and bleeding != null and bleeding.dead and brain != null:
		_death_noted = true
		NpcSquads.on_death(self, brain.combat.last_by if is_instance_valid(brain.combat.last_by) else null)
		brain.combat.disengage()
	if mover == null:
		_animate(dt)
		return
	if mod_anim != "" and _upright() and hold_mod_anim():
		velocity = Vector3.ZERO
		_prev = global_position
		return
	if not _upright():
		velocity = Vector3.ZERO
		_vy = 0.0
		_jumping = false
		_air_top = - INF
		_ask_prone(dt)
		_animate(dt)
		return
	if climb == null:
		climb = NpcClimb.new(self)
	if climb.active() and climb.step(dt):
		_animate(dt)
		return
	if posture == Posture.CLIMB:
		posture = Posture.STAND
	if swim == null:
		swim = NpcSwim.new(self)
	if not Waters.bodies.is_empty() and swim.step(dt):
		posture = Posture.CLIMB if climb.active() else Posture.SWIM
		if posture == Posture.SWIM and pilot == null and not swim.exiting:
			_swim_think(dt)
		rotation.y = yaw
		_animate(dt)
		return
	if posture == Posture.SWIM:
		posture = Posture.STAND
	if match_id != 0 and Match.locked_for(match_id):
		_match_hold(dt)
		_animate(dt)
		return
	if ChokeHold.drives(self):
		_choke_step(dt)
		_animate(dt)
		return
	if ZombieGrapple.drives(self) or (Shove.locks(self) and pilot == null):
		_grapple_step(dt)
		_animate(dt)
		return
	if ZombieHold.kind_of(self) == ZombieHold.Kind.STAND:
		_held_step(dt)
		_animate(dt)
		return
	if pilot != null:
		_drive(dt)
		_animate(dt)
		return
	if _hard_hold(dt) or _air_ai(dt):
		_animate(dt)
		return
	if not nav.is_inside_tree() or not nav.is_parsed() or not nav.ready_at(global_position):
		if not is_prone():
			_vertical(dt, 0.0)
			_check_land()
		_animate(dt)
		return
	if is_prone():
		ragdoll.pose_every = 1
		_step_prone(dt)
		_animate(dt)
		return
	if dodge != null:
		dodge.tick(dt)
	if controller.can_stand() and needs_prone() and can_crawl() and _try_prone(dt):
		_animate(dt)
		return
	var every =  _think_every()
	var full =  true
	if every > 0.0:
		_think_t += dt
		full = _think_t >= every
	var want: Vector2
	if full:
		var step =  _think_t if every > 0.0 else dt
		_think_t = 0.0
		var scripted =  profile != null and profile.scripted
		if not scripted or brain.mode == NpcBrain.Mode.COMBAT:
			brain.update(step)
		if scripted and brain.mode != NpcBrain.Mode.CALM and brain.mode != NpcBrain.Mode.COMBAT:
			brain._calm()
		if mod_goal != null and (brain.mode == NpcBrain.Mode.ALERT or brain.mode == NpcBrain.Mode.SHOCK or brain.fleeing()):
			brain._calm()
			wander.hurry = mod_run
			mover.go(mod_goal)
		if brain.mode == NpcBrain.Mode.CALM and not _mod_order() and not scripted and not brain.seek(step):
			wander.update(step)
		want = mover.steer(step, planar_velocity())
	else:
		want = mover.coast()
	if step_want != Vector2.INF:
		want = mover.avoid_step(dt, planar_velocity(), step_want) if step_want.length() > 0.05 else step_want
	want = _doors(dt, want)
	want = climb.steer(want)
	if brain.mode == NpcBrain.Mode.SURRENDER:
		want = Vector2.ZERO
		velocity = velocity.move_toward(Vector3.ZERO, SURRENDER_BRAKE * dt)
	if _duck_moves(want) or (brain.wants_sneak() and _duck_t <= 0.0):
		posture = Posture.CROUCH
	else:
		posture = Posture.HIDE if _duck_t > 0.0 or brain.wants_crouch() else (Posture.CROUCH if combat_crouch else Posture.STAND)
	if combat_squat:
		posture = Posture.SQUAT
	if posture != Posture.SQUAT:
		crouch_walk = -1.0
	if posture == Posture.SQUAT or posture == Posture.HIDE or crouch_anim.busy():
		want = Vector2.ZERO
	elif posture == Posture.CROUCH:
		want = want.limit_length(CROUCH_PACE)
	if crouch_anim.walking():
		want = facing() * crouch_anim.walk_speed()
	if _find_drop():
		_air_ai(dt)
		_animate(dt)
		return
	if dodge != null and dodge.alarmed():
		look_point = dodge.look_at_car()
		dodge.looking = true
	elif dodge != null and dodge.looking:
		dodge.looking = false
		look_point = Vector3.INF
	if dodge != null and dodge.active():
		posture = Posture.STAND
		_dodge_step(dt)
	else:
		_combat_feet(dt, want)
		_locomote(dt, want, full)
		if climb.stalled(dt, want):
			_animate(dt)
			return
	_check_land()
	_slow_ok = _grounded and not _jumping and (dodge == null or not (dodge.active() or dodge.alarmed()))
	ragdoll.pose_every = DollLod.POSE_EVERY[lod_tier] if every > 0.0 else 1
	if avatar.face != null:
		avatar.face.paused = DollLod.on() and lod_tier != DollLod.Tier.NEAR
	_animate(dt)


func _swim_think(dt: float) -> void :
	if brain == null or bleeding.dead or not brain.combat.has_gun():
		return
	var every =  _think_every()
	_think_t += dt
	if every > 0.0 and _think_t < every:
		return
	var step =  _think_t if every > 0.0 else dt
	_think_t = 0.0
	brain.update(step)
	running = false
	gun_up = brain.mode == NpcBrain.Mode.COMBAT
	combat_crouch = false
	combat_squat = false


func swim_fight() -> Vector3:
	if pilot != null or brain == null or brain.mode != NpcBrain.Mode.COMBAT or not brain.combat.visible:
		return Vector3.INF
	if combat_face == Vector3.INF or not brain.combat.has_gun():
		return Vector3.INF
	return combat_face


func _match_hold(dt: float) -> void :
	if hands != null and hands.weapon != null:
		hands.weapon.trigger = false
		hands.weapon.ads = false
	step_want = Vector2.INF
	combat_face = Vector3.INF
	combat_crouch = false
	combat_squat = false
	running = false
	gun_up = false
	combat_pace = 0.0
	mover.stop()
	velocity = Vector3.ZERO
	if not is_prone():
		_vertical(dt, 0.0)
		_check_land()


func _held_step(dt: float) -> void :
	var h =  ZombieHold.of(self)
	if hands != null and hands.weapon != null:
		hands.weapon.trigger = false
	var pv =  ZombieHold.pull(self)
	var sw =  step_want
	var cf =  combat_face
	step_want = Vector2(pv.x, pv.z)
	combat_face = h.zombie.global_position if h != null and is_instance_valid(h.zombie) else Vector3.INF
	posture = Posture.STAND
	running = false
	_locomote(dt, step_want, true)
	step_want = sw
	combat_face = cf
	_check_land()


func _grapple_step(dt: float) -> void :
	if hands != null and hands.weapon != null:
		hands.weapon.trigger = false
	posture = Posture.STAND
	running = false
	var face =  ZombieGrapple.face_for(self)
	if face != Vector3.INF:
		var to_f =  Vector2(face.x - global_position.x, face.z - global_position.z)
		if to_f.length() > 0.1:
			_turn(dt, atan2( - to_f.x, - to_f.y))
	var v =  ZombieGrapple.move_for(self, dt)
	var mv =  _move(dt, v * dt)
	global_position += mv
	_vertical(dt, Vector2(mv.x, mv.z).length())
	rotation.y = yaw
	velocity = Vector3(mv.x / dt, 0.0, mv.z / dt)
	_check_land()


func _choke_step(dt: float) -> void :
	if hands != null and hands.weapon != null:
		hands.weapon.trigger = false
	posture = Posture.STAND
	running = false
	var face =  ChokeHold.face_for(self)
	if face != Vector3.INF:
		var to_f =  Vector2(face.x - global_position.x, face.z - global_position.z)
		if to_f.length() > 0.1:
			_turn(dt, atan2( - to_f.x, - to_f.y))
	var v =  ChokeHold.move_for(self, dt)
	var mv =  v * dt
	if ChokeHold.choking(self) and v.dot(face - global_position) >= 0.0:
		mv.y = 0.0
	else:
		mv = _move(dt, mv)
	global_position += mv
	_vertical(dt, Vector2(mv.x, mv.z).length())
	rotation.y = yaw
	velocity = Vector3(mv.x / dt, 0.0, mv.z / dt)
	_check_land()


func take_pilot() -> NpcPilot:
	pilot = NpcPilot.new()
	pilot.yaw = yaw
	_follow_was = ragdoll.follow_modifiers
	ragdoll.follow_modifiers = true
	controller.getup_on_request = true
	_prone_face = INF
	if mover != null:
		mover.stop()
	return pilot


func drop_pilot() -> void :
	if pilot == null:
		return
	pilot = null
	ragdoll.follow_modifiers = _follow_was
	controller.getup_on_request = false
	running = false
	_jumping = false
	_air_top = - INF
	_carry_air = false
	if posture == Posture.CROUCH or posture == Posture.SLIDE:
		posture = Posture.STAND
	if hands != null and hands.weapon != null:
		hands.weapon.trigger = false
		hands.weapon.ads = false
	if mover != null:
		mover.stop()
	if wander != null:
		wander.rest()


func _drive(dt: float) -> void :
	ragdoll.pose_every = 1
	if avatar.face != null:
		avatar.face.paused = false
	combat_squat = false
	combat_crouch = false
	var crouch_pressed =  pilot.crouch and not _crouch_was
	_crouch_was = pilot.crouch
	if is_prone():
		_air_top = - INF
		if posture == Posture.PRONE_DOWN:
			pilot.prone_asked = false
			pilot.jump_t = 0.0
			_tick_prone_down(dt)
			return
		if posture == Posture.PRONE_UP:
			_tick_prone_up(dt)
			return
		if not can_crawl():
			controller.knock_down()
			return
		var up =  pilot.prone_asked or pilot.jump_t > 0.0
		pilot.prone_asked = false
		pilot.jump_t = 0.0
		if up and _begin_stand():
			return
		_crawl_pilot(dt)
		return
	if posture == Posture.SLIDE:
		pilot.prone_asked = false
		if _slide_pilot(dt):
			return
	elif crouch_pressed and _slide_ready() and _slide_pilot(dt):
		return
	if pilot.prone_asked:
		pilot.prone_asked = false
		if _begin_prone(yaw):
			return
		if hands != null:
			hands._show_hint("此处无法趴下")
	posture = Posture.CROUCH if pilot.crouch else Posture.STAND
	if posture == Posture.STAND:
		_slide_rearm = maxf(0.0, _slide_rearm - dt)
	if not tilt.is_zero_approx():
		_tilt_want = Vector2.ZERO
		_follow_tilt(dt)
		if tilt.length() < 0.002:
			tilt = Vector2.ZERO
			_pose_tilt()
	running = pilot.run and not pilot.crouch and pilot.move.y < -0.1
	var top =  (Player.SPEED_CROUCH if pilot.crouch else (Player.SPEED_RUN if running else Player.SPEED_WALK)) * ArmorKit.speed_mul(DollArmor.kg_of(ragdoll))
	var want =  Vector2.ZERO if Shove.locks(self) else _pilot_dir() * top
	var tau =  Player.TAU_GROUND if _grounded else Player.TAU_AIR
	var v =  planar_velocity().lerp(want, 1.0 - exp( - dt / tau))
	if _carry_air and not _grounded:
		v = planar_velocity()
	if Shove.locks(self):
		var sv =  Shove.move_for(self, dt)
		v = Vector2(sv.x, sv.z)
	if pilot.instant:
		yaw = pilot.yaw
	else:
		var err =  wrapf(pilot.yaw - yaw, - PI, PI)
		yaw = wrapf(yaw + clampf(err, - NpcPilot.TURN_RATE * dt, NpcPilot.TURN_RATE * dt), - PI, PI)
	_yaw_rate = 0.0
	rotation.y = yaw
	var air_grab =  not _grounded and _vy < 0.0 and pilot.move.y < - PlayerClimb.FWD_GRAB
	if (pilot.jump_t > 0.0 or air_grab) and climb != null and not Shove.locks(self) and pilot.move.y <= 0.5 and climb.try_face(Vector3( - sin(yaw), 0.0, - cos(yaw)), ClimbMotion.From.GROUND if _grounded else ClimbMotion.From.AIR):
		pilot.jump_t = 0.0
		return
	if pilot.jump_t > 0.0:
		pilot.jump_t = maxf(0.0, pilot.jump_t - dt)
		if _grounded and _vy <= 0.0 and not pilot.crouch:
			pilot.jump_t = 0.0
			_vy = Player.JUMP_V
			_grounded = false
			_jumping = true
	var was_grounded =  _grounded
	var moved =  _move(dt, Vector3(v.x, 0.0, v.y) * dt)
	global_position += moved
	_bump_head(dt)
	_vertical(dt, Vector2(moved.x, moved.z).length(), Player.G_UP if _vy > 0.0 else Player.G_FALL)
	velocity = Vector3(moved.x / dt, 0.0, moved.z / dt)
	if _grounded:
		_jumping = false
		_carry_air = false
		var drop =  _air_top - global_position.y
		if not was_grounded and pilot.crouch and drop < Player.HARD_LAND_DROP and _slide_rearm <= 0.0 and planar_velocity().length() >= SlideMotion.ENTER_SPEED and SlideMotion.ahead(planar_velocity(), yaw):
			_begin_slide()
		_air_top = - INF
		return
	_air_top = maxf(_air_top, global_position.y)
	if _air_top - global_position.y > Player.SAFE_FALL and not bleeding.dead:
		_fall_loose()


func _doors(dt: float, want: Vector2) -> Vector2:
	var dh: DoorHand = hands.door_hand if hands != null else null
	if dh == null:
		return want
	if dh.busy():
		return dh.steer_npc(hands, want)
	if brain != null and brain.mode == NpcBrain.Mode.SURRENDER:
		return want
	_door_scan -= dt
	if _door_scan <= 0.0:
		_door_scan = DOOR_SCAN
		var ahead =  _door_ahead(want)
		if ahead != _door:
			_door = ahead
			_door_wait = 0.0
	if _door == null or not is_instance_valid(_door) or not _door.hung() or _door.is_open_enough():
		_door_wait = 0.0
		return want
	if dh.last == _door and dh.result == DoorHand.Result.LOCKED:
		dh.result = DoorHand.Result.NONE
		_door.refuse(self)
	if _door.refused(self):
		return want
	if dh.begin(hands, _door, true):
		return Vector2.ZERO
	_door_wait += dt
	if _door_wait > DOOR_WAIT:
		_door.refuse(self)
		_door_wait = 0.0
		return want
	var to =  _door.grip_closed(_door.inside(global_position)) - global_position
	if Vector2(to.x, to.z).length() < DOOR_NEAR:
		return Vector2.ZERO
	return want


func _brake() -> float:
	return RUN_ACCEL if running else ACCEL


func _door_ahead(want: Vector2) -> Door:
	if want.length_squared() < 0.01 or Door.all.is_empty():
		return null
	var pos =  global_position
	var v =  planar_velocity().length()
	var look =  DOOR_LOOK + v * v / (2.0 * _brake() * DOOR_BRAKE)
	var ahead =  pos + Vector3(want.x, 0.0, want.y).normalized() * look
	for d in Door.all:
		if is_instance_valid(d) and d.global_position.distance_to(pos) < look + 2.0 and d.crosses(pos, ahead):
			return d
	return null


func _floor_hit() -> Dictionary:
	var pos =  global_position
	_ray.from = pos + Vector3.UP * RAY_TOP
	_ray.to = pos + Vector3.DOWN * SNAP
	return get_world_3d().direct_space_state.intersect_ray(_ray)


func _slide_ready() -> bool:
	if not _grounded or is_prone() or _slide_rearm > 0.0:
		return false
	var flat =  planar_velocity()
	if not SlideMotion.ahead(flat, yaw):
		return false
	if flat.length() >= SlideMotion.ENTER_SPEED:
		return _begin_slide()
	var hit =  _floor_hit()
	if hit.is_empty():
		return false
	var n: Vector3 = hit.normal
	if SlideMotion.pull(n, SlideMotion.mu_of(SurfaceFX.of(hit.collider))) > 0.0 and SlideMotion.downhill_speed(SlideMotion.level_onto(flat, n), n) >= SlideMotion.DOWNHILL_ENTER:
		return _begin_slide()
	return false


func _begin_slide() -> bool:
	posture = Posture.SLIDE
	running = false
	_slide_air = 0.0
	_carry_air = false
	return true


func _slide_pilot(dt: float) -> bool:
	var hit =  _floor_hit() if _grounded else {}
	var n: Vector3 = hit.normal if not hit.is_empty() else Vector3.UP
	var along =  SlideMotion.level_onto(planar_velocity(), n)
	if _grounded:
		_slide_mu = SlideMotion.mu_of(SurfaceFX.of(hit.collider) if not hit.is_empty() else SurfaceFX.DEFAULT)
		var speed =  along.length()
		var jump =  pilot.jump_t > 0.0
		if speed <= SlideMotion.STAND_MAX and (jump or not pilot.crouch):
			_slide_rearm = SlideMotion.REARM
			posture = Posture.CROUCH if pilot.crouch else Posture.STAND
			if jump:
				pilot.jump_t = 0.0
				_vy = Player.JUMP_V * (Player.CROUCH_JUMP_MUL if pilot.crouch else 1.0) * ArmorKit.jump_mul(DollArmor.kg_of(ragdoll))
				_grounded = false
				_jumping = true
			return false
		if pilot.crouch and speed < SlideMotion.END_SPEED and SlideMotion.pull(n, _slide_mu) <= 0.0:
			_slide_rearm = SlideMotion.REARM
			posture = Posture.CROUCH
			return false
	pilot.jump_t = 0.0
	running = false
	var d =  _pilot_dir()
	var flat: Vector2
	avatar.slide_pose.steer = SlideMotion.steer_of(along, Vector3(d.x, 0.0, d.y))
	if _grounded:
		_slide_air = 0.0
		var v =  SlideMotion.step(along, n, Vector3(d.x, 0.0, d.y), _slide_mu, dt)
		flat = Vector2(v.x, v.z)
	else:
		_slide_air += dt
		if _slide_air > SlideMotion.AIR_T:
			posture = Posture.CROUCH if pilot.crouch else Posture.STAND
			_carry_air = true
			return false
		flat = SlideMotion.air(planar_velocity(), dt)
	if pilot.instant:
		yaw = pilot.yaw
	else:
		var err =  wrapf(pilot.yaw - yaw, - PI, PI)
		yaw = wrapf(yaw + clampf(err, - NpcPilot.TURN_RATE * dt, NpcPilot.TURN_RATE * dt), - PI, PI)
	_yaw_rate = 0.0
	rotation.y = yaw
	var moved =  _move(dt, Vector3(flat.x, 0.0, flat.y) * dt)
	global_position += moved
	_vertical(dt, Vector2(moved.x, moved.z).length(), Player.G_FALL)
	velocity = Vector3(moved.x / dt, 0.0, moved.z / dt)
	if _grounded:
		var under =  _floor_hit()
		_tilt_want = SlideMotion.tilt_of(under.normal, yaw) if not under.is_empty() else Vector2.ZERO
	_follow_tilt(dt)
	if _grounded:
		_air_top = - INF
		return true
	_air_top = maxf(_air_top, global_position.y)
	if _air_top - global_position.y > Player.SAFE_FALL and not bleeding.dead:
		_fall_loose()
	return true


func _pilot_dir() -> Vector2:
	var d =  (Basis(Vector3.UP, pilot.yaw) * Vector3(pilot.move.x, 0.0, pilot.move.y)).limit_length(1.0)
	return Vector2(d.x, d.z)


func _bump_head(dt: float) -> void :
	if _vy <= 0.0:
		return
	var pos =  global_position
	_ray.from = pos + Vector3.UP * (BODY_HEIGHT - 0.1)
	_ray.to = pos + Vector3.UP * (BODY_HEIGHT + _vy * dt)
	if not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty():
		_vy = 0.0


func _self_carried() -> bool:
	return pilot != null or mover != null


func _find_drop() -> bool:
	if _drop_cool > 0.0 or mover.status != NpcMover.Status.MOVING or not _grounded:
		return false
	var r =  mover.route
	var i =  mover.idx
	var pos =  global_position
	for k in range(maxi(i - 1, 0), mini(i + 2, r.size() - 1)):
		var a =  r[k]
		var b =  r[k + 1]
		if not nav.mod_links.is_empty():
			var ml =  nav.mod_link_at(a, b)
			if not ml.is_empty() and str(ml[3]) != "walk":
				if Vector2(a.x - pos.x, a.z - pos.z).length() > DROP_TRIGGER:
					return false
				return _take_link(ml)
		if a.y - b.y < NavWorld.DROP_MIN - 0.1 or not nav.is_drop(a, b):
			continue
		if Vector2(a.x - pos.x, a.z - pos.z).length() > DROP_TRIGGER:
			return false
		_drop_to = b
		_drop_t = 0.0
		return true
	return false


func _take_link(ml: Array) -> bool:
	var to: Vector3 = ml[2]
	ModWorld.npc_link(self, int(ml[0]), ml[1], to, str(ml[3]))
	match str(ml[3]):
		"teleport":
			global_position = to
			velocity = Vector3.ZERO
			_drop_cool = 0.5
			mover.replan()
			return false
		"jump":
			var rise =  maxf(0.3, to.y - global_position.y + 0.6)
			_vy = sqrt(2.0 * _gravity * rise)
			_grounded = false
			_jumping = true
			_drop_to = to
			_drop_t = 0.0
			return true
	_drop_cool = 1.0
	mover.stop()
	return false


func _air_ai(dt: float) -> bool:
	if _drop_to == Vector3.INF and _grounded:
		return false
	if is_prone():
		_drop_to = Vector3.INF
		return false
	var pos =  global_position
	if _grounded:
		_drop_t += dt
		var to =  Vector2(_drop_to.x - pos.x, _drop_to.z - pos.z)
		if _drop_t > DROP_GIVE_UP or to.length() < DROP_DONE:
			if _drop_t > DROP_GIVE_UP:
				_drop_cool = DROP_COOL
			_end_drop()
			return false
		var dir =  to.normalized()
		_turn(dt, atan2( - dir.x, - dir.y))
		var v =  planar_velocity().move_toward(dir * maxf(pace(), DROP_SPEED), (RUN_ACCEL if running else ACCEL) * dt)
		var moved =  _move(dt, Vector3(v.x, 0.0, v.y) * dt)
		global_position += moved
		_vertical(dt, Vector2(moved.x, moved.z).length())
		rotation.y = yaw
		velocity = Vector3(moved.x / dt, 0.0, moved.z / dt)
	else:
		var flat =  _move(dt, Vector3(velocity.x, 0.0, velocity.z) * dt)
		global_position += flat
		_vertical(dt, 0.0)
		velocity = Vector3(flat.x / dt, 0.0, flat.z / dt)
	if not _grounded:
		_air_top = maxf(_air_top, pos.y)
		if _air_top - global_position.y > Player.SAFE_FALL and not bleeding.dead:
			_drop_to = Vector3.INF
			_fall_loose()
		return true
	_check_land()
	return true


func _end_drop() -> void :
	_drop_to = Vector3.INF
	_drop_t = 0.0
	mover.replan()


func _check_land() -> void :
	if _air_top == - INF or not _grounded or _vy != 0.0:
		return
	_jumping = false
	var drop =  _air_top - global_position.y
	_air_top = - INF
	if drop >= Player.HARD_LAND_DROP:
		velocity = Vector3.ZERO
		_walk.start_hard_land()
	elif drop >= Player.LOW_LAND_DROP:
		_walk.start_land()
	if _drop_to != Vector3.INF:
		_end_drop()


func _hard_hold(dt: float) -> bool:
	if not _walk.hard_landing():
		return false
	if _walk.hard_locked():
		velocity = Vector3.ZERO
		_vertical(dt, 0.0)
		return true
	if mover.status == NpcMover.Status.MOVING:
		_walk.release_hard()
	return false


func _fall_loose() -> void :
	var fallen =  _air_top - global_position.y
	_air_top = - INF
	_jumping = false
	var want =  Vector3(velocity.x, - sqrt(2.0 * _gravity * fallen), velocity.z)
	controller.knock_down()
	var shift =  want - (ragdoll.center_of_mass()[1] as Vector3)
	for part in ragdoll.attached_parts():
		(ragdoll.bodies[part] as DollPart).linear_velocity += shift


func _think_every() -> float:
	if not DollLod.on():
		return 0.0
	if lod_tier == DollLod.Tier.NEAR or (brain.mode != NpcBrain.Mode.CALM and not GameSettings.npc_far_lod):
		return THINK_BUSY if brain.mode == NpcBrain.Mode.COMBAT else 0.0
	return DollLod.THINK[lod_tier]


func _process(dt: float) -> void :
	if _death_noted and ragdoll.idle:
		return
	if visual != null and _started:
		visual.frame(dt)
	if Net.authority() or dt <= 0.0 or not _started:
		if not _started:
			_begin()
		_prev = global_position
		if Net.authority() and mover != null:
			_smooth()
			_aim_head(dt)
		return
	if ragdoll.net_driven:
		_prev = global_position
		crouch_anim.reset()
		return
	var d =  global_position - _prev
	_prev = global_position
	var flat =  Vector2(d.x, d.z) / dt
	yaw = rotation.y
	var fwd =  Vector2( - sin(yaw), - cos(yaw))
	var k =  minf(1.0, REPLICA_SMOOTH * dt)
	_seen_speed += (flat.length() - _seen_speed) * k
	_seen_fwd += (flat.dot(fwd) - _seen_fwd) * k
	_seen_side += (flat.dot(Vector2(cos(yaw), - sin(yaw))) - _seen_side) * k
	_seen_vy += (d.y / dt - _seen_vy) * k
	_remote_air()
	if avatar.face != null:
		avatar.face.fear = move_toward(avatar.face.fear, remote_fear, FEAR_FADE * dt * 3.0)
	_remote_pose(dt)
	_aim_head(dt)
	if hold_mod_anim():
		return
	if remote_mode == NpcBrain.Mode.SURRENDER and remote_posture == Posture.STAND and _seen_speed < SURRENDER_STILL:

		crouch_anim.reset()
		_hold_surrender()
		return
	if _crouch_owns(remote_posture, _seen_speed, 9.0 if _seen_speed > REMOTE_CROUCH_WALK else -1.0):
		return
	if remote_posture == Posture.SQUAT and _walk.clip_for(SQUAT_CLIP) != SQUAT_CLIP:
		_hold_squat()
		return
	if remote_posture == Posture.CLIMB:
		_walk.update(dt, 0.0, true, false, 0.0, false, 0.0)
		if avatar.foot_ground != null:
			avatar.foot_ground.set("engaged", false)
		return
	var lying =  PlayerAnim.PRONE_NONE
	if remote_posture == Posture.PRONE_DOWN:
		lying = PlayerAnim.PRONE_DOWN
	elif remote_posture == Posture.PRONE:
		lying = PlayerAnim.PRONE_LYING
	var run =  remote_run or remote_mode == NpcBrain.Mode.FLEE or (remote_mode == NpcBrain.Mode.EVACUATE and _seen_speed > EVAC_RUN_SEEN) or (ZombieMotion.runs(self) and _seen_speed > ZombieMotion.RUN_SEEN)
	if _walk.hard_landing() and not _walk.hard_locked() and _seen_speed > SURRENDER_STILL:
		_walk.release_hard()
	_walk.update(dt, _seen_speed, not _seen_air and remote_posture != Posture.SWIM, false, _seen_vy, 
		remote_posture == Posture.CROUCH, _seen_fwd, false, run and remote_posture == Posture.STAND, 
		remote_posture == Posture.SWIM, lying, _seen_side, false, remote_posture == Posture.SLIDE)


func _begin() -> void :
	_started = true
	yaw = rotation.y
	_yaw_rate = 0.0
	_prev = global_position
	_vis_prev = global_transform
	_vis_curr = global_transform
	_vis_span = 1
	_vis_tick = Engine.get_physics_frames()
	if _half_slot < 0:
		_half_slot = _half_next
		_half_next += 1


func _smooth_half() -> void :
	if controller.state != RagdollController.State.ANIMATED or (ragdoll.is_any_dynamic() and not controller.clutching_only()) or _vis_prev.origin.distance_to(_vis_curr.origin) > SMOOTH_SNAP:
		_unshift()
		return
	var f =  Engine.get_physics_frames()
	var stepped =  visual != null and visual.throttled
	var xf =  _vis_last
	var a =  -2.0
	if not (stepped and visual.deferred):
		var phase =  float(f - _vis_tick)
		a = clampf((phase + (1.0 if stepped else Engine.get_physics_interpolation_fraction())) * 0.5, 0.0, 1.0)
		if _vis_shifted and a == _vis_shown and f == _vis_shown_tick:
			return
		xf = _vis_curr if a >= 1.0 else _vis_prev.interpolate_with(_vis_curr, a)
		_vis_last = xf
	elif _vis_shifted and a == _vis_shown and f == _vis_shown_tick:
		return
	_vis_shown = a
	_vis_shown_tick = f
	if a >= 1.0:
		_unshift()
		return
	if not _vis_shifted:
		_vis_base = avatar.transform
		_vis_shifted = true
	avatar.global_transform = xf * _vis_base


func _smooth() -> void :
	if _vis_span > 1:
		_smooth_half()
		return
	if visual != null and visual.throttled:
		if visual.deferred:
			if not _vis_shifted:
				_vis_base = avatar.transform
				_vis_shifted = true
			avatar.global_transform = _vis_prev * _vis_base
			return
		_unshift()
		return
	var steer =  pilot != null and pilot.instant
	if DollLod.on() and (lod_tier != DollLod.Tier.NEAR or (_vis_prev == _vis_curr and not steer)):
		_unshift()
		return
	if controller.state != RagdollController.State.ANIMATED\
	or (ragdoll.is_any_dynamic() and not controller.clutching_only())\
	or _vis_prev.origin.distance_to(_vis_curr.origin) > SMOOTH_SNAP:
		_unshift()
		return
	if not _vis_shifted:
		_vis_base = avatar.transform
		_vis_shifted = true
	var xf =  _vis_prev.interpolate_with(_vis_curr, Engine.get_physics_interpolation_fraction())
	if steer and not is_prone():
		xf.basis = Basis(Vector3.UP, pilot.yaw)
	avatar.global_transform = xf * _vis_base


func _unshift() -> void :
	if _vis_shifted:
		_vis_shifted = false
		avatar.transform = _vis_base


func _aim_head(dt: float) -> void :
	var hl =  avatar.head_look
	if hl == null:
		return
	if _bend != null and (pilot == null or not _upright()):
		_bend.reset(hl)
		_bend = null
	if pilot != null and _upright():
		_head_yaw = 0.0
		_head_pitch = pilot.pitch
		hl.yaw = 0.0
		hl.pitch = pilot.pitch
		hl.weight = avatar.climb_pose.head_keep()
		_pilot_bend(dt, hl)
		if avatar.face != null:
			avatar.face.gaze_at = Vector3.INF
		return
	if DollLod.on() and lod_tier != DollLod.Tier.NEAR:
		var kd =  1.0 - exp( - dt / LOOK_TAU)
		_head_yaw = 0.0 if absf(_head_yaw) < 0.01 else _head_yaw * (1.0 - kd)
		_head_pitch = 0.0 if absf(_head_pitch) < 0.01 else _head_pitch * (1.0 - kd)
		hl.yaw = _head_yaw
		hl.pitch = _head_pitch
		hl.weight = (1.0 if absf(_head_yaw) + absf(_head_pitch) > 0.0 else 0.0) * avatar.climb_pose.head_keep()
		if avatar.face != null:
			avatar.face.gaze_at = Vector3.INF
		return
	var on =  false
	var ty =  0.0
	var tp =  0.0
	if brain == null and remote_head != Vector2.INF and _upright():
		ty = remote_head.x
		tp = remote_head.y
		on = true
	elif look_point != Vector3.INF and _upright():
		var d =  avatar.skeleton.global_basis.orthonormalized().inverse() * (look_point - avatar.eye_position())
		var flat =  Vector2(d.x, d.z).length()
		if flat > 0.05:
			ty = atan2(d.x, d.z)
			tp = atan2(d.y, flat)
			on = absf(ty) <= LOOK_REACH
	var k =  1.0 - exp( - dt / LOOK_TAU)
	_head_yaw += ((clampf(ty, - LOOK_YAW, LOOK_YAW) if on else 0.0) - _head_yaw) * k
	_head_pitch += ((clampf(tp, - LOOK_PITCH, LOOK_PITCH) if on else 0.0) - _head_pitch) * k
	hl.yaw = _head_yaw
	hl.pitch = _head_pitch
	hl.weight = (1.0 if absf(_head_yaw) + absf(_head_pitch) > 0.002 else 0.0) * avatar.climb_pose.head_keep()
	if avatar.face != null:
		avatar.face.gaze_at = look_point if on else Vector3.INF


func _pilot_bend(dt: float, hl: SkeletonModifier3D) -> void :
	var on =  posture == Posture.CROUCH and _grounded and swim == null
	if _bend == null:
		if not on:
			return
		_bend = CrouchBend.new()
	var near =  on and - pilot.pitch > CrouchBend.FROM
	_bend.update(dt, hl, on, pilot.pitch, pilot.yaw, avatar.eye_position(), get_world_3d() if near else null, ragdoll.rids())


func _crouch_owns(p: int, moving: float, move: float) -> bool:
	var want =  ""
	if _upright() and (crouch_anim.phase != NpcCrouchAnim.Phase.NONE or moving < NpcCrouchAnim.ENTER_SPEED
			or (p == Posture.HIDE and crouch_anim.low_now())):
		if p == Posture.HIDE:
			want = "hide"
		elif p == Posture.SQUAT and _walk.clip_for(SQUAT_CLIP) == SQUAT_CLIP:
			want = "squat"
	return crouch_anim.update(want, move, p == Posture.CROUCH)


func _hold_squat() -> void :
	var clip =  _walk.clip_for(SQUAT_CLIP)
	if avatar.anim.current_animation != clip and avatar.anim.has_animation(clip):
		avatar.anim.play(clip, SQUAT_BLEND if clip == SQUAT_CLIP else ZombieMotion.KNEEL_BLEND)


func head_net() -> Vector2:
	return Vector2(_head_yaw, _head_pitch)


func yield_close() -> bool:
	return brain != null and brain.mode == NpcBrain.Mode.SURRENDER and brain.yielder != null and brain.yielder.close


func _hold_surrender() -> void :
	if hands != null and hands.weapon != null and not hands.weapon.is_stowed():
		return
	var close =  remote_close if brain == null else (brain.yielder != null and brain.yielder.close)
	var clip =  SURRENDER_CLOSE_CLIP if close and avatar.anim.has_animation(SURRENDER_CLOSE_CLIP) else SURRENDER_CLIP
	if avatar.anim.current_animation != clip and avatar.anim.has_animation(clip):
		avatar.anim.play(clip, SURRENDER_BLEND)


func _combat_feet(dt: float, want: Vector2) -> void :
	if step_want == Vector2.INF or combat_face == Vector3.INF or not _grounded or brain == null\
	or brain.mode != NpcBrain.Mode.COMBAT or profile == null or profile.zombie or is_prone():
		return
	var pv =  planar_velocity()
	var nv =  pv + (want - pv) * (1.0 - exp( - dt / COMBAT_TAU))
	velocity.x = nv.x
	velocity.z = nv.y


func _locomote(dt: float, want: Vector2, full =  true) -> void :
	if mover._m != null and Native.on:
		mover._m.locomote(dt, want, full, DollLod.on())
		return
	if full and _in_static():
		var pos =  global_position
		var on =  nav.closest(pos)
		var back =  Vector3(on.x - pos.x, 0.0, on.z - pos.z).limit_length(RESCUE_SPEED * dt)
		global_position += back
		_vertical(dt, back.length())
		velocity = back / dt
		return
	var want_speed =  want.length()
	if step_want != Vector2.INF and combat_face != Vector3.INF:
		var to_f =  Vector2(combat_face.x - global_position.x, combat_face.z - global_position.z)
		if to_f.length() > 0.15:
			_turn(dt, atan2( - to_f.x, - to_f.y))
		var sv =  planar_velocity().move_toward(want, FOOT_ACCEL * dt)
		var sr =  _clamp_to_mesh(dt, sv)
		var smoved =  _move(dt, Vector3(sr.x, 0.0, sr.y) * dt)
		global_position += smoved
		_vertical(dt, Vector2(smoved.x, smoved.z).length())
		rotation.y = yaw
		velocity = Vector3(smoved.x / dt, 0.0, smoved.z / dt)
		return
	if combat_face != Vector3.INF and want_speed > 0.05:
		var to_t =  Vector2(combat_face.x - global_position.x, combat_face.z - global_position.z)
		if to_t.length() > 0.2 and to_t.length() < BACK_RANGE\
		and want.dot(to_t.normalized()) < BACK_DOT * want_speed:
			_turn(dt, atan2( - to_t.x, - to_t.y))
			var vel =  planar_velocity().move_toward(want / want_speed * minf(want_speed, BACK_COMBAT), ACCEL * dt)
			var rv =  _clamp_to_mesh(dt, vel)
			var rmoved =  _move(dt, Vector3(rv.x, 0.0, rv.y) * dt)
			global_position += rmoved
			_vertical(dt, Vector2(rmoved.x, rmoved.z).length())
			rotation.y = yaw
			velocity = Vector3(rmoved.x / dt, 0.0, rmoved.z / dt)
			return
	var back =  want_speed > 0.05 and (mover.status != NpcMover.Status.MOVING or combat_back)\
	and want.dot(facing()) < BACK_DOT * want_speed
	var target_yaw =  yaw
	if want_speed > 0.05 and not back:
		target_yaw = atan2( - want.x, - want.y)
	elif face_at != Vector3.INF and planar_velocity().length() < FACE_SLOW:
		var to =  face_at - global_position
		if Vector2(to.x, to.z).length() > 0.2:
			target_yaw = atan2( - to.x, - to.z)
	_turn(dt, target_yaw)
	var err =  wrapf(target_yaw - yaw, - PI, PI)
	var fwd =  facing()
	var goal =  0.0
	if back:
		goal = - minf(want_speed, BACK_SPEED) * clampf( - want.dot(fwd) / want_speed, 0.0, 1.0)
	elif want_speed > 0.05:
		goal = want_speed * clampf((cos(err) - FACE_COS) / (1.0 - FACE_COS), 0.0, 1.0)
	var cur =  planar_velocity().dot(fwd)
	cur = move_toward(cur, goal, (RUN_ACCEL if running else ACCEL) * dt)
	var v =  _clamp_to_mesh(dt, fwd * cur)
	var moved =  _move(dt, Vector3(v.x, 0.0, v.y) * dt)
	global_position += moved
	_vertical(dt, Vector2(moved.x, moved.z).length())
	rotation.y = yaw
	velocity = Vector3(moved.x / dt, 0.0, moved.z / dt)


func _dodge_step(dt: float) -> void :
	running = dodge.urgent
	if _grounded:
		_jumping = false
	var want =  Vector2.ZERO if dodge.braking() else dodge.v
	var want_speed =  want.length()
	var dir =  want / want_speed if want_speed > 0.01 else facing()
	if dodge.braking() and planar_velocity().length() < NpcDodge.BRAKE_DONE:
		dodge.stop_brake()
	var target_yaw =  atan2( - dir.x, - dir.y)
	_turn(dt, target_yaw, dodge.turn_k())
	var err =  wrapf(target_yaw - yaw, - PI, PI)
	var fwd =  facing()
	var goal =  want_speed * clampf((cos(err) - FACE_COS) / (1.0 - FACE_COS), 0.0, 1.0)
	var v =  planar_velocity().move_toward(fwd * goal, dodge.accel() * dt)
	if _grounded and _vy <= 0.0 and dodge.wants_leap(err):
		dodge.leapt()
		var lv =  fwd * maxf(v.dot(fwd), NpcDodge.LEAP_SPEED)
		velocity = Vector3(lv.x, 0.0, lv.y)
		_vy = NpcDodge.LEAP_VY
		_grounded = false
		_jumping = true
		_air_top = global_position.y
		rotation.y = yaw
		return
	v = _clamp_to_mesh(dt, v)
	var moved =  _move(dt, Vector3(v.x, 0.0, v.y) * dt)
	global_position += moved
	_vertical(dt, Vector2(moved.x, moved.z).length())
	rotation.y = yaw
	velocity = Vector3(moved.x / dt, 0.0, moved.z / dt)


func _turn(dt: float, target_yaw: float, k =  1.0) -> void :
	var err =  wrapf(target_yaw - yaw, - PI, PI)
	var cap =  minf(TURN_RATE * k, sqrt(2.0 * TURN_ACCEL * k * k * absf(err)))
	_yaw_rate = move_toward(_yaw_rate, cap * signf(err), TURN_ACCEL * k * k * dt)
	var step =  _yaw_rate * dt
	if signf(step) == signf(err) and absf(step) > absf(err):
		step = err
		_yaw_rate = 0.0
	yaw = wrapf(yaw + step, - PI, PI)


func _in_static() -> bool:
	_query.motion = Vector3.ZERO
	_query.transform = Transform3D(Basis(), global_position + _offset)
	for hit in get_world_3d().direct_space_state.intersect_shape(_query, 8):
		if hit.collider is StaticBody3D:
			return true
	return false


func _clamp_to_mesh(dt: float, v: Vector2) -> Vector2:
	if v.length_squared() < 1e-08:
		return v
	if _interior(global_position + Vector3(v.x, 0.0, v.y) * dt):
		return v
	var pos =  global_position
	var here =  nav.below(pos)
	if Vector2(here.x - pos.x, here.z - pos.z).length() > OFF_MESH:
		return v
	var next =  pos + Vector3(v.x, 0.0, v.y) * dt
	var on =  nav.below(next)
	if Vector2(on.x - next.x, on.z - next.z).length() <= CLAMP_EPS:
		return v
	var fixed =  Vector2(on.x - pos.x, on.z - pos.z) / dt
	var cap =  v.length()
	if fixed.length() > cap:
		fixed = fixed.normalized() * cap
	if fixed.dot(v) > 0.5 * cap * cap:
		return fixed
	for deg in SLIDE_TRIES:
		var cand =  v.rotated(deg_to_rad(deg)) * cos(deg_to_rad(deg))
		var at =  pos + Vector3(cand.x, 0.0, cand.y) * dt
		var hit =  nav.below(at)
		if Vector2(hit.x - at.x, hit.z - at.z).length() <= CLAMP_EPS:
			return cand
	return fixed


func _interior(next: Vector3) -> bool:
	if not DollLod.on():
		return false
	var pos =  global_position
	if _clear_rev != nav.rev or _clear_at == Vector3.INF or absf(pos.y - _clear_at.y) > STEP\
	or Vector2(next.x - _clear_at.x, next.z - _clear_at.z).length() > _clear_r - CLEAR_EPS:
		var w =  nav.walls_near(pos, CLEAR_PROBE)
		_clear_at = pos
		_clear_r = float(w[0][0]) if not w.is_empty() else CLEAR_PROBE
		_clear_rev = nav.rev
	return Vector2(next.x - _clear_at.x, next.z - _clear_at.z).length() <= _clear_r - CLEAR_EPS


func _move(dt: float, motion: Vector3) -> Vector3:
	if motion.length_squared() < 1e-10:
		return Vector3.ZERO
	var walls =  MapOutskirts.mask(global_position, 1)
	_query.collision_mask = walls
	_lie_query.collision_mask = walls
	var q =  _query
	var xf =  Transform3D(Basis(), global_position + _offset)
	if is_prone():
		q = _lie_query
		xf = _lie_xf(global_position, yaw, tilt)
		q.motion = Vector3.ZERO
		q.transform = xf
		if _blocked(q):
			return motion
	var space =  get_world_3d().direct_space_state
	var base =  xf.origin
	var done =  Vector3.ZERO
	var left =  motion
	for i in 3:
		if left.length_squared() < 1e-10:
			break
		q.motion = left
		q.transform = Transform3D(xf.basis, base + done)
		var r =  space.cast_motion(q)
		var safe =  float(r[0])
		var unsafe =  float(r[1])
		done += left * safe
		if safe >= 1.0:
			break
		q.motion = Vector3.ZERO
		q.transform = Transform3D(xf.basis, base + done + left * (unsafe - safe) + left.normalized() * 0.01)
		var info =  space.get_rest_info(q)
		if info.is_empty():
			break
		var n: Vector3 = info.normal
		n.y = 0.0
		if n.length_squared() < 1e-06:
			break
		n = n.normalized()
		_touched(info, n)
		left = left * (1.0 - safe)
		left -= n * left.dot(n)
		if left.dot(motion) <= 0.0:
			break
	return done


func _touched(info: Dictionary, n: Vector3) -> void :
	var other =  instance_from_id(int(info.collider_id))
	if other is StaticBody3D:
		wall_hits += 1
		return
	body_hits += 1
	if other is DollPart:
		return
	var rb =  other as RigidBody3D
	if rb != null and not rb.freeze:
		rb.apply_impulse( - n * PUSH, (info.point as Vector3) - rb.global_position)


func _vertical(dt: float, ran: float, g =  0.0) -> void :
	var grav =  g if g > 0.0 else _gravity
	var space =  get_world_3d().direct_space_state
	var pos =  global_position
	_ray.from = pos + Vector3.UP * RAY_TOP
	_ray.to = pos + Vector3.DOWN * SNAP
	var hit =  space.intersect_ray(_ray)
	if not hit.is_empty() and _vy <= 0.0:
		var floor_y: float = (hit.position as Vector3).y
		var dy =  floor_y - pos.y
		if dy > 0.0:
			pos.y += dy if dy <= ran * SLOPE_RISE + 0.02 else minf(dy, STEP_RATE * dt)
			_vy = 0.0
		elif - dy <= ran * SLOPE_RISE + 0.02:
			pos.y += dy
			_vy = 0.0
		else:
			_vy -= grav * dt
			pos.y = maxf(pos.y + _vy * dt, floor_y)
			if pos.y <= floor_y:
				_vy = 0.0
		_grounded = true
	else:
		_vy -= grav * dt
		pos.y += _vy * dt
		_grounded = false
	global_position = pos


func _animate(dt: float) -> void :
	if not Net.authority():
		return
	var d =  global_position - _prev
	_prev = global_position
	if controller.state != RagdollController.State.ANIMATED:
		crouch_anim.reset()
		return
	if hold_mod_anim():
		return
	var flat =  Vector2(d.x, d.z) / dt
	var fwd =  Vector2( - sin(yaw), - cos(yaw))
	if is_prone():
		crouch_anim.reset()
		var lying =  PlayerAnim.PRONE_LYING
		if posture == Posture.PRONE_DOWN:
			lying = PlayerAnim.PRONE_DOWN
		elif posture == Posture.PRONE_UP:
			lying = PlayerAnim.PRONE_UP
		var side =  flat.dot(Vector2(cos(yaw), - sin(yaw))) if pilot != null else 0.0
		_walk.update(dt, flat.length(), true, false, 0.0, false, flat.dot(fwd), false, false, false, lying, side)
		return
	if pilot == null and brain != null and brain.mode == NpcBrain.Mode.SURRENDER and _upright()\
	and flat.length() < SURRENDER_STILL and posture != Posture.SWIM:
		crouch_anim.reset()
		_hold_surrender()
		return
	if _crouch_owns(posture, flat.length(), crouch_walk):
		return
	if posture == Posture.SQUAT and _upright() and _walk.clip_for(SQUAT_CLIP) != SQUAT_CLIP:
		_hold_squat()
		return
	if posture == Posture.CLIMB:
		_walk.update(dt, 0.0, true, false, 0.0, false, 0.0)
		if avatar.foot_ground != null:
			avatar.foot_ground.set("engaged", false)
		return
	if posture == Posture.SWIM:
		_walk.swim_exit = swim.exit_t if swim != null and swim.exiting else -1.0
		_walk.swim_under = swim != null and swim.under
		if swim != null:
			_walk.swim_power = swim.power
		_walk.update(dt, flat.length(), false, false, velocity.y, false, flat.dot(fwd), false, false, true, 
			PlayerAnim.PRONE_NONE, flat.dot(Vector2(cos(yaw), - sin(yaw))))
		return
	_walk.update(dt, flat.length(), _grounded, _jumping, _vy, posture == Posture.CROUCH, flat.dot(fwd), false, running, 
		false, PlayerAnim.PRONE_NONE, flat.dot(Vector2(cos(yaw), - sin(yaw))), false, posture == Posture.SLIDE)


func _on_went_down() -> void :
	if climb != null:
		climb.cancel()
	downs += 1
	velocity = Vector3.ZERO
	_vy = 0.0
	_stand_posture()


func _on_recovered(root: Transform3D) -> void :
	super._on_recovered(root)
	yaw = rotation.y
	_yaw_rate = 0.0
	_prev = global_position
	_vis_shifted = false
	_vis_prev = global_transform
	_vis_curr = global_transform
	_vis_span = 1
	velocity = Vector3.ZERO
	_vy = 0.0
	_stand_posture()
	if wander != null:
		wander.rest()


func _on_swam(root: Transform3D) -> void :
	_on_recovered(root)
	if swim == null:
		swim = NpcSwim.new(self)
	posture = Posture.SWIM


func _stand_posture() -> void :
	posture = Posture.STAND
	combat_squat = false
	tilt = Vector2.ZERO
	_tilt_want = Vector2.ZERO
	_duck_t = 0.0
	_duck_walk = false
	_prone_face = INF
	_prone_air = 0.0


func _on_laid_prone(root: Transform3D) -> void :
	_on_recovered(root)
	posture = Posture.PRONE
	controller.lying = true
	var g =  _prone_ground(global_position, yaw)
	tilt = Player._clamp_tilt(g.tilt) if g.hit else Vector2.ZERO
	_tilt_want = tilt
	_pose_tilt()
	_walk.enter_lying(RagdollController.PRONE_CLIP)
	_start_lying()
	if mover != null:
		mover.stop()
	if brain != null:
		brain.on_prone()


func _start_lying() -> void :
	_up_retry = UP_RETRY
	_lain = 0.0
	if controller.can_stand():
		_lie_left = randf_range(LIE_TIME.x, LIE_TIME.y)
	else:
		_lie_left = randf_range(UP_DELAY.x, UP_DELAY.y)


func _wants_up(dt: float) -> bool:
	if pilot != null or brain == null:
		return false
	if not controller.can_stand():
		_lie_left = maxf(_lie_left, UP_DELAY.x)
		return false
	_lie_left -= dt
	_up_retry -= dt
	_lain += dt
	if _lie_left > 0.0 and not (_lain >= UP_URGENT and _danger_near()):
		return false
	if _up_retry > 0.0 or brain.mode == NpcBrain.Mode.SURRENDER:
		return false
	_up_retry = UP_RETRY
	return true


func _ask_prone(dt: float) -> void :
	if controller.state != RagdollController.State.DYNAMIC:
		return
	if pilot != null or ragdoll.held() or not can_crawl():
		return
	_prone_ask -= dt
	if _prone_ask > 0.0:
		return
	_prone_ask = PRONE_ASK
	var away =  brain.away_dir() if brain != null else Vector3.ZERO
	if controller.prone_pending():
		if not _danger_near():
			return
		if _soft_down and controller.can_stand():
			_hurt_lies = 0
			controller.request_getup()
		else:
			controller.request_prone(away, randf_range(DOWN_WAIT_URGENT.x, DOWN_WAIT_URGENT.y))
		return
	if not needs_prone():
		return
	_soft_down = controller.can_stand()
	controller.request_prone(away, _down_wait())


func _try_prone(dt: float) -> bool:
	if _prone_face != INF:
		velocity = Vector3.ZERO
		_turn(dt, _prone_face)
		rotation.y = yaw
		if absf(wrapf(_prone_face - yaw, - PI, PI)) > PRONE_FACE_TOL:
			return true
		_prone_face = INF
		_prone_retry = PRONE_RETRY
		return _begin_prone(yaw)
	_prone_retry -= dt
	if _prone_retry > 0.0:
		return false
	_prone_retry = PRONE_RETRY
	for turn in PRONE_HEADINGS:
		var y =  wrapf(yaw + float(turn), - PI, PI)
		if _prone_plan(y).is_empty():
			continue
		if is_zero_approx(float(turn)):
			return _begin_prone(y)
		_prone_face = y
		return true
	return false


func _prone_plan(body_yaw: float) -> Dictionary:
	if not avatar.anim.has_animation(DOWN_CLIP):
		return {}
	var end_t =  _walk.settle_time(DOWN_CLIP)
	var hips =  _hips_stand
	var hi =  avatar.skeleton.find_bone(PlayerAvatar.HIPS_BONE)
	if hi >= 0:
		hips = avatar.skeleton.get_bone_pose_position(hi).y
	var entry =  minf(_walk.time_at_hips(DOWN_CLIP, hips), end_t)
	var switch_t =  clampf(_walk.time_at_hips(DOWN_CLIP, Player.PRONE_SHAPE_HIPS), entry, end_t)
	var travel0 =  _walk.travel_at(DOWN_CLIP, entry)
	var yb =  Basis(Vector3.UP, body_yaw + PI)
	var end =  global_position + yb * (_walk.travel_at(DOWN_CLIP, end_t) - travel0)
	var g =  _prone_ground(end, body_yaw)
	if not g.hit:
		return {}
	var t: Vector2 = g.tilt
	if Player.too_steep(t):
		return {}
	end.y = float(g.y)
	var mid =  global_position + yb * (_walk.travel_at(DOWN_CLIP, switch_t) - travel0)
	mid.y = lerpf(global_position.y, end.y, 0.5)
	if not _prone_fits(end, body_yaw, t) or not _prone_fits(mid, body_yaw, t):
		return {}
	return {"entry": entry, "travel0": travel0}


func _begin_prone(body_yaw: float) -> bool:
	var plan =  _prone_plan(body_yaw)
	if plan.is_empty():
		return false
	yaw = body_yaw
	rotation.y = yaw
	_yaw_rate = 0.0
	velocity = Vector3.ZERO
	posture = Posture.PRONE_DOWN
	controller.lying = true
	_prone_t = float(plan.entry)
	_prone_travel = plan.travel0
	_prone_air = 0.0
	mover.stop()
	_walk.start_prone(DOWN_CLIP, _prone_t)
	return true


func _step_prone(dt: float) -> void :
	if posture == Posture.PRONE_DOWN:
		_tick_prone_down(dt)
		return
	if posture == Posture.PRONE_UP:
		_tick_prone_up(dt)
		return
	if not can_crawl():
		controller.knock_down()
		return
	if _wants_up(dt) and _begin_stand():
		_hurt_lies = 0
		_hurt_at = controller.vigor
		mover.stop()
		return
	brain.update_prone(dt)
	var want =  Vector2.ZERO
	if brain.crawling():
		want = mover.steer(dt, planar_velocity())
	_crawl(dt, want)


func _tick_prone_down(dt: float) -> void :
	_prone_t += dt
	var tr =  _walk.travel_at(DOWN_CLIP, _prone_t)
	var move =  Basis(Vector3.UP, yaw + PI) * (tr - _prone_travel)
	_prone_travel = tr
	move.y = 0.0
	global_position += move
	_vertical(dt, Vector2(move.x, move.z).length())
	velocity = move / dt
	var hips =  _walk.hips_y_at(DOWN_CLIP, _prone_t)
	var k =  clampf((_hips_stand - hips) / maxf(0.01, _hips_stand - _hips_prone), 0.0, 1.0)
	var g =  _prone_ground(global_position, yaw)
	if g.hit:
		_tilt_want = Player._clamp_tilt(g.tilt) * k
	_follow_tilt(dt)
	if _prone_t >= _walk.settle_time(DOWN_CLIP):
		posture = Posture.PRONE
		_start_lying()
		brain.on_prone()


func _crawl(dt: float, want: Vector2) -> void :
	var want_speed =  want.length()
	var target =  yaw
	if want_speed > 0.05:
		target = atan2( - want.x, - want.y)
	var step =  clampf(wrapf(target - yaw, - PI, PI), - CRAWL_TURN * dt, CRAWL_TURN * dt)
	if absf(step) > 1e-05:
		yaw = _crawl_turn(yaw, wrapf(yaw + step, - PI, PI))
	var err =  wrapf(target - yaw, - PI, PI)
	var fwd =  facing()
	var goal =  0.0
	if want_speed > 0.05:
		goal = want_speed * clampf((cos(err) - FACE_COS) / (1.0 - FACE_COS), 0.0, 1.0)
	var cur =  move_toward(planar_velocity().dot(fwd), goal, CRAWL_ACCEL * dt)
	var v =  _clamp_to_mesh(dt, fwd * cur)
	if v.length_squared() > 0.0001:
		var dir =  Vector3(v.x, 0.0, v.y)
		if not _crawl_ok(global_position + dir * dt + dir.normalized() * Player.PRONE_EDGE_LOOK):
			v = Vector2.ZERO
	var moved =  _move(dt, Vector3(v.x, 0.0, v.y) * dt)
	global_position += moved
	_vertical(dt, Vector2(moved.x, moved.z).length())
	rotation.y = yaw
	velocity = Vector3(moved.x / dt, 0.0, moved.z / dt)
	_hold_ground(dt)


func _crawl_ok(ahead: Vector3) -> bool:
	var g =  _prone_ground(ahead, yaw)
	return g.hit and not Player.too_steep(g.tilt)


func _hold_ground(dt: float) -> void :
	var g =  _prone_ground(global_position, yaw)
	if g.hit:
		_prone_air = 0.0
		_tilt_want = Player._clamp_tilt(g.tilt)
	else:
		_prone_air += dt
		if _prone_air >= PRONE_FALL_T:
			controller.knock_down()
			return
	_follow_tilt(dt)


func _crawl_pilot(dt: float) -> void :
	var step =  clampf(wrapf(pilot.yaw - yaw, - PI, PI), - CRAWL_TURN * dt, CRAWL_TURN * dt)
	if absf(step) > 1e-05:
		yaw = _crawl_turn(yaw, wrapf(yaw + step, - PI, PI))
	var input =  pilot.move.limit_length(1.0)
	var along =  1.0 if input.y < 0.0 else Player.SPEED_PRONE_BACK / Player.SPEED_PRONE
	var side =  Player.SPEED_PRONE_SIDE / Player.SPEED_PRONE
	var wish =  Basis(Vector3.UP, yaw) * Vector3(input.x * side, 0.0, input.y * along) * crawl_speed()
	var v =  planar_velocity().lerp(Vector2(wish.x, wish.z), 1.0 - exp( - dt / Player.TAU_GROUND))
	if v.length_squared() > 0.0001:
		var dir =  Vector3(v.x, 0.0, v.y)
		if not _crawl_ok(global_position + dir * dt + dir.normalized() * Player.PRONE_EDGE_LOOK):
			v = Vector2.ZERO
	var moved =  _move(dt, Vector3(v.x, 0.0, v.y) * dt)
	global_position += moved
	_vertical(dt, Vector2(moved.x, moved.z).length())
	rotation.y = yaw
	velocity = Vector3(moved.x / dt, 0.0, moved.z / dt)
	_hold_ground(dt)


func _begin_stand() -> bool:
	if not avatar.anim.has_animation(UP_CLIP):
		return false
	if not controller.can_stand():
		if hands != null:
			hands._show_hint("无法站立")
		return false
	var end =  global_position + Basis(Vector3.UP, yaw + PI) * _walk.travel_at(UP_CLIP, _walk.settle_time(UP_CLIP))
	var ground: Variant = _ground_at(end + Vector3.UP * Player.PRONE_PROBE_UP, end + Vector3.DOWN * Player.PRONE_PROBE_DOWN)
	if ground != null:
		end.y = (ground as Vector3).y
	if not _stand_fits(global_position) or not _stand_fits(end):
		if hands != null:
			hands._show_hint("此处无法站起")
		return false
	posture = Posture.PRONE_UP
	velocity = Vector3.ZERO
	_prone_t = 0.0
	_prone_travel = Vector3.ZERO
	_walk.start_prone(UP_CLIP, 0.0)
	return true


func _stand_fits(at: Vector3) -> bool:
	_query.motion = Vector3.ZERO
	_query.transform = Transform3D(Basis(), at + _offset)
	return not _blocked(_query)


func _tick_prone_up(dt: float) -> void :
	_prone_t += dt
	var tr =  _walk.travel_at(UP_CLIP, _prone_t)
	var move =  Basis(Vector3.UP, yaw + PI) * (tr - _prone_travel)
	_prone_travel = tr
	move.y = 0.0
	global_position += move
	_vertical(dt, Vector2(move.x, move.z).length())
	velocity = move / dt
	var hips =  _walk.hips_y_at(UP_CLIP, _prone_t)
	var k =  clampf((_hips_stand - hips) / maxf(0.01, _hips_stand - _hips_prone), 0.0, 1.0)
	var g =  _prone_ground(global_position, yaw)
	_tilt_want = (Player._clamp_tilt(g.tilt) if g.hit else Vector2.ZERO) * k
	_follow_tilt(dt)
	if _prone_t >= _walk.settle_time(UP_CLIP):
		posture = Posture.STAND
		controller.lying = false
		tilt = Vector2.ZERO
		_tilt_want = Vector2.ZERO
		_prone_air = 0.0
		_pose_tilt()


func _crawl_turn(from: float, to: float) -> float:
	if _fits_facing(to) or not _fits_facing(from):
		return to
	var lo =  0.0
	var hi =  1.0
	for i in 5:
		var mid =  (lo + hi) * 0.5
		if _fits_facing(lerp_angle(from, to, mid)):
			lo = mid
		else:
			hi = mid
	return lerp_angle(from, to, lo)


func _fits_facing(body_yaw: float) -> bool:
	var g =  _prone_ground(global_position, body_yaw)
	var t: Vector2 = Player._clamp_tilt(g.tilt) if g.hit else tilt
	return _prone_fits(global_position, body_yaw, t)


func _lie_xf(origin: Vector3, body_yaw: float, t: Vector2) -> Transform3D:
	var yb =  Basis(Vector3.UP, body_yaw + PI)
	var tb =  Player._tilt_basis(t)
	var pivot =  Vector3(0.0, 0.0, Player.PRONE_CENTER_Z)
	var centre =  yb * (pivot + tb * Vector3(0.0, Player.PRONE_TEST_RADIUS + Player.PRONE_TEST_LIFT, 0.0))
	return Transform3D(yb * tb * Basis(Vector3.RIGHT, PI * 0.5), origin + centre)


func _prone_fits(origin: Vector3, body_yaw: float, t: Vector2) -> bool:
	_lie_query.motion = Vector3.ZERO
	_lie_query.transform = _lie_xf(origin, body_yaw, t)
	return not _blocked(_lie_query)


func _blocked(q: PhysicsShapeQueryParameters3D) -> bool:
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if hit.collider is RigidBody3D and not RagdollController.heavy(hit.collider):
			continue
		return true
	return false


func _prone_ground(origin: Vector3, body_yaw: float) -> Dictionary:
	var yb =  Basis(Vector3.UP, body_yaw + PI)
	var c =  Player.PRONE_CENTER_Z
	var reach =  Player.PRONE_PROBE_REACH
	var side =  Player.PRONE_PROBE_SIDE
	var points =  [Vector3(0.0, 0.0, c), Vector3(0.0, 0.0, c + reach), Vector3(0.0, 0.0, c - reach), 
		Vector3(side, 0.0, Player.PRONE_PROBE_SIDE_Z), Vector3( - side, 0.0, Player.PRONE_PROBE_SIDE_Z)]
	var h: Array[float] = []
	for p in points:
		var at: Vector3 = origin + yb * (p as Vector3)
		var hit: Variant = _ground_at(at + Vector3.UP * Player.PRONE_PROBE_UP, at + Vector3.DOWN * Player.PRONE_PROBE_DOWN)
		h.append(NAN if hit == null else (hit as Vector3).y - origin.y)
	if is_nan(h[0]):
		return {"hit": false, "tilt": Vector2.ZERO, "y": origin.y}
	for i in range(1, h.size()):
		if is_nan(h[i]):
			h[i] = h[0]
	var pitch_a =  atan2(h[1] - h[2], reach * 2.0)
	var roll_a =  atan2(h[3] - h[4], side * 2.0)
	return {"hit": true, "tilt": Vector2(pitch_a, roll_a), "y": origin.y + h[0]}


func _ground_at(from: Vector3, to: Vector3) -> Variant:
	var q =  PhysicsRayQueryParameters3D.create(from, to, 1)
	var exclude =  ragdoll.rids().duplicate()
	for i in 4:
		q.exclude = exclude
		var hit =  get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return null
		if hit.collider is RigidBody3D:
			exclude.append(hit.rid)
			continue
		return hit.position
	return null


func _follow_tilt(dt: float) -> void :
	tilt = tilt.lerp(_tilt_want, 1.0 - exp( - dt / Player.PRONE_TILT_TAU))
	_pose_tilt()


func _pose_tilt() -> void :
	var xf =  avatar_base()
	if not tilt.is_zero_approx():
		var tb =  Player._tilt_basis(tilt)
		var pivot =  Vector3(0.0, 0.0, Player.PRONE_CENTER_Z)
		xf = xf * Transform3D(tb, pivot - tb * pivot)
	avatar.transform = xf


func _remote_air() -> void :
	var y =  global_position.y
	if not _seen_air:
		if _seen_vy < REMOTE_AIR_VY and not lying_posture(remote_posture):
			_seen_air = true
			_seen_top = _seen_y
		else:
			_seen_y = y
		return
	_seen_top = maxf(_seen_top, y)
	if _seen_vy < REMOTE_LAND_VY:
		return
	_seen_air = false
	_seen_y = y
	var drop =  _seen_top - y
	if drop >= Player.HARD_LAND_DROP:
		_walk.start_hard_land()
	elif drop >= Player.LOW_LAND_DROP:
		_walk.start_land()


func _remote_pose(dt: float) -> void :
	if remote_posture != _remote_was:
		if remote_posture == Posture.PRONE_DOWN:
			_walk.start_prone(DOWN_CLIP, 0.0)
		elif remote_posture == Posture.PRONE and _remote_was != Posture.PRONE_DOWN:
			_walk.enter_lying(RagdollController.PRONE_CLIP)
		_remote_was = remote_posture
	var want =  remote_tilt if lying_posture(remote_posture) else Vector2.ZERO
	tilt = tilt.lerp(want, 1.0 - exp( - dt / Player.PRONE_TILT_TAU))
	_pose_tilt()


static func tilt_byte(a: float) -> int:
	return clampi(roundi((a / TILT_RANGE * 0.5 + 0.5) * 255.0), 0, 255)


static func byte_tilt(b: int) -> float:
	return (float(b) / 255.0 - 0.5) * 2.0 * TILT_RANGE


func _pick_look() -> Dictionary:
	if profile != null:
		return profile.look()
	return Appearance.random()
