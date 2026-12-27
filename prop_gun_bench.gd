class_name PropGunBench
extends MapProp

const KIND =  "gunbench"
const GROUP =  &"gun_benches"
const REACH =  4.5
const LIGHT_ENERGY =  1.6
const LIGHT_RANGE =  1.9


func _ready() -> void :
	add_to_group(GROUP)
	if Net.dedicated:
		return
	var lamp =  SpotLight3D.new()
	lamp.name = "BenchLamp"
	lamp.light_color = Color(1.0, 0.9, 0.72)
	lamp.light_energy = LIGHT_ENERGY
	lamp.spot_range = LIGHT_RANGE
	lamp.spot_angle = 58.0
	lamp.spot_angle_attenuation = 0.8
	lamp.shadow_enabled = false
	lamp.transform = Transform3D(Basis(Vector3.RIGHT, - PI * 0.5), GunBenchModel.LAMP_AT + Vector3(0.0, -0.05, 0.0))
	add_child(lamp)


static func near(p: Player, reach =  REACH) -> PropGunBench:
	if p == null or not p.is_inside_tree():
		return null
	var best: PropGunBench = null
	var best_d =  reach
	for n in p.get_tree().get_nodes_in_group(GROUP):
		var bench =  n as PropGunBench
		if bench == null or not is_instance_valid(bench) or bench.is_queued_for_deletion() or not bench.is_inside_tree():
			continue
		var d =  bench.global_position.distance_to(p.global_position)
		if d <= best_d:
			best = bench
			best_d = d
	return best


func use_icon() -> String:
	return "edit"


func use(by: Node) -> void :
	var p =  by as Player
	if p == null or not is_instance_valid(p):
		return
	if p.role == Player.Role.REMOTE:
		NetGunsmith.open_for(p.peer, self)
		return
	var main =  get_tree().current_scene
	if main != null and main.has_method("open_gunsmith"):
		main.call("open_gunsmith", self)
