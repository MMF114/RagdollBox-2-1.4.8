class_name NetDoll
extends NetEntity

const KEEPALIVE =  60
const HISTORY =  40

var doll: TrainingDummy
var _last =  PackedByteArray()
var _enc =  PackedByteArray()
var _enc_tick =  -1
var _samples: Array = []


func _init(d: TrainingDummy) -> void :
	doll = d
	node = d


func ragdoll_of() -> Ragdoll:
	return doll.ragdoll


func bleeding_of() -> DollBleeding:
	return doll.bleeding


func make_replica() -> void :
	doll.controller.set_physics_process(false)
	doll.bleeding.authority = false
	doll.ragdoll.replica = true
	for c in doll.ragdoll.get_children():
		if c is DollImpacts:
			c.set_physics_process(false)


func _encoded() -> PackedByteArray:
	if _enc_tick != Net.tick:
		_enc = _encode()
		_enc_tick = Net.tick
	return _enc


func needs_send(tick: int) -> bool:
	if Net.ragdoll_every() > 1 and not Net.ragdoll_turn(id) and (doll.ragdoll.is_any_dynamic() or doll.is_down()):
		return false
	if _encoded() != _last:
		tail = TAIL
		return true
	if tail > 0:
		tail -= 1
		return true
	rest_tick = tick
	return tick - sent_tick >= KEEPALIVE


func write_state(w: NetWriter) -> void :
	var data =  _encoded()
	var gap =  resume_gap()
	_last = data
	w.u8(gap)
	w.raw(data)


func _encode() -> PackedByteArray:
	var w =  NetWriter.new()
	var b =  w.buf
	var av =  doll.net_frame()
	w.pos(av.origin)
	b.put_u16(roundi(fposmod(av.basis.get_euler().y, TAU) / TAU * 65536.0) & 65535)
	var rd =  doll.ragdoll
	var loose =  rd.is_any_dynamic() or doll.is_down()
	b.put_u8((1 if loose else 0) | (2 if doll.bleeding.dead else 0))
	var npc =  doll as Npc
	if npc != null:
		b.put_u8(npc.mode() | (npc.posture << 4))
		var face =  npc.avatar.face
		b.put_u8(roundi(clampf(face.fear if face != null else 0.0, 0.0, 1.0) * 255.0))
		if npc.is_prone():
			b.put_u8(Npc.tilt_byte(npc.tilt.x))
			b.put_u8(Npc.tilt_byte(npc.tilt.y))
		var h =  npc.hands
		var wpn: FPItem = h.weapon if h != null else null
		var slot =  -1
		if wpn != null:
			slot = h._switch_to if h._switch_to >= 0 else (h.weapons.find(wpn) if wpn.equipped else -1)
		b.put_u8(slot + 1)
		if slot >= 0:
			b.put_u8((1 if wpn.ads else 0) | (2 if wpn.trigger else 0))
			b.put_u16(roundi(fposmod(h.yaw, TAU) / TAU * 65536.0) & 65535)
			b.put_8(roundi(clampf(h.pitch / (PI * 0.5), -1.0, 1.0) * 127.0))
			b.put_u8(wpn.clip_serial)
			if wpn.clip.is_empty():
				b.put_u16(0)
			else:
				w.text(wpn.clip)
	NetLimbs.write_body(w, rd, loose)
	if npc != null:
		var c =  npc.climb
		if c != null:
			c.write_net(w)
		else:
			b.put_u8(0)
		var head =  npc.head_net()
		b.put_u8((1 if npc.yield_close() else 0) | (2 if npc.running else 0) | (4 if npc.flinching() else 0))
		b.put_8(roundi(clampf(head.x / Npc.LOOK_YAW, -1.0, 1.0) * 127.0))
		b.put_8(roundi(clampf(head.y / Npc.LOOK_PITCH, -1.0, 1.0) * 127.0))
	NetLimbs.write_hang(w, rd)
	return w.bytes()


func read_state(tick: int, r: NetReader) -> void :
	if NetLimbs.core != null:
		var out: Array = NetLimbs.core.read_doll(r.data_bytes, r.position(), doll.ragdoll.bodies.size(), doll is Npc, 
			Npc.Posture.PRONE, Npc.Posture.PRONE_DOWN, Npc.TILT_RANGE)
		if int(out[0]) >= 0 and int((out[2] as Dictionary).get("posture", -1)) != Npc.Posture.PRONE_UP:
			r.seek(int(out[0]))
			var ns: Dictionary = out[2]
			if doll is Npc:
				ns["climb"] = ClimbView.read(r)
				_read_npc_tail(r, ns)
			ns["hang"] = NetLimbs.read_hang(r)
			if not r.ok:
				return
			_insert(tick, int(out[1]), ns)
			return
	var gap =  r.u8()
	var s =  {}
	s.pos = r.pos()
	s.yaw = r.angle()
	var f =  r.u8()
	s.loose = f & 1 != 0
	if doll is Npc:
		var m =  r.u8()
		s.mode = m & 15
		s.posture = m >> 4
		s.fear = float(r.u8()) / 255.0
		s.tilt = Vector2.ZERO
		if Npc.lying_posture(int(s.posture)):
			var tx =  r.u8()
			var ty =  r.u8()
			s.tilt = Vector2(Npc.byte_tilt(tx), Npc.byte_tilt(ty))
		s.slot = r.u8() - 1
		if int(s.slot) >= 0:
			var hf =  r.u8()
			s.ads = hf & 1 != 0
			s.aim_yaw = r.angle()
			s.aim_pitch = float(r.s8()) / 127.0 * PI * 0.5
			s.clip_serial = r.u8()
			s.clip = r.text()
	var body =  NetLimbs.read_body(r, doll.ragdoll.bodies.size(), s.loose)
	s.parts = body.parts
	s.free = body.free
	if doll is Npc:
		s.climb = ClimbView.read(r)
		_read_npc_tail(r, s)
	s.hang = NetLimbs.read_hang(r)
	if not r.ok:
		return
	_insert(tick, gap, s)


func _read_npc_tail(r: NetReader, s: Dictionary) -> void :
	var f =  r.u8()
	s.close = f & 1 != 0
	s.run = f & 2 != 0
	s.flinch = f & 4 != 0
	var hy =  float(r.s8()) / 127.0 * Npc.LOOK_YAW
	var hp =  float(r.s8()) / 127.0 * Npc.LOOK_PITCH
	s.head = Vector2(hy, hp)


func _insert(tick: int, gap: int, s: Dictionary) -> void :
	var i =  _samples.size()
	while i > 0 and int(_samples[i - 1][0]) > tick:
		i -= 1
	if i > 0 and int(_samples[i - 1][0]) == tick:
		return
	if gap > 0 and i > 0:
		var hold =  tick - gap
		if hold > int(_samples[i - 1][0]):
			_samples.insert(i, [hold, _samples[i - 1][1]])
			i += 1
	_samples.insert(i, [tick, s])
	while _samples.size() > HISTORY:
		_samples.pop_front()


func present(t: float) -> void :
	if _samples.is_empty():
		return
	var a: Dictionary
	var b: Dictionary
	var k =  0.0
	if t <= float(_samples[0][0]):
		a = _samples[0][1]
		b = a
	elif t >= float(_samples[-1][0]):
		a = _samples[-1][1]
		b = a
	else:
		var j =  1
		while float(_samples[j][0]) < t:
			j += 1
		a = _samples[j - 1][1]
		b = _samples[j][1]
		k = (t - float(_samples[j - 1][0])) / maxf(float(_samples[j][0]) - float(_samples[j - 1][0]), 1e-06)
	var rd =  doll.ragdoll
	if doll is Npc and a.has("mode"):
		(doll as Npc).remote_mode = int(a.mode)
		(doll as Npc).remote_fear = float(a.fear)
		(doll as Npc).remote_posture = int(a.posture)
		(doll as Npc).remote_tilt = a.tilt
		(doll as Npc).remote_close = bool(a.get("close", false))
		(doll as Npc).remote_run = bool(a.get("run", false))
		(doll as Npc).see_flinch(bool(a.get("flinch", false)))
		var ha: Vector2 = a.get("head", Vector2.ZERO)
		var hb: Vector2 = b.get("head", ha)
		(doll as Npc).remote_head = ha.lerp(hb, k)
		var h =  (doll as Npc).hands
		if h != null:
			h.remote_slot = int(a.get("slot", -1))
			if a.has("aim_yaw"):
				h.remote_ads = bool(a.ads)
				h.remote_yaw = lerp_angle(float(a.aim_yaw), float(b.get("aim_yaw", a.aim_yaw)), k)
				h.remote_pitch = lerpf(float(a.aim_pitch), float(b.get("aim_pitch", a.aim_pitch)), k)
				h.remote_clip(int(a.clip_serial), str(a.clip))
	NetLimbs.present_free(rd, a, b, k)
	NetLimbs.present_hang(rd, a, b, k)
	if doll is Npc:
		var npc =  doll as Npc
		if npc.climb == null:
			npc.climb = NpcClimb.new(npc)
		npc.climb.show_net(a.get("climb", {}) if not bool(a.loose) else {}, b.get("climb", {}), k)
	if bool(a.loose):
		var pa: Array = a.parts
		var pb: Array = b.parts if bool(b.loose) else pa
		var xfs: Array[Transform3D] = []
		for i in pa.size():
			xfs.append((pa[i] as Transform3D).interpolate_with(pb[i], k))
		rd.net_drive(xfs)
		return
	var pos: Vector3 = (a.pos as Vector3).lerp(b.pos, k)
	var yaw =  lerp_angle(a.yaw, b.yaw, k)
	var far =  rd.part_position("pelvis").distance_to(pos) > 2.5
	doll.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos) * doll.avatar_base().affine_inverse()
	if rd.net_driven:
		rd.net_release(0.0 if far else 0.25)
