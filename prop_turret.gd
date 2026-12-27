class_name PropTurret
extends MapProp

const KIND =  "sentry"
const WRECK =  "sentry_head"
enum S{FOLDED, DEPLOY, CHECK, IDLE, TRACK, SPIN, FIRE, COOL, DOWN, CARRIED, OFF, DEAD}
enum Cue{SHOT_L, SHOT_R, LOCK, CONFIRM, WARN}
const ACTIVE =  [S.IDLE, S.TRACK, S.SPIN, S.FIRE, S.COOL]
const ENGAGED =  [S.TRACK, S.SPIN, S.FIRE, S.COOL]
const FLAG_ON =  1
const FLAG_LIT =  2
const FLAG_GLARE =  4
const ANY =  -1
const POSE_RATE =  600.0

const MAX_HP =  400.0
const RANGE =  45.0
const SCAN_EVERY =  0.25
const PICK_RAYS =  4
const SWEEP =  55.0
const STIFF =  70.0
const DAMP =  10.0
const PITCH_MIN =  -25.0
const PITCH_MAX =  45.0
const PITCH_SLACK =  3.0
const ROUNDS =  8
const ROUND_GAP =  0.09
const SPIN_UP =  0.45
const COOL =  1.6
const LOST =  1.0
const DEPLOY_TIME =  0.9
const POP_TIME =  0.35
const CHECK_TIME =  1.1
const STILL =  0.6
const UPRIGHT =  0.75
const MOVING =  0.4
const MOVING_FOR =  0.15
const AIM_OK =  4.0
const AIM_LATE =  12.0
const AIM_WAIT =  0.4
const AIM_GIVE_UP =  1.5
const SNAP_DOT =  0.94
const GUN =  "AK47"
const SPREAD =  0.6
const SPREAD_HURT =  2.2
const WARN_TIME =  2.5
const GRUDGE_GAP =  0.3
const GRUDGE_TIME =  6.0
const HUNT_TIME =  10.0
const HUNT_BIAS =  15.0
const KEEP_BIAS =  3.0
const BULLET_SPEED =  400.0
const PUSH_K =  0.3
const HEAD_MUL =  1.25
const BASE_MUL =  0.7
const BLAST_MUL =  10.0
const CRASH_DV =  3.5
const CRASH_MUL =  40.0
const SETTLE_T =  1.0
const START_WAIT =  2.0
const SMOKE_HP =  0.6
const BURN_HP =  0.3
const WRECK_SMOKE =  25.0
const WRECK_SPARKS =  6.0
const CONFIRM_AFTER =  0.5
const RED =  Color(1.0, 0.14, 0.1)
const AMBER =  Color(1.0, 0.62, 0.16)
const GREEN =  Color(0.36, 1.0, 0.55)
const BEAM =  Color(1.0, 0.1, 0.06, 0.32)
const CHAR_TINT =  Color(0.04, 0.035, 0.03, 0.62)

static var _beam_mesh: BoxMesh
static var _beam_mat: StandardMaterial3D
static var _dot_mesh: SphereMesh
static var _dot_mat: StandardMaterial3D
static var _char_mat: StandardMaterial3D

var state =  S.FOLDED
var on =  true
var health =  MAX_HP
var yaw =  0.0
var pitch =  PITCH_MIN
var mast =  1.0
var lit =  false
var glaring =  false
var target: Node3D
var shots_seen =  0
var faction =  ANY
var hostile =  false

var _yaw_v =  0.0
var _pitch_v =  0.0
var _home =  0.0
var _t =  0.0
var _clock =  0.0
var _scan_t =  -1.0
var _lost_t =  0.0
var _shots =  0
var _next_t =  0.0
var _side =  1
var _still_t =  0.0
var _move_t =  0.0
var _check_from =  0.0
var _check_pitch =  0.0
var _glare: Node3D
var _glare_t =  0.0
var _warned =  {}
var _hunted =  {}
var _confirm_id =  0
var _confirm_at =  -1.0
var _shape_pose =  Vector3.INF
var _first =  true

var _yaw_node: Node3D
var _yoke: MeshInstance3D
var _head: Node3D
var _barrels: Array[Node3D] = []
var _flashes: Array[MuzzleFlash] = []
var _lens: MeshInstance3D
var _led: MeshInstance3D
var _lens_mat: StandardMaterial3D
var _led_mat: StandardMaterial3D
var _beam: MeshInstance3D
var _dot: MeshInstance3D
var _yoke_shapes: Array[CollisionShape3D] = []
var _head_shapes: Array[CollisionShape3D] = []
var _view_t =  0.0
var _recoil =  PackedFloat32Array([0.0, 0.0])
var _kick =  0.0
var _heat =  0.0
var _flash_t =  0.0
var _flash_col =  RED
var _beep2 =  -1.0
var _pulse_t =  0.0
var _pulse =  0.0
var _spin_tick =  0.0
var _spark_t =  0.0
var _smoke_t =  0.0
var _glare_beep =  0.0
var _dead_t =  -1.0
var _charred =  false


func _setup(id: String) -> void :
	super (id)
	contact_monitor = true
	max_contacts_reported = maxi(max_contacts_reported, 8)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, TurretModel.FLOOR + 0.08, 0.0)
	can_sleep = false
	sleeping = false
	_yaw_node = Node3D.new()
	_yaw_node.name = "Yaw"
	add_child(_yaw_node)
	_yoke = _mesh_in(_yaw_node, TurretModel.yoke_mesh())
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = TurretModel.PIVOT
	_yaw_node.add_child(_head)
	_mesh_in(_head, TurretModel.head_mesh())
	for sx in [-1.0, 1.0]:
		var b =  Node3D.new()
		b.position = Vector3(sx * TurretModel.BARREL_AT.x, TurretModel.BARREL_AT.y, TurretModel.BARREL_AT.z)
		_head.add_child(b)
		_mesh_in(b, TurretModel.barrel_mesh())
		_barrels.append(b)
		var f =  MuzzleFlash.new()
		f.position = TurretModel.MUZZLE
		b.add_child(f)
		var stats: Dictionary = FPWeapon.STATS[GUN]
		f.build(float(stats.flash_len), float(stats.flash_width))
		f.light_energy = float(stats.flash_light)
		_flashes.append(f)
	_lens_mat = _glow_mat(Color(0.22, 0.02, 0.02))
	_lens = _mesh_in(_head, TurretModel.lens_mesh())
	_lens.position = TurretModel.LENS
	_lens.material_override = _lens_mat
	_led_mat = _glow_mat(Color(0.05, 0.05, 0.05))
	_led = _mesh_in(_head, TurretModel.led_mesh())
	_led.position = TurretModel.LED
	_led.material_override = _led_mat
	_make_laser()
	for sh: Array in TurretModel.YOKE_SHAPES:
		_yoke_shapes.append(_box_shape(sh[1]))
	for sh: Array in TurretModel.HEAD_SHAPES:
		_head_shapes.append(_box_shape(sh[1]))
	_place_nodes(0.0, 0.0)
	_place_shapes()


func _body_mesh() -> ArrayMesh:
	return TurretModel.base_mesh()


func _mesh_in(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	parent.add_child(mi)
	return mi


func _box_shape(size: Vector3) -> CollisionShape3D:
	var cs =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	return cs


static func _glow_mat(c: Color) -> StandardMaterial3D:
	var m =  StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.12
	m.emission_enabled = true
	m.emission = RED
	m.emission_energy_multiplier = 0.0
	return m


func _make_laser() -> void :
	if _beam_mesh == null:
		_beam_mesh = BoxMesh.new()
		_beam_mesh.size = Vector3(0.0035, 0.0035, 1.0)
		_beam_mat = StandardMaterial3D.new()
		_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_beam_mat.albedo_color = BEAM
		_dot_mesh = SphereMesh.new()
		_dot_mesh.radius = 0.012
		_dot_mesh.height = 0.024
		_dot_mesh.radial_segments = 8
		_dot_mesh.rings = 4
		_dot_mat = StandardMaterial3D.new()
		_dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dot_mat.albedo_color = Color(1.0, 0.25, 0.2)
		_dot_mat.emission_enabled = true
		_dot_mat.emission = RED
		_dot_mat.emission_energy_multiplier = 6.0
		_char_mat = StandardMaterial3D.new()
		_char_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_char_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_char_mat.albedo_color = CHAR_TINT
	_beam = MeshInstance3D.new()
	_beam.mesh = _beam_mesh
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_head.add_child(_beam)
	_dot = MeshInstance3D.new()
	_dot.mesh = _dot_mesh
	_dot.material_override = _dot_mat
	_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dot.top_level = true
	_dot.visible = false
	add_child(_dot)


static func stat_rows() -> Array:
	return [["耐久", str(int(MAX_HP))], ["武器", "7.62 × 2"], ["射程", "%d m" % int(RANGE)], ["射速", "%d / %.1f s" % [ROUNDS, ROUNDS * ROUND_GAP]]]


static func preview() -> Node3D:
	var root =  Node3D.new()
	var t =  PropTurret.new()
	t._setup(KIND)
	t.state = S.IDLE
	t.mast = 0.0
	t.pitch = 0.0
	t._place_nodes(0.0, 0.0)
	for c in t.get_children():
		if c is Node3D and not (c is CollisionShape3D):
			t.remove_child(c)
			root.add_child(c)
	t.free()
	return root


func _pose_xf(y: float, p: float, m: float) -> Array:
	var yaw_xf =  Transform3D(Basis(Vector3.UP, deg_to_rad(y)), Vector3(0.0, TurretModel.DISC_Y - TurretModel.MAST_DROP * m, 0.0))
	var head_xf =  yaw_xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(p)), TurretModel.PIVOT)
	return [yaw_xf, head_xf]


func _head_xf() -> Transform3D:
	var xfs =  _pose_xf(yaw, pitch, mast)
	return xfs[1]


func _lens_world() -> Vector3:
	return global_transform * (_head_xf() * TurretModel.LENS)


func _muzzle_world(i: int) -> Vector3:
	var sx =  -1.0 if i == 0 else 1.0
	var at =  Vector3(sx * TurretModel.BARREL_AT.x, TurretModel.BARREL_AT.y, TurretModel.BARREL_AT.z) + TurretModel.MUZZLE
	return global_transform * (_head_xf() * at)


func _forward() -> Vector3:
	return (global_basis * (_head_xf().basis * Vector3.FORWARD)).normalized()


func _pivot_local() -> Vector3:
	return Vector3(0.0, TurretModel.DISC_Y - TurretModel.MAST_DROP * mast, 0.0) + TurretModel.PIVOT


func _angles(world: Vector3) -> Vector2:
	var l =  global_transform.affine_inverse() * world - _pivot_local()
	var flat =  Vector2(l.x, l.z).length()
	return Vector2(rad_to_deg(atan2( - l.x, - l.z)), rad_to_deg(atan2(l.y, flat)))


static func _wrap(a: float) -> float:
	return fposmod(a + 180.0, 360.0) - 180.0


func _place_shapes() -> void :
	var pose =  Vector3(yaw, pitch, mast)
	if _shape_pose != Vector3.INF and absf(_wrap(pose.x - _shape_pose.x)) < 0.5 and absf(pose.y - _shape_pose.y) < 0.5\
	and absf(pose.z - _shape_pose.z) < 0.01:
		return
	_shape_pose = pose
	var xfs =  _pose_xf(yaw, pitch, mast)
	var yaw_xf: Transform3D = xfs[0]
	var head_xf: Transform3D = xfs[1]
	for i in _yoke_shapes.size():
		_yoke_shapes[i].transform = yaw_xf * Transform3D(Basis.IDENTITY, TurretModel.YOKE_SHAPES[i][0])
	for i in _head_shapes.size():
		_head_shapes[i].transform = head_xf * Transform3D(Basis.IDENTITY, TurretModel.HEAD_SHAPES[i][0])


func _place_nodes(shake: float, roll: float) -> void :
	_yaw_node.position = Vector3(0.0, TurretModel.DISC_Y - TurretModel.MAST_DROP * mast, 0.0)
	_yaw_node.rotation = Vector3(0.0, deg_to_rad(yaw + shake), 0.0)
	_head.position = TurretModel.PIVOT + Vector3(0.0, 0.0, _kick * 0.012)
	_head.rotation = Vector3(deg_to_rad(pitch), 0.0, deg_to_rad(roll))
	for i in _barrels.size():
		var sx =  -1.0 if i == 0 else 1.0
		_barrels[i].position = Vector3(sx * TurretModel.BARREL_AT.x, TurretModel.BARREL_AT.y, TurretModel.BARREL_AT.z + _recoil[i])




func _physics_process(dt: float) -> void :
	_age += dt
	if state != S.DEAD:
		_step(dt)
	_place_shapes()


func _enter(s: int) -> void :
	var old =  state
	state = s as S
	_t = 0.0
	if s == S.IDLE:
		_home = yaw
	_view(old, s)


func _upright() -> bool:
	return global_basis.y.normalized().y > UPRIGHT


func _moving(dt: float) -> bool:
	if linear_velocity.length() > MOVING or angular_velocity.length() > MOVING * 2.0:
		_move_t += dt
	else:
		_move_t = 0.0
	return _move_t > MOVING_FOR


func _step(dt: float) -> void :
	_clock += dt
	_t += dt
	if glaring and ( not _alive(_glare) or Cheats.is_ignored(_glare) or _clock >= _glare_t):
		glaring = false
		_glare = null
	var s =  state
	if s == S.FOLDED:
		if on and (_age >= START_WAIT or not (freeze and not has_meta(ToolDrag.FROZEN))):
			_enter(S.DEPLOY)
		return
	if s != S.DOWN and s != S.CARRIED:
		var moved =  _moving(dt)
		if not _upright():
			_go_down(S.DOWN)
		elif moved:
			_go_down(S.CARRIED)
		s = state
	match s:
		S.DEPLOY:
			var want =  PITCH_MIN
			if _t < DEPLOY_TIME:
				var k =  _t / DEPLOY_TIME
				mast = (1.0 - k) * (1.0 - k)
			else:
				mast = 0.0
				var k =  minf(1.0, (_t - DEPLOY_TIME) / POP_TIME) - 1.0
				want = PITCH_MIN * (1.0 - (1.0 + 2.70158 * k * k * k + 1.70158 * k * k))
			pitch = move_toward(pitch, want, POSE_RATE * dt)
			if _t >= DEPLOY_TIME + POP_TIME:
				_reboot()
		S.CHECK:
			var k =  minf(1.0, _t / CHECK_TIME)
			var e =  2.0 * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 2.0) / 2.0
			yaw = _check_from + 360.0 * e
			pitch = 18.0 * sin(k * TAU) + _check_pitch * (1.0 - e)
			if k >= 1.0:
				yaw = _wrap(_check_from)
				_home = yaw
				_yaw_v = 0.0
				_pitch_v = 0.0
				_enter(S.IDLE)
		S.DOWN, S.CARRIED:
			_spring(yaw, PITCH_MIN, dt)
			_still_t = _still_t + dt if _upright() and not _moving(dt) else 0.0
			if _still_t > STILL:
				_still_t = 0.0
				if on:
					_reboot()
				else:
					_enter(S.OFF)
		S.OFF:
			_spring(yaw, PITCH_MIN, dt * 0.5)
		S.IDLE, S.TRACK, S.COOL:
			_engage(s, dt)
		S.SPIN:
			var t =  _track()
			if t != null:
				_spring_at(_aim_point(t), dt)
			if _t >= SPIN_UP:
				_shots = 0
				_next_t = 0.0
				_enter(S.FIRE)
		S.FIRE:
			var t =  _track()
			if t != null:
				_spring_at(_aim_point(t), dt)
			if _t >= _next_t:
				_next_t += ROUND_GAP
				_shots += 1
				_fire_round()
				if _shots >= ROUNDS:
					if _valid(target):
						_confirm_id = target.get_instance_id()
						_confirm_at = _clock + CONFIRM_AFTER
					_enter(S.COOL)
	if _confirm_at >= 0.0 and _clock >= _confirm_at:
		_confirm_at = -1.0
		var was =  instance_from_id(_confirm_id) as Node
		if was != null and Bodies.dead(was) and state != S.DEAD:
			_yaw_v += 90.0
			_pitch_v += 60.0
			_cue(Cue.CONFIRM)


func _engage(s: int, dt: float) -> void :
	var t =  _track()
	if glaring and _glare != null:
		_spring_at(Bodies.chest(_glare), dt)
		lit = true
	elif t != null:
		_lost_t = 0.0
		var off =  _spring_at(_aim_point(t), dt)
		lit = true
		if s == S.IDLE:
			_enter(S.TRACK)
		elif s == S.TRACK and ((off < AIM_OK and _t > AIM_WAIT) or (off < AIM_LATE and _t > AIM_GIVE_UP)):
			_enter(S.SPIN)
	else:
		lit = false
		_lost_t += dt
		if s == S.TRACK and _lost_t > LOST:
			_home = yaw
			_enter(S.IDLE)
		if state == S.IDLE:
			_spring(_home + SWEEP * sin(_t * 0.7), 6.0 * sin(_t * 1.3), dt)
	if s == S.COOL and state == S.COOL and _t > COOL:
		_enter(S.TRACK if target != null else S.IDLE)


func _reboot() -> void :
	if mast > 0.001:
		_enter(S.DEPLOY)
		_t = (1.0 - sqrt(minf(mast, 1.0))) * DEPLOY_TIME
		return
	_home = yaw
	_check_from = yaw
	_check_pitch = pitch
	_enter(S.CHECK)


func _go_down(s: int) -> void :
	target = null
	lit = false
	glaring = false
	_glare = null
	_still_t = 0.0
	_enter(s)


func _spring(want_yaw: float, want_pitch: float, dt: float) -> float:
	var dy =  _wrap(want_yaw - yaw)
	_yaw_v += (STIFF * dy - DAMP * _yaw_v) * dt
	yaw += _yaw_v * dt
	var dp =  clampf(want_pitch, PITCH_MIN, PITCH_MAX) - pitch
	_pitch_v += (STIFF * 1.3 * dp - DAMP * 1.1 * _pitch_v) * dt
	pitch = clampf(pitch + _pitch_v * dt, PITCH_MIN - PITCH_SLACK, PITCH_MAX + PITCH_SLACK)
	return absf(dy) + absf(dp)


func _spring_at(world: Vector3, dt: float) -> float:
	var a =  _angles(world)
	return _spring(a.x, a.y, dt)


func _aim_point(n: Node3D) -> Vector3:
	var at =  Bodies.chest(n)
	return at + Bodies.velocity(n) * (at.distance_to(_lens_world()) / BULLET_SPEED)


func _aimable(world: Vector3) -> bool:
	var p =  _angles(world).y
	return p >= PITCH_MIN - PITCH_SLACK and p <= PITCH_MAX + PITCH_SLACK


func _hunting(n: Node) -> bool:
	return n != null and _hunted.has(n.get_instance_id()) and _clock < float(_hunted[n.get_instance_id()])


func set_faction(f: int) -> void :
	faction = f
	hostile = false
	for row in SpawnTune.factions():
		if int(row[0]) == f:
			hostile = bool(row[2])
	target = null


func _allied(n: Node) -> bool:
	if faction == ANY or Bodies.zombie(n):
		return false
	var p =  Bodies.profile_of(n)
	if p == null:
		return false
	if hostile and p.hostile and (faction == NpcProfile.Faction.NONE or p.faction == NpcProfile.Faction.NONE):
		return true
	return faction != NpcProfile.Faction.NONE and p.faction == faction


func _foe(n: Node) -> bool:
	if _hunting(n):
		return true
	if faction == ANY:
		return not (n is Player or Bodies.driven(n))
	if Bodies.zombie(n):
		return true
	if _allied(n):
		return false
	if hostile:
		return true
	var p =  Bodies.profile_of(n)
	return p != null and p.hostile


func _alive(n: Node) -> bool:
	return n != null and is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion() and not Bodies.dead(n)


func _valid(n: Node) -> bool:
	if not _alive(n):
		return false
	if n is Player or Bodies.driven(n):
		return not Cheats.is_ignored(n) and _foe(n)
	return n is TrainingDummy and _foe(n)


static func _owner(c: Object) -> Node:
	var part =  c as DollPart
	if part == null or not is_instance_valid(part) or part.ragdoll == null:
		return null
	return part.ragdoll.get_parent()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var space =  get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	var skip: Array[RID] = [get_rid()]
	q.exclude = skip
	var hit =  DollArmor.past(space, q, space.intersect_ray(q))
	while not hit.is_empty() and hit.collider is CharacterBody3D and skip.size() < 12:
		skip.append(hit.rid)
		q.exclude = skip
		hit = DollArmor.past(space, q, space.intersect_ray(q))
	return hit


func _sees(n: Node3D, at: Vector3) -> bool:
	var from =  _lens_world()
	var hit =  _ray(from, at + (at - from).normalized() * 0.3)
	return not hit.is_empty() and _owner(hit.collider) == n


func _pick() -> Node3D:
	var from =  _lens_world()
	var rows: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group(ModApi.DOLLS):
		var d =  n as Node3D
		if d != null and _valid(d):
			rows.append(d)
	for id: int in _hunted.keys():
		var h =  instance_from_id(id) as Node3D
		if h == null:
			_hunted.erase(id)
		elif h is Player and _valid(h) and not rows.has(h):
			rows.append(h)
	if hostile or faction != ANY:
		var nav =  NavWorld.of(self)
		for p in nav.players:
			if _valid(p) and not rows.has(p):
				rows.append(p)
	var scored =  []
	for n in rows:
		var dist =  Bodies.chest(n).distance_to(from)
		if dist > RANGE:
			continue
		var score =  dist
		if _hunting(n):
			score -= HUNT_BIAS
		if n == target:
			score -= KEEP_BIAS
		scored.append([score, n])
	scored.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in mini(scored.size(), PICK_RAYS):
		var n: Node3D = scored[i][1]
		if _aimable(_aim_point(n)) and _sees(n, Bodies.chest(n)):
			return n
	return null


func _keep(t: Node3D) -> bool:
	if not _valid(t):
		return false
	var at =  Bodies.chest(t)
	return at.distance_to(_lens_world()) <= RANGE and _aimable(_aim_point(t)) and _sees(t, at)


func _track() -> Node3D:
	if _clock - _scan_t >= SCAN_EVERY or (target != null and not is_instance_valid(target)):
		_scan_t = _clock
		var t =  target if target != null and is_instance_valid(target) and _keep(target) else null
		if t == null:
			t = _pick()
		if t != target:
			if t != null:
				_yaw_v += 40.0
				_cue(Cue.LOCK)
			target = t
	return target


func _cast(from: Vector3, dir: Vector3) -> Dictionary:
	return _ray(from, from + dir * FPWeapon.RANGE)


func _fire_round() -> void :
	_side = - _side
	var i =  0 if _side < 0 else 1
	var m =  _muzzle_world(i)
	var dir =  _forward()
	if _valid(target):
		var want =  (_aim_point(target) - m).normalized()
		if want.dot(dir) > SNAP_DOT:
			dir = want
	var spread =  SPREAD_HURT if health < MAX_HP * BURN_HP else SPREAD
	dir = FXParticles.jitter(dir, tan(deg_to_rad(spread))).normalized()
	var hit =  _cast(m, dir)
	var stats: Dictionary = FPWeapon.STATS[GUN]
	var impulse =  float(stats.impulse)
	var dist =  FPWeapon.RANGE if hit.is_empty() else maxf(0.0, ((hit.position as Vector3) - m).dot(dir))
	var fx =  WeaponFX.of(self)
	if fx != null:
		var cause_was =  ModScripts.cause_in("bullet", "turret")
		dist = fx.fire_round(m, dir, hit, float(stats.tracer_speed), float(stats.tracer_len), impulse, 
			impulse / FPWeapon.RIFLE_IMPULSE, FPWeapon.RANGE, -1.0, 0, 0, false, PhysMat.sectional(stats))
		ModScripts.cause_out(cause_was)
	_pitch_v += 14.0
	_cue(Cue.SHOT_L if i == 0 else Cue.SHOT_R, dir, dist)


func _cue(kind: int, dir =  Vector3.ZERO, dist =  0.0) -> void :
	cue(kind, dir, dist)
	NetItems.turret_cue(self, kind, dir, dist)




static func attacked(c: Object, by: Object) -> void :
	var t =  c as PropTurret
	if t == null or not is_instance_valid(t) or not Net.authority() or t.has_meta("net_replica"):
		return
	var who =  by as Node3D
	if who == null or not is_instance_valid(who):
		return
	t._attacked(NpcEvents.who(who))


func _attacked(by: Node3D) -> void :
	if by == null or not is_instance_valid(by) or state == S.DEAD or by == self:
		return
	var id =  by.get_instance_id()
	var person =  by is Player or Bodies.driven(by)
	if person and Cheats.is_ignored(by):
		return
	if not person and not (by is TrainingDummy):
		return
	if (person or _allied(by)) and not _foe(by):
		var warned: float = _warned.get(id, - INF)
		if _clock - warned >= GRUDGE_GAP and _clock - warned <= GRUDGE_TIME:
			_hunt(by)
		elif _clock - warned > GRUDGE_TIME:
			_warned[id] = _clock
			if state in ACTIVE and not (state == S.SPIN or state == S.FIRE):
				_glare = by
				_glare_t = _clock + WARN_TIME
				glaring = true
				_cue(Cue.WARN)
		return
	if person or faction != ANY:
		_hunt(by)
	elif state in ACTIVE and target != by and not Bodies.dead(by):
		target = by
		_scan_t = _clock
		_cue(Cue.LOCK)


static func forget(who: Node) -> void :
	if who == null or not who.is_inside_tree():
		return
	var id =  who.get_instance_id()
	for n in who.get_tree().get_nodes_in_group(ModWorld.PROPS):
		var t =  n as PropTurret
		if t == null or t.has_meta("net_replica"):
			continue
		t._hunted.erase(id)
		t._warned.erase(id)
		if t._glare == who:
			t.glaring = false
			t._glare = null
		if t.target == who:
			t.target = null
			t._scan_t = -1.0
			if t.state == S.SPIN or t.state == S.FIRE:
				t._enter(S.COOL)


func _hunt(by: Node3D) -> void :
	_hunted[by.get_instance_id()] = _clock + HUNT_TIME
	glaring = false
	_glare = null
	if state in ACTIVE and target != by and not Bodies.dead(by):
		target = by
		_scan_t = _clock
		_cue(Cue.LOCK)


func _hurt(amount: float) -> void :
	if state == S.DEAD or amount <= 0.0:
		return
	health -= amount
	_yaw_v += randf_range(-150.0, 150.0)
	_pitch_v += 80.0
	if health <= 0.0:
		health = 0.0
		_destroy()


func _zone_mul(point: Vector3) -> float:
	var l =  global_transform.affine_inverse() * point
	return HEAD_MUL if l.y > TurretModel.DISC_Y + 0.05 else BASE_MUL


func take_hit(point: Vector3, dir: Vector3, impulse: float) -> void :
	if has_meta("net_replica"):
		return
	apply_impulse(dir * impulse * PUSH_K, point - global_position)
	_hurt(impulse * _zone_mul(point))


func take_explosion(ex: Explosion) -> void :
	if has_meta("net_replica") or not ex.claim(self):
		return
	ex.throw_body(self)
	if state == S.DEAD:
		return
	var by =  Explosion.blaming
	_hurt(ex.damage(global_position, float(ex.cover(self).k)) * BLAST_MUL)
	if by != null and is_instance_valid(by):
		PropTurret.attacked(self, by)


func _integrate_forces(st: PhysicsDirectBodyState3D) -> void :
	if state == S.DEAD or _age <= SETTLE_T or has_meta("net_replica"):
		return
	var j =  0.0
	for i in st.get_contact_count():
		j += st.get_contact_impulse(i).length()
	var dv =  j / maxf(mass, 0.01)
	if dv > CRASH_DV:
		_hurt.call_deferred((dv - CRASH_DV) * CRASH_MUL)


func _destroy() -> void :
	target = null
	lit = false
	glaring = false
	_glare = null
	_confirm_at = -1.0
	var head_xf =  global_transform * _head_xf()
	_enter(S.DEAD)
	if not Net.authority() or has_meta("net_replica"):
		return
	var wreck =  SpawnCatalog.create(WRECK, self) as RigidBody3D
	if wreck == null:
		return
	wreck.global_transform = head_xf
	var up =  global_basis.y.normalized()
	var side =  Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).limit_length(1.0)
	wreck.linear_velocity = linear_velocity + up * randf_range(3.2, 4.6) + side * 1.4
	wreck.angular_velocity = FXParticles.unit() * randf_range(4.0, 8.0)
	wreck.sleeping = false
	NetItems.spawned(wreck, WRECK, wreck.global_position)


func use(by: Node) -> void :
	if has_meta("net_replica") or state == S.DEAD:
		return
	on = not on
	Sfx.play_point(self, global_position, "ui_toggle", -2.0, "handling", 0.8 if on else 0.6)
	NetItems.sound(self, global_position, "ui_toggle", -2.0, "handling", 0.8 if on else 0.6)
	if on:
		if state == S.OFF:
			_reboot()
		return
	target = null
	lit = false
	glaring = false
	_glare = null
	if state != S.FOLDED and state != S.DOWN and state != S.CARRIED:
		_enter(S.OFF)


func restore(xf: Transform3D) -> void :
	super (xf)
	set_physics_process( not has_meta("net_replica"))
	health = MAX_HP
	on = true
	target = null
	lit = false
	glaring = false
	mast = 1.0
	pitch = PITCH_MIN
	yaw = 0.0
	_yaw_v = 0.0
	_pitch_v = 0.0
	_home = 0.0
	_glare = null
	_confirm_at = -1.0
	_hunted.clear()
	_warned.clear()
	_head.visible = true
	_set_charred(false)
	_dead_t = -1.0
	for cs in _head_shapes:
		cs.disabled = false
	state = S.FOLDED
	_age = 0.0
	_t = 0.0




func net_entity() -> NetEntity:
	return NetTurret.new(self)


func net_flags() -> int:
	return (FLAG_ON if on else 0) | (FLAG_LIT if lit else 0) | (FLAG_GLARE if glaring else 0)


func net_pose(y: float, p: float, m: float) -> void :
	yaw = y
	pitch = p
	mast = m
	_place_shapes()


func net_status(s: int, flags: int, hp: float) -> void :
	on = flags & FLAG_ON != 0
	lit = flags & FLAG_LIT != 0
	glaring = flags & FLAG_GLARE != 0
	health = hp * MAX_HP
	if _first:
		_first = false
		state = s as S
		if s == S.DEAD:
			_wrecked()
		return
	if s != state:
		var old =  state
		state = s as S
		_view(old, s)




func _sound(id: String, at: Vector3, db: float, pitch_k: float, reach =  "tool") -> void :
	Sfx.play_point(self, at, id, db, reach, pitch_k)


func _beep(pitch_k: float, db =  2.0) -> void :
	_sound("ui_hover", _lens.global_position, db, pitch_k)


func _flash(c: Color, t =  0.25) -> void :
	_flash_col = c
	_flash_t = t


func _view(old: int, now: int) -> void :
	_view_t = 0.0
	if now == S.DEAD:
		_wrecked()
	if Net.dedicated or not is_inside_tree() or Net.catching_up():
		return
	match now:
		S.DEPLOY:
			_sound("tool_drag_start", global_position, 4.0, 0.45)
			_dust()
		S.CHECK:
			if old == S.DEPLOY:
				_sound("melee_hit_metal", global_position, 2.0, 0.6)
			elif old == S.OFF:
				_sound("tool_unfreeze", _lens.global_position, -2.0, 0.8)
			_beep(1.4)
		S.IDLE:
			if old == S.CHECK:
				_flash(RED)
				_beep(2.4, 4.0)
		S.FIRE:
			_flash(RED, 0.12)
		S.COOL:
			_sound("tool_freeze", _barrels[1].global_position, 0.0, 0.6)
		S.DOWN, S.CARRIED:
			_sound("tool_freeze", _lens.global_position, 2.0, 0.4)
			_beep(0.55, 4.0)
		S.OFF:
			_sound("tool_freeze", _lens.global_position, 0.0, 0.5)
			_beep(0.5, -2.0)
		S.DEAD:
			_burst()


func cue(kind: int, dir: Vector3, dist: float) -> void :
	if Net.dedicated or not is_inside_tree():
		return
	match kind:
		Cue.SHOT_L, Cue.SHOT_R:
			_shot_fx(kind, dir, dist)
		Cue.LOCK:
			_sound("ui_toggle", _lens.global_position, 3.0, 1.9)
			_flash(RED, 0.1)
		Cue.CONFIRM:
			_flash(GREEN, 0.35)
			_beep(2.2, 0.0)
			_beep2 = 0.12
		Cue.WARN:
			_beep(3.2, 6.0)


func _shot_fx(i: int, dir: Vector3, dist: float) -> void :
	var stats: Dictionary = FPWeapon.STATS[GUN]
	var m =  _barrels[i].global_transform * TurretModel.MUZZLE
	var fx =  WeaponFX.of(self)
	if fx != null:
		if Net.is_client():
			fx.fire_round(m, dir, {}, float(stats.tracer_speed), float(stats.tracer_len), 0.0, 
				float(stats.impulse) / FPWeapon.RIFLE_IMPULSE, FPWeapon.RANGE, dist)
		fx.muzzle_smoke(m, dir, Vector3.ZERO, float(stats.smoke))
		fx.muzzle_sparks(m, dir, Vector3.ZERO, randi_range(0, 3))
		_brass(fx)
	_flashes[i].fire()
	var fire =  str((FPWeapon.SOUNDS.get(GUN, {}) as Dictionary).get("fire", ""))
	if fire != "":
		_sound(fire, m, 0.0, 1.0, "gunshot")
	shots_seen += 1
	_recoil[i] = 0.055
	_kick = 1.0
	_heat = minf(1.0, _heat + 0.13)


func _brass(fx: WeaponFX) -> void :
	var at =  _head.global_transform * TurretModel.EJECT
	var right =  _head.global_basis.x.normalized()
	var basis =  Basis(Quaternion(FXParticles.unit(), randf() * TAU)) * Basis.from_scale(Vector3(0.012, 0.04, 0.012))
	var v =  right * randf_range(1.6, 2.4) + Vector3.UP * randf_range(1.0, 1.6) + FXParticles.unit() * 0.3
	FXParticles.emit(fx.debris, Transform3D(basis, at), v, Color(0.8, 0.6, 0.26), Color(randf_range(1.2, 1.9), 0.0, randf(), 0.0), 
		FXParticles.EMIT)


func _sparks(at: Vector3, n: Vector3, count: int, speed: float) -> void :
	var fx =  WeaponFX.of(self)
	if fx == null:
		return
	for i in count:
		var v =  FXParticles.jitter(n, 0.8) * randf_range(speed * 0.35, speed)
		FXParticles.emit(fx.sparks, Transform3D(Basis.IDENTITY, at), v, Color(1, 1, 1, randf_range(0.6, 1.25)), 
			Color(randf_range(0.15, 0.6), randf_range(0.0012, 0.0024), randf(), 0.0), FXParticles.EMIT)


func _smoke(at: Vector3, dark: float, size: float) -> void :
	var fx =  WeaponFX.of(self)
	if fx == null:
		return
	var g =  lerpf(0.78, 0.13, dark)
	FXParticles.emit(fx.puffs, Transform3D(Basis.IDENTITY, at + FXParticles.unit() * 0.03), 
		Vector3(0.0, randf_range(0.35, 0.7), 0.0) + FXParticles.unit() * 0.08, 
		Color(g, g, g * 0.97, lerpf(0.1, 0.4, dark)), 
		Color(randf_range(1.4, 2.4), 0.03 * size, randf_range(0.1, 0.17) * size, randf()), FXParticles.EMIT)


func _heavy_smoke(at: Vector3) -> void :
	var ex =  ExplosionFX.of(self)
	if ex == null or ex.smoke == null:
		_smoke(at, 1.0, 1.6)
		return
	var g =  randf_range(0.1, 0.18)
	FXParticles.emit(ex.smoke, Transform3D(Basis.IDENTITY, at + FXParticles.unit() * 0.05), 
		Vector3(0.0, randf_range(0.5, 0.9), 0.0) + FXParticles.unit() * 0.12, 
		Color(g, g, g * 0.95, randf_range(0.3, 0.5)), 
		Color(randf_range(2.5, 4.5), 0.14, randf_range(0.22, 0.36), randf()), FXParticles.EMIT)


func _dust() -> void :
	var fx =  WeaponFX.of(self)
	if fx == null:
		return
	var foot =  global_transform * Vector3(0.0, TurretModel.FLOOR + 0.03, 0.0)
	for i in 10:
		var u =  Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
		FXParticles.emit(fx.puffs, Transform3D(Basis.IDENTITY, foot + u * 0.4), u * randf_range(0.6, 1.4) + Vector3(0.0, 0.15, 0.0), 
			Color(0.62, 0.6, 0.56, 0.16), Color(randf_range(0.8, 1.4), 0.03, randf_range(0.12, 0.2), randf()), FXParticles.EMIT)


func _burst() -> void :
	var at =  _head.global_position
	var up =  global_basis.y.normalized()
	_sparks(at, up, 46, 9.0)
	for i in 8:
		_heavy_smoke(at)
	var tool =  ToolFX.of(self)
	if tool != null:
		tool.flash(at, Color(1.0, 0.62, 0.32), 7.0, 5.0, 0.14)
	_sound("veh_glass_shatter", at, -4.0, 1.3, "hit")
	_sound("melee_hit_metal", at, 6.0, 0.5, "hit")
	_sound("veh_crash", at, -2.0, 1.2, "hit")
	_sound("tool_freeze", at, 2.0, 0.35)


func _wrecked() -> void :
	_head.visible = false
	for cs in _head_shapes:
		cs.disabled = true
	_beam.visible = false
	_dot.visible = false
	_set_charred(true)
	_dead_t = 0.0


func _set_charred(v: bool) -> void :
	if _charred == v:
		return
	_charred = v
	_yoke.mesh = TurretModel.yoke_mesh(v)
	for c in get_children():
		var mi =  c as MeshInstance3D
		if mi != null and mi != _dot:
			mi.material_overlay = _char_mat if v else null


func _process(dt: float) -> void :
	if Net.dedicated:
		return
	_present(dt)


func _present(dt: float) -> void :
	_view_t += dt
	_flash_t -= dt
	_kick *= exp( - dt * 14.0)
	for i in 2:
		_recoil[i] = _recoil[i] * exp( - dt * 16.0)
		_flashes[i].tick(dt)
	_heat = maxf(0.0, _heat - dt * (0.6 if state == S.COOL else 0.3))
	if _beep2 >= 0.0:
		_beep2 -= dt
		if _beep2 < 0.0:
			_beep(2.6, 0.0)
	var shake =  0.0
	var roll =  0.0
	match state:
		S.SPIN:
			var k =  clampf(_view_t / SPIN_UP, 0.0, 1.0)
			shake = sin(_view_t * 90.0) * 0.6 * k
			roll = sin(_view_t * 70.0) * 1.5 * k
			_spin_tick -= dt
			if _spin_tick <= 0.0:
				_spin_tick = 0.075
				_sound("ui_slider", _lens.global_position, 0.0, 0.8 + k)
		S.FIRE:
			shake = randf_range(-0.6, 0.6)
		S.CHECK:
			if _view_t >= 0.3 and _view_t - dt < 0.3:
				_beep(1.6)
			if _view_t >= 0.6 and _view_t - dt < 0.6:
				_beep(1.8)
		S.IDLE:
			if not lit and not glaring:
				_pulse_t -= dt
				if _pulse_t <= 0.0:
					_pulse_t = 1.3
					_pulse = 1.0
					_beep(0.9, -6.0)
		S.DOWN, S.CARRIED:
			_spark_t -= dt
			if _spark_t <= 0.0:
				_spark_t = 0.35 if state == S.DOWN else 0.8
				var at =  _head.global_transform * Vector3(randf_range(-0.1, 0.1), 0.17, randf_range(0.0, 0.3))
				_sparks(at, _head.global_basis.y.normalized(), randi_range(6, 12), 3.0)
				if state == S.DOWN:
					_sound("ui_slider", at, -4.0, randf_range(0.5, 0.8))
	_pulse = maxf(0.0, _pulse - dt * 2.5)
	if glaring:
		_glare_beep -= dt
		if _glare_beep <= 0.0:
			_glare_beep = 0.25
			_beep(2.8, 2.0)
	_place_nodes(shake, roll)
	if state != S.DEAD:
		_damage_fx(dt)
		_glow()
		_laser()
	else:
		_wreck_fx(dt)


func _damage_fx(dt: float) -> void :
	if state == S.COOL and _heat > 0.05:
		_smoke_t -= dt
		if _smoke_t <= 0.0:
			_smoke_t = 0.14
			for b in _barrels:
				_smoke(b.global_transform * TurretModel.MUZZLE, 0.0, 0.5 + _heat)
		return
	var hurt =  health / MAX_HP
	if hurt >= SMOKE_HP:
		return
	_smoke_t -= dt
	if _smoke_t <= 0.0:
		var burning =  hurt < BURN_HP
		_smoke_t = 0.12 if burning else 0.28
		var at =  _head.global_transform * TurretModel.SMOKE_AT
		if burning:
			_heavy_smoke(at)
		else:
			_smoke(at, 0.55, 1.0)
		if burning and randf() < 0.18:
			_sparks(at, _head.global_basis.y.normalized(), randi_range(4, 10), 3.5)
			_sound("ui_slider", at, -6.0, randf_range(0.5, 0.75))


func _wreck_fx(dt: float) -> void :
	if _dead_t < 0.0 or _dead_t > WRECK_SMOKE:
		return
	_dead_t += dt
	_smoke_t -= dt
	if _smoke_t > 0.0:
		return
	var k =  1.0 - _dead_t / WRECK_SMOKE
	_smoke_t = lerpf(0.5, 0.12, k)
	var at =  _yaw_node.global_transform * Vector3(0.0, 0.12, 0.0)
	_heavy_smoke(at)
	if _dead_t < WRECK_SPARKS and randf() < 0.35:
		_sparks(_yaw_node.global_transform * Vector3(randf_range(-0.36, 0.36), 0.28, 0.0), global_basis.y.normalized(), 
			randi_range(5, 12), 4.0)
		_sound("ui_slider", at, -5.0, randf_range(0.45, 0.7))


func _glow() -> void :
	var c =  RED
	var e =  0.0
	var led =  Color.BLACK
	var led_e =  0.0
	match state:
		S.DEPLOY:
			c = AMBER
			e = 0.6 + 0.6 * sin(_view_t * 20.0)
			led = AMBER
			led_e = 2.0
		S.CHECK:
			c = AMBER
			e = 3.0
			led = AMBER
			led_e = 3.0
		S.IDLE:
			e = 1.4 + 2.5 * _pulse
			led = GREEN
			led_e = 2.5
		S.TRACK, S.SPIN, S.FIRE, S.COOL:
			e = 6.0
			led = RED
			led_e = 3.0
		S.DOWN, S.CARRIED:
			e = 4.0 if randf() < 0.3 else 0.3
			led = AMBER
			led_e = 3.0 if fmod(_view_t, 0.4) < 0.2 else 0.0
		S.OFF:
			led = RED
			led_e = 1.5 if fmod(_view_t, 2.0) < 0.12 else 0.0
	if glaring:
		e = 8.0 if fmod(_view_t, 0.25) < 0.15 else 2.0
	if _flash_t > 0.0:
		c = _flash_col
		e = 10.0
	_lens_mat.emission = c
	_lens_mat.emission_energy_multiplier = e
	_led_mat.emission = led
	_led_mat.emission_energy_multiplier = led_e


func _laser() -> void :
	var show =  lit and (state in ENGAGED or glaring) and _head.visible
	if not show:
		_beam.visible = false
		_dot.visible = false
		return
	var from =  _lens.global_position
	var dir =  - _head.global_basis.z.normalized()
	var hit =  _ray(from + dir * 0.02, from + dir * RANGE)
	var dist =  RANGE if hit.is_empty() else from.distance_to(hit.position as Vector3)
	var s =  maxf(global_basis.get_scale().x, 0.01)
	var len =  dist / s
	_beam.visible = true
	_beam.position = TurretModel.LENS + Vector3(0.0, 0.0, - len * 0.5)
	_beam.scale = Vector3(1.0, 1.0, len)
	_dot.visible = not hit.is_empty()
	if _dot.visible:
		_dot.global_position = (hit.position as Vector3) - dir * 0.006
