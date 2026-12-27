class_name PlayerStamina
extends RefCounted

const SPRINT_DRAIN =  0.045
const JUMP_COST =  0.04
const SWING_COST =  0.05
const PUNCH_COST =  0.03
const HEAVY_COST =  0.1
const RECOVER =  0.033
const RECOVER_DELAY =  1.0
const STILL_K =  1.5
const LOW_K =  1.2
const ADRENALINE_K =  0.5
const LOCK_BELOW =  0.1
const UNLOCK_ABOVE =  0.3
const WIND_PER_MAG =  0.04
const PRESSURE_FLOOR =  0.3
const PRESSURE_FULL =  0.9
const MIN_RECOVER_K =  0.2
const BREATHLESS_BELOW =  0.4

var air =  1.0
var cap =  1.0
var regen =  1.0
var burden =  1.0
var drain =  1.0
var mod_regen =  1.0
var delay =  RECOVER_DELAY
var locked =  false
var spent_t =  0.0
var _rest =  0.0


func reset() -> void :
	air = 1.0
	locked = false
	spent_t = 0.0
	_rest = RECOVER_DELAY


func tick(dt: float, sprint_cost: float, moving: bool, low: bool, adrenaline: float, pressure: float) -> void :
	spent_t += dt
	if sprint_cost > 0.0:
		air -= SPRINT_DRAIN * sprint_cost * drain * (1.0 + ADRENALINE_K * adrenaline) * dt
		_rest = 0.0
		spent_t = 0.0
	else:
		_rest += dt
		if _rest >= delay:
			var k =  clampf((pressure - PRESSURE_FLOOR) / (PRESSURE_FULL - PRESSURE_FLOOR), MIN_RECOVER_K, 1.0)
			if not moving:
				k *= STILL_K
			if low:
				k *= LOW_K
			air += RECOVER * k * regen * mod_regen * burden * dt
	air = clampf(air, 0.0, cap)
	_gate()


func spend(amount: float) -> void :
	air = maxf(0.0, air - amount)
	_rest = 0.0
	spent_t = 0.0
	_gate()


func hold_breath(rate: float, dt: float) -> void :
	air = maxf(0.0, air - rate * dt)
	_rest = 0.0
	spent_t = 0.0
	_gate()


func wind(magnitude: float) -> void :
	if magnitude > 0.0:
		spend(WIND_PER_MAG * magnitude)


func sync(value: float) -> void :
	air = clampf(value, 0.0, 1.0)
	_gate()


func can_sprint() -> bool:
	return not locked


func breathless() -> float:
	return clampf((BREATHLESS_BELOW - air) / BREATHLESS_BELOW, 0.0, 1.0)


func _gate() -> void :
	if air <= LOCK_BELOW:
		locked = true
	elif locked and air >= UNLOCK_ABOVE:
		locked = false
