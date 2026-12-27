class_name NetGunsmith
extends RefCounted

const OP_BUILD =  1
const OP_GADGET =  2
const OP_OPEN =  3
const OP_FLIP =  4
const NO_WEAPON =  "手中的武器无法改装"
const NO_PERM =  "无权限：改装武器"
const NO_BENCH =  "需要在改装台旁边"
const ROLL_EMPTY =  0.35

static var kept =  {}
static var refused =  0
static var _rolls =  {}
static var _rng =  RandomNumberGenerator.new()


static func setup() -> void :
	kept.clear()
	_rolls.clear()
	_rng.randomize()
	if Net.is_host():
		Net.on(Net.Msg.GUNSMITH_WISH, _on_wish)
	elif Net.is_client():
		Net.on(Net.Msg.GUNSMITH, _on_state)


static func peer_of(p: Player) -> int:
	return 1 if p.role == Player.Role.LOCAL else p.peer


static func dress_kit(peer: int, slots: Array) -> Array:
	slots = attach_kit(peer, slots)
	var mine: Dictionary = kept.get(peer, {})
	if mine.is_empty() or Match.active() or not RoomRules.allowed(peer, "gunsmith"):
		return slots
	var bare =  RoomRules.attach_mode() == RoomRules.Attach.NONE
	var out =  []
	for pair in slots:
		var arr: Array = pair
		var id =  str(arr[1])
		var b =  Gunsmith.clean(id, str(mine.get(id, "")))
		if bare:
			b = Gunsmith.looks_of(b)
		if b == "":
			out.append(arr)
			continue
		for slot: String in Gunsmith.LOOKS:
			var look =  Gunsmith.part_in(Gunsmith.tag_of(arr), slot)
			if look != "" and Gunsmith.part_in(b, slot) == "":
				b = Gunsmith.with_part(id, b, slot, look)
		out.append(Gunsmith.tagged([arr[0], arr[1]], b))
	return out


static func attach_kit(peer: int, slots: Array) -> Array:
	var mode =  RoomRules.attach_mode()
	var out =  []
	for pair in slots:
		var arr: Array = pair
		var id =  str(arr[1])
		if not Gunsmith.can_modify(id):
			out.append(arr)
			continue
		var mine =  own_build(peer, id)
		var looks =  Gunsmith.looks_of(Gunsmith.tag_of(arr))
		if looks == "":
			looks = Gunsmith.looks_of(mine)
		var b =  ""
		if mode == RoomRules.Attach.OWN:
			b = mine
		elif mode == RoomRules.Attach.RANDOM:
			b = _rolled(peer, id)
		var parts =  Gunsmith.unpack(b)
		for slot: String in Gunsmith.LOOKS:
			parts.erase(slot)
		parts.merge(Gunsmith.unpack(looks), true)
		out.append(Gunsmith.tagged([arr[0], arr[1]], Gunsmith.clean(id, Gunsmith.pack(parts))))
	return out


static func own_build(peer: int, id: String) -> String:
	if peer == 1 and not Net.dedicated:
		return Loadout.build_of(id)
	var mine: Dictionary = (Net.peers.get(peer, {}) as Dictionary).get("builds", {})
	return Gunsmith.clean(id, str(mine.get(id, "")))


static func roll(id: String, rng: RandomNumberGenerator) -> String:
	var parts =  {}
	for slot: String in Gunsmith.slots_for(id):
		if slot in Gunsmith.LOOKS or rng.randf() < ROLL_EMPTY:
			continue
		var opts =  Gunsmith.options(id, slot)
		if slot == "magnifier":
			if not Gunsmith.MAG_DOTS.has(str(parts.get("optic", ""))):
				continue
		if not opts.is_empty():
			parts[slot] = opts[rng.randi() % opts.size()]
	return Gunsmith.clean(id, Gunsmith.pack(parts))


static func _rolled(peer: int, id: String) -> String:
	if not _rolls.has(peer):
		_rolls[peer] = {}
	var mine: Dictionary = _rolls[peer]
	if not mine.has(id):
		mine[id] = roll(id, _rng)
	return str(mine[id])


static func respawned(p: Player) -> void :
	if not Net.is_host() or p.role == Player.Role.PUPPET:
		return
	var peer =  peer_of(p)
	if not _rolls.erase(peer) or Match.active() or RoomRules.attach_mode() != RoomRules.Attach.RANDOM\
	or NetPlayers.current == null:
		return
	NetPlayers.current.kit_peer(peer)


static func forget(peer: int) -> void :
	kept.erase(peer)
	_rolls.erase(peer)


static func block(p: Player) -> String:
	if p == null or p.is_dead() or p.is_down():
		return NO_WEAPON
	var gun =  p.weapon as FPWeapon
	if gun == null or gun.def == null or not gun.equipped or not Gunsmith.can_modify(gun.def.id):
		return NO_WEAPON
	if Net.active() and not RoomRules.allowed(peer_of(p), "gunsmith"):
		return NO_PERM
	return ""


static func request(p: Player, key: int, mods: String) -> void :
	if Net.is_client():
		var w =  NetWriter.new(Net.Msg.GUNSMITH_WISH)
		w.u8(OP_BUILD)
		w.u8(clampi(key, 0, 255))
		w.text(mods)
		Net.send_server(w.bytes(), true)
		return
	apply(p, key, mods)


static func apply(p: Player, key: int, mods: String, how =  "bench") -> bool:
	var i =  p.kit_ctrl.index_of_key(key)
	if i < 0:
		return false
	var before =  p.weapons[i] as FPWeapon
	var prev =  before.build if before != null else ""
	if how == "bench" and Net.active() and RoomRules.attach_mode() == RoomRules.Attach.NONE:
		mods = Gunsmith.looks_of(mods)
	if how == "bench" and before != null and before.def != null and not ModScripts.can_gunsmith(p, before.def.id, Gunsmith.clean(before.def.id, mods)):
		return false
	var gun =  p.kit_ctrl.regun(i, mods)
	if gun == null:
		return false
	if gun.build != prev:
		ModScripts.gunsmithed(p, gun.def.id, gun.build, prev, how)
	var kit =  not Inventory.picked(gun) and how == "bench"
	if not Net.active():
		if kit and p.role == Player.Role.LOCAL:
			Loadout.set_build(gun.def.id, gun.build)
			if not BackgroundRun.active():
				Loadout.save()
		return true
	if kit:
		var peer =  peer_of(p)
		if not kept.has(peer):
			kept[peer] = {}
		(kept[peer] as Dictionary)[gun.def.id] = gun.build
	var w =  NetWriter.new(Net.Msg.GUNSMITH)
	w.u8(OP_BUILD)
	w.u16(Net.entity_of(p))
	w.u8(key)
	w.text(gun.build)
	Net.send_all(w.bytes(), true)
	if NetPlayers.current != null:
		NetPlayers.current.refresh_spawn(p)
	if Inventory.picked(gun):
		NetItems.items_changed(p)
	return true


static func gadget_changed(p: Player, gun: FPWeapon) -> void :
	if not Net.active() or p == null or gun == null:
		return
	var key =  _key_of(p, gun)
	if key < 0:
		return
	if Net.is_client():
		var w =  NetWriter.new(Net.Msg.GUNSMITH_WISH)
		w.u8(OP_GADGET)
		w.u8(key)
		w.u8(1 if gun.gadget_on else 0)
		Net.send_server(w.bytes(), true)
		return
	_send_gadget(p, key, gun.gadget_on, 0)


static func magnifier_changed(p: Player, gun: FPWeapon) -> void :
	if not Net.active() or p == null or gun == null:
		return
	var key =  _key_of(p, gun)
	if key < 0:
		return
	if Net.is_client():
		var w =  NetWriter.new(Net.Msg.GUNSMITH_WISH)
		w.u8(OP_FLIP)
		w.u8(key)
		w.u8(1 if gun.mag_on else 0)
		Net.send_server(w.bytes(), true)
		return
	_send_toggle(OP_FLIP, p, key, gun.mag_on, 0)


static func open_for(peer: int, bench: Node) -> void :
	if not Net.is_host():
		return
	var w =  NetWriter.new(Net.Msg.GUNSMITH)
	w.u8(OP_OPEN)
	w.u16(Net.entity_of(bench))
	Net.send_to(peer, w.bytes(), true)


static func join(peer: int, players: Array) -> void :
	for q in players:
		var p =  q as Player
		if p == null or not is_instance_valid(p):
			continue
		for i in mini(p.weapons.size(), p.weapon_keys.size()):
			var gun =  p.weapons[i] as FPWeapon
			if gun != null and gun.gadget_on and gun.has_gadget():
				var key =  p.weapon_keys[i]
				Net.join_push(peer, func() -> PackedByteArray:
					return _gadget_msg(p, key, true) if is_instance_valid(p) else PackedByteArray())
			if gun != null and not gun.mag_on and gun.has_magnifier():
				var fkey =  p.weapon_keys[i]
				Net.join_push(peer, func() -> PackedByteArray:
					return _toggle_msg(OP_FLIP, p, fkey, false) if is_instance_valid(p) else PackedByteArray())


static func _key_of(p: Player, gun: FPWeapon) -> int:
	var i =  p.weapons.find(gun)
	return p.weapon_keys[i] if i >= 0 and i < p.weapon_keys.size() else -1


static func _gadget_msg(p: Player, key: int, on: bool) -> PackedByteArray:
	return _toggle_msg(OP_GADGET, p, key, on)


static func _toggle_msg(op: int, p: Player, key: int, on: bool) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.GUNSMITH)
	w.u8(op)
	w.u16(Net.entity_of(p))
	w.u8(key)
	w.u8(1 if on else 0)
	return w.bytes()


static func _send_gadget(p: Player, key: int, on: bool, skip: int) -> void :
	_send_toggle(OP_GADGET, p, key, on, skip)


static func _send_toggle(op: int, p: Player, key: int, on: bool, skip: int) -> void :
	var bytes =  _toggle_msg(op, p, key, on)
	for id in Net.peers:
		if id != 1 and id != skip and bool(Net.peers[id].ready):
			Net.send_to(id, bytes, true)


static func _on_wish(from: int, r: NetReader) -> void :
	var op =  r.u8()
	var key =  r.u8()
	var p =  NetPlayers.current.player_of(from) if NetPlayers.current != null else null
	if not r.ok or p == null:
		return
	var i =  p.kit_ctrl.index_of_key(key)
	var gun =  p.weapons[i] as FPWeapon if i >= 0 else null
	match op:
		OP_BUILD:
			var mods =  r.text()
			if not r.ok or gun == null or gun != p.weapon or block(p) != "" or PropGunBench.near(p) == null:
				refused += 1
				return
			apply(p, key, mods)
		OP_GADGET:
			var on =  r.u8() == 1
			if not r.ok or gun == null or not gun.has_gadget():
				return
			gun.set_gadget(on)
			_send_gadget(p, key, on, from)
		OP_FLIP:
			var flip_on =  r.u8() == 1
			if not r.ok or gun == null or not gun.has_magnifier():
				return
			gun.set_magnifier(flip_on)
			_send_toggle(OP_FLIP, p, key, flip_on, from)


static func _on_state(_from: int, r: NetReader) -> void :
	var op =  r.u8()
	var ent =  r.u16()
	if not r.ok:
		return
	if op == OP_OPEN:
		var be: NetEntity = Net.entities.get(ent)
		var main =  NetPlayers.current.main if NetPlayers.current != null else null
		if be != null and be.alive() and be.node is PropGunBench and main != null and main.has_method("open_gunsmith"):
			main.call("open_gunsmith", be.node)
		return
	var e =  Net.entities.get(ent) as NetPlayer
	var key =  r.u8()
	if not r.ok or e == null or not e.alive() or e.player == null:
		return
	var p =  e.player
	var i =  p.kit_ctrl.index_of_key(key)
	match op:
		OP_BUILD:
			var mods =  r.text()
			if r.ok and i >= 0:
				p.kit_ctrl.regun(i, mods)
		OP_GADGET:
			var on =  r.u8() == 1
			var gun =  p.weapons[i] as FPWeapon if i >= 0 else null
			if r.ok and gun != null:
				gun.set_gadget(on, not Net.catching_up())
		OP_FLIP:
			var flip_on =  r.u8() == 1
			var fgun =  p.weapons[i] as FPWeapon if i >= 0 else null
			if r.ok and fgun != null:
				fgun.set_magnifier(flip_on, not Net.catching_up())
