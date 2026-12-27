


class_name PhysMat
extends RefCounted

const META =  "phys"
const SHELL_META =  "shell"
const DEFAULT =  "concrete"

const TABLE =  {
	"concrete": {"friction": 0.9, "density": 2300.0, "shell": 0.0, "pen": 310.0}, 
	"stone": {"friction": 0.9, "density": 2600.0, "shell": 0.0, "pen": 310.0}, 
	"tile": {"friction": 0.9, "density": 2300.0, "shell": 0.0, "pen": 310.0}, 
	"asphalt": {"friction": 0.9, "density": 2300.0, "shell": 0.0, "pen": 310.0}, 
	"brick": {"friction": 0.9, "density": 1900.0, "shell": 0.0, "pen": 942.0}, 
	"cmu": {"friction": 0.9, "density": 1100.0, "shell": 0.0, "pen": 1233.0}, 
	"soil": {"friction": 0.9, "density": 1600.0, "shell": 0.0, "pen": 771.0}, 
	"plaster": {"friction": 0.9, "density": 700.0, "shell": 0.0127, "pen": 3365.0}, 
	"wood": {"friction": 0.62, "density": 450.0, "shell": 0.0, "pen": 3365.0}, 
	"metal": {"friction": 0.42, "density": 7850.0, "shell": 0.0012, "pen": 64.1}, 
	"glass": {"friction": 0.4, "density": 2500.0, "shell": 0.0, "pen": 606.0}, 
	"fabric": {"friction": 0.9, "density": 50.0, "shell": 0.0, "pen": 30285.0}, 
	"cardboard": {"friction": 0.5, "density": 150.0, "shell": 0.0, "pen": 10095.0}, 
	"flesh": {"friction": 0.8, "density": 985.0, "shell": 0.0, "pen": 3005.0}, 
}

const TEX =  {"plaster": "plaster", "brick": "brick", "stone": "stone", "concrete": "concrete", "cmu": "cmu", 
	"ceiling": "plaster", "tile": "tile", "roof": "brick", "wood": "wood", "fence": "wood", "metal": "metal", 
	"corrugated": "metal", "grass": "soil", "ground": "soil", "dirt": "soil", "sand": "soil", "road": "asphalt", 
	"asphalt": "asphalt", "carpet": "fabric", "fabric": "fabric", "goods": "cardboard", "carton": "cardboard", 
	"bottles": "cardboard"}

const SURFACE =  {"metal": "metal", "wood": "wood", "glass": "glass", "fabric": "fabric", "flesh": "flesh", 
	"armor_plate": "metal", "armor_soft": "fabric"}

const AK_BULLET =  Vector3(0.0079, 715.0, 0.00792)
const PEN_MAX =  100.0

static var _static =  {}


static func for_object(obj: Dictionary) -> String:
	var forced =  str(obj.get("material", ""))
	if TABLE.has(forced):
		return forced
	var surface =  MapTextures.surface_of(obj)
	if SURFACE.has(surface):
		return SURFACE[surface]
	if str(obj.get("surface", "")) == "concrete":
		return "concrete"
	return TEX.get(str(obj.get("tex", "")), DEFAULT)


static func for_surface(surface: String) -> String:
	return SURFACE.get(surface, DEFAULT)


static func of(body: Object) -> String:
	var n =  body as Node
	if n == null:
		return DEFAULT
	if n.has_meta(META):
		var key =  str(n.get_meta(META))
		if TABLE.has(key):
			return key
	if body is DollPart or (body is RigidBody3D and n.get_parent() is Ragdoll):
		return "flesh"
	if n.has_meta("tex") and TEX.has(str(n.get_meta("tex"))):
		return TEX[str(n.get_meta("tex"))]
	if n.has_meta("surface"):
		return for_surface(str(n.get_meta("surface")))
	return DEFAULT


static func row(key: String) -> Dictionary:
	return TABLE.get(key, TABLE[DEFAULT])


static func friction(key: String) -> float:
	return float(row(key).friction)


static func shell(key: String) -> float:
	return float(row(key).shell)


static func shell_of(body: Object) -> float:
	var n =  body as Node
	if n != null and n.has_meta(SHELL_META):
		return float(n.get_meta(SHELL_META))
	return shell(of(body))


static func physics(key: String) -> PhysicsMaterial:
	if _static.has(key):
		return _static[key]
	var m =  PhysicsMaterial.new()
	m.friction = friction(key)
	m.bounce = 0.0
	_static[key] = m
	return m


static func tag(body: Node, key: String) -> void :
	body.set_meta(META, key)


static func mass(key: String, size: Vector3, volume: float) -> float:
	var r =  row(key)
	var s =  float(r.shell)
	var a =  size.abs()
	if s > 0.0 and minf(a.x, minf(a.y, a.z)) > 2.0 * s:
		var area =  2.0 * (a.x * a.y + a.y * a.z + a.z * a.x)
		return minf(area * s, volume) * float(r.density)
	return volume * float(r.density)


static func depth(key: String, s: float) -> float:
	return float(row(key).pen) * s * 0.001


static func sectional_of(bullet: Vector3) -> float:
	var mm =  bullet.z * 1000.0
	return bullet.x * bullet.y / (PI * 0.25 * mm * mm)


static func from_power(power: float) -> float:
	return sectional_of(AK_BULLET) * maxf(power, 0.0)


static func sectional(stats: Dictionary) -> float:
	if stats.has("pen"):
		return clampf(float(stats.pen), 0.0, PEN_MAX) / float(TABLE.metal.pen)
	var b: Variant = stats.get("bullet")
	if b is Vector3:
		return sectional_of(b)
	return from_power(float(stats.get("impulse", FPWeapon.RIFLE_IMPULSE)) / FPWeapon.RIFLE_IMPULSE)
