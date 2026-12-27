class_name PropMachine
extends MapProp

const GROUP =  &"machines"
const SILENT_DB =  -60.0
const LOOP_FADE =  6.0

var user: Node3D

var _loops =  {}
var _first =  true


func _setup(id: String) -> void :
	super (id)
	add_to_group(GROUP)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, floor_y() + 0.1, 0.0)
	set_meta(ToolDrag.FROZEN, freeze_mode)
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true


func floor_y() -> float:
	return 0.0


func net_bits() -> int:
	return 0


func net_vals() -> PackedFloat32Array:
	return PackedFloat32Array()


func net_show(_bits: int, _vals: PackedFloat32Array) -> void :
	pass


func net_entity() -> NetEntity:
	return NetMachine.new(self)


func replica() -> bool:
	return has_meta("net_replica")


func wash() -> void :
	pass


func restore(xf: Transform3D) -> void :
	super (xf)
	wash()
	set_physics_process( not replica())


func use(by: Node) -> void :
	use_at(by, global_position)


func use_at(by: Node, _at: Vector3) -> void :
	if replica():
		return
	user = by as Node3D
	press()


func press() -> void :
	pass


func _blame(part: DollPart) -> void :
	if is_instance_valid(user) and part != null:
		Culprit.thrown(part, user)


func _layer_at(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	parent.add_child(mi)
	return mi


func _hit_box(size: Vector3) -> CollisionShape3D:
	var cs =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	return cs


func _sound(id: String, at: Vector3, db =  0.0, pitch =  1.0, reach =  "tool") -> void :
	Sfx.play_point(self, global_transform * at, id, db, reach, pitch)


func _loop(id: String, level: float, pitch: float, top_db: float, dt: float) -> void :
	if Net.dedicated or not is_inside_tree():
		return
	var p: AudioStreamPlayer3D = _loops.get(id)
	if p == null:
		if level <= 0.0:
			return
		p = AudioStreamPlayer3D.new()
		p.name = "Loop_" + id
		p.bus = Audio.bus_of("tool")
		p.unit_size = 4.0
		p.max_distance = 60.0
		p.max_db = 0.0
		p.volume_db = SILENT_DB
		var path =  Sfx.DIR + id + ".wav"
		if ResourceLoader.exists(path):
			var wav =  (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = maxi(roundi(wav.get_length() * wav.mix_rate) - 1, 1)
			p.stream = wav
		add_child(p)
		p.set_meta("k", 0.0)
		_loops[id] = p
	if p.stream == null:
		return
	var k =  move_toward(float(p.get_meta("k")), clampf(level, 0.0, 1.0), LOOP_FADE * dt)
	p.set_meta("k", k)
	if k <= 0.001:
		if p.playing:
			p.stop()
		return
	if not p.playing:
		p.play(randf() * 0.5)
	p.volume_db = linear_to_db(k) + top_db
	p.pitch_scale = maxf(pitch, 0.05)


static func glow(c: Color) -> StandardMaterial3D:
	var m =  StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.0
	return m


static func ragdolls(tree: SceneTree) -> Array[Ragdoll]:
	var out: Array[Ragdoll] = []
	for n in tree.get_nodes_in_group(ModApi.DOLLS):
		var d =  n as TrainingDummy
		if d != null and d.ragdoll != null and not d.is_queued_for_deletion():
			out.append(d.ragdoll)
	for p in ModApi.players():
		if p != null and is_instance_valid(p) and p.ragdoll != null and p.is_inside_tree():
			out.append(p.ragdoll)
	return out
