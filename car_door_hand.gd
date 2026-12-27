class_name CarDoorHand
extends RefCounted

enum Stage{STOP, GO, PLAY}

const WALK_MAX =  2.2
const WALK_MAX_LID =  3.6
const GO_MAX =  2.6
const HANDS_WAIT =  3.0
const ARRIVE =  0.07
const SETTLE_V =  0.5
const SPEED =  3.0
const SLOW_IN =  0.14
const CANCEL_MOVE =  0.6
const IDLE_MOVE =  0.2
const CAR_STILL =  0.5
const CAR_ROLL =  1.2
const CAR_SPIN =  0.5
const STEP_MAX =  0.35
const STAND_R =  0.24
const FADE_OUT =  0.24
const DRIFT_MAX =  0.35
const AIR_MAX =  0.15
const ARMED_BODY =  0.3
const REACH_OVER =  Vector2(0.12, 0.34)
const REACH_FADE =  0.35

var car: Vehicle
var panel =  ""
var opening =  true
var motion: CarDoorMotion
var _stage =  Stage.STOP
var _t =  0.0
var _tt =  0.0
var _spot =  Vector3.ZERO
var _shown =  false
var _out_t =  -1.0
var _out_w =  0.0
var _armed =  false
var _carry =  false
var _raised =  false
var _air_t =  0.0
var _reach_k: Array[float] = [1.0, 1.0]


func busy() -> bool:
	return _stage != Stage.STOP


func playing() -> bool:
	return _stage == Stage.PLAY


static func _skip(p: Player) -> Array[RID]:
	var out =  p.self_rids()
	out.append_array(p.carry_ctrl.ghost_rids())
	return out


static func carrying(p: Player) -> bool:
	return p.carry_ctrl.carrying() and not p.carry_ctrl.fight


static func armed(p: Player) -> bool:
	var w =  p.weapon
	return w != null and not (w is FPFists) and (w.equipped or not w.is_stowed())


static func _feet(p: Player) -> Vector3:
	return p.global_position - Vector3.UP * Player.FOOT_DROP


static func _free(p: Player) -> bool:
	if p == null or p is NpcHands or p.avatar == null or p.avatar.car_transit == null or p.is_down() or (p.bleeding != null and p.bleeding.dead):
		return false
	if p.seat != null or p.flying or p.sliding or p.swimming or p.zombie or p.prone != Player.Prone.NONE\
	or p.dance.active() or p.climb_ctrl.active() or p.pickup.active() or p.door_hand.busy():
		return false
	if p.grab != null and p.grab.holding_now():
		return false
	if p.ragdoll_ctrl != null and p.ragdoll_ctrl.reacting() and not p.ragdoll_ctrl.clutching_only():
		return false
	return true


static func _grounded(p: Player) -> bool:
	return p.role == Player.Role.PUPPET or p.is_on_floor()


static func _arms_ok(p: Player) -> bool:
	if carrying(p):
		return HandReach.hand_ok(p, p.carry_ctrl.free_hand())
	return HandReach.hand_ok(p, 1) and (armed(p) or HandReach.hand_ok(p, 0))


static func _hands_ok(p: Player) -> bool:
	if carrying(p):
		return HandReach.hand_ok(p, p.carry_ctrl.free_hand())
	if armed(p):
		var w =  p.weapon
		if w.clip != "":
			w.cancel_inspect()
		return HandReach.can_hold(p, 1)
	return HandReach.hand_ok(p, 0) and HandReach.hand_ok(p, 1) and not p.toss.active()


static func plan(p: Player, v: Vehicle, n: String) -> Dictionary:
	if v == null or not is_instance_valid(v) or not v.panels.has(n) or v.panel_gone(n):
		return {}
	if not v.upright() or v.velocity().length() > CAR_STILL or v.spin().length() > CAR_SPIN:
		return {}
	if not _free(p) or not _grounded(p) or not _arms_ok(p):
		return {}
	if p.carry_ctrl.active() and ( not carrying(p) or not CarLidMotion.lid(v, n)):
		return {}
	var open_now =  not v.panel_open(n)
	var k =  v.panel_k(n)
	if open_now and (k > 0.3 or not v.panel_can_open(n, Vehicle.OPEN_NEED, _skip(p))):
		return {}
	if not open_now and k < 0.25:
		return {}
	var feet =  _feet(p)
	var local =  v.global_transform.affine_inverse() * feet
	var spot =  CarDoorMotion.stand(v, n, open_now, local, armed(p) or carrying(p))
	var at =  v.global_transform * spot
	var gone =  Vector2(at.x - feet.x, at.z - feet.z).length()
	if gone > (WALK_MAX_LID if CarLidMotion.lid(v, n) else WALK_MAX):
		return {}
	var g: Variant = v.ground_at(at, _skip(p))
	if g == null or absf((g as Vector3).y - feet.y) > STEP_MAX:
		return {}
	if gone > ARRIVE and not v._capsule_clear((g as Vector3) + Vector3.UP * (Player.FOOT_DROP + 0.02), p, n, STAND_R):
		return {}
	return {"open": open_now, "spot": spot}


static func can(p: Player, v: Vehicle, n: String) -> bool:
	return not plan(p, v, n).is_empty()


func use(p: Player, v: Vehicle, n: String) -> bool:
	if busy():
		if Net.authority() and _stage == Stage.GO:
			abort(p)
		return true
	if not Net.authority():
		return false
	var pl =  plan(p, v, n)
	if pl.is_empty():
		return false
	_begin(p, v, n, bool(pl.open), pl.spot)
	NetItems.car_door(p, v, n, opening, Stage.GO, Transform3D(Basis(), _spot))
	return true


func _begin(p: Player, v: Vehicle, n: String, open_now: bool, spot: Vector3) -> void :
	_drop(p)
	_carry = carrying(p) and p.carry_ctrl.free_hand() == 0
	car = v
	panel = n
	opening = open_now
	_spot = spot
	_stage = Stage.GO
	_t = 0.0
	_air_t = 0.0
	_shown = false
	motion = null
	if p.reach.active():
		p.reach.let_go(true)


func show(p: Player, v: Vehicle, n: String, open_now: bool, stage: int, root: Transform3D) -> void :
	if stage == Stage.STOP:
		if _stage == Stage.PLAY:
			_fade()
		else:
			_stage = Stage.STOP
		return
	if v == null or p.avatar == null or not v.panels.has(n):
		return
	if stage == Stage.GO:
		_begin(p, v, n, open_now, root.origin)
	else:
		if _stage != Stage.GO or car != v or panel != n:
			_begin(p, v, n, open_now, root.origin)
		_play(p, root)
	_shown = true


func _play(p: Player, root: Transform3D) -> void :
	if p.crouching and not (p is NpcHands):
		p._update_crouch(false)
	p.reach.stop(p.avatar.arm_ik)
	_carry = carrying(p) and p.carry_ctrl.free_hand() == 0
	_armed = armed(p) or carrying(p)
	_reach_k = [1.0, 1.0] as Array[float]
	motion = CarDoorMotion.build(car, panel, opening, p.avatar, root, _armed, _carry)
	_stage = Stage.PLAY
	_tt = 0.0
	_out_t = -1.0


func abort(p: Player) -> void :
	if _stage == Stage.STOP:
		return
	if _stage == Stage.PLAY:
		_let_door()
		_fade()
	else:
		_stage = Stage.STOP
	if not _shown:
		_tell(p, Stage.STOP)


func stop(p: Player) -> void :
	if _stage == Stage.STOP and _out_t < 0.0:
		return
	if _stage == Stage.PLAY:
		_let_door()
	if _stage != Stage.STOP and not _shown:
		_tell(p, Stage.STOP)
	_drop(p)


func _drop(p: Player) -> void :
	if motion != null and p.avatar != null and p.avatar.car_transit != null:
		p.avatar.car_transit.weight = 0.0
	if _raised and p.weapon == null and p.avatar != null and p.avatar.arm_ik != null:
		p.avatar.arm_ik.arm_weight = 0.0
	_raised = false
	motion = null
	_stage = Stage.STOP
	_out_t = -1.0


func _fade() -> void :
	_stage = Stage.STOP
	_out_w = _weight()
	_out_t = 0.0


func _tell(p: Player, stage: int) -> void :
	if is_instance_valid(car):
		NetItems.car_door(p, car, panel, opening, stage, Transform3D(Basis(), _spot))


func _let_door() -> void :
	if _shown or not is_instance_valid(car) or motion == null:
		return
	car.release_panel(panel)
	var k =  car.panel_k(panel)
	if _tt < motion.touch_at:
		return
	car.set_panel(panel, opening if _tt >= motion.let_at - 0.02 else k > 0.5)


func _ok(p: Player) -> bool:
	if not is_instance_valid(car) or not car.is_inside_tree() or car.panel_gone(panel) or not car.upright():
		return false
	if car.velocity().length() > CAR_ROLL or _air_t > AIR_MAX:
		return false
	if not _free(p) and not (p.role == Player.Role.LOCAL and Net.is_client()):
		return false
	if not HandReach.hand_ok(p, 0 if _carry else 1) or ( not _armed and not HandReach.hand_ok(p, 0)):
		return false
	var feet =  _feet(p)
	if _stage == Stage.PLAY:
		var r: Vector3 = car.global_transform * _spot
		return Vector2(feet.x - r.x, feet.z - r.z).length() < DRIFT_MAX
	return true


func _moving(p: Player) -> bool:
	if p.role == Player.Role.PUPPET or p._cmd == null or not p._cmd.has(NetCmd.FOCUS):
		return false
	return p._cmd.move.length() > CANCEL_MOVE


func tick(p: Player, dt: float) -> void :
	if _stage == Stage.STOP:
		return
	_t += dt
	_air_t = 0.0 if _grounded(p) else _air_t + dt
	if not is_instance_valid(car):
		_drop(p)
		return
	if not _shown and not _ok(p):
		abort(p)
		return
	if _stage == Stage.GO:
		_go(p)
	else:
		_run(p, dt)


func _go(p: Player) -> void :
	if _shown:
		if _t > GO_MAX + 0.6:
			_stage = Stage.STOP
		return
	if _t > GO_MAX + HANDS_WAIT or _moving(p):
		abort(p)
		return
	var feet =  _feet(p)
	var at =  car.global_transform * _spot
	var v =  p.velocity
	if Vector2(at.x - feet.x, at.z - feet.z).length() > ARRIVE or Vector2(v.x, v.z).length() > SETTLE_V:
		if _t > GO_MAX:
			abort(p)
		return
	if not _hands_ok(p):
		return
	var inv =  car.global_transform.affine_inverse()
	_spot = inv * feet
	var ag =  p.avatar.global_transform
	var root =  inv * Transform3D(ag.basis.orthonormalized(), Vector3(ag.origin.x, feet.y, ag.origin.z))
	_play(p, root)
	NetItems.car_door(p, car, panel, opening, Stage.PLAY, root)


func _run(p: Player, dt: float) -> void :
	_tt += dt
	if not _shown:
		var k =  float(motion.val("door", _tt, -1.0))
		if k >= 0.0 and _tt >= motion.touch_at:
			if absf(k - car.panel_k(panel)) > 0.001 and car.panel_blocked(panel, k, not opening, p.self_rids()):
				abort(p)
				return
			car.drive_panel(panel, k)
		if _moving(p):
			if _tt < motion.touch_at or _tt >= motion.free_at:
				_finish(p)
				return
	if _tt >= motion.T:
		_finish(p)


func _finish(p: Player) -> void :
	_let_door()
	if not _shown:
		_tell(p, Stage.STOP)
	if _tt >= motion.T:
		_drop(p)
	else:
		_fade()


func steer(p: Player, want: Vector3) -> Vector3:
	if not is_instance_valid(car):
		return want
	if _stage == Stage.PLAY:
		return Vector3(0.0, want.y, 0.0)
	if p._cmd != null and p._cmd.move.length() > IDLE_MOVE:
		return want
	var feet =  _feet(p)
	var at =  car.global_transform * _spot
	var d =  Vector2(at.x - feet.x, at.z - feet.z)
	var dist =  d.length()
	if dist < ARRIVE * 0.6:
		return Vector3(0.0, want.y, 0.0)
	var v =  d / dist * SPEED * clampf(dist / SLOW_IN, 0.35, 1.0)
	return Vector3(v.x, want.y, v.y)


func _weight() -> float:
	if motion == null:
		return 0.0
	var w =  smoothstep(0.0, 1.0, clampf(_tt / maxf(motion.fade_in, 0.01), 0.0, 1.0))
	if _tt > motion.fade_out:
		w = minf(w, 1.0 - smoothstep(0.0, 1.0, (_tt - motion.fade_out) / maxf(motion.T - motion.fade_out, 0.01)))
	return w


func present(p: Player, dt: float) -> void :
	if _shown and p.role == Player.Role.PUPPET and _stage != Stage.STOP:
		tick(p, dt)
	if motion == null or not is_instance_valid(car) or p.avatar == null:
		return
	var w =  _weight()
	if _stage == Stage.STOP:
		if _out_t < 0.0:
			return
		_out_t += dt
		w = _out_w * (1.0 - smoothstep(0.0, 1.0, _out_t / FADE_OUT))
		if _out_t >= FADE_OUT or p.seat != null or p.is_down():
			_drop(p)
			return
	var av =  p.avatar
	motion.live_k = car.panel_k(panel)
	var lead =  Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second if _stage == Stage.PLAY and not _shown else 0.0
	var f =  motion.frame(minf(_tt + lead, motion.T))
	var space =  car.shown_transform() * motion.root_local
	av.car_transit.frame = CarMotion.reframe(f, av.global_transform.affine_inverse() * space)
	var body =  w * (ARMED_BODY if _armed else 1.0)
	av.car_transit.weight = body
	if av.head_look != null:
		av.head_look.weight *= 1.0 - body
	_arms(p, f, space, w, dt)


func _arms(p: Player, f: Dictionary, space: Transform3D, w: float, dt: float) -> void :
	var ik =  p.avatar.arm_ik
	if ik == null:
		return
	if not ik.active:
		ik.active = true
		ik.arm_weight = 0.0
		ik.twist_weight = 0.0
		ik.recoil_lean = 0.0
		ik.recoil_twist = 0.0
	var base =  clampf(float(ik.arm_weight), 0.0, 1.0)
	ik.arm_weight = 1.0
	_raised = true
	for i in 2:
		var was =  base * float(ik.arm_weights[i])
		var hw =  float((f.hand_w as Array)[i]) * w
		if (_armed and i == (1 if _carry else 0)) or hw <= 0.001:
			ik.arm_weights[i] = was
			continue
		var home: Transform3D = ik.hand_sockets[i]
		var pole: Vector3 = ik.pole_dirs[i]
		if was < 0.999:
			home = (ik.animated_socket(i) as Transform3D).interpolate_with(home, was)
			pole = (ik.animated_pole(i) as Vector3).lerp(pole, was)
		var to =  space * Transform3D((f.hand_basis as Array)[i], (f.hand_pos as Array)[i])
		if _armed:
			var over =  (ik.animated_shoulder(i) as Vector3).distance_to(to.origin) - float(ik.arm_reach[i])
			_reach_k[i] = move_toward(_reach_k[i], 1.0 - smoothstep(REACH_OVER.x, REACH_OVER.y, over), dt / REACH_FADE)
			hw *= _reach_k[i]
		var pt: Vector3 = space.basis * ((f.pole as Array)[i] as Vector3)
		if was < 0.5:
			ik.hand_sockets[i] = to
			ik.pole_dirs[i] = pt.normalized() if pt.length_squared() > 1e-06 else pole
			ik.arm_weights[i] = lerpf(was, 1.0, smoothstep(0.0, 1.0, hw))
			continue
		ik.hand_sockets[i] = home.interpolate_with(to, hw)
		var pl =  pole.lerp(pt, hw)
		ik.pole_dirs[i] = pl.normalized() if pl.length_squared() > 1e-06 else pole
		ik.arm_weights[i] = was
