class_name PropGuillotine
extends PropMachine

const KIND =  "guillotine"
const FILE =  "guillotine.glb"
const FLOOR =  -1.42
enum S{UP, FALL, DOWN, RAISE}

const NECK =  Vector3(0.0, -0.8, 0.0)
const Y_UP =  0.66
const Y_DOWN =  -0.985
const EDGE =  Vector2(0.14, 0.0)
const HALF_W =  0.292
const BLADE_Z =  0.019
const STOCK_Z =  -0.032
const STOCK_LIFT =  0.34
const STOCK_TIME =  0.28
const STOCK_OPEN_TIME =  0.5
const GRAVITY =  9.8
const RAISE_SPEED =  0.75
const CATCH =  0.42
const CATCH_HEAD =  0.34
const TOP_SPEED =  1.5
const STRAP_TIME =  2.2
const CROSS_LIFT =  0.3
const CROSS_PAST =  0.11
const CROSS_TIME =  3.0
const CROSS_HOLD =  1200.0
const SEAT_TIME =  1.2
const SEAT_GAP =  0.15
const HOLD_NECK =  2400.0
const HOLD_HEAD =  320.0
const HOLD_CHEST =  900.0
const HOLD_HIPS =  Vector2(1700.0, 700.0)
const LET_GO =  0.36
const LET_GO_TIME =  0.2
const WAIT_AGAIN =  1.2
const CUT_DEEP =  0.35
const CUT_PUSH =  1.1
const REACH_JOINT =  0.2
const WHEEL_Y =  1.76
const ROPE_TOP =  1.8
const RING =  0.6
const LEVER =  Vector3(0.5, -0.62, 0.0)
const LEVER_SWING =  Vector2(-22.0, 34.0)
const PAINT =  Vector2i(384, 256)
const PAINT_W =  0.6
const NECK_W =  0.05
const COUNT =  64

const SHAPES =  [
	{"box": Vector3(0.14, 3.02, 0.18), "at": Vector3(-0.385, 0.09, 0.0)}, 
	{"box": Vector3(0.14, 3.02, 0.18), "at": Vector3(0.385, 0.09, 0.0)}, 
	{"box": Vector3(1.06, 0.3, 0.22), "at": Vector3(0.0, 1.64, 0.0)}, 
	{"box": Vector3(0.2, 0.17, 1.18), "at": Vector3(-0.385, -1.335, 0.02)}, 
	{"box": Vector3(0.2, 0.17, 1.18), "at": Vector3(0.385, -1.335, 0.02)}, 
	{"box": Vector3(0.8, 0.11, 0.13), "at": Vector3(0.0, -1.06, 0.0)}, 
	{"box": Vector3(0.22, 0.32, 0.03), "at": Vector3(-0.2, -0.96, -0.032)}, 
	{"box": Vector3(0.22, 0.32, 0.03), "at": Vector3(0.2, -0.96, -0.032)}, 
	{"box": Vector3(0.2, 0.22, 0.03), "at": Vector3(0.0, -1.0, -0.032)}, 
	{"box": Vector3(0.48, 0.06, 1.72), "at": Vector3(0.0, -0.96, -0.97)}, 
	{"box": Vector3(0.48, 0.43, 0.1), "at": Vector3(0.0, -1.2, -0.34)}, 
	{"box": Vector3(0.48, 0.43, 0.1), "at": Vector3(0.0, -1.2, -1.62)}, 
	{"box": Vector3(0.62, 0.02, 0.52), "at": Vector3(0.0, -1.4, 0.42)}, 
	{"box": Vector3(0.66, 0.35, 0.03), "at": Vector3(0.0, -1.24, 0.16)}, 
	{"box": Vector3(0.66, 0.35, 0.03), "at": Vector3(0.0, -1.24, 0.68)}, 
	{"box": Vector3(0.03, 0.35, 0.55), "at": Vector3(-0.31, -1.24, 0.42)}, 
	{"box": Vector3(0.03, 0.35, 0.55), "at": Vector3(0.31, -1.24, 0.42)}, 
	{"box": Vector3(0.1, 0.2, 0.12), "at": Vector3(0.5, -0.62, 0.0)}, 
]

var state =  S.UP
var blade_y =  Y_UP
var shut =  0.0
var chops =  0
var locked =  false
var victim: Ragdoll
var facing =  1.0
var _crossing =  false
var _cross_t =  0.0
var _turned =  false

var _v =  0.0
var _clock =  0.0
var _lock_t =  0.0
var _slip =  0.0
var _wait =  {}
var _holds =  {}
var _done =  {}
var _stock_shapes: Array[CollisionShape3D] = []
var _blade_shape: CollisionShape3D
var _blade: Node3D
var _stock: Node3D
var _lever: Node3D
var _rope: MeshInstance3D
var _blood_paint: BloodPaint
var _lever_k =  0.0
var _hit_shown =  true
var _tick =  0.0
var _shake =  0.0


func floor_y() -> float:
	return FLOOR


static func still() -> ArrayMesh:
	return MachineKit.still([[MachineKit.mesh(FILE, "frame"), Transform3D.IDENTITY], 
		[MachineKit.mesh(FILE, "blade"), Transform3D(Basis.IDENTITY, Vector3(0.0, Y_UP, BLADE_Z))], 
		[MachineKit.mesh(FILE, "stock"), Transform3D(Basis.IDENTITY, Vector3(0.0, NECK.y + STOCK_LIFT, STOCK_Z))], 
		[MachineKit.mesh(FILE, "lever"), lever_xf(0.0)], 
		[MachineKit.mesh(FILE, "rope"), rope_xf(Y_UP)]])


static func lever_xf(k: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(lerpf(LEVER_SWING.x, LEVER_SWING.y, k))), LEVER)


static func rope_xf(y: float) -> Transform3D:
	var from =  y + RING
	return Transform3D(Basis.from_scale(Vector3(1.0, maxf(ROPE_TOP - from, 0.01), 1.0)), Vector3(0.0, from, BLADE_Z))


func _setup(id: String) -> void :
	super (id)
	_blade = Node3D.new()
	add_child(_blade)
	var bm =  _layer_at(_blade, MachineKit.mesh(FILE, "blade"))
	_blood_paint = BloodPaint.new(bm, PAINT.x, PAINT.y, false, 
		Vector4( - PAINT_W * 0.5, PAINT_W, EDGE.x, (EDGE.y - EDGE.x) * PAINT_W / (2.0 * HALF_W)))
	_stock = Node3D.new()
	add_child(_stock)
	_layer_at(_stock, MachineKit.mesh(FILE, "stock"))
	_lever = Node3D.new()
	add_child(_lever)
	_layer_at(_lever, MachineKit.mesh(FILE, "lever"))
	_rope = _layer_at(self, MachineKit.mesh(FILE, "rope"))
	for size: Vector3 in [Vector3(0.22, 0.16, 0.03), Vector3(0.22, 0.16, 0.03), Vector3(0.62, 0.1, 0.03)]:
		_stock_shapes.append(_hit_box(size))
	_blade_shape = _hit_box(Vector3(0.6, 0.5, 0.06))
	_place()
	_place_shapes()


func _body_mesh() -> ArrayMesh:
	return MachineKit.mesh(FILE, "frame")


func press() -> void :
	match state:
		S.UP:
			state = S.FALL
			_v = 0.0
			_done.clear()
			_lever_k = 1.0
			_sound("wpn_crossbow_latch", LEVER, 3.0, 0.7, "handling")
		S.DOWN:
			state = S.RAISE
			_lever_k = 1.0
			_sound("wpn_akm_selector", LEVER, 0.0, 0.7, "handling")


func restore(xf: Transform3D) -> void :
	release()
	super (xf)
	state = S.UP
	blade_y = Y_UP


func release() -> void :
	for key: String in _holds:
		if is_instance_valid(_holds[key]):
			(_holds[key] as DollShackle).queue_free()
	_holds.clear()
	if victim != null and is_instance_valid(victim):
		_wait[victim.get_instance_id()] = _clock + WAIT_AGAIN
	victim = null
	locked = false


func _physics_process(dt: float) -> void :
	_clock += dt
	if victim != null and ( not is_instance_valid(victim) or not victim.is_inside_tree() or not _held_alive()):
		release()
	if victim == null and state == S.UP:
		_catch()
	if victim != null:
		_hold(dt)
	match state:
		S.FALL:
			_v += GRAVITY * dt
			var was =  blade_y
			blade_y = maxf(Y_DOWN, blade_y - _v * dt)
			_cut(was, blade_y)
			if blade_y <= Y_DOWN:
				state = S.DOWN
				_bang()
		S.RAISE:
			blade_y = minf(Y_UP, blade_y + RAISE_SPEED * dt)
			if blade_y >= Y_UP:
				state = S.UP
				release()
				_sound("wpn_crossbow_latch", Vector3(0.0, 1.2, 0.0), 0.0, 0.8, "handling")
	var close =  locked and not _crossing
	shut = move_toward(shut, 1.0 if close else 0.0, dt / (STOCK_TIME if close else STOCK_OPEN_TIME))
	_place_shapes()


func _held_alive() -> bool:
	var n =  _holds.get("neck") as DollShackle
	return n != null and is_instance_valid(n) and n.alive()


func _catch() -> void :
	for rd in PropMachine.ragdolls(get_tree()):
		var held =  rd.grip_part
		if not held in ["head", "neck", "chestU"] or rd.get_parent() is Player or _clock < float(_wait.get(rd.get_instance_id(), -1.0)):
			continue
		if not rd.is_attached("neck") or not rd.is_dynamic("neck"):
			continue
		var at =  global_transform * NECK
		if rd.body("neck").global_position.distance_to(at) <= CATCH or rd.part_position("head").distance_to(at) <= CATCH_HEAD:
			lock(rd)
			return


func lock(rd: Ragdoll) -> bool:
	if victim != null or not rd.bodies.has("neck") or not rd.is_dynamic("neck"):
		return false
	if rd.grip_part != "":
		rd.set_grip("")
	victim = rd
	locked = true
	var inv =  global_transform.affine_inverse()
	var trunk =  "pelvis" if rd.is_attached("pelvis") else "chestU"
	var body: Vector3 = inv * rd.part_position(trunk) if rd.is_attached(trunk) else Vector3.FORWARD
	facing = 1.0 if body.z < STOCK_Z else -1.0
	_lock_t = 0.0
	_cross_t = 0.0
	_crossing = true
	_turned = false
	_slip = 0.0
	for key: String in ["neck", "head", "chestU", "pelvis"]:
		if rd.is_attached(key) and rd.is_dynamic(key):
			var s =  DollShackle.new(rd.body(key), global_basis)
			add_child(s)
			_holds[key] = s
	_sound("melee_hit_wood", NECK, -2.0, 0.8, "handling")
	return true


func _hold(dt: float) -> void :
	var inv =  global_transform.affine_inverse()
	if _crossing:
		_cross_t += dt
		var head: Vector3 = inv * victim.part_position("head")
		_crossing = victim.is_attached("head") and (head.z - STOCK_Z) * facing < CROSS_PAST
		if _cross_t > CROSS_TIME:
			release()
			return
	else:
		_lock_t += dt
	var lift =  Vector3(0.0, CROSS_LIFT if _crossing else 0.0, 0.0)
	var off =  -0.077 if facing > 0.0 else 0.035
	var want =  {"neck": NECK + Vector3(0.0, 0.0, off), "head": NECK + Vector3(0.0, 0.0, off + (0.19 if facing > 0.0 else 0.2) * facing), 
		"chestU": NECK + Vector3(0.0, 0.0, off - 0.19 * facing), "pelvis": NECK + Vector3(0.0, -0.02, off - 0.75 * facing)}
	var most =  {"neck": HOLD_NECK, "head": HOLD_HEAD, "chestU": HOLD_CHEST, "pelvis": HOLD_HIPS.x if _lock_t < STRAP_TIME else HOLD_HIPS.y}
	for key: String in _holds.keys():
		var s =  _holds[key] as DollShackle
		if s == null or not is_instance_valid(s) or not s.alive() or not s.on_trunk():
			if s != null and is_instance_valid(s):
				s.queue_free()
			_holds.erase(key)
			continue
		var err: Vector3 = (want[key] as Vector3) + (lift if key != "pelvis" else Vector3.ZERO) - inv * s.part.global_position
		var f =  float(most[key]) if not _crossing else maxf(float(most[key]), CROSS_HOLD)
		s.drive(global_basis, DollShackle.toward(err, TOP_SPEED), Vector3(f, f, f))
		if key == "neck" and state == S.UP and not _crossing and _lock_t > SEAT_TIME and _lock_t - dt <= SEAT_TIME and err.length() > SEAT_GAP:
			if _turned:
				release()
				return
			_turned = true
			facing = - facing
			_crossing = true
			_cross_t = 0.0
			_lock_t = 0.0
		if key == "neck":
			_slip = _slip + dt if victim.grip_part != "" and err.length() > LET_GO and _lock_t > STRAP_TIME else 0.0
	if _slip >= LET_GO_TIME and state == S.UP:
		release()


func edge_at(x: float) -> float:
	return lerpf(EDGE.x, EDGE.y, clampf((x + HALF_W) / (2.0 * HALF_W), 0.0, 1.0))


func _cut(from_y: float, to_y: float) -> void :
	var inv =  global_transform.affine_inverse()
	for rd in PropMachine.ragdolls(get_tree()):
		if rd.bodies.is_empty() or rd.part_position("pelvis").distance_to(global_position) > 4.0 and not rd.is_cut():
			continue
		for part: String in DollRig.subtree("pelvis"):
			if not rd.bodies.has(part) or rd.gone_parts.has(part):
				continue
			var body =  rd.body(part)
			var key =  body.get_instance_id()
			if _done.has(key):
				continue
			var l =  inv * body.global_transform
			var half =  rd.full_box(part) * 0.5
			var ex =  Vector3.ZERO
			for a in 3:
				ex[a] = absf(l.basis.x[a]) * half.x + absf(l.basis.y[a]) * half.y + absf(l.basis.z[a]) * half.z
			var c =  l.origin
			if absf(c.x) > HALF_W + ex.x * 0.5 or absf(c.z - BLADE_Z) > ex.z:
				continue
			var at =  c.y + ex.y * (1.0 - 2.0 * CUT_DEEP)
			var edge =  edge_at(c.x)
			if to_y + edge > at or from_y + edge < c.y - ex.y:
				continue
			_done[key] = true
			_chop(rd, part, c)


func _chop(rd: Ragdoll, part: String, c: Vector3) -> void :
	var body =  rd.body(part)
	var inv =  global_transform.affine_inverse()
	var joint =  ""
	var best =  REACH_JOINT
	for j: String in [part] + DollRig.PARENT.keys():
		if j != part and DollRig.PARENT[j] != part:
			continue
		if not DollRig.PARENT.has(j) or rd.cut_at.has(j) or rd.gone_parts.has(j) or rd.gone_parts.has(DollRig.PARENT[j]):
			continue
		var d =  absf((inv * rd.joint_position(j)).z - BLADE_Z)
		if d < best:
			best = d
			joint = j
	var down =  - global_basis.y.normalized()
	var at =  global_transform * Vector3(c.x, c.y, BLADE_Z)
	_blame(body)
	chops += 1
	_stain(c.x)
	var limbs =  rd.limbs
	if limbs != null and limbs.active() and joint != "":
		var parent: String = DollRig.PARENT[joint]
		for q: String in DollRig.PARENT:
			if q == joint or DollRig.PARENT[q] == joint:
				_done[rd.body(q).get_instance_id()] = true
		_done[rd.body(parent).get_instance_id()] = true
		if DollRig.PARENT.has(parent):
			_done[rd.body(DollRig.PARENT[parent]).get_instance_id()] = true
		limbs.shear(joint, down * CUT_PUSH)
	elif not (rd.bleeding != null and rd.bleeding.immortal):
		var cause_was =  ModScripts.cause_in("melee")
		DollBleeding.on_hit(body, at, - down, down, 1.8, false, 0.3)
		ModScripts.cause_out(cause_was)
		rd.part_hit(body, at, down, 60.0)
	_sound("knife_hit_flesh", inv * at, 4.0, 0.8, "gore")
	_sound("gore_bone", inv * at, 4.0, 0.85, "gore")


func _bang() -> void :
	_shake = 1.0
	_sound("mach_blade_hit", NECK, 2.0, 1.0, "hit")


func net_bits() -> int:
	return int(state) | (8 if locked else 0)


func net_vals() -> PackedFloat32Array:
	return PackedFloat32Array([clampf(inverse_lerp(Y_DOWN, Y_UP, blade_y), 0.0, 1.0), shut, float(chops % COUNT) / COUNT])


func net_show(bits: int, vals: PackedFloat32Array) -> void :
	var was =  state
	state = (bits & 7) as S
	var shut_now =  bits & 8 != 0
	blade_y = lerpf(Y_DOWN, Y_UP, vals[0])
	shut = vals[1]
	var seen =  roundi(vals[2] * COUNT)
	for i in mini(posmod(seen - chops, COUNT), 4):
		_stain(randf_range(-0.03, 0.03))
	chops = seen
	if not _first:
		if state != was:
			match state:
				S.FALL:
					_lever_k = 1.0
					_sound("wpn_crossbow_latch", LEVER, 3.0, 0.7, "handling")
				S.DOWN:
					_bang()
				S.RAISE:
					_lever_k = 1.0
					_sound("wpn_akm_selector", LEVER, 0.0, 0.7, "handling")
		if shut_now and not locked:
			_sound("melee_hit_wood", NECK, -2.0, 0.8, "handling")
	locked = shut_now
	_first = false
	_place_shapes()


func _place_shapes() -> void :
	var y =  NECK.y + STOCK_LIFT * (1.0 - smoothstep(0.0, 1.0, shut))
	if absf(y - _stock_shapes[2].position.y + 0.17) > 0.003:
		_stock_shapes[0].position = Vector3(-0.2, y + 0.08, STOCK_Z)
		_stock_shapes[1].position = Vector3(0.2, y + 0.08, STOCK_Z)
		_stock_shapes[2].position = Vector3(0.0, y + 0.17, STOCK_Z)
	var open =  locked and _lock_t < STRAP_TIME * 0.6 and not replica()
	for cs in _stock_shapes:
		if cs.disabled != open:
			cs.set_deferred("disabled", open)
	var still =  state == S.UP or state == S.DOWN
	if _blade_shape.disabled == still:
		_blade_shape.set_deferred("disabled", not still)
	if still and absf(_blade_shape.position.y - blade_y - 0.32) > 0.003:
		_blade_shape.position = Vector3(0.0, blade_y + 0.32, BLADE_Z)


func _place() -> void :
	_blade.position = Vector3(0.0, blade_y + _shake * 0.012 * sin(_clock * 90.0), BLADE_Z)
	_stock.position = Vector3(0.0, NECK.y + STOCK_LIFT * (1.0 - smoothstep(0.0, 1.0, shut)), STOCK_Z)
	_lever.transform = lever_xf(sin(clampf(_lever_k, 0.0, 1.0) * PI) if _lever_k < 1.0 else 0.0)
	_rope.transform = rope_xf(blade_y)


func wash() -> void :
	if _blood_paint != null:
		_blood_paint.wash()


func _stain(x: float) -> void :
	if Net.dedicated or not GameSettings.blood_on:
		return
	var px =  PAINT.x / PAINT_W
	var mid =  (x + PAINT_W * 0.5) * px
	for face in 2:
		for i in 2:
			_blood_paint.put("curtain", face, Vector2i(roundi(mid + randf_range(-1.0, 1.0) * NECK_W * px) - 56, PAINT.y - 96))
		for i in 3:
			_blood_paint.put_at("spatter", face, Vector2(mid + randfn(0.0, 0.08) * px, PAINT.y - absf(randfn(0.03, 0.07)) * px))
		for i in 2:
			_blood_paint.put_at("specks", face, Vector2(mid + randfn(0.0, 0.11) * px, PAINT.y - randf_range(0.02, 0.3) * px))
		for i in 4:
			_blood_paint.put("drip", face, Vector2i(roundi(mid + randf_range(-1.2, 1.2) * NECK_W * px), PAINT.y - randi_range(36, 80)))
	var fx =  BloodFX.of(self)
	if fx != null:
		_blood_paint.flush(fx.time)


func _process(dt: float) -> void :
	if Net.dedicated:
		return
	if replica():
		_clock += dt
	if _lever_k > 0.0:
		_lever_k = maxf(0.0, (_lever_k if _lever_k < 1.0 else 0.999) - dt * 1.6)
	_shake = move_toward(_shake, 0.0, dt * 3.5)
	_place()
	_loop("mach_blade_fall_loop", 1.0 if state == S.FALL else 0.0, 1.0, 0.0, dt)
	if state == S.RAISE:
		_tick -= dt
		if _tick <= 0.0:
			_tick = 0.16
			_sound("wpn_python_cyl_close", LEVER, -8.0, 0.75, "handling")
