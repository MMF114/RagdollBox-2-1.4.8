class_name PropSpawnPad
extends MapProp

const KIND =  "spawnpoint"
const GROUP =  &"spawn_pads"
const STAND =  0.62


func _ready() -> void :
	add_to_group(GROUP)


static func pads(tree: SceneTree) -> Array:
	var out =  []
	if tree == null:
		return out
	for n in tree.get_nodes_in_group(GROUP):
		var pad =  n as PropSpawnPad
		if pad != null and is_instance_valid(pad) and pad.is_inside_tree() and not pad.is_queued_for_deletion():
			out.append(pad)
	return out


func _half_y() -> float:
	return MapProp.bounds(kind).end.y if KINDS.has(kind) else (KINDS[KIND].box as Vector3).y * 0.5


func top() -> Vector3:
	return global_transform * Vector3(0.0, _half_y(), 0.0)


func spot(k: int) -> Vector3:
	if k == 0:
		return top()
	var a =  float(k) * 2.399963
	var r =  STAND * sqrt(float(k) / 6.0)
	var local =  Vector3(cos(a) * r, _half_y(), sin(a) * r)
	return global_transform * local
