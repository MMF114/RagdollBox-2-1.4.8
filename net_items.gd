class_name NetItems
extends Node

const KIND_PROP =  3
const KIND_GRENADE =  4
const KIND_WEAPON =  5
const KIND_BREAKABLE =  6
const KIND_SCRAP =  9
const MELEE_GAP =  0.25
const BLED =  128
const GUARD_ARM_L =  0
const GUARD_ARM_R =  1
const GUARD_BLOCK =  2
const GUARD_BROKEN =  3
const GUARD_PERFECT =  4
const GUARD_RECOIL =  5
const GUARD_RECOIL_PERFECT =  6
const TOOL_GAP =  0.15
const THROW_GAP =  0.4
const LIVE_PER_PLAYER =  6
const WALL_BACK =  0.1
const WALL_TOUCH =  0.06
const REACH_SLACK =  1.6
const MAX_ANGLE =  deg_to_rad(25.0)
const PICK_SOUND =  "med_pocket"
const PICK_DB =  -2.0
const BOARD_REACH =  6.0
const BOARD_GAP =  0.5
const AMMO_KEEP =  120
enum {FX_BEAM, FX_DELETE, FX_FREEZE, FX_SWITCH, FX_REACH, FX_TOSS, FX_BOARD, FX_BOARD_OPEN, FX_VIEW, FX_TURRET, FX_DOOR_HAND, FX_CAR_DOOR}

static var current: NetItems

var main: Node3D
var _last =  {}
var _ammo_tick =  0


func setup(game: Node3D) -> void :
	main = game


func _ready() -> void :
	current = self
	Net.factories[KIND_PROP] = _make_prop
	Net.factories[KIND_GRENADE] = _make_grenade
	Net.factories[KIND_WEAPON] = _make_weapon
	Net.factories[KIND_BREAKABLE] = _make_breakable
	Net.factories[KIND_SCRAP] = _make_scrap
	if Net.is_host():
		Net.on(Net.Msg.DROP, _on_drop)
		Net.on(Net.Msg.THROW, _on_throw)
		Net.on(Net.Msg.MELEE, _on_melee)
		Net.on(Net.Msg.TOOL, _on_tool)
		Net.on(Net.Msg.MED, _on_med)
		Net.on(Net.Msg.BOARD, _on_board)
	elif Net.is_client():
		Net.on(Net.Msg.MELEE_FX, _on_melee_fx)
		Net.on(Net.Msg.GUARD, _on_guard)
		Net.on(Net.Msg.TOOL_FX, _on_tool_fx)
		Net.on(Net.Msg.SOUND, _on_sound)
		Net.on(Net.Msg.MED, _on_painkiller)
		Net.on(Net.Msg.ITEMS, _on_items)
		Net.on(Net.Msg.AMMO, _on_ammo)


func _player(peer: int) -> Player:
	var np =  NetPlayers.current
	var p: Player = np.player_of(peer) if is_instance_valid(np) else null
	if p == null or p.is_down() or p.is_dead():
		return null
	return p


func _too_soon(peer: int, what: String, gap: float) -> bool:
	var key =  "%d:%s" % [peer, what]
	var now =  Net.tick
	if now - int(_last.get(key, -100000)) < roundi(gap * Net.TICK_RATE):
		return true
	_last[key] = now
	return false


static func _vel(w: NetWriter, v: Vector3) -> void :
	w.s16(clampi(roundi(v.x * 100.0), -32768, 32767))
	w.s16(clampi(roundi(v.y * 100.0), -32768, 32767))
	w.s16(clampi(roundi(v.z * 100.0), -32768, 32767))


static func _read_vel(r: NetReader) -> Vector3:
	var x =  r.s16()
	var y =  r.s16()
	var z =  r.s16()
	return Vector3(x, y, z) / 100.0


static func sound(source: Node, at: Vector3, id: String, db: float, bus: String, pitch =  1.0, which =  -1, reliable =  false) -> void :
	var ent =  Net.entity_of(source) if current != null and Net.is_host() else 0
	if ent != 0:
		sound_at(at, id, db, bus, pitch, which, ent, reliable)


static func sound_at(at: Vector3, id: String, db: float, bus: String, pitch =  1.0, which =  -1, ent =  0, reliable =  false) -> void :
	if current == null or not Net.is_host():
		return
	var m =  NetWriter.new(Net.Msg.SOUND)
	m.pos(at)
	m.text(id)
	m.s8(clampi(roundi(db * 2.0), -128, 127))
	m.text(bus)
	m.u8(clampi(roundi(pitch * 100.0), 10, 255))
	m.u8(clampi(which + 1, 0, 255))
	m.u16(ent)
	Net.send_all(m.bytes(), reliable)


func _on_sound(_from: int, r: NetReader) -> void :
	var at =  r.pos()
	var id =  r.text()
	var db =  float(r.s8()) / 2.0
	var bus =  r.text()
	var pitch =  float(r.u8()) / 100.0 if r.left() > 0 else 1.0
	var which =  r.u8() - 1 if r.left() > 0 else -1
	var ent =  r.u16() if r.left() >= 2 else 0
	if r.ok and id.begins_with(MapSounds.PREFIX):
		MapSounds.remote(main, at, id, db)
	elif r.ok and DollVoice.is_voice(id):
		DollVoice.remote(main, at, id, db, bus, pitch, which, ent)
	elif r.ok:
		Sfx.play_point(main, at, id, db, bus, pitch)




static func send_throw(w: FPGrenade, at: Transform3D, v: Vector3) -> void :
	var m =  NetWriter.new(Net.Msg.THROW)
	m.u8(w.player.weapons.find(w))
	m.pos(at.origin)
	m.quat(at.basis.get_rotation_quaternion())
	_vel(m, v)
	Net.send_server(m.bytes(), true)


func _on_throw(from: int, r: NetReader) -> void :
	var slot =  r.u8()
	var at =  r.pos()
	var q =  r.quat()
	var v =  _read_vel(r)
	var p =  _player(from)
	if not r.ok or p == null or slot >= p.weapons.size() or not (p.weapons[slot] is FPGrenade):
		return
	if not RoomRules.allowed(from, "explosives"):
		return
	var w =  p.weapons[slot] as FPGrenade
	if w != p.weapon or w.count <= 0 or at.distance_to(p.camera.global_position) > REACH_SLACK:
		return
	if _too_soon(from, "throw", THROW_GAP) or _live_of(p) >= LIVE_PER_PLAYER:
		return
	at = near_side(p, at, WALL_BACK)
	w.count -= 1
	var sp =  ModArms.throw_of(w.def.id)
	var top =  maxf(float(sp.get("speed", FragGrenade.THROW_SPEED)) + absf(float(sp.get("lift", 0.0))), float(sp.get("lob_speed", FPGrenade.LOB_SPEED))) + 4.0 + p.velocity.length()
	grenade(FragGrenade.launch(p, Transform3D(Basis(q), at), v.limit_length(top), w.def.id))


static func _live_of(p: Player) -> int:
	var n =  0
	for g in FragGrenade.live:
		if is_instance_valid(g) and g.thrower == p:
			n += 1
	return n


static func wall_hit(p: Player, at: Vector3) -> Dictionary:
	var eye =  p.camera.global_position
	if eye.distance_squared_to(at) < 1e-06 or not p.is_inside_tree():
		return {}
	var space =  p.get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.create(eye, at)
	q.collide_with_areas = false
	var skip: Array[RID] = p.self_rids()
	for i in 6:
		q.exclude = skip
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return {}
		if hit.collider is StaticBody3D:
			return hit
		skip.append(hit.rid as RID)
	return {}


static func near_side(p: Player, at: Vector3, back: float) -> Vector3:
	var hit =  wall_hit(p, at)
	if hit.is_empty():
		return at
	var eye =  p.camera.global_position
	var to =  hit.position as Vector3
	return to + (eye - to).normalized() * minf(back, eye.distance_to(to))


static func through_wall(p: Player, at: Vector3) -> bool:
	var hit =  wall_hit(p, at)
	return not hit.is_empty() and (hit.position as Vector3).distance_to(at) > WALL_TOUCH


static func send_med(w: FPMed, step: String) -> void :
	var m =  NetWriter.new(Net.Msg.MED)
	m.u8(w.player.weapons.find(w))
	var code =  FPMed.STEPS.find(step)
	m.u8(code if code >= 0 else 255)
	if code < 0:
		m.text(step)
	Net.send_server(m.bytes(), true)


func _on_med(from: int, r: NetReader) -> void :
	var slot =  r.u8()
	var code =  r.u8()
	var step: String = r.text().left(32) if code == 255 else (str(FPMed.STEPS[code]) if code < FPMed.STEPS.size() else "")
	var p =  _player(from)
	if not r.ok or p == null or slot >= p.weapons.size() or not (p.weapons[slot] is FPMed) or step == "" or p.weapons[slot] != p.weapon:
		return
	var w =  p.weapons[slot] as FPMed
	if code == 255 and not (ModArms.med_of(w.def.id).get("effects", {}) as Dictionary).has(step):
		return
	if _too_soon(from, "med" + step, w.min_gap()):
		return
	var before =  w.count
	if not w.consume(step):
		return
	FPMed.use_step(p, w.def.id, step)
	if w.count != before:
		p.used_item(w)


static func items_changed(p: Player) -> void :
	if current == null or not Net.is_host() or p == null:
		return
	var bytes =  _items_msg(p)
	if not bytes.is_empty():
		Net.send_all(bytes, true)


static func _items_msg(p: Player) -> PackedByteArray:
	if not is_instance_valid(p):
		return PackedByteArray()
	var ent =  Net.entity_of(p)
	if ent == 0:
		return PackedByteArray()
	var m =  NetWriter.new(Net.Msg.ITEMS)
	m.u16(ent)
	m.text(Inventory.encode(p))
	return m.bytes()


static func join_items(peer: int, players: Array) -> void :
	for p in players:
		if is_instance_valid(p):
			Net.join_push(peer, _items_msg.bind(p))


func _on_items(_from: int, r: NetReader) -> void :
	var p =  NetCombat.holder(r.u16())
	var list =  Inventory.decode(r.text())
	if r.ok and p != null:
		p.set_items(list)


func _physics_process(_dt: float) -> void :
	if not Net.is_host():
		return
	_ammo_tick += 1
	if _ammo_tick % AMMO_KEEP != 0:
		return
	for id in Net.entities:
		var e: NetEntity = Net.entities[id]
		if e is NetPlayer and e.alive():
			var p =  (e as NetPlayer).player
			if is_instance_valid(p) and p.role == Player.Role.REMOTE:
				_send_ammo(p, false)


static func ammo_changed(p: Player) -> void :
	if current == null or not Net.is_host() or not is_instance_valid(p) or p.role != Player.Role.REMOTE:
		return
	_send_ammo(p, true)


static func _send_ammo(p: Player, reliable: bool) -> void :
	var ent =  Net.entity_of(p)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.AMMO)
	m.u16(ent)
	Ammo.write(m, p.ammo_ctrl.bank)
	Net.send_to(p.peer, m.bytes(), reliable)


func _on_ammo(_from: int, r: NetReader) -> void :
	var p =  NetCombat.holder(r.u16())
	var bank =  Ammo.read(r)
	if r.ok and p != null and p.role == Player.Role.LOCAL:
		p.ammo_ctrl.apply(bank)


static func picked(prop: Node3D) -> void :
	Sfx.play_point(prop, prop.global_position, PICK_SOUND, PICK_DB, "handling")
	sound(prop, prop.global_position, PICK_SOUND, PICK_DB, "handling")


static func painkiller_taken(p: Player) -> void :
	if not Net.is_host():
		return
	var ent =  Net.entity_of(p)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.MED)
	m.u16(ent)
	Net.send_all(m.bytes(), true)


func _on_painkiller(_from: int, r: NetReader) -> void :
	var p =  NetCombat.holder(r.u16())
	if r.ok and p != null and p.role == Player.Role.PUPPET:
		p.vitals.take_painkiller()


static func grenade(g: FragGrenade) -> void :
	if current == null or not Net.is_host() or g == null:
		return
	var w =  NetWriter.new()
	w.pos(g.global_position)
	w.quat(g.global_basis.get_rotation_quaternion())
	var by =  g.thrower as Player
	w.u16(by.peer if by != null else 0)
	w.text(g.weapon)
	Net.spawn(NetBody.new(g), KIND_GRENADE, w.bytes())


func _make_grenade(_id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var at =  r.pos()
	var q =  r.quat()
	var by =  r.u16()
	var wid =  r.text() if r.left() > 0 else ""
	var g =  FragGrenade.new()
	g.use(wid)
	main.add_child(g)
	g.global_transform = Transform3D(Basis(q), at)
	var e =  NetBody.new(g)
	e.make_replica()
	var pin =  g._part("Pin")
	if pin != null:
		pin.queue_free()
	if not Net.catching_up():
		g._release_spoon(r.ok and by == Net.local_id())
	return e




static func send_melee(w: FPMelee, at: Vector3, dir: Vector3) -> void :
	var m =  NetWriter.new(Net.Msg.MELEE)
	m.u8(w.player.weapons.find(w))
	m.f32(Net.playback)
	m.pos(at)
	NetCombat._write_dir(m, dir)
	Net.send_server(m.bytes(), true)


func _on_melee(from: int, r: NetReader) -> void :
	var slot =  r.u8()
	var view_t =  r.f32()
	var at =  r.pos()
	var dir =  NetCombat._read_dir(r)
	var p =  _player(from)
	if not r.ok or p == null or slot >= p.weapons.size() or not (p.weapons[slot] is FPMelee) or p.weapons[slot] != p.weapon:
		return
	if not is_finite(view_t) or MeleeGuard.shaken(p):
		return
	if at.distance_to(p.camera.global_position) > REACH_SLACK or _too_soon(from, "melee", MELEE_GAP):
		return
	if through_wall(p, at):
		return
	if not RoomRules.allowed(from, "melee"):
		return
	view_t = NetCombat.current.rewind(from, view_t)
	var hit =  NetCombat.current.melee_trace(Net.entity_of(p), at, (p.weapons[slot] as FPMelee).hit_radius(), view_t, p.self_rids())
	if hit.is_empty():
		return
	if not RoomRules.allowed(from, "pvp") and NetCombat.player_part(hit.collider) != null:
		return
	if not (p.weapons[slot] as FPMelee).take_turn():
		return
	(p.weapons[slot] as FPMelee).strike_as(hit.collider, hit.position, hit.normal, dir)


static func melee_landed(w: FPMelee, surface: String, bled =  false) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(w.player)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.MELEE_FX)
	m.u16(ent)
	m.u8(w.player.weapons.find(w))
	m.u8(SurfaceAudio.code_of(surface) | (BLED if bled else 0))
	Net.send_all(m.bytes(), true)


static func guarded(victim: Player, part: String, lock =  0.0, stun =  0.0) -> void :
	_guard_msg(victim, GUARD_ARM_L if part.ends_with("L") else GUARD_ARM_R, lock, stun)


static func parried(victim: Player, out: int, lock =  0.0, stun =  0.0) -> void :
	var code =  GUARD_BLOCK
	if out == MeleeGuard.Out.BROKEN:
		code = GUARD_BROKEN
	elif out == MeleeGuard.Out.PERFECT:
		code = GUARD_PERFECT
	_guard_msg(victim, code, lock, stun)


static func recoiled(attacker: Player, stop: float, shaken: float, perfect: bool) -> void :
	_guard_msg(attacker, GUARD_RECOIL_PERFECT if perfect else GUARD_RECOIL, stop, shaken)


static func _guard_msg(p: Player, code: int, a: float, b: float) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(p)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.GUARD)
	m.u16(ent)
	m.u8(code)
	m.u8(clampi(roundi(a * 100.0), 0, 255))
	m.u8(clampi(roundi(b * 100.0), 0, 255))
	Net.send_all(m.bytes(), true)


func _on_guard(_from: int, r: NetReader) -> void :
	var p =  NetCombat.holder(r.u16())
	var code =  r.u8()
	var a =  r.u8() / 100.0
	var b =  r.u8() / 100.0
	if not r.ok or p == null:
		return
	var g =  MeleeGuard.of(p)
	if code == GUARD_RECOIL or code == GUARD_RECOIL_PERFECT:
		var aw =  p.weapon as FPMelee
		if aw != null:
			aw.recoiled(a, b, code == GUARD_RECOIL_PERFECT)
		return
	g.lock_for(a)
	g.shake_for(b)
	if code >= GUARD_BLOCK:
		var w =  p.weapon as FPMelee
		if w == null or w is FPFists:
			return
		if code == GUARD_BROKEN:
			w.guard_break(a)
		else:
			w.parry_hit(code == GUARD_PERFECT)
		return
	if not (p.weapon is FPFists):
		return
	(p.weapon as FPFists).guard_hit("farmL" if code == GUARD_ARM_L else "farmR")
	if a > 0.0:
		(p.weapon as FPFists).guard_broken()


func _on_melee_fx(_from: int, r: NetReader) -> void :
	var p =  NetCombat.holder(r.u16())
	var slot =  r.u8()
	var code =  r.u8()
	var surface =  SurfaceAudio.surface_of(code & ~ BLED)
	if not r.ok or p == null or slot >= p.weapons.size():
		return
	var w =  p.weapons[slot] as FPMelee
	if w != null and code & BLED != 0:
		w.bloodied()
	if w != null and surface != SurfaceAudio.NONE:
		w._sound(SurfaceAudio.melee_key(surface))




static func send_tool(w: FPToolGun, kind: int, id: String, from: Vector3, dir: Vector3, tune: Dictionary = {}) -> void :
	var m =  NetWriter.new(Net.Msg.TOOL)
	m.u8(kind)
	m.text(id)
	m.pos(from)
	NetCombat._write_dir(m, dir)
	SpawnTune.write(m, tune)
	Net.send_server(m.bytes(), true)


func _on_tool(from: int, r: NetReader) -> void :
	var kind =  r.u8()
	var id =  r.text()
	var origin =  r.pos()
	var dir =  NetCombat._read_dir(r)
	var tune =  SpawnTune.read(r, id)
	var p =  _player(from)
	if not r.ok or kind > ToolFX.DELETE or p == null or not (p.weapon is FPToolGun) or _too_soon(from, "tool", TOOL_GAP):
		return
	if origin.distance_to(p.camera.global_position) > REACH_SLACK:
		return
	origin = near_side(p, origin, 0.02)
	var view =  - Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)).z
	if view.angle_to(dir) > MAX_ANGLE:
		return
	if kind == ToolFX.SPAWN and not SpawnCatalog.ids().has(id):
		return
	if kind == ToolFX.SPAWN and SpawnCatalog.HOST_ONLY.has(id) and from != 1:
		return
	if not RoomRules.allowed(from, RoomRules.place_perm(id) if kind == ToolFX.SPAWN else "delete"):
		return
	(p.weapon as FPToolGun).perform(kind, id, origin, dir, RoomRules.tune_for(from, tune) if kind == ToolFX.SPAWN else {})


static func tool_fired(w: FPToolGun, kind: int, to: Vector3) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(w.player)
	var owner_peer =  0
	var np =  Net.entities.get(ent) as NetPlayer
	if np != null:
		owner_peer = np.owner_id
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_BEAM)
	m.u16(ent)
	m.u8(kind)
	m.pos(to)
	var bytes =  m.bytes()
	for id in Net.peers:
		if id != 1 and id != owner_peer and bool(Net.peers[id].ready):
			Net.send_to(id, bytes, true)


static func reached(p: Player, at: Vector3) -> void :
	if current == null or not Net.is_host() or p == null:
		return
	var ent =  Net.entity_of(p)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_REACH)
	m.u16(ent)
	m.pos(at)
	_to_others(ent, m.bytes())


static func door_hand(p: Player, d: Door, act: int, inside: bool, right: bool, on: bool, spot =  0) -> void :
	if current == null or not Net.is_host() or p == null or d == null:
		return
	var ent =  Net.entity_of(p)
	var de =  Net.entity_of(d)
	if ent == 0 or de == 0:
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_DOOR_HAND)
	m.u16(ent)
	m.u16(de)
	m.u8((1 if on else 0) | (2 if inside else 0) | (4 if right else 0) | (act & 3) << 3 | (spot & 3) << 5)
	var bytes =  m.bytes()
	for id in Net.peers:
		if id != 1 and bool(Net.peers[id].ready):
			Net.send_to(id, bytes, true)


static func car_door(p: Player, v: Vehicle, n: String, opening: bool, stage: int, root: Transform3D) -> void :
	if current == null or not Net.is_host() or p == null or v == null:
		return
	var ent =  Net.entity_of(p)
	var ce =  Net.entity_of(v)
	if ent == 0 or ce == 0:
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_CAR_DOOR)
	m.u16(ent)
	m.u16(ce)
	m.u8(v.panels.keys().find(n))
	m.u8((1 if opening else 0) | (stage & 3) << 1)
	m.pos(root.origin)
	m.quat(root.basis.get_rotation_quaternion())
	var bytes =  m.bytes()
	for id in Net.peers:
		if id != 1 and bool(Net.peers[id].ready):
			Net.send_to(id, bytes, true)


static func _to_others(ent: int, bytes: PackedByteArray) -> void :
	var owner_peer =  0
	var np =  Net.entities.get(ent) as NetPlayer
	if np != null:
		owner_peer = np.owner_id
	for id in Net.peers:
		if id != 1 and id != owner_peer and bool(Net.peers[id].ready):
			Net.send_to(id, bytes, true)


const THROW_CARRIED =  255


static func send_drop(slot: int) -> void :
	var m =  NetWriter.new(Net.Msg.DROP)
	m.u8(clampi(slot, 0, 255))
	Net.send_server(m.bytes(), true)


func _on_drop(from: int, r: NetReader) -> void :
	var slot =  r.u8()
	var p =  _player(from)
	if not r.ok or p == null:
		return
	if slot == THROW_CARRIED:
		p.haul.throw()
		return
	if slot >= p.weapons.size() or p.weapons[slot] != p.weapon:
		return
	if p.toss.begin(p, p.weapon, true, true):
		tossed(p)


static func tossed(p: Player) -> void :
	if current == null or not Net.is_host() or p == null:
		return
	var ent =  Net.entity_of(p)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_TOSS)
	m.u16(ent)
	_to_others(ent, m.bytes())


static func weapon_dropped(node: DroppedWeapon) -> void :
	if current == null or not Net.is_host() or node == null:
		return
	var w =  NetWriter.new()
	w.text(node.weapon_id)
	w.pos(node.global_position)
	w.quat(node.global_basis.get_rotation_quaternion())
	w.u16(clampi(node.ammo, 0, 65535))
	w.text(node.mods)
	Net.spawn(NetBody.new(node), KIND_WEAPON, w.bytes())


static func breakable_spawned(node: MapBreakable) -> void :
	if current == null or not Net.is_host() or node == null:
		return
	var w =  NetWriter.new()
	w.text(JSON.stringify(node.spec.get("obj", {})))
	w.pos(node.global_position)
	w.quat(node.global_basis.get_rotation_quaternion())
	Net.spawn(NetBreakable.new(node), KIND_BREAKABLE, w.bytes())


static func scrap_spawned(node: SawScrap) -> void :
	if current == null or not Net.is_host() or node == null or not is_instance_valid(node.doll):
		return
	var ent =  Net.entity_of(node.doll.body("pelvis"))
	if ent == 0:
		return
	var w =  NetWriter.new()
	w.u16(ent)
	w.u8(node.serial & 255)
	w.pos(node.global_position)
	w.quat(node.global_basis.get_rotation_quaternion())
	w.f32(node.mass)
	w.u8(node.cells.size())
	var names: Array = node.doll.bodies.keys()
	for e: Array in node.cells:
		var c: DollCells.Cell = e[0]
		var rel: Transform3D = e[1]
		w.u8(names.find(c.part))
		w.rel(rel.origin)
		w.quat(rel.basis.get_rotation_quaternion())
		w.u8(c.planes.size())
		for pl: Array in c.planes:
			w.f32((pl[0] as Vector3).x)
			w.f32((pl[0] as Vector3).y)
			w.f32((pl[0] as Vector3).z)
			w.f32(float(pl[1]))
	Net.spawn(NetBody.new(node), KIND_SCRAP, w.bytes())


func _make_scrap(_id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var src: NetEntity = Net.entities.get(r.u16())
	var serial =  r.u8()
	var at =  r.pos()
	var q =  r.quat()
	var mass =  r.f32()
	var count =  r.u8()
	var list =  []
	var rd =  src.ragdoll_of() if src != null and src.alive() else null
	var names: Array = rd.bodies.keys() if rd != null else []
	for i in count:
		var idx =  r.u8()
		var origin =  r.rel()
		var turn =  r.quat()
		var planes =  []
		for k in r.u8():
			planes.append([Vector3(r.f32(), r.f32(), r.f32()), r.f32()])
		list.append([idx, Transform3D(Basis(turn), origin), planes])
	if not r.ok:
		return null
	var node: SawScrap = null
	if rd != null and rd.limbs != null and rd.limbs.cells != null:
		node = rd.limbs.cells.scraps.get(serial) as SawScrap
	if not is_instance_valid(node):
		node = SawScrap.rebuild(rd, names, list, serial)
		if node == null:
			return null
		main.add_child(node)
		node.global_transform = Transform3D(Basis(q), at)
	node.mass = maxf(mass, 0.05)
	var e =  NetBody.new(node)
	e.make_replica()
	return e


func _make_breakable(_id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var raw: Variant = JSON.parse_string(r.text())
	var at =  r.pos()
	var q =  r.quat()
	if not r.ok or not (raw is Dictionary):
		return null
	var map: Dictionary = Net.map_data if Net.map_data is Dictionary else {}
	var assets: Dictionary = map.get("assets") if map.get("assets") is Dictionary else {}
	var node =  MapBreakable.build(raw, Transform3D(Basis(q), at), assets)
	var holder =  main.get_node_or_null("Restored") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Restored"
		main.add_child(holder)
	holder.add_child(node, true)
	node.global_transform = Transform3D(Basis(q), at)
	var e =  NetBreakable.new(node)
	e.make_replica()
	return e


func _make_weapon(_id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var id =  r.text()
	var at =  r.pos()
	var q =  r.quat()
	var rounds =  r.u16()
	var mods =  r.text()
	if not r.ok or not Inventory.weapon_id(id):
		return null
	var node =  DroppedWeapon.make(id, rounds, mods, main)
	if node == null:
		return null
	node.global_transform = Transform3D(Basis(q), at)
	var e =  NetBody.new(node)
	e.make_replica()
	return e


static func spawned(node: Node3D, id: String, at: Vector3) -> void :
	if current == null or not Net.is_host() or node == null:
		return
	if node is TrainingDummy:
		var dolls =  current.main.get("_net_dolls") as NetDolls
		if dolls != null:
			dolls.register(node as TrainingDummy, at)
		return
	if not (node is RigidBody3D):
		return
	var w =  NetWriter.new()
	w.text(id)
	w.pos(node.global_position)
	w.quat(node.global_basis.get_rotation_quaternion())
	w.pos(at)
	w.f32(node.global_basis.get_scale().x)
	if node.has_method("net_state"):
		w.u8(int(node.call("net_state")))
	if node.has_method("net_write"):
		node.set_meta("net_head", w.size())
		node.call("net_write", w)
	var ent: NetEntity = node.call("net_entity") if node.has_method("net_entity") else NetBody.new(node as RigidBody3D)
	Net.spawn(ent, KIND_PROP, w.bytes())


static func deleted(target: Node, at: Vector3) -> void :
	if current == null or not Net.is_host() or target == null:
		return
	var ent =  Net.entity_of(target)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_DELETE)
	m.u16(ent)
	m.pos(at)
	Net.send_all(m.bytes(), true)


static func switched(node: Node, on: bool) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(node)
	if ent == 0:
		return
	var e: NetEntity = Net.entities.get(ent)
	if e != null and not e.spawn_data.is_empty():
		var data =  e.spawn_data
		data[data.size() - 1] = 1 if on else 0
		e.spawn_data = data
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_SWITCH)
	m.u16(ent)
	m.u8(1 if on else 0)
	Net.send_all(m.bytes(), true)


static func board_changed(node: Node) -> void :
	if current == null or not Net.is_host() or not node.has_method("net_write"):
		return
	var ent =  Net.entity_of(node)
	if ent == 0:
		return
	var e: NetEntity = Net.entities.get(ent)
	if e != null and not e.spawn_data.is_empty() and node.has_meta("net_head"):
		var w =  NetWriter.new()
		w.raw(e.spawn_data.slice(0, int(node.get_meta("net_head"))))
		node.call("net_write", w)
		e.spawn_data = w.bytes()
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_BOARD)
	m.u16(ent)
	node.call("net_write", m)
	Net.send_all(m.bytes(), true)


static func board_open(peer: int, board: PropBoard) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(board)
	if ent == 0:
		return
	var manage =  board.can_manage(peer)
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_BOARD_OPEN)
	m.u16(ent)
	m.u8((1 if board.can_edit(peer) else 0) | (2 if manage else 0))
	if manage:
		var list =  board.roster(peer)
		var rows: Array = list.rows
		m.u8(1 if bool(list.open) else 0)
		m.u8(mini(rows.size(), 255))
		for i in mini(rows.size(), 255):
			var row: Dictionary = rows[i]
			m.u32(int(row.peer))
			m.text(str(row.name))
			m.u8((1 if bool(row.allow) else 0) | (2 if bool(row.fixed) else 0))
	Net.send_to(peer, m.bytes(), true)


static func send_board(board: Node, t: String, perms: Variant) -> void :
	var ent =  Net.entity_of(board)
	if ent == 0 or not Net.is_client():
		return
	var m =  NetWriter.new(Net.Msg.BOARD)
	m.u16(ent)
	m.text(t)
	if perms is Dictionary:
		var peers: Dictionary = (perms as Dictionary).get("peers", {})
		m.u8(1)
		m.u8(1 if bool((perms as Dictionary).get("open", true)) else 0)
		m.u8(mini(peers.size(), 255))
		var n =  0
		for p in peers:
			if n >= 255:
				break
			m.u32(int(p))
			m.u8(1 if bool(peers[p]) else 0)
			n += 1
	else:
		m.u8(0)
	Net.send_server(m.bytes(), true)


func _on_board(from: int, r: NetReader) -> void :
	var ent =  r.u16()
	var t =  r.text()
	var perms: Variant = null
	if r.u8() == 1:
		var open =  r.u8() == 1
		var peers =  {}
		for i in r.u8():
			var p =  r.u32()
			peers[p] = r.u8() == 1
		perms = {"open": open, "peers": peers}
	if not r.ok:
		return
	var e: NetEntity = Net.entities.get(ent)
	if e == null or not e.alive() or not (e.node is PropBoard):
		return
	var p =  _player(from)
	if p == null or p.global_position.distance_to((e.node as Node3D).global_position) > BOARD_REACH:
		return
	if _too_soon(from, "board", BOARD_GAP):
		return
	(e.node as PropBoard).edit(from, t, perms)


static func view_to(peer: int, prop: Node) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(prop)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_VIEW)
	m.u16(ent)
	Net.send_to(peer, m.bytes(), true)


static func turret_cue(node: Node, kind: int, dir: Vector3, dist: float) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(node)
	if ent == 0:
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_TURRET)
	m.u16(ent)
	m.u8(kind)
	if kind <= PropTurret.Cue.SHOT_R:
		NetCombat._write_dir(m, dir)
		m.u16(clampi(roundi(dist * 10.0), 0, 65535))
	Net.send_all(m.bytes(), false)


static func froze(at: Vector3, on: bool) -> void :
	if current == null or not Net.is_host():
		return
	var m =  NetWriter.new(Net.Msg.TOOL_FX)
	m.u8(FX_FREEZE)
	m.u8(1 if on else 0)
	m.pos(at)
	Net.send_all(m.bytes(), true)


func _make_prop(_id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var kind =  r.text()
	var at =  r.pos()
	var q =  r.quat()
	var fx_at =  r.pos()
	var s =  r.f32()
	if not r.ok:
		return null
	var node =  SpawnCatalog.create(kind, main)
	if node == null or not (node is RigidBody3D):
		if node != null:
			node.queue_free()
		return null
	s = SpawnTune.limit("scale", s if not is_nan(s) else 1.0)
	node.global_transform = Transform3D(Basis(q) * Basis.from_scale(Vector3.ONE * s), at)
	if r.left() > 0 and node.has_method("set_on"):
		node.call("set_on", r.u8() != 0, false)
	if r.left() > 0 and node.has_method("net_read"):
		node.call("net_read", r)
	var e: NetEntity = node.call("net_entity") if node.has_method("net_entity") else NetBody.new(node as RigidBody3D)
	e.call("make_replica")
	if not Net.catching_up():
		ToolFX.of(main).materialize(node, fx_at)
	return e


func _on_tool_fx(_from: int, r: NetReader) -> void :
	match r.u8():
		FX_BEAM:
			var e =  Net.entities.get(r.u16()) as NetPlayer
			var kind =  r.u8()
			var to =  r.pos()
			if not r.ok or e == null or not e.alive():
				return
			var tool =  e.player.tool_gun()
			if tool != null:
				var from =  tool.global_position
				tool.show_fire(kind, to, (to - from).normalized())
		FX_DELETE:
			var id =  r.u16()
			var at =  r.pos()
			var e: NetEntity = Net.entities.get(id)
			if not r.ok or e == null or not e.alive():
				return
			Net.entities.erase(id)
			ToolFX.of(main).dematerialize(e.node as Node3D, at)
		FX_FREEZE:
			var on =  r.u8() == 1
			var at =  r.pos()
			if r.ok and not Net.catching_up():
				ToolFX.of(main).freeze(at, on)
		FX_SWITCH:
			var id =  r.u16()
			var on =  r.u8() == 1
			var e: NetEntity = Net.entities.get(id)
			if r.ok and e != null and e.alive() and e.node.has_method("set_on"):
				e.node.call("set_on", on, not Net.catching_up())
		FX_REACH:
			var p =  NetCombat.holder(r.u16())
			var at =  r.pos()
			if r.ok and p != null and not Net.catching_up():
				var item =  Pickup.node_at(p, at)
				if item == null or not p.pickup.begin(item, at, Callable()):
					p.reach.begin(p, at)
		FX_DOOR_HAND:
			var p =  NetCombat.holder(r.u16())
			var e: NetEntity = Net.entities.get(r.u16())
			var f =  r.u8()
			if r.ok and p != null and e != null and e.alive() and e.node is Door and not Net.catching_up():
				p.door_hand.show(p, e.node as Door, (f >> 3) & 3, f & 2 != 0, f & 4 != 0, f & 1 != 0, (f >> 5) & 3)
		FX_CAR_DOOR:
			var p =  NetCombat.holder(r.u16())
			var e: NetEntity = Net.entities.get(r.u16())
			var pi =  r.u8()
			var f =  r.u8()
			var at =  r.pos()
			var q =  r.quat()
			if r.ok and p != null and e != null and e.alive() and e.node is Vehicle and not Net.catching_up():
				var v =  e.node as Vehicle
				if pi < v.panels.size():
					p.car_door.show(p, v, String(v.panels.keys()[pi]), f & 1 != 0, f >> 1 & 3, Transform3D(Basis(q), at))
		FX_TOSS:
			var p =  NetCombat.holder(r.u16())
			if r.ok and p != null and not Net.catching_up() and p.weapon != null:
				p.toss.begin(p, p.weapon, false, true)
		FX_BOARD:
			var e: NetEntity = Net.entities.get(r.u16())
			if r.ok and e != null and e.alive() and e.node.has_method("net_read"):
				e.node.call("net_read", r)
		FX_BOARD_OPEN:
			_on_board_open(r)
		FX_VIEW:
			var e: NetEntity = Net.entities.get(r.u16())
			var me: Player = main.get("player") as Player if main != null else null
			if r.ok and e != null and e.alive() and e.node is Node3D and not Net.catching_up():
				CameraView.enter(me, e.node as Node3D)
		FX_TURRET:
			var e: NetEntity = Net.entities.get(r.u16())
			var kind =  r.u8()
			var dir =  Vector3.ZERO
			var dist =  0.0
			if kind <= PropTurret.Cue.SHOT_R:
				dir = NetCombat._read_dir(r)
				dist = float(r.u16()) / 10.0
			if r.ok and e != null and e.alive() and e.node is PropTurret and not Net.catching_up():
				(e.node as PropTurret).cue(kind, dir, dist)


func _on_board_open(r: NetReader) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var flags =  r.u8()
	var manage =  flags & 2 != 0
	var list =  {"open": true, "rows": []}
	if manage:
		list.open = r.u8() == 1
		for i in r.u8():
			var peer =  r.u32()
			var who =  NetChat.clean(r.text(), 24)
			var bits =  r.u8()
			(list.rows as Array).append({"peer": peer, "name": who, "allow": bits & 1 != 0, "fixed": bits & 2 != 0})
	if not r.ok or e == null or not e.alive() or not (e.node is PropBoard) or main == null:
		return
	var me: Player = main.get("player") as Player
	if flags & 1 == 0:
		if me != null:
			me._show_hint("无权限")
		return
	if main.has_method("open_board"):
		main.call("open_board", e.node, manage, list)
