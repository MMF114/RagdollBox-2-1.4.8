class_name Vehicle
extends RigidBody3D

signal changed(kind: String, data: Dictionary)

const LAMP_NAMES =  ["Lamp_FL", "Lamp_FR", "Lamp_RL", "Lamp_RR"]
const AIR_RHO =  1.225
const SURFACE_GRIP =  {"concrete": 1.0, "metal": 0.75, "wood": 0.85, "grass": 0.6, "dirt": 0.7, "sand": 0.55, 
	"glass": 0.7, "flesh": 0.45}
const STEER_WHEEL_TURN =  2.1
const REVERSE_HOLD =  0.25
const ANALOG_STEER_RATE =  7.0

const DOOR_OPEN =  1.15
const DOOR_SPEED =  2.6
const LID_SPEED =  1.3
const DOOR_REACH =  0.55
const OPEN_NEED =  0.8
const BLOCK_MASS =  40.0
const BLOCK_RECHECK =  0.2
const PANEL_PICK =  0.04
const UPRIGHT_MIN =  0.5
const ENTER_SPEED_MAX =  3.0
const ENTER_SPIN_MAX =  0.8
const ENTER_WHEELS =  3
const ENTER_REACH =  2.4
const STEP_MAX =  0.45
const STAND_RADIUS =  0.24
const GROUND_PROBE =  1.2
const EXIT_OUT =  0.45
const EXIT_BACK =  0.78
const EXIT_RISE =  0.6
const EXIT_DROP =  1.2
const EXIT_STEP_UP =  0.9
const EXIT_NEAR =  [0.5, 0.95]
const EXIT_FAR =  [1.5, 2.2]
const EXIT_FLOOR_MIN =  0.64
const EXIT_OVER =  0.45
const SEAT_ORDER =  ["driver", "front_right", "rear_left", "rear_right"]
const BUMP_DV =  1.5
const BLAST_MASS =  250.0
const DENT_PATCH =  0.12
const DENT_WARM_SPEED =  2.0
const DENT_WARM_BUDGET =  1500
const DENT_IDLE_BUDGET =  400
const CRASH_DV =  5.0
const COAST_STOP =  0.5
const REST_SPEED =  0.05
const REST_SPIN =  0.05
const REST_TIME =  1.0
const SUSP_MAX_G =  8.0
const WHEEL_BREAK_SPEED =  11.0
const WHEEL_HULL_THICK =  0.04
const GRIP_RADIUS =  0.92
const GRIP_RISE =  0.17
const MARK_USE =  0.93
const MARK_LIMIT =  0.3
const MARK_WIDTH =  0.85
const MARK_ROLL =  0.3
const MARK_ROLL_SPEED =  0.4
const MARK_SOFT =  ["grass", "ground", "sand", "dirt"]
const AIR_ROLL_ACCEL =  1.1
const AIR_ROLL_RATE =  1.1
const AIR_PITCH_ACCEL =  0.7
const AIR_PITCH_RATE =  0.8
const RENDER_TAU =  0.07
const BLAME_DV =  2.0
const BLAME_AFTER =  3.0

enum NetRole{AUTH, REPLICA, PREDICT}

static var prof_usec =  0
static var seat_offset =  Vector3.ZERO

var net_role =  NetRole.AUTH
var net_v =  Vector3.ZERO
var net_w =  Vector3.ZERO
var net_spin =  false
var net_moved =  true
var render_offset =  Transform3D.IDENTITY
var pre =  PackedFloat32Array()
var _model_base =  Transform3D.IDENTITY
var _sx =  Transform3D.IDENTITY
var _slv =  Vector3.ZERO
var _sav =  Vector3.ZERO
var _sim =  false
var _sf =  Vector3.ZERO
var _st =  Vector3.ZERO
var vid =  "Sedan"
var paint =  Color(0, 0, 0, 0)
var def: VehicleDef
var model: Node3D
var wheels: Array[VehicleWheel] = []
var shapes =  {}

var in_throttle =  0.0
var in_brake =  0.0
var in_steer =  0.0
var in_handbrake =  false
var analog_steer =  false
var controlled =  false
var towed =  0.0
var parked =  0.0
var _rest_t =  0.0

var throttle =  0.0
var brake =  0.0
var handbrake =  false
var steer =  0.0
var gear =  1
var rpm =  800.0
var shift_left =  0.0
var speed =  0.0
var forward_speed =  0.0
var grounded_count =  0
var lights =  false
var wheelbase =  3.3
var track =  1.7

var _reverse_hold =  0.0
var _ray =  PhysicsRayQueryParameters3D.new()
var _steer_node: Node3D
var _steer_axis =  Vector3.BACK
var lamps: Array[MeshInstance3D] = []
var _lamp_state =  -1
var _spots: Array[SpotLight3D] = []
var _gravity =  9.8
var occupants =  {}
var horn =  false
var wrecked =  false
var burning =  false
var audio: VehicleAudio
var damage: VehicleDamage
var dents: VehicleDents
var panels =  {}
var _pk =  {}
var _pwant =  {}
var _pdrive =  {}
var _pcheck =  {}
var _engine_brake =  0.0
var _fx: VehicleFX
var _v_prev =  Vector3.ZERO
var _w_prev =  Vector3.ZERO
var _touching =  {}
var _f_sum =  Vector3.ZERO
var _sensed =  false
var impact_dv =  0.0
var _spark_t =  0.0
var _last_driver: Node = null
var _left_at =  - INF
var _blood_targets: Array = []
var blood_warm =  false
static var _lamp_halves =  {}


func _ready() -> void :
	process_physics_priority = 50
	def = VehicleDef.get_def(vid)
	if paint.a <= 0.0:
		paint = VehicleLook.pick_random()
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_build_body()
	_build_model()
	_build_wheels()
	damage = VehicleDamage.new(self)
	dents = VehicleDents.new(self)
	_ray.collision_mask = collision_mask
	_ray.exclude = [get_rid()]
	_ray.hit_back_faces = false
	add_to_group("vehicles")
	if not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		_fx = VehicleFX.of(self)
	audio = VehicleAudio.new()
	audio.name = "Audio"
	audio.car = self
	add_child(audio)


func _build_body() -> void :
	mass = def.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = def.com
	var b: Dictionary = def.data.get("bounds", {})
	var dims =  Vector3(2.1, 1.4, 5.1)
	if not b.is_empty():
		dims = VehicleDef.v3(b["max"]) - VehicleDef.v3(b["min"])
		dims.y *= 0.8
	inertia = Vector3(dims.y * dims.y + dims.z * dims.z, dims.x * dims.x + dims.z * dims.z, 
		dims.x * dims.x + dims.y * dims.y) * mass / 12.0 * def.inertia_k
	continuous_cd = true
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 8
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.05
	collision_layer = 1
	collision_mask = 1
	var pm =  PhysicsMaterial.new()
	pm.friction = 0.5
	pm.bounce = 0.05
	physics_material_override = pm
	set_meta("surface", "metal")
	var bay =  CarBay.fits(vid)
	for h in def.hulls():
		if bay and CarBay.REPLACED.has(String(h["name"])):
			continue
		_add_hull(String(h["name"]), VehicleDef.points(h["points"]), Transform3D.IDENTITY)
	if bay:
		for h: Array in CarBay.hulls():
			_add_hull(String(h[0]), h[1] as PackedVector3Array, Transform3D.IDENTITY)
	for g in def.glass():
		_add_hull(String(g["name"]), VehicleDef.points(g["points"]), Transform3D.IDENTITY)
	var sw: Dictionary = def.data.get("steering_wheel", {})
	if not sw.is_empty():
		_add_hull("steering_wheel", _disk(VehicleDef.v3(sw["hub"]), VehicleDef.v3(sw["axis"]).normalized(), 
			float(sw["radius"]), WHEEL_HULL_THICK), Transform3D.IDENTITY)
	for d in def.doors():
		var t =  Transform3D(Basis(), VehicleDef.v3(d["hinge"]))
		_add_hull(String(d["name"]), VehicleDef.points(d["points"]), t)
		for g in d["glass"]:
			_add_hull(String(g["name"]), VehicleDef.points(g["points"]), t)
	for l in def.lids():
		_add_hull(String(l["name"]), VehicleDef.points(l["points"]), Transform3D(Basis(), VehicleDef.v3(l["hinge"])))
	for bp in def.bumpers():
		_add_hull(String(bp["name"]), VehicleDef.points(bp["points"]), Transform3D(Basis(), VehicleDef.v3(bp["center"])))
	_build_panels()


static func _disk(c: Vector3, axis: Vector3, r: float, thick: float) -> PackedVector3Array:
	var x =  axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var y =  axis.cross(x)
	var out =  PackedVector3Array()
	for i in 12:
		var a =  TAU * i / 12.0
		var p =  c + (x * cos(a) + y * sin(a)) * r
		out.append(p + axis * thick * 0.5)
		out.append(p - axis * thick * 0.5)
	return out


func _add_hull(id: String, pts: PackedVector3Array, t: Transform3D) -> void :
	var shape =  ConvexPolygonShape3D.new()
	shape.points = pts
	var cs =  CollisionShape3D.new()
	cs.name = "Shape_" + id
	cs.shape = shape
	cs.transform = t
	add_child(cs)
	shapes[id] = cs


func _build_model() -> void :
	model = def.scene.instantiate() as Node3D
	model.name = "Model"
	add_child(model)
	_model_base = model.transform
	CarBay.dress(model, vid)
	VehicleLook.apply(model, paint)
	for n in model.find_children("*_Fine", "MeshInstance3D", true, false):
		(n as Node3D).visible = false
	_steer_node = model.get_node_or_null("SteeringWheel") as Node3D
	var sw: Dictionary = def.data.get("steering_wheel", {})
	if not sw.is_empty():
		_steer_axis = VehicleDef.v3(sw["axis"]).normalized()
	_split_lamps()
	for l in def.data.get("lamps", []):
		if l["name"] != "Lamp_Front":
			continue
		var c =  VehicleDef.v3(l["center"])
		for sx in [-0.6, 0.6]:
			var sp =  SpotLight3D.new()
			sp.position = Vector3(sx, c.y, c.z - 0.05)
			sp.rotation = Vector3(deg_to_rad(-6.0), 0.0, 0.0)
			sp.spot_range = 40.0
			sp.spot_angle = 32.0
			sp.light_energy = 3.0
			sp.light_color = VehicleLook.LAMP_FRONT_ON
			sp.shadow_enabled = false
			sp.visible = false
			add_child(sp)
			_spots.append(sp)


func _build_wheels() -> void :
	var zf =  0.0
	var zr =  0.0
	var nf =  0
	var nr =  0
	var xl =  0.0
	var xr =  0.0
	for w in def.wheels():
		var c =  VehicleDef.v3(w["center"])
		if w["front"]:
			zf += c.z
			nf += 1
		else:
			zr += c.z
			nr += 1
		if w["side"] == "left":
			xl = c.x
		else:
			xr = c.x
	zf /= maxf(nf, 1)
	zr /= maxf(nr, 1)
	wheelbase = absf(zr - zf)
	track = absf(xr - xl)
	var front_frac =  clampf((zr - def.com.z) / (zr - zf), 0.2, 0.8)
	for w in def.wheels():
		var vw =  VehicleWheel.new()
		vw.name = String(w["name"])
		vw.node = model.get_node_or_null(vw.name) as Node3D
		vw.rest = VehicleDef.v3(w["center"])
		vw.radius = float(w["radius"])
		vw.width = float(w["width"])
		vw.front = bool(w["front"])
		vw.left = w["side"] == "left"
		vw.driven = (vw.front and def.drive_front) or ( not vw.front and def.drive_rear)
		vw.hard = vw.rest + Vector3.UP * def.bump_travel
		vw.m_corner = def.mass * (front_frac if vw.front else 1.0 - front_frac) * 0.5
		var om =  TAU * (def.spring_hz_front if vw.front else def.spring_hz_rear)
		vw.k = vw.m_corner * om * om
		var sag =  _gravity / (om * om)
		vw.l_max = def.bump_travel + sag
		vw.length = def.bump_travel
		vw.comp = sag
		vw.comp_prev = sag
		var crit =  2.0 * sqrt(vw.k * vw.m_corner)
		vw.c_bump = crit * def.damp_bump
		vw.c_reb = crit * def.damp_rebound
		if vw.node != null:
			var hb =  VehicleHitbox.new()
			hb.name = "Hit"
			hb.car = self
			hb.set_meta("net_skip", true)
			hb.wheel = wheels.size()
			hb.collision_layer = Player.HITBOX_LAYER
			hb.collision_mask = 0
			hb.set_meta("surface", "wood")
			var hcs =  CollisionShape3D.new()
			var cyl =  CylinderShape3D.new()
			cyl.radius = vw.radius
			cyl.height = vw.width
			hcs.shape = cyl
			hcs.basis = Basis(Vector3.BACK, PI * 0.5)
			hb.add_child(hcs)
			model.add_child(hb)
			hb.position = vw.node.position
			vw.hitbox = hb
		wheels.append(vw)


func set_controls(throttle_in: float, brake_in: float, steer_in: float, hand: bool, analog =  false) -> void :
	in_throttle = clampf(throttle_in, 0.0, 1.0)
	in_brake = clampf(brake_in, 0.0, 1.0)
	in_steer = clampf(steer_in, -1.0, 1.0)
	in_handbrake = hand
	analog_steer = analog
	if controlled and sleeping and (in_throttle > 0.0 or in_brake > 0.0 or absf(in_steer) > 0.0):
		sleeping = false


func set_lights(on: bool) -> void :
	lights = on
	_lamp_state = -1
	_lamps()


func _split_lamps() -> void :
	lamps.clear()
	for src_name in ["Lamp_Front", "Lamp_Rear"]:
		var src =  model.get_node_or_null(src_name) as MeshInstance3D
		var halves: Array[ArrayMesh] = [ArrayMesh.new(), ArrayMesh.new()]
		var key =  src.mesh.get_instance_id() if src != null and src.mesh != null else 0
		if _lamp_halves.has(key):
			halves = _lamp_halves[key]
		elif src != null and src.mesh != null:
			for si in src.mesh.get_surface_count():
				var a =  src.mesh.surface_get_arrays(si)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				if idx.is_empty():
					idx.resize(v.size())
					for k in v.size():
						idx[k] = k
				var sides: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
				for t in range(0, idx.size(), 3):
					var mid =  (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
					var side =  0 if (src.transform * mid).x < 0.0 else 1
					sides[side].append_array(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
				for side in 2:
					if sides[side].is_empty():
						continue
					var b =  a.duplicate()
					b[Mesh.ARRAY_INDEX] = sides[side]
					var hm =  halves[side]
					hm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
					hm.surface_set_material(hm.get_surface_count() - 1, src.mesh.surface_get_material(si))
			_lamp_halves[key] = halves
		for side in 2:
			var mi =  MeshInstance3D.new()
			mi.name = LAMP_NAMES[lamps.size()]
			if src != null:
				mi.mesh = halves[side] if halves[side].get_surface_count() > 0 else null
				mi.transform = src.transform
				src.get_parent().add_child(mi)
				if mi.mesh != null:
					for k in mi.mesh.get_surface_count():
						mi.set_surface_override_material(k, VehicleLook.material(VehicleLook.kind_of(mi.mesh, k), paint))
			lamps.append(mi)
		if src != null:
			src.mesh = null


func lamp_center(i: int) -> Vector3:
	var mi =  lamps[i] if i < lamps.size() else null
	if mi == null or mi.mesh == null:
		return Vector3.ZERO
	return mi.transform * mi.mesh.get_aabb().get_center()


func net_entity() -> NetEntity:
	return NetVehicle.new(self)


func net_write(w: NetWriter) -> void :
	w.u32(Color(paint, 1.0).to_rgba32())


func net_read(r: NetReader) -> void :
	var c =  Color.hex(r.u32())
	if not r.ok:
		return
	paint = c
	if model != null:
		VehicleLook.repaint(model, paint)


func authority() -> bool:
	return net_role == NetRole.AUTH


func velocity() -> Vector3:
	return net_v if net_role == NetRole.REPLICA else linear_velocity


func spin() -> Vector3:
	return net_w if net_role == NetRole.REPLICA else angular_velocity


func point_velocity(at: Vector3) -> Vector3:
	return velocity() + spin().cross(at - global_transform * center_of_mass)


func _physics_process(dt: float) -> void :
	if damage != null:
		damage.tick(dt)
		damage.glass_near(dt)
		if _deflating() and sleeping and authority():
			sleeping = false
	if net_role == NetRole.REPLICA:
		_replica_step(dt)
		return
	if freeze or (sleeping and not controlled):
		return
	if collision_mask & 1:
		var m =  MapOutskirts.mask(global_position, collision_mask)
		if m != collision_mask:
			collision_mask = m
	var t0 =  Time.get_ticks_usec()
	_step(dt)
	_settle(dt)
	prof_usec += Time.get_ticks_usec() - t0


func _deflating() -> bool:
	for w in wheels:
		if w.popped and w.deflate < 1.0:
			return true
	return false


func _settle(dt: float) -> void :
	if controlled or towed > 0.0 or driver_node() != null or not can_sleep or _deflating() or linear_velocity.length() > REST_SPEED or angular_velocity.length() > REST_SPIN:
		_rest_t = 0.0
		return
	_rest_t += dt
	if _rest_t >= REST_TIME:
		_rest_t = 0.0
		sleeping = true


func _step(dt: float) -> void :
	_strike_people(dt)
	_sx = global_transform
	_slv = linear_velocity
	_sav = angular_velocity
	_sense_impact(dt)
	if damage != null and not Net.is_client():
		damage.doors_ahead(dt)
		damage.contacts(dt)
	pre = pre_state()
	_forces(dt)
	_visuals(dt)


func pre_state() -> PackedFloat32Array:
	var out =  PackedFloat32Array([gear, shift_left, rpm, steer, _reverse_hold])
	for w in wheels:
		out.append(w.comp)
		out.append(w.length)
	for w in wheels:
		out.append(w.deflate)
	out.append(damage.engine if damage != null else 1.0)
	return out


func load_pre(p: PackedFloat32Array) -> void :
	var n =  wheels.size()
	if p.size() < 5 + n * 3 + 1:
		return
	gear = int(p[0])
	shift_left = p[1]
	rpm = p[2]
	steer = p[3]
	_reverse_hold = p[4]
	for i in n:
		wheels[i].comp = p[5 + i * 2]
		wheels[i].length = p[6 + i * 2]
		wheels[i].deflate = p[5 + n * 2 + i]
	if damage != null and not damage.exploded:
		damage.engine = p[5 + n * 3]


func controls_now() -> PackedFloat32Array:
	return PackedFloat32Array([in_throttle, in_brake, in_steer, 1.0 if in_handbrake else 0.0, 1.0 if analog_steer else 0.0, 
		1.0 if controlled else 0.0])


func load_controls(c: PackedFloat32Array) -> void :
	in_throttle = c[0]
	in_brake = c[1]
	in_steer = c[2]
	in_handbrake = c[3] > 0.5
	analog_steer = c[4] > 0.5
	controlled = c[5] > 0.5


func sim_load(xf: Transform3D, lv: Vector3, av: Vector3, p: PackedFloat32Array) -> void :
	_sx = xf
	_slv = lv
	_sav = av
	load_pre(p)


func sim_step(dt: float) -> void :
	_sim = true
	_sf = Vector3.ZERO
	_st = Vector3.ZERO
	_forces(dt)
	_integrate(dt)
	for w in wheels:
		if w.popped or (w.deflate > 0.0 and w.deflate < 1.0):
			w.deflate = move_toward(w.deflate, 1.0, dt / VehicleDamage.DEFLATE_TIME)
	_sim = false


func sim_xf() -> Transform3D:
	return _sx


func sim_lv() -> Vector3:
	return _slv


func sim_av() -> Vector3:
	return _sav


func _integrate(dt: float) -> void :
	var b =  _sx.basis.orthonormalized()
	var com =  _sx * center_of_mass
	_slv += (Vector3.DOWN * _gravity * gravity_scale + _sf / mass) * dt
	var lt =  b.transposed() * _st
	_sav += b * Vector3(lt.x / inertia.x, lt.y / inertia.y, lt.z / inertia.z) * dt
	_slv *= maxf(0.0, 1.0 - linear_damp * dt)
	_sav *= maxf(0.0, 1.0 - angular_damp * dt)
	var a =  _sav.length() * dt
	var nb =  b
	if a > 1e-06:
		nb = Basis(Quaternion(_sav / _sav.length(), a) * b.get_rotation_quaternion())
	com += _slv * dt
	_sx = Transform3D(nb, com - nb * center_of_mass)


func _push(force: Vector3, at: Vector3) -> void :
	if _sim:
		_sf += force
		_st += (at - _sx * center_of_mass).cross(force)
		return
	apply_force(force, at - global_position)
	_f_sum += force


func _push_central(force: Vector3) -> void :
	if _sim:
		_sf += force
		return
	apply_central_force(force)
	_f_sum += force


func _push_torque(t: Vector3) -> void :
	if _sim:
		_st += t
		return
	apply_torque(t)


func _forces(dt: float) -> void :
	var xf =  _sx
	var up =  xf.basis.y
	var com_w =  xf * center_of_mass
	var local_v =  xf.basis.inverse() * _slv
	forward_speed = - local_v.z
	speed = _slv.length()
	_controls(dt)
	_steering(dt)
	var torque =  _engine(dt)
	var space =  get_world_3d().direct_space_state
	grounded_count = 0
	for w in wheels:
		_cast(w, xf, up, space)
	if damage != null and not Net.is_client() and not _sim:
		for i in wheels.size():
			if wheels[i].land_speed > WHEEL_BREAK_SPEED:
				damage.detach_wheel(i, Vector3.ZERO)
	_suspension(dt)
	var per =  0
	for w in wheels:
		if w.driven and not w.broken:
			per += 1
	for w in wheels:
		_tire(w, xf, up, com_w, dt, torque / maxf(per, 1) if w.driven else 0.0)
	_aero()
	_air(xf)


func _controls(dt: float) -> void :
	towed = maxf(towed - dt, 0.0)
	parked = maxf(parked - dt, 0.0)
	if not controlled:
		throttle = 0.0
		if towed > 0.0 or (driver_node() != null and speed > COAST_STOP and parked <= 0.0):
			brake = 0.0
			handbrake = false
		else:
			brake = 1.0 if speed < 2.0 or parked > 0.0 else 0.0
			handbrake = true
		return
	handbrake = in_handbrake
	if gear > 0:
		throttle = in_throttle
		brake = in_brake
		if in_brake > 0.1 and in_throttle < 0.1 and forward_speed < 0.8:
			_reverse_hold += dt
			if _reverse_hold > REVERSE_HOLD:
				gear = -1
				_reverse_hold = 0.0
		else:
			_reverse_hold = 0.0
	else:
		throttle = in_brake
		brake = in_throttle
		if in_throttle > 0.1 and in_brake < 0.1 and forward_speed > -0.8:
			_reverse_hold += dt
			if _reverse_hold > REVERSE_HOLD:
				gear = 1
				_reverse_hold = 0.0
		else:
			_reverse_hold = 0.0


func _steering(dt: float) -> void :
	var target =  in_steer if controlled else 0.0
	if analog_steer:
		steer = move_toward(steer, target, ANALOG_STEER_RATE * dt)
	elif absf(target) > 0.01 and signf(target) == signf(steer) or absf(steer) < 0.001:
		steer = move_toward(steer, target, def.steer_rate * dt)
	else:
		steer = move_toward(steer, target, (def.steer_rate + def.steer_return) * dt)
	_wheel_steer()


func _wheel_steer() -> void :
	var v =  maxf(absf(forward_speed), 1.0)
	var lock =  minf(def.steer_max, atan(wheelbase * def.mu_peak * _gravity / (v * v)) + def.slip_angle_peak * def.steer_slip_k)
	var delta =  steer * lock
	for w in wheels:
		if not w.front:
			w.steer = 0.0
			continue
		if absf(delta) < 0.0005:
			w.steer = 0.0
			continue
		var r =  wheelbase / tan(absf(delta))
		var inner =  atan(wheelbase / maxf(r - track * 0.5, 0.1))
		var outer =  atan(wheelbase / (r + track * 0.5))
		var is_inner =  (delta > 0.0) == w.left
		w.steer = signf(delta) * (inner if is_inner else outer)


func gear_ratio() -> float:
	if gear < 0:
		return def.reverse_gear * def.final_drive
	return float(def.gears[clampi(gear - 1, 0, def.gears.size() - 1)]) * def.final_drive


func _engine(dt: float) -> float:
	var r =  wheels[0].radius if not wheels.is_empty() else 0.4
	var ratio =  gear_ratio()
	var wheel_rpm =  absf(forward_speed) / r * 60.0 / TAU
	var target =  wheel_rpm * ratio
	var launch =  lerpf(def.idle_rpm, 2800.0, throttle)
	if target < launch and throttle > 0.05:
		target = launch
	target = maxf(target, def.idle_rpm)
	rpm = lerpf(rpm, minf(target, def.redline_rpm + 150.0), clampf(dt * 12.0, 0.0, 1.0))
	if shift_left > 0.0:
		shift_left -= dt
	elif gear > 0:
		if wheel_rpm * ratio > def.shift_up_rpm and gear < def.gears.size() and throttle > 0.2:
			gear += 1
			shift_left = def.shift_time
		elif gear > 1:
			var lower =  float(def.gears[gear - 2]) * def.final_drive
			if wheel_rpm * ratio < def.shift_down_rpm and wheel_rpm * lower < def.shift_up_rpm * 0.85:
				gear -= 1
				shift_left = def.shift_time * 0.6
	var thr =  throttle
	if rpm >= def.redline_rpm:
		thr = 0.0
	var frac =  clampf((rpm - def.idle_rpm) / (def.redline_rpm - def.idle_rpm), 0.0, 1.0)
	_engine_brake = (1.0 - thr) * 0.12 * def.torque_at(rpm) * frac * ratio * def.drivetrain_eff / r
	if shift_left > 0.0:
		_engine_brake = 0.0
		return 0.0
	var t =  thr * def.torque_at(rpm) * ratio * def.drivetrain_eff * (damage.power_k() if damage != null else 1.0)
	return - t if gear < 0 else t


func _cast(w: VehicleWheel, xf: Transform3D, up: Vector3, space: PhysicsDirectSpaceState3D) -> void :
	var was =  w.grounded
	w.land_speed = 0.0
	if w.broken:
		w.grounded = false
		w.load = 0.0
		w.ground = null
		return
	var hard_w =  xf * w.hard
	var fwd =  - (xf.basis * Basis(Vector3.UP, w.steer)).z
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var rad =  w.eff_radius()
	var best =  INF
	var hit =  {}
	var lead =  0.0
	if forward_speed > 0.3:
		lead = 0.5
	elif forward_speed < -0.3:
		lead = -0.5
	for o in ([0.0, lead] if lead != 0.0 else [0.0]):
		var s: float = o * rad
		var from =  hard_w + fwd * s
		_ray.from = from
		_ray.to = from - up * (w.l_max + rad)
		var r =  space.intersect_ray(_ray)
		if not r.is_empty() and (r["collider"] as Object).has_meta("debris"):
			r = _cast_past_debris(space, r)
		if r.is_empty():
			continue
		var l =  from.distance_to(r["position"]) - sqrt(rad * rad - s * s)
		if l < best:
			best = l
			hit = r
	w.comp_prev = w.comp
	if hit.is_empty():
		w.grounded = false
		w.length = move_toward(w.length, w.l_max, 0.02)
		w.comp = w.l_max - w.length
		w.load = 0.0
		w.ground = null
		return
	w.grounded = true
	grounded_count += 1
	w.length = best
	w.comp = w.l_max - best
	w.point = hit["position"]
	w.normal = hit["normal"]
	w.ground = hit["collider"]
	w.surface = _grip_of(w.ground)
	if not was:
		var vp =  _slv + _sav.cross(w.point - xf * center_of_mass)
		if w.ground is RigidBody3D:
			vp -= (w.ground as RigidBody3D).linear_velocity
		w.land_speed = maxf(0.0, - vp.dot(w.normal))


func _cast_past_debris(space: PhysicsDirectSpaceState3D, r: Dictionary) -> Dictionary:
	var ex: Array[RID] = [get_rid()]
	for i in 4:
		if r.is_empty() or not (r["collider"] as Object).has_meta("debris"):
			break
		ex.append(r["rid"])
		_ray.exclude = ex
		r = space.intersect_ray(_ray)
	_ray.exclude = [get_rid()]
	return r


func _grip_of(o: Object) -> float:
	if o == null or not (o is Node) or not (o as Node).has_meta("surface"):
		return 0.95
	return float(SURFACE_GRIP.get(String((o as Node).get_meta("surface")), 0.9))


func _suspension(dt: float) -> void :
	for w in wheels:
		if not w.grounded:
			continue
		var v =  (w.comp - w.comp_prev) / dt
		var f =  w.k * w.comp + (w.c_bump if v > 0.0 else w.c_reb) * v
		if w.length < 0.02:
			f += w.k * 6.0 * (0.02 - w.length)
		w.load = clampf(f, 0.0, w.m_corner * _gravity * SUSP_MAX_G)
	for front in [true, false]:
		var l: VehicleWheel = null
		var r: VehicleWheel = null
		for w in wheels:
			if w.front == front:
				if w.left:
					l = w
				else:
					r = w
		if l == null or r == null or not (l.grounded and r.grounded):
			continue
		var k_arb =  (def.arb_front if front else def.arb_rear) * (l.k + r.k) * 0.5
		var f =  k_arb * (l.comp - r.comp)
		l.load = maxf(l.load + f, 0.0)
		r.load = maxf(r.load - f, 0.0)


func _tire(w: VehicleWheel, xf: Transform3D, up: Vector3, com_w: Vector3, dt: float, drive: float) -> void :
	if w.broken:
		return
	var rad =  w.eff_radius()
	if not w.grounded:
		w.skid = 0.0
		w.slide_v = 0.0
		w.use = 0.0
		if w.driven and throttle > 0.1 and shift_left <= 0.0:
			w.omega = move_toward(w.omega, rpm / gear_ratio() * TAU / 60.0 * signf(drive), 60.0 * dt)
		elif handbrake and not w.front:
			w.omega = 0.0
		else:
			w.omega = move_toward(w.omega, 0.0, 2.0 * dt)
		return
	var n =  w.normal
	if n.dot(up) < 0.2:
		n = up
	var fdir =  - (xf.basis * Basis(Vector3.UP, w.steer)).z
	var fl =  (fdir - n * fdir.dot(n)).normalized()
	var fs =  n.cross(fl)
	var rel =  w.point - com_w
	var v =  _slv + _sav.cross(rel)
	if w.ground is RigidBody3D:
		var gb =  w.ground as RigidBody3D
		v -= gb.linear_velocity + gb.angular_velocity.cross(w.point - gb.global_transform * gb.center_of_mass)
	var vl =  v.dot(fl)
	var vs =  v.dot(fs)
	var fmax =  def.mu_peak * w.surface * w.grip() * w.load
	var stiff =  1.0 if w.front else def.rear_slip_k
	var alpha =  atan2(vs, maxf(absf(vl), def.slip_v_min / stiff))
	var peak =  def.slip_angle_peak * stiff
	var f_lat =  - signf(alpha) * fmax * VehicleWheel.mf(absf(alpha) / peak)
	var f_drive =  drive / rad
	var bias =  def.brake_front if w.front else 1.0 - def.brake_front
	var brake_f =  brake * def.brake_force * bias * 0.5
	var resist =  def.rolling * w.load + (_engine_brake * 0.5 if w.driven else 0.0) + w.deflate * 0.04 * w.load
	var lock =  handbrake and not w.front
	if lock:
		resist += def.handbrake_force * 0.5
	var stop =  - vl * w.m_corner / dt
	var f_long =  f_drive + clampf(stop, - (resist + brake_f), resist + brake_f)
	var spin_extra =  0.0
	var total =  sqrt(f_long * f_long + f_lat * f_lat)
	w.use = total / fmax if fmax > 0.0 else 0.0
	if lock and absf(vl) + absf(vs) > 0.6:
		var vp =  Vector2(vl, vs)
		var fv =  - vp.normalized() * fmax * def.slide_ratio
		f_long = fv.x
		f_lat = fv.y
		w.omega = 0.0
		w.skid = clampf(vp.length() / 6.0, 0.0, 1.0)
		w.slide_v = vp.length()
	else:
		if brake_f > 0.0 and f_drive == 0.0 and total > fmax:
			var avail =  sqrt(maxf(fmax * fmax - f_lat * f_lat, 0.0)) * 0.95
			f_long = clampf(f_long, - avail, avail)
			total = sqrt(f_long * f_long + f_lat * f_lat)
		if total > fmax and fmax > 0.0:
			var over =  total / fmax
			var k =  fmax / total * lerpf(1.0, def.slide_ratio, clampf(over - 1.0, 0.0, 1.0))
			if f_drive != 0.0 and absf(f_drive) > fmax * 0.5:
				spin_extra = (absf(f_drive) - fmax * 0.5) / fmax * 12.0 * signf(f_drive)
			f_long *= k
			f_lat *= k
			w.skid = clampf((over - 1.0) * 2.0, 0.0, 1.0)
		else:
			w.skid = clampf((absf(alpha) / peak - 1.2) * 0.8, 0.0, 1.0)
		w.slide_v = absf(vs) if w.skid > 0.0 else 0.0
		w.omega = vl / rad + spin_extra
	var force =  fl * f_long + fs * f_lat + up * w.load
	_push(force, w.point)
	if not _sim and w.ground is RigidBody3D and not (w.ground as RigidBody3D).freeze:
		var gb2 =  w.ground as RigidBody3D
		gb2.apply_force( - force, w.point - gb2.global_position)
		var dp =  gb2 as DollPart
		if dp != null and dp.ragdoll != null and dp.ragdoll.is_attached(dp.part_name) and dp.ragdoll.is_dynamic(dp.part_name):
			DollCrush.of(dp.ragdoll).press(dp.part_name, w.load, w.point, - up)


func _aero() -> void :
	var v =  _slv
	var s =  v.length()
	if s < 0.5:
		return
	var drag =  - v * s * 0.5 * AIR_RHO * def.cd * def.frontal_area
	_push_central(drag)


func _air(xf: Transform3D) -> void :
	if not controlled or grounded_count > 1:
		return
	var roll =  in_steer
	var pitch =  in_brake - in_throttle
	if absf(roll) < 0.01 and absf(pitch) < 0.01:
		return
	var w =  xf.basis.inverse() * _sav
	var tz =  roll * inertia.z * AIR_ROLL_ACCEL * clampf(1.0 - w.z * signf(roll) / AIR_ROLL_RATE, 0.0, 1.0)
	var tx =  pitch * inertia.x * AIR_PITCH_ACCEL * clampf(1.0 - w.x * signf(pitch) / AIR_PITCH_RATE, 0.0, 1.0)
	_push_torque(xf.basis.z * tz + xf.basis.x * tx)


func _visuals(dt: float) -> void :
	_spark_t -= dt
	for w in wheels:
		if _fx != null:
			_tire_marks(w)
		if w.node == null or w.broken:
			continue
		w.spin = wrapf(w.spin - w.omega * dt, - PI, PI)
		var len =  clampf(w.length, -0.02, w.l_max)
		w.node.position = w.hard - Vector3.UP * (len + w.radius - w.eff_radius())
		if w.hitbox != null:
			w.hitbox.transform = Transform3D(Basis(Vector3.UP, w.steer), w.node.position)
		var squash =  1.0 - (w.radius - w.eff_radius()) / w.radius
		w.node.basis = Basis(Vector3.UP, w.steer) * Basis.from_scale(Vector3(1.0, squash, 1.0)) * Basis(Vector3.RIGHT, w.spin)
	if _spark_t <= 0.0:
		_spark_t = 0.06
	if _steer_node != null:
		_steer_node.basis = Basis(_steer_axis, steer * STEER_WHEEL_TURN)
	_lamps()


func _replica_step(dt: float) -> void :
	if not net_moved:
		_lamps()
		return
	net_moved = false
	var xf =  global_transform
	var up =  xf.basis.y
	forward_speed = - (xf.basis.inverse() * net_v).z
	speed = net_v.length()
	_wheel_steer()
	var space =  get_world_3d().direct_space_state
	grounded_count = 0
	for w in wheels:
		_cast(w, xf, up, space)
		if net_spin or w.broken:
			continue
		w.skid = 0.0
		w.slide_v = 0.0
		w.use = 0.0
		if w.grounded:
			var fdir =  - (xf.basis * Basis(Vector3.UP, w.steer)).z
			w.omega = point_velocity(w.point).dot(fdir) / w.eff_radius()
		else:
			w.omega = move_toward(w.omega, 0.0, 2.0 * dt)
	_visuals(dt)


func _lamps() -> void :
	var out =  damage.lamps_out if damage != null else 0
	var state =  (1 if brake > 0.1 and controlled else 0) + (2 if lights else 0) + (out << 2)
	if state == _lamp_state or (damage != null and damage.scorched):
		return
	_lamp_state = state
	var rear =  3.0 if state & 1 else (0.8 if state & 2 else 0.0)
	for i in lamps.size():
		var mi =  lamps[i]
		if mi == null or mi.mesh == null:
			continue
		var m: Material
		if out & (1 << i):
			m = VehicleLook.material("lamp_broken")
		elif i < 2:
			m = VehicleLook.lamp("lamp_front", 4.0 if lights else 0.0)
		else:
			m = VehicleLook.lamp("lamp_rear", rear)
		for k in mi.mesh.get_surface_count():
			mi.set_surface_override_material(k, m)
	for k in _spots.size():
		_spots[k].visible = lights and not (out & (1 << k))


func relamp() -> void :
	_lamp_state = -1
	_lamps()


func _tire_marks(w: VehicleWheel) -> void :
	var key =  w.get_instance_id()
	if not w.grounded or w.broken or not _markable(w.ground):
		_fx.end(key)
		return
	var xf =  global_transform
	var n =  w.normal if w.normal.dot(xf.basis.y) > 0.2 else xf.basis.y
	var hub =  xf * (w.hard - Vector3.UP * w.length)
	var at =  hub - n * (hub - w.point).dot(n)
	var v =  point_velocity(at)
	var heading =  - (xf.basis * Basis(Vector3.UP, w.steer)).z
	var s =  maxf(w.skid, clampf((w.use - MARK_USE) / (1.0 - MARK_USE), 0.0, 1.0) * MARK_LIMIT)
	var soft =  MARK_SOFT.has(String((w.ground as Node).get_meta("ground", "")))
	if soft and v.length() > MARK_ROLL_SPEED:
		s = maxf(s, MARK_ROLL)
	_fx.mark(key, at, n, v, heading, w.width * MARK_WIDTH, s, soft)
	_fx.smoke(key, at, velocity(), w.skid, w.slide_v)
	if w.deflate > 0.9 and speed > 6.0 and _spark_t <= 0.0:
		_fx.sparks(at + n * 0.05, velocity(), 3)


static func _markable(o: Object) -> bool:
	if o == null or not (o is Node):
		return false
	if o is AnimatableBody3D or o is CharacterBody3D or o is Vehicle:
		return false
	if o is RigidBody3D:
		return (o as RigidBody3D).freeze
	return true


func speed_kmh() -> float:
	return speed * 3.6


func seat_local(seat_name: String) -> Transform3D:
	var s =  def.seat(seat_name)
	if s.is_empty():
		return Transform3D.IDENTITY
	var hip =  VehicleDef.v3(s["hip"])
	return Transform3D(Basis(), Vector3(hip.x, float(s["cushion_top"]), hip.z) + def.seat_fit(seat_name) + seat_offset)


func seat_xform(seat_name: String) -> Transform3D:
	return global_transform * seat_local(seat_name)


func predicted_xform(dt: float) -> Transform3D:
	var xf =  global_transform
	var com =  xf * center_of_mass
	var w =  angular_velocity
	var rot =  Basis(w.normalized(), w.length() * dt) if w.length_squared() > 1e-10 else Basis()
	return Transform3D(rot * xf.basis, com + linear_velocity * dt + rot * (xf.origin - com))


func wheel_grips() -> Array[Transform3D]:
	var out: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
	if _steer_node == null:
		return out
	var sw: Dictionary = def.data.get("steering_wheel", {})
	var rad =  float(sw.get("radius", 0.18)) * GRIP_RADIUS
	var hub =  _steer_node.global_position
	var axis =  (global_basis * _steer_axis).normalized()
	var up =  global_basis.y
	up = (up - axis * up.dot(axis)).normalized()
	var right =  up.cross(axis).normalized()
	var turn =  Basis(axis, steer * STEER_WHEEL_TURN)
	for i in 2:
		var side =  1.0 if i == 0 else -1.0
		var dir =  turn * (right * side * cos(GRIP_RISE) + up * sin(GRIP_RISE))
		var tangent =  turn * (up * cos(GRIP_RISE) - right * side * sin(GRIP_RISE))
		var z =  axis
		var y =  tangent
		var x =  y.cross(z).normalized()
		y = z.cross(x).normalized()
		out[i] = Transform3D(Basis(x, y, z), hub + dir * rad)
	return out


func shown_transform() -> Transform3D:
	return global_transform * render_offset


func net_correct(xf: Transform3D) -> void :
	var shown =  shown_transform()
	global_transform = xf
	render_offset = (xf.affine_inverse() * shown).orthonormalized()
	model.transform = render_offset * _model_base


func _decay_render(dt: float) -> void :
	if render_offset == Transform3D.IDENTITY:
		return
	var k =  1.0 - exp( - dt / RENDER_TAU)
	render_offset = render_offset.interpolate_with(Transform3D.IDENTITY, k)
	if render_offset.origin.length_squared() < 1e-08 and render_offset.basis.get_rotation_quaternion().get_angle() < 1e-05:
		render_offset = Transform3D.IDENTITY
	model.transform = render_offset * _model_base


func _process(dt: float) -> void :
	_decay_render(dt)
	if dents != null:
		dents.process(dt)
		if not dents.warmed:
			dents.warm(DENT_WARM_BUDGET if controlled and speed > DENT_WARM_SPEED else DENT_IDLE_BUDGET)
		if not blood_warm:
			blood_warm = BloodMeshStains.prewarm(self)
	_panels_step(dt)


func _build_panels() -> void :
	for d in def.doors():
		var dn =  String(d["name"])
		var ids: Array[String] = [dn]
		for g in d["glass"]:
			ids.append(String(g["name"]))
		panels[dn] = {"door": true, "hinge": VehicleDef.v3(d["hinge"]), "axis": Vector3.UP, "seat": String(d["seat"]), 
			"open": DOOR_OPEN * (-1.0 if d["side"] == "left" else 1.0), "side": -1.0 if d["side"] == "left" else 1.0, 
			"ids": ids, "aabb": _aabb_of(VehicleDef.points(d["points"])), "handle": VehicleDef.v3(d.get("handle", [0, 0, 0]))}
	for l in def.lids():
		var ln =  String(l["name"])
		var ids: Array[String] = [ln]
		panels[ln] = {"door": false, "hinge": VehicleDef.v3(l["hinge"]), "axis": VehicleDef.v3(l["axis"]), 
			"open": float(l["open"]), "ids": ids, "aabb": _aabb_of(VehicleDef.points(l["points"])), 
			"handle": VehicleDef.v3(l.get("handle", l["center"]))}


static func _aabb_of(pts: PackedVector3Array) -> AABB:
	var b =  AABB(pts[0], Vector3.ZERO)
	for q in pts:
		b = b.expand(q)
	return b


func panel_xf(n: String, k: float) -> Transform3D:
	var p: Dictionary = panels[n]
	return Transform3D(Basis(p.axis as Vector3, smoothstep(0.0, 1.0, k) * float(p.open)), p.hinge as Vector3)


func panel_world(n: String) -> Transform3D:
	return global_transform * panel_xf(n, panel_k(n))


func panel_k(n: String) -> float:
	if panel_gone(n):
		return 1.0
	return float(_pk.get(n, 0.0))


func panel_gone(n: String) -> bool:
	return damage != null and damage.doors_off.has(n)


func panel_open(n: String) -> bool:
	return bool(_pwant.get(n, false))


func set_panel(n: String, on: bool) -> void :
	if not panels.has(n) or panel_gone(n):
		return
	_pwant[n] = on
	_pdrive.erase(n)
	_pcheck[n] = 0.0
	if sleeping:
		sleeping = false


func toggle_panel(n: String) -> void :
	set_panel(n, not panel_open(n))


func drive_panel(n: String, k: float) -> void :
	if not panels.has(n) or panel_gone(n):
		return
	_pdrive[n] = clampf(k, 0.0, 1.0)
	_pwant[n] = k > 0.5


func release_panel(n: String) -> void :
	_pdrive.erase(n)


func net_panel(n: String, k: float) -> void :
	if not panels.has(n) or panel_gone(n) or _pdrive.has(n):
		return
	_pwant[n] = k > 0.5
	_apply_panel(n, k)


func _panels_step(dt: float) -> void :
	if _pdrive.is_empty() and _pwant.is_empty() and _pk.is_empty():
		return
	for n in panels:
		var k =  float(_pk.get(n, 0.0))
		var driven =  _pdrive.has(n)
		var want =  1.0 if bool(_pwant.get(n, false)) else 0.0
		if not driven and k == want:
			continue
		if panel_gone(n):
			continue
		var p: Dictionary = panels[n]
		var next =  k
		if driven:
			next = float(_pdrive[n])
		elif not authority():
			continue
		else:
			next = move_toward(k, want, dt * (DOOR_SPEED if p.door else LID_SPEED))
			var wait =  float(_pcheck.get(n, 0.0)) - dt
			_pcheck[n] = wait
			if wait > 0.0:
				continue
			if panel_blocked(n, next, next < k):
				_pcheck[n] = BLOCK_RECHECK
				continue
		_apply_panel(n, next)


func _apply_panel(n: String, next: float) -> void :
	var p: Dictionary = panels[n]
	var k =  float(_pk.get(n, 0.0))
	if next == k:
		return
	if k <= 0.0 and next > 0.0:
		Sfx.play_at(self, "veh_door_open", -4.0 if p.door else -7.0, "handling")
	elif next <= 0.0 and k > 0.0:
		Sfx.play_at(self, "veh_door_close", -2.0 if p.door else -4.0, "handling")
	_pk[n] = next
	var xf =  panel_xf(n, next)
	var node =  model.get_node_or_null(n) as Node3D
	if node != null:
		node.basis = xf.basis
	for id in p.ids:
		var cs =  shapes.get(id) as CollisionShape3D
		if cs != null:
			cs.transform = xf


func panel_blocked(n: String, k: float, closing =  false, skip: Array[RID] = []) -> bool:
	var cs =  shapes.get(n) as CollisionShape3D
	if cs == null or cs.shape == null:
		return false
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = cs.shape
	q.transform = global_transform * panel_xf(n, k)
	q.collision_mask = 1
	var ex: Array[RID] = [get_rid()]
	ex.append_array(skip)
	q.exclude = ex
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var c: Object = hit["collider"]
		if c == null or c is DollPart:
			continue
		if c is RigidBody3D and not (c as RigidBody3D).freeze and (c as RigidBody3D).mass < BLOCK_MASS:
			continue
		if closing and not (c is CharacterBody3D):
			continue
		return true
	return false


func panel_can_open(n: String, need =  OPEN_NEED, skip: Array[RID] = []) -> bool:
	if panel_gone(n):
		return true
	var k =  panel_k(n)
	while k < need:
		k = minf(k + 0.1, need)
		if panel_blocked(n, k, false, skip):
			return false
	return true


func panel_at(by: Node, at: Vector3) -> String:
	var eye =  at + Vector3.UP
	if by is Player:
		eye = (by as Player).camera.global_position
	elif by is Node3D:
		eye = (by as Node3D).global_position + Vector3.UP * 1.6
	var sn =  shape_at(at, (at - eye).normalized())
	for n in panels:
		if sn in (panels[n].ids as Array):
			return "" if panel_gone(n) else n
	for n in panels:
		if panels[n].door or panel_gone(n):
			continue
		var local =  panel_world(n).affine_inverse() * at
		if (panels[n].aabb as AABB).grow(PANEL_PICK).has_point(local):
			return n
	return ""


func door_of(seat_name: String) -> String:
	var s =  def.seat(seat_name)
	return "Door_" + String(s.get("door", ""))


func seat_free(seat_name: String) -> bool:
	var o: Variant = occupants.get(seat_name)
	return o == null or not is_instance_valid(o)


func occupy(seat_name: String, who: Node) -> void :
	occupants[seat_name] = who


func vacate(seat_name: String) -> void :
	var was: Variant = occupants.get(seat_name)
	occupants.erase(seat_name)
	if seat_name == "driver":
		if was != null and is_instance_valid(was):
			_last_driver = was as Node
			_left_at = Time.get_ticks_msec() / 1000.0
		controlled = false
		set_controls(0.0, 0.0, 0.0, false)
		if was is Player and authority():
			NetVehicles.driver_left(self, was as Player)


func driver_node() -> Node:
	var o: Variant = occupants.get("driver")
	return o if o != null and is_instance_valid(o) else null


func culprit() -> Node3D:
	var d =  driver_node() as Node3D
	if d != null:
		return d
	if is_instance_valid(_last_driver) and Time.get_ticks_msec() / 1000.0 - _left_at <= BLAME_AFTER:
		return _last_driver as Node3D
	return null


func moving_toward(at: Vector3, ahead: float, margin: float) -> float:
	var v =  linear_velocity
	var s =  Vector2(v.x, v.z).length()
	if s < 0.1:
		return INF
	var dir =  Vector2(v.x, v.z) / s
	var rel =  Vector2(at.x - global_position.x, at.z - global_position.z)
	var along =  rel.dot(dir)
	if along < - half_length() or along > s * ahead + half_length():
		return INF
	var side =  absf(rel.x * dir.y - rel.y * dir.x)
	if side > half_width() + margin:
		return INF
	return maxf(0.0, along - half_length()) / s


func lane_side(at: Vector3) -> float:
	var v =  linear_velocity
	var dir =  Vector2(v.x, v.z)
	if dir.length() < 0.1:
		var f =  - global_basis.z
		dir = Vector2(f.x, f.z)
	dir = dir.normalized()
	var rel =  Vector2(at.x - global_position.x, at.z - global_position.z)
	return rel.x * dir.y - rel.y * dir.x


func half_width() -> float:
	return track * 0.5 + 0.2


func half_length() -> float:
	return wheelbase * 0.5 + 0.9


func next_free_seat(current: String) -> String:
	var i =  SEAT_ORDER.find(current)
	for k in range(1, SEAT_ORDER.size()):
		var s: String = SEAT_ORDER[(i + k) % SEAT_ORDER.size()]
		if not def.seat(s).is_empty() and seat_free(s):
			return s
	return ""


func airborne() -> bool:
	for w in wheels:
		if w.grounded:
			return false
	return not wheels.is_empty()


func upright() -> bool:
	return global_basis.y.normalized().dot(Vector3.UP) > UPRIGHT_MIN


func stand_spot(seat_name: String, end =  false) -> Vector3:
	if not panels.has(door_of(seat_name)):
		return seat_xform(seat_name).origin
	return global_transform * CarMotion.stand_local(self, seat_name, end)


func ground_at(at: Vector3, exclude: Array[RID]) -> Variant:
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * GROUND_PROBE, at - Vector3.UP * GROUND_PROBE)
	var ex =  exclude.duplicate()
	ex.append(get_rid())
	q.exclude = ex
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return null
	return hit["position"]


func door_usable(seat_name: String, who: Player) -> bool:
	var n =  door_of(seat_name)
	if not panels.has(n) or not panel_can_open(n, OPEN_NEED, who.self_rids()):
		return false
	return _spot_ok(stand_spot(seat_name), who, n)


func exit_end_ok(seat_name: String, who: Player) -> bool:
	return _door_stand(stand_spot(seat_name, true), who, door_of(seat_name))


func _spot_ok(spot: Vector3, who: Player, n: String) -> bool:
	var g: Variant = ground_at(spot, who.self_rids())
	if g == null or absf((g as Vector3).y - spot.y) > STEP_MAX:
		return false
	return _capsule_clear((g as Vector3) + Vector3.UP * (Player.FOOT_DROP + 0.02), who, n, STAND_RADIUS)


func seat_at(at: Vector3, from: Vector3) -> String:
	var sn =  shape_at(at, (at - from).normalized())
	if sn == "":
		return ""
	var local =  global_transform.affine_inverse() * at
	var want =  ""
	if sn.begins_with("seat_front"):
		want = "front" + ("_l" if sn.contains("_l_") else "_r")
	elif sn.begins_with("seat_rear"):
		want = "rear" + ("_l" if local.x < 0.0 else "_r")
	else:
		return ""
	for d in def.doors():
		var st =  String(d["seat"])
		var rear =  VehicleDef.rear_seat(st)
		var left =  seat_local(st).origin.x < 0.0
		if want == ("rear" if rear else "front") + ("_l" if left else "_r"):
			return st
	return ""


func seat_aim(seat_name: String) -> Vector3:
	var p: Dictionary = panels.get(door_of(seat_name), {})
	var hip =  seat_local(seat_name).origin + Vector3.UP * 0.35
	if p.is_empty():
		return hip
	var door_mid =  (p.hinge as Vector3) + Vector3(0.0, 0.0, (p.aabb as AABB).get_center().z)
	return hip.lerp(door_mid, 0.5)


func settled() -> bool:
	if sleeping:
		return true
	var intact =  0
	for w in wheels:
		if not w.broken:
			intact += 1
	return grounded_count >= mini(ENTER_WHEELS, intact)


func enter_block() -> String:
	if velocity().length() > ENTER_SPEED_MAX:
		return "车速过快，无法上车"
	if spin().length() > ENTER_SPIN_MAX or not settled():
		return "车辆尚未停稳"
	return ""


func entry_for(who: Player, at: Variant = null) -> Dictionary:
	if not upright():
		return {"hint": "车辆已翻倒"}
	var block =  enter_block()
	if block != "":
		return {"hint": block}
	var aim_local: Vector3 = global_transform.affine_inverse() * (at as Vector3 if at != null else who.global_position)
	var order: Array = []
	var aimed =  ""
	if at != null:
		aimed = seat_at(at as Vector3, who.camera.global_position)
	for d in def.doors():
		var st =  String(d["seat"])
		order.append([-1.0 if st == aimed else aim_local.distance_to(seat_aim(st)), st])
	order.sort_custom( func(a, b): return a[0] < b[0])
	var hint =  "距离车门过远"
	var any_free =  false
	for e in order:
		var st: String = e[1]
		if not seat_free(st):
			continue
		any_free = true
		if who.global_position.distance_to(stand_spot(st)) > ENTER_REACH:
			continue
		if not door_usable(st, who):
			hint = "车门被阻挡"
			continue
		return {"seat": st}
	return {"hint": hint if any_free else "没有空余座位"}


func exit_for(seat_name: String, who: Player) -> Dictionary:
	var here =  seat_xform(seat_name).origin
	var order: Array[String] = []
	if upright():
		order.append(seat_name)
		var others: Array = []
		for d in def.doors():
			var st =  String(d["seat"])
			if CarShift.reachable(seat_name, st) and seat_free(st):
				others.append([here.distance_to(seat_xform(st).origin), st])
		others.sort_custom( func(a, b): return a[0] < b[0])
		for e in others:
			order.append(String(e[1]))
	for st in order:
		if exit_door_ok(st, who):
			return {"seat": st, "switch": st != seat_name}
	var spot =  free_spot(who, here, false)
	if not spot.is_empty():
		return spot
	for st in order:
		if exit_door_ok(st, who, true):
			return {"seat": st, "switch": st != seat_name}
	return free_spot(who, here, true, false)


func exit_door_ok(seat_name: String, who: Player, drop =  false) -> bool:
	var n =  door_of(seat_name)
	if not panels.has(n) or not panel_can_open(n, OPEN_NEED, who.self_rids()):
		return false
	var spot =  stand_spot(seat_name)
	if _door_stand(spot, who, n):
		return true
	if not drop or not _solid_ray(spot + Vector3.UP * EXIT_RISE, spot - Vector3.UP * EXIT_DROP, who).is_empty():
		return false
	var mid =  spot + Vector3.UP * (Player.FOOT_DROP + 0.02)
	return _capsule_clear(mid, who, n, STAND_RADIUS) and _reachable(seat_xform(seat_name).origin, mid, who)


func exit_clear(feet: Vector3, who: Player, n: String) -> bool:
	return _capsule_clear(feet + Vector3.UP * (Player.FOOT_DROP + 0.02), who, n, STAND_RADIUS)


func exit_settle(feet: Vector3, who: Player, n: String) -> Variant:
	var hit =  _solid_ray(feet + Vector3.UP * EXIT_STEP_UP, feet - Vector3.UP * EXIT_DROP, who)
	if hit.is_empty():
		return null
	var g: Vector3 = hit["position"]
	if not _capsule_clear(g + Vector3.UP * (Player.FOOT_DROP + 0.02), who, n, STAND_RADIUS):
		return null
	return g


func _door_stand(spot: Vector3, who: Player, n: String) -> bool:
	var hit =  _solid_ray(spot + Vector3.UP * EXIT_RISE, spot - Vector3.UP * EXIT_DROP, who)
	if hit.is_empty():
		return false
	var g: Vector3 = hit["position"]
	return _capsule_clear(g + Vector3.UP * (Player.FOOT_DROP + 0.02), who, n, STAND_RADIUS)


static func _solid(c: Object) -> bool:
	if c == null or c is DollPart:
		return false
	return not (c is RigidBody3D and not (c as RigidBody3D).freeze and (c as RigidBody3D).mass < BLOCK_MASS)


func _solid_ray(from: Vector3, to: Vector3, who: Player, with_car =  false) -> Dictionary:
	var ex: Array[RID] = who.self_rids()
	if not with_car:
		ex.append(get_rid())
	var space =  get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	for i in 6:
		q.exclude = ex
		var hit =  space.intersect_ray(q)
		if hit.is_empty() or _solid(hit["collider"]):
			return hit
		ex.append(hit["rid"])
	return {}


func _reachable(from: Vector3, mid: Vector3, who: Player) -> bool:
	if _solid_ray(from, mid, who).is_empty():
		return true
	var over =  Vector3(from.x, maxf(from.y, mid.y) + EXIT_OVER, from.z)
	return _solid_ray(from, over, who).is_empty() and _solid_ray(over, mid, who).is_empty()


var _exit_bounds =  AABB()


func bounds_local() -> AABB:
	if _exit_bounds.size == Vector3.ZERO:
		var b: Dictionary = def.data.get("bounds", {})
		if b.is_empty():
			_exit_bounds = AABB(Vector3(-1.05, 0.2, -2.55), Vector3(2.1, 1.4, 5.1))
		else:
			var lo =  VehicleDef.v3(b["min"])
			_exit_bounds = AABB(lo, VehicleDef.v3(b["max"]) - lo)
	return _exit_bounds


func free_spot(who: Player, near: Vector3, drop =  true, ground =  true) -> Dictionary:
	var xf =  global_transform
	var bb =  bounds_local()
	var fwd =  - xf.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.3:
		fwd = xf.basis.y
		fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right =  fwd.cross(Vector3.UP)
	var c =  xf * bb.get_center()
	var lo =  Vector3(INF, INF, INF)
	var hi =  - lo
	for i in 8:
		var p =  xf * bb.get_endpoint(i) - c
		var v =  Vector3(p.dot(right), p.y, p.dot(fwd))
		lo = lo.min(v)
		hi = hi.max(v)
	var rel =  near - c
	var me =  Vector2(rel.dot(right), rel.dot(fwd))
	var top =  maxf(c.y + hi.y, near.y + 1.0) + 0.4
	var low =  c.y + lo.y - EXIT_DROP
	var rings: Array = [_exit_ring(lo, hi, me, EXIT_NEAR), _exit_ring(lo, hi, me, EXIT_FAR)]
	if ground:
		for k in 2:
			for v: Vector2 in rings[k]:
				var at =  c + right * v.x + fwd * v.y
				var s: Variant = _stand_under(Vector3(at.x, top, at.z), low, near, who)
				if s != null:
					return {"at": s, "yaw": who.yaw}
			if k == 0:
				var r: Variant = _roof_spot(near, c, top, who)
				if r != null:
					return {"at": r, "yaw": who.yaw}
	if drop:
		for k in 2:
			for v: Vector2 in rings[k]:
				var at =  c + right * v.x + fwd * v.y
				var mid =  Vector3(at.x, near.y + 0.45, at.z)
				if _capsule_clear(mid, who) and _reachable(near, mid, who):
					return {"at": mid, "yaw": who.yaw}
	return {}


static func _exit_ring(lo: Vector3, hi: Vector3, me: Vector2, margins: Array) -> Array:
	var along: Array[float] = [clampf(me.y, lo.z, hi.z), lerpf(lo.z, hi.z, 0.2), lerpf(lo.z, hi.z, 0.5), lerpf(lo.z, hi.z, 0.8)]
	var across: Array[float] = [clampf(me.x, lo.x, hi.x), lerpf(lo.x, hi.x, 0.5)]
	var pts: Array = []
	for m: float in margins:
		for f in along:
			pts.append(Vector2(hi.x + m, f))
			pts.append(Vector2(lo.x - m, f))
		for r in across:
			pts.append(Vector2(r, hi.z + m))
			pts.append(Vector2(r, lo.z - m))
		var d =  m * 0.7
		pts.append(Vector2(hi.x + d, hi.z + d))
		pts.append(Vector2(lo.x - d, hi.z + d))
		pts.append(Vector2(hi.x + d, lo.z - d))
		pts.append(Vector2(lo.x - d, lo.z - d))
	pts.sort_custom( func(a: Vector2, b: Vector2): return a.distance_squared_to(me) < b.distance_squared_to(me))
	return pts


func _stand_under(from: Vector3, low: float, near: Vector3, who: Player) -> Variant:
	var to =  Vector3(from.x, low, from.z)
	for i in 3:
		if from.y <= low:
			return null
		var hit =  _solid_ray(from, to, who)
		if hit.is_empty():
			return null
		var g: Vector3 = hit["position"]
		var n: Vector3 = hit["normal"]
		if n.y >= EXIT_FLOOR_MIN:
			var mid =  g + Vector3.UP * (Player.FOOT_DROP + 0.02 + Player.RADIUS * (1.0 / n.y - 1.0))
			if _capsule_clear(mid, who) and _reachable(near, mid, who):
				return mid
		from = g - Vector3.UP * 0.1
	return null


func _roof_spot(near: Vector3, c: Vector3, top: float, who: Player) -> Variant:
	for p: Vector3 in [near, c]:
		var hit =  _solid_ray(Vector3(p.x, top + 1.5, p.z), Vector3(p.x, c.y, p.z), who, true)
		if hit.is_empty() or hit["collider"] != self:
			continue
		var mid: Vector3 = (hit["position"] as Vector3) + Vector3.UP * (Player.FOOT_DROP + 0.02)
		if _capsule_clear(mid, who, "", STAND_RADIUS) and _reachable(near, mid, who):
			return mid
	return null


func use(by: Node) -> void :
	use_at(by, (by as Node3D).global_position if by is Node3D else global_position)


func wants_reach(by: Node, at: Vector3) -> bool:
	return not (by is Player) and panel_at(by, at) != ""


func use_at(by: Node, at: Vector3) -> void :
	var n =  panel_at(by, at)
	if n != "":
		var hp =  by as Player
		if hp == null:
			toggle_panel(n)
		else:
			hp.car_door.use(hp, self, n)
		return
	if not (by is Player):
		return
	var who =  by as Player
	if not RoomRules.can(who, "vehicle"):
		if who.role == Player.Role.LOCAL:
			who._show_hint("无权限")
		return
	var e =  entry_for(who, at)
	if not e.has("seat"):
		who._show_hint(String(e.get("hint", "")))
		return
	who.enter_vehicle(self, String(e["seat"]))


func side_spot(who: Player, near: Vector3) -> Dictionary:
	return free_spot(who, near)


func exit_spot(seat_name: String, who: Player) -> Dictionary:
	var order: Array[String] = [seat_name]
	for s in SEAT_ORDER:
		if s != seat_name and not def.seat(s).is_empty():
			order.append(s)
	for s in order:
		var d =  {}
		for dd in def.doors():
			if String(dd["seat"]) == s:
				d = dd
		if d.is_empty():
			continue
		var hinge =  VehicleDef.v3(d["hinge"])
		var side =  -1.0 if d["side"] == "left" else 1.0
		var local =  Vector3(hinge.x + side * EXIT_OUT, 1.2, hinge.z + EXIT_BACK)
		var top =  global_transform * local
		var q =  PhysicsRayQueryParameters3D.create(top, top - Vector3.UP * 4.0)
		var ex: Array[RID] = who.self_rids()
		ex.append(get_rid())
		q.exclude = ex
		var hit =  get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			continue
		var center: Vector3 = hit["position"] + Vector3.UP * (Player.FOOT_DROP + 0.02)
		if _capsule_clear(center, who):
			return {"at": center, "seat": s, "yaw": who.yaw}
	var spot =  free_spot(who, seat_xform(seat_name).origin)
	if not spot.is_empty():
		spot["seat"] = seat_name
	return spot


func capsule_clear(center: Vector3, who: Player) -> bool:
	return _capsule_clear(center, who)


func _capsule_clear(center: Vector3, who: Player, skip_panel =  "", radius =  Player.RADIUS) -> bool:
	var cap =  CapsuleShape3D.new()
	cap.radius = radius
	cap.height = Player.FOOT_DROP * 2.0 - 0.1
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis(), center + Vector3.UP * 0.05)
	q.collision_mask = 1
	var ex =  who.self_rids()
	ex.append_array(who.carry_ctrl.ghost_rids())
	q.exclude = ex
	var ids: Array = (panels[skip_panel].ids as Array) if panels.has(skip_panel) else []
	for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if h["collider"] == self and not ids.is_empty():
			var owner =  shape_owner_get_owner(shape_find_owner(int(h["shape"]))) as Node
			if owner != null and String(owner.name).trim_prefix("Shape_") in ids:
				continue
		return false
	return true


func _sense_impact(dt: float) -> void :
	var v =  linear_velocity
	var expect =  (_f_sum / mass + Vector3.DOWN * _gravity * gravity_scale) * dt
	var dv =  v - _v_prev - expect
	var before =  _v_prev
	_v_prev = v
	_w_prev = angular_velocity
	_f_sum = Vector3.ZERO
	if not _sensed:
		_sensed = true
		return
	impact_dv = dv.length()
	if impact_dv >= BUMP_DV:
		_on_impact(before, dv)


func _strike_people(dt: float) -> void :
	if not _sensed:
		return
	var st =  PhysicsServer3D.body_get_direct_state(get_rid())
	if st == null or st.get_contact_count() == 0:
		return
	var frame =  Engine.get_physics_frames()
	var v =  _v_prev + (_f_sum / mass + Vector3.DOWN * _gravity * gravity_scale) * dt
	var restore =  false
	for i in st.get_contact_count():
		var o =  instance_from_id(st.get_contact_collider_id(i))
		var p =  o as Player
		if p == null:
			if o is DollPart:
				var dat =  st.get_contact_local_position(i)
				_blame(o as DollPart, dat, st.get_contact_local_normal(i), 
					v + _w_prev.cross(dat - global_transform * center_of_mass), frame)
			continue
		var id =  p.get_instance_id()
		var fresh =  int(_touching.get(id, -10)) < frame - 1
		_touching[id] = frame
		if not fresh:
			continue
		var at =  st.get_contact_local_position(i)
		var vel =  v + _w_prev.cross(at - global_transform * center_of_mass)
		var n =  st.get_contact_local_normal(i)
		_blame_player(p, at, n, vel)
		if p.struck_by_car(self, vel, at, n):
			restore = true
	if restore:
		linear_velocity = v
		angular_velocity = _w_prev
	if _touching.size() > 8:
		for id in _touching.keys():
			if int(_touching[id]) < frame - 1:
				_touching.erase(id)


func _blame(part: DollPart, at: Vector3, n: Vector3, vel: Vector3, frame: int) -> void :
	if part.ragdoll == null or not Net.authority():
		return
	var id =  part.ragdoll.get_instance_id()
	var fresh =  int(_touching.get(id, -10)) < frame - 1
	_touching[id] = frame
	if not fresh or n.length_squared() < 1e-08:
		return
	var who =  culprit()
	if who == null or part.ragdoll.get_parent() == who:
		return
	n = n.normalized()
	if n.dot(part.global_position - at) < 0.0:
		n = - n
	if (vel - part.linear_velocity).dot(n) >= BLAME_DV and Culprit.spaced(part.ragdoll.get_parent(), who):
		NpcEvents.struck(who, part, NpcSquads.chest(part.ragdoll.get_parent() as Node3D))


func _blame_player(p: Player, at: Vector3, n: Vector3, vel: Vector3) -> void :
	var who =  culprit()
	if who == null or who == p or not Net.authority() or p.seat != null or p.is_down() or n.length_squared() < 1e-08:
		return
	n = n.normalized()
	if n.dot(p.global_position - at) < 0.0:
		n = - n
	if (vel - p.velocity).dot(n) < BLAME_DV:
		return
	var best: DollPart = null
	var best_d =  INF
	for part in p.ragdoll.attached_parts():
		var b =  p.ragdoll.bodies[part] as DollPart
		var d =  b.global_position.distance_squared_to(at)
		if d < best_d:
			best_d = d
			best = b
	if best != null and Culprit.spaced(p, who):
		NpcEvents.struck(who, best, NpcSquads.chest(p))


func net_bump(k: float) -> void :
	Achievements.car_bump(self, k)
	if not Sfx.spaced("veh_hit_%d" % get_instance_id(), 0.12):
		return
	if k >= CRASH_DV:
		Sfx.play_at(self, "veh_crash", clampf(linear_to_db(k / 14.0), -14.0, 4.0), "hit")
	else:
		Sfx.play_at(self, "veh_bump", clampf(linear_to_db(k / 5.0), -18.0, 0.0), "hit")


func _on_impact(before: Vector3, dv: Vector3) -> void :
	net_bump(dv.length())
	if damage != null and not Net.is_client():
		damage.impact(before, dv)
		_dent_from_contacts(dv)
	for s in occupants.keys():
		var o: Variant = occupants[s]
		if o != null and is_instance_valid(o) and (o as Object).has_method("vehicle_crash"):
			(o as Object).call("vehicle_crash", before, dv)


func nearest_seat(at: Vector3) -> String:
	var local =  global_transform.affine_inverse() * at
	var best =  "driver"
	var best_d =  INF
	for st in def.seats():
		var d =  local.distance_to(VehicleDef.v3(st["hip"]))
		if d < best_d:
			best_d = d
			best = String(st["name"])
	return best


func take_round(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if not authority():
		return
	apply_impulse(dir * impulse, pos - global_position)
	if damage != null:
		damage.round_hit(pos, dir, impulse)


func melee_hit(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if authority() and damage != null and not Net.is_client():
		damage.melee_hit(pos, dir, impulse)


func take_explosion(ex: Explosion) -> void :
	if not authority() or not ex.claim(self):
		return
	if ex.falloff(global_position) > 0.0:
		var c =  ex.cover(self)
		var v =  ex.prop_velocity(global_position, float(c.k))
		apply_impulse(v * minf(mass, BLAST_MASS), (c.point as Vector3) - global_position)
	if damage != null and not Net.is_client():
		damage.blast(ex)


func blood_targets() -> Array:
	if not _blood_targets.is_empty() or model == null:
		return _blood_targets
	var seen =  {}
	if dents != null:
		for p in dents.parts():
			var geo =  p.mi as MeshInstance3D
			var fine =  String(geo.name).ends_with("_Fine")
			_blood_targets.append({"geo": geo, "holder": geo.get_parent() if fine else geo, 
				"at": geo.transform if fine else Transform3D.IDENTITY, "part": p, "src": p.src, "root": self})
			seen[geo] = true
			if p.coarse != null:
				seen[p.coarse] = true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if seen.has(mi) or mi.mesh == null or mi.has_meta(BloodMeshStains.META) or String(mi.name).ends_with("_Fine"):
			continue
		_blood_targets.append({"geo": mi, "holder": mi, "at": Transform3D.IDENTITY, "part": {}, "src": mi.mesh, "root": self})
	return _blood_targets


func blood_node(shape_idx: int) -> Node3D:
	var owner =  shape_owner_get_owner(shape_find_owner(shape_idx)) as Node
	if owner == null or model == null:
		return model
	var n =  model.find_child(String(owner.name).trim_prefix("Shape_"), true, false) as Node3D
	return n if n != null else model


func mark_node(pos: Vector3, dir: Vector3) -> Node3D:
	var n =  shape_at(pos, dir)
	if n.begins_with("Glass_"):
		return null
	var node =  model.find_child(n, true, false) as Node3D if n != "" else null
	return node if node != null else model


func soft_at(pos: Vector3, dir: Vector3) -> bool:
	return CarBay.fits(vid) and CarBay.inside_trunk(global_transform.affine_inverse() * pos, 0.02) and CarBay.SOFT.has(shape_at(pos, dir))


func shape_at(pos: Vector3, dir: Vector3) -> String:
	var d =  dir.normalized()
	var q =  PhysicsRayQueryParameters3D.create(pos - d * 0.2, pos + d * 0.08)
	q.collision_mask = collision_layer
	var space =  get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for i in 6:
		q.exclude = skip
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return ""
		if hit["collider"] == self:
			var owner =  shape_owner_get_owner(shape_find_owner(int(hit["shape"]))) as Node
			return String(owner.name).trim_prefix("Shape_") if owner != null else ""
		skip.append(hit["rid"])
	return ""


func _dent_from_contacts(dv: Vector3) -> void :
	var depth =  VehicleDents.depth_for(dv.length())
	if depth <= 0.0 or dents == null:
		return
	var st =  PhysicsServer3D.body_get_direct_state(get_rid())
	if st == null or st.get_contact_count() == 0:
		return
	var back =  - dv.normalized()
	var com =  global_transform * center_of_mass
	var best_k =  - INF
	for i in st.get_contact_count():
		best_k = maxf(best_k, (st.get_contact_local_position(i) - com).dot(back))
	var patch: Array[Vector3] = []
	var center =  Vector3.ZERO
	for i in st.get_contact_count():
		var p =  st.get_contact_local_position(i)
		if (p - com).dot(back) >= best_k - DENT_PATCH:
			patch.append(p)
			center += p
	center /= patch.size()
	var spread =  0.0
	for p in patch:
		spread = maxf(spread, (p - center).length() * 2.0)
	var inv =  global_transform.affine_inverse()
	NetVehicles.dent(self, inv * center, inv.basis * dv.normalized(), depth, spread)


func dent_toward(from: Vector3, depth: float) -> void :
	if dents == null or depth <= 0.0:
		return
	var com =  global_transform * center_of_mass
	var q =  PhysicsRayQueryParameters3D.create(from, com)
	q.collision_mask = collision_layer
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit["collider"] != self:
		return
	var inv =  global_transform.affine_inverse()
	NetVehicles.dent(self, inv * (hit["position"] as Vector3), inv.basis * (com - from).normalized(), depth, 0.0)
