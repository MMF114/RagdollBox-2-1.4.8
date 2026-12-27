class_name NetDoor
extends NetBody

var door: Door
var _sent_bits =  -1
var _sent_lever =  -1


func _init(d: Door) -> void :
	super (d)
	door = d


func make_replica() -> void :
	super ()
	door.make_replica()


func needs_send(tick: int) -> bool:
	if door.net_bits() != _sent_bits or door.net_lever() != _sent_lever:
		tail = TAIL
		return true
	return super (tick)


func weight() -> float:
	return 1.0 if door.net_bits() != _sent_bits else super ()


func write_state(w: NetWriter) -> void :
	super (w)
	_sent_bits = door.net_bits()
	_sent_lever = door.net_lever()
	w.u8(_sent_bits)
	w.u8(_sent_lever)


func read_state(tick: int, r: NetReader) -> void :
	super (tick, r)
	var bits =  r.u8()
	var lever_byte =  r.u8()
	if r.ok:
		door.net_apply(bits, lever_byte)
