class_name MapProp
extends RigidBody3D

const MODEL_DIR =  "res://resources/model/props/"

const BUILTIN =  {
	"crate": {"name": "木箱", "box": Vector3(1.0, 1.0, 1.0), "mass": 40.0, "surface": "wood", 
		"model": ["crate", ""], "size": 1.0, "shell": 0.019}, 
	"barrel": {"name": "铁桶", "drum": Vector2(1.05, 0.37), "mass": 20.0, "surface": "metal", 
		"model": ["barrels", "桶"], "size": 1.05}, 
	"explbarrel": {"name": "爆炸桶", "drum": Vector2(1.05, 0.37), "mass": 30.0, "surface": "metal", 
		"model": ["barrels", "油桶3"], "size": 1.05, 
		"hp": 22.0, "blast": "fuel_barrel", "fuse": Vector2(0.05, 0.16), "impact": 6.2}, 
	"oil": {"name": "石油桶", "drum": Vector2(1.05, 0.37), "mass": 48.0, "surface": "metal", 
		"model": ["barrels", "油桶2"], "size": 1.05, 
		"hp": 12.0, "blast": "oil_barrel", "fuse": Vector2(0.02, 0.08), "impact": 4.2}, 
	"smallmed": {"name": "小型医疗箱", "box": Vector3(0.36, 0.0684, 0.3078), "mass": 1.2, 
		"model": ["medkit", ""], "size": 0.36, 
		"parts": [[Vector3(0.0, 0.0003, 0.0087), Vector3(0.3536, 0.0667, 0.2325)], 
			[Vector3(0.0, 0.0, -0.1307), Vector3(0.298, 0.022, 0.0464)]]}, 
	"medmed": {"name": "中型医疗箱", "box": Vector3(0.5, 0.095, 0.4275), "mass": 2.5, 
		"model": ["medkit", ""], "size": 0.5, 
		"parts": [[Vector3(0.0, 0.0004, 0.0121), Vector3(0.4911, 0.0926, 0.3229)], 
			[Vector3(0.0, 0.0, -0.1816), Vector3(0.4138, 0.0306, 0.0644)]]}, 
	"bandage": {"name": "绷带", "box": Vector3(0.23, 0.21, 0.14), "mass": 0.6, 
		"model": ["bandage", ""], "size": 0.23}, 
	"table": {"name": "桌子", "box": Vector3(1.0, 0.841, 2.065), "mass": 35.0, "surface": "wood", 
		"model": ["set5", "模型/table"], 
		"parts": [[Vector3(0.0, 0.404, 0.0), Vector3(1.0, 0.035, 2.065)], 
			[Vector3(0.427, -0.014, 0.94), Vector3(0.107, 0.813, 0.107)], 
			[Vector3(-0.427, -0.014, 0.94), Vector3(0.107, 0.813, 0.107)], 
			[Vector3(0.427, -0.014, -0.94), Vector3(0.107, 0.813, 0.107)], 
			[Vector3(-0.427, -0.014, -0.94), Vector3(0.107, 0.813, 0.107)]]}, 
	"bed": {"name": "床", "box": Vector3(1.09, 0.59, 2.31), "mass": 60.0, "surface": "wood", 
		"model": ["bed", ""], "size": 2.31}, 
	"lamp": {"name": "台灯", "box": Vector3(0.53, 1.913, 0.53), "mass": 4.0, "surface": "metal", 
		"model": ["lamp", ""], "size": 1.913}, 
	"tv": {"name": "电视", "box": Vector3(1.2, 0.654, 0.072), "mass": 15.8, "surface": "metal", 
		"model": ["tv", ""], "size": 1.2}, 
	"clock": {"name": "时钟", "box": Vector3(0.428, 0.45, 0.053), "mass": 2.2, 
		"model": ["clock", ""], "size": 0.45}, 
	"radio": {"name": "收音机", "box": Vector3(0.365, 0.435, 0.143), "mass": 2.7, "surface": "metal", 
		"model": ["radio", ""], "size": 0.435}, 
	"camera": {"name": "摄像机", "box": Vector3(0.285, 1.58, 0.294), "mass": 8.0, "surface": "metal", 
		"model": ["camera", ""], "size": 1.58, "yaw": - PI * 0.5}, 
	"phone": {"name": "手机", "box": Vector3(0.096, 0.16, 0.018), "mass": 0.18, "surface": "metal", 
		"model": ["phone", ""], "size": 0.16}, 
	"smartphone": {"name": "智能手机", "box": Vector3(0.088, 0.015, 0.16), "mass": 0.19, "surface": "metal", 
		"model": ["smartphone", ""], "size": 0.16}, 
	"button": {"name": "按钮", "box": Vector3(0.165, 0.32, 0.052), "mass": 1.1, "surface": "metal", 
		"model": ["button", ""], "size": 0.32}, 
	"plank": {"name": "长木板", "box": Vector3(0.333, 0.026, 2.039), "mass": 8.8, "surface": "wood", 
		"model": ["set5", "模型/plank"]}, 
	"plankbed": {"name": "木床", "box": Vector3(1.241, 0.473, 2.169), "mass": 45.0, "surface": "wood", 
		"model": ["set5", "模型/bed"]}, 
	"nail": {"name": "钉子", "box": Vector3(0.029, 0.054, 0.033), "mass": 0.012, "surface": "metal", 
		"model": ["set5", "模型/nail"], "ccd": true}, 
	"painkiller": {"name": "止痛药", "drum": Vector2(0.1424, 0.042), "mass": 0.08, 
		"model": ["set5", "模型/painkiller"], "ccd": true}, 
	"board": {"name": "公告牌", "box": Vector3(1.9, 1.15, 0.1), "mass": 18.0, "surface": "wood", 
		"build": "board", "color": Color("4a3a28")}, 
	"spawnpoint": {"name": "重生点", "box": Vector3(2.08, 0.127, 2.08), "mass": 2250.0, "surface": "metal", 
		"model": ["spawnpoint", ""], "size": 2.08}, 
	"ammo_pistol": {"name": "手枪弹药盒", "box": Vector3(0.07, 0.027, 0.139), "mass": 0.25, 
		"model": ["ammo_boxes", "Pistol"], "size": 0.139, "ccd": true}, 
	"ammo_revolver": {"name": "左轮弹药盒", "box": Vector3(0.092, 0.036, 0.165), "mass": 0.3, 
		"model": ["ammo_boxes", "Revolver"], "size": 0.165, "ccd": true}, 
	"ammo_rifle": {"name": "步枪弹药盒", "box": Vector3(0.118, 0.047, 0.211), "mass": 0.55, 
		"model": ["ammo_boxes", "Rifle"], "size": 0.211, "ccd": true}, 
	"ammo_smg": {"name": "冲锋枪弹药盒", "box": Vector3(0.109, 0.04, 0.16), "mass": 0.4, 
		"model": ["ammo_boxes", "SMG"], "size": 0.16, "ccd": true}, 
	"ammo_shotgun": {"name": "霰弹枪弹药盒", "box": Vector3(0.082, 0.035, 0.128), "mass": 0.35, 
		"model": ["ammo_boxes", "SHOT GUN"], "size": 0.128, "ccd": true}, 
	"ammo_sniper": {"name": "狙击枪弹药盒", "box": Vector3(0.157, 0.061, 0.283), "mass": 0.8, 
		"model": ["ammo_boxes", "Sniper"], "size": 0.283, "ccd": true}, 
	"headlamp": {"name": "头戴手电筒", "box": Vector3(0.292, 0.097, 0.325), "mass": 0.2, 
		"model": ["headlamp", ""], "size": 0.325, "ccd": true}, 
	"monitor": {"name": "显示器", "box": Vector3(0.653, 0.557, 0.216), "mass": 5.0, "surface": "metal", 
		"model": ["monitor", ""], "size": 0.653, 
		"parts": [[Vector3(0.0, -0.268, 0.0), Vector3(0.398, 0.022, 0.216)], 
			[Vector3(0.0, -0.087, -0.055), Vector3(0.068, 0.357, 0.046)], 
			[Vector3(0.0, 0.052, -0.003), Vector3(0.654, 0.453, 0.03)], 
			[Vector3(0.0, 0.043, -0.026), Vector3(0.37, 0.277, 0.018)]]}, 
	"armor_light": {"name": "轻型防弹衣", "box": Vector3(0.435, 0.448, 0.311), "mass": 2.6, "surface": "armor_soft", 
		"build": "armor", "armor": "armor_light"}, 
	"armor_mid": {"name": "防弹衣", "box": Vector3(0.712, 0.727, 0.364), "mass": 4.8, "surface": "armor_soft", 
		"build": "armor", "armor": "armor_mid"}, 
	"armor_vest": {"name": "战术防弹衣", "box": Vector3(0.459, 0.453, 0.289), "mass": 8.5, "surface": "armor_plate", 
		"build": "armor", "armor": "armor_vest"}, 
	"armor_heavy": {"name": "重型防弹衣", "box": Vector3(0.501, 0.79, 0.327), "mass": 14.0, "surface": "armor_plate", 
		"build": "armor", "armor": "armor_heavy"}, 
	"helmet_nv": {"name": "头戴式双眼夜视仪", "box": Vector3(0.291, 0.187, 0.47), "mass": 0.9, "surface": "armor_soft", 
		"build": "armor", "armor": "helmet_nv"}, 
	"helmet_steel": {"name": "旧式钢盔", "box": Vector3(0.385, 0.252, 0.393), "mass": 1.4, "surface": "metal", 
		"build": "armor", "armor": "helmet_steel"}, 
	"helmet_riot": {"name": "武警头盔", "box": Vector3(0.382, 0.329, 0.358), "mass": 1.5, "surface": "armor_plate", 
		"build": "armor", "armor": "helmet_riot"}, 
	"helmet_riot_visor": {"name": "武警头盔（带面罩）", "box": Vector3(0.379, 0.329, 0.383), "mass": 2.1, "surface": "armor_plate", 
		"build": "armor", "armor": "helmet_riot_visor"}, 
	"helmet_tactical": {"name": "战术头盔", "box": Vector3(0.333, 0.304, 0.315), "mass": 1.4, "surface": "armor_plate", 
		"build": "armor", "armor": "helmet_tactical"}, 
	"helmet_heavy": {"name": "重型头盔", "box": Vector3(0.388, 0.367, 0.387), "mass": 3.4, "surface": "metal", 
		"build": "armor", "armor": "helmet_heavy"}, 
	"sentry": {"name": "炮台", "mass": 110.0, "surface": "metal", "build": "turret", "parts": TurretModel.BASE_PARTS}, 
	"gunbench": {"name": "改装台", "mass": 120.0, "surface": "wood", "build": "gunbench", "parts": GunBenchModel.PARTS}, 
	"rack": {"name": "分尸器", "mass": 1600.0, "surface": "metal", "build": "rack", "shapes": PropRack.SHAPES}, 
	"guillotine": {"name": "砍头器", "mass": 900.0, "surface": "wood", "build": "guillotine", "shapes": PropGuillotine.SHAPES}, 
	"shredder": {"name": "粉碎器", "mass": 600.0, "surface": "metal", "build": "shredder", "shapes": PropShredder.SHAPES}, 
	"maw": {"name": "巨口怪", "mass": 900.0, "build": "maw", "shapes": PropMaw.SHAPES}, 
	"sentry_head": {"name": "炮台残骸", "mass": 35.0, "surface": "metal", "build": "turret_head", 
		"parts": TurretModel.HEAD_SHAPES}, 
}
const MATTE =  0.82
const SETTLE =  1.0
const BLOOD_FILM =  ["crate", "board", "table", "monitor", "smallmed", "medmed", "plank"]

static var KINDS =  BUILTIN.duplicate(true)
static var _meshes =  {}
static var _splits =  {}
static var _boxes =  {}
static var _hulls =  {}
static var _dressed =  {}

var kind =  ""
var hp =  INF
var max_hp =  INF
var _blast: ExplosionDef
var _own_blast =  false
var _fuse_range =  Vector2.ZERO
var _impact =  INF
var _fuse =  -1.0
var _fuse_by: Array = []
var _age =  0.0


static func type_of(id: String) -> String:
	return str((KINDS.get(id, {}) as Dictionary).get("type", id))


static func create(id: String) -> MapProp:
	if not KINDS.has(id):
		return null
	var p: MapProp
	var t =  type_of(id)
	match t:
		"monitor":
			p = PropMonitor.new()
		"lamp":
			p = PropLamp.new()
		"tv":
			p = PropTV.new()
		"board":
			p = PropBoard.new()
		"camera":
			p = PropCamera.new()
		PropSpawnPad.KIND:
			p = PropSpawnPad.new()
		PropHeadLamp.KIND:
			p = PropHeadLamp.new()
		PropTurret.KIND:
			p = PropTurret.new()
		PropGunBench.KIND:
			p = PropGunBench.new()
		PropRack.KIND:
			p = PropRack.new()
		PropGuillotine.KIND:
			p = PropGuillotine.new()
		PropShredder.KIND:
			p = PropShredder.new()
		PropSawCutter.KIND:
			p = PropSawCutter.new()
		PropMaw.KIND:
			p = PropMaw.new()
		_ when ArmorKit.has(t) or t == "armor" or (ArmorKit.has(str((KINDS[id] as Dictionary).get("armor", ""))) and t == id):
			p = PropArmor.new()
		_:
			if Inventory.pickable(id):
				p = PropItem.new()
			elif Ammo.box_kind(id) != "":
				p = PropAmmo.new()
			else:
				p = MapProp.new()
	p._setup(id)
	return p


static func blood_film(id: String) -> bool:
	var k: Dictionary = KINDS.get(id, {})
	if k.has("blood_film"):
		return bool(k.blood_film)
	return id in BLOOD_FILM or type_of(id) in BLOOD_FILM


static func display_name(id: String) -> String:
	if not KINDS.has(id):
		return id
	var k: Dictionary = KINDS[id]
	if k.has("mod_name"):
		return ModContent.text(k.mod_name)
	return Lang.t(str(k.get("name", id)))


static func use_mods(defs: Dictionary) -> void :
	KINDS = BUILTIN.duplicate(true)
	for id: String in defs:
		KINDS[id] = defs[id]
	_meshes.clear()
	_splits.clear()
	_boxes.clear()
	_hulls.clear()
	_dressed.clear()
	for id: String in defs:
		var k: Dictionary = KINDS[id]
		if not k.has("box") and not k.has("drum") and not k.has("ball") and not k.has("parts") and not k.has("shapes"):
			k.box = mesh_of(id).get_aabb().size


static func material_of(id: String) -> String:
	return PhysMat.SURFACE.get(str((KINDS.get(id, {}) as Dictionary).get("surface", "")), "")


static func friction_of(id: String) -> float:
	var key =  material_of(id)
	return PhysMat.friction(key) if key != "" else 1.0


func _setup(id: String) -> void :
	kind = id
	add_to_group(ModWorld.PROPS)
	if ModWorld.prop_kinds.has(id):
		ModWorld.prop_born.call_deferred(self)
	var k: Dictionary = KINDS[id]
	name = id.capitalize()
	mass = float(k.mass)
	hp = float(k.get("hp", INF))
	max_hp = hp
	if k.has("blast"):
		_blast = Blasts.def(str(k.blast))
		_fuse_range = k.fuse
		_impact = float(k.impact)
		contact_monitor = true
		max_contacts_reported = maxi(max_contacts_reported, 8)
	set_meta("surface", k.get("surface", SurfaceFX.DEFAULT))
	var mat_key =  material_of(id)
	if mat_key != "":
		PhysMat.tag(self, mat_key)
		physics_material_override = PhysMat.physics(mat_key)
	if k.has("shell"):
		set_meta(PhysMat.SHELL_META, float(k.shell))
	continuous_cd = bool(k.get("ccd", false))
	sleeping = true
	if k.has("parts"):
		var span =  AABB()
		for i in (k.parts as Array).size():
			var part: Array = k.parts[i]
			var pcs =  CollisionShape3D.new()
			var pbox =  BoxShape3D.new()
			pbox.size = part[1]
			pcs.shape = pbox
			pcs.position = part[0]
			add_child(pcs)
			var b =  AABB((part[0] as Vector3) - (part[1] as Vector3) * 0.5, part[1])
			span = b if i == 0 else span.merge(b)
		var pcol =  WorldBuilder.add_particle_collider(self, k.box if k.has("box") else span.size)
		if not k.has("box"):
			pcol.position = span.get_center()
		_add_body(k)
		return
	if k.has("collide"):
		var hcs =  CollisionShape3D.new()
		hcs.shape = hull_of(kind)
		add_child(hcs)
		if str(k.collide) == "mesh":
			freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			freeze = true
		var hb =  mesh_of(kind).get_aabb()
		WorldBuilder.add_particle_collider(self, hb.size).position = hb.get_center()
		var hmi =  MeshInstance3D.new()
		hmi.mesh = _body_mesh()
		add_child(hmi)
		return
	if k.has("shapes"):
		var all =  AABB()
		for i in (k.shapes as Array).size():
			var sh: Dictionary = k.shapes[i]
			var scs =  CollisionShape3D.new()
			scs.shape = shape_of(sh)
			scs.position = sh.get("at", Vector3.ZERO)
			scs.rotation_degrees = sh.get("rot", Vector3.ZERO)
			add_child(scs)
			var sb =  scs.transform * scs.shape.get_debug_mesh().get_aabb()
			all = sb if i == 0 else all.merge(sb)
		WorldBuilder.add_particle_collider(self, all.size).position = all.get_center()
		_add_body(k)
		return
	var cs =  CollisionShape3D.new()
	cs.position = k.get("offset", Vector3.ZERO)
	if k.has("box"):
		var box =  BoxShape3D.new()
		box.size = k.box
		cs.shape = box
		WorldBuilder.add_particle_collider(self, box.size)
	elif k.has("ball"):
		var ball =  SphereShape3D.new()
		ball.radius = float(k.ball)
		cs.shape = ball
		WorldBuilder.add_particle_collider(self, Vector3.ONE * ball.radius * 2.0)
	else:
		var cyl =  CylinderShape3D.new()
		cyl.height = (k.drum as Vector2).x
		cyl.radius = (k.drum as Vector2).y
		cs.shape = cyl
		WorldBuilder.add_particle_collider(self, Vector3(cyl.radius * 2.0, cyl.height, cyl.radius * 2.0))
	add_child(cs)
	_add_body(k)


func _add_body(k: Dictionary) -> void :
	if k.has("mod_model") and get_script() == MapProp:
		var vis =  ModModelAnim.prop_visual(kind)
		if vis != null:
			add_child(vis)
			ModModelAnim.born(self, vis, k.get("anim", []))
			return
	var mi =  MeshInstance3D.new()
	mi.mesh = _body_mesh()
	add_child(mi)


static func shape_of(sh: Dictionary) -> Shape3D:
	if sh.has("hull"):
		var hp =  ConvexPolygonShape3D.new()
		hp.points = PackedVector3Array(sh.hull as Array)
		return hp
	if sh.has("ball"):
		var sp =  SphereShape3D.new()
		sp.radius = float(sh.ball)
		return sp
	if sh.has("drum"):
		var cy =  CylinderShape3D.new()
		cy.height = (sh.drum as Vector2).x
		cy.radius = (sh.drum as Vector2).y
		return cy
	if sh.has("capsule"):
		var cp =  CapsuleShape3D.new()
		cp.height = (sh.capsule as Vector2).x
		cp.radius = (sh.capsule as Vector2).y
		return cp
	var b =  BoxShape3D.new()
	b.size = sh.get("box", Vector3.ONE * 0.5)
	return b


func _body_mesh() -> ArrayMesh:

	return mesh_of(kind)


func _layer(mesh: Mesh) -> MeshInstance3D:
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	return mi


func _paint(mi: MeshInstance3D, m: Material) -> void :
	if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, m)


static func split(id: String, roles: Dictionary) -> Dictionary:
	if _splits.has(id):
		return _splits[id]
	var names =  {"": true}
	for r in roles.values():
		names[str(r)] = true
	var out =  {}
	for role in names:
		out["body" if role == "" else role] = _merged(id, func(m: Material) -> bool:
			return str(roles.get(m.resource_name if m != null else "", "")) == role)
	_splits[id] = out
	return out


static func part_box(id: String, mats: Array) -> AABB:
	var key =  "%s|%s" % [id, ",".join(mats)]
	if not _boxes.has(key):
		_boxes[key] = _merged(id, func(m: Material) -> bool: return m != null and mats.has(m.resource_name)).get_aabb()
	return _boxes[key]


func restore(xf: Transform3D) -> void :
	hp = max_hp
	_fuse = -1.0
	_age = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = xf
	set_physics_process(hp != INF)
	sleeping = true


func set_blast(def: ExplosionDef, life: float, fuse: float, impact: bool) -> void :
	if _blast == null:
		return
	_blast = def
	_own_blast = true
	max_hp = life
	hp = life
	var mid =  (_fuse_range.x + _fuse_range.y) * 0.5
	_fuse_range = _fuse_range * (fuse / mid) if mid > 0.0 else Vector2(fuse, fuse)
	_impact = float((KINDS[kind] as Dictionary).impact) if impact else INF


func take_hit(point: Vector3, dir: Vector3, impulse: float) -> void :
	if has_meta("net_replica"):
		return
	apply_impulse(dir * impulse, point - global_position)
	_damage(ModWorld.prop_damage(self, impulse, point, "hit") if ModWorld.prop_kinds.has(kind) else impulse)


func take_explosion(ex: Explosion) -> void :
	if has_meta("net_replica") or not ex.claim(self):
		return
	ex.throw_body(self)
	var dmg =  ex.damage(global_position, float(ex.cover(self).k))
	_damage(ModWorld.prop_damage(self, dmg, global_position, "blast") if ModWorld.prop_kinds.has(kind) else dmg)


func _damage(amount: float) -> void :
	if hp == INF or _fuse >= 0.0:
		return
	hp -= amount
	if hp <= 0.0:
		_fuse = randf_range(_fuse_range.x, _fuse_range.y)
		if AchCredit.by != null:
			_fuse_by = [AchCredit.id(), AchCredit.shot, AchCredit.gun]


func _physics_process(dt: float) -> void :
	if hp == INF:
		set_physics_process(false)
		return
	_age += dt
	if _fuse >= 0.0:
		_fuse -= dt
		if _fuse < 0.0:
			var credit_was =  AchCredit.keep(int(_fuse_by[0]), int(_fuse_by[1]), global_position, bool(_fuse_by[2]))\
			if not _fuse_by.is_empty() else AchCredit.push(null)
			Explosion.detonate(self, global_position, _blast if _own_blast else SpawnTune.blast_now(kind, _blast), null, [get_rid()])
			AchCredit.pop(credit_was)
			queue_free()
		return


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void :
	if _impact == INF or _fuse >= 0.0 or _age <= SETTLE or has_meta("net_replica"):
		return
	var j =  0.0
	for i in state.get_contact_count():
		j += state.get_contact_impulse(i).length()
	if j / maxf(mass, 0.01) > _impact:
		hp = 0.0
		_fuse = randf_range(_fuse_range.x, _fuse_range.y)


static func extent(id: String) -> Vector3:
	return bounds(id).size * 0.5


static func hull_of(id: String) -> Shape3D:
	if _hulls.has(id):
		return _hulls[id]
	var m =  mesh_of(id)
	var sh: Shape3D = m.create_trimesh_shape() if str((KINDS[id] as Dictionary).get("collide", "")) == "mesh" else m.create_convex_shape(true, true)
	if sh == null:
		var b =  BoxShape3D.new()
		b.size = m.get_aabb().size
		sh = b
	_hulls[id] = sh
	return sh


static func bounds(id: String) -> AABB:
	var k: Dictionary = KINDS[id]
	if k.has("collide"):
		return mesh_of(id).get_aabb()
	if k.has("shapes"):
		var all =  AABB()
		for i in (k.shapes as Array).size():
			var sh: Dictionary = k.shapes[i]
			var xf =  Transform3D(Basis.from_euler((sh.get("rot", Vector3.ZERO) as Vector3) * (PI / 180.0)), sh.get("at", Vector3.ZERO))
			var b =  xf * shape_of(sh).get_debug_mesh().get_aabb()
			all = b if i == 0 else all.merge(b)
		return all
	if k.has("parts"):
		var span =  AABB()
		for i in (k.parts as Array).size():
			var part: Array = k.parts[i]
			var pb =  AABB((part[0] as Vector3) - (part[1] as Vector3) * 0.5, part[1])
			span = pb if i == 0 else span.merge(pb)
		return span
	var c: Vector3 = k.get("offset", Vector3.ZERO)
	if k.has("box"):
		return AABB(c - (k.box as Vector3) * 0.5, k.box)
	if k.has("ball"):
		return AABB(c - Vector3.ONE * float(k.ball), Vector3.ONE * float(k.ball) * 2.0)
	var d: Vector2 = k.get("drum", Vector2(0.5, 0.25))
	return AABB(c - Vector3(d.y, d.x * 0.5, d.y), Vector3(d.y * 2.0, d.x, d.y * 2.0))


static func mesh_of(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var k: Dictionary = KINDS[id]
	if k.has("build") and not k.has("mod_model"):
		_meshes[id] = _built(k)
		return _meshes[id]
	_meshes[id] = _merged(id, Callable())
	return _meshes[id]


static func _merged(id: String, pick: Callable) -> ArrayMesh:
	var k: Dictionary = KINDS[id]
	var ps: PackedScene
	var at =  ""
	if k.has("mod_model"):
		ps = ModAssets.scene(str(k.mod_model))
		if ps == null:
			return ArrayMesh.new()
	else:
		ps = load(MODEL_DIR + "%s.gltf" % k.model[0]) as PackedScene
		at = str(k.model[1])
	var scene =  ps.instantiate() as Node3D
	var top: Node3D = scene
	if at.contains("/"):
		top = scene.get_node(at) as Node3D
	elif at != "":
		top = scene.find_child(at, true, false) as Node3D
	var parts: Array = []
	for n in ([top] if top is MeshInstance3D else []) + top.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		parts.append([mi, _in_frame(mi, top)])
	var place =  fit(k, rest_box(top))
	var groups =  {}
	var looks =  {}
	for e in parts:
		var mi: MeshInstance3D = e[0]
		var xf: Transform3D = place * (e[1] as Transform3D)
		for i in mi.mesh.get_surface_count():
			var mat =  mi.get_active_material(i)
			if pick.is_valid() and not bool(pick.call(mat)):
				continue
			if not groups.has(mat):
				groups[mat] = MeshBatch.new()
				looks[mat] = _look(mat)
			(groups[mat] as MeshBatch).add_arrays(mi.mesh.surface_get_arrays(i), xf, Vector3.ONE)
	var mesh =  ArrayMesh.new()
	for mat in groups:
		(groups[mat] as MeshBatch).commit(mesh, looks[mat])
	scene.free()
	return mesh


static func rest_box(top: Node3D) -> AABB:
	var box =  AABB()
	var first =  true
	for n in ([top] if top is MeshInstance3D else []) + top.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		var b =  _in_frame(mi, top) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func fit(k: Dictionary, box: AABB) -> Transform3D:
	var s =  float(k.get("scale", 1.0))
	if k.has("size"):
		s = float(k.size) / maxf(box.size[box.get_longest_axis_index()], 0.0001)
	return Transform3D(Basis.from_scale(Vector3.ONE * s), - box.get_center() * s)


static func dress(model: Node, id: String) -> void :
	var looks: Dictionary = _dressed.get(id, {})
	_dressed[id] = looks
	for n in ([model] if model is MeshInstance3D else []) + model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat =  mi.get_active_material(i)
			if mat == null:
				continue
			if not looks.has(mat):
				looks[mat] = _look(mat)
			mi.set_surface_override_material(i, looks[mat])


static func _look(mat: Material) -> Material:
	var sm =  mat as StandardMaterial3D
	if sm == null:
		return mat
	var m =  sm.duplicate() as StandardMaterial3D
	if m.roughness < 0.05:
		m.roughness = MATTE
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _in_frame(node: Node3D, top: Node3D) -> Transform3D:
	var xf =  Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != top:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


static func _built(k: Dictionary) -> ArrayMesh:
	if str(k.build) == "armor":
		return ArmorKit.prop_mesh(str(k.armor))
	if str(k.build) == "turret":
		return TurretModel.base_mesh()
	if str(k.build) == "turret_head":
		return TurretModel.wreck_mesh()
	if str(k.build) == "gunbench":
		return GunBenchModel.mesh()
	match str(k.build):
		PropRack.KIND:
			return PropRack.still()
		PropGuillotine.KIND:
			return PropGuillotine.still()
		PropShredder.KIND:
			return PropShredder.still()
		PropSawCutter.KIND:
			return PropSawCutter.still()
		PropMaw.KIND:
			return MawRig.mesh()
	var size: Vector3 = k.box
	var parts: Array = []
	match str(k.build):
		"board":
			parts.append([MapTextures.plain(k.color, 0.9), Vector3.ZERO, size])
			var paper =  MapTextures.plain(Color("f2e8d2"), 0.95)
			var face =  Vector3(size.x * 0.93, size.y * 0.87, 0.004)
			for sz in [-1.0, 1.0]:
				parts.append([paper, Vector3(0.0, 0.0, sz * (size.z * 0.5 + 0.002)), face])
	var groups =  {}
	for p in parts:
		var mat: Material = p[0]
		if not groups.has(mat):
			groups[mat] = MeshBatch.new()
		var sz: Vector3 = p[2]
		(groups[mat] as MeshBatch).add_box(Transform3D(Basis.IDENTITY, p[1]), sz, 
			Vector2(maxf(1.0, sz.x / 0.6), maxf(1.0, maxf(sz.y, sz.z) / 0.6)))
	var mesh =  ArrayMesh.new()
	for mat in groups:
		(groups[mat] as MeshBatch).commit(mesh, mat)
	return mesh
