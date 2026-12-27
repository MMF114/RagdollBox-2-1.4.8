










class_name Graphics
extends RefCounted

const OFF_ON =  ["关闭", "开启"]
const LEVELS =  ["关闭", "低", "中", "高"]
const SHADOW_NAMES =  ["关闭", "低", "中", "高", "最高"]


const AA_NAMES =  ["关闭", "FXAA", "MSAA 2×", "MSAA 4×"]


const FPS_NAMES =  ["不限", "30", "60", "120", "144", "240"]
const FPS_VALUES =  [0, 30, 60, 120, 144, 240]













const PRESET_NAMES =  ["极低", "低", "中", "高", "极高"]
const PRESETS: Array[Dictionary] = [
	{"ao": 0, "ssil": false, "shadows": 0, "aa": 0, "render_scale": 0.6, "glow": false, 
		"grass_density": 0, "grass_range": 0, "grass_detail": 0, "tree_detail": 0, "tree_range": 0, 
		"clouds_vol": false, "clouds_quality": 0, "water": 0, "sdfgi": false}, 
	{"ao": 0, "ssil": false, "shadows": 1, "aa": 1, "render_scale": 0.75, "glow": true, 
		"grass_density": 0, "grass_range": 1, "grass_detail": 0, "tree_detail": 0, "tree_range": 1, 
		"clouds_vol": false, "clouds_quality": 0, "water": 1, "sdfgi": false}, 
	{"ao": 1, "ssil": false, "shadows": 1, "aa": 1, "render_scale": 0.85, "glow": true, 
		"grass_density": 1, "grass_range": 1, "grass_detail": 1, "tree_detail": 1, "tree_range": 1, 
		"clouds_vol": false, "clouds_quality": 0, "water": 1, "sdfgi": false}, 
	{"ao": 2, "ssil": false, "shadows": 2, "aa": 3, "render_scale": 1.0, "glow": true, 
		"grass_density": 2, "grass_range": 2, "grass_detail": 1, "tree_detail": 2, "tree_range": 2, 
		"clouds_vol": false, "clouds_quality": 1, "water": 2, "sdfgi": false}, 
	{"ao": 3, "ssil": false, "shadows": 3, "aa": 3, "render_scale": 1.0, "glow": true, 
		"grass_density": 3, "grass_range": 3, "grass_detail": 1, "tree_detail": 2, "tree_range": 3, 
		"clouds_vol": false, "clouds_quality": 2, "water": 2, "sdfgi": false}, 
]



const AO_QUALITY =  [
	RenderingServer.ENV_SSAO_QUALITY_LOW, 
	RenderingServer.ENV_SSAO_QUALITY_LOW, 
	RenderingServer.ENV_SSAO_QUALITY_MEDIUM, 
	RenderingServer.ENV_SSAO_QUALITY_HIGH, 
]
const AO_HALF =  [true, true, false, false]


const AO_RADIUS =  0.8
const AO_INTENSITY =  2.0
const AO_POWER =  1.5
const AO_DETAIL =  0.6

const SSIL_QUALITY =  [
	RenderingServer.ENV_SSIL_QUALITY_LOW, 
	RenderingServer.ENV_SSIL_QUALITY_LOW, 
	RenderingServer.ENV_SSIL_QUALITY_MEDIUM, 
	RenderingServer.ENV_SSIL_QUALITY_HIGH, 
]
const SSIL_HALF =  true
const SSIL_RADIUS =  4.0
const SSIL_INTENSITY =  0.9




const SHADOW_SIZE =  [1024, 2048, 4096, 8192, 8192]
const SHADOW_SPLITS =  [
	DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 
	DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 
	DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 
	DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 
	DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 
]
const SHADOW_DISTANCE =  [45.0, 45.0, 100.0, 160.0, 160.0]
const SHADOW_FILTER =  [
	RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, 
	RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, 
	RenderingServer.SHADOW_QUALITY_SOFT_LOW, 
	RenderingServer.SHADOW_QUALITY_SOFT_HIGH, 
	RenderingServer.SHADOW_QUALITY_SOFT_HIGH, 
]
const SHADOW_ANGULAR =  [0.0, 0.0, 0.0, 0.0, 0.5]

const GI_WORLD =  &"gi_world"
const GI_KEEP =  &"gi_keep"
const GI_WATCHED =  &"gi_watched"
const GI_PROXIES =  &"gi_proxies"




static func set_preset(level: int) -> void :
	var row: Dictionary = PRESETS[clampi(level, 0, PRESETS.size() - 1)]
	GameSettings.ao = int(row.ao)
	GameSettings.ssil = bool(row.ssil)
	GameSettings.shadows = int(row.shadows)
	GameSettings.aa = int(row.aa)
	GameSettings.render_scale = float(row.render_scale)
	GameSettings.glow = bool(row.glow)
	GameSettings.grass_density = int(row.grass_density)
	GameSettings.grass_range = int(row.grass_range)
	GameSettings.grass_detail = int(row.grass_detail)
	GameSettings.tree_detail = int(row.tree_detail)
	GameSettings.tree_range = int(row.tree_range)
	GameSettings.clouds_volumetric = bool(row.clouds_vol)
	GameSettings.clouds_quality = int(row.clouds_quality)
	GameSettings.water_quality = int(row.water)
	GameSettings.sdfgi = bool(row.sdfgi)




static func preset_of() -> int:
	for i in PRESETS.size():
		if _on_preset(PRESETS[i]):
			return i
	return -1


static func _on_preset(row: Dictionary) -> bool:
	if GameSettings.ao != int(row.ao) or (GameSettings.ssil and GameSettings.ao > 0) != bool(row.ssil):
		return false
	if GameSettings.shadows != int(row.shadows) or GameSettings.aa != int(row.aa):
		return false
	if not is_equal_approx(GameSettings.render_scale, float(row.render_scale)):
		return false
	if GameSettings.grass_density != int(row.grass_density) or GameSettings.grass_range != int(row.grass_range):
		return false
	if GameSettings.grass_detail != int(row.grass_detail):
		return false
	if GameSettings.tree_detail != int(row.tree_detail) or GameSettings.tree_range != int(row.tree_range):
		return false
	if GameSettings.clouds_volumetric != bool(row.clouds_vol) or GameSettings.clouds_quality != int(row.clouds_quality):
		return false
	if GameSettings.water_quality != int(row.water) or GameSettings.sdfgi != bool(row.sdfgi):
		return false
	return GameSettings.glow == bool(row.glow)





static func apply(tree: SceneTree, scene: Node = null) -> void :
	if tree == null:
		return
	apply_display()
	apply_viewport(tree.root)
	var world: Node = scene if scene != null else tree.current_scene
	if world != null:
		apply_world(world)



static func apply_display() -> void :
	var on =  DisplayServer.VSYNC_MAILBOX if OS.has_feature("pc") else DisplayServer.VSYNC_ENABLED
	DisplayServer.window_set_vsync_mode(on if GameSettings.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = maxi(0, GameSettings.max_fps)
	if BackgroundRun.active():
		BackgroundRun.park()
	elif OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		var mode =  DisplayServer.window_get_mode()
		var full =  mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if full != GameSettings.fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if GameSettings.fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED)


static func apply_viewport(vp: Viewport) -> void :
	if vp == null:
		return
	match GameSettings.aa:
		1:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		2:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		3:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_scale = clampf(GameSettings.render_scale, 
		GameSettings.RENDER_SCALE_MIN, GameSettings.RENDER_SCALE_MAX)




static func apply_world(scene: Node) -> void :
	var env =  _environment(scene)
	var gi =  false
	if env != null:
		_apply_environment(env)
		gi = GameSettings.sdfgi and sdfgi_supported() and scene.has_meta(GI_WORLD)
		if gi:
			_gi_watch(scene)
		env.sdfgi_enabled = gi
	if scene.is_inside_tree():
		for p in scene.get_tree().get_nodes_in_group(GI_PROXIES):
			(p as Node3D).visible = gi
	var level =  clampi(GameSettings.shadows, 0, SHADOW_SIZE.size() - 1)
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE[level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(SHADOW_FILTER[level])
	for sun in _suns(scene):

		sun.shadow_enabled = level > 0 and not sun.get_meta("no_shadow", false)
		sun.directional_shadow_mode = SHADOW_SPLITS[level]
		sun.directional_shadow_max_distance = SHADOW_DISTANCE[level]
		sun.light_angular_distance = SHADOW_ANGULAR[level]
	GrassField.apply_settings(scene)
	TreeField.apply_settings(scene)
	SkyRig.apply_settings(scene)


static func _apply_environment(env: Environment) -> void :
	var ao =  clampi(GameSettings.ao, 0, AO_QUALITY.size() - 1)
	RenderingServer.environment_set_ssao_quality(AO_QUALITY[ao], AO_HALF[ao], 0.5, 2, 50.0, 300.0)
	env.ssao_enabled = ao > 0
	env.ssao_radius = AO_RADIUS
	env.ssao_intensity = AO_INTENSITY
	env.ssao_power = AO_POWER
	env.ssao_detail = AO_DETAIL



	RenderingServer.environment_set_ssil_quality(SSIL_QUALITY[ao], SSIL_HALF, 0.5, 4, 50.0, 300.0)
	env.ssil_enabled = GameSettings.ssil and ao > 0
	env.ssil_radius = SSIL_RADIUS
	env.ssil_intensity = SSIL_INTENSITY


	env.glow_enabled = GameSettings.glow


static func sdfgi_supported() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func gi_world(node: Node) -> void :
	if node != null:
		node.set_meta(GI_WORLD, true)


static func gi_keep(node: Node) -> void :
	if node != null:
		node.set_meta(GI_KEEP, true)


static func gi_proxy(light: Light3D) -> void :
	light.name = "GiProxy"
	light.light_cull_mask = 0
	light.shadow_enabled = false
	light.light_specular = 0.0
	light.visible = false
	light.set_meta(GI_KEEP, true)
	light.add_to_group(GI_PROXIES)


static func _gi_watch(scene: Node) -> void :
	if scene.has_meta(GI_WATCHED) or not scene.is_inside_tree():
		return
	scene.set_meta(GI_WATCHED, true)
	var tree =  scene.get_tree()
	if not tree.node_added.is_connected(_gi_sort):
		tree.node_added.connect(_gi_sort)
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		_gi_sort(n)
		for c in n.get_children():
			stack.append(c)


static func _gi_sort(n: Node) -> void :
	if n is GeometryInstance3D:
		var g =  n as GeometryInstance3D
		if g.gi_mode != GeometryInstance3D.GI_MODE_DISABLED:
			g.gi_mode = GeometryInstance3D.GI_MODE_STATIC if _gi_kept(n) else GeometryInstance3D.GI_MODE_DYNAMIC
	elif n is Light3D and not (n is DirectionalLight3D):
		(n as Light3D).light_bake_mode = Light3D.BAKE_DYNAMIC if n.has_meta(GI_KEEP) else Light3D.BAKE_DISABLED


static func _gi_kept(n: Node) -> bool:
	var p =  n
	while p != null:
		if p.has_meta(GI_KEEP):
			return true
		p = p.get_parent()
	return false


static func _environment(scene: Node) -> Environment:
	var node =  _find(scene, "WorldEnvironment")
	return (node as WorldEnvironment).environment if node != null else null


static func _suns(scene: Node) -> Array[DirectionalLight3D]:
	var out: Array[DirectionalLight3D] = []
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is DirectionalLight3D:
			out.append(n as DirectionalLight3D)
		for c in n.get_children():
			stack.append(c)
	return out


static func _find(scene: Node, type_name: String) -> Node:
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.is_class(type_name):
			return n
		for c in n.get_children():
			stack.append(c)
	return null
