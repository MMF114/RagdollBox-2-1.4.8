class_name NpcMover
extends RefCounted

enum Status{IDLE, MOVING, ARRIVED, BLOCKED, FAILED}

const SIGHT_STEP =  0.1
const SIGHT_SAMPLES =  5
const SIGHT_EPS =  0.03
const ARRIVE =  0.25
const REPATH_EVERY =  1.0
const OFF_PATH =  0.6
const LOOK_TIME =  0.5
const LOOK_MIN =  0.8
const LOOK_MAX =  3.0
const LOOK_TRIES =  4
const CARROT_EVERY =  1.0 / 15.0
const PROJECT_AHEAD =  4.0
const STOP_DECEL =  0.8
const CARROT_ON_PATH =  0.15
const TURN_SPEED =  1.6
const TURN_FREE =  deg_to_rad(20.0)
const TURN_FULL =  deg_to_rad(100.0)
const BRAKE =  4.0
const BRAKE_LOOK =  5.0
const BRAKE_CORNERS =  24
const AVOID_RADIUS =  0.4
const RUN_RADIUS =  0.55
const PERSON_RADIUS =  0.6
const AVOID_RANGE =  3.6
const AVOID_LOOKAHEAD =  1.6
const YIELD_SPEED =  0.7
const AVOID_EVERY =  1.0 / 15.0
const RUN_AVOID_EVERY =  1.0 / 30.0
const SHARE =  0.5
const MAX_NEIGHBOURS =  6
const WALL_RANGE =  2.0
const STUCK_EVERY =  0.5
const STUCK_SAMPLES =  4
const STUCK_DIST =  0.3
const STUCK_REPEAT =  10.0
const STUCK_MIN_WANT =  0.3
const SIDE_KEEP =  0.35
const SIDE_MEMORY =  1.5
const YIELD_MIN =  0.3
const YIELD_KEEP =  0.15

const VEL_BIAS =  0.5
const W_DES =  2.0
const W_CUR =  0.75
const W_SIDE =  0.75
const W_TOI =  2.5
const HORIZ =  2.5
const DIVS =  7
const RINGS =  2
const DEPTH =  3

var npc: Npc
var nav: NavWorld
var ignore: Node3D = null
var goal =  Vector3.INF
var route =  PackedVector3Array()
var idx =  0
var status =  Status.IDLE
var desired =  Vector2.ZERO
var avoiding =  false
var blocked_dir =  Vector2.ZERO
var replans =  0
var stuck_count =  0

var _route_rev =  0
var _repath_t =  0.0
var _avoid_t =  0.0
var _nvel =  Vector2.ZERO
var _step_t =  0.0
var _step_nvel =  Vector2.ZERO
var _samples: Array[Vector3] = []
var _sample_t =  0.0
var _clock =  0.0
var _last_stuck =  - INF
var _pattern: Array[Vector2] = []
var _sides =  {}
var _yielding =  false
var _seg =  0
var _along =  0.0
var _carrot =  Vector3.INF
var _carrot_t =  0.0
var _off =  0.0
var _m: Object


static var _core: Object = Native.make(&"NpcCore")

func _init(owner_npc: Npc, world: NavWorld) -> void :
	npc = owner_npc
	nav = world
	_repath_t = randf() * REPATH_EVERY
	_avoid_t = randf() * AVOID_EVERY
	if world != null and world.core != null and Native.motor:
		_m = Native.make(&"NpcMotor")
		if _m != null:
			_m.setup(self, owner_npc, world, world.core, _repath_t, _avoid_t)


static func radius_of(n: Npc) -> float:
	var v =  n.planar_velocity().length()
	var k =  clampf((v - n.speed) / maxf(0.1, n.run_speed - n.speed), 0.0, 1.0)
	return lerpf(AVOID_RADIUS, RUN_RADIUS, k)


static func yields(n: Npc) -> bool:
	return n.brain != null and n.brain.mode != NpcBrain.Mode.SURRENDER


func _avoid_every() -> float:
	return RUN_AVOID_EVERY if npc.running else AVOID_EVERY


func follow(target: Vector3, found: PackedVector3Array) -> void :
	if _m != null:
		_m.follow(target, found)
		return
	goal = target
	route = found
	_restart(npc.global_position)
	_route_rev = nav.rev
	status = Status.MOVING
	_samples.clear()
	_sample_t = 0.0


func go(target: Vector3) -> bool:
	if _m != null:
		return _m.go(target)
	var found =  nav.path(npc.global_position, target)
	if not nav.reaches(found, target):
		status = Status.FAILED
		return false
	follow(target, found)
	return true


func prefer_side(id: int, side: int, secs: float) -> void :
	if _m != null:
		_m.prefer_side(id, side, secs)
		return
	_sides[id] = [side, _clock + secs]


func stop() -> void :
	if _m != null:
		_m.stop()
		return
	status = Status.IDLE
	route = PackedVector3Array()
	desired = Vector2.ZERO
	_nvel = Vector2.ZERO
	_carrot = Vector3.INF
	avoiding = false


func replan() -> void :
	if _m != null:
		_m.replan()
		return
	if status != Status.MOVING:
		return
	_replan(npc.global_position)


func _replan(pos: Vector3) -> void :
	replans += 1
	_repath_t = REPATH_EVERY
	var found =  nav.path(pos, goal)
	if not nav.reaches(found, goal):
		status = Status.FAILED
		desired = Vector2.ZERO
		return
	route = found
	_restart(pos)
	_route_rev = nav.rev


func _restart(pos: Vector3) -> void :
	_seg = 0
	_along = 0.0
	_carrot = Vector3.INF
	_carrot_t = 0.0
	_project(pos)


func steer(dt: float, vel: Vector2) -> Vector2:
	if _m != null:
		var lod =  DollLod.on()
		return _m.steer(dt, vel, lod, lod and nav.fully_baked())
	_clock += dt
	var pos =  npc.global_position
	if status != Status.MOVING:
		desired = Vector2.ZERO
		_avoid_t -= dt
		if _avoid_t <= 0.0:
			_avoid_t = _avoid_every()
			_nvel = _avoid(pos, vel, Vector2.ZERO)
		var y =  _nvel if avoiding else Vector2.ZERO
		_yielding = y.length() > (YIELD_KEEP if _yielding else YIELD_MIN)
		return y if _yielding else Vector2.ZERO
	_repath_t -= dt
	var off =  _project(pos)
	_off = off
	if _repath_t <= 0.0 or (nav.rev != _route_rev and nav.path_dirty(route, idx, _route_rev)) or off > OFF_PATH:
		_replan(pos)
		if status != Status.MOVING:
			return Vector2.ZERO
	else:
		_route_rev = nav.rev
	var left =  remaining()
	if route.size() < 2 or left < ARRIVE:
		status = Status.ARRIVED
		desired = Vector2.ZERO
		avoiding = false
		return Vector2.ZERO
	_carrot_t -= dt
	if _carrot_t <= 0.0 or _carrot == Vector3.INF:
		_carrot_t = CARROT_EVERY
		_carrot = _pick_carrot(pos, vel)
	var to =  Vector2(_carrot.x - pos.x, _carrot.z - pos.z)
	if to.length_squared() < 1e-06:
		to = Vector2(route[idx].x - pos.x, route[idx].z - pos.z)
	var dir =  to.normalized() if to.length_squared() > 1e-08 else Vector2.ZERO
	var stop =  (Npc.RUN_ACCEL if npc.running else Npc.ACCEL) * STOP_DECEL
	var speed =  minf(minf(npc.pace(), _corner_speed(pos, vel)), sqrt(2.0 * stop * maxf(0.0, left - ARRIVE * 0.5)))
	var dvel =  dir * speed
	desired = dvel
	_avoid_t -= dt
	if _avoid_t <= 0.0:
		_avoid_t = _avoid_every()
		_nvel = _avoid(pos, vel, dvel)
	var out =  _nvel if avoiding else dvel
	_watch_stuck(dt, pos)
	return out


func avoid_step(dt: float, vel: Vector2, want: Vector2) -> Vector2:
	if _m != null:
		return _m.avoid_step(dt, vel, want)
	_step_t -= dt
	if _step_t <= 0.0:
		_step_t = _avoid_every()
		_step_nvel = _avoid(npc.global_position, vel, want)
	return _step_nvel if avoiding else want


func remaining() -> float:
	if _m != null:
		return _m.remaining()
	if status != Status.MOVING or route.size() < 2:
		return 0.0
	var d =  _flat(route[_seg], route[_seg + 1]) - _along
	for i in range(_seg + 1, route.size() - 1):
		d += _flat(route[i], route[i + 1])
	return maxf(0.0, d)


func _project(pos: Vector3) -> float:
	if route.size() < 2:
		idx = route.size()
		return 0.0
	var p =  Vector2(pos.x, pos.z)
	var best =  INF
	var best_seg =  _seg
	var best_along =  _along
	var ahead =  0.0
	var i =  _seg
	while i < route.size() - 1 and ahead <= PROJECT_AHEAD:
		var a =  Vector2(route[i].x, route[i].z)
		var ab =  Vector2(route[i + 1].x, route[i + 1].z) - a
		var length =  ab.length()
		var t =  0.0
		if length > 1e-05:
			t = clampf((p - a).dot(ab) / (length * length), 0.0, 1.0)
		var from =  _along if i == _seg else 0.0
		var along =  maxf(t * length, from)
		var d =  p.distance_to(a + ab * (along / length if length > 1e-05 else 0.0))
		if d < best - 0.0001:
			best = d
			best_seg = i
			best_along = along
		ahead += length - from
		i += 1
	_seg = best_seg
	_along = best_along
	idx = _seg + 1
	return best


func _point_at(dist: float) -> Vector3:
	var i =  _seg
	var along =  _along + dist
	while i < route.size() - 1:
		var length =  _flat(route[i], route[i + 1])
		if along <= length:
			return route[i].lerp(route[i + 1], along / length if length > 1e-05 else 1.0)
		along -= length
		i += 1
	return route[route.size() - 1]


func coast() -> Vector2:
	if _m != null:
		return _m.coast()
	if status != Status.MOVING:
		return _nvel if avoiding and _yielding else Vector2.ZERO
	if avoiding or _carrot == Vector3.INF:
		return _nvel if avoiding else desired
	var pos =  npc.global_position
	var to =  Vector2(_carrot.x - pos.x, _carrot.z - pos.z)
	if to.length_squared() < 0.04:
		return desired
	return to.normalized() * desired.length()


func _pick_carrot(pos: Vector3, vel: Vector2) -> Vector3:
	var look =  clampf(vel.length() * LOOK_TIME, LOOK_MIN, LOOK_MAX)
	if DollLod.on() and _off < CARROT_ON_PATH and _along + look <= _flat(route[_seg], route[_seg + 1]):
		return _point_at(look)
	var fast =  DollLod.on() and nav.fully_baked()
	for k in LOOK_TRIES:
		var c =  _point_at(look)
		if ( not nav.crosses_wall(pos, c)) if fast else _visible(pos, c, _flat(pos, c)):
			return c
		look *= 0.5
	return route[mini(idx, route.size() - 1)]


func line_clear(a: Vector3, b: Vector3) -> bool:
	if _m != null:
		return _m.line_clear(a, b)
	return _visible(a, b, _flat(a, b))


func _visible(pos: Vector3, target: Vector3, span =  SIGHT_STEP * SIGHT_SAMPLES) -> bool:
	var dir =  Vector3(target.x - pos.x, 0.0, target.z - pos.z)
	var dist =  dir.length()
	if dist < 0.001:
		return true
	dir /= dist
	for k in range(1, ceili(span / SIGHT_STEP) + 1):
		var p =  pos + dir * minf(SIGHT_STEP * k, dist)
		var c =  nav.below(p)
		if Vector2(c.x - p.x, c.z - p.z).length() > SIGHT_EPS:
			return false
		if SIGHT_STEP * k >= dist:
			break
	return true


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _corner_speed(pos: Vector3, vel: Vector2) -> float:
	var top =  npc.pace()
	if top <= TURN_SPEED:
		return top
	var head =  vel
	if head.length_squared() < 0.25:
		head = Vector2(route[idx].x - pos.x, route[idx].z - pos.z)
	if head.length_squared() < 1e-06:
		return top
	var cap =  top
	var d =  _flat(pos, route[idx])
	var last =  route.size() - 1
	var k =  idx
	while k < last and k < idx + BRAKE_CORNERS and d <= BRAKE_LOOK:
		var leg =  Vector2(route[k + 1].x - route[k].x, route[k + 1].z - route[k].z)
		var leg_len =  leg.length()
		if leg_len > 0.01:
			var turn =  absf(head.angle_to(leg))
			var at =  lerpf(top, TURN_SPEED, clampf((turn - TURN_FREE) / (TURN_FULL - TURN_FREE), 0.0, 1.0))
			cap = minf(cap, sqrt(at * at + 2.0 * BRAKE * d))
		d += leg_len
		k += 1
	return cap


func _watch_stuck(dt: float, pos: Vector3) -> void :
	if desired.length() < STUCK_MIN_WANT:
		_samples.clear()
		_sample_t = 0.0
		return
	_sample_t -= dt
	if _sample_t > 0.0:
		return
	_sample_t = STUCK_EVERY
	_samples.append(pos)
	if _samples.size() <= STUCK_SAMPLES:
		return
	_samples.pop_front()
	var far =  0.0
	for s in _samples:
		far = maxf(far, _flat(s, _samples[0]))
	if far >= STUCK_DIST:
		return
	stuck_count += 1
	_samples.clear()
	blocked_dir = desired.normalized()
	if _clock - _last_stuck < STUCK_REPEAT:
		status = Status.BLOCKED
		desired = Vector2.ZERO
		return
	_last_stuck = _clock
	_replan(pos)


func _avoid(pos: Vector3, vel: Vector2, dvel: Vector2) -> Vector2:
	_forget_sides()
	var nb =  nav.neighbours(npc, pos, maxf(AVOID_RANGE, npc.pace() * AVOID_LOOKAHEAD), MAX_NEIGHBOURS)
	if nb.is_empty():
		avoiding = false
		return dvel
	avoiding = true
	var p2 =  Vector2(pos.x, pos.z)
	var circles =  []
	var skip =  ignore.get_instance_id() if ignore != null and is_instance_valid(ignore) else 0
	for n in nb:
		if skip != 0 and int(n[6]) == skip:
			continue
		var cp: Vector2 = n[1]
		var dp =  (cp - p2).normalized()
		var dv: Vector2 = (n[4] as Vector2) - dvel
		var a =  dv.x * dp.y - dp.x * dv.y
		var np =  Vector2( - dp.y, dp.x) if _side(int(n[6]), a) > 0 else Vector2(dp.y, - dp.x)
		circles.append([cp, float(n[2]), n[3] as Vector2, dp, np, 1.0 / float(n[5])])
	var segs =  []
	for w in nav.walls_near(pos, WALL_RANGE):
		var sp: Vector2 = w[1]
		var sq: Vector2 = w[2]
		if NavWorld.tri_area(pos, Vector3(sp.x, 0.0, sp.y), Vector3(sq.x, 0.0, sq.y)) < 0.0:
			continue
		var touch =  float(w[0]) < 0.01
		segs.append([sp, sq, touch])
	if circles.is_empty() and _clear_of(p2, dvel, segs):
		avoiding = false
		return dvel
	var vmax =  npc.pace() if dvel.length_squared() > 1e-06 else YIELD_SPEED
	return _sample(p2, radius_of(npc), vmax, vel, dvel, circles, segs)


static func _clear_of(pos: Vector2, v: Vector2, segs: Array) -> bool:
	for sg in segs:
		var sp: Vector2 = sg[0]
		var sq: Vector2 = sg[1]
		if bool(sg[2]):
			var sdir =  sq - sp
			if Vector2( - sdir.y, sdir.x).dot(v) >= 0.0:
				return false
			continue
		var e =  sq - sp
		var w =  pos - sp
		var d =  v.y * e.x - v.x * e.y
		if absf(d) < 1e-06:
			continue
		d = 1.0 / d
		var t =  (e.y * w.x - e.x * w.y) * d
		var u =  (v.y * w.x - v.x * w.y) * d
		if t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0:
			return false
	return true


func _side(id: int, a: float) -> int:
	var side =  1 if a < 0.01 else -1
	var until =  _clock + SIDE_MEMORY
	if _sides.has(id):
		var kept: Array = _sides[id]
		if _clock <= float(kept[1]) and (absf(a) < SIDE_KEEP or int(kept[0]) == side):
			side = int(kept[0])
			until = maxf(until, float(kept[1]))
	_sides[id] = [side, until]
	return side


func _forget_sides() -> void :
	for id in _sides.keys():
		if _clock > float(_sides[id][1]):
			_sides.erase(id)


func _sample(pos: Vector2, rad: float, vmax: float, vel: Vector2, dvel: Vector2, circles: Array, segs: Array) -> Vector2:
	if vmax <= 0.0:
		return dvel
	var ddir =  dvel.normalized() if dvel.length_squared() > 1e-06 else npc.facing()
	if _core != null:
		return _core.sample(pos, rad, vmax, vel, dvel, ddir, circles, segs)
	var pat =  _pattern_for(ddir)
	var inv_vmax =  1.0 / vmax
	var cr =  vmax * (1.0 - VEL_BIAS)
	var res =  dvel * VEL_BIAS
	for k in DEPTH:
		var min_pen =  INF
		var best =  Vector2.ZERO
		for p in pat:
			var cand =  res + p * cr
			if cand.length_squared() > (vmax + 0.001) * (vmax + 0.001):
				continue
			var pen =  _penalty(cand, pos, rad, vel, dvel, inv_vmax, min_pen, circles, segs)
			if pen < min_pen:
				min_pen = pen
				best = cand
		res = best
		cr *= 0.5
	return res


func _pattern_for(ddir: Vector2) -> Array[Vector2]:
	var pat: Array[Vector2] = [Vector2.ZERO]
	var da =  TAU / float(DIVS)
	var ca =  cos(da)
	var sa =  sin(da)
	var h =  da * 0.5
	var ddir1 =  Vector2(ddir.x * cos(h) - ddir.y * sin(h), ddir.x * sin(h) + ddir.y * cos(h))
	for j in RINGS:
		var r =  float(RINGS - j) / float(RINGS)
		var first =  (ddir if j % 2 == 0 else ddir1) * r
		pat.append(first)
		var last1 =  first
		var last2 =  first
		var i =  1
		while i < DIVS - 1:
			var right =  Vector2(last1.x * ca + last1.y * sa, - last1.x * sa + last1.y * ca)
			var left =  Vector2(last2.x * ca - last2.y * sa, last2.x * sa + last2.y * ca)
			pat.append(right)
			pat.append(left)
			last1 = right
			last2 = left
			i += 2
		if DIVS % 2 == 0:
			pat.append(Vector2(last2.x * ca - last2.y * sa, last2.x * sa + last2.y * ca))
	return pat


func _penalty(cand: Vector2, pos: Vector2, rad: float, vel: Vector2, dvel: Vector2, inv_vmax: float, 
		min_penalty: float, circles: Array, segs: Array) -> float:
	var vpen =  W_DES * cand.distance_to(dvel) * inv_vmax
	var vcpen =  W_CUR * cand.distance_to(vel) * inv_vmax
	var min_pen =  min_penalty - vpen - vcpen
	var t_thr =  (W_TOI / min_pen - 0.1) * HORIZ
	if t_thr - HORIZ > -1e-06:
		return min_penalty
	var tmin =  HORIZ
	var side =  0.0
	var nside =  0
	for c in circles:
		var inv: float = c[5]
		var vab: Vector2 = cand * inv - vel * (inv - 1.0) - (c[2] as Vector2)
		side += clampf(minf((c[3] as Vector2).dot(vab) * 0.5 + 0.5, (c[4] as Vector2).dot(vab) * 2.0), 0.0, 1.0)
		nside += 1
		var s: Vector2 = (c[0] as Vector2) - pos
		var rr: float = rad + float(c[1])
		var cc =  s.dot(s) - rr * rr
		var aa =  vab.dot(vab)
		if aa < 0.0001:
			continue
		var bb =  vab.dot(s)
		var dd =  bb * bb - aa * cc
		if dd < 0.0:
			continue
		var rd =  sqrt(dd)
		var htmin =  (bb - rd) / aa
		var htmax =  (bb + rd) / aa
		if htmin < 0.0 and htmax > 0.0:
			htmin = - htmin * 0.5
		if htmin >= 0.0 and htmin < tmin:
			tmin = htmin
			if tmin < t_thr:
				return min_penalty
	for sg in segs:
		var sp: Vector2 = sg[0]
		var sq: Vector2 = sg[1]
		var htmin =  0.0
		if bool(sg[2]):
			var sdir =  sq - sp
			var snorm =  Vector2( - sdir.y, sdir.x)
			if snorm.dot(cand) < 0.0:
				continue
		else:
			var v =  sq - sp
			var w =  pos - sp
			var d =  cand.y * v.x - cand.x * v.y
			if absf(d) < 1e-06:
				continue
			d = 1.0 / d
			var t =  (v.y * w.x - v.x * w.y) * d
			if t < 0.0 or t > 1.0:
				continue
			var u =  (cand.y * w.x - cand.x * w.y) * d
			if u < 0.0 or u > 1.0:
				continue
			htmin = t
		htmin *= 2.0
		if htmin < tmin:
			tmin = htmin
			if tmin < t_thr:
				return min_penalty
	if nside > 0:
		side /= float(nside)
	return vpen + vcpen + W_SIDE * side + W_TOI * (1.0 / (0.1 + tmin / HORIZ))
