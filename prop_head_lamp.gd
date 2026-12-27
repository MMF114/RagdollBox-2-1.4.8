class_name PropHeadLamp
extends MapProp

const KIND =  "headlamp"


func _ready() -> void :
	set_meta("pickup", true)


func use(by: Node) -> void :
	var p =  by as Player
	if p == null or not is_instance_valid(p) or p.is_down() or p.is_dead() or p.zombie or is_queued_for_deletion():
		return
	if HeadLamp.worn(p.ragdoll):
		p._show_hint("已佩戴头灯")
		return
	HeadLamp.ensure(p.ragdoll, p)
	NetItems.picked(self)
	queue_free()
