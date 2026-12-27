class_name DollLod
extends RefCounted

enum Tier{NEAR, FAR, CULLED}

const NEAR_RANGE =  23.0
const CULL_RANGE =  70.0
const MARGIN =  4.0
const RANK_EVERY =  0.3
const SLOTS =  1
const THINK =  [0.0, 0.125, 0.3]
const POSE_EVERY =  [1, 2, 4]
const PARK_SPEED =  0.5
const STANCE_CAP =  6

static var ragdolls: Array[Ragdoll] = []
static var _frame =  -1
static var _clock =  0.0
static var _next =  0.0
static var _eyes =  PackedVector3Array()
static var _remote =  PackedVector3Array()


static func on() -> bool:
	return GameSettings.doll_optimize


static func register(r: Ragdoll) -> void :
	if not ragdolls.has(r):
		ragdolls.append(r)


static func unregister(r: Ragdoll) -> void :
	ragdolls.erase(r)


static func tick(tree: SceneTree, dt: float) -> void :
	var f =  Engine.get_physics_frames()
	if f == _frame:
		return
	_frame = f
	_clock += dt
	if _clock < _next:
		return
	_next = _clock + RANK_EVERY
	_eyes = _viewers(tree)
	_rank_npcs()
	_rank_ragdolls()
	_rank_stance()


static func distance(p: Vector3) -> float:
	if _eyes.is_empty():
		return 0.0
	var best =  INF
	for e in _eyes:
		best = minf(best, e.distance_to(p))
	return best


static func remote_near(p: Vector3) -> bool:
	for e in _remote:
		if e.distance_to(p) <= NEAR_RANGE:
			return true
	return false


static func _viewers(tree: SceneTree) -> PackedVector3Array:
	var out =  PackedVector3Array()
	_remote = PackedVector3Array()
	for n in tree.get_nodes_in_group(Explosion.LISTENERS):
		var p =  n as Player
		if p != null and is_instance_valid(p) and p.camera != null:
			out.append(p.camera.global_position)
			if p.role != Player.Role.LOCAL:
				_remote.append(p.camera.global_position)
	var cam =  tree.root.get_camera_3d()
	if cam != null and is_instance_valid(cam):
		out.append(cam.global_position)
	return out


static func _rank_npcs() -> void :
	var list =  []
	for n in Npc.all:
		if is_instance_valid(n):
			list.append([distance(n.global_position), n])
	list.sort_custom( func(a, b): return float(a[0]) < float(b[0]))
	var cap =  GameSettings.detailed_dolls
	for i in list.size():
		var n: Npc = list[i][1]
		if not on():
			n.lod_tier = Tier.NEAR
			continue
		var d: float = list[i][0]
		var was: int = n.lod_tier
		var tier =  Tier.CULLED
		if d <= CULL_RANGE - (MARGIN if was == Tier.CULLED else 0.0):
			tier = Tier.FAR
		if d <= NEAR_RANGE - (0.0 if was == Tier.NEAR else MARGIN):
			tier = Tier.NEAR
		if tier == Tier.NEAR and cap > 0 and i >= cap + (SLOTS if was == Tier.NEAR else 0):
			tier = Tier.FAR
		n.lod_tier = tier


static func _rank_ragdolls() -> void :
	var list =  []
	for r in ragdolls:
		if not is_instance_valid(r) or r.player_owned or not r.is_any_dynamic() or r.asleep:
			if is_instance_valid(r):
				r.parked = false
			continue
		list.append([distance(r.part_position("pelvis")), r])
	list.sort_custom( func(a, b): return float(a[0]) < float(b[0]))
	var cap =  GameSettings.live_dolls
	for i in list.size():
		var r: Ragdoll = list[i][1]
		r.parked = on() and cap > 0 and i >= cap + (0 if r.parked else SLOTS)


static func stance_room(r: Ragdoll) -> bool:
	var n =  0
	for x in ragdolls:
		if x != r and is_instance_valid(x) and x.stance_slot:
			n += 1
	return n < STANCE_CAP


static func _rank_stance() -> void :
	var want: Array[Ragdoll] = []
	for x in ragdolls:
		if not is_instance_valid(x):
			continue
		if x.stance_want:
			want.append(x)
		else:
			x.stance_slot = false
	if want.size() <= STANCE_CAP:
		for x in want:
			x.stance_slot = true
		return
	var far =  {}
	for x in want:
		far[x] = distance(x.part_position("pelvis")) * (0.8 if x.stance_slot else 1.0)
	want.sort_custom( func(a: Ragdoll, b: Ragdoll) -> bool: return float(far[a]) < float(far[b]))
	for i in want.size():
		want[i].stance_slot = i < STANCE_CAP
