class_name NetArmor
extends RefCounted

const RETRY_FRAMES =  30
const SWAP_GAP_MS =  1500

static var wishes =  {}
static var _swap_at =  {}


static func setup() -> void :
	wishes.clear()
	if Net.is_host():
		Net.on(Net.Msg.ARMOR_WISH, _on_wish)
	elif Net.is_client():
		Net.on(Net.Msg.ARMOR, _on_state)


static func owner_of(rd: Ragdoll) -> Node:
	var n: Node = rd
	for i in 4:
		if n == null:
			return null
		if Net.entity_of(n) != 0:
			return n
		n = n.get_parent()
	return null


static func changed(a: DollArmor) -> void :
	if not Net.is_host() or a == null or a.ragdoll == null or a.net_pending:
		return
	a.net_pending = true
	_send_later(a, 0)


static func _send_later(a: DollArmor, tries: int) -> void :
	var tree =  a.get_tree() if a.is_inside_tree() else null
	if tree == null:
		a.net_pending = false
		return
	await tree.process_frame
	if not is_instance_valid(a) or a.ragdoll == null or not Net.is_host():
		return
	a.net_pending = false
	var msg =  state_msg(a)
	if msg.is_empty():
		if tries < RETRY_FRAMES:
			a.net_pending = true
			_send_later(a, tries + 1)
		return
	Net.send_all(msg, true)


static func state_msg(a: DollArmor) -> PackedByteArray:
	var owner =  owner_of(a.ragdoll)
	var ent =  Net.entity_of(owner) if owner != null else 0
	if ent == 0:
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.ARMOR)
	w.u16(ent)
	a.write_state(w)
	return w.bytes()


static func join(peer: int) -> void :
	for ent in Net.entities.keys():
		var e: NetEntity = Net.entities[ent]
		if e == null or not e.alive():
			continue
		var a =  DollArmor.of_ragdoll(e.ragdoll_of())
		if a != null and a.has_any():
			Net.join_push(peer, func() -> PackedByteArray:
				return state_msg(a) if is_instance_valid(a) else PackedByteArray())


static func _on_state(_from: int, r: NetReader) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	if e == null or not e.alive():
		return
	var rd =  e.ragdoll_of()
	if rd == null:
		return
	DollArmor.ensure(rd).read_state(r)


static func send_wish(ids: Array) -> void :
	_send(0, "", ids)


static func send_slot(id: String, on: bool) -> void :
	_send(1 if on else 2, id, Loadout.armor)


static func _send(op: int, id: String, ids: Array) -> void :
	if not Net.is_client():
		return
	var w =  NetWriter.new(Net.Msg.ARMOR_WISH)
	w.u8(op)
	w.u8(maxi(ArmorKit.index_of(id), 0))
	_write_ids(w, ids)
	Net.send_server(w.bytes(), true)


static func _write_ids(w: NetWriter, ids: Array) -> void :
	w.u8(ids.size())
	for id in ids:
		w.u8(ArmorKit.index_of(str(id)))


static func _read_ids(r: NetReader) -> Array:
	var out =  []
	var n =  mini(r.u8(), 2)
	for i in n:
		var id =  ArmorKit.id_at(r.u8())
		if id != "":
			out.append(id)
	return out


static func _swap_ok(key: String) -> bool:
	var now =  Time.get_ticks_msec()
	if now - int(_swap_at.get(key, - SWAP_GAP_MS)) < SWAP_GAP_MS:
		return false
	_swap_at[key] = now
	return true


static func _on_wish(from: int, r: NetReader) -> void :
	var op =  r.u8()
	var id =  ArmorKit.id_at(r.u8())
	var ids =  _read_ids(r)
	if not r.ok:
		return
	wishes[from] = ids
	var p =  NetPlayers.current.player_of(from) if NetPlayers.current != null else null
	if p == null or p.zombie:
		return
	if op == 0:
		if p.has_meta(&"armor_wished") and (Match.active() or not RoomRules.allowed(from, "spawn") or p.is_dead() or p.is_down() or not _swap_ok("%d" % from)):
			return
		p.set_meta(&"armor_wished", true)
		p.wear_armor(p.loadout_armor())
	elif id != "" and RoomRules.allowed(from, "spawn"):
		if op == 1:
			var a =  DollArmor.of_ragdoll(p.ragdoll)
			if p.is_dead() or p.is_down() or (a != null and a.worn_ids().has(id)) or not _swap_ok("%d:%d" % [from, ArmorKit.slot_of(id)]):
				return
		p.armor_slot(id, op == 1)


static func wish_of(peer: int) -> Array:
	return wishes.get(peer, [])
