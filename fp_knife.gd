class_name FPKnife
extends FPMelee

const KNIFE_ATTACKS =  ["slash", "backhand", "stab", "rising"]
const EDGE_RADIUS =  0.07
const EDGE_REACH =  0.95
const EDGE_POWER =  0.35
const KICK_SPRING =  Vector2(36.0, 0.45)
const AIM_TIME =  0.12
const BLADE_BLOOD =  preload("res://resources/fx/shaders/blade_blood.gdshader")
const GUARD_FROM_GRIP =  0.065

const KNIFE_SOUNDS =  {
	"swing": "fist_swing", 
	"hit_flesh": "knife_hit_flesh", 
	"hit_metal": "melee_hit_metal", 
	"hit_concrete": "melee_hit_concrete", 
	"hit_wood": "melee_hit_wood", 
	"inspect_grip": "wpn_glock17_draw", 
	"inspect_spin": "fist_swing", 
}


func setup(item_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	super.setup(item_def, owner_player, arm_ik)
	_aim_time = AIM_TIME
	_kick_spring = KICK_SPRING


func _attacks() -> Array:
	var own: Array = def.sidecar.get("attacks", [])
	return own if not own.is_empty() else KNIFE_ATTACKS


func _build_visual() -> void :
	super._build_visual()
	if melee_kind() == "blunt":
		return
	var tip =  weapon.get_node_or_null("Hit_Tip") as Node3D
	var grip =  weapon.get_node_or_null("IK_Grip_R") as Node3D
	var edge =  weapon.get_node_or_null("Hit_Edge") as Node3D
	if tip == null or grip == null or edge == null:
		return
	var guard =  grip.position + (tip.position - grip.position).normalized() * GUARD_FROM_GRIP
	var look =  randf() * 10.0
	var stack: Array[Node] = [weapon]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi =  n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf =  Transform3D.IDENTITY
		var up: Node = mi
		while up != weapon and up != null:
			if up is Node3D:
				xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var inv =  xf.affine_inverse()
		var m =  ShaderMaterial.new()
		m.shader = BLADE_BLOOD
		m.set_shader_parameter("tip", inv * tip.position)
		m.set_shader_parameter("guard", inv * guard)
		m.set_shader_parameter("edge", inv * edge.position)
		m.set_shader_parameter("seed", look)
		mi.material_overlay = m
		_blood_mats.append(m)


func hit_radius() -> float:
	return EDGE_RADIUS


func _view_reach() -> float:
	return float(def.sidecar.get("melee", {}).get("reach", EDGE_REACH))


func _fx_power() -> float:
	return EDGE_POWER


func _fit_carry() -> void :
	pass


func _place_hands(dt: float, hold: Transform3D, _body: Transform3D, w_fp: Transform3D) -> void :
	var hands_w: Array[Transform3D] = [w_fp * _grip_local[0] * _hand_offset[0], _sway * _sample("IK_Hand_L")]
	if _free_hand(clip) or (_fade_k < 1.0 and _free_hand(_prev_clip)):
		hands_w[0] = _sway * _sample("IK_Hand_R") * _hand_offset[0]
	var spaces: Array[float] = [0.0, 0.0]
	_update_relief(dt, hold, hands_w, spaces)
	for i in 2:
		hands_w[i].origin += _relief
		ik.hand_sockets[i] = hold * hands_w[i]
		var pole =  _sample("IK_Pole_" + WeaponDef.HAND_KEYS[i]).origin - _shoulder_author[i]
		ik.pole_dirs[i] = _pole_basis(hold) * pole


func _free_hand(clip_name: String) -> bool:
	if clip_name == "" or not def.has_clip(clip_name):
		return false
	return bool((def.sidecar.clips[clip_name] as Dictionary).get("free_hand", false))


func _strike_part(body: Object, point: Vector3, normal: Vector3, dir: Vector3, k =  1.0, push =  1.0, 
		hurt_k =  1.0) -> void :
	var imp =  _impact()
	var cut: Dictionary = imp.get("cut", {})
	if cut.is_empty() or SurfaceFX.of(body) != "flesh":
		if body is PropArmor and not cut.is_empty():
			var stab =  str(cut.get("kind", "slash")) == "stab"
			(body as PropArmor).struck(point, - normal if stab else dir, float(cut.get("power", 0.5)) * k, true)
		super._strike_part(body, point, normal, dir, k, push, hurt_k)
		return
	var shove =  (dir + Vector3.UP * float(imp.lift)).normalized()
	if body != null and body.has_method("take_hit"):
		blow(body, point, shove, float(imp.impulse) * push)
		NpcEvents.struck(player, body, point)
	var stab =  str(cut.get("kind", "slash")) == "stab"
	var into =  - normal
	if stab:
		into = dir if dir.dot(normal) < -0.3 else (dir - normal * (dir.dot(normal) + 0.6)).normalized()
	var power =  float(cut.get("power", 0.5)) * k
	var depth =  float(cut.get("depth", 0.03)) * k
	var along =  into if stab else dir
	var hit_seed =  randi() | 1
	var armor =  WeaponFX.of(self).land_hit(0, body, point, normal, along, "flesh", power, hit_seed, 0.0, false, depth, 
		false, false, not stab)
	if not armor.is_empty() and int(armor.out) == DollArmor.Out.STOP:
		_sound("hit_metal", -6.0)
		NetItems.melee_landed(self, "metal")
		return
	_mark(body, point, normal, dir, cut, stab)
	_sound("hit_flesh")
	NetItems.melee_landed(self, "flesh")


func _mark(body: Object, point: Vector3, normal: Vector3, dir: Vector3, cut: Dictionary, stab: bool) -> void :
	var part =  body as DollPart
	if part == null or part.ragdoll == null:
		return
	var impacts =  part.ragdoll.get_node_or_null("Impacts") as DollImpacts
	if impacts == null:
		return
	var along =  - weapon.global_basis.y if stab else dir
	along -= normal * along.dot(normal)
	impacts.cut(part.part_name, point, normal, along, float(cut.get("len", 0.12)), float(cut.get("width", 0.006)), true)


func _sound(key: String, volume_db: float = 0.0) -> void :
	if key == "hit_flesh":
		bloodied()
	var id =  _own_sound(key, KNIFE_SOUNDS)
	if id != "":
		Sfx.play_at(self, id, volume_db, "impact" if key.begins_with("hit") else "handling")
