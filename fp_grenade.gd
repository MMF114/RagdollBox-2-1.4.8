















class_name FPGrenade
extends FPItem


const COUNT =  3


const LOB_SPEED =  7.0
const LOB_LIFT =  2.0
const RANGE =  300.0
const BLEND =  0.14
const CLAV_FWD =  ["Clav_R.fwd", "Clav_L.fwd"]
const CLAV_UP =  ["Clav_R.up", "Clav_L.up"]
const ARM_W =  ["Arm_R.w", "Arm_L.w"]
const PULLS =  {"throw": "pull_pin", "lob": "pull_pin_lob"}


const SOUNDS =  {
	"pin_pull": "grenade_pin_pull", 
	"release": "grenade_throw", 
	"pouch_grab": "grenade_pouch", 
}

var count =  COUNT

var _body: Node3D
var _spoon: Node3D
var _pin: Node3D

var _throw_kind =  "throw"
var _trigger_was =  false
var _ads_was =  false

var _holster_pending =  false

var _release_now =  false

var _hand =  0
var _in_hand =  Transform3D.IDENTITY
var _pin_prev =  Transform3D.IDENTITY
var _pin_vel =  Vector3.ZERO
var _was_equipped =  false

var _empty =  true
var _driving =  false
var _grab_t =  0.2
var _sink_t =  0.46


func setup(item_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	super.setup(item_def, owner_player, arm_ik)
	count = max_count()
	_build_visual()
	_grab_t = _state_time("draw", "hand_R", _grab_t)
	_sink_t = _state_time("stow", "hidden", _sink_t)
	_hold("idle")
	_equip_k = 0.0
	_was_equipped = false
	_empty = true


func _build_visual() -> void :
	var inst =  def.fp_scene.instantiate()
	weapon = inst.get_node("FP_Root/" + def.root_name) as Node3D
	_clear_owner(weapon)
	weapon.get_parent().remove_child(weapon)
	inst.free()
	add_child(weapon)
	weapon.transform = Transform3D.IDENTITY
	_body = weapon.get_node_or_null("Body")
	_spoon = weapon.get_node_or_null("Spoon")
	_pin = weapon.get_node_or_null("Pin")


func _state_time(clip_name: String, state: String, fallback: float) -> float:
	if not def.has_clip(clip_name):
		return fallback
	for k in def._channel(clip_name, "Grenade.state"):
		if str(k[1]) == state and float(k[0]) > 0.0:
			return float(k[0])
	return fallback





func toggle_equip() -> void :
	if equipped and _pin_out():
		_holster_pending = true
		return
	_holster_pending = false
	equipped = not equipped


func put_away() -> void :
	if _pin_out():
		stow_now()
		return
	trigger = false
	ads = false
	if equipped:
		toggle_equip()



func stow_now() -> void :
	super.stow_now()
	_holster_pending = false
	_trigger_was = false
	_ads_was = false
	_was_equipped = false
	_empty = true
	_hold("idle")
	_release_body()


func update_stowed() -> void :
	_was_equipped = equipped
	_release_body()
	super.update_stowed()


func is_stowed() -> bool:
	return not equipped and _equip_k <= 0.0



func perm_for(_button: int) -> String:
	return "explosives"


func can_draw() -> bool:
	return count > 0


func max_count() -> int:
	return int(ModArms.throw_of(def.id).get("count", COUNT)) if def != null else COUNT


func restock() -> void :
	count = max_count()
	if equipped and _empty and clip in ["throw", "lob"]:
		_begin_draw()


func hud_text() -> String:
	return "%s  %d" % [Loadout.display_name(def.id), count]


func play_remote(clip_name: String) -> void :
	if clip_name == clip and clip_t < 0.25:
		return
	if clip_name == "draw":
		_begin_draw()
		return
	if clip_name in ["pull_pin", "pull_pin_lob", "throw", "lob"]:
		_empty = false
		_equip_k = 1.0
	super.play_remote(clip_name)




func update(dt: float, eye: Vector3, view_pitch: float, yaw: float, body: Transform3D) -> void :
	if def == null:
		return
	dt = minf(dt, 1.0 / 30.0)
	_tick_flow(dt)
	_tick_buttons()
	if not visible:
		aim_valid = false
		_release_body()
		ik.arm_weight = 0.0
		return

	ik.arm_weight = 1.0
	ik.twist_weight = _float("Body.twist_w")
	_apply_body()
	var hold =  Transform3D(Basis.from_euler(Vector3(hold_pitch(view_pitch), yaw, 0.0)), eye)
	var w_clip =  _clip_weapon()
	var hand_r =  w_clip * (def.sample(clip, "weapon", clip_t).affine_inverse() * def.sample(clip, "IK_Hand_R", clip_t)).origin
	var w_fp =  motion.update(dt, player, view_pitch, yaw, 0.0, clip != "idle", false, hand_r) * w_clip

	_place_hands(dt, hold, body, w_fp)
	for i in 2:
		ik.arm_weights[i] = clampf(_float(ARM_W[i], 1.0), 0.0, 1.0)
	w_fp.origin += _relief
	global_transform = hold * w_fp
	_pose_parts(dt, def.sample(clip, "weapon", clip_t))
	if _release_now:
		_release_now = false
		_throw()
	_update_aim_point()


func tick_offscreen(dt: float) -> void :
	if def == null:
		return
	_tick_flow(minf(dt, 1.0 / 30.0))




func _tick_flow(dt: float) -> void :
	if clip == "":
		_hold("idle")
	if equipped != _was_equipped:
		_was_equipped = equipped
		if equipped:
			if clip == "stow":
				var back =  clip_t / _sink_t if clip_t < _sink_t else 1.0 + (clip_t - _sink_t) / maxf(_dur("stow") - _sink_t, 0.01)
				var t =  _grab_t + (1.0 - back) * (_dur("draw") - _grab_t) if back <= 1.0 else _grab_t * (2.0 - back)
				_switch("draw", t)
				_empty = false
			elif _empty or _equip_k <= 0.0:
				_begin_draw()
		elif not _empty:
			if clip == "draw":
				if clip_t < _grab_t:
					_switch("stow", lerpf(_dur("stow"), _sink_t, clip_t / maxf(_grab_t, 0.01)))
				else:
					var p =  (clip_t - _grab_t) / maxf(_dur("draw") - _grab_t, 0.01)
					_switch("stow", (1.0 - p) * _sink_t)
			elif clip == "idle":
				_switch("stow", 0.0)
		else:
			_equip_k = 0.0
	_cut_k = move_toward(_cut_k, 0.0, dt / BLEND)
	_tick_clip(dt)
	match clip:
		"draw":
			_equip_k = clip_t / maxf(_dur("draw"), 0.01)
		"stow":
			_equip_k = 1.0 - clip_t / maxf(_dur("stow"), 0.01)
		"idle":
			_equip_k = 0.0 if _empty else 1.0
	visible = (_equip_k > 0.0 and clip != "idle") or (clip == "idle" and not _empty)\
	or (clip in ["pull_pin", "pull_pin_lob", "throw", "lob"] and clip_t < _dur(clip))


func _begin_draw() -> void :
	_empty = false
	_cut_k = 0.0
	_play("draw")
	_equip_k = 0.0


func _switch(clip_name: String, t: float) -> void :
	_cut_clip = clip
	_cut_t = clip_t
	_cut_k = 1.0 if clip != "" and def.has_clip(clip) else 0.0
	_play(clip_name)
	_seek(t)


func _dur(clip_name: String) -> float:
	return def.clip_duration(clip_name) if def.has_clip(clip_name) else 0.0




func _tick_buttons() -> void :
	var left =  trigger and not _trigger_was
	var right =  ads and not _ads_was
	_trigger_was = trigger
	_ads_was = ads
	if player.role == Player.Role.PUPPET:
		return
	if not (left or right) or not equipped or _empty or clip != "idle" or count <= 0:
		return
	_throw_kind = "throw" if left else "lob"
	var pull: String = PULLS[_throw_kind]
	_play(pull if def.has_clip(pull) else "pull_pin")


func _on_clip_end() -> void :
	match clip:
		"draw":
			_hold("idle")
		"stow":
			_empty = true
			_equip_k = 0.0
			_hold("idle")
			_release_body()
		"pull_pin", "pull_pin_lob":


			if player.role != Player.Role.PUPPET and not (trigger if _throw_kind == "throw" else ads):
				_play(_throw_kind)
		"throw", "lob":
			_empty = true
			_equip_k = 0.0
			if _holster_pending:
				_holster_pending = false
				equipped = false
				_was_equipped = false
				_hold("idle")
			elif count > 0 and equipped:
				_begin_draw()
			elif equipped:
				_hold("idle")
				if player.role == Player.Role.LOCAL:
					player.select_previous_weapon()


func _on_event(ev: Dictionary) -> void :
	match ev.type:
		"release":
			_release_now = true
			_sound("release")
		"pin_drop":
			_drop_pin()
			_sound("pin_drop")
		"foley":
			_sound(str(ev.get("name", "")))
		_:
			_sound(ev.type)



func _hold(clip_name: String) -> void :
	_play(clip_name)
	clip_t = def.clip_duration(clip_name)
	_next_event = def.clip_events(clip_name).size()


func _pin_out() -> bool:
	return clip in ["pull_pin", "pull_pin_lob", "throw", "lob"] and not _empty


func _float(channel: String, fallback =  0.0) -> float:
	var a =  def.channel_float(clip, channel, clip_t, fallback)
	if _cut_k <= 0.0 or _cut_clip == "" or not def.has_clip(_cut_clip):
		return a
	return lerpf(a, def.channel_float(_cut_clip, channel, _cut_t, fallback), _cut_w())


func _apply_body() -> void :
	_driving = true
	ik.head_steady = 1.0
	ik.body_hips = _float("Body.hips")
	ik.body_twist = _float("Body.twist")
	ik.body_lean = _float("Body.lean")
	ik.body_side = _float("Body.side")
	for i in 2:
		ik.clav_fwd[i] = _float(CLAV_FWD[i])
		ik.clav_up[i] = _float(CLAV_UP[i])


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
	ik.arm_weights[0] = 1.0
	ik.arm_weights[1] = 1.0







func _pose_parts(dt: float, w_clip: Transform3D) -> void :
	var state =  def.channel_state(clip, "Grenade.state", clip_t, "hand_R")
	var held =  state == "hand_R" or state == "hand_L"
	if held:
		_hand = 0 if state == "hand_R" else 1


	var h =  def.sample(clip, "IK_Hand_" + WeaponDef.HAND_KEYS[_hand], clip_t)
	_in_hand = ik.hand_sockets[_hand] * (h.affine_inverse() * w_clip)
	if held:
		weapon.global_transform = _in_hand
	else:
		weapon.transform = Transform3D.IDENTITY
	for part in [_body, _spoon]:
		if part != null:
			part.visible = held
	_pose_part(_pin, "Pin", "grenade", "grenade", w_clip)

	if _pin != null and dt > 0.0:
		var now =  _pin.global_transform
		_pin_vel = (now.origin - _pin_prev.origin) / dt
		_pin_prev = now



func _throw() -> void :
	if player.role != Player.Role.LOCAL:
		return
	count -= 1
	var forward =  - player.camera.global_basis.z
	var sp =  ModArms.throw_of(def.id)
	var v =  forward * float(sp.get("speed", FragGrenade.THROW_SPEED)) + Vector3.UP * float(sp.get("lift", FragGrenade.THROW_LIFT))
	if clip == "lob":
		v = forward * float(sp.get("lob_speed", LOB_SPEED)) + Vector3.UP * float(sp.get("lob_lift", LOB_LIFT))
	if Net.is_client():
		NetItems.send_throw(self, _in_hand, v)
		return
	NetItems.grenade(FragGrenade.launch(player, _in_hand, v, def.id))



func _drop_pin() -> void :
	var own =  _own_drop()
	if _pin == null or not GroundDrops.wanted(GroundDrops.GRENADE, own):
		return
	var rb =  _drop_copy(_pin, "DroppedPin", _pin_prev, _pin_vel.limit_length(4.0) + player.velocity, 0.02)
	GroundDrops.add(GroundDrops.GRENADE, rb, own)



func _update_aim_point() -> void :
	if player.role != Player.Role.LOCAL:
		aim_valid = false
		return
	var cam =  player.camera
	var from =  cam.global_position
	var to =  from - cam.global_basis.z * RANGE
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = player.self_rids()
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	aim_point = hit.position if not hit.is_empty() else to
	aim_valid = true


func _sound(key: String, volume_db: float = 0.0) -> void :
	var id: String = SOUNDS.get(key, "")
	if id != "":
		Sfx.play_at(self, id, volume_db, "handling")
