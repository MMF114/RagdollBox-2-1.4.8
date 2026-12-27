


















class_name FPItem
extends Node3D



const EQUIP_TIME =  0.28
const PART_KEY_DT =  1.0 / 60.0




const REACH_LIMIT =  0.97
const RELIEF_MAX =  0.2
const RELIEF_RATE =  10.0
const GRIP_FOLLOW_FROM =  0.97
const GRIP_MISS_FROM =  0.002
const GRIP_MISS_FULL =  0.008
const SUPPORT_TURN_MAX =  deg_to_rad(30.0)
const GRIP_GAIN =  0.5
const GRIP_SLACK =  0.97
const GRIP_RELEASE =  12.0
const GRIP_RELIEF_MAX =  0.45
const GRIP_OWN =  0.001
const GRIP_HAND_FROM =  0.995

const HOLD_PITCH_MIN =  deg_to_rad(-89.0)
const POSTURE_FROM =  deg_to_rad(45.0)
const POSTURE_FULL =  deg_to_rad(70.0)
const POSTURE_ADS_FROM =  deg_to_rad(45.0)
const POSTURE_ADS_FULL =  deg_to_rad(70.0)
const SINK_FROM =  deg_to_rad(0.0)
const SINK_FULL =  deg_to_rad(35.0)
const SINK_MAX =  0.35
const POLE_DOWN_FOLLOW =  0.4
const BUILTIN_HOLDS =  {}
static var HOLDS: Dictionary = BUILTIN_HOLDS.duplicate(true)

var def: WeaponDef
var build =  ""
var player: Player
var _body_skel: Skeleton3D
var _body_mount: WeaponCarry
var _body_frame =  -1
var ik: SkeletonModifier3D
var _socket_in_hand =  Transform3D.IDENTITY
var _socket_known =  false


var trigger: bool = false
var clip_serial =  0
var ads: bool = false


var equipped: bool = true:
	set(on):
		if on == equipped:
			return
		equipped = on
		if _grab_k() >= 0.0:
			return
		if on:
			_sound("draw")
		elif _equip_k > 0.0:
			_sound("holster")


var clip: String = ""
var clip_t: float = 0.0

var clip_paused: bool = false

var equip_paused: bool = false
var draw_cap: float = 1.0


var weapon: Node3D
var motion: WeaponMotion


var aim_point =  Vector3.ZERO
var aim_valid =  false

const CLIP_CUT_FADE =  0.22

var held_down =  false
var _rehold_k =  1.0
var _equip_k =  0.0
var _cut_clip =  ""
var _cut_t =  0.0
var _cut_k =  0.0
var _next_event =  0
var _relief =  Vector3.ZERO
var _posture =  Vector3.ZERO
var _reach_relief =  Vector3.ZERO
var _pivot_author =  Vector3.ZERO

var _wrist_in_socket: Array[Vector3] = []
var _shoulder_author: Array[Vector3] = []
var _body_author: Transform3D


var _hand_offset: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _free_nodes =  {}
var _free_of: Node3D
var grip_shift =  Transform3D.IDENTITY
var _grip_skel: Skeleton3D
var _grip_frame =  -1
var _hand_space: Array[float] = [0.0, 0.0]
var _grip_relief =  Vector3.ZERO
var _grip_basis =  Basis.IDENTITY
var _grip_dt =  0.0
var _grip_sock: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _grip_on: Array[float] = [0.0, 0.0]


func setup(item_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	def = item_def
	player = owner_player
	ik = arm_ik
	motion = WeaponMotion.new(def.id)
	name = "%s_%s" % [get_script().get_global_name(), def.id]


	top_level = true

	var rig =  WeaponDef.rig()
	for key in WeaponDef.HAND_KEYS:
		var arm: Dictionary = rig.arms[key]
		_wrist_in_socket.append(WeaponDef.vec(arm.wrist_in_socket))
		_shoulder_author.append(WeaponDef.vec(arm.shoulder))
	_pivot_author = (_shoulder_author[0] + _shoulder_author[1]) * 0.5
	_body_author = Transform3D(Basis.IDENTITY, WeaponDef.vec(rig.anchors.body_frame_origin))
	if self is FPWeapon and player != null and player.avatar != null and player.avatar.skeleton != null:
		_grip_skel = player.avatar.skeleton
		_grip_skel.skeleton_updated.connect(_follow_grip)




func update(_dt: float, _eye: Vector3, _view_pitch: float, _yaw: float, _body: Transform3D) -> void :
	pass




func perm_for(_button: int) -> String:
	return ""


func toggle_equip() -> void :
	equipped = not equipped
	if not equipped and clip != "":
		clip = ""


func put_away() -> void :
	trigger = false
	ads = false
	equipped = false





func stow_now() -> void :
	trigger = false
	ads = false
	_equip_k = 0.0
	equipped = false
	clip = ""
	_cut_k = 0.0
	held_down = false
	_rehold_k = 1.0



func is_stowed() -> bool:
	return not equipped and _equip_k <= 0.0


func in_hand() -> bool:
	return _equip_k > maxf(_grab_k(), 0.0)


func hand_seat() -> Transform3D:
	return (_rest_hand(0) * _hand_offset[0]).affine_inverse()


func hold_down() -> void :
	trigger = false
	ads = false
	clip = ""
	_cut_k = 0.0
	if not equipped:
		equipped = true
	_equip_k = 1.0
	_rehold_k = 1.0
	held_down = true


func update_held_down(at: Transform3D) -> void :
	trigger = false
	ads = false
	clip = ""
	visible = true
	aim_valid = false
	set_carried(false)
	global_transform = at
	_held_pose()


func _held_pose() -> void :
	pass


func end_held_down(rehold: bool) -> void :
	held_down = false
	_rehold_k = 0.0 if rehold else 1.0


func reholding() -> bool:
	return _rehold_k < 1.0


func _rehold_u() -> float:
	var x =  clampf(_rehold_k, 0.0, 1.0)
	return x * x * x * (10.0 + x * (-15.0 + 6.0 * x))


func _rehold_time() -> float:
	return EQUIP_TIME


func _rehold_support() -> float:
	return 0.5


func _rehold(dt: float, g: Transform3D) -> Transform3D:
	if _rehold_k >= 1.0 or ik == null:
		return g
	_rehold_k = minf(1.0, _rehold_k + dt * _handling() / maxf(_rehold_time(), 0.01))
	var u =  _rehold_u()
	var seat =  hand_seat()
	var out: Transform3D = (ik.animated_socket(0) * seat).interpolate_with(g, u)
	ik.hand_sockets[0] = out * seat.affine_inverse()
	var pole: Vector3 = ik.animated_pole(0).lerp(ik.pole_dirs[0], u)
	if pole.length_squared() > 1e-06:
		ik.pole_dirs[0] = pole.normalized()
	ik.arm_weight = 1.0
	ik.arm_weights[0] = 1.0
	ik.arm_weights[1] *= smoothstep(_rehold_support(), 1.0, u)
	ik.twist_weight *= u
	return out



func equip_progress() -> float:
	return _equip_k


func _follow_body(mount: WeaponCarry) -> void :
	_body_mount = mount
	_body_frame = Engine.get_process_frames()
	var sk: Skeleton3D = player.avatar.skeleton if player != null and player.avatar != null else null
	if sk == null or sk == _body_skel:
		return
	if is_instance_valid(_body_skel) and _body_skel.skeleton_updated.is_connected(_on_body_posed):
		_body_skel.skeleton_updated.disconnect(_on_body_posed)
	_body_skel = sk
	sk.skeleton_updated.connect(_on_body_posed)


func _on_body_posed() -> void :
	if _body_mount == null or _body_frame != Engine.get_process_frames() or top_level or not is_inside_tree():
		return
	if player == null or player.avatar == null or player.avatar.skeleton != _body_skel:
		return
	global_transform = _body_mount.mount(_body_mount.frame(player.avatar))















func set_carried(on_body: bool) -> void :
	var want =  not on_body
	if top_level == want:
		return
	var g =  global_transform
	top_level = want
	global_transform = g





func follow_loose_hand() -> void :
	if player == null or player.role == Player.Role.LOCAL or ik == null or player.ragdoll == null\
	or player.ragdoll_ctrl == null or self is FPFists:
		return
	var part: String = ArmIK.CHAINS[0].part
	var rd =  player.ragdoll
	if not rd.bodies.has(part):
		return
	var hand =  rd.part_transform(part)
	if not rd.is_any_dynamic():
		_socket_in_hand = hand.affine_inverse() * ik.hand_sockets[0]
		_socket_known = true
		return
	if not _socket_known:
		return
	var socket =  hand * _socket_in_hand
	global_transform = socket * ik.hand_sockets[0].affine_inverse() * global_transform


func update_stowed() -> void :
	visible = false
	aim_valid = false
	set_carried(false)


func reload() -> void :
	pass



func can_draw() -> bool:
	return true



func reborn() -> void :
	motion = WeaponMotion.new(def.id)
	_relief = Vector3.ZERO
	_reach_relief = Vector3.ZERO


func restock() -> void :
	pass


func is_reloading() -> bool:
	return false


func view_kick() -> Vector3:
	return Vector3.ZERO



func look_sensitivity() -> float:
	return 1.0



func current_spread() -> float:
	return 0.0


func spread_extents() -> Vector4:
	var s =  current_spread()
	return Vector4(s, s, s, s)


func shot_count() -> int:
	return 0



func hud_text() -> String:
	return Loadout.display_name(def.id)



func shows_crosshair() -> bool:
	return aim_valid


func hold_pitch(view_pitch: float) -> float:
	var lo =  player.hold_pitch_floor() if player != null else HOLD_PITCH_MIN
	var own: Variant = hold_value("pitch_min", null)
	if own != null:
		lo = maxf(lo, deg_to_rad(float(own)))
	return clampf(view_pitch, lo, Player.PITCH_LIMIT)


func hold_value(key: String, fallback: Variant) -> Variant:
	if def == null:
		return fallback
	if HOLDS.is_empty():
		return fallback
	var row: Dictionary = HOLDS.get(def.id, BUILTIN_HOLDS)
	return row.get(key, fallback)


func _hold_deg(key: String, fallback: float) -> float:
	var v: Variant = hold_value(key, null)
	return deg_to_rad(float(v)) if v != null else fallback


func refeel(_rebuild_scope =  false) -> void :
	if motion != null and def != null:
		motion.retune(def.id, 1.0)






func _tick_equip(dt: float) -> void :
	var was =  _equip_k
	if not equip_paused:
		_equip_k = move_toward(_equip_k, 1.0 if equipped else 0.0, 
			dt * _handling() / (_draw_time() if equipped else _holster_time()))
		if equipped and _equip_k > draw_cap:
			_equip_k = maxf(minf(was, _equip_k), draw_cap)
	visible = _equip_k > 0.0 or _carried()
	_cut_k = move_toward(_cut_k, 0.0, dt / CLIP_CUT_FADE)
	ik.arm_weights[0] = 1.0
	ik.arm_weights[1] = 1.0
	var grab =  _grab_k()
	if grab >= 0.0:
		if was < grab and _equip_k >= grab:
			_sound("draw")
		elif was > grab and _equip_k <= grab:
			_sound("holster")


func _handling() -> float:
	return player.handling_rate() if player != null else 1.0


func _draw_time() -> float:
	return float(motion.h.get("draw_time", EQUIP_TIME)) if motion != null else EQUIP_TIME


func _holster_time() -> float:
	return float(motion.h.get("holster_time", EQUIP_TIME)) if motion != null else EQUIP_TIME



func _carried() -> bool:
	return false





func _grab_k() -> float:
	return -1.0


func _play(clip_name: String) -> void :
	if not def.has_clip(clip_name):
		push_warning("%s: %s has no clip %s" % [get_script().get_global_name(), def.id, clip_name])
		return
	clip = clip_name
	clip_t = 0.0
	_next_event = 0
	clip_serial = (clip_serial + 1) & 255


func play_remote(clip_name: String) -> void :
	_play(clip_name)


func tick_offscreen(_dt: float) -> void :
	pass


func _tick_clip(dt: float) -> void :
	_pose_free()
	if clip == "" or clip_paused:
		return
	var dur =  def.clip_duration(clip)
	clip_t = minf(dur, clip_t + dt * _handling())

	var events =  def.clip_events(clip)
	while _next_event < events.size() and float(events[_next_event].t) <= clip_t + 1e-06:
		_on_event(events[_next_event])
		_next_event += 1
	if clip_t >= dur:
		_on_clip_end()


func _poses_own_parts() -> bool:
	return false


func _own_sound(key: String, fallback: Dictionary) -> String:
	if def == null:
		return str(fallback.get(key, ""))
	var mod: Dictionary = FPWeapon.SOUNDS.get(def.id, {})
	if mod.has(key):
		return str(mod[key])
	var side: Dictionary = def.sidecar.get("sounds", {})
	return str(side.get(key, fallback.get(key, "")))


func _pose_free() -> void :
	if def == null or weapon == null or def.free_parts.is_empty() or _poses_own_parts():
		return
	if _free_of != weapon:
		_free_of = weapon
		_free_nodes.clear()
		for key in def.free_parts:
			var n =  weapon.get_node_or_null(NodePath(key)) as Node3D
			if n != null:
				_free_nodes[key] = n
	for key: String in _free_nodes:
		var n: Node3D = _free_nodes[key]
		if not is_instance_valid(n):
			continue
		n.transform = def.sample(clip, key, clip_t)





func _seek(t: float) -> void :
	if clip == "":
		return
	clip_t = clampf(t, 0.0, def.clip_duration(clip))
	var events =  def.clip_events(clip)
	_next_event = 0
	while _next_event < events.size() and float(events[_next_event].t) <= clip_t + 1e-06:
		_next_event += 1



func _on_event(_ev: Dictionary) -> void :
	pass



func _on_clip_end() -> void :
	clip = ""


func inspect() -> void :
	pass


func is_inspecting() -> bool:
	return clip == "inspect"


func cancel_inspect() -> void :
	if is_inspecting():
		_cancel_clip()


func _cancel_clip() -> void :
	if clip == "":
		return
	_cut_clip = clip
	_cut_t = clip_t
	_cut_k = 1.0
	clip = ""


func stop_clip() -> bool:
	if clip != "":
		_cancel_clip()
	return _cut_k > 0.0


func _over_hand(_i: int) -> Variant:
	return null


func _cut_w() -> float:
	return smoothstep(0.0, 1.0, _cut_k)


func _clip_weapon() -> Transform3D:
	var now =  def.sample(clip, "weapon", clip_t)
	if _cut_k <= 0.0:
		return now
	return now.interpolate_with(def.sample(_cut_clip, "weapon", _cut_t), _cut_w())




static func _holster_drop(e: float) -> Transform3D:
	var down =  1.0 - e
	return Transform3D(Basis(Vector3.RIGHT, -1.1 * down), Vector3(0.0, -0.45 * down, 0.12 * down))



func _rest_hand(i: int) -> Transform3D:
	return def.rest["weapon"].affine_inverse() * def.rest.get("IK_Hand_" + WeaponDef.HAND_KEYS[i], Transform3D.IDENTITY)





func _place_hands(dt: float, hold: Transform3D, body: Transform3D, w_fp: Transform3D) -> void :
	var w_clip =  def.sample(clip, "weapon", clip_t)
	var hands_w: Array[Transform3D] = []
	var hands_b: Array[Transform3D] = []
	var spaces: Array[float] = []


	var hold_clip: String = def.sidecar.get("hold", {}).get("clip", "")
	var pole_clips: Array[String] = []
	var pole_ts: Array[float] = []
	for i in range(2):
		var key: String = WeaponDef.HAND_KEYS[i]
		if clip != "":
			var h =  def.sample(clip, "IK_Hand_" + key, clip_t)
			hands_w.append(w_fp * (w_clip.affine_inverse() * h) * _hand_offset[i])
			hands_b.append(_body_author.affine_inverse() * h)
			spaces.append(def.channel_float(clip, "IK_Hand_%s.space" % key, clip_t))
			pole_clips.append(clip)
			pole_ts.append(clip_t)
		else:
			var s =  def.channel_float(hold_clip, "IK_Hand_%s.space" % key, 0.0)
			hands_w.append(w_fp * _rest_hand(i) * _hand_offset[i])
			hands_b.append(_body_author.affine_inverse() * def.sample(hold_clip, "IK_Hand_" + key, 0.0))
			spaces.append(s)
			pole_clips.append(hold_clip if s > 0.0 else "")
			pole_ts.append(0.0)

	if _cut_k > 0.0:
		var fw =  _cut_w()
		var w_old =  def.sample(_cut_clip, "weapon", _cut_t)
		var w_now =  _clip_weapon()
		for i in range(2):
			var key: String = WeaponDef.HAND_KEYS[i]
			var rel_now =  w_clip.affine_inverse() * def.sample(clip, "IK_Hand_" + key, clip_t) if clip != ""\
			else _rest_hand(i)
			var rel =  rel_now.interpolate_with(w_old.affine_inverse() * def.sample(_cut_clip, "IK_Hand_" + key, _cut_t), fw)
			hands_w[i] = w_fp * rel * _hand_offset[i]
			hands_b[i] = _body_author.affine_inverse() * (w_now * rel)
			spaces[i] = lerpf(spaces[i], def.channel_float(_cut_clip, "IK_Hand_%s.space" % key, _cut_t), fw)

	for i in range(2):
		var over: Variant = _over_hand(i)
		if over is Array:
			var rel_cur =  w_fp.affine_inverse() * hands_w[i] * _hand_offset[i].affine_inverse()
			var rel_over: Transform3D = (over as Array)[0]
			hands_w[i] = w_fp * rel_cur.interpolate_with(rel_over, float((over as Array)[1])) * _hand_offset[i]

	_update_relief(dt, hold, hands_w, spaces)
	for i in range(2):
		hands_w[i].origin += _relief

	for i in range(2):
		var key: String = WeaponDef.HAND_KEYS[i]
		var world =  hold * hands_w[i]
		if spaces[i] > 0.001:
			world = world.interpolate_with(body * hands_b[i], spaces[i])
		ik.hand_sockets[i] = world





		var pole =  def.sample(pole_clips[i], "IK_Pole_" + key, pole_ts[i])
		if _cut_k > 0.0:
			pole.origin = pole.origin.lerp(def.sample(_cut_clip, "IK_Pole_" + key, _cut_t).origin, _cut_w())
		var pole_fp =  pole.origin - _shoulder_author[i]
		var elbow: Variant = hold_value("elbow_r" if i == 0 else "elbow_l", null)
		if elbow is Vector3:
			pole_fp += elbow as Vector3
		ik.pole_dirs[i] = (_pole_basis(hold) * pole_fp).lerp(body.basis * pole_fp, spaces[i])
	_hand_space[0] = spaces[0]
	_hand_space[1] = spaces[1]
	_grip_basis = hold.basis
	_grip_dt = dt
	_grip_frame = Engine.get_process_frames()
	_own_grip()


func _own_grip() -> void :
	_grip_sock[0] = ik.hand_sockets[0]
	_grip_sock[1] = ik.hand_sockets[1]


func _on_grip(i: int) -> float:
	if _hand_away(i) or _arm_parted(i) or (ik.hand_sockets[i] as Transform3D).origin.distance_to(_grip_sock[i].origin) > GRIP_OWN:
		return 0.0
	return smoothstep(GRIP_HAND_FROM, 1.0, float(ik.arm_weights[i])) * (1.0 - clampf(_hand_space[i], 0.0, 1.0))


func _follow_grip() -> void :
	if _grip_frame != Engine.get_process_frames() or ik == null or not top_level or not is_inside_tree():
		return
	_grip_frame = -1
	_rehand()
	grip_shift = Transform3D.IDENTITY
	var arm_k =  smoothstep(GRIP_FOLLOW_FROM, 1.0, float(ik.arm_weight))
	_grip_on[0] = _on_grip(0)
	_grip_on[1] = _on_grip(1)
	var k =  arm_k * _grip_on[0]
	k *= 1.0 - _from_hand()
	if k <= 0.0:
		_steer_grip(Vector3.ZERO, 0.0, 0.0)
		return
	var want: Transform3D = ik.hand_sockets[0]
	var got: Transform3D = ik.animated_socket(0)
	var lk =  arm_k * _grip_on[1]
	if clip != "":
		lk = 0.0
	var want_l: Transform3D = ik.hand_sockets[1]
	var got_l: Transform3D = ik.animated_socket(1)
	var miss_r =  got.origin - want.origin
	var miss_l =  got_l.origin - want_l.origin
	var wr =  smoothstep(GRIP_MISS_FROM, GRIP_MISS_FULL, miss_r.length()) * k
	var wl =  smoothstep(GRIP_MISS_FROM, GRIP_MISS_FULL, miss_l.length()) * lk
	_steer_grip(miss_r * wr + miss_l * wl, wr + wl, k + lk)
	var g =  global_transform
	if wr > 0.0:
		g = g.interpolate_with(got * want.affine_inverse() * g, wr)
	if wl > 0.0:
		var moved =  g * global_transform.affine_inverse()
		var pivot =  moved * want.origin
		var aim: Vector3 = moved * want_l.origin - pivot
		var real: Vector3 = got_l.origin - pivot
		if aim.length() > 0.05 and real.length() > 0.05:
			var axis =  aim.cross(real)
			if axis.length_squared() > 1e-10:
				var turn =  Basis(axis.normalized(), minf(aim.angle_to(real), SUPPORT_TURN_MAX) * wl)
				g = Transform3D(turn, pivot - turn * pivot) * g
	grip_shift = g * global_transform.affine_inverse()
	global_transform = g


func _from_hand() -> float:
	return 0.0


func _arm_parted(i: int) -> bool:
	if player == null or player.ragdoll == null:
		return false
	for p: String in DollLimbs.ARMS["L" if i == 0 else "R"]:
		if player.ragdoll.half_at.has(p):
			return true
	return false


func _rehand() -> void :
	pass


func _hand_away(i: int) -> bool:
	return player != null and player.reach.active() and player.reach.arm() == i


func _steer_grip(miss: Vector3, w: float, held: float) -> void :
	var steady =  equipped and _equip_k >= 1.0 and not held_down
	if w > 0.0 and steady and clip == "":
		_grip_relief = (_grip_relief + _grip_basis.inverse() * (miss / maxf(held, 0.001)) * GRIP_GAIN).limit_length(GRIP_RELIEF_MAX)
		return
	if w > 0.0 and steady:
		return
	for i in range(2):
		if not steady:
			break
		var sh: Vector3 = ik.shoulder_world[i]
		var reach: float = ik.arm_reach[i]
		if _grip_on[i] <= 0.0 or reach <= 0.0 or sh == Vector3.ZERO:
			continue
		var wrist: Vector3 = ik.hand_sockets[i] as Transform3D * _wrist_in_socket[i]
		if wrist.distance_to(sh) > reach * GRIP_SLACK and (wrist - _grip_basis * _grip_relief).distance_to(sh) > reach * GRIP_SLACK:
			return
	_grip_relief = _grip_relief.lerp(Vector3.ZERO, 1.0 - exp( - GRIP_RELEASE * _grip_dt))






func _update_relief(dt: float, hold: Transform3D, hands_w: Array[Transform3D], spaces: Array[float]) -> void :
	_posture = _posture_shift(hold)
	var lift =  hold.basis * _posture
	var need =  Vector3.ZERO
	var sink =  0.0
	for i in range(2):
		var sh: Vector3 = ik.shoulder_world[i]
		if sh == Vector3.ZERO:
			_relief = _posture + _reach_relief + _grip_relief
			return
		var wrist =  (hold * hands_w[i]) * _wrist_in_socket[i] + lift
		var far: float = ik.arm_reach[i] * float(hold_value("reach", REACH_LIMIT))
		var excess =  wrist.distance_to(sh) - far
		if excess > 0.0:
			need += (sh - wrist).normalized() * excess * (1.0 - spaces[i])
			sink = maxf(sink, _sink_into(wrist - sh, far) * (1.0 - spaces[i]))
	need = need.limit_length(float(hold_value("relief_max", RELIEF_MAX))).lerp(
		Vector3.DOWN * minf(sink, float(hold_value("sink_max", SINK_MAX))), _sink_k(hold))
	need = hold.basis.inverse() * need * _relief_scale()
	_reach_relief = _reach_relief.lerp(need, 1.0 - exp( - RELIEF_RATE * dt))
	_relief = _posture + _reach_relief + _grip_relief


func _relief_scale() -> float:
	return 1.0


func _posture_ads() -> float:
	return 0.0


static func _hold_pitch_of(hold: Transform3D) -> float:
	return asin(clampf( - hold.basis.z.normalized().y, -1.0, 1.0))


static func _yaw_basis(hold: Transform3D) -> Basis:
	var x =  hold.basis.x
	x.y = 0.0
	if x.length_squared() < 1e-08:
		return Basis.IDENTITY
	x = x.normalized()
	return Basis(x, Vector3.UP, x.cross(Vector3.UP))


func _posture_k(pitch: float) -> float:
	var a =  _posture_ads()
	var from =  _hold_deg("posture_from", lerpf(POSTURE_FROM, POSTURE_ADS_FROM, a))
	var full =  _hold_deg("posture_full", lerpf(POSTURE_FULL, POSTURE_ADS_FULL, a))
	return smoothstep(from, maxf(full, from + 0.001), - pitch)


func _posture_shift(hold: Transform3D) -> Vector3:
	var pitch =  _hold_pitch_of(hold)
	if pitch >= 0.0:
		return Vector3.ZERO
	var k =  _posture_k(pitch)
	if k <= 0.0:
		return Vector3.ZERO
	var p =  _pivot_author * k
	var d =  p - Basis(Vector3.RIGHT, pitch) * p
	return hold.basis.inverse() * (_yaw_basis(hold) * d)


func _sink_k(hold: Transform3D) -> float:
	var from =  _hold_deg("sink_from", SINK_FROM)
	return smoothstep(from, maxf(_hold_deg("sink_full", SINK_FULL), from + 0.001), _hold_pitch_of(hold))


static func _sink_into(v: Vector3, far: float) -> float:
	var b =  v.dot(Vector3.DOWN)
	var disc =  b * b - v.length_squared() + far * far
	if disc < 0.0:
		return maxf(0.0, - b)
	return maxf(0.0, - b - sqrt(disc))


func _pole_basis(hold: Transform3D) -> Basis:
	var pitch =  _hold_pitch_of(hold)
	if pitch >= 0.0:
		return hold.basis
	return hold.basis * Basis(Vector3.RIGHT, - pitch * (1.0 - float(hold_value("elbow_follow", POLE_DOWN_FOLLOW))))





func _pose_part(node: Node3D, key: String, fallback: String, home: String, w_clip: Transform3D) -> void :
	if node == null:
		return
	var state =  def.channel_state(clip, key + ".state", clip_t, fallback)
	var t =  _part_t(key + ".state", state) if state == home or state == "hand_L" or state == "hand_R" else clip_t
	var local =  def.sample(clip, key, t)
	match state:
		home:
			node.visible = true
			node.transform = local
		"hand_L", "hand_R":
			var i =  0 if state == "hand_R" else 1
			var h =  def.sample(clip, "IK_Hand_" + WeaponDef.HAND_KEYS[i], t)
			var rel =  h.affine_inverse() * (w_clip * local)
			node.visible = true
			node.global_transform = ik.hand_sockets[i] * rel
		_:
			node.visible = false


func _part_t(channel: String, state: String) -> float:
	for k in def._channel(clip, channel):
		var at =  float(k[0])
		if at > clip_t + 1e-06:
			if str(k[1]) != state and at - clip_t < PART_KEY_DT:
				return minf(clip_t, floorf((at - 0.0001) / PART_KEY_DT) * PART_KEY_DT)
			break
	return clip_t





func _sound(_key: String, _volume_db: float = 0.0) -> void :
	pass



func _clear_owner(n: Node) -> void :
	n.owner = null
	for c in n.get_children():
		_clear_owner(c)




func _world_root() -> Node:
	var tree =  get_tree()
	return tree.current_scene if tree.current_scene != null else tree.root


func _own_drop() -> bool:
	return GroundDrops.own_by(player)




func _drop_copy(src: Node3D, body_name: String, world: Transform3D, velocity: Vector3, body_mass: float) -> RigidBody3D:
	var rb =  LooseBody.from_part(src, _world_root(), body_name, world, velocity, body_mass)
	rb.add_collision_exception_with(player)
	var hands =  player as NpcHands
	var rd: Ragdoll = hands.npc.ragdoll if hands != null and hands.npc != null else player.ragdoll
	if rd != null:
		for part in rd.bodies.values():
			if part is PhysicsBody3D:
				rb.add_collision_exception_with(part)


	WeaponScope.show_to_optics(rb)
	return rb
