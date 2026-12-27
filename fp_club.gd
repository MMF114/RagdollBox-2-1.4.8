class_name FPClub
extends FPKnife


func hit_radius() -> float:
	return HIT_RADIUS


func _view_reach() -> float:
	return float(def.sidecar.get("melee", {}).get("reach", VIEW_REACH))


func _fx_power() -> float:
	return HIT_POWER


func melee_kind() -> String:
	return "blunt"


func _sound(key: String, volume_db: float = 0.0) -> void :
	var id =  _own_sound(key, FPMelee.SOUNDS)
	if id != "":
		Sfx.play_at(self, id, volume_db, "impact" if key.begins_with("hit") else "handling")
