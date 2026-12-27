class_name BlastTest
extends Node

const TAG =  "RDB2_BLAST_TEST"
const LOG =  "user://blast_test.log"
const GAME_SCENE =  "res://scenes/main.tscn"
const MAPS =  ["test", "town", "meadow"]
const ROUNDS =  [
	{"ahead": 8.0, "side": 0.0}, 
	{"ahead": 4.0, "side": 1.0}, 
	{"ahead": 15.0, "side": -2.0}, 
	{"ahead": 2.5, "side": 0.0, "dolls": 2}, 
	{"ahead": 6.0, "side": 0.0, "count": 3}, 
	{"ahead": 1.5, "side": 0.0}, 
]
const MENU_WAIT =  20.0
const LOAD_WAIT =  120.0
const SETTLE =  6.0
const AFTER =  3.5
const FUSE_WAIT =  8.0
const END_WAIT =  2.0

static var _running =  false

var _file: FileAccess
var _t0 =  0
var _worst =  0.0


static func wanted() -> bool:
	return OS.has_feature("blast_test") or OS.get_environment("RDB2_BLAST_TEST") == "1"


static func begin(tree: SceneTree) -> void :
	if _running:
		return
	_running = true
	if not Lang.chosen():
		Lang.choose("zh")
	GameSettings.onboarded = true
	GameSettings.gore_ack = true
	GameSettings.save()
	var t =  BlastTest.new()
	t.name = "BlastTest"
	tree.root.add_child.call_deferred(t)


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	_file = FileAccess.open(LOG, FileAccess.WRITE)
	_run()


func _process(dt: float) -> void :
	_worst = maxf(_worst, dt)


func _log(text: String) -> void :
	var line =  "%s %7.2f %s" % [TAG, (Time.get_ticks_msec() - _t0) / 1000.0, text]
	print(line)
	if _file != null:
		_file.store_line(line)
		_file.flush()


func _wait(seconds: float) -> void :
	await get_tree().create_timer(seconds, true, false, true).timeout


func _run() -> void :
	_log("start model=%s os=%s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()])
	_log("gpu=%s vendor=%s api=%s" % [RenderingServer.get_video_adapter_name(), 
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_api_version()])
	_log("render method=%s driver=%s build=%s" % [RenderingServer.get_current_rendering_method(), 
		RenderingServer.get_current_rendering_driver_name(), NetBuild.label()])
	_log("guard safe=%s lite=%s gl=%s" % [CompatGuard.blast_safe, CompatGuard.blast_lite, CompatGuard.running_gl])
	var waited =  0.0
	while BodyShaderCheck.result == BodyShaderCheck.Result.PENDING and waited < MENU_WAIT:
		await _wait(0.5)
		waited += 0.5
	_log("body_check result=%s tier=%d" % [BodyShaderCheck.Result.keys()[BodyShaderCheck.result], BodyShaderCheck.tier])
	for id in MAPS:
		if await _map(str(id)) == false:
			_log("map %s did not load" % id)
	_log("done")
	await _wait(END_WAIT)
	if _file != null:
		_file.close()
	get_tree().quit(0)


func _map(id: String) -> bool:
	_log("map %s loading" % id)
	MapCatalog.selected = id
	var entry =  MapCatalog.current()
	var old =  get_tree().current_scene
	var old_id =  old.get_instance_id() if old != null else 0
	LoadingScreen.to_scene(get_tree(), GAME_SCENE, MapCatalog.thumbnail(entry), str(entry.name))
	var waited =  0.0
	var main: Node = null
	while waited < LOAD_WAIT:
		await _wait(0.5)
		waited += 0.5
		main = get_tree().current_scene
		if main != null and main.get_instance_id() != old_id and main.scene_file_path == GAME_SCENE\
		and main.get("player") is Player and (main.get("player") as Player).is_inside_tree()\
		and BodyWarm.running == 0:
			break
		main = null
	if main == null:
		return false
	_log("map %s ready after %.1f s, settling" % [id, waited])
	await _wait(SETTLE)
	_log("map %s warm done %s" % [id, _stats()])
	for i in ROUNDS.size():
		if not is_instance_valid(main):
			return false
		await _round(main, id, i, ROUNDS[i])
	return true


func _round(main: Node, map_id: String, index: int, r: Dictionary) -> void :
	var player =  main.get("player") as Player
	if not is_instance_valid(player):
		_log("map %s round %d no player" % [map_id, index])
		return
	if player.bleeding != null and player.bleeding.dead:
		main.call("respawn_player")
		await _wait(2.0)
	player.pitch = -0.25
	var dolls =  int(r.get("dolls", 0))
	for d in dolls:
		var doll: Node = main.call("spawn_doll_for", player)
		_log("map %s round %d doll %d %s" % [map_id, index, d, "placed" if doll != null else "no room"])
		player.yaw += 0.6
	player.yaw -= 0.6 * dolls
	var count =  int(r.get("count", 1))
	var spots: Array[Vector3] = []
	for k in count:
		var side =  float(r.side) + (k - (count - 1) * 0.5) * 2.0
		spots.append(_spot(player, float(r.ahead), side))
	_log("map %s round %d throw count=%d ahead=%.1f at=%s" % [map_id, index, count, float(r.ahead), str(spots[0])])
	for at in spots:
		FragGrenade.launch(player, Transform3D(Basis.IDENTITY, at), Vector3(0.0, -0.5, 0.0))
	var waited =  0.0
	while not FragGrenade.live.is_empty() and waited < FUSE_WAIT:
		await _wait(0.1)
		waited += 0.1
	_worst = 0.0
	_log("map %s round %d boom" % [map_id, index])
	await _wait(0.5)
	_log("map %s round %d +0.5s %s" % [map_id, index, _stats()])
	await _wait(AFTER)
	_log("map %s round %d +%.1fs %s" % [map_id, index, AFTER + 0.5, _stats()])


func _spot(player: Player, ahead: float, side: float) -> Vector3:
	var fwd =  Vector3( - sin(player.yaw), 0.0, - cos(player.yaw))
	var right =  Vector3(cos(player.yaw), 0.0, - sin(player.yaw))
	var space =  player.get_world_3d().direct_space_state
	var chest =  player.global_position + Vector3.UP * 0.5
	var want =  chest + fwd * ahead + right * side
	var q =  PhysicsRayQueryParameters3D.create(chest, want)
	q.exclude = player.self_rids()
	var hit =  space.intersect_ray(q)
	if not hit.is_empty():
		want = (hit.position as Vector3) - (want - chest).normalized() * 0.5
	q = PhysicsRayQueryParameters3D.create(want + Vector3.UP * 1.0, want + Vector3.DOWN * 6.0)
	q.exclude = player.self_rids()
	hit = space.intersect_ray(q)
	if not hit.is_empty():
		return (hit.position as Vector3) + Vector3.UP * 0.3
	return want


func _stats() -> String:
	return "fps=%d worst_ms=%.0f mem_mb=%.0f vram_mb=%.0f" % [Engine.get_frames_per_second(), _worst * 1000.0, 
		OS.get_static_memory_usage() / 1048576.0, 
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0]
