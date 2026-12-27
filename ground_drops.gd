class_name GroundDrops
extends Node

enum {CASING, MAG, GRENADE, MED, DEBRIS}

const SWEEP =  0.5
const SHADOW_META =  &"drop_shadow"

static var _lists: Array = [[], [], [], [], []]
static var _clock =  0.0
static var _ticker: GroundDrops

var _t =  0.0


static func own_by(holder: Node) -> bool:
	var p =  holder as Player
	if p == null:
		return false
	if p.role == Player.Role.LOCAL:
		return true
	return Possession.live() and is_instance_valid(Possession.current.npc) and Possession.current.npc.hands == p


static func wanted(kind: int, own: bool) -> bool:
	if not GameSettings.drop_on_for(_key(kind)):
		return false
	return own or GameSettings.drop_others


static func add(kind: int, body: Node3D, own: bool) -> void :
	if body == null:
		return
	for g in _geometry(body):
		g.set_meta(SHADOW_META, g.cast_shadow)
	_style(body)
	(_lists[kind] as Array).append({"body": body, "born": _clock, "own": own})
	_trim(kind)
	if body.is_inside_tree():
		_start(body.get_tree())


static func count() -> int:
	var n =  0
	for list in _lists:
		for e in list:
			if is_instance_valid(e.body):
				n += 1
	return n


static func clear() -> void :
	for kind in _lists.size():
		for e in _lists[kind]:
			if is_instance_valid(e.body):
				(e.body as Node).queue_free()
		_lists[kind] = []


static func apply() -> void :
	for kind in _lists.size():
		var keep: Array = []
		for e in _lists[kind]:
			if not is_instance_valid(e.body):
				continue
			if not wanted(kind, bool(e.own)):
				(e.body as Node).queue_free()
				continue
			_style(e.body as Node3D)
			keep.append(e)
		_lists[kind] = keep
		_trim(kind)
	_sweep()


static func _sweep() -> void :
	for kind in _lists.size():
		var life =  float(GameSettings.drop_life_for(_key(kind)))
		var keep: Array = []
		for e in _lists[kind]:
			if not is_instance_valid(e.body):
				continue
			if life > 0.0 and _clock - float(e.born) >= life:
				(e.body as Node).queue_free()
				continue
			keep.append(e)
		_lists[kind] = keep


static func _trim(kind: int) -> void :
	var cap =  GameSettings.drop_count_for(_key(kind))
	if cap <= 0:
		return
	var list: Array = _lists[kind]
	while list.size() > cap:
		var e: Dictionary = list.pop_front()
		if is_instance_valid(e.body):
			(e.body as Node).queue_free()


static func _style(body: Node3D) -> void :
	var far =  float(GameSettings.drop_range)
	for g in _geometry(body):
		g.visibility_range_end = far
		if GameSettings.drop_shadows:
			g.cast_shadow = g.get_meta(SHADOW_META, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		else:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _geometry(body: Node3D) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	for n in body.find_children("*", "GeometryInstance3D", true, false):
		out.append(n as GeometryInstance3D)
	return out


static func _key(kind: int) -> String:
	var k: String = GameSettings.DROP_KEYS[kind]
	return k


static func _start(tree: SceneTree) -> void :
	if is_instance_valid(_ticker):
		return
	_ticker = GroundDrops.new()
	_ticker.name = "GroundDrops"
	tree.root.add_child.call_deferred(_ticker)


func _process(dt: float) -> void :
	_clock += dt
	_t += dt
	if _t >= SWEEP:
		_t = 0.0
		_sweep()
