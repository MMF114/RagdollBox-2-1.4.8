class_name FPToolGun
extends FPItem

const RANGE =  80.0
const COOLDOWN =  0.2
const KICK_TIME =  0.18
const KICK_PITCH =  deg_to_rad(5.0)
const KICK_BACK =  0.022
const GLOW_DECAY =  5.5
const HEAT_DECAY =  1.6
const METAL =  Color(0.26, 0.27, 0.29)
const SHOT_SOUND =  ["tool_shot_spawn", "tool_shot_delete", "tool_shot_spawn"]
const SHOT_DB =  [-9.0, -12.0, -6.0]
const EQUIP_DB =  -14.0
const DRAG_START_DB =  -10.0
const DRAG_END_DB =  -14.0
const MODE_NAMES =  ["生成", "拖拽", "沙箱"]
const MODE_ICONS =  ["spawn", "drag", "sandbox"]
const SUB_FIRE =  ["wind"]
const SUB_ADS =  ["suck"]
const SUB_FIRE_TEXT =  ["吹"]
const SUB_ADS_TEXT =  ["吸"]
const ARM_W =  ["Arm_R.w", "Arm_L.w"]

enum {SPAWN, DRAG, SANDBOX}

static var chosen =  SPAWN
static var chosen_sub =  0

var mode =  SPAWN
var sub =  0
var wheel =  0

var _grip_local: Array[Transform3D] = []
var _fire_point: Node3D
var _glow: MeshInstance3D
var _light: OmniLight3D
var _cool =  0.0
var _kick =  0.0
var _flare =  0.0
var _heat =  0.0
var _kind =  ToolFX.SPAWN
var _trigger_was =  false
var _ads_was =  false
var _drag_fx: ToolDragFX
var _drag_was =  false
var _launch_key_was =  false
var _quiet_end =  false


func setup(item_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	super.setup(item_def, owner_player, arm_ik)
	for key in WeaponDef.HAND_KEYS:
		_grip_local.append(def.sockets.get("IK_Grip_" + key, Transform3D.IDENTITY))
	_build_visual()
	SpawnCatalog.warm(SpawnCatalog.selected)
	if owner_player.role == Player.Role.LOCAL:
		mode = mini(chosen, modes() - 1)
		sub = chosen_sub if Sandbox.SUBS.has(chosen_sub) else int(Sandbox.SUBS[0])
	elif not Sandbox.SUBS.has(sub):
		sub = int(Sandbox.SUBS[0])
	_drag_fx = ToolDragFX.new()
	_drag_fx.name = "DragFX"
	add_child(_drag_fx)


func _build_visual() -> void :
	var inst =  def.fp_scene.instantiate()
	weapon = inst.get_node("FP_Root/" + def.root_name) as Node3D
	_clear_owner(weapon)
	weapon.get_parent().remove_child(weapon)
	inst.free()
	add_child(weapon)
	weapon.transform = Transform3D.IDENTITY
	_fire_point = weapon.get_node_or_null("FirePoint")
	_dress(weapon)
	if _fire_point != null:
		_glow = MeshInstance3D.new()
		_glow.name = "Glow"
		var q =  QuadMesh.new()
		q.size = Vector2(2.0, 2.0)
		var m =  ShaderMaterial.new()
		m.shader = preload("res://resources/fx/shaders/tool_glow.gdshader")
		q.material = m
		_glow.mesh = q
		_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow.custom_aabb = AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2))
		_fire_point.add_child(_glow)
		_light = OmniLight3D.new()
		_light.name = "Light"
		_light.shadow_enabled = false
		_light.omni_range = 1.8
		_light.omni_attenuation = 1.6
		_light.light_energy = 0.0
		_light.visible = false
		_fire_point.add_child(_light)
	WeaponScope.hide_from_optics(weapon)


func _dress(root: Node) -> void :
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		for s in range(mi.mesh.get_surface_count()):
			var src =  mi.get_active_material(s) as StandardMaterial3D
			if src == null:
				continue
			var m =  src.duplicate() as StandardMaterial3D
			var lum =  src.albedo_color.get_luminance()
			if lum < 0.2:
				m.metallic = 0.0
				m.roughness = 0.72
			else:
				m.albedo_color = src.albedo_color.lerp(METAL, 0.25)
				m.metallic = 0.7
				m.roughness = 0.36
			mi.set_surface_override_material(s, m)


func update(dt: float, eye: Vector3, view_pitch: float, yaw: float, body: Transform3D) -> void :
	if def == null:
		return
	dt = minf(dt, 1.0 / 30.0)
	_tick_equip(dt)
	_pocket_clip()
	var e =  smoothstep(0.0, 1.0, _equip_k)
	var two: bool = def.sidecar.hold.two_handed
	if clip != "":
		ik.arm_weight = 1.0
		ik.twist_weight = _chan("Body.twist_w", 1.0) if two else 0.0
	else:
		ik.arm_weight = e
		ik.twist_weight = e if two else 0.0
	_cool -= dt
	_kick = move_toward(_kick, 0.0, dt / KICK_TIME)
	_flare = maxf(0.0, _flare - dt * GLOW_DECAY)
	_heat = maxf(0.0, _heat - dt * HEAT_DECAY)
	_tick_glow()
	_tick_drag(dt)
	if not visible:
		aim_valid = false
		_trigger_was = trigger
		_ads_was = ads
		return

	var hold =  Transform3D(Basis.from_euler(Vector3(hold_pitch(view_pitch), yaw, 0.0)), eye)
	var w_fp: Transform3D = _clip_weapon() if _pocket() else _holster_drop(e) * def.rest["weapon"]
	if _kick > 0.0:
		var k =  _kick * _kick
		var pivot =  w_fp * _grip_local[0].origin
		var rot =  Basis(w_fp.basis.x.normalized(), KICK_PITCH * k)
		w_fp = Transform3D(rot, pivot - rot * pivot) * w_fp
		w_fp.origin += w_fp.basis.z.normalized() * KICK_BACK * k
	w_fp = motion.update(dt, player, view_pitch, yaw, 0.0, _equip_k < 1.0, false, 
		w_fp * _grip_local[0].origin) * w_fp

	_place_hands(dt, hold, body, w_fp)
	if clip != "":
		for i in 2:
			ik.arm_weights[i] = clampf(_chan(ARM_W[i], 1.0), 0.0, 1.0)
		var h =  def.sample(clip, "IK_Hand_R", clip_t)
		global_transform = ik.hand_sockets[0] * (h.affine_inverse() * def.sample(clip, "weapon", clip_t))
		weapon.visible = def.channel_state(clip, "ToolGun.state", clip_t, "hand_R") != "hidden"
	else:
		w_fp.origin += _relief
		global_transform = hold * w_fp
		weapon.visible = true

	_update_aim_point()
	if _equip_k >= 1.0 and _cool <= 0.0 and mode == SPAWN:
		if ads and not _ads_was:
			_fire(ToolFX.SPAWN)
		elif trigger and not _trigger_was:
			_fire(ToolFX.DELETE)
	_trigger_was = trigger
	_ads_was = ads


func toggle_equip() -> void :
	equipped = not equipped


func _pocket() -> bool:
	return def.has_clip("draw") and def.has_clip("stow")


func _draw_time() -> float:
	return def.clip_duration("draw") if _pocket() else EQUIP_TIME


func _holster_time() -> float:
	return def.clip_duration("stow") if _pocket() else EQUIP_TIME


func _grab_k() -> float:
	if not _pocket():
		return -1.0
	var keys =  def._channel("draw", "ToolGun.state")
	var t =  float(keys[keys.size() - 1][0]) if not keys.is_empty() else 0.0
	return t / maxf(def.clip_duration("draw"), 0.01)




func _pocket_clip() -> void :
	if not _pocket():
		return
	if _equip_k >= 1.0 or _equip_k <= 0.0:
		if clip == "draw" or clip == "stow":
			clip = ""
		return
	var want =  "draw" if equipped else "stow"
	if clip != want:
		if clip == "draw" or clip == "stow":
			_cut_clip = clip
			_cut_t = clip_t
			_cut_k = 1.0
		clip = want
	clip_t = _equip_k * def.clip_duration("draw") if equipped else (1.0 - _equip_k) * def.clip_duration("stow")


func _chan(channel: String, fallback: float) -> float:
	var a =  def.channel_float(clip, channel, clip_t, fallback)
	if _cut_k <= 0.0 or _cut_clip == "" or not def.has_clip(_cut_clip):
		return a
	return lerpf(a, def.channel_float(_cut_clip, channel, _cut_t, fallback), _cut_w())


func perm_for(button: int) -> String:
	if mode == SANDBOX:
		return "sandbox"
	if mode == DRAG:
		return "grab"
	return "delete" if button == 0 else RoomRules.place_perm(SpawnCatalog.selected)


static func modes() -> int:
	return SANDBOX if Net.active() else SANDBOX + 1


func set_mode(m: int) -> void :
	m = clampi(m, SPAWN, modes() - 1)
	if m == mode:
		return
	if player != null and player.drag != null and player.drag.holding():
		player.drag.release()
	mode = m
	trigger = false
	ads = false
	if player != null and player.role == Player.Role.LOCAL:
		chosen = m


func scroll(step: int) -> void :
	wheel = (wheel + step) & 63


func act() -> int:
	if mode == SANDBOX:
		return mode | (sub << 2)
	return mode | (wheel << 2)


func read_act(code: int) -> void :
	var m =  mini(code & 3, modes() - 1)
	if m != mode:
		set_mode(m)
	if m == SANDBOX:
		set_sub((code >> 2) & 3)
	else:
		wheel = (code >> 2) & 63


func next_sub() -> void :
	var at =  Sandbox.SUBS.find(sub)
	set_sub(int(Sandbox.SUBS[(at + 1) % Sandbox.SUBS.size()]))


func set_sub(s: int) -> void :
	s = posmod(s, Sandbox.SLOTS)
	if not Sandbox.SUBS.has(s):
		s = int(Sandbox.SUBS[0])
	if s == sub:
		return
	sub = s
	trigger = false
	ads = false
	if player != null and player.role == Player.Role.LOCAL:
		chosen_sub = s


func muzzle() -> Node3D:
	return _fire_point if _fire_point != null else self


func face() -> int:
	return mode * 8 + sub


func button_icon(button: int) -> String:
	if mode == SANDBOX:
		return SUB_FIRE[sub] if button == 0 else SUB_ADS[sub]
	if mode == DRAG:
		return "drag" if button == 0 else "freeze"
	return "delete" if button == 0 else "spawn"


func blowing() -> void :
	_kind = ToolFX.DRAG
	_heat = maxf(_heat, 0.8)


func dragging() -> bool:
	return mode == DRAG and player != null and player.drag != null and player.drag.view_point() != null


func drag_started(at: Vector3, thawed: bool) -> void :
	var src: Node3D = _fire_point if _fire_point != null else self
	_kind = ToolFX.DRAG
	_flare = 1.0
	_heat = 1.0
	_kick = 0.5
	Sfx.play_at(src, "tool_drag_start", DRAG_START_DB, "tool")
	ToolFX.of(self).grab_burst(at, src.global_position)
	if thawed:
		ToolFX.of(self).freeze(at, false)
		NetItems.froze(at, false)


func launched(at: Vector3, dir: Vector3) -> void :
	show_fire(ToolFX.DRAG, at, dir)
	var src: Node3D = _fire_point if _fire_point != null else self
	ToolFX.of(self).grab_burst(at, src.global_position)
	NetItems.tool_fired(self, ToolFX.DRAG, at)


func drag_ended(_at: Variant) -> void :
	var src: Node3D = _fire_point if _fire_point != null else self
	Sfx.play_at(src, "tool_drag_end", DRAG_END_DB, "tool")


func _tick_drag(dt: float) -> void :
	if _drag_fx == null:
		return
	var to: Variant = null
	if visible and player != null and player.drag != null:
		to = player.drag.view_point()
	var src: Node3D = _fire_point if _fire_point != null else self
	var aim =  - player.camera.global_basis.z if player.role == Player.Role.LOCAL else - src.global_basis.z
	_drag_fx.tick(dt, src.global_position, aim, to, player.drag.load_now() if player.drag != null else 0.0)
	if to != null:
		_kind = ToolFX.DRAG
		_heat = maxf(_heat, 0.6)
	if Net.is_client() and player.role == Player.Role.LOCAL:
		var key =  mode == DRAG and (Keys.held("launch") or TouchInput.launch) and player.has_focus()
		if key and not _launch_key_was and to != null:
			var at: Vector3 = to
			show_fire(ToolFX.DRAG, at, (at - src.global_position).normalized())
			ToolFX.of(self).grab_burst(at, src.global_position)
			_quiet_end = true
		_launch_key_was = key
	if Net.is_client():
		if to != null and not _drag_was:
			drag_started(to as Vector3, false)
		elif to == null and _drag_was:
			if not _quiet_end:
				drag_ended(null)
			_quiet_end = false
	_drag_was = to != null


func _rest_hand(i: int) -> Transform3D:
	return _grip_local[i]


func _tick_glow() -> void :
	if _glow == null:
		return
	var tint: Color = ToolFX.CORE[_kind].lerp(ToolFX.GLOW[_kind], 0.5)
	var hot =  Color(1.0, 0.42, 0.12)
	var g =  _flare + _heat * 0.12
	_glow.set_instance_shader_parameter("glow", g)
	_glow.set_instance_shader_parameter("tint", tint.lerp(hot, clampf(1.0 - _flare * 2.0, 0.0, 1.0)))
	_light.visible = _flare > 0.01
	_light.light_color = ToolFX.LIGHT[_kind]
	_light.light_energy = 1.4 * _flare * _flare


func _update_aim_point() -> void :
	if player.role != Player.Role.LOCAL:
		aim_valid = false
		return
	var cam =  player.camera
	var from =  cam.global_position
	var to =  from - cam.global_basis.z * RANGE
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = player.self_rids()
	var hit =  get_world_3d().direct_space_state.intersect_ray(q)
	aim_point = hit.position if not hit.is_empty() else to
	aim_valid = true


func _fire(kind: int) -> void :
	if player.role != Player.Role.LOCAL:
		return
	var cam =  player.camera
	var id =  SpawnCatalog.selected
	var tune =  SpawnTune.mine(id) if kind == ToolFX.SPAWN else {}
	if Net.is_client() and not tune.is_empty():
		var kept =  RoomRules.tune_for(Net.local_id(), tune)
		var denied =  PackedStringArray()
		for key in tune:
			var title =  Lang.t(str(RoomRules.PERM_NAMES[RoomRules.tune_perm(str(key))]))
			if not kept.has(key) and not denied.has(title):
				denied.append(title)
		if not denied.is_empty():
			player._show_hint(Lang.t("无权限：%s") % "、".join(denied), HintIcon.Icon.LOCK)
		tune = kept
	perform(kind, id, cam.global_position, - cam.global_basis.z, tune)


func perform(kind: int, id: String, from: Vector3, dir: Vector3, tune: Dictionary = {}) -> void :
	var q =  PhysicsRayQueryParameters3D.create(from, from + dir * RANGE)
	q.exclude = player.self_rids()
	var space =  get_world_3d().direct_space_state
	var hit =  space.intersect_ray(q)
	var to: Vector3 = hit.position if not hit.is_empty() else from + dir * RANGE
	var arrive =  Callable()
	var scale =  float(SpawnTune.resolved(id, tune).get("scale", 1.0)) if tune.has("scale") else 1.0
	if kind == ToolFX.SPAWN and SpawnCatalog.is_vehicle(id) and RoomRules.vehicles_full(get_tree()):
		if player.role == Player.Role.LOCAL:
			player._show_hint("载具已达上限", HintIcon.Icon.FULL)
		return
	if Net.is_client():
		if kind == ToolFX.SPAWN:
			if RoomRules.place_wait(player.peer) > 0.0:
				player._show_hint(RoomRules.place_hint(player.peer), HintIcon.Icon.WAIT)
				return
			if SpawnCatalog.placement(id, hit, atan2( - dir.x, - dir.z), space, player.self_rids(), scale) != null:
				RoomRules.take_place(player.peer)
		NetItems.send_tool(self, kind, id, from, dir, tune)
	elif kind == ToolFX.SPAWN:
		if not ModScripts.can_spawn(id, to, player):
			return
		var face =  atan2( - dir.x, - dir.z)
		var xf = SpawnCatalog.placement(id, hit, face, space, player.self_rids(), scale)
		if xf != null:
			if RoomRules.live_full(get_tree(), NetGunsmith.peer_of(player), id):
				return
			if not RoomRules.take_place(player.peer):
				if player.role == Player.Role.LOCAL:
					player._show_hint(RoomRules.place_hint(player.peer), HintIcon.Icon.WAIT)
				return
			arrive = _spawn.bind(id, xf as Transform3D, to, tune)
			Achievements.placed(player, id)
	else:
		var target =  SpawnCatalog.deletable(hit.get("collider"), player)
		if target != null:
			arrive = _delete.bind(target, to)
	show_fire(kind, to, dir, arrive)
	NetItems.tool_fired(self, kind, to)


func show_fire(kind: int, to: Vector3, dir: Vector3, arrive =  Callable()) -> void :
	_cool = COOLDOWN
	_kick = 1.0
	_flare = 1.0
	_heat = 1.0
	_kind = kind
	var fx =  ToolFX.of(self)
	var src: Node3D = _fire_point if _fire_point != null else self
	Sfx.play_at(src, SHOT_SOUND[kind], SHOT_DB[kind], "tool")
	fx.beam(src, to, kind, arrive)
	fx.muzzle(src.global_position, dir, player.velocity, kind)


func _spawn(id: String, xf: Transform3D, at: Vector3, tune: Dictionary = {}) -> void :
	var node =  SpawnCatalog.create(id, self)
	if node == null:
		return
	if node is PropBoard and Net.active() and player.peer != 1:
		(node as PropBoard).owner_key = PropBoard.key_of(player.peer)
	SpawnCatalog.put(node, id, xf)
	SpawnTune.apply(node, id, tune)
	ToolFX.of(self).materialize(node, at)
	NetItems.spawned(node, id, at)
	if ModScripts.wants("spawn"):
		ModScripts.spawned(node, id, player)


func _delete(target, at: Vector3) -> void :
	if not is_instance_valid(target) or (target as Node).is_queued_for_deletion():
		return
	var grip =  player.grab.grip if player.grab != null else null
	if target is TrainingDummy and grip != null and is_instance_valid(grip.part)\
	and grip.part.ragdoll == (target as TrainingDummy).ragdoll:
		player.grab.release()
	NetItems.deleted(target as Node, at)
	ToolFX.of(self).dematerialize(target as Node3D, at)


func _sound(key: String, _volume_db: float = 0.0) -> void :
	if key == "draw":
		Sfx.play_at(self, "tool_equip", EQUIP_DB, "tool")


func hud_text() -> String:
	if mode == SANDBOX:
		return "%s  ·  %s  ·  %s" % [Lang.t(Loadout.TOOL_NAME), Lang.t(MODE_NAMES[SANDBOX]), Lang.t(Sandbox.TOOL_NAMES[sub])]
	if mode == DRAG:
		return "%s  ·  %s" % [Lang.t(Loadout.TOOL_NAME), Lang.t(MODE_NAMES[DRAG])]
	return "%s  ·  %s" % [Lang.t(Loadout.TOOL_NAME), SpawnCatalog.display_name(SpawnCatalog.selected)]
