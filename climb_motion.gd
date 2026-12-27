class_name ClimbMotion
extends RefCounted

enum From{GROUND, AIR, WATER}
enum Foot{GROUND, WALL, TOP, FREE, SWING, AIR}

const HIPS =  0.924
const CAP =  0.85
const ANKLE =  0.092
const FOOT_X =  0.1
const WALL_Z =  -0.075
const WALL_FLOOR =  0.12
const FREE_DROP =  0.78
const PALM_Y =  0.035
const WRIST_Z =  -0.01
const REACH_S =  0.16
const LET_GO_S =  0.2
const SWING_LIFT =  0.1
const LIP_CLEAR =  0.16
const KICK_HZ =  1.4
const RISE_MAX =  2.7
const NEAR_START =  0.38
const APPROACH_V =  1.5
const APPROACH_MAX =  0.35
const REACH_HIGH_S =  0.28
const V_CAP =  3.0
const V_CAP_WATER =  4.0
const MID_GAP =  0.1
const LOW_BEGIN_MAX =  0.5
const BEGIN_MAX =  0.6
const OVER_K =  0.78
const OVER_STEP_S =  0.36
const OVER_DROP_S =  0.2
const OVER_CLEAR =  0.4
const OVER_FOOT =  0.12
const BEYOND =  1.0
const OVER_K_MID =  0.9
const OVER_K_LOW =  1.2
const OVER_LAND_S =  0.3
const LEAN_HIP =  0.45
const LEAN_BLEND =  0.6
const SIDE_T =  0.45
const OVER_DEEP =  0.65
const OVER_DEEP_S =  0.5
const HOP_APEX =  0.56
const HOP_RISE =  0.16
const HOP_LEAD =  Vector3(0.0, -0.22, 0.3)
const HOP_TRAIL =  Vector3(0.26, -0.14, -0.06)

var tier =  ClimbProbe.Tier.MID
var from =  From.GROUND
var rise =  1.2
var back =  0.4
var stand_z =  0.33
var stand_y =  0.0
var wall =  true
var free_hands =  false
var hand_x =  Vector2(0.2, 0.2)
var crouch =  false
var start_hips =  Vector3.INF
var start_vel =  Vector3.ZERO
var dur =  1.0
var t0 =  0.0
var plant =  0.0
var release =  1.0
var hands_on =  true
var over =  false
var wall_t =  0.1
var drop =  0.0
var lean =  0.0
var hand_y =  Vector2.ZERO
var step_t =  -1.0
var start_x =  0.0

var _k: Array = []
var _m0 =  Vector3.ZERO
var _holds: Array = [[], []]
var _hands: Array = [[], []]
var _floor =  0.0
var _o =  0.0
var _f =  1.0


func build() -> void :
	rise = clampf(rise, ClimbProbe.MIN_RISE * 0.5, RISE_MAX)
	var g =  - rise
	var h =  HIPS
	var d0 =  maxf(back, 0.05)
	var lead_in =  0.0
	var near =  NEAR_START + lean * rise
	if from != From.AIR and d0 > near + 0.02:
		lead_in = minf((d0 - near) / APPROACH_V, APPROACH_MAX)
	var d =  near if lead_in > 0.0 else d0
	step_t = -1.0
	_o = 0.0
	_f = 1.0
	var s =  stand_z
	var ys =  stand_y
	var top =  Vector3(0.0, ys + h, s)
	var lead_top =  Vector3( - FOOT_X, ys + ANKLE, s - 0.02)
	var trail_top =  Vector3(FOOT_X, ys + ANKLE, s + 0.02)
	var lead_ground =  Vector3( - FOOT_X, g + ANKLE, - d + 0.04)
	var trail_ground =  Vector3(FOOT_X, g + ANKLE, - d - 0.02)
	_floor = g
	_k = []
	_holds = [[], []]
	_hands = [[], []]
	hands_on = tier != ClimbProbe.Tier.LOW
	match tier:
		_ when over:
			_build_over(g, h, d, s, ys)
		ClimbProbe.Tier.LOW:
			dur = 0.55 + 0.25 * rise
			plant = 0.26
			release = 0.62
			var plant_y =  maxf(g + h + 0.03, 0.34 + ys * 0.5)
			_key(0.0, Vector3(0.0, g + h, - d), Vector3.ZERO, Vector3.ZERO)
			_key(0.2, Vector3(0.0, g + h - 0.05 - 0.04 * rise, lerpf( - d, -0.26, 0.55)), Vector3(10, -2, 3), Vector3(7, 2, -2))
			_key(0.44, Vector3(0.0, plant_y, -0.24), Vector3(16, -6, 6), Vector3(10, 4, -4))
			_key(0.68, Vector3(0.0, 0.7 + ys, -0.02 + 0.3 * s), Vector3(12, -3, 3), Vector3(8, 2, -2))
			_key(0.86, Vector3(0.0, 0.88 + ys, 0.85 * s), Vector3(5, -1, 1), Vector3(3, 0, 0))
			_key(1.0, top, Vector3.ZERO, Vector3.ZERO)
			_hold(1, Foot.GROUND, 0.0, 0.12, lead_ground)
			_hold(1, Foot.TOP, 0.42, 1.0, lead_top)
			_ground(0, trail_ground, 0.02, 0.22, 0.5, -0.45)
			_hold(0, Foot.TOP, 0.84, 1.0, trail_top)
			if free_hands:
				_hands[0] = [plant, release, Vector3(hand_x.x + 0.04, PALM_Y + hand_y.x, 0.1)]
		ClimbProbe.Tier.MID:
			dur = 0.72 + 0.15 * rise
			plant = 0.16
			release = 0.8
			var jump_y =  minf(maxf(g + h + 0.16, -0.24), 0.05)
			_key(0.0, Vector3(0.0, g + h, - d), Vector3.ZERO, Vector3.ZERO)
			_key(0.16, Vector3(0.0, g + h - 0.08, lerpf( - d, -0.3, 0.8)), Vector3(10, 0, 0), Vector3(22, 0, 0))
			_key(0.3, Vector3(0.0, jump_y, -0.27), Vector3(18, -2, 2), Vector3(32, 1, -1))
			_key(0.46, Vector3(0.0, 0.12, -0.21), Vector3(30, -4, 3), Vector3(46, 2, -2))
			_key(0.64, Vector3(0.0, 0.4, -0.06), Vector3(34, -8, 6), Vector3(40, 4, -4))
			_key(0.82, Vector3(0.0, 0.7 + ys * 0.5, 0.18), Vector3(14, -3, 2), Vector3(18, 2, -1))
			_key(1.0, top, Vector3.ZERO, Vector3.ZERO)
			_ground(1, lead_ground, 0.01, 0.15, 0.24, -0.34)
			_hold(1, Foot.WALL if wall else Foot.FREE, 0.32, 0.5, Vector3( - FOOT_X - 0.02, -0.62, 0.0))
			_hold(1, Foot.TOP, 0.63, 1.0, lead_top)
			_ground(0, trail_ground, 0.04, 0.2, 0.3, -0.52)
			_hold(0, Foot.WALL if wall else Foot.FREE, 0.38, 0.7, Vector3(FOOT_X + 0.02, -0.72, 0.0))
			_hold(0, Foot.TOP, 0.9, 1.0, trail_top)
			_hands[0] = [plant, release, Vector3(hand_x.x, PALM_Y + hand_y.x, WRIST_Z)]
			_hands[1] = [plant, release, Vector3( - hand_x.y, PALM_Y + hand_y.y, WRIST_Z)]
		_:
			dur = 1.45 + 0.35 * clampf(rise - 1.5, 0.0, 1.2)
			if from == From.WATER:
				dur = 1.15 + 0.1 * clampf(rise - 1.5, 0.0, 1.2)
			plant = 0.18
			release = 0.88
			var catch_y =  maxf(g + h + 0.05, -0.97)
			var hang_y =  maxf(catch_y - 0.04, g + h - 0.1)
			_key(0.0, Vector3(0.0, g + h, - d), Vector3.ZERO, Vector3.ZERO)
			_key(0.1, Vector3(0.0, g + h - 0.12, lerpf( - d, -0.3, 0.7)), Vector3(6, 0, 0), Vector3(10, 0, 0))
			_key(0.19, Vector3(0.0, catch_y, -0.25), Vector3(2, 0, 0), Vector3(-4, 0, 0))
			_key(0.27, Vector3(0.0, hang_y, -0.23), Vector3(-3, 0, 0), Vector3(-8, 0, 0))
			_key(0.47, Vector3(0.0, -0.5, -0.21), Vector3(4, -2, 1), Vector3(10, 1, -1))
			_key(0.58, Vector3(0.0, -0.14, -0.21), Vector3(20, -3, 2), Vector3(36, 2, -1))
			_key(0.67, Vector3(0.0, 0.12, -0.21), Vector3(30, -4, 3), Vector3(46, 2, -2))
			_key(0.8, Vector3(0.0, 0.4, -0.06), Vector3(34, -8, 6), Vector3(40, 4, -4))
			_key(0.91, Vector3(0.0, 0.7 + ys * 0.5, 0.18), Vector3(14, -3, 2), Vector3(18, 2, -1))
			_key(1.0, top, Vector3.ZERO, Vector3.ZERO)
			var foot_kind =  Foot.WALL if wall else Foot.FREE
			_ground(1, lead_ground, 0.0, 0.08, 0.1, -0.32)
			_hold(1, foot_kind, 0.21, 0.71, Vector3( - FOOT_X - 0.02, -0.62, 0.0))
			_hold(1, Foot.TOP, 0.81, 1.0, lead_top)
			_ground(0, trail_ground, 0.01, 0.09, 0.12, -0.45)
			_hold(0, foot_kind, 0.29, 0.86, Vector3(FOOT_X + 0.02, -0.74, 0.0))
			_hold(0, Foot.TOP, 0.96, 1.0, trail_top)
			_hands[0] = [plant, release, Vector3(hand_x.x, PALM_Y + hand_y.x, WRIST_Z)]
			_hands[1] = [plant, release, Vector3( - hand_x.y, PALM_Y + hand_y.y, WRIST_Z)]
	if lean > 0.0:
		_lean_keys(d)
	if start_x != 0.0:
		_side_keys()
	if lead_in > 0.0:
		_approach(lead_in, d0, g)
	if from != From.GROUND and start_hips != Vector3.INF:
		_start_mid()
	_m0 = _first_tangent()
	var cap =  V_CAP_WATER if from == From.WATER else V_CAP
	var peak =  _peak_speed()
	if peak > cap:
		dur *= peak / cap
		_m0 = _first_tangent()


func falls() -> bool:
	return over and drop < stand_y - 0.01


func _build_over(g: float, h: float, d: float, s: float, ys: float) -> void :
	var falls =  falls()
	var mid =  wall_t * 0.5
	var lead_wall =  Vector3( - FOOT_X, ANKLE, mid)
	var lead_off =  0.8 if falls else 0.84
	var foot_kind =  Foot.WALL if wall else Foot.FREE
	var lead_ground =  Vector3( - FOOT_X, g + ANKLE, - d + 0.04)
	var trail_ground =  Vector3(FOOT_X, g + ANKLE, - d - 0.02)
	if from == From.WATER or tier == ClimbProbe.Tier.HIGH:
		var k =  OVER_K
		var base =  1.15 + 0.1 * clampf(rise - 1.5, 0.0, 1.2)
		if from != From.WATER:
			base = 1.45 + 0.35 * clampf(rise - 1.5, 0.0, 1.2)
		dur = base + (OVER_DROP_S if falls else OVER_STEP_S)
		plant = 0.18 * k
		var catch_y =  maxf(g + h + 0.05, -0.97)
		var hang_y =  maxf(catch_y - 0.04, g + h - 0.1)
		_key(0.0, Vector3(0.0, g + h, - d), Vector3.ZERO, Vector3.ZERO)
		_key(0.1 * k, Vector3(0.0, g + h - 0.12, lerpf( - d, -0.3, 0.7)), Vector3(6, 0, 0), Vector3(10, 0, 0))
		_key(0.19 * k, Vector3(0.0, catch_y, -0.25), Vector3(2, 0, 0), Vector3(-4, 0, 0))
		_key(0.27 * k, Vector3(0.0, hang_y, -0.23), Vector3(-3, 0, 0), Vector3(-8, 0, 0))
		_key(0.47 * k, Vector3(0.0, -0.5, -0.21), Vector3(4, -2, 1), Vector3(10, 1, -1))
		_key(0.58 * k, Vector3(0.0, -0.14, -0.21), Vector3(20, -3, 2), Vector3(36, 2, -1))
		_key(0.67 * k, Vector3(0.0, 0.12, -0.21), Vector3(30, -4, 3), Vector3(46, 2, -2))
		_key(0.8 * k, Vector3(0.0, 0.4, -0.06), Vector3(34, -8, 6), Vector3(40, 4, -4))
		if from != From.WATER:
			_ground(1, lead_ground, 0.0, 0.08 * k, 0.1 * k, -0.32)
			_ground(0, trail_ground, 0.01 * k, 0.09 * k, 0.12 * k, -0.45)
		_hold(1, foot_kind, 0.21 * k, 0.71 * k, Vector3( - FOOT_X - 0.02, -0.62, 0.0))
		_hold(1, Foot.TOP, 0.81 * k, lead_off, lead_wall)
		_hold(0, foot_kind, 0.29 * k, 0.86 * k, Vector3(FOOT_X + 0.02, -0.74, 0.0))
		step_t = 0.81 * k
	elif tier == ClimbProbe.Tier.MID:
		var k =  OVER_K_MID
		dur = 0.72 + 0.15 * rise + OVER_LAND_S
		plant = 0.16 * k
		var jump_y =  minf(maxf(g + h + 0.16, -0.24), 0.05)
		_key(0.0, Vector3(0.0, g + h, - d), Vector3.ZERO, Vector3.ZERO)
		_key(0.16 * k, Vector3(0.0, g + h - 0.08, lerpf( - d, -0.3, 0.8)), Vector3(10, 0, 0), Vector3(22, 0, 0))
		_key(0.3 * k, Vector3(0.0, jump_y, -0.27), Vector3(18, -2, 2), Vector3(32, 1, -1))
		_key(0.46 * k, Vector3(0.0, 0.12, -0.21), Vector3(30, -4, 3), Vector3(46, 2, -2))
		_key(0.64 * k, Vector3(0.0, 0.4, -0.06), Vector3(34, -8, 6), Vector3(40, 4, -4))
		_ground(1, lead_ground, 0.01 * k, 0.15 * k, 0.24 * k, -0.34)
		_hold(1, foot_kind, 0.32 * k, 0.5 * k, Vector3( - FOOT_X - 0.02, -0.62, 0.0))
		_hold(1, Foot.TOP, 0.63 * k, lead_off, lead_wall)
		_ground(0, trail_ground, 0.04 * k, 0.2 * k, 0.3 * k, -0.52)
		_hold(0, foot_kind, 0.38 * k, 0.7 * k, Vector3(FOOT_X + 0.02, -0.72, 0.0))
		step_t = 0.63 * k
	else:
		_build_hop(g, h, d, s, ys, mid, falls)
		return
	if falls:
		release = 0.84
		_key(0.76, Vector3(0.0, 0.5, mid + 0.1), Vector3(22, -6, 4), Vector3(30, 3, -3))
		_key(1.0, Vector3(0.0, ys + h, s), Vector3(8, -2, 1), Vector3(12, 1, -1))
		_hold(0, Foot.FREE, 0.84, 1.0, Vector3(FOOT_X, 0.0, BEYOND))
		_hold(1, Foot.FREE, 0.95, 1.0, Vector3( - FOOT_X, 0.0, BEYOND))
	else:
		release = 0.78
		var deep =  0.0 if from == From.WATER else clampf( - ys - ClimbProbe.STEP_DOWN, 0.0, OVER_DEEP)
		dur += OVER_DEEP_S * deep
		_key(0.74 - 0.15 * deep, Vector3(0.0, 0.52, mid + 0.1), Vector3(22, -6, 4), Vector3(30, 3, -3))
		_key(0.88 + minf(0.05, 0.13 * deep), Vector3(0.0, ys + h - 0.06, s - 0.12), Vector3(8, -2, 1), Vector3(10, 1, -1))
		_key(1.0, Vector3(0.0, ys + h, s), Vector3.ZERO, Vector3.ZERO)
		_hold(0, Foot.TOP, 0.82, 1.0, Vector3(FOOT_X, ys + ANKLE, s + 0.04))
		_hold(1, Foot.TOP, 0.97, 1.0, Vector3( - FOOT_X, ys + ANKLE, s - 0.02))
	_hands[0] = [plant, release, Vector3(hand_x.x, PALM_Y + hand_y.x, WRIST_Z)]
	_hands[1] = [plant, release, Vector3( - hand_x.y, PALM_Y + hand_y.y, WRIST_Z)]


func _build_hop(g: float, h: float, d: float, s: float, ys: float, mid: float, falls: bool) -> void :
	var y0 =  g + h
	var apex =  maxf(y0 + HOP_RISE, HOP_APEX)
	var land =  ys + h
	var deep =  0.0 if falls else clampf( - ys - ClimbProbe.STEP_DOWN, 0.0, OVER_DEEP)
	dur = 0.7 + 0.25 * rise + OVER_DEEP_S * deep
	plant = 0.3
	release = 0.6
	step_t = 0.3
	_key(0.0, Vector3(0.0, y0, - d), Vector3.ZERO, Vector3.ZERO)
	_key(0.16, Vector3(0.0, y0 - 0.09, lerpf( - d, -0.34, 0.45)), Vector3(8, 0, 0), Vector3(14, 0, 0))
	_key(0.38, Vector3(0.0, lerpf(y0, apex, 0.75), -0.3), Vector3(14, -4, 3), Vector3(20, 3, -2))
	_key(0.56, Vector3(0.0, apex, mid - 0.02), Vector3(20, -6, 4), Vector3(26, 4, -3))
	_hold(1, Foot.GROUND, 0.0, 0.14, Vector3( - FOOT_X, g + ANKLE, - d + 0.04))
	_hold(1, Foot.AIR, 0.34, 0.6, HOP_LEAD + Vector3( - FOOT_X, 0.0, 0.0))
	_hold(0, Foot.GROUND, 0.0, 0.3, Vector3(FOOT_X, g + ANKLE, - d - 0.02))
	_hold(0, Foot.AIR, 0.5, 0.7, HOP_TRAIL + Vector3(FOOT_X, 0.0, 0.0))
	if falls:
		_key(0.78, Vector3(0.0, lerpf(apex, land, 0.5), s - 0.12), Vector3(12, -3, 2), Vector3(16, 2, -2))
		_key(1.0, Vector3(0.0, land, s), Vector3(8, -2, 1), Vector3(12, 1, -1))
		_hold(1, Foot.FREE, 0.86, 1.0, Vector3( - FOOT_X, 0.0, BEYOND))
		_hold(0, Foot.FREE, 0.92, 1.0, Vector3(FOOT_X, 0.0, BEYOND))
	else:
		_key(0.74, Vector3(0.0, lerpf(apex, land, 0.55), s - 0.14), Vector3(12, -3, 2), Vector3(16, 2, -2))
		_key(0.88, Vector3(0.0, land - 0.09, s - 0.03), Vector3(10, 0, 0), Vector3(14, 0, 0))
		_key(1.0, Vector3(0.0, land, s), Vector3.ZERO, Vector3.ZERO)
		_hold(1, Foot.TOP, 0.8, 1.0, Vector3( - FOOT_X, ys + ANKLE, s + 0.1))
		_hold(0, Foot.TOP, 0.9, 1.0, Vector3(FOOT_X, ys + ANKLE, s - 0.1))


func _side_keys() -> void :
	for k in _k:
		var p: Vector3 = k[1]
		p.x = start_x * (1.0 - smoothstep(0.0, SIDE_T, float(k[0])))
		k[1] = p
	for side in 2:
		for hd in _holds[side]:
			if int(hd[2]) == Foot.GROUND:
				hd[3] = (hd[3] as Vector3) + Vector3(start_x * (1.0 - smoothstep(0.0, SIDE_T, float(hd[0]))), 0.0, 0.0)


func _lean_keys(d: float) -> void :
	var pitch =  rad_to_deg(atan(lean))
	for i in range(1, _k.size()):
		var k: Array = _k[i]
		var p: Vector3 = k[1]
		if p.z >= 0.0:
			continue
		var push =  lean * minf(p.y - LEAN_HIP, 0.0)
		if push >= 0.0:
			continue
		p.z = maxf(p.z + push, minf(p.z, - d))
		k[1] = p
		var w =  clampf((LEAN_HIP - p.y) / LEAN_BLEND, 0.0, 1.0)
		k[2] = (k[2] as Vector3) + Vector3(pitch * w, 0.0, 0.0)
		k[3] = (k[3] as Vector3) + Vector3(pitch * w, 0.0, 0.0)


func _start_mid() -> void :
	var cut =  0.4 if tier == ClimbProbe.Tier.LOW else plant
	var begin =  cut
	if from == From.WATER:
		begin = 0.0
	else:
		var most =  LOW_BEGIN_MAX if tier == ClimbProbe.Tier.LOW else BEGIN_MAX
		for k in _k:
			if float(k[0]) >= cut and (k[1] as Vector3).y <= start_hips.y + 0.02 and float(k[0]) <= most:
				begin = maxf(begin, float(k[0]))
	var pel =  pelvis(begin)
	var tho =  thorax(begin)
	var keep: Array = []
	for k in _k:
		if float(k[0]) > begin + MID_GAP and float(k[0]) > cut + 0.001:
			keep.append(k)
	_k = [[begin, start_hips, pel, tho]]
	_k.append_array(keep)
	t0 = begin
	for side in 2:
		var list: Array = _holds[side]
		var out: Array = []
		for hd in list:
			if int(hd[2]) == Foot.GROUND:
				continue
			out.append(hd)
		if out.is_empty() or float(out[0][0]) > begin:
			out.push_front([begin, begin, Foot.FREE, Vector3((1.0 if side == 0 else -1.0) * FOOT_X, 0.0, 0.0)])
		_holds[side] = out


func _ground(side: int, at: Vector3, leave: float, land: float, until: float, near: float) -> void :
	near -= lean * rise
	if at.z >= near - 0.08:
		_hold(side, Foot.GROUND, 0.0, until, at)
		return
	_hold(side, Foot.GROUND, 0.0, leave, at)
	_hold(side, Foot.GROUND, land, until, Vector3(at.x, at.y, near))


func _approach(lead_in: float, d0: float, g: float) -> void :
	var total =  dur + lead_in
	_o = lead_in / total
	_f = dur / total
	for k in _k:
		k[0] = at(float(k[0]))
	for side in 2:
		for hd in _holds[side]:
			hd[0] = at(float(hd[0]))
			hd[1] = at(float(hd[1]))
		var hp: Array = _hands[side]
		if not hp.is_empty():
			hp[0] = at(float(hp[0]))
			hp[1] = at(float(hp[1]))
	plant = at(plant)
	release = at(release)
	var first: Array = _k[0]
	_k.push_front([0.0, Vector3(start_x, g + HIPS, - d0), Vector3.ZERO, Vector3.ZERO])
	first[2] = Vector3(4, 0, 0)
	first[3] = Vector3(6, 0, 0)
	(_holds[1] as Array).push_front([0.0, _o * 0.15, Foot.GROUND, Vector3(start_x - FOOT_X, g + ANKLE, - d0 + 0.04)])
	(_holds[0] as Array).push_front([0.0, _o * 0.5, Foot.GROUND, Vector3(start_x + FOOT_X, g + ANKLE, - d0 - 0.02)])
	dur = total


func at(x: float) -> float:
	return _o + x * _f


func _raw(t: float) -> float:
	return clampf((t - _o) / _f, 0.0, 1.0)


func _first_tangent() -> Vector3:
	if _k.size() < 2:
		return Vector3.ZERO
	var v =  start_vel
	if from == From.GROUND:
		v.y = 0.0
	v = v.limit_length(V_CAP_WATER if from == From.WATER else V_CAP) * dur
	var h =  float(_k[1][0]) - float(_k[0][0])
	var sec =  ((_k[1][1] as Vector3) - (_k[0][1] as Vector3)) / maxf(h, 0.0001)
	var out =  Vector3.ZERO
	for c in 3:
		if v[c] * sec[c] > 0.0:
			out[c] = signf(v[c]) * minf(absf(v[c]), 3.0 * absf(sec[c]))
	return out


func _peak_speed() -> float:
	var n =  80
	var a =  t0
	var peak =  0.0
	var prev =  hips(a)
	for i in range(1, n + 1):
		var t =  lerpf(a, 1.0, float(i) / float(n))
		var p =  hips(t)
		peak = maxf(peak, prev.distance_to(p) / maxf((t - lerpf(a, 1.0, float(i - 1) / float(n))) * dur, 1e-05))
		prev = p
	return peak


func _key(t: float, hips_at: Vector3, pel: Vector3, tho: Vector3) -> void :
	_k.append([t, hips_at, pel, tho])


func _hold(side: int, kind: int, ta: float, tb: float, at: Vector3) -> void :
	(_holds[side] as Array).append([ta, tb, kind, at])


func hips(t: float) -> Vector3:
	return _curve(t, 1)


func pelvis(t: float) -> Vector3:
	return _curve(t, 2)


func thorax(t: float) -> Vector3:
	return _curve(t, 3)


func capsule(t: float) -> Vector3:
	return hips(t) - Vector3(0.0, HIPS - CAP, 0.0)


func _curve(t: float, slot: int) -> Vector3:
	var n =  _k.size()
	if n == 0:
		return Vector3.ZERO
	if t <= float(_k[0][0]):
		return _k[0][slot]
	if t >= float(_k[n - 1][0]):
		return _k[n - 1][slot]
	var i =  0
	while i < n - 2 and t >= float(_k[i + 1][0]):
		i += 1
	var ta =  float(_k[i][0])
	var tb =  float(_k[i + 1][0])
	var hh =  tb - ta
	var u =  (t - ta) / hh
	var a: Vector3 = _k[i][slot]
	var b: Vector3 = _k[i + 1][slot]
	var ma =  _tan(i, slot) * hh
	var mb =  _tan(i + 1, slot) * hh
	var u2 =  u * u
	var u3 =  u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * a + (u3 - 2.0 * u2 + u) * ma + (-2.0 * u3 + 3.0 * u2) * b + (u3 - u2) * mb


func _tan(i: int, slot: int) -> Vector3:
	var n =  _k.size()
	if i == 0:
		return _m0 if slot == 1 else Vector3.ZERO
	if i >= n - 1:
		return Vector3.ZERO
	var h0 =  float(_k[i][0]) - float(_k[i - 1][0])
	var h1 =  float(_k[i + 1][0]) - float(_k[i][0])
	var d0 =  ((_k[i][slot] as Vector3) - (_k[i - 1][slot] as Vector3)) / h0
	var d1 =  ((_k[i + 1][slot] as Vector3) - (_k[i][slot] as Vector3)) / h1
	var out =  Vector3.ZERO
	for c in 3:
		if d0[c] * d1[c] <= 0.0:
			continue
		var w1 =  2.0 * h1 + h0
		var w2 =  h1 + 2.0 * h0
		out[c] = (w1 + w2) / (w1 / d0[c] + w2 / d1[c])
	return out


func foot(side: int, t: float) -> Array:
	var list: Array = _holds[side]
	if list.is_empty():
		return [Vector3.ZERO, Foot.FREE, 0.0, Foot.FREE]
	for i in list.size():
		var hd: Array = list[i]
		if t < float(hd[0]):
			if i == 0:
				return [_at(hd, t, side), int(hd[2]), 1.0, int(hd[2])]
			var pa: Array = list[i - 1]
			var ta =  float(pa[1])
			var tb =  float(hd[0])
			var u =  clampf((t - ta) / maxf(tb - ta, 0.0001), 0.0, 1.0)
			return [_swing(_at(pa, ta, side), _at(hd, tb, side), u), Foot.SWING, u, int(hd[2])]
		if t <= float(hd[1]):
			return [_at(hd, t, side), int(hd[2]), 1.0, int(hd[2])]
	var last: Array = list[list.size() - 1]
	return [_at(last, t, side), int(last[2]), 1.0, int(last[2])]


func _at(hd: Array, t: float, side: int) -> Vector3:
	var p: Vector3 = hd[3]
	match int(hd[2]):
		Foot.AIR:
			return hips(t) + p
		Foot.WALL:
			var hp =  hips(t)
			var wy =  maxf(hp.y + p.y, _floor + WALL_FLOOR)
			return Vector3(p.x, wy, WALL_Z + lean * minf(wy, 0.0))
		Foot.FREE when p.z >= BEYOND:
			var hp =  hips(t)
			return Vector3(p.x, hp.y - FREE_DROP, maxf(hp.z + 0.06, wall_t + 0.1))
		Foot.FREE:
			var hp =  hips(t)
			var kick =  0.0
			if from == From.WATER:
				kick = sin(TAU * KICK_HZ * t * dur + (0.0 if side == 0 else PI))
			var fy =  hp.y - FREE_DROP + 0.05 * kick
			return Vector3(p.x, fy, minf(hp.z + 0.1 + 0.06 * kick, WALL_Z - 0.04 + lean * minf(fy, 0.0)))
	return p


func _swing(a: Vector3, b: Vector3, u: float) -> Vector3:
	var e =  smoothstep(0.0, 1.0, u)
	if over and tier == ClimbProbe.Tier.LOW and from != From.WATER:
		var c =  Vector3((a.x + b.x) * 0.5, maxf(a.y, b.y), lerpf(a.z, b.z, 0.3 if b.y > a.y else 0.7))
		var w =  1.0 - e
		return w * w * a + 2.0 * e * w * c + e * e * b
	if over and a.z < wall_t and b.z > wall_t:
		var hgt =  maxf(a.y, b.y) + OVER_FOOT if a.y > 0.0 else OVER_CLEAR
		var c1 =  Vector3(a.x, hgt, a.z)
		var c2 =  Vector3(b.x, hgt, wall_t + 0.05)
		var w =  1.0 - e
		return w * w * w * a + 3.0 * w * w * e * c1 + 3.0 * w * e * e * c2 + e * e * e * b
	if a.z < -0.02 and b.z > -0.02 and b.y > -0.2:
		var c =  Vector3((a.x + b.x) * 0.5, maxf(b.y, 0.0) + LIP_CLEAR + 0.08, -0.06)
		var w =  1.0 - e
		return w * w * a + 2.0 * e * w * c + e * e * b
	return a.lerp(b, e) + Vector3.UP * SWING_LIFT * sin(PI * u)


func knee_pole(side: int, t: float, kind: int, next_kind: int) -> Vector3:
	var sx =  1.0 if side == 0 else -1.0
	var hp =  hips(t)
	if kind == Foot.AIR or (kind == Foot.SWING and next_kind == Foot.AIR):
		return Vector3(sx * 0.9, 0.25, 0.5) if side == 0 else Vector3(sx * 0.12, 0.35, 1.0)
	var ref =  stand_y
	if over:
		ref = (foot(side, t)[0] as Vector3).y - ANKLE
	var up =  1.0 - smoothstep(HIPS - 0.25, HIPS - 0.05, hp.y - ref)
	var high =  up if kind == Foot.TOP or (kind == Foot.SWING and next_kind == Foot.TOP) else 0.0
	return Vector3(sx * lerpf(0.12, 0.5, high), lerpf(0.05, 0.3, high), 1.0)


func hand(side: int, t: float) -> Array:
	var hd: Array = _hands[side]
	if hd.is_empty():
		return [Vector3.ZERO, 0.0, Vector3.ZERO, false, 0, Vector3.ZERO]
	var tp =  float(hd[0])
	var tr =  float(hd[1])
	var pos: Vector3 = hd[2]
	var sx =  1.0 if side == 0 else -1.0
	var p =  pos
	var w =  1.0
	if t < tp:
		var rn =  minf((REACH_HIGH_S if tier == ClimbProbe.Tier.HIGH else REACH_S) / dur, maxf(tp - t0, 0.0))
		var u =  clampf((t - (tp - rn)) / maxf(rn, 0.0001), 0.0, 1.0) if rn > 0.0 else 1.0
		w = smoothstep(0.0, 1.0, u)
		var e =  1.0 - w
		p = pos + Vector3(sx * 0.04, 0.16, -0.12) * e * e
	elif t > tr:
		var u =  clampf((t - tr) / (LET_GO_S / dur), 0.0, 1.0)
		var e =  smoothstep(0.0, 1.0, u)
		w = 1.0 - e
		p = pos + Vector3(0.0, 0.12, -0.1) * e
	return [p, w, elbow_pole(side, t), t >= tp and t <= tr, 1 if t < tp else 0, pos]


func elbow_pole(side: int, t: float) -> Vector3:
	t = _raw(t)
	var sx =  1.0 if side == 0 else -1.0
	var press =  Vector3(sx * 0.35, -0.2, -1.0)
	if tier == ClimbProbe.Tier.LOW:
		return Vector3(sx * 0.6, 0.0, -0.8)
	if tier == ClimbProbe.Tier.HIGH:
		var hang =  Vector3(sx * 1.0, -0.5, -0.4)
		return hang.lerp(press, smoothstep(0.46, 0.6, t))
	return press


func shrug(t: float) -> float:
	t = _raw(t)
	if tier != ClimbProbe.Tier.HIGH:
		return 0.0
	return smoothstep(0.12, 0.2, t) * (1.0 - smoothstep(0.44, 0.58, t))


func write(w: NetWriter) -> void :
	w.u8(tier | (from << 2) | ((1 if wall else 0) << 4) | ((1 if free_hands else 0) << 5) | ((1 if crouch else 0) << 6)
		| ((1 if over else 0) << 7))
	w.u8(clampi(roundi(rise * 80.0), 0, 255))
	w.u8(clampi(roundi(back * 120.0), 0, 255))
	w.u8(clampi(roundi(stand_z * 400.0), 0, 255))
	w.s8(clampi(roundi(stand_y * 100.0), -127, 127))
	w.u8(clampi(roundi(hand_x.x * 500.0), 0, 255))
	w.u8(clampi(roundi(hand_x.y * 500.0), 0, 255))
	var sh =  start_hips if start_hips != Vector3.INF else Vector3.ZERO
	w.s16(clampi(roundi(sh.y * 1000.0), -32767, 32767))
	w.s16(clampi(roundi(sh.z * 1000.0), -32767, 32767))
	w.s8(clampi(roundi(start_vel.y * 10.0), -127, 127))
	w.s8(clampi(roundi(start_vel.z * 10.0), -127, 127))
	w.u8(clampi(roundi(lean * 320.0), 0, 255))
	w.s8(clampi(roundi(hand_y.x * 200.0), -127, 127))
	w.s8(clampi(roundi(hand_y.y * 200.0), -127, 127))
	w.s8(clampi(roundi(start_x * 200.0), -127, 127))
	if over:
		w.u8(clampi(roundi(wall_t * 400.0), 0, 255))
		w.u8(clampi(roundi( - drop * 80.0), 0, 255))


static func read(r: NetReader) -> ClimbMotion:
	var m =  ClimbMotion.new()
	var f =  r.u8()
	m.tier = f & 3
	m.from = (f >> 2) & 3
	m.wall = (f >> 4) & 1 == 1
	m.free_hands = (f >> 5) & 1 == 1
	m.crouch = (f >> 6) & 1 == 1
	m.over = (f >> 7) & 1 == 1
	m.rise = r.u8() / 80.0
	m.back = r.u8() / 120.0
	m.stand_z = r.u8() / 400.0
	m.stand_y = r.s8() / 100.0
	m.hand_x = Vector2(r.u8() / 500.0, r.u8() / 500.0)
	var hy =  r.s16() / 1000.0
	var hz =  r.s16() / 1000.0
	m.start_hips = Vector3(0.0, hy, hz) if m.from != From.GROUND else Vector3.INF
	m.start_vel = Vector3(0.0, r.s8() / 10.0, r.s8() / 10.0)
	m.lean = r.u8() / 320.0
	m.hand_y = Vector2(r.s8() / 200.0, r.s8() / 200.0)
	m.start_x = r.s8() / 200.0
	if m.start_hips != Vector3.INF:
		m.start_hips.x = m.start_x
	if m.over:
		m.wall_t = r.u8() / 400.0
		m.drop = - r.u8() / 80.0
	m.build()
	return m


func look(t: float) -> Array:
	t = _raw(t)
	var edge =  Vector3(0.0, 0.0, 0.12)
	var top =  Vector3(0.0, stand_y, stand_z + 0.35)
	var ahead =  Vector3(0.0, stand_y + 1.75, 4.0)
	var keys: Array
	if over:
		var land =  Vector3(0.0, maxf(drop, stand_y - 1.4), stand_z + 0.4)
		keys = [[0.0, ahead], [0.14, edge], [0.33, edge], [0.52, land], [0.86, land], [1.0, ahead]]
	else:
		match tier:
			ClimbProbe.Tier.LOW:
				keys = [[0.0, ahead], [0.25, top], [0.5, top], [0.95, ahead]]
			ClimbProbe.Tier.MID:
				keys = [[0.0, ahead], [0.24, edge], [0.38, edge], [0.62, top], [0.74, top], [1.0, ahead]]
			_:
				keys = [[0.0, ahead], [0.18, edge], [0.42, edge], [0.66, top], [0.8, top], [1.0, ahead]]
	if t <= float(keys[0][0]):
		return [keys[0][1], keys[0][1], 0.0]
	for i in range(1, keys.size()):
		if t < float(keys[i][0]):
			var ta =  float(keys[i - 1][0])
			var tb =  float(keys[i][0])
			return [keys[i - 1][1], keys[i][1], smoothstep(0.0, 1.0, (t - ta) / (tb - ta))]
	var last: Vector3 = keys[keys.size() - 1][1]
	return [last, last, 0.0]
