class_name FPMed
extends FPItem

const DRAW_IN =  0.25
const STOW_OUT =  0.2
const FADE =  0.25
const DROP_MASS =  0.01
const WRAP_PART =  "farmR"
const FOREARM_HALF =  0.14
const HANG =  0.065
const KEPT =  "BandageKept"
const KEPT_GRACE_MS =  1500
const DROPPABLE =  ["Wrapper", "WrapperTop", "Case", "Syringe", "Roll"]
const DROP_MASSES =  {"Case": 0.6, "Syringe": 0.02, "Roll": 0.05}
const DROP_SURFACES =  {"Case": "wood", "Syringe": "metal", "Roll": "wood"}
const STEPS =  ["dose", "bandaged", "opened"]
const CLAV_FWD =  ["Clav_R.fwd", "Clav_L.fwd"]
const CLAV_UP =  ["Clav_R.up", "Clav_L.up"]
const CARRY_REACH =  0.3
const CARRY_RIGID =  0.002
const CARRY_STEP =  1.0 / 30.0
const CARRY_RATE =  14.0
const GRIP_FROM =  0.97

const SOUNDS =  {
	"pocket": "med_pocket", 
	"cap_press": "med_cap_twist", 
	"cap_twist": "med_cap_twist", 
	"cap_off": "med_cap_off", 
	"cap_on": "med_cap_off", 
	"cap_click": "med_cap_click", 
	"pills": "med_pills", 
	"pills_mouth": "med_pills", 
	"swallow": "med_swallow", 
	"tear": "bandage_tear", 
	"wrapper": "bandage_tear", 
	"wrap": "bandage_wrap", 
	"tuck": "bandage_wrap", 
	"plunger": "med_cap_click", 
	"zip": "med_zip", 
}

var count =  0

var _kind =  ""
var _was_equipped =  true
var _stowing =  false
var _spent =  false
var _driving =  false
var _parts =  {}
var _prev =  {}
var _vel =  {}
var _fade_clip =  ""
var _fade_t =  0.0
var _fade_k =  1.0
var _wrap_info =  {}
var _wrap: MeshInstance3D
var _tail: MeshInstance3D
var _tail_mesh: ImmediateMesh
var _wrap_mat: Material
var _wrap_phi =  0.0
var _wrap_set =  false
var _wrap_prev =  0.0
var _wrap_turned =  0.0
var _wrap_sense =  0.0
var _wrap_faces =  -1
var _kept_ms =  -100000
var _dropped =  {}
var _skel: Skeleton3D
var _carry =  {}
var _pending_dt =  0.0
var _owed: Array[String] = []
var _opened =  false


func setup(item_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	super.setup(item_def, owner_player, arm_ik)
	var med: Dictionary = def.sidecar.get("med", {})
	_kind = str(med.get("kind", ""))
	count = int(ModArms.med_of(def.id).get("count", med.get("count", 1)))
	_wrap_info = med.get("wrap", {})
	_build_visual()
	_hold("idle")
	_was_equipped = false
	if player != null and player.avatar != null and player.avatar.skeleton != null:
		_skel = player.avatar.skeleton
		_skel.skeleton_updated.connect(_on_skeleton_updated)


func _build_visual() -> void :
	var inst =  def.fp_scene.instantiate()
	weapon = inst.get_node("FP_Root/" + def.root_name) as Node3D
	_clear_owner(weapon)
	weapon.get_parent().remove_child(weapon)
	inst.free()
	add_child(weapon)
	weapon.transform = Transform3D.IDENTITY
	for key in def.part_keys():
		var n =  weapon.get_node_or_null(NodePath(key)) as Node3D
		if n != null:
			_parts[key] = n
	if _wrap_info.is_empty() or not _parts.has("Roll"):
		return
	var roll =  _parts["Roll"] as MeshInstance3D
	var mat =  roll.mesh.surface_get_material(0) if roll.mesh.get_surface_count() > 0 else null
	var look =  (mat.duplicate() if mat != null else StandardMaterial3D.new()) as BaseMaterial3D
	if look != null:
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wrap_mat = look
	_wrap = MeshInstance3D.new()
	_wrap.name = "BandageWrap"
	_wrap.mesh = ArrayMesh.new()
	_tail_mesh = ImmediateMesh.new()
	_tail = MeshInstance3D.new()
	_tail.name = "BandageTail"
	_tail.mesh = _tail_mesh
	_tail.top_level = true
	_tail.visible = false
	add_child(_tail)


func toggle_equip() -> void :
	equipped = not equipped


func stow_now() -> void :
	super.stow_now()
	_stowing = false
	_spent = false
	_was_equipped = false
	_dropped.clear()
	_fade_k = 1.0
	_pending_dt = 0.0
	_carry.clear()
	_release_body()
	_hold("idle")
	_hide_wrap()


func update_stowed() -> void :
	_was_equipped = equipped
	_pending_dt = 0.0
	_release_body()
	_hide_wrap()
	super.update_stowed()


func perm_for(_button: int) -> String:
	return ""


func can_draw() -> bool:
	return count > 0


func restock() -> void :
	count = int(def.sidecar.get("med", {}).get("count", 1))
	_owed.clear()
	var arm =  _arm_part()
	if arm != null:
		_drop_kept(arm)


func hud_text() -> String:
	return "%s  %d" % [Loadout.display_name(def.id), count]


func shows_crosshair() -> bool:
	return false


func min_gap() -> float:
	return def.clip_duration("use") * 0.6 if def.has_clip("use") else 1.0


func play_remote(clip_name: String) -> void :
	if clip_name == clip and clip_t < 0.2:
		return
	super.play_remote(clip_name)


func tick_offscreen(dt: float) -> void :
	if def == null:
		return
	_prev.clear()
	_tick_flow(minf(dt, 1.0 / 30.0))


func update(dt: float, eye: Vector3, _view_pitch: float, yaw: float, body: Transform3D) -> void :
	if def == null:
		return
	dt = minf(dt, 1.0 / 30.0)
	_tick_flow(dt)
	var e =  smoothstep(0.0, 1.0, _equip_k)
	ik.arm_weight = e
	ik.arm_weights[0] = 1.0
	ik.arm_weights[1] = 1.0
	ik.twist_weight = e * _float("Body.twist_w", 1.0)
	_driving = true
	for i in 2:
		ik.clav_fwd[i] = _float(CLAV_FWD[i]) * e
		ik.clav_up[i] = _float(CLAV_UP[i]) * e
	aim_valid = false
	if _pending_dt > 0.0:
		_settle()
	if not visible:
		_hide_wrap()
		_carry.clear()
		return

	var hold =  Transform3D(Basis(Vector3.UP, yaw), eye)
	var w_clip =  _sample("weapon")
	var spaces =  Vector2.ZERO
	var hands: Array[Transform3D] = []
	var reach_spaces: Array[float] = []
	for i in 2:
		var key: String = WeaponDef.HAND_KEYS[i]
		hands.append(_sample("IK_Hand_" + key))
		spaces[i] = clampf(_float("IK_Hand_%s.space" % key), 0.0, 1.0)
		reach_spaces.append(spaces[i])
	_update_relief(dt, hold, hands, reach_spaces)
	for i in 2:
		var key: String = WeaponDef.HAND_KEYS[i]
		var h =  hands[i]
		var s =  spaces[i]
		var world =  hold * Transform3D(h.basis, h.origin + _relief)
		if s > 0.001:
			world = world.interpolate_with(body * (_body_author.affine_inverse() * h), s)
		ik.hand_sockets[i] = world
		var pole =  _sample("IK_Pole_" + key).origin - _shoulder_author[i]
		ik.pole_dirs[i] = (hold.basis * pole).lerp(body.basis * pole, s)
	global_transform = hold * w_clip
	for key in _parts:
		_pose_part(_parts[key], key, "item", "item", w_clip)
		if _dropped.has(key):
			(_parts[key] as Node3D).visible = false
	if _parts.has("Roll"):
		var k =  _float("Roll.size", 1.0)
		var roll =  _parts["Roll"] as Node3D
		roll.basis = roll.basis * Basis.from_scale(Vector3(k, 1.0, k))
	_space_parts(dt, hold, body, spaces)
	_pending_dt = maxf(dt, 0.0001)


func _space_parts(dt: float, hold: Transform3D, body: Transform3D, spaces: Vector2) -> void :
	var k =  1.0 - exp( - CARRY_RATE * dt)
	var to_body =  body * _body_author.affine_inverse() * hold.affine_inverse()
	var relief =  hold.basis * _relief
	for key in _parts:
		var node =  _parts[key] as Node3D
		if not node.visible:
			_carry.erase(key)
			continue
		var want =  _carrier(key)
		var w: Vector2 = want if not _carry.has(key) else (_carry[key] as Vector2).lerp(want, k)
		_carry[key] = w
		if def.channel_state(clip, key + ".state", clip_t, "item") != "item":
			continue
		var sum =  w.x + w.y
		var s =  w.dot(spaces) / sum if sum >= 0.001 else 0.0
		var now =  node.global_transform
		if s > 0.001:
			now = now.interpolate_with(to_body * now, s)
		now.origin += relief * (1.0 - s)
		node.global_transform = now


func _on_skeleton_updated() -> void :
	if _pending_dt <= 0.0:
		return
	if visible and _driving:
		_follow_hands()
	_settle()


func _settle() -> void :
	_tick_wrap()
	_track_drops(_pending_dt)
	_pending_dt = 0.0


func _follow_hands() -> void :
	if ik == null or player == null or not (player.trigger_hand() and player.support_hand()):
		return
	var grip =  smoothstep(GRIP_FROM, 1.0, ik.arm_weight)
	if grip <= 0.0:
		return
	var delta: Array[Transform3D] = []
	for i in 2:
		delta.append(ik.animated_socket(i) * ik.hand_sockets[i].affine_inverse())
	for key in _parts:
		var node =  _parts[key] as Node3D
		if not node.visible or not _carry.has(key):
			continue
		var w: Vector2 = _carry[key]
		var sum =  w.x + w.y
		if sum < 0.001:
			continue
		var now =  node.global_transform
		var moved =  (delta[0] * now).interpolate_with(delta[1] * now, w.y / sum)
		node.global_transform = now.interpolate_with(moved, minf(sum, 1.0) * grip)


func _carrier(key: String) -> Vector2:
	match def.channel_state(clip, key + ".state", clip_t, "item"):
		"hand_R":
			return Vector2(1.0, 0.0)
		"hand_L":
			return Vector2(0.0, 1.0)
	var dur =  def.clip_duration(clip) if def.has_clip(clip) else 0.0
	var t0 =  clip_t - CARRY_STEP if clip_t >= CARRY_STEP else minf(clip_t + CARRY_STEP, dur)
	var part =  def.sample(clip, "weapon", clip_t) * def.sample(clip, key, clip_t)
	var part0 =  def.sample(clip, "weapon", t0) * def.sample(clip, key, t0)
	var rigid =  Vector2.ZERO
	var near =  Vector2.ZERO
	for i in 2:
		var hk: String = "IK_Hand_" + WeaponDef.HAND_KEYS[i]
		var h =  def.sample(clip, hk, clip_t)
		var h0 =  def.sample(clip, hk, t0)
		var d =  h.origin.distance_to(part.origin)
		if d > CARRY_REACH:
			continue
		near[i] = 1.0 / maxf(d, 0.01)
		var drift =  (h.affine_inverse() * part).origin.distance_to((h0.affine_inverse() * part0).origin)
		if drift < CARRY_RIGID:
			rigid[i] = 1.0
	if rigid != Vector2.ZERO:
		return rigid / (rigid.x + rigid.y)
	if near == Vector2.ZERO:
		return Vector2.ZERO
	return Vector2(1.0, 0.0) if near.x >= near.y else Vector2(0.0, 1.0)


func _tick_flow(dt: float) -> void :
	if equipped != _was_equipped:
		_was_equipped = equipped
		if equipped:
			_stowing = false
			_spent = false
			_opened = false
			_dropped.clear()
			if _equip_k <= 0.0:
				_fade_k = 1.0
				_play("draw")
			else:
				_switch("draw")
		elif _equip_k > 0.0 and _opened and not _spent:
			_discard()
		elif _equip_k > 0.0 and not _spent:
			_stowing = true
			_switch("stow")
	if _fade_k < 1.0:
		_fade_k = minf(1.0, _fade_k + dt / FADE)
		_fade_t = minf(_fade_t + dt, def.clip_duration(_fade_clip) if def.has_clip(_fade_clip) else 0.0)
	if equipped:
		_equip_k = move_toward(_equip_k, 1.0, dt / DRAW_IN)
	elif not _stowing:
		_equip_k = move_toward(_equip_k, 0.0, dt / STOW_OUT)
	visible = _equip_k > 0.0
	_tick_clip(dt)


func _switch(clip_name: String) -> void :
	_fade_clip = clip
	_fade_t = clip_t
	_fade_k = 0.0 if clip != "" else 1.0
	_play(clip_name)


func _hold(clip_name: String) -> void :
	_play(clip_name)
	clip_t = def.clip_duration(clip_name)
	_next_event = def.clip_events(clip_name).size()


func _on_clip_end() -> void :
	match clip:
		"draw":
			if equipped and count > 0:
				_play("use")
			else:
				_hold("idle")
		"stow":
			_stowing = false
		"use":
			if not _wrap_info.is_empty():
				if not _spent:
					_keep_wrap()
				_spent = true
			elif _hands_down(clip):
				_spent = true
			else:
				_hold("idle")
			if equipped and player != null and player.role == Player.Role.LOCAL:
				_empty_handed()


func _hands_down(clip_name: String) -> bool:
	var end =  def.clip_duration(clip_name)
	for key in WeaponDef.HAND_KEYS:
		if def.channel_float(clip_name, "IK_Hand_%s.space" % key, end, 0.0) < 0.99:
			return false
	return true


func _empty_handed() -> void :
	for i in player.weapons.size():
		if player.weapons[i] is FPFists:
			player.select_weapon(i)
			return
	equipped = false


func _on_event(ev: Dictionary) -> void :
	match str(ev.type):
		"foley":
			_sound(str(ev.get("name", "")))
		"drop":
			_drop(str(ev.get("part", "")))
		"opened":
			_opened = true
			_apply("opened")
		"dose", "bandaged":
			_apply(str(ev.type))
		_:
			if (ModArms.med_of(def.id).get("effects", {}) as Dictionary).has(str(ev.type)):
				_apply(str(ev.type))


func _sample(key: String) -> Transform3D:
	var a =  def.sample(clip, key, clip_t)
	if _fade_k >= 1.0:
		return a
	return def.sample(_fade_clip, key, _fade_t).interpolate_with(a, smoothstep(0.0, 1.0, _fade_k))


func _float(channel: String, fallback =  0.0) -> float:
	var a =  def.channel_float(clip, channel, clip_t, fallback)
	if _fade_k >= 1.0:
		return a
	return lerpf(def.channel_float(_fade_clip, channel, _fade_t, fallback), a, smoothstep(0.0, 1.0, _fade_k))


func _release_body() -> void :
	if ik == null or not _driving:
		return
	_driving = false
	ik.clav_fwd = [0.0, 0.0] as Array[float]
	ik.clav_up = [0.0, 0.0] as Array[float]


func _apply(step: String) -> void :
	if player == null or player.role != Player.Role.LOCAL:
		return
	var before =  count
	if not consume(step):
		return
	if Net.is_client():
		var own: Dictionary = (ModArms.med_of(def.id).get("effects", {}) as Dictionary).get(step, {})
		if bool(own.get("painkiller", false)) or (own.is_empty() and effect_of(step) == "painkiller"):
			player.vitals.take_painkiller()
		NetItems.send_med(self, step)
		return
	use_step(player, def.id, step)
	if count != before:
		player.used_item(self)


static func use_step(p: Player, item_id: String, step: String) -> void :
	if p == null:
		return
	if ModScripts.wants("item_use"):
		var r: Variant = ModScripts.emit("item_use", {"player": ModApi.id_of(p), "weapon": item_id, "step": step})
		if r is bool and not bool(r):
			return
	var fx: Dictionary = ModArms.med_of(item_id).get("effects", {})
	if not fx.has(step):
		treat(p, effect_of(step))
		return
	var e: Dictionary = fx[step]
	var b =  ModApi.bleeding_of(p)
	if b != null and not b.dead and not b.dying:
		if e.has("heal"):
			b.life = minf(1.0, b.life + float(e.heal))
		if e.has("blood"):
			b.blood_ml = minf(DollBleeding.TOTAL_ML, b.blood_ml + float(e.blood) * DollBleeding.TOTAL_ML)
		for i in int(e.get("bandage", 0.0)):
			if not b.bandage():
				break
	if e.has("limbs"):
		var rd =  ModApiBody._rd(p)
		if rd != null and rd.limbs != null:
			for part: String in rd.limbs.load_of.keys():
				if not rd.limbs.lost.has(part):
					rd.limbs.load_of[part] = maxf(0.0, float(rd.limbs.load_of[part]) - float(e.limbs) * rd.limbs.hp_max(part))
			rd.limbs.serial += 1
			rd.limbs.changed.emit()
	if e.has("stamina"):
		p.stamina.sync(minf(1.0, p.stamina.air + float(e.stamina)))
	if bool(e.get("painkiller", false)):
		treat(p, "painkiller")


func consume(step: String) -> bool:
	var spec =  ModArms.med_of(def.id)
	if spec.has("consume"):
		var c =  str(spec.consume)
		if step == c:
			if count <= 0:
				return false
			count -= 1
			_owed.assign((spec.get("effects", {}) as Dictionary).keys().filter( func(k: String) -> bool: return k != c))
			return true
		if not _owed.has(step):
			return false
		_owed.erase(step)
		return true
	if (spec.get("effects", {}) as Dictionary).has(step) and not (_kind == "medkit" and step in STEPS):
		if count <= 0:
			return false
		count -= 1
		return true
	if _kind == "medkit":
		if step == "opened":
			if count <= 0:
				return false
			count -= 1
			_owed.assign(["dose", "bandaged"])
			return true
		if not _owed.has(step):
			return false
		_owed.erase(step)
		return true
	if count <= 0 or step == "opened":
		return false
	if (_kind == "bandage" and step != "bandaged") or (_kind == "painkiller" and step != "dose"):
		return false
	count -= 1
	return true


static func effect_of(step: String) -> String:
	return "painkiller" if step == "dose" else ("bandage" if step == "bandaged" else "")


func kind() -> String:
	return _kind


static func treat(p: Player, kind: String) -> void :
	if p == null:
		return
	match kind:
		"painkiller":
			p.vitals.take_painkiller()
			NetItems.painkiller_taken(p)
		"bandage":
			p.bleeding.bandage()


func _arm_part() -> Node3D:
	if player == null or player.avatar == null:
		return null
	return player.avatar.part(WRAP_PART)


func _exit_tree() -> void :
	if is_instance_valid(_wrap):
		_wrap.queue_free()
	if is_instance_valid(_skel) and _skel.skeleton_updated.is_connected(_on_skeleton_updated):
		_skel.skeleton_updated.disconnect(_on_skeleton_updated)


func _hide_wrap() -> void :
	if _wrap != null and _wrap.get_parent() != null:
		_wrap.get_parent().remove_child(_wrap)
	if _tail != null:
		_tail.visible = false
	_wrap_set = false
	_wrap_faces = -1


func _keep_wrap() -> void :
	var arm =  _arm_part()
	if _wrap == null or arm == null:
		return
	if _wrap.get_parent() != arm:
		if _wrap.get_parent() != null:
			_wrap.get_parent().remove_child(_wrap)
		arm.add_child(_wrap)
		_wrap.transform = Transform3D.IDENTITY
	var rings: Array = _wrap_info.get("rings", [])
	var sense =  _wrap_sense if _wrap_sense != 0.0 else float(_wrap_info.get("sense", 1.0))
	_build_wrap(float(_wrap_info.get("total", TAU * rings.size())), sense)
	_drop_kept(arm)
	_wrap.name = KEPT
	_kept_ms = Time.get_ticks_msec()
	_wrap = MeshInstance3D.new()
	_wrap.name = "BandageWrap"
	_wrap.mesh = ArrayMesh.new()
	_wrap_set = false
	_wrap_faces = -1
	_tail.visible = false


static func _kept_on(arm: Node3D) -> Node3D:
	for c in arm.get_children():
		if str(c.name).begins_with(KEPT):
			return c as Node3D
	return null


static func _drop_kept(arm: Node3D) -> void :
	for c in arm.get_children():
		if str(c.name).begins_with(KEPT):
			c.name = "Old" + str(c.name)
			c.queue_free()


static func wrapped(p: Player) -> bool:
	var arm =  p.avatar.part(WRAP_PART) if p.avatar != null else null
	return arm != null and _kept_on(arm) != null


static func match_wrap(p: Player, on: bool) -> void :
	var arm =  p.avatar.part(WRAP_PART) if p.avatar != null else null
	if arm == null:
		return
	var med: FPMed = null
	for w in p.weapons:
		if w is FPMed and (w as FPMed)._wrap != null:
			med = w
	var kept =  _kept_on(arm) != null
	if on and not kept:
		if med != null and not (med.equipped and med.clip == "use" and not med._spent):
			med._keep_wrap()
	elif not on and kept:
		if med == null or Time.get_ticks_msec() - med._kept_ms > KEPT_GRACE_MS:
			_drop_kept(arm)


func _tick_wrap() -> void :
	if _wrap == null:
		return
	if _spent:
		_hide_wrap()
		return
	var ang =  def.channel_float(clip, "Wrap.angle", clip_t, 0.0)
	var tail =  def.channel_state(clip, "Tail.state", clip_t, "off")
	var arm =  _arm_part()
	if arm == null or (ang <= 0.0 and tail == "off") or _fade_k < 1.0:
		_hide_wrap()
		return
	if _wrap.get_parent() != arm:
		if _wrap.get_parent() != null:
			_wrap.get_parent().remove_child(_wrap)
		arm.add_child(_wrap)
		_wrap.transform = Transform3D.IDENTITY
	var roll =  _parts["Roll"] as Node3D
	var inv =  arm.global_transform.affine_inverse()
	var rl =  inv * roll.global_position
	var alpha =  atan2( - rl.z, rl.x)
	if ang <= 0.0:
		_wrap_set = false
		_wrap_sense = 0.0
	elif not _wrap_set:
		_wrap_set = true
		_wrap_phi = alpha
		_wrap_prev = alpha
		_wrap_turned = 0.0
		_wrap_sense = 0.0
		_wrap_faces = -1
	if _wrap_set:
		_wrap_turned += wrapf(alpha - _wrap_prev, - PI, PI)
		_wrap_prev = alpha
		if _wrap_sense == 0.0 and absf(_wrap_turned) > 0.2:
			_wrap_sense = signf(_wrap_turned)
		if _wrap_sense != 0.0:
			_build_wrap(ang, _wrap_sense)
	_draw_tail(tail, ang, _wrap_sense, arm, roll)


func _corners(h: float) -> Array:
	var c =  float(_wrap_info.get("chamfer", 0.012))
	var e =  h - c
	return [Vector2(h, e), Vector2(h, - e), Vector2(e, - h), Vector2( - e, - h), Vector2( - h, - e), Vector2( - h, e), Vector2( - e, h), Vector2(e, h)]


static func _alpha_of(p: Vector2) -> float:
	return atan2( - p.y, p.x)


func _face_shown(corners: Array, i: int, ring: int, ang: float, sense: float) -> bool:
	var start: Vector2 = corners[i] if sense > 0.0 else corners[(i + 1) % 8]
	var off =  fposmod(sense * (_alpha_of(start) - _wrap_phi), TAU)
	return off < ang - TAU * ring


func _build_wrap(ang: float, sense: float) -> void :
	var rings: Array = _wrap_info.get("rings", [])
	var half =  float(_wrap_info.get("half", 0.058))
	var step =  float(_wrap_info.get("step", 0.0012))
	var width =  float(_wrap_info.get("width", 0.06))
	var shown =  []
	for j in rings.size():
		var corners =  _corners(half + step * j)
		for i in 8:
			if _face_shown(corners, i, j, ang, sense):
				shown.append([j, i])
	if shown.size() == _wrap_faces:
		return
	_wrap_faces = shown.size()
	var mesh =  _wrap.mesh as ArrayMesh
	mesh.clear_surfaces()
	if shown.is_empty():
		return
	var verts =  PackedVector3Array()
	var normals =  PackedVector3Array()
	var idx =  PackedInt32Array()
	for e in shown:
		var j: int = e[0]
		var i: int = e[1]
		var corners =  _corners(half + step * j)
		var yc =  - FOREARM_HALF + float(rings[j])
		var y0 =  yc - width * 0.5
		var y1 =  yc + width * 0.5
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 8]
		var n2 =  ((a + b) * 0.5).normalized()
		var n =  Vector3(n2.x, 0.0, n2.y)
		var base =  verts.size()
		verts.append_array([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)])
		normals.append_array([n, n, n, n])
		idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _wrap_mat)


func _edge_radius(alpha: float, h: float) -> float:
	var dx =  absf(cos(alpha))
	var dz =  absf(sin(alpha))
	var c =  float(_wrap_info.get("chamfer", 0.012))
	var r =  INF
	if dx > 0.0001:
		r = minf(r, h / dx)
	if dz > 0.0001:
		r = minf(r, h / dz)
	if dx + dz > 0.0001:
		r = minf(r, (2.0 * h - c) / (dx + dz))
	return r


func _draw_tail(state: String, ang: float, sense: float, arm: Node3D, roll: Node3D) -> void :
	_tail_mesh.clear_surfaces()
	if state == "off" or not roll.visible:
		_tail.visible = false
		return
	var width =  float(_wrap_info.get("width", 0.06))
	var from =  roll.global_position
	var to =  from + Vector3.DOWN * HANG
	var along =  roll.global_basis.y.normalized()
	if state == "wrap" and _wrap_set and sense != 0.0:
		var rings: Array = _wrap_info.get("rings", [])
		var j =  clampi(int(ang / TAU), 0, rings.size() - 1)
		var h =  float(_wrap_info.get("half", 0.058)) + float(_wrap_info.get("step", 0.0012)) * j
		var lead =  _wrap_phi + sense * ang
		var r =  _edge_radius(lead, h) + 0.001
		var yc =  - FOREARM_HALF + float(rings[j])
		to = arm.global_transform * Vector3(r * cos(lead), yc, - r * sin(lead))
		along = arm.global_basis.y.normalized()
	var side =  along * width * 0.5
	var n =  (to - from).cross(along).normalized()
	_tail.global_transform = Transform3D.IDENTITY
	_tail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _wrap_mat)
	for v in [from - side, to - side, to + side, from - side, to + side, from + side]:
		_tail_mesh.surface_set_normal(n)
		_tail_mesh.surface_add_vertex(v)
	_tail_mesh.surface_end()
	_tail.visible = true


func _track_drops(dt: float) -> void :
	if dt <= 0.0:
		return
	for key in DROPPABLE:
		if not _parts.has(key):
			continue
		var n =  _parts[key] as Node3D
		var now =  n.global_transform
		if _prev.has(key):
			_vel[key] = (now.origin - (_prev[key] as Transform3D).origin) / dt
		_prev[key] = now


func _drop(key: String) -> void :
	if not _parts.has(key) or not _prev.has(key) or not visible or _dropped.has(key):
		return
	var v: Vector3 = _vel.get(key, Vector3.ZERO)
	var base =  player.velocity if player != null else Vector3.ZERO
	var src =  _parts[key] as Node3D
	var riders =  _riders(key)
	var own =  _own_drop()
	if not GroundDrops.wanted(GroundDrops.MED, own):
		_dropped[key] = true
		for k in riders:
			_dropped[k] = true
			(_parts[k] as Node3D).visible = false
		return
	var rb =  _drop_copy(src, "Dropped" + key, _prev[key], v.limit_length(3.0) + base, float(DROP_MASSES.get(key, DROP_MASS)))
	rb.set_meta("surface", DROP_SURFACES.get(key, "wood"))
	_dropped[key] = true
	var inv =  src.global_transform.affine_inverse()
	for k in riders:
		var part =  _parts[k] as MeshInstance3D
		var mi =  part.duplicate() as MeshInstance3D
		for c in mi.get_children():
			c.free()
		mi.transform = inv * part.global_transform
		rb.add_child(mi)
		var box =  BoxShape3D.new()
		box.size = part.get_aabb().size.max(Vector3.ONE * LooseBody.MIN_BOX)
		var shape =  CollisionShape3D.new()
		shape.shape = box
		shape.transform = mi.transform * Transform3D(Basis.IDENTITY, part.get_aabb().get_center())
		rb.add_child(shape)
		_dropped[k] = true
		part.visible = false
	WeaponScope.show_to_optics(rb)
	GroundDrops.add(GroundDrops.MED, rb, own)


func _riders(key: String) -> Array:
	var out =  []
	var groups: Dictionary = def.sidecar.get("med", {}).get("groups", {})
	for k in groups.get(key, []):
		if _parts.has(k) and not _dropped.has(k) and (_parts[k] as Node3D).visible:
			out.append(k)
	if key != "Case":
		return out
	for k in _parts:
		if k == key or out.has(k) or _dropped.has(k) or not (_parts[k] as Node3D).visible:
			continue
		if _rides(k, key):
			out.append(k)
			for g in groups.get(k, []):
				if _parts.has(g) and not out.has(g) and not _dropped.has(g) and (_parts[g] as Node3D).visible:
					out.append(g)
	return out


func _rides(key: String, on: String) -> bool:
	if def.channel_state(clip, key + ".state", clip_t, "item") != "item":
		return false
	var dur =  def.clip_duration(clip) if def.has_clip(clip) else 0.0
	var t0 =  clip_t - CARRY_STEP if clip_t >= CARRY_STEP else minf(clip_t + CARRY_STEP, dur)
	var now =  def.sample(clip, on, clip_t).affine_inverse() * def.sample(clip, key, clip_t)
	var then =  def.sample(clip, on, t0).affine_inverse() * def.sample(clip, key, t0)
	return now.origin.distance_to(then.origin) < CARRY_RIGID


func _discard() -> void :
	_owed.clear()
	_spent = true
	for key in DROPPABLE:
		_drop(key)
	_hide_wrap()


func _sound(key: String, volume_db: float = 0.0) -> void :
	var id: String = SOUNDS.get(key, "")
	if id != "":
		Sfx.play_at(self, id, volume_db, "handling")
