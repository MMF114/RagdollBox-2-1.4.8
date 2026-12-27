class_name GunsmithScreen
extends GunsmithPage

const FADE =  0.14
const SYNC_AFTER =  0.9
const LEAVE =  2.0
const SWITCH_WAIT =  3.0

static var current: GunsmithScreen

var player: Player
var bench: PropGunBench
var _key =  -1
var _sync_t =  0.0
var _switch_t =  0.0
var _leaving =  false


func _init(p: Player, b: PropGunBench) -> void :
	player = p
	bench = b


static func live() -> bool:
	return current != null and is_instance_valid(current) and current.is_inside_tree()


func _enter_tree() -> void :
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null


func _ready() -> void :
	_build_gunsmith("改装台")
	_view.looks_only = Net.active() and RoomRules.attach_mode() == RoomRules.Attach.NONE
	_view.changed.connect(_on_changed)
	_view.weapon_picked.connect(_on_weapon)
	var strip =  MenuPage.slant_plain("Strip", "全部卸下", MenuPage.SLANT_FOOT)
	MenuPage.slant_fit(strip)
	strip.pressed.connect(_on_strip)
	footer_left.add_child(strip)
	var gun =  player.weapon as FPWeapon if player != null else null
	if gun == null or gun.def == null:
		dismiss()
		return
	_show(gun)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)


func _show(gun: FPWeapon) -> void :
	var i =  player.weapons.find(gun)
	_key = player.weapon_keys[i] if i >= 0 else -1
	_view.set_choices(_kit(), Lang.t("改装台"))
	_view.desc = _spec(gun.def.id)
	_view.set_weapon(gun.def.id, gun.build)


func _kit() -> Dictionary:
	var out =  {}
	for i in WeaponSlots.order(player):
		var gun =  player.weapons[i] as FPWeapon
		if gun != null and gun.def != null and Gunsmith.can_modify(gun.def.id):
			out[gun.def.id] = {}
	return out


static func _spec(id: String) -> String:
	for table: Dictionary in [Loadout.PRIMARY, Loadout.SECONDARY, Loadout.SPECIAL]:
		if table.has(id):
			return Lang.t(str((table[id] as Dictionary).get("desc", "")))
	return ""


func _gun() -> FPWeapon:
	if player == null or not is_instance_valid(player):
		return null
	var i =  player.kit_ctrl.index_of_key(_key)
	return player.weapons[i] as FPWeapon if i >= 0 else null


func _bench_gone() -> bool:
	return bench == null or not is_instance_valid(bench) or not bench.is_inside_tree()\
	or bench.global_position.distance_to(player.global_position) > PropGunBench.REACH + LEAVE


func _process(dt: float) -> void :
	if _leaving:
		return
	if player == null or not is_instance_valid(player) or player.is_dead() or player.is_down() or _bench_gone():
		dismiss()
		return
	var gun =  _gun()
	if _switch_t > 0.0:
		_switch_t -= dt
		if gun != null and gun == player.weapon and gun.equipped and NetGunsmith.block(player) == "":
			_switch_t = 0.0
			_view.set_locked(false)
		elif _switch_t <= 0.0:
			dismiss()
		return
	if gun == null or gun != player.weapon or gun.def == null or gun.def.id != _view.weapon_id or NetGunsmith.block(player) != "":
		dismiss()
		return
	if _sync_t > 0.0:
		_sync_t -= dt
		if _sync_t > 0.0:
			return
	if gun.build != _view.build:
		_view.set_build(gun.build)


func _on_weapon(id: String) -> void :
	var gun =  _gun()
	if _leaving or (gun != null and gun.def != null and gun.def.id == id):
		return
	var to =  -1
	for i in player.weapons.size():
		var w =  player.weapons[i] as FPWeapon
		if w != null and w.def != null and w.def.id == id:
			to = i
			break
	var held =  player.weapon
	if to >= 0:
		player.select_weapon(to)
	if to < 0 or (player.weapon == held and held.equipped and player.weapons[to] != held):
		if held is FPWeapon:
			_show(held as FPWeapon)
		return
	_switch_t = SWITCH_WAIT
	_sync_t = 0.0
	_view.set_locked(true)
	_show(player.weapons[to] as FPWeapon)


func _on_changed(mods: String) -> void :
	if _key < 0 or _leaving or _switch_t > 0.0:
		return
	_sync_t = SYNC_AFTER
	NetGunsmith.request(player, _key, mods)


func _on_strip() -> void :
	if _view.build == "" or _switch_t > 0.0:
		return
	_view.set_build("")
	_on_changed("")


func close() -> void :
	dismiss()


func dismiss() -> void :
	if _leaving:
		return
	_leaving = true
	var t =  create_tween()
	t.tween_property(self, "modulate:a", 0.0, FADE)
	t.tween_callback( func() -> void :
		closed.emit()
		queue_free())


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if k != null and k.pressed and not k.echo and UIDialog.open == 0 and Keys.matches(event, "use"):
		get_viewport().set_input_as_handled()
		dismiss()
		return
	super (event)
