class_name DroppedWeapon
extends RigidBody3D

const BUILTIN_MASS =  {
	"AK47": 3.5, "M16": 3.4, "AUG": 3.6, "SVD": 4.3, "AWM": 6.9, "ASVal": 2.5, "M870": 3.6, "AA12": 5.2, "CoachGun": 3.0, "MP7": 1.9, "MAC10": 2.8, "RPK": 4.8, "M249": 7.5, "MP5K": 2.0, "M32A1": 6.4, "Crossbow": 2.9, "Crowbar": 1.5, 
	"Glock17": 0.9, "ColtPython": 1.2, "DesertEagle": 2.0, "Beretta92FS": 0.95, "M1911": 1.1, 
	"Knife": 0.3, "Dagger": 0.2, "Machete": 0.6, "Hatchet": 0.7, "Kukri": 0.65, "PipeWrench": 2.0, "BaseballBat": 0.9, "Sledgehammer": 4.5, 
}
static var MASS: Dictionary = BUILTIN_MASS.duplicate(true)
const MASS_DEFAULT =  2.0
const IGNORE_TIME =  0.4
const SEPARATE_EVERY =  3
const SEPARATE_GIVE_UP =  30.0
const MIN_BOX =  0.02
const HIDDEN =  ["Magazine_New", "Shell", "Speedloader", "Round_New_01"]
const HIT_SOUND =  "mag_pistol_drop_hard"
const PICK_DB =  -4.0
const NET_DROPS_MAX =  80

var weapon_id =  ""
var ammo =  0
var mods =  ""
var _ignore: Array[RID] = []
var _ignore_t =  0.0
var _age =  0.0
var _tick =  0


static func build(id: String, rounds: int, parts: String) -> DroppedWeapon:
	var rb =  DroppedWeapon.new()
	rb.weapon_id = id
	rb.mods = Gunsmith.clean(id, parts)
	rb.ammo = rounds
	if not rb._build():
		rb.free()
		return null
	return rb


static func full_ammo(id: String) -> int:
	var s: Dictionary = FPWeapon.STATS.get(id, {})
	return int(s.get("mag", 0))


static func make(id: String, rounds: int, parts: String, parent_of: Node) -> DroppedWeapon:
	var rb =  build(id, rounds, parts)
	if rb == null:
		return null
	var scene =  parent_of.get_tree().current_scene
	if scene == null:
		scene = parent_of.get_tree().root
	SpawnCatalog._holder(scene, SpawnCatalog.SPAWNED).add_child(rb, true)
	return rb


static var _net_drops: Array[DroppedWeapon] = []


static func create(id: String, rounds: int, parts: String, by: Player, at: Transform3D, velocity: Vector3, 
		spin: Vector3) -> DroppedWeapon:
	var rb =  make(id, rounds, parts, by)
	if rb == null:
		return null
	if Net.is_host():
		_net_drops = _net_drops.filter( func(d: DroppedWeapon) -> bool: return is_instance_valid(d) and not d.is_queued_for_deletion())
		_net_drops.append(rb)
		while _net_drops.size() > NET_DROPS_MAX:
			_net_drops.pop_front().queue_free()
	rb.global_transform = Transform3D(at.basis.orthonormalized(), at.origin)
	rb.linear_velocity = velocity
	rb.angular_velocity = spin
	for rid in by.self_rids():
		PhysicsServer3D.body_add_collision_exception(rb.get_rid(), rid)
		rb._ignore.append(rid)
	rb._ignore_t = IGNORE_TIME
	rb.set_physics_process(true)
	return rb


func _build() -> bool:
	var def =  WeaponDef.load_weapon(weapon_id)
	if def == null or def.fp_scene == null:
		return false
	var inst =  def.fp_scene.instantiate()
	var model =  inst.get_node_or_null("FP_Root/" + def.root_name) as Node3D
	if model == null:
		inst.free()
		return false
	_clear_owner(model)
	model.get_parent().remove_child(model)
	inst.free()
	add_child(model)
	model.transform = Transform3D.IDENTITY
	Gunsmith.dress(model, weapon_id, mods)
	for n in model.find_children("*", "Node3D", true, false):
		var node =  n as Node3D
		for key in HIDDEN:
			if node.name.begins_with(key):
				node.visible = false
		if node.name.begins_with("Round_New") or node.name == "Gadget":
			node.visible = false
	var box =  AABB()
	var first =  true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b =  _in(model, mi) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return false
	var shape =  CollisionShape3D.new()
	var bs =  BoxShape3D.new()
	bs.size = box.size.max(Vector3.ONE * MIN_BOX)
	shape.shape = bs
	shape.position = box.get_center()
	add_child(shape)
	name = "Dropped" + weapon_id
	mass = Gunsmith.mass_of(weapon_id, mods)
	set_meta("surface", "metal")
	set_meta("pickup", true)
	add_to_group(GameSettings.CCD_GROUP)
	continuous_cd = GameSettings.physics_ccd
	ImpactSound.attach(self, HIT_SOUND, 0.6, 4.0, 6)
	set_physics_process(false)
	return true


static func _in(top: Node3D, n: Node3D) -> Transform3D:
	var t =  n.transform
	var p =  n.get_parent() as Node3D
	while p != null and p != top:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t


static func _clear_owner(n: Node) -> void :
	n.owner = null
	for c in n.get_children():
		_clear_owner(c)


func _physics_process(dt: float) -> void :
	_ignore_t -= dt
	_age += dt
	if _ignore_t > 0.0:
		return
	if _age >= SEPARATE_GIVE_UP:
		set_physics_process(false)
		return
	_tick += 1
	if _tick % SEPARATE_EVERY != 0:
		return
	var touching =  _touching()
	for i in range(_ignore.size() - 1, -1, -1):
		var rid =  _ignore[i]
		if rid.is_valid() and touching.has(rid):
			continue
		if rid.is_valid():
			PhysicsServer3D.body_remove_collision_exception(get_rid(), rid)
		_ignore.remove_at(i)
	if _ignore.is_empty():
		set_physics_process(false)


func _touching() -> Dictionary:
	var out =  {}
	var space =  get_world_3d().direct_space_state
	for c in get_children():
		var cs =  c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var q =  PhysicsShapeQueryParameters3D.new()
		q.shape = cs.shape
		q.transform = cs.global_transform
		q.collision_mask = 4294967295
		q.collide_with_areas = false
		q.exclude = [get_rid()]
		for hit in space.intersect_shape(q, 32):
			out[hit.rid] = true
	return out


func display_name() -> String:
	return Loadout.display_name(weapon_id)


func use(by: Node) -> void :
	var p =  by as Player
	if p == null or not is_instance_valid(p) or p.is_down() or p.is_dead() or p.zombie or is_queued_for_deletion():
		return
	if not p.give_weapon(weapon_id, ammo, mods):
		if p.role == Player.Role.LOCAL:
			p._show_hint("物品栏已满", HintIcon.Icon.FULL)
		return
	var id =  str(FPWeapon.SOUNDS.get(weapon_id, {}).get("draw", ""))
	if id == "":
		id = str(FPMelee.SOUNDS.get("draw", ""))
	if id != "":
		Sfx.play_point(self, global_position, id, PICK_DB, "handling")
		NetItems.sound(self, global_position, id, PICK_DB, "handling")
	queue_free()
