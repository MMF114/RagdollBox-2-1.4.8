class_name ZombieGrapple
extends Node

enum Phase{LOOP, ESCAPE, STOP}
enum Ev{START, PRESS, ESCAPE, STOP}

const NODE_NAME =  "ZombieGrapple"
const LOOP =  "zgrab_loop"
const PUSH =  "zgrab_push"
const ESCAPE =  "zgrab_escape"
const FADE_IN =  0.22
const FADE_OUT =  0.3
const TO_ESCAPE =  0.1
const PUSH_PROGRESS =  0.8
const PUSH_PULSE =  0.55
const PULSE_TAU =  0.28
const PUSH_TAU =  0.07
const V_LOCK =  0.4
const V_FADE =  Vector2(0.42, 0.75)
const Z_FADE =  Vector2(0.8, 1.0)
const ALIGN_OFF =  Vector2(0.2, 0.4)
const LOOK =  Vector3(0.0, 1.52, 0.36)
const LOOK_FOLLOW =  0.25
const BITE_ALONG =  0.85
const ESCAPE_SPEED =  4.0
const CLOSE_TO =  0.85
const CLOSE_SPEED =  1.2


class Pair:
	var zombie: Node3D
	var victim: Node3D
	var phase =  Phase.LOOP
	var t =  0.0
	var e =  0.0
	var w =  0.0
	var pulse =  0.0
	var push =  0.0
	var progress =  0.0
	var bitten =  -1
	var start =  Transform3D()
	var follow =  {}
	var clips =  {}

	func other(n: Node) -> Node3D:
		return victim if n == zombie else zombie


static var current: ZombieGrapple
static var started =  0
static var bites =  0
static var escapes =  0

var _pairs: Array = []


static func ensure(from: Node) -> ZombieGrapple:
	if is_instance_valid(current):
		return current
	if from == null or not from.is_inside_tree():
		return null
	var scene =  from.get_tree().current_scene
	if scene == null:
		scene = from.get_tree().root
	var n =  ZombieGrapple.new()
	n.name = NODE_NAME
	scene.add_child(n)
	current = n
	return n


static func avatar_of(n: Node) -> PlayerAvatar:
	if n is Player:
		return (n as Player).avatar
	if n is TrainingDummy:
		return (n as TrainingDummy).avatar
	return null


static func of(n: Node) -> Pair:
	if not is_instance_valid(current) or n == null:
		return null
	for p in current._pairs:
		var pr =  p as Pair
		if pr.zombie == n or pr.victim == n:
			return pr
	return null


static func start(z: Node3D, v: Node3D) -> bool:
	if z == null or v == null or not is_instance_valid(z) or not is_instance_valid(v) or FpsRules.on:
		return false
	var za =  avatar_of(z)
	var va =  avatar_of(v)
	if za == null or va == null or za.grapple_pose == null or va.grapple_pose == null or za.anim == null or va.anim == null:
		return false
	var clips =  {}
	for nm in [LOOP, PUSH, ESCAPE]:
		var zc =  za.anim.get_animation(nm + "_z") if za.anim.has_animation(nm + "_z") else null
		var vc =  va.anim.get_animation(nm + "_v") if va.anim.has_animation(nm + "_v") else null
		if zc == null or vc == null:
			return false
		clips[nm + "_z"] = zc
		clips[nm + "_v"] = vc
	var me =  ensure(z)
	if me == null:
		return false
	for n in [z, v]:
		var old =  of(n)
		if old != null:
			me._remove(old)
	var p =  Pair.new()
	p.zombie = z
	p.victim = v
	p.clips = clips
	for n in [z, v]:
		var rd =  Bodies.ragdoll_of(n)
		if rd != null:
			p.follow[rd] = rd.follow_modifiers
			rd.follow_modifiers = true
			rd.pause_stance(p, true)
	me._pairs.append(p)
	started += 1
	me._send(Ev.START, p)
	return true


static func press(v: Node3D, progress: float) -> void :
	var p =  of(v)
	if p == null or p.phase != Phase.LOOP:
		return
	p.pulse = 1.0
	p.progress = progress
	current._send(Ev.PRESS, p)


static func pulse(v: Node3D) -> void :
	var p =  of(v)
	if p != null and p.phase == Phase.LOOP:
		p.pulse = 1.0


static func escape(z: Node3D, v: Node3D) -> void :
	var p =  of(v)
	if p == null or p.zombie != z or p.phase != Phase.LOOP:
		return
	p.phase = Phase.ESCAPE
	p.e = 0.0
	var za =  avatar_of(z)
	p.start = za.skeleton.global_transform.orthonormalized() if za != null and za.skeleton != null else z.global_transform
	escapes += 1
	current._send(Ev.ESCAPE, p)


static func stop(z: Node3D, v: Node3D) -> void :
	var p =  of(v)
	if p == null or p.zombie != z or p.phase != Phase.LOOP:
		return
	p.phase = Phase.STOP
	current._send(Ev.STOP, p)


static func busy(n: Node) -> bool:
	var p =  of(n)
	if p == null:
		return false
	match p.phase:
		Phase.LOOP:
			return true
		Phase.ESCAPE:
			return p.e < (V_FADE.y if n == p.victim else Z_FADE.x)
	return false


static func locks(n: Node) -> bool:
	var p =  of(n)
	if p == null:
		return false
	if p.phase == Phase.LOOP:
		return true
	if p.phase == Phase.ESCAPE:
		return p.e < (V_LOCK if n == p.victim else Z_FADE.x)
	return false


static func drives(n: Node) -> bool:
	var p =  of(n)
	if p == null or n != p.zombie:
		return p != null and p.phase == Phase.ESCAPE and p.e < V_LOCK
	return p.phase == Phase.LOOP or (p.phase == Phase.ESCAPE and p.e < Z_FADE.x)


static func move_for(n: Node3D, dt: float) -> Vector3:
	var p =  of(n)
	if p == null or n != p.zombie:
		return Vector3.ZERO
	if p.phase == Phase.LOOP:
		if not is_instance_valid(p.victim):
			return Vector3.ZERO
		var to =  Bodies.feet(p.victim) - n.global_position
		to.y = 0.0
		var d =  to.length()
		if d <= CLOSE_TO or d < 0.01:
			return Vector3.ZERO
		return to / d * minf(CLOSE_SPEED, (d - CLOSE_TO) * 3.0)
	if p.phase != Phase.ESCAPE:
		return Vector3.ZERO
	var za =  avatar_of(n)
	var travel: PackedFloat32Array = (p.clips[ESCAPE + "_z"] as Animation).get_meta("travel", PackedFloat32Array())
	if travel.is_empty() or za == null:
		return Vector3.ZERO
	var fwd =  p.start.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var ahead =  p.e + dt
	var k =  clampi(int(ahead * 30.0), 0, travel.size() - 1)
	var k2 =  mini(k + 1, travel.size() - 1)
	var f =  clampf(ahead * 30.0 - k, 0.0, 1.0)
	var want =  p.start.origin + fwd * lerpf(travel[k], travel[k2], f)
	var at =  za.skeleton.global_transform.origin
	var v =  (want - at) / maxf(dt, 0.0001)
	v.y = 0.0
	return v.limit_length(ESCAPE_SPEED)


static func face_for(n: Node3D) -> Vector3:
	var p =  of(n)
	if p == null:
		return Vector3.INF
	if n == p.zombie and p.phase == Phase.ESCAPE:
		var fwd =  p.start.basis.z
		fwd.y = 0.0
		return n.global_position + fwd.normalized() * 10.0
	var o =  p.other(n)
	return o.global_position if is_instance_valid(o) else Vector3.INF


static func look_point(v: Node3D) -> Vector3:
	var p =  of(v)
	if p == null or v != p.victim or p.phase != Phase.LOOP:
		return Vector3.INF
	var za =  avatar_of(p.zombie)
	if za == null or za.skeleton == null:
		return Vector3.INF
	var sk =  za.skeleton
	var fixed =  sk.global_transform * LOOK
	var head =  sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_Head")).origin
	return fixed.lerp(head + Vector3.UP * 0.12, LOOK_FOLLOW)


func _enter_tree() -> void :
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null


func _remove(p: Pair) -> void :
	for n in [p.zombie, p.victim]:
		if is_instance_valid(n):
			var av =  avatar_of(n)
			if av != null and av.grapple_pose != null:
				av.grapple_pose.clear()
	for rd in p.follow:
		if is_instance_valid(rd):
			(rd as Ragdoll).follow_modifiers = bool(p.follow[rd])
			(rd as Ragdoll).pause_stance(p, false)
	_pairs.erase(p)


static func _upright(n: Node) -> bool:
	if not is_instance_valid(n) or Bodies.dead(n):
		return false
	if n is Player:
		return not (n as Player).is_down()
	if n is TrainingDummy:
		return not (n as TrainingDummy).is_down()
	return false


func _process(dt: float) -> void :
	for p in _pairs.duplicate():
		_tick(p as Pair, dt)


func _tick(p: Pair, dt: float) -> void :
	if not is_instance_valid(p.zombie) or not is_instance_valid(p.victim):
		_remove(p)
		return
	var zup =  _upright(p.zombie)
	var vup =  _upright(p.victim)
	if not zup or not vup:
		if p.phase == Phase.LOOP and Net.authority():
			ZombieHold.release(p.victim, false)
			ZombieHold.last_end = "zombie down" if not zup else "victim down"
		var za0 =  avatar_of(p.zombie)
		var va0 =  avatar_of(p.victim)
		if not zup and za0 != null:
			za0.grapple_pose.clear()
		if not vup and va0 != null:
			va0.grapple_pose.clear()
		if p.phase == Phase.LOOP or ( not zup and not vup):
			_remove(p)
			return
	var loop_z: Animation = p.clips[LOOP + "_z"]
	var esc_z: Animation = p.clips[ESCAPE + "_z"]
	var esc_v: Animation = p.clips[ESCAPE + "_v"]
	p.pulse *= exp( - dt / PULSE_TAU)
	var want_push =  clampf(p.progress * PUSH_PROGRESS + p.pulse * PUSH_PULSE, 0.0, 1.0)
	p.push += (want_push - p.push) * (1.0 - exp( - dt / PUSH_TAU))
	var wz =  1.0
	var wv =  1.0
	var ew =  0.0
	var align =  1.0
	var back =  0.0
	match p.phase:
		Phase.LOOP:
			p.t += dt
			p.w = minf(1.0, p.w + dt / FADE_IN)
			wz = p.w
			wv = p.w
			_bite_check(p, loop_z)
		Phase.ESCAPE:
			p.e += dt
			ew = smoothstep(0.0, TO_ESCAPE, p.e)
			wz = p.w * (1.0 - smoothstep(Z_FADE.x, Z_FADE.y, p.e))
			wv = p.w * (1.0 - smoothstep(V_FADE.x, V_FADE.y, p.e))
			align = 1.0 - smoothstep(ALIGN_OFF.x, ALIGN_OFF.y, p.e)
			back = _travel(esc_z, p.e)
			if p.e >= esc_z.length:
				_remove(p)
				return
		Phase.STOP:
			p.w = maxf(0.0, p.w - dt / FADE_OUT)
			wz = p.w
			wv = p.w
			if p.w <= 0.0:
				_remove(p)
				return
	var za =  avatar_of(p.zombie)
	var va =  avatar_of(p.victim)
	var pv =  p.victim as Player
	var fp =  pv != null and pv.role == Player.Role.LOCAL and pv.real_fp
	_drive(za.grapple_pose, va.skeleton, [p.clips[LOOP + "_z"], p.clips[PUSH + "_z"], esc_z], p, wz if zup else 0.0, ew, align, back, false, esc_z)
	_drive(va.grapple_pose, za.skeleton, [p.clips[LOOP + "_v"], p.clips[PUSH + "_v"], esc_v], p, wv if vup else 0.0, ew, align, back, fp, esc_z)
	if za.face != null:
		var gl: PackedFloat32Array = loop_z.get_meta("gape", PackedFloat32Array())
		var ge: PackedFloat32Array = esc_z.get_meta("gape", PackedFloat32Array())
		var g =  lerpf(_sample(gl, fposmod(p.t, loop_z.length)), _sample(ge, p.e), ew)
		za.face.snap = clampf(g, 0.0, 1.0) * wz


func _drive(gp: GrapplePose, partner: Skeleton3D, clips: Array, p: Pair, w: float, ew: float, align: float, back: float, keep_head: bool, esc_z: Animation) -> void :
	var gap =  float(esc_z.get_meta("gap", 0.7))
	gp.weight = w
	gp.partner = partner
	gp.gap = gap
	gp.back = back
	gp.align = align
	gp.keep_head = keep_head
	gp.layers = [[clips[0], p.t, 1.0], [clips[1], p.t, p.push], [clips[2], p.e, ew]]


static func _travel(esc: Animation, e: float) -> float:
	return _sample(esc.get_meta("travel", PackedFloat32Array()), e)


static func _sample(arr: PackedFloat32Array, t: float) -> float:
	if arr.is_empty():
		return 0.0
	var x =  clampf(t * 30.0, 0.0, float(arr.size() - 1))
	var i =  int(x)
	var j =  mini(i + 1, arr.size() - 1)
	return lerpf(arr[i], arr[j], x - i)


func _bite_check(p: Pair, loop_z: Animation) -> void :
	if not Net.authority() or p.w < 0.6:
		return
	var at =  float(loop_z.get_meta("bite", 1.55))
	var n =  int(floor((p.t - at) / loop_z.length))
	if p.t < at or n <= p.bitten:
		return
	p.bitten = n
	var va =  avatar_of(p.victim)
	var sk =  va.skeleton
	var fore =  sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightForeArm")).origin
	var hand =  sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand")).origin
	var point =  fore.lerp(hand, BITE_ALONG)
	var z =  p.zombie as Npc
	if z == null:
		return
	if ZombieBite.bite(z, p.victim, point):
		bites += 1
		if z.brain is ZombieBrain:
			(z.brain as ZombieBrain).bites += 1


func _send(ev: int, p: Pair) -> void :
	if not Net.is_host():
		return
	var zid =  Net.entity_of(p.zombie)
	var vid =  Net.entity_of(p.victim)
	if zid == 0 or vid == 0:
		return
	var w =  NetWriter.new(Net.Msg.ZHOLD)
	w.u16(zid)
	w.u16(vid)
	w.u8(ev)
	w.u8(clampi(roundi(p.progress * 255.0), 0, 255))
	Net.send_all(w.bytes(), ev != Ev.PRESS)


static func read_net(r: NetReader) -> void :
	var zid =  r.u16()
	var vid =  r.u16()
	var ev =  r.u8()
	var prog =  float(r.u8()) / 255.0
	if not r.ok or Net.authority():
		return
	var ze: NetEntity = Net.entities.get(zid)
	var ve: NetEntity = Net.entities.get(vid)
	var z =  ze.node as Node3D if ze != null and is_instance_valid(ze.node) else null
	var v =  ve.node as Node3D if ve != null and is_instance_valid(ve.node) else null
	if z == null or v == null:
		return
	var p =  of(v)
	match ev:
		Ev.START:
			start(z, v)
		Ev.PRESS:
			if p == null or p.zombie != z:
				start(z, v)
			press(v, prog)
		Ev.ESCAPE:
			if p == null or p.zombie != z:
				return
			escape(z, v)
		Ev.STOP:
			stop(z, v)
