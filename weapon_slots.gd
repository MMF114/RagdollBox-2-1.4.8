class_name WeaponSlots
extends Control

const DIR =  "res://resources/ui/weapons/white/"
const SLOT_W_K =  3.6
const SLOT_H_K =  0.062
const LEFT =  24.0
const POP =  0.2
const RELOAD_DIM =  0.35


var player: Player
var _font: Font
var _font_bold: Font
var _shown =  []
var _spin =  0.0


static func icon(id: String) -> Texture2D:
	return ModWeapons.icon(id, true)


static func draw_slot(ci: CanvasItem, r: Rect2, key: String, id: String, here: bool, font: Font, count: int = -1, 
		ammo: String = "", reload_a: float = -1.0) -> void :
	if here:
		r.position.x += r.size.y * POP
	ci.draw_rect(r, Color(0, 0, 0, 0.72 if here else 0.38))
	if here:
		ci.draw_rect(r, Color.WHITE, false, maxf(1.5, r.size.y * 0.05))
	var c =  Color.WHITE if here else Color(1, 1, 1, 0.6)
	var ink =  Color(0, 0, 0, 0.6)
	var font_size =  maxf(r.size.y * 0.42, 10.0)
	var key_size =  font_size if key.length() <= 2 else maxf(font_size * 0.62, 9.0)
	var mid =  r.position.y + r.size.y * 0.5
	ci.draw_string(font, Vector2(r.position.x + r.size.x * 0.06, mid + key_size * 0.36), 
		key, HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.13, int(key_size), c)
	var label =  ammo if ammo != "" else ("×%d" % count if count >= 0 else "")
	var right =  r.size.x * 0.72
	if label != "":
		var ls =  font_size * (1.0 if here else 0.85)
		var tw =  font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(ls)).x
		var at =  Vector2(r.end.x - r.size.x * 0.05 - tw, mid + ls * 0.36)
		ci.draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(ls), 3, ink)
		ci.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(ls), c)
		right = maxf(r.size.x * 0.3, at.x - r.position.x - r.size.x * 0.22)
	var area =  Rect2(r.position + Vector2(r.size.x * 0.19, r.size.y * 0.14), Vector2(right - r.size.x * 0.02, r.size.y * 0.72))
	var tint =  Color(c, c.a * RELOAD_DIM) if reload_a >= 0.0 else c
	var tex =  icon(id)
	if tex == null:
		ci.draw_string(font, Vector2(area.position.x, mid + font_size * 0.36), 
			Loadout.display_name(id), HORIZONTAL_ALIGNMENT_LEFT, area.size.x, int(font_size), tint)
	else:
		var ts =  tex.get_size()
		var k =  minf(area.size.x / ts.x, area.size.y / ts.y)
		var size =  ts * k
		ci.draw_texture_rect(tex, Rect2(area.position + (area.size - size) * 0.5, size), false, tint)
	if reload_a >= 0.0:
		var rr =  area.size.y * 0.42
		WeaponHUD.ReloadIcon.paint(ci, area.get_center(), rr, reload_a, maxf(2.0, rr * 0.2), maxf(1.5, rr * 0.16))


static func reloading(p: Player) -> bool:
	return p != null and p.weapon != null and p.weapon.equipped and p.weapon.is_reloading()


static func ammo_of(w: FPItem) -> String:
	var gun =  w as FPWeapon
	if gun == null or int(gun.stats.get("mag", 0)) <= 0:
		return ""
	var spare =  gun.reserve()
	return "%d/∞" % gun.ammo if spare < 0 else "%d/%d" % [gun.ammo, spare]


static func ammo_sig(p: Player) -> Array:
	var out =  []
	for w in p.weapons:
		out.append(ammo_of(w))
	return out


static func order(p: Player) -> Array[int]:
	var idx: Array[int] = []
	for i in p.weapons.size():
		idx.append(i)
	idx.sort_custom( func(a: int, b: int) -> bool:
		var ka: int = p.weapon_keys[a] if a < p.weapon_keys.size() else a + 1
		var kb: int = p.weapon_keys[b] if b < p.weapon_keys.size() else b + 1
		return ka < kb)
	return idx


static func kit_sig(p: Player) -> Array:
	var out =  []
	for i in p.weapons.size():
		var w =  p.weapons[i]
		out.append([p.weapon_keys[i] if i < p.weapon_keys.size() else i + 1, w.def.id if w.def != null else "", w.get_instance_id()])
	return out


static func slot_args(p: Player, i: int) -> Array:
	var w: FPItem = p.weapons[i]
	var key: int = p.weapon_keys[i] if i < p.weapon_keys.size() else i + 1
	var id =  w.def.id if w.def != null else ""
	var count =  Inventory.count_of(w)
	return [Inventory.key_label(key), id, count, ammo_of(w)]


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UIStyle.display()
	_font_bold = UIStyle.display()
	get_viewport().size_changed.connect(queue_redraw)


func _process(dt: float) -> void :
	var state =  []
	var live =  player != null and is_instance_valid(player) and not player.is_down() and ( not TouchInput.active or Gamepad.active)
	if live:
		state = [player.weapons.find(player.weapon), player.weapons.size(), player.weapon.equipped if player.weapon != null else false, 
			Inventory.encode(player), kit_sig(player), ammo_sig(player), reloading(player)]
	visible = live
	if live and reloading(player):
		_spin = fmod(_spin + TAU * WeaponHUD.ReloadIcon.TURN * dt, TAU)
		queue_redraw()
	if state != _shown:
		_shown = state
		queue_redraw()


func _draw() -> void :
	if player == null or not visible:
		return
	var vp =  get_viewport_rect().size
	var h =  maxf(vp.y * SLOT_H_K, 30.0)
	var w =  h * SLOT_W_K
	var gap =  6.0
	var y =  (vp.y - player.weapons.size() * (h + gap) + gap) * 0.5
	var row =  0
	for i in order(player):
		var it: FPItem = player.weapons[i]
		var a =  slot_args(player, i)
		draw_slot(self, Rect2(LEFT, y + row * (h + gap), w, h), str(a[0]), str(a[1]), it == player.weapon, 
			_font_bold if it == player.weapon else _font, int(a[2]), str(a[3]), 
			_spin if it == player.weapon and reloading(player) else -1.0)
		row += 1
