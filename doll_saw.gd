class_name DollSaw
extends RefCounted

const KERF_R =  0.009
const SPRAY =  {
	"packets": 4, "per": 12, "fine_d": Vector2(0.0001, 0.0007), "fine_v": Vector2(4.0, 11.0), "fine_cone": 13.0, 
	"drops": 9, "d": Vector2(0.0008, 0.0038), "v": Vector2(2.5, 7.5), "cone": 11.0, 
	"big": 1, "big_d": Vector2(0.0035, 0.006), "big_v": Vector2(1.5, 3.5), "big_cone": 9.0, 
	"mist": 1, "mist_size": 0.1, "mist_v": 1.6, "look": BloodDrops.BIG, 
}
const CRUMB_EVERY =  3
const CRUMB_SPEED =  2.5
const BONE_COLS =  [Color8(226, 217, 196), Color8(207, 190, 166), Color8(118, 5, 5)]

static var kerf =  false


static func bite(rd: Ragdoll, part: String, id: int, pts: PackedVector3Array, axis: Vector3, bone: bool, bite_seed: int, marks_only: bool) -> void :
	if pts.size() < 2 or rd.limbs == null or not rd.bodies.has(part):
		return
	var body =  rd.body(part)
	var xf =  Transform3D.IDENTITY
	var main =  true
	var fresh =  true
	if rd.limbs.cells != null and not rd.limbs.cells.whole(part):
		var c =  rd.limbs.cells.find(part, id)
		if c == null or c.host == "":
			return
		main = c.host == part
		fresh = false
		for p in pts:
			if c.has(p, -0.001):
				fresh = true
				break
		body = rd.body(c.host)
		xf = c.rel
	if body == null or DollWounds.shielded(body):
		return
	if kerf and main and fresh and GameSettings.gore_live() == 0:
		var g =  DollGore.of(body)
		if g != null:
			g.saw(part, pts, axis, bite_seed)
	if marks_only:
		return
	var fx =  BloodFX.of(rd)
	xf = body.global_transform * xf
	var rng =  RandomNumberGenerator.new()
	rng.seed = bite_seed
	var last =  pts[pts.size() - 1]
	var before =  pts[pts.size() - 2]
	var run =  (last - before).normalized() if last != before else Vector3.UP
	var dir =  (xf.basis * run).normalized()
	var at =  xf * last
	if fx != null and GameSettings.blood_on:
		var resume =  randi()
		seed(bite_seed)
		fx.spray.saw(at, dir, pts[0].distance_to(pts[pts.size() - 1]), body)
		seed(resume)
	if rng.randi() % CRUMB_EVERY == 0 and GoreChunks.allowed() and GameSettings.gore_live() != 2:
		var chunks =  GoreChunks.of(rd)
		if chunks != null:
			chunks.bits("sawbone" if bone else "flesh", BONE_COLS if bone else GoreChunks.FLESH_COLS, at, dir * CRUMB_SPEED, 1, rng)
