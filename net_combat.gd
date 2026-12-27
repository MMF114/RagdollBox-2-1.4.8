class_name NetCombat
extends Node

const HISTORY =  64
const MAX_REWIND =  60
const ORIGIN_SLACK =  1.5
const MUZZLE_SLACK =  2.0
const MAX_ANGLE =  deg_to_rad(25.0)
const BURST =  3.0
const HEALTH_EVERY =  6
const HEALTH_KEEPALIVE =  60
const AMMO_WAIT_US =  300000
const REWIND_SLACK =  12.0
const REWIND_SAMPLES =  31
const REWIND_MIN_SAMPLES =  5
const STALL_US =  1000000
const STALE_WINDOW_US =  2000000
const STALE_MARGIN_S =  0.5
enum Hit{WORLD, BODY, PROP}

static var current: NetCombat

var shots_in =  0
var shots_rejected =  0
var hits_out =  0
var reject_log: Array = []
var shot_log: Array = []
var aim_log: Array = []

var _hist =  {}
var _boxes =  {}
var _credit =  {}
var _volley =  {}
var _health_sent =  {}
var _waiting: Array = []
var _lag =  {}
var _cars =  {}
var _tick_us =  0
var _stale_floor =  -1
var _stale_until =  0


func _ready() -> void :
	current = self
	process_physics_priority = -90
	if Net.is_host():
		Net.on(Net.Msg.SHOT, _on_shot)
	elif Net.is_client():
		Net.on(Net.Msg.FIRE, _on_fire)
		Net.on(Net.Msg.HIT, _on_hit)
		Net.on(Net.Msg.HEALTH, _on_health)
		Net.on(Net.Msg.BLAST, func(_from: int, r: NetReader) -> void : apply_blast(r, false))


func _physics_process(dt: float) -> void :
	_tick_us = Time.get_ticks_usec()
	if not Net.is_host():
		return
	for id in _hist.keys():
		var gone: NetEntity = Net.entities.get(id)
		if gone == null or not gone.alive():
			_hist.erase(id)
	for id in _cars.keys():
		var gone: NetEntity = Net.entities.get(id)
		if gone == null or not gone.alive():
			_cars.erase(id)
	for id in Net.entities:
		var ent: NetEntity = Net.entities[id]
		if ent is NetVehicle and ent.alive():
			var cr: Array = _cars.get(id, [])
			var cx =  (ent as NetVehicle).car.global_transform
			if cr.is_empty() or not (cr[-1][1] as Transform3D).is_equal_approx(cx) or Net.tick - int(cr[-1][0]) > 30:
				cr.append([Net.tick, cx])
				while cr.size() > HISTORY:
					cr.pop_front()
				_cars[id] = cr
			continue
		var rd =  ent.ragdoll_of()
		if rd == null or not ent.alive():
			continue
		if Net.ragdoll_turn(id) or not _hist.has(id):
			var ring: Array = _hist.get(id, [])
			var parts: Array = rd.bodies.values()
			var row: Array
			if ring.size() >= HISTORY:
				row = ring.pop_front()
				row[0] = Net.tick
			else:
				var fresh: Array[Transform3D] = []
				row = [Net.tick, fresh]
			var xfs: Array[Transform3D] = row[1]
			xfs.resize(parts.size())
			for i in parts.size():
				xfs[i] = (parts[i] as Node3D).global_transform
			ring.append(row)
			_hist[id] = ring
		var e =  ent as NetPlayer
		if e == null:
			continue
		var c: Dictionary = _credit.get(id, {})
		for k in c:
			c[k] = minf(BURST, float(c[k]) + dt / maxf(_rof(e.player, int(k)), 0.02))
	if not _waiting.is_empty():
		_flush_waiting()
	if Net.tick % HEALTH_EVERY == 0:
		_send_health()


static func _rof(p: Player, slot: int) -> float:
	if slot < 0 or slot >= p.weapons.size():
		return 1.0
	var w =  p.weapons[slot] as FPWeapon
	return float(w.stats.rof) if w != null else 1.0


static func log_local(hit: Dictionary) -> void :
	if current != null:
		current.shot_log.append(_describe(hit))


static func log_aim(dir: Vector3, eye: Vector3, target: Vector3) -> void :
	if current != null and current.aim_log.size() < 400:
		current.aim_log.append(rad_to_deg(dir.angle_to(target - eye)))


static func send_shot(w: FPWeapon, origin: Vector3, muzzle: Vector3, dir: Vector3, pellet =  0) -> void :
	var m =  NetWriter.new(Net.Msg.SHOT)
	m.u32(NetPlayers.current._seq if is_instance_valid(NetPlayers.current) else 0)
	m.f32(Net.playback)
	m.u8(w.player.weapons.find(w))
	m.u8(pellet)
	m.pos(origin)
	m.pos(muzzle)
	_write_dir(m, dir)
	Net.send_server(m.bytes(), true)


static func _write_dir(m: NetWriter, d: Vector3) -> void :
	var n =  d.normalized()
	m.angle(atan2(n.x, n.z))
	m.s16(roundi(asin(clampf(n.y, -1.0, 1.0)) / (PI * 0.5) * 32767.0))


static func _read_dir(r: NetReader) -> Vector3:
	var yaw =  r.angle()
	var pitch =  float(r.s16()) / 32767.0 * PI * 0.5
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))


func _on_shot(from: int, r: NetReader) -> void :
	var seq =  r.u32()
	var view_t =  r.f32()
	var slot =  r.u8()
	var pellet =  r.u8()
	var origin =  r.pos()
	var muzzle =  r.pos()
	var dir =  _read_dir(r)
	if not r.ok or not is_instance_valid(NetPlayers.current):
		return
	shots_in += 1
	var p: Player = NetPlayers.current.player_of(from)
	if p == null or p.is_down() or p.is_dead():
		_reject("no body", from)
		return
	if slot >= p.weapons.size() or not (p.weapons[slot] is FPWeapon):
		_reject("slot", from)
		return
	if not RoomRules.allowed(from, "guns"):
		_reject("perm", from)
		return
	var w =  p.weapons[slot] as FPWeapon
	if w.launcher() and not RoomRules.allowed(from, "explosives"):
		_reject("perm", from)
		return
	if w != p.weapon:
		_reject("held", from)
		return
	if not is_finite(view_t):
		_reject("time", from)
		return
	if not p.can_hold(w):
		_reject("hands", from)
		return
	var id =  Net.entity_of(p)
	var pellets =  int(w.stats.get("pellets", 1))
	if pellet >= pellets:
		_reject("pellet %d" % pellet, from)
		return
	if pellet == 0:
		var c: Dictionary = _credit.get(id, {})
		if not c.has(slot):
			c[slot] = BURST
		if float(c[slot]) < 0.5:
			_reject("rate", from)
			return
		c[slot] = float(c[slot]) - 1.0
		_credit[id] = c
		_volley[id] = [slot, pellets - 1]
	else:
		var v: Array = _volley.get(id, [])
		if v.is_empty() or int(v[0]) != slot or int(v[1]) <= 0:
			_reject("pellet", from)
			return
		v[1] = int(v[1]) - 1
	var off =  origin.distance_to(p.camera.global_position)
	if p.seat != null and p.seat.alive() and not p.seat.driver():
		var cid =  Net.entity_of(p.seat.car)
		var then =  car_at(cid, rewind_peek(from, view_t))
		off = (then.affine_inverse() * origin).distance_to(p.seat.car.global_transform.affine_inverse() * p.camera.global_position)
	if off > ORIGIN_SLACK:
		_reject("origin %.2f" % off, from)
		return
	origin = NetItems.near_side(p, origin, 0.02)
	if muzzle.distance_to(origin) > MUZZLE_SLACK:
		muzzle = origin
	var view =  - Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)).z
	var held =  - Basis.from_euler(Vector3(w.hold_pitch(p.pitch), p.yaw, 0.0)).z
	if minf(view.angle_to(dir), held.angle_to(dir)) > MAX_ANGLE + w.wall_slack():
		_reject("angle %.1f" % rad_to_deg(minf(view.angle_to(dir), held.angle_to(dir))), from)
		return
	view_t = rewind(from, view_t)
	var shot =  [from, id, slot, pellet, origin, muzzle, dir, view_t, Time.get_ticks_usec(), seq]
	if _waits(id) or (pellet == 0 and w.ammo <= 0):
		_waiting.append(shot)
		return
	_land(shot)


func _waits(id: int) -> bool:
	for s in _waiting:
		if int(s[1]) == id:
			return true
	return false


func _flush_waiting() -> void :
	var now =  Time.get_ticks_usec()
	var dropped =  {}
	var keep: Array = []
	for s in _waiting:
		var id =  int(s[1])
		if dropped.has(id):
			if int(s[3]) == 0:
				dropped.erase(id)
			else:
				continue
		var p: Player = NetPlayers.current.player_of(int(s[0])) if is_instance_valid(NetPlayers.current) else null
		var slot =  int(s[2])
		if p == null or p.is_dead() or slot >= p.weapons.size() or not (p.weapons[slot] is FPWeapon):
			dropped[id] = true
			continue
		if keep.any( func(k: Array) -> bool: return int(k[1]) == id):
			keep.append(s)
			continue
		if int(s[3]) != 0 or (p.weapons[slot] as FPWeapon).ammo > 0:
			_land(s)
		elif now - int(s[8]) > AMMO_WAIT_US:
			_reject("ammo", int(s[0]))
			dropped[id] = true
		else:
			keep.append(s)
	_waiting = keep


func rewind_peek(from: int, view_t: float) -> float:
	var off =  float(Net.tick) - view_t if is_finite(view_t) else 0.0
	var top =  minf((Net.peer_rtt(from) * 0.5 + Net.INTERP_MAX_MS) / 1000.0 * Net.TICK_RATE + REWIND_SLACK, 
		float(MAX_REWIND))
	return float(Net.tick) - clampf(off, 0.0, top)


func car_at(id: int, t: float) -> Transform3D:
	var e: NetEntity = Net.entities.get(id)
	var now =  (e as NetVehicle).car.global_transform if e is NetVehicle and e.alive() else Transform3D.IDENTITY
	var ring: Array = _cars.get(id, [])
	if ring.is_empty() or t >= float(ring[-1][0]):
		return now
	var a: Array = ring[0]
	if t <= float(a[0]):
		return a[1]
	for i in range(1, ring.size()):
		var b: Array = ring[i]
		if float(b[0]) >= t:
			var k =  (t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1e-06)
			return (a[1] as Transform3D).interpolate_with(b[1], k)
		a = b
	return now


func rewind(from: int, view_t: float) -> float:
	var off =  float(Net.tick) - view_t if is_finite(view_t) else 0.0
	var top =  minf((Net.peer_rtt(from) * 0.5 + Net.INTERP_MAX_MS) / 1000.0 * Net.TICK_RATE + REWIND_SLACK, 
		float(MAX_REWIND))
	off = clampf(off, 0.0, top)
	var ring: Array = _lag.get(from, [])
	var used =  off
	if ring.size() >= REWIND_MIN_SAMPLES:
		var sorted =  ring.duplicate()
		sorted.sort()
		var mid =  float(sorted[sorted.size() / 2])
		if absf(off - mid) > REWIND_SLACK:
			used = mid
	ring.append(off)
	if ring.size() > REWIND_SAMPLES:
		ring.pop_front()
	_lag[from] = ring
	return float(Net.tick) - used


func _land(shot: Array) -> void :
	var from =  int(shot[0])
	var id =  int(shot[1])
	var slot =  int(shot[2])
	var pellet =  int(shot[3])
	var origin: Vector3 = shot[4]
	var muzzle: Vector3 = shot[5]
	var dir: Vector3 = shot[6]
	var p: Player = NetPlayers.current.player_of(from)
	var w =  p.weapons[slot] as FPWeapon
	if ModArms.takes(w):
		ModArms.fired(w, origin, muzzle, dir, pellet, from)
		if pellet == 0:
			if not ModArms.infinite(w):
				w.ammo = maxi(w.ammo - 1, 0)
			w.play_shot_fx(muzzle, dir)
		_broadcast_fire(id, slot, muzzle, dir, {}, from, pellet)
		return
	if w.launcher():
		w.launch_round(origin, muzzle, dir, true, float(shot[7]), from)
		NpcEvents.gunshot(p, muzzle, dir, {})
		w.ammo = maxi(w.ammo - 1, 0)
		w.play_shot_fx(muzzle, dir)
		_broadcast_fire(id, slot, muzzle, dir, {}, from, pellet)
		return
	var hit =  trace(id, origin, dir, FPWeapon.RANGE, float(shot[7]), RoomRules.allowed(from, "pvp"))
	if pellet == 0 and AcWatch.current != null:
		AcWatch.current.on_shot(from, w, int(shot[9]), hit, float(shot[7]))
	shot_log.append(_describe(hit))
	var fx =  WeaponFX.of(self)
	var stats: Dictionary = w.stats
	var power =  float(stats.impulse) / FPWeapon.RIFLE_IMPULSE
	var pellets =  int(stats.get("pellets", 1))
	var cause_was =  ModScripts.cause_in("pellet" if pellets > 1 else "bullet", w.def.id if w.def != null else "")
	var credit_was =  AchCredit.push(p, muzzle, AchCredit.net_key(from, int(shot[9])), true)
	var reach =  fx.fire_round(muzzle, dir, hit, float(stats.tracer_speed), w.tracer_len(), 
		float(stats.impulse), power, FPWeapon.RANGE, -1.0, randi(), from, pellets > 1, PhysMat.sectional(stats))
	w.shot_visual(muzzle, dir, maxf(0.0, ((hit.position as Vector3) - muzzle).dot(dir)) if not hit.is_empty() else FPWeapon.RANGE)
	NpcEvents.gunshot(p, muzzle, dir, hit, pellet, pellets)
	AchCredit.pop(credit_was)
	ModScripts.cause_out(cause_was)
	if pellet == 0:
		w.ammo = maxi(w.ammo - 1, 0)
		w.play_shot_fx(muzzle, dir)
	_broadcast_fire(id, slot, muzzle, dir, hit, from, pellet, reach)


static func _describe(hit: Dictionary) -> String:
	if hit.is_empty():
		return "-"
	var part =  hit.get("collider") as DollPart
	if part != null:
		return part.part_name
	if hit.get("collider") is Vehicle or hit.get("collider") is VehicleHitbox:
		return "car"
	return "world"


func _reject(why: String, from: int) -> void :
	shots_rejected += 1
	if reject_log.size() < 30:
		reject_log.append("%d: %s" % [from, why])


static func host_fired(w: FPWeapon, muzzle: Vector3, dir: Vector3, hit: Dictionary, pellet =  0, reach =  -1.0) -> void :
	if current == null or not Net.is_host():
		return
	current._broadcast_fire(Net.entity_of(w.player), w.player.weapons.find(w), muzzle, dir, hit, 1, pellet, reach)


func _broadcast_fire(shooter: int, slot: int, muzzle: Vector3, dir: Vector3, hit: Dictionary, skip: int, pellet =  0, 
		reach =  -1.0) -> void :
	var m =  NetWriter.new(Net.Msg.FIRE)
	m.u16(shooter)
	m.u8(slot)
	m.u8(pellet)
	m.pos(muzzle)
	_write_dir(m, dir)
	var dist =  FPWeapon.RANGE
	if reach >= 0.0:
		dist = reach
	elif not hit.is_empty():
		dist = maxf(0.0, ((hit.position as Vector3) - muzzle).dot(dir))
	m.u16(clampi(roundi(dist * 100.0), 0, 65535))
	var bytes =  m.bytes()
	for id in Net.peers:
		if id != 1 and id != skip and bool(Net.peers[id].ready):
			Net.send_to(id, bytes, true)


static func holder(id: int) -> Player:
	var e: NetEntity = Net.entities.get(id)
	if e == null or not e.alive():
		return null
	if e is NetPlayer:
		return (e as NetPlayer).player
	if e is NetDoll and (e as NetDoll).doll is Npc:
		return ((e as NetDoll).doll as Npc).hands
	return null


static func pvp_blocked(shooter: int, body: Object) -> bool:
	if not Net.is_host() or shooter <= 1 or RoomRules.allowed(shooter, "pvp"):
		return false
	var p =  player_part(body)
	return p != null and p.peer != shooter


static func pvp_spares(by: Node, body: Object) -> bool:
	return by is Player and is_instance_valid(by) and pvp_blocked((by as Player).peer, body)


static func player_part(body: Object) -> Player:
	var part =  body as DollPart
	if part == null or part.ragdoll == null:
		return null
	return part.ragdoll.get_parent() as Player


func trace(shooter: int, origin: Vector3, dir: Vector3, reach: float, view_t: float, players =  true) -> Dictionary:
	var exclude: Array[RID] = []
	for id in Net.entities:
		var ent: NetEntity = Net.entities[id]
		if not ent.alive():
			continue
		if ent is NetPlayer:
			exclude.append_array((ent as NetPlayer).player.self_rids())
		elif ent.ragdoll_of() != null:
			exclude.append_array(ent.ragdoll_of().rids())
	var own_car =  0
	var shooter_e: NetEntity = Net.entities.get(shooter)
	if shooter_e is NetPlayer:
		var sp =  (shooter_e as NetPlayer).player
		if sp.seat != null and sp.seat.alive() and sp.seat.driver():
			own_car = Net.entity_of(sp.seat.car)
	for id in _cars:
		var ce: NetEntity = Net.entities.get(id)
		if ce is NetVehicle and ce.alive():
			exclude.append_array(_car_rids((ce as NetVehicle).car))
	var q =  PhysicsRayQueryParameters3D.create(origin, origin + dir * reach)
	q.exclude = exclude
	var space =  get_viewport().get_world_3d().direct_space_state
	var best =  space.intersect_ray(q)
	var best_t =  reach
	if not best.is_empty():
		best_t = ((best.position as Vector3) - origin).length()
	for id in _cars:
		var ce: NetEntity = Net.entities.get(id)
		if not (ce is NetVehicle) or not ce.alive():
			continue
		var car =  (ce as NetVehicle).car
		var now =  car.global_transform
		var then =  now if id == own_car else car_at(id, view_t)
		var inv =  then.affine_inverse()
		var o =  now * (inv * origin)
		var d =  (now.basis * (inv.basis * dir)).normalized()
		var res =  _car_ray(space, car, o, d, best_t)
		if res.is_empty():
			continue
		best_t = float(res.t)
		best = res.hit
	return _trace_bodies(shooter, origin, dir, view_t, players, best, best_t)


static func _car_rids(car: Vehicle) -> Array[RID]:
	var out: Array[RID] = [car.get_rid()]
	for w in car.wheels:
		if w.hitbox != null and is_instance_valid(w.hitbox):
			out.append(w.hitbox.get_rid())
	return out


static func _car_ray(space: PhysicsDirectSpaceState3D, car: Vehicle, o: Vector3, d: Vector3, reach: float) -> Dictionary:
	var q =  PhysicsRayQueryParameters3D.create(o, o + d * reach)
	var skip: Array[RID] = []
	var mine =  _car_rids(car)
	for i in 8:
		q.exclude = skip
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return {}
		if mine.has(hit.rid):
			return {"t": ((hit.position as Vector3) - o).length(), "hit": hit}
		skip.append(hit.rid)
	return {}


func _trace_bodies(shooter: int, origin: Vector3, dir: Vector3, view_t: float, players: bool, best: Dictionary, 
		best_t: float) -> Dictionary:
	var se: NetEntity = Net.entities.get(shooter)
	var from =  (se as NetPlayer).owner_id if se is NetPlayer else 0
	for id in _hist:
		if id == shooter:
			continue
		var e: NetEntity = Net.entities.get(id)
		if e == null or not e.alive() or e.ragdoll_of() == null:
			continue
		if not players and e is NetPlayer:
			continue
		if e is NetPlayer and Match.spares(from, (e as NetPlayer).owner_id):
			continue
		var xfs =  _sample(id, view_t)
		if xfs.is_empty():
			continue
		var rd =  e.ragdoll_of()
		var parts: Array = rd.bodies.keys()
		for i in parts.size():
			if rd.gone_parts.has(parts[i]):
				continue
			var shp =  _shape_of(rd, parts[i])
			var res =  _ray_box(xfs[i] * (shp[1] as Transform3D), shp[0], origin, dir, best_t)
			if res.is_empty():
				continue
			best_t = float(res.t)
			var body: DollPart = rd.bodies[parts[i]]
			var local =  xfs[i].affine_inverse() * (origin + dir * best_t)
			var n_local: Vector3 = res.n
			var now =  body.global_transform
			best = {"collider": body, "position": now * local, "normal": (now.basis * n_local).normalized(), 
				"rid": body.get_rid()}
	return best


static func reborn(body: Node) -> void :
	if current == null or not is_instance_valid(current):
		return
	var id =  Net.entity_of(body)
	if id != 0:
		current._hist.erase(id)
		current._health_sent.erase(id)


func _sample(id: int, t: float) -> Array[Transform3D]:
	var ring: Array = _hist.get(id, [])
	var out: Array[Transform3D] = []
	if ring.is_empty():
		return out
	var a: Array = ring[0]
	var b: Array = ring[0]
	for entry in ring:
		if float(entry[0]) <= t:
			a = entry
		if float(entry[0]) >= t:
			b = entry
			break
	if float(a[0]) > t:
		b = a
	var k =  0.0
	if int(b[0]) != int(a[0]):
		k = (t - float(a[0])) / float(int(b[0]) - int(a[0]))
	var xa: Array = a[1]
	var xb: Array = b[1]
	for i in xa.size():
		out.append((xa[i] as Transform3D).interpolate_with(xb[i], clampf(k, 0.0, 1.0)))
	return out


static func _shape_of(rd: Ragdoll, part: String) -> Array:
	var body: DollPart = rd.bodies[part]
	for c in body.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var cs =  c as CollisionShape3D
			return [(cs.shape as BoxShape3D).size * 0.5, cs.transform]
	return [Vector3(0.05, 0.05, 0.05), Transform3D.IDENTITY]


func _halves(rd: Ragdoll) -> Array:
	var id =  rd.get_instance_id()
	if _boxes.has(id):
		return _boxes[id]
	var out =  []
	for part in rd.bodies:
		var body: DollPart = rd.bodies[part]
		var half =  Vector3(0.05, 0.05, 0.05)
		for c in body.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				half = ((c as CollisionShape3D).shape as BoxShape3D).size * 0.5
				break
		out.append(half)
	_boxes[id] = out
	return out


static func _ray_box(xf: Transform3D, h: Vector3, origin: Vector3, dir: Vector3, max_t: float) -> Dictionary:
	var inv =  xf.affine_inverse()
	var o =  inv * origin
	var d =  inv.basis * dir
	var tmin =  0.0
	var tmax =  max_t
	var axis =  -1
	for a in 3:
		if absf(d[a]) < 1e-09:
			if absf(o[a]) > h[a]:
				return {}
			continue
		var t1 =  ( - h[a] - o[a]) / d[a]
		var t2 =  (h[a] - o[a]) / d[a]
		if t1 > t2:
			var s =  t1
			t1 = t2
			t2 = s
		if t1 > tmin:
			tmin = t1
			axis = a
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return {}
	if axis < 0:
		return {}
	var n =  Vector3.ZERO
	n[axis] = - signf(d[axis])
	return {"t": tmin, "n": n}


static func land(shooter_peer: int, body: Object, pos: Vector3, normal: Vector3, dir: Vector3, 
		surface: String, power: float, hit_seed: int, decal_scale =  1.0, blunt =  false, blade_depth =  -1.0, 
		pellet =  false, fragment =  false, slash =  false, fist =  false, armor =  {}, pierce =  false, 
		lac =  0.0, face =  0.0, marks =  0) -> bool:
	var bytes =  landed(shooter_peer, body, pos, normal, dir, surface, power, hit_seed, decal_scale, blunt, blade_depth, 
		pellet, fragment, slash, fist, armor, pierce, lac, face, marks)
	if bytes.is_empty():
		return false
	var r =  NetReader.new(bytes)
	r.u8()
	current.apply_hit(r, false)
	return true


static func landed(shooter_peer: int, body: Object, pos: Vector3, normal: Vector3, dir: Vector3, 
		surface: String, power: float, hit_seed: int, decal_scale =  1.0, blunt =  false, blade_depth =  -1.0, 
		pellet =  false, fragment =  false, slash =  false, fist =  false, armor =  {}, pierce =  false, 
		lac =  0.0, face =  0.0, marks =  0) -> PackedByteArray:
	if current == null or not Net.is_host():
		return PackedByteArray()
	var m =  NetWriter.new(Net.Msg.HIT)
	var node =  body as Node3D
	if body is VehicleHitbox and is_instance_valid((body as VehicleHitbox).car):
		node = (body as VehicleHitbox).car
	var ent =  Net.entity_of(node) if node != null else 0
	var part =  body as DollPart
	var kind =  Hit.WORLD
	var frame =  Basis.IDENTITY
	if part != null and ent != 0:
		kind = Hit.BODY
		m.u8(Hit.BODY)
		m.u16(ent)
		m.u8(part.ragdoll.bodies.keys().find(part.part_name))
		var inv =  part.global_transform.affine_inverse()
		m.rel(inv * pos)
		_write_dir(m, inv.basis * normal)
		frame = part.global_transform.basis.orthonormalized().inverse()
	elif ent != 0 and node != null:
		kind = Hit.PROP
		m.u8(Hit.PROP)
		m.u16(ent)
		var inv =  node.global_transform.affine_inverse()
		m.rel(inv * pos)
		_write_dir(m, inv.basis * normal)
		frame = node.global_transform.basis.orthonormalized().inverse()
	else:
		if body != null and not (body is StaticBody3D):
			return PackedByteArray()
		m.u8(Hit.WORLD)
		m.pos(pos)
		_write_dir(m, normal)
	_write_dir(m, frame * dir)
	m.u8(clampi(roundi(power * 100.0), 0, 255))
	m.u8(clampi(roundi(decal_scale * 100.0), 0, 255))
	m.u8((1 if blunt else 0) | (2 if blade_depth >= 0.0 else 0) | (4 if pellet else 0) | (8 if fragment else 0)
		| (16 if slash else 0) | (32 if fist else 0) | (64 if not armor.is_empty() and part != null else 0)
		| (128 if pierce else 0))
	if blade_depth >= 0.0:
		m.u8(clampi(roundi(blade_depth * 500.0), 0, 255))
	if not armor.is_empty() and part != null:
		DollArmor.write_out(m, armor)
	if blunt and slash:
		m.u8(clampi(roundi(lac * 100.0), 0, 255))
		m.u8(clampi(roundi(face * 500.0), 0, 255))
		m.u8(marks & 255)
	m.text(surface)
	m.u32(hit_seed)
	var bytes =  m.bytes()
	current.hits_out += 1
	NetHistory.record_hit(kind, ent, bytes)
	for id in Net.peers:
		if id == 1 or not bool(Net.peers[id].ready):
			continue
		if id == shooter_peer and part == null and ent == 0:
			continue
		Net.send_to(id, bytes, true)
	return bytes


func _on_fire(_from: int, r: NetReader) -> void :
	var shooter =  r.u16()
	var slot =  r.u8()
	var pellet =  r.u8()
	var muzzle =  r.pos()
	var dir =  _read_dir(r)
	var dist =  float(r.u16()) / 100.0
	if not r.ok:
		return
	var p =  holder(shooter)
	if p == null or slot >= p.weapons.size():
		return
	var w =  p.weapons[slot] as FPWeapon
	if w == null:
		return
	var stats: Dictionary = w.stats
	if w.launcher() and not ModArms.takes(w):
		w.launch_round(muzzle, muzzle, dir, false)
	elif not ModArms.takes(w):
		WeaponFX.of(self).fire_round(muzzle, dir, {}, float(stats.tracer_speed), w.tracer_len(), 
			0.0, float(stats.impulse) / FPWeapon.RIFLE_IMPULSE, FPWeapon.RANGE, dist)
		w.shot_visual(muzzle, dir, dist)
	if pellet == 0:
		if p.role == Player.Role.PUPPET and w.xbow == null and not w.def.is_revolver() and not w.def.is_break():
			w.ammo = maxi(w.ammo - 1, 0)
		w.play_shot_fx(muzzle, dir)


func _on_hit(_from: int, r: NetReader) -> void :
	apply_hit(r, false)


func apply_hit(r: NetReader, marks_only: bool) -> void :
	var kind =  r.u8()
	var onto: Node = null
	var pos: Vector3
	var normal: Vector3
	var frame =  Basis.IDENTITY
	if kind == Hit.WORLD:
		pos = r.pos()
		normal = _read_dir(r)
	else:
		var ent =  r.u16()
		var idx =  r.u8() if kind == Hit.BODY else -1
		var local =  r.rel()
		var n_local =  _read_dir(r)
		var e: NetEntity = Net.entities.get(ent)
		if e == null or not e.alive():
			return
		var holder =  e.node as Node3D
		if kind == Hit.BODY:
			var rd =  e.ragdoll_of()
			if rd == null:
				return
			var parts: Array = rd.bodies.keys()
			if idx >= parts.size():
				return
			holder = rd.bodies[parts[idx]]
		onto = holder
		frame = holder.global_transform.basis.orthonormalized()
		pos = holder.global_transform * local
		normal = (holder.global_transform.basis * n_local).normalized()
	var dir =  (frame * _read_dir(r)).normalized()
	var power =  float(r.u8()) / 100.0
	var decal_scale =  float(r.u8()) / 100.0
	var flags =  r.u8()
	var blunt =  flags & 1 == 1
	var blade_depth =  float(r.u8()) / 500.0 if flags & 2 == 2 else -1.0
	var pellet =  flags & 4 == 4
	var fragment =  flags & 8 == 8
	var slash =  flags & 16 == 16
	var fist =  flags & 32 == 32
	var armor =  DollArmor.read_out(r) if flags & 64 == 64 else {}
	var pierce =  flags & 128 == 128
	var lac =  0.0
	var face =  0.0
	var marks =  0
	if blunt and slash:
		lac = float(r.u8()) / 100.0
		face = float(r.u8()) / 500.0
		marks = r.u8()
	var surface =  r.text()
	var hit_seed =  r.u32()
	if not r.ok:
		return
	if FpsRules.infection and not marks_only and not blunt and blade_depth < 0.0 and onto is DollPart:
		FpsRules.shot(onto as DollPart)
	seed(hit_seed)
	WeaponFX.of(self).impact(pos, normal, dir, surface, power, onto, decal_scale, marks_only, blunt, blade_depth, pellet, 
		fragment, slash, fist, armor, pierce, lac, face, marks)


func melee_trace(shooter: int, at: Vector3, radius: float, view_t: float, exclude: Array[RID]) -> Dictionary:
	var best =  {}
	var best_d =  radius
	for id in _hist:
		if id == shooter:
			continue
		var e: NetEntity = Net.entities.get(id)
		if e == null or not e.alive() or e.ragdoll_of() == null:
			continue
		var xfs =  _sample(id, view_t)
		if xfs.is_empty():
			continue
		var rd =  e.ragdoll_of()
		var parts: Array = rd.bodies.keys()
		for i in parts.size():
			if rd.gone_parts.has(parts[i]):
				continue
			var shp =  _shape_of(rd, parts[i])
			var off: Vector3 = (shp[1] as Transform3D).origin
			var local =  xfs[i].affine_inverse() * at - off
			var h: Vector3 = shp[0]
			var near =  Vector3(clampf(local.x, - h.x, h.x), clampf(local.y, - h.y, h.y), clampf(local.z, - h.z, h.z)) + off
			local += off
			var d =  local.distance_to(near)
			if d >= best_d:
				continue
			best_d = d
			var n_local =  (local - near).normalized() if d > 1e-05 else Vector3.UP
			var body: DollPart = rd.bodies[parts[i]]
			var now =  body.global_transform
			best = {"collider": body, "position": now * near, "normal": (now.basis * n_local).normalized()}
	if not best.is_empty():
		return best
	var skip =  exclude.duplicate()
	for id in Net.entities:
		var ent: NetEntity = Net.entities[id]
		if ent is NetPlayer and ent.alive():
			skip.append_array((ent as NetPlayer).player.self_rids())
		elif ent.alive() and ent.ragdoll_of() != null:
			skip.append_array(ent.ragdoll_of().rids())
	var shape =  SphereShape3D.new()
	shape.radius = radius
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.exclude = skip
	var info =  get_viewport().get_world_3d().direct_space_state.get_rest_info(q)
	if info.is_empty():
		return {}
	return {"collider": instance_from_id(info.collider_id), "position": info.point, "normal": info.normal}


static func exploded(at: Vector3, def: ExplosionDef, fx_seed: int) -> void :
	if current == null or not Net.is_host() or def == null:
		return
	var m =  NetWriter.new(Net.Msg.BLAST)
	var custom =  def.has_meta("base")
	m.pos(at)
	m.text(Blasts.id_of(def))
	m.text(Blasts.root_of(def))
	m.u32(fx_seed)
	m.u8(1 if custom else 0)
	if custom:
		m.f32(def.power)
		m.f32(def.radius)
		m.f32(def.shove())
	var bytes =  m.bytes()
	NetHistory.record_hit(Hit.WORLD, 0, bytes)
	Net.send_all(bytes, true)


func apply_blast(r: NetReader, marks_only: bool) -> void :
	var at =  r.pos()
	var id =  r.text()
	var root =  r.text()
	var fx_seed =  r.u32()
	var custom =  r.u8() == 1
	var power =  r.f32() if custom else 0.0
	var radius =  r.f32() if custom else 0.0
	var push =  r.f32() if custom else -1.0
	if not r.ok:
		return
	var def =  Blasts.resolve(id, root)
	if def == null:
		return
	if custom:
		def = SpawnTune.blast_def(def, clampf(power, 0.0, maxf(def.power * ModApi.BLAST_POWER_MUL, SpawnTune.limit("power", INF))), 
			clampf(radius, ModApi.BLAST_RADIUS.x, maxf(ModApi.BLAST_RADIUS.y, SpawnTune.limit("radius", INF))), def.fragments, 
			clampf(push, 0.0, maxf(def.shove() * ModApi.BLAST_POWER_MUL, SpawnTune.limit("push", INF))))
	var ex =  Explosion.echo(get_parent() as Node3D, at, def)
	seed(fx_seed)
	ExplosionFX.of(self).play(ex, marks_only)
	if not marks_only:
		get_tree().call_group(Explosion.LISTENERS, "on_explosion", ex)


static func health_msg(id: int, e: NetEntity) -> PackedByteArray:
	if not e.alive() or e.bleeding_of() == null:
		return PackedByteArray()
	var m =  NetWriter.new(Net.Msg.HEALTH)
	m.u32(Net.tick)
	m.u8(1)
	var bytes =  health_bytes(e)
	m.u16(id)
	m.u16(bytes.size())
	m.raw(bytes)
	return m.bytes()


static func health_bytes(e: NetEntity) -> PackedByteArray:
	var w =  NetWriter.new()
	e.bleeding_of().write_net(w)
	_write_face(w, e)
	_write_limbs(w, e)
	return w.bytes()


static func _write_limbs(w: NetWriter, e: NetEntity) -> void :
	var rd =  e.ragdoll_of()
	if rd == null or rd.limbs == null:
		w.u8(0)
		return
	w.u8(1)
	rd.limbs.write_net(w)


static func _read_limbs(r: NetReader, e: NetEntity) -> void :
	if r.u8() != 1:
		return
	var rd =  e.ragdoll_of()
	if rd == null or rd.limbs == null:
		return
	rd.limbs.read_net(r)


static func _write_face(w: NetWriter, e: NetEntity) -> void :
	var rd =  e.ragdoll_of()
	var face: DollFace = rd.avatar.face if rd != null and rd.avatar != null else null
	if face == null:
		DollFace.write_none(w)
		return
	face.write_net(w)


static func _read_face(r: NetReader, e: NetEntity) -> void :
	var rd =  e.ragdoll_of()
	DollFace.read_net(r, rd.avatar.face if rd != null and rd.avatar != null else null)


func _send_health() -> void :
	var body =  NetWriter.new()
	var count =  0
	for id in Net.entities:
		var e: NetEntity = Net.entities[id]
		if not e.alive() or e.bleeding_of() == null:
			continue
		var bytes =  health_bytes(e)
		var last: Array = _health_sent.get(id, [PackedByteArray(), -100000])
		if bytes == last[0] and Net.tick - int(last[1]) < HEALTH_KEEPALIVE:
			continue
		_health_sent[id] = [bytes, Net.tick]
		if count > 0 and (body.size() + bytes.size() + 4 > Net.PACKET_MAX - 6 or count == 255):
			_health_out(body, count)
			body = NetWriter.new()
			count = 0
		body.u16(id)
		body.u16(bytes.size())
		body.raw(bytes)
		count += 1
	if count > 0:
		_health_out(body, count)


func _health_out(body: NetWriter, count: int) -> void :
	var m =  NetWriter.new(Net.Msg.HEALTH)
	m.u32(Net.tick)
	m.u8(count)
	m.raw(body.bytes())
	Net.send_all(m.bytes(), false)


func _on_health(_from: int, r: NetReader) -> void :
	var t =  r.u32()
	var n =  r.u8()
	if not r.ok:
		return
	var now =  Time.get_ticks_usec()
	if _tick_us > 0 and now - _tick_us > STALL_US and Net._offset > - INF:
		_stale_floor = floori(Net._host_clock() + Net._offset - STALE_MARGIN_S * Net.rate)
		_stale_until = now + STALE_WINDOW_US
		_tick_us = now
	if now < _stale_until and t < _stale_floor:
		return
	for i in n:
		var id =  r.u16()
		var len =  r.u16()
		var at =  r.position()
		if not r.ok:
			return
		var e: NetEntity = Net.entities.get(id)
		if e != null and e.alive() and e.bleeding_of() != null and t >= int(e.get_meta("health_t", 0)):
			e.set_meta("health_t", t)
			e.bleeding_of().read_net(r)
			_read_face(r, e)
			_read_limbs(r, e)
		r.seek(at + len)
