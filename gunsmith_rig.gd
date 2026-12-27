class_name GunsmithRig
extends RefCounted

var weapon_id =  ""
var build =  ""
var parts =  {}
var nodes =  {}
var adapters: Array[MeshInstance3D] = []
var gadget: GunsmithGadget
var hip =  1.0
var grip =  Transform3D.IDENTITY
var has_grip =  false
var grip_slide =  false
var grip_exact =  false
var mag_swap =  false
var ring: AnimationPlayer
var ring_clip =  ""
var fold: AnimationPlayer
var fold_clip =  ""
var flip: AnimationPlayer
var flip_clip =  ""


func has(slot: String) -> bool:
	return parts.has(slot)


func laser_on() -> bool:
	return gadget != null and is_instance_valid(gadget) and gadget.on and gadget.has_laser


func hip_mul() -> float:
	return hip if laser_on() else 1.0


func set_zoom_k(k: float) -> void :
	if ring == null or not is_instance_valid(ring) or ring_clip == "":
		return
	var anim =  ring.get_animation(ring_clip)
	if anim == null:
		return
	ring.play(ring_clip)
	ring.seek(clampf(k, 0.0, 1.0) * anim.length, true)
	ring.pause()


func set_fold(k: float) -> void :
	if fold == null or not is_instance_valid(fold) or fold_clip == "":
		return
	var anim =  fold.get_animation(fold_clip)
	if anim == null:
		return
	fold.play(fold_clip)
	fold.seek(clampf(k, 0.0, 1.0) * anim.length, true)
	fold.pause()


func set_flip(k: float) -> void :
	if flip == null or not is_instance_valid(flip) or flip_clip == "":
		return
	var anim =  flip.get_animation(flip_clip)
	if anim == null:
		return
	flip.play(flip_clip)
	flip.seek(clampf(k, 0.0, 1.0) * anim.length, true)
	flip.pause()
