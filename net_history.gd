class_name NetHistory
extends Node

const MARKS_MAX =  1024
const DECALS_MAX =  640
const WOUNDS_KEEPALIVE =  120

static var current: NetHistory

var joins_applied =  0
var marks_replayed =  0
var decals_replayed =  0
var wounds_set =  0
var blood_msgs =  0
var sever_applied =  0

var _marks =  {}
var _decals: Array = []
var _serial =  0
var _wound_seen =  {}


func _ready() -> void :
	current = self
	process_physics_priority = 110
	if Net.is_host():
		Net.events.peer_ready.connect(_on_peer_ready)
		Net.on(Net.Msg.CLEAR, func(from: int, _r: NetReader) -> void :
			if RoomRules.allowed(from, "clear"):
				_clear_all())
	elif Net.is_client():
		Net.on(Net.Msg.MARKS, _on_marks)
		Net.on(Net.Msg.WOUNDS, _on_wounds)
		Net.on(Net.Msg.DECALS, _on_decals)
		Net.on(Net.Msg.BLOOD, _on_blood)
		Net.on(Net.Msg.RESET, _on_reset)
		Net.on(Net.Msg.ABRADE, func(_from: int, r: NetReader) -> void : _apply_abrasion(r))
		Net.on(Net.Msg.TEAR, func(_from: int, r: NetReader) -> void : _apply_tear(r, false))
		Net.on(Net.Msg.SEVER, func(_from: int, r: NetReader) -> void : _apply_sever(r, false))
		Net.on(Net.Msg.SAW, func(_from: int, r: NetReader) -> void : _apply_saw(r, false))
		Net.on(Net.Msg.GUTS, func(_from: int, r: NetReader) -> void : _apply_guts(r, false))
		Net.on(Net.Msg.CLEAR, func(_from: int, _r: NetReader) -> void : BloodFX.of(self).clear_all())
		Net.on(Net.Msg.WIPE, func(_from: int, _r: NetReader) -> void : _wipe_local())


func _physics_process(_dt: float) -> void :
	if not Net.is_host():
		return
	for id in _wound_seen.keys():
		if not Net.entities.has(id):
			_wound_seen.erase(id)
	if Net.tick % 120 == 0:
		for id in _marks.keys():
			if not Net.entities.has(id):
				_marks.erase(id)
	for id in Net.entities:
		var e: NetEntity = Net.entities[id]
		var b =  e.bleeding_of()
		if b == null or not e.alive():
			continue
		var seen: Array = _wound_seen.get(id, [0, Net.tick])
		var due =  not b.wounds.is_empty() and Net.tick - int(seen[1]) >= WOUNDS_KEEPALIVE
		if int(seen[0]) == b.wound_serial and not due:
			continue
		_wound_seen[id] = [b.wound_serial, Net.tick]
		var bytes =  _wounds_msg(id, true)
		if not bytes.is_empty():
			Net.send_all(bytes, true)


static func request_clear() -> void :
	if current == null:
		return
	if Net.is_host():
		current._clear_all()
	elif Net.is_client():
		Net.send_server(NetWriter.new(Net.Msg.CLEAR).bytes(), true)


static func wipe() -> void :
	if current == null or not Net.is_host():
		return
	current._wipe_local()
	current._decals.clear()
	Net.send_all(NetWriter.new(Net.Msg.WIPE).bytes(), true)


static func forget_decals() -> void :
	if current != null and Net.is_host():
		current._decals.clear()


func _wipe_local() -> void :
	BloodFX.of(self).clear_all()
	var fx =  WeaponFX.of(self)
	if fx != null:
		fx.clear_decals()


func _clear_all() -> void :
	BloodFX.of(self).clear_all()
	Net.send_all(NetWriter.new(Net.Msg.CLEAR).bytes(), true)


static func abraded(body: DollPart, at: Vector3, n: Vector3, slide: Vector3, length: float, 
		half_width: float, sev: float, look: float, line =  false, blade =  false) -> bool:
	if current == null or not Net.is_host() or body == null or body.ragdoll == null:
		return false
	var ent =  Net.entity_of(body)
	if ent == 0:
		return false
	var inv =  body.global_transform.affine_inverse()
	var w =  NetWriter.new(Net.Msg.ABRADE)
	w.u16(ent)
	w.u8(body.ragdoll.bodies.keys().find(body.part_name))
	w.rel(inv * at)
	NetCombat._write_dir(w, inv.basis * n)
	NetCombat._write_dir(w, inv.basis * slide if slide.length_squared() > 1e-10 else Vector3.UP)
	w.u16(clampi(roundi(length * 10000.0), 0, 65535))
	w.u16(clampi(roundi(half_width * 10000.0), 0, 65535))
	w.u8(clampi(roundi(sev * 255.0), 0, 255))
	w.f32(look)
	w.u8((1 if line else 0) | (2 if blade else 0))
	var bytes =  w.bytes()
	current._record_mark(ent, bytes)
	Net.send_all(bytes, true)
	var r =  NetReader.new(bytes)
	r.u8()
	current._apply_abrasion(r)
	return true


static func tore(part: DollPart, at: Vector3, face: Vector3, s: float, hurts: bool, carry: Vector3, 
		tear_seed: int) -> bool:
	if current == null or not Net.is_host() or part == null or part.ragdoll == null:
		return false
	var ent =  Net.entity_of(part)
	if ent == 0:
		return false
	var inv =  part.global_transform.affine_inverse()
	var w =  NetWriter.new(Net.Msg.TEAR)
	w.u16(ent)
	w.u8(part.ragdoll.bodies.keys().find(part.part_name))
	w.rel(inv * at)
	NetCombat._write_dir(w, inv.basis * face)
	w.u8(clampi(roundi(s * 255.0), 0, 255))
	w.u8(1 if hurts else 0)
	w.s16(clampi(roundi(carry.x * 100.0), -32768, 32767))
	w.s16(clampi(roundi(carry.y * 100.0), -32768, 32767))
	w.s16(clampi(roundi(carry.z * 100.0), -32768, 32767))
	w.u32(tear_seed)
	var bytes =  w.bytes()
	current._record_mark(ent, bytes)
	Net.send_all(bytes, true)
	var r =  NetReader.new(bytes)
	r.u8()
	current._apply_tear(r, false)
	return true


static func sawed(part: DollPart, cell: int, pts: PackedVector3Array, axis: Vector3, bone: bool, bite_seed: int) -> bool:
	var w =  _saw_msg(part)
	if w == null:
		return false
	w.u8((1 if bone else 0) | (mini(pts.size(), 31) << 3))
	w.u8(cell & 255)
	for i in mini(pts.size(), 31):
		w.rel(pts[i])
	NetCombat._write_dir(w, axis)
	w.u32(bite_seed)
	current._send_saw(part, w)
	return true


static func sawn(part: DollPart, cell: int, n: Vector3, d: float) -> bool:
	var w =  _saw_msg(part)
	if w == null:
		return false
	w.u8(0)
	w.u8(cell & 255)
	w.f32(n.x)
	w.f32(n.y)
	w.f32(n.z)
	w.f32(d)
	current._send_saw(part, w)
	return true


static func _saw_msg(part: DollPart) -> NetWriter:
	if current == null or not Net.is_host() or part == null or part.ragdoll == null:
		return null
	var ent =  Net.entity_of(part)
	if ent == 0:
		return null
	var w =  NetWriter.new(Net.Msg.SAW)
	w.u16(ent)
	w.u8(part.ragdoll.bodies.keys().find(part.part_name))
	return w


func _send_saw(part: DollPart, w: NetWriter) -> void :
	var bytes =  w.bytes()
	_record_mark(Net.entity_of(part), bytes)
	Net.send_all(bytes, true)
	var r =  NetReader.new(bytes)
	r.u8()
	_apply_saw(r, false)


func _apply_saw(r: NetReader, marks_only: bool) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var idx =  r.u8()
	var flags =  r.u8()
	var cell =  r.u8()
	var pts =  PackedVector3Array()
	for i in flags >> 3:
		pts.append(r.rel())
	var axis =  Vector3.ZERO
	var last =  0.0
	var bite_seed =  0
	if pts.is_empty():
		axis = Vector3(r.f32(), r.f32(), r.f32())
		last = r.f32()
	else:
		axis = NetCombat._read_dir(r)
		bite_seed = r.u32()
	if not r.ok or e == null or not e.alive() or e.ragdoll_of() == null:
		return
	var rd =  e.ragdoll_of()
	var names: Array = rd.bodies.keys()
	if idx >= names.size() or rd.limbs == null:
		return
	var rest =  marks_only or Net.catching_up()
	if pts.is_empty():
		rd.limbs.split_at(names[idx], cell, axis.normalized(), last, rest)
		return
	DollSaw.bite(rd, names[idx], cell, pts, axis.normalized(), flags & 1 != 0, bite_seed, rest)


static func severed(rd: Ragdoll, part: String, kind: int, cut_seed: int, push: Vector3) -> bool:
	if current == null or not Net.is_host() or rd == null:
		return false
	var body =  rd.body(part)
	var ent =  Net.entity_of(body) if body != null else 0
	if ent == 0:
		return false
	var w =  NetWriter.new(Net.Msg.SEVER)
	w.u16(ent)
	w.u8(rd.bodies.keys().find(part))
	w.u8(kind)
	w.u32(cut_seed)
	w.s16(clampi(roundi(push.x * 100.0), -32768, 32767))
	w.s16(clampi(roundi(push.y * 100.0), -32768, 32767))
	w.s16(clampi(roundi(push.z * 100.0), -32768, 32767))
	var bytes =  w.bytes()
	current._record_mark(ent, bytes)
	Net.send_all(bytes, true)
	var r =  NetReader.new(bytes)
	r.u8()
	current._apply_sever(r, false)
	return true


func _apply_sever(r: NetReader, marks_only: bool) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var idx =  r.u8()
	var kind =  r.u8()
	var cut_seed =  r.u32()
	var push =  Vector3(r.s16(), r.s16(), r.s16()) / 100.0
	if not r.ok or e == null or not e.alive() or e.ragdoll_of() == null:
		return
	var rd =  e.ragdoll_of()
	var names: Array = rd.bodies.keys()
	if idx >= names.size() or rd.limbs == null:
		return
	rd.limbs.apply_cut(names[idx], kind, cut_seed, push, marks_only or Net.catching_up())
	sever_applied += 1


static func gutted(rd: Ragdoll, recs: Array) -> bool:
	if current == null or not Net.is_host() or rd == null:
		return false
	var body =  rd.body("pelvis")
	var ent =  Net.entity_of(body) if body != null else 0
	if ent == 0:
		return false
	var w =  NetWriter.new(Net.Msg.GUTS)
	w.u16(ent)
	DollGuts.write_recs(w, recs)
	var bytes =  w.bytes()
	current._record_mark(ent, bytes)
	Net.send_all(bytes, true)
	var r =  NetReader.new(bytes)
	r.u8()
	current._apply_guts(r, false)
	return true


func _apply_guts(r: NetReader, marks_only: bool) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var recs =  DollGuts.read_recs(r)
	if not DollGuts.enabled or not r.ok or e == null or not e.alive() or e.ragdoll_of() == null:
		return
	DollGuts.ensure(e.ragdoll_of()).apply(recs, marks_only or Net.catching_up())


func _apply_tear(r: NetReader, marks_only: bool) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var idx =  r.u8()
	var local =  r.rel()
	var face_local =  NetCombat._read_dir(r)
	var s =  float(r.u8()) / 255.0
	var hurts =  r.u8() == 1
	var carry =  Vector3(r.s16(), r.s16(), r.s16()) / 100.0
	var tear_seed =  r.u32()
	if not r.ok or e == null or not e.alive() or e.ragdoll_of() == null:
		return
	var names: Array = e.ragdoll_of().bodies.keys()
	if idx >= names.size():
		return
	var part: DollPart = e.ragdoll_of().bodies[names[idx]]
	var xf =  part.global_transform
	seed(tear_seed)
	BloodFX.of(self).spray.tear(part, xf * local, (xf.basis.orthonormalized() * face_local).normalized(), s, hurts, 
		carry, marks_only)


func _apply_abrasion(r: NetReader) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var idx =  r.u8()
	var local =  r.rel()
	var n_local =  NetCombat._read_dir(r)
	var slide_local =  NetCombat._read_dir(r)
	var length =  float(r.u16()) / 10000.0
	var half_width =  float(r.u16()) / 10000.0
	var sev =  float(r.u8()) / 255.0
	var look =  r.f32()
	var flags =  r.u8()
	var line =  flags & 1 != 0
	var blade =  flags & 2 != 0
	if not r.ok or e == null or not e.alive() or e.ragdoll_of() == null:
		return
	var rd =  e.ragdoll_of()
	var names: Array = rd.bodies.keys()
	if idx >= names.size() or rd.avatar == null or rd.avatar.wounds == null:
		return
	var body: DollPart = rd.bodies[names[idx]]
	var xf =  body.global_transform
	var m =  DollWounds.drawn_from_body(body)
	var basis =  m.basis * xf.basis.orthonormalized()
	rd.avatar.wounds.abrade(body.part_name, m * (xf * local), (basis * n_local).normalized(), 
		basis * slide_local, length, half_width, sev, look, line, blade)


static func record_hit(kind: int, ent: int, bytes: PackedByteArray) -> void :
	if current == null:
		return
	if kind == NetCombat.Hit.BODY:
		current._record_mark(ent, bytes)
		return
	current._serial += 1
	current._decals.append([current._serial, bytes])
	if current._decals.size() > DECALS_MAX:
		current._decals.pop_front()


func _record_mark(ent: int, bytes: PackedByteArray) -> void :
	_serial += 1
	var list: Array = _marks.get(ent, [])
	list.append([_serial, bytes])
	if list.size() > MARKS_MAX:
		list.pop_front()
	_marks[ent] = list


static func copy_marks(from: Node, to: Node) -> int:
	if current == null or not Net.is_host():
		return 0
	var a =  Net.entity_of(from)
	var b =  Net.entity_of(to)
	if a == 0 or b == 0:
		return 0
	var copied =  0
	for entry in (current._marks.get(a, []) as Array).duplicate():
		var bytes =  (entry[1] as PackedByteArray).duplicate()
		if bytes.size() < 4:
			continue
		var type =  bytes[0]
		var at =  2 if type == Net.Msg.HIT else 1
		if type == Net.Msg.HIT and bytes[1] == NetCombat.Hit.WORLD:
			continue
		bytes.encode_u16(at, b)
		current._record_mark(b, bytes)
		var hr =  NetReader.new(bytes)
		hr.u8()
		if type == Net.Msg.HIT:
			NetCombat.current.apply_hit(hr, true)
		elif type == Net.Msg.ABRADE:
			current._apply_abrasion(hr)
		elif type == Net.Msg.TEAR:
			current._apply_tear(hr, true)
		elif type == Net.Msg.SEVER:
			current._apply_sever(hr, true)
		elif type == Net.Msg.SAW:
			current._apply_saw(hr, true)
		elif type == Net.Msg.GUTS:
			current._apply_guts(hr, true)
		copied += 1
	if copied > 0:
		var msg =  current._marks_msg(b, current._serial)
		if not msg.is_empty():
			Net.send_all(msg, true)
	return copied


static func body_reset(body: Node) -> void :
	if current == null or not Net.is_host():
		return
	var ent =  Net.entity_of(body)
	if ent == 0:
		return
	current._marks.erase(ent)
	var w =  NetWriter.new(Net.Msg.RESET)
	w.u16(ent)
	Net.send_all(w.bytes(), true)


func _on_peer_ready(id: int) -> void :
	var cut =  _serial
	for ent in Net.entities.keys():
		Net.join_push(id, _health.bind(ent))
	for ent in _marks.keys():
		Net.join_push(id, _marks_msg.bind(ent, cut))
	for ent in Net.entities.keys():
		Net.join_push(id, _wounds_msg.bind(ent, false))
	Net.join_push(id, _decals_msg.bind(cut))
	for p in NetBlood.plan(BloodFX.of(self)):
		Net.join_push(id, p)


func _health(ent: int) -> PackedByteArray:
	var e: NetEntity = Net.entities.get(ent)
	return NetCombat.health_msg(ent, e) if e != null else PackedByteArray()


func _marks_msg(ent: int, cut: int) -> PackedByteArray:
	var e: NetEntity = Net.entities.get(ent)
	if e == null or not e.alive():
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.MARKS)
	w.u16(ent)
	_write_list(w, _marks.get(ent, []), cut)
	return w.bytes()


func _decals_msg(cut: int) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.DECALS)
	_write_list(w, _decals, cut)
	return w.bytes()


static func _write_list(w: NetWriter, list: Array, cut: int) -> void :
	var picked: Array = []
	for entry in list:
		if int(entry[0]) <= cut:
			picked.append(entry[1])
	w.u16(picked.size())
	for bytes in picked:
		w.u16((bytes as PackedByteArray).size())
		w.raw(bytes)


func _wounds_msg(ent: int, always: bool) -> PackedByteArray:
	var e: NetEntity = Net.entities.get(ent)
	if e == null or not e.alive() or e.bleeding_of() == null:
		return PackedByteArray()
	var b =  e.bleeding_of()
	if not always and b.wounds.is_empty() and b.soaked_ml <= 0.0:
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.WOUNDS)
	w.u16(ent)
	b.write_wounds(w)
	return w.bytes()


func _on_marks(_from: int, r: NetReader) -> void :
	var ent =  r.u16()
	if Net.entities.get(ent) == null:
		return
	for bytes in _read_list(r):
		var hr =  NetReader.new(bytes)
		var type =  hr.u8()
		if type == Net.Msg.HIT:
			NetCombat.current.apply_hit(hr, true)
		elif type == Net.Msg.ABRADE:
			_apply_abrasion(hr)
		elif type == Net.Msg.TEAR:
			_apply_tear(hr, true)
		elif type == Net.Msg.SEVER:
			_apply_sever(hr, true)
		elif type == Net.Msg.SAW:
			_apply_saw(hr, true)
		elif type == Net.Msg.GUTS:
			_apply_guts(hr, true)
		marks_replayed += 1
	joins_applied += 1


func _on_decals(_from: int, r: NetReader) -> void :
	var list =  _read_list(r)
	var cap: int = WeaponFX.DECAL_COUNTS[clampi(GameSettings.mark_count, 0, WeaponFX.DECAL_COUNTS.size() - 1)]
	for i in range(maxi(0, list.size() - cap), list.size()):
		var hr =  NetReader.new(list[i])
		if hr.u8() == Net.Msg.BLAST:
			NetCombat.current.apply_blast(hr, true)
		else:
			NetCombat.current.apply_hit(hr, true)
		decals_replayed += 1


static func _read_list(r: NetReader) -> Array:
	var out: Array = []
	var n =  r.u16()
	for i in n:
		var len =  r.u16()
		var bytes =  r.raw(len)
		if not r.ok:
			break
		out.append(bytes)
	return out


func _on_wounds(_from: int, r: NetReader) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	if e == null or not e.alive() or e.bleeding_of() == null:
		return
	e.bleeding_of().read_wounds(r)
	wounds_set += 1


func _on_blood(_from: int, r: NetReader) -> void :
	NetBlood.apply(BloodFX.of(self), r)
	blood_msgs += 1


func _on_reset(_from: int, r: NetReader) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	if e == null or not e.alive():
		return
	if e is NetPlayer:
		(e as NetPlayer).player.clear_body_marks()
	elif e is NetDoll:
		(e as NetDoll).doll.clear_body_marks()
