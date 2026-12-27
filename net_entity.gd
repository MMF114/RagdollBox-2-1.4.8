class_name NetEntity
extends RefCounted

var id =  0
var node: Node
var priority =  0.0
var sent_tick =  -1000000
var spawn_kind =  -1
var spawn_data =  PackedByteArray()
const TAIL =  4
const RESUME_WINDOW =  20
var tail =  0
var rest_tick =  -1000000
var entry =  PackedByteArray()
var entry_tick =  -1


func resume_gap() -> int:
	var since =  Net.tick - rest_tick
	return since if since > 0 and since <= RESUME_WINDOW else 0


func ragdoll_of() -> Ragdoll:
	return null


func bleeding_of() -> DollBleeding:
	return null


func alive() -> bool:
	return is_instance_valid(node) and node.is_inside_tree()


func needs_send(_tick: int) -> bool:
	return false


func weight() -> float:
	return 1.0


func write_state(_w: NetWriter) -> void :
	pass


func read_state(_tick: int, _r: NetReader) -> void :
	pass


func present(_t: float) -> void :
	pass


func release() -> void :
	if is_instance_valid(node):
		node.queue_free()
