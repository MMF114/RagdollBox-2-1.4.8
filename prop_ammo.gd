class_name PropAmmo
extends MapProp

var rounds =  -1


func _ready() -> void :
	set_meta("pickup", true)


func ammo_kind() -> String:
	return Ammo.box_kind(kind)


func left() -> int:
	return rounds if rounds >= 0 else Ammo.box_rounds(kind)


static func room_for(p: Player, n: Node3D) -> bool:
	var box =  n as PropAmmo
	if box == null or p == null:
		return false
	var o =  p.ammo_owner()
	return o != null and is_instance_valid(o) and o.ammo_ctrl.room(box.ammo_kind()) > 0


func use(by: Node) -> void :
	var p =  by as Player
	if p == null or not is_instance_valid(p) or p.is_down() or p.is_dead() or p.zombie or is_queued_for_deletion():
		return
	var o =  p.ammo_owner()
	if o == null or not is_instance_valid(o):
		return
	var k =  ammo_kind()
	var got =  o.ammo_ctrl.add(k, left())
	if got <= 0:
		if p.role == Player.Role.LOCAL or o.role == Player.Role.LOCAL:
			o._show_hint(Lang.t("%s已满") % Lang.t(Ammo.name_of(k)), HintIcon.Icon.FULL)
		return
	NetItems.picked(self)
	rounds = left() - got
	if rounds <= 0:
		queue_free()
