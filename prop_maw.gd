class_name PropMaw
extends MapProp

const KIND =  "maw"
enum S{IDLE, ROAM, HUNT, REACH, LIFT, KILL, DROP, REST}
enum K{CRUSH, TEAR, BITE}
enum H{MAIN, FREE, MOUTH}
const HOLD_PARTS =  ["chestU", "head", "pelvis"]
const HELD =  &"maw_held"
const SHAPES =  [{"capsule": Vector2(2.1, 0.36), "at": Vector3(0.0, 1.12, 0.02)}]
const SURFACE =  "fabric"
const HIT_BONES =  [["hips", "neck", 0.24], ["uarm_R", "farm_R", 0.11], ["farm_R", "hand_R", 0.09], 
	["thigh_R", "shin_R", 0.15], ["shin_R", "foot_R", 0.15], ["uarm_L", "farm_L", 0.11], ["farm_L", "hand_L", 0.09], 
	["thigh_L", "shin_L", 0.15], ["shin_L", "foot_L", 0.15]]

const ROAM_SPEED =  0.95
const HUNT_SPEED =  3.2
const ACCEL =  2.8
const DECEL =  5.0
const TURN =  1.8
const TURN_NEAR =  2.6
const BODY_R =  0.4
const BODY_H =  1.5
const STEP_H =  0.45
const RISE =  3.0
const GRAVITY =  20.0
const SEE =  45.0
const HEAR =  9.0
const LOSE_T =  6.0
const RAGE_SPEED =  7.0
const CHASE_SPEED =  6.0
const CHASE_STUCK_T =  7.0
const RAGE_T =  25.0
const RAGE_STUCK_T =  9.0
const SCAN_EVERY =  0.5
const PATH_EVERY =  0.6
const REACH_AT =  1.5
const REACH_T =  0.8
const REACH_MISS =  0.45
const LIFT_T =  1.15
const DROP_T =  0.7
const REST_T =  Vector2(1.6, 3.0)
const IDLE_T =  Vector2(2.0, 5.0)
const ROAM_R =  9.0
const ROAM_MAX =  14.0
const STUCK_T =  3.5
const SKIP_T =  12.0
const PALM_GAP =  0.03
const HOLD_F =  4500.0
const HEAD_F =  900.0
const HOLD_TURN =  40.0
const SIDE_F =  2500.0
const SERVO =  6.0
const CRUSH_F =  Vector2(2500.0, 12500.0)
const CRUSH_RAMP =  2.2
const TEAR_F =  15000.0
const BITE_F =  6500.0
const YANK_F =  12000.0
const CHEW_F =  9500.0
const BITE_TILT =  1.0
const BITE_EXTRA =  2.5
const VOICE_PITCH =  0.86
const STEP_PITCH =  0.88
const ROAR_GAP =  2.5
const HURT_GAP =  1.4
const CRY =  Vector2(0.9, 1.8)
const JOLT_K =  0.004
const JOLT_MAX =  0.12

const KILL_PHASES =  {
	K.CRUSH: [0.5, 0.8, 4.5, 1.3, 0.4], 
	K.TEAR: [0.5, 0.8, 0.8, 3.0, 0.8, 0.6], 
	K.BITE: [0.9, 0.35, 3.0, 0.6, 2.4, 0.9], 
}

static var force_kill =  -1
static var all: Array[PropMaw] = []

var state =  S.IDLE
var kill =  K.CRUSH
var phase =  0
var phase_t =  0.0
var target: Node3D
var raging =  false
var side =  0
var grips: Array = [null, null, null]
var rig: MawRig
var log_events =  false

var _holds: Array = [null, null, null]
var _want_part: Array[Transform3D] = [Transform3D(), Transform3D(), Transform3D()]
var _want_f: Array[float] = [HOLD_F, HEAD_F, BITE_F]
var _want_axis: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _prev_tgt: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF]
var _rel: Transform3D = Transform3D()
var _hand_want: Array[Transform3D] = [Transform3D(), Transform3D()]
var _w_to: Array[float] = [0.0, 0.0]
var _from: Array[Transform3D] = [Transform3D(), Transform3D()]
var _chest_from =  Transform3D()
var _aux =  Transform3D()
var _aux2 =  Transform3D()
var _aux_dir =  Vector3.ZERO
var _aux_axis =  Vector3.ZERO
var _templ =  Transform3D()
var _hitbox: StaticBody3D
var _hits: Array = []
var _voice: Node3D
var _yaw =  0.0
var _vel =  Vector3.ZERO
var _vy =  0.0
var _size =  1.0
var _path =  PackedVector3Array()
var _path_i =  0
var _path_t =  0.0
var _path_goal =  Vector3.INF
var _scan_t =  0.0
var _goal =  Vector3.INF
var _wait =  0.0
var _home =  Vector3.INF
var _last_kill =  -1
var _skip =  {}
var _best_d =  INF
var _stuck_t =  0.0
var _jolt =  Vector3.ZERO
var _jolt_v =  Vector3.ZERO
var _moan_t =  6.0
var _cry_t =  0.0
var _clock =  0.0
var _crouch =  0.0
var _lean =  0.0
var _jaw =  0.0
var _nod =  0.0
var _push =  Vector3.ZERO
var _shake =  0.0
var _cue_key =  -1
var _chew_closed =  false
var _was_raging =  false
var _voice_at =  -100.0
var _roar_at =  -100.0
var _hurt_t =  -1.0
var _crushed =  false
var _q: PhysicsShapeQueryParameters3D
var _capsule: CapsuleShape3D
var _rids: Array[RID] = []
var _net_tgt =  0
var _net_seen =  false
var _rage_t =  0.0
var _foe: Node3D
var _unseen =  0.0
var _ray =  PhysicsRayQueryParameters3D.new()


func _setup(id: String) -> void :
	super (id)
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	can_sleep = false
	set_meta("surface", SURFACE)
	set_meta("no_grab", true)


func _add_body(_k: Dictionary) -> void :
	rig = MawRig.new()
	add_child(rig)
	rig.stepped.connect(_on_step)
	_voice = Node3D.new()
	_voice.name = "Voice"
	add_child(_voice)
	_hitbox = MawHitbox.new()
	(_hitbox as MawHitbox).maw = self
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = Player.HITBOX_LAYER
	_hitbox.collision_mask = 0
	_hitbox.set_meta("surface", SURFACE)
	add_child(_hitbox)


func _enter_tree() -> void :
	if not all.has(self):
		all.append(self)


func _ready() -> void :
	_size = global_basis.get_scale().x
	_yaw = global_basis.orthonormalized().get_euler().y
	_rids = [get_rid(), _hitbox.get_rid()]
	rig.space = get_world_3d().direct_space_state
	rig.skip = _rids.duplicate()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = BODY_R * _size
	_capsule.height = BODY_H * _size
	_q = PhysicsShapeQueryParameters3D.new()
	_q.shape = _capsule
	_q.collision_mask = 1
	_ray.collision_mask = 1
	_build_hits()
	_wait = randf_range(0.5, 1.5)
	set_physics_process(true)
	rig.snap_feet(global_transform)


func restore(xf: Transform3D) -> void :
	super (xf)
	_yaw = xf.basis.orthonormalized().get_euler().y
	set_physics_process(true)


func net_entity() -> NetEntity:
	return NetMaw.new(self)


func rids() -> Array[RID]:
	return _rids


func eye() -> Vector3:
	return rig.head_world() if rig != null and rig.skel != null else global_position + Vector3.UP * 2.4 * _size


func take_round(_pos: Vector3, dir: Vector3, impulse: float) -> void :
	flinch(dir, impulse)


func take_hit(_point: Vector3, dir: Vector3, impulse: float) -> void :
	flinch(dir, impulse)


func take_explosion(ex: Explosion) -> void :
	if not ex.claim(self):
		return
	var d =  global_position + Vector3.UP * 1.6 * _size - ex.position
	flinch(d.normalized(), clampf(400.0 / maxf(d.length(), 1.0), 0.0, 120.0))
	var by =  ex.instigator as Node3D
	if by != null and is_instance_valid(by) and Net.authority() and not has_meta("net_replica"):
		_attacked(NpcEvents.who(by))


static func attacked(c: Object, by: Object) -> void :
	var m: PropMaw = null
	if c is MawHitbox:
		m = (c as MawHitbox).maw
	elif c is PropMaw:
		m = c as PropMaw
	if m == null or not is_instance_valid(m) or not Net.authority() or m.has_meta("net_replica"):
		return
	var who =  by as Node3D
	if who == null or not is_instance_valid(who):
		return
	m._attacked(NpcEvents.who(who))


static func forget(who: Node) -> void :
	for m in all:
		if is_instance_valid(m) and m._foe == who:
			m._calm()


func _attacked(by: Node3D) -> void :
	if by == null or by == self or not _prey_kind(by) or Cheats.is_ignored(by):
		return
	_foe = by
	_rage_t = RAGE_T
	raging = true
	if state == S.IDLE or state == S.ROAM or state == S.REST or (state == S.HUNT and target != by):
		if _prey(by):
			_hunt(by)


func _calm() -> void :
	raging = false
	_rage_t = 0.0
	_foe = null


func _prey_kind(n: Node3D) -> bool:
	return (n is TrainingDummy or n is Player) and not (n is NpcHands)


func flinch(dir: Vector3, impulse: float) -> void :
	var l =  Basis(Vector3.UP, _yaw).inverse() * dir
	_jolt_v += (l * impulse * JOLT_K).limit_length(JOLT_MAX * 12.0)
	_hurt_t = _clock


func _exit_tree() -> void :
	all.erase(self)
	for h in 3:
		_release(h)


func _physics_process(dt: float) -> void :
	if has_meta("net_replica"):
		return
	_clock += dt
	phase_t += dt
	_think(dt)
	_move(dt)
	_pose(dt)
	rig.tick(dt)
	_drive(dt)
	_place_hits()
	_sounds(dt)


func _process(dt: float) -> void :
	if not has_meta("net_replica"):
		set_process(false)
		return
	_clock += dt
	phase_t += dt
	_yaw = global_basis.orthonormalized().get_euler().y
	_pose(dt)
	rig.tick(dt)
	_place_hits()
	_sounds(dt)


func net_apply(st: int, k: int, ph: int, t: float, ent: int, sd: int, gr: Array, rg: bool) -> void :
	raging = rg
	if not _net_seen:
		_net_seen = true
		set_process(true)
	var changed =  st != state or ph != phase or k != kill
	if changed:
		state = st as S
		kill = k as K
		phase = ph
		phase_t = t
		_enter()
	elif absf(t - phase_t) > 0.2:
		phase_t = t
	side = sd
	grips = gr
	if ent != _net_tgt:
		_net_tgt = ent
		var e: NetEntity = Net.entities.get(ent)
		target = e.node as Node3D if e != null and e.alive() else null


func net_target() -> int:
	return Net.entity_of(target) if is_instance_valid(target) else 0


func _mx() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _yaw), global_position)


func _at(x: float, y: float, z: float) -> Vector3:
	return global_position + Basis(Vector3.UP, _yaw) * (Vector3(x, y, z) * _size)


func _sx() -> float:
	return 1.0 if side == 0 else -1.0


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _frame(at: Vector3, f: Vector3, n: Vector3) -> Transform3D:
	var x =  f.normalized()
	var y =  n - x * n.dot(x)
	y = y.normalized() if y.length_squared() > 1e-08 else x.cross(Vector3.FORWARD).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


static func _ease(t: float) -> float:
	var x =  clampf(t, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


static func _reach_of(box: Vector3, b: Basis, d: Vector3) -> float:
	return absf(d.dot(b.x.normalized())) * box.x * 0.5 + absf(d.dot(b.y.normalized())) * box.y * 0.5\
	+ absf(d.dot(b.z.normalized())) * box.z * 0.5


func _rd() -> Ragdoll:
	return Bodies.ragdoll_of(target) if is_instance_valid(target) else null


static func _ctrl(n: Node3D) -> RagdollController:
	if n is Player:
		return (n as Player).ragdoll_ctrl
	if n is TrainingDummy:
		return (n as TrainingDummy).controller
	return null


func _part(nm: String) -> DollPart:
	var rd =  _rd()
	if rd == null or rd.gone_parts.has(nm):
		return null
	return rd.body(nm)


func _go(st: S) -> void :
	state = st
	phase = 0
	phase_t = 0.0
	_enter()


func _next() -> void :
	phase += 1
	phase_t = 0.0
	_enter()


func _enter() -> void :
	var mi =  _mx().affine_inverse()
	for s in 2:
		_from[s] = mi * rig.hand_frame(s)
	_chew_closed = false
	if state != S.KILL or phase == 0:
		_crushed = false
	if state == S.KILL and ((kill == K.TEAR and phase == 3) or (kill == K.BITE and phase == 2)):
		var p =  _part("pelvis" if kill == K.TEAR else "chestU")
		var o =  _part("chestU" if kill == K.TEAR else "head")
		if p != null and o != null:
			_aux = mi * p.global_transform
			_aux2 = mi * o.global_transform
			_aux_dir = mi.basis * (p.global_position - o.global_position).normalized()
			_aux_axis = _aux_dir
			if kill == K.BITE:
				var mf =  _mouth_frame().affine_inverse()
				_aux = mf * p.global_transform
				_aux_dir = mf.basis * (p.global_position - o.global_position).normalized()
	if log_events:
		print("  %6.2f maw %s %s/%d" % [_clock, S.keys()[state], K.keys()[kill] if state == S.KILL else "", phase])


func _prey(td: Node3D) -> bool:
	if td == null or not is_instance_valid(td) or not td.is_inside_tree() or td.is_queued_for_deletion():
		return false
	if not _prey_kind(td) or Bodies.dead(td) or Bodies.driven(td) or Bodies.car_of(td) != null:
		return false
	var pl =  td as Player
	if pl != null and (pl.role == Player.Role.PUPPET or Cheats.is_ignored(pl)):
		return false
	var rd =  Bodies.ragdoll_of(td)
	if rd == null or _ctrl(td) == null:
		return false
	if not rd.bodies.has("chestU") or rd.gone_parts.has("chestU") or rd.free_parts.has("chestU"):
		return false
	var by =  int(td.get_meta(HELD, 0))
	if by != 0 and by != get_instance_id():
		return false
	for n: String in rd.nails:
		if not _held_part(n):
			return false
	return float(_skip.get(td.get_instance_id(), - INF)) < _clock


func _held_part(nm: String) -> bool:
	for g: Variant in grips:
		if g != null and str((g as Array)[0]) == nm:
			return true
	return false


func _find() -> Node3D:
	var best: Node3D = null
	var best_d =  SEE * _size
	var cands: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group(ModApi.DOLLS):
		var td =  n as TrainingDummy
		if td != null:
			cands.append(td)
	var nw =  NavWorld.of(self)
	if nw != null:
		for p in nw.players:
			if is_instance_valid(p):
				cands.append(p)
	for td in cands:
		var d =  (Bodies.chest(td) - global_position).length()
		if d >= best_d or not _prey(td) or not _sees(td):
			continue
		best_d = d
		best = td
	return best


func _sees(n: Node3D) -> bool:
	var c =  Bodies.chest(n)
	var d =  c.distance_to(global_position)
	if d <= HEAR * _size:
		return true
	if d > SEE * _size:
		return false
	var ex: Array[RID] = _rids.duplicate()
	ex.append_array(Bodies.sight_skip(n))
	_ray.exclude = ex
	_ray.from = eye()
	for at: Vector3 in [Bodies.head(n), c]:
		_ray.to = at
		if get_world_3d().direct_space_state.intersect_ray(_ray).is_empty():
			return true
	return false


func _raging_at(n: Node3D) -> bool:
	return raging and n != null and n == _foe


func _think(dt: float) -> void :
	_scan_t -= dt
	if raging:
		_rage_t -= dt
		if _rage_t <= 0.0 or not is_instance_valid(_foe) or Bodies.dead(_foe):
			_calm()
	match state:
		S.IDLE, S.ROAM:
			if raging and _prey(_foe):
				_hunt(_foe)
				return
			if _scan_t <= 0.0:
				_scan_t = SCAN_EVERY
				var t =  _find()
				if t != null:
					_hunt(t)
					return
			if state == S.IDLE:
				_wait -= dt
				if _wait <= 0.0:
					_roam()
			elif _goal == Vector3.INF or _flat(_goal - global_position).length() < 0.9 or phase_t > ROAM_MAX:
				_idle()
		S.HUNT:
			if not _prey(target):
				_lose()
				return
			var mad =  _raging_at(target)
			if raging and not mad and _prey(_foe):
				_hunt(_foe)
				return
			if _scan_t <= 0.0:
				_scan_t = SCAN_EVERY
				if not mad and _sees(target):
					_unseen = 0.0
				var other =  _find() if not mad else null
				if other != null and other != target and (Bodies.chest(other) - global_position).length()\
				< 0.5 * (Bodies.chest(target) - global_position).length():
					_hunt(other)
					return
			if not mad:
				_unseen += dt
				if _unseen > LOSE_T:
					_lose()
					return
			var c =  _rd().body("chestU").global_position
			var d =  _flat(c - global_position).length()
			if d < _best_d - 0.25:
				_best_d = d
				_stuck_t = 0.0
			else:
				_stuck_t += dt
			if _stuck_t > (RAGE_STUCK_T if mad else (CHASE_STUCK_T if _fleeing() else STUCK_T)):
				if mad:
					_calm()
				_skip[target.get_instance_id()] = _clock + SKIP_T
				_lose()
				return
			var dy =  c.y - global_position.y
			if d < REACH_AT * _size and dy > -0.6 and dy < 2.4 * _size:
				_reach()
		S.REACH:
			if not _prey(target):
				_lose()
				return
			if phase_t >= REACH_T:
				_contact()
		S.LIFT:
			if not _hold_ok(H.MAIN):
				_drop()
				return
			if phase_t >= LIFT_T:
				_start_kill()
		S.KILL:
			_kill_think(dt)
		S.DROP:
			if phase_t >= DROP_T:
				_go(S.REST)
				_wait = randf_range(REST_T.x, REST_T.y)
		S.REST:
			_wait -= dt
			if raging and _prey(_foe):
				_hunt(_foe)
				return
			if _wait <= 0.0:
				_idle()
				_wait = randf_range(0.3, 1.0)


func _idle() -> void :
	_goal = Vector3.INF
	_path = PackedVector3Array()
	_go(S.IDLE)
	_wait = randf_range(IDLE_T.x, IDLE_T.y)


func _roam() -> void :
	var a =  randf() * TAU
	var r =  randf_range(3.0, ROAM_R) * _size
	if _home == Vector3.INF:
		_home = global_position
	var to =  _home + Vector3(cos(a), 0.0, sin(a)) * r
	var nw =  NavWorld.of(self)
	if nw != null and nw.ready_at(global_position) and nw.ready_at(to):
		to = nw.closest(to)
	_goal = to
	_path = PackedVector3Array()
	_go(S.ROAM)


func _hunt(td: Node3D) -> void :
	target = td
	_best_d = INF
	_stuck_t = 0.0
	_unseen = 0.0
	_path = PackedVector3Array()
	_go(S.HUNT)


func _lose() -> void :
	for h in 3:
		_release(h)
	_untag()
	target = null
	_idle()
	_wait = randf_range(0.4, 1.2)


func _untag() -> void :
	if is_instance_valid(target) and int(target.get_meta(HELD, 0)) == get_instance_id():
		target.remove_meta(HELD)


func _reach() -> void :
	var g =  _main_grip()
	side = int(g[0])
	_templ = g[1]
	_go(S.REACH)


func _main_grip() -> Array:
	var rd =  _rd()
	var part =  rd.body("chestU")
	var px =  part.global_transform
	var R =  - px.basis.x.normalized()
	var F =  px.basis.z.normalized()
	var box =  rd.full_box("chestU")
	var mx =  _mx()
	var fwd =  - mx.basis.z
	var right =  mx.basis.x
	var low =  clampf((global_position.y + 1.2 * _size - px.origin.y) / (1.0 * _size), 0.0, 1.0)
	var f_nat =  (fwd * (1.0 - 0.6 * low) + Vector3.DOWN * low).normalized()
	var best =  - INF
	var out =  [0, Transform3D()]
	for s in 2:
		var sx =  1.0 if s == 0 else -1.0
		var sh =  rig.bone_world("uarm_" + MawRig.SIDES[s]).origin
		for combo in 2:
			var n =  R * sx if combo == 0 else - R * sx
			var f =  - F if combo == 0 else F
			var palm =  px.origin - n * (_reach_of(box, px.basis, n) + PALM_GAP)
			var score =  f.dot(f_nat) + n.dot( - right * sx) - palm.distance_to(sh) * 0.6 / _size
			if score > best:
				best = score
				out = [s, px.affine_inverse() * _frame(palm, f, n)]
	return out


func _contact() -> void :
	var part =  _part("chestU")
	if part == null:
		_lose()
		return
	var want =  part.global_transform * _templ
	var palm =  rig.hand_frame(side).origin
	if palm.distance_to(want.origin) > REACH_MISS * _size:
		_hunt(target)
		return
	_ctrl(target).knock_down()
	if not _rd().is_dynamic("chestU"):
		_skip[target.get_instance_id()] = _clock + SKIP_T
		_lose()
		return
	target.set_meta(HELD, get_instance_id())
	_attach(H.MAIN, "chestU", _templ)
	_chest_from = _mx().affine_inverse() * part.global_transform
	kill = _pick_kill() as K
	_go(S.LIFT)
	_cry_t = 0.2


func _pick_kill() -> int:
	var rd =  _rd()
	var opts: Array[int] = []
	var head_ok =  rd.is_attached("head") and rd.piece_root("head") == rd.piece_root("chestU")
	var waist_ok =  rd.is_attached("pelvis") and rd.piece_root("pelvis") == rd.piece_root("chestU")
	if head_ok:
		opts.append(K.CRUSH)
		opts.append(K.BITE)
	if waist_ok:
		opts.append(K.TEAR)
	if force_kill >= 0 and opts.has(force_kill):
		return force_kill
	if opts.is_empty():
		return K.CRUSH
	if opts.size() > 1:
		opts.erase(_last_kill)
	return opts[randi() % opts.size()]


func _start_kill() -> void :
	_last_kill = kill
	_go(S.KILL)


func _drop() -> void :
	for h in 3:
		_release(h)
	_untag()
	_go(S.DROP)


func _attach(h: int, nm: String, g: Transform3D) -> void :
	var part =  _part(nm)
	if part == null:
		return
	_release(h)
	var s =  DollShackle.new(part, Basis.IDENTITY, g.origin)
	add_child(s)
	_holds[h] = s
	grips[h] = [nm, g]
	_prev_tgt[h] = Vector3.INF


func _release(h: int) -> void :
	var s: Variant = _holds[h]
	if s != null and is_instance_valid(s):
		(s as Node).queue_free()
	_holds[h] = null
	grips[h] = null


func _hold_ok(h: int) -> bool:
	var s: Variant = _holds[h]
	return s != null and is_instance_valid(s) and (s as DollShackle).alive()


func _torn(a: String, b: String) -> bool:
	var rd =  _rd()
	if rd == null:
		return true
	if rd.gone_parts.has(a) or rd.gone_parts.has(b):
		return true
	return rd.piece_root(a) != rd.piece_root(b)


func _alive() -> bool:
	return is_instance_valid(target) and not Bodies.dead(target)


func _kill_think(_dt: float) -> void :
	var lens: Array = KILL_PHASES[kill]
	var len =  float(lens[mini(phase, lens.size() - 1)])
	if not _hold_ok(H.MAIN) and not (kill == K.BITE and phase >= 3):
		if not (kill == K.CRUSH and phase >= 3) and not (kill == K.TEAR and phase >= 4):
			_drop()
			return
	match kill:
		K.CRUSH:
			match phase:
				0:
					if phase_t >= len:
						_next()
						_templ = _head_grip()
				1:
					if _part("head") == null:
						_next()
						_next()
					elif phase_t >= len:
						_attach(H.FREE, "head", _templ)
						_rel = _part("chestU").global_transform.affine_inverse() * _part("head").global_transform
						_next()
				2:
					var p =  _part("head")
					if p == null or _rd().cut_at.has("head"):
						_release(H.FREE)
						_next()
						return
					var k =  _ease(phase_t / CRUSH_RAMP)
					var f =  lerpf(CRUSH_F.x, CRUSH_F.y, k)
					var n =  (rig.hand_frame(1 - side).basis.y).normalized()
					DollCrush.of(_rd()).press("head", f, p.global_position - n * 0.12, n)
					if phase_t >= len:
						_release(H.FREE)
						_next()
				3:
					if phase_t >= len:
						_next()
				_:
					if phase_t >= len:
						_drop()
		K.TEAR:
			match phase:
				0:
					if phase_t >= len:
						_next()
						_templ = _pelvis_grip()
				1:
					if _part("pelvis") == null or _torn("pelvis", "chestU"):
						_drop()
					elif phase_t >= len:
						_attach(H.FREE, "pelvis", _templ)
						_next()
				2:
					if not _hold_ok(H.FREE) or _torn("pelvis", "chestU"):
						_next()
						_next()
					elif phase_t >= len:
						_next()
				3:
					if _torn("pelvis", "chestU") or phase_t >= len or not _hold_ok(H.FREE):
						_next()
				4:
					if phase_t >= len:
						_next()
				_:
					if phase_t >= 0.22:
						for h in 2:
							_release(h)
					if phase_t >= len:
						_drop()
		K.BITE:
			match phase:
				0:
					var p =  _part("head")
					if p == null:
						_drop()
						return
					if phase_t >= len and (p.global_position.distance_to(rig.mouth_world()) < 0.3 * _size or phase_t >= len + 0.6):
						_attach(H.MOUTH, "head", p.global_transform.affine_inverse() * _mouth_frame())
						_bite_wound(p)
						_next()
				1:
					if phase_t >= len:
						_next()
				2:
					if _torn("head", "chestU"):
						_next()
					elif phase_t >= len + BITE_EXTRA or not _hold_ok(H.MOUTH):
						_next()
				3:
					if phase_t >= 0.15:
						_release(H.MAIN)
					if phase_t >= len:
						_next()
				4:
					if not _hold_ok(H.MOUTH) or _part("head") == null:
						_release(H.MOUTH)
						_next()
						return
					var c =  _chew(phase_t)
					if c < 0.05:
						var p =  _part("head")
						var n =  rig.bone_world("head").basis.y.normalized()
						DollCrush.of(_rd()).press("head", CHEW_F, p.global_position, n)
					if phase_t >= len:
						_next()
				_:
					if phase_t >= 0.25:
						_release(H.MOUTH)
					if phase_t >= len:
						_drop()


func _bite_wound(p: DollPart) -> void :
	var rd =  _rd()
	if rd == null or rd.bleeding == null or not rd.bleeding.authority:
		return
	var n =  (p.global_position - rig.mouth_world()).normalized()
	rd.bleeding.open("neck" if rd.is_attached("neck") else "head", p.global_position - Vector3.UP * 0.1, n, DollCrush.WOUND_POWER, [], false)


func _head_grip() -> Transform3D:
	var p =  _part("head")
	if p == null:
		return Transform3D()
	var hx =  p.global_transform
	var U =  hx.basis.y.normalized()
	var F =  hx.basis.z.normalized()
	var fwd =  - _mx().basis.z
	var f =  F if F.dot(fwd) > 0.0 else - F
	var box =  _rd().full_box("head")
	var palm =  hx.origin + U * (box.y * 0.5 + PALM_GAP + 0.01)
	return hx.affine_inverse() * _frame(palm, f, - U)


func _pelvis_grip() -> Transform3D:
	var p =  _part("pelvis")
	if p == null:
		return Transform3D()
	var hx =  p.global_transform
	var R =  - hx.basis.x.normalized()
	var F =  hx.basis.z.normalized()
	var mx =  _mx()
	var sxf =  - _sx()
	var box =  _rd().full_box("pelvis")
	var best =  - INF
	var out =  Transform3D()
	for combo in 2:
		var n =  R * sxf if combo == 0 else - R * sxf
		var f =  - F if combo == 0 else F
		var score =  f.dot( - mx.basis.z) + n.dot( - mx.basis.x * sxf)
		if score > best:
			best = score
			var palm =  hx.origin - n * (_reach_of(box, hx.basis, n) + PALM_GAP)
			out = hx.affine_inverse() * _frame(palm, f, n)
	return out


func _mouth_frame() -> Transform3D:
	return Transform3D(rig.bone_world("head").basis.orthonormalized(), rig.mouth_world())


func _chew(t: float) -> float:
	var k =  fmod(t, 0.8) / 0.8
	return 0.28 - 0.38 * (0.5 - 0.5 * cos(TAU * k))


func _present() -> Transform3D:
	var sx =  _sx()
	var mx =  _mx()
	var g: Array = grips[H.MAIN] if grips[H.MAIN] != null else [HOLD_PARTS[0], _templ]
	var gb =  (g[1] as Transform3D).basis
	var hb =  _frame(Vector3.ZERO, - mx.basis.z, - mx.basis.x * sx).basis
	var rot =  hb * gb.inverse()
	match kill:
		K.TEAR:
			var up =  rot.y.normalized()
			var to =  mx.basis.x * sx
			rot = Basis(Quaternion(up, to)) * rot
			return Transform3D(rot.orthonormalized(), _at(sx * 0.32, 1.78, -0.84))
		_:
			return Transform3D(rot.orthonormalized(), _at(sx * 0.3, 1.98, -0.98))


func _bite_pose() -> Transform3D:
	var p =  _present()
	var mx =  _mx()
	var rot =  Basis(Quaternion(mx.basis.x, BITE_TILT)) * p.basis
	var mouth =  rig.mouth_world()
	var into =  rig.bone_world("head").basis.z.normalized()
	var head =  mouth + into * 0.02 * _size
	return Transform3D(rot, head - rot.y.normalized() * 0.36)


func _lerp_xf(a: Transform3D, b: Transform3D, k: float, arc: Vector3) -> Transform3D:
	var e =  _ease(k)
	var p =  a.origin.lerp(b.origin, e) + arc * sin(PI * clampf(k, 0.0, 1.0))
	var q =  a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), e)
	return Transform3D(Basis(q), p)


func _approach(s: int, to: Transform3D, k: float, arc: Vector3) -> Transform3D:
	return _lerp_xf(_mx() * _from[s], to, k, arc)


func _pose(dt: float) -> void :
	var look =  Vector3.INF
	var crouch =  0.0
	var lean =  0.0
	var jaw =  0.0
	var nod =  0.0
	var push =  Vector3.ZERO
	var shake =  0.0
	var curl: Array[float] = [0.15, 0.15]
	var spread: Array[float] = [0.0, 0.0]
	_w_to = [0.0, 0.0]
	_want_axis = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var sx =  _sx()
	var m =  side
	var fr =  1 - side
	var mouth_open =  0.0
	var mx =  _mx()
	match state:
		S.IDLE, S.ROAM:
			jaw = 0.05
		S.HUNT:
			if _alive():
				look = Bodies.head(target)
			jaw = 0.2 + 0.1 * sin(_clock * 3.0)
			lean = 0.1
			if raging:
				jaw = 0.55 + 0.15 * sin(_clock * 7.0)
				lean = 0.18
		S.REACH:
			var p =  _part("chestU")
			if p != null:
				var want =  p.global_transform * _templ
				var k =  phase_t / REACH_T
				var low =  clampf((global_position.y + 1.45 * _size - p.global_position.y) / (1.35 * _size), 0.0, 1.0)
				crouch = low * 0.9 * _ease(k * 1.6)
				lean = 0.15 + low * 0.45 * _ease(k * 1.6)
				_hand_want[m] = _approach(m, want, k, Vector3.UP * 0.35 * _size)
				_w_to[m] = 1.0
				curl[m] = lerpf(-0.25, 0.2, _ease((k - 0.6) / 0.4))
				spread[m] = 1.0 - _ease((k - 0.7) / 0.3)
				look = p.global_position
			jaw = 0.35
		S.LIFT:
			var k =  phase_t / LIFT_T
			var low =  clampf((global_position.y + 1.45 * _size - (mx * _chest_from).origin.y) / (1.35 * _size), 0.0, 1.0)
			crouch = low * 0.9 * (1.0 - _ease(k * 1.4))
			lean = 0.1 + low * 0.45 * (1.0 - _ease(k * 1.4))
			_want_part[H.MAIN] = _lerp_xf(mx * _chest_from, _present(), k, Vector3.UP * 0.25 * _size)
			_want_f[H.MAIN] = HOLD_F
			curl[m] = 0.75
			look = Bodies.head(target) if is_instance_valid(target) else Vector3.INF
			jaw = 0.25
		S.KILL:
			curl[m] = 0.78
			look = Bodies.head(target) if is_instance_valid(target) else Vector3.INF
			_want_part[H.MAIN] = _present()
			_want_f[H.MAIN] = HOLD_F
			match kill:
				K.CRUSH:
					var r =  _crush_pose(m, fr, curl, spread)
					jaw = r.x
					shake = r.y
					lean = r.z
				K.TEAR:
					var r =  _tear_pose(m, fr, curl, spread, sx)
					jaw = r.x
					shake = r.y
					lean = r.z
					if _part("chestL") != null:
						look = _part("chestL").global_position
				K.BITE:
					var r =  _bite_pose_tick(m, curl, sx)
					jaw = r.x
					shake = r.y
					nod = r.z
					mouth_open = 1.0
					if phase >= 2:
						look = Vector3.INF
						push = Vector3(0.0, 0.03, 0.06 * _ease(phase_t / 0.6)) if phase == 2 else Vector3.ZERO
		S.DROP:
			jaw = 0.3 * (1.0 - _ease(phase_t / DROP_T))
			if _rd() != null and _rd().bodies.has("pelvis"):
				look = _rd().body("pelvis").global_position
		S.REST:
			if _rd() != null and _rd().bodies.has("pelvis"):
				look = _rd().body("pelvis").global_position
			jaw = 0.12
	for h in 2:
		var g: Variant = grips[h]
		if g == null:
			continue
		var p =  _part(str((g as Array)[0]))
		if p == null:
			continue
		var s =  side if h == H.MAIN else 1 - side
		_hand_want[s] = p.global_transform * ((g as Array)[1] as Transform3D)
		_w_to[s] = 1.0
	for s in 2:
		if _w_to[s] > 0.0:
			rig.hand_at[s] = _hand_want[s].origin
			rig.hand_fwd[s] = _hand_want[s].basis.x
			rig.hand_up[s] = _hand_want[s].basis.y
		var rate =  7.0 if _w_to[s] > rig.hand_w[s] else 4.0
		rig.hand_w[s] = move_toward(rig.hand_w[s], _w_to[s], rate * dt)
		rig.curl[s] = lerpf(rig.curl[s], curl[s], 1.0 - exp(-14.0 * dt))
		rig.spread[s] = lerpf(rig.spread[s], spread[s], 1.0 - exp(-10.0 * dt))
	_crouch = lerpf(_crouch, crouch, 1.0 - exp(-6.0 * dt))
	_lean = lerpf(_lean, lean, 1.0 - exp(-6.0 * dt))
	var jaw_rate =  22.0 if jaw < _jaw else 9.0
	_jaw = lerpf(_jaw, jaw, 1.0 - exp( - jaw_rate * dt))
	_nod = lerpf(_nod, nod, 1.0 - exp(-10.0 * dt))
	_push = _push.lerp(push, 1.0 - exp(-10.0 * dt))
	_shake = lerpf(_shake, shake, 1.0 - exp(-8.0 * dt))
	_jolt_v += ( - _jolt * 160.0 - _jolt_v * 14.0) * dt
	_jolt += _jolt_v * dt
	_jolt = _jolt.limit_length(JOLT_MAX)
	rig.crouch = _crouch
	rig.lean = _lean
	rig.jaw = _jaw
	rig.nod = _nod
	rig.head_push = _push + _jolt * 0.6
	rig.hip_shift = _jolt * 0.4
	rig.shake = _shake
	rig.look = look
	rig.tilt = MawRig.TILT * (1.0 - 0.7 * mouth_open)
	if look == Vector3.INF and (state == S.IDLE or state == S.ROAM):
		rig.look = global_position + ( - mx.basis.z * 6.0 + Vector3.UP * 0.8) * _size if state == S.ROAM else Vector3.INF


func _crush_pose(m: int, fr: int, curl: Array[float], spread: Array[float]) -> Vector3:
	var lens: Array = KILL_PHASES[K.CRUSH]
	var jaw =  0.25
	var shake =  0.0
	var lean =  0.12
	var head =  _part("head")
	match phase:
		0:
			jaw = 0.3
		1:
			if head != null:
				var want =  head.global_transform * _templ
				_hand_want[fr] = _approach(fr, want, phase_t / float(lens[1]), Vector3.UP * 0.3 * _size)
				_w_to[fr] = 1.0
				var k =  phase_t / float(lens[1])
				curl[fr] = lerpf(-0.2, 0.45, _ease((k - 0.55) / 0.45))
				spread[fr] = 1.0 - _ease((k - 0.6) / 0.4)
			jaw = 0.45
		2:
			var k =  _ease(phase_t / CRUSH_RAMP)
			curl[fr] = lerpf(0.5, 0.95, k)
			shake = lerpf(0.25, 1.0, k)
			jaw = lerpf(0.45, 0.85, k)
			lean = 0.12 + 0.12 * k
			if grips[H.FREE] != null:
				_want_part[H.FREE] = _want_part[H.MAIN] * _rel
				_want_f[H.FREE] = HEAD_F
		3:
			var k =  phase_t / float(lens[3])
			curl[fr] = 1.1 if k < 0.55 else lerpf(1.1, -0.25, _ease((k - 0.55) / 0.3))
			spread[fr] = _ease((k - 0.6) / 0.3)
			var base =  _mx() * _from[fr]
			var squish =  Vector3.DOWN * 0.06 * _size * _ease(k / 0.12)
			var flick =  Vector3.DOWN * 0.25 * _size * _ease((k - 0.6) / 0.4) + _mx().basis.x * ( - _sx()) * 0.1 * _size * sin(PI * clampf((k - 0.6) / 0.4, 0.0, 1.0) * 3.0)
			_hand_want[fr] = Transform3D(base.basis, base.origin + squish + flick)
			_w_to[fr] = 1.0 - _ease((k - 0.85) / 0.15)
			jaw = 0.6 * (1.0 - _ease(k))
			shake = 0.3 * (1.0 - _ease(k / 0.3))
		_:
			jaw = 0.15
	curl[m] = 0.8 + 0.15 * shake
	return Vector3(jaw, shake, lean)


func _level() -> Transform3D:
	var pres =  _present()
	var mx =  _mx()
	var up =  pres.basis.y.normalized()
	var rot =  Basis(Quaternion(up, mx.basis.x * _sx())) * pres.basis
	return Transform3D(rot.orthonormalized(), _at(_sx() * 0.3, 1.8, -0.86))


func _tear_pose(m: int, fr: int, curl: Array[float], spread: Array[float], sx: float) -> Vector3:
	var lens: Array = KILL_PHASES[K.TEAR]
	var mx =  _mx()
	var jaw =  0.2
	var shake =  0.0
	var lean =  0.1
	var lev =  _level()
	var pel =  lev * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.57, 0.0))
	var line =  (lev.origin - pel.origin).normalized()
	var pv =  _part("pelvis")
	match phase:
		0:
			jaw = 0.25
		1:
			if pv != null:
				var want =  pv.global_transform * _templ
				var k =  phase_t / float(lens[1])
				_hand_want[fr] = _approach(fr, want, k, Vector3.DOWN * 0.1 * _size)
				_w_to[fr] = 1.0
				curl[fr] = lerpf(-0.2, 0.5, _ease((k - 0.55) / 0.45))
				spread[fr] = 1.0 - _ease((k - 0.6) / 0.4)
			jaw = 0.35
		2:
			var k =  phase_t / float(lens[2])
			_want_part[H.MAIN] = _lerp_xf(_present(), lev, k, Vector3.ZERO)
			_want_part[H.FREE] = _lerp_xf(mx * _aux, pel, k, Vector3.UP * 0.1 * _size)
			_want_f[H.FREE] = HOLD_F
			curl[fr] = 0.8
			jaw = 0.4
		3:
			var k =  _ease(phase_t / 1.2)
			var d =  0.5 * _size * k
			var c0 =  mx * _aux2
			var p0 =  mx * _aux
			var pull =  (mx.basis * - _aux_dir).normalized() if _aux_dir != Vector3.ZERO else line
			_want_part[H.MAIN] = Transform3D(c0.basis, c0.origin + pull * d)
			_want_part[H.FREE] = Transform3D(p0.basis, p0.origin - pull * d)
			_want_axis[H.MAIN] = pull
			_want_axis[H.FREE] = - pull
			_want_f[H.MAIN] = lerpf(HOLD_F, TEAR_F, k)
			_want_f[H.FREE] = lerpf(HOLD_F, TEAR_F, k)
			curl[fr] = 0.85
			shake = lerpf(0.4, 1.0, k)
			jaw = lerpf(0.4, 0.9, k)
			lean = 0.12 + 0.15 * k
		4:
			var k =  _ease(phase_t / float(lens[4]))
			var out =  mx.basis.x * sx
			_want_part[H.MAIN] = Transform3D(lev.basis, lev.origin + (out * (0.45 + 0.3 * k) + Vector3.UP * 0.25 * k) * _size)
			_want_part[H.FREE] = Transform3D(pel.basis, pel.origin + ( - out * (0.45 + 0.3 * k) + Vector3.UP * 0.25 * k) * _size)
			_want_f[H.MAIN] = HOLD_F
			_want_f[H.FREE] = HOLD_F
			curl[fr] = 0.85
			jaw = 1.0
			shake = 0.5 * (1.0 - k)
			lean = 0.05
		_:
			var k =  _ease(phase_t / float(lens[5]))
			var out =  mx.basis.x * sx
			var d =  (out * (0.75 + 0.5 * k) + Vector3.UP * (0.25 - 0.5 * k) - mx.basis.z * 0.4 * k) * _size
			var d2 =  ( - out * (0.75 + 0.5 * k) + Vector3.UP * (0.25 - 0.5 * k) - mx.basis.z * 0.4 * k) * _size
			_want_part[H.MAIN] = Transform3D(lev.basis, lev.origin + d)
			_want_part[H.FREE] = Transform3D(pel.basis, pel.origin + d2)
			_want_f[H.MAIN] = HOLD_F
			_want_f[H.FREE] = HOLD_F
			for s2 in 2:
				if (s2 == m and grips[H.MAIN] == null) or (s2 == fr and grips[H.FREE] == null):
					var base =  _mx() * _from[s2]
					_hand_want[s2] = Transform3D(base.basis, base.origin + (out if s2 == m else - out) * 0.3 * _size * k)
					_w_to[s2] = 1.0 - k
			curl[fr] = 0.85 - 1.0 * k
			jaw = 0.6 * (1.0 - k)
	curl[m] = 0.8 + 0.15 * shake
	return Vector3(jaw, shake, lean)


func _bite_pose_tick(m: int, curl: Array[float], sx: float) -> Vector3:
	var lens: Array = KILL_PHASES[K.BITE]
	var mx =  _mx()
	var jaw =  0.3
	var shake =  0.0
	var nod =  0.0
	var bite =  _bite_pose()
	match phase:
		0:
			var k =  phase_t / float(lens[0])
			_want_part[H.MAIN] = _lerp_xf(_present(), bite, k, Vector3.UP * 0.12 * _size)
			jaw = 1.0 * _ease((k - 0.15) / 0.5)
			nod = 0.18 * _ease(k)
		1:
			var k =  phase_t / float(lens[1])
			_want_part[H.MAIN] = bite
			jaw = lerpf(1.0, 0.2, _ease(k / 0.35))
			nod = 0.18 + 0.12 * sin(PI * clampf(k / 0.5, 0.0, 1.0))
			shake = 0.3
		2:
			var k =  _ease(phase_t / 1.1)
			var mf =  _mouth_frame()
			var from =  mf * _aux
			var away =  (mf.basis * _aux_dir).normalized() if _aux_dir != Vector3.ZERO else - bite.basis.y.normalized()
			var wag =  mx.basis.x * sin(phase_t * 9.0) * 0.05 * _size * k
			var axis =  (mx.basis * _aux_axis).normalized() if _aux_axis != Vector3.ZERO else away
			_want_part[H.MAIN] = Transform3D(from.basis, from.origin + (away * 0.6 + Vector3.DOWN * 0.1) * _size * k + wag)
			_want_axis[H.MAIN] = axis
			_want_axis[H.MOUTH] = - axis
			_want_f[H.MAIN] = lerpf(HOLD_F, YANK_F, clampf(phase_t / 0.3, 0.0, 1.0))
			_want_f[H.MOUTH] = lerpf(BITE_F, YANK_F, clampf(phase_t / 0.3, 0.0, 1.0))
			jaw = 0.18
			nod = lerpf(0.18, -0.25, k)
			shake = lerpf(0.5, 1.0, k)
		3:
			var k =  _ease(phase_t / float(lens[3]))
			var mf =  _mouth_frame()
			var from =  mf * _aux
			var away =  (mf.basis * _aux_dir).normalized() if _aux_dir != Vector3.ZERO else - bite.basis.y.normalized()
			_want_part[H.MAIN] = Transform3D(from.basis, from.origin + (away * 0.9 + Vector3.DOWN * 0.7) * _size * (0.6 + 0.4 * k))
			_want_f[H.MAIN] = HOLD_F
			jaw = 0.18
			nod = -0.25 + 0.1 * k
			shake = 0.4
			if grips[H.MAIN] == null:
				var base =  _mx() * _from[m]
				_hand_want[m] = Transform3D(base.basis, base.origin + (Vector3.DOWN * 0.4 + mx.basis.x * sx * 0.2) * _size * k)
				_w_to[m] = 1.0 - k
		4:
			jaw = _chew(phase_t)
			nod = -0.1 + 0.08 * sin(phase_t * TAU / 0.8)
			shake = 0.35
		_:
			var k =  _ease(phase_t / float(lens[5]))
			jaw = 0.2 + 0.5 * _ease(k / 0.3) - 0.5 * _ease((k - 0.6) / 0.4)
			nod = -0.1 + 0.3 * _ease(k / 0.4)
	if grips[H.MOUTH] != null:
		_want_part[H.MOUTH] = _mouth_frame() * ((grips[H.MOUTH] as Array)[1] as Transform3D).affine_inverse()
	curl[m] = 0.8 + 0.15 * shake
	return Vector3(jaw, shake, nod)


func _drive(dt: float) -> void :
	for h in 3:
		var s: Variant = _holds[h]
		if s == null:
			continue
		if not is_instance_valid(s) or not (s as DollShackle).alive():
			_release(h)
			continue
		var hold =  s as DollShackle
		var g: Transform3D = (grips[h] as Array)[1]
		var want =  _want_part[h]
		var tgt =  want * g.origin
		var ff =  Vector3.ZERO
		if _prev_tgt[h] != Vector3.INF:
			ff = ((tgt - _prev_tgt[h]) / dt).limit_length(SERVO)
		_prev_tgt[h] = tgt
		var v =  (DollShackle.toward(tgt - hold.point(), SERVO) + ff).limit_length(SERVO * 1.5)
		var ax =  _want_axis[h]
		if ax != Vector3.ZERO:
			var b =  MawRig.frame(ax, Vector3.UP if absf(ax.y) < 0.9 else Vector3.FORWARD)
			hold.drive(b, b.inverse() * v, Vector3(_want_f[h], SIDE_F, SIDE_F))
			continue
		hold.drive(Basis.IDENTITY, v, Vector3.ONE * _want_f[h])
		if h != H.FREE or kill == K.TEAR:
			DollShackle.turn(hold.part, want.basis, HOLD_TURN, dt)
	if state == S.LIFT or state == S.KILL:
		_agony(dt)


func _agony(dt: float) -> void :
	_cry_t -= dt
	if _cry_t > 0.0 or not _alive():
		return
	var rd =  _rd()
	var face =  rd.avatar.face if rd.avatar != null else null
	if face != null:
		face.hurt(1.2)
	var voice =  DollVoice.of(rd)
	if voice != null:
		voice.say(DollVoice.SCREAM if state == S.KILL else DollVoice.PAIN_BIG, 0.0)
	_cry_t = randf_range(CRY.x, CRY.y)


func _move(dt: float) -> void :
	var want =  Vector3.ZERO
	var face =  NAN
	var turn =  TURN
	match state:
		S.ROAM:
			want = _steer(_goal, ROAM_SPEED * _size, dt)
		S.HUNT:
			if _rd() != null and _rd().bodies.has("chestU"):
				var cb =  _rd().body("chestU")
				var c =  cb.global_position
				var d =  _flat(c - global_position).length()
				var tv =  _tvel("chestU")
				var run =  maxf(_flat(tv).dot(_flat(c - global_position).normalized()), 0.0)
				var top =  _top_speed()
				var spd =  clampf((d - (REACH_AT - 0.2) * _size) * 1.6 + 0.5 + run, 0.0, top)
				var lead =  _flat(tv) * clampf((d - REACH_AT * _size) / maxf(top, 0.1), 0.0, 1.2)
				want = _steer(c + lead, spd, dt)
				if d < 4.0 * _size:
					face = _face_to(c, 0.3)
					turn = TURN_NEAR
		S.REACH:
			var p =  _part("chestU")
			if p != null:
				face = _face_to(p.global_position, 0.3 * _sx())
				turn = TURN_NEAR * 0.6
				var to =  _flat(p.global_position - global_position)
				var top =  _top_speed()
				var close =  clampf((to.length() - REACH_AT * 0.8 * _size) * 1.6, 0.0, top)
				want = (_flat(_tvel("chestU")) + to.normalized() * close).limit_length(top)
	var rate =  (ACCEL * (2.2 if raging else 1.0)) if want.length() > _vel.length() else DECEL
	_vel = _vel.move_toward(want, rate * dt)
	if is_nan(face) and _vel.length() > 0.25:
		face = atan2( - _vel.x, - _vel.z)
	if not is_nan(face):
		var diff =  angle_difference(_yaw, face)
		_yaw += clampf(diff, - turn * dt, turn * dt)
		if want.length() > 0.1 and absf(diff) > 1.2:
			_vel = _vel.move_toward(Vector3.ZERO, DECEL * dt)
	var p =  global_position
	var was =  _floor(p)
	var step =  _slide(p, _vel * dt)
	if was != - INF and _floor(p + step) == - INF:
		step = Vector3.ZERO
		_vel = Vector3.ZERO
	p += step
	var fy =  _floor(p)
	if fy > p.y - 0.06 * _size:
		p.y = move_toward(p.y, fy, RISE * _size * dt) if fy > p.y else fy
		_vy = 0.0
	else:
		_vy -= GRAVITY * dt
		p.y = maxf(p.y + _vy * dt, fy)
	global_transform = Transform3D(Basis(Vector3.UP, _yaw).scaled(Vector3.ONE * _size), p)


func _fleeing() -> bool:
	if not is_instance_valid(target):
		return false
	var npc =  target as Npc
	if npc != null and npc.brain != null and npc.brain.fleeing():
		return true
	var away =  _flat(Bodies.chest(target) - global_position).normalized()
	return _flat(_tvel("chestU")).dot(away) > 2.5


func _top_speed() -> float:
	return (RAGE_SPEED if raging else (CHASE_SPEED if _fleeing() else HUNT_SPEED)) * _size


func _tvel(nm: String) -> Vector3:
	var part =  _part(nm)
	var v =  Bodies.velocity(target) if is_instance_valid(target) else Vector3.ZERO
	if part != null and (v == Vector3.ZERO or _rd().is_dynamic(nm)):
		v = part.linear_velocity
	return v


func _face_to(p: Vector3, off: float) -> float:
	var d =  p - global_position
	return atan2( - d.x, - d.z) + off


func _steer(goal: Vector3, speed: float, dt: float) -> Vector3:
	if goal == Vector3.INF or speed <= 0.0:
		return Vector3.ZERO
	_path_t -= dt
	var nw =  NavWorld.of(self)
	if (_path_t <= 0.0 or _path_goal.distance_to(goal) > 1.0) and nw != null and nw.ready_at(global_position) and nw.ready_at(goal):
		_path = nw.path(global_position, goal)
		_path_i = 0
		_path_t = PATH_EVERY
		_path_goal = goal
	var aim =  goal
	if _path.size() > 1:
		while _path_i < _path.size() - 1 and _flat(_path[_path_i] - global_position).length() < 0.7 * _size:
			_path_i += 1
		aim = _path[_path_i] if _path_i < _path.size() - 1 else goal
	var d =  _flat(aim - global_position)
	return d.normalized() * speed if d.length() > 0.05 else Vector3.ZERO


func _passable(c: Object) -> bool:
	if c == null or c == self or c == _hitbox:
		return true
	if c is DollPart or c is CharacterBody3D:
		return true
	return c is RigidBody3D and not (c as RigidBody3D).freeze


func _slide(p: Vector3, m: Vector3) -> Vector3:
	var out =  Vector3.ZERO
	var left =  m
	for i in 3:
		if left.length_squared() < 1e-10:
			break
		var r =  _cast(p + out, left)
		var f: float = r[0]
		out += left * f
		if f >= 1.0:
			break
		var n: Vector3 = r[1]
		n.y = 0.0
		if n.length_squared() < 1e-06:
			break
		n = n.normalized()
		left = left * (1.0 - f)
		left -= n * minf(left.dot(n), 0.0)
	return out


func _cast(p: Vector3, m: Vector3) -> Array:
	var sp =  get_world_3d().direct_space_state
	var start =  Transform3D(Basis.IDENTITY, p + Vector3.UP * (STEP_H + BODY_H * 0.5) * _size)
	var ex: Array[RID] = _rids.duplicate()
	for i in 6:
		_q.exclude = ex
		_q.transform = start
		_q.motion = m
		var r =  sp.cast_motion(_q)
		if r.size() < 2 or r[1] >= 1.0:
			return [1.0, Vector3.ZERO]
		_q.motion = Vector3.ZERO
		_q.transform = Transform3D(Basis.IDENTITY, start.origin + m * r[1])
		var info =  sp.get_rest_info(_q)
		if info.is_empty():
			return [r[0], Vector3.ZERO]
		var c =  instance_from_id(int(info.collider_id))
		if _passable(c):
			ex.append(info.rid as RID)
			continue
		var n: Vector3 = info.normal
		if r[1] <= 0.0 and m.dot(n) >= 0.0:
			return [1.0, Vector3.ZERO]
		return [maxf(r[0] - 0.01, 0.0), n]
	return [1.0, Vector3.ZERO]


func _floor(p: Vector3) -> float:
	var sp =  get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.create(p + Vector3.UP * (STEP_H + 0.3) * _size, p + Vector3.DOWN * 4.0, 1)
	var ex: Array[RID] = _rids.duplicate()
	for i in 6:
		q.exclude = ex
		var hit =  sp.intersect_ray(q)
		if hit.is_empty():
			return - INF
		if _passable(hit.collider):
			ex.append(hit.rid as RID)
			continue
		return (hit.position as Vector3).y
	return - INF


func _build_hits() -> void :
	for b: Array in HIT_BONES:
		var cs =  CollisionShape3D.new()
		var cap =  CapsuleShape3D.new()
		cap.radius = float(b[2]) * _size
		cs.shape = cap
		_hitbox.add_child(cs)
		_hits.append(cs)
	var hb =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	var half =  rig.point("head_half")
	box.size = half * 2.0 + Vector3.ONE * 0.3
	hb.shape = box
	_hitbox.add_child(hb)
	_hits.append(hb)
	for s in 2:
		var ps =  CollisionShape3D.new()
		var ball =  SphereShape3D.new()
		ball.radius = 0.16
		ps.shape = ball
		_hitbox.add_child(ps)
		_hits.append(ps)
	_place_hits()


func _place_hits() -> void :
	if _hits.is_empty() or rig.glob.is_empty():
		return
	for i in HIT_BONES.size():
		var b: Array = HIT_BONES[i]
		var a =  rig.glob[rig.bone(str(b[0]))].origin
		var c =  rig.glob[rig.bone(str(b[1]))].origin
		var cs =  _hits[i] as CollisionShape3D
		var d =  c - a
		var l =  d.length()
		(cs.shape as CapsuleShape3D).height = maxf(l + float(b[2]) * 2.0, float(b[2]) * 2.0 + 0.01)
		cs.transform = Transform3D(MawRig.frame(d if l > 0.0001 else Vector3.UP, Vector3.FORWARD) * Basis(Vector3.BACK, PI * 0.5), (a + c) * 0.5)
	var h =  rig.bone("head")
	var hc =  rig.glob[h] * (rig.point("head_center") - rig.rest[h])
	(_hits[HIT_BONES.size()] as CollisionShape3D).transform = Transform3D(rig.glob[h].basis, hc)
	for s in 2:
		var hi =  rig.bone("hand_" + MawRig.SIDES[s])
		var pc =  rig.glob[hi] * (rig.point("palm_" + MawRig.SIDES[s]) - rig.rest[hi])
		(_hits[HIT_BONES.size() + 1 + s] as CollisionShape3D).position = pc


func _on_step(_foot: int, at: Vector3, power: float) -> void :
	var k =  clampf(power / 1.2, 0.0, 1.0)
	Sfx.play_point(self, at, "maw_step", lerpf(-3.0, 6.0, k), "stomp", STEP_PITCH * randf_range(0.93, 1.05))


func _say(id: String, db: float, reach =  "shout") -> void :
	if _voice == null or rig == null or rig.skel == null:
		return
	_voice.global_position = rig.head_world()
	_voice_at = _clock
	Sfx.play_at(_voice, id, db, reach, VOICE_PITCH * randf_range(0.94, 1.06))


func _roar(db: float) -> void :
	if _clock - _roar_at < ROAR_GAP:
		return
	_roar_at = _clock
	_say("maw_roar", db)


func _fx(id: String, at: Vector3, db: float, reach =  "gore") -> void :
	Sfx.play_point(self, at, id, db, reach, randf_range(0.9, 1.02))


func _hand(s: int) -> Vector3:
	return rig.hand_frame(s).origin


func _cue() -> void :
	match state:
		S.HUNT:
			if raging:
				_roar(6.0)
			else:
				_say("maw_growl", 2.0)
			_moan_t = randf_range(4.0, 7.0)
		S.REACH:
			_fx("maw_swing", _hand(side), 3.0, "body")
			_say("maw_growl", 3.0)
		S.LIFT:
			_fx("maw_grab", _hand(side), 4.0)
		S.DROP:
			_fx("maw_swing", _hand(side), 1.0, "body")
		S.KILL:
			match kill:
				K.CRUSH:
					if phase == 1:
						_fx("maw_swing", _hand(1 - side), -1.0, "body")
					elif phase == 2:
						_fx("maw_grab", _hand(1 - side), 4.0)
						_say("maw_growl", 3.0)
					elif phase == 3:
						_roar(4.0)
				K.TEAR:
					if phase == 1:
						_fx("maw_swing", _hand(1 - side), -1.0, "body")
					elif phase == 2:
						_fx("maw_grab", _hand(1 - side), 4.0)
					elif phase == 3:
						_say("maw_growl", 4.0)
					elif phase == 4:
						if _torn("pelvis", "chestU"):
							_fx("maw_tear", (_hand(0) + _hand(1)) * 0.5, 7.0)
						_roar(5.0)
				K.BITE:
					if phase == 0:
						_say("maw_growl", 2.0)
					elif phase == 1:
						_fx("maw_bite", rig.mouth_world(), 6.0)
					elif phase == 3:
						if _torn("head", "chestU"):
							_fx("maw_tear", rig.mouth_world(), 6.0)
					elif phase == 5:
						_say("maw_growl", 3.0)


func _crush_cue() -> void :
	if _crushed or state != S.KILL or kill != K.CRUSH or phase < 2:
		return
	var rd =  _rd()
	if rd != null and (rd.gone_parts.has("head") or rd.cut_at.has("head")):
		_crushed = true
		_fx("maw_crush", _hand(1 - side), 7.0)


func _sounds(dt: float) -> void :
	if raging and not _was_raging:
		_roar(7.0)
		_moan_t = randf_range(4.0, 7.0)
	_was_raging = raging
	if _hurt_t >= 0.0:
		if _clock - _voice_at > HURT_GAP:
			_say("maw_growl", 1.0)
		_hurt_t = -1.0
	var key =  state * 100 + (kill * 10 + phase if state == S.KILL else 0)
	if key != _cue_key:
		_cue_key = key
		_cue()
	_crush_cue()
	if state == S.KILL and kill == K.BITE and phase == 4:
		var closed =  _chew(phase_t) < 0.05
		if closed and not _chew_closed:
			_fx("maw_chew", rig.mouth_world(), 3.0)
		_chew_closed = closed
	_moan_t -= dt
	if _moan_t > 0.0:
		return
	match state:
		S.IDLE, S.ROAM, S.REST:
			_moan_t = randf_range(7.0, 14.0)
			_say("maw_idle", 0.0, "voice")
		S.HUNT:
			_moan_t = randf_range(4.0, 7.0) if raging else randf_range(5.0, 9.0)
			if raging:
				_roar(4.0)
			else:
				_say("maw_growl", 1.0)
		_:
			_moan_t = 2.0
