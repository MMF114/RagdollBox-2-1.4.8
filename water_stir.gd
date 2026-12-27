class_name WaterStir
extends Node

enum At{ABOVE, SURFACE, UNDER}

const META =  "water_stir"
const BAND =  0.2
const HYST =  0.04
const ENTRY_MIN =  0.23
const MERGE_R =  1.32
const MERGE_T =  0.41
const MERGE_SELF =  0.6
const WAKE_MIN =  0.88
const WAKE_K =  0.12
const WAKE_GAP =  0.27
const SLAB_DOWN =  1.8
const SLAB_UP =  1.4
const FORGET =  1.0
const TELEPORT =  3.0
const SPEED_CAP =  40.0
const PAWN_MASS =  80.0
const OTHER_MASS =  10.0
const SIZE_K =  0.012
const EVERY =  2

static var force =  false
static var log_events =  false

var events =  0
var wakes =  0
var last_us =  0
var peak_us =  0
var _seen =  {}
var _wake_at =  {}
var _recent: Array = []
var _clock =  0.0
var _tick =  0
var _areas =  {}
var _inside =  {}


static func ensure(n: Node) -> WaterStir:
	var tree =  n.get_tree()
	if tree == null:
		return null
	var scene: Node = tree.current_scene if tree.current_scene != null else tree.root
	if scene.has_meta(META):
		var found = scene.get_meta(META)
		if is_instance_valid(found):
			return found as WaterStir
	var ws =  WaterStir.new()
	ws.name = "WaterStir"
	scene.set_meta(META, ws)
	scene.add_child.call_deferred(ws)
	return ws


func _ready() -> void :
	if DisplayServer.get_name() == "headless" and not force:
		set_physics_process(false)


func _physics_process(dt: float) -> void :
	if Waters.bodies.is_empty() or dt <= 0.0:
		return
	_clock += dt
	_tick += 1
	if _tick % EVERY != 0:
		return
	dt *= EVERY
	var t0 =  Time.get_ticks_usec()
	var wake: Dictionary = {}
	for w in Waters.bodies:
		if is_instance_valid(w) and w.is_inside_tree():
			_watch(w)
			_scan(w, dt, wake)
	for key in wake:
		var c: Array = wake[key]
		if _clock - float(_wake_at.get(key, -1.0)) < WAKE_GAP or WaterSim.covers(c[0]):
			continue
		_wake_at[key] = _clock
		(c[0] as WaterBody).ripple(c[1], clampf(WAKE_K * float(c[2]), 0.0, 1.0))
		wakes += 1
	if int(_clock * 4.0) != int((_clock - dt) * 4.0):
		_prune()
	last_us = Time.get_ticks_usec() - t0
	peak_us = maxi(peak_us, last_us)


func _watch(w: WaterBody) -> void :
	var wid =  w.get_instance_id()
	if _areas.has(wid) and is_instance_valid(_areas[wid]):
		return
	var area =  Area3D.new()
	area.name = "StirArea"
	area.monitorable = false
	area.collision_layer = 0
	area.collision_mask = 4294967295
	var cs =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = Vector3(w.size.x, SLAB_DOWN + SLAB_UP, w.size.y)
	cs.shape = box
	area.add_child(cs)
	w.add_child(area)
	area.global_position = Vector3(w.global_position.x, w.surface_y() + (SLAB_UP - SLAB_DOWN) * 0.5, w.global_position.z)
	_inside[wid] = {}
	area.body_entered.connect(_on_enter.bind(wid))
	area.body_exited.connect(_on_exit.bind(wid))
	_areas[wid] = area


func near(w: WaterBody) -> Dictionary:
	return _inside.get(w.get_instance_id(), {})


func _on_enter(body: Node3D, wid: int) -> void :
	if body is StaticBody3D or not (body is CollisionObject3D):
		return
	(_inside[wid] as Dictionary)[body.get_instance_id()] = true


func _on_exit(body: Node3D, wid: int) -> void :
	if _inside.has(wid):
		(_inside[wid] as Dictionary).erase(body.get_instance_id())


func _scan(w: WaterBody, dt: float, wake: Dictionary) -> void :
	var s =  w.surface_y()
	var inside: Dictionary = _inside.get(w.get_instance_id(), {})
	for id: int in inside.keys():
		var co =  instance_from_id(id) as CollisionObject3D
		if co == null or not is_instance_valid(co) or not co.is_inside_tree():
			inside.erase(id)
			continue
		if _pawn_hitbox(co):
			continue
		var bb =  _body_box(co)
		if bb.size == Vector3.ZERO:
			continue
		var c =  bb.get_center()
		if not w.covers(c):
			continue
		var r: Dictionary = _seen.get(id, {})
		var v =  Vector3.ZERO
		var rb =  co as RigidBody3D
		if rb != null and not rb.freeze:
			v = rb.linear_velocity
		elif not r.is_empty() and r.w == w:
			var d =  c - (r.pos as Vector3)
			if d.length() < TELEPORT:
				v = (r.v as Vector3).lerp(d / dt, 0.5)
		v = v.limit_length(SPEED_CAP)
		var was: int = r.at if not r.is_empty() and r.w == w else -1
		var now =  _state(bb.position.y, bb.end.y, s, was)
		if was >= 0 and now != was:
			_cross(co, w, Vector3(c.x, s, c.z), v, was, now)
		if r.is_empty():
			_seen[id] = {"w": w, "at": now, "pos": c, "v": v, "t": _clock}
		else:
			r.w = w
			r.at = now
			r.pos = c
			r.v = v
			r.t = _clock
		if now == At.SURFACE:
			var hv =  Vector2(v.x, v.z).length()
			if hv >= WAKE_MIN:
				var key =  _key(co)
				var best: Array = wake.get(key, [])
				if best.is_empty() or hv > float(best[2]):
					wake[key] = [w, Vector3(c.x, s, c.z), hv]


static func _state(bottom: float, top: float, s: float, was: int) -> int:
	var above_line =  s if was == At.ABOVE else s + HYST
	if bottom > above_line:
		return At.ABOVE
	var under_line =  s - BAND + (HYST if was == At.UNDER else 0.0)
	if top < under_line:
		return At.UNDER
	return At.SURFACE


func _cross(co: CollisionObject3D, w: WaterBody, at: Vector3, v: Vector3, was: int, now: int) -> void :
	var speed =  v.length()
	if speed < ENTRY_MIN:
		return
	var key =  _key(co)
	var down =  now > was
	for e in _recent:
		var p: Vector3 = e[0]
		var age =  _clock - float(e[1])
		if age < MERGE_T and Vector2(p.x - at.x, p.z - at.z).length() < MERGE_R:
			return
		if age < MERGE_SELF and int(e[2]) == key and bool(e[3]) == down:
			return
	_recent.append([at, _clock, key, down])
	events += 1
	var k =  clampf(sqrt(_mass(co)) * _body_speed(co, speed) * SIZE_K, 0.05, 2.0)
	var kind =  WaterFX.Kind.BODY if down else WaterFX.Kind.EXIT
	if log_events:
		print("stir %s %s %s v=%.1f k=%.2f at=%s by %s" % ["in" if down else "out", At.keys()[was], At.keys()[now], speed, k, at, co.name])
	WaterFX.splash_at(w, at, k, v, kind)


func _prune() -> void :
	for id in _seen.keys():
		if _clock - float(_seen[id].t) > FORGET:
			_seen.erase(id)
	for key in _wake_at.keys():
		if _clock - float(_wake_at[key]) > FORGET:
			_wake_at.erase(key)
	var keep: Array = []
	for e in _recent:
		if _clock - float(e[1]) < MERGE_SELF:
			keep.append(e)
	_recent = keep


static func _body_box(co: CollisionObject3D) -> AABB:
	var out =  AABB()
	var any =  false
	for owner_id in co.get_shape_owners():
		if co.is_shape_owner_disabled(owner_id):
			continue
		for k in co.shape_owner_get_shape_count(owner_id):
			var bb =  WaterBody._shape_box(co, co.shape_owner_get_shape_index(owner_id, k))
			if bb.size == Vector3.ZERO:
				continue
			out = out.merge(bb) if any else bb
			any = true
	return out


static func _pawn_hitbox(co: CollisionObject3D) -> bool:
	var part =  co as DollPart
	if part == null or not part.freeze:
		return false
	var p =  _owner(part) as Player
	return p != null and p._shape != null and not p._shape.disabled


static func _owner(co: Node) -> Node3D:
	var n: Node = co
	if co is DollPart and (co as DollPart).ragdoll != null:
		n = (co as DollPart).ragdoll
	for i in 6:
		if n == null:
			return null
		if n is Player or n is TrainingDummy:
			return n as Node3D
		n = n.get_parent()
	return null


static func _key(co: Node) -> int:
	var o =  _owner(co)
	if o != null:
		return o.get_instance_id()
	if co is DollPart and (co as DollPart).ragdoll != null:
		return (co as DollPart).ragdoll.get_instance_id()
	return co.get_instance_id()


static func _body_speed(co: CollisionObject3D, speed: float) -> float:
	var part =  co as DollPart
	if part == null or not part.freeze:
		return speed
	var o =  _owner(co)
	var bv =  Bodies.velocity(o).length() if o != null else 0.0
	return bv if bv > 0.05 else speed * 0.5


static func _mass(co: CollisionObject3D) -> float:
	var part =  co as DollPart
	if part != null and part.ragdoll != null:
		return maxf(part.mass, part.ragdoll.mass_total)
	if co is RigidBody3D:
		return (co as RigidBody3D).mass
	if co is CharacterBody3D:
		return PAWN_MASS
	return OTHER_MASS
