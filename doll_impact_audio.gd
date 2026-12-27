



















class_name DollImpactAudio
extends Node



const SOUND =  "body_hit"


const TRUNK =  ["pelvis", "waist", "chestL", "chestU"]

const SILENT =  1.0



const FULL =  4.0

const LIMB_MASS_FULL =  8.5
const LIMB_MIN_DB =  -7.0
const PART_GAP =  0.25
const TRUNK_GAP =  0.15
const LIMB_GAP =  0.07
const LIMB_MASK =  0.1

var ragdoll: Ragdoll

var _v_in: Dictionary = {}
var _part_cool: Dictionary = {}
var _trunk_cool =  0.0
var _limb_cool =  0.0
var _idle_dt =  0.0


var _best_trunk: Array = []
var _best_limb: Array = []



static func attach(r: Ragdoll) -> DollImpactAudio:
	var a =  DollImpactAudio.new()
	a.name = "ImpactAudio"
	a.ragdoll = r
	r.add_child(a)
	return a


func _ready() -> void :
	for part in ragdoll.bodies:
		var b: DollPart = ragdoll.bodies[part]
		b.body_entered.connect(_on_touch.bind(b))
		_part_cool[part] = 0.0


func _physics_process(dt: float) -> void :
	if ragdoll.idle and _best_trunk.is_empty() and _best_limb.is_empty():
		_idle_dt += dt
		return
	dt += _idle_dt
	_idle_dt = 0.0
	_trunk_cool = maxf(0.0, _trunk_cool - dt)
	_limb_cool = maxf(0.0, _limb_cool - dt)
	var core =  ragdoll._core if Native.rag2 else null
	if core != null:
		core.decay(_part_cool, dt)
	else:
		for part in _part_cool:
			_part_cool[part] = maxf(0.0, float(_part_cool[part]) - dt)
	if not _best_trunk.is_empty() and _trunk_cool <= 0.0:
		_trunk_cool = TRUNK_GAP
		_limb_cool = maxf(_limb_cool, LIMB_MASK)
		_play(_best_trunk[0], _best_trunk[1], _best_trunk[2])
	if not _best_limb.is_empty() and _limb_cool <= 0.0:
		_limb_cool = LIMB_GAP
		_play(_best_limb[0], _best_limb[1], _best_limb[2])
	_best_trunk = []
	_best_limb = []
	if ragdoll.asleep:
		return
	if core != null:
		core.store_velocities(_v_in)
		return
	for part in ragdoll.bodies:
		_v_in[part] = (ragdoll.bodies[part] as DollPart).linear_velocity


func _on_touch(other: Node, part: DollPart) -> void :
	var pname =  part.part_name

	if not ragdoll.is_dynamic(pname) or float(_part_cool.get(pname, 0.0)) > 0.0:
		return

	if other is DollPart and (other as DollPart).ragdoll == ragdoll:
		return
	var lost =  ((_v_in.get(pname, Vector3.ZERO) as Vector3) - part.linear_velocity).length()
	if lost < SILENT:
		return
	if pname in TRUNK:
		if _best_trunk.is_empty() or lost > float(_best_trunk[1]):
			_best_trunk = [pname, lost, part.global_position]
	elif _best_limb.is_empty() or lost > float(_best_limb[1]):
		_best_limb = [pname, lost, part.global_position]


func _play(part: String, lost: float, at: Vector3) -> void :
	_part_cool[part] = PART_GAP
	var trunk =  part in TRUNK
	var db =  linear_to_db(clampf(lost / FULL, 0.0, 1.0))
	if not trunk:
		var m: float = (ragdoll.bodies[part] as DollPart).mass
		db += lerpf(LIMB_MIN_DB, 0.0, clampf(m / LIMB_MASS_FULL, 0.0, 1.0))
	Sfx.play_point(self, at, SOUND, db, "body")
	NetItems.sound(ragdoll, at, SOUND, db, "body")
