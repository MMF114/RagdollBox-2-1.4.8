class_name NetDance
extends RefCounted

static var pending =  {}


static func changed(p: Player) -> void :
	if not Net.is_host() or not is_instance_valid(p):
		return
	var id =  Net.entity_of(p)
	if id == 0:
		return
	Net.send_all(_msg(id, p), true)


static func join(peer: int, players: Array) -> void :
	for p in players:
		if is_instance_valid(p) and (p as Player).dance.active():
			Net.join_push(peer, _produce.bind(p))


static func _produce(p: Player) -> PackedByteArray:
	if not is_instance_valid(p) or not p.dance.active():
		return PackedByteArray()
	var id =  Net.entity_of(p)
	return _msg(id, p) if id != 0 else PackedByteArray()


static func _msg(id: int, p: Player) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.DANCE)
	w.u16(id)
	w.u8(p.dance.index + 1)
	w.u32(p.dance.start_tick)
	w.angle(p.dance.yaw)
	return w.bytes()


static func on_msg(_from: int, r: NetReader) -> void :
	var id =  r.u16()
	var i =  r.u8() - 1
	var tick =  r.u32()
	var face =  r.angle()
	if not r.ok:
		return
	var e: NetEntity = Net.entities.get(id)
	var p: Player = e.node as Player if e != null and is_instance_valid(e.node) else null
	if p == null:
		if Dances.valid(i) or i == Dances.MOD:
			pending[id] = [i, tick, face]
		else:
			pending.erase(id)
		return
	pending.erase(id)
	p.net_dance(i, tick, face)


static func claim(id: int, p: Player) -> void :
	if not pending.has(id):
		return
	var v: Array = pending[id]
	pending.erase(id)
	p.net_dance(int(v[0]), int(v[1]), float(v[2]))
