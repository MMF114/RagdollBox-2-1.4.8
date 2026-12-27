class_name PropItem
extends MapProp


func _ready() -> void :
	set_meta("pickup", true)


func use(by: Node) -> void :
	var p =  by as Player
	if p == null or not is_instance_valid(p) or p.is_down() or p.is_dead() or p.zombie or is_queued_for_deletion():
		return
	if not p.give_item(kind):
		if p.role == Player.Role.LOCAL:
			p._show_hint("已达上限" if p.item_full(kind) else "物品栏已满", HintIcon.Icon.FULL)
		return
	NetItems.picked(self)
	queue_free()
