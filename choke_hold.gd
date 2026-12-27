class_name ChokeHold
extends Node

enum Phase{IN, HOLD, ESCAPE, RELEASE, DROP, STOP, PUSH}
enum Kind{REAR, FRONT}
enum Op{START, LET_GO, SQUEEZE, EASE, PUSH}
enum Ev{START, HOLD, LIMP, DEAD, ESCAPE, RELEASE, DROP, STOP, STATE, BURST, PUSH}

const NODE_NAME =  "ChokeHold"
const PREFIXES =  ["choke_", "chokef_"]
const CLIPS =  ["in", "loop", "squeeze", "weak", "limp", "escape", "release", "drop", "push"]
const BURST_SETS =  [["drive", "elbows"], ["pry", "knee"]]
const BURST_SFX_SETS =  [["body_hit", "fist_hit"], ["body_hit", "body_hit"]]
const NECK_PARTS =  ["neck", "head"]
const REACH =  1.35
const REACH_MIN =  0.25
const HEIGHT =  0.45
const BEHIND =  deg_to_rad(90.0)
const VIEW =  deg_to_rad(70.0)
const HOST_SLACK =  0.35
const COOLDOWN =  1.2
const REGRAB =  4.0
const STAMINA =  0.08
const FADE_IN =  0.25
const V_FADE_IN =  0.2
const FADE_OUT =  0.3
const BLEND =  0.2
const LIMP_FADE =  0.8
const RATE =  1.0
const SQUEEZE_RATE =  1.6
const OUT_RATE =  5.0
const FIGHT_LOOSEN =  0.3
const SQUEEZE_DRAIN =  0.1
const STEP =  0.07
const DECAY =  0.1
const SQUEEZE_HOLDS =  0.6
const MIN_STRENGTH =  0.15
const NPC_RATE =  Vector2(3.2, 5.0)
const PULSE =  0.55
const PRESS_GAP =  5
const PULSE_TAU =  0.35
const FIGHT_TAU =  0.12
const APPROACH =  0.54
const WEAK_FROM =  0.45
const DEAD_HOLD =  2.2
const KO_TIME =  15.0
const CLOSE_SPEED =  2.5
const HOLD_SPEED =  0.8
const TRAVEL_SPEED =  4.0
const BREAK =  0.85
const TURN_RATE =  5.0
const YAW_FREE =  0.35
const YAW_TAU =  0.12
const PITCH_UP =  0.18
const PITCH_TAU =  0.35
const STATE_EVERY =  0.25
const GHOST_CLEAR =  0.75
const GHOST_MAX =  2.5
const GRAB_SFX =  "body_hit"
const GRAB_DB =  -12.0
const ELBOW_SFX =  "fist_hit"
const ELBOW_DB =  -4.0
const SHAKE_GRAB =  0.05
const SHAKE_ELBOW =  0.12
const SHAKE_BURST =  0.06
const BURST_DB =  -9.0
const BURST_TAU =  0.08
const BURST_WEAK =  0.6
const CUT_TAU =  0.15
const WALK_RATE =  Vector2(0.6, 1.3)
const SQ_IN =  0.07
const SQ_OUT =  0.3
const WALKS =  ["walk_f", "walk_b", "walk_l", "walk_r", "walk_f_w", "walk_b_w", "walk_l_w", "walk_r_w", 
	"walk_f_l", "walk_b_l", "walk_l_l", "walk_r_l"]
const WALK_DIRS =  ["f", "b", "l", "r"]
const WALK_FWD =  0.8
const WALK_BACK =  1.0
const WALK_SIDE =  0.6
const WALK_LAG =  0.12
const WALK_GAP_K =  3.0
const WALK_GAP_TOP =  0.6
const WALK_FROM =  0.08
const WALK_FULL =  0.35
const WALK_TAU =  0.12
const WALK_DIR_TAU =  0.15
const WALK_VEL_TAU =  0.1
const WALK_BURST =  0.3
const FOLLOW_TOP =  3.0
const DIR_DEAD =  0.12
const DIR_RATE =  1.6
const TURN_SHUFFLE =  0.6
const WALL_PAD =  0.2
const CHAIN =  0.3
const CAN_EVERY =  0.15
const EDGE_STEPS =  [0.15, 0.3, 0.45, 0.6, 0.75]
const EDGE_REFINE =  3
const EDGE_UP =  0.35
const EDGE_DROP =  1.2
const EDGE_STOP =  0.22
const EDGE_PUSH =  0.6
const EDGE_AUTO =  0.45
const AUTO_WISH =  0.5
const AUTO_T =  0.1
const EDGE_TAU =  0.1
const PUSH_SPEED =  1.1
const PUSH_LIFT =  0.5


class Pair:
	var choker: Node3D
	var victim: Node3D
	var phase =  Phase.IN
	var kind =  Kind.REAR
	var scripted =  false
	var let_req =  false
	var burst_cut =  -1.0
	var press_at =  -100
	var t =  0.0
	var loop_t =  0.0
	var prev_a: Array = []
	var prev_v: Array = []
	var x =  1.0
	var w_stop =  1.0
	var pulse =  0.0
	var fight =  0.0
	var burst =  -1
	var burst_t =  0.0
	var burst_w =  0.0
	var bursts =  0
	var loop_from =  0.0
	var loop_to =  0.0
	var weak =  0.0
	var limp =  0.0
	var out =  false
	var dead =  false
	var dead_t =  0.0
	var progress =  0.0
	var squeeze =  false
	var sq_w =  0.0
	var walk_w =  0.0
	var walk_ta =  0.0
	var walk_tv =  0.0
	var dw_a =  {"b": 1.0}
	var dw_v =  {"b": 1.0}
	var va =  Vector3.ZERO
	var vv =  Vector3.ZERO
	var last_fa =  Vector3.INF
	var last_fv =  Vector3.INF
	var turn_rate =  0.0
	var ox =  0.0
	var npc_t =  0.0
	var state_t =  0.0
	var grabbed =  false
	var elbowed =  false
	var freed =  false
	var handed =  false
	var victim_off =  false
	var gap_in =  0.68
	var err0 =  0.0
	var last_gap =  0.3
	var last_back =  0.0
	var dir =  Vector3.FORWARD
	var edge =  INF
	var wish_f =  0.0
	var auto_t =  0.0
	var anchor: Node3D = null
	var follow =  {}
	var clips =  {}

	func other(n: Node) -> Node3D:
		return victim if n == choker else choker


static var current: ChokeHold
static var started =  0
static var escapes =  0
static var releases =  0
static var drops =  0
static var pushes =  0
static var kos =  0
static var kills =  0
static var breaks =  0
static var last_end =  ""
static var _cool =  {}
static var _regrab =  {}
static var _clock =  0.0
static var _can =  {}

var _pairs: Array = []
var _ghosts: Array = []


static func ensure(from: Node) -> ChokeHold:
	if is_instance_valid(current):
		return current
	if from == null or not from.is_inside_tree():
		return null
	var scene =  from.get_tree().current_scene
	if scene == null:
		scene = from.get_tree().root
	var n =  ChokeHold.new()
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
	n = body_of(n)
	for p in current._pairs:
		var pr =  p as Pair
		if pr.choker == n or pr.victim == n:
			return pr
	return null


static func choking(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.choker == body_of(n) and p.phase != Phase.STOP


static func choked(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.victim == body_of(n) and not p.freed and not p.victim_off and p.phase != Phase.STOP


static func gagged(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.victim == body_of(n) and (p.phase == Phase.IN or p.phase == Phase.HOLD)


static func busy(n: Node) -> bool:
	var p =  of(n)
	if p == null:
		return false
	if p.choker == body_of(n):
		return p.phase != Phase.STOP
	return choked(n)


static func struggling(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.victim == body_of(n) and p.phase == Phase.HOLD and not p.out


static func locks(n: Node) -> bool:
	var p =  of(n)
	if p == null:
		return false
	n = body_of(n)
	if n == p.victim and (p.victim_off or p.freed and p.phase == Phase.STOP):
		return false
	match p.phase:
		Phase.IN, Phase.HOLD:
			return true
		Phase.STOP:
			return false
	var side =  "_a" if n == p.choker else "_v"
	var c =  p.clips.get(_phase_name(p.phase) + side) as Animation
	return c != null and p.t < c.length - FADE_OUT


static func drives(n: Node) -> bool:
	return locks(n)


static func move_for(n: Node, dt: float) -> Vector3:
	var p =  of(n)
	if p == null or not locks(n):
		return Vector3.ZERO
	n = body_of(n)
	var me_choker =  n == p.choker
	match p.phase:
		Phase.IN:
			if not me_choker:
				return Vector3.ZERO
			return _close(p, p.gap_in - _in_back(p, p.t + dt), dt, CLOSE_SPEED)
		Phase.HOLD:
			if me_choker:
				return walk_for(n, _pilot_wish(n))
			var target =  Bodies.feet(p.choker) + p.dir * _gap(p, "loop")
			var to =  target - Bodies.feet(p.victim)
			to.y = 0.0
			return _edge_clamp(p, (to / maxf(dt, 0.0001)).limit_length(FOLLOW_TOP))
	var c =  p.clips.get(_phase_name(p.phase) + ("_a" if me_choker else "_v")) as Animation
	if c == null:
		return Vector3.ZERO
	var step =  _travel(c, p.t + dt) - _travel(c, p.t)
	return (p.dir * step / maxf(dt, 0.0001)).limit_length(TRAVEL_SPEED)


static func walking(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.phase == Phase.HOLD and n is Player and not (n is NpcHands) and body_of(n) == p.choker


static func walk_for(n: Node, wish: Vector3) -> Vector3:
	var p =  of(n)
	if p == null or p.phase != Phase.HOLD or body_of(n) != p.choker or not is_instance_valid(p.victim):
		return Vector3.ZERO
	wish.y = 0.0
	wish = wish.limit_length(1.0)
	var left =  Vector3.UP.cross(p.dir)
	var f =  wish.dot(p.dir)
	p.wish_f = f
	var v =  p.dir * f * (WALK_FWD if f > 0.0 else WALK_BACK) + left * wish.dot(left) * WALK_SIDE
	var to =  Bodies.feet(p.victim) - Bodies.feet(p.choker)
	to.y = 0.0
	var d =  to.length()
	if d < 0.01:
		return _edge_clamp(p, v)
	var n_to =  to / d
	var err =  d - _gap(p, "loop")
	var along =  v.dot(n_to)
	if along < 0.0 and err > 0.0:
		v -= n_to * along * clampf(err / WALK_LAG, 0.0, 1.0)
	elif along > 0.0 and err < 0.0:
		v -= n_to * along * clampf( - err / WALK_LAG, 0.0, 1.0)
	return _edge_clamp(p, v + n_to * clampf(err * WALK_GAP_K, - WALK_GAP_TOP, WALK_GAP_TOP))


static func _edge_clamp(p: Pair, v: Vector3) -> Vector3:
	if p.edge == INF:
		return v
	var f =  v.dot(p.dir)
	var top =  maxf(0.0, p.edge - EDGE_STOP) / EDGE_TAU
	return v - p.dir * (f - top) if f > top else v


static func _pair_rids(p: Pair) -> Array[RID]:
	var ex: Array[RID] = []
	for b in [p.choker, p.victim]:
		if b is CollisionObject3D:
			ex.append((b as CollisionObject3D).get_rid())
		var rd =  Bodies.ragdoll_of(b)
		if rd != null:
			for part in rd.bodies:
				var cb =  rd.bodies[part] as CollisionObject3D
				if cb != null:
					ex.append(cb.get_rid())
	return ex


static func _ground_at(space: PhysicsDirectSpaceState3D, at: Vector3, ex: Array[RID]) -> bool:
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * EDGE_UP, at + Vector3.DOWN * EDGE_DROP, 1, ex)
	return not space.intersect_ray(q).is_empty()


static func _edge_of(p: Pair) -> float:
	if not is_instance_valid(p.victim) or not p.victim.is_inside_tree():
		return INF
	var ex =  _pair_rids(p)
	var space =  p.victim.get_world_3d().direct_space_state
	var base =  Bodies.feet(p.victim)
	var low =  base + Vector3.UP * EDGE_UP
	var prev =  0.0
	for d: float in EDGE_STEPS:
		var at =  base + p.dir * d
		var q =  PhysicsRayQueryParameters3D.create(low, at + Vector3.UP * EDGE_UP, 1, ex)
		if not space.intersect_ray(q).is_empty():
			return INF
		if not _ground_at(space, at, ex):
			var lo =  prev
			var hi =  d
			for i in EDGE_REFINE:
				var mid =  (lo + hi) * 0.5
				if _ground_at(space, base + p.dir * mid, ex):
					lo = mid
				else:
					hi = mid
			return (lo + hi) * 0.5
		prev = d
	return INF


static func can_push(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.choker == body_of(n) and p.phase == Phase.HOLD and p.edge <= EDGE_PUSH


static func push_off(pl: Player) -> bool:
	var pr =  of(pl)
	if pr == null or pr.choker != body_of(pl) or pr.phase != Phase.HOLD or pr.edge > EDGE_PUSH:
		return false
	if Net.is_client():
		var w =  NetWriter.new(Net.Msg.CHOKE)
		w.u8(Op.PUSH)
		w.u16(0)
		Net.send_server(w.bytes(), true)
		return true
	return current._push(pr)


static func partner_part(n: Node, part: DollPart) -> bool:
	var p =  of(n)
	if p == null or part.ragdoll == null:
		return false
	for b in [p.choker, p.victim]:
		if is_instance_valid(b) and Bodies.ragdoll_of(b) == part.ragdoll:
			return true
	return false


static func _pilot_wish(n: Node) -> Vector3:
	var npc =  body_of(n) as Npc
	if npc == null or npc.pilot == null:
		return Vector3.ZERO
	return Basis(Vector3.UP, npc.pilot.yaw) * Vector3(npc.pilot.move.x, 0.0, npc.pilot.move.y)


static func _choker_yaw(p: Pair) -> float:
	var npc =  p.choker as Npc
	if npc != null:
		return npc.pilot.yaw if npc.pilot != null else INF
	var pl =  p.choker as Player
	return pl.yaw if pl != null else INF


static func _close(p: Pair, want: float, dt: float, top: float) -> Vector3:
	if not is_instance_valid(p.victim) or not is_instance_valid(p.choker):
		return Vector3.ZERO
	var to =  Bodies.feet(p.victim) - Bodies.feet(p.choker)
	to.y = 0.0
	var d =  to.length()
	if d < 0.01:
		return Vector3.ZERO
	var v =  clampf((d - want) / maxf(dt, 0.0001), - top, top)
	return to / d * v


static func face_for(n: Node) -> Vector3:
	var p =  of(n)
	if p == null:
		return Vector3.INF
	n = body_of(n)
	if not is_instance_valid(p.victim):
		return Vector3.INF
	var at =  Bodies.feet(p.victim)
	if n == p.choker:
		return at
	return at + p.dir * (10.0 if p.kind == Kind.REAR else -10.0)


static func want_yaw(n: Node) -> float:
	var p =  of(n)
	if p == null:
		return INF
	if p.kind == Kind.FRONT and body_of(n) == p.victim:
		return atan2(p.dir.x, p.dir.z)
	return atan2( - p.dir.x, - p.dir.z)


static func steer(pl: Player, dt: float) -> void :
	var p =  of(pl)
	if p == null or not locks(pl):
		return
	var want =  atan2( - p.dir.x, - p.dir.z)
	if body_of(pl) == p.choker:
		var off =  angle_difference(want, pl.yaw)
		if absf(off) > YAW_FREE:
			var lim =  want + clampf(off, - YAW_FREE, YAW_FREE)
			pl.yaw += angle_difference(pl.yaw, lim) * (1.0 - exp( - dt / YAW_TAU))
		return
	if p.kind == Kind.FRONT:
		want = atan2(p.dir.x, p.dir.z)
	pl.yaw += angle_difference(pl.yaw, want) * (1.0 - exp( - dt / YAW_TAU))
	if p.phase == Phase.IN or p.phase == Phase.HOLD:
		var up =  PITCH_UP * (1.0 - p.limp)
		pl.pitch += (up - pl.pitch) * (1.0 - exp( - dt / PITCH_TAU))


static func _phase_name(ph: int) -> String:
	match ph:
		Phase.IN:
			return "in"
		Phase.ESCAPE:
			return "escape"
		Phase.RELEASE:
			return "release"
		Phase.DROP:
			return "drop"
		Phase.PUSH:
			return "push"
	return "loop"


static func _gap(p: Pair, nm: String) -> float:
	var c =  p.clips.get(nm + "_a") as Animation
	return float(c.get_meta("gap", 0.3)) if c != null else 0.3


static func _travel(c: Animation, t: float) -> float:
	if c == null:
		return 0.0
	var arr: PackedFloat32Array = c.get_meta("travel", PackedFloat32Array())
	if arr.is_empty():
		return 0.0
	var fps =  float(c.get_meta("fps", 60.0))
	var x =  clampf(t * fps, 0.0, float(arr.size() - 1))
	var i =  int(x)
	return lerpf(arr[i], arr[mini(i + 1, arr.size() - 1)], x - i)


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
	return of(n) == null and Shove.of(n) == null and ZombieGrapple.of(n) == null\
	and ZombieHold.kind_of(n) == ZombieHold.Kind.NONE and ZombieHold.by(n) == null


static func _arms(n: Node3D) -> float:
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return 0.0
	var arms =  0.0
	for side in ZombieHold.ARMS:
		var k =  1.0
		for part in side:
			if not rd.is_attached(part) or rd.gone_parts.has(part):
				k = 0.0
				break
			if rd.bleeding != null and rd.bleeding.bone_broken.has(part):
				k = minf(k, 0.5)
		arms += k * 0.5
	return arms


static func _two_arms(n: Node3D) -> bool:
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return false
	for side in ZombieHold.ARMS:
		for part in side:
			if not rd.is_attached(part) or rd.gone_parts.has(part):
				return false
	return true


static func _neck_ok(n: Node3D) -> bool:
	var rd =  Bodies.ragdoll_of(n)
	return rd != null and rd.is_attached("head") and rd.is_attached("neck") and not rd.gone_parts.has("head")


static func bursts_of(p: Pair) -> Array:
	return BURST_SETS[p.kind]


static func _clips_for(n: Node3D, side: String, kind =  Kind.REAR) -> Dictionary:
	var av =  _avatar(n)
	if av == null or av.anim == null or av.grapple_pose == null or av.skeleton == null:
		return {}
	var out =  {}
	for nm in CLIPS + BURST_SETS[kind] + WALKS:
		var full: String = PREFIXES[kind] + nm + side
		if not av.anim.has_animation(full):
			return {}
		out[nm + side] = av.anim.get_animation(full)
	return out


static func _choker_ok(p: Player) -> bool:
	var me =  body_of(p)
	if not _upright(me) or not _free(me) or Bodies.zombie(me) or not _two_arms(me):
		return false
	if me is Player:
		var pl =  me as Player
		if pl.sliding or pl.flying or pl.swimming or pl.dance.active() or not pl.is_on_floor()\
		or pl.prone != Player.Prone.NONE or pl.climb_ctrl.active() or pl.seat != null:
			return false
		if pl.haul.active() or pl.pickup.active() or pl.carry_ctrl.active():
			return false
	if p.stamina != null and p.stamina.locked:
		return false
	return float(_cool.get(me.get_instance_id(), - INF)) <= _clock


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
	if victim == null or victim == me or not (victim is Player or victim is TrainingDummy):
		return false
	if not _upright(victim) or not _free(victim) or Bodies.zombie(victim) or not _neck_ok(victim):
		return false
	var b_dead =  Bodies.ragdoll_of(victim)
	if b_dead == null or (b_dead.bleeding != null and b_dead.bleeding.immortal):
		return false
	var key =  "%d:%d" % [me.get_instance_id(), victim.get_instance_id()]
	if float(_regrab.get(key, - INF)) > _clock:
		return false
	var to_side =  Match.side(victim)
	if to_side != 0 and Match.spares(Match.side(me), to_side):
		return false
	var kind =  kind_for(me, victim)
	if kind < 0 or _clips_for(victim, "_v", kind).is_empty() or _clips_for(me, "_a", kind).is_empty():
		return false
	var a =  Bodies.feet(me)
	var b =  Bodies.feet(victim)
	var flat =  Vector3(b.x - a.x, 0.0, b.z - a.z)
	var d =  flat.length()
	if d > REACH + slack or d < REACH_MIN or absf(b.y - a.y) > HEIGHT + slack:
		return false
	var dir =  flat / d
	if _flat_view(p).angle_to(dir) > VIEW + slack:
		return false
	var q =  PhysicsRayQueryParameters3D.create(_eye_of(p), Bodies.head(victim))
	var skip =  Bodies.rids(me)
	skip.append_array(Bodies.rids(victim))
	if me is CollisionObject3D:
		skip.append((me as CollisionObject3D).get_rid())
	if victim is CollisionObject3D:
		skip.append((victim as CollisionObject3D).get_rid())
	q.exclude = skip
	var hit =  me.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.collider is CharacterBody3D


static func kind_for(me: Node3D, victim: Node3D) -> int:
	if me == null or victim == null:
		return -1
	var flat =  Bodies.feet(victim) - Bodies.feet(me)
	flat.y = 0.0
	var vf =  Bodies.view(victim)
	vf.y = 0.0
	if flat.length() < 0.01 or vf.length() < 0.01:
		return -1
	return Kind.REAR if vf.normalized().angle_to(flat.normalized()) <= BEHIND else Kind.FRONT


static func neck_victim(c: Object) -> Node3D:
	var part =  c as DollPart
	if part == null or not is_instance_valid(part) or part.ragdoll == null or not NECK_PARTS.has(part.part_name):
		return null
	var v =  part.ragdoll.get_parent() as Node3D
	return v if v is Player or v is TrainingDummy else null


static func _allowed(p: Player, victim: Node3D) -> bool:
	if not RoomRules.can(p, "melee") or not RoomRules.can(p, "grab"):
		return false
	if victim is Player and not RoomRules.can(p, "pvp"):
		return false
	return not (Match.side(victim) != 0 and Match.spares(Match.side(body_of(p)), Match.side(victim)))


static func aims_at(p: Player, c: Object) -> bool:
	var v =  neck_victim(c)
	return v != null and _choker_ok(p) and valid(p, v)


static func scripted(n: Node) -> bool:
	var p =  of(n)
	return p != null and p.scripted


static func neck_of(v: Node3D) -> DollPart:
	var rd =  Bodies.ragdoll_of(v)
	return rd.bodies.get("neck") as DollPart if rd != null else null


static func grab(p: Player, c: Object, by_script =  false) -> bool:
	var v =  neck_victim(c)
	if v == null or p == null or of(p) != null:
		return false
	var slack =  HOST_SLACK if p.role == Player.Role.REMOTE else 0.0
	if not _choker_ok(p) or not valid(p, v, slack) or not _allowed(p, v):
		return false
	if Net.is_client():
		return request(p, v)
	if not start(body_of(p), v, kind_for(body_of(p), v)):
		return false
	of(p).scripted = by_script
	if p.stamina != null:
		p.stamina.spend(STAMINA)
	return true


static func ungrab(p: Player) -> void :
	var pr =  of(p)
	if pr == null or pr.choker != body_of(p):
		return
	if pr.phase == Phase.IN:
		pr.let_req = true
		if Net.is_client():
			let_go(p)
		return
	let_go(p)


static func aimed(p: Player) -> int:
	if p == null or not is_instance_valid(p) or p.camera == null or not p.is_inside_tree():
		return -1
	var id =  p.get_instance_id()
	var now =  Time.get_ticks_msec() / 1000.0
	var e: Array = _can.get(id, [])
	if not e.is_empty() and now - float(e[0]) < CAN_EVERY and now >= float(e[0]):
		return int(e[1])
	var k =  -1
	var me =  body_of(p)
	var eye =  p.camera.global_position
	var look =  Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)) * Vector3.FORWARD
	var q =  PhysicsRayQueryParameters3D.create(eye, eye + look * PlayerGrab.REACH)
	q.exclude = p.self_rids()
	var hit =  me.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var v =  neck_victim(hit.collider)
		if v != null and _choker_ok(p) and valid(p, v):
			k = kind_for(me, v)
	_can[id] = [now, k]
	return k


static func request(p: Player, victim: Node3D) -> bool:
	if not can_drive(p) or not _choker_ok(p) or not valid(p, victim):
		return false
	if Net.is_client():
		var vid =  Net.entity_of(victim)
		if vid == 0:
			return false
		var w =  NetWriter.new(Net.Msg.CHOKE)
		w.u8(Op.START)
		w.u16(vid)
		Net.send_server(w.bytes(), true)
		return true
	if not start(body_of(p), victim, kind_for(body_of(p), victim)):
		return false
	if p.stamina != null:
		p.stamina.spend(STAMINA)
	return true


static func let_go(p: Player) -> bool:
	var pr =  of(p)
	if pr == null or pr.choker != body_of(p):
		return false
	if Net.is_client():
		var w =  NetWriter.new(Net.Msg.CHOKE)
		w.u8(Op.LET_GO)
		w.u16(0)
		Net.send_server(w.bytes(), true)
		return true
	return current._let_go(pr)


static func squeeze(p: Player, on: bool) -> void :
	var pr =  of(p)
	if pr == null or pr.choker != body_of(p):
		return
	if Net.is_client():
		if pr.squeeze != on:
			var w =  NetWriter.new(Net.Msg.CHOKE)
			w.u8(Op.SQUEEZE if on else Op.EASE)
			w.u16(0)
			Net.send_server(w.bytes(), true)
		pr.squeeze = on
		return
	pr.squeeze = on


static func press(n: Node) -> void :
	var p =  of(n)
	if p == null or p.victim != body_of(n) or p.phase != Phase.HOLD or p.out:
		return
	p.pulse = minf(1.0, p.pulse + PULSE)
	if not _burst_on(p) and (Net.authority() or _predicts(p)):
		_start_burst(p, -1)
	if not Net.authority():
		return
	var now =  Engine.get_physics_frames()
	if now - p.press_at < PRESS_GAP:
		return
	p.press_at = now
	p.progress += STEP * strength(p)
	if p.progress >= 1.0:
		current._escape(p)


static func _predicts(p: Pair) -> bool:
	return not Net.authority() and p.victim is Player and (p.victim as Player).role == Player.Role.LOCAL


static func _burst_len(p: Pair) -> float:
	if p.burst < 0:
		return 0.0
	var c =  p.clips.get(bursts_of(p)[p.burst] + "_a") as Animation
	return c.length if c != null else 0.0


static func _burst_on(p: Pair) -> bool:
	return p.burst >= 0 and p.burst_cut < 0.0 and p.burst_t < _burst_len(p)


static func _cut_burst(p: Pair) -> void :
	if not _burst_on(p):
		return
	p.burst_cut = p.burst_t
	p.loop_to = p.loop_t


static func _start_burst(p: Pair, kind: int) -> void :
	if p.out or p.phase != Phase.HOLD or p.weak > BURST_WEAK or p.walk_w > WALK_BURST:
		return
	var n =  bursts_of(p).size()
	if kind < 0:
		kind = (p.burst + 1) % n if p.burst >= 0 else randi() % n
	p.burst = kind
	p.burst_t = 0.0
	p.burst_cut = -1.0
	p.bursts += 1
	var lc =  p.clips.get("loop_a") as Animation
	p.loop_from = p.loop_t
	p.loop_to = ceilf(p.loop_t / lc.length - 0.001) * lc.length if lc != null and lc.length > 0.0 else p.loop_t
	if is_instance_valid(current):
		current._send(Ev.BURST, p)


static func strength(p: Pair) -> float:
	var v =  p.victim
	var stam =  Bodies.vigor(v)
	if v is Player and (v as Player).stamina != null:
		stam = minf(stam, (v as Player).stamina.air)
	var k =  _arms(v) * (0.6 + 0.4 * stam) * (1.0 - 0.7 * p.weak)
	var grip =  maxf(_arms(p.choker), 0.3) * Bodies.strength(p.choker)
	return maxf(MIN_STRENGTH, k * Bodies.strength(v) / grip * (SQUEEZE_HOLDS if p.squeeze else 1.0))


static func asphyxia(p: Pair) -> float:
	var pl =  p.victim as Player
	if pl != null and pl.vitals != null:
		return pl.vitals.asphyxia
	return p.ox


static func start(choker: Node3D, victim: Node3D, kind =  Kind.REAR) -> bool:
	if choker == null or victim == null or not is_instance_valid(choker) or not is_instance_valid(victim):
		return false
	var flat =  Bodies.feet(victim) - Bodies.feet(choker)
	flat.y = 0.0
	if flat.length() < 0.05 or kind < 0:
		return false
	var ca =  _clips_for(choker, "_a", kind)
	var cv =  _clips_for(victim, "_v", kind)
	if ca.is_empty() or cv.is_empty():
		return false
	var me =  ensure(choker)
	if me == null:
		return false
	var p =  Pair.new()
	p.choker = choker
	p.victim = victim
	p.kind = kind
	p.dir = flat.normalized()
	p.clips = ca
	p.clips.merge(cv)
	p.gap_in = _gap(p, "in")
	p.err0 = flat.length() - p.gap_in
	for n in [choker, victim]:
		var rd =  Bodies.ragdoll_of(n)
		if rd != null:
			p.follow[rd] = rd.follow_modifiers
			rd.follow_modifiers = true
			rd.pause_stance(p, true)
	me._pairs.append(p)
	me._ghost(choker, victim)
	_cool[choker.get_instance_id()] = _clock + COOLDOWN
	started += 1
	var npc =  victim as Npc
	if npc != null and npc.brain != null and Net.authority():
		npc.brain.grabbed_by(choker)
	if Net.authority():
		var rd_v =  Bodies.ragdoll_of(victim)
		if rd_v != null and rd_v.bodies.has("neck"):
			NpcEvents.struck(choker, rd_v.bodies["neck"], rd_v.part_position("neck"))
	me._send(Ev.START, p)
	return true


func _enter_tree() -> void :
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null


func _process(dt: float) -> void :
	_clock += dt
	for p in _pairs.duplicate():
		_tick(p as Pair, dt)
	_tick_ghosts()


func _ghost(a: Node3D, b: Node3D) -> void :
	for g in _ghosts:
		if (g[0] == a and g[1] == b) or (g[0] == b and g[1] == a):
			g[2] = INF
			return
	_ghosts.append([a, b, INF])
	_ghost_set(a, b, true)


func _unghost(a: Node3D, b: Node3D) -> void :
	for g in _ghosts:
		if (g[0] == a and g[1] == b) or (g[0] == b and g[1] == a):
			g[2] = _clock + GHOST_MAX


func _tick_ghosts() -> void :
	for g in _ghosts.duplicate():
		var a =  g[0] as Node3D
		var b =  g[1] as Node3D
		if not is_instance_valid(a) or not is_instance_valid(b):
			_ghosts.erase(g)
			continue
		var until: float = g[2]
		if until == INF:
			continue
		var gap =  Bodies.feet(a).distance_to(Bodies.feet(b))
		var rd =  Bodies.ragdoll_of(b)
		if rd != null and rd.is_any_dynamic() and rd.bodies.has("pelvis"):
			gap = minf(gap, Bodies.feet(a).distance_to(rd.part_position("pelvis")))
		if gap > GHOST_CLEAR or _clock >= until:
			_ghost_set(a, b, false)
			_ghosts.erase(g)


static func _ghost_set(a: Node3D, b: Node3D, on: bool) -> void :
	for pair in [[a, b], [b, a]]:
		var body =  pair[0] as PhysicsBody3D
		var other =  pair[1] as Node3D
		var rd_self =  Bodies.ragdoll_of(pair[0] as Node)
		var rd =  Bodies.ragdoll_of(other)
		var targets: Array = []
		if rd != null:
			targets.append_array(rd.bodies.values())
		if other is PhysicsBody3D:
			targets.append(other)
		if body != null:
			for t in targets:
				if t is PhysicsBody3D and is_instance_valid(t):
					if on:
						body.add_collision_exception_with(t)
					else:
						body.remove_collision_exception_with(t)
		if rd_self != null and rd != null and pair[0] == a:
			for pa in rd_self.bodies.values():
				for pb in rd.bodies.values():
					if pa is PhysicsBody3D and pb is PhysicsBody3D and is_instance_valid(pa) and is_instance_valid(pb):
						if on:
							(pa as PhysicsBody3D).add_collision_exception_with(pb)
						else:
							(pa as PhysicsBody3D).remove_collision_exception_with(pb)


func _remove(p: Pair) -> void :
	for n in [p.choker, p.victim]:
		if is_instance_valid(n):
			var av =  _avatar(n)
			if av != null and av.grapple_pose != null and not (n == p.victim and p.victim_off):
				av.grapple_pose.clear()
	for rd in p.follow:
		if is_instance_valid(rd):
			(rd as Ragdoll).follow_modifiers = bool(p.follow[rd])
			(rd as Ragdoll).pause_stance(p, false)
	p.follow.clear()
	_set_choke(p, 0.0)
	if is_instance_valid(p.anchor):
		p.anchor.queue_free()
	if is_instance_valid(p.choker) and is_instance_valid(p.victim):
		_unghost(p.choker, p.victim)
		_cool[p.choker.get_instance_id()] = _clock + COOLDOWN
	_pairs.erase(p)


func _victim_off(p: Pair) -> void :
	if p.victim_off:
		return
	p.victim_off = true
	_set_choke(p, 0.0)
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


func _set_choke(p: Pair, rate: float) -> void :
	var pl =  p.victim as Player
	if pl != null and is_instance_valid(pl) and pl.vitals != null:
		pl.vitals.choke = rate


func _snap(p: Pair) -> void :
	p.prev_a = _layers(p, "_a")
	p.prev_v = _layers(p, "_v")
	p.x = 0.0


func _go(p: Pair, ph: int) -> void :
	_snap(p)
	p.phase = ph
	p.t = 0.0


func _let_go(p: Pair) -> bool:
	if p.phase != Phase.HOLD:
		return false
	if p.out or p.dead:
		_drop(p)
	else:
		_release(p)
	return true


func _release(p: Pair) -> void :
	if p.phase != Phase.HOLD:
		return
	_go(p, Phase.RELEASE)
	p.squeeze = false
	_set_choke(p, 0.0)
	releases += 1
	last_end = "release"
	_send(Ev.RELEASE, p)


func _escape(p: Pair) -> void :
	if p.phase != Phase.HOLD:
		return
	_go(p, Phase.ESCAPE)
	p.squeeze = false
	_set_choke(p, 0.0)
	escapes += 1
	last_end = "escape"
	if is_instance_valid(p.choker) and is_instance_valid(p.victim):
		_regrab["%d:%d" % [p.choker.get_instance_id(), p.victim.get_instance_id()]] = _clock + REGRAB
	_send(Ev.ESCAPE, p)


func _drop(p: Pair) -> void :
	if p.phase != Phase.HOLD:
		return
	_go(p, Phase.DROP)
	p.squeeze = false
	drops += 1
	last_end = "drop dead" if p.dead else "drop out"
	_send(Ev.DROP, p)


func _push(p: Pair) -> bool:
	if p.phase != Phase.HOLD:
		return false
	_go(p, Phase.PUSH)
	p.squeeze = false
	_set_choke(p, 0.0)
	pushes += 1
	last_end = "push"
	_send(Ev.PUSH, p)
	return true


func _go_limp(p: Pair) -> void :
	if p.out:
		return
	p.out = true
	p.progress = 0.0
	kos += 1
	var av =  _avatar(p.victim)
	if av != null and av.face != null:
		av.face.eyes_closed = true
	_send(Ev.LIMP, p)


func _stop(p: Pair, why: String) -> void :
	if p.phase == Phase.STOP:
		return
	last_end = why
	breaks += 1
	if Net.authority() and is_instance_valid(p.victim) and not p.handed and not p.freed:
		_hand_off(p)
	_snap(p)
	p.phase = Phase.STOP
	p.t = 0.0
	p.x = 1.0
	p.w_stop = 1.0
	_set_choke(p, 0.0)
	_send(Ev.STOP, p)


func _hand_off(p: Pair) -> void :
	if p.handed:
		return
	p.handed = true
	_set_choke(p, 0.0)
	if not Net.authority() or not is_instance_valid(p.victim):
		return
	var rd =  Bodies.ragdoll_of(p.victim)
	if rd == null:
		return
	var ctrl =  _ctrl_of(p.victim)
	if p.dead:
		if rd.bleeding != null and not rd.bleeding.dead:
			_blame(p)
			rd.bleeding.die(DollBleeding.Death.STRANGLE)
			kills += 1
	elif p.out and ctrl != null and not ctrl.dead:
		ctrl.knock_out(KO_TIME, DollCollapse.Cause.FAINT, 0.5, false)


func _blame(p: Pair) -> void :
	if not is_instance_valid(p.choker) or not is_instance_valid(p.victim):
		return
	var rd =  Bodies.ragdoll_of(p.victim)
	if rd != null:
		ModScripts.blame(rd, p.choker)
	Match.hurt(Match.side(p.victim), Match.side(p.choker), "choke", true)


static func _ctrl_of(n: Node3D) -> RagdollController:
	if n is Player:
		return (n as Player).ragdoll_ctrl
	if n is TrainingDummy:
		return (n as TrainingDummy).controller
	return null


func _why(p: Pair) -> String:
	if not is_instance_valid(p.choker):
		return "choker gone"
	if not is_instance_valid(p.victim):
		return "victim gone"
	if Bodies.dead(p.choker) or Bodies.down(p.choker) or not _upright(p.choker):
		return "choker down"
	if Bodies.car_of(p.choker) != null:
		return "choker car"
	if p.phase != Phase.IN and p.phase != Phase.HOLD:
		return ""
	if not _two_arms(p.choker):
		return "choker arm"
	if not _neck_ok(p.victim):
		return "victim neck"
	var rd =  Bodies.ragdoll_of(p.victim)
	if rd != null and rd.bleeding != null and rd.bleeding.dead:
		return "victim died"
	if not _upright(p.victim):
		return "victim down"
	var to =  Bodies.feet(p.victim) - Bodies.feet(p.choker)
	to.y = 0.0
	var far =  (_gap(p, "loop") if p.phase == Phase.HOLD else REACH + HOST_SLACK) + BREAK
	if to.length() > far or absf(Bodies.feet(p.victim).y - Bodies.feet(p.choker).y) > HEIGHT + BREAK:
		return "far %.2f" % to.length()
	return ""


func _tick(p: Pair, dt: float) -> void :
	if not is_instance_valid(p.choker) or not is_instance_valid(p.victim):
		if is_instance_valid(p.victim) and not p.victim_off:
			if Net.authority() and not p.handed and not p.freed:
				_hand_off(p)
			_victim_off(p)
		_remove(p)
		return
	if Net.authority() and p.phase != Phase.STOP:
		var why =  _why(p)
		if why != "":
			_stop(p, why)
	p.t += dt
	p.x = minf(1.0, p.x + dt / BLEND)
	p.pulse *= exp( - dt / PULSE_TAU)
	match p.phase:
		Phase.IN:
			_tick_in(p, dt)
		Phase.HOLD:
			_tick_hold(p, dt)
		Phase.ESCAPE:
			_tick_escape(p)
		Phase.RELEASE:
			_tick_release(p)
		Phase.DROP:
			_tick_drop(p)
		Phase.PUSH:
			_tick_push(p)
		Phase.STOP:
			p.w_stop = maxf(0.0, 1.0 - p.t / FADE_OUT)
			if not p.victim_off and ( not _upright(p.victim) or p.t >= FADE_OUT):
				_victim_off(p)
			if p.t >= FADE_OUT:
				_remove(p)
				return
	if not _pairs.has(p):
		return
	if Net.authority() and p.phase != Phase.STOP:
		_turn_dummy(p, dt)
	_drive_all(p)


func _tick_in(p: Pair, dt: float) -> void :
	var c =  p.clips["in_a"] as Animation
	if not p.grabbed and p.t >= float(c.get_meta("grab", 0.42)):
		p.grabbed = true
		_on_grab(p)
	if p.t >= c.length:
		_snap(p)
		p.phase = Phase.HOLD
		p.t = 0.0
		p.loop_t = 0.0
		if Net.authority():
			_send(Ev.HOLD, p)
			if p.let_req:
				_let_go(p)
				return
	_tick_vitals(p, dt, 0.5 if p.grabbed else 0.0)


func _tick_burst(p: Pair, dt: float) -> void :
	if p.burst < 0:
		return
	var c =  p.clips[bursts_of(p)[p.burst] + "_a"] as Animation
	if p.burst_cut >= 0.0:
		p.burst_w *= exp( - dt / CUT_TAU)
		if p.burst_w < 0.002:
			p.burst_w = 0.0
			p.burst_cut = -1.0
			p.burst_t = c.length
		return
	var t0 =  p.burst_t
	p.burst_t += dt
	var hits: PackedFloat32Array = c.get_meta("hits", PackedFloat32Array())
	for h in hits:
		if t0 < h and p.burst_t >= h:
			_on_burst_hit(p)
	if p.burst_t >= c.length and p.pulse > CHAIN and (Net.authority() or _predicts(p)):
		_start_burst(p, -1)
	var want =  1.0 if _burst_on(p) and not p.out else 0.0
	p.burst_w += (want - p.burst_w) * (1.0 - exp( - dt / BURST_TAU))


func _on_burst_hit(p: Pair) -> void :
	Sfx.play_at(p.choker, BURST_SFX_SETS[p.kind][p.burst], BURST_DB, "impact")
	var pl =  p.choker as Player
	if pl != null and pl.role == Player.Role.LOCAL:
		pl.shake.add(SHAKE_BURST)


func _tick_hold(p: Pair, dt: float) -> void :
	if p.walk_w > WALK_BURST:
		_cut_burst(p)
	_tick_burst(p, dt)
	if _burst_on(p):
		p.loop_t = lerpf(p.loop_from, p.loop_to, clampf(p.burst_t / _burst_len(p), 0.0, 1.0))
	elif p.burst >= 0 and p.loop_t < p.loop_to:
		p.loop_t = p.loop_to
	else:
		p.loop_t += dt * _walk_rate(p)
	_tick_walk(p, dt)
	p.edge = _edge_of(p)
	var sq_want =  1.0 if p.squeeze and not p.out else 0.0
	p.sq_w += (sq_want - p.sq_w) * (1.0 - exp( - dt / (SQ_IN if sq_want > p.sq_w else SQ_OUT)))
	if p.out:
		p.limp = minf(1.0, p.limp + dt / LIMP_FADE)
	_tick_vitals(p, dt)
	if not Net.authority():
		return
	if p.edge <= EDGE_AUTO and p.wish_f >= AUTO_WISH:
		p.auto_t += dt
		if p.auto_t >= AUTO_T:
			_push(p)
			return
	else:
		p.auto_t = 0.0
	p.state_t -= dt
	if p.state_t <= 0.0:
		p.state_t = STATE_EVERY
		_send(Ev.STATE, p)
	p.progress = maxf(0.0, p.progress - DECAY * dt)
	if p.dead:
		p.dead_t += dt
		if p.dead_t >= DEAD_HOLD:
			_drop(p)
		return
	if p.out:
		return
	var pilot_v: NpcPilot = (p.victim as Npc).pilot if p.victim is Npc else null
	if pilot_v != null:
		if pilot_v.jump_t > 0.0:
			pilot_v.jump_t = 0.0
			press(p.victim)
	elif not (p.victim is Player):
		p.npc_t -= dt
		if p.npc_t <= 0.0:
			var brave =  0.5
			var prof =  Bodies.profile_of(p.victim)
			if prof != null:
				brave = prof.bravery
			p.npc_t = 1.0 / randf_range(NPC_RATE.x, NPC_RATE.y) / lerpf(0.8, 1.2, brave) / lerpf(1.0, 0.45, p.weak)
			press(p.victim)
	var pc =  p.choker as Player
	if pc == null and p.choker is Npc:
		pc = (p.choker as Npc).hands
	if p.squeeze and pc != null and pc.stamina != null:
		if pc.stamina.locked:
			p.squeeze = false
		else:
			pc.stamina.spend(SQUEEZE_DRAIN * dt)


func _tick_walk(p: Pair, dt: float) -> void :
	var y =  _choker_yaw(p)
	p.turn_rate = 0.0
	if y != INF and dt > 0.0:
		var ang =  p.dir.signed_angle_to(Vector3( - sin(y), 0.0, - cos(y)), Vector3.UP)
		if absf(ang) > DIR_DEAD:
			var turn =  signf(ang) * minf(absf(ang) - DIR_DEAD, DIR_RATE * dt)
			p.dir = p.dir.rotated(Vector3.UP, turn).normalized()
			p.turn_rate = turn / dt
	var fa =  Bodies.feet(p.choker)
	var fv =  Bodies.feet(p.victim)
	if p.last_fa != Vector3.INF and dt > 0.0:
		var k =  1.0 - exp( - dt / WALK_VEL_TAU)
		var ra =  ((fa - p.last_fa) / dt).limit_length(FOLLOW_TOP)
		var rv =  ((fv - p.last_fv) / dt).limit_length(FOLLOW_TOP)
		ra.y = 0.0
		rv.y = 0.0
		p.va += (ra - p.va) * k
		p.vv += (rv - p.vv) * k
	p.last_fa = fa
	p.last_fv = fv
	var left =  Vector3.UP.cross(p.dir)
	var la =  Vector2(p.va.dot(left), p.va.dot(p.dir))
	var lv =  Vector2(p.vv.dot(left), p.vv.dot(p.dir))
	if absf(p.turn_rate) > 0.2:
		la.x += lv.x * TURN_SHUFFLE
	var want =  smoothstep(WALK_FROM, WALK_FULL, maxf(la.length(), lv.length()))
	p.walk_w += (want - p.walk_w) * (1.0 - exp( - dt / WALK_TAU))
	p.walk_ta = _walk_phase(p, p.dw_a, la, p.walk_ta, dt)
	p.walk_tv = _walk_phase(p, p.dw_v, lv, p.walk_tv, dt)


static func _walk_rate(p: Pair) -> float:
	if p.walk_w <= 0.001:
		return 1.0
	var v0 =  0.0
	for d: String in p.dw_a:
		var c =  p.clips.get("walk_" + d + "_a") as Animation
		if c != null:
			v0 += float(p.dw_a[d]) * float(c.get_meta("speed", 1.0))
	if v0 <= 0.05:
		return 1.0
	var sp =  Vector2(p.va.dot(Vector3.UP.cross(p.dir)), p.va.dot(p.dir)).length()
	return lerpf(1.0, clampf(sp / v0, WALK_RATE.x, WALK_RATE.y), p.walk_w)


static func _walk_phase(p: Pair, dw: Dictionary, l: Vector2, t: float, dt: float) -> float:
	var sp =  l.length()
	if sp > 0.05:
		var w =  {"f": maxf(0.0, l.y), "b": maxf(0.0, - l.y), "l": maxf(0.0, l.x), "r": maxf(0.0, - l.x)}
		var sum =  0.0
		for d: String in w:
			sum += float(w[d])
		var k =  1.0 - exp( - dt / WALK_DIR_TAU)
		var tot =  0.0
		for d: String in w:
			var v =  float(dw.get(d, 0.0))
			v += (float(w[d]) / sum - v) * k
			if v > 0.002:
				dw[d] = v
				tot += v
			else:
				dw.erase(d)
		for d: String in dw.keys():
			dw[d] = float(dw[d]) / tot
	var v0 =  0.0
	var len =  0.0
	for d: String in dw:
		var c =  p.clips.get("walk_" + d + "_a") as Animation
		if c == null:
			continue
		v0 += float(dw[d]) * float(c.get_meta("speed", 1.0))
		len = c.length
	if len <= 0.0:
		return t
	return fposmod(t + dt * sp / maxf(v0, 0.1), len)


func _walk_layers(p: Pair, side: String, ls: Array) -> void :
	var dw: Dictionary = p.dw_a if side == "_a" else p.dw_v
	var t =  p.loop_t
	var acc =  0.0
	for d: String in WALK_DIRS:
		var s =  float(dw.get(d, 0.0))
		if s <= 0.001:
			continue
		acc += s
		var w =  p.walk_w * s / acc
		ls.append([p.clips["walk_" + d + side], t, w])
		if p.weak > 0.001:
			ls.append([p.clips["walk_" + d + "_w" + side], t, w * p.weak])
		if p.limp > 0.001:
			ls.append([p.clips["walk_" + d + "_l" + side], t, w * p.limp])


static func _wall_clip(p: Pair, n: Node3D, mv: Vector3) -> Vector3:
	var len =  mv.length()
	if len < 1e-05 or not n.is_inside_tree():
		return mv
	var ex =  _pair_rids(p)
	var from =  Bodies.feet(n) + Vector3.UP * 0.9
	var q =  PhysicsRayQueryParameters3D.create(from, from + mv / len * (len + WALL_PAD), 1, ex)
	var hit =  n.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return mv
	var nrm: Vector3 = hit.normal
	nrm.y = 0.0
	if nrm.length_squared() < 1e-06:
		return mv
	nrm = nrm.normalized()
	var into =  mv.dot(nrm)
	return mv - nrm * into if into < 0.0 else mv


func _tick_vitals(p: Pair, dt: float, k =  1.0) -> void :
	var asph =  asphyxia(p)
	p.weak = smoothstep(PlayerVitals.ASPHYXIA_KO * WEAK_FROM, PlayerVitals.ASPHYXIA_KO, asph)
	p.fight += (clampf(p.pulse, 0.0, 1.0) * (1.0 - p.weak) - p.fight) * (1.0 - exp( - dt / FIGHT_TAU))
	var rate =  RATE * (SQUEEZE_RATE if p.squeeze else 1.0) * (1.0 - FIGHT_LOOSEN * p.fight) * k
	if p.out:
		rate *= OUT_RATE
	_set_choke(p, rate)
	if not (p.victim is Player):
		p.ox = minf(1.0, p.ox + dt * rate / PlayerVitals.ASPHYXIA_DEATH)
	if not Net.authority() or p.phase != Phase.HOLD:
		return
	asph = asphyxia(p)
	if not p.out and asph >= PlayerVitals.ASPHYXIA_KO:
		_go_limp(p)
	if not p.dead and asph >= 0.999:
		p.dead = true
		p.dead_t = 0.0
		var av =  _avatar(p.victim)
		if av != null and av.face != null:
			av.face.dead = true
		_send(Ev.DEAD, p)


func _tick_escape(p: Pair) -> void :
	var c =  p.clips["escape_a"] as Animation
	if not p.elbowed and p.t >= float(c.get_meta("elbow", 0.3)):
		p.elbowed = true
		_on_elbow(p)
	if not p.freed and p.t >= float(c.get_meta("free", 0.5)):
		p.freed = true
		_on_freed(p)
	if p.t >= c.length:
		if not p.victim_off:
			_victim_off(p)
		_remove(p)


func _tick_release(p: Pair) -> void :
	var c =  p.clips["release_a"] as Animation
	if not p.freed and p.t >= float(c.get_meta("free", 0.42)):
		p.freed = true
		_on_freed(p)
	if p.t >= c.length:
		if not p.victim_off:
			_victim_off(p)
		_remove(p)


func _tick_drop(p: Pair) -> void :
	var c =  p.clips["drop_a"] as Animation
	var at =  float(c.get_meta("handoff", 1.25))
	if p.t >= at and not p.handed:
		_hand_off(p)
	if p.handed and not p.victim_off:
		if Net.authority() or Bodies.down(p.victim) or p.t >= at + 0.5:
			_victim_off(p)
	if p.t >= c.length:
		if not p.victim_off:
			_victim_off(p)
		_remove(p)


func _tick_push(p: Pair) -> void :
	var c =  p.clips["push_a"] as Animation
	var at =  float(c.get_meta("contact" if p.out or p.dead else "handoff", 0.4))
	if p.t >= at and not p.handed:
		_push_off(p)
	if p.handed and not p.victim_off:
		if Net.authority() or Bodies.down(p.victim) or p.t >= at + 0.5:
			_victim_off(p)
	if p.t >= c.length:
		if not p.victim_off:
			_victim_off(p)
		_remove(p)


func _push_off(p: Pair) -> void :
	if p.handed:
		return
	_hand_off(p)
	Sfx.play_at(p.victim, GRAB_SFX, BURST_DB, "impact")
	if not Net.authority() or not is_instance_valid(p.victim):
		return
	var rd =  Bodies.ragdoll_of(p.victim)
	var ctrl =  _ctrl_of(p.victim)
	if rd == null or ctrl == null:
		return
	if not p.dead and not p.out:
		ctrl.knock_down()
	ModScripts.blame(rd, p.choker)
	var k =  Bodies.strength(p.choker) * PUSH_SPEED
	for part in rd.attached_parts():
		var b =  rd.bodies[part] as DollPart
		if b == null:
			continue
		var sp =  float(Shove.SPEED.get(DollBleeding._base(str(part)), 2.0)) * k
		b.linear_velocity += p.dir * sp + Vector3.UP * PUSH_LIFT
	if rd.bodies.has("chestU"):
		NpcEvents.struck(p.choker, rd.bodies["chestU"], rd.part_position("chestU"))


func _on_grab(p: Pair) -> void :
	Sfx.play_at(p.victim, GRAB_SFX, GRAB_DB, "impact")
	for n in [p.choker, p.victim]:
		var pl =  n as Player
		if pl != null and pl.role == Player.Role.LOCAL:
			pl.shake.add(SHAKE_GRAB)


func _on_elbow(p: Pair) -> void :
	Sfx.play_at(p.choker, ELBOW_SFX, ELBOW_DB, "impact")
	var pl =  p.choker as Player
	if pl != null and pl.role == Player.Role.LOCAL:
		pl.shake.add(SHAKE_ELBOW)
	if not Net.authority():
		return
	var rd =  Bodies.ragdoll_of(p.choker)
	if rd != null and rd.bodies.has("chestL"):
		NpcEvents.struck(p.victim, rd.bodies["chestL"], rd.part_position("chestL"))


func _on_freed(p: Pair) -> void :
	_set_choke(p, 0.0)
	if not Net.authority() or not is_instance_valid(p.victim):
		return
	var rd =  Bodies.ragdoll_of(p.victim)
	var voice =  DollVoice.of(rd) if rd != null else null
	if voice != null:
		voice.say(DollVoice.COUGH, 0.0)
	var npc =  p.victim as Npc
	if npc != null and npc.brain != null:
		npc.brain.grabbed_by(p.choker)


func _turn_dummy(p: Pair, dt: float) -> void :
	for n in [p.choker, p.victim]:
		var td =  n as TrainingDummy
		if td == null or td is Npc or (n == p.victim and (p.victim_off or p.freed)):
			continue
		var want =  atan2( - p.dir.x, - p.dir.z)
		if n == p.victim and p.kind == Kind.FRONT:
			want = atan2(p.dir.x, p.dir.z)
		var y =  td.global_rotation.y
		var step =  clampf(angle_difference(y, want), - TURN_RATE * dt, TURN_RATE * dt)
		if absf(step) > 1e-05:
			td.global_rotation.y = y + step
		if n == p.victim and locks(n):
			var v =  move_for(n, dt)
			if v.length_squared() > 1e-08:
				td.global_position += _wall_clip(p, td, v * dt)


func _layers(p: Pair, side: String) -> Array:
	match p.phase:
		Phase.IN:
			return [[p.clips["in" + side], p.t, 1.0]]
		Phase.HOLD:
			var ls: Array = [[p.clips["loop" + side], p.loop_t, 1.0]]
			ls.append([p.clips["squeeze" + side], p.loop_t, p.sq_w])
			ls.append([p.clips["weak" + side], p.loop_t, p.weak])
			if p.burst >= 0 and p.burst_w > 0.001:
				var bc =  p.clips[bursts_of(p)[p.burst] + side] as Animation
				ls.append([bc, p.burst_cut if p.burst_cut >= 0.0 else minf(p.burst_t, bc.length), p.burst_w])
			ls.append([p.clips["limp" + side], p.loop_t, p.limp])
			if p.walk_w > 0.001:
				_walk_layers(p, side, ls)
			return ls
		Phase.STOP:
			return p.prev_a if side == "_a" else p.prev_v
	var c =  p.clips[_phase_name(p.phase) + side] as Animation
	return [[c, minf(p.t, c.length), 1.0]]


func _mix(prev: Array, now: Array, x: float) -> Array:
	if x >= 1.0 or prev.is_empty():
		return now
	var out =  prev.duplicate()
	var first =  true
	for l in now:
		var w: float = l[2]
		out.append([l[0], l[1], x if first else w * x])
		first = false
	return out


static func _in_back(p: Pair, t: float) -> float:
	return _travel(p.clips["in_a"] as Animation, t) - p.err0 * (1.0 - smoothstep(0.0, APPROACH, t))


func _back(p: Pair) -> float:
	match p.phase:
		Phase.IN:
			return _in_back(p, p.t)
		Phase.HOLD, Phase.STOP:
			return 0.0
	var nm =  _phase_name(p.phase)
	var ca =  p.clips[nm + "_a"] as Animation
	var cv =  p.clips[nm + "_v"] as Animation
	var tv =  _travel(cv, minf(p.t, cv.length))
	return _travel(ca, p.t) - tv


func _drive_all(p: Pair) -> void :
	var av_a =  _avatar(p.choker)
	var av_v =  _avatar(p.victim) if not p.victim_off else null
	var fp_a =  _fp(p.choker)
	var fp_v =  _fp(p.victim)
	var gap =  p.last_gap
	var back =  p.last_back
	if p.phase != Phase.STOP:
		gap = p.gap_in if p.phase == Phase.IN else _gap(p, "loop")
		back = _back(p)
		p.last_gap = gap
		p.last_back = back
	var wa =  1.0
	var wv =  1.0
	match p.phase:
		Phase.IN:
			wa = smoothstep(0.0, FADE_IN, p.t)
			wv = smoothstep(0.0, V_FADE_IN, p.t)
		Phase.ESCAPE, Phase.RELEASE, Phase.DROP, Phase.PUSH:
			var nm =  _phase_name(p.phase)
			var la =  (p.clips[nm + "_a"] as Animation).length
			var lv =  (p.clips[nm + "_v"] as Animation).length
			wa = 1.0 - smoothstep(la - FADE_OUT, la, p.t)
			wv = 1.0 - smoothstep(lv - FADE_OUT, lv, p.t) if p.phase != Phase.DROP and p.phase != Phase.PUSH else 1.0
		Phase.STOP:
			wa = p.w_stop
			wv = p.w_stop
	var share_a =  0.0 if fp_a else (1.0 if fp_v else 0.5)
	var share_v =  1.0 - share_a if (fp_a or fp_v) else 0.5
	if av_a != null and av_a.grapple_pose != null:
		var partner: Node3D = av_v.skeleton if av_v != null else p.anchor
		_drive(av_a.grapple_pose, partner, _mix(p.prev_a, _layers(p, "_a"), p.x), wa, gap, back, share_a, 1.0, false)
	if av_v != null and av_v.grapple_pose != null:
		var partner_v: Node3D = av_a.skeleton if av_a != null else null
		_drive(av_v.grapple_pose, partner_v, _mix(p.prev_v, _layers(p, "_v"), p.x), wv, gap, back, share_v, -1.0 if p.kind == Kind.REAR else 1.0, fp_v)


static func _fp(n: Node3D) -> bool:
	var pl =  n as Player
	return pl != null and pl.role == Player.Role.LOCAL and pl.real_fp


func _drive(gp: GrapplePose, partner: Node3D, layers: Array, w: float, gap: float, back: float, 
		share: float, face: float, keep_head: bool) -> void :
	gp.weight = w
	gp.partner = partner
	gp.gap = gap
	gp.back = back
	gp.align = 1.0 if partner != null else 0.0
	gp.share = share
	gp.face = face
	gp.keep_head = keep_head
	gp.layers = layers
	gp.use_ground()


func _send(ev: int, p: Pair) -> void :
	if not Net.is_host():
		return
	var a =  Net.entity_of(p.choker)
	var v =  Net.entity_of(p.victim)
	if a == 0 or v == 0:
		return
	var w =  NetWriter.new(Net.Msg.CHOKE)
	w.u16(a)
	w.u16(v)
	w.u8(ev)
	w.u8(clampi(roundi(p.progress * 255.0), 0, 255))
	w.u8(clampi(roundi(p.weak * 127.0), 0, 127) | (128 if p.squeeze else 0))
	w.u8(p.kind)
	if ev == Ev.BURST:
		w.u8(p.burst)
	Net.send_all(w.bytes(), ev != Ev.STATE and ev != Ev.BURST)


static func on_op(from: int, r: NetReader) -> void :
	var op =  r.u8()
	var vid =  r.u16()
	if not r.ok or not Net.is_host():
		return
	var np =  NetPlayers.current
	var p: Player = np.player_of(from) if is_instance_valid(np) else null
	if p == null:
		return
	match op:
		Op.START:
			var e: NetEntity = Net.entities.get(vid)
			var victim =  e.node as Node3D if e != null and is_instance_valid(e.node) else null
			if victim == null or not _allowed(p, victim):
				return
			if not _choker_ok(p) or not valid(p, victim, HOST_SLACK):
				return
			if start(body_of(p), victim, kind_for(body_of(p), victim)) and p.stamina != null:
				p.stamina.spend(STAMINA)
		Op.LET_GO:
			var pr =  of(p)
			if pr != null and pr.choker == body_of(p):
				if pr.phase == Phase.IN:
					pr.let_req = true
				else:
					current._let_go(pr)
		Op.PUSH:
			var pr3 =  of(p)
			if pr3 != null and pr3.choker == body_of(p) and pr3.phase == Phase.HOLD and pr3.edge <= EDGE_PUSH + HOST_SLACK:
				current._push(pr3)
		Op.SQUEEZE, Op.EASE:
			var pr2 =  of(p)
			if pr2 != null and pr2.choker == body_of(p):
				pr2.squeeze = op == Op.SQUEEZE


static func on_event(_from: int, r: NetReader) -> void :
	var aid =  r.u16()
	var vid =  r.u16()
	var ev =  r.u8()
	var prog =  float(r.u8()) / 255.0
	var bits =  r.u8()
	var ck =  r.u8()
	var kind =  r.u8() if ev == Ev.BURST else 0
	if not r.ok or Net.authority():
		return
	var ae: NetEntity = Net.entities.get(aid)
	var ve: NetEntity = Net.entities.get(vid)
	var a =  ae.node as Node3D if ae != null and is_instance_valid(ae.node) else null
	var v =  ve.node as Node3D if ve != null and is_instance_valid(ve.node) else null
	if a == null or v == null:
		return
	var p =  of(v)
	if p != null and p.choker != a:
		return
	if p == null:
		if ev == Ev.START or ev == Ev.HOLD or ev == Ev.STATE or ev == Ev.LIMP or ev == Ev.DEAD:
			if ck > Kind.FRONT or not start(a, v, ck):
				return
			p = of(v)
			if p == null:
				return
			if ev != Ev.START:
				p.phase = Phase.HOLD
				p.grabbed = true
				p.t = 0.0
				p.x = 1.0
		else:
			return
	p.progress = prog
	p.weak = float(bits & 127) / 127.0
	p.squeeze = bits & 128 != 0
	var me =  current
	match ev:
		Ev.HOLD:
			if p.phase == Phase.IN:
				me._snap(p)
				p.phase = Phase.HOLD
				p.t = 0.0
				p.loop_t = 0.0
		Ev.LIMP:
			me._go_limp(p)
		Ev.DEAD:
			me._go_limp(p)
			p.dead = true
			var av =  _avatar(p.victim)
			if av != null and av.face != null:
				av.face.dead = true
		Ev.ESCAPE:
			if p.phase != Phase.ESCAPE:
				p.phase = Phase.HOLD
				me._escape(p)
		Ev.RELEASE:
			if p.phase != Phase.RELEASE:
				p.phase = Phase.HOLD
				me._release(p)
		Ev.DROP:
			if p.phase != Phase.DROP:
				p.phase = Phase.HOLD
				me._drop(p)
		Ev.PUSH:
			if p.phase != Phase.PUSH:
				p.phase = Phase.HOLD
				me._push(p)
		Ev.STOP:
			me._stop(p, "host")
		Ev.BURST:
			if p.phase == Phase.HOLD and not _predicts(p) and kind < bursts_of(p).size():
				_start_burst(p, kind)
