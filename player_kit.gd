class_name PlayerKit
extends RefCounted

var player: Player


func _init(owner_player: Player) -> void :
	player = owner_player


func warm_carries() -> void :
	if not WeaponDef.keep_loaded:
		return
	if player.avatar == null or player.avatar.arm_ik == null:
		return
	var have =  {}
	for w in player.weapons:
		if w.def != null:
			have[w.def.id] = true
	for id in Loadout.PRIMARY.keys() + Loadout.SECONDARY.keys():
		if have.has(id) or WeaponCarry.slot_for(id) == "":
			continue
		var def =  WeaponDef.load_weapon(id)
		if def == null or def.is_throwable() or def.is_tool() or def.is_fists():
			continue
		var w =  Player._item_for(def)
		w.setup(def, player, player.avatar.arm_ik)
		player.add_child(w)
		w.stow_now()
		w.update_stowed()
		w.queue_free()


func arm(slots: Array) -> void :
	if player.avatar.arm_ik != null:
		for pair in slots:
			var def =  WeaponDef.load_weapon(str(pair[1]))
			if def == null:
				continue
			var w =  Player._item_for(def)
			w.build = Gunsmith.clean(def.id, Gunsmith.tag_of(pair))
			w.setup(def, player, player.avatar.arm_ik)
			player.add_child(w)
			player.weapons.append(w)
			player.weapon_keys.append(int(pair[0]))
		for w in player.weapons:
			if player.weapon == null and not (w is FPFists):
				player.weapon = w
		if player.weapon == null and not player.weapons.is_empty():
			player.weapon = player.weapons[0]
		for w in player.weapons:
			if w != player.weapon:
				w.equipped = false
				w.visible = false
	var rig =  CarryRig.new()
	rig.name = "CarryRig"
	rig.avatar = player.avatar
	rig.weapons = player.weapons
	player.add_child(rig)
	player.ammo_ctrl.fill(false)


func current_slots() -> Array:
	var out =  []
	for i in player.weapons.size():
		if Inventory.picked(player.weapons[i]):
			continue
		var pair =  [player.weapon_keys[i], player.weapons[i].def.id if player.weapons[i].def != null else ""]
		if player.weapons[i].build != "":
			pair.append(player.weapons[i].build)
		out.append(pair)
	for pair in player.dropped_kit:
		out.append((pair as Array).duplicate())
	out.sort_custom( func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return out


func rearm(slots: Array, force =  false, keep_ammo =  false) -> void :
	player.loadout_override = slots.duplicate(true)
	if not force and Net.loadout_text(slots) == Net.loadout_text(current_slots()):
		return
	player.dropped_kit.clear()
	player.toss.stop(player)
	if player.hand_hold != null:
		player.hand_hold.end(false)
	var keep_id =  player.weapon.def.id if player.weapon != null and player.weapon.def != null else ""
	var drawn =  player.weapon != null and player.weapon.equipped
	var held_item =  player.weapon if Inventory.picked(player.weapon) else null
	var kept: Array[FPItem] = []
	var kept_keys: Array[int] = []
	var left =  {}
	if player.grab != null:
		player.grab.release()
	var mags =  {}
	var had: Dictionary = player.ammo_ctrl.bank.duplicate() if keep_ammo and player.ammo_ctrl != null else {}
	for i in player.weapons.size():
		var w =  player.weapons[i]
		if w.def != null and not Inventory.picked(w) and (w is FPGrenade or w is FPMed):
			left["%d:%s" % [player.weapon_keys[i], w.def.id]] = (w as FPGrenade).count if w is FPGrenade else (w as FPMed).count
		if keep_ammo and w.def != null and not Inventory.picked(w) and w is FPWeapon:
			mags["%d:%s" % [player.weapon_keys[i], w.def.id]] = (w as FPWeapon).ammo
		if Inventory.picked(w):
			kept.append(w)
			kept_keys.append(player.weapon_keys[i])
			continue
		if w is FPMelee:
			(w as FPMelee)._release_body()
		w.queue_free()
	var rig =  player.get_node_or_null("CarryRig")
	if rig != null:
		rig.name = "CarryRigOld"
		rig.queue_free()
	player.weapons.clear()
	player.weapon_keys.clear()
	player.weapon = null
	player._previous = null
	player._switch_to = -1
	player._swing_item = null
	player._swing_seen = -1
	player._seen_act = -1
	if player.avatar.arm_ik != null:
		player.avatar.arm_ik.arm_weight = 0.0
		player.avatar.arm_ik.twist_weight = 0.0
	arm(slots)
	for i in player.weapons.size():
		var w =  player.weapons[i]
		var tag =  "%d:%s" % [player.weapon_keys[i], w.def.id if w.def != null else ""]
		if mags.has(tag) and w is FPWeapon:
			(w as FPWeapon).ammo = mini(int(mags[tag]), int((w as FPWeapon).stats.get("mag", 0)))
		if not left.has(tag):
			continue
		if w is FPGrenade:
			(w as FPGrenade).count = mini(int(left[tag]), (w as FPGrenade).max_count())
		elif w is FPMed:
			(w as FPMed).count = mini(int(left[tag]), (w as FPMed).count)
	for i in kept.size():
		player.weapons.append(kept[i])
		player.weapon_keys.append(kept_keys[i])
	if held_item != null:
		if player.weapon != null and player.weapon != held_item:
			player.weapon.equipped = false
			player.weapon.visible = false
		player.weapon = held_item
		keep_id = ""
	for i in player.weapons.size():
		if keep_id != "" and player.weapons[i].def != null and player.weapons[i].def.id == keep_id and player.weapons[i] != player.weapon:
			player.weapons[i].equipped = true
			player.weapons[i].visible = true
			if player.weapon != null:
				player.weapon.equipped = false
				player.weapon.visible = false
			player.weapon = player.weapons[i]
	if player.weapon != null and (player.is_down() or not drawn):
		player._redraw = drawn
		player.weapon.stow_now()
	if player.ammo_ctrl != null and not had.is_empty():
		player.ammo_ctrl.keep(had)
	player.arm_serial += 1


func kit_index(id: String) -> int:
	for i in player.weapons.size():
		if not Inventory.picked(player.weapons[i]) and player.weapons[i].def != null and player.weapons[i].def.id == id:
			return i
	return -1


func kit_dropped(id: String) -> bool:
	for pair in player.dropped_kit:
		if str(pair[1]) == id:
			return true
	return false


func draw_kit(id: String, held: FPItem) -> void :
	var i =  kit_index(id)
	if i < 0:
		return
	var w =  player.weapons[i]
	if w == player.weapon and w.equipped:
		if w == held:
			return
		w.stow_now()
	player.select_weapon(i)


func find_item(item_id: String) -> FPMed:
	for w in player.weapons:
		if w is FPMed and w.def != null and w.def.id == item_id:
			return w as FPMed
	return null


func give_item(kind: String) -> bool:
	var item_id =  Inventory.item_of(kind)
	if item_id == "" or player.avatar == null or player.avatar.arm_ik == null:
		return false
	var have =  find_item(item_id)
	if have != null:
		if have.count >= Inventory.STACK:
			return false
		have.count += 1
		NetItems.items_changed(player)
		return true
	var key =  _free_key()
	if key < 0:
		return false
	if _make_item(item_id, 1, key) == null:
		return false
	NetItems.items_changed(player)
	return true


func item_full(kind: String) -> bool:
	var have =  find_item(Inventory.item_of(kind))
	return have != null and have.count >= Inventory.STACK


func give_med(item_id: String, n: int) -> bool:
	if player.avatar == null or player.avatar.arm_ik == null or not Inventory.med_id(item_id):
		return false
	var have =  find_item(item_id)
	if have != null:
		have.count = mini(have.count + n, 99)
		NetItems.items_changed(player)
		return true
	var key =  _free_key()
	if key < 0 or _make_item(item_id, clampi(n, 1, 99), key) == null:
		return false
	NetItems.items_changed(player)
	return true


func give_throw(id: String, n: int) -> bool:
	if player.avatar == null or player.avatar.arm_ik == null or not Inventory.throw_id(id):
		return false
	for w in player.weapons:
		if w is FPGrenade and w.def != null and w.def.id == id:
			(w as FPGrenade).count = mini((w as FPGrenade).count + n, 99)
			NetItems.items_changed(player)
			return true
	var key =  _free_key()
	if key < 0:
		return false
	var made =  _make_weapon(id, key, clampi(n, 1, 99), "")
	if made == null:
		return false
	NetItems.items_changed(player)
	return true


func give_weapon(id: String, ammo: int, mods: String) -> bool:
	if player.avatar == null or player.avatar.arm_ik == null or not Inventory.weapon_id(id):
		return false
	var key =  _free_key()
	if key < 0:
		return false
	var w =  _make_weapon(id, key, ammo, mods)
	if w == null:
		return false
	NetItems.items_changed(player)
	if player.role == Player.Role.LOCAL:
		player.select_weapon(player.weapons.find(w))
	return true


func _make_weapon(id: String, key: int, ammo: int, mods: String) -> FPItem:
	var def =  WeaponDef.load_weapon(id)
	if def == null or player.avatar.arm_ik == null:
		return null
	var w: FPItem
	if def.is_throwable():
		w = FPGrenade.new()
	elif def.is_club():
		w = FPClub.new()
	elif def.is_knife():
		w = FPKnife.new()
	elif def.is_melee():
		w = FPMelee.new()
	else:
		w = FPWeapon.new()
	w.build = Gunsmith.clean(id, mods)
	w.set_meta(Inventory.META, true)
	w.setup(def, player, player.avatar.arm_ik)
	player.add_child(w)
	if w is FPWeapon:
		(w as FPWeapon).set_ammo(ammo)
	elif w is FPGrenade:
		(w as FPGrenade).count = clampi(ammo, 0, 99)
	w.stow_now()
	w.visible = false
	player.weapons.append(w)
	player.weapon_keys.append(key)
	return w


func restore_kit() -> void :
	var kit =  current_slots()
	for i in range(player.weapons.size() - 1, -1, -1):
		if Inventory.found(player.weapons[i]):
			var w =  player.weapons[i]
			if w == player.weapon:
				player.weapon = null
			player.weapons.remove_at(i)
			player.weapon_keys.remove_at(i)
			w.queue_free()
	if player.weapon == null and not player.weapons.is_empty():
		player.weapon = player.weapons[0]
	rearm(kit, true)


func set_items(list: Array) -> void :
	var listed =  {}
	var drops =  {}
	var found =  {}
	for e in list:
		var tag: String = e[3]
		if tag == Inventory.TAG_DROPPED:
			drops[int(e[0])] = str(e[1])
		elif Inventory.is_found_tag(tag):
			found[int(e[0])] = str(e[1])
	for pair in player.dropped_kit:
		if not drops.has(int(pair[0])):
			restore_kit()
			break
	for i in range(player.weapons.size() - 1, -1, -1):
		var w =  player.weapons[i]
		var key =  player.weapon_keys[i]
		if w is FPMed or w is FPFists or not Inventory.droppable(w):
			continue
		if Inventory.found(w):
			if str(found.get(key, "")) != w.def.id:
				player.take_out(w)
		elif drops.has(key) and not player.toss.holds(w):
			player.take_out(w)
	for e in list:
		var key =  int(e[0])
		var tag: String = e[3]
		var i =  player.weapon_keys.find(key)
		if Inventory.is_found_tag(tag):
			var have =  false
			for j in player.weapons.size():
				if player.weapon_keys[j] == key and Inventory.found(player.weapons[j]):
					have = true
					var gun =  player.weapons[j] as FPWeapon
					if gun != null and gun.build != Gunsmith.clean(gun.def.id, Inventory.build_of_tag(tag)):
						regun(j, Inventory.build_of_tag(tag))
			if not have:
				var made =  _make_weapon(str(e[1]), key, int(e[2]), Inventory.build_of_tag(tag))
				if made != null and player.role == Player.Role.LOCAL:
					player.select_weapon(player.weapons.find(made))
			continue
		if tag == Inventory.TAG_DROPPED:
			continue
		listed[key] = true
		if i >= 0 and i < player.weapons.size() and player.weapons[i] is FPMed and player.weapons[i].def.id == str(e[1]):
			(player.weapons[i] as FPMed).count = int(e[2])
		elif i < 0 and tag == Inventory.TAG_ITEM and int(e[2]) > 0:
			_make_item(str(e[1]), int(e[2]), key)
	for i in mini(player.weapons.size(), player.weapon_keys.size()):
		if player.weapons[i] is FPMed and Inventory.picked(player.weapons[i]) and not listed.has(player.weapon_keys[i]):
			(player.weapons[i] as FPMed).count = 0
	sweep()


func clear_items() -> void :
	var any =  false
	for w in player.weapons:
		if w is FPMed and Inventory.picked(w):
			(w as FPMed).count = 0
			any = true
	sweep()
	if any:
		NetItems.items_changed(player)


func used_item(_w: FPItem) -> void :
	if not Net.is_client():
		NetItems.items_changed(player)


func room() -> bool:
	return _free_key() >= 0


func _free_key() -> int:
	var used =  0
	for i in mini(player.weapons.size(), player.weapon_keys.size()):
		if not (player.weapons[i] is FPMed and Inventory.picked(player.weapons[i]) and Inventory.count_of(player.weapons[i]) <= 0):
			used += 1
	if used >= Inventory.MAX:
		return -1
	for k in range(1, Inventory.MAX + 1):
		if not player.weapon_keys.has(k):
			return k
	return -1


func _make_item(item_id: String, n: int, key: int) -> FPMed:
	var def =  WeaponDef.load_weapon(item_id)
	if def == null or not def.is_med() or player.avatar.arm_ik == null:
		return null
	var w =  FPMed.new()
	w.set_meta(Inventory.META, true)
	w.setup(def, player, player.avatar.arm_ik)
	player.add_child(w)
	w.count = n
	w.equipped = false
	w.visible = false
	player.weapons.append(w)
	player.weapon_keys.append(key)
	return w


func sweep() -> void :
	for i in range(player.weapons.size() - 1, -1, -1):
		var w =  player.weapons[i]
		if not (w is FPMed) or not Inventory.picked(w) or Inventory.count_of(w) > 0 or w.visible:
			continue
		if w == player.weapon and w.equipped:
			continue
		if player._switch_to >= 0 and player._switch_to < player.weapons.size() and player.weapons[player._switch_to] == w:
			continue
		if w == player.weapon:
			var fists =  -1
			for j in player.weapons.size():
				if player.weapons[j] is FPFists:
					fists = j
			if fists < 0:
				continue
			player.weapon = player.weapons[fists]
		var sw: FPItem = player.weapons[player._switch_to] if player._switch_to >= 0 and player._switch_to < player.weapons.size() else null
		if player._previous == w:
			player._previous = null
		player.weapons.remove_at(i)
		player.weapon_keys.remove_at(i)
		if sw != null:
			player._switch_to = player.weapons.find(sw)
		w.queue_free()


func index_of_key(key: int) -> int:
	for i in mini(player.weapons.size(), player.weapon_keys.size()):
		if player.weapon_keys[i] == key:
			return i
	return -1


func regun(i: int, mods: String, force =  false) -> FPWeapon:
	if i < 0 or i >= player.weapons.size() or player.avatar == null or player.avatar.arm_ik == null:
		return null
	var old =  player.weapons[i] as FPWeapon
	if old == null or old.def == null:
		return null
	var clean =  Gunsmith.clean(old.def.id, mods)
	if clean == old.build and not force:
		return old
	if player.toss.holds(old):
		return null
	if player.hand_hold != null and player.hand_hold.holds(old):
		player.hand_hold.end(false)
	var def =  WeaponDef.load_weapon(old.def.id)
	if def == null:
		return null
	var gun =  FPWeapon.new()
	gun.build = clean
	gun.mag_on = old.mag_on
	if Inventory.picked(old):
		gun.set_meta(Inventory.META, true)
	gun.setup(def, player, player.avatar.arm_ik)
	player.add_child(gun)
	gun.set_ammo(mini(old.ammo, int(gun.stats.mag)))
	if old.ammo > gun.ammo and not Net.is_client():
		player.ammo_ctrl.give_back(gun, old.ammo - gun.ammo)
	var current =  player.weapon == old
	var drawn =  current and old.equipped
	player.weapons[i] = gun
	if player._previous == old:
		player._previous = gun
	if player._swing_item == old:
		player._swing_item = null
	if current:
		player.weapon = gun
		if drawn and not player.is_down():
			gun.equipped = true
			gun.visible = true
			gun._equip_k = 1.0
		else:
			gun.stow_now()
			player._redraw = player._redraw or drawn
	else:
		gun.stow_now()
		gun.visible = false
	old.queue_free()
	var rig =  player.get_node_or_null("CarryRig") as CarryRig
	if rig != null:
		rig.weapons = player.weapons
	player.arm_serial += 1
	return gun
