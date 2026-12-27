class_name NpcProfile
extends RefCounted

enum Faction{NONE, CIVIL, MILITIA, POLICE, GANG, ZOMBIE}

const SPREAD =  0.2
const STRENGTH_SPREAD =  0.15
const DEFAULT =  "civilian"
const ORDER =  ["civilian", "civilian2", "armed", "militia", "police", "thug", "villain", "militant", "maniac", "zombie"]

static var PRESETS: Dictionary = BUILTIN_PRESETS.duplicate(true)

const BUILTIN_PRESETS =  {
	"civilian": {"name": "平民", "faction": Faction.CIVIL, 
		"bravery": 0.1, "discipline": 0.1, "aggression": 0.1, "skill": 0.1, "teamwork": 0.2, "strength": 0.85, 
		"hostile": false, "surrender": true, "fearless": false, "law": false, 
		"loadouts": [[]]}, 
	"civilian2": {"name": "热心市民", "faction": Faction.CIVIL, 
		"bravery": 0.6, "discipline": 0.3, "aggression": 0.5, "skill": 0.4, "teamwork": 0.6, "strength": 1.0, 
		"hostile": false, "surrender": true, "fearless": false, "law": false, "vigilante": true, "fighter": true, 
		"loadouts": [[]]}, 
	"armed": {"name": "武装平民", "faction": Faction.CIVIL, 
		"bravery": 0.4, "discipline": 0.25, "aggression": 0.25, "skill": 0.3, "teamwork": 0.3, "strength": 0.95, 
		"hostile": false, "surrender": true, "fearless": false, "law": false, "fighter": true, 
		"loadouts": [["Knife"], ["Dagger"], ["Crowbar"], ["Knife"], ["Dagger"], ["BaseballBat"], ["PipeWrench"], 
			["Machete"], ["Hatchet"], ["Crossbow", "Knife"]]}, 
	"militia": {"name": "民兵", "faction": Faction.MILITIA, 
		"bravery": 0.6, "discipline": 0.4, "aggression": 0.5, "skill": 0.45, "teamwork": 0.8, "strength": 1.05, 
		"hostile": false, "surrender": true, "fearless": false, "law": false, "fighter": true, 
		"armor": [[], [], ["helmet_steel"], ["armor_light"], ["armor_light", "helmet_steel"], ["armor_mid"]], 
		"loadouts": [["AK47", "Glock17"], ["AK47", "Knife"], ["M16", "Glock17"], ["M870", "ColtPython"], 
			["MP7", "Knife"], ["AK47"], ["RPK", "M1911"], ["SVD", "Kukri"], ["CoachGun", "Machete"], 
			["MAC10", "Beretta92FS"]]}, 
	"police": {"name": "特警", "faction": Faction.POLICE, 
		"bravery": 0.9, "discipline": 0.9, "aggression": 0.65, "skill": 0.9, "teamwork": 0.9, "strength": 1.1, 
		"hostile": false, "surrender": false, "fearless": false, "law": true, "fighter": true, 
		"armor": [["armor_vest", "helmet_riot"], ["armor_vest", "helmet_riot_visor"], ["armor_mid", "helmet_riot"], 
			["armor_vest", "helmet_tactical"], ["armor_heavy", "helmet_riot_visor"]], 
		"loadouts": [["M16", "Glock17"], ["MP7", "Glock17"], ["M870", "Glock17"], ["MP5K", "Beretta92FS"], 
			["AUG", "Glock17"], ["AA12", "Glock17"]]}, 
	"thug": {"name": "暴徒", "faction": Faction.GANG, 
		"bravery": 0.8, "discipline": 0.15, "aggression": 0.75, "skill": 0.25, "teamwork": 0.5, "strength": 1.15, 
		"hostile": true, "surrender": true, "fearless": false, "law": false, "fighter": true, 
		"armor": [[], [], [], ["armor_light"]], 
		"loadouts": [["Crowbar"], ["Knife"], ["Dagger"], [], ["Crowbar", "Knife"], ["Glock17"], ["BaseballBat"], 
			["Machete"], ["PipeWrench"], ["Hatchet"], ["Sledgehammer"], ["Kukri"], ["MAC10"], ["M1911", "BaseballBat"]]}, 
	"villain": {"name": "恶棍", "faction": Faction.GANG, 
		"bravery": 0.85, "discipline": 0.1, "aggression": 0.9, "skill": 0.4, "teamwork": 0.4, "strength": 1.2, 
		"hostile": true, "surrender": true, "fearless": false, "law": false, "fighter": true, 
		"loadouts": [[]]}, 
	"militant": {"name": "武装分子", "faction": Faction.GANG, 
		"bravery": 0.7, "discipline": 0.35, "aggression": 0.7, "skill": 0.45, "teamwork": 0.7, "strength": 1.1, 
		"hostile": true, "surrender": true, "fearless": false, "law": false, "fighter": true, 
		"armor": [[], ["armor_vest"], ["armor_vest", "helmet_tactical"], ["armor_mid", "helmet_steel"], 
			["armor_heavy", "helmet_heavy"], ["armor_light", "helmet_nv"]], 
		"loadouts": [["AK47", "Glock17"], ["AK47", "Knife"], ["M16", "Glock17"], ["M870", "ColtPython"], 
			["MP7", "Knife"], ["AK47"], ["RPK", "DesertEagle"], ["ASVal", "Glock17"], ["AWM", "M1911"], 
			["AA12", "Machete"], ["MP5K", "Kukri"], ["AUG", "Hatchet"]]}, 
	"maniac": {"name": "疯子", "faction": Faction.NONE, 
		"bravery": 1.0, "discipline": 0.05, "aggression": 1.0, "skill": 0.2, "teamwork": 0.0, "strength": 1.3, 
		"hostile": true, "surrender": false, "fearless": true, "law": false, "fighter": true, 
		"loadouts": [[], ["Crowbar"], ["Knife"], ["Dagger"], ["Sledgehammer"], ["Machete"], ["Hatchet"], 
			["BaseballBat"], ["Kukri"], ["PipeWrench"]]}, 
	"bot": {"name": "机器人", "faction": Faction.NONE, 
		"bravery": 1.0, "discipline": 0.8, "aggression": 0.8, "skill": 0.55, "teamwork": 0.8, "strength": 1.0, 
		"hostile": true, "surrender": false, "fearless": false, "law": false, "fighter": true, 
		"loadouts": [[]]}, 
	"zombie": {"name": "丧尸", "faction": Faction.ZOMBIE, 
		"bravery": 1.0, "discipline": 0.0, "aggression": 1.0, "skill": 0.15, "teamwork": 0.0, "strength": 1.2, 
		"hostile": true, "surrender": false, "fearless": true, "law": false, "fighter": true, "zombie": true, 
		"loadouts": [[]]}, 
}

const MILITIA_TOPS =  [5923648, 7039557, 5068344, 8023887]
const MILITIA_PANTS =  [4015664, 4867126, 3093799, 5916211]
const POLICE_TOP =  1911364
const POLICE_PANTS =  1449003
const THUG_TOPS =  [2369067, 3816772, 5909034, 2896960]
const THUG_PANTS =  [1053206, 2237482, 2902627]
const VILLAIN_TOPS =  [1710620, 3878698, 4869973, 7021090]
const MILITANT_TOPS =  [3815980, 2830118, 5195318, 2040100]
const MILITANT_PANTS =  [2500639, 3814440, 1776670, 4867126]

var preset =  DEFAULT
var faction =  Faction.CIVIL
var bravery =  0.1
var discipline =  0.1
var aggression =  0.1
var skill =  0.1
var teamwork =  0.2
var strength =  1.0
var hostile =  false
var surrender =  true
var fearless =  false
var law =  false
var vigilante =  false
var fighter =  false
var zombie =  false
var loadout: Array[String] = []
var armor: Array[String] = []
var health =  1.0
var walk =  0.0
var run =  0.0
var scripted =  false
var sight =  0.0
var fov =  0.0
var hear =  0.0
var react =  1.0
var fear_k =  0.0
var freeze_k =  0.0
var voice =  ""
var anims =  {}
var anim_mod =  ""


static func use_mods(rows: Dictionary) -> void :
	PRESETS = BUILTIN_PRESETS.duplicate(true)
	for id: String in rows:
		PRESETS[id] = rows[id]


static func valid(id: String) -> bool:
	return PRESETS.has(id)


static func display_name(id: String) -> String:
	var row: Dictionary = PRESETS.get(id, PRESETS[DEFAULT])
	if row.has("mod_name"):
		return ModContent.text(row.mod_name)
	return str(row.name)


static func roll(id: String, rng: RandomNumberGenerator = null) -> NpcProfile:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var p =  NpcProfile.new()
	p.preset = id if PRESETS.has(id) else DEFAULT
	var row: Dictionary = PRESETS[p.preset]
	p.faction = int(row.faction)
	p.bravery = _vary(float(row.bravery), rng)
	p.discipline = _vary(float(row.discipline), rng)
	p.aggression = _vary(float(row.aggression), rng)
	p.skill = _vary(float(row.skill), rng)
	p.teamwork = _vary(float(row.teamwork), rng)
	p.hostile = bool(row.hostile)
	p.surrender = bool(row.surrender)
	p.fearless = bool(row.fearless)
	p.law = bool(row.law)
	p.vigilante = bool(row.get("vigilante", false))
	p.fighter = bool(row.get("fighter", false))
	p.zombie = bool(row.get("zombie", false))
	p.health = float(row.get("health", 1.0))
	p.walk = float(row.get("walk", 0.0))
	p.run = float(row.get("run", 0.0))
	p.scripted = bool(row.get("scripted", false))
	p.sight = float(row.get("sight", 0.0))
	p.fov = float(row.get("fov", 0.0))
	p.hear = float(row.get("hear", 0.0))
	p.react = float(row.get("react", 1.0))
	p.fear_k = float(row.get("fear_k", 0.0))
	p.freeze_k = float(row.get("freeze_k", 0.0))
	p.voice = str(row.get("voice", ""))
	var am: Variant = row.get("anims", {})
	p.anims = (am as Dictionary).duplicate() if am is Dictionary else {}
	p.anim_mod = str(row.get("mod", ""))
	var outs: Array = row.loadouts
	for w in outs[rng.randi_range(0, outs.size() - 1)]:
		p.loadout.append(str(w))
	var fits: Array = row.get("armor", [])
	if not fits.is_empty():
		for a in fits[rng.randi_range(0, fits.size() - 1)]:
			p.armor.append(str(a))
	p.strength = float(row.get("strength", 1.0)) * rng.randf_range(1.0 - STRENGTH_SPREAD, 1.0 + STRENGTH_SPREAD)
	return p


static func with_loadout(id: String, ids: Array) -> NpcProfile:
	var p =  roll(id)
	p.loadout.clear()
	for w in ids:
		if str(w) != "":
			p.loadout.append(str(w))
	return p


static func _vary(v: float, rng: RandomNumberGenerator) -> float:
	return clampf(v * rng.randf_range(1.0 - SPREAD, 1.0 + SPREAD), 0.0, 1.0)


func items() -> Array[String]:
	var out: Array[String] = [Loadout.FISTS]
	if zombie:
		return out
	out.append_array(loadout)
	return out


func armed() -> bool:
	return not loadout.is_empty()


func allied(other: NpcProfile) -> bool:
	if other == null:
		return false
	var r =  Factions.relation(faction, other.faction)
	if r != 0:
		return r > 0
	return faction != Faction.NONE and other.faction == faction


func look(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var fixed: Dictionary = (PRESETS.get(preset, {}) as Dictionary).get("look", {})
	if zombie:
		var z =  Appearance.zombie_random(rng)
		z.merge(fixed, true)
		return z
	var a =  Appearance.random(rng)
	if not fixed.is_empty():
		a.merge(fixed, true)
		return a
	match preset:
		"militia":
			a.top_sleeve = "long" if rng.randf() < 0.6 else "short"
			a.top_color = Appearance.hex(MILITIA_TOPS[rng.randi_range(0, MILITIA_TOPS.size() - 1)])
			a.pants_long = true
			a.pants_color = Appearance.hex(MILITIA_PANTS[rng.randi_range(0, MILITIA_PANTS.size() - 1)])
			a.accessories = ["acc_army_cap"] if rng.randf() < 0.5 else []
			a.acc_tints = {}
		"police":
			a.top_sleeve = "long"
			a.top_color = Appearance.hex(POLICE_TOP)
			a.pants_long = true
			a.pants_color = Appearance.hex(POLICE_PANTS)
			a.gloves = true
			a.glove_color = Appearance.hex(1118481)
			a.accessories = ["acc_goggles_white"] if rng.randf() < 0.3 else []
			a.acc_tints = {}
		"thug":
			a.top_color = Appearance.hex(THUG_TOPS[rng.randi_range(0, THUG_TOPS.size() - 1)])
			a.pants_long = true
			a.pants_color = Appearance.hex(THUG_PANTS[rng.randi_range(0, THUG_PANTS.size() - 1)])
			var r =  rng.randf()
			a.accessories = ["acc_box_hood"] if r < 0.3 else (["shipin_beanie"] if r < 0.6 else (["shipin_mask_dark"] if r < 0.8 else []))
			a.acc_tints = {}
			a.eye_expr = 2
		"villain":
			a.top_sleeve = "vest" if rng.randf() < 0.6 else "short"
			a.top_color = Appearance.hex(VILLAIN_TOPS[rng.randi_range(0, VILLAIN_TOPS.size() - 1)])
			a.pants_long = true
			a.pants_color = Appearance.hex(THUG_PANTS[rng.randi_range(0, THUG_PANTS.size() - 1)])
			a.gloves = false
			a.hair_style = 0 if rng.randf() < 0.5 else 1
			a.beard = rng.randi_range(1, 4)
			a.accessories = ["shipin_beanie"] if rng.randf() < 0.2 else []
			a.acc_tints = {}
			a.eye_expr = 2
			a.mouth_expr = 2
		"militant":
			a.top_sleeve = "long" if rng.randf() < 0.7 else "short"
			a.top_color = Appearance.hex(MILITANT_TOPS[rng.randi_range(0, MILITANT_TOPS.size() - 1)])
			a.pants_long = true
			a.pants_color = Appearance.hex(MILITANT_PANTS[rng.randi_range(0, MILITANT_PANTS.size() - 1)])
			var r =  rng.randf()
			a.accessories = ["shipin_mask_dark"] if r < 0.5 else (["shipin_beanie"] if r < 0.75 else [])
			a.acc_tints = {}
			a.eye_expr = 2
		"maniac":
			var r =  rng.randf()
			a.accessories = ["shipin_hockey_mask"] if r < 0.35 else (["shipin_face_mask"] if r < 0.55 else [])
			a.acc_tints = {}
			a.eye_expr = 2
			a.mouth_expr = 3
	return a
