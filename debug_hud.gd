




class_name DebugHUD
extends CanvasLayer

const MARGIN =  12


var player: Player

var dummy: TrainingDummy

var status: String = ""

var _label: Label
var _engine_name: String = ""
var _accum: float = 0.0






var _frames =  0
var _second =  0
var _real_fps =  0.0


func _ready() -> void :
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_engine_name = str(ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT"))

	_label = Label.new()
	_label.position = Vector2(MARGIN, MARGIN)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	visible = false
	_refresh()


func _process(delta: float) -> void :
	_frames += 1
	var now =  Time.get_ticks_usec()
	if _second == 0:
		_second = now
	elif now - _second >= 1000000:
		_real_fps = _frames * 1000000.0 / float(now - _second)
		_frames = 0
		_second = now
	_accum += delta
	if _accum < 0.1:
		return
	_accum = 0.0
	_refresh()


func _refresh() -> void :
	var proc_ms =  Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys_ms =  Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0

	var lines =  [
		"RagdollBox 2  |  player prototype", 
		"FPS %d (clock %d)   process %.2f ms   physics %.2f ms" % [
			Engine.get_frames_per_second(), roundi(_real_fps), proc_ms, phys_ms], 
		"physics: %s @ %d Hz   active bodies: %d" % [
			_engine_name, Engine.physics_ticks_per_second, 
			int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))], 
	]

	if player != null:
		var p =  player.global_position
		lines.append("pos (%.2f, %.2f, %.2f)   speed %.2f m/s   vy %.2f" % [
			p.x, p.y, p.z, player.debug_speed(), player.velocity.y])
		lines.append("anim: %-16s grounded %s   crouch %s   prone %s   realFP %s" % [
			player.anim_state(), 
			"Y" if player.is_on_floor() else "n", 
			"Y" if player.crouching else "n", 
			player.prone_name(), 
			"Y" if player.real_fp else "n"])
		lines.append("body: %s" % [
			player.ragdoll_state()])
		if player.grab != null and player.grab.grip != null:
			var g =  player.grab.grip
			lines.append("grab: %s   strain %.2f   %.0f cm behind" % [
				g.part.part_name, g.strain, g.separation * 100.0])
	if is_instance_valid(dummy) and dummy.controller != null:
		lines.append("dummy: %s" % dummy.controller.state_name())




	var fx =  get_tree().get_first_node_in_group(BloodFX.GROUP) as BloodFX
	if fx != null:
		var st =  fx.stats()
		lines.append("blood: %d tiles (%.0f MB)  %d runs  %d stains  %d drops  %d specks  %d puddles" % [
			int(st.tiles), float(st.tiles) * BloodFX.TILE_MB, int(st.runs), int(st.stains), 
			int(st.drops), int(st.specks), int(st.puddles)])
		lines.append("       physics %.2f ms   process %.2f ms   @ %d Hz" % [
			int(st.physics_us) / 1000.0, int(st.process_us) / 1000.0, GameSettings.blood_hz])

	if status != "":
		lines.append(status)
	if Net.active():
		lines.append(Net.status_line())
		var np =  NetPlayers.current
		if is_instance_valid(np) and Net.is_client():
			lines.append("     prediction: last err %.1f mm  corrections %d  worst %.0f mm" % [
				np.last_error * 1000.0, np.corrections, np.worst_correction * 1000.0])

	if TouchInput.active:
		_label.text = "\n".join(lines)
		return
	lines.append("")
	lines.append("WASD move   SHIFT run   SPACE jump   CTRL/C crouch   Z prone   mouse look")
	var slots =  ""
	if player != null:
		for i in range(player.weapons.size()):
			slots += "   %d %s" % [player.weapon_keys[i], player.weapons[i].def.id]
	lines.append("LMB fire   RMB aim   R reload%s (same key: holster/draw)" % slots)
	lines.append("F1 freecam (I: lock player / camera)   F2 bodycam   F3 HUD   F4 slow motion   F7 respawn   ESC menu")
	lines.append("Q knock down   K knock out")
	lines.append("E (hold) grab a doll and drag it   G spawn a doll in front")
	lines.append("N clear all blood")

	_label.text = "\n".join(lines)


func _unhandled_key_input(event: InputEvent) -> void :
	if Keys.pressed(event, "debug"):
		visible = not visible
		get_viewport().set_input_as_handled()
