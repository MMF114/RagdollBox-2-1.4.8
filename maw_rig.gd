class_name MawRig
extends Node3D

signal stepped(foot: int, at: Vector3, power: float)

const MESH =  "res://resources/model/monster/maw.res"
const SHADER =  "res://resources/model/monster/maw.gdshader"
const SIDES =  ["R", "L"]
const FINGERS =  ["f1", "f2", "f3", "th"]
const CURL_A =  1.15
const CURL_B =  1.25
const THUMB_A =  0.7
const THUMB_B =  0.9
const TILT =  0.3
const LOOK_YAW =  1.25
const LOOK_UP =  0.6
const LOOK_DOWN =  0.9
const JAW_OPEN =  0.62
const JAW_SHUT =  0.5
const HAND_K =  34.0
const HAND_D =  9.0
const HAND_FOLLOW =  0.75
const STEP_T =  Vector2(0.62, 0.36)
const STEP_SPEED =  4.2
const RUN_FROM =  4.0
const RUN_SPAN =  2.5
const RUN_STEP_T =  0.3
const RUN_OVERLAP =  0.3
const LIFT =  Vector2(0.16, 0.34)
const BOB =  0.045
const DROP =  0.07
const SWAY =  0.05
const SETTLE_T =  0.45

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial

var skel: Skeleton3D
var mesh_node: MeshInstance3D
var bone_names: PackedStringArray = []
var parent_of: PackedInt32Array = []
var rest: PackedVector3Array = []
var offs: PackedVector3Array = []
var rots: Array[Quaternion] = []
var glob: Array[Transform3D] = []
var index =  {}
var points =  {}
var scale_k =  1.15

var crouch =  0.0
var lean =  0.0
var twist =  0.0
var bend_side =  0.0
var hip_shift =  Vector3.ZERO
var look =  Vector3.INF
var tilt =  TILT
var nod =  0.0
var jaw =  0.0
var head_push =  Vector3.ZERO
var hand_w: Array[float] = [0.0, 0.0]
var hand_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var hand_fwd: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var hand_up: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT]
var curl: Array[float] = [0.15, 0.15]
var spread: Array[float] = [0.0, 0.0]
var shake =  0.0
var space: PhysicsDirectSpaceState3D
var skip: Array[RID] = []
var planted =  true

var _feet: Array[Dictionary] = []
var _vel =  Vector3.ZERO
var _last_root =  Transform3D.IDENTITY
var _has_root =  false
var _bob =  0.0
var _bob_v =  0.0
var _sway =  0.0
var _last_foot =  1
var _still =  0.0
var _clock =  0.0
var _free_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _free_v: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _free_set =  false
var _look_now =  Vector2.ZERO
var _twitch =  0.0
var _twitch_t =  1.0
var _twitch_to =  0.0
var _head_q =  Quaternion.IDENTITY
var _phase =  0.0
var _seed =  0.0


static func mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = load(MESH) as ArrayMesh
	return _mesh


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER)
	return _mat


func _init() -> void :
	name = "MawRig"
	_seed = randf() * 100.0


func _ready() -> void :
	var m =  mesh()
	var bl: Array = m.get_meta("bones", [])
	points = m.get_meta("points", {})
	skel = Skeleton3D.new()
	skel.name = "Skeleton3D"
	add_child(skel)
	var skin =  Skin.new()
	for b: Dictionary in bl:
		var i =  bone_names.size()
		var nm =  str(b.name)
		bone_names.append(nm)
		index[nm] = i
		var p: Array = b.pos
		rest.append(Vector3(p[0], p[1], p[2]))
		var par =  str(b.parent)
		parent_of.append(int(index.get(par, -1)))
		skel.add_bone(nm)
		skin.add_named_bind(nm, Transform3D(Basis.IDENTITY, rest[i]).affine_inverse())
	for i in bone_names.size():
		var par =  parent_of[i]
		var o =  rest[i] - (rest[par] if par >= 0 else Vector3.ZERO)
		offs.append(o)
		if par >= 0:
			skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, o))
		skel.set_bone_pose_position(i, o)
		rots.append(Quaternion.IDENTITY)
		glob.append(Transform3D(Basis.IDENTITY, rest[i]))
	mesh_node = MeshInstance3D.new()
	mesh_node.name = "Body"
	mesh_node.mesh = m
	mesh_node.skin = skin
	mesh_node.set_surface_override_material(0, material())
	skel.add_child(mesh_node)
	mesh_node.skeleton = NodePath("..")
	scale_k = float(rest[index["hips"]].y) / 1.2
	for f in 2:
		_feet.append({"at": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": -1.0, "yaw": 0.0, 
			"set": false, "len": 0.5, "lift": 0.2})


func bone(nm: String) -> int:
	return int(index.get(nm, -1))


func point(nm: String) -> Vector3:
	var p: Array = points.get(nm, [0.0, 0.0, 0.0])
	return Vector3(p[0], p[1], p[2])


func bone_world(nm: String) -> Transform3D:
	return global_transform * glob[bone(nm)]


func palm_world(side: int) -> Transform3D:
	var h =  bone("hand_" + SIDES[side])
	var g =  glob[h]
	var p =  point("palm_" + SIDES[side])
	return global_transform * Transform3D(g.basis, g * (p - rest[h]))


func hand_frame(side: int) -> Transform3D:
	var sd: String = SIDES[side]
	var sx =  1.0 if side == 0 else -1.0
	var h =  bone("hand_" + sd)
	var g =  global_transform * glob[h]
	var f =  (g.basis * (rest[bone("f2a_" + sd)] - rest[h])).normalized()
	var n =  (g.basis * Vector3( - sx, 0.0, 0.0)).normalized()
	n = (n - f * n.dot(f)).normalized()
	return Transform3D(Basis(f, n, f.cross(n)), g * (point("palm_" + sd) - rest[h]))


func mouth_world() -> Vector3:
	var h =  bone("head")
	return global_transform * (glob[h] * (point("mouth") - rest[h]))


func head_world() -> Vector3:
	var h =  bone("head")
	return global_transform * (glob[h] * (point("head_center") - rest[h]))


func snap_feet(root: Transform3D) -> void :
	for f in 2:
		var home =  _home(root, f)
		_feet[f].at = _ground(home)
		_feet[f].t = -1.0
		_feet[f].yaw = root.basis.get_euler().y
		_feet[f].set = true
	_last_root = root
	_has_root = true


func tick(dt: float) -> void :
	if dt <= 0.0 or skel == null:
		return
	_clock += dt
	var root =  global_transform
	if not _has_root:
		snap_feet(root)
	var mv =  (root.origin - _last_root.origin) / dt
	mv.y = 0.0
	if mv.length() > 30.0:
		snap_feet(root)
		mv = Vector3.ZERO
	_last_root = root
	_vel = _vel.lerp(mv, 1.0 - exp(-8.0 * dt))
	_gait(dt, root)
	_pose(dt, root)
	for i in bone_names.size():
		skel.set_bone_pose_rotation(i, rots[i])
	skel.set_bone_pose_position(bone("hips"), offs[bone("hips")] + _hips_off)
	skel.set_bone_pose_position(bone("head"), offs[bone("head")] + head_push)


var _hips_off =  Vector3.ZERO


func _home(root: Transform3D, f: int) -> Vector3:
	var r =  rest[bone("foot_" + SIDES[f])]
	return root * Vector3(r.x, 0.0, r.z)


func _ground(p: Vector3) -> Vector3:
	if space == null:
		return Vector3(p.x, global_position.y, p.z)
	var q =  PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 2.0, 1)
	var ex =  skip.duplicate()
	for _i in 4:
		q.exclude = ex
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return Vector3(p.x, global_position.y, p.z)
		var c: Object = hit.collider
		if c is RigidBody3D and not (c as RigidBody3D).freeze:
			ex.append(hit.rid)
			continue
		return hit.position
	return Vector3(p.x, global_position.y, p.z)


func run_k() -> float:
	return clampf((_vel.length() / maxf(global_basis.get_scale().x, 0.01) - RUN_FROM) / RUN_SPAN, 0.0, 1.0)


func _start_step(f: int, root: Transform3D, step_t: float, k: float, yaw: float, ahead: float) -> void :
	var ft: Dictionary = _feet[f]
	ft.from = ft.at
	ft.to = _ground(_home(root, f) + _vel * step_t * ahead)
	ft.t = 0.0
	ft.len = step_t
	ft.ahead = ahead
	ft.lift = lerpf(LIFT.x, LIFT.y, k) * scale_k * (1.0 + 0.4 * run_k())
	ft.yaw0 = ft.yaw
	ft.yaw1 = yaw
	_last_foot = f
	_still = 0.0


func _gait(dt: float, root: Transform3D) -> void :
	var spd =  _vel.length()
	var k =  clampf((spd - 0.4) / STEP_SPEED, 0.0, 1.0)
	var r =  run_k()
	var step_t =  lerpf(lerpf(STEP_T.x, STEP_T.y, k), RUN_STEP_T, r)
	var o =  RUN_OVERLAP * r
	var ahead =  1.5 - o
	var swinging =  -1
	for f in 2:
		if float(_feet[f].t) >= 0.0:
			swinging = f
	if not planted:
		for f in 2:
			_feet[f].at = _home(root, f) + Vector3.DOWN * 0.0
			_feet[f].t = -1.0
		return
	_still = _still + dt if spd < 0.15 else 0.0
	var yaw =  root.basis.get_euler().y
	if swinging < 0:
		var best =  -1
		var best_d =  0.0
		for f in 2:
			var pred =  _home(root, f) + _vel * step_t * 0.6
			var d =  Vector2(_feet[f].at.x - pred.x, _feet[f].at.z - pred.z).length()
			var turn =  absf(angle_difference(float(_feet[f].yaw), yaw))
			var need =  maxf(0.1 * scale_k, spd * step_t * 0.85)
			if spd < 0.2:
				need = 0.14 * scale_k
			var want =  d > need or turn > 0.6 or (_still > SETTLE_T and (d > 0.06 * scale_k or turn > 0.25))
			if not want:
				continue
			var score =  d + turn * 0.3 + (0.05 if f != _last_foot else 0.0)
			if score > best_d:
				best_d = score
				best = f
		if best >= 0:
			_start_step(best, root, step_t, k, yaw, ahead)
			swinging = best
	elif o > 0.0 and float(_feet[swinging].t) >= 1.0 - o and float(_feet[1 - swinging].t) < 0.0:
		_start_step(1 - swinging, root, step_t, k, yaw, ahead)
	for f in 2:
		var ft: Dictionary = _feet[f]
		if float(ft.t) < 0.0:
			continue
		ft.t = float(ft.t) + dt / float(ft.len)
		var t =  minf(float(ft.t), 1.0)
		var target =  _home(root, f) + _vel * float(ft.len) * (float(ft.get("ahead", 1.5)) - t)
		if t < 0.7:
			ft.to = (ft.to as Vector3).lerp(_ground(target), 1.0 - exp(-10.0 * dt))
		var e =  t * t * (3.0 - 2.0 * t)
		var p =  (ft.from as Vector3).lerp(ft.to, e)
		p.y += float(ft.lift) * sin(PI * t) * (1.0 - 0.3 * t)
		ft.at = p
		ft.yaw = lerp_angle(float(ft.get("yaw0", yaw)), float(ft.get("yaw1", yaw)), e)
		_phase = (0.5 * t) + (0.5 if f == 1 else 0.0)
		if t >= 1.0:
			ft.t = -1.0
			ft.at = ft.to
			var pw =  clampf(0.35 + spd / 5.0, 0.3, 1.2)
			_bob_v -= DROP * 9.0 * pw
			stepped.emit(f, ft.to, pw)


func _pose(dt: float, root: Transform3D) -> void :
	var inv =  root.affine_inverse()
	var spd =  _vel.length()
	var k =  clampf(spd / STEP_SPEED, 0.0, 1.0)
	_bob_v += ( - _bob * 90.0 - _bob_v * 11.0) * dt
	_bob += _bob_v * dt
	var swing_t =  -1.0
	var swing_f =  -1
	for f in 2:
		if float(_feet[f].t) >= 0.0:
			swing_t = float(_feet[f].t)
			swing_f = f
	var lift =  0.0
	if swing_t >= 0.0:
		lift = sin(PI * clampf(swing_t, 0.0, 1.0)) * BOB * (0.4 + k) * scale_k
		var want =  (SWAY if swing_f == 1 else - SWAY) * scale_k * (1.0 - 0.5 * k)
		_sway = lerpf(_sway, want, 1.0 - exp(-6.0 * dt))
	else:
		_sway = lerpf(_sway, 0.0, 1.0 - exp(-3.0 * dt))
	var breath =  sin(_clock * 1.7 + _seed) * 0.5 + 0.5
	var rk =  run_k()
	var fwd_lean =  lean + k * 0.22 + rk * 0.3
	var drop =  crouch * 0.62 * scale_k
	_hips_off = Vector3(_sway + bend_side * 0.1, lift + _bob - drop - k * 0.06 * scale_k, - fwd_lean * 0.18 * scale_k) + hip_shift
	var vlocal =  inv.basis * _vel
	var sidelean =  clampf( - vlocal.x * 0.04, -0.12, 0.12)
	var hq =  Quaternion(Vector3.RIGHT, - fwd_lean * 0.35 + crouch * 0.25) * Quaternion(Vector3.FORWARD, sidelean + _sway * 0.8 + bend_side * 0.3)
	_set_local("root", Quaternion.IDENTITY)
	_set_local("hips", hq)
	var tw =  twist
	_set_local("spine", Quaternion(Vector3.UP, tw * 0.35) * Quaternion(Vector3.RIGHT, - fwd_lean * 0.35 - crouch * 0.1)
		* Quaternion(Vector3.FORWARD, - _sway * 0.6 + bend_side * 0.3))
	_set_local("chest", Quaternion(Vector3.UP, tw * 0.45) * Quaternion(Vector3.RIGHT, - fwd_lean * 0.3 - breath * 0.025 - crouch * 0.15)
		* Quaternion(Vector3.FORWARD, - _sway * 0.4 + bend_side * 0.2))
	_head(dt, root)
	_set_local("jaw", Quaternion(Vector3.RIGHT, - jaw * (JAW_OPEN if jaw >= 0.0 else JAW_SHUT)))
	for s in 2:
		_arm(s, dt, root)
	_free_set = true
	for f in 2:
		_leg(f, root)
	for s in 2:
		_fingers(s)


func _set_local(nm: String, q: Quaternion) -> void :
	var i =  bone(nm)
	rots[i] = q
	var par =  parent_of[i]
	var o =  offs[i]
	if nm == "hips":
		o += _hips_off
	elif nm == "head":
		o += head_push
	glob[i] = (glob[par] if par >= 0 else Transform3D.IDENTITY) * Transform3D(Basis(q), o)


func _set_global(nm: String, q: Quaternion) -> void :
	var i =  bone(nm)
	var par =  parent_of[i]
	var pq =  glob[par].basis.get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	_set_local(nm, (pq.inverse() * q).normalized())


static func frame(a: Vector3, b: Vector3) -> Basis:
	var x =  a.normalized()
	var y =  b - x * b.dot(x)
	if y.length_squared() < 1e-08:
		y = x.cross(Vector3.FORWARD if absf(x.y) > 0.9 else Vector3.UP)
	y = y.normalized()
	return Basis(x, y, x.cross(y))


static func swing(a_rest: Vector3, b_rest: Vector3, a: Vector3, b: Vector3) -> Quaternion:
	return (frame(a, b) * frame(a_rest, b_rest).inverse()).get_rotation_quaternion()


func _head(dt: float, root: Transform3D) -> void :
	var inv =  root.affine_inverse()
	var neck_i =  bone("neck")
	var chest_q =  glob[bone("chest")].basis.get_rotation_quaternion()
	var want =  Vector2.ZERO
	if look != Vector3.INF:
		var neck_p =  glob[bone("chest")] * offs[neck_i]
		var d =  chest_q.inverse() * ((inv * look) - (neck_p + Vector3.UP * 0.5 * scale_k))
		var yaw =  atan2( - d.x, - d.z)
		var pitch =  atan2(d.y, Vector2(d.x, d.z).length())
		want = Vector2(clampf(yaw, - LOOK_YAW, LOOK_YAW), clampf(pitch, - LOOK_DOWN, LOOK_UP))
	_look_now = _look_now.lerp(want, 1.0 - exp(-4.5 * dt))
	_twitch_t -= dt
	if _twitch_t <= 0.0:
		_twitch_t = randf_range(1.2, 4.5)
		_twitch_to = randf_range(-0.22, 0.22) if randf() < 0.6 else 0.0
	_twitch = lerpf(_twitch, _twitch_to, 1.0 - exp(-18.0 * dt))
	var jit =  Vector3.ZERO
	if shake > 0.0:
		jit = Vector3(sin(_clock * 53.0), sin(_clock * 61.0 + 1.3), sin(_clock * 47.0 + 2.1)) * shake * 0.05
	var y =  _look_now.x
	var p =  _look_now.y + nod
	_set_local("neck", Quaternion(Vector3.UP, y * 0.4) * Quaternion(Vector3.RIGHT, p * 0.4 + jit.x))
	var roll =  tilt + _twitch + jit.z
	var hq =  Quaternion(Vector3.UP, y * 0.6 + jit.y) * Quaternion(Vector3.RIGHT, p * 0.6) * Quaternion(Vector3.BACK, roll)
	_set_local("head", hq)


func _arm(s: int, dt: float, root: Transform3D) -> void :
	var sd: String = SIDES[s]
	var sx =  1.0 if s == 0 else -1.0
	var inv =  root.affine_inverse()
	var ci =  bone("clav_" + sd)
	var ui =  bone("uarm_" + sd)
	var fi =  bone("farm_" + sd)
	var hi =  bone("hand_" + sd)
	var w =  hand_w[s]
	var reach_up =  0.0
	if w > 0.0:
		var tgt =  inv * hand_at[s]
		reach_up = clampf((tgt.y - rest[ui].y) / (0.9 * scale_k), -0.3, 1.0) * w
	_set_local("clav_" + sd, Quaternion(Vector3.FORWARD, - sx * reach_up * 0.22) * Quaternion(Vector3.UP, sx * reach_up * 0.1))
	var rest_f =  (rest[bone("f2a_" + sd)] - rest[hi]).normalized()
	var rest_n =  Vector3( - sx, 0.0, 0.0)
	var palm_rest =  point("palm_" + sd)
	var chest_b =  glob[bone("chest")].basis
	var spd =  _vel.length()
	var k =  clampf(spd / STEP_SPEED, 0.0, 1.0)
	var opp_t =  -1.0
	var leg =  1 - s
	if float(_feet[leg].t) >= 0.0:
		opp_t = float(_feet[leg].t)
	elif float(_feet[s].t) >= 0.0:
		opp_t = 1.0 - float(_feet[s].t)
	var sw =  0.0
	if opp_t >= 0.0:
		sw = cos(PI * opp_t)
	var rk =  run_k()
	var amp =  (0.08 + 0.32 * k + 0.25 * rk) * scale_k
	var sh0 =  glob[ui].origin
	var free_local =  sh0 + (palm_rest - rest[ui]) + Vector3(sx * (0.05 * k + 0.08 * rk), 0.04 * k + 0.22 * rk, sw * amp - 0.12 * rk * scale_k)
	free_local.y = maxf(free_local.y, 0.15 * scale_k)
	var free_world =  root * free_local
	if not _free_set:
		_free_at[s] = free_world
		_free_v[s] = Vector3.ZERO
	var acc =  (free_world - _free_at[s]) * HAND_K + (_vel * HAND_FOLLOW - _free_v[s]) * HAND_D
	_free_v[s] += acc * dt
	_free_at[s] += _free_v[s] * dt
	var fl =  inv * _free_at[s]
	var free_f =  (rest_f + Vector3(0, 0, - sw * 0.35 * k)).normalized()
	var free_n =  rest_n
	var palm =  fl
	var ff =  free_f
	var fn =  free_n
	if w > 0.0:
		var tgt =  inv * hand_at[s]
		var tf =  inv.basis * hand_fwd[s]
		var tn =  inv.basis * hand_up[s]
		if shake > 0.0:
			tgt += Vector3(sin(_clock * 41.0 + s), sin(_clock * 57.0 + 2.0 * s), sin(_clock * 37.0 + 3.0 * s)) * shake * 0.015 * scale_k
		palm = fl.lerp(tgt, w)
		ff = free_f.slerp(tf.normalized(), w) if free_f.dot(tf.normalized()) > -0.99 else tf
		fn = free_n.slerp(tn.normalized(), w) if free_n.dot(tn.normalized()) > -0.99 else tn
	var hq =  swing(rest_f, rest_n, ff, fn)
	var wrist =  palm - Basis(hq) * (palm_rest - rest[hi])
	var sh =  glob[ui].origin
	var l1 =  (rest[fi] - rest[ui]).length()
	var l2 =  (rest[hi] - rest[fi]).length()
	var pole =  chest_b * Vector3(sx * 0.55, -0.35, 0.75).normalized()
	var elbow =  _two_bone(sh, wrist, l1, l2, pole)
	var rest_pole =  _rest_pole(rest[ui], rest[fi], rest[hi])
	var cur_pole =  (elbow - (sh + (wrist - sh).normalized() * (elbow - sh).dot((wrist - sh).normalized()))).normalized()
	if cur_pole.length_squared() < 0.5:
		cur_pole = pole
	_set_global("uarm_" + sd, swing(rest[fi] - rest[ui], rest_pole, elbow - sh, cur_pole))
	var el =  glob[ui] * offs[fi]
	_set_global("farm_" + sd, swing(rest[hi] - rest[fi], rest_pole, wrist - el, cur_pole))
	_set_global("hand_" + sd, hq)


func _free_reset() -> void :
	_free_set = false


static func _rest_pole(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var d =  (c - a).normalized()
	var p =  b - (a + d * (b - a).dot(d))
	return p.normalized() if p.length_squared() > 1e-08 else Vector3.BACK


static func _two_bone(a: Vector3, c: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var ac =  c - a
	var d =  clampf(ac.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir =  ac.normalized() if ac.length_squared() > 1e-08 else Vector3.DOWN
	var x =  (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h =  sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pp =  pole - dir * pole.dot(dir)
	if pp.length_squared() < 1e-08:
		pp = dir.cross(Vector3.RIGHT)
	return a + dir * x + pp.normalized() * h


func _leg(f: int, root: Transform3D) -> void :
	var sd: String = SIDES[f]
	var sx =  1.0 if f == 0 else -1.0
	var inv =  root.affine_inverse()
	var ti =  bone("thigh_" + sd)
	var si =  bone("shin_" + sd)
	var fi =  bone("foot_" + sd)
	_set_local("thigh_" + sd, Quaternion.IDENTITY)
	var hip =  glob[ti].origin
	var ft: Dictionary = _feet[f]
	var ank_rest =  rest[fi]
	var foot_world: Vector3 = ft.at
	var yaw_rel =  angle_difference(root.basis.get_euler().y, float(ft.yaw))
	var t =  float(ft.t)
	var pitch =  0.0
	if t >= 0.0:
		pitch = -0.3 * sin(PI * t / 0.4) if t < 0.4 else 0.22 * sin(PI * (minf(t, 1.0) - 0.4) / 0.6)
	var fq =  Quaternion(Vector3.UP, yaw_rel) * Quaternion(Vector3.RIGHT, pitch)
	var sole =  inv * foot_world
	var ankle =  sole + Vector3(0.0, ank_rest.y, 0.0)
	var l1 =  (rest[si] - rest[ti]).length()
	var l2 =  (rest[fi] - rest[si]).length()
	var pole =  Basis(Quaternion(Vector3.UP, yaw_rel * 0.5)) * Vector3(sx * 0.2, 0.0, -1.0).normalized()
	var knee =  _two_bone(hip, ankle, l1, l2, pole)
	var rest_pole =  _rest_pole(rest[ti], rest[si], rest[fi])
	var dir =  (ankle - hip).normalized()
	var cur_pole =  (knee - (hip + dir * (knee - hip).dot(dir))).normalized()
	if cur_pole.length_squared() < 0.5:
		cur_pole = pole
	_set_global("thigh_" + sd, swing(rest[si] - rest[ti], rest_pole, knee - hip, cur_pole))
	var kn =  glob[ti] * offs[si]
	_set_global("shin_" + sd, swing(rest[fi] - rest[si], rest_pole, ankle - kn, cur_pole))
	_set_global("foot_" + sd, fq)


func _fingers(s: int) -> void :
	var sd: String = SIDES[s]
	var sx =  1.0 if s == 0 else -1.0
	var n =  Vector3( - sx, 0.0, 0.0)
	var c =  clampf(curl[s], -0.3, 1.0)
	for f: String in FINGERS:
		var a =  bone(f + "a_" + sd)
		var b =  bone(f + "b_" + sd)
		var d1 =  (rest[b] - rest[a]).normalized()
		var axis =  d1.cross(n).normalized()
		var thumb =  f == "th"
		var sp =  spread[s] * (0.25 if f == "f1" else (-0.25 if f == "f3" else (0.35 if thumb else 0.0)))
		var ka =  (THUMB_A if thumb else CURL_A) * c
		var kb =  (THUMB_B if thumb else CURL_B) * maxf(c, 0.0)
		_set_local(f + "a_" + sd, Quaternion(axis, ka) * Quaternion(n, sp * sx))
		_set_local(f + "b_" + sd, Quaternion(axis, kb))
