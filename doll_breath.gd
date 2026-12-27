class_name DollBreath
extends RefCounted

const STEP =  0.25
const REFILL =  0.1

var air =  1.0
var asphyxia =  0.0
var under =  false
var _t =  0.0


func tick(dt: float, ragdoll: Ragdoll, bleeding: DollBleeding, ctrl: RagdollController) -> void :
	_t += dt
	if _t < STEP:
		return
	var step =  _t
	_t = 0.0
	if Waters.bodies.is_empty() or ragdoll == null or bleeding == null or bleeding.dead or bleeding.immortal:
		under = false
		asphyxia = 0.0
		air = 1.0
		return
	var head =  ragdoll.body("head") as Node3D
	if head == null or not ragdoll.is_attached("head"):
		under = false
		return
	under = Waters.depth_at(head.global_position + Vector3.UP * 0.05) > 0.0
	if under:
		air = maxf(0.0, air - PlayerSwim.HELD_DRAIN * step)
	else:
		air = minf(1.0, air + REFILL * step)
	if under and air <= 0.0:
		asphyxia = minf(1.0, asphyxia + step / PlayerVitals.ASPHYXIA_DEATH)
	else:
		asphyxia = maxf(0.0, asphyxia - PlayerVitals.ASPHYXIA_RECOVER * step)
	if not bleeding.authority:
		return
	if asphyxia >= PlayerVitals.ASPHYXIA_KO and ctrl != null and not ctrl.unconscious():
		ctrl.knock_out(PlayerVitals.KO_HOLD)
	elif asphyxia < PlayerVitals.ASPHYXIA_KO * 0.5 and ctrl != null and ctrl.unconscious() and ctrl.drowned_out:
		ctrl.drowned_out = false
		ctrl.end_knock_out()
	if asphyxia >= PlayerVitals.ASPHYXIA_KO and ctrl != null:
		ctrl.drowned_out = true
	if asphyxia >= 1.0:
		bleeding.die(DollBleeding.Death.DROWN)
