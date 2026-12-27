class_name NetGlass
extends NetEntity

const KEEPALIVE =  120

var glass: MapGlass
var _sent =  -1


func _init(g: MapGlass) -> void :
	glass = g
	node = g


func make_replica() -> void :
	glass.make_replica()


func needs_send(tick: int) -> bool:
	if glass.version != _sent:
		tail = TAIL
		return true
	if tail > 0:
		tail -= 1
		return true
	return tick - sent_tick >= KEEPALIVE


func write_state(w: NetWriter) -> void :
	_sent = glass.version
	glass.write_net(w)


func read_state(_tick: int, r: NetReader) -> void :
	glass.read_net(r)
