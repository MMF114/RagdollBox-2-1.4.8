class_name NpcHands
extends Player

const FAR_UPDATE =  1.0 / 30.0

static var cull_pose =  true
static var lite_pose =  true
const LITE_SHARE =  0.25
var _lite =  false

var _far_acc =  0.0

const AIM_TAU =  0.1
const TWIST_MAX =  deg_to_rad(40.0)
const READY_PITCH =  -0.3
const PITCH_MAX =  deg_to_rad(75.0)

var npc: Npc
var aim_target =  Vector3.INF
var aim_tau =  AIM_TAU
var want_slot =  -1
var pitch_floor =  FPItem.HOLD_PITCH_MIN
var remote_slot =  -1
var remote_ads =  false
var remote_yaw =  0.0
var remote_pitch =  0.0
var _seen_clip =  -1
var _seen_item: FPItem = null
var _up =  true
var view_cam: Camera3D
var _spare: Array[FPItem] = []


func attach(owner_npc: Npc, ids: Array) -> void :
	npc = owner_npc
	name = "Hands"
	role = Player.Role.REMOTE if Net.authority() else Player.Role.PUPPET
	peer = 0
	collision_layer = 0
	collision_mask = 0
	avatar = npc.avatar
	ragdoll = npc.ragdoll
	ragdoll_ctrl = npc.controller
	bleeding = npc.bleeding
	camera = Camera3D.new()
	camera.name = "Eye"
	camera.current = false
	npc.add_child(self)
	add_child(camera)
	hand_hold = HeldWeapon.new(self)
	add_child(hand_hold)
	yaw = npc.yaw
	pitch = READY_PITCH
	var slots =  []
	for i in ids.size():
		slots.append([i + 1, str(ids[i])])
	if not slots.is_empty():
		_arm(slots)
	for w in weapons:
		w.stow_now()
		w.visible = false
	if not weapons.is_empty():
		ragdoll.follow_modifiers = true


func _ready() -> void :
	pass


func _unhandled_input(_event: InputEvent) -> void :
	pass


func _physics_process(_dt: float) -> void :
	if npc == null or bleeding == null:
		return
	bleeding.guard = weapon is FPFists and (weapon as FPFists).blocking()


func _process(dt: float) -> void :
	if npc != null and is_instance_valid(npc) and npc.ragdoll != null and npc.ragdoll.idle:
		return
	var vr: NpcVisualRate = npc.visual if npc != null and is_instance_valid(npc) else null
	if vr != null and vr.throttled:
		if not vr.due:
			vr.carry()
			return
		dt = vr.dt
	_update_hands(dt)
	if vr != null and vr.throttled:
		vr.remember()


func _update_hands(dt: float) -> void :
	if hint_t > 0.0:
		hint_t -= dt
	if npc == null or not is_instance_valid(npc):
		return
	if weapons.is_empty():
		if reach.active() or door_hand.busy():
			avatar.arm_ik.active = false
			if not npc.hands_free():
				reach.stop(avatar.arm_ik)
			else:
				reach.apply(dt, self)
				door_hand.present(self, dt)
		return
	velocity = npc.velocity
	crouching = npc.posture == Npc.Posture.CROUCH or npc.posture == Npc.Posture.SQUAT or npc.posture == Npc.Posture.SLIDE or npc.posture == Npc.Posture.HIDE
	if not npc.hands_free():
		if _up and not (npc.ragdolled() and hand_hold.take(weapon)):
			if not (hand_hold._authority() and hand_hold.on_limbs_changed()):
				_put_away()
		_up = false
		if hand_hold.active() and not npc.ragdolled():
			hand_hold.end(false)
			_put_away()
		for w in weapons:
			if not hand_hold.holds(w):
				w.update_stowed()
		avatar.arm_ik.active = false
		reach.stop(avatar.arm_ik)
		return
	if hand_hold.active():
		hand_hold.end(true)
	_up = true
	if role == Player.Role.PUPPET:
		want_slot = remote_slot
	_follow_want()
	var eye =  avatar.eye_position()
	_steer(dt, eye)
	camera.global_position = eye
	camera.global_rotation = Vector3(pitch, yaw, 0.0)
	if weapon == null or (weapon.is_stowed() and _switch_to < 0):
		avatar.arm_ik.active = false
		for w in weapons:
			w.update_stowed()
		reach.apply(dt, self)
		door_hand.present(self, dt)
		return
	avatar.arm_ik.active = true
	_tick_switch()
	weapon.set_carried(false)
	if GameSettings.npc_far_lod and DollLod.on() and npc.lod_tier != DollLod.Tier.NEAR and not door_hand.busy():
		_far_acc += dt
		if _far_acc < FAR_UPDATE:
			return
		dt = _far_acc
	_far_acc = 0.0
	var mode =  _pose_mode()
	var fw =  weapon as FPWeapon
	if fw != null:
		fw.pose_mode = mode
		fw.lite = _lite
	weapon.update(dt, eye, pitch, yaw, avatar.body_frame(_frame_yaw()))
	_one_hand_fix(eye, pitch, yaw)
	if mode == FPWeapon.Pose.FULL and not (fw != null and fw.lite_used):
		for w in weapons:
			if w != weapon:
				w.update_stowed()
	reach.apply(dt, self)
	door_hand.present(self, dt)


func _pose_mode() -> int:
	_lite = false
	if not cull_pose or npc.pilot != null or (bodycam != null and bodycam.live()):
		return FPWeapon.Pose.FULL
	var cam =  get_viewport().get_camera_3d()
	if cam == null or cam == camera or cam == view_cam:
		return FPWeapon.Pose.FULL
	var c =  avatar.global_position + Vector3.UP
	for pl in cam.get_frustum():
		if (pl as Plane).distance_to(c) > NpcVisualRate.RADIUS:
			_lite = lite_pose and Net.is_client()
			if npc.brain != null and npc.brain.mode == NpcBrain.Mode.COMBAT:
				return FPWeapon.Pose.UNSEEN
			return FPWeapon.Pose.RIGID
	_lite = lite_pose and Net.is_client() and cam.projection == Camera3D.PROJECTION_PERSPECTIVE\
	and NpcVisualRate.BODY_HEIGHT < LITE_SHARE * cam.global_position.distance_to(c) * 2.0 * tan(deg_to_rad(cam.fov) * 0.5)
	return FPWeapon.Pose.FULL


func _follow_want() -> void :
	if want_slot < 0:
		if weapon != null and weapon.equipped:
			weapon.trigger = false
			weapon.ads = false
			weapon.toggle_equip()
		return
	if want_slot >= weapons.size():
		return
	if weapons[want_slot] == weapon:
		if not weapon.equipped and can_hold(weapon):
			weapon.toggle_equip()
		return
	if _switch_to != want_slot:
		select_weapon(want_slot)


func remote_clip(serial: int, clip_name: String) -> void :
	if weapon == null or _switch_to >= 0:
		return
	if weapon != _seen_item:
		_seen_item = weapon
		_seen_clip = serial
		return
	if serial != _seen_clip:
		_seen_clip = serial
		if clip_name != "" and weapon.equipped:
			weapon.play_remote(clip_name)


func slide_hold() -> bool:
	return npc != null and npc.posture == Npc.Posture.SLIDE


func _frame_yaw() -> float:
	return npc.pilot.yaw if npc.pilot != null and npc.pilot.instant else npc.yaw


func _steer(dt: float, eye: Vector3) -> void :
	if role == Player.Role.PUPPET:
		yaw = remote_yaw
		pitch = remote_pitch
		if weapon != null:
			weapon.ads = remote_ads and weapon.equipped
		return
	if npc.pilot != null:
		var p =  npc.pilot
		if p.aim_at != Vector3.INF:
			var d =  p.aim_at - eye
			var flat =  Vector2(d.x, d.z).length()
			if flat > 0.05:
				yaw = atan2( - d.x, - d.z)
				pitch = clampf(atan2(d.y, flat), - PITCH_MAX, PITCH_MAX)
		else:
			yaw = p.yaw
			pitch = clampf(p.pitch, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
		return
	var want_yaw =  npc.yaw
	var want_pitch =  READY_PITCH
	if aim_target != Vector3.INF:
		var d =  aim_target - eye
		var flat =  Vector2(d.x, d.z).length()
		if flat > 0.05:
			want_yaw = atan2( - d.x, - d.z)
			want_pitch = clampf(atan2(d.y, flat), - PITCH_MAX, PITCH_MAX)
	var off =  clampf(wrapf(want_yaw - npc.yaw, - PI, PI), - TWIST_MAX, TWIST_MAX)
	want_yaw = npc.yaw + off
	var k =  1.0 - exp( - dt / maxf(aim_tau, 0.01))
	yaw = wrapf(yaw + wrapf(want_yaw - yaw, - PI, PI) * k, - PI, PI)
	var limit =  wrapf(yaw - npc.yaw, - PI, PI)
	if absf(limit) > TWIST_MAX + 0.2:
		yaw = wrapf(npc.yaw + signf(limit) * (TWIST_MAX + 0.2), - PI, PI)
	pitch = clampf(pitch + (want_pitch - pitch) * k, - PITCH_MAX, PITCH_MAX)


func _put_away() -> void :
	if weapon == null:
		return
	if hand_hold != null and hand_hold.holds(weapon):
		hand_hold.end(false)
	weapon.stow_now()
	if _switch_to >= 0:
		_previous = weapon
		weapon = weapons[_switch_to]
		_switch_to = -1
		weapon.stow_now()


func take_out(w: FPItem) -> void :
	var i =  weapons.find(w)
	var id: String = w.def.id if i >= 0 and w.def != null else ""
	super.take_out(w)
	if i < 0:
		return
	want_slot = _after_removal(want_slot, i)
	remote_slot = _after_removal(remote_slot, i)
	if npc != null and npc.profile != null and id != "":
		npc.profile.loadout.erase(id)


func refit(ids: Array[String]) -> void :
	npc.profile.loadout = ids
	var items =  npc.profile.items()
	var slots =  []
	for i in items.size():
		slots.append([i + 1, items[i]])
	if npc.visual != null:
		npc.visual._rel.clear()
	rearm(slots, true)
	for w in weapons:
		w.stow_now()
		w.visible = false
	want_slot = -1
	remote_slot = -1
	if not weapons.is_empty():
		npc.ragdoll.follow_modifiers = true


func prepare(ids: Array[String]) -> bool:
	for id in ids:
		if _of_id(weapons, id) == null and _of_id(_spare, id) == null:
			var w =  _build(id)
			if w != null:
				_spare.append(w)
				return true
	return false


func fit(ids: Array[String]) -> void :
	npc.profile.loadout = ids
	dropped_kit.clear()
	toss.stop(self)
	if hand_hold != null:
		hand_hold.end(false)
	var want =  npc.profile.items()
	var had =  current_slots()
	var old: Array[FPItem] = weapons.duplicate()
	old.append_array(_spare)
	_spare.clear()
	weapons.clear()
	weapon_keys.clear()
	weapon = null
	_previous = null
	_switch_to = -1
	_swing_item = null
	_swing_seen = -1
	_seen_act = -1
	_seen_item = null
	_seen_clip = -1
	for i in want.size():
		var w =  _of_id(old, want[i])
		if w != null:
			old.erase(w)
			_renew(w)
		else:
			w = _build(want[i])
		if w == null:
			continue
		weapons.append(w)
		weapon_keys.append(i + 1)
		if weapon == null and not (w is FPFists):
			weapon = w
	if weapon == null and not weapons.is_empty():
		weapon = weapons[0]
	for w in old:
		if w is FPMelee:
			(w as FPMelee)._release_body()
		w.queue_free()
	for w in weapons:
		w.stow_now()
		w.visible = false
	loadout_override = []
	if Net.loadout_text(had) != Net.loadout_text(current_slots()):
		_new_rig()
	if avatar.arm_ik != null:
		avatar.arm_ik.arm_weight = 0.0
		avatar.arm_ik.twist_weight = 0.0
	if npc.visual != null:
		npc.visual._rel.clear()
	want_slot = -1
	remote_slot = -1
	aim_target = Vector3.INF
	aim_tau = AIM_TAU
	pitch_floor = FPItem.HOLD_PITCH_MIN
	_up = true
	_far_acc = 0.0
	stamina.reset()
	melee_guard.reset()
	if vitals != null:
		vitals.reset()
	velocity = Vector3.ZERO
	crouching = false
	hint_t = 0.0
	yaw = npc.yaw
	pitch = READY_PITCH
	if not weapons.is_empty():
		npc.ragdoll.follow_modifiers = true
	arm_serial += 1


func ammo_owner() -> Player:
	if Possession.live() and Possession.current.npc == npc and is_instance_valid(Possession.current.player):
		return Possession.current.player
	return null


func _renew(w: FPItem) -> void :
	w.restock()
	w.reborn()


func _build(id: String) -> FPItem:
	var def =  WeaponDef.load_weapon(id) if avatar.arm_ik != null else null
	if def == null:
		return null
	var w =  Player._item_for(def)
	w.setup(def, self, avatar.arm_ik)
	add_child(w)
	w.stow_now()
	w.visible = false
	return w


func _new_rig() -> void :
	var rig =  get_node_or_null("CarryRig")
	if rig != null:
		rig.name = "CarryRigOld"
		rig.queue_free()
	var fresh =  CarryRig.new()
	fresh.name = "CarryRig"
	fresh.avatar = avatar
	fresh.weapons = weapons
	add_child(fresh)


static func _of_id(list: Array[FPItem], id: String) -> FPItem:
	for w in list:
		if is_instance_valid(w) and w.def != null and w.def.id == id and not Inventory.picked(w):
			return w
	return null


static func _after_removal(slot: int, removed: int) -> int:
	if slot == removed:
		return -1
	return slot - 1 if slot > removed else slot


func draw(slot: int) -> void :
	want_slot = slot


func holster() -> void :
	want_slot = -1


func current_slot() -> int:
	if weapon == null or not weapon.equipped:
		return -1
	return weapons.find(weapon)


func drawn() -> bool:
	return weapon != null and weapon.equipped and weapon.equip_progress() >= 1.0 and _switch_to < 0


func held() -> FPItem:
	return weapon if weapon != null and weapon.equipped else null


func gun() -> FPWeapon:
	return weapon as FPWeapon if drawn() else null


func slot_of(id: String) -> int:
	for i in weapons.size():
		if weapons[i].def != null and weapons[i].def.id == id:
			return i
	return -1


func view_camera() -> Camera3D:
	if bodycam != null and bodycam.live():
		return bodycam.cam
	return view_cam if view_cam != null else camera


func shows_aim() -> bool:
	return npc != null and npc.pilot != null


func hold_pitch_floor() -> float:
	return pitch_floor


func is_down() -> bool:
	return npc == null or not npc.hands_free()


func is_dead() -> bool:
	return bleeding != null and bleeding.dead


func is_sprinting() -> bool:
	return npc != null and npc.running and not npc.gun_up and npc.planar_velocity().length() > Player.SPEED_WALK * 0.6


func weapon_grounded() -> bool:
	return npc != null and npc.on_ground()


func detects_hits() -> bool:
	return Net.authority() and npc != null and ragdoll != null\
	and ( not ragdoll.is_any_dynamic() or npc.controller.reacting() or npc.controller.clutching_only())
