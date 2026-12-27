class_name NetLamp
extends RefCounted

const OP_TOGGLE =  1


static func setup() -> void :
	if Net.is_host():
		Net.on(Net.Msg.LAMP_WISH, _on_wish)
	elif Net.is_client():
		Net.on(Net.Msg.LAMP, _on_state)


static func changed(rd: Ragdoll) -> void :
	if not Net.is_host() or rd == null or not is_instance_valid(rd):
		return
	var msg =  state_msg(rd)
	if not msg.is_empty():
		Net.send_all(msg, true)


static func state_msg(rd: Ragdoll) -> PackedByteArray:
	var owner =  NetArmor.owner_of(rd)
	var ent =  Net.entity_of(owner) if owner != null else 0
	if ent == 0:
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.LAMP)
	w.u16(ent)
	var lamp =  HeadLamp.of(rd)
	if lamp == null:
		w.u8(0)
	else:
		lamp.write_state(w)
	return w.bytes()


static func join(peer: int) -> void :
	for ent in Net.entities.keys():
		var e: NetEntity = Net.entities[ent]
		if e == null or not e.alive():
			continue
		var rd =  e.ragdoll_of()
		if rd != null and HeadLamp.worn(rd):
			Net.join_push(peer, func() -> PackedByteArray:
				return state_msg(rd) if is_instance_valid(rd) else PackedByteArray())


static func _on_state(_from: int, r: NetReader) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var flags =  r.u8()
	if not r.ok or e == null or not e.alive():
		return
	var rd =  e.ragdoll_of()
	if rd == null:
		return
	if flags & 1 == 0:
		HeadLamp.remove(rd)
		return
	HeadLamp.ensure(rd, e.node as Node3D).set_on(flags & 2 != 0, not Net.catching_up())


static func send_toggle() -> void :
	if not Net.is_client():
		return
	var w =  NetWriter.new(Net.Msg.LAMP_WISH)
	w.u8(OP_TOGGLE)
	Net.send_server(w.bytes(), true)


static func _on_wish(from: int, r: NetReader) -> void :
	var op =  r.u8()
	if not r.ok or op != OP_TOGGLE:
		return
	var p =  NetPlayers.current.player_of(from) if NetPlayers.current != null else null
	if p != null:
		HeadLamp.toggle(p)
