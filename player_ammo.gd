class_name PlayerAmmo
extends RefCounted

const DRY_GAP =  1.2
const HOLD_MS =  400

var player: Player
var bank =  {}
var serial =  0
var _dry_ms =  -100000
var _took_ms =  -100000


func _init(owner_player: Player) -> void :
	player = owner_player


func keeper() -> PlayerAmmo:
	var o: Player = player.ammo_owner()
	if o == null or not is_instance_valid(o) or o.role == Player.Role.PUPPET or o.level_bits & Cheats.AMMO != 0:
		return null
	return o.ammo_ctrl


func unlimited() -> bool:
	return keeper() == null


func left(gun: FPWeapon) -> int:
	var b =  keeper()
	if b == null:
		return -1
	return int(b.bank.get(Ammo.kind_of(gun), 0))


func has(gun: FPWeapon) -> bool:
	var b =  keeper()
	return b == null or int(b.bank.get(Ammo.kind_of(gun), 0)) > 0


func take(gun: FPWeapon, n: int) -> int:
	if n <= 0:
		return 0
	var b =  keeper()
	if b == null:
		return n
	var k =  Ammo.kind_of(gun)
	var have =  int(b.bank.get(k, 0))
	var got =  mini(n, have)
	if got > 0:
		b.bank[k] = have - got
		b._took_ms = Time.get_ticks_msec()
		b._changed()
	return got


func give_back(gun: FPWeapon, n: int) -> void :
	var b =  keeper()
	if b != null and n > 0:
		b.add(Ammo.kind_of(gun), n)


func room(kind: String) -> int:
	return maxi(Ammo.cap(kind) - int(bank.get(kind, 0)), 0)


func add(kind: String, n: int) -> int:
	if not Ammo.KINDS.has(kind) or n <= 0:
		return 0
	var got =  mini(n, room(kind))
	if got > 0:
		bank[kind] = int(bank.get(kind, 0)) + got
		_changed()
	return got


func fill(reset: bool) -> void :
	if player.role == Player.Role.PUPPET:
		return
	var want =  {}
	for w in player.weapons:
		var gun =  w as FPWeapon
		if gun == null or not is_instance_valid(gun) or int(gun.stats.get("mag", 0)) <= 0:
			continue
		var k =  Ammo.kind_of(gun)
		want[k] = maxi(int(want.get(k, 0)), Ammo.start_of(gun))
	var next =  {} if reset else bank.duplicate()
	for k in want:
		next[k] = maxi(int(next.get(k, 0)), int(want[k]))
	if next != bank:
		bank = next
		_changed()


func keep(old: Dictionary) -> void :
	if player.role == Player.Role.PUPPET:
		return
	var next =  bank.duplicate()
	for k in old:
		if next.has(k):
			next[k] = old[k]
	if next != bank:
		bank = next
		_changed()


func dry() -> void :
	if player.role != Player.Role.LOCAL and not (player is NpcHands):
		return
	var now =  Time.get_ticks_msec()
	if now - _dry_ms < int(DRY_GAP * 1000.0):
		return
	_dry_ms = now
	var o: Player = player.ammo_owner()
	if o != null and is_instance_valid(o):
		o._show_hint("没有备弹", HintIcon.Icon.EMPTY)


func apply(next: Dictionary) -> void :
	if Time.get_ticks_msec() - _took_ms < HOLD_MS:
		return
	if next != bank:
		bank = next
		serial += 1


func _changed() -> void :
	serial += 1
	if Net.is_host() and player.role == Player.Role.REMOTE:
		NetItems.ammo_changed(player)
