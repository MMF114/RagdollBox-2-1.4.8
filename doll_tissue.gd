










class_name DollTissue


const SHIRT =  0.0005
const PANTS =  0.0009
const GLOVE =  0.0012
const SHOE =  0.004



const SKIN =  0.0018
const SKIN_BACK =  0.0028




const PARTS =  {
	"pelvis": {"fat": 0.02, "bone": 0.05, "axis": Vector3.ZERO}, 
	"waist": {"fat": 0.022, "bone": 0.024, "axis": Vector3.UP}, 
	"chestL": {"fat": 0.016, "bone": 0.04, "axis": Vector3.UP}, 
	"chestU": {"fat": 0.014, "bone": 0.042, "axis": Vector3.UP}, 
	"neck": {"fat": 0.005, "bone": 0.018, "axis": Vector3.UP}, 
	"head": {"fat": 0.004, "bone": 0.06, "axis": Vector3.ZERO}, 
	"uarmL": {"fat": 0.007, "bone": 0.011, "axis": Vector3.UP}, 
	"uarmR": {"fat": 0.007, "bone": 0.011, "axis": Vector3.UP}, 
	"farmL": {"fat": 0.005, "bone": 0.012, "axis": Vector3.UP}, 
	"farmR": {"fat": 0.005, "bone": 0.012, "axis": Vector3.UP}, 
	"handL": {"fat": 0.003, "bone": 0.012, "axis": Vector3.UP}, 
	"handR": {"fat": 0.003, "bone": 0.012, "axis": Vector3.UP}, 
	"thighL": {"fat": 0.014, "bone": 0.015, "axis": Vector3.UP}, 
	"thighR": {"fat": 0.014, "bone": 0.015, "axis": Vector3.UP}, 
	"shinL": {"fat": 0.008, "bone": 0.013, "axis": Vector3.UP}, 
	"shinR": {"fat": 0.008, "bone": 0.013, "axis": Vector3.UP}, 
	"footL": {"fat": 0.004, "bone": 0.018, "axis": Vector3.BACK}, 
	"footR": {"fat": 0.004, "bone": 0.018, "axis": Vector3.BACK}, 
}


const BACKS =  ["chestU", "chestL", "waist"]






static func fat(part: String) -> float:
	return float((PARTS.get(part, {}) as Dictionary).get("fat", 0.008))


static func skin(part: String) -> float:
	return SKIN_BACK if part in BACKS else SKIN


static func fat_scaled(part: String) -> float:
	return fat(part) * DollWounds.gore()


static func skin_scaled(part: String) -> float:
	return skin(part) * DollWounds.gore()


static func cloth_scaled(appearance: Dictionary, part: String) -> float:
	return cloth(appearance, part) * DollWounds.gore()


static func bone_radius(part: String) -> float:
	return float((PARTS.get(part, {}) as Dictionary).get("bone", 0.0))


static func bone_axis(part: String) -> Vector3:
	return (PARTS.get(part, {}) as Dictionary).get("axis", Vector3.ZERO)





static func cloth(appearance: Dictionary, part: String) -> float:
	match part:
		"head", "neck", "farmL", "farmR":
			if part.begins_with("farm"):
				return SHIRT if appearance.get("top_sleeve", "short") == "long" else 0.0
			return 0.0
		"chestU", "chestL", "waist":
			return SHIRT
		"uarmL", "uarmR":
			return 0.0 if appearance.get("top_sleeve", "short") == "vest" else SHIRT
		"handL", "handR":
			return GLOVE if bool(appearance.get("gloves", true)) else 0.0
		"pelvis", "thighL", "thighR":
			return PANTS
		"shinL", "shinR":
			return PANTS if bool(appearance.get("pants_long", true)) else 0.0
		"footL", "footR":
			return SHOE
	return 0.0
