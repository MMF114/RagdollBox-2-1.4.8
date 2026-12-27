class_name FpsRules
extends RefCounted

const SLOW_K =  0.3
const SLOW_FRAMES =  30
const ZOMBIE_RESPAWN =  4.0
const ZOMBIE_SPEED =  1.05
const MOTHER_SPEED =  1.1

static var on =  false
static var balance =  true
static var infection =  false
static var _slow =  {}
static var hits =  0


static func sync() -> void :
	var want =  Match.fps_room()
	if want != on:
		_apply(want)
	_infection(want and Match.infection())


static func release() -> void :
	if on:
		_apply(false)
	_infection(false)


static func _apply(want: bool) -> void :
	on = want
	GameSettings.hold_gore(want)
	RagdollController.steady = want
	DollBleeding.quick_death = want
	BloodFX.mist_only = want


static func _infection(want: bool) -> void :
	if want == infection:
		return
	infection = want
	_slow.clear()


static func shot(part: DollPart) -> void :
	if not infection or not balance or part == null:
		return
	var who =  NpcEvents.victim_of(part)
	if who == null or not Bodies.zombie(who):
		return
	hits += 1
	_slow[who.get_instance_id()] = Engine.get_physics_frames() + SLOW_FRAMES
	if _slow.size() > 64:
		var now =  Engine.get_physics_frames()
		for id in _slow.keys():
			if int(_slow[id]) < now:
				_slow.erase(id)


static func speed_k(body: Object) -> float:
	if body == null or not infection or not balance or not Bodies.zombie(body as Node):
		return 1.0
	var k =  ZOMBIE_SPEED * (MOTHER_SPEED if mother(body) else 1.0)
	if not _slow.is_empty() and int(_slow.get(body.get_instance_id(), 0)) >= Engine.get_physics_frames():
		k *= SLOW_K
	return k


static func mother(body: Object) -> bool:
	var id =  Match.side(body)
	return id != 0 and Match.zeros.has(id)
