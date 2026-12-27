class_name ZombieMaul
extends Node

enum Kind{KNEEL, PRONE, STAND, STOMP}
enum Ev{START, STOP}

const NODE_NAME =  "ZombieMaul"
const CLIPS =  ["zbite_kneel", "zbite_prone", "zbite_stand", "stomp"]
const FADE_IN =  0.14
const FADE_OUT =  0.3
const STOP_FADE =  0.18
const SPEED =  Vector2(0.92, 1.1)
const SURFACE =  0.03
const SURFACE_OWN_EYE =  0.1
const GROUND_CLEAR =  0.14
const TEAR_PULL =  16.0
const TEAR_LIFT =  0.3
const STAND_PARTS =  ["neck", "uarmL", "uarmR", "chestU", "head"]
const MOVE_STOP =  0.6
const STOMP_SPEED =  Vector2(1.05, 1.2)
const STOMP_SOLE =  0.08
const STOMP_REACH =  0.12
const STOMP_IMPULSE =  35.0
const STOMP_DAMAGE =  1.8
const STOMP_TAIL =  0.45
const PRE_IK =  "StompPose"


class Run:
	var npc: Node3D
	var target: Node3D
	var aimed =  false
	var part =  ""
	var kind =  0
	var anim: Animation
	var t =  0.0
	var w =  0.0
	var speed =  1.0
	var stop =  false
	var fired =  0
	var foot =  Vector3.INF
	var hook =  Callable()
	var pose: GrapplePose


static var current: ZombieMaul
static var started =  0
static var bites =  0
static var tears =  0
static var misses =  0
static var gap_sum =  0.0
static var gap_max =  0.0
static var stomps =  0
static var stomp_misses =  0

var _runs: Array = []


static func ensure(from: Node) -> ZombieMaul:
	if is_instance_valid(current):
		return current
	if from == null or not from.is_inside_tree():
		return null
	var scene =  from.get_tree().current_scene
	if scene == null:
		scene = from.get_tree().root
	var n =  ZombieMaul.new()
	n.name = NODE_NAME
	scene.add_child(n)
	current = n
	return n


static func of(n: Node) -> Run:
	if not is_instance_valid(current) or n == null:
		return null
	for r in current._runs:
		if (r as Run).npc == n:
			return r
	return null


static func active(n: Node) -> bool:
	var r =  of(n)
	return r != null and not r.stop


static func busy(n: Node) -> bool:
	return of(n) != null


static func length_of(n: Node) -> float:
	var r =  of(n)
	return r.anim.length / r.speed if r != null else 0.0


static func clip_of(n: Node3D, kind: int) -> Animation:
	var av =  ZombieGrapple.avatar_of(n)
	if av == null or av.anim == null:
		return null
	var nm: String = CLIPS[kind]
	return av.anim.get_animation(nm) if av.anim.has_animation(nm) else null


static func start(n: Node3D, kind: int, target: Node3D, part =  "", speed =  -1.0) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	var p =  n as Player
	if target == null or not is_instance_valid(target):
		if p == null:
			return false
		target = null
	var av =  ZombieGrapple.avatar_of(n)
	if av == null or av.grapple_pose == null or ZombieGrapple.busy(n)\
	or (target != null and Bodies.zombie(target) and kind != Kind.STOMP):
		return false
	if n is Npc and (n as Npc).pilot != null:
		return false
	if p != null and not p.zombie:
		return false
	var anim =  clip_of(n, kind)
	if anim == null:
		return false
	var me =  ensure(n)
	if me == null:
		return false
	var old =  of(n)
	if old != null:
		_unhook(old)
		me._runs.erase(old)
	var r =  Run.new()
	r.npc = n
	r.target = target
	r.aimed = target != null
	r.kind = kind
	r.anim = anim
	r.speed = speed if speed > 0.0 else (randf_range(STOMP_SPEED.x, STOMP_SPEED.y) if kind == Kind.STOMP
		else randf_range(SPEED.x, SPEED.y))
	r.part = part if part != "" or target == null else _pick_part(n, target, kind)
	me._runs.append(r)
	if kind == Kind.STOMP:
		_hook(r)
	started += 1
	me._send(Ev.START, r)
	return true


static func stop(n: Node) -> void :
	var r =  of(n)
	if r == null or r.stop:
		return
	r.stop = true
	if is_instance_valid(current):
		current._send(Ev.STOP, r)


static func _pick_part(n: Node3D, target: Node3D, kind: int) -> String:
	var rd =  Bodies.ragdoll_of(target)
	if rd == null:
		return ""
	var eye =  Bodies.eye(n)
	var best =  ""
	var best_d =  INF
	for name in rd.bodies:
		if rd.gone_parts.has(name) or not rd.is_attached(name):
			continue
		if kind == Kind.STAND and not (name in STAND_PARTS):
			continue
		var d =  eye.distance_to(rd.part_position(name))
		if d < best_d:
			best_d = d
			best = name
	return best


func _exit_tree() -> void :
	for r in _runs:
		_unhook(r as Run)
		_release(r as Run)
	_runs.clear()
	if current == self:
		current = null


func _process(dt: float) -> void :
	for r in _runs.duplicate():
		_tick(r as Run, dt)


func _tick(r: Run, dt: float) -> void :
	var n =  r.npc
	var av =  ZombieGrapple.avatar_of(n) if is_instance_valid(n) else null
	if av == null:
		_unhook(r)
		_runs.erase(r)
		return
	if ZombieGrapple.busy(n):
		_unhook(r)
		_runs.erase(r)
		if av.face != null:
			av.face.bite = 0.0
		return
	if not r.stop and (Net.authority() or n is Player) and _should_stop(r):
		stop(n)
	if r.stop or (r.aimed and not is_instance_valid(r.target)):
		r.stop = true
		r.w = maxf(0.0, r.w - dt / STOP_FADE)
	else:
		r.w = minf(1.0, r.w + dt / FADE_IN)
	r.t += dt * r.speed
	var len =  r.anim.length
	var fade =  1.0 - smoothstep(len - FADE_OUT, len, r.t)
	var w =  r.w * fade
	if r.t >= len or (r.stop and r.w <= 0.0):
		_release(r)
		_unhook(r)
		_runs.erase(r)
		return
	var gp =  _pre_ik(av) if r.kind == Kind.STOMP and _armed(n) else av.grapple_pose
	if r.pose != null and r.pose != gp:
		r.pose.clear()
	r.pose = gp
	gp.weight = w
	gp.partner = null
	gp.align = 0.0
	gp.keep_head = false
	gp.layers = [[r.anim, r.t, 1.0]]
	var at =  _reach_point(r)
	gp.reach_at = at
	gp.reach_w = _sample(r.anim.get_meta("reach", PackedFloat32Array()), r.t) if at != Vector3.INF else 0.0
	if av.face != null:
		av.face.bite = _sample(r.anim.get_meta("gape", PackedFloat32Array()), r.t) * w
	if Net.authority() and n is Npc and not r.stop and r.w > 0.5:
		_events(r)


static func _should_stop(r: Run) -> bool:
	var p =  r.npc as Player
	if p != null:
		if not p.zombie or p.is_down() or p.is_dead() or (r.aimed and not is_instance_valid(r.target)):
			return true
		return r.kind == Kind.KNEEL and Vector2(p.velocity.x, p.velocity.z).length() > MOVE_STOP
	var n =  r.npc as Npc
	if r.kind == Kind.STOMP:
		if not is_instance_valid(r.target) or not n._upright() or n.bleeding.dead or n.pilot != null:
			return true
		var hits: PackedFloat32Array = r.anim.get_meta("hits", PackedFloat32Array())
		return (r.fired > 0 and not hits.is_empty() and r.t > hits[0] + STOMP_TAIL)\
		or (r.fired == 0 and not Bodies.down(r.target) and not Bodies.lying(r.target))
	if not is_instance_valid(r.target) or not n._upright() or n.bleeding.dead or n.pilot != null or Bodies.zombie(r.target):
		return true
	var rising =  r.target is Player and Bodies.getting_up(r.target)
	match r.kind:
		Kind.KNEEL:
			return rising or n.posture != Npc.Posture.SQUAT or n.planar_velocity().length() > MOVE_STOP
		Kind.PRONE:
			return rising or not n.is_prone() or n.planar_velocity().length() > MOVE_STOP
	return false


func _release(r: Run) -> void :
	var n =  r.npc
	var av =  ZombieGrapple.avatar_of(n) if is_instance_valid(n) else null
	if av == null:
		return
	if r.pose != null and r.pose != av.grapple_pose and is_instance_valid(r.pose):
		r.pose.clear()
	if not ZombieGrapple.busy(n) and av.grapple_pose != null:
		av.grapple_pose.clear()
	if av.face != null:
		av.face.bite = 0.0


static func _armed(n: Node3D) -> bool:
	var npc =  n as Npc
	if npc == null or npc.hands == null:
		return false
	var it =  npc.hands.weapon
	return it != null and not (it is FPFists) and not it.is_stowed()


static func _pre_ik(av: PlayerAvatar) -> GrapplePose:
	var sk =  av.skeleton
	var gp =  sk.get_node_or_null(PRE_IK) as GrapplePose
	if gp == null:
		gp = GrapplePose.new()
		gp.name = PRE_IK
		sk.add_child(gp)
	if av.arm_ik != null and av.arm_ik.get_parent() == sk and gp.get_index() > av.arm_ik.get_index():
		sk.move_child(gp, av.arm_ik.get_index())
	return gp


func _reach_point(r: Run) -> Vector3:
	if r.kind == Kind.STOMP or not is_instance_valid(r.target):
		return Vector3.INF
	var rd =  Bodies.ragdoll_of(r.target)
	if rd == null or r.part == "" or not rd.bodies.has(r.part) or rd.gone_parts.has(r.part):
		return Vector3.INF
	var body =  rd.body(r.part) as Node3D
	var c =  rd.part_position(r.part)
	var back =  Bodies.eye(r.npc) - c
	if back.length() < 0.05:
		return Vector3.INF
	var d =  back.normalized()
	var own =  r.npc is Player and (r.npc as Player).role == Player.Role.LOCAL
	var at =  c + d * (_extent(body, d) + (SURFACE_OWN_EYE if own else SURFACE))
	var ground =  _ground_y(r, c)
	if ground > - INF:
		at.y = maxf(at.y, ground + GROUND_CLEAR)
	return at


static func _extent(body: Node3D, d: Vector3) -> float:
	var out =  0.08
	if body == null:
		return out
	for c in body.get_children():
		var cs =  c as CollisionShape3D
		if cs == null:
			continue
		var b =  cs.global_basis
		var box =  cs.shape as BoxShape3D
		if box != null:
			var h =  box.size * 0.5
			out = maxf(out, absf(d.dot(b.x)) * h.x + absf(d.dot(b.y)) * h.y + absf(d.dot(b.z)) * h.z)
			continue
		var cap =  cs.shape as CapsuleShape3D
		if cap != null:
			out = maxf(out, cap.radius * b.get_scale().x + absf(d.dot(b.y.normalized())) * maxf(cap.height * 0.5 - cap.radius, 0.0))
			continue
		var sp =  cs.shape as SphereShape3D
		if sp != null:
			out = maxf(out, sp.radius * b.get_scale().x)
	return out


func _ground_y(r: Run, at: Vector3) -> float:
	var space =  r.npc.get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 1.5, 1)
	var skip: Array[RID] = Bodies.rids(r.npc).duplicate()
	skip.append_array(Bodies.rids(r.target))
	q.exclude = skip
	var hit =  space.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else - INF


func _events(r: Run) -> void :
	if r.kind == Kind.STOMP:
		_stomp(r)
		return
	var list: Array = []
	for at in r.anim.get_meta("bites", PackedFloat32Array()):
		list.append([float(at), false])
	for at in r.anim.get_meta("tears", PackedFloat32Array()):
		list.append([float(at), true])
	list.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	while r.fired < list.size() and r.t >= float(list[r.fired][0]):
		var tear: bool = list[r.fired][1]
		r.fired += 1
		if r.kind == Kind.STAND:
			continue
		_chomp(r, tear)


func _chomp(r: Run, tear: bool) -> void :
	var n =  r.npc as Npc
	var head =  n.avatar.eye_transform()
	var mouth =  head.origin + head.basis.orthonormalized() * GrapplePose.MOUTH
	var rd =  Bodies.ragdoll_of(r.target)
	if rd == null:
		return
	var part =  ZombieBite.nearest_part(rd, mouth)
	var gap =  mouth.distance_to(rd.part_position(part)) if part != "" else INF
	if gap > 0.45:
		misses += 1
		return
	gap_sum += gap
	gap_max = maxf(gap_max, gap)
	if not ZombieBite.bite(n, r.target, mouth):
		return
	bites += 1
	if n.brain is ZombieBrain:
		(n.brain as ZombieBrain).bites += 1
	if not tear:
		return
	tears += 1
	var body =  rd.body(part) as DollPart
	if body == null or not body.is_inside_tree():
		return
	var pull =  Bodies.chest(n) - body.global_position
	pull.y = 0.0
	var dir =  (pull.normalized() if pull.length() > 0.05 else Vector3.ZERO) + Vector3.UP * TEAR_LIFT
	FPMelee.blow(body, mouth, dir.normalized(), TEAR_PULL)


static func stomp_foot(n: Node3D) -> Vector2:
	var av =  ZombieGrapple.avatar_of(n)
	if av == null or av.anim == null or not av.anim.has_animation(CLIPS[Kind.STOMP]):
		return Vector2.INF
	var at: Vector3 = av.anim.get_animation(CLIPS[Kind.STOMP]).get_meta("foot_at", Vector3.INF)
	if at == Vector3.INF:
		return Vector2.INF
	var local =  n.global_transform.affine_inverse() * (av.skeleton.global_transform * at)
	return Vector2(local.x, local.z)


func _stomp(r: Run) -> void :
	if r.fired > 0:
		return
	var hits: PackedFloat32Array = r.anim.get_meta("hits", PackedFloat32Array())
	if hits.is_empty() or r.t < float(r.anim.get_meta("peak", 0.0)):
		return
	var n =  r.npc as Npc
	var skel =  n.avatar.skeleton
	var bi =  skel.find_bone(str(r.anim.get_meta("foot", "")))
	var rd =  Bodies.ragdoll_of(r.target)
	if bi < 0 or rd == null:
		return
	if r.foot == Vector3.INF:
		return
	var sole =  r.foot - Vector3.UP * STOMP_SOLE
	var part =  ZombieBite.nearest_part(rd, sole)
	if part == "":
		return
	var body =  rd.body(part) as DollPart
	if body == null or not body.is_inside_tree():
		return
	var c =  rd.part_position(part)
	var top =  c.y + _extent(body, Vector3.UP)
	var flat =  Vector2(sole.x - c.x, sole.z - c.z)
	var side =  _extent(body, Vector3(flat.x, 0.0, flat.y).normalized()) if flat.length() > 0.01 else 0.0
	var touching =  sole.y <= top and flat.length() <= side + STOMP_REACH
	if not touching and r.t < hits[0]:
		return
	r.fired = 1
	if not touching:
		stomp_misses += 1
		return
	stomps += 1
	var at =  Vector3(sole.x, minf(sole.y, top), sole.z)
	var fwd =  - n.global_basis.z
	var dir =  (Vector3.DOWN + Vector3(fwd.x, 0.0, fwd.z) * 0.25).normalized()
	FPMelee.blow(body, at, dir, STOMP_IMPULSE)
	FPMelee.scrape(body, at, Vector3.UP, dir, STOMP_IMPULSE, STOMP_DAMAGE)
	NpcEvents.struck(n.hands if n.hands != null else n, body, at)
	Sfx.play_at(body, "fist_hit", 3.0)
	NetItems.sound(n, at, "fist_hit", 3.0, "handling")


static func _hook(r: Run) -> void :
	var av =  ZombieGrapple.avatar_of(r.npc)
	if av == null or av.skeleton == null:
		return
	var sk =  av.skeleton
	var bi =  sk.find_bone(str(r.anim.get_meta("foot", "")))
	if bi < 0:
		return
	r.hook = func() -> void :
		if is_instance_valid(sk):
			r.foot = sk.global_transform * sk.get_bone_global_pose(bi).origin
	sk.skeleton_updated.connect(r.hook)


static func _unhook(r: Run) -> void :
	if r == null or not r.hook.is_valid():
		return
	var av =  ZombieGrapple.avatar_of(r.npc) if is_instance_valid(r.npc) else null
	if av != null and av.skeleton != null and av.skeleton.skeleton_updated.is_connected(r.hook):
		av.skeleton.skeleton_updated.disconnect(r.hook)
	r.hook = Callable()


static func _sample(arr: PackedFloat32Array, t: float) -> float:
	if arr.is_empty():
		return 0.0
	var x =  clampf(t * 30.0, 0.0, float(arr.size() - 1))
	var i =  int(x)
	var j =  mini(i + 1, arr.size() - 1)
	return lerpf(arr[i], arr[j], x - i)


func _send(ev: int, r: Run) -> void :
	if not Net.is_host() or not is_instance_valid(r.npc) or not (r.npc is Npc):
		return
	var zid =  Net.entity_of(r.npc)
	var tid =  Net.entity_of(r.target) if is_instance_valid(r.target) else 0
	if zid == 0:
		return
	var w =  NetWriter.new(Net.Msg.ZBITE)
	w.u16(zid)
	w.u8(ev | (r.kind << 2))
	w.u16(tid)
	w.u8(clampi(roundi(r.speed * 100.0), 1, 255))
	w.text(r.part)
	Net.send_all(w.bytes(), true)


static func read_net(r: NetReader) -> void :
	var zid =  r.u16()
	var b =  r.u8()
	var tid =  r.u16()
	var speed =  float(r.u8()) / 100.0
	var part =  r.text()
	if not r.ok or Net.authority():
		return
	var ze: NetEntity = Net.entities.get(zid)
	var z =  ze.node as Npc if ze != null and is_instance_valid(ze.node) else null
	if z == null:
		return
	if b & 3 == Ev.STOP:
		stop(z)
		return
	var te: NetEntity = Net.entities.get(tid)
	var target =  te.node as Node3D if te != null and is_instance_valid(te.node) else null
	if target == null:
		return
	start(z, clampi(b >> 2, 0, CLIPS.size() - 1), target, part, speed)
