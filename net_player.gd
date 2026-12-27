class_name NetPlayer
extends NetEntity

const KEEPALIVE =  30
const HISTORY =  40
const CLIPS =  ["", "prone_down", "prone_up", "prone_static", "land", "land_hard"]
const AIR_SNAP =  0.15

var player: Player
var owner_id =  1
var peer_name =  ""
var state =  NetPuppetState.new()
var _last =  PackedByteArray()
var _enc =  PackedByteArray()
var _enc_tick =  -1
var _samples: Array = []


func _init(p: Player, owner: int) -> void :
	player = p
	node = p
	owner_id = owner


func ragdoll_of() -> Ragdoll:
	return player.ragdoll


func bleeding_of() -> DollBleeding:
	return player.bleeding


func _encoded() -> PackedByteArray:
	if _enc_tick != Net.tick:
		_enc = _encode()
		_enc_tick = Net.tick
	return _enc


func needs_send(tick: int) -> bool:
	if Net.ragdoll_every() > 1 and not Net.ragdoll_turn(id) and (player.ragdoll.is_any_dynamic() or player.is_down()):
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
	var p =  player
	var w =  NetWriter.new()
	var b =  w.buf
	w.pos(p.global_position)
	b.put_u16(roundi(fposmod(p.yaw, TAU) / TAU * 65536.0) & 65535)
	b.put_16(clampi(roundi(p.pitch / (PI * 0.5) * 32767.0), -32768, 32767))
	b.put_u16(roundi(fposmod(p._body_yaw, TAU) / TAU * 65536.0) & 65535)
	b.put_u8(clampi(roundi(p._anim_speed * 10.0), 0, 255))
	b.put_8(clampi(roundi(p._anim_forward * 10.0), -128, 127))
	b.put_8(clampi(roundi(p._anim_side * 10.0), -128, 127))
	b.put_8(clampi(roundi(p._vy * 3.0), -128, 127))
	var wpn =  p.weapon
	var down =  p.is_down()
	var f =  0
	if p.is_on_floor():
		f |= NetPuppetState.F_FLOOR
	if p._jumping:
		f |= NetPuppetState.F_JUMPING
	if p.crouching:
		f |= NetPuppetState.F_CROUCH
	if p._anim_running:
		f |= NetPuppetState.F_RUN
	if p.injured:
		f |= NetPuppetState.F_INJURED
	if p.swimming:
		f |= NetPuppetState.F_SWIM
	if down:
		f |= NetPuppetState.F_DOWN
	if wpn != null and wpn.ads:
		f |= NetPuppetState.F_ADS
	if wpn != null and wpn.equipped:
		f |= NetPuppetState.F_EQUIPPED
	if down and p.is_down_awake():
		f |= NetPuppetState.F_AWAKE
		if p.can_stand_up():
			f |= NetPuppetState.F_CAN_STAND
	if p.flying or p.taking_off():
		f |= NetPuppetState.F_FLY
	if FPMed.wrapped(p):
		f |= NetPuppetState.F_WRAPPED
	if p.sliding:
		f |= NetPuppetState.F_SLIDE
	f |= p.prone << NetPuppetState.PRONE_SHIFT
	b.put_u16(f)
	b.put_8(clampi(roundi(p._tilt_want.x * 100.0), -128, 127))
	b.put_8(clampi(roundi(p._tilt_want.y * 100.0), -128, 127))
	b.put_8(clampi(roundi(p.lean.amount * 100.0), -128, 127))
	var target =  p._switch_to if p._switch_to >= 0 else p.weapons.find(wpn)
	b.put_u8(maxi(target, 0))
	b.put_u8(wpn.clip_serial if wpn != null else 0)
	if wpn == null or wpn.clip.is_empty():
		b.put_u16(0)
	else:
		w.text(wpn.clip)
	var a =  p._anim_sm
	b.put_u8(a.event_kind)
	b.put_u8(a.event_serial)
	b.put_u8(maxi(CLIPS.find(a.event_clip), 0))
	b.put_u8(clampi(roundi(a.event_at * 100.0), 0, 255))
	b.put_u8(clampi(roundi(p.stamina.air * 255.0), 0, 255))
	p.drag.write_net(w)
	var loose =  down or p.ragdoll.is_any_dynamic()
	b.put_u8(1 if loose else 0)
	NetLimbs.write_body(w, p.ragdoll, loose)
	p.climb_ctrl.write_net(w)
	p.haul.write_net(w)
	p.carry_ctrl.write_net(w)
	return w.bytes()


func read_state(tick: int, r: NetReader) -> void :
	if NetLimbs.core != null:
		var out: Array = NetLimbs.core.read_player(r.data_bytes, r.position(), player.ragdoll.bodies.size())
		if int(out[0]) >= 0:
			r.seek(int(out[0]))
			var ns: Dictionary = out[2]
			ns["climb"] = PlayerClimb.read_net(r)
			ns["haul"] = PlayerHaul.read_net(r)
			ns["carry"] = PlayerCarry.read_net(r)
			if not r.ok:
				return
			_insert(tick, int(out[1]), ns)
			return
	var gap =  r.u8()
	var s =  {}
	s.pos = r.pos()
	s.yaw = r.angle()
	s.pitch = float(r.s16()) / 32767.0 * PI * 0.5
	s.body_yaw = r.angle()
	s.speed = r.u8() / 10.0
	s.forward = r.s8() / 10.0
	s.side = r.s8() / 10.0
	s.vy = r.s8() / 3.0
	s.flags = r.u16()
	s.tilt = Vector2(r.s8(), r.s8()) / 100.0
	s.lean = r.s8() / 100.0
	s.slot = r.u8()
	s.clip_serial = r.u8()
	s.clip = r.text()
	s.ev_kind = r.u8()
	s.ev_serial = r.u8()
	s.ev_clip = CLIPS[mini(r.u8(), CLIPS.size() - 1)]
	s.ev_at = r.u8() / 100.0
	s.air = r.u8() / 255.0
	var drag =  ToolDrag.read_net(r)
	s.drag = drag[0]
	s.drag_load = drag[1]
	s.loose = r.u8() == 1
	var body =  NetLimbs.read_body(r, player.ragdoll.bodies.size(), s.loose)
	s.parts = body.parts
	s.free = body.free
	s.climb = PlayerClimb.read_net(r)
	s.haul = PlayerHaul.read_net(r)
	s.carry = PlayerCarry.read_net(r)
	if not r.ok:
		return
	_insert(tick, gap, s)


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
	_present_body(a, b, k)
	var ca: Dictionary = a.get("climb", {})
	var cb: Dictionary = b.get("climb", {})
	player.climb_ctrl.show_net(ca if not bool(a.loose) else {}, cb, k)
	var ha: Dictionary = a.get("haul", {})
	player.haul.show_net(ha if not bool(a.loose) else {}, b.get("haul", {}), k)
	var cya: Dictionary = a.get("carry", {})
	player.carry_ctrl.show_net(cya if not bool(a.loose) else {}, b.get("carry", {}), k)
	player._net_awake = int(a.flags) & NetPuppetState.F_AWAKE != 0
	player._net_can_stand = int(a.flags) & NetPuppetState.F_CAN_STAND != 0
	player._net_rising = int(a.flags) & NetPuppetState.F_FLY != 0
	var da: Variant = a.get("drag")
	var db: Variant = b.get("drag")
	if da != null and db != null:
		var pa: Vector3 = da
		var pb: Vector3 = db
		player.drag.net_point = pa.lerp(pb, k)
	else:
		player.drag.net_point = da
	player.drag.net_load = float(a.get("drag_load", 0.0))
	if owner_id == Net.local_id():
		if Net.is_client() and absf(float(a.air) - player.stamina.air) > AIR_SNAP:
			player.stamina.sync(float(a.air))
		return
	var st =  state
	st.pos = (a.pos as Vector3).lerp(b.pos, k)
	st.yaw = lerp_angle(a.yaw, b.yaw, k)
	st.pitch = lerpf(a.pitch, b.pitch, k)
	st.body_yaw = lerp_angle(a.body_yaw, b.body_yaw, k)
	st.tilt = (a.tilt as Vector2).lerp(b.tilt, k)
	st.lean = lerpf(a.lean, b.lean, k)
	st.speed = lerpf(a.speed, b.speed, k)
	st.forward = lerpf(a.forward, b.forward, k)
	st.side = lerpf(a.side, b.side, k)
	st.vy = lerpf(a.vy, b.vy, k)
	st.flags = int(a.flags)
	st.prone = (st.flags >> NetPuppetState.PRONE_SHIFT) & 3
	st.slot = int(a.slot)
	st.clip_serial = int(a.clip_serial)
	st.clip = str(a.clip)
	st.ev_kind = int(a.ev_kind)
	st.ev_serial = int(a.ev_serial)
	st.ev_clip = str(a.ev_clip)
	st.ev_at = float(a.ev_at)
	st.ready = true


func _ride() -> Transform3D:
	var s =  player.seat
	if s == null or not s.alive():
		return Transform3D.IDENTITY
	var e =  NetVehicles.entity_of(s.car)
	if e == null:
		return Transform3D.IDENTITY
	return s.car.shown_transform() * e.pose_at(Net.playback).affine_inverse()


func _present_body(a: Dictionary, b: Dictionary, k: float) -> void :
	var p =  player
	NetLimbs.present_free(p.ragdoll, a, b, k)
	var loose =  bool(a.loose)
	if loose:
		var pa: Array = a.parts
		var pb: Array = b.parts if bool(b.loose) else pa
		var xfs: Array[Transform3D] = []
		var ride =  _ride()
		for i in pa.size():
			xfs.append(ride * (pa[i] as Transform3D).interpolate_with(pb[i], k))
		p.ragdoll.net_drive(xfs)
		p.net_set_down(true, Transform3D.IDENTITY)
	elif p.ragdoll.net_driven:
		var far =  false
		var pelvis =  p.ragdoll.part_position("pelvis")
		if pelvis.distance_to(a.pos as Vector3) > 2.5:
			far = true
		var root =  Transform3D(Basis(Vector3.UP, float(a.body_yaw) + PI), 
			(a.pos as Vector3) - Vector3(0.0, Player.AVATAR_BASE_DROP, 0.0))
		p.ragdoll.net_release(0.0 if far else 0.25)
		var lying =  (int(a.flags) >> NetPuppetState.PRONE_SHIFT) & 3 == Player.Prone.LYING
		p.net_set_down(false, root, lying, int(a.flags) & NetPuppetState.F_FLY != 0)
