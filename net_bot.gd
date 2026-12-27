class_name NetBot
extends Node

var player: Player
var seed_value =  1
var shooter =  false
var downer =  false
var still =  false
var items =  false
var spray =  false
var hold_fire =  false
var cheat =  ""
var report_name =  ""
var target_name =  ""
var digest_path =  ""
var digests: Array = []
var zlog_path =  ""
var zlog: Array = []
var mash =  false
var _mash_t =  0.0
var shot_path =  ""
var shot_after =  0.0
var shot_eye =  Vector3.ZERO
var shot_look =  Vector3.ZERO
var _frames =  0
var down_log: Array = []
static var current: NetBot
var _was_down =  false
var _aim_t =  0.0
var _t =  0.0
var _rng =  RandomNumberGenerator.new()
var _plan: Array = []
var _step =  0
var _step_t =  0.0
var _h_phase =  0
var _h_t =  0.0
var _h_len =  1.2
var _h_from =  Vector2.ZERO
var _h_to =  Vector2.ZERO
var _h_dur =  0.2
var _h_fire =  0.0
var _h_off =  Vector2.ZERO
var car_plan =  ""
var car_target =  false
var car_aim =  Vector3.INF
var cars_seen =  {}
var soak_log: Array = []
var car_fire =  false
var car_fired =  0
var enter_e =  false
var _e_step =  0
var _e_t =  0.0
var car_cam =  ""
var _cam_done =  {}
var _cam: Camera3D
var pad =  Vector3.INF
var car_log: Array = []
var _seat_seen =  {}
var _car_t =  -1.0
var _car_done =  false
var _shown_prev =  Vector3.INF
var _shown_v =  Vector3.ZERO


func _ready() -> void :
	current = self
	if OS.get_cmdline_user_args().has("--quit-on-leave"):
		Net.events.ended.connect( func(_r: String) -> void : get_tree().quit())
	if pad != Vector3.INF:
		add_pad.call_deferred(get_parent(), pad)
	if shot_path != "":
		_shoot_view.call_deferred()
	_rng.seed = seed_value
	process_physics_priority = -50
	for i in 400:
		var kind =  _rng.randi_range(0, 9)
		_plan.append([kind, _rng.randf_range(0.6, 2.2), _rng.randf_range(-1.2, 1.2)])


func _physics_process(dt: float) -> void :
	if player == null or not is_instance_valid(player):
		return
	_frames += 1
	if _frames % 300 == 0 and Net.active():
		soak_log.append([_frames, Net.entities.size(), _rigid_count(get_parent()), 
			int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), 
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	if _frames % 30 == 0 and Net.active():
		for id in Net.entities:
			var ve =  Net.entities[id] as NetVehicle
			if ve != null and ve.alive():
				cars_seen[str(id)] = NetVehicles.digest(ve.car)
	if report_name != "" and _frames == 600:
		for id in Net.entities:
			var e =  Net.entities[id] as NetPlayer
			if e != null and e.peer_name == report_name:
				AcWatch.report(e.owner_id)
	if zlog_path != "" and _frames % 15 == 0:
		_zlog_row()
	if mash:
		if player.zhold != 0:
			_mash_t += dt
			TouchInput.jump = fmod(_mash_t, 1.0 / 6.0) < 1.0 / 12.0
		else:
			TouchInput.jump = false
	if digest_path != "" and _frames % 30 == 0 and Net.world_ready:
		digests.append([Net.playback + Net.interp_ms / 1000.0 * Net.rate, NetDigest.build(self)])
	if cheat == "speed" and player._cmd != null and is_instance_valid(NetPlayers.current) and Net.is_client():
		NetPlayers.current._on_local_cmd(player._cmd.copy())
	if car_cam != "":
		_car_cam_tick()
	if Net.world_ready:
		_log_seats()
	if car_fire:
		_car_fire_tick(dt)
		return
	if car_plan != "":
		_car_tick(dt)
		return
	if still:
		TouchInput.move = Vector2.ZERO
		return
	if items:
		_items_tick(dt)
		return
	if shooter:
		_shoot_tick(dt)
		return
	if downer:
		_down_tick(dt)
		return
	_t += dt
	_step_t += dt
	var s: Array = _plan[_step % _plan.size()]
	if _step_t >= float(s[1]):
		_step_t = 0.0
		_step += 1
		TouchInput.prone_tap = int(_plan[_step % _plan.size()][0]) == 9
		s = _plan[_step % _plan.size()]
	var kind =  int(s[0])
	player.yaw += float(s[2]) * dt
	TouchInput.move = Vector2.ZERO
	TouchInput.run = false
	TouchInput.jump = false
	TouchInput.crouch = false
	match kind:
		0, 1, 2:
			TouchInput.move = Vector2(0.0, 1.0)
		3:
			TouchInput.move = Vector2(0.0, 1.0)
			TouchInput.run = true
		4:
			TouchInput.move = Vector2(0.7, 0.7)
		5:
			TouchInput.move = Vector2(0.0, 1.0)
			TouchInput.jump = fmod(_step_t, 0.9) < 0.1
		6:
			TouchInput.move = Vector2(-0.5, -0.5)
			TouchInput.crouch = true
		7:
			pass
		8:
			TouchInput.move = Vector2(0.0, 1.0)
			TouchInput.run = true
			TouchInput.jump = fmod(_step_t, 0.7) < 0.1
		9:
			TouchInput.move = Vector2(0.0, 0.6)


func _shoot_tick(dt: float) -> void :
	TouchInput.move = Vector2.ZERO
	var target: Vector3 = Vector3.INF
	for id in Net.entities:
		if car_target:
			var ce =  Net.entities[id] as NetVehicle
			if ce != null and ce.alive():
				target = ce.car.global_transform * car_aim if car_aim != Vector3.INF else ce.car.global_transform * ce.car.center_of_mass + ce.car.global_basis.y * 0.3
			continue
		var e =  Net.entities[id] as NetPlayer
		if e != null and e.owner_id != Net.local_id() and e.alive() and (target_name == "" or e.peer_name == target_name):
			target = e.player.ragdoll.part_position("head" if cheat in ["snap", "smooth"] else "chestU")
	if target == Vector3.INF:
		return
	var gun =  -1
	for i in player.weapons.size():
		if player.weapons[i] is FPWeapon:
			gun = i
			break
	if gun < 0:
		return
	if player.weapon != player.weapons[gun]:
		if player._switch_to != gun:
			player.select_weapon(gun)
		return
	var eye =  player.camera.global_position
	var d =  target - eye
	var tyaw =  player.yaw + angle_difference(player.yaw, atan2( - d.x, - d.z))
	var tpitch =  atan2(d.y, Vector2(d.x, d.z).length())
	if cheat in ["snap", "smooth", "trigger"]:
		_aim_t += dt
		_aim_cheat(tyaw, tpitch, d.length())
		return
	if cheat == "human":
		_aim_t += dt
		_aim_human(dt, Vector2(tyaw, tpitch), d.length())
		return
	player.yaw = tyaw
	player.pitch = tpitch
	player.weapon.ads = true
	_aim_t += dt
	if hold_fire:
		player.set_trigger(false)
		return
	if cheat == "ammo":
		var gw =  player.weapon as FPWeapon
		gw.ammo = maxi(gw.ammo, 1)
		player.set_trigger(true)
		return
	if spray:
		var sw =  player.weapon as FPWeapon
		if sw.ammo <= 0 and not sw.is_reloading():
			player.set_trigger(false)
			player.reload_weapon()
		else:
			player.set_trigger( not sw.is_reloading())
		return
	if fmod(_aim_t, 6.0) < dt:
		player.set_trigger(false)
		player.reload_weapon()
		return
	var phase =  fmod(_aim_t, 0.5)
	player.set_trigger(phase < 0.05)


func _aim_human(dt: float, tgt: Vector2, dist: float) -> void :
	var gw =  player.weapon as FPWeapon
	gw.ads = true
	if gw.is_reloading() or gw.ammo <= 0:
		player.set_trigger(false)
		if not gw.is_reloading():
			player.reload_weapon()
		return
	var radius =  atan(0.2 / maxf(dist, 0.5))
	var cur =  Vector2(player.yaw, player.pitch)
	_h_t += dt
	var aim =  cur
	match _h_phase:
		0, 1:
			var wander =  tgt + _h_off + Vector2(0.9 * sin(_aim_t * 2.3), 0.15 * sin(_aim_t * 1.1))
			aim = cur.lerp(Vector2(cur.x + angle_difference(cur.x, wander.x), wander.y), 1.0 - exp( - dt / 0.25))
			if _h_phase == 0 and _h_t >= _h_len:
				_h_phase = 1
				_h_t = 0.0
				_h_len = _rng.randf_range(0.16, 0.3)
			elif _h_phase == 1 and _h_t >= _h_len:
				_start_move(cur, tgt, _rng.randf_range(0.88, 1.1), 0.04)
				_h_dur = (0.1 + 0.0016 * rad_to_deg(_h_from.distance_to(tgt))) * _rng.randf_range(0.85, 1.15)
				_h_phase = 2
		2, 4:
			var k =  clampf(_h_t / _h_dur, 0.0, 1.0)
			var s =  k * k * k * (10.0 - 15.0 * k + 6.0 * k * k)
			aim = _h_from.lerp(_h_to, s)
			if k >= 1.0:
				_h_phase += 1
				_h_t = 0.0
				_h_len = _rng.randf_range(0.06, 0.12)
		3:
			if _h_t >= _h_len:
				_start_move(cur, tgt, 1.0, 0.0)
				_h_to += Vector2(_rng.randfn(0.0, radius * 0.25), _rng.randfn(0.0, radius * 0.25))
				_h_dur = _rng.randf_range(0.1, 0.15)
				_h_phase = 4
		5:
			aim = cur.lerp(tgt + Vector2(_rng.randfn(0.0, 0.003), _rng.randfn(0.0, 0.003)), 1.0 - exp( - dt / 0.15))
			if _h_t >= _rng.randf_range(0.15, 0.28) and _h_fire <= 0.0:
				_h_fire = _rng.randf_range(0.22, 0.35)
			if _h_fire > 0.0:
				_h_fire -= dt
			if _h_t >= 0.9:
				_h_phase = 0
				_h_t = 0.0
				_h_len = _rng.randf_range(1.0, 1.4)
				_h_off = Vector2(_rng.randf_range(0.4, 0.8) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(-0.1, 0.1))
				_h_fire = 0.0
	player.yaw = cur.x + angle_difference(cur.x, aim.x)
	player.pitch = aim.y
	player.set_trigger(_h_phase == 5 and _h_fire > _h_fire_len() and _h_t >= 0.15)


func _h_fire_len() -> float:
	return 0.18


func _start_move(cur: Vector2, tgt: Vector2, gain: float, scatter: float) -> void :
	_h_from = cur
	var delta =  Vector2(angle_difference(cur.x, tgt.x), tgt.y - cur.y)
	var side =  Vector2( - delta.y, delta.x) * _rng.randfn(0.0, scatter)
	_h_to = cur + delta * gain + side
	_h_t = 0.0


func _aim_cheat(tyaw: float, tpitch: float, dist: float) -> void :
	var gw =  player.weapon as FPWeapon
	gw.ads = true
	if gw.is_reloading() or gw.ammo <= 0:
		player.set_trigger(false)
		if not gw.is_reloading():
			player.reload_weapon()
		return
	if cheat == "trigger":
		var sweep =  sin(_aim_t * 1.7) * 0.5
		player.yaw = tyaw + sweep
		player.pitch = tpitch + 0.02 * sin(_aim_t * 0.9)
		player.set_trigger(absf(sweep) < atan(0.2 / maxf(dist, 0.5)))
		return
	if fmod(_aim_t, 2.0) < 1.2:
		player.set_trigger(false)
		player.yaw = tyaw + 0.6 + 0.9 * sin(_aim_t * 2.3)
		player.pitch = tpitch + 0.15 * sin(_aim_t * 1.1)
		return
	if cheat == "snap":
		player.yaw = tyaw
		player.pitch = tpitch
		player.set_trigger(true)
		return
	var ey =  angle_difference(player.yaw, tyaw)
	var ep =  tpitch - player.pitch
	player.yaw += ey * 0.3
	player.pitch += ep * 0.3
	player.set_trigger(absf(ey) + absf(ep) < deg_to_rad(1.0))


func _down_tick(dt: float) -> void :
	_t += dt
	var cycle =  fmod(_t, 9.0)
	TouchInput.move = Vector2(0.0, 1.0) if cycle < 2.0 else Vector2.ZERO
	if cycle >= 2.0 and cycle - dt < 2.0:
		player.knock_down()
	if cycle >= 5.0 and fmod(_t, 0.5) < dt and player.is_down():
		player.request_getup()
	var d =  player.is_down()
	if d != _was_down:
		down_log.append("%.2f %s pos %s" % [_t, "down" if d else "up", str(player.global_position.snapped(Vector3.ONE * 0.01))])
		_was_down = d


func _zlog_row() -> void :
	var looks: Array = []
	for id in Net.entities:
		var e =  Net.entities[id] as NetPlayer
		if e != null and e.node != player and is_instance_valid(e.node):
			looks.append(int((e.node as Player).avatar.appearance.get("zombie", 0)))
	var wid =  player.weapon.def.id if player.weapon != null and player.weapon.def != null else "-"
	zlog.append([snappedf(_frames / 60.0, 0.01), player.zhold, snappedf(player.zhold_k, 0.01), player.zombie, 
		snappedf(player.infection, 0.01), player.is_turning(), player.is_dead(), wid, looks, player.weapons.size(), 
		ZombieGrapple.started, ZombieGrapple.escapes, ZombieMaul.started])


func _exit_tree() -> void :
	if zlog_path != "":
		var zf =  FileAccess.open(zlog_path, FileAccess.WRITE)
		if zf != null:
			zf.store_string(JSON.stringify(zlog))
	if digest_path == "" or digests.is_empty():
		return
	var h =  NetHistory.current
	var f =  FileAccess.open(digest_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"rows": digests, "marks": h.marks_replayed if h != null else -1, 
			"decals": h.decals_replayed if h != null else -1, "wounds": h.wounds_set if h != null else -1, 
			"blood_msgs": h.blood_msgs if h != null else -1, "kbps_in": Net.kbps_in}))


func _car_fire_tick(dt: float) -> void :
	TouchInput.move = Vector2.ZERO
	var s =  player.seat
	if s == null or s.phase != PlayerSeat.Phase.SEATED or not s.alive():
		player.set_trigger(false)
		return
	var gun =  -1
	for i in player.weapons.size():
		if player.weapons[i] is FPWeapon:
			gun = i
			break
	if gun < 0:
		return
	if player.weapon != player.weapons[gun]:
		if player._switch_to != gun:
			player.select_weapon(gun)
		return
	if not player.weapon.equipped:
		player.weapon.equipped = true
		return
	var side =  - s.car.global_basis.x
	player.yaw = atan2( - side.x, - side.z) + sin(_aim_t * 0.7) * 0.4
	player.pitch = -0.08
	_aim_t += dt
	var gw =  player.weapon as FPWeapon
	if gw.ammo <= 0:
		player.set_trigger(false)
		if not gw.is_reloading():
			player.reload_weapon()
		return
	var on =  fmod(_aim_t, 0.5) < 0.05
	if on and not player.weapon.trigger:
		car_fired += 1
	player.set_trigger(on)


func _car_cam_tick() -> void :
	var car: Vehicle = null
	var ent: NetVehicle = null
	for id in Net.entities:
		var ve =  Net.entities[id] as NetVehicle
		if ve != null and ve.alive():
			ent = ve
			car = ve.car
	if car == null:
		return
	var drv: Variant = car.occupants.get("driver")
	var p: Player = drv if drv is Player else null
	var tag =  ""
	if p != null and p.seat != null:
		var ph =  p.seat.phase
		var t =  p.seat.t
		if ph == PlayerSeat.Phase.ENTER and t > 0.5 and not _cam_done.has("enter_a"):
			tag = "enter_a"
		elif ph == PlayerSeat.Phase.ENTER and t > 1.2 and not _cam_done.has("enter_b"):
			tag = "enter_b"
		elif ph == PlayerSeat.Phase.SEATED and car.speed > 1.5 and car.speed < 4.0 and not _cam_done.has("drive_slow"):
			tag = "drive_slow"
		elif ph == PlayerSeat.Phase.SEATED and car.speed > 8.0 and not _cam_done.has("drive_fast"):
			tag = "drive_fast"
		elif ph == PlayerSeat.Phase.EXIT and t > 0.6 and not _cam_done.has("exit_a"):
			tag = "exit_a"
		elif ph == PlayerSeat.Phase.EXIT and t > 1.3 and not _cam_done.has("exit_b"):
			tag = "exit_b"
	elif _cam_done.has("exit_a") and not _cam_done.has("out"):
		tag = "out"
	if tag == "":
		return
	_cam_done[tag] = true
	if _cam == null:
		_cam = Camera3D.new()
		get_parent().add_child(_cam)
		_cam.fov = 60.0
	var xf =  car.shown_transform()
	var eye =  xf * Vector3(-3.6, 1.7, 1.2)
	var look =  xf * Vector3(-0.4, 0.9, -0.1)
	if tag.begins_with("drive"):
		eye = xf * Vector3(-3.2, 1.5, -0.6)
	_cam.look_at_from_position(eye, look)
	_cam.current = true
	_shot.call_deferred(car_cam.path_join("veh_%s.png" % tag))


func _shot(path: String) -> void :
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("car cam: ", path)


static func add_pad(parent: Node, at: Vector3) -> void :
	var body =  StaticBody3D.new()
	body.name = "TestPad"
	body.set_meta("surface", "concrete")
	body.set_meta("net_skip", true)
	var cs =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = Vector3(2000.0, 1.0, 2000.0)
	cs.shape = box
	body.add_child(cs)
	var wall =  CollisionShape3D.new()
	var wb =  BoxShape3D.new()
	wb.size = Vector3(30.0, 4.0, 1.0)
	wall.shape = wb
	wall.position = Vector3(0.0, 2.5, -90.0)
	body.add_child(wall)
	parent.add_child(body)
	body.global_position = at + Vector3.DOWN * 0.5


static func car_input(plan: String, t: float) -> Array:
	var mv =  Vector2.ZERO
	var hand =  false
	match plan:
		"drive":
			if t < 4.0:
				mv = Vector2(0.0, 1.0)
			elif t < 6.0:
				mv = Vector2(-0.6, 1.0)
			elif t < 8.0:
				mv = Vector2(0.8, 1.0)
			elif t < 9.5:
				mv = Vector2(0.0, -1.0)
			elif t < 11.0:
				mv = Vector2(0.7, 1.0)
				hand = true
			elif t < 15.0:
				mv = Vector2(sin(t * 2.0) * 0.8, 1.0)
			elif t < 18.0:
				mv = Vector2(0.0, -1.0)
			elif t < 20.5:
				mv = Vector2(0.3, -1.0)
			elif t < 22.0:
				mv = Vector2(0.0, 0.3)
		"ram":
			if t < 3.0:
				mv = Vector2(0.0, 1.0)
			elif t < 7.0:
				mv = Vector2(0.0, 0.25)
			elif t < 11.0:
				mv = Vector2(0.0, -1.0)
		"short":
			if t < 3.0:
				mv = Vector2(0.0, 1.0)
			elif t < 5.2:
				mv = Vector2(0.0, -1.0)
		"circle":
			if t < 2.0:
				mv = Vector2(0.0, 0.6)
			elif t < 40.0:
				mv = Vector2(-0.55, 0.35)
		"crash":
			if t < 9.0:
				mv = Vector2(0.0, 1.0)
			elif t < 11.0:
				mv = Vector2(0.0, -1.0)
			elif t < 13.0:
				mv = Vector2(0.0, -1.0)
			elif t < 15.0:
				mv = Vector2(0.4, 1.0)
	return [mv, hand]


static func _rigid_count(n: Node) -> int:
	var c =  1 if n is RigidBody3D else 0
	for ch in n.get_children():
		c += _rigid_count(ch)
	return c


func _look_at_point(p: Vector3) -> void :
	var d =  p - player.camera.global_position
	player.yaw = atan2( - d.x, - d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _enter_by_e(dt: float) -> void :
	var car: Vehicle = null
	for id in Net.entities:
		var ve =  Net.entities[id] as NetVehicle
		if ve != null and ve.alive():
			car = ve.car
	if car == null or player.global_position.distance_to(car.global_position) > 4.0:
		_e_t = 0.0
		return
	_e_t += dt
	var dn =  car.door_of("driver")
	if car.panel_k(dn) < 0.9:
		var h: Dictionary = car.panels[dn]
		_look_at_point(car.global_transform * ((h.hinge as Vector3) + Vector3(0.0, 0.15, (h.aabb as AABB).get_center().z)))
	else:
		_look_at_point(car.seat_xform("driver").origin + Vector3.DOWN * 0.03)
	var cycle =  fmod(_e_t, 1.6)
	TouchInput.grab = _e_t > 1.0 and cycle > 1.0 and cycle < 1.12
	if TouchInput.grab and cycle - dt <= 1.0:
		_e_step += 1
		car_log.append(["e", _e_step, Net.playback, snappedf(car.panel_k(car.door_of("driver")), 0.01)])


func _log_seats() -> void :
	for id in Net.entities:
		var e =  Net.entities[id] as NetPlayer
		if e == null or not e.alive():
			continue
		var p =  e.player
		var now =  "walk"
		if p.seat != null:
			now = "%s/%d/%s" % [p.seat.seat, int(p.seat.phase), "m" if p.seat.motion != null else "-"]
		elif p.car_door.playing():
			now = "cardoor/%s" % ("open" if p.car_door.opening else "close")
		if str(_seat_seen.get(id, "")) != now:
			_seat_seen[id] = now
			car_log.append(["seat", int(id), p.role, now, snappedf(Net.playback / 60.0, 0.01)])


func _inside_aim(key: String, seat: String) -> void :
	var car =  player.seat.car
	var at =  car.seat_local(seat).origin + Vector3.UP * PlayerSeat.USE_SEAT_UP
	if key == "door":
		var dn =  car.door_of(seat)
		at = car.panel_xf(dn, car.panel_k(dn)) * ((car.panels[dn].aabb as AABB).get_center() + Vector3(0.0, 0.1, -0.15))
	elif key == "ahead":
		at = car.seat_local(seat).origin + Vector3(0.0, 0.7, -4.0)
	_look_at_point(car.global_transform * at)


func _inside_tick() -> void :
	var t =  _car_t
	if t < 3.5:
		_inside_aim("door", player.seat.seat)
		TouchInput.grab = t > 1.4 and t < 1.6
	elif t < 7.5:
		_inside_aim("seat", "front_right")
		TouchInput.grab = t > 4.4 and t < 4.6
	elif t < 11.0:
		_inside_aim("seat", "driver")
		TouchInput.grab = t > 8.4 and t < 8.6
	else:
		_inside_aim("ahead", player.seat.seat)
		TouchInput.grab = t > 12.0 and t < 12.2


func _car_tick(dt: float) -> void :
	TouchInput.move = Vector2.ZERO
	TouchInput.jump = false
	TouchInput.grab = false
	var s =  player.seat
	if s == null and enter_e and _car_t < 0.0:
		_enter_by_e(dt)
		return
	if s == null:
		if _car_t >= 0.0 and not _car_done:
			_car_done = true
			car_log.append(["left", _car_t, player.global_position])
		return
	if s.phase != PlayerSeat.Phase.SEATED and s.phase != PlayerSeat.Phase.SWITCH and s.phase != PlayerSeat.Phase.WAIT:
		return
	if _car_t < 0.0:
		_car_t = 0.0
		car_log.append(["seated", Net.playback])
	_car_t += dt
	if car_plan == "inside":
		_inside_tick()
		return
	var inp =  car_input(car_plan, _car_t)
	TouchInput.move = inp[0]
	TouchInput.jump = inp[1]
	var out_at =  23.0
	if car_plan == "circle":
		out_at = 41.0
	elif car_plan == "short":
		out_at = 8.0
	if _car_t > out_at and _car_t < out_at + 0.2:
		TouchInput.grab = true
	var car =  s.car
	var shown =  car.global_position
	if _shown_prev != Vector3.INF:
		var step =  shown - _shown_prev
		var jerk =  (step - _shown_v * dt).length()
		if car_log.size() < 4000 and fmod(_car_t, 0.25) < dt:
			car_log.append(["p", snappedf(_car_t, 0.01), snappedf(car.speed_kmh(), 0.1), snappedf(jerk * 1000.0, 0.1)])
	_shown_v = car.linear_velocity
	_shown_prev = shown


func _shoot_view() -> void :
	await get_tree().create_timer(shot_after).timeout
	var cam =  Camera3D.new()
	get_parent().add_child(cam)
	cam.look_at_from_position(shot_eye, shot_look)
	cam.current = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()


func _items_tick(dt: float) -> void :
	_t += dt
	TouchInput.move = Vector2.ZERO
	var phase =  int(_t / 3.0) % 5
	var kinds =  [FPGrenade, FPMelee, FPToolGun, FPToolGun, null]
	var want: Variant = kinds[phase]
	TouchInput.grab = phase == 4 and fmod(_t, 3.0) > 0.5
	player.pitch = -0.35
	if want == null:
		player.set_trigger(false)
		return
	var slot =  -1
	for i in player.weapons.size():
		if is_instance_of(player.weapons[i], want):
			slot = i
	if slot < 0:
		return
	if player.weapon != player.weapons[slot]:
		player.set_trigger(false)
		if player._switch_to != slot:
			player.select_weapon(slot)
		return
	if player.weapon is FPToolGun and phase == 3:
		player.set_trigger(false)
		player.set_ads(fmod(_t, 1.0) < 0.1)
		return
	player.set_ads(false)
	player.set_trigger(fmod(_t, 1.0) < 0.1)
