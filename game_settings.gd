









class_name GameSettings
extends RefCounted

const PATH =  "user://settings.cfg"




const FOV_DEFAULT =  75.0
const FOV_MIN =  50.0
const FOV_MAX =  90.0


const SENSITIVITY_DEFAULT =  1.0
const SENSITIVITY_MIN =  0.2
const SENSITIVITY_MAX =  3.0




const TOUCH_MODE_DEFAULT =  0



const TOUCH_SENSITIVITY_DEFAULT =  1.0
const TOUCH_SENSITIVITY_MIN =  0.2
const TOUCH_SENSITIVITY_MAX =  3.0
const GYRO_OFF =  0
const GYRO_ADS =  1
const GYRO_ALWAYS =  2
const GYRO_DEFAULT =  GYRO_OFF
const GYRO_SENSITIVITY_DEFAULT =  1.0
const GYRO_SENSITIVITY_MIN =  0.2
const GYRO_SENSITIVITY_MAX =  3.0
const PAD_ON_DEFAULT =  true
const PAD_GLYPHS_DEFAULT =  0
const PAD_SENSITIVITY_DEFAULT =  1.0
const PAD_SENSITIVITY_MIN =  0.2
const PAD_SENSITIVITY_MAX =  3.0
const PAD_ADS_DEFAULT =  0.6
const PAD_ADS_MIN =  0.2
const PAD_ADS_MAX =  1.5
const PAD_DEAD_LEFT_DEFAULT =  0.15
const PAD_DEAD_RIGHT_DEFAULT =  0.12
const PAD_DEAD_MIN =  0.02
const PAD_DEAD_MAX =  0.4
const PAD_ASSIST_DEFAULT =  true
const PAD_VIBRATION_DEFAULT =  1.0



const FP_RAGDOLL_DEFAULT =  false
const RAGDOLL_DEATH_DEFAULT =  false
const SLOW_MOTION_DEFAULT =  false
const POSSESS_DEFAULT =  false
const SHOW_PING_DEFAULT =  true
const CROSSHAIR_DEFAULT =  1
const SHOTGUN_CROSS_DEFAULT =  0
const KEY_HINTS_DEFAULT =  true
const BODY_HUD_DEFAULT =  true
const BODY_LOOK_DEFAULT =  false
const CHAT_FILTER_DEFAULT =  false
const CHAT_FILTER_MODE_DEFAULT =  0
const CHAT_FILTER_OTHER_DEFAULT =  true




const AO_DEFAULT =  2
const SSIL_DEFAULT =  false
const SDFGI_DEFAULT =  false
const SHADOWS_DEFAULT =  2
const AA_DEFAULT =  3
const GLOW_DEFAULT =  true
const VSYNC_DEFAULT =  true
const FULLSCREEN_DEFAULT =  false


const RENDER_SCALE_DEFAULT =  1.0
const RENDER_SCALE_MIN =  0.5
const RENDER_SCALE_MAX =  1.0


const MAX_FPS_DEFAULT =  0
const MAX_FPS_MIN =  30
const MAX_FPS_MAX =  300











const BLOOD_SIZE_DEFAULT =  1.0
const BLOOD_SIZE_MIN =  0.5
const BLOOD_SIZE_MAX =  5.0










const BLOOD_TRAIL_DEFAULT =  2
const BLOOD_TYPE_DEFAULT =  2
const BLOOD_MIST_DEFAULT =  true
const BLOOD_BLOB_DEFAULT =  true
const BLOOD_QUALITY_DEFAULT =  1
const BLOOD_PRECISION_DEFAULT =  1
const BLOOD_HZ_DEFAULT =  30




















const PHYSICS_HZ_NAMES =  ["30", "60", "90", "120", "144"]
const PHYSICS_HZ_VALUES =  [30, 60, 90, 120, 144]
const PHYSICS_HZ_DEFAULT =  60
const PHYSICS_BUDGET_NAMES =  ["2", "4", "8", "16"]
const PHYSICS_BUDGET_VALUES =  [2, 4, 8, 16]
const PHYSICS_BUDGET_DEFAULT =  2
const PHYSICS_CCD_DEFAULT =  true

const CCD_GROUP =  &"ccd_bodies"
const DOLL_OPTIMIZE_DEFAULT =  true
const NPC_FAR_LOD_DEFAULT =  true
const NPC_STEP_POSE_DEFAULT =  false
const STANCE_PHYSICS_DEFAULT =  false
const DRAMATIC_RAGDOLL_DEFAULT =  false
const BLOOD_ON_DEFAULT =  true
const RESPECT_DEAD_DEFAULT =  false
const GORE_ON_DEFAULT =  true
const DISMEMBER_DEFAULT =  true
const DETAILED_DOLLS_NAMES =  ["4", "6", "8", "12", "16", "24", "无限"]
const DETAILED_DOLLS_VALUES =  [4, 6, 8, 12, 16, 24, 0]
const DETAILED_DOLLS_DEFAULT =  8
const LIVE_DOLLS_NAMES =  ["4", "6", "8", "12", "16", "24", "32", "无限"]
const LIVE_DOLLS_VALUES =  [4, 6, 8, 12, 16, 24, 32, 0]
const LIVE_DOLLS_DEFAULT =  12
const GRASS_ON_DEFAULT =  true
const GRASS_DENSITY_DEFAULT =  2
const GRASS_RANGE_DEFAULT =  2
const GRASS_DETAIL_DEFAULT =  1
const GRASS_BEND_DEFAULT =  true
const TREE_DETAIL_DEFAULT =  2
const TREE_RANGE_DEFAULT =  2
const TREE_SHADOWS_DEFAULT =  true
const TREE_WIND_DEFAULT =  true
const CLOUDS_VOLUMETRIC_DEFAULT =  false
const CLOUDS_QUALITY_DEFAULT =  1
const SKY_PARALLAX_DEFAULT =  false
const WATER_QUALITY_DEFAULT =  2
const WATER_QUALITY_MOBILE =  1
const WATER_BLOOD_DEFAULT =  1














const GORE_MODE_DEFAULT =  0
const GORE_VOXEL_DEFAULT =  1
const GORE_SMOOTH_DEFAULT =  2
const GORE_THROUGH_DEFAULT =  true








const HOLE_SIZE_DEFAULT =  1.0
const HOLE_SIZE_MIN =  0.5
const HOLE_SIZE_MAX =  3.0
const MARK_SIZE_DEFAULT =  1.0
const MARK_SIZE_MIN =  0.5
const MARK_SIZE_MAX =  3.0
const MARK_COUNT_DEFAULT =  1




const VOLUME_DEFAULT =  0.8
const VOLUME_WEAPONS_DEFAULT =  1.0
const VOLUME_EXPLOSIONS_DEFAULT =  1.0
const VOLUME_WORLD_DEFAULT =  1.0
const VOLUME_UI_DEFAULT =  1.0
const VOLUME_AMBIENCE_DEFAULT =  1.0
const VOLUME_VOICE_DEFAULT =  1.0
const NPC_VOICE_DEFAULT =  true



const GORE_ACK_DEFAULT =  false

const DROP_KEYS =  ["casing", "mag", "grenade", "med", "debris"]
const DROP_COUNT_VALUES =  {
	"casing": [20, 40, 80, 160, 320, 640, 0], 
	"mag": [6, 12, 24, 48, 96, 0], 
	"grenade": [8, 16, 32, 64, 0], 
	"med": [12, 24, 48, 96, 0], 
	"debris": [32, 64, 128, 256, 512, 0], 
}
const DROP_COUNT_DEFAULTS =  {"casing": 80, "mag": 24, "grenade": 16, "med": 24, "debris": 128}
const DROP_LIFE_NAMES =  ["30 秒", "1 分钟", "2 分钟", "5 分钟", "10 分钟", "永久"]
const DROP_LIFE_VALUES =  [30, 60, 120, 300, 600, 0]
const DROP_LIFE_DEFAULT =  0
const DROP_RANGE_NAMES =  ["25 米", "50 米", "100 米", "无限"]
const DROP_RANGE_VALUES =  [25, 50, 100, 0]
const DROP_RANGE_DEFAULT =  0
const DROP_OTHERS_DEFAULT =  true
const DROP_SHADOWS_DEFAULT =  true

const FX_KEYS =  ["injury", "flash", "concussion", "dizziness", "eyes", "heartbeat", "knockout", 
	"death", "hypoxia", "echo", "heartbeat_audio", "hearing", "tinnitus", "aim_sway", "water_view", "water_runoff"]
const FX_STRENGTH_DEFAULT =  1.0
const FX_STRENGTH_MIN =  0.25
const FX_STRENGTH_MAX =  1.5

const BODYCAM_FOV_MIN =  -30.0
const BODYCAM_FOV_MAX =  40.0
const BODYCAM_K_MAX =  2.0
const BODYCAM_MOUNT_DEFAULT =  0
const BODYCAM_KEYS =  ["warp", "aberration", "vignette", "grain", "shake", "lag", "recoil"]

static var fov: float = FOV_DEFAULT
static var fov_override =  0.0
static var sensitivity: float = SENSITIVITY_DEFAULT
static var touch_mode: int = TOUCH_MODE_DEFAULT
static var touch_sensitivity: float = TOUCH_SENSITIVITY_DEFAULT
static var gyro: int = GYRO_DEFAULT
static var gyro_sensitivity: float = GYRO_SENSITIVITY_DEFAULT
static var gyro_invert: int = 0
static var pad_on: bool = PAD_ON_DEFAULT
static var pad_glyphs: int = PAD_GLYPHS_DEFAULT
static var pad_sensitivity: float = PAD_SENSITIVITY_DEFAULT
static var pad_ads: float = PAD_ADS_DEFAULT
static var pad_invert: bool = false
static var pad_dead_left: float = PAD_DEAD_LEFT_DEFAULT
static var pad_dead_right: float = PAD_DEAD_RIGHT_DEFAULT
static var pad_assist: bool = PAD_ASSIST_DEFAULT
static var pad_vibration: float = PAD_VIBRATION_DEFAULT
static var pad_crouch: int = 0
static var pad_sprint: int = 0
static var fp_ragdoll: bool = FP_RAGDOLL_DEFAULT
static var ragdoll_death: bool = RAGDOLL_DEATH_DEFAULT
static var slow_motion: bool = SLOW_MOTION_DEFAULT
static var possess: bool = POSSESS_DEFAULT
static var show_ping: bool = SHOW_PING_DEFAULT
static var crosshair: int = CROSSHAIR_DEFAULT
static var shotgun_cross: int = SHOTGUN_CROSS_DEFAULT
static var key_hints: bool = KEY_HINTS_DEFAULT
static var body_hud: bool = BODY_HUD_DEFAULT
static var body_look: bool = BODY_LOOK_DEFAULT
static var chat_filter: bool = CHAT_FILTER_DEFAULT
static var chat_filter_mode: int = CHAT_FILTER_MODE_DEFAULT
static var chat_filter_other: bool = CHAT_FILTER_OTHER_DEFAULT

static var ao: int = AO_DEFAULT
static var ssil: bool = SSIL_DEFAULT
static var sdfgi: bool = SDFGI_DEFAULT
static var shadows: int = SHADOWS_DEFAULT
static var aa: int = AA_DEFAULT
static var render_scale: float = RENDER_SCALE_DEFAULT
static var glow: bool = GLOW_DEFAULT
static var vsync: bool = VSYNC_DEFAULT
static var fullscreen: bool = FULLSCREEN_DEFAULT
static var max_fps: int = MAX_FPS_DEFAULT
static var grass_on: bool = GRASS_ON_DEFAULT
static var grass_density: int = GRASS_DENSITY_DEFAULT
static var grass_range: int = GRASS_RANGE_DEFAULT
static var grass_detail: int = GRASS_DETAIL_DEFAULT
static var grass_bend: bool = GRASS_BEND_DEFAULT
static var tree_detail: int = TREE_DETAIL_DEFAULT
static var tree_range: int = TREE_RANGE_DEFAULT
static var tree_shadows: bool = TREE_SHADOWS_DEFAULT
static var tree_wind: bool = TREE_WIND_DEFAULT
static var clouds_volumetric: bool = CLOUDS_VOLUMETRIC_DEFAULT
static var clouds_quality: int = CLOUDS_QUALITY_DEFAULT
static var sky_parallax: bool = SKY_PARALLAX_DEFAULT
static var water_quality: int = WATER_QUALITY_DEFAULT
static var water_blood: int = WATER_BLOOD_DEFAULT

static var blood_size: float = BLOOD_SIZE_DEFAULT
static var blood_trail: int = BLOOD_TRAIL_DEFAULT
static var blood_type: int = BLOOD_TYPE_DEFAULT
static var blood_mist: bool = BLOOD_MIST_DEFAULT
static var blood_blob: bool = BLOOD_BLOB_DEFAULT
static var blood_lowres: bool = false
static var blood_quality: int = BLOOD_QUALITY_DEFAULT
static var blood_precision: int = BLOOD_PRECISION_DEFAULT
static var blood_hz: int = BLOOD_HZ_DEFAULT
static var blood_film: int = 0

static var gore_mode: int = GORE_MODE_DEFAULT
static var gore_voxel: int = GORE_VOXEL_DEFAULT
static var gore_smooth: int = GORE_SMOOTH_DEFAULT
static var gore_through: bool = GORE_THROUGH_DEFAULT
static var hole_size: float = HOLE_SIZE_DEFAULT
static var mark_size: float = MARK_SIZE_DEFAULT
static var mark_count: int = MARK_COUNT_DEFAULT

static var volume: float = VOLUME_DEFAULT
static var volume_weapons: float = VOLUME_WEAPONS_DEFAULT
static var volume_explosions: float = VOLUME_EXPLOSIONS_DEFAULT
static var volume_world: float = VOLUME_WORLD_DEFAULT
static var volume_ui: float = VOLUME_UI_DEFAULT
static var volume_ambience: float = VOLUME_AMBIENCE_DEFAULT
static var volume_voice: float = VOLUME_VOICE_DEFAULT
static var npc_voice: bool = NPC_VOICE_DEFAULT

static var physics_hz: int = PHYSICS_HZ_DEFAULT
static var physics_ccd: bool = PHYSICS_CCD_DEFAULT
static var physics_budget: int = PHYSICS_BUDGET_DEFAULT
static var doll_optimize: bool = DOLL_OPTIMIZE_DEFAULT
static var npc_far_lod: bool = NPC_FAR_LOD_DEFAULT
static var npc_step_pose: bool = NPC_STEP_POSE_DEFAULT
static var stance_physics: bool = STANCE_PHYSICS_DEFAULT
static var dramatic_ragdoll: bool = DRAMATIC_RAGDOLL_DEFAULT
static var blood_on: bool = BLOOD_ON_DEFAULT
static var gore_on: bool = GORE_ON_DEFAULT
static var dismember: bool = DISMEMBER_DEFAULT
static var respect_dead: bool = RESPECT_DEAD_DEFAULT
static var detailed_dolls: int = DETAILED_DOLLS_DEFAULT
static var live_dolls: int = LIVE_DOLLS_DEFAULT

static var gore_ack: bool = GORE_ACK_DEFAULT
static var low_gore =  false
static var content_hold =  {}
static var onboarded =  false

static var drop_on: Dictionary = {}
static var drop_count: Dictionary = DROP_COUNT_DEFAULTS.duplicate()
static var drop_life: Dictionary = {}
static var drop_others: bool = DROP_OTHERS_DEFAULT
static var drop_range: int = DROP_RANGE_DEFAULT
static var drop_shadows: bool = DROP_SHADOWS_DEFAULT

static var fx: Dictionary = {}
static var fx_strength: float = FX_STRENGTH_DEFAULT

static var bodycam_fov: float = 0.0
static var bodycam_k: Dictionary = {}
static var bodycam_stamp: bool = true
static var bodycam_mount: int = BODYCAM_MOUNT_DEFAULT




static var touch_layout: Dictionary = {}
static var touch_sizes: Dictionary = {}
const TOUCH_SIZE_MIN =  0.5
const TOUCH_SIZE_MAX =  2.0

static var _loaded =  false


static func load_from_disk() -> void :
	if _loaded:
		return
	_loaded = true
	var cfg =  ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	fov = clampf(float(cfg.get_value("view", "fov", FOV_DEFAULT)), FOV_MIN, FOV_MAX)
	fp_ragdoll = bool(cfg.get_value("view", "fp_ragdoll", FP_RAGDOLL_DEFAULT))
	ragdoll_death = bool(cfg.get_value("fun", "ragdoll_death", RAGDOLL_DEATH_DEFAULT))
	slow_motion = bool(cfg.get_value("fun", "slow_motion", SLOW_MOTION_DEFAULT))
	possess = bool(cfg.get_value("fun", "possess", POSSESS_DEFAULT))
	show_ping = bool(cfg.get_value("view", "show_ping", SHOW_PING_DEFAULT))
	crosshair = clampi(int(cfg.get_value("view", "crosshair", CROSSHAIR_DEFAULT)), 0, 2)
	shotgun_cross = clampi(int(cfg.get_value("view", "shotgun_cross", SHOTGUN_CROSS_DEFAULT)), 0, 3)
	key_hints = bool(cfg.get_value("view", "key_hints", KEY_HINTS_DEFAULT))
	body_hud = bool(cfg.get_value("view", "body_hud", BODY_HUD_DEFAULT))
	body_look = bool(cfg.get_value("view", "body_look", BODY_LOOK_DEFAULT))
	chat_filter = bool(cfg.get_value("online", "filter", CHAT_FILTER_DEFAULT))
	chat_filter_mode = clampi(int(cfg.get_value("online", "filter_mode", CHAT_FILTER_MODE_DEFAULT)), 0, 1)
	chat_filter_other = bool(cfg.get_value("online", "filter_other", CHAT_FILTER_OTHER_DEFAULT))
	sensitivity = clampf(float(cfg.get_value("input", "sensitivity", SENSITIVITY_DEFAULT)), 
		SENSITIVITY_MIN, SENSITIVITY_MAX)
	touch_mode = clampi(int(cfg.get_value("input", "touch_mode", TOUCH_MODE_DEFAULT)), 0, 2)
	touch_sensitivity = clampf(
		float(cfg.get_value("input", "touch_sensitivity", TOUCH_SENSITIVITY_DEFAULT)), 
		TOUCH_SENSITIVITY_MIN, TOUCH_SENSITIVITY_MAX)
	gyro = clampi(int(cfg.get_value("input", "gyro", GYRO_DEFAULT)), 0, 2)
	gyro_sensitivity = clampf(float(cfg.get_value("input", "gyro_sensitivity", GYRO_SENSITIVITY_DEFAULT)), 
		GYRO_SENSITIVITY_MIN, GYRO_SENSITIVITY_MAX)
	gyro_invert = clampi(int(cfg.get_value("input", "gyro_invert", 0)), 0, 3)
	pad_on = bool(cfg.get_value("pad", "on", PAD_ON_DEFAULT))
	pad_glyphs = clampi(int(cfg.get_value("pad", "glyphs", PAD_GLYPHS_DEFAULT)), 0, 3)
	pad_sensitivity = clampf(float(cfg.get_value("pad", "sensitivity", PAD_SENSITIVITY_DEFAULT)), 
		PAD_SENSITIVITY_MIN, PAD_SENSITIVITY_MAX)
	pad_ads = clampf(float(cfg.get_value("pad", "ads", PAD_ADS_DEFAULT)), PAD_ADS_MIN, PAD_ADS_MAX)
	pad_invert = bool(cfg.get_value("pad", "invert", false))
	pad_dead_left = clampf(float(cfg.get_value("pad", "dead_left", PAD_DEAD_LEFT_DEFAULT)), PAD_DEAD_MIN, PAD_DEAD_MAX)
	pad_dead_right = clampf(float(cfg.get_value("pad", "dead_right", PAD_DEAD_RIGHT_DEFAULT)), PAD_DEAD_MIN, PAD_DEAD_MAX)
	pad_assist = bool(cfg.get_value("pad", "assist", PAD_ASSIST_DEFAULT))
	pad_vibration = clampf(float(cfg.get_value("pad", "vibration", PAD_VIBRATION_DEFAULT)), 0.0, 1.0)
	pad_crouch = clampi(int(cfg.get_value("pad", "crouch", 0)), 0, 1)
	pad_sprint = clampi(int(cfg.get_value("pad", "sprint", 0)), 0, 1)
	ao = clampi(int(cfg.get_value("graphics", "ao", AO_DEFAULT)), 0, 3)
	ssil = bool(cfg.get_value("graphics", "ssil", SSIL_DEFAULT))
	sdfgi = bool(cfg.get_value("graphics", "sdfgi", SDFGI_DEFAULT))
	shadows = clampi(int(cfg.get_value("graphics", "shadows", SHADOWS_DEFAULT)), 0, 4)
	aa = clampi(int(cfg.get_value("graphics", "aa", AA_DEFAULT)), 0, 3)
	render_scale = clampf(float(cfg.get_value("graphics", "render_scale", RENDER_SCALE_DEFAULT)), 
		RENDER_SCALE_MIN, RENDER_SCALE_MAX)
	glow = bool(cfg.get_value("graphics", "glow", GLOW_DEFAULT))
	vsync = bool(cfg.get_value("graphics", "vsync", VSYNC_DEFAULT))
	fullscreen = bool(cfg.get_value("graphics", "fullscreen", FULLSCREEN_DEFAULT))
	max_fps = _nearest(int(cfg.get_value("graphics", "max_fps", MAX_FPS_DEFAULT)), Graphics.FPS_VALUES)
	grass_on = bool(cfg.get_value("grass", "on", GRASS_ON_DEFAULT))
	grass_density = clampi(int(cfg.get_value("grass", "density", GRASS_DENSITY_DEFAULT)), 0, 3)
	grass_range = clampi(int(cfg.get_value("grass", "range", GRASS_RANGE_DEFAULT)), 0, 3)
	grass_detail = clampi(int(cfg.get_value("grass", "detail", GRASS_DETAIL_DEFAULT)), 0, 1)
	grass_bend = bool(cfg.get_value("grass", "bend", GRASS_BEND_DEFAULT))
	tree_detail = clampi(int(cfg.get_value("trees", "detail", TREE_DETAIL_DEFAULT)), 0, 2)
	tree_range = clampi(int(cfg.get_value("trees", "range", TREE_RANGE_DEFAULT)), 0, 3)
	tree_shadows = bool(cfg.get_value("trees", "shadows", TREE_SHADOWS_DEFAULT))
	tree_wind = bool(cfg.get_value("trees", "wind", TREE_WIND_DEFAULT))
	clouds_volumetric = bool(cfg.get_value("sky", "volumetric_on", CLOUDS_VOLUMETRIC_DEFAULT))
	clouds_quality = clampi(int(cfg.get_value("sky", "quality", CLOUDS_QUALITY_DEFAULT)), 0, 3)
	sky_parallax = bool(cfg.get_value("sky", "parallax", SKY_PARALLAX_DEFAULT))
	water_quality = clampi(int(cfg.get_value("water", "quality", water_quality_default())), 0, 2)
	water_blood = clampi(int(cfg.get_value("water", "blood", WATER_BLOOD_DEFAULT)), 0, 2)
	blood_size = clampf(float(cfg.get_value("blood", "size", BLOOD_SIZE_DEFAULT)), 
		BLOOD_SIZE_MIN, BLOOD_SIZE_MAX)
	blood_trail = clampi(int(cfg.get_value("blood", "trail", BLOOD_TRAIL_DEFAULT)), 0, 2)
	blood_type = clampi(int(cfg.get_value("blood", "type", BLOOD_TYPE_DEFAULT)), 0, 2)
	blood_mist = bool(cfg.get_value("blood", "mist", BLOOD_MIST_DEFAULT))
	blood_blob = bool(cfg.get_value("blood", "blob", BLOOD_BLOB_DEFAULT))
	blood_lowres = bool(cfg.get_value("blood", "lowres", blood_lowres_default()))
	blood_quality = clampi(int(cfg.get_value("blood", "quality", BLOOD_QUALITY_DEFAULT)), 0, 3)
	blood_precision = clampi(int(cfg.get_value("blood", "precision", BLOOD_PRECISION_DEFAULT)), 0, 3)
	blood_hz = _nearest(int(cfg.get_value("blood", "hz", BLOOD_HZ_DEFAULT)), BloodFX.HZ_VALUES)
	blood_film = clampi(int(cfg.get_value("blood", "film", 0)), 0, BloodFX.FILM_CAPS.size() - 1)
	gore_mode = clampi(int(cfg.get_value("gore", "mode", GORE_MODE_DEFAULT)), 0, 2)
	gore_voxel = clampi(int(cfg.get_value("gore", "voxel", GORE_VOXEL_DEFAULT)), 0, 3)
	gore_smooth = clampi(int(cfg.get_value("gore", "smooth", GORE_SMOOTH_DEFAULT)), 0, 3)
	gore_through = bool(cfg.get_value("gore", "through", GORE_THROUGH_DEFAULT))
	hole_size = clampf(float(cfg.get_value("gore", "hole", HOLE_SIZE_DEFAULT)), 
		HOLE_SIZE_MIN, HOLE_SIZE_MAX)
	mark_size = clampf(float(cfg.get_value("gore", "mark", MARK_SIZE_DEFAULT)), 
		MARK_SIZE_MIN, MARK_SIZE_MAX)
	mark_count = clampi(int(cfg.get_value("gore", "marks", MARK_COUNT_DEFAULT)), 0, 3)
	volume = clampf(float(cfg.get_value("audio", "volume", VOLUME_DEFAULT)), 0.0, 1.0)
	volume_weapons = clampf(float(cfg.get_value("audio", "weapons", VOLUME_WEAPONS_DEFAULT)), 0.0, 1.0)
	volume_explosions = clampf(
		float(cfg.get_value("audio", "explosions", VOLUME_EXPLOSIONS_DEFAULT)), 0.0, 1.0)
	volume_world = clampf(float(cfg.get_value("audio", "world", VOLUME_WORLD_DEFAULT)), 0.0, 1.0)
	volume_ui = clampf(float(cfg.get_value("audio", "ui", VOLUME_UI_DEFAULT)), 0.0, 1.0)
	volume_ambience = clampf(float(cfg.get_value("audio", "ambience", VOLUME_AMBIENCE_DEFAULT)), 0.0, 1.0)
	volume_voice = clampf(float(cfg.get_value("audio", "voice", volume_world)), 0.0, 1.0)
	npc_voice = bool(cfg.get_value("audio", "npc_voice", NPC_VOICE_DEFAULT))
	physics_hz = int(cfg.get_value("physics", "hz", PHYSICS_HZ_DEFAULT))
	if not PHYSICS_HZ_VALUES.has(physics_hz):
		physics_hz = PHYSICS_HZ_DEFAULT
	physics_ccd = bool(cfg.get_value("physics", "ccd", PHYSICS_CCD_DEFAULT))
	physics_budget = int(cfg.get_value("physics", "budget", PHYSICS_BUDGET_DEFAULT))
	if not PHYSICS_BUDGET_VALUES.has(physics_budget):
		physics_budget = PHYSICS_BUDGET_DEFAULT
	doll_optimize = bool(cfg.get_value("physics", "doll_optimize", DOLL_OPTIMIZE_DEFAULT))
	npc_far_lod = bool(cfg.get_value("physics", "npc_far", NPC_FAR_LOD_DEFAULT))
	npc_step_pose = bool(cfg.get_value("physics", "near_npc_step", NPC_STEP_POSE_DEFAULT))
	stance_physics = bool(cfg.get_value("physics", "stance", STANCE_PHYSICS_DEFAULT))
	dramatic_ragdoll = bool(cfg.get_value("physics", "dramatic", DRAMATIC_RAGDOLL_DEFAULT))
	blood_on = bool(cfg.get_value("blood", "on", BLOOD_ON_DEFAULT))
	gore_on = bool(cfg.get_value("gore", "on", GORE_ON_DEFAULT))
	if gore_mode == 2:
		gore_on = false
		gore_mode = GORE_MODE_DEFAULT
	dismember = bool(cfg.get_value("gore", "dismember", DISMEMBER_DEFAULT))
	respect_dead = bool(cfg.get_value("content", "respect_dead", RESPECT_DEAD_DEFAULT))
	detailed_dolls = int(cfg.get_value("physics", "detailed_dolls", DETAILED_DOLLS_DEFAULT))
	if not DETAILED_DOLLS_VALUES.has(detailed_dolls):
		detailed_dolls = DETAILED_DOLLS_DEFAULT
	live_dolls = int(cfg.get_value("physics", "live_dolls", LIVE_DOLLS_DEFAULT))
	if not LIVE_DOLLS_VALUES.has(live_dolls):
		live_dolls = LIVE_DOLLS_DEFAULT
	gore_ack = bool(cfg.get_value("content", "gore_ack", GORE_ACK_DEFAULT))
	low_gore = bool(cfg.get_value("content", "low_gore", false))
	onboarded = bool(cfg.get_value("content", "onboarded", false))
	for key in DROP_KEYS:
		drop_on[key] = bool(cfg.get_value("drops", key + "_on", true))
		var n =  int(cfg.get_value("drops", key + "_count", DROP_COUNT_DEFAULTS[key]))
		var counts: Array = DROP_COUNT_VALUES[key]
		drop_count[key] = n if counts.has(n) else int(DROP_COUNT_DEFAULTS[key])
		var life =  int(cfg.get_value("drops", key + "_life", DROP_LIFE_DEFAULT))
		drop_life[key] = life if DROP_LIFE_VALUES.has(life) else DROP_LIFE_DEFAULT
	drop_others = bool(cfg.get_value("drops", "others", DROP_OTHERS_DEFAULT))
	drop_range = int(cfg.get_value("drops", "range", DROP_RANGE_DEFAULT))
	if not DROP_RANGE_VALUES.has(drop_range):
		drop_range = DROP_RANGE_DEFAULT
	drop_shadows = bool(cfg.get_value("drops", "shadows", DROP_SHADOWS_DEFAULT))
	fx = {}
	for key in FX_KEYS:
		fx[key] = bool(cfg.get_value("screen_fx", key, true))
	fx_strength = clampf(float(cfg.get_value("screen_fx", "strength", FX_STRENGTH_DEFAULT)), 
		FX_STRENGTH_MIN, FX_STRENGTH_MAX)
	bodycam_fov = clampf(float(cfg.get_value("bodycam", "fov", 0.0)), BODYCAM_FOV_MIN, BODYCAM_FOV_MAX)
	bodycam_k = {}
	for key in BODYCAM_KEYS:
		bodycam_k[key] = clampf(float(cfg.get_value("bodycam", key, 1.0)), 0.0, BODYCAM_K_MAX)
	bodycam_stamp = bool(cfg.get_value("bodycam", "stamp", true))
	bodycam_mount = clampi(int(cfg.get_value("bodycam", "mount", BODYCAM_MOUNT_DEFAULT)), 0, 3)
	touch_layout = _read_layout(cfg.get_value("input", "layout", {}))
	touch_sizes = _read_sizes(cfg.get_value("input", "sizes", {}))




static func apply_physics() -> void :
	Engine.physics_ticks_per_second = Net.TICK_RATE if Net.active() else physics_hz
	Engine.max_physics_steps_per_frame = maxi(physics_budget, Net.HOST_BUDGET) if Net.is_host() else physics_budget
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n in tree.get_nodes_in_group(CCD_GROUP):
		var rb =  n as RigidBody3D
		if rb != null:
			rb.continuous_cd = physics_ccd


static func save() -> void :
	var cfg =  ConfigFile.new()
	cfg.set_value("view", "fov", fov)
	cfg.set_value("view", "fp_ragdoll", fp_ragdoll)
	cfg.set_value("fun", "ragdoll_death", ragdoll_death)
	cfg.set_value("fun", "slow_motion", slow_motion)
	cfg.set_value("fun", "possess", possess)
	cfg.set_value("view", "show_ping", show_ping)
	cfg.set_value("view", "crosshair", crosshair)
	cfg.set_value("view", "shotgun_cross", shotgun_cross)
	cfg.set_value("view", "key_hints", key_hints)
	cfg.set_value("view", "body_hud", body_hud)
	cfg.set_value("view", "body_look", body_look)
	cfg.set_value("online", "filter", chat_filter)
	cfg.set_value("online", "filter_mode", chat_filter_mode)
	cfg.set_value("online", "filter_other", chat_filter_other)
	cfg.set_value("input", "sensitivity", sensitivity)
	cfg.set_value("input", "touch_mode", touch_mode)
	cfg.set_value("input", "touch_sensitivity", touch_sensitivity)
	cfg.set_value("input", "gyro", gyro)
	cfg.set_value("input", "gyro_sensitivity", gyro_sensitivity)
	cfg.set_value("input", "gyro_invert", gyro_invert)
	cfg.set_value("pad", "on", pad_on)
	cfg.set_value("pad", "glyphs", pad_glyphs)
	cfg.set_value("pad", "sensitivity", pad_sensitivity)
	cfg.set_value("pad", "ads", pad_ads)
	cfg.set_value("pad", "invert", pad_invert)
	cfg.set_value("pad", "dead_left", pad_dead_left)
	cfg.set_value("pad", "dead_right", pad_dead_right)
	cfg.set_value("pad", "assist", pad_assist)
	cfg.set_value("pad", "vibration", pad_vibration)
	cfg.set_value("pad", "crouch", pad_crouch)
	cfg.set_value("pad", "sprint", pad_sprint)
	cfg.set_value("graphics", "ao", ao)
	cfg.set_value("graphics", "ssil", ssil)
	cfg.set_value("graphics", "sdfgi", sdfgi)
	cfg.set_value("graphics", "shadows", shadows)
	cfg.set_value("graphics", "aa", aa)
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("graphics", "glow", glow)
	cfg.set_value("graphics", "vsync", vsync)
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("graphics", "max_fps", max_fps)
	cfg.set_value("grass", "on", grass_on)
	cfg.set_value("grass", "density", grass_density)
	cfg.set_value("grass", "range", grass_range)
	cfg.set_value("grass", "detail", grass_detail)
	cfg.set_value("grass", "bend", grass_bend)
	cfg.set_value("trees", "detail", tree_detail)
	cfg.set_value("trees", "range", tree_range)
	cfg.set_value("trees", "shadows", tree_shadows)
	cfg.set_value("trees", "wind", tree_wind)
	cfg.set_value("sky", "volumetric_on", clouds_volumetric)
	cfg.set_value("sky", "quality", clouds_quality)
	cfg.set_value("sky", "parallax", sky_parallax)
	cfg.set_value("water", "quality", water_quality)
	cfg.set_value("water", "blood", water_blood)
	cfg.set_value("blood", "size", blood_size)
	cfg.set_value("blood", "trail", blood_trail)
	cfg.set_value("blood", "type", blood_type)
	cfg.set_value("blood", "mist", blood_mist)
	cfg.set_value("blood", "blob", blood_blob)
	cfg.set_value("blood", "lowres", blood_lowres)
	cfg.set_value("blood", "quality", blood_quality)
	cfg.set_value("blood", "precision", blood_precision)
	cfg.set_value("blood", "hz", blood_hz)
	cfg.set_value("blood", "film", blood_film)
	cfg.set_value("gore", "mode", gore_mode)
	cfg.set_value("gore", "voxel", gore_voxel)
	cfg.set_value("gore", "smooth", gore_smooth)
	cfg.set_value("gore", "through", gore_through)
	cfg.set_value("gore", "hole", hole_size)
	cfg.set_value("gore", "mark", mark_size)
	cfg.set_value("gore", "marks", mark_count)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "weapons", volume_weapons)
	cfg.set_value("audio", "explosions", volume_explosions)
	cfg.set_value("audio", "world", volume_world)
	cfg.set_value("audio", "ui", volume_ui)
	cfg.set_value("audio", "ambience", volume_ambience)
	cfg.set_value("audio", "voice", volume_voice)
	cfg.set_value("audio", "npc_voice", npc_voice)
	cfg.set_value("physics", "hz", physics_hz)
	cfg.set_value("physics", "ccd", physics_ccd)
	cfg.set_value("physics", "budget", physics_budget)
	cfg.set_value("physics", "doll_optimize", doll_optimize)
	cfg.set_value("physics", "npc_far", npc_far_lod)
	cfg.set_value("physics", "near_npc_step", npc_step_pose)
	cfg.set_value("physics", "stance", stance_physics)
	cfg.set_value("physics", "dramatic", dramatic_ragdoll)
	cfg.set_value("blood", "on", bool(content_hold.get("blood_on", blood_on)))
	cfg.set_value("gore", "on", bool(content_hold.get("gore_on", gore_on)))
	cfg.set_value("gore", "dismember", bool(content_hold.get("dismember", dismember)))
	cfg.set_value("physics", "detailed_dolls", detailed_dolls)
	cfg.set_value("physics", "live_dolls", live_dolls)
	cfg.set_value("content", "gore_ack", gore_ack)
	cfg.set_value("content", "low_gore", low_gore)
	cfg.set_value("content", "respect_dead", respect_dead)
	cfg.set_value("content", "onboarded", onboarded)
	for key in DROP_KEYS:
		cfg.set_value("drops", key + "_on", drop_on_for(key))
		cfg.set_value("drops", key + "_count", drop_count_for(key))
		cfg.set_value("drops", key + "_life", drop_life_for(key))
	cfg.set_value("drops", "others", drop_others)
	cfg.set_value("drops", "range", drop_range)
	cfg.set_value("drops", "shadows", drop_shadows)
	for key in FX_KEYS:
		cfg.set_value("screen_fx", key, bool(fx.get(key, true)))
	cfg.set_value("screen_fx", "strength", fx_strength)
	cfg.set_value("bodycam", "fov", bodycam_fov)
	for key in BODYCAM_KEYS:
		cfg.set_value("bodycam", key, bodycam(key))
	cfg.set_value("bodycam", "stamp", bodycam_stamp)
	cfg.set_value("bodycam", "mount", bodycam_mount)
	cfg.set_value("input", "layout", touch_layout)
	cfg.set_value("input", "sizes", touch_sizes)
	var err =  cfg.save(PATH)
	if err != OK:
		push_warning("GameSettings: cannot write %s (%d)" % [PATH, err])


static func reset() -> void :
	reset_view()
	reset_pad()
	reset_graphics()
	reset_physics()
	reset_audio()
	reset_blood()
	reset_drops()
	reset_screen_fx()
	reset_online()
	reset_fun()




static func reset_view() -> void :
	fov = FOV_DEFAULT
	sensitivity = SENSITIVITY_DEFAULT
	touch_mode = TOUCH_MODE_DEFAULT
	touch_sensitivity = TOUCH_SENSITIVITY_DEFAULT
	gyro = GYRO_DEFAULT
	gyro_sensitivity = GYRO_SENSITIVITY_DEFAULT
	gyro_invert = 0
	touch_layout = {}
	touch_sizes = {}
	fp_ragdoll = FP_RAGDOLL_DEFAULT
	crosshair = CROSSHAIR_DEFAULT
	shotgun_cross = SHOTGUN_CROSS_DEFAULT
	key_hints = KEY_HINTS_DEFAULT
	body_hud = BODY_HUD_DEFAULT
	body_look = BODY_LOOK_DEFAULT
	bodycam_fov = 0.0
	bodycam_k = {}
	bodycam_stamp = true
	bodycam_mount = BODYCAM_MOUNT_DEFAULT


static func reset_pad() -> void :
	pad_on = PAD_ON_DEFAULT
	pad_glyphs = PAD_GLYPHS_DEFAULT
	pad_sensitivity = PAD_SENSITIVITY_DEFAULT
	pad_ads = PAD_ADS_DEFAULT
	pad_invert = false
	pad_dead_left = PAD_DEAD_LEFT_DEFAULT
	pad_dead_right = PAD_DEAD_RIGHT_DEFAULT
	pad_assist = PAD_ASSIST_DEFAULT
	pad_vibration = PAD_VIBRATION_DEFAULT
	pad_crouch = 0
	pad_sprint = 0


static func reset_graphics() -> void :
	ao = AO_DEFAULT
	ssil = SSIL_DEFAULT
	sdfgi = SDFGI_DEFAULT
	shadows = SHADOWS_DEFAULT
	aa = AA_DEFAULT
	render_scale = RENDER_SCALE_DEFAULT
	glow = GLOW_DEFAULT
	vsync = VSYNC_DEFAULT
	fullscreen = FULLSCREEN_DEFAULT
	max_fps = MAX_FPS_DEFAULT
	grass_on = GRASS_ON_DEFAULT
	grass_density = GRASS_DENSITY_DEFAULT
	grass_range = GRASS_RANGE_DEFAULT
	grass_detail = GRASS_DETAIL_DEFAULT
	grass_bend = GRASS_BEND_DEFAULT
	tree_detail = TREE_DETAIL_DEFAULT
	tree_range = TREE_RANGE_DEFAULT
	tree_shadows = TREE_SHADOWS_DEFAULT
	tree_wind = TREE_WIND_DEFAULT
	clouds_volumetric = CLOUDS_VOLUMETRIC_DEFAULT
	clouds_quality = CLOUDS_QUALITY_DEFAULT
	sky_parallax = SKY_PARALLAX_DEFAULT
	water_quality = water_quality_default()
	water_blood = WATER_BLOOD_DEFAULT


static func reset_physics() -> void :
	physics_hz = PHYSICS_HZ_DEFAULT
	physics_ccd = PHYSICS_CCD_DEFAULT
	physics_budget = PHYSICS_BUDGET_DEFAULT
	doll_optimize = DOLL_OPTIMIZE_DEFAULT
	npc_far_lod = NPC_FAR_LOD_DEFAULT
	npc_step_pose = NPC_STEP_POSE_DEFAULT
	stance_physics = STANCE_PHYSICS_DEFAULT
	dramatic_ragdoll = DRAMATIC_RAGDOLL_DEFAULT
	detailed_dolls = DETAILED_DOLLS_DEFAULT
	live_dolls = LIVE_DOLLS_DEFAULT


static func reset_audio() -> void :
	volume = VOLUME_DEFAULT
	volume_weapons = VOLUME_WEAPONS_DEFAULT
	volume_explosions = VOLUME_EXPLOSIONS_DEFAULT
	volume_world = VOLUME_WORLD_DEFAULT
	volume_ui = VOLUME_UI_DEFAULT
	volume_ambience = VOLUME_AMBIENCE_DEFAULT
	volume_voice = VOLUME_VOICE_DEFAULT
	npc_voice = NPC_VOICE_DEFAULT


static func reset_blood() -> void :
	blood_on = BLOOD_ON_DEFAULT
	gore_on = GORE_ON_DEFAULT
	dismember = DISMEMBER_DEFAULT
	respect_dead = RESPECT_DEAD_DEFAULT
	blood_size = BLOOD_SIZE_DEFAULT
	blood_trail = BLOOD_TRAIL_DEFAULT
	blood_type = BLOOD_TYPE_DEFAULT
	blood_mist = BLOOD_MIST_DEFAULT
	blood_blob = BLOOD_BLOB_DEFAULT
	blood_lowres = blood_lowres_default()
	blood_quality = BLOOD_QUALITY_DEFAULT
	blood_precision = BLOOD_PRECISION_DEFAULT
	blood_hz = BLOOD_HZ_DEFAULT
	blood_film = 0
	gore_mode = GORE_MODE_DEFAULT
	gore_voxel = GORE_VOXEL_DEFAULT
	gore_smooth = GORE_SMOOTH_DEFAULT
	gore_through = GORE_THROUGH_DEFAULT
	hole_size = HOLE_SIZE_DEFAULT
	mark_size = MARK_SIZE_DEFAULT
	mark_count = MARK_COUNT_DEFAULT


static func reset_drops() -> void :
	drop_on = {}
	drop_count = DROP_COUNT_DEFAULTS.duplicate()
	drop_life = {}
	drop_others = DROP_OTHERS_DEFAULT
	drop_range = DROP_RANGE_DEFAULT
	drop_shadows = DROP_SHADOWS_DEFAULT


static func reset_screen_fx() -> void :
	fx = {}
	fx_strength = FX_STRENGTH_DEFAULT


static func reset_online() -> void :
	show_ping = SHOW_PING_DEFAULT
	chat_filter = CHAT_FILTER_DEFAULT
	chat_filter_mode = CHAT_FILTER_MODE_DEFAULT
	chat_filter_other = CHAT_FILTER_OTHER_DEFAULT


static func reset_fun() -> void :
	ragdoll_death = RAGDOLL_DEATH_DEFAULT
	slow_motion = SLOW_MOTION_DEFAULT
	possess = POSSESS_DEFAULT


static func _nearest(v: int, values: Array) -> int:
	if values.has(v):
		return v
	var best =  -1
	for x in values:
		if int(x) != 0 and (best < 0 or absi(int(x) - v) < absi(best - v)):
			best = int(x)
	return best





static func _read_layout(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (raw is Dictionary):
		return out
	for key in (raw as Dictionary):
		var at = (raw as Dictionary)[key]
		if key is String and at is Vector2:
			out[key] = Vector2(clampf((at as Vector2).x, 0.0, 1.0), 
				clampf((at as Vector2).y, 0.0, 1.0))
	return out


static func _read_sizes(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (raw is Dictionary):
		return out
	for key in (raw as Dictionary):
		var k = (raw as Dictionary)[key]
		if key is String and (k is float or k is int):
			out[key] = clampf(float(k), TOUCH_SIZE_MIN, TOUCH_SIZE_MAX)
	return out



static func hold_gore(on: bool) -> void :
	if on:
		if content_hold.is_empty():
			content_hold = {"blood_on": blood_on, "gore_on": gore_on, "dismember": dismember}
		blood_on = false
		gore_on = false
		dismember = false
	elif not content_hold.is_empty():
		blood_on = bool(content_hold.blood_on)
		gore_on = bool(content_hold.gore_on)
		dismember = bool(content_hold.dismember)
		content_hold = {}


static func gore_live() -> int:
	return gore_mode if gore_on and not low_gore else 2


static func blood_flow() -> int:
	return BloodFX.FLOW_STAIN if low_gore else blood_trail


static func mist_live() -> bool:
	return blood_mist and not low_gore


static func horizontal_fov(vertical_deg: float, aspect: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(vertical_deg) * 0.5) * aspect))


static func fx_on(key: String, gated: bool = true) -> bool:
	if gated and not bool(fx.get("injury", true)):
		return false
	return bool(fx.get(key, true))


static func bodycam(key: String) -> float:
	return float(bodycam_k.get(key, 1.0))


static func set_bodycam(key: String, k: float) -> void :
	bodycam_k[key] = clampf(k, 0.0, BODYCAM_K_MAX)


static func blood_lowres_default() -> bool:
	return OS.has_feature("mobile")


static func water_quality_default() -> int:
	return WATER_QUALITY_MOBILE if OS.has_feature("mobile") else WATER_QUALITY_DEFAULT


static func set_fx(key: String, on: bool) -> void :
	fx[key] = on


static func drop_on_for(key: String) -> bool:
	return bool(drop_on.get(key, true))


static func drop_count_for(key: String) -> int:
	return int(drop_count.get(key, DROP_COUNT_DEFAULTS.get(key, 0)))


static func drop_life_for(key: String) -> int:
	return int(drop_life.get(key, DROP_LIFE_DEFAULT))


static func view_fov() -> float:
	return fov_override if fov_override > 0.0 else fov
