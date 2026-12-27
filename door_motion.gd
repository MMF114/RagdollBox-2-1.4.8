class_name DoorMotion
extends CarMotion

enum Act{PUSH, PULL, CLOSE, LOCKED}

const Leaf =  preload("res://scripts/world/door.gd")

const H_SHOULDER =  1.445
const SHOULDER_W =  0.21
const SIDE =  0.18
const PUSH_BACK =  0.34
const PUSH_SIDE =  0.06
const PUSH_LET =  deg_to_rad(50.0)
const PUSH_END =  0.6
const PUSH_ACC =  15.0
const PUSH_HIT =  1.6
const PUSH_RATE =  Vector2(1.6, 2.9)
const REACH =  0.58
const ARM =  0.56
const PRESS =  0.09
const NPC_SPEED =  1.4
const PLAYER_SPEED =  2.8
const DOOR_SPEED =  3.0
const ARC_PAD =  0.39
const PULL_BACK =  0.1
const PULL_ACC =  13.0
const PULL_STEP_V =  1.6
const PULL_TURN =  50.0
const PULL_FACE =  0.24
const PULL_ENTER =  deg_to_rad(50.0)
const PULL_FLEX =  28.0
const PULL_AIM =  22.0
const PULL_LEAD =  10.0
const PULL_RATE =  1.5
const PULL_RATE_NPC =  0.9
const PULL_MAX =  deg_to_rad(30.0)
const WALL_Z =  0.4
const ENTER_AT =  deg_to_rad(70.0)
const CLOSE_R =  0.44
const CLOSE_AHEAD =  [14.0, 24.0, 6.0]
const CLOSE_SWING =  0.3
const CLOSE_ARC =  deg_to_rad(28.0)
const REACH_LEAD =  0.34
const TAIL =  0.25
const LET_BLEND =  0.6
const SLIDE =  0.28
const HAND_CLEAR =  0.09
const LEAD_T =  0.1
const LEAD_BIAS =  deg_to_rad(1.2)
const GAP =  0.02
const BODY_PTS =  [[0.0, 0.0, 0.2], [0.18, 0.0, 0.13], [0.12, 0.24, 0.09], [0.12, -0.24, 0.09]]
const SIM_DT =  1.0 / 60.0

var act =  Act.PUSH
var inside =  false
var hand =  0
var space =  Transform3D.IDENTITY
var live: Leaf
var grabs: Array = []
var let_at =  INF
var touch_at =  INF
var enter_at =  INF
var enter_ang =  ENTER_AT
var free_t =  INF
var start_open =  0.0
var spot =  0
var speed =  NPC_SPEED
var vel0 =  Vector3.ZERO
var slow =  1.0
var fit =  true
var bump_t =  -1.0

var _inv =  Transform3D.IDENTITY
var _let_grip: Array = []
var _go_t =  INF


static func build(d: Leaf, av: PlayerAvatar, from_inside: bool, kind: int, use_right: bool, spot_i =  0, 
		v =  NPC_SPEED, vel =  Vector3.ZERO) -> DoorMotion:
	var m: DoorMotion = null
	var k =  1.0
	for i in 5:
		m = _make(d, av, from_inside, kind, use_right, spot_i, v, vel, k)
		if m.fit:
			break
		k *= 0.8
	return m


static func _make(d: Leaf, av: PlayerAvatar, from_inside: bool, kind: int, use_right: bool, spot_i: int, 
		v: float, vel: Vector3, k: float) -> DoorMotion:
	var m =  DoorMotion.new()
	m.glide = true
	m.slow = k
	m.speed = v
	m.spot = spot_i
	m.live = d
	m.act = kind
	m.inside = from_inside
	m.space = d._closed.orthonormalized()
	m._inv = m.space.affine_inverse()
	m._seat_world = m.space
	m.mirror = false
	m.start_open = d.angle()
	m.hand = 1 if use_right else 0
	m._start_standing(av)
	m.vel0 = m._inv.basis * Vector3(vel.x, 0.0, vel.z)
	m._carry()
	match kind:
		Act.PUSH:
			m._build_push()
		Act.PULL:
			m._build_pull()
		Act.CLOSE:
			m._build_close()
		Act.LOCKED:
			m._build_locked()
	m._bake()
	if kind == Act.PUSH or kind == Act.PULL:
		m._check()
	return m


func _moving() -> bool:
	return vel0.length() > 0.4


func _carry() -> void :
	if not _moving():
		return
	var h0: Vector3 = _cur("hips", Vector3.ZERO)
	(tracks["hips"] as Array)[0][2] = false
	_key("hips", -0.1, h0 - vel0.limit_length(speed) * 0.1)


func _go(t0: float, to: Vector3, to_yaw: float, v: float, stop_end: bool, stop_start =  false, v_in =  -1.0, v_out =  -1.0) -> float:
	stride_len = clampf(0.3 + 0.15 * v, STRIDE, 0.7)
	var h: Vector3 = _cur("hips", Vector3.ZERO)
	var d =  Vector2(to.x - h.x, to.z - h.z).length()
	var step =  d / maxi(1, ceili(d / stride_len)) if d > 0.1 else stride_len
	glide_v = Vector2(v_in, v_out)
	var te =  _walk(t0, to, to_yaw, step / maxf(v, 0.3) / CADENCE, stop_end, stop_start)
	glide_v = Vector2(-1.0, -1.0)
	return te


func _v_in() -> float:
	return minf(vel0.length(), speed) if _moving() else -1.0


func _grip_local(kind: int, fin: bool, ang =  0.0, press =  0.0) -> Array:
	var xf =  live.grip_xf(kind, fin, press)
	var door_at =  Transform3D(Basis(Vector3.DOWN, ang), Vector3.ZERO) * live.global_transform.affine_inverse() * xf
	door_at = _inv * live._closed.orthonormalized() * door_at
	return [door_at.origin, - door_at.basis.z.normalized(), door_at.basis.y.normalized()]


func _rest(j: int, t: float) -> Array:
	var h: Vector3 = val("hips", t, _cur("hips", Vector3.ZERO)) if not _baked.is_empty() else _cur("hips", Vector3.ZERO)
	var y =  float(_cur("yaw", 0.0))
	var l =  _lat(y) * (1.0 if j == 0 else -1.0)
	var fwd =  _yaw_dir(y)
	return [h + l * 0.22 + fwd * 0.06 + Vector3.DOWN * 0.18, (fwd * 0.3 + Vector3.DOWN).normalized(), l]


func _pole(j: int, yaw: float) -> Vector3:
	var b =  Basis(Vector3.UP, yaw * DEG)
	return b * Vector3(0.8 if j == 0 else -0.8, -1.0, -0.35)


func _pole_key(j: int, t: float, yaw: float) -> void :
	_k("po" if j == 0 else "pi", t, _pole(j, yaw))


func _face_yaw(from: Vector3, at: Vector3) -> float:
	return atan2(at.x - from.x, at.z - from.z) / DEG


func _stand_for(g: Vector3, j: int, toward_in: bool, back: float) -> Vector3:
	var fz =  1.0 if toward_in else -1.0
	var lat =  _lat(0.0 if toward_in else 180.0)
	var side =  lat * (SIDE if j == 0 else - SIDE)
	var s =  g - side - Vector3(0.0, 0.0, fz * back)
	return Vector3(s.x, 0.0, s.z)


func _reach(j: int, t0: float, t1: float, grip: Array) -> void :
	_hand_at(j, t0, _rest(j, t0), 0.0, true)
	var mid: Vector3 = (_rest(j, t0)[0] as Vector3).lerp(grip[0], 0.6) + Vector3.UP * 0.05
	_hand_pos(j, lerpf(t0, t1, 0.6), [mid, (grip[1] as Vector3).lerp(_rest(j, t0)[1], 0.3).normalized(), grip[2]])
	_w(j, lerpf(t0, t1, 0.45), 1.0, false)
	_hand_at(j, t1, grip, 1.0, true)
	_d(j, t1 - 0.04, 0.0)
	_d(j, t1 + 0.04, 1.0)


func _let(j: int, t0: float, kind: int, fin: bool, ang: float) -> void :
	var g: Array = _grip_local(kind, fin, ang)
	_let_grip = [g[0], kind, fin, j, Basis(Vector3.DOWN, ang).inverse() * (g[0] as Vector3)]
	var n =  Basis(Vector3.DOWN, ang) * Vector3(0.0, 0.0, 1.0 if fin else -1.0)
	_hand_at(j, t0 - 0.02, g, 1.0, true)
	_d(j, t0, 1.0)
	_d(j, t0 + 0.1, 0.0)
	_hand_pos(j, t0 + 0.14, [(g[0] as Vector3) + n * 0.09 + Vector3.DOWN * 0.03, g[1], g[2]])
	_w(j, t0 + 0.2, 1.0, false)
	var r =  _rest(j, t0 + 0.6)
	_hand_at(j, t0 + 0.6, r, 0.0, true)


func _door(t: float, ang: float, hold =  false) -> void :
	_k("dr", t, ang, hold)


func _hips_time(z: float, from_t: float, to_t: float, rising =  true) -> float:
	var t =  from_t
	while t <= to_t:
		var h: Vector3 = val("hips", t, Vector3.ZERO)
		if (h.z >= z) == rising:
			return t
		t += 1.0 / 120.0
	return to_t


func _shoulder(j: int, t: float) -> Vector3:
	var h: Vector3 = val("hips", t, Vector3.ZERO)
	var y =  float(val("yaw", t)) + float(val("twist", t)) * 0.5
	var fl =  float(val("flex", t)) * DEG
	return h + Vector3.UP * (H_SHOULDER - H_STAND) + _yaw_dir(y) * (0.04 + 0.5 * sin(fl))\
	+ _lat(y) * (SHOULDER_W if j == 0 else - SHOULDER_W)


func _lever_at(fin: bool, ang: float) -> Vector3:
	return _grip_local(Leaf.GRIP_LEVER, fin, ang)[0]


func _plan_open(t_go: float, acc: float, rate: float, t_end: float) -> void :
	var t =  t_go
	while t < t_end:
		t += 0.05
		_door(t, _open_curve(t - t_go, acc, rate))


func _open_curve(s: float, acc: float, rate: float) -> float:
	var ta =  rate / acc
	var th =  0.5 * acc * s * s if s < ta else 0.5 * acc * ta * ta + rate * (s - ta)
	return minf(th, Leaf.OPEN_MAX)


func _build_push() -> void :
	var j =  hand
	var sg =  1.0 if j == 0 else -1.0
	var g: Array = _grip_local(Leaf.GRIP_LEVER, false)
	var gp: Vector3 = g[0]
	var lane =  push_lane(live, gp.x, sg)
	var h0: Vector3 = _cur("hips", Vector3.ZERO)
	var zc =  gp.z - REACH
	var v_c =  PUSH_HIT * slow
	var v =  maxf(minf(speed, DOOR_SPEED) * slow, v_c)
	var t =  0.0
	var a0 =  Vector3(lane, 0.0, zc - 0.15)
	var end =  Vector3(lane - 0.06 * sg, 0.0, PUSH_END)
	var te =  0.0
	if h0.z < zc - 0.5:
		t = _go(0.0, a0, 0.0, maxf(speed * 0.85, v_c), false, not _moving(), _v_in(), v_c)
		te = _go(t, end, 0.0, (v_c + v) * 0.5, false, false, v_c, v)
	else:
		te = _go(0.0, end, 0.0, (v_c + v) * 0.5, false, not _moving(), _v_in(), v)
	_bake()
	var tc =  maxf(_hips_time(zc, 0.0, te), 0.3)
	var tr =  maxf(0.02, tc - REACH_LEAD)
	_gaze(0.0, gp, 0.0)
	_gaze(maxf(0.0, tr - 0.2), gp, 1.0)
	_reach(j, tr, tc, g)
	_pole_key(j, tr, 0.0)
	touch_at = tc
	var t_go =  tc + PRESS
	_go_t = t_go
	var rate =  clampf(1.25 * v + 0.3, PUSH_RATE.x, PUSH_RATE.y)
	_door(0.0, 0.0, true)
	_door(t_go, 0.0, true)
	var t_let =  t_go + 0.05
	while t_let < te:
		var th =  _open_curve(t_let - t_go, PUSH_ACC, rate)
		if th >= PUSH_LET or _shoulder(j, t_let).distance_to(_lever_at(false, th)) > ARM:
			break
		t_let += 1.0 / 60.0
	var th_let =  _open_curve(t_let - t_go, PUSH_ACC, rate)
	_plan_open(t_go, PUSH_ACC, rate, t_let + 0.6)
	_body(tr, {"flex": 6.0, "pitch": 1.0, "twist": 0.0})
	_body(tc, {"flex": 20.0, "pitch": 3.0, "twist": 6.0 * sg, "lean": 2.0 * sg})
	_body(lerpf(t_go, t_let, 0.6), {"flex": 16.0, "pitch": 5.0, "twist": 9.0 * sg, "lean": 3.0 * sg})
	let_at = t_let
	_let(j, t_let, Leaf.GRIP_LEVER, false, th_let)
	_body(t_let + 0.3, {"flex": 3.0, "pitch": 1.0, "twist": 0.0, "lean": 0.0})
	_gaze(t_let + 0.1, Vector3(lane, 1.5, 3.0), 0.0)
	grabs = [[tc - 0.04, t_let + 0.08, j, Leaf.GRIP_LEVER, false]]
	enter_at = t_let + 0.1
	enter_ang = maxf(0.0, _open_curve(enter_at - t_go, PUSH_ACC, rate) - deg_to_rad(15.0))
	free_t = maxf(t_let + 0.05, _hips_time(0.25, t_let, te))
	T = maxf(te, t_let + 0.35)
	_upright(T)
	fade_in = 0.16
	fade_out = T - TAIL
	end_root = Transform3D(Basis.IDENTITY, Vector3(end.x, float(a.g), end.z))


static func push_lane(d: Leaf, gx: float, sg: float) -> float:
	return clampf(gx - PUSH_SIDE * sg, d.size.x * 0.45, d.size.x * 0.75)


static func arc_r(d: Leaf) -> float:
	return d.size.x + ARC_PAD


static func polar(r: float, deg: float) -> Vector3:
	return Vector3(r * cos(deg_to_rad(deg)), 0.0, r * sin(deg_to_rad(deg)))


static func pull_spots(d: Leaf, gp: Vector3) -> Array:
	var rg =  arc_r(d)
	var a0 =  maxf(rad_to_deg(atan2(gp.z, gp.x)) + PULL_LEAD, rad_to_deg(asin(clampf(WALL_Z / rg, 0.0, 1.0))))
	var lane =  d.size.x * 0.6
	return [polar(rg, a0), polar(rg + PULL_BACK, a0 + 1.0), Vector3(lane, 0.0, 0.2), Vector3(lane, 0.0, -0.7)]


func _build_pull() -> void :
	var j =  hand
	var sg =  1.0 if j == 0 else -1.0
	var g: Array = _grip_local(Leaf.GRIP_LEVER, true)
	var gp: Vector3 = g[0]
	var pts =  pull_spots(live, gp)
	var s: Vector3 = pts[0]
	var s2: Vector3 = pts[1]
	var yaw =  _face_yaw(s, gp) - sg * PULL_AIM
	var tw =  _go(0.0, s, yaw, speed, true, not _moving(), _v_in())
	var tr =  maxf(0.05, tw - REACH_LEAD - 0.05)
	var tc =  maxf(tw - 0.05, tr + 0.3)
	_gaze(0.0, gp, 0.0)
	_gaze(maxf(0.0, tr - 0.2), gp, 1.0)
	_reach(j, tr, tc, g)
	_pole_key(j, tr, yaw)
	touch_at = tc
	var t_go =  maxf(tc + PRESS, tw)
	_go_t = t_go
	_door(0.0, 0.0, true)
	_door(t_go, 0.0, true)
	_body(tc, {"flex": PULL_FLEX, "pitch": 1.0, "lean": 0.0, "twist": 0.0})
	_body(t_go, {"flex": PULL_FLEX, "pitch": 0.0, "lean": 0.0, "twist": 0.0})
	var gentle =  speed <= NPC_SPEED
	var rate =  PULL_RATE_NPC if gentle else PULL_RATE
	var acc =  PULL_ACC * (rate / PULL_RATE)
	var t_back =  _go(t_go, s2, yaw - sg * PULL_TURN, PULL_STEP_V, true, false)
	_body(t_go + 0.2, {"flex": -8.0, "pitch": -6.0, "lean": 3.0 * sg, "twist": 10.0 * sg})
	_bake()
	var t_let =  t_go + 0.05
	while t_let < t_go + 0.5:
		var th =  _open_curve(t_let - t_go, acc, rate)
		var sh =  _shoulder(j, t_let)
		if th >= PULL_MAX or sh.distance_to(_lever_at(true, th)) > ARM or - sh.x * sin(th) + sh.z * cos(th) < PULL_FACE:
			break
		t_let += 1.0 / 60.0
	var th_let =  _open_curve(t_let - t_go, acc, rate)
	var w_let =  minf(acc * (t_let - t_go), rate)
	var tt =  t_go
	while tt < t_let:
		tt = minf(tt + 0.04, t_let)
		_door(tt, _open_curve(tt - t_go, acc, rate))
	_door(t_let + 0.4, minf(th_let + w_let * 0.4, Leaf.OPEN_MAX))
	let_at = t_let
	_let(j, t_let, Leaf.GRIP_LEVER, true, th_let)
	grabs = [[tc - 0.04, t_let + 0.08, j, Leaf.GRIP_LEVER, true]]
	var d_in: Vector3 = pts[2]
	var d_out: Vector3 = pts[3]
	var t_in =  maxf(maxf(t_back, t_let + 0.15), t_let + maxf(0.0, PULL_ENTER - th_let) / maxf(w_let, 0.3)) + (1.0 - slow) * 1.2
	_body(t_in, {"flex": 2.0, "pitch": 0.0, "lean": 0.0, "twist": 0.0})
	var t_mid =  _go(t_in, d_in, _face_yaw(s2, d_out), speed, false, true, -1.0, speed)
	var te =  _go(t_mid, d_out, 180.0, speed, false, false, speed, speed)
	enter_at = t_in
	enter_ang = maxf(0.0, minf(th_let + w_let * (t_in - t_let) * 0.6, deg_to_rad(80.0)) - deg_to_rad(10.0))
	free_t = t_in
	_upright(te)
	_gaze(t_let + 0.1, Vector3(d_out.x, 1.5, -2.0), 0.0)
	T = te
	fade_in = 0.16
	fade_out = te - TAIL
	end_root = Transform3D(Basis(Vector3.UP, PI), Vector3(d_out.x, float(a.g), d_out.z))


func close_spot(ang: float, k: int) -> Vector3:
	return polar(live.size.x + CLOSE_R, rad_to_deg(ang) - CLOSE_AHEAD[k])


static func close_via(d: Leaf, from: Vector3) -> bool:
	return from.z < 0.05


func _build_close() -> void :
	var j =  hand
	var th =  start_open
	if inside:
		_build_close_push(j, th)
		return
	var c =  close_spot(th, spot)
	var edge: Array = _grip_local(Leaf.GRIP_EDGE, false, th)
	var ep: Vector3 = edge[0]
	var yaw =  _face_yaw(c, Vector3(ep.x, 0.0, ep.z))
	var h0: Vector3 = _cur("hips", Vector3.ZERO)
	var t =  0.0
	if close_via(live, h0):
		var via =  Vector3(live.size.x * 0.55, 0.0, 0.45)
		t = _go(0.0, via, _face_yaw(h0, via), speed, false, not _moving())
	var tw =  _go(t, c, yaw, speed, true, t == 0.0 and not _moving())
	var tr =  maxf(0.05, tw - REACH_LEAD)
	var tc =  maxf(tw - 0.04, tr + 0.3)
	_gaze(0.0, ep, 0.0)
	_gaze(maxf(0.0, tr - 0.2), ep, 1.0)
	_reach(j, tr, tc, edge)
	_pole_key(j, tr, yaw)
	touch_at = tc
	var t0 =  maxf(tc + 0.04, tw)
	_door(0.0, th, true)
	_door(t0, th, true)
	var t_let =  t0 + CLOSE_SWING
	var th_let =  maxf(th - CLOSE_ARC, deg_to_rad(8.0))
	var w_let =  2.0 * (th - th_let) / CLOSE_SWING
	_door(lerpf(t0, t_let, 0.5), th - (th - th_let) * 0.25)
	_door(t_let, th_let)
	_door(t_let + 0.3, maxf(th_let - w_let * 0.3, -0.05))
	var hc: Vector3 = Vector3(c.x, h0.y, c.z)
	var back =  _yaw_dir(yaw) * -0.07
	_k("hips", lerpf(t0, t_let, 0.6), hc + back + Vector3(0.0, -0.025, 0.0))
	_body(lerpf(t0, t_let, 0.6), {"flex": -4.0, "pitch": -3.0, "twist": 12.0 * (1.0 if j == 0 else -1.0)})
	let_at = t_let
	_let(j, t_let, Leaf.GRIP_EDGE, false, th_let)
	grabs = [[tc - 0.04, t_let + 0.08, j, Leaf.GRIP_EDGE, false]]
	free_t = t_let + 0.05
	var te =  t_let + 0.4
	_k("hips", te, hc, true)
	_upright(te)
	_gaze(te, ep, 0.0)
	T = te
	fade_in = 0.16
	fade_out = te - TAIL
	end_root = Transform3D(Basis.IDENTITY, Vector3(c.x, float(a.g), c.z))


func _build_close_push(j: int, th: float) -> void :
	var lever: Array = _grip_local(Leaf.GRIP_LEVER, true, th)
	var gp: Vector3 = lever[0]
	var n =  Basis(Vector3.DOWN, th) * Vector3(0.0, 0.0, 1.0)
	var s =  gp + n * 0.45 - Vector3(0.0, gp.y, 0.0)
	var yaw =  _face_yaw(s, Vector3(gp.x, 0.0, gp.z))
	var tw =  _go(0.0, s, yaw, speed, false, not _moving())
	var tr =  maxf(0.05, tw - REACH_LEAD)
	var tc =  maxf(tw - 0.04, tr + 0.3)
	_gaze(maxf(0.0, tr - 0.2), gp, 1.0)
	_reach(j, tr, tc, lever)
	_pole_key(j, tr, yaw)
	touch_at = tc
	var t0 =  tc + 0.04
	_door(0.0, th, true)
	_door(t0, th, true)
	var step =  s - n * 0.32
	var ts =  _go(t0, step, yaw, 0.8, true, false)
	var t_let =  t0 + CLOSE_SWING
	var th_let =  maxf(th - CLOSE_ARC, deg_to_rad(8.0))
	var w_let =  2.0 * (th - th_let) / CLOSE_SWING
	_door(lerpf(t0, t_let, 0.5), th - (th - th_let) * 0.25)
	_door(t_let, th_let)
	_door(t_let + 0.3, maxf(th_let - w_let * 0.3, -0.05))
	_body(lerpf(tc, t_let, 0.5), {"flex": 10.0, "pitch": 4.0})
	let_at = t_let
	_let(j, t_let, Leaf.GRIP_LEVER, true, th_let)
	grabs = [[tc - 0.04, t_let + 0.08, j, Leaf.GRIP_LEVER, true]]
	free_t = t_let + 0.05
	var te =  maxf(ts, t_let + 0.35)
	_upright(te)
	_gaze(te, gp, 0.0)
	T = te
	fade_in = 0.16
	fade_out = te - TAIL
	end_root = Transform3D(Basis.IDENTITY, Vector3(step.x, float(a.g), step.z))


func _build_locked() -> void :
	var j =  hand
	var g: Array = _grip_local(Leaf.GRIP_LEVER, inside)
	var gp: Vector3 = g[0]
	var s =  _stand_for(gp, j, not inside, PUSH_BACK)
	var yaw =  (0.0 if not inside else 180.0)
	var tw =  _go(0.0, s, yaw, speed, true, not _moving())
	_gaze(maxf(0.05, tw - 0.45), gp, 1.0)
	var tr =  maxf(0.05, tw - REACH_LEAD)
	var tc =  tw + 0.08
	_reach(j, tr, tc, g)
	_pole_key(j, tr, yaw)
	touch_at = tc
	_door(0.0, 0.0, true)
	_body(tc + 0.2, {"flex": 6.0, "pitch": 2.0})
	_body(tc + 0.45, {"flex": 2.0, "pitch": 0.0})
	var t_let =  tc + Leaf.RATTLE + 0.15
	let_at = t_let
	_let(j, t_let, Leaf.GRIP_LEVER, inside, 0.0)
	grabs = [[tc - 0.04, t_let + 0.08, j, Leaf.GRIP_LEVER, inside]]
	free_t = t_let + 0.05
	var back =  s - _yaw_dir(yaw) * 0.25
	var te =  _go(t_let + 0.05, back, yaw, 1.0, true, true)
	_upright(te)
	_gaze(te, gp, 0.0)
	T = te
	fade_in = 0.18
	fade_out = te - TAIL
	end_root = Transform3D(Basis(Vector3.UP, yaw * DEG), Vector3(back.x, float(a.g), back.z))


func leaf_gap(p: Vector2, th: float) -> float:
	var dir =  Vector2(cos(th), sin(th))
	var nin =  Vector2( - sin(th), cos(th))
	var u =  p.dot(dir)
	var v =  p.dot(nin)
	var du =  maxf(0.0, maxf( - u, u - live.size.x))
	var dv =  maxf(0.0, maxf(v, - live.size.z - v))
	return sqrt(du * du + dv * dv)


func body_gap(t: float, th: float) -> float:
	var h: Vector3 = val("hips", t, Vector3.ZERO)
	var y =  float(val("yaw", t))
	var f =  _yaw_dir(y)
	var l =  _lat(y)
	var best =  INF
	for q in BODY_PTS:
		var p =  h + f * float(q[0]) + l * float(q[1])
		best = minf(best, leaf_gap(Vector2(p.x, p.z), th) - float(q[2]))
	for nm in SEAT_FEET:
		var fp: Vector3 = val(nm, t, h)
		var fd =  _yaw_dir(float(val(nm + "_yaw", t)))
		var toe =  fp + fd * 0.1
		best = minf(best, leaf_gap(Vector2(toe.x, toe.z), th) - 0.07)
	return best


func sim_door(t_end: float) -> PackedFloat32Array:
	var out =  PackedFloat32Array()
	var inertia =  live._inertia
	var cap =  Leaf.BODY_PUSH * live._pivot.x
	var th =  start_open
	var w =  0.0
	var t =  0.0
	while t <= t_end:
		var g =  grab_at(t)
		var tau =  0.0
		if not g.is_empty() and t >= touch_at and t >= _go_t:
			var want =  clampf(door_rate(t) + (door_at(t) - th) / Leaf.FOLLOW_TAU, - Leaf.FOLLOW_MAX, Leaf.FOLLOW_MAX)
			tau = clampf(inertia * (want - w) / SIM_DT, - cap, cap)
		if absf(w) > 0.0001:
			tau -= signf(w) * minf(Leaf.HINGE_FRICTION, inertia * absf(w) / SIM_DT)
			tau -= signf(w) * live._air * w * w
		w += tau / inertia * SIM_DT
		th += w * SIM_DT
		if th > Leaf.OPEN_MAX:
			th = Leaf.OPEN_MAX
			w = minf(w, 0.0)
		elif th < 0.0:
			th = 0.0
			w = maxf(w, 0.0)
		out.append(th)
		t += SIM_DT
	return out


func _check() -> void :
	var sim =  sim_door(T)
	var from =  0 if act == Act.PUSH else int(let_at / SIM_DT)
	for i in range(from, sim.size()):
		if body_gap(i * SIM_DT, sim[i]) < GAP:
			fit = false
			bump_t = i * SIM_DT
			return


func grab_at(t: float) -> Array:
	for g in grabs:
		if t >= float(g[0]) and t <= float(g[1]):
			return g
	return []


func door_at(t: float) -> float:
	return float(val("dr", t, start_open))


func door_rate(t: float) -> float:
	return (door_at(t + 0.02) - door_at(t - 0.02)) / 0.04


func live_frame(t: float) -> Dictionary:
	var f =  frame(t)
	if live == null or not is_instance_valid(live):
		return f
	for j in 2:
		var dw =  clampf(float(val("ho_d" if j == 0 else "hi_d", t, 0.0)), 0.0, 1.0)
		if dw <= 0.0:
			continue
		var g =  grab_at(t)
		if g.is_empty() or int(g[2]) != j:
			continue
		var xf =  Transform3D(Basis(Vector3.DOWN, _lead(bool(g[4]), t)), Vector3.ZERO) * _inv * live.grip_xf(int(g[3]), bool(g[4]))
		var idx =  1 if j == 0 else 0
		var hp: Array = (f.hand_pos as Array).duplicate()
		var hb: Array = (f.hand_basis as Array).duplicate()
		hp[idx] = (hp[idx] as Vector3).lerp(xf.origin, dw)
		hb[idx] = Basis((hb[idx] as Basis).get_rotation_quaternion().slerp(xf.basis.orthonormalized().get_rotation_quaternion(), dw))
		f.hand_pos = hp
		f.hand_basis = hb
	if not _let_grip.is_empty() and t >= let_at - 0.05 and t <= let_at + LET_BLEND:
		var hp2: Array = (f.hand_pos as Array).duplicate()
		var ix =  1 if int(_let_grip[3]) == 0 else 0
		var fin =  bool(_let_grip[2])
		var ld =  _lead(fin, t)
		if ld != 0.0 and t >= let_at:
			hp2[ix] = (hp2[ix] as Vector3).lerp(_slide_off(fin, t, ld), 1.0 - smoothstep(0.0, 1.0, (t - let_at - SLIDE) / (LET_BLEND - SLIDE)))
		else:
			hp2[ix] = _clear_of_leaf(hp2[ix] as Vector3, fin, t)
		f.hand_pos = hp2
	return f


func _slide_off(fin: bool, t: float, ld: float) -> Vector3:
	var at: Vector3 = _let_grip[4]
	var s =  smoothstep(0.0, 1.0, clampf((t - let_at) / SLIDE, 0.0, 1.0))
	var u =  lerpf(at.x, live.size.x + 0.16, s)
	var nz =  1.0 if fin else -1.0
	var face =  0.0 if fin else - live.size.z
	return Basis(Vector3.DOWN, live.angle() + ld) * Vector3(u, at.y, face + nz * 0.12)


func _lead(fin: bool, t: float) -> float:
	var face =  1.0 if fin else -1.0
	var rate =  maxf(live.angular_velocity.dot(live.axis()) * face, maxf(door_rate(t), door_rate(t + LEAD_T)) * face)
	if rate <= 0.0:
		return 0.0
	return (rate * LEAD_T + LEAD_BIAS) * face


func _clear_of_leaf(p: Vector3, fin: bool, t: float) -> Vector3:
	var leaf =  space * Transform3D(Basis(Vector3.DOWN, _lead(fin, t)), Vector3.ZERO) * _inv * live.global_transform
	var lx =  leaf.affine_inverse() * (space * p)
	if lx.x < -0.05 or lx.x > live.size.x + 0.15 or lx.y < 0.0 or lx.y > live.size.y:
		return p
	var nz =  1.0 if fin else -1.0
	var face =  0.0 if fin else - live.size.z
	var d =  (lx.z - face) * nz
	if d >= HAND_CLEAR:
		return p
	lx.z += (HAND_CLEAR - d) * nz
	return _inv * (leaf * lx)


func weight_at(t: float) -> float:
	var w =  smoothstep(0.0, 1.0, t / maxf(fade_in, 0.01))
	if t > fade_out:
		w = minf(w, 1.0 - smoothstep(0.0, 1.0, (t - fade_out) / maxf(T - fade_out, 0.01)))
	return w


func root_at(t: float) -> Vector3:
	var h: Vector3 = val("hips", t, Vector3.ZERO)
	return space * Vector3(h.x, float(a.g), h.z)


func yaw_at(t: float) -> float:
	var y =  float(val("yaw", t)) * DEG
	var d =  space.basis * Vector3(sin(y), 0.0, cos(y))
	return atan2( - d.x, - d.z)
