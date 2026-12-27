class_name PlayerSeat
extends RefCounted

enum Phase{ENTER, SEATED, SWITCH, EXIT, CLIMB, WAIT, BAIL, DOOR}

const CLIMB_TIME =  0.8
const BAIL_SPEED =  4.0
const EXIT_CALM =  0.6
const WAIT_MAX =  1.2
const WAIT_GO =  2.5
const PARK_HOLD =  0.2
const ENTER_ABORT =  5.0
const SPIN_ABORT =  1.5
const TAIL =  0.28
const TAIL_NEAR =  0.6
const SPOT_DROP =  0.6
const VIEW_LIMIT =  deg_to_rad(150.0)
const TRANSIT_VIEW =  deg_to_rad(110.0)
const AIM_VIEW =  deg_to_rad(110.0)
const AIM_VIEW_DRIVE =  deg_to_rad(100.0)
const AIM_TWIST =  deg_to_rad(60.0)
const AIM_TWIST_DRIVE =  deg_to_rad(25.0)
const AIM_TWIST_STEER =  deg_to_rad(8.0)
const AIM_TWIST_SHARE =  0.6
const AIM_RATE =  10.0
const CAP_RATE =  4.0
const CHASE_BACK =  6.5
const CHASE_UP =  2.1
const CHASE_LOOK_UP =  1.0
const CHASE_EXTEND =  4.0
const CHASE_PROBE =  0.25
const FACE_RATE =  3.0
const FACE_PITCH =  -0.08
const FACE_LAST =  0.9
const WAKE_SPEED =  0.05
const PIN_MASS =  11.0
const HEADING_MIN =  0.25
const HEADING_RATE =  4.0
const GUARD_SHRINK =  0.035
const GUARD_MIN_MOVE =  0.01
const FL_END_OK =  1
const ZOMBIE_RETRY =  0.8
const PACE_MIN =  0.25
const PACE_FULL =  0.7
const PACE_CYCLE =  0.66
const PACE_REACH =  0.6
const PACE_STANCE_MAX =  0.56
const PACE_STANCE_MIN =  0.25
const PACE_LIFT =  0.11
const PACE_DIP =  0.07
const PACE_GROUND =  0.03
const PACE_AIR =  0.12
const USE_EYE =  0.74
const USE_DOOR_K =  0.35
const USE_DOOR_GROW =  0.03
const USE_AIM =  deg_to_rad(20.0)
const USE_SEAT_UP =  0.16
const ARM_BLEND =  0.22
const REST_BLEND =  0.34
const OUT_BLEND =  0.32
const POSE_FADE =  0.3
const END_FADE =  0.2

var player: Player
var follower =  false
var end_ok =  true
var climb_at =  Vector3.ZERO
var motion_yaw =  0.0
var host_t =  -1.0
var car: Vehicle
var seat =  ""
var phase =  Phase.ENTER
var t =  0.0
var chase =  false
var exit_wanted =  false
var use_wanted =  false
var motion: CarMotion
var _chest_look =  NAN
var _cap =  VIEW_LIMIT
var _aim_tw =  0.0
var _head_tw =  0.0

var _from =  Transform3D.IDENTITY
var _to =  Transform3D.IDENTITY
var _exit_at =  Vector3.ZERO
var _exit_after =  false
var _start_xf =  Transform3D.IDENTITY
var _look_yaw =  0.0
var _look_pitch =  0.0
var _wrote_yaw =  0.0
var _wrote_pitch =  0.0
var _heading =  0.0
var _arm =  -1.0
var _probe: SphereShape3D
var _lights_was =  false
var _pin: Generic6DOFJoint3D
var _pin_rel =  Transform3D.IDENTITY
var _w_before =  Vector3.ZERO
var _was_local =  {}
var _guard_shapes =  {}
var _wait_hint =  false
var _wait_t =  0.0
var _phys_dt =  1.0 / 60.0
var _zombie_t =  0.0
var _from_seat =  ""
var _door_boxes =  {}
var _root_seat =  ""
var _arm_from: Array = []
var _twist_from =  0.0
var _rest_from: Array = []
var _rest_t =  0.0


func _init(p: Player, v: Vehicle, seat_name: String, follow =  false) -> void :
	player = p
	car = v
	seat = seat_name
	follower = follow
	_heading = _yaw_of(car.global_basis)
	var local =  car.global_basis.inverse() * (Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)) * Vector3.FORWARD)
	_look_yaw = atan2( - local.x, - local.z)
	_look_pitch = asin(clampf(local.y, -1.0, 1.0))
	_wrote_yaw = p.yaw
	_wrote_pitch = p.pitch
	car.occupy(seat, p)
	p.ragdoll.carrier = car
	_pose_for(seat)
	_start_xf = p.avatar.global_transform
	t = 0.0
	if follower:
		phase = -1
		return
	motion = CarMotion.enter(car, seat, p.avatar)
	p.avatar.seat_pose.on = false
	p.avatar.seat_pose.snap(false)
	phase = Phase.ENTER
	_fade()


func driver() -> bool:
	return seat == "driver"


func alive() -> bool:
	return is_instance_valid(car) and car.is_inside_tree()


func in_transit() -> bool:
	return phase == Phase.ENTER or phase == Phase.EXIT or phase == Phase.BAIL or moving_inside()


func moving_inside() -> bool:
	return (phase == Phase.SWITCH or phase == Phase.DOOR) and motion != null


func _pose_for(seat_name: String) -> void :
	player.avatar.seat_pose.use(VehicleDef.rear_seat(seat_name))
	player.avatar.seat_pose.arms = true


static func _yaw_of(b: Basis) -> float:
	var f =  - b.z
	return atan2( - f.x, - f.z)


func _look(dt: float) -> void :
	_look_yaw += angle_difference(_wrote_yaw, player.yaw)
	_look_pitch += player.pitch - _wrote_pitch
	var f =  - car.global_basis.z
	var flat =  Vector2(f.x, f.z)
	if flat.length() > HEADING_MIN:
		_heading += angle_difference(_heading, atan2( - f.x, - f.z)) * (1.0 - exp( - dt * HEADING_RATE))
	var facing =  phase == Phase.SWITCH or (phase == Phase.ENTER and motion != null and t > motion.T - FACE_LAST)
	if facing:
		var k =  1.0 - exp( - dt * FACE_RATE)
		_look_yaw += angle_difference(_look_yaw, 0.0) * k
		_look_pitch += (FACE_PITCH - _look_pitch) * k
	var cap =  VIEW_LIMIT
	if _aiming():
		cap = AIM_VIEW_DRIVE if driver() else AIM_VIEW
	_cap = move_toward(_cap, cap, dt * CAP_RATE) if _cap > cap else cap
	if ( not chase and ( not in_transit() or moving_inside())) or (chase and _cap < VIEW_LIMIT):
		_look_yaw = clampf(wrapf(_look_yaw, - PI, PI), - _cap, _cap)
	elif not chase and motion != null and not is_nan(_chest_look) and (phase == Phase.ENTER or phase == Phase.EXIT or phase == Phase.BAIL):
		_look_yaw = _chest_look + clampf(angle_difference(_chest_look, _look_yaw), - TRANSIT_VIEW, TRANSIT_VIEW)
	_look_yaw = wrapf(_look_yaw, - PI, PI)
	_look_pitch = clampf(_look_pitch, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	var fwd =  look_basis() * Vector3.FORWARD
	player.yaw = atan2( - fwd.x, - fwd.z)
	player.pitch = clampf(asin(clampf(fwd.y, -1.0, 1.0)), - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	_wrote_yaw = player.yaw
	_wrote_pitch = player.pitch


func base_basis() -> Basis:
	return Basis(Vector3.UP, _heading) if chase else car.global_basis.orthonormalized()


func look_basis() -> Basis:
	return base_basis() * Basis.from_euler(Vector3(_look_pitch, _look_yaw, 0.0))


func seat_avatar_xform() -> Transform3D:
	return seat_avatar_at(car.shown_transform())


func seat_avatar_at(car_xf: Transform3D) -> Transform3D:
	return car_xf * car.seat_local(seat) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


func physics(dt: float) -> void :
	if follower:
		_follow_physics(dt)
		return
	if not alive():
		player.finish_vehicle_exit(player.global_position + Vector3.UP * 0.3, false)
		return
	_phys_dt = dt
	t += dt
	_w_before = car.angular_velocity
	player.velocity = Vector3.ZERO
	player.global_position = car.seat_xform(seat).origin
	if in_transit():
		player.avatar.global_transform = _transit_root(t)
	match phase:
		Phase.ENTER:
			if t < motion.fade_out and _unsteady():
				if t < motion.in_at:
					_abort_enter()
				else:
					_thrown()
				return
			if t >= motion.T:
				_end_enter()
		Phase.SWITCH:
			if motion == null or t >= motion.T:
				_end_inside()
				if _exit_after:
					_exit_after = false
					_begin_exit()
		Phase.DOOR:
			_door_tick()
		Phase.EXIT:
			if _unsteady():
				if t >= motion.out_at:
					_end_exit()
				else:
					_thrown()
				return
			if t >= motion.T or (t >= motion.free_at and _moving()):
				_end_exit()
				return
		Phase.BAIL:
			if t >= motion.launch_at:
				_launch()
				return
		Phase.CLIMB:
			if t >= CLIMB_TIME:
				player.finish_vehicle_exit(_exit_at, false)
				return
		Phase.WAIT:
			_wait()
			if phase != Phase.WAIT:
				return
	if driver():
		_drive()
	if player.zombie and (phase == Phase.SEATED or phase == Phase.WAIT):
		exit_wanted = false
		_zombie_t -= dt
		if _zombie_t <= 0.0:
			_zombie_t = ZOMBIE_RETRY
			_zombie_out()
			if player.seat != self:
				return
	if phase == Phase.SEATED and use_wanted:
		_use_now()
	elif phase == Phase.SEATED and exit_wanted:
		exit_wanted = false
		_request_exit_now()
	elif phase == Phase.WAIT and exit_wanted:
		exit_wanted = false
		_begin_bail()
	exit_wanted = false
	use_wanted = false


func _follow_physics(dt: float) -> void :
	if not alive():
		player.net_leave_vehicle(player.global_position + Vector3.UP * 0.3)
		return
	_phys_dt = dt
	t += dt
	_w_before = car.angular_velocity
	player.velocity = Vector3.ZERO
	player.global_position = car.seat_xform(seat).origin
	if in_transit() and motion != null:
		player.avatar.global_transform = _transit_root(t)
	match phase:
		Phase.ENTER:
			if motion != null and t >= (host_t if host_t > 0.0 else motion.T):
				_end_enter()
		Phase.SWITCH:
			if motion == null or t >= (host_t if host_t > 0.0 else motion.T):
				_end_inside()
		Phase.DOOR:
			if motion == null or t >= (host_t if host_t > 0.0 else motion.T):
				_end_inside()
	if driver():
		_drive()
	exit_wanted = false
	use_wanted = false


func _sent() -> void :
	if not follower and Net.is_host():
		NetVehicles.seat_changed(self)


func net_flags() -> int:
	return (FL_END_OK if end_ok else 0) | (Vehicle.SEAT_ORDER.find(_from_seat) + 1) << 1


func read_flags(flags: int) -> void :
	end_ok = flags & FL_END_OK != 0
	var i =  (flags >> 1 & 7) - 1
	_from_seat = String(Vehicle.SEAT_ORDER[i]) if i >= 0 and i < Vehicle.SEAT_ORDER.size() else ""


func net_switch(next: String) -> void :
	if next == seat or not alive():
		return
	car.vacate(seat)
	car.occupy(next, player)
	if motion != null and moving_inside():
		player.avatar.car_transit.weight = 0.0
		motion = null
	seat = next
	_pose_for(seat)
	if phase == Phase.SWITCH:
		phase = Phase.SEATED


func net_motion() -> Dictionary:
	var out =  {"T": motion.T if motion != null else 0.0, "yaw": motion_yaw}
	if phase == Phase.ENTER:
		out.start = _start_xf
	return out


static func write_motion(w: NetWriter, m: Dictionary) -> void :
	w.u16(clampi(roundi(float(m.get("T", 0.0)) * 1000.0), 0, 65535))
	w.angle(float(m.get("yaw", 0.0)))
	var xf: Transform3D = m.get("start", Transform3D.IDENTITY)
	w.pos(xf.origin)
	w.quat(xf.basis.get_rotation_quaternion())


static func read_motion(r: NetReader) -> Dictionary:
	var out =  {}
	out.T = r.u16() / 1000.0
	out.yaw = r.angle()
	var at =  r.pos()
	var q =  r.quat()
	out.start = Transform3D(Basis(q), at)
	return out


func follow(ph: int, at_t: float, flags: int, info =  {}) -> void :
	read_flags(flags)
	if ph == Phase.CLIMB and phase != Phase.CLIMB and alive():
		var spot =  car.side_spot(player, car.seat_xform(seat).origin)
		climb_at = spot.get("at", player.global_position)
	enter_phase(ph, info)
	t = at_t


func enter_phase(ph: int, info =  {}) -> void :
	if ph == phase or not alive():
		return
	host_t = float(info.get("T", -1.0))
	var was =  phase
	if motion != null and motion.drives_door and (was == Phase.ENTER or was == Phase.EXIT or was == Phase.BAIL or was == Phase.DOOR):
		car.release_panel(motion.door)
	var av =  player.avatar
	_fade(END_FADE if ph == Phase.SEATED or ph == Phase.WAIT else POSE_FADE)
	match ph:
		Phase.ENTER:
			if info.has("start"):
				av.global_transform = info.start
			_start_xf = av.global_transform
			motion = CarMotion.enter(car, seat, av)
			av.seat_pose.on = false
			av.seat_pose.snap(false)
		Phase.SEATED, Phase.WAIT:
			if motion != null and moving_inside():
				_keep_rest(motion)
			motion = null
			av.car_transit.weight = 0.0
			_pose_for(seat)
			av.seat_pose.on = true
			av.seat_pose.snap(true)
			if was == Phase.ENTER or was == Phase.SWITCH or was == Phase.DOOR:
				phase = ph
				player.seat_switched()
		Phase.SWITCH:
			motion = null
			_keep_arms()
			player.vehicle_stow()
			av.seat_pose.on = true
			av.seat_pose.snap(true)
			if _from_seat != "" and _from_seat != seat:
				motion = CarShift.build(car, _from_seat, seat, av)
				_root_seat = _from_seat
				_pose_for(_from_seat)
			else:
				_pose_for(seat)
		Phase.DOOR:
			_keep_arms()
			player.vehicle_stow()
			_pose_for(seat)
			av.seat_pose.on = true
			av.seat_pose.snap(true)
			motion = CarDoorMotion.close_in(car, seat, av)
		Phase.EXIT:
			_keep_arms()
			player.vehicle_stow()
			player.anim_idle()
			motion = CarMotion.leave(car, seat, av, float(info.get("yaw", player.yaw)), end_ok)
		Phase.BAIL:
			_keep_arms()
			player.vehicle_stow()
			player.anim_idle()
			motion = CarMotion.bail(car, seat, av)
		Phase.CLIMB:
			player.vehicle_stow()
			player.anim_idle()
			motion = null
			_exit_at = climb_at
			_from = av.global_transform
			_to = Transform3D(Basis(Vector3.UP, player.yaw + PI), _exit_at - Vector3(0.0, Player.FOOT_DROP, 0.0))
			av.seat_pose.on = false
	phase = ph


func follow_done(at: Vector3) -> void :
	var f: Variant = null
	var seat_xf =  Transform3D.IDENTITY
	if motion != null and phase == Phase.EXIT and alive() and not player.is_down():
		f = motion.frame(minf(t, motion.T))
		seat_xf = seat_avatar_xform()
	player.net_leave_vehicle(at)
	if f != null:
		player.car_tail(CarMotion.reframe(f, player.avatar.global_transform.affine_inverse() * seat_xf), TAIL)


func present_other(dt: float) -> void :
	if not alive():
		return
	var look =  Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD
	var local =  car.global_basis.orthonormalized().inverse() * look
	_look_yaw = atan2( - local.x, - local.z)
	_look_pitch = asin(clampf(local.y, -1.0, 1.0))
	var av =  player.avatar
	var target =  seat_avatar_xform()
	av.leg_walk.weight = 0.0
	match phase:
		Phase.ENTER, Phase.EXIT, Phase.BAIL, Phase.SWITCH, Phase.DOOR:
			if motion != null:
				_transit(av, target)
			else:
				av.global_transform = target
		Phase.CLIMB:
			av.global_transform = target.interpolate_with(_to, smoothstep(0.0, 1.0, clampf(t / CLIMB_TIME, 0.0, 1.0)))
		_:
			av.global_transform = target
	if av.head_look != null:
		av.head_look.pitch = _look_pitch
		av.head_look.weight = 1.0 - av.car_transit.weight
	_adapt(dt)
	if not in_transit():
		av.car_transit.weight = 0.0
		_arms(dt)


func _aiming() -> bool:
	return not in_transit() and phase != Phase.CLIMB and holding()


func _adapt(dt: float) -> void :
	var av =  player.avatar
	if av.arm_ik == null or av.head_look == null:
		return
	var v =  car.global_basis.orthonormalized().inverse() * (Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD)
	var rel =  atan2( - v.x, - v.z)
	var aim =  _aiming()
	var tw =  0.0
	if aim:
		var mx =  AIM_TWIST_DRIVE if driver() else AIM_TWIST
		tw = clampf(rel * AIM_TWIST_SHARE, - mx, AIM_TWIST_STEER if driver() else mx)
	var k =  1.0 - exp( - dt * AIM_RATE)
	_aim_tw += (tw - _aim_tw) * k
	if absf(_aim_tw) < 0.0001:
		_aim_tw = 0.0
	av.arm_ik.body_twist = _aim_tw
	if in_transit():
		return
	var hy =  clampf(rel - _aim_tw, - HeadLook.YAW_MAX, HeadLook.YAW_MAX) if aim else 0.0
	_head_tw += (hy - _head_tw) * k
	av.head_look.yaw = _head_tw


func _unsteady() -> bool:
	return car.linear_velocity.length() > ENTER_ABORT or car.angular_velocity.length() > SPIN_ABORT or not car.upright()


func _moving() -> bool:
	var c =  player._cmd
	if player.role == Player.Role.PUPPET or c == null or not c.has(NetCmd.FOCUS):
		return false
	return c.move.length() > 0.3


func _end_enter() -> void :
	phase = Phase.SEATED
	_fade(END_FADE)
	if motion.drives_door:
		car.release_panel(motion.door)
		if not follower:
			car.set_panel(motion.door, float(motion.val("door", motion.T, 0.0)) > 0.5)
	player.avatar.car_transit.weight = 0.0
	player.avatar.seat_pose.on = true
	player.avatar.seat_pose.snap(true)
	_keep_rest(motion)
	motion = null
	player.seat_switched()
	_sent()


func _end_inside() -> void :
	_fade(END_FADE)
	var m =  motion
	if m != null and phase == Phase.DOOR:
		car.release_panel(m.door)
		if not follower:
			car.set_panel(m.door, float(m.val("door", minf(t, m.T), 1.0)) > 0.5)
	if m != null:
		_keep_rest(m)
	phase = Phase.SEATED
	motion = null
	_from_seat = ""
	player.avatar.car_transit.weight = 0.0
	_pose_for(seat)
	player.avatar.seat_pose.on = true
	player.avatar.seat_pose.snap(true)
	player.seat_switched()
	_sent()


func _door_tick() -> void :
	var m =  motion
	if m == null or t >= m.T or car.panel_gone(m.door):
		_end_inside()
		return
	var k =  float(m.val("door", t, -1.0))
	if k >= 0.0 and k < car.panel_k(m.door) and car.panel_blocked(m.door, k, true, player.self_rids()):
		car.release_panel(m.door)
		car.set_panel(m.door, true)
		_end_inside()


func _end_exit() -> void :
	var door =  motion.door
	if motion.drives_door:
		car.release_panel(door)
		car.set_panel(door, float(motion.val("door", t, 0.0)) > 0.5)
	var f =  motion.frame(minf(t, motion.T))
	var seat_xf =  seat_avatar_xform()
	var at =  motion.end_root.origin
	var near =  true
	var hips_w: Vector3 = seat_xf * (f.hips as Vector3)
	if t < motion.T:
		var spot: Variant = _safe_spot(hips_w)
		if spot == null:
			_thrown()
			return
		at = spot
		near = Vector2(at.x - hips_w.x, at.z - hips_w.z).length() < TAIL_NEAR
	elif not car.exit_clear(at, player, door):
		var spot: Variant = car.exit_settle(at, player, door)
		if spot == null:
			spot = _safe_spot(hips_w)
		if spot == null:
			_thrown()
			return
		at = spot
		near = Vector2(at.x - hips_w.x, at.z - hips_w.z).length() < TAIL_NEAR
	var face =  (seat_xf.basis.orthonormalized() * Basis(Vector3.UP, float(f.yaw))).get_euler().y - PI
	player.finish_vehicle_exit(at + Vector3.UP * (Player.AVATAR_BASE_DROP + 0.005), false, face if near else NAN)
	if near:
		player.car_tail(CarMotion.reframe(f, player.avatar.global_transform.affine_inverse() * seat_xf), TAIL)


func _safe_spot(hips_w: Vector3) -> Variant:
	var g: Variant = car.ground_at(hips_w, player.self_rids())
	if g != null and absf((g as Vector3).y - (hips_w.y - CarMotion.H_STAND)) < SPOT_DROP:
		if car.capsule_clear((g as Vector3) + Vector3.UP * (Player.FOOT_DROP + 0.02), player):
			return g
	var side =  car.side_spot(player, hips_w)
	if side.is_empty():
		return null
	return (side["at"] as Vector3) - Vector3.UP * (Player.FOOT_DROP + 0.02)


func _hips_world() -> Vector3:
	var sk =  player.avatar.skeleton
	var i =  sk.find_bone("mixamorig_Hips")
	return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else player.avatar.global_position


func _point_v(p: Vector3) -> Vector3:
	return car.linear_velocity + car.angular_velocity.cross(p - car.global_transform * car.center_of_mass)


func _let_go_door() -> void :
	if motion == null or not motion.drives_door:
		return
	car.release_panel(motion.door)
	var k =  float(motion.val("door", t, -1.0))
	if k >= 0.0:
		car.set_panel(motion.door, k > 0.5)


func _thrown() -> void :
	var at =  _hips_world()
	_let_go_door()
	player.vehicle_jump(_point_v(at), at)


func _launch() -> void :
	var at =  _hips_world()
	var push =  motion.launch_v
	if motion.mirror:
		push.x = - push.x
	var sf =  car.global_transform * CarMotion.seat_frame(car, seat)
	_let_go_door()
	player.vehicle_jump(_point_v(at) + sf.basis * push, at)


func _abort_enter() -> void :
	var f =  motion.frame(t)
	var seat_xf =  seat_avatar_xform()
	var hips_w =  _hips_world()
	var spot: Variant = _safe_spot(hips_w)
	if spot == null:
		_thrown()
		return
	var at: Vector3 = spot
	_let_go_door()
	var space =  _start_xf if t < motion.fade_in else seat_xf
	player.finish_vehicle_exit(at + Vector3.UP * (Player.AVATAR_BASE_DROP + 0.005), false)
	if Vector2(at.x - hips_w.x, at.z - hips_w.z).length() < TAIL_NEAR:
		player.car_tail(CarMotion.reframe(f, player.avatar.global_transform.affine_inverse() * space), TAIL)


func _begin_bail() -> void :
	if not car.upright():
		_begin_exit()
		return
	var n =  car.door_of(seat)
	if car.panels.has(n) and not car.panel_gone(n) and not car.panel_can_open(n, 0.6):
		phase = Phase.SEATED
		if car.speed <= BAIL_SPEED:
			_begin_exit()
			if phase == Phase.SEATED:
				_sent()
			return
		player._show_hint("车门被阻挡")
		return
	if driver():
		car.controlled = false
		car.set_controls(0.0, 0.0, 0.0, false)
	player.vehicle_stow()
	player.anim_idle()
	motion = CarMotion.bail(car, seat, player.avatar)
	phase = Phase.BAIL
	t = 0.0
	_fade()
	_sent()


func on_down() -> void :
	if phase != Phase.SEATED and phase != Phase.WAIT:
		if motion != null:
			car.release_panel(motion.door)
		player.avatar.car_transit.weight = 0.0
		player.avatar.seat_pose.on = true
		player.avatar.seat_pose.snap(true)
		motion = null
	if driver() and car.net_role != Vehicle.NetRole.REPLICA:
		car.controlled = false
		car.set_controls(0.0, 0.0, 0.0, false)
	phase = Phase.SEATED
	exit_wanted = false
	if follower:
		return
	_sent()
	var rd =  player.ragdoll
	var av =  player.avatar
	var now =  seat_avatar_xform()
	var fix =  now * av.global_transform.affine_inverse()
	var xfs =  {}
	for part in rd.attached_parts():
		if rd.is_dynamic(part):
			xfs[part] = fix * (rd.bodies[part] as DollPart).global_transform
	rd.place(xfs)
	av.global_transform = now
	var com =  car.global_transform * car.center_of_mass
	for part in xfs:
		var b =  rd.bodies[part] as DollPart
		b.linear_velocity = car.linear_velocity + car.angular_velocity.cross(b.global_position - com)
		b.angular_velocity = car.angular_velocity
		b.continuous_cd = true
	_was_local.clear()
	var inv =  car.global_transform.affine_inverse()
	for part in xfs:
		var cs =  (rd.bodies[part] as DollPart).get_child(0) as CollisionShape3D
		if part != "pelvis" and cs != null:
			_was_local[part] = inv * ((rd.bodies[part] as DollPart).global_transform * cs.transform).origin
	_pin_pelvis()


func throw_body(v: Vector3) -> void :
	var rd =  player.ragdoll
	var com =  car.global_transform * car.center_of_mass
	for part in rd.attached_parts():
		if part != "pelvis" and rd.is_dynamic(part):
			var b =  rd.bodies[part] as DollPart
			b.linear_velocity = v + _w_before.cross(b.global_position - com)


func physics_down(_dt: float) -> void :
	if follower:
		if not alive():
			player.net_leave_vehicle(player.global_position + Vector3.UP * 0.3)
			return
		player.velocity = Vector3.ZERO
		player.global_position = car.seat_xform(seat).origin
		if driver() and car.net_role == Vehicle.NetRole.PREDICT:
			car.controlled = false
			car.set_controls(0.0, 0.0, 0.0, false)
		return
	var rd =  player.ragdoll
	if not alive() or rd.held() or not rd.is_attached("pelvis") or rd.gone_parts.has("pelvis"):
		player.leave_vehicle_now()
		return
	_hold_pelvis()
	_guard_parts()
	_w_before = car.angular_velocity
	player.velocity = Vector3.ZERO
	player.global_position = car.seat_xform(seat).origin
	player.avatar.global_transform = seat_avatar_xform()
	if driver():
		car.controlled = false
		car.set_controls(0.0, 0.0, 0.0, false)
	if car.linear_velocity.length() > WAKE_SPEED or car.angular_velocity.length() > WAKE_SPEED:
		for part in rd.attached_parts():
			var b =  rd.bodies[part] as DollPart
			if b.sleeping:
				b.sleeping = false


func _guard_parts() -> void :
	var rd =  player.ragdoll
	var xf =  car.global_transform
	var inv =  xf.affine_inverse()
	var com =  xf * car.center_of_mass
	var space =  car.get_world_3d().direct_space_state
	var q =  PhysicsShapeQueryParameters3D.new()
	q.collision_mask = car.collision_layer
	q.exclude = player.self_rids()
	for part in rd.attached_parts():
		if part == "pelvis" or not rd.is_dynamic(part):
			_was_local.erase(part)
			continue
		var b =  rd.bodies[part] as DollPart
		var cs =  b.get_child(0) as CollisionShape3D
		if cs == null or cs.disabled or not (cs.shape is BoxShape3D):
			continue
		var at =  b.global_transform * cs.transform
		var now =  inv * at.origin
		var was: Variant = _was_local.get(part)
		if was == null:
			_was_local[part] = now
			continue
		q.shape = _guard_shape(part, cs.shape as BoxShape3D)
		var keep =  now
		var hit =  false
		if now.distance_to(was) > GUARD_MIN_MOVE:
			q.transform = Transform3D(at.basis, xf * (was as Vector3))
			q.motion = xf.basis * (now - (was as Vector3))
			var r =  space.cast_motion(q)
			if r[0] < 1.0:
				keep = (was as Vector3).lerp(now, r[0])
				hit = true
		if not hit:
			q.transform = Transform3D(at.basis, at.origin)
			q.motion = Vector3.ZERO
			for h in space.intersect_shape(q, 4):
				if h["collider"] == car:
					keep = was
					hit = true
					break
		if hit:
			b.global_position += xf * keep - at.origin
			b.linear_velocity = car.linear_velocity + car.angular_velocity.cross(b.global_position - com)
		_was_local[part] = keep


func _guard_shape(part: String, box: BoxShape3D) -> BoxShape3D:
	var size =  (box.size - Vector3.ONE * GUARD_SHRINK * 2.0).max(Vector3.ONE * 0.02)
	var s: BoxShape3D = _guard_shapes.get(part)
	if s == null:
		s = BoxShape3D.new()
		_guard_shapes[part] = s
	if s.size != size:
		s.size = size
	return s


func _pin_pelvis() -> void :
	_unpin_pelvis()
	var pb =  player.ragdoll.body("pelvis")
	pb.mass = PIN_MASS
	pb.gravity_scale = DollRig.MASS.get("pelvis", 1.0) / PIN_MASS
	_pin = Generic6DOFJoint3D.new()
	_pin.name = "SeatPin"
	car.add_child(_pin)
	_pin.global_transform = pb.global_transform
	_pin.node_a = _pin.get_path_to(car)
	_pin.node_b = _pin.get_path_to(pb)
	_pin_rel = car.global_transform.affine_inverse() * pb.global_transform


func _hold_pelvis() -> void :
	if _pin == null or not is_instance_valid(_pin):
		return
	var pb =  player.ragdoll.body("pelvis")
	if pb == null or not player.ragdoll.is_dynamic("pelvis"):
		return
	var xf =  car.global_transform * _pin_rel
	pb.global_transform = xf
	pb.linear_velocity = car.linear_velocity + car.angular_velocity.cross(xf.origin - car.global_transform * car.center_of_mass)
	pb.angular_velocity = car.angular_velocity


func _unpin_pelvis() -> void :
	if _pin != null and is_instance_valid(_pin):
		_pin.free()
		var pb =  player.ragdoll.body("pelvis")
		pb.mass = DollRig.MASS.get("pelvis", 1.0)
		pb.gravity_scale = 1.0
	_pin = null


func off_seat() -> void :
	_unpin_pelvis()
	var rd =  player.ragdoll
	for part in rd.bodies:
		(rd.bodies[part] as DollPart).continuous_cd = GameSettings.physics_ccd
	if motion != null and alive():
		car.release_panel(motion.door)


func _drive() -> void :
	var c =  player._cmd
	if c == null or car.net_role == Vehicle.NetRole.REPLICA:
		return
	if player.zombie and phase != Phase.WAIT:
		car.controlled = false
		car.set_controls(0.0, 0.0, 0.0, false)
		car.horn = false
		return
	if phase == Phase.WAIT or phase == Phase.EXIT or phase == Phase.CLIMB:
		car.controlled = false
		car.set_controls(0.0, 0.0, 0.0, false)
		car.parked = PARK_HOLD
		return
	if phase != Phase.SEATED and phase != Phase.DOOR:
		car.controlled = false
		return
	car.controlled = true
	var thr =  clampf( - c.move.y, 0.0, 1.0)
	var brk =  clampf(c.move.y, 0.0, 1.0)
	car.set_controls(thr, brk, - c.move.x, c.focused(NetCmd.JUMP), c.has(NetCmd.PRONE_TAP))
	car.horn = c.focused(NetCmd.CROUCH)
	var l =  c.focused(NetCmd.PRONE)
	if l and not _lights_was and not follower:
		car.set_lights( not car.lights)
	_lights_was = l


func request_use() -> void :
	if phase == Phase.SEATED and player._cmd != null and player._cmd.has(NetCmd.RUN):
		use_wanted = true
	else:
		exit_wanted = true


func request_exit() -> void :
	exit_wanted = true


func use_target() -> Dictionary:
	if phase != Phase.SEATED or not alive():
		return {}
	var eye =  car.seat_local(seat).origin + Vector3.UP * USE_EYE
	var look =  Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD
	var d =  (car.global_basis.orthonormalized().inverse() * look).normalized()
	var n =  car.door_of(seat)
	if car.panels.has(n) and not car.panel_gone(n) and car.panel_k(n) > USE_DOOR_K and _use_hands():
		var px =  car.panel_xf(n, car.panel_k(n))
		var inv =  px.affine_inverse()
		var box =  _door_box(n)
		if box.intersects_ray(inv * eye, inv.basis * d) != null:
			return {"door": n, "at": px * (box.get_center() + Vector3(0.0, box.size.y * 0.1, 0.0))}
	var best =  {}
	var best_a =  INF
	for s in Vehicle.SEAT_ORDER:
		if not CarShift.reachable(seat, s) or car.def.seat(s).is_empty() or not car.seat_free(s):
			continue
		var at =  car.seat_local(s).origin + Vector3.UP * USE_SEAT_UP
		var a =  d.angle_to(at - eye)
		if a < USE_AIM and a < best_a:
			best_a = a
			best = {"seat": s, "at": at + Vector3.UP * 0.14}
	return best


func _use_hands() -> bool:
	var side =  float(car.panels[car.door_of(seat)].side)
	return HandReach.hand_ok(player, 1 if side < 0.0 else 0)


func _door_box(n: String) -> AABB:
	if not _door_boxes.has(n):
		var b: AABB = car.panels[n].aabb
		for d in car.def.doors():
			if String(d["name"]) == n:
				for g in d["glass"]:
					for q in VehicleDef.points(g["points"]):
						b = b.expand(q)
		_door_boxes[n] = b.grow(USE_DOOR_GROW)
	return _door_boxes[n]


func _use_now() -> void :
	use_wanted = false
	exit_wanted = false
	if player.zombie:
		return
	var u =  use_target()
	if u.has("seat"):
		_switch_to(String(u.seat))
	elif u.has("door"):
		_begin_door()
	else:
		_request_exit_now()


func _begin_door() -> void :
	_keep_arms()
	player.vehicle_stow()
	_pose_for(seat)
	player.avatar.seat_pose.snap(true)
	motion = CarDoorMotion.close_in(car, seat, player.avatar)
	phase = Phase.DOOR
	t = 0.0
	_fade()
	_sent()


func _request_exit_now() -> void :
	if car.upright() and (car.speed > BAIL_SPEED or (car.airborne() and car.speed > EXIT_CALM)):
		_begin_bail()
		return
	if car.speed > EXIT_CALM:
		phase = Phase.WAIT
		_wait_hint = false
		_wait_t = 0.0
		_sent()
		if not driver():
			player._show_hint("跳车", HintIcon.Icon.USE)
		return
	_begin_exit()


func _zombie_out() -> void :
	if phase == Phase.WAIT:
		if not driver():
			_begin_bail()
		return
	_request_exit_now()
	if phase == Phase.SEATED:
		_begin_climb()


func _wait() -> void :
	_wait_t += _phys_dt
	if car.speed > BAIL_SPEED and not driver():
		return
	var alone =  driver() or car.driver_node() == null
	if car.speed <= EXIT_CALM or (alone and _wait_t >= WAIT_MAX and car.speed <= WAIT_GO):
		phase = Phase.SEATED
		_begin_exit()
		if phase == Phase.SEATED:
			_sent()
	elif _wait_t >= WAIT_MAX and driver() and not _wait_hint:
		_wait_hint = true
		player._show_hint("跳车", HintIcon.Icon.USE)


func _begin_exit() -> void :
	var e =  car.exit_for(seat, player)
	if e.is_empty():
		player._show_hint("车门被阻挡")
		return
	if e.has("at"):
		_begin_climb(e["at"])
		return
	if bool(e.get("switch", false)):
		_exit_after = true
		_switch_to(String(e["seat"]))
		return
	if driver():
		car.controlled = false
		car.set_controls(0.0, 0.0, 0.0, false)
	_keep_arms()
	player.vehicle_stow()
	player.anim_idle()
	end_ok = car.exit_end_ok(seat, player)
	motion_yaw = player.yaw
	motion = CarMotion.leave(car, seat, player.avatar, player.yaw, end_ok)
	phase = Phase.EXIT
	t = 0.0
	_fade()
	_sent()


func _begin_climb(at: Variant = null) -> void :
	if at == null:
		var spot =  car.side_spot(player, car.seat_xform(seat).origin)
		if spot.is_empty():
			player._show_hint("车门被阻挡")
			return
		at = spot["at"]
	if driver():
		car.controlled = false
	player.vehicle_stow()
	player.anim_idle()
	_exit_at = at
	climb_at = _exit_at
	_from = player.avatar.global_transform
	_to = Transform3D(Basis(Vector3.UP, player.yaw + PI), _exit_at - Vector3(0.0, Player.FOOT_DROP, 0.0))
	player.avatar.seat_pose.on = false
	phase = Phase.CLIMB
	t = 0.0
	_fade()
	_sent()


func _switch_to(next: String) -> void :
	if driver():
		car.controlled = false
		car.set_controls(0.0, 0.0, 0.0, false)
	car.vacate(seat)
	car.occupy(next, player)
	_keep_arms()
	player.vehicle_stow()
	_from_seat = seat
	seat = next
	motion = CarShift.build(car, _from_seat, seat, player.avatar)
	_root_seat = _from_seat
	_pose_for(_from_seat)
	player.avatar.seat_pose.on = true
	player.avatar.seat_pose.snap(true)
	phase = Phase.SWITCH
	t = 0.0
	_fade()
	_sent()


func process(dt: float) -> void :
	if not alive():
		return
	_look(dt)
	var av =  player.avatar
	var target =  seat_avatar_xform()
	av.leg_walk.weight = 0.0
	match phase:
		Phase.ENTER, Phase.EXIT, Phase.BAIL, Phase.SWITCH, Phase.DOOR:
			if motion != null:
				_transit(av, target)
			else:
				av.global_transform = target
		Phase.CLIMB:
			av.global_transform = target.interpolate_with(_to, smoothstep(0.0, 1.0, clampf(t / CLIMB_TIME, 0.0, 1.0)))
		_:
			av.global_transform = target
	if av.head_look != null:
		av.head_look.pitch = _look_pitch
		av.head_look.weight = 1.0 - av.car_transit.weight
	_adapt(dt)
	if not in_transit():
		av.car_transit.weight = 0.0
		_arms(dt)
	_camera(dt)
	player.refresh_fp_hidden()


func _transit(av: PlayerAvatar, target: Transform3D) -> void :
	var tv =  clampf(t + Engine.get_physics_interpolation_fraction() * _phys_dt, 0.0, motion.T)
	var f =  motion.frame(tv)
	var w =  1.0
	if motion.fade_in > 0.0:
		w = smoothstep(0.0, 1.0, tv / motion.fade_in)
	if tv > motion.fade_out:
		w = 1.0 - smoothstep(0.0, 1.0, (tv - motion.fade_out) / maxf(motion.T - motion.fade_out, 0.01))
	if phase == Phase.ENTER:
		_keep_pace(f, target, tv)
	if phase == Phase.SWITCH and tv >= motion.fade_in and _root_seat != seat:
		_root_seat = seat
		_pose_for(seat)
	var space =  _transit_root(tv)
	av.global_transform = space
	if phase == Phase.ENTER or phase == Phase.EXIT or phase == Phase.BAIL:
		_follow_view(f, target, tv)
	var disp =  f if space == target else CarMotion.reframe(f, space.affine_inverse() * target)
	av.car_transit.frame = disp
	av.car_transit.weight = w
	var sp =  av.seat_pose
	if phase == Phase.ENTER and motion.seat_on_at >= 0.0 and tv >= motion.seat_on_at and not sp.on:
		sp.on = true
		sp.snap(true)
		_fade(END_FADE)
	if phase != Phase.ENTER and motion.seat_off_at >= 0.0 and tv >= motion.seat_off_at and sp.on:
		sp.on = false
		sp.snap(false)
		_fade(END_FADE)
	var k =  float(f.door)
	if k >= 0.0 and player.role != Player.Role.PUPPET:
		car.drive_panel(motion.door, k)
	var ik =  av.arm_ik
	var xf =  space
	var socks: Array[Transform3D] = []
	var poles: Array[Vector3] = []
	for i in 2:
		socks.append(xf * Transform3D((disp.hand_basis as Array)[i], (disp.hand_pos as Array)[i]))
		poles.append(xf.basis * ((disp.pole as Array)[i] as Vector3))
	ik.hand_sockets = socks
	ik.pole_dirs = poles
	ik.arm_weights = [float((disp.hand_w as Array)[0]), float((disp.hand_w as Array)[1])] as Array[float]
	ik.twist_weight = 0.0
	ik.arm_weight = w
	if phase == Phase.ENTER and driver() and tv > motion.fade_out:
		ik.arm_weight = 1.0
	if moving_inside():
		_inside_arms(ik, tv)
	elif phase == Phase.EXIT or phase == Phase.BAIL:
		_out_arms(ik, tv)
	for item in player.weapons:
		item.update_stowed()


func _follow_view(f: Dictionary, root: Transform3D, tv: float) -> void :
	var sb =  root.basis.orthonormalized()
	var chest =  float(f.yaw) + float(f.twist)
	var cd =  car.global_basis.orthonormalized().inverse() * (sb * Vector3(sin(chest), 0.0, cos(chest)))
	_chest_look = atan2( - cd.x, - cd.z)
	var v =  sb.inverse() * (Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD)
	var yf =  1.0 - smoothstep(motion.fade_in, motion.fade_in + 0.4, tv)
	var pf =  1.0 - smoothstep(0.0, motion.fade_in + 0.3, tv)
	if phase == Phase.EXIT:
		yf = maxf(yf, smoothstep(motion.out_at - 0.2, motion.T, tv))
		pf = maxf(pf, smoothstep(motion.out_at, motion.T, tv))
	if yf > 0.0:
		f.head_yaw = lerpf(float(f.head_yaw), clampf(angle_difference(chest, atan2(v.x, v.z)), - HeadLook.YAW_MAX, HeadLook.YAW_MAX), yf)
	if pf > 0.0:
		var vp =  asin(clampf(v.y, -1.0, 1.0))
		f.head = lerpf(float(f.head), - clampf(vp, - HeadLook.LOOK_MAX, HeadLook.LOOK_MAX), pf)


func _transit_root(tv: float) -> Transform3D:
	if phase == Phase.ENTER and tv < motion.fade_in:
		return _start_xf
	if motion is CarShift:
		return car.shown_transform() * CarMotion.seat_frame(car, _root_seat if _root_seat != "" else seat)
	return seat_avatar_xform()


func _fade(d =  POSE_FADE) -> void :
	var pf =  player.avatar.pose_fade
	if pf != null:
		pf.fade(d)


func _keep_arms() -> void :
	_arm_from = []
	var ik =  player.avatar.arm_ik
	if ik == null:
		return
	var inv =  car.shown_transform().affine_inverse()
	_twist_from = float(ik.twist_weight)
	for i in 2:
		_arm_from.append([inv * (ik.hand_sockets[i] as Transform3D), float(ik.arm_weight) * float(ik.arm_weights[i])])


func _keep_rest(m: CarMotion) -> void :
	var f =  m.frame(m.T)
	var root =  CarMotion.seat_frame(car, seat)
	_rest_from = []
	for i in 2:
		_rest_from.append(root * Transform3D((f.hand_basis as Array)[i], (f.hand_pos as Array)[i]))
	_rest_t = REST_BLEND


func rest_arms(dt: float) -> void :
	if _rest_t <= 0.0 or phase != Phase.SEATED or _rest_from.size() < 2:
		return
	_rest_t -= dt
	var ik =  player.avatar.arm_ik
	if ik == null or not holding():
		return
	var k =  smoothstep(0.0, 1.0, 1.0 - maxf(_rest_t, 0.0) / REST_BLEND)
	var aw =  float(ik.arm_weight)
	ik.arm_weight = 1.0
	for i in 2:
		var s: Transform3D = car.shown_transform() * (_rest_from[i] as Transform3D)
		ik.hand_sockets[i] = s.interpolate_with(ik.hand_sockets[i], k)
		ik.arm_weights[i] = lerpf(1.0, float(ik.arm_weights[i]) * aw, k)


func _inside_arms(ik: SkeletonModifier3D, tv: float) -> void :
	var w =  float(ik.arm_weight)
	var m =  motion as CarShift
	if (m != null and m.arms_out and tv > m.T * 0.5) or (m == null and driver()):
		w = 1.0
	if m == null and driver():
		ik.hand_sockets[0] = car.wheel_grips()[0]
		ik.pole_dirs[0] = car.global_basis * Vector3(1, -1, 0.3)
	ik.arm_weight = 1.0
	var k =  smoothstep(0.0, ARM_BLEND, tv)
	ik.twist_weight = _twist_from * (1.0 - k)
	for i in 2:
		var to =  w * float(ik.arm_weights[i])
		var from =  0.0
		if i < _arm_from.size() and k < 1.0:
			from = float(_arm_from[i][1])
		if from > 0.01:
			var s: Transform3D = car.shown_transform() * (_arm_from[i][0] as Transform3D)
			ik.hand_sockets[i] = s.interpolate_with(ik.hand_sockets[i], k)
			to = maxf(to, lerpf(from, 1.0, k))
		ik.arm_weights[i] = to


func _out_arms(ik: SkeletonModifier3D, tv: float) -> void :
	var k =  smoothstep(0.0, OUT_BLEND, tv)
	if _arm_from.size() < 2 or k >= 1.0:
		return
	var w =  float(ik.arm_weight)
	ik.arm_weight = 1.0
	ik.twist_weight = _twist_from * (1.0 - k)
	for i in 2:
		var s: Transform3D = car.shown_transform() * (_arm_from[i][0] as Transform3D)
		ik.hand_sockets[i] = s.interpolate_with(ik.hand_sockets[i], k)
		ik.arm_weights[i] = lerpf(float(_arm_from[i][1]), w * float(ik.arm_weights[i]), k)


func _keep_pace(f: Dictionary, target: Transform3D, tv: float) -> void :
	var flat =  target.basis.inverse() * car.point_velocity(target.origin)
	flat.y = 0.0
	var s =  flat.length()
	var u =  smoothstep(PACE_MIN, PACE_FULL, s)
	if u <= 0.0:
		return
	var dir =  flat / s
	var stance =  clampf(PACE_REACH / s / PACE_CYCLE, PACE_STANCE_MIN, PACE_STANCE_MAX)
	var half =  s * stance * PACE_CYCLE * 0.5
	var ground =  float(motion.a.get("g", 0.0)) + CarMotion.ANKLE
	var feet: Array = (f.foot as Array).duplicate()
	var pitch: Array = (f.foot_pitch as Array).duplicate()
	var planted =  0.0
	for j in 2:
		var p: Vector3 = feet[j]
		var g =  (1.0 - smoothstep(PACE_GROUND, PACE_AIR, p.y - ground)) * u
		if g <= 0.0:
			continue
		planted = maxf(planted, g)
		var ph =  fposmod(tv / PACE_CYCLE + 0.5 * j, 1.0)
		var along =  0.0
		var lift =  0.0
		var tip =  0.0
		if ph < stance:
			along = lerpf(half, - half, ph / stance)
		else:
			var k =  (ph - stance) / (1.0 - stance)
			along = lerpf( - half, half, smoothstep(0.0, 1.0, k))
			lift = sin(PI * k) * PACE_LIFT * clampf(s / 1.5, 0.4, 1.0)
			tip = sin(TAU * k) * -14.0 * CarMotion.DEG
		feet[j] = p + dir * (along * g) + Vector3.UP * (lift * g)
		pitch[j] = float(pitch[j]) + tip * g
	f.foot = feet
	f.foot_pitch = pitch
	f.hips = (f.hips as Vector3) - Vector3.UP * (PACE_DIP * planted * clampf(half / (PACE_REACH * 0.5), 0.0, 1.0))


func holding() -> bool:
	var w =  player.weapon
	if w == null:
		return false
	var busy =  w.equipped or not w.is_stowed() or player._switch_to >= 0
	if not driver():
		return busy
	var next =  player._switch_to
	if next >= 0 and next < player.weapons.size() and drive_hold(player.weapons[next], player):
		return true
	return busy and drive_hold(w, player)


static func drive_hold(w: FPItem, p: Player) -> bool:
	return w is FPWeapon and w.def != null and Player.ONE_HAND.has(w.def.id) and p.trigger_hand() and p.support_hand()


func _steer_hand() -> void :
	var ik =  player.avatar.arm_ik
	if ik == null or phase == Phase.CLIMB:
		return
	var aw: float = ik.arm_weight
	ik.arm_weight = 1.0
	ik.arm_weights[0] = float(ik.arm_weights[0]) * aw
	ik.hand_sockets[1] = car.wheel_grips()[1]
	ik.pole_dirs[1] = car.global_basis * Vector3(-1, -1, 0.3)
	ik.arm_weights[1] = player.avatar.seat_pose.weight()
	ik.twist_weight = 0.0


func _arms(dt: float) -> void :
	var av =  player.avatar
	var w =  player.weapon
	var held =  holding()
	av.seat_pose.arms = not held and not driver()
	if driver() and phase != Phase.CLIMB:
		var g =  car.wheel_grips()
		av.arm_ik.hand_sockets = [g[0], g[1]] as Array[Transform3D]
		av.arm_ik.pole_dirs = [car.global_basis * Vector3(1, -1, 0.3), car.global_basis * Vector3(-1, -1, 0.3)] as Array[Vector3]
		av.arm_ik.arm_weights = [1.0, 1.0] as Array[float]
		av.arm_ik.twist_weight = 0.0
		av.arm_ik.arm_weight = av.seat_pose.weight()
	elif not held:
		av.arm_ik.arm_weight = 0.0
	for item in player.weapons:
		if item != w or not held:
			item.update_stowed()


func eye() -> Vector3:
	return player.avatar.eye_position()


func _camera(dt: float) -> void :
	var cam =  player.camera
	var sh =  player.shake
	if holding() and not in_transit():
		_aim_camera(dt)
		return
	if not chase:
		cam.global_position = eye() + Vector3.UP * sh.lift()
		cam.global_basis = base_basis() * Basis.from_euler(Vector3(_look_pitch + sh.pitch(), _look_yaw + sh.yaw(), 0.0))\
		* Basis(Vector3.BACK, sh.roll())
		cam.fov = GameSettings.view_fov()
		return
	chase_camera(dt)


func _aim_camera(dt: float) -> void :
	var cam =  player.camera
	var sh =  player.shake
	var kick =  player.weapon.view_kick()
	var lp =  clampf(player.pitch + sh.pitch() + player.vitals.view_pitch() + kick.x, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	var ly =  player.yaw + sh.yaw() + player.vitals.view_yaw() + kick.y
	var at =  eye() + Vector3.UP * sh.lift()
	cam.global_position = at
	cam.global_rotation = Vector3(lp, ly, 0.0)
	cam.fov = GameSettings.view_fov()
	player.held_update(dt, at, lp, ly)
	rest_arms(dt)
	if driver():
		_steer_hand()
	if chase:
		chase_camera(dt)
		return
	var roll =  sh.roll() + player.vitals.view_roll() + kick.z
	if roll != 0.0:
		cam.global_basis = cam.global_basis * Basis(Vector3.BACK, roll)


func chase_camera(dt: float) -> void :
	var cam =  player.camera
	var look =  Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0))
	var center =  car.global_position + Vector3.UP * CHASE_LOOK_UP
	var offset =  look * Vector3.BACK * CHASE_BACK + Vector3.UP * CHASE_UP * 0.4
	var length =  offset.length()
	if _probe == null:
		_probe = SphereShape3D.new()
		_probe.radius = CHASE_PROBE
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.transform = Transform3D(Basis(), center)
	q.motion = offset
	q.collision_mask = 1
	var ex: Array[RID] = player.self_rids()
	ex.append(car.get_rid())
	q.exclude = ex
	var allow =  length * float(car.get_world_3d().direct_space_state.cast_motion(q)[0])
	if _arm < 0.0 or allow < _arm:
		_arm = allow
	else:
		_arm = move_toward(_arm, allow, CHASE_EXTEND * dt)
	cam.global_position = center + offset / length * _arm
	cam.look_at(center + Vector3.UP * 0.4, Vector3.UP)
	cam.fov = GameSettings.view_fov()


func cycle_view() -> void :
	chase = not chase
	_arm = -1.0
	player.refresh_fp_hidden()


func hides_head() -> bool:
	return not chase and phase != Phase.CLIMB
