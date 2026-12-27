class_name Shove
extends Node

const NODE_NAME =  "Shove"
const RANGE =  1.05
const RANGE_MIN =  0.3
const CONE =  deg_to_rad(50.0)
const HEIGHT =  0.6
const COOLDOWN =  0.9
const STAMINA =  0.06
const HOST_SLACK =  0.4
const A_IN =  0.1
const A_OUT =  0.25
const V_IN =  0.22
const V_HOLD =  0.5
const CHEST_AT =  1.3
const LIFT =  0.45
const SPEED =  {"head": 2.7, "neck": 2.8, "chestU": 3.0, "chestL": 2.8, "waist": 2.4, "pelvis": 2.0, 
	"uarm": 2.6, "farm": 2.4, "hand": 2.2, "thigh": 1.4, "shin": 0.8, "foot": 0.3}
const SOUND =  "fist_hit"
const SOUND_DB =  -3.0
const SHAKE =  0.05


class Pair:
	var pusher: Node3D
	var victim: Node3D
	var back =  false
	var t =  0.0
	var touched =  false
	var released =  false
	var victim_off =  false
	var a_clip: Animation
	var v_clip: Animation
	var contact =  0.3
	var release =  0.37
	var gap =  0.82
	var travel =  PackedFloat32Array()
	var dir =  Vector3.FORWARD
	var follow =  {}
	var anchor: Node3D = null


static var current: Shove
static var started =  0
static var released_count =  0
static var _cool =  {}
static var _clock =  0.0

var _pairs: Array = []


static func ensure(from: Node) -> Shove:
	if is_instance_valid(current):
		return current
	if from == null or not from.is_inside_tree():
		return null
	var scene =  from.get_tree().current_scene
	if scene == null:
		scene = from.get_tree().root
	var n =  Shove.new()
	n.name = NODE_NAME
	scene.add_child(n)
	current = n
	return n


static func body_of(p: Node) -> Node3D:
	if p is NpcHands:
		return (p as NpcHands).npc
	return p as Node3D


static func _avatar(n: Node) -> PlayerAvatar:
	return ZombieGrapple.avatar_of(n)


static func of(n: Node) -> Pair:
	if not is_instance_valid(current) or n == null:
		return null
	for p in current._pairs:
		var pr =  p as Pair
		if pr.pusher == n or pr.victim == n:
			return pr
	return null


static func busy(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.pusher == n


static func locks(n: Node) -> bool:
	var p =  of(n)
	if p == null:
		return false
	if n == p.pusher:
		return p.t < p.a_clip.length - A_OUT
	return not p.released


static func move_for(n: Node, dt: float) -> Vector3:
	var p =  of(n)
	if p == null or n != p.pusher or p.travel.is_empty() or not locks(n):
		return Vector3.ZERO
	var step =  _travel_at(p, p.t + dt) - _travel_at(p, p.t)
	return p.dir * step / maxf(dt, 0.0001)


static func _travel_at(p: Pair, t: float) -> float:
	if p.travel.is_empty():
		return 0.0
	var x =  clampf(t * 60.0, 0.0, float(p.travel.size() - 1))
	var i =  int(x)
	return lerpf(p.travel[i], p.travel[mini(i + 1, p.travel.size() - 1)], x - i)


static func can_drive(p: Player) -> bool:
	if p == null or not is_instance_valid(p):
		return false
	if p is NpcHands:
		var npc =  (p as NpcHands).npc
		return npc != null and npc.pilot != null
	return p.role == Player.Role.LOCAL


static func _upright(n: Node3D) -> bool:
	if n == null or not is_instance_valid(n) or not n.is_inside_tree():
		return false
	if Bodies.dead(n) or Bodies.down(n) or Bodies.lying(n) or Bodies.car_of(n) != null:
		return false
	var rd =  Bodies.ragdoll_of(n)
	return rd != null and not rd.is_any_dynamic()


static func _free(n: Node3D) -> bool:
	return of(n) == null and ZombieGrapple.of(n) == null and ZombieHold.kind_of(n) == ZombieHold.Kind.NONE


static func _clips_for(n: Node3D, names: Array) -> Array:
	var av =  _avatar(n)
	if av == null or av.anim == null or av.grapple_pose == null or av.skeleton == null:
		return []
	var out =  []
	for nm in names:
		if not av.anim.has_animation(nm):
			return []
		out.append(av.anim.get_animation(nm))
	return out


static func _pusher_ok(p: Player) -> bool:
	var me =  body_of(p)
	if not _upright(me) or not _free(me):
		return false
	if p.weapon == null or not (p.weapon is FPFists) or not p.weapon.equipped:
		return false
	if me is Player:
		var pl =  me as Player
		if pl.sliding or pl.flying or pl.swimming or pl.dance.active() or not pl.is_on_floor():
			return false
	if p.stamina.locked:
		return false
	return float(_cool.get(me.get_instance_id(), - INF)) <= _now()


static func _now() -> float:
	return _clock


static func _eye_of(p: Player) -> Vector3:
	var me =  body_of(p)
	return Bodies.eye(me) if me != p else p.camera.global_position


static func _flat_view(p: Player) -> Vector3:
	var v =  - Basis(Vector3.UP, p.yaw).z
	if p is NpcHands and (p as NpcHands).npc != null and (p as NpcHands).npc.pilot != null:
		var pv =  Bodies.view(body_of(p))
		v = Vector3(pv.x, 0.0, pv.z).normalized()
	return v


static func valid(p: Player, victim: Node3D, slack =  0.0) -> bool:
	if FpsRules.on:
		return false
	var me =  body_of(p)
	if victim == null or victim == me or not _upright(victim) or not _free(victim):
		return false
	if _clips_for(victim, ["push_vf", "push_vb"]).is_empty() or _clips_for(me, ["push_af", "push_ab"]).is_empty():
		return false
	var a =  Bodies.feet(me)
	var b =  Bodies.feet(victim)
	var flat =  Vector3(b.x - a.x, 0.0, b.z - a.z)
	var d =  flat.length()
	if d > RANGE + slack or d < RANGE_MIN or absf(b.y - a.y) > HEIGHT + slack:
		return false
	if d > 0.01 and _flat_view(p).angle_to(flat / d) > CONE + slack:
		return false
	var eye =  _eye_of(p)
	var q =  PhysicsRayQueryParameters3D.create(eye, b + Vector3.UP * CHEST_AT)
	var skip =  Bodies.rids(me)
	skip.append_array(Bodies.rids(victim))
	q.exclude = skip
	var hit =  me.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and not (hit.collider is CharacterBody3D):
		return false
	return true


static func target_for(p: Player) -> Node3D:
	if not _pusher_ok(p):
		return null
	var me =  body_of(p)
	var shape =  SphereShape3D.new()
	shape.radius = RANGE + 0.4
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, Bodies.feet(me) + Vector3.UP * 1.0)
	q.exclude = Bodies.rids(me)
	q.collide_with_areas = false
	var seen =  {}
	var best: Node3D = null
	var best_score =  INF
	var view =  _flat_view(p)
	for hit in me.get_world_3d().direct_space_state.intersect_shape(q, 64):
		var c: Object = hit.collider
		var v: Node3D = NpcEvents.victim_of(c)
		if v == null and c is Player:
			v = c as Player
		if v == null or seen.has(v.get_instance_id()):
			continue
		seen[v.get_instance_id()] = true
		if not valid(p, v):
			continue
		var to =  Bodies.feet(v) - Bodies.feet(me)
		to.y = 0.0
		var score =  to.length() + view.angle_to(to.normalized()) * 0.8
		if score < best_score:
			best_score = score
			best = v
	return best


static func request(p: Player, victim: Node3D) -> bool:
	if not can_drive(p) or not _pusher_ok(p) or not valid(p, victim):
		return false
	var me =  body_of(p)
	if Net.is_client():
		var vid =  Net.entity_of(victim)
		if vid == 0:
			return false
		var w =  NetWriter.new(Net.Msg.SHOVE)
		w.u16(vid)
		Net.send_server(w.bytes(), true)
	if not start(me, victim):
		return false
	p.stamina.spend(STAMINA)
	return true


static func start(pusher: Node3D, victim: Node3D) -> bool:
	if pusher == null or victim == null or not is_instance_valid(pusher) or not is_instance_valid(victim):
		return false
	var a_flat =  victim.global_position - pusher.global_position
	a_flat.y = 0.0
	if a_flat.length() < 0.01:
		return false
	var dir =  a_flat.normalized()
	var vf =  Bodies.view(victim)
	vf.y = 0.0
	var back =  vf.length() > 0.01 and vf.normalized().dot(dir) > 0.0
	var suffix =  "b" if back else "f"
	var ac =  _clips_for(pusher, ["push_a" + suffix])
	var vc =  _clips_for(victim, ["push_v" + suffix])
	if ac.is_empty() or vc.is_empty():
		return false
	var me =  ensure(pusher)
	if me == null:
		return false
	var p =  Pair.new()
	p.pusher = pusher
	p.victim = victim
	p.back = back
	p.dir = dir
	p.a_clip = ac[0]
	p.v_clip = vc[0]
	p.contact = float(p.a_clip.get_meta("contact", 0.3))
	p.release = float(p.a_clip.get_meta("release", 0.37))
	p.gap = float(p.a_clip.get_meta("gap", 0.82))
	p.travel = p.a_clip.get_meta("travel", PackedFloat32Array())
	for n in [pusher, victim]:
		var rd =  Bodies.ragdoll_of(n)
		if rd != null:
			p.follow[rd] = rd.follow_modifiers
			rd.follow_modifiers = true
			rd.pause_stance(p, true)
	me._pairs.append(p)
	_cool[pusher.get_instance_id()] = _now() + COOLDOWN
	started += 1
	var hands =  _hands_of(pusher)
	if hands != null and hands.weapon is FPFists:
		(hands.weapon as FPFists).shove_started()
	me._send(p)
	return true


static func _hands_of(n: Node3D) -> Player:
	if n is Player:
		return n as Player
	if n is Npc:
		return (n as Npc).hands
	return null


func _send(p: Pair) -> void :
	if not Net.is_host():
		return
	var a =  Net.entity_of(p.pusher)
	var v =  Net.entity_of(p.victim)
	if a == 0 or v == 0:
		return
	var w =  NetWriter.new(Net.Msg.SHOVE)
	w.u16(a)
	w.u16(v)
	Net.send_all(w.bytes(), true)


static func on_request(from: int, r: NetReader) -> void :
	var vid =  r.u16()
	if not r.ok or not Net.is_host():
		return
	var np =  NetPlayers.current
	var p: Player = np.player_of(from) if is_instance_valid(np) else null
	if p == null or not RoomRules.allowed(from, "melee"):
		return
	var e: NetEntity = Net.entities.get(vid)
	var victim =  e.node as Node3D if e != null and is_instance_valid(e.node) else null
	if victim == null:
		return
	if victim is Player and not RoomRules.allowed(from, "pvp"):
		return
	if Match.side(victim) != 0 and Match.spares(from, Match.side(victim)):
		return
	var me =  body_of(p)
	var cd =  float(_cool.get(me.get_instance_id(), - INF))
	if cd > _now() + 0.15 or not _upright(me) or not _free(me) or not (p.weapon is FPFists) or p.stamina.locked:
		return
	if me is Player and ((me as Player).sliding or (me as Player).flying or (me as Player).swimming or (me as Player).dance.active()):
		return
	if not valid(p, victim, HOST_SLACK):
		return
	if start(me, victim):
		p.stamina.spend(STAMINA)


static func on_start(_from: int, r: NetReader) -> void :
	var aid =  r.u16()
	var vid =  r.u16()
	if not r.ok or Net.authority():
		return
	var ae: NetEntity = Net.entities.get(aid)
	var ve: NetEntity = Net.entities.get(vid)
	var a =  ae.node as Node3D if ae != null and is_instance_valid(ae.node) else null
	var v =  ve.node as Node3D if ve != null and is_instance_valid(ve.node) else null
	if a == null or v == null:
		return
	var old =  of(a)
	if old != null and old.pusher == a and old.victim == v:
		return
	if not _upright(v) or not _free(a) or not _free(v):
		return
	start(a, v)


func _enter_tree() -> void :
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null


func _process(dt: float) -> void :
	_clock += dt
	for p in _pairs.duplicate():
		_tick(p as Pair, dt)


func _remove(p: Pair) -> void :
	for n in [p.pusher, p.victim]:
		if is_instance_valid(n):
			var av =  _avatar(n)
			if av != null and av.grapple_pose != null:
				av.grapple_pose.clear()
	for rd in p.follow:
		if is_instance_valid(rd):
			(rd as Ragdoll).follow_modifiers = bool(p.follow[rd])
			(rd as Ragdoll).pause_stance(p, false)
	p.follow.clear()
	if is_instance_valid(p.anchor):
		p.anchor.queue_free()
	_pairs.erase(p)


func _victim_off(p: Pair) -> void :
	if p.victim_off:
		return
	p.victim_off = true
	if is_instance_valid(p.victim):
		var av =  _avatar(p.victim)
		if av != null and av.skeleton != null:
			p.anchor = Node3D.new()
			add_child(p.anchor)
			p.anchor.global_transform = av.skeleton.global_transform
		if av != null and av.grapple_pose != null:
			av.grapple_pose.clear()
		var rd =  Bodies.ragdoll_of(p.victim)
		if rd != null and p.follow.has(rd):
			rd.follow_modifiers = bool(p.follow[rd])
			rd.pause_stance(p, false)
			p.follow.erase(rd)


func _tick(p: Pair, dt: float) -> void :
	if not is_instance_valid(p.pusher):
		if is_instance_valid(p.victim):
			_victim_off(p)
		_remove(p)
		return
	if not _standing(p.pusher):
		_remove(p)
		return
	p.t += dt
	if not p.victim_off and ( not is_instance_valid(p.victim) or ( not p.released and not _standing(p.victim))):
		_victim_off(p)
	if not p.touched and p.t >= p.contact:
		p.touched = true
		_touch(p)
	if not p.released and p.t >= p.release and not p.victim_off:
		p.released = true
		_release(p)
	if p.released and not p.victim_off:
		if Net.authority() or Bodies.down(p.victim) or p.t >= p.release + V_HOLD:
			_victim_off(p)
	if p.t >= p.a_clip.length:
		_remove(p)
		return
	var fp =  _fp(p.pusher)
	var wa =  minf(1.0, p.t / A_IN) * (1.0 - smoothstep(p.a_clip.length - A_OUT, p.a_clip.length, p.t))
	var av_a =  _avatar(p.pusher)
	var av_v =  _avatar(p.victim) if not p.victim_off else null
	var back =  _travel_at(p, p.t)
	if av_a != null:
		_drive(av_a.grapple_pose, av_v.skeleton if av_v != null else p.anchor, p.a_clip, p.t, wa, p.gap, back, 
			0.0 if fp else 0.5, 1.0, fp)
	if av_v != null:
		var wv =  smoothstep(0.0, V_IN, p.t)
		_drive(av_v.grapple_pose, av_a.skeleton if av_a != null else null, p.v_clip, minf(p.t, p.v_clip.length), wv, 
			p.gap, back, 1.0 if fp else 0.5, -1.0 if p.back else 1.0, _fp(p.victim))


static func _standing(n: Node3D) -> bool:
	if not is_instance_valid(n) or Bodies.dead(n):
		return false
	var rd =  Bodies.ragdoll_of(n)
	if n is Player:
		return not (n as Player).is_down()
	return rd != null and not Bodies.down(n)


static func _fp(n: Node3D) -> bool:
	var pl =  n as Player
	return pl != null and pl.role == Player.Role.LOCAL and pl.real_fp


func _drive(gp: GrapplePose, partner: Node3D, clip: Animation, at: float, w: float, gap: float, back: float, 
		share: float, face: float, keep_head: bool) -> void :
	if gp == null:
		return
	gp.weight = w
	gp.partner = partner
	gp.gap = gap
	gp.back = back
	gp.align = 1.0 if partner != null else 0.0
	gp.share = share
	gp.face = face
	gp.keep_head = keep_head
	gp.layers = [[clip, at, 1.0]]


func _touch(p: Pair) -> void :
	var host: Node3D = p.victim if is_instance_valid(p.victim) else p.pusher
	Sfx.play_at(host, SOUND, SOUND_DB, "impact")
	var pl =  p.pusher as Player
	if pl != null and pl.role == Player.Role.LOCAL:
		pl.shake.add(SHAKE)
	var vl =  p.victim as Player
	if vl != null and vl.role == Player.Role.LOCAL:
		vl.shake.add(SHAKE * 2.0)


func _release(p: Pair) -> void :
	if not Net.authority() or not is_instance_valid(p.victim):
		return
	var rd =  Bodies.ragdoll_of(p.victim)
	if rd == null:
		return
	var ctrl: RagdollController = null
	if p.victim is Player:
		ctrl = (p.victim as Player).ragdoll_ctrl
	elif p.victim is TrainingDummy:
		ctrl = (p.victim as TrainingDummy).controller
	if ctrl == null:
		return
	ctrl.knock_down()
	var dir =  p.dir
	for part in rd.attached_parts():
		var b =  rd.bodies[part] as DollPart
		if b == null:
			continue
		var base =  DollBleeding._base(str(part))
		var sp =  float(SPEED.get(base, 2.0)) * Bodies.strength(p.pusher)
		b.linear_velocity += dir * sp + Vector3.UP * LIFT
	released_count += 1
	if rd.bodies.has("chestU"):
		NpcEvents.struck(p.pusher, rd.bodies["chestU"], rd.part_position("chestU"))
