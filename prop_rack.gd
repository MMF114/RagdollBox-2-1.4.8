class_name PropRack
extends PropMachine

const KIND =  "rack"
const FILE =  "rack.glb"
const FLOOR =  -1.27
enum S{IDLE, RUN, STOP, DONE, BACK}

const UPPER =  {"base": Vector3(0.24, 0.58, 0.0), "ang": 45.0, "near": 0.15, "far": 0.44, "back": 0.22, "stroke": 0.7, "hinge": 0.116, 
	"sled": "sled_u", "jaw": "jaw_u"}
const LOWER =  {"base": Vector3(0.1, -0.15, 0.0), "ang": -52.0, "near": 0.18, "far": 0.53, "back": 0.24, "stroke": 0.66, "hinge": 0.13, 
	"sled": "sled_l", "jaw": "jaw_l"}
const BANDS =  {"chestU": {"at": Vector3(0.0, 0.5, 0.0), "y": 0.44, "w": 0.262, "mesh": "band_chest"}, 
	"pelvis": {"at": Vector3(0.0, -0.06, 0.0), "y": -0.06, "w": 0.222, "mesh": "band_hips"}}
const BAND_Z =  -0.035
const BAND_OPEN =  112.0
const BAND_TIME =  0.5
const BAND_REACH =  0.38
const BAND_FORCE =  9000.0
const BAND_SIDE =  0.1
const BAND_TURN =  900.0
const BAND_SPEED =  0.35
const BAND_WAIT =  0.9
const BAND_FROM =  0.5
const NEAR_CATCH =  0.075
const SIDES =  [-1.0, 1.0, -1.0, 1.0]
const LIMB =  {"hand": "arm", "farm": "arm", "uarm": "arm", "foot": "leg", "shin": "leg", "thigh": "leg"}
const NEAR_PART =  {"arm": "uarm", "leg": "thigh"}
const FAR_PART =  {"arm": "farm", "leg": "shin"}
const CATCH =  0.52
const DEPTH_K =  0.55
const SNAP =  0.2
const DWELL =  0.16
const JAW_OPEN =  -100.0
const JAW_TIME =  0.22
const HOLD_FAR =  2600.0
const HOLD_NEAR =  900.0
const HOLD_SIDE =  2200.0
const RUN_SIDE =  2500.0
const RUN_SIDE_NEAR =  1200.0
const SIDE_K =  0.8
const SERVO_TOP =  1.6
const TAKE_UP =  0.06
const TAKE_UP_LEAST =  0.15
const TAUT_LAG =  0.04
const TAUT_WAIT =  16.0
const PULL_SPEED =  2.5
const FAR_SHARE =  0.35
const RATIO_HOLD =  0.5
const RATIO_TOP =  0.85
const SPLIT_TIME =  5.0
const OPEN_TIME =  7.0
const RESIST_SPEED =  0.3
const STUCK_TIME =  2.0
const BRUISE_RATE =  0.3
const OFF_SPEED =  0.14
const OFF_FORCE =  700.0
const EXT_SPEED =  0.45
const BACK_SPEED =  0.28
const LET_GO =  0.34
const LET_GO_TIME =  0.2
const WAIT_AGAIN =  1.2
const CRY =  Vector2(1.6, 3.2)
const PEDESTAL =  Vector3(1.18, -0.29, 0.34)
const PANEL_TILT =  24.0
const BEACON =  Vector3(0.0, 1.415, -0.5)
const AMBER =  Color(1.0, 0.45, 0.05)

const SHAPES =  [
	{"box": Vector3(0.2, 0.11, 1.54), "at": Vector3(-0.78, -1.215, -0.2)}, 
	{"box": Vector3(0.2, 0.11, 1.54), "at": Vector3(0.78, -1.215, -0.2)}, 
	{"box": Vector3(1.4, 0.05, 1.0), "at": Vector3(0.0, -1.245, 0.1)}, 
	{"box": Vector3(1.5, 0.12, 0.6), "at": Vector3(0.0, -1.2, -0.62)}, 
	{"box": Vector3(0.28, 2.7, 0.28), "at": Vector3(0.0, 0.08, -0.5)}, 
	{"box": Vector3(0.46, 0.42, 0.28), "at": Vector3(0.0, -0.9, -0.62)}, 
	{"box": Vector3(0.62, 0.84, 0.1), "at": Vector3(0.0, 0.21, -0.375)}, 
	{"box": Vector3(0.16, 0.42, 0.2), "at": Vector3(0.0, 0.21, -0.235)}, 
	{"box": Vector3(0.95, 0.16, 0.12), "at": Vector3(0.424, 0.764, -0.32), "rot": Vector3(0.0, 0.0, 45.0)}, 
	{"box": Vector3(0.95, 0.16, 0.12), "at": Vector3(-0.424, 0.764, -0.32), "rot": Vector3(0.0, 0.0, -45.0)}, 
	{"box": Vector3(0.95, 0.16, 0.12), "at": Vector3(0.26, -0.355, -0.32), "rot": Vector3(0.0, 0.0, -52.0)}, 
	{"box": Vector3(0.95, 0.16, 0.12), "at": Vector3(-0.26, -0.355, -0.32), "rot": Vector3(0.0, 0.0, 52.0)}, 
	{"box": Vector3(0.1, 0.98, 0.1), "at": Vector3(1.18, -0.78, 0.34)}, 
	{"box": Vector3(0.3, 0.1, 0.24), "at": Vector3(1.18, -0.29, 0.34), "rot": Vector3(24.0, 0.0, 0.0)}, 
]

var state =  S.IDLE
var ext =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var jaws =  PackedByteArray([0, 0, 0, 0])
var pins =  PackedByteArray([0, 0, 0, 0])
var strapped =  false
var effort =  0.0

var hooks: Array = [null, null, null, null]
var ratio =  0.0
var tension =  false
var _straps =  {}
var _strap_t =  0.0
var _tear_t =  0.0
var _run_t =  0.0
var _clock =  0.0
var _cry_t =  0.0
var _wait =  {}
var _dwell_at =  -1
var _dwell =  0.0
var _sleds: Array[Node3D] = []
var _jaw_far: Array[Node3D] = []
var _jaw_near: Array[Node3D] = []
var _band: Array[Node3D] = []
var _far_k =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _near_k =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _band_k =  0.0
var _sled_shapes: Array[CollisionShape3D] = []
var _shape_ext =  PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
var _go: MeshInstance3D
var _stop: MeshInstance3D
var _lamp_mat: StandardMaterial3D
var _lamp: OmniLight3D
var _press_k =  0.0
var _view_clock =  0.0
var _moving =  0.0
var _ext_was =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0])


func floor_y() -> float:
	return FLOOR


static func spec(i: int) -> Dictionary:
	return UPPER if i < 2 else LOWER


static func arm_xf(i: int) -> Transform3D:
	var sp =  spec(i)
	var base: Vector3 = sp.base
	var ang =  float(sp.ang) if SIDES[i] > 0.0 else 180.0 - float(sp.ang)
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(ang)), Vector3(base.x * SIDES[i], base.y, base.z))


static func panel_xf(x: float) -> Transform3D:
	var tilt =  Basis(Vector3.RIGHT, deg_to_rad(PANEL_TILT))
	return Transform3D(tilt, PEDESTAL) * Transform3D(Basis.IDENTITY, Vector3(x, 0.05, 0.0))


static func sled_xf(i: int, e: float) -> Transform3D:
	return arm_xf(i) * Transform3D(Basis.IDENTITY, Vector3(e - float(spec(i).back), 0.0, 0.0))


static func jaw_xf(sp: Dictionary, closed: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(JAW_OPEN * (1.0 - closed))), Vector3(0.0, float(sp.hinge), 0.0))


static func band_xf(b: Dictionary, closed: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad( - BAND_OPEN * (1.0 - closed))), Vector3( - float(b.w), float(b.y), BAND_Z))


static func still() -> ArrayMesh:
	var parts =  [[MachineKit.mesh(FILE, "frame"), Transform3D.IDENTITY], 
		[MachineKit.mesh(FILE, "button_go"), panel_xf(-0.06)], [MachineKit.mesh(FILE, "button_stop"), panel_xf(0.06)], 
		[MachineKit.mesh(FILE, "beacon"), Transform3D(Basis.IDENTITY, BEACON)]]
	for i in 4:
		var sp =  spec(i)
		parts.append([MachineKit.mesh(FILE, sp.sled), sled_xf(i, 0.0)])
		for k in ["_far", "_near"]:
			parts.append([MachineKit.mesh(FILE, str(sp.jaw) + k), sled_xf(i, 0.0) * jaw_xf(sp, 0.0)])
	for key: String in BANDS:
		parts.append([MachineKit.mesh(FILE, BANDS[key].mesh), band_xf(BANDS[key], 0.0)])
	return MachineKit.still(parts)


func _setup(id: String) -> void :
	super (id)
	for i in 4:
		var sp =  spec(i)
		var sled =  Node3D.new()
		sled.name = "Sled%d" % i
		add_child(sled)
		_layer_at(sled, MachineKit.mesh(FILE, sp.sled))
		for k in ["_far", "_near"]:
			var jaw =  Node3D.new()
			jaw.name = "Jaw" + str(k)
			sled.add_child(jaw)
			_layer_at(jaw, MachineKit.mesh(FILE, str(sp.jaw) + k))
			(_jaw_far if k == "_far" else _jaw_near).append(jaw)
		_sleds.append(sled)
		_sled_shapes.append(_hit_box(Vector3(float(sp.far) - float(sp.near) + 0.285, 0.12, 0.08)))
	for key: String in BANDS:
		var b =  Node3D.new()
		b.name = "Band_" + key
		add_child(b)
		_layer_at(b, MachineKit.mesh(FILE, BANDS[key].mesh))
		_band.append(b)
	_go = _layer_at(self, MachineKit.mesh(FILE, "button_go"))
	_stop = _layer_at(self, MachineKit.mesh(FILE, "button_stop"))
	var lens =  _layer_at(self, MachineKit.mesh(FILE, "beacon"))
	lens.position = BEACON
	_lamp_mat = glow(AMBER.darkened(0.4))
	lens.material_override = _lamp_mat
	_lamp = OmniLight3D.new()
	_lamp.light_color = AMBER
	_lamp.omni_range = 3.5
	_lamp.light_energy = 0.0
	_lamp.shadow_enabled = false
	_lamp.position = BEACON + Vector3(0.0, 0.06, 0.0)
	_lamp.visible = false
	add_child(_lamp)
	_place()
	_place_shapes()


func _body_mesh() -> ArrayMesh:
	return MachineKit.mesh(FILE, "frame")


func press() -> void :
	_press_k = 1.0
	_sound("wpn_akm_selector", PEDESTAL, 0.0, 0.8, "handling")
	match state:
		S.IDLE:
			_start()
		S.RUN:
			state = S.STOP
		S.STOP:
			if _hooked() > 0:
				state = S.RUN
			else:
				_go_back()
		S.DONE:
			_go_back()


func _start() -> void :
	state = S.RUN
	tension = false
	ratio = RATIO_HOLD
	_tear_t = 0.0
	_run_t = 0.0
	_strap_t = 0.0
	_cry_t = 1.0
	for i in 4:
		if hooks[i] != null:
			hooks[i].taut = false
			hooks[i].skip = false
			hooks[i].loose = 0.0


func _go_back() -> void :
	_unstrap()
	for i in 4:
		unhook(i)
	state = S.BACK


func _hooked() -> int:
	var n =  0
	for h: Variant in hooks:
		if h != null:
			n += 1
	return n


func restore(xf: Transform3D) -> void :
	_unstrap()
	for i in 4:
		unhook(i)
	super (xf)
	state = S.IDLE
	for i in 4:
		ext[i] = 0.0
	tension = false
	effort = 0.0


func _physics_process(dt: float) -> void :
	_clock += dt
	for i in 4:
		_tend(i)
	_tend_straps()
	if state == S.IDLE or state == S.STOP:
		_catch(dt)
	match state:
		S.RUN:
			_run(dt)
		S.BACK:
			var left =  0.0
			for i in 4:
				ext[i] = move_toward(ext[i], 0.0, BACK_SPEED * dt)
				left = maxf(left, ext[i])
			if left <= 0.0:
				state = S.IDLE
	for i in 4:
		_drive(i, dt)
	_drive_straps(dt)
	effort = move_toward(effort, clampf(ratio, 0.0, 1.0) if state == S.RUN and tension else 0.0, dt * 2.0)
	_place_shapes()


func _arm_world(i: int) -> Transform3D:
	return global_transform * arm_xf(i)


func far_at(i: int) -> float:
	return ext[i] - float(spec(i).back) + float(spec(i).far)


func near_at(i: int) -> float:
	return ext[i] - float(spec(i).back) + float(spec(i).near)


func clamp_point(i: int) -> Vector3:
	return _arm_world(i) * Vector3(far_at(i), 0.0, 0.0)


func _tend(i: int) -> void :
	var h: Variant = hooks[i]
	if h == null:
		return
	if not is_instance_valid(h.far) or not (h.far as DollShackle).alive():
		unhook(i)
		return
	if h.near != null and ( not is_instance_valid(h.near) or not (h.near as DollShackle).alive()):
		if is_instance_valid(h.near):
			(h.near as DollShackle).queue_free()
		h.near = null
		h.lost = true
	if not h.off and not (h.far as DollShackle).on_trunk():
		h.off = true


func _tend_straps() -> void :
	for key: String in _straps.keys():
		for s: Variant in _straps[key]:
			if not is_instance_valid(s) or not (s as DollShackle).alive():
				_loosen(key)
				break
	if strapped and _straps.is_empty():
		strapped = false


func _loosen(key: String) -> void :
	for s: Variant in _straps[key]:
		if is_instance_valid(s):
			(s as DollShackle).queue_free()
	_straps.erase(key)


func _catch(dt: float) -> void :
	if _hooked() >= 4:
		return
	var near =  -1
	for rd in PropMachine.ragdolls(get_tree()):
		var held =  rd.grip_part
		if held == "" or rd.get_parent() is Player or _clock < float(_wait.get(rd.get_instance_id(), -1.0)):
			continue
		var stem: String = LIMB.get(DollLimbs.base(held), "")
		if stem == "":
			continue
		var side =  held.right(1)
		var far =  str(FAR_PART[stem]) + side
		if not rd.is_attached(far) or not rd.is_dynamic(far) or _has(rd, far):
			continue
		var best =  -1
		var best_d =  CATCH
		for i in _slots(rd, stem, side):
			if hooks[i] != null:
				continue
			var d =  minf(_gap(rd.body(far), i), _gap(rd.body(held), i))
			if d < best_d:
				best = i
				best_d = d
		if best >= 0:
			near = best
			if best == _dwell_at:
				_dwell += dt
			else:
				_dwell = 0.0
			if _dwell >= DWELL or best_d < SNAP:
				hook(best, rd, stem, side)
				near = -1
	_dwell_at = near
	if near < 0:
		_dwell = 0.0


func _gap(body: DollPart, i: int) -> float:
	var l =  global_basis.orthonormalized().inverse() * (body.global_position - clamp_point(i))
	return Vector3(l.x, l.y, l.z * DEPTH_K).length()


func _slots(rd: Ragdoll, stem: String, side: String) -> Array:
	var first =  0 if stem == "arm" else 2
	for i in 4:
		var h: Variant = hooks[i]
		if h != null and h.rd == rd:
			var crossed: bool = (i % 2 == 1) != (h.side == "R")
			return [first + (1 if (side == "R") != crossed else 0)]
	return [first, first + 1]


func _has(rd: Ragdoll, far: String) -> bool:
	for h: Variant in hooks:
		if h != null and h.rd == rd and h.far_name == far:
			return true
	return false


func hook(i: int, rd: Ragdoll, stem: String, side: String) -> bool:
	var far =  str(FAR_PART[stem]) + side
	var near =  str(NEAR_PART[stem]) + side
	if hooks[i] != null or not rd.bodies.has(far) or not rd.is_dynamic(far):
		return false
	if rd.grip_part != "":
		rd.set_grip("")
	var a =  DollShackle.new(rd.body(far), _arm_world(i).basis)
	add_child(a)
	hooks[i] = {"rd": rd, "stem": stem, "side": side, "far_name": far, "root": near, "far": a, "near": null, "taut": false, 
		"off": false, "lost": not rd.is_attached(near), "slip": 0.0, "skip": false, "loose": 0.0}
	jaws[i] = 1
	_clank(i, far_at(i))
	return true


func _clank(i: int, along: float) -> void :
	var at =  arm_xf(i) * Vector3(along, 0.0, 0.0)
	_sound("melee_hit_metal", at, -4.0, 1.25, "handling")
	_sound("wpn_crossbow_latch", at, 2.0, 0.75, "handling")


func unhook(i: int) -> void :
	var h: Variant = hooks[i]
	if h == null:
		return
	hooks[i] = null
	jaws[i] = 0
	pins[i] = 0
	for key in ["far", "near"]:
		if h[key] != null and is_instance_valid(h[key]):
			(h[key] as DollShackle).queue_free()
	if is_instance_valid(h.rd):
		_wait[(h.rd as Ragdoll).get_instance_id()] = _clock + WAIT_AGAIN
	_sound("wpn_crossbow_latch", arm_xf(i) * Vector3(far_at(i), 0.0, 0.0), 0.0, 0.9, "handling")


func _pin(i: int, h: Dictionary, force: bool) -> void :
	if h.near != null or h.lost or h.off:
		return
	var rd =  h.rd as Ragdoll
	var near =  str(h.root)
	if not rd.is_attached(near) or not rd.is_dynamic(near):
		h.lost = true
		return
	var body =  rd.body(near)
	if not force and body.global_position.distance_to(_arm_world(i) * Vector3(near_at(i), 0.0, 0.0)) > NEAR_CATCH:
		return
	var b =  DollShackle.new(body, _arm_world(i).basis)
	add_child(b)
	h.near = b
	pins[i] = 1
	_clank(i, near_at(i))


func _strap() -> void :
	var counts =  {}
	var best: Ragdoll = null
	for h: Variant in hooks:
		if h == null or h.off:
			continue
		counts[h.rd] = int(counts.get(h.rd, 0)) + 1
		if best == null or int(counts[h.rd]) > int(counts[best]):
			best = h.rd
	for key: String in _straps:
		best = (_straps[key][0] as DollShackle).part.ragdoll
	if best == null:
		return
	for key: String in BANDS:
		if _straps.has(key) or not best.is_attached(key) or not best.is_dynamic(key):
			continue
		if best.body(key).global_position.distance_to(global_transform * (BANDS[key].at as Vector3)) > BAND_REACH:
			continue
		var pair: Array[DollShackle] = []
		for side: float in [ - BAND_SIDE, BAND_SIDE]:
			var s =  DollShackle.new(best.body(key), global_basis, Vector3(side, 0.0, 0.0))
			add_child(s)
			pair.append(s)
		_straps[key] = pair
		_strap_t = _run_t
		_sound("melee_hit_metal", Vector3(float(BANDS[key].w), float(BANDS[key].y), 0.0), -2.0, 0.9, "handling")
	strapped = not _straps.is_empty()


func _unstrap() -> void :
	for key: String in _straps.keys():
		_loosen(key)
	strapped = false


func _faced(rd: Ragdoll) -> Basis:
	var right =  (rd.body("chestU").global_transform.affine_inverse() * rd.joint_position("uarmR")).x
	for i in 4:
		var h: Variant = hooks[i]
		if h != null and h.rd == rd:
			var want =  float(SIDES[i]) * (1.0 if h.side == "R" else -1.0)
			return Basis.IDENTITY if want * right > 0.0 else Basis(Vector3.UP, PI)
	return Basis.IDENTITY


func _drive_straps(dt: float) -> void :
	var inv =  global_transform.affine_inverse()
	for key: String in _straps:
		var faced =  _faced((_straps[key][0] as DollShackle).part.ragdoll)
		for s: DollShackle in _straps[key]:
			var err: Vector3 = (BANDS[key].at as Vector3) + faced * s.grip - inv * s.point()
			s.drive(global_basis, DollShackle.toward(err, BAND_SPEED), Vector3.ONE * BAND_FORCE)
		var body =  (_straps[key][0] as DollShackle).part
		DollShackle.turn(body, global_basis * faced, BAND_TURN, dt)


func _run(dt: float) -> void :
	_run_t += dt
	var live =  0
	var slack =  0
	var at_end =  true
	var left =  PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var most =  0.0
	if not tension:
		if _run_t > BAND_FROM and _straps.size() < BANDS.size():
			_strap()
		for i in 4:
			if hooks[i] != null and not hooks[i].off:
				left[i] = maxf(0.0, _taut_ext(i, hooks[i]) - ext[i])
				most = maxf(most, left[i])
	for i in 4:
		var h: Variant = hooks[i]
		var stroke =  float(spec(i).stroke)
		if h == null:
			ext[i] = move_toward(ext[i], stroke, TAKE_UP * dt)
			if ext[i] < stroke:
				at_end = false
			continue
		_blame((h.far as DollShackle).part)
		if h.off:
			if ext[i] < stroke - 0.01:
				at_end = false
			continue
		live += 1
		at_end = false
		if tension:
			continue
		_pin(i, h, false)
		if not h.taut:
			slack += 1
			var share =  clampf(left[i] / most, TAKE_UP_LEAST, 1.0) if most > 0.01 else 1.0
			ext[i] = move_toward(ext[i], stroke, TAKE_UP * share * dt)
			if far_at(i) - _along(i, (h.far as DollShackle).part) > TAUT_LAG or ext[i] >= stroke:
				h.taut = true
	if not tension and live > 0 and (slack == 0 or _run_t > TAUT_WAIT):
		if _run_t - _strap_t > BAND_WAIT:
			tension = true
			ratio = RATIO_HOLD
			for i in 4:
				if hooks[i] != null:
					_pin(i, hooks[i], true)
	var pulling =  0
	if tension and live > 0:
		_tear_t += dt
		ratio = lerpf(RATIO_HOLD, RATIO_TOP, clampf(_tear_t / SPLIT_TIME, 0.0, 1.0))
		for i in 4:
			var h: Variant = hooks[i]
			if h == null or h.off or h.skip:
				continue
			_tear(i, h, dt)
			if not h.skip:
				pulling += 1
		_agony(dt)
	if (live == 0 and at_end) or (tension and live > 0 and pulling == 0):
		state = S.DONE
		tension = false
		_strap_t = 0.0


func _tear(i: int, h: Dictionary, dt: float) -> void :
	var rd =  h.rd as Ragdoll
	var far =  (h.far as DollShackle).part
	var v =  (_arm_world(i).basis.inverse() * far.linear_velocity).x
	var held: bool = ext[i] < float(spec(i).stroke) - 0.005 and absf(v) < RESIST_SPEED
	h.loose = 0.0 if held else float(h.loose) + dt
	if float(h.loose) > STUCK_TIME or _tear_t > SPLIT_TIME + OPEN_TIME + STUCK_TIME:
		h.skip = true
		return
	if not held or rd.limbs == null:
		return
	var root =  str(h.root)
	rd.limbs.tear_step(root, SPLIT_TIME - _tear_t, SPLIT_TIME + OPEN_TIME - _tear_t, dt)
	var b =  rd.bleeding
	if b != null and rd.is_attached(root):
		var cause_was =  ModScripts.cause_in("crush")
		b.bruise(root, DollCrush.BRUISE * BRUISE_RATE * dt, DollCrush.BRUISE_LIFE)
		ModScripts.cause_out(cause_was)


func _taut_ext(i: int, h: Dictionary) -> float:
	var rd =  h.rd as Ragdoll
	var root =  str(h.root)
	var far =  str(h.far_name)
	if not rd.is_attached(root) or not rd.is_attached(far):
		return 0.0
	var top =  rd.joint_position(root)
	var mid =  rd.joint_position(far)
	var reach =  top.distance_to(mid) + mid.distance_to(rd.body(far).global_position)
	var l =  _arm_world(i).affine_inverse() * top
	return l.x + sqrt(maxf(0.0, reach * reach - l.y * l.y - l.z * l.z)) - float(spec(i).far) + float(spec(i).back)


func _along(i: int, part: DollPart) -> float:
	return (_arm_world(i).affine_inverse() * part.global_position).x


func _agony(dt: float) -> void :
	_cry_t -= dt
	if _cry_t > 0.0:
		return
	var done =  {}
	for h: Variant in hooks:
		if h == null or h.off or done.has(h.rd):
			continue
		var rd =  h.rd as Ragdoll
		done[rd] = true
		var b =  rd.bleeding
		if b == null or b.dead or b.immortal:
			continue
		var face =  rd.avatar.face if rd.avatar != null else null
		if face != null:
			face.hurt(1.2)
		var voice =  DollVoice.of(rd)
		if voice != null:
			voice.say(DollVoice.STRUGGLE if ratio < 0.62 else (DollVoice.PAIN_BIG if ratio < 0.85 else DollVoice.SCREAM), lerpf(-4.0, 0.0, clampf(ratio, 0.0, 1.0)))
	_cry_t = lerpf(CRY.y, CRY.x, clampf(ratio, 0.0, 1.0)) * randf_range(0.8, 1.2)


func _drive(i: int, dt: float) -> void :
	var h: Variant = hooks[i]
	if h == null:
		return
	var xf =  _arm_world(i)
	var inv =  xf.affine_inverse()
	var far =  h.far as DollShackle
	var near =  h.near as DollShackle
	var stroke =  float(spec(i).stroke)
	var l =  inv * far.part.global_position
	var err =  Vector3(far_at(i) - l.x, - l.y, - l.z)
	if state != S.RUN:
		_slip(i, h, err, dt)
		if hooks[i] == null:
			return
	var v =  DollShackle.toward(err, SERVO_TOP)
	var lim =  Vector3(HOLD_FAR, HOLD_SIDE, HOLD_SIDE)
	var pulling: bool = state == S.RUN and tension and not h.off and not h.skip
	var total =  0.0
	if pulling:
		total = ratio * _need(h, inv)
		v.x = PULL_SPEED
		lim = Vector3(total * (FAR_SHARE if near != null else 1.0), RUN_SIDE, RUN_SIDE)
		if ext[i] >= stroke and err.x <= 0.0:
			v.x = DollShackle.toward(err, SERVO_TOP).x
	elif h.off:
		if state == S.RUN and ext[i] < stroke - 0.005:
			v.x = OFF_SPEED
		lim = Vector3(OFF_FORCE, HOLD_SIDE, HOLD_SIDE)
	elif state == S.RUN:
		lim = Vector3(HOLD_FAR, RUN_SIDE, RUN_SIDE)
	far.drive(xf.basis, v, lim)
	if near != null:
		var m =  inv * near.part.global_position
		var v2 =  DollShackle.toward(Vector3(near_at(i) - m.x, - m.y, - m.z), SERVO_TOP)
		var lim2 =  Vector3(HOLD_NEAR, HOLD_SIDE, HOLD_SIDE) * (1.0 if not h.off else 0.4)
		if pulling:
			v2.x = v.x
			lim2 = Vector3(total * (1.0 - FAR_SHARE), RUN_SIDE_NEAR, RUN_SIDE_NEAR)
		elif h.off:
			v2.x = v.x
		near.drive(xf.basis, v2, lim2)
	if pulling or (state == S.RUN and h.off):
		ext[i] = clampf(move_toward(ext[i], l.x - far_at(i) + ext[i], EXT_SPEED * dt), 0.0, stroke)


func _need(h: Dictionary, inv: Transform3D) -> float:
	var rd =  h.rd as Ragdoll
	var root =  str(h.root)
	var need =  DollCrush.of(rd)._strength(root)
	if h.near == null:
		return need
	var u =  (inv.basis * (rd.body(root).global_position - rd.joint_position(root))).normalized()
	return (need + (RUN_SIDE + RUN_SIDE_NEAR) * SIDE_K * sqrt(maxf(0.0, 1.0 - u.x * u.x))) / clampf(u.x, 0.5, 1.0)


func _slip(i: int, h: Dictionary, err: Vector3, dt: float) -> void :
	var rd =  h.rd as Ragdoll
	var mine: bool = rd.grip_part != "" and LIMB.get(DollLimbs.base(rd.grip_part), "") == h.stem and rd.grip_part.ends_with(h.side)
	h.slip = float(h.slip) + dt if mine and err.length() > LET_GO else 0.0
	if h.slip >= LET_GO_TIME:
		unhook(i)


func net_bits() -> int:
	var b =  int(state) | (2048 if strapped else 0)
	for i in 4:
		if jaws[i] != 0:
			b |= 8 << i
		if pins[i] != 0:
			b |= 128 << i
	return b


func net_vals() -> PackedFloat32Array:
	var v =  PackedFloat32Array()
	for i in 4:
		v.append(clampf(ext[i] / float(spec(i).stroke), 0.0, 1.0))
	v.append(clampf(effort, 0.0, 1.0))
	return v


func net_show(bits: int, vals: PackedFloat32Array) -> void :
	var was =  state
	state = (bits & 7) as S
	if state != was and not _first:
		_press_k = 1.0
		_sound("wpn_akm_selector", PEDESTAL, 0.0, 0.8, "handling")
	for i in 4:
		ext[i] = vals[i] * float(spec(i).stroke)
		var shut =  1 if bits & (8 << i) != 0 else 0
		var pinned =  1 if bits & (128 << i) != 0 else 0
		if not _first:
			if shut > jaws[i]:
				_clank(i, far_at(i))
			elif shut < jaws[i]:
				_sound("wpn_crossbow_latch", arm_xf(i) * Vector3(far_at(i), 0.0, 0.0), 0.0, 0.9, "handling")
			if pinned > pins[i]:
				_clank(i, near_at(i))
		jaws[i] = shut
		pins[i] = pinned
	strapped = bits & 2048 != 0
	effort = vals[4]
	_first = false
	_place_shapes()


func _place_shapes() -> void :
	for i in 4:
		if absf(ext[i] - _shape_ext[i]) < 0.004:
			continue
		_shape_ext[i] = ext[i]
		var sp =  spec(i)
		_sled_shapes[i].transform = sled_xf(i, ext[i]) * Transform3D(Basis.IDENTITY, Vector3((float(sp.near) + float(sp.far) + 0.115) * 0.5, 0.0, -0.24))


func _place() -> void :
	for i in 4:
		_sleds[i].transform = sled_xf(i, ext[i])
		_jaw_far[i].transform = jaw_xf(spec(i), smoothstep(0.0, 1.0, _far_k[i]))
		_jaw_near[i].transform = jaw_xf(spec(i), smoothstep(0.0, 1.0, _near_k[i]))
	var n =  0
	for key: String in BANDS:
		_band[n].transform = band_xf(BANDS[key], smoothstep(0.0, 1.0, _band_k))
		n += 1
	var dip =  Vector3(0.0, -0.007 * _press_k, 0.0)
	_go.transform = panel_xf(-0.06) * Transform3D(Basis.IDENTITY, dip if state == S.RUN else Vector3.ZERO)
	_stop.transform = panel_xf(0.06) * Transform3D(Basis.IDENTITY, dip if state != S.RUN else Vector3.ZERO)


func _process(dt: float) -> void :
	if Net.dedicated:
		return
	_view_clock += dt
	var moved =  0.0
	for i in 4:
		_far_k[i] = move_toward(_far_k[i], float(jaws[i]), dt / JAW_TIME)
		_near_k[i] = move_toward(_near_k[i], float(pins[i]), dt / JAW_TIME)
		moved = maxf(moved, absf(ext[i] - _ext_was[i]) / maxf(dt, 0.0001))
		_ext_was[i] = ext[i]
	_band_k = move_toward(_band_k, 1.0 if strapped else 0.0, dt / BAND_TIME)
	_press_k = move_toward(_press_k, 0.0, dt * 4.0)
	_moving = lerpf(_moving, 1.0 if moved > 0.005 else 0.0, minf(1.0, dt * 8.0))
	_place()
	var busy =  state == S.RUN or state == S.BACK
	var flash =  0.5 + 0.5 * sin(_view_clock * 9.0) if busy else 0.0
	_lamp_mat.emission_energy_multiplier = flash * 4.0
	_lamp.visible = busy
	_lamp.light_energy = flash * 0.9
	_loop("mach_motor_loop", maxf(0.55 * _moving, 0.35 + 0.65 * effort) if busy else 0.0, lerpf(1.12, 0.8, effort), -3.0, dt)
	_loop("mach_strain_loop", clampf((effort - 0.45) / 0.55, 0.0, 1.0) if state == S.RUN else 0.0, 1.0, -4.0, dt)
