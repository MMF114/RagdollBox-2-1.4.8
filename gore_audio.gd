









class_name GoreAudio
extends RefCounted


const FLESH_DB =  Vector2(-9.0, 0.0)

const BONE_DB =  Vector2(-4.0, 0.0)

const CHUNK_DB =  Vector2(-5.0, -1.0)


const BLAST_DB =  Vector2(-8.0, 0.0)
const BLAST_MIN =  0.3

const SPURT_DB =  Vector2(-9.0, 0.0)

const GAP =  0.04
const RIP_DB =  2.0
const SNAP_DB =  1.0
const BURST_DB =  3.0
const GIVE_DB =  0.0
const SLOW_DB =  Vector2(-8.0, 1.0)
const SLOW_GAP =  Vector2(0.32, 0.5)

static var _pick =  RandomNumberGenerator.new()
static var _slow_at =  {}




static func bullet(part: DollPart, pos: Vector3, power: float, bone: bool, exits: bool, 
		exit_pos: Vector3) -> void :
	var k =  clampf(power / BloodSpray.RIFLE_POWER, 0.0, 1.0)
	if Sfx.spaced("gore_bullet_flesh", GAP):
		Sfx.play_point(part, pos, "gore_bullet_flesh", lerpf(FLESH_DB.x, FLESH_DB.y, k), "gore")
	var kp =  clampf(inverse_lerp(BloodSpray.PISTOL_POWER, BloodSpray.RIFLE_POWER, power), 0.0, 1.0)
	if bone and Sfx.spaced("gore_bone", GAP):
		Sfx.play_point(part, pos, "gore_bone", lerpf(BONE_DB.x, BONE_DB.y, kp), "gore")
	if exits and Sfx.spaced("gore_chunk", GAP):
		Sfx.play_point(part, exit_pos, "gore_chunk", lerpf(CHUNK_DB.x, CHUNK_DB.y, kp), "gore")


static func bolt(part: DollPart, pos: Vector3, power: float) -> void :
	if part == null:
		return
	var k =  clampf(power, 0.0, 1.0)
	if Sfx.spaced("bolt_flesh", GAP):
		Sfx.play_point(part, pos, "bolt_flesh", lerpf(-8.0, 0.0, k), "gore", randf_range(0.95, 1.05))
	var bleeding =  DollBleeding.of(part)
	if bleeding != null and DollAnatomy.has(bleeding.last_track, DollAnatomy.BONE) and Sfx.spaced("gore_bone", GAP):
		Sfx.play_point(part, pos, "gore_bone", lerpf(-9.0, -3.0, k), "gore")



static func blast(part: DollPart, pos: Vector3, strength: float) -> void :
	if strength < BLAST_MIN or not Sfx.spaced("gore_chunk", GAP):
		return
	var k =  clampf(inverse_lerp(BLAST_MIN, 1.0, strength), 0.0, 1.0)
	Sfx.play_point(part, pos, "gore_chunk", lerpf(BLAST_DB.x, BLAST_DB.y, k), "gore")


static func limb(part: DollPart, pos: Vector3, destroyed: bool, torn =  false) -> void :
	if part == null:
		return
	if torn:
		Sfx.play_point(part, pos, "gore_rip", RIP_DB, "gore")
		Sfx.play_point(part, pos, "gore_snap", SNAP_DB, "gore")
		return
	if destroyed:
		Sfx.play_point(part, pos, "gore_burst", BURST_DB, "gore")
		Sfx.play_point(part, pos, "gore_snap", SNAP_DB - 2.0, "gore")
		return
	Sfx.play_point(part, pos, "gore_bone", 2.0, "gore")
	Sfx.play_point(part, pos, "gore_chunk", 1.0, "gore")


static func give(part: DollPart, pos: Vector3) -> void :
	if part == null:
		return
	Sfx.play_point(part, pos, "gore_snap", SNAP_DB - 3.0, "gore")
	Sfx.play_point(part, pos, "gore_squelch", GIVE_DB, "gore")


static func tearing(part: DollPart, pos: Vector3, k: float) -> void :
	if part == null:
		return
	var id =  part.get_instance_id()
	var now =  Sfx.clock()
	if now < float(_slow_at.get(id, -1.0)):
		return
	if _slow_at.size() > 64:
		_slow_at.clear()
	_slow_at[id] = now + _pick.randf_range(SLOW_GAP.x, SLOW_GAP.y)
	var db =  lerpf(SLOW_DB.x, SLOW_DB.y, clampf(k, 0.0, 1.0))
	Sfx.play_point(part, pos, "gore_rip_slow", db, "gore")
	NetItems.sound_at(pos, "gore_rip_slow", db, "gore")




static func spurt(part: Node3D, pos: Vector3, arterial: float) -> void :
	var k =  clampf(inverse_lerp(0.3, 0.9, arterial), 0.0, 1.0)
	Sfx.play_point(part, pos, "blood_spurt", lerpf(SPURT_DB.x, SPURT_DB.y, k), "gore")
