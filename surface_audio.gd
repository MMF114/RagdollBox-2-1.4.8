class_name SurfaceAudio
extends RefCounted

const BULLET_DB =  Vector2(-10.0, 0.0)
const GAP =  0.03
const SURFACES =  ["concrete", "metal", "wood", "glass", "fabric"]
const RECORDED =  ["concrete", "metal", "wood"]
const BULLET_SURFACES =  ["wood"]
const GLASS_DB =  -6.0
const NONE =  "none"
const NONE_CODE =  15


static func bullet(from: Node, pos: Vector3, surface: String, power: float) -> void :
	var k =  clampf(power / BloodSpray.RIFLE_POWER, 0.0, 1.0)
	if MapSounds.has_guns() and MapSounds.trigger_at(from, pos, "gun", lerpf(BULLET_DB.x, BULLET_DB.y, k)):
		return
	if surface == "glass":
		if Sfx.spaced("veh_glass_crack", GAP):
			Sfx.play_point(from, pos, "veh_glass_crack", lerpf(BULLET_DB.x, BULLET_DB.y, k) + GLASS_DB, "hit", randf_range(0.95, 1.15))
		return
	if not surface in BULLET_SURFACES:
		return
	var id =  "impact_bullet_" + surface
	if not Sfx.spaced(id, GAP):
		return
	Sfx.play_point(from, pos, id, lerpf(BULLET_DB.x, BULLET_DB.y, k), "hit")


static func melee_key(surface: String) -> String:
	if surface == "flesh":
		return "hit_flesh"
	return "hit_" + (surface if surface in RECORDED else SurfaceFX.DEFAULT)


static func code_of(surface: String) -> int:
	if surface == NONE:
		return NONE_CODE
	return 1 if surface == "flesh" else SURFACES.find(surface) + 2


static func surface_of(code: int) -> String:
	if code == NONE_CODE:
		return NONE
	if code == 1:
		return "flesh"
	var i =  code - 2
	return SURFACES[i] if i >= 0 and i < SURFACES.size() else SurfaceFX.DEFAULT
