class_name ZombieMotion
extends RefCounted

const RUN_SEEN =  1.6
const KNEEL_BLEND =  0.45


static func runs(n: Npc) -> bool:
	return n.profile != null and n.profile.zombie


static func clips(a: Dictionary) -> Dictionary:
	var stage =  clampi(maxi(1, ZombieLook.stage_of(a)), 1, 3)
	var side =  "l" if (int(a.get("zseed", 0)) & 1) == 0 else "r"
	var walk =  ("zombie_shuffle_" if stage >= 3 else "zombie_walk_") + side
	return {"stand": "zombie_idle_" + side, "walk": walk, "walk_fast": "zombie_lurch_" + side, "run": "zombie_run", 
		"jog": "zombie_lope", Npc.SQUAT_CLIP: "zombie_kneel", "prone_crawl": "zombie_crawl", "prone_static": "zombie_prone"}
