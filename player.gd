






class_name Player
extends CharacterBody3D


const STAND_HALF =  0.55
const CROUCH_HALF =  0.28
const RADIUS =  0.3
const CROUCH_OFFSET =  STAND_HALF - CROUCH_HALF



const FOOT_DROP =  STAND_HALF + RADIUS
const SLIDE_FACE_SPEED =  1.0
const SLIDE_FACE_TAU =  0.18
const SLIDE_UNTWIST_TAU =  0.12
const EXIT_TURN_TAU =  0.13
const DOLL_NEAR =  0.35

const FLOOR_MAX_ANGLE =  deg_to_rad(50.0)






enum Prone{NONE, DOWN, LYING, UP}

enum Shape{STAND, CROUCH, PRONE}




const PRONE_RADIUS =  0.25
const PRONE_LENGTH =  1.8
const PRONE_CENTER_Z =  -0.1


const PRONE_SHAPE_HIPS =  0.45
const PRONE_MAX_SLOPE =  FLOOR_MAX_ANGLE



const PRONE_PROBE_REACH =  0.8
const PRONE_PROBE_SIDE =  0.3
const PRONE_PROBE_SIDE_Z =  0.4
const PRONE_PROBE_UP =  0.7
const PRONE_PROBE_DOWN =  0.9

const PRONE_TILT_TAU =  0.12





const SPEED_PRONE =  1.1
const SPEED_PRONE_BACK =  0.85
const SPEED_PRONE_SIDE =  0.85

const PRONE_EDGE_LOOK =  0.05




const PRONE_TEST_RADIUS =  0.2
const PRONE_TEST_LIFT =  0.15

const HINT_TIME =  1.6


const SPEED_WALK =  4.6
const SPEED_RUN =  7.5
const SPEED_CROUCH =  2.2

const TAU_GROUND =  0.06
const TAU_AIR =  0.32
const JUMP_V =  6.4
const CROUCH_JUMP_MUL =  0.72


const G_UP =  16.0
const G_UP_CUT =  38.0
const G_FALL =  26.0
const COYOTE =  0.12
const JUMP_BUF =  0.15

const GROUND_STICK =  -0.4
const FLY_SPEED =  10.0
const FLY_RUN =  20.0
const FLY_BOOST =  80.0
const FLY_DOUBLE_TAP =  0.3
const FLY_IN =  0.055
const FLY_GLIDE =  0.18





const ROLL_SPEED =  2.8
const POSE_CLEAR_SPEED =  3.0
const ROLL_LIFT =  1.0
const ROLL_COOLDOWN =  0.8
const SAFE_FALL =  7.5
const HARD_LAND_DROP =  2.5
const LOW_LAND_DROP =  1.0
const LAND_SLOW_FROM =  0.3

const LEG_BROKEN_SPEED =  0.5
const PAINKILLER_SPRINT =  0.5
const LEG_BROKEN_JUMP =  0.75
const LEG_WOUND_WEAK =  0.5
const LEG_WOUND_MAX =  0.6
const LEG_WEAK_SLOW =  0.5
const LIMP_ABOVE =  0.25
const ARM_BROKEN_HANDLING =  0.6
const ONE_HAND_HANDLING =  0.75
const CRAWL_ONE_ARM =  0.55
const LIMB_SHAKE =  0.7
const STRUGGLE_SHAKE =  0.18
const HELD_YAW_TAU =  0.12
const HELD_PITCH_TAU =  0.2
const LIMB_JOLT =  0.8
const LIMB_JOLT_SLOW =  0.35
const BUILTIN_ONE_HAND =  ["Glock17", "ColtPython", "DesertEagle", "Beretta92FS", "M1911", "Knife", "Dagger", "Machete", "Hatchet", "Kukri", "PipeWrench", "Grenade", "Fists", "ToolGun"]
static var ONE_HAND: Array = BUILTIN_ONE_HAND.duplicate(true)
const LEG_PARTS =  ["thigh", "shin", "foot"]
const ARM_PARTS =  ["uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]




const FP_EYE_REST_Y =  1.832
const AVATAR_BASE_DROP =  0.85

const ANIM_SMOOTH =  18.0
const PITCH_LIMIT =  deg_to_rad(89.0)

@export var mouse_sensitivity: float = 0.0022



const LOOK_SMOOTH_TAU =  0.045


@export var real_fp: bool = true




var input_enabled: bool = true
enum Role{LOCAL, REMOTE, PUPPET}
var role =  Role.LOCAL
var cmd_source: Callable
var loadout_override: Array = []
var kit_draw =  ""
var look: Dictionary = {}
var peer =  1
var arm_serial =  0
var level_bits =  0
var flying =  false
var _fly_pending =  false
var _net_rising =  false
var cmd_sink: Callable
var _cmd =  NetCmd.new()
var _pending_slot =  -1
var net_smooth =  Vector3.ZERO
var _tick_prev =  Vector3.ZERO
var _tick_curr =  Vector3.ZERO
var _ticks_seen =  0
var doll_contact_frame =  -1000
var _net_down =  false
var _net_awake =  false
var _net_can_stand =  false
var _getup_pending =  false
var _knock_pending =  0
var _seen_act =  -1
var _seen_inspect =  false
var _starved_ticks =  0
var puppet: NetPuppetState

var yaw: float = 0.0
var pitch: float = 0.0
var crouching: bool = false

var prone: int = Prone.NONE
var sliding =  false
var _carry_air =  false
var mod_speed =  1.0
var mod_jump =  1.0
var mod_block =  0
var mod_fall =  0.0
var mod_hard_land =  0.0
var mod_god =  false
var mod_ads =  -1
var mod_trigger =  -1
var mod_pose =  -1
var mod_lean =  0.0
var mod_lean_on =  false
var mod_feel =  {}
var mod_motion =  {}
var _jump_wait =  0.0
var _land_left =  0.0
var _launched =  false
var _slide_rearm =  0.0
var _slide_hand_k =  0.0
var _slide_body =  0.0
var _slide_twist =  0.0
var _exit_turn =  false
var _exit_turn_v =  0.0

var hint: String = ""
var hint_icon: int = 0
var hint_n: int = 0
var hint_t: float = 0.0


const RAGDOLL_CAM_BACK =  2.4
const RAGDOLL_CAM_LIFT =  0.6





var injured: bool = false
var swimming: bool = false



const RAGDOLL_PROFILE =  "res://resources/ragdoll/default_ragdoll.tres"

const KNOCK_OUT_TIME =  4.0
const HEAD_STOP =  0.04
const DOLL_KNOCK_DV =  1.8
const BUMP_NUDGE =  0.6
const CAR_KNOCK_WAIT =  0.5
const RENDER_LAG_MAX =  1.0



const RECOVER_TIME =  0.5
const DOWN_CAM_TIME =  0.4
const HEAD_HIDE_NEAR =  0.3

const RECOVER_HIDE_HEAD =  0.85
var ragdoll: Ragdoll
var ragdoll_ctrl: RagdollController
var bleeding: DollBleeding
var impacts: DollImpacts
var vitals: PlayerVitals
var hearing: PlayerHearing
signal died
const HITBOX_LAYER =  2
const SHAPE_SETTLE_TICKS =  2
const VEHICLE_KNOCK_DV =  6.0
var _parts_loose =  false
var _air_top =  - INF
var _dead_seen =  false
var stamina =  PlayerStamina.new()
var melee_guard =  MeleeGuard.new()
var lean =  PlayerLean.new()
var crouch_bend =  CrouchBend.new()
var dance =  PlayerDance.new()
var _dance_switch_ms =  -100000
var fly_ctrl =  PlayerFly.new(self)
var swim_ctrl =  PlayerSwim.new(self)
var slide_ctrl =  PlayerSlide.new(self)
var prone_ctrl =  PlayerProne.new(self)
var kit_ctrl =  PlayerKit.new(self)
var ammo_ctrl =  PlayerAmmo.new(self)
var climb_ctrl =  PlayerClimb.new(self)
var leg_fractures =  0
var leg_weak =  0.0
var arm_fractured =  false
var _swing_item: FPItem
var _swing_seen =  -1

var avatar: PlayerAvatar
var camera: Camera3D

var audio: PlayerAudio


var weapon: FPItem



var weapons: Array[FPItem] = []
var weapon_keys: Array[int] = []
var dropped_kit: Array = []
var toss =  ItemToss.new()
var hand_hold: HeldWeapon
var _queued_slot =  -1
const LOD_FULL =  0
const LOD_HIDDEN =  1
const LOD_SKIP =  2
const LOD_FAR =  30.0
const LOD_RADIUS =  1.4
const LOD_CENTER_Y =  0.0
const LOD_MAX_DT =  1.0 / 30.0
var _lod_dt =  0.0
var _lod_shown =  true
var _carry_rel: Array = []

var shake =  ViewShake.new()
var bodycam: Bodycam

var grab: PlayerGrab
var drag: ToolDrag
var sandbox: ToolSandbox
var reach =  HandReach.new()
var pickup =  Pickup.new(self)
var haul =  PlayerHaul.new(self)
var carry_ctrl =  PlayerCarry.new(self)
var door_hand =  DoorHand.new()
var car_door =  CarDoorHand.new()
var seat: PlayerSeat
var zhold =  0
var zhold_by: Node3D = null
var zhold_k =  0.0
var zombie =  false
var infection =  0.0
var turning_net =  false
var _human_profile: RagdollProfile = null
var _tail_t =  0.0
var _tail_len =  1.0
var _tail_eye =  Vector3.ZERO
var _tail_eye_n =  0
const TAIL_EYE_FRAMES =  3
const TAIL_EYE_JUMP =  0.25
var _bail_v =  Vector3.ZERO
var _shape_on_in =  0



var _switch_to: int = -1

var _previous: FPItem

var _redraw =  false
var _grab_redraw =  false
var _jolt_t =  0.0

var _recover_k =  1.0


var _down_basis =  Basis.IDENTITY
var _recover_yaw =  0.0
var _recover_turn =  false
var _cam_from =  Transform3D.IDENTITY
var _cam_last =  Transform3D.IDENTITY
var _down_off =  Vector3.ZERO
var _up_off =  Vector3.ZERO
var _up_fresh =  false
var _down_k =  1.0
var _tick_snap =  false

var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _anim_sm: PlayerAnim
var _vy: float = 0.0
var _jump_buf: float = 0.0
var _coyote: float = 0.0
var _jumping: bool = false
var _jump_was_held: bool = false
var _anim_speed: float = 0.0
var _anim_forward: float = 0.0

var _anim_side: float = 0.0
var _anim_running: bool = false
var _mouse_captured: bool = false
var _use_swallowed =  false

var _look_bank =  Vector2.ZERO



var _body_yaw: float = 0.0


var _tilt =  Vector2.ZERO
var _tilt_want =  Vector2.ZERO


var _ground_tilt =  Vector2.ZERO

var _prone_shape =  false
var _land_travel =  Vector3.ZERO
var _prone_key_was =  false
var _crouch_was =  false

var _hips_stand: float = 0.924
var _hips_prone: float = 0.145
var _hips_crouch: float = 0.6
var _hips_idx: int = -1


func _ready() -> void :
	_build_capsule()
	if role == Role.LOCAL:
		add_to_group(Explosion.LISTENERS)

	avatar = PlayerAvatar.new()
	avatar.name = "Avatar"
	if look.is_empty() and role == Role.LOCAL:
		look = Appearance.current()
	avatar.appearance = Appearance.normalize(look)
	add_child(avatar)
	if avatar.pose_fade != null:
		avatar.pose_fade.record = not Net.dedicated
	FaceMosaic.attach(avatar)
	avatar.position = Vector3(0.0, - AVATAR_BASE_DROP, 0.0)



	if role == Role.LOCAL:
		WeaponScope.hide_from_optics(avatar)

	camera = Camera3D.new()
	camera.name = "EyeCamera"
	camera.fov = GameSettings.view_fov()







	camera.near = 0.005
	add_child(camera)
	camera.current = role == Role.LOCAL
	if role == Role.LOCAL:
		bodycam = Bodycam.new()
		bodycam.name = "Bodycam"
		bodycam.player = self
		add_child(bodycam)

	_anim_sm = PlayerAnim.new(avatar.anim, avatar.skeleton, avatar.leg_walk, avatar.fly_pose, avatar.slide_pose, 
		avatar.dir_blend, avatar.turn_feet)
	_anim_sm.swim = avatar.swim_pose
	avatar.add_fly_clip()
	if avatar.skeleton != null:
		_hips_idx = avatar.skeleton.find_bone(PlayerAvatar.HIPS_BONE)
		_hips_stand = avatar.skeleton.get_bone_rest(_hips_idx).origin.y
	if avatar.anim != null:
		if avatar.anim.has_animation("prone_static"):
			_hips_prone = _anim_sm.hips_y_at("prone_static", 0.0)
		if avatar.anim.has_animation("crouch_still"):
			_hips_crouch = _anim_sm.hips_y_at("crouch_still", 0.0)
	refresh_fp_hidden()
	if int(look.get("zombie", 0)) > 0:
		set_zombie.call_deferred(int(look.zombie), int(look.get("zseed", 0)))

	ragdoll = Ragdoll.new(avatar)
	ragdoll.follow_modifiers = true
	add_child(ragdoll)
	_set_part_layer(HITBOX_LAYER)
	DollImpactAudio.attach(ragdoll)
	for part in ragdoll.bodies:
		add_collision_exception_with(ragdoll.bodies[part])
	ragdoll_ctrl = RagdollController.new(avatar, ragdoll, load(RAGDOLL_PROFILE) as RagdollProfile)




	ragdoll_ctrl.profile = ragdoll_ctrl.profile.duplicate()
	ragdoll_ctrl.profile.hit_react = false
	ragdoll_ctrl.profile.stagger = false


	ragdoll_ctrl.getup_on_request = true
	add_child(ragdoll_ctrl)
	ragdoll_ctrl.went_down.connect(_on_went_down)
	ragdoll_ctrl.recovered.connect(_on_recovered)
	ragdoll_ctrl.sat_up.connect(_on_sat_up)
	ragdoll_ctrl.took_off.connect(_on_took_off)
	ragdoll_ctrl.swam.connect(_on_swam)
	ragdoll_ctrl.swim_recover = true
	ragdoll_ctrl.laid_prone.connect(_on_laid_prone)
	ragdoll_ctrl.can_lie = _can_lie_at
	bleeding = DollBleeding.new(ragdoll, ragdoll_ctrl)
	ragdoll.bleeding = bleeding
	add_child(bleeding)
	ragdoll.limbs = DollLimbs.new(ragdoll)
	add_child(ragdoll.limbs)
	ragdoll.limbs.changed.connect(_on_limbs_changed)
	ragdoll.limbs.maimed.connect(_on_limb_cut)
	impacts = DollImpacts.attach(ragdoll)
	impacts.head_stop = HEAD_STOP
	impacts.watch_capsule(self, RADIUS, STAND_HALF * 2.0 + RADIUS * 2.0)
	impacts.sensor.body_entered.connect(_on_struck)
	vitals = PlayerVitals.new()
	vitals.name = "Vitals"
	add_child(vitals)
	vitals.setup(self, impacts)
	if avatar.face != null:
		avatar.face.vitals = vitals
		avatar.face.stamina = stamina
	if role == Role.LOCAL:
		hearing = PlayerHearing.new()
		hearing.name = "Hearing"
		hearing.vitals = vitals
		add_child(hearing)
		var wind =  WindAudio.new()
		wind.name = "Wind"
		wind.player = self
		add_child(wind)

	audio = PlayerAudio.new()
	audio.name = "Audio"
	audio.player = self
	add_child(audio)

	grab = PlayerGrab.new(self)
	add_child(grab)
	drag = ToolDrag.new(self)
	add_child(drag)
	sandbox = ToolSandbox.new(self)
	add_child(sandbox)
	hand_hold = HeldWeapon.new(self)
	add_child(hand_hold)

	kit_ctrl.arm(loadout_override if not loadout_override.is_empty() else Loadout.weapon_slots())
	if role == Role.LOCAL:
		kit_ctrl.warm_carries()

	floor_snap_length = 0.4
	floor_max_angle = FLOOR_MAX_ANGLE
	floor_stop_on_slope = true
	up_direction = Vector3.UP
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	if Net.active():
		platform_floor_layers = 0

	if role == Role.LOCAL:
		set_mouse_captured(true)


static func _item_for(def: WeaponDef) -> FPItem:
	if def.is_throwable():
		return FPGrenade.new()
	if def.is_tool():
		return FPToolGun.new()
	if def.is_med():
		return FPMed.new()
	if def.is_fists():
		return FPFists.new()
	if def.is_club():
		return FPClub.new()
	if def.is_knife():
		return FPKnife.new()
	if def.is_melee():
		return FPMelee.new()
	return FPWeapon.new()


func _arm(slots: Array) -> void :
	kit_ctrl.arm(slots)


func current_slots() -> Array:
	return kit_ctrl.current_slots()


func rearm(slots: Array, force =  false, keep_ammo =  false) -> void :
	kit_ctrl.rearm(slots, force, keep_ammo)


func kit_index(id: String) -> int:
	return kit_ctrl.kit_index(id)


func kit_dropped(id: String) -> bool:
	return kit_ctrl.kit_dropped(id)


func draw_kit(id: String, held: FPItem) -> void :
	kit_ctrl.draw_kit(id, held)


func find_item(item_id: String) -> FPMed:
	return kit_ctrl.find_item(item_id)


func is_turning() -> bool:
	return turning_net if net_body() else ZombieInfection.turning(self)


func rise_zombie(zseed: int) -> void :
	if not is_dead():
		return
	_drop_for_zombie()
	bleeding.reset()
	ragdoll_ctrl.raise_dead(ZombieInfection.WAKE)
	set_zombie(ZombieInfection.STAGE, zseed)
	stamina.cap = 1.0
	stamina.regen = 1.0
	stamina.reset()
	_switch_to = -1
	_redraw = weapon is FPFists
	NetPlayers.zombie_changed(self)


func _drop_for_zombie() -> void :
	var at =  ragdoll.part_position("chestL")
	for w in weapons.duplicate():
		if not Inventory.droppable(w):
			continue
		var gun =  w as FPWeapon
		if not FpsRules.on:
			var xf =  Transform3D(Basis(Vector3.UP, randf() * TAU), 
				at + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3)))
			var node =  DroppedWeapon.create(w.def.id, gun.ammo if gun != null else 0, w.build, self, xf, 
				Vector3(0.0, 0.5, 0.0), Vector3.ZERO)
			if node != null:
				NetItems.weapon_dropped(node)
		take_out(w)
	NetItems.items_changed(self)


func set_zombie(stage: int, zseed: int) -> void :
	var on =  stage > 0
	var a: Dictionary = avatar.appearance.duplicate(true)
	a["zombie"] = stage if on else 0
	a["zseed"] = zseed if on else 0
	avatar.appearance = Appearance.normalize(a)
	avatar.apply_look()
	if on and not zombie:
		_dead_seen = false
	zombie = on
	_anim_sm.remap = ZombieMotion.clips(avatar.appearance) if on else {}
	bleeding.tough = on
	if on:
		if _human_profile == null:
			_human_profile = ragdoll_ctrl.profile
		ragdoll_ctrl.profile = ZombieBrain.profile_from(_human_profile)
	elif _human_profile != null:
		ragdoll_ctrl.profile = _human_profile
		_human_profile = null
	var fists =  -1
	for i in weapons.size():
		var f =  weapons[i] as FPFists
		if f != null:
			f.zombie = on and f.def.has_clip(FPFists.Z_GUARD)
			f.bite_down = false
			fists = i
	if on and fists >= 0 and weapons[fists] != weapon:
		select_weapon(fists)
	if on and sliding:
		slide_ctrl.end()
	if on and crouching:
		_update_crouch(false)


func zombie_speed(run: bool) -> float:
	var st =  clampi(int(avatar.appearance.get("zombie", 1)), 1, ZombieBrain.RUN.size() - 1)
	var v: float = ZombieBrain.RUN[st] if run else ZombieBrain.LOPE[st]
	return v


func give_item(kind: String) -> bool:
	return kit_ctrl.give_item(kind)


func item_full(kind: String) -> bool:
	return kit_ctrl.item_full(kind)


func ammo_owner() -> Player:
	return self


func give_weapon(id: String, ammo: int, mods: String) -> bool:
	return kit_ctrl.give_weapon(id, ammo, mods)


func take_out(w: FPItem) -> void :
	var i =  weapons.find(w)
	if i < 0:
		return
	if hand_hold != null and hand_hold.holds(w):
		hand_hold.end(false)
	if not Inventory.picked(w) and w.def != null:
		var pair: Array = [weapon_keys[i], w.def.id]
		if w.build != "":
			pair.append(w.build)
		dropped_kit.append(pair)
	var sw: FPItem = weapons[_switch_to] if _switch_to >= 0 and _switch_to < weapons.size() else null
	if sw == w:
		sw = null
	if _previous == w:
		_previous = null
	weapons.remove_at(i)
	weapon_keys.remove_at(i)
	_switch_to = weapons.find(sw) if sw != null else -1
	if w == weapon:
		weapon = null
		for j in weapons.size():
			if weapons[j] is FPFists:
				weapon = weapons[j]
		if weapon == null and not weapons.is_empty():
			weapon = weapons[0]
			weapon.stow_now()
		elif weapon != null:
			weapon.stow_now()
			weapon.equipped = not is_down()
	if w is FPMelee:
		(w as FPMelee)._release_body()
	w.visible = false
	w.queue_free()


func set_items(list: Array) -> void :
	kit_ctrl.set_items(list)


func clear_items() -> void :
	kit_ctrl.clear_items()


func used_item(_w: FPItem) -> void :
	kit_ctrl.used_item(_w)


func _build_capsule() -> void :
	_capsule = CapsuleShape3D.new()
	_capsule.radius = RADIUS
	_capsule.height = STAND_HALF * 2.0 + RADIUS * 2.0
	_shape = CollisionShape3D.new()
	_shape.name = "Capsule"
	_shape.shape = _capsule
	add_child(_shape)






func set_mouse_captured(on: bool) -> void :
	if role != Role.LOCAL:
		return
	_mouse_captured = on



	if not TouchInput.active and not BackgroundRun.active():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	if not on and weapon != null:
		weapon.trigger = false
		weapon.ads = false





func has_focus() -> bool:
	return _mouse_captured and input_enabled


func use_key() -> bool:
	var down =  (Keys.held("use") or TouchInput.grab) and not (role == Role.LOCAL and ModSurface.swallows_use(self))
	if not down:
		_use_swallowed = false
	return down and not _use_swallowed


func swallow_use() -> void :
	_use_swallowed = Keys.held("use") or TouchInput.grab





func set_trigger(on: bool) -> void :
	if is_down():
		if on:
			_want_getup()
		return
	press_weapon(0, on)


func set_ads(on: bool) -> void :
	if not is_down():
		press_weapon(1, on)


func press_weapon(button: int, on: bool) -> void :
	if ChokeHold.busy(self):
		if button == 0 and ChokeHold.choking(self):
			ChokeHold.squeeze(self, on)
		return
	if weapon == null or (on and toss.holding()):
		return
	if on and Match.locked_for(peer):
		on = false
	if (button == 0 and mod_trigger >= 0) or (button != 0 and mod_ads >= 0 and not ModArms.has_alt(weapon)):
		return
	if on and not RoomRules.can(self, weapon.perm_for(button)):
		_show_hint("无权限")
		on = false
	if button == 0:
		weapon.trigger = on
	elif ModArms.has_alt(weapon) and weapon is FPWeapon:
		weapon.ads = false
		ModArms.alt(weapon as FPWeapon, on)
	else:
		weapon.ads = on


func _unhandled_input(event: InputEvent) -> void :
	if not input_enabled or role != Role.LOCAL:
		return
	if Match.locked() and not (event is InputEventMouseMotion):
		return



	if TouchInput.active and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event is InputEventMouseMotion and _mouse_captured:
		var mm =  event as InputEventMouseMotion
		var sens =  mouse_sensitivity * GameSettings.sensitivity * (weapon.look_sensitivity() if weapon != null else 1.0)
		yaw -= mm.relative.x * sens
		pitch = clampf(pitch - mm.relative.y * sens, - PITCH_LIMIT, PITCH_LIMIT)
	elif event is InputEventMouseButton and not _mouse_captured and not ModUI.modal_open():

		var click =  event as InputEventMouseButton
		if click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			set_mouse_captured(true)
			get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton or event is InputEventKey) and is_down():
		if Keys.pressed(event, "fire") and zhold == ZombieHold.Kind.NONE:
			_want_getup()
			get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton or event is InputEventKey) and zhold != ZombieHold.Kind.NONE:
		if Keys.matches(event, "fire") or Keys.matches(event, "aim"):
			get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton or event is InputEventKey) and ChokeHold.busy(self):
		var ck =  event as InputEventKey
		if ck != null and ck.echo:
			return
		if Keys.matches(event, "fire"):
			ChokeHold.squeeze(self, event.is_pressed())
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "aim"):
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "shove"):
			if event.is_pressed():
				try_shove()
			get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton or event is InputEventKey) and weapon != null:
		var k =  event as InputEventKey
		if k != null and k.echo:
			return
		var mb =  event as InputEventMouseButton
		var tool =  weapon as FPToolGun
		if mb != null and mb.pressed and Keys.is_wheel( - int(mb.button_index)) and tool != null\
		and tool.mode == FPToolGun.DRAG and tool.trigger:
			tool.scroll(-1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1)
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "fire"):
			press_weapon(0, event.is_pressed())
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "aim"):
			press_weapon(1, event.is_pressed())
			get_viewport().set_input_as_handled()
		elif not event.is_pressed():
			return
		elif event is PadEvent and tool != null and tool.mode == FPToolGun.DRAG and tool.trigger\
		and (Keys.matches(event, "next") or Keys.matches(event, "prev")):
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "next"):
			if not zoom_weapon(-1):
				cycle_weapon(1)
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "prev"):
			if not zoom_weapon(1):
				cycle_weapon(-1)
			get_viewport().set_input_as_handled()
		elif not _mouse_captured:
			return
		elif Keys.matches(event, "reload"):
			reload_weapon()
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "inspect"):
			inspect_weapon()
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "gadget"):
			toggle_gadget()
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "magnifier"):
			flip_magnifier()
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "drop"):
			if not throw_carried():
				drop_weapon()
			get_viewport().set_input_as_handled()
		elif Keys.matches(event, "shove"):
			try_shove()
			get_viewport().set_input_as_handled()
		else:
			var slot =  Keys.action_of(event, "slot")
			if slot >= 0 and weapon_keys.has(slot + 1):
				select_weapon(weapon_keys.find(slot + 1))
				get_viewport().set_input_as_handled()















func _apply_touch_look(dt: float) -> void :
	if not input_enabled:
		_look_bank = Vector2.ZERO
		return
	_look_bank += TouchInput.take_look()
	if _look_bank.is_zero_approx():
		_look_bank = Vector2.ZERO
		return
	if not has_focus():
		_look_bank = Vector2.ZERO
		return
	var step =  _look_bank * (1.0 - exp( - dt / LOOK_SMOOTH_TAU))
	_look_bank -= step
	var sens =  TouchControls.LOOK_RAD_PER_PX * GameSettings.touch_sensitivity\
	* (weapon.look_sensitivity() if weapon != null else 1.0)
	yaw -= step.x * sens
	pitch = clampf(pitch - step.y * sens, - PITCH_LIMIT, PITCH_LIMIT)


func _apply_pad_look(dt: float) -> void :
	if not Gamepad.active or not has_focus():
		return
	var d =  Gamepad.player_turn(self, dt)
	if d.is_zero_approx():
		return
	yaw -= d.x
	pitch = clampf(pitch - d.y, - PITCH_LIMIT, PITCH_LIMIT)




func _next_cmd() -> bool:
	match role:
		Role.LOCAL:
			_cmd = NetCmd.capture(self)
			if cmd_sink.is_valid():
				cmd_sink.call(_cmd)
		Role.REMOTE:
			var c: NetCmd = cmd_source.call() if cmd_source.is_valid() else null
			if c == null:
				return false
			if Match.locked_for(peer):
				c.move = Vector2.ZERO
				c.buttons &= NetCmd.FOCUS
				c.act = 0
			_cmd = c
			yaw += angle_difference(yaw, c.yaw)
			c.yaw = yaw
			pitch = c.pitch
			if c.slot >= 0:
				select_weapon(c.slot)
			if weapon != null and not is_down():
				weapon.ads = c.has(NetCmd.ADS)
				if c.has(NetCmd.RELOAD):
					weapon.reload()
				var inspecting =  c.has(NetCmd.INSPECT)
				if inspecting and not _seen_inspect:
					weapon.inspect()
				elif not inspecting and _seen_inspect:
					weapon.cancel_inspect()
				_seen_inspect = inspecting
				if weapon is FPToolGun:
					(weapon as FPToolGun).read_act(c.act)
				if weapon is FPMelee and c.act != _seen_act:
					if _seen_act >= 0 and c.act != 0:
						var m =  weapon as FPMelee
						m.play_code(c.act)
						if role == Role.REMOTE and (m.clip == FPMelee.HEAVY or m.clip in m._attacks()):
							m._swung()
					_seen_act = c.act
	return true


func _physics_process(dt: float) -> void :
	if _shape_on_in > 0:
		_shape_on_in -= 1
		if _shape_on_in == 0 and seat == null and not is_down():
			_shape.disabled = false
	_jolt_t = maxf(0.0, _jolt_t - dt)
	_physics_step(dt)
	if role == Role.LOCAL:
		_tick_prev = _tick_curr
		_tick_curr = global_position
		_ticks_seen = mini(_ticks_seen + 1, 2)
		if _tick_snap:
			_tick_snap = false
			_tick_prev = _tick_curr


func _render_lag() -> Vector3:
	if _ticks_seen < 2:
		return Vector3.ZERO
	var step =  _tick_curr - _tick_prev
	if step.length_squared() > RENDER_LAG_MAX * RENDER_LAG_MAX:
		return Vector3.ZERO
	return - step * (1.0 - Engine.get_physics_interpolation_fraction())


func _physics_step(dt: float) -> void :
	if role == Role.PUPPET:
		if puppet != null:
			puppet.physics(self, dt)
		return
	_tick_health()
	bleeding.guard = weapon is FPFists and (weapon as FPFists).blocking()
	if not _next_cmd():
		_starved_ticks += 1
		if _starved_ticks == 60 and seat != null and seat.alive() and seat.driver():
			seat.car.set_controls(0.0, 0.0, 0.0, false)
		return
	_starved_ticks = 0
	if (zhold != ZombieHold.Kind.NONE or Match.locked_for(peer) or ChokeHold.busy(self)) and weapon != null:
		weapon.trigger = false
		weapon.ads = false
	_grab_weapon()
	if role == Role.LOCAL and Net.active():
		var keep =  yaw
		yaw = _cmd.yaw
		_simulate(dt)
		yaw = keep + (yaw - _cmd.yaw)
		return
	_simulate(dt)


func _simulate(dt: float) -> void :
	if collision_mask & 1:
		var m =  MapOutskirts.mask(global_position, collision_mask)
		if m != collision_mask:
			collision_mask = m
	var dance_want =  dance.read(_cmd.dance)
	swim_ctrl.update(dt)
	swim_ctrl.breathe(dt)
	if dance.active() and (seat != null or is_down() or prone != Prone.NONE or flying or sliding or swimming):
		_end_dance(false, seat == null and not is_down())
	if seat != null:
		if is_down():
			_physics_seated_down(dt)
		else:
			seat.physics(dt)
		return
	if _cmd.has(NetCmd.FLY):
		if is_down():
			fly_ctrl.from_ragdoll()
		else:
			fly_ctrl.toggle()
	if flying and (level_bits & Cheats.FLY == 0 or is_down()):
		fly_ctrl.set_flying(false)
	if role == Role.REMOTE and not is_down() and RoomRules.allowed(peer, "ragdoll"):
		if _cmd.has(NetCmd.KNOCK_DOWN):
			ragdoll_ctrl.knock_down()
		elif _cmd.has(NetCmd.KNOCK_OUT):
			ragdoll_ctrl.knock_out(KNOCK_OUT_TIME)
	if climb_ctrl.active() and (seat != null or is_down() or flying or zhold != ZombieHold.Kind.NONE
			or ZombieGrapple.locks(self) or ChokeHold.locks(self) or Match.locked_for(peer)):
		climb_ctrl.cancel()
	if is_down():


		velocity = Vector3.ZERO
		_vy = 0.0
		_tick_stamina(dt, 0.0, false, true)

		var roll_held: bool = _cmd.focused(NetCmd.JUMP)
		var ahead =  Basis(Vector3.UP, yaw) * Vector3.FORWARD
		var act =  not net_body()
		if act and ragdoll_ctrl.taking_off():
			if level_bits & Cheats.FLY == 0:
				ragdoll_ctrl.cancel_takeoff()
			else:
				ragdoll_ctrl.takeoff_facing = yaw + PI
		var pinned =  zhold == ZombieHold.Kind.DOWN
		if roll_held and not _jump_was_held:
			if pinned:
				_struggle()
			elif act:
				ragdoll_ctrl.roll(ahead * ROLL_SPEED + Vector3.UP * ROLL_LIFT, ROLL_COOLDOWN)
		_jump_was_held = roll_held
		if prone_ctrl.key_pressed(_cmd.has(NetCmd.FOCUS)) and act and not pinned:
			ragdoll_ctrl.request_prone(ahead)
		if act and _cmd.has(NetCmd.GETUP) and not pinned:
			ragdoll_ctrl.request_getup()
		return

	if prone != Prone.NONE:
		if prone == Prone.LYING and swim_ctrl.feet_depth > PlayerSwim.PRONE_MAX * 2.0 and not prone_ctrl.begin_up(false):
			prone_ctrl.interrupt()
		prone_ctrl.physics(dt)
		return

	if flying:
		fly_ctrl.physics(dt)
		_clear_pose(dt)
		return

	if climb_ctrl.active():
		climb_ctrl.physics(dt)
		return

	if swimming:
		swim_ctrl.physics(dt)
		_clear_pose(dt)
		return

	if sliding and slide_ctrl.physics(dt):
		_clear_pose(dt)
		return

	var focus =  _cmd.has(NetCmd.FOCUS)
	var wish =  Vector3(_cmd.move.x, 0.0, _cmd.move.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()

	if dance_want >= 0 and (dance_want != dance.index or dance_want == Dances.MOD) and _can_dance(dance_want) and _dance_switch_ok():
		_begin_dance(dance_want)
	elif dance_want == -1 and dance.active():
		_end_dance(true)
	if dance.active():
		if _dance_broken(wish):
			_end_dance(true)
		else:
			_physics_dance(dt)
			_clear_pose(dt)
			return

	var landing =  _anim_sm.hard_landing()
	var zheld =  zhold == ZombieHold.Kind.STAND
	var locked =  _anim_sm.hard_locked() or zheld or ZombieGrapple.locks(self) or Shove.locks(self) or ChokeHold.locks(self)
	var choke_walk =  ChokeHold.walking(self)
	var walk_wish =  wish
	if locked:
		wish = Vector3.ZERO
	var run: bool = not locked and _cmd.focused(NetCmd.RUN) and can_sprint() and not _aim_held() and not haul.blocks_move() and not carry_ctrl.blocks_move()
	if run and not mod_motion.is_empty() and not _run_dir_ok(wish):
		run = false
	_anim_running = run or zombie
	var jump_held: bool = _cmd.focused(NetCmd.JUMP)
	if (zheld or ChokeHold.struggling(self)) and jump_held and not _jump_was_held:
		_struggle()
	var crouch_held: bool = _cmd.focused(NetCmd.CROUCH) and not zombie
	var crouch_pressed =  crouch_held and not _crouch_was
	_crouch_was = crouch_held

	if (prone_ctrl.key_pressed(focus) and not locked and is_on_floor() and not swimming and not _jumping
			and swim_ctrl.allows_prone() and prone_ctrl.begin()):
		_jump_was_held = jump_held
		return

	if not crouching:
		_slide_rearm = maxf(0.0, _slide_rearm - dt)
	if crouch_pressed and not locked and slide_ctrl.ready_to_slide() and slide_ctrl.begin() and slide_ctrl.physics(dt):
		return

	if not locked:
		var was_crouching =  crouching
		_update_crouch(carry_ctrl.wants_crouch() if carry_ctrl.active() else (crouch_held or haul.wants_crouch()))
		if landing and crouching != was_crouching:
			_anim_sm.end_hard_land()
			landing = false
	if landing and not locked and not wish.is_zero_approx():
		_anim_sm.release_hard()
		landing = false

	var speed =  _base_speed(run) * move_mul()
	if zombie and not crouching:
		speed = zombie_speed(run) * move_mul() * FpsRules.speed_k(self)
	speed *= swim_ctrl.wade_mul()
	speed = minf(minf(speed, haul.speed_cap()), carry_ctrl.speed_cap())
	var wish_world =  Basis(Vector3.UP, yaw) * wish * speed
	if not mod_motion.is_empty():
		wish_world = Basis(Vector3.UP, yaw) * _motion_wish(wish, dt) * speed
	if door_hand.busy():
		wish_world = door_hand.steer(self, wish_world, _base_speed(false) * move_mul())
	elif car_door.busy():
		wish_world = car_door.steer(self, wish_world)
	if pickup.active():
		wish_world = pickup.steer(wish_world)
	if haul.active():
		wish_world = haul.steer(wish_world)
	if carry_ctrl.active():
		wish_world = carry_ctrl.steer(wish_world)
	if choke_walk:
		wish_world = ChokeHold.walk_for(self, Basis(Vector3.UP, yaw) * walk_wish)



	var k =  1.0 - exp( - dt / (TAU_GROUND * haul.tau_k() if is_on_floor() else TAU_AIR))
	if not mod_motion.is_empty():
		k = 1.0 - exp( - dt / _motion_tau(wish_world))
	if _carry_air and not is_on_floor():
		k = 0.0
	velocity.x += (wish_world.x - velocity.x) * k
	velocity.z += (wish_world.z - velocity.z) * k
	if zheld:
		var pv =  ZombieHold.pull_toward(global_position, zhold_by.global_position, ZombieGrapple.of(self) != null) if is_instance_valid(zhold_by) else Vector3.ZERO
		velocity.x = pv.x
		velocity.z = pv.z
	elif (ZombieGrapple.locks(self) or Shove.locks(self) or ChokeHold.locks(self)) and not choke_walk:
		var shove_v =  Shove.move_for(self, dt) + ChokeHold.move_for(self, dt)
		velocity.x = shove_v.x
		velocity.z = shove_v.z
	if landing:
		var clip =  _anim_sm.hard_clip()
		var tr =  _anim_sm.travel_at(clip, _anim_sm.hard_time())
		var move =  Basis(Vector3.UP, _body_yaw + PI) * (tr - _land_travel) / dt
		_land_travel = tr
		velocity.x = move.x
		velocity.z = move.z

	var held =  grab.restrain(Vector3(velocity.x, 0.0, velocity.z))
	velocity.x = held.x
	velocity.z = held.z

	if jump_held and not _jump_was_held and not locked and not stamina.locked and _jump_ready() and not haul.blocks_move() and not carry_ctrl.blocks_move():
		_jump_buf = JUMP_BUF
	_jump_was_held = jump_held
	if locked or stamina.locked:
		_jump_buf = 0.0

	_jump_buf -= dt
	_coyote = COYOTE if is_on_floor() else _coyote - dt

	if not locked and not zheld and _jump_buf > 0.0 and _coyote > 0.0 and climb_ctrl.try_ground():
		climb_ctrl.physics(dt)
		return
	if not locked and not zheld and _coyote <= 0.0 and not is_on_floor() and (jump_held or (_vy < 0.0 and _cmd.move.y < - PlayerClimb.FWD_GRAB)) and climb_ctrl.try_air(jump_held):
		climb_ctrl.physics(dt)
		return

	if _jump_buf > 0.0 and _coyote > 0.0:
		_vy = ((JUMP_V * CROUCH_JUMP_MUL) if crouching else JUMP_V) * (LEG_BROKEN_JUMP if leg_fractures > 0 else 1.0) * ArmorKit.jump_mul(armor_kg()) * mod_jump * swim_ctrl.wade_mul()
		_jump_buf = 0.0
		_coyote = 0.0
		_jumping = true
		stamina.spend(motion("jump_cost", PlayerStamina.JUMP_COST))
		audio.jumped()

	var g =  ((G_UP if (jump_held and _jumping) or _launched else G_UP_CUT) if _vy > 0.0 else G_FALL)
	if not mod_motion.is_empty():
		g *= motion("gravity", 1.0)
	_vy -= g * dt
	velocity.y = _vy

	var before =  global_position
	var was_on_floor =  is_on_floor()
	var fall_speed =  - _vy



	var into =  velocity
	if was_on_floor and (ZombieGrapple.locks(self) or Shove.locks(self) or ChokeHold.locks(self)) and Vector2(velocity.x, velocity.z).length() < 0.001:
		velocity = Vector3.ZERO
		_vy = 0.0
	else:
		move_and_slide()
		_push_rigid_bodies(into)
	var flat =  Vector2(velocity.x, velocity.z).length()
	var sprinting =  run and is_on_floor() and not crouching and flat > SPEED_WALK * 0.6
	_tick_stamina(dt, (1.0 + leg_weak) * ArmorKit.drain_mul(armor_kg()) if sprinting and not zombie else 0.0, 
		flat > 0.3, crouching)
	if is_on_floor() and not was_on_floor:
		audio.landed(fall_speed)
		var drop =  (_air_top - global_position.y) if _air_top > - INF else 0.0
		if role != Role.PUPPET:
			ModWorld.landed(self, fall_speed, drop)
		if not mod_motion.is_empty():
			_motion_landed(drop)
		if not swimming and not _anim_sm.hard_landing():
			if drop >= hard_land_drop():
				_begin_hard_land()
			elif crouch_held and not locked and flat >= SlideMotion.ENTER_SPEED and _slide_rearm <= 0.0 and SlideMotion.ahead(Vector2(velocity.x, velocity.z), yaw) and slide_ctrl.begin():
				pass
			elif drop >= LOW_LAND_DROP:
				_anim_sm.start_land()
	if is_on_floor() or swimming:
		_carry_air = false
		_launched = false

	_vy = velocity.y
	if is_on_floor():
		if _vy < 0.0:
			_vy = GROUND_STICK
		_jumping = false
	if is_on_ceiling() and _vy > 0.0:
		_vy = 0.0
	if is_on_floor() or swimming:
		_air_top = - INF
	else:
		_air_top = maxf(_air_top, global_position.y)
		if _air_top - global_position.y > safe_fall() and not bleeding.dead:
			_fall_loose(_air_top - global_position.y)
			return

	_update_anim_speeds(dt, global_position - before)
	_drive_animation(dt)


func request_fly() -> void :
	fly_ctrl.request_fly()


func _struggle() -> void :
	if role == Role.LOCAL:
		shake.add(STRUGGLE_SHAKE)
	ZombieGrapple.pulse(self)
	ZombieHold.press(self)
	ChokeHold.press(self)


func _grab_weapon() -> void :
	if weapon == null or is_down():
		return
	if zhold == ZombieHold.Kind.STAND or ZombieGrapple.busy(self) or ChokeHold.busy(self):
		if weapon.equipped or _switch_to >= 0:
			_grab_redraw = true
			toss.stop(self)
			if hand_hold != null and hand_hold.holds(weapon):
				hand_hold.end(false)
			if _switch_to < 0 and zhold == ZombieHold.Kind.NONE and not ZombieGrapple.busy(self):
				weapon.equipped = false
				return
			weapon.stow_now()
			if _switch_to >= 0:
				_previous = weapon
				weapon = weapons[_switch_to]
				_switch_to = -1
				weapon.stow_now()
		return
	if _grab_redraw and zhold == ZombieHold.Kind.NONE and not ChokeHold.busy(self):
		_grab_redraw = false
		if weapon.can_draw() and can_hold(weapon):
			weapon.equipped = true


func _held_look(dt: float) -> void :
	if zhold != ZombieHold.Kind.STAND or not is_instance_valid(zhold_by):
		return
	var eye =  camera.global_position
	var head =  ZombieGrapple.look_point(self)
	if head == Vector3.INF:
		head = Bodies.head(zhold_by)
	var to =  head - eye
	if Vector2(to.x, to.z).length() < 0.05:
		return
	var want_yaw =  atan2( - to.x, - to.z)
	var want_pitch =  clampf(atan2(to.y, Vector2(to.x, to.z).length()), - PITCH_LIMIT, PITCH_LIMIT)
	yaw += angle_difference(yaw, want_yaw) * (1.0 - exp( - dt / HELD_YAW_TAU))
	pitch += (want_pitch - pitch) * (1.0 - exp( - dt / HELD_PITCH_TAU))


func boost_k() -> float:
	return fly_ctrl.boost_k()


func taking_off() -> bool:
	return fly_ctrl.taking_off()


func can_take_off() -> bool:
	return fly_ctrl.can_take_off()


func set_level(bits: int) -> void :
	level_bits = bits
	if bleeding != null:
		bleeding.immortal = bits & Cheats.GOD != 0 or mod_god
	if bits & Cheats.STAMINA != 0 and stamina != null:
		stamina.sync(1.0)


func _begin_hard_land() -> void :
	velocity.x = 0.0
	velocity.z = 0.0
	_jump_buf = 0.0
	_land_travel = Vector3.ZERO
	_anim_sm.start_hard_land()




func _update_anim_speeds(dt: float, moved: Vector3) -> void :
	if dt <= 0.0:
		return
	var flat =  Vector2(moved.x, moved.z)
	var actual =  flat.length() / dt
	var forward =  Vector2( - sin(yaw), - cos(yaw))
	var actual_forward =  flat.dot(forward) / dt
	var actual_side =  flat.dot(Vector2(cos(yaw), - sin(yaw))) / dt
	var k =  1.0 - exp( - ANIM_SMOOTH * dt)
	_anim_speed += (actual - _anim_speed) * k
	_anim_forward += (actual_forward - _anim_forward) * k
	_anim_side += (actual_side - _anim_side) * k









func _drive_animation(dt: float) -> void :
	feed_dance_anim()

	_anim_sm.update(dt, _anim_speed, is_on_floor(), _jumping, _vy, 
		crouching, _anim_forward, 
		injured and not zombie, _anim_running, swimming, prone, _anim_side, false, sliding)


func feed_dance_anim() -> void :
	if role == Role.PUPPET and dance.active():
		dance.t = maxf(0.0, (Net.playback - float(dance.start_tick)) / float(Net.TICK_RATE)) * dance.rate()
	_anim_sm.dance_clip = dance.clip() if dance.active() else ""
	_anim_sm.dance_time = dance.shown_time(_anim_sm)
	_anim_sm.dance_rate = dance.rate()


func request_dance(i: int) -> void :
	if role != Role.LOCAL:
		return
	if i >= 0 and dance.active() and dance.index == i:
		i = -1
	dance.request(i)


func dancing() -> bool:
	return dance.active()


func dance_ready() -> bool:
	return not is_down() and seat == null and prone == Prone.NONE and not flying and not sliding\
	and not swimming and zhold == ZombieHold.Kind.NONE and not zombie and not bleeding.dead


func net_dance(i: int, tick: int, face: float) -> void :
	if role != Role.PUPPET:
		return
	if Dances.valid(i) or i == Dances.MOD:
		dance.follow(i, tick, face)
	else:
		dance.end()
		_anim_sm.dance_clip = ""


func _can_dance(i: int) -> bool:
	return (Dances.valid(i) or (i == Dances.MOD and dance.mod_clip != "")) and avatar.anim != null\
	and avatar.anim.has_animation(dance.mod_clip if i == Dances.MOD else Dances.clip(i))\
	and dance_ready() and is_on_floor() and not ZombieGrapple.locks(self) and not ChokeHold.locks(self)\
	and not _anim_sm.hard_landing() and ( not crouching or _has_headroom())


func _dance_switch_ok() -> bool:
	if role != Role.REMOTE or not dance.active():
		return true
	var now =  Time.get_ticks_msec()
	if now - _dance_switch_ms < 250:
		return false
	_dance_switch_ms = now
	return true


func _begin_dance(i: int) -> void :
	if dance.active():
		dance.index = i
		dance.t = 0.0
		dance.start_tick = Net.tick
		_dance_dir(i)
		NetDance.changed(self)
		return
	if crouching:
		_update_crouch(false)
	dance.redraw = weapon != null and (weapon.equipped or _switch_to >= 0)
	dance.begin(i, yaw, Net.tick)
	_dance_dir(i)
	velocity.x = 0.0
	velocity.z = 0.0
	_jumping = false
	_jump_buf = 0.0
	if grab.holding():
		grab.release()
	if weapon != null:
		toss.stop(self)
		weapon.stow_now()
		if _switch_to >= 0:
			_previous = weapon
			weapon = weapons[_switch_to]
			_switch_to = -1
			weapon.stow_now()
	lean.reset()
	_anim_speed = 0.0
	_anim_forward = 0.0
	_anim_side = 0.0
	NetDance.changed(self)


func _dance_dir(i: int) -> void :
	if i == Dances.MOD and dance.mod_dir != INF:
		dance.yaw = dance.mod_dir
		_body_yaw = dance.mod_dir


func _end_dance(redraw_now: bool, settle =  true) -> void :
	if not dance.active():
		return
	var back =  dance.redraw
	var face =  dance.yaw
	var shown =  dance.cam_k > 0.0
	dance.end()
	_anim_sm.dance_clip = ""
	if role == Role.LOCAL and settle and shown:
		_recover_k = 0.0
		_recover_yaw = face + PI
		_recover_turn = false
		dance.leaving = true
	if redraw_now and back and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
	NetDance.changed(self)


func _dance_broken(wish: Vector3) -> bool:
	if dance.index == Dances.MOD and dance.mod_lock:
		return not dance_ready() or ZombieGrapple.locks(self) or ChokeHold.locks(self) or _anim_sm.hard_landing()
	if wish.length() > PlayerDance.STOP_MOVE:
		if dance.move_armed:
			return true
	else:
		dance.move_armed = true
	if _cmd.focused(NetCmd.JUMP) and not _jump_was_held:
		return true
	if _cmd.focused(NetCmd.CROUCH) and not _crouch_was:
		return true
	if (_cmd.focused(NetCmd.PRONE) and not _prone_key_was) or _cmd.has(NetCmd.PRONE_TAP):
		return true
	if _cmd.has(NetCmd.FIRE) or _cmd.has(NetCmd.ADS) or _cmd.has(NetCmd.LAUNCH):
		return true
	if _cmd.focused(NetCmd.USE):
		return true
	return not dance_ready() or ZombieGrapple.locks(self) or ChokeHold.locks(self) or _anim_sm.hard_landing()


func _clear_pose(dt: float) -> void :
	if _shape.disabled or seat != null:
		return
	var d =  ragdoll.pose_push(get_world_3d().direct_space_state, collision_mask, self_rids())
	if d == Vector3.ZERO:
		return
	var n =  d.normalized()
	var into =  velocity.dot(n)
	if into < 0.0:
		velocity -= n * into
	move_and_collide(d.limit_length(POSE_CLEAR_SPEED * dt))


func _physics_dance(dt: float) -> void :
	var step =  dance.step(_anim_sm, dt)
	var move =  Basis(Vector3.UP, dance.yaw + PI) * step / dt
	velocity.x = move.x
	velocity.z = move.z
	_vy -= G_FALL * dt
	velocity.y = _vy
	var into =  velocity
	move_and_slide()
	_push_rigid_bodies(into)
	_vy = velocity.y
	if is_on_floor():
		dance.air = 0.0
		if _vy < 0.0:
			_vy = GROUND_STICK
		_air_top = - INF
	else:
		dance.air += dt
		_air_top = maxf(_air_top, global_position.y)
	_jump_was_held = _cmd.focused(NetCmd.JUMP)
	_crouch_was = _cmd.focused(NetCmd.CROUCH) and not zombie
	_prone_key_was = _cmd.focused(NetCmd.PRONE)
	_tick_stamina(dt, 0.0, false, false)
	_anim_speed = 0.0
	_anim_forward = 0.0
	_anim_side = 0.0
	_drive_animation(dt)
	if dance.finished(_anim_sm):
		var done =  dance.clip()
		_end_dance(true)
		ModPlayer.anim_done(self, done)
	elif dance.air > PlayerDance.AIR_STOP:
		_end_dance(true)


func _dance_view(dt: float) -> void :
	var chest =  ragdoll.part_position("chestU")
	if dance.pivot == Vector3.INF:
		dance.pivot = chest
	dance.pivot = dance.pivot.lerp(chest, 1.0 - exp( - dt / PlayerDance.CAM_TAU))
	dance.cam_k = 0.0 if dance.index == Dances.MOD and dance.mod_first else minf(1.0, dance.cam_k + dt / PlayerDance.CAM_IN)
	var eye =  (avatar.eye_position() if real_fp
		else global_position + Vector3(0.0, FP_EYE_REST_Y - FOOT_DROP, 0.0))
	var orbit =  _orbit_position(dance.pivot + Vector3.UP * PlayerDance.CAM_LIFT, PlayerDance.CAM_BACK)
	dance.cam_at = eye.lerp(orbit, smoothstep(0.0, 1.0, dance.cam_k))
	camera.global_position = dance.cam_at
	camera.global_rotation = Vector3(clampf(pitch + shake.pitch() + vitals.view_pitch(), - PITCH_LIMIT, PITCH_LIMIT), 
		yaw + shake.yaw() + vitals.view_yaw(), shake.roll() + vitals.view_roll())
	camera.fov = GameSettings.view_fov()
	if avatar.head_look != null:
		avatar.head_look.pitch = 0.0
		avatar.head_look.weight = 0.0
	_dance_hands()
	refresh_fp_hidden()


func _dance_hands() -> void :
	for w in weapons:
		if hand_hold == null or not hand_hold.holds(w):
			w.update_stowed()
	pickup.stop()
	haul.stop(false)
	car_door.stop(self)
	reach.stop(avatar.arm_ik)
	toss.stop(self)
	lean.reset()
	var ik =  avatar.arm_ik
	if ik != null:
		ik.arm_weight = 0.0
		ik.twist_weight = 0.0
		ik.recoil_lean = 0.0
		ik.recoil_twist = 0.0
		ik.body_hips = 0.0
		ik.body_twist = 0.0
		ik.body_lean = 0.0
		ik.body_side = 0.0
		ik.clav_fwd[0] = 0.0
		ik.clav_fwd[1] = 0.0
		ik.clav_up[0] = 0.0
		ik.clav_up[1] = 0.0
		ik.head_steady = 0.0
		ik.reach_twist = 0.0
		ik.reach_clav = Vector2.ZERO
	_apply_lean()




func _update_crouch(want: bool) -> void :
	if want == crouching:
		return
	if not want and not _has_headroom():
		return
	crouching = want
	_set_shape(Shape.CROUCH if want else Shape.STAND)




func _set_shape(kind: int) -> void :
	_prone_shape = kind == Shape.PRONE
	match kind:
		Shape.STAND:
			_capsule.radius = RADIUS
			_capsule.height = STAND_HALF * 2.0 + RADIUS * 2.0
			_shape.transform = Transform3D.IDENTITY
		Shape.CROUCH:
			_capsule.radius = RADIUS
			_capsule.height = CROUCH_HALF * 2.0 + RADIUS * 2.0
			_shape.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, - CROUCH_OFFSET, 0.0))
		Shape.PRONE:
			_capsule.radius = PRONE_RADIUS
			_capsule.height = PRONE_LENGTH
			_shape.transform = prone_ctrl.xform(_body_yaw, _ground_tilt, PRONE_RADIUS, 0.0)
	floor_max_angle = PRONE_MAX_SLOPE if _prone_shape else FLOOR_MAX_ANGLE



func _has_headroom() -> bool:
	var probe =  CapsuleShape3D.new()
	probe.radius = RADIUS
	probe.height = STAND_HALF * 2.0 + RADIUS * 2.0
	var params =  PhysicsShapeQueryParameters3D.new()
	params.shape = probe
	params.transform = Transform3D(Basis.IDENTITY, global_position)
	params.exclude = [get_rid()] + carry_ctrl.ghost_rids()
	params.collision_mask = collision_mask
	return get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


func _floor_surface() -> String:
	var best: Object = null
	var best_y =  -1.0
	for i in range(get_slide_collision_count()):
		var c =  get_slide_collision(i)
		if c.get_normal().y > best_y:
			best_y = c.get_normal().y
			best = c.get_collider()
	return SurfaceFX.of(best) if best != null else SurfaceFX.DEFAULT


func _begin_slide() -> bool:
	return slide_ctrl.begin()


func _end_slide() -> void :
	slide_ctrl.end()


func net_slide(on: bool) -> void :
	slide_ctrl.net_slide(on)




func _prone_pressed(focus: bool) -> bool:
	return prone_ctrl.key_pressed(focus)


func _begin_prone() -> bool:
	return prone_ctrl.begin()


func reset_stance() -> void :
	prone_ctrl.reset_stance()


func _crawl_speed(forward: bool) -> float:
	return prone_ctrl.crawl_speed(forward)


func _prone_k() -> float:
	return prone_ctrl.amount()


static func _clamp_tilt(tilt: Vector2) -> Vector2:
	return Vector2(clampf(tilt.x, - PRONE_MAX_SLOPE, PRONE_MAX_SLOPE), 
		clampf(tilt.y, - PRONE_MAX_SLOPE, PRONE_MAX_SLOPE))


static func too_steep(tilt: Vector2) -> bool:
	return Vector2(tan(tilt.x), tan(tilt.y)).length() > tan(PRONE_MAX_SLOPE) + 0.0001




func _ground_ray(from: Vector3, to: Vector3) -> Variant:
	var q =  PhysicsRayQueryParameters3D.create(from, to, collision_mask)
	var exclude =  ragdoll.rids().duplicate()
	exclude.append(get_rid())
	for i in range(4):
		q.exclude = exclude
		var hit =  get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return null
		if hit.collider is RigidBody3D:
			exclude.append(hit.rid)
			continue
		return hit.position
	return null


func _prone_xform(body_yaw: float, tilt: Vector2, radius: float, lift: float) -> Transform3D:
	return prone_ctrl.xform(body_yaw, tilt, radius, lift)




static func _tilt_basis(tilt: Vector2) -> Basis:
	return Basis(Vector3.RIGHT, - tilt.x) * Basis(Vector3.BACK, tilt.y)


func _clear(shape: Shape3D, xform: Transform3D) -> bool:
	var params =  PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = xform
	params.collision_mask = collision_mask
	var exclude =  ragdoll.rids().duplicate()
	exclude.append(get_rid())
	params.exclude = exclude
	for hit in get_world_3d().direct_space_state.intersect_shape(params, 8):
		if hit.collider is RigidBody3D:
			continue
		return false
	return true


func _slide_facing(dt: float) -> float:
	var tw =  _slide_twist
	if climb_ctrl.active():
		tw = climb_ctrl.twist(dt)
	elif sliding:
		var flat =  Vector2(velocity.x, velocity.z)
		if flat.length() > SLIDE_FACE_SPEED:
			_slide_body = lerp_angle(_slide_body, SlideMotion.heading(flat), 1.0 - exp( - dt / SLIDE_FACE_TAU))
		tw = clampf(angle_difference(_slide_body, yaw), - HeadLook.YAW_MAX, HeadLook.YAW_MAX)
	elif haul.turning():
		tw = clampf(angle_difference(haul.heading_now(), yaw), - HeadLook.YAW_MAX, HeadLook.YAW_MAX)
	elif _exit_turn:
		var om =  1.0 / EXIT_TURN_TAU
		_exit_turn_v += ( - om * om * tw - 2.0 * om * _exit_turn_v) * dt
		tw += _exit_turn_v * dt
		if absf(tw) < 0.002 and absf(_exit_turn_v) < 0.05:
			tw = 0.0
			_exit_turn = false
	elif tw != 0.0:
		tw *= exp( - dt / SLIDE_UNTWIST_TAU)
		if absf(tw) < 0.001:
			tw = 0.0
	_set_slide_twist(tw)
	_slide_body = yaw - tw
	return _slide_body


func _set_slide_twist(tw: float) -> void :
	_slide_twist = tw
	if avatar == null:
		return
	if avatar.slide_pose != null:
		avatar.slide_pose.look = tw
	if avatar.head_look != null:
		avatar.head_look.yaw = tw




func _lean_wanted() -> bool:
	var w =  weapon as FPWeapon
	return w != null and w.ads and w.equipped and w.equip_progress() >= 1.0 and prone == Prone.NONE and not swimming and not is_sprinting() and not is_down() and not sliding


func _crouch_bend(dt: float) -> void :
	var on =  crouching and not sliding and prone == Prone.NONE and not swimming and seat == null and not flying and not climb_ctrl.active() and not is_down() and zhold == 0 and not pickup.active() and not haul.active() and not carry_ctrl.active() and not ChokeHold.locks(self)
	var near =  on and - pitch > CrouchBend.FROM
	crouch_bend.update(dt, avatar.head_look, on, pitch, yaw, avatar.eye_position(), 
		get_world_3d() if near else null, self_rids() if near else [])


func _apply_lean() -> void :
	if avatar.arm_ik != null:
		avatar.arm_ik.lean = lean.bend()
		avatar.arm_ik.lean_head = PlayerLean.HEAD_SHARE


func _pose_avatar(body_yaw: float) -> void :
	var xf =  Transform3D(Basis(Vector3.UP, body_yaw + PI), Vector3(0.0, - AVATAR_BASE_DROP, 0.0))
	if not _tilt.is_zero_approx():
		var tb =  _tilt_basis(_tilt)
		var pivot =  Vector3(0.0, 0.0, PRONE_CENTER_Z)
		xf = xf * Transform3D(tb, pivot - tb * pivot)
		if prone == Prone.NONE:
			xf.origin.y -= RADIUS * (1.0 / maxf(cos(_tilt.x) * cos(_tilt.y), 0.3) - 1.0)
	avatar.transform = xf


func _show_hint(text: String, icon: int = -1) -> void :
	hint = text
	hint_t = HINT_TIME
	hint_icon = icon if icon >= 0 else HintIcon.icon_for(text)
	hint_n += 1











func _push_rigid_bodies(into: Vector3) -> void :
	for i in range(get_slide_collision_count()):
		var c =  get_slide_collision(i)
		var body =  c.get_collider()
		var part =  body as DollPart
		if part != null and part.ragdoll != null and part.ragdoll != ragdoll:
			doll_contact_frame = Engine.get_physics_frames()
		if not Net.authority():
			continue
		if part != null and part.ragdoll != null and part.ragdoll != ragdoll:
			var who =  part.ragdoll.get_parent()
			if (who is Npc or who is Player) and Ragdoll.person_bump(part):
				continue
			var n =  - c.get_normal()
			part.ragdoll.shove(part, c.get_position(), n, 
				part.ragdoll.collide_player_mass, maxf(0.0, into.dot(n)))
			continue
		if body is RigidBody3D:
			var rb =  body as RigidBody3D
			rb.apply_impulse( - c.get_normal() * 2.0, c.get_position() - rb.global_position)


func struck_by_car(car: Vehicle, v: Vector3, at: Vector3, n: Vector3) -> bool:
	if seat != null or ragdoll_ctrl == null or is_down() or ragdoll.is_any_dynamic() or _shape.disabled:
		return false
	if n.length_squared() < 1e-08 or car.mass < ragdoll.heavy_mass:
		return false
	n = n.normalized()
	if n.dot(_shape.global_position - at) < 0.0:
		n = - n
	var closing =  v.dot(n)
	if closing <= 0.0:
		return false
	var k =  car.mass * closing / (car.mass + ragdoll.mass_total)
	if k < ragdoll.heavy_step_dv:
		return false
	var dv =  n * k
	if net_body():
		if role == Role.PUPPET and k >= ragdoll_ctrl.profile.heavy_fall_dv and not bleeding.immortal:
			_shape.disabled = true
			_shape_on_in = ceili(CAR_KNOCK_WAIT * Engine.physics_ticks_per_second)
			return true
		return false
	var best =  ""
	var best_d =  INF
	for part in ragdoll.attached_parts():
		var d =  (ragdoll.bodies[part] as DollPart).global_position.distance_squared_to(at)
		if d < best_d:
			best_d = d
			best = part
	if best == "":
		return false
	impacts.struck(best, car, n, v)
	if ragdoll_ctrl.take_heavy(best, at, dv):
		_shape.disabled = true
		_parts_loose = true
		_set_part_layer(1)
		return true
	velocity.x += dv.x
	velocity.z += dv.z
	return false


func _on_struck(other: Node) -> void :
	var rb =  other as RigidBody3D
	if rb == null or rb is Vehicle or net_body() or ragdoll_ctrl == null or is_down() or ragdoll.is_any_dynamic():
		return
	if rb is DollPart and (rb as DollPart).ragdoll == ragdoll:
		return
	if rb is DollPart and ChokeHold.partner_part(self, rb as DollPart):
		return
	if rb is DollPart and carry_ctrl.ignores((rb as DollPart).ragdoll):
		return
	var best: DollPart = null
	var best_d =  INF
	for part in ragdoll.bodies:
		var b =  ragdoll.bodies[part] as DollPart
		var d =  b.global_position.distance_squared_to(rb.global_position)
		if d < best_d:
			best_d = d
			best = b
	if best == null:
		return
	var n =  best.global_position - rb.global_position
	if n.length_squared() < 1e-08:
		return
	var dv =  ragdoll.struck_dv(rb, n.normalized(), best.global_position, Vector3.ZERO)
	if dv == Vector3.ZERO:
		return
	if Ragdoll.person_bump(rb):
		dv = dv.limit_length(BUMP_NUDGE)
		velocity.x += dv.x
		velocity.z += dv.z
		return
	if ( not (rb is DollPart) or dv.length() >= DOLL_KNOCK_DV) and ragdoll_ctrl.take_heavy(best.part_name, best.global_position, dv):
		return
	velocity.x += dv.x
	velocity.z += dv.z




func _process(dt: float) -> void :
	if camera == null or avatar == null:
		return
	_view_frame(dt)
	_cam_last = camera.global_transform.orthonormalized()


func _view_frame(dt: float) -> void :
	kit_ctrl.sweep()
	if role != Role.LOCAL:
		_process_other(dt)
		return
	_apply_touch_look(dt)
	_apply_pad_look(dt)
	_held_look(dt)
	ChokeHold.steer(self, dt)
	shake.update(dt)
	Gamepad.feel_shake(shake.amount)
	if not is_down():
		var drift =  vitals.aim_drift(dt)
		yaw += drift.x
		pitch = clampf(pitch + drift.y, - PITCH_LIMIT, PITCH_LIMIT)
	if hint_t > 0.0:
		hint_t -= dt
	if is_down():


		for w in weapons:
			if not hand_hold.holds(w):
				w.update_stowed()
		pickup.stop()
		haul.drop_pose()
		carry_ctrl.drop_pose()
		car_door.stop(self)
		reach.stop(avatar.arm_ik)
		toss.stop(self)
		if seat != null and seat.alive():
			avatar.global_transform = seat.seat_avatar_xform()
		if GameSettings.fp_ragdoll and head_on():
			_view_from_skull()
		elif seat != null and seat.alive():
			seat.chase_camera(dt)
		else:
			camera.global_position = _orbit_position()
			camera.global_rotation = Vector3(pitch + shake.pitch() + vitals.view_pitch(), 
				yaw + shake.yaw() + vitals.view_yaw(), shake.roll() + vitals.view_roll())
		if _down_k < 1.0:
			if _down_k <= 0.0:
				_down_off = _cam_from.origin - camera.global_position
			_down_k = minf(1.0, _down_k + dt / DOWN_CAM_TIME)
			var dk =  smoothstep(0.0, 1.0, _down_k)
			camera.global_position += _down_off * (1.0 - dk)
			camera.global_basis = Basis(_cam_from.basis.get_rotation_quaternion().slerp(
				camera.global_basis.get_rotation_quaternion(), dk))
		_down_basis = camera.global_basis
		camera.fov = GameSettings.view_fov()


		refresh_fp_hidden()
		lean.reset()
		_apply_lean()
		return


	if seat != null:
		seat.process(dt)
		return
	if _tail_t > 0.0:
		_tail_t = maxf(0.0, _tail_t - dt)
		avatar.car_transit.weight = smoothstep(0.0, 1.0, _tail_t / _tail_len)










	prone_ctrl.view(dt)
	var body_yaw =  _body_yaw
	var recover =  1.0
	if _recover_k < 1.0:
		_recover_k = minf(1.0, _recover_k + dt / RECOVER_TIME)
		recover = smoothstep(0.0, 1.0, _recover_k)
		body_yaw = lerp_angle(_recover_yaw, yaw + PI, recover) - PI
	else:
		_recover_turn = false
		dance.leaving = false
	refresh_fp_hidden()

	_pose_avatar(body_yaw)
	if not net_smooth.is_zero_approx():
		net_smooth *= exp( - dt / 0.1)
		if net_smooth.length() < 0.0005:
			net_smooth = Vector3.ZERO
		avatar.position += net_smooth
	var lag =  _render_lag()
	avatar.position += lag
	if dance.active():
		_dance_view(dt)
		return



	if avatar.head_look != null:
		avatar.head_look.pitch = pitch + pickup.view_pitch()
		avatar.head_look.weight = recover * avatar.climb_pose.head_keep()
		_crouch_bend(dt)



	var eye =  (avatar.eye_position() if real_fp
		else global_position + Vector3(0.0, FP_EYE_REST_Y - FOOT_DROP, 0.0))
	if _tail_eye_n > 0:
		_tail_eye_n -= 1
		if eye.distance_to(_tail_eye) > TAIL_EYE_JUMP:
			eye = _tail_eye
		else:
			_tail_eye_n = 0



	eye.y += shake.lift()
	if not real_fp:
		eye += net_smooth + lag
	ModCam.step_offset(dt)
	eye += Basis(Vector3.UP, yaw) * ModCam.off_pos
	var kick =  weapon.view_kick() if weapon != null else Vector3.ZERO
	kick += ModCam.off_rot
	kick.x += pickup.view_pitch()
	var look_pitch =  clampf(pitch + shake.pitch() + vitals.view_pitch() + kick.x, - PITCH_LIMIT, PITCH_LIMIT)
	var look_yaw =  yaw + shake.yaw() + vitals.view_yaw() + kick.y


	camera.global_position = eye
	if recover < 1.0 and dance.leaving:
		camera.global_position = dance.cam_at.lerp(eye, recover)
	elif recover < 1.0:
		if _up_fresh:
			_up_fresh = false
			_up_off = _cam_from.origin - eye
		camera.global_position = eye + _up_off * (1.0 - recover)
	camera.global_rotation = Vector3(look_pitch, look_yaw, 0.0)
	if recover < 1.0 and (GameSettings.fp_ragdoll or _recover_turn):
		camera.global_basis = Basis(Quaternion(_down_basis).slerp(
			Quaternion(camera.global_basis), recover))

	camera.fov = GameSettings.view_fov()

	if weapon != null:
		held_update(dt, eye, look_pitch, look_yaw)
		for w in weapons:
			if w != weapon:
				w.update_stowed()
	toss.apply(dt, self)
	pickup.apply(dt)
	reach.apply(dt, self)
	haul.apply(dt)
	carry_ctrl.apply(dt)
	door_hand.present(self, dt)
	car_door.present(self, dt)
	lean.update(dt, self, eye, look_yaw, look_pitch, _lean_wanted())
	_apply_lean()
	var roll =  shake.roll() + vitals.view_roll() + kick.z + lean.roll()
	if roll != 0.0:
		camera.global_basis = camera.global_basis * Basis(Vector3.BACK, roll)


func held_update(dt: float, eye: Vector3, look_pitch: float, look_yaw: float) -> void :
	_tick_switch()

	weapon.set_carried(false)
	weapon.update(dt, eye, look_pitch, look_yaw, avatar.body_frame(yaw))
	_one_hand_fix(eye, look_pitch, look_yaw)
	slide_ctrl.hands(dt)
	swim_ctrl.hands(dt)
	climb_ctrl.hands(dt)


func _process_other(dt: float) -> void :
	if is_down():
		for w in weapons:
			if hand_hold == null or not hand_hold.holds(w):
				w.update_stowed()
		pickup.stop()
		haul.drop_pose()
		carry_ctrl.drop_pose()
		car_door.stop(self)
		reach.stop(avatar.arm_ik)
		toss.stop(self)
		return
	if role == Role.REMOTE:
		prone_ctrl.view(dt)
	elif puppet != null:
		puppet.view(self, dt)
		_set_slide_twist(0.0 if dance.active() or prone != Prone.NONE
			else clampf(angle_difference(_body_yaw, yaw), - HeadLook.YAW_MAX, HeadLook.YAW_MAX))
	if dance.active():
		_pose_avatar(_body_yaw)
		camera.global_position = avatar.eye_position()
		camera.global_rotation = Vector3(pitch, yaw, 0.0)
		if avatar.head_look != null:
			avatar.head_look.weight = 0.0
		_dance_hands()
		return
	var seated =  seat != null and seat.alive()
	if seated:
		seat.present_other(dt)
	else:
		_pose_avatar(_body_yaw)
		if avatar.head_look != null:
			avatar.head_look.pitch = pitch + pickup.view_pitch()
			avatar.head_look.weight = avatar.climb_pose.head_keep()
			_crouch_bend(dt)
	var eye =  avatar.eye_position()
	camera.global_position = eye
	camera.global_rotation = Vector3(pitch, yaw, 0.0)
	if role == Role.REMOTE:
		lean.update(dt, self, eye, yaw, pitch, _lean_wanted())
	_apply_lean()
	var lod =  _puppet_lod() if role == Role.PUPPET else LOD_FULL
	_lod_dt += dt
	if lod != LOD_FULL:
		_carry_along()
		if lod == LOD_HIDDEN and weapon != null:
			weapon.tick_offscreen(minf(_lod_dt, LOD_MAX_DT))
			_lod_dt = 0.0
		return
	if seated and not seat.holding():
		_tick_switch()
		for w in weapons:
			w.update_stowed()
	elif weapon != null:
		_tick_switch()
		weapon.set_carried(false)
		weapon.update(minf(_lod_dt, LOD_MAX_DT), eye, pitch, yaw, avatar.body_frame(yaw))
		_one_hand_fix(eye, pitch, yaw)
		slide_ctrl.hands(minf(_lod_dt, LOD_MAX_DT))
		swim_ctrl.hands(minf(_lod_dt, LOD_MAX_DT))
		climb_ctrl.hands(minf(_lod_dt, LOD_MAX_DT))
		if seated:
			seat.rest_arms(minf(_lod_dt, LOD_MAX_DT))
		if seated and seat.driver() and not seat.in_transit():
			seat._steer_hand()
		for w in weapons:
			if w != weapon:
				w.update_stowed()
	toss.apply(minf(_lod_dt, LOD_MAX_DT), self)
	pickup.apply(minf(_lod_dt, LOD_MAX_DT))
	reach.apply(minf(_lod_dt, LOD_MAX_DT), self)
	haul.apply(minf(_lod_dt, LOD_MAX_DT))
	carry_ctrl.apply(minf(_lod_dt, LOD_MAX_DT))
	door_hand.present(self, dt)
	car_door.present(self, dt)
	_lod_dt = 0.0
	if role == Role.PUPPET:
		_remember_carry()


func _puppet_lod() -> int:
	var cam =  get_viewport().get_camera_3d()
	var shown =  true
	var far =  false
	if cam != null and cam != camera:
		var c =  global_position + Vector3(0.0, LOD_CENTER_Y, 0.0)
		for plane in cam.get_frustum():
			if plane.distance_to(c) > LOD_RADIUS:
				shown = false
				break
		far = cam.global_position.distance_squared_to(c) > LOD_FAR * LOD_FAR
	if shown != _lod_shown:
		_lod_shown = shown
		if avatar.arm_ik != null:
			avatar.arm_ik.active = shown
		if avatar.head_look != null:
			avatar.head_look.active = shown
		if avatar.face != null:
			avatar.face.set_process(shown)
	if not shown:
		return LOD_HIDDEN
	if far and (Engine.get_process_frames() + get_instance_id()) % 2 == 1 and _lod_dt < LOD_MAX_DT:
		return LOD_SKIP
	return LOD_FULL


func _remember_carry() -> void :
	var inv =  avatar.global_transform.affine_inverse()
	_carry_rel.clear()
	for w in weapons:
		if w.visible:
			_carry_rel.append([w, inv * w.global_transform])
	if avatar.arm_ik != null:
		for i in avatar.arm_ik.hand_sockets.size():
			_carry_rel.append([i, inv * avatar.arm_ik.hand_sockets[i]])


func _carry_along() -> void :
	var at =  avatar.global_transform
	for pair in _carry_rel:
		var what = pair[0]
		if what is int:
			if avatar.arm_ik != null:
				avatar.arm_ik.hand_sockets[what] = at * (pair[1] as Transform3D)
		elif is_instance_valid(what):
			(what as Node3D).global_transform = at * (pair[1] as Transform3D)












func _view_from_skull() -> void :
	var head =  ragdoll.part_transform("head")
	var basis =  head.basis.orthonormalized()
	var box_in_bone: Vector3 = DollGeometry.PARTS["head"].bone_offset
	var eye_local =  PlayerAvatar.EYE_IN_HEAD - box_in_bone
	camera.global_position = head.origin + basis * eye_local
	var shaken =  Basis.from_euler(Vector3(shake.pitch() + vitals.view_pitch(), 
		shake.yaw() + vitals.view_yaw(), shake.roll() + vitals.view_roll()))
	camera.global_basis = basis * Basis(Vector3.UP, PI) * shaken









func _orbit_position(at =  Vector3.INF, back =  RAGDOLL_CAM_BACK) -> Vector3:
	var pivot =  (ragdoll.part_position("chestU") + Vector3.UP * RAGDOLL_CAM_LIFT) if at == Vector3.INF else at
	var look =  Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var want =  pivot + look * Vector3(0.0, 0.0, back)
	var q =  PhysicsRayQueryParameters3D.create(pivot, want)

	var exclude =  ragdoll.rids().duplicate()
	exclude.append(get_rid())
	q.exclude = exclude
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = (hit.position as Vector3) - (want - pivot).normalized() * 0.2
	return want







func refresh_fp_hidden() -> void :
	var worn =  bodycam != null and bodycam.live()
	var inside =  real_fp and (_recover_k >= RECOVER_HIDE_HEAD
		or (camera != null and _cam_last.origin.distance_to(avatar.eye_position()) < HEAD_HIDE_NEAR)) and not (dance.active() and dance.cam_k > 0.3)
	if seat != null:
		inside = seat.hides_head()
	if is_down():
		inside = bodycam.on_head() if worn else GameSettings.fp_ragdoll and head_on()
	avatar.set_fp_hidden((camera.current or worn) and inside)


func shows_aim() -> bool:
	return role == Role.LOCAL


func view_camera() -> Camera3D:
	return bodycam.cam if bodycam != null and bodycam.live() else camera




func on_explosion(ex: Explosion) -> void :
	var ear =  camera.global_position if camera != null else global_position
	shake.add(ex.shake_at(ear))
	vitals.on_blast(ex, ear)





func take_explosion(ex: Explosion) -> void :
	if not ex.claim(self):
		return
	if Match.active() and Match.spares(Match.peer_of(ex.instigator), peer):
		return
	var kick =  ex.body_velocity(global_position, ex.cover(self).k)
	velocity.x += kick.x
	velocity.z += kick.z
	_vy += kick.y

	ragdoll_ctrl.take_explosion(ex)





func select_weapon(slot: int) -> void :
	if slot < 0 or slot >= weapons.size() or (hand_hold != null and hand_hold.active()):
		return
	if dance.active() and role != Role.PUPPET:
		_end_dance(false)
	if zombie and not (weapons[slot] is FPFists):
		return
	if toss.holding():
		if role == Role.REMOTE:
			_queued_slot = slot
		return
	if role == Role.LOCAL:
		_pending_slot = slot
	if climb_ctrl != null and climb_ctrl.hands_busy() and not weapon.equipped:
		climb_ctrl.want_slot(slot)
		return
	if weapons[slot] == weapon:
		if not weapon.equipped and not can_hold_now(weapon):
			return
		_switch_to = -1
		weapon.toggle_equip()
		weapon.trigger = false
		weapon.ads = false
		return
	if not weapons[slot].can_draw() or not can_hold_now(weapons[slot]):
		return
	_switch_to = slot
	if weapon.equipped:
		weapon.toggle_equip()
	weapon.trigger = false
	weapon.ads = false


func cycle_weapon(step: int) -> void :
	var n =  weapons.size()
	if n < 2:
		return
	var from =  _switch_to if _switch_to >= 0 else weapons.find(weapon)
	var i =  from
	for k in n - 1:
		i = posmod(i + step, n)
		if weapons[i] != weapon and weapons[i].can_draw() and can_hold_now(weapons[i]):
			select_weapon(i)
			return


func can_stand_up() -> bool:
	if not is_down_awake() or fly_ctrl.taking_off():
		return false
	if net_body():
		return _net_can_stand
	return ragdoll_ctrl.can_stand()


func reload_weapon() -> void :
	if pickup.active() or haul.active() or carry_ctrl.active():
		return
	if weapon == null or toss.holding():
		return
	weapon.reload()


func zoom_weapon(dir: int) -> bool:
	var gun =  weapon as FPWeapon
	return gun != null and gun.zoom_step(dir)


func cycle_zoom() -> void :
	var gun =  weapon as FPWeapon
	if gun == null or not gun.can_zoom():
		return
	if gun._zoom_i >= gun._zooms.size() - 1:
		gun.zoom_step( - gun._zooms.size())
	else:
		gun.zoom_step(1)


func has_gadget() -> bool:
	var gun =  weapon as FPWeapon
	return gun != null and gun.has_gadget() and gun.equipped


func toggle_gadget() -> void :
	var gun =  weapon as FPWeapon
	if gun == null or not gun.has_gadget() or not gun.equipped or is_down() or is_dead() or toss.holding():
		return
	gun.set_gadget( not gun.gadget_on)
	NetGunsmith.gadget_changed(self, gun)


func has_magnifier() -> bool:
	var gun =  weapon as FPWeapon
	return gun != null and gun.has_magnifier() and gun.equipped


func flip_magnifier() -> void :
	var gun =  weapon as FPWeapon
	if gun == null or not gun.has_magnifier() or not gun.equipped or is_down() or is_dead() or toss.holding():
		return
	gun.set_magnifier( not gun.mag_on)
	NetGunsmith.magnifier_changed(self, gun)


func inspect_weapon() -> void :
	if weapon == null or is_down() or toss.holding():
		return
	weapon.inspect()


func press_carry() -> void :
	if is_down() or seat != null or not has_focus():
		return
	carry_ctrl.press(PlayerCarry.Op.CARRY)


func throw_carried() -> bool:
	if not haul.can_throw():
		return false
	if Net.is_client():
		NetItems.send_drop(NetItems.THROW_CARRIED)
		return true
	return haul.throw()


func drop_weapon() -> void :
	if not ItemToss.can_toss(self, weapon):
		return
	if Net.is_client():
		var slot =  weapons.find(weapon)
		if toss.begin(self, weapon, false):
			NetItems.send_drop(slot)
		return
	if toss.begin(self, weapon, true):
		NetItems.tossed(self)


func toss_released(w: FPItem, at: Transform3D, velocity: Vector3, spin: Vector3, authority: bool) -> DroppedWeapon:
	var node: DroppedWeapon = null
	if authority:
		var gun =  w as FPWeapon
		node = DroppedWeapon.create(w.def.id, gun.ammo if gun != null else 0, w.build, 
			self, at, velocity, spin)
		NetItems.weapon_dropped(node)
		if ModScripts.wants("drop"):
			ModScripts.emit("drop", {"player": ModApi.id_of(self), "weapon": w.def.id, "item": ModApi.id_of(node), 
				"ammo": gun.ammo if gun != null else 0})
	take_out(w)
	if authority:
		NetItems.items_changed(self)
	if _queued_slot >= 0:
		var slot =  _queued_slot
		_queued_slot = -1
		select_weapon(slot)
	return node


func tool_gun() -> FPToolGun:
	for w in weapons:
		if w is FPToolGun:
			return w as FPToolGun
	return null


func select_tool_gun() -> void :
	var tool =  tool_gun()
	if tool == null or (weapon == tool and tool.equipped) or _switch_to == weapons.find(tool):
		return
	select_weapon(weapons.find(tool))


func _tick_switch() -> void :
	if _switch_to < 0 or not weapon.is_stowed() or (climb_ctrl != null and climb_ctrl.hands_busy()):
		return
	weapon.visible = false



	weapon.trigger = false
	weapon.ads = false
	_previous = weapon
	weapon = weapons[_switch_to]
	_switch_to = -1
	weapon.trigger = false
	weapon.ads = false
	weapon.equipped = true




func select_previous_weapon() -> void :
	var slot =  weapons.find(_previous)
	if slot < 0 or not _previous.can_draw():
		slot = -1
		for i in range(weapons.size()):
			if weapons[i] != weapon and weapons[i].can_draw():
				slot = i
				break
	if slot >= 0:
		select_weapon(slot)


func anim_state() -> String:
	return _anim_sm.state_name() if _anim_sm != null else "-"


func debug_speed() -> float:
	return _anim_speed


func slide_hold() -> bool:
	return sliding




func is_sprinting() -> bool:
	return (_anim_running and grounded() and not crouching and prone == Prone.NONE
		and _anim_speed > SPEED_WALK * 0.6)


func weapon_grounded() -> bool:
	return is_on_floor()


func detects_hits() -> bool:
	return role == Role.LOCAL


func grounded() -> bool:
	if role == Role.PUPPET:
		return puppet != null and puppet.has(NetPuppetState.F_FLOOR)
	return is_on_floor()


func in_water() -> bool:
	if role == Role.PUPPET:
		return puppet != null and puppet.has(NetPuppetState.F_SWIM)
	return swimming



func prone_name() -> String:
	return ["-", "down", "lying", "up"][prone]


func _tick_health() -> void :
	var loose =  ragdoll.is_any_dynamic()
	if loose != _parts_loose:
		_parts_loose = loose
		_set_part_layer(1 if loose else HITBOX_LAYER)
	_tick_limbs()
	_tick_swing()
	if bleeding.dead and not _dead_seen:
		_dead_seen = true
		died.emit()


func _tick_limbs() -> void :
	if zombie:
		leg_fractures = 0
		leg_weak = 0.0
		arm_fractured = false
		injured = false
		return
	var sides =  0
	for side in ["L", "R"]:
		for bone in LEG_PARTS:
			if bleeding.bone_broken.has(bone + side):
				sides += 1
				break
	leg_fractures = sides
	var k =  0.0
	for w in bleeding.wounds:
		var part =  str(w.part)
		var base =  DollBleeding._base(part)
		if base in LEG_PARTS:
			k = maxf(k, float(w.rate) / float(DollBleeding.BLEED.get(base, 1.0)))
	leg_weak = clampf(k * LEG_WOUND_WEAK, 0.0, LEG_WOUND_MAX)
	arm_fractured = false
	for part in ARM_PARTS:
		if bleeding.bone_broken.has(part):
			arm_fractured = true
			break
	injured = leg_fractures > 0 or leg_weak > LIMP_ABOVE


func _tick_swing() -> void :
	var melee =  weapon as FPMelee
	if melee == null:
		_swing_item = null
		return
	if melee != _swing_item:
		_swing_item = melee
		_swing_seen = melee.act_code
		return
	if melee.act_code != _swing_seen:
		_swing_seen = melee.act_code
		if melee.act_code != 0 and melee.clip != FPMelee.HEAVY_WIND and not melee.is_inspecting():
			if melee.clip == FPMelee.HEAVY:
				stamina.spend(PlayerStamina.HEAVY_COST)
			else:
				stamina.spend(PlayerStamina.PUNCH_COST if melee is FPFists or melee is FPKnife else PlayerStamina.SWING_COST)


func _tick_stamina(dt: float, sprint_cost: float, moving: bool, low: bool) -> void :
	stamina.burden = ArmorKit.regen_mul(armor_kg())
	if endless():
		stamina.sync(1.0)
		return
	stamina.tick(dt, sprint_cost, moving, low, vitals.adrenaline, bleeding.pressure_k())


func endless() -> bool:
	return level_bits & Cheats.STAMINA != 0 or zombie


func can_sprint() -> bool:
	return mod_block & ModApiExt.BLOCK_SPRINT == 0 and (leg_fractures == 0 or vitals.analgesia >= PAINKILLER_SPRINT) and stamina.can_sprint() and not pickup.active() and not haul.blocks_move() and not carry_ctrl.blocks_move()


func _aim_held() -> bool:
	return weapon is FPWeapon and weapon.ads and weapon.equipped and not is_down()


func launch(v: Vector3) -> void :
	if climb_ctrl.active():
		return
	velocity.x = v.x
	velocity.z = v.z
	_vy = v.y
	velocity.y = v.y
	_carry_air = true
	_launched = true
	_jumping = false
	_coyote = 0.0
	_jump_buf = 0.0


func safe_fall() -> float:
	return mod_fall if mod_fall > 0.0 else SAFE_FALL


func hard_land_drop() -> float:
	return mod_hard_land if mod_hard_land > 0.0 else HARD_LAND_DROP


func motion(key: String, fallback: float) -> float:
	return float(mod_motion.get(key, fallback))


func set_motion(row: Dictionary) -> void :
	mod_motion = row
	stamina.drain = motion("drain", 1.0)
	stamina.mod_regen = motion("regen", 1.0)
	stamina.delay = motion("regen_delay", PlayerStamina.RECOVER_DELAY)
	if row.is_empty():
		_jump_wait = 0.0
		_land_left = 0.0


func _base_speed(run: bool) -> float:
	if mod_motion.is_empty():
		return SPEED_CROUCH if crouching else (SPEED_RUN if run else SPEED_WALK)
	if crouching:
		return motion("crouch", SPEED_CROUCH)
	return motion("run", SPEED_RUN) if run else motion("walk", SPEED_WALK)


func _run_dir_ok(wish: Vector3) -> bool:
	var cone =  motion("run_angle", 180.0)
	if cone >= 180.0 or wish.length_squared() < 0.01:
		return true
	return - wish.z >= cos(deg_to_rad(cone)) * wish.length()


func _motion_wish(wish: Vector3, dt: float) -> Vector3:
	var out =  Vector3(wish.x * motion("side", 1.0), 0.0, wish.z * (motion("back", 1.0) if wish.z > 0.0 else 1.0))
	if is_on_floor():
		_jump_wait = maxf(0.0, _jump_wait - dt)
	if _land_left > 0.0:
		var span =  maxf(motion("land_time", 0.0), 0.001)
		out *= lerpf(1.0, motion("land_slow", 1.0), clampf(_land_left / span, 0.0, 1.0))
		_land_left = maxf(0.0, _land_left - dt)
	return out


func _motion_tau(want: Vector3) -> float:
	if not is_on_floor():
		return motion("air", TAU_AIR)
	var have =  Vector2(velocity.x, velocity.z).length()
	if Vector2(want.x, want.z).length() < have - 0.05:
		return motion("decel", TAU_GROUND)
	return motion("accel", TAU_GROUND)


func _jump_ready() -> bool:
	if mod_motion.is_empty():
		return true
	return _jump_wait <= 0.0 and stamina.air >= motion("jump_min", 0.0)


func _motion_landed(drop: float) -> void :
	_jump_wait = motion("jump_wait", 0.0)
	if drop >= motion("land_from", LAND_SLOW_FROM) and motion("land_time", 0.0) > 0.0:
		_land_left = motion("land_time", 0.0)


func move_mul() -> float:
	var m =  (1.0 - LEG_WEAK_SLOW * leg_weak) * (grab.carry_mul() if grab != null else 1.0)
	if leg_fractures > 0:
		m = minf(m, LEG_BROKEN_SPEED)
	if _jolt_t > 0.0:
		m *= LIMB_JOLT_SLOW
	return m * ArmorKit.speed_mul(armor_kg()) * mod_speed * pickup.slow()


func handling_rate() -> float:
	var r =  ARM_BROKEN_HANDLING if arm_fractured else 1.0
	if one_handed() or drive_one_hand():
		r *= ONE_HAND_HANDLING
	if swim_ctrl.under:
		r *= PlayerSwim.UNDER_HANDLING
	return r * ArmorKit.handling_mul(armor_ergo()) * feel("handling")


func sway_mul() -> float:
	return ArmorKit.sway_mul(armor_ergo()) * feel("sway")


func feel(key: String) -> float:
	return float(mod_feel.get(key, 1.0)) if not mod_feel.is_empty() else 1.0


func armor_kg() -> float:
	return DollArmor.kg_of(ragdoll)


func armor_ergo() -> int:
	return DollArmor.ergo_of(ragdoll)


func wear_armor(ids: Array) -> void :
	var a =  DollArmor.ensure(ragdoll) if not ids.is_empty() else DollArmor.of_ragdoll(ragdoll)
	if a != null:
		a.set_worn(ids)


func armor_slot(id: String, on: bool) -> void :
	if on:
		DollArmor.ensure(ragdoll).put_on(id)
		return
	var a =  DollArmor.of_ragdoll(ragdoll)
	if a != null and a.worn_ids().has(id):
		a.take_off(ArmorKit.slot_of(id))


func pick_armor(prop: PropArmor) -> void :
	var a =  DollArmor.ensure(ragdoll)
	a.fresh(ArmorKit.slot_of(prop.armor_id))
	var old =  a.worn(ArmorKit.slot_of(prop.armor_id))
	if not old.is_empty():
		PropArmor.drop(self, old)
	a.put_on(prop.armor_id, prop.durability, prop.marks, prop.info, prop.lost)
	NetItems.picked(prop)
	prop.queue_free()


func loadout_armor() -> Array:
	if Match.active() and not Match.armor_ok():
		return []
	if role == Role.LOCAL:
		return Loadout.armor
	return NetArmor.wish_of(peer) if role == Role.REMOTE else []


func arm_sway() -> float:
	return 1.0 if arm_fractured or one_handed() or drive_one_hand() else 0.0


func drive_one_hand() -> bool:
	return seat != null and seat.driver() and seat.holding()


func can_hold_now(w: FPItem) -> bool:
	if not can_hold(w):
		return false
	return seat == null or not seat.driver() or PlayerSeat.drive_hold(w, self)


func trigger_hand() -> bool:
	return ragdoll == null or ragdoll.limbs == null or ragdoll.limbs.arm_works("L")


func support_hand() -> bool:
	return ragdoll == null or ragdoll.limbs == null or ragdoll.limbs.arm_works("R")


func one_handed() -> bool:
	return trigger_hand() != support_hand()


func can_reload() -> bool:
	return trigger_hand() and support_hand() and not (seat != null and seat.driver())


func can_hold(w: FPItem) -> bool:
	if w == null:
		return false
	var t =  trigger_hand()
	var s =  support_hand()
	if t and s:
		return true
	if not t and not s:
		return false
	return w is FPGrenade or w is FPKnife or w is FPFists or w is FPToolGun\
	or (w.def != null and ONE_HAND.has(w.def.id))


func crawl_mul() -> float:
	if ragdoll == null or ragdoll.limbs == null:
		return 1.0
	match ragdoll.limbs.arms_left():
		0:
			return 0.0
		1:
			return CRAWL_ONE_ARM
	return 1.0


func head_on() -> bool:
	return ragdoll == null or ragdoll.limbs == null or ragdoll.limbs.head_ok()


func _on_limb_cut(_part: String, _kind: int) -> void :
	if vitals != null:
		vitals.limb_lost()
	if shake != null:
		shake.add(LIMB_SHAKE)
	_jolt_t = LIMB_JOLT


func _on_limbs_changed() -> void :
	if weapon == null:
		return
	if hand_hold != null and hand_hold.on_limbs_changed():
		return
	if can_hold(weapon):
		return
	var pick =  -1
	for i in weapons.size():
		var w =  weapons[i]
		if w == weapon or not can_hold(w) or not w.can_draw():
			continue
		if pick < 0 or (weapons[pick] is FPFists and not (w is FPFists)):
			pick = i
	var was =  weapon.equipped
	weapon.stow_now()
	if pick >= 0:
		_previous = weapon
		weapon = weapons[pick]
		_switch_to = -1
		weapon.stow_now()
		weapon.equipped = was and not is_down()
		if is_down():
			_redraw = was
	else:
		_redraw = false


func _one_hand_fix(eye: Vector3, look_pitch: float, look_yaw: float) -> void :
	var ik =  avatar.arm_ik
	if ik == null or weapon == null:
		return
	var t =  trigger_hand()
	var s =  support_hand()
	if t and s:
		return
	if not t and not s:
		ik.arm_weights[0] = 0.0
		ik.arm_weights[1] = 0.0
		weapon.visible = false
		return
	if t:
		ik.arm_weights[1] = 0.0
		return
	mirror_held(eye, look_pitch, look_yaw)


func mirror_held(eye: Vector3, look_pitch: float, look_yaw: float) -> void :
	var ik =  avatar.arm_ik
	var h =  Transform3D(Basis.from_euler(Vector3(look_pitch, look_yaw, 0.0)), eye)
	var flip =  Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3.UP, Vector3.BACK), Vector3.ZERO)
	var mw =  h * flip * h.affine_inverse()
	weapon.global_transform = mw * weapon.global_transform
	ik.hand_sockets[1] = mw * ik.hand_sockets[0] * flip
	ik.pole_dirs[1] = mw.basis * ik.pole_dirs[0]
	ik.arm_weights[1] = ik.arm_weights[0]
	ik.arm_weights[0] = 0.0


func set_health_authority(on: bool) -> void :
	bleeding.authority = on
	ragdoll.replica = not on
	impacts.set_physics_process(on)


func _set_part_layer(layer: int) -> void :
	for part in ragdoll.bodies:
		if ragdoll.is_free(part):
			continue
		var co =  ragdoll.bodies[part] as CollisionObject3D
		co.collision_layer = layer
		co.collision_mask = 0 if layer == HITBOX_LAYER else 1


func near_other_doll() -> bool:
	if _shape == null or _shape.shape == null or not is_inside_tree():
		return false
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape
	q.transform = _shape.global_transform
	q.margin = DOLL_NEAR
	q.exclude = self_rids()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if hit.get("collider") is DollPart:
			return true
	return false


func hold_pitch_floor() -> float:
	return FPItem.HOLD_PITCH_MIN


func self_rids() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	out.append_array(ragdoll.rids())
	return out


func is_dead() -> bool:
	return bleeding != null and bleeding.dead


func can_stand() -> bool:
	return not bleeding.dead and not bleeding.dying and ragdoll_ctrl.vigor >= RagdollController.CRITICAL and ragdoll_ctrl.injury.can_stand()


func revive(at: Vector3, face_yaw: float) -> void :
	climb_ctrl.cancel()
	ZombieInfection.forget(self)
	PropTurret.forget(self)
	PropMaw.forget(self)
	infection = 0.0
	turning_net = false
	if zombie:
		set_zombie(0, 0)
		NetPlayers.zombie_changed(self)
	_end_dance(true, false)
	var was_seated =  seat != null
	leave_vehicle_now()
	if was_seated:
		_parts_loose = false
		_set_part_layer(HITBOX_LAYER)
	if not Net.is_client():
		wear_armor(loadout_armor())
	clear_body_marks()
	vitals.reset()
	stamina.reset()
	melee_guard.reset()
	NetHistory.body_reset(self)
	_dead_seen = false
	yaw = face_yaw
	pitch = 0.0
	prone_ctrl.reset_stance()
	ragdoll_ctrl.stand_at(Transform3D(Basis(Vector3.UP, face_yaw + PI), at - Vector3(0.0, AVATAR_BASE_DROP, 0.0)))
	if was_seated:
		_shape.set_deferred("disabled", true)
		_shape_on_in = SHAPE_SETTLE_TICKS
	_recover_k = 1.0
	velocity = Vector3.ZERO
	_vy = 0.0
	_air_top = - INF
	toss.stop(self)
	if hand_hold != null:
		hand_hold.end(false)
	var refit =  not dropped_kit.is_empty()
	for w in weapons:
		if Inventory.found(w):
			refit = true
	if refit:
		kit_ctrl.restore_kit()
	for w in weapons:
		if not Inventory.picked(w):
			w.restock()
	kit_ctrl.clear_items()
	ammo_ctrl.fill(true)
	if refit:
		NetItems.items_changed(self)
	if not Net.is_client():
		RespawnFX.respawned(self, at)
		if ModScripts.wants("respawn"):
			ModScripts.emit("respawn", {"player": ModApi.id_of(self), "pos": at})
	NetGunsmith.respawned(self)


func clear_body_marks() -> void :
	if ragdoll.limbs != null:
		ragdoll.limbs.restore()
	if ragdoll.armor != null:
		ragdoll.armor.restore()
	bleeding.reset()
	if avatar.wounds != null:
		avatar.wounds.clear()
	if avatar.gore != null:
		avatar.gore.clear()
	StuckBolts.clear_avatar(avatar)
	var fx =  BloodFX.of(self)
	if fx != null:
		fx.clear_bodies(ragdoll.bodies.values())



func is_down() -> bool:
	if net_body():
		return _net_down
	return ragdoll_ctrl != null and ragdoll_ctrl.is_down()


func net_body() -> bool:
	return role == Role.PUPPET or (role == Role.LOCAL and Net.is_client())


func _want_getup() -> void :
	if net_body():
		_getup_pending = true
	else:
		ragdoll_ctrl.request_getup()


func net_set_down(on: bool, root: Transform3D, lying =  false, fly =  false) -> void :
	if on == _net_down:
		return
	_net_down = on
	if on:
		_on_went_down()
	elif seat != null:
		_on_sat_up()
	elif lying:
		_on_laid_prone(root)
	else:
		_on_recovered(root)
		if fly and role == Role.LOCAL:
			fly_ctrl.set_flying(true)
		if _dead_seen:
			_recover_k = 1.0


func is_down_awake() -> bool:
	if net_body():
		return _net_down and _net_awake
	return (ragdoll_ctrl != null and ragdoll_ctrl.state == RagdollController.State.DYNAMIC
		and not ragdoll_ctrl.dead)


func request_getup() -> void :
	if is_down():
		_want_getup()


func _fall_loose(fallen: float) -> void :
	if net_body() or (RagdollController.steady and not is_dead()):
		_air_top = - INF
		return
	var g =  float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	var want =  Vector3(velocity.x, - sqrt(2.0 * g * fallen), velocity.z)
	ragdoll_ctrl.knock_down()
	var shift =  want - (ragdoll.center_of_mass()[1] as Vector3)
	for part in ragdoll.attached_parts():
		var b =  ragdoll.bodies[part] as DollPart
		b.linear_velocity += shift
	_air_top = - INF


func try_shove() -> bool:
	if ChokeHold.choking(self):
		return ChokeHold.push_off(self)
	if seat != null or is_down() or not (weapon is FPFists):
		return false
	return (weapon as FPFists).try_shove()


func try_choke() -> bool:
	return ChokeHold.choking(self) and ChokeHold.let_go(self)



func knock_down() -> void :
	if not RoomRules.can(self, "ragdoll"):
		_show_hint("无权限")
		return
	if ChokeHold.busy(self):
		return
	if net_body():
		_knock_pending = NetCmd.KNOCK_DOWN
		return
	ragdoll_ctrl.knock_down()



func knock_out() -> void :
	if not RoomRules.can(self, "ragdoll"):
		_show_hint("无权限")
		return
	if ChokeHold.busy(self):
		return
	if net_body():
		_knock_pending = NetCmd.KNOCK_OUT
		return
	ragdoll_ctrl.knock_out(KNOCK_OUT_TIME)


func ragdoll_state() -> String:
	return ragdoll_ctrl.state_name() if ragdoll_ctrl != null else "-"


func _down_view_begin() -> void :
	if role != Role.LOCAL or camera == null:
		return
	_cam_from = _cam_last
	_down_k = 0.0


func _up_view_begin(match_view: bool) -> void :
	_tick_snap = true
	if role != Role.LOCAL or camera == null:
		return
	_cam_from = _cam_last
	_up_fresh = true
	if match_view and GameSettings.fp_ragdoll and head_on():
		var fwd =  - _down_basis.z
		if Vector2(fwd.x, fwd.z).length() > 0.05:
			yaw = atan2( - fwd.x, - fwd.z)
		pitch = clampf(asin(clampf(fwd.y, -1.0, 1.0)), - PITCH_LIMIT, PITCH_LIMIT)


func _on_went_down() -> void :
	climb_ctrl.cancel()
	_down_view_begin()
	var danced =  dance.active() and dance.redraw
	if dance.active():
		_end_dance(false, false)
	if seat != null:
		_parts_loose = true
		_set_part_layer(1)
		seat.on_down()
	elif _bail_v != Vector3.ZERO:
		velocity = _bail_v
		_bail_v = Vector3.ZERO
		_carry_flight()
	elif flying or sliding:
		_carry_flight()
	else:
		_real_gravity_velocity()
	_anim_sm.end_hard_land()


	if prone != Prone.NONE or not _tilt.is_zero_approx() or sliding or _carry_air:
		prone_ctrl.reset_stance()

	_shape.set_deferred("disabled", true)
	refresh_fp_hidden()
	if weapon == null:
		return
	toss.stop(self)
	if weapon != null and hand_hold != null and hand_hold.take(weapon):
		_redraw = false
		_switch_to = -1
		return
	if weapon == null:
		return


	_redraw = (_redraw and seat != null) or weapon.equipped or _switch_to >= 0 or _grab_redraw or danced
	_grab_redraw = false
	weapon.stow_now()
	if _switch_to >= 0:
		_previous = weapon
		weapon = weapons[_switch_to]
		_switch_to = -1
		weapon.stow_now()


func _carry_flight() -> void :
	var shift =  velocity - (ragdoll.center_of_mass()[1] as Vector3)
	for part in ragdoll.bodies:
		if ragdoll.is_dynamic(part) and not ragdoll.free_parts.has(part):
			(ragdoll.bodies[part] as DollPart).linear_velocity += shift


func _real_gravity_velocity() -> void :
	if is_on_floor() or swimming:
		return
	var g =  float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	var want =  _vy * sqrt(g / G_UP)
	if _vy <= 0.0:
		var fallen =  maxf(0.0, _air_top - global_position.y) if _air_top > - INF else 0.0
		want = - sqrt(2.0 * g * fallen)
	var shift =  want - _vy
	for part in ragdoll.attached_parts():
		var b =  ragdoll.bodies[part] as DollPart
		if ragdoll.is_dynamic(part):
			b.linear_velocity.y += shift


func _can_lie_at(root: Transform3D) -> bool:
	var origin =  root.origin + Vector3(0.0, AVATAR_BASE_DROP, 0.0)
	var body_yaw =  root.basis.get_euler().y - PI
	var g =  prone_ctrl.ground_under(origin, body_yaw)
	var tilt: Vector2 = g.tilt if g.hit else Vector2.ZERO
	if too_steep(tilt):
		_show_hint("坡度过大，无法趴下")
		return false
	if not prone_ctrl.fits(origin, body_yaw, tilt):
		_show_hint("此处无法趴下")
		return false
	return true


func _on_laid_prone(root: Transform3D) -> void :
	global_position = root.origin + Vector3(0.0, AVATAR_BASE_DROP, 0.0)
	_recover_yaw = root.basis.get_euler().y
	_body_yaw = _recover_yaw - PI
	yaw = _body_yaw
	velocity = Vector3.ZERO
	_vy = 0.0
	crouching = false
	prone = Prone.LYING
	var g =  prone_ctrl.ground_under(global_position, _body_yaw)
	_ground_tilt = _clamp_tilt(g.tilt) if g.hit else Vector2.ZERO
	_tilt = _ground_tilt
	_tilt_want = _ground_tilt
	prone_ctrl.air = 0.0
	prone_ctrl.cut = INF
	prone_ctrl.pending_shift = Vector3.ZERO
	_set_shape(Shape.PRONE)
	_shape.set_deferred("disabled", false)
	_anim_sm.enter_lying(RagdollController.PRONE_CLIP)
	_pose_avatar(_body_yaw)
	if avatar.arm_ik != null:
		avatar.arm_ik.active = true
	if avatar.head_look != null:
		avatar.head_look.anchor = 1.0
		avatar.head_look.weight = 0.0
	_recover_k = 0.0
	_recover_turn = true
	_up_view_begin(false)
	if hand_hold != null and hand_hold.active():
		hand_hold.end(true)
	if _redraw and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
	_redraw = false
	refresh_fp_hidden()






func _on_swam(root: Transform3D) -> void :
	_on_recovered(root)
	swim_ctrl.update(0.0)
	swim_ctrl.set_swimming(true)


func _on_took_off(root: Transform3D) -> void :
	_on_recovered(root)
	fly_ctrl.set_flying(true)


func _on_recovered(root: Transform3D) -> void :
	global_position = root.origin + Vector3(0.0, AVATAR_BASE_DROP, 0.0)
	var in_car =  _vehicle_overlap(global_position)
	if in_car != null:
		var spot =  in_car.exit_spot(in_car.nearest_seat(global_position), self)
		if not spot.is_empty():
			global_position = spot["at"]
			root.origin = global_position - Vector3(0.0, AVATAR_BASE_DROP, 0.0)
	_recover_yaw = root.basis.get_euler().y
	avatar.transform = Transform3D(Basis(Vector3.UP, _recover_yaw), Vector3(0.0, - AVATAR_BASE_DROP, 0.0))
	velocity = Vector3.ZERO
	_vy = 0.0
	if in_car != null:
		_shape_on_in = SHAPE_SETTLE_TICKS
	else:
		_shape.set_deferred("disabled", false)
	if avatar.arm_ik != null:
		avatar.arm_ik.active = true
	_recover_k = 0.0
	_up_view_begin(true)
	if avatar.head_look != null:
		avatar.head_look.weight = 0.0
	if hand_hold != null and hand_hold.active():
		hand_hold.end(true)
	if _redraw and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
	_redraw = false
	refresh_fp_hidden()


func in_vehicle() -> bool:
	return seat != null


func enter_vehicle(v: Vehicle, seat_name: String) -> bool:
	if seat != null or is_down() or flying or bleeding.dead or zombie or v == null or not v.seat_free(seat_name):
		return false
	if not is_on_floor():
		return false
	grab.release()
	haul.stop(false)
	carry_ctrl.stop()
	pickup.stop()
	car_door.stop(self)
	reach.stop(avatar.arm_ik)
	toss.stop(self)
	if prone != Prone.NONE or crouching or sliding:
		prone_ctrl.reset_stance()
	if sliding:
		slide_ctrl.end()
	velocity = Vector3.ZERO
	_vy = 0.0
	_shape.set_deferred("disabled", true)
	if impacts != null and impacts.sensor != null:
		impacts.sensor.set_deferred("monitoring", false)
	vehicle_stow()
	_tail_t = 0.0
	seat = PlayerSeat.new(self, v, seat_name)
	ragdoll_ctrl.set_seated(true)
	seat._sent()
	ModScripts.body_event("enter_vehicle", self, {"vehicle": v.get_instance_id(), "seat": seat_name})
	return true


func net_enter_vehicle(v: Vehicle, seat_name: String) -> void :
	if seat != null:
		leave_vehicle_now(true)
	grab.release()
	haul.stop(false)
	carry_ctrl.stop()
	pickup.stop()
	car_door.stop(self)
	reach.stop(avatar.arm_ik)
	toss.stop(self)
	if prone != Prone.NONE or crouching or sliding:
		prone_ctrl.reset_stance()
	velocity = Vector3.ZERO
	_vy = 0.0
	_shape.set_deferred("disabled", true)
	_shape_on_in = 0
	if impacts != null and impacts.sensor != null:
		impacts.sensor.set_deferred("monitoring", false)
	vehicle_stow()
	_tail_t = 0.0
	seat = PlayerSeat.new(self, v, seat_name, true)
	ragdoll_ctrl.set_seated(true)


func net_leave_vehicle(at: Vector3) -> void :
	if seat == null:
		return
	var down =  is_down()
	leave_vehicle_now(true)
	global_position = at
	velocity = Vector3.ZERO
	_vy = 0.0
	_body_yaw = yaw
	if not down:
		_pose_avatar(_body_yaw)
	_shape_on_in = SHAPE_SETTLE_TICKS
	if _redraw and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
	_redraw = false


func vehicle_stow() -> void :
	if weapon == null:
		return
	if weapon.equipped or _switch_to >= 0:
		_redraw = true
	weapon.stow_now()
	_switch_to = -1


func anim_idle() -> void :
	_anim_sm.update(1.0 / 60.0, 0.0, true, false, 0.0, false, 0.0)


func car_tail(f: Dictionary, dur: float) -> void :
	avatar.car_transit.frame = f
	avatar.car_transit.weight = 1.0
	_tail_t = dur
	_tail_len = dur
	_tail_eye_n = TAIL_EYE_FRAMES


func seat_switched() -> void :
	_seat_weapon()
	if seat != null and not seat.driver() and seat.phase == PlayerSeat.Phase.SEATED and _redraw and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
		_redraw = false


func _seat_weapon() -> void :
	if seat == null or weapon == null:
		return
	if seat.driver() and not (weapon.equipped and PlayerSeat.drive_hold(weapon, self)):
		if weapon.equipped or _switch_to >= 0:
			_redraw = true
		weapon.stow_now()
		_switch_to = -1


func leave_vehicle_now(quiet =  false) -> void :
	if seat == null:
		return
	if camera != null:
		_tail_eye = camera.global_position
	var s =  seat
	seat = null
	s.off_seat()
	ragdoll.carrier = null
	ragdoll_ctrl.set_seated(false)
	ModScripts.body_event("exit_vehicle", self, {"vehicle": s.car.get_instance_id() if is_instance_valid(s.car) else null})
	if s.alive():
		s.car.vacate(s.seat)
	avatar.seat_pose.on = false
	avatar.seat_pose.snap(false)
	avatar.car_transit.weight = 0.0
	if avatar.arm_ik != null:
		avatar.arm_ik.arm_weight = 0.0
		avatar.arm_ik.body_twist = 0.0
	if impacts != null and impacts.sensor != null:
		impacts.sensor.set_deferred("monitoring", true)
	refresh_fp_hidden()
	if not quiet and not s.follower and Net.is_host():
		NetVehicles.seat_left(self, s.car, global_position, NetVehicles.LEFT_PLAIN, Vector3.ZERO)


func finish_vehicle_exit(at: Vector3, bail: bool, face =  NAN) -> void :
	if seat == null:
		return
	var car =  seat.car
	var car_v =  car.linear_velocity if seat.alive() else Vector3.ZERO
	leave_vehicle_now(true)
	global_position = at
	_tick_snap = true
	if Net.is_host():
		NetVehicles.seat_left(self, car, at, NetVehicles.LEFT_BAIL if bail else NetVehicles.LEFT_EXIT, car_v)
	velocity = Vector3.ZERO
	_vy = 0.0
	_body_yaw = yaw
	_exit_turn = false
	if not is_nan(face) and not bail:
		_body_yaw = face
		_exit_turn = true
		_exit_turn_v = 0.0
		_set_slide_twist(angle_difference(face, yaw))
	_pose_avatar(_body_yaw)
	_shape_on_in = SHAPE_SETTLE_TICKS
	if _redraw and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
	_redraw = false
	if bail:
		_bail_v = car_v
		ragdoll_ctrl.knock_down()


func vehicle_jump(v: Vector3, at: Vector3) -> void :
	if seat == null:
		return
	var drawn =  avatar.global_transform
	var car =  seat.car
	leave_vehicle_now(true)
	global_position = at
	if Net.is_host():
		NetVehicles.seat_left(self, car, at, NetVehicles.LEFT_JUMP, v)
	avatar.global_transform = drawn
	velocity = Vector3.ZERO
	_vy = 0.0
	_body_yaw = yaw
	_shape_on_in = SHAPE_SETTLE_TICKS
	if _redraw and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
	_redraw = false
	_bail_v = v
	ragdoll_ctrl.knock_down()


func vehicle_crash(before: Vector3, dv: Vector3) -> void :
	if seat == null:
		return
	shake.add(clampf(dv.length() / 14.0, 0.03, ViewShake.MAX))
	if net_body():
		return
	if dv.length() < VEHICLE_KNOCK_DV or not RoomRules.can(self, "ragdoll") or is_down():
		return
	ragdoll_ctrl.knock_down()
	if seat != null and is_down():
		seat.throw_body(before)


func _physics_seated_down(dt: float) -> void :
	velocity = Vector3.ZERO
	_vy = 0.0
	_tick_stamina(dt, 0.0, false, true)
	seat.physics_down(dt)
	if seat != null and not net_body() and _cmd.has(NetCmd.GETUP):
		ragdoll_ctrl.request_getup()


func _on_sat_up() -> void :
	_parts_loose = false
	_set_part_layer(HITBOX_LAYER)
	if seat != null:
		seat.off_seat()
	if avatar.arm_ik != null:
		avatar.arm_ik.active = true
	if avatar.head_look != null:
		avatar.head_look.weight = 1.0
	if seat != null and not seat.driver() and _redraw and weapon != null and weapon.can_draw() and can_hold(weapon):
		weapon.equipped = true
		_redraw = false
	refresh_fp_hidden()


func _vehicle_overlap(at: Vector3) -> Vehicle:
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = _capsule
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = 1
	q.exclude = self_rids()
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if hit.collider is Vehicle:
			return hit.collider as Vehicle
	return null
