class_name Gunsmith
extends RefCounted

const DIR =  "res://resources/weapons/attachments/"
const ICON_DIR =  "res://resources/ui/attachments/"
const RETICLE_DIR =  "res://resources/weapons/attachments/reticles/"
const RED_DOT =  preload("res://resources/fx/shaders/red_dot.gdshader")
const SEP =  "+"
const LEGACY_DOT =  "rd"
const SLOTS =  ["optic", "tactical", "under", "mag", "muzzle", "magnifier", "stock", "fire", "coat1", "coat2", "skin"]
const LOOKS =  ["coat1", "coat2", "skin"]
const SLOT_NAMES =  {"optic": "瞄具", "tactical": "战术配件", "under": "下挂", "mag": "弹匣", "muzzle": "枪口", "magnifier": "放大镜", 
	"stock": "枪托", "fire": "射击模式", "coat": "涂装", "coat1": "图层 1 · 主体", "coat2": "图层 2 · 其余", "skin": "皮肤"}
const SLOT_NONE =  {"optic": "机械瞄具", "tactical": "无", "under": "无", "mag": "标准弹匣", "muzzle": "原厂枪口", "magnifier": "无", 
	"stock": "原厂枪托", "fire": "半自动", "coat": "原厂涂装", "coat1": "原厂涂装", "coat2": "原厂涂装", "skin": "无"}

const RAIL_DROP =  0.0035
const RAIL_SPINE =  Vector3(0.017, 0.003, 1.0)
const RAIL_WEB =  Vector3(0.003, 0.005, 1.0)
const RAIL_WEB_X =  0.005
const RAIL_WEB_Y =  -0.002
const RAIL_TOOTH =  Vector3(0.021, 0.003, 0.0058)
const RAIL_TOOTH_Y =  0.002
const RAIL_PITCH =  0.0105
const BED_OVERLAP =  0.0005
const CLAMP_SIDES =  18
const CLAMP_THICK =  0.003

const EYE_MIN =  0.045
const EYE_MAX =  0.065
const EYE_FAR =  0.075
const RELIEF_MIN =  0.035
const DOT_GAP =  0.115
const LENS_SPLIT =  0.012
const ADS_PER_KG =  0.55
const HANDLING_PER_KG =  0.22
const SWAY_PER_KG =  0.35
const MASS_DEFAULT =  2.0
const MAG_GAP =  0.004
const RISER_W =  0.022
const RISER_FOOT =  Vector2(0.026, 0.0045)
const RISER_WAIST =  0.017
const RISER_TOP =  0.004
const RISER_LEVER =  Vector3(0.004, 0.006, 0.016)
const FRONT_NUDGE =  0.0003
const FRONT_TOL =  0.0002
const CAP_UV =  6.0
const FLASH_KEYS =  {"flash": "flash_len", "flash_w": "flash_width", "flash_light": "flash_light", "smoke": "smoke"}
const IRON_NOTCH_X =  0.005
const IRON_NOTCH_W =  0.007
const IRON_NOTCH_H =  0.0036
const IRON_NOTCH_SINK =  0.0012
const IRON_NOTCH_T =  0.0026
const BUIS_BASE =  Vector3(0.022, 0.009, 0.026)
const BUIS_SIDES =  18
const BUIS_RING_IN =  0.003
const BUIS_RING_OUT =  0.0062
const BUIS_PLATE =  0.0035
const BUIS_EAR_X =  0.0092
const BUIS_EAR_T =  0.0026
const BUIS_EAR_L =  0.009
const BUIS_EAR_UP =  0.004
const BUIS_POST =  0.0022
const BUIS_POST_LEN =  0.007
const BUIS_TOWER =  Vector2(0.006, 0.0045)
const BUIS_WING_X =  0.0078
const BUIS_BRIDGE =  0.0035

const BUILTIN_PARTS =  {
	"rd": {"slot": "optic", "name": "RMR 红点", "kind": "legacy", "kg": 0.06, "zoom": [1.0]}, 
	"reflex": {"slot": "optic", "name": "手枪红点", "file": "Pistol_RedDot_HD", 
		"kind": "dot", "kg": 0.04, "zoom": [1.0], "dot_mrad": 4.2, "ring_mrad": 0.0}, 
	"micro": {"slot": "optic", "name": "Micro 红点", "file": "Micro_RedDot", 
		"kind": "dot", "kg": 0.13, "zoom": [1.0], "dot_mrad": 3.6, "ring_mrad": 0.0, "mag_reticle": "micro_dot", "mag_reticle_mrad": 10.0, 
		"stretch": {"node": "Body_Mesh", "box": AABB(Vector3(-0.0126, 0.01145, -0.0236), Vector3(0.0252, 0.0001, 0.0472)), "y": 0.0136}}, 
	"holo": {"slot": "optic", "name": "EXPS 全息", "file": "EXPS_Holographic", 
		"kind": "dot", "kg": 0.32, "zoom": [1.0], "dot_mrad": 2.6, "ring_mrad": 21.0, "mag_reticle": "holo_dot", "mag_reticle_mrad": 28.0, 
		"stretch": {"node": "Mount_Mesh", "box": AABB(Vector3(-0.0191, 0.00545, -0.0361), Vector3(0.0382, 0.0001, 0.0722)), "y": 0.0075}}, 
	"acog": {"slot": "optic", "name": "ACOG 4×", "file": "ACOG_4x", 
		"kind": "scope", "kg": 0.45, "zoom": [4.0], "reticle": "acog", "reticle_mrad": 60.0, "ads_fov": 50.0, "eye": 0.05, 
		"reticle_color": Color(1.0, 0.1, 0.05), "reticle_energy": 1.8, "field_fill": 1.22, "clear_radius": 1.4, 
		"shadow_shift": 0.28, 
		"stretch": [{"node": "Mount_Mesh", "box": AABB(Vector3(-0.0151, 0.00545, -0.0441), Vector3(0.0302, 0.0001, 0.0882)), "y": 0.0065}, 
			{"node": "Body_Mesh", "box": AABB(Vector3(0.0184, -0.0036, -0.0371), Vector3(0.008, 0.0142, 0.0732)), "by": Vector3(-0.0026, 0.0, 0.0)}]}, 
	"lpvo": {"slot": "optic", "name": "1–10× LPVO", "file": "Scope_LPVO_1_10", 
		"kind": "scope", "kg": 0.82, "zoom": [1.0, 2.0, 4.0, 6.0, 10.0], "reticle": "lpvo", "reticle_mrad": 40.0, "eye": 0.062, 
		"ads_fov": 50.0, "ring": "Zoom_1x_to_10x", "field_fill": 1.12, "clear_radius": 1.25, "shadow_shift": 0.35}, 
	"hs": {"slot": "optic", "name": "5–25× 高倍镜", "file": "Scope_High_5_25", 
		"kind": "scope", "kg": 1.2, "zoom": [5.0, 10.0, 15.0, 25.0], "reticle": "hs", "reticle_mrad": 48.0, "ads_fov": 46.0, "eye": 0.065, 
		"field_fill": 1.12, "clear_radius": 1.25, "shadow_shift": 0.35}, 
	"scout": {"slot": "tactical", "name": "Scout 战术灯", "file": "Scout_Light", 
		"kind": "light", "kg": 0.16, "lumen": 1.0}, 
	"dbal": {"slot": "tactical", "name": "DBAL 激光指示器", "file": "DBAL_Laser", 
		"kind": "laser", "kg": 0.23, "hip": 0.55, 
		"stretch": {"node": "Mount_Mesh", "box": AABB(Vector3(-0.0146, 0.00545, -0.0286), Vector3(0.0292, 0.0001, 0.0572)), "y": 0.008}}, 
	"plight": {"slot": "tactical", "name": "紧凑枪灯", "file": "Pistol_Compact_Light", 
		"kind": "light", "kg": 0.07, "lumen": 0.6}, 
	"pcombo": {"slot": "tactical", "name": "灯 / 激光组合", "file": "Pistol_LaserLight", 
		"kind": "combo", "kg": 0.09, "lumen": 0.6, "hip": 0.6}, 
	"rvg": {"slot": "under", "name": "RVG 垂直握把", "file": "RVG_Foregrip", 
		"kind": "grip", "kg": 0.09, "recoil": 0.84, "seat": 0.0015}, 
	"m16_20": {"slot": "mag", "name": "20 发短弹匣", "file": "M16_Short20", 
		"kind": "mag", "kg": -0.16, "mag": 20, "reload": 1.1}, 
	"m16_30w": {"slot": "mag", "name": "30 发开窗弹匣", "file": "M16_Window30", 
		"kind": "mag", "kg": 0.02, "mag": 30, "reload": 1.1, "ads": 1.03}, 
	"rpk_30": {"slot": "mag", "name": "30 发电木弹匣", "file": "RPK_Bakelite30", 
		"kind": "mag", "kg": -0.28, "mag": 30, "kg_for": {"AK47": -0.06}, "ads": 0.95}, 
	"rpk_75": {"slot": "mag", "name": "75 发弹鼓", "file": "RPK_Drum75", 
		"kind": "mag", "kg": 1.0, "mag": 75, "kg_for": {"AK47": 1.3}, "reload": 0.86}, 
	"glock_24": {"slot": "mag", "name": "24 发加长弹匣", "file": "Glock_Extended24", 
		"kind": "mag", "kg": 0.12, "mag": 24, "reload": 0.95}, 
	"glock_33": {"slot": "mag", "name": "33 发加长弹匣", "file": "Glock_Extended33", 
		"kind": "mag", "kg": 0.25, "mag": 33, "reload": 0.9}, 
	"afg": {"slot": "under", "name": "AFG 斜握把", "file": "AFG_Angled_Grip", 
		"kind": "grip", "kg": 0.07, "recoil": 0.92, "ads": 0.92, "hand": "slide", "seat": 0.0015, 
		"stretch": {"node": "GripBody_Mesh", "box": AABB(Vector3(-0.0121, -0.0436, 0.0121), Vector3(0.0242, 0.0125, 0.0205)), "whole": true, 
			"by": Vector3(0.0, 0.00082, 0.00048)}}, 
	"stubby": {"slot": "under", "name": "短垂直握把", "file": "Stubby_Vertical_Grip", 
		"kind": "grip", "kg": 0.05, "recoil": 0.88, "seat": 0.0015}, 
	"fold": {"slot": "under", "name": "折叠握把", "file": "Folding_Foregrip", 
		"kind": "grip", "kg": 0.11, "recoil": 0.86, "fold": "Grip_Fold", "seat": 0.0015}, 
	"aug_42": {"slot": "mag", "name": "42 发加长弹匣", 
		"kind": "mag", "kg": 0.2, "mag": 42, "reload": 0.9, 
		"grow": {"weapon": "AUG", "node": "Magazine_Mesh", "rows": 5, "turn": 0.02606, "move": Vector2(0.000143, -0.010735), 
			"cut": [Vector2(-0.073811, -0.134719), Vector2(0.987986, 0.154545)], 
			"band": [Vector2(-0.077131, -0.122058), Vector2(0.99167, 0.128806)]}}, 
	"mp5_30s": {"slot": "mag", "name": "30 发直弹匣", "file": "MP5_Straight30", 
		"kind": "mag", "kg": 0.05, "mag": 30, "reload": 1.12, "ads": 1.03}, 
	"mp5_30c": {"slot": "mag", "name": "30 发弯弹匣", "file": "MP5_Curved30", 
		"kind": "mag", "kg": -0.06, "mag": 30, "ads": 0.94, "reload": 0.95}, 
	"shells": {"slot": "mag", "name": "侧挂弹托", "file": "M870_Shell_Carrier", 
		"kind": "carrier", "kg": 0.33, "reload": 1.15}, 
	"quiver": {"slot": "mag", "name": "四槽箭袋", "file": "Crossbow_Quiver", 
		"kind": "quiver", "kg": 0.3, "reload": 1.1, 
		"stretch": {"node": "Mount_Mesh", "box": AABB(Vector3(-0.0151, -0.00605, -0.0211), Vector3(0.0302, 0.0001, 0.0422)), "y": -0.0101}}, 
	"svd_irons": {"slot": "optic", "name": "机械瞄具", "kind": "irons", "kg": -0.62}, 
	"aug_irons": {"slot": "optic", "name": "折叠机械瞄具", "kind": "irons", "kg": -0.22}, 
	"xbow_irons": {"slot": "optic", "name": "折叠机械瞄具", "kind": "irons", "kg": -0.38}, 
	"awm_irons": {"slot": "optic", "name": "折叠机械瞄具", "kind": "irons", "kg": -0.85}, 
	"prism": {"slot": "optic", "name": "3× 棱镜瞄具", "file": "Prism_3x", 
		"kind": "scope", "kg": 0.36, "zoom": [3.0], "reticle": "prism", "reticle_mrad": 48.0, "ads_fov": 52.0, 
		"reticle_color": Color(1.0, 0.12, 0.06), "reticle_energy": 1.6, "field_fill": 1.18, "clear_radius": 1.35, 
		"shadow_shift": 0.3, 
		"stretch": {"node": "Mount_Mesh", "box": AABB(Vector3(-0.0146, 0.00545, -0.0296), Vector3(0.0292, 0.0001, 0.0592)), "y": 0.0075}}, 
	"pso4": {"slot": "optic", "name": "PSO 4× 侧装瞄镜", "file": "SVD_PSO_4x", 
		"kind": "scope", "kg": 0.6, "zoom": [4.0], "reticle": "res://resources/weapons/SVD/pso1_reticle.png", "reticle_mrad": 52.36, "exact": true, "ads_fov": 50.0, 
		"mirror": {"node": "SideMount", "x": -0.023}, 
		"reticle_color": Color(1.0, 0.16, 0.06), "reticle_energy": 1.3, "field_fill": 1.12, "clear_radius": 1.3, 
		"shadow_shift": 0.32}, 
	"xbow4": {"slot": "optic", "name": "4× 多分划弩镜", "file": "Crossbow_Multi_4x", 
		"kind": "scope", "kg": 0.42, "zoom": [4.0], "reticle": "xbow4", "reticle_mrad": 48.0, "exact": true, "ads_fov": 46.0, 
		"stretch": {"node": "Mount_Mesh", "box": AABB(Vector3(-0.009, 0.0078, -0.06), Vector3(0.018, 0.0004, 0.12)), "y": 0.005}, 
		"reticle_color": Color(0.02, 0.02, 0.02), "reticle_energy": 1.0, "field_fill": 1.12, "clear_radius": 1.3, 
		"shadow_shift": 0.32}, 
	"m32_2x": {"slot": "optic", "name": "2× 紧凑榴弹镜", "file": "M32_Compact_2x", 
		"kind": "scope", "kg": 0.3, "zoom": [2.0], "reticle": "m32_2x", "reticle_mrad": 160.0, "exact": true, "ads_fov": 54.0, 
		"reticle_color": Color(1.0, 0.1, 0.05), "reticle_energy": 1.5, "field_fill": 1.4, "clear_radius": 1.8, 
		"shadow_shift": 0.2, 
		"stretch": [{"node": "Mount_Mesh", "box": AABB(Vector3(-0.0161, 0.00545, -0.0441), Vector3(0.0322, 0.0001, 0.0882)), "y": 0.0075}, 
			{"node": "Mount_Mesh", "box": AABB(Vector3(-0.0111, 0.02895, -0.0368), Vector3(0.0222, 0.0001, 0.0725)), "y": 0.0305}]}, 
	"flip3": {"slot": "magnifier", "name": "3× 翻转放大镜", "file": "Flip_Magnifier_3x", 
		"kind": "magnifier", "kg": 0.36, "zoom": [3.0], "flip": "Flip_Aside", "ads_fov": 52.0, "field_fill": 1.15, 
		"clear_radius": 1.3, "shadow_shift": 0.3}, 
	"m16_flash": {"slot": "muzzle", "name": "开槽消焰器", "file": "M16_Flash", 
		"kind": "flash", "kg": 0.07, "recoil": 0.97, "flash": 0.4, "flash_w": 0.7, "flash_light": 0.4}, 
	"m16_brake": {"slot": "muzzle", "name": "双孔制退器", "file": "M16_Brake", 
		"kind": "brake", "kg": 0.11, "recoil": 0.82, "report": 1.25, "fire_db": 2.0, "flash_w": 1.4, "flash_light": 1.1}, 
	"m16_sup": {"slot": "muzzle", "name": "5.56 消音器", "file": "M16_Suppressor", 
		"kind": "suppressor", "front_fix": "Gunmetal", "kg": 0.5, "recoil": 0.92, "report": 0.3, "fire_suffix": "_sup", "flash": 0.15, "flash_w": 0.35, 
		"flash_light": 0.08, "smoke": 0.6, "sparks": 0.0}, 
	"ak_flash": {"slot": "muzzle", "name": "开槽消焰器", "file": "AK_Flash", 
		"kind": "flash", "kg": 0.08, "recoil": 0.97, "flash": 0.4, "flash_w": 0.7, "flash_light": 0.4}, 
	"ak_brake": {"slot": "muzzle", "name": "斜口补偿器", "file": "AK_Brake", 
		"kind": "brake", "kg": 0.05, "recoil": 0.88, "report": 1.15, "fire_db": 1.0, "flash_w": 1.2}, 
	"ak_sup": {"slot": "muzzle", "name": "PBS 式消音器", "file": "AK_Suppressor", 
		"kind": "suppressor", "front_fix": "Gunmetal", 
		"stretch": [{"node": "SuppressorShell_Mesh", "box": AABB(Vector3(-0.0215, -0.0215, -0.0092), Vector3(0.043, 0.043, 0.0044)), "inset": 0.0016, "r_min": 0.0185}, 
			{"node": "SuppressorShell_Mesh", "box": AABB(Vector3(-0.0215, -0.0215, -0.0242), Vector3(0.043, 0.043, 0.0024)), "inset": 0.0012, "r_min": 0.0185}], "kg": 0.55, "recoil": 0.92, "report": 0.3, "fire_suffix": "_sup", "flash": 0.15, "flash_w": 0.35, 
		"flash_light": 0.08, "smoke": 0.6, "sparks": 0.0}, 
	"rpk_flash": {"slot": "muzzle", "name": "开槽消焰器", "file": "RPK_Flash", 
		"kind": "flash", "kg": 0.09, "recoil": 0.97, "flash": 0.4, "flash_w": 0.7, "flash_light": 0.4}, 
	"rpk_brake": {"slot": "muzzle", "name": "三孔制退器", "file": "RPK_Brake", 
		"kind": "brake", "kg": 0.16, "recoil": 0.8, "report": 1.25, "fire_db": 2.0, "flash_w": 1.4, "flash_light": 1.1}, 
	"rpk_sup": {"slot": "muzzle", "name": "7.62 消音器", "file": "RPK_Suppressor", 
		"kind": "suppressor", "front_fix": "Gunmetal", "kg": 0.68, "recoil": 0.92, "report": 0.3, "fire_suffix": "_sup", "flash": 0.15, "flash_w": 0.35, 
		"flash_light": 0.08, "smoke": 0.6, "sparks": 0.0}, 
	"aug_flash": {"slot": "muzzle", "name": "三叉消焰器", "file": "AUG_Flash", 
		"kind": "flash", "kg": 0.07, "recoil": 0.97, "flash": 0.4, "flash_w": 0.7, "flash_light": 0.4}, 
	"aug_brake": {"slot": "muzzle", "name": "双孔制退器", "file": "AUG_Brake", 
		"kind": "brake", "kg": 0.12, "recoil": 0.82, "report": 1.25, "fire_db": 2.0, "flash_w": 1.4, "flash_light": 1.1}, 
	"aug_sup": {"slot": "muzzle", "name": "5.56 消音器", "file": "AUG_Suppressor", 
		"kind": "suppressor", "front_fix": "Gunmetal", "kg": 0.5, "recoil": 0.92, "report": 0.3, "fire_suffix": "_sup", "flash": 0.15, "flash_w": 0.35, 
		"flash_light": 0.08, "smoke": 0.6, "sparks": 0.0}, 
	"svd_flash": {"slot": "muzzle", "name": "长槽消焰器", "file": "SVD_Flash", 
		"kind": "flash", "kg": 0.09, "recoil": 0.97, "flash": 0.4, "flash_w": 0.7, "flash_light": 0.4}, 
	"svd_brake": {"slot": "muzzle", "name": "三孔制退器", "file": "SVD_Brake", 
		"kind": "brake", "kg": 0.15, "recoil": 0.8, "report": 1.25, "fire_db": 2.0, "flash_w": 1.4, "flash_light": 1.1}, 
	"svd_sup": {"slot": "muzzle", "name": "7.62 消音器", "file": "SVD_Suppressor", 
		"kind": "suppressor", "front_fix": "Gunmetal", "kg": 0.62, "recoil": 0.92, "report": 0.3, "fire_suffix": "_sup", "flash": 0.15, "flash_w": 0.35, 
		"flash_light": 0.08, "smoke": 0.6, "sparks": 0.0}, 
	"m16_box": {"slot": "optic", "name": "方窗红点", "file": "M16_Box_Reflex", 
		"kind": "dot", "kg": 0.18, "zoom": [1.0], "dot_mrad": 3.0, "ring_mrad": 0.0, 
		"stretch": {"node": "Mount_Mesh", "box": AABB(Vector3(-0.0151, 0.00545, -0.0316), Vector3(0.0342, 0.0001, 0.0632)), "y": 0.006}}, 
	"val_reflex": {"slot": "optic", "name": "侧装反射瞄具", "file": "ASVAL_Open_Reflex", 
		"kind": "dot", "kg": 0.22, "zoom": [1.0], "dot_mrad": 3.2, "ring_mrad": 0.0, "exact": true, 
		"stretch": {"node": "Housing_Mesh", "box": AABB(Vector3(0.007, 0.0511, -0.0219), Vector3(0.001, 0.0038, 0.0038)), "whole": true, "by": Vector3(0.00039, 0.0, 0.0)}}, 
	"awm_mid": {"slot": "optic", "name": "3–9× 中倍瞄准镜", "file": "AWM_Midrange_Scope", 
		"kind": "scope", "kg": 0.62, "zoom": [3.0, 6.0, 9.0], "reticle": "awm_mid", "reticle_mrad": 50.0, "exact": true, "ads_fov": 48.0, 
		"field_fill": 1.12, "clear_radius": 1.25, "shadow_shift": 0.35, 
		"stretch": {"node": "Turrets_Mesh", "box": AABB(Vector3(0.0155, 0.027, -0.0008), Vector3(0.0175, 0.026, 0.0256)), "whole": true, 
			"by": Vector3(-0.0005, 0.0, 0.0)}}, 
	"ak_steel": {"slot": "mag", "name": "30 发压筋钢弹匣", "file": "AK47_Ribbed_Mag", 
		"kind": "mag", "kg": 0.08, "mag": 30, "reload": 1.12, "ads": 1.03}, 
	"glock_drum": {"slot": "mag", "name": "50 发紧凑弹鼓", "file": "Glock_Compact_Drum", 
		"kind": "mag", "kg": 0.6, "mag": 50, "reload": 0.86, 
		"stretch": {"node": "RearCover_Mesh", "box": AABB(Vector3(-0.0452, -0.1982, 0.0603), Vector3(0.0904, 0.0904, 0.0047)), "whole": true, "by": Vector3(0.0, 0.0, -0.00105)}}, 
	"m16_drum": {"slot": "mag", "name": "60 发宽体弹鼓", "file": "M16_Wide_Drum", 
		"kind": "mag", "kg": 0.9, "mag": 60, "reload": 0.86, 
		"stretch": {"node": "RearCover_Mesh", "box": AABB(Vector3(-0.0552, -0.1742, 0.0418), Vector3(0.1104, 0.1104, 0.0046)), "whole": true, "by": Vector3(0.0, 0.0, -0.00105)}}, 
	"awm_10": {"slot": "mag", "name": "10 发加长弹匣", "file": "AWM_Extended_Box", 
		"kind": "mag", "kg": 0.15, "mag": 10}, 
	"aa12_drum": {"slot": "mag", "name": "20 发弹鼓", "file": "AA12_Drum", 
		"kind": "mag", "kg": 1.1, "mag": 20, "reload": 0.86, "ads": 1.05, 
		"stretch": {"node": "RearCover_Mesh", "box": AABB(Vector3(-0.0849, -0.1729, 0.0275), Vector3(0.1698, 0.1789, 0.006)), "whole": true, "by": Vector3(0.0, 0.0, -0.00145)}}, 
	"deagle_ext": {"slot": "mag", "name": "17 发加长弹匣", "file": "DesertEagle_Extended_Box", 
		"kind": "mag", "kg": 0.4, "mag": 17, "reload": 0.88, 
		"stretch": {"node": "Floorplate_Mesh", "box": AABB(Vector3(-0.0154, -0.1452, 0.0067), Vector3(0.0308, 0.0044, 0.0621)), "whole": true, "by": Vector3(0.0, 0.00105, 0.0)}}, 
	"glock_sup": {"slot": "muzzle", "name": "偏心消音器", "file": "Pistol_Offset_Suppressor", 
		"kind": "suppressor", "kg": 0.2, "recoil": 0.92, "report": 0.3, "fire_suffix": "_sup", "flash": 0.15, "flash_w": 0.35, 
		"flash_light": 0.08, "smoke": 0.6, "sparks": 0.0, "ads": 1.05}, 
	"peq": {"slot": "tactical", "name": "沙色激光指示器", "file": "Tan_Illuminator", 
		"kind": "laser", "kg": 0.22, "hip": 0.55, 
		"stretch": [{"node": "Mount_Mesh", "box": AABB(Vector3(-0.016, 0.0045, -0.028), Vector3(0.033, 0.0015, 0.056)), "by": Vector3(0.0, 0.00355, 0.0)}, 
			{"node": "Housing_Mesh", "box": AABB(Vector3(-0.017, 0.0366, 0.045), Vector3(0.004, 0.0011, 0.004)), "whole": true, "by": Vector3(0.0, -0.00096, 0.0)}]}, 
	"awm_bipod": {"slot": "under", "name": "紧凑两脚架 · 收起", "file": "Compact_Bipod_Folded", 
		"kind": "bipod", "kg": -0.15, "ads": 0.96, 
		"stretch": [{"node": "LeftLeg_Mesh", "box": AABB(Vector3(0.0459, -0.0251, -0.0061), Vector3(0.0023, 0.0142, 0.0142)), "whole": true, "by": Vector3(-0.00055, 0.0, 0.0)}, 
			{"node": "LeftLeg_Mesh", "box": AABB(Vector3(0.0459, -0.0229, -0.0189), Vector3(0.002, 0.0098, 0.0098)), "whole": true, "by": Vector3(-0.00055, 0.0, 0.0)}, 
			{"node": "RightLeg_Mesh", "box": AABB(Vector3(-0.0482, -0.0251, -0.0061), Vector3(0.0023, 0.0142, 0.0142)), "whole": true, "by": Vector3(0.00055, 0.0, 0.0)}, 
			{"node": "RightLeg_Mesh", "box": AABB(Vector3(-0.0479, -0.0229, -0.0189), Vector3(0.002, 0.0098, 0.0098)), "whole": true, "by": Vector3(0.00055, 0.0, 0.0)}, 
			{"node": "Mount_Mesh", "box": AABB(Vector3(0.0159, -0.0056, 0.0104), Vector3(0.0009, 0.0052, 0.0052)), "whole": true, "by": Vector3(0.0, -0.00156, 0.0)}, 
			{"node": "Mount_Mesh", "box": AABB(Vector3(0.0159, -0.0056, -0.0156), Vector3(0.0009, 0.0052, 0.0052)), "whole": true, "by": Vector3(0.0, -0.00156, 0.0)}, 
			{"node": "Mount_Mesh", "box": AABB(Vector3(-0.0151, -0.0061, -0.0241), Vector3(0.0302, 0.0077, 0.0482)), "whole": true, "by": Vector3(0.0, -0.00105, 0.0)}]}, 
	"awm_bipod_open": {"slot": "under", "name": "紧凑两脚架 · 展开", "file": "Compact_Bipod", 
		"kind": "bipod", "kg": -0.15, "sway": 0.8, "recoil": 0.9, "ads": 1.08, 
		"stretch": [{"node": "LeftLeg_Mesh", "box": AABB(Vector3(0.0439, -0.0218, -0.0071), Vector3(0.0048, 0.014, 0.0142)), "whole": true, "by": Vector3(-0.00056, 0.0, 0.0)}, 
			{"node": "LeftLeg_Mesh", "box": AABB(Vector3(0.0478, -0.0343, -0.0049), Vector3(0.0035, 0.0097, 0.0098)), "whole": true, "by": Vector3(-0.00056, 0.0, 0.0)}, 
			{"node": "RightLeg_Mesh", "box": AABB(Vector3(-0.0487, -0.0218, -0.0071), Vector3(0.0048, 0.014, 0.0142)), "whole": true, "by": Vector3(0.00056, 0.0, 0.0)}, 
			{"node": "RightLeg_Mesh", "box": AABB(Vector3(-0.0513, -0.0343, -0.0049), Vector3(0.0035, 0.0097, 0.0098)), "whole": true, "by": Vector3(0.00056, 0.0, 0.0)}, 
			{"node": "Mount_Mesh", "box": AABB(Vector3(0.0159, -0.0056, 0.0104), Vector3(0.0009, 0.0052, 0.0052)), "whole": true, "by": Vector3(0.0, -0.00156, 0.0)}, 
			{"node": "Mount_Mesh", "box": AABB(Vector3(0.0159, -0.0056, -0.0156), Vector3(0.0009, 0.0052, 0.0052)), "whole": true, "by": Vector3(0.0, -0.00156, 0.0)}, 
			{"node": "Mount_Mesh", "box": AABB(Vector3(-0.0151, -0.0061, -0.0241), Vector3(0.0302, 0.0077, 0.0482)), "whole": true, "by": Vector3(0.0, -0.00105, 0.0)}]}, 
	"aug_20": {"slot": "mag", "name": "20 发琥珀短弹匣", "file": "AUG_Short_Smoke_Mag", 
		"kind": "mag", "kg": -0.1, "mag": 20, "reload": 1.1}, 
	"svd_steel": {"slot": "mag", "name": "10 发冲压钢弹匣", "file": "SVD_Panel_Mag", 
		"kind": "mag", "kg": 0.03, "mag": 10, "reload": 1.12, "ads": 1.03}, 
	"m16_stock": {"slot": "stock", "name": "沙色紧凑枪托", "file": "M16_Compact_Stock", 
		"kind": "stock", "kg": -0.2, "ads": 0.93, "recoil": 1.04, 
		"stretch": [
			{"node": "StockBody_Mesh", "box": AABB(Vector3(0.0218, -0.0022, 0.1898), Vector3(0.0011, 0.0044, 0.0044)), "whole": true, "by": Vector3(-0.0006, 0.0, 0.0)}, 
			{"node": "StockBody_Mesh", "box": AABB(Vector3(-0.0229, -0.0022, 0.1898), Vector3(0.0011, 0.0044, 0.0044)), "whole": true, "by": Vector3(0.0006, 0.0, 0.0)}, 
			{"node": "StockBody_Mesh", "box": AABB(Vector3(0.0218, -0.0022, 0.0808), Vector3(0.0011, 0.0044, 0.0044)), "whole": true, "by": Vector3(-0.0006, 0.0, 0.0)}, 
			{"node": "StockBody_Mesh", "box": AABB(Vector3(-0.0229, -0.0022, 0.0808), Vector3(0.0011, 0.0044, 0.0044)), "whole": true, "by": Vector3(0.0006, 0.0, 0.0)}, 
			{"node": "StockBody_Mesh", "box": AABB(Vector3(0.0163, -0.0637, 0.1883), Vector3(0.0014, 0.0174, 0.0134)), "whole": true, "by": Vector3(-0.00205, 0.0, 0.0)}, 
			{"node": "StockBody_Mesh", "box": AABB(Vector3(-0.0177, -0.0637, 0.1883), Vector3(0.0014, 0.0174, 0.0134)), "whole": true, "by": Vector3(0.00205, 0.0, 0.0)}]}, 
	"rpk_stock": {"slot": "stock", "name": "三角骨架枪托", "file": "RPK_Triangle_Stock", 
		"kind": "stock", "kg": -0.35, "ads": 0.92, "recoil": 1.05, 
		"stretch": [
			{"node": "StockFrame_Mesh", "box": AABB(Vector3(0.0138, -0.1002, 0.1858), Vector3(0.0034, 0.0104, 0.0104)), "whole": true, "by": Vector3(-0.00055, 0.0, 0.0)}, 
			{"node": "StockFrame_Mesh", "box": AABB(Vector3(-0.0172, -0.1002, 0.1858), Vector3(0.0034, 0.0104, 0.0104)), "whole": true, "by": Vector3(0.00055, 0.0, 0.0)}, 
			{"node": "CheekRiser_Mesh", "box": AABB(Vector3(0.02, -0.0192, 0.1728), Vector3(0.0011, 0.0044, 0.0044)), "whole": true, "by": Vector3(-0.00054, 0.0, 0.0)}, 
			{"node": "CheekRiser_Mesh", "box": AABB(Vector3(-0.0211, -0.0192, 0.1728), Vector3(0.0011, 0.0044, 0.0044)), "whole": true, "by": Vector3(0.00054, 0.0, 0.0)}]}, 
	"awm_stock": {"slot": "stock", "name": "可调托腮枪托", "file": "AWM_Adjustable_Stock", 
		"kind": "stock", "kg": 0.25, "recoil": 0.9, "sway": 0.85, 
		"stretch": [
			{"node": "ButtpadCarrier_Mesh", "box": AABB(Vector3(0.0213, -0.0752, 0.2048), Vector3(0.0074, 0.0244, 0.0244)), "whole": true, "by": Vector3(-0.00255, 0.0, 0.0)}, 
			{"node": "CheekRiser_Mesh", "box": AABB(Vector3(0.0208, -0.0062, 0.0578), Vector3(0.0044, 0.0124, 0.0124)), "whole": true, "by": Vector3(-0.00205, 0.0, 0.0)}, 
			{"node": "CheekRiser_Mesh", "box": AABB(Vector3(-0.0252, -0.0062, 0.0578), Vector3(0.0044, 0.0124, 0.0124)), "whole": true, "by": Vector3(0.00205, 0.0, 0.0)}, 
			{"node": "CheekRiser_Mesh", "box": AABB(Vector3(0.0208, -0.0062, 0.1438), Vector3(0.0044, 0.0124, 0.0124)), "whole": true, "by": Vector3(-0.00205, 0.0, 0.0)}, 
			{"node": "CheekRiser_Mesh", "box": AABB(Vector3(-0.0252, -0.0062, 0.1438), Vector3(0.0044, 0.0124, 0.0124)), "whole": true, "by": Vector3(0.00205, 0.0, 0.0)}, 
			{"node": "StockFrame_Mesh", "box": AABB(Vector3(0.0223, -0.0678, 0.0392), Vector3(0.0011, 0.0056, 0.0056)), "whole": true, "by": Vector3(-0.00055, 0.0, 0.0)}, 
			{"node": "StockFrame_Mesh", "box": AABB(Vector3(-0.0234, -0.0678, 0.0392), Vector3(0.0011, 0.0056, 0.0056)), "whole": true, "by": Vector3(0.00055, 0.0, 0.0)}, 
			{"node": "StockFrame_Mesh", "box": AABB(Vector3(0.0223, -0.1038, 0.1772), Vector3(0.0011, 0.0056, 0.0056)), "whole": true, "by": Vector3(-0.00055, 0.0, 0.0)}, 
			{"node": "StockFrame_Mesh", "box": AABB(Vector3(-0.0234, -0.1038, 0.1772), Vector3(0.0011, 0.0056, 0.0056)), "whole": true, "by": Vector3(0.00055, 0.0, 0.0)}]}, 
	"mp7_stock_in": {"slot": "stock", "name": "收起枪托", "kind": "pose", 
		"ads": 0.9, "handling": 1.05, "pose": [{"node": "Stock", "by": Vector3(0.0, 0.0, -0.223)}], 
		"stats": {"spread": 0.011, "ads_fov": 65.0, "zero_m": 25.0}, 
		"recoil_set": {"back": 0.024, "lift": 0.009, "side": 0.0035, "flip_deg": 3.2, "yaw_deg": 1.5, "roll_deg": 2.4, "roll_bias_deg": 0.6, 
			"pivot_back": 0.06, "pos_spring": Vector2(32.0, 0.7), "rot_spring": Vector2(26.0, 0.5), 
			"punch_deg": Vector3(0.95, 0.4, 0.65), "punch_spring": Vector2(21.0, 0.66), "climb_deg": 0.42, "climb_side_deg": 0.26, 
			"torso_deg": 0.7, "twist_deg": 0.6, "torso_spring": Vector2(16.0, 0.6), "bloom": 0.0042, "bloom_max": 0.03, "bloom_recover": 4.5, 
			"ads_gun": 0.55, "ads_flip": 0.65, "ads_view": 0.9, "ads_body": 0.7}, 
		"motion_set": {"sprint_in": 11.0, "sprint_out": 16.0, "bob_rate": 1.1, "bob_amp": 0.0112, "sway_amp": 1.1, "sway_rate": 1.18, 
			"hip_sway": 1.15, "ads_sway": 0.6}}, 
	"mp7_grip_fold": {"slot": "under", "name": "折叠前握把", "kind": "pose", 
		"ads": 0.95, "recoil": 1.06, 
		"pose": [{"node": "Foregrip", "xf": Transform3D(Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)), Vector3(0.0, -0.032319, -0.119441))}], 
		"hand": Transform3D(Basis(Vector3(-0.9701, 0.2425, 0.0), Vector3(-0.2425, -0.9701, 0.0), Vector3(0.0, 0.0, 1.0)), Vector3(-0.01, -0.068, -0.08))}, 
	"aug_grip_fold": {"slot": "under", "name": "折叠前握把", "kind": "pose", 
		"ads": 0.95, "recoil": 1.08, 
		"pose": [{"node": "Foregrip", "xf": Transform3D(Basis(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0)), Vector3(0.0, -0.0313, -0.0257))}], 
		"hand": Transform3D(Basis(Vector3(-0.9701, 0.2425, 0.0), Vector3(-0.2425, -0.9701, 0.0), Vector3(0.0, 0.0, 1.0)), Vector3(-0.01, -0.0645, -0.286))}, 
	"val_stock_fold": {"slot": "stock", "name": "折叠枪托", "kind": "pose", 
		"ads": 0.88, "handling": 1.06, "recoil": 1.3, "sway": 1.2, 
		"pose": [{"node": "Stock", "xf": Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0)), Vector3(-0.038, 0.0, 0.32))}]}, 
	"mac10_stock_out": {"slot": "stock", "name": "展开枪托", "kind": "pose", 
		"ads": 1.08, "handling": 0.96, "recoil": 0.8, "sway": 0.85, "stats": {"spread": 0.011}, 
		"pose": [{"node": "Stock_Mesh", "box": AABB(Vector3(-0.06, -0.09, 0.1135), Vector3(0.12, 0.16, 0.06)), "by": Vector3(0.0, 0.0, 0.17)}]}, 
	"glock_auto": {"slot": "fire", "name": "全自动", "kind": "pose", "kg": 0.01, 
		"recoil": 1.15, "stats": {"auto": true, "rof": 0.055, "spread": 0.006}, 
		"recoil_set": {"climb_deg": 0.95, "climb_side_deg": 0.4, "yaw_deg": 1.6, "bloom": 0.0065, "bloom_max": 0.045, "bloom_recover": 4.0}, 
		"on": "Bolt", "boxes": [[Vector3(-0.0149, 0.0035, 0.074), Vector3(0.0024, 0.008, 0.012)], [Vector3(-0.0163, 0.0005, 0.0715), Vector3(0.0022, 0.0035, 0.005)]]}, 
}
static var PARTS: Dictionary = BUILTIN_PARTS.merged(GunSkin.all()).duplicate(true)

const ADAPTERS =  {
	"akmount": {"name": "AK 侧装瞄具架", "file": "AK_Side_Optic_Mount", "kind": "mount", "kg": 0.2}, 
}

const RIFLE_OPTICS =  ["micro", "holo", "prism", "acog", "lpvo"]
const LONG_OPTICS =  ["micro", "holo", "prism", "acog", "lpvo", "hs"]
const SMG_OPTICS =  ["micro", "holo", "prism", "acog"]
const MAG_DOTS =  ["micro", "holo"]
const RAIL_TACTICAL =  ["scout", "dbal"]
const PISTOL_TACTICAL =  ["plight", "pcombo"]
const RAIL_GRIPS =  ["rvg", "afg", "stubby", "fold"]

const BUILTIN_SOCKETS =  {
	"AK47": {
		"optic": {"pos": Vector3(0.0, 0.0625, 0.046), "side": "top", "parts": RIFLE_OPTICS, 
			"mount": {"id": "akmount", "z": 0.06, "yaw": PI}, "shift": {"prism": 0.008}, 
			"posts": [[Vector3(-0.02405, -0.0205, 0.106), Vector3(0.0095, 0.017, 0.118)]]}, 
		"under": {"pos": Vector3(0.0, -0.0385, -0.145), "side": "bottom", "rail": 0.1, "parts": RAIL_GRIPS, 
			"shift": {"rvg": 0.03, "stubby": 0.03, "fold": 0.03}, 
			"bed": [0.0051, 0.004, 0.0033, 0.003, 0.0029, 0.0028, 0.0023, 0.0014, 0.0, 0.0]}, 
		"tactical": {"pos": Vector3(0.0305, -0.004, -0.15), "side": "right", "rail": 0.072, "parts": RAIL_TACTICAL}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, -0.0083, 0.0025), "parts": ["rpk_30", "rpk_75", "ak_steel"], 
			"at": {"ak_steel": {"pos": Vector3(0.0, -0.0012, 0.001)}}}, 
		"muzzle": {"pos": Vector3(0.0, 0.0004, -0.4272), "hide": ["Muzzle"], "parts": ["ak_flash", "ak_brake", "ak_sup"]}, 
		"magnifier": {"parts": ["flip3"], "dot": {"holo": 0.008}}, 
	}, 
	"M16": {
		"optic": {"pos": Vector3(0.0, 0.0805, 0.118), "side": "top", "rail": 0.108, 
			"parts": ["micro", "holo", "m16_box", "prism", "acog", "lpvo", "hs"], 
			"lift": {"lpvo": 0.001, "hs": 0.001}, "bed_w": 0.018, 
			"bed": [0.0158, 0.0149, 0.014, 0.0132, 0.0123, 0.0114, 0.0105, 0.0096, 0.0087, 0.0079]}, 
		"under": {"pos": Vector3(0.0, -0.0375, -0.105), "side": "bottom", "rail": 0.116, "parts": RAIL_GRIPS, 
			"shift": {"rvg": 0.03, "stubby": 0.03, "fold": 0.03}, 
			"bed": [0.0013, 0.0012, 0.0011, 0.0009, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}, 
		"tactical": {"pos": Vector3(0.0348, -0.002, -0.18), "side": "right", "rail": 0.1, "parts": ["scout", "dbal", "peq"], 
			"bed": [0.0019, 0.0018, 0.0017, 0.0015, 0.0014, 0.0013, 0.0012, 0.0, 0.0, 0.0]}, 
		"mag": {"parent": "Magazine", "pos": Vector3.ZERO, "parts": ["m16_20", "m16_30w", "m16_drum"]}, 
		"muzzle": {"pos": Vector3(0.0, 0.0, -0.4671), "hide": ["Muzzle"], "parts": ["m16_flash", "m16_brake", "m16_sup"]}, 
		"stock": {"pos": Vector3(0.0, 0.0, 0.225), "parts": ["m16_stock"], 
			"strip": {"Body_Mesh": [AABB(Vector3(-0.025, -0.115, 0.232), Vector3(0.05, 0.13, 0.28)), 
				AABB(Vector3(-0.003, -0.125, 0.435), Vector3(0.006, 0.022, 0.033))]}}, 
	}, 
	"RPK": {
		"optic": {"pos": Vector3(0.0, 0.0575, 0.16), "side": "top", "parts": LONG_OPTICS, 
			"shift": {"hs": -0.06, "lpvo": -0.03}, 
			"mount": {"id": "akmount", "z": 0.0, "yaw": PI}, 
			"posts": [[Vector3(-0.025, -0.0255, 0.16), Vector3(0.007, 0.019, 0.118)]]}, 
		"under": {"pos": Vector3(0.0, -0.041, -0.06), "side": "bottom", "rail": 0.1, "parts": RAIL_GRIPS, 
			"shift": {"rvg": 0.03, "stubby": 0.03, "fold": 0.03}, 
			"bed": [0.0014, 0.002, 0.0022, 0.0022, 0.0021, 0.002, 0.0018, 0.0015, 0.001, 0.0]}, 
		"tactical": {"pos": Vector3(0.0269, -0.014, -0.08), "side": "right", "rail": 0.072, "parts": RAIL_TACTICAL}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, 0.0, 0.033), "parts": ["rpk_30", "rpk_75"]}, 
		"muzzle": {"pos": Vector3(0.0, 0.0, -0.5145), "parts": ["rpk_flash", "rpk_brake", "rpk_sup"], 
			"strip": {"Barrel_Mesh": [AABB(Vector3(-0.012, -0.012, -0.53), Vector3(0.024, 0.024, 0.0156))]}}, 
		"magnifier": {"parts": ["flip3"], "dot": {"micro": -0.045, "holo": -0.033}}, 
		"stock": {"pos": Vector3(0.0, -0.004, 0.299), "hide": ["Stock"], "parts": ["rpk_stock"]}, 
	}, 
	"M249": {
		"optic": {"parent": "TopCover", "pos": Vector3(0.0, 0.045, 0.12), "side": "top", "parts": ["micro", "holo", "prism", "acog"], 
			"shift": {"holo": 0.005, "prism": 0.01, "acog": -0.015}}, 
		"tactical": {"pos": Vector3(0.048, -0.03, -0.17), "side": "right", "rail": 0.072, "parts": RAIL_TACTICAL}, 
		"muzzle": {"pos": Vector3(0.0, 0.0, -0.4635), "parts": ["m16_flash", "m16_brake", "m16_sup"], 
			"strip": {"Barrel_Mesh": [AABB(Vector3(-0.013, -0.013, -0.53), Vector3(0.026, 0.026, 0.0685))]}}, 
	}, 
	"AUG": {
		"optic": {"pos": Vector3(0.0, 0.0175, -0.134), "side": "top", "rail": 0.098, "parts": ["aug_irons"], 
			"bed": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0023], 
			"none": "1.5× 原厂瞄镜", "hide": ["Optic"], 
			"irons": {"rear": Vector3(0.0, 0.056, -0.097), "front": Vector3(0.0, 0.056, -0.172), "base": 0.0175, 
				"relief": 0.2085, "ads_fov": 56.0, "make": "buis", "mat": "Receiver black"}}, 
		"tactical": {"pos": Vector3(0.0295, 0.0, -0.17), "side": "right", "rail": 0.072, "parts": RAIL_TACTICAL, 
			"bed": [0.0, 0.0046, 0.0048, 0.0048, 0.0048, 0.0048, 0.0048]}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, -0.0052, 0.0), "parts": ["aug_42", "aug_20"], 
			"at": {"aug_20": {"pos": Vector3.ZERO}}}, 
		"muzzle": {"pos": Vector3(0.0, 0.0, -0.4558), "parts": ["aug_flash", "aug_brake", "aug_sup"], 
			"strip": {"Barrel_Mesh": [AABB(Vector3(-0.012, -0.012, -0.51), Vector3(0.024, 0.024, 0.0545))]}}, 
		"under": {"pos": Vector3(0.0, -0.09, -0.24), "parts": ["aug_grip_fold"], "label": "前握把", "none": "展开"}, 
	}, 
	"SVD": {
		"optic": {"pos": Vector3(-0.016, 0.063, 0.22), "parts": ["svd_irons", "pso4"], "none": "PSO-1 4×", 
			"at": {"pso4": {"pos": Vector3(0.011, -0.0292, 0.2294)}}, 
			"irons": {"rear": Vector3(0.0, 0.0384, 0.0603), "front": Vector3(0.0, 0.0397, -0.5119), "relief": 0.255, 
				"ads_fov": 56.0, "make": "notch", "mat": "02 | Machined steel", 
				"icon": AABB(Vector3(-0.012, -0.012, -0.535), Vector3(0.024, 0.06, 0.045)), 
				"strip": {"Body_Mesh": [AABB(Vector3(-0.05, 0.012, 0.07), Vector3(0.08, 0.1, 0.33)), 
					AABB(Vector3(-0.05, -0.045, 0.2), Vector3(0.0255, 0.07, 0.07))]}}}, 
		"tactical": {"pos": Vector3(0.0303, 0.0, -0.2), "side": "right", "rail": 0.072, "rail_z": 0.012, "parts": RAIL_TACTICAL, 
			"bed": [0.0051, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0023]}, 
		"muzzle": {"pos": Vector3(0.0, 0.0, -0.5354), "hide": ["Muzzle"], "parts": ["svd_flash", "svd_brake", "svd_sup"]}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, -0.002, 0.002), "parts": ["svd_steel"]}, 
	}, 
	"AWM": {
		"optic": {"pos": Vector3(0.0, 0.046, 0.3), "side": "top", "parts": ["awm_irons", "micro", "holo", "prism", "acog", "awm_mid", "lpvo", "hs"], 
			"at": {"awm_mid": {"pos": Vector3(0.0, 0.046, 0.266)}}, 
			"none": "4–12× 原厂瞄镜", "hide": ["ScopeBody", "ScopeRings", "ScopeTurrets", "ScopeReticle", "ScopeField"], 
			"irons": {"rear": Vector3(0.0, 0.07, 0.335), "front": Vector3(0.0, 0.07, 0.11), "base": 0.046, 
				"relief": 0.18, "ads_fov": 56.0, "make": "buis", "mat": "Black"}}, 
		"tactical": {"pos": Vector3(0.041, -0.02, 0.06), "side": "right", "parts": RAIL_TACTICAL}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, -0.004, 0.001), "parts": ["awm_10"]}, 
		"stock": {"pos": Vector3(0.0, -0.033, 0.465), "hide": ["Stock"], "cut": {"Chassis_Mesh": 0.458}, "parts": ["awm_stock"]}, 
		"under": {"pos": Vector3(0.0, -0.048, -0.074), "parts": ["awm_bipod", "awm_bipod_open"], "label": "两脚架", "none": "原厂两脚架", 
			"hide": ["BipodMount", "BipodLeft", "BipodRight"]}, 
	}, 
	"ASVal": {
		"optic": {"pos": Vector3(-0.027, -0.004, 0.005), "parts": ["val_reflex"]}, 
		"stock": {"pos": Vector3(0.0, -0.03, 0.18), "parts": ["val_stock_fold"], "none": "展开"}, 
	}, 
	"M870": {
		"optic": {"pos": Vector3(0.0, 0.024, 0.09), "side": "top", "rail": 0.1, "rail_z": -0.02, "parts": ["micro", "holo"], 
			"bed": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.002]}, 
		"tactical": {"pos": Vector3(0.0285, -0.0298, -0.33), "side": "right", "rail": 0.03, "parts": ["scout"], 
			"clamp": {"center": Vector3(0.0, -0.02985, -0.33), "radius": 0.0145, "width": 0.014}, 
			"posts": [[Vector3(0.019, -0.0298, -0.33), Vector3(0.0045, 0.014, 0.012)]]}, 
		"mag": {"pos": Vector3(-0.022, -0.022, 0.07), "yaw": PI, "parts": ["shells"], "label": "弹托", "none": "无"}, 
	}, 
	"AA12": {
		"optic": {"pos": Vector3(0.0, 0.0583, 0.088), "side": "top", "rail": 0.09, "parts": ["micro", "holo"], 
			"hide": ["FrontSight", "RearSight"], "bed": [0.0009, 0.0008, 0.0008, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, -0.0002, 0.003), "parts": ["aa12_drum"]}, 
		"under": {"pos": Vector3(0.0, -0.0303, -0.14), "side": "bottom", "rail": 0.1, "parts": RAIL_GRIPS, 
			"shift": {"rvg": 0.03, "stubby": 0.03, "fold": 0.03}, 
			"bed": [0.0025, 0.002, 0.0016, 0.0012, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}, 
		"tactical": {"pos": Vector3(0.0367, 0.012, -0.2), "side": "right", "rail": 0.072, "parts": RAIL_TACTICAL, 
			"bed": [0.0011, 0.0011, 0.0, 0.0, 0.0, 0.0, 0.0]}, 
	}, 
	"MP7": {
		"optic": {"pos": Vector3(0.0, 0.0501, 0.04), "side": "top", "parts": ["rd", "micro", "holo", "prism", "acog"], 
			"hide": ["FrontSight", "RearSight"]}, 
		"tactical": {"pos": Vector3(0.0275, 0.001, -0.06), "side": "right", "rail": 0.072, "parts": RAIL_TACTICAL}, 
		"magnifier": {"parts": ["flip3"], "dot": {"micro": -0.03, "holo": -0.015}}, 
		"under": {"pos": Vector3(0.0, -0.09, -0.12), "parts": ["mp7_grip_fold"], "label": "前握把", "none": "展开"}, 
		"stock": {"pos": Vector3(0.0, 0.0, 0.25), "parts": ["mp7_stock_in"], "none": "拉出"}, 
	}, 
	"MAC10": {
		"tactical": {"pos": Vector3(0.0332, -0.006, -0.07), "side": "right", "rail": 0.072, "parts": RAIL_TACTICAL}, 
		"stock": {"pos": Vector3(0.0, 0.0, 0.05), "parts": ["mac10_stock_out"], "none": "收起"}, 
	}, 
	"MP5K": {
		"optic": {"pos": Vector3(0.0, 0.0427, 0.045), "side": "top", "rail": 0.09, "parts": SMG_OPTICS, "bed_w": 0.017, 
			"bed": [0.0049, 0.0049, 0.0049, 0.0027, 0.0049, 0.0049, 0.0049, 0.0049, 0.0049]}, 
		"tactical": {"pos": Vector3(0.0255, 0.0, -0.118), "side": "right", "rail": 0.072, "rail_z": 0.02, "parts": RAIL_TACTICAL, 
			"bed": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0037, 0.0035]}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, -0.005, 0.0027), "parts": ["mp5_30s", "mp5_30c"]}, 
	}, 
	"Crossbow": {
		"optic": {"pos": Vector3(0.0, 0.0514, 0.0), "parts": ["xbow_irons", "xbow4"], "none": "4× 原厂瞄镜", "hide": ["Scope"], 
			"at": {"xbow4": {"pos": Vector3(0.0, 0.0294, 0.0)}}, 
			"irons": {"rear": Vector3(0.0, 0.0505, 0.05), "front": Vector3(0.0, 0.0505, -0.06), "base": 0.0293, 
				"relief": 0.16, "ads_fov": 56.0, "make": "buis", "mat": "Optic anodized", 
				"strip": {"ScopeMount_Mesh": [AABB(Vector3(-0.021, 0.02, 0.017), Vector3(0.042, 0.05, 0.017)), 
					AABB(Vector3(-0.021, 0.02, -0.0405), Vector3(0.042, 0.05, 0.017))]}, 
				"keep": {"ScopeMount_Mesh": [AABB(Vector3(-0.011, 0.022, -0.08), Vector3(0.022, 0.0075, 0.17))]}}}, 
		"mag": {"pos": Vector3(0.095, -0.115, -0.16), "parts": ["quiver"], "label": "箭袋", "none": "无", 
			"posts": [[Vector3(0.0305, -0.0925, -0.16), Vector3(0.004, 0.045, 0.024)], 
				[Vector3(0.06185, -0.1125, -0.16), Vector3(0.0667, 0.005, 0.024)], 
				[Vector3(0.095, -0.131, -0.047), Vector3(0.012, 0.0055, 0.008)]]}, 
	}, 
	"M32A1": {
		"optic": {"pos": Vector3(0.0, 0.0724, -0.0516), "parts": ["m32_2x"], "none": "M2A1 反射瞄具", 
			"hide": ["M2A1 optic", "Optic glass", "Display reticle"], 
			"strip": {"Optic mount | geometry": [AABB(Vector3(-0.03, 0.0712, -0.12), Vector3(0.06, 0.06, 0.14))]}}, 
	}, 
	"Glock17": {
		"optic": {"parent": "Bolt", "pos": Vector3(0.0, 0.0124, 0.043), "side": "top", "parts": ["reflex"]}, 
		"tactical": {"pos": Vector3(0.0, -0.024, -0.066), "side": "top", "parts": PISTOL_TACTICAL}, 
		"mag": {"parent": "Magazine", "pos": Vector3(0.0, 0.0427, -0.0112), "parts": ["glock_24", "glock_33", "glock_drum"]}, 
		"fire": {"pos": Vector3(-0.015, 0.004, 0.074), "parts": ["glock_auto"]}, 
		"muzzle": {"pos": Vector3(0.0, 0.0011, -0.101), "parts": ["glock_sup"]}, 
	}, 
	"DesertEagle": {
		"optic": {"pos": Vector3(0.0, 0.0256, -0.03), "side": "top", "parts": ["rd", "reflex"]}, 
		"tactical": {"pos": Vector3(0.0, -0.0165, -0.075), "side": "top", "parts": PISTOL_TACTICAL}, 
		"mag": {"parent": "Magazine", "pos": Vector3.ZERO, "parts": ["deagle_ext"]}, 
	}, 
	"Beretta92FS": {
		"tactical": {"pos": Vector3(0.0, -0.0285, -0.06), "side": "top", "parts": PISTOL_TACTICAL}, 
	}, 
}
static var SOCKETS: Dictionary = BUILTIN_SOCKETS.duplicate(true)

const GLASS_NAMES =  ["Glass", "CoatedLens", "WindowTint"]
const CLEAR_NAMES =  ["AA_Clear", "AA_ClearRim"]

static var _shapes =  {}
static var _adapters =  {}
static var _glass_mat: StandardMaterial3D
static var _clear_mat: StandardMaterial3D
static var _adapter_mat: StandardMaterial3D
static var _reticles =  {}
static var _stripped =  {}
static var _irons =  {}


static func part(id: String) -> Dictionary:
	var p: Dictionary = PARTS.get(id, ADAPTERS.get(id, {}))
	return p


static func slot_of(id: String) -> String:
	return str(part(id).get("slot", ""))


static func part_name(id: String) -> String:
	return Lang.t(str(part(id).get("name", id)))


static func part_desc(id: String) -> String:
	return Lang.t(str(part(id).get("desc", "")))


static func slot_name(slot: String, weapon_id =  "") -> String:
	return Lang.t(str(socket(weapon_id, slot).get("label", SLOT_NAMES.get(slot, slot))))


static func slot_none(slot: String, weapon_id =  "") -> String:
	return Lang.t(str(socket(weapon_id, slot).get("none", SLOT_NONE.get(slot, "无"))))


static func icon(id: String) -> Texture2D:
	var p =  part(id)
	if p.has("icon"):
		return ModAssets.texture(str(p.icon))
	var path =  ICON_DIR + id + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func can_modify(weapon_id: String) -> bool:
	return not slots_for(weapon_id).is_empty()


static func slots_for(weapon_id: String) -> Array[String]:
	var out: Array[String] = []
	var table: Dictionary = SOCKETS.get(weapon_id, {})
	for s: String in SLOTS:
		if (table.has(s) or (s in LOOKS and skinnable(weapon_id))) and not options(weapon_id, s).is_empty():
			out.append(s)
	return out


static func skinnable(weapon_id: String) -> bool:
	return is_gun(weapon_id) or GunSkin.own_skins(weapon_id)


static func is_gun(weapon_id: String) -> bool:
	return SOCKETS.has(weapon_id) or FPWeapon.STATS.has(weapon_id)


static func socket(weapon_id: String, slot: String) -> Dictionary:
	if slot in LOOKS or slot == GunSkin.WHOLE:
		if not skinnable(weapon_id):
			return {}
		if slot == "skin":
			return {"parts": GunSkin.skin_ids(weapon_id)}
		if not is_gun(weapon_id):
			return {}
		return {"parts": GunSkin.coat_ids() if slot == GunSkin.WHOLE else GunSkin.layer_ids(slot)}
	var table: Dictionary = SOCKETS.get(weapon_id, {})
	var s: Dictionary = table.get(slot, {})
	return s


static func options(weapon_id: String, slot: String) -> Array[String]:
	var out: Array[String] = []
	var s =  socket(weapon_id, slot)
	var ids: Array = s.get("parts", [])
	for id in ids:
		var pid =  str(id)
		if not PARTS.has(pid) or slot_of(pid) != slot:
			continue
		if pid == LEGACY_DOT and not WeaponOptic.can_mount(weapon_id):
			continue
		out.append(pid)
	return out


static func unpack(build: String) -> Dictionary:
	var out =  {}
	for id in build.split(SEP, false):
		var slot =  slot_of(id)
		if slot == GunSkin.WHOLE:
			for layer: String in GunSkin.LAYERS:
				if not out.has(layer):
					out[layer] = GunSkin.layer_id(id, layer)
		elif slot != "" and not out.has(slot):
			out[slot] = id
	return out


static func pack(parts: Dictionary) -> String:
	var ids: Array[String] = []
	for s: String in SLOTS:
		var id =  str(parts.get(s, ""))
		if id != "":
			ids.append(id)
	return SEP.join(ids)


static func clean(weapon_id: String, build: String) -> String:
	if build == "":
		return ""
	var keep =  {}
	var parts =  unpack(build.left(128))
	for s: String in parts:
		if options(weapon_id, s).has(str(parts[s])):
			keep[s] = parts[s]
	if keep.has("magnifier") and not MAG_DOTS.has(str(keep.get("optic", ""))):
		keep.erase("magnifier")
	return pack(keep)


static func with_part(weapon_id: String, build: String, slot: String, id: String) -> String:
	var parts =  unpack(build)
	if slot == GunSkin.WHOLE:
		for layer: String in GunSkin.LAYERS:
			parts.erase(layer)
			if id != "":
				parts[layer] = GunSkin.layer_id(id, layer)
	elif id == "":
		parts.erase(slot)
	else:
		parts[slot] = id
	if slot == "magnifier" and id != "" and not MAG_DOTS.has(str(parts.get("optic", ""))):
		for dot: String in MAG_DOTS:
			if options(weapon_id, "optic").has(dot):
				parts["optic"] = dot
				break
	return clean(weapon_id, pack(parts))


static func part_in(build: String, slot: String) -> String:
	return str(unpack(build).get(slot, ""))


static func looks_of(build: String) -> String:
	var parts =  unpack(build)
	var keep =  {}
	for s: String in LOOKS:
		if parts.has(s):
			keep[s] = parts[s]
	return pack(keep)


static func skin_locked(build: String) -> bool:
	return part_in(build, "skin") != ""


static func has_part(build: String, id: String) -> bool:
	return build != "" and build.split(SEP, false).has(id)


static func tag_of(pair: Array) -> String:
	return str(pair[2]) if pair.size() > 2 else ""


static func tagged(pair: Array, build: String) -> Array:
	var out =  [pair[0], pair[1]]
	if build != "":
		out.append(build)
	return out


static func base_mass(weapon_id: String) -> float:
	return float(DroppedWeapon.MASS.get(weapon_id, MASS_DEFAULT))


static func part_mass(weapon_id: String, id: String) -> float:
	var p =  part(id)
	var per: Dictionary = p.get("kg_for", {})
	return float(per.get(weapon_id, p.get("kg", 0.0)))


static func added_mass(weapon_id: String, build: String) -> float:
	var kg =  0.0
	for id in build.split(SEP, false):
		kg += part_mass(weapon_id, id)
		var mount: Dictionary = socket(weapon_id, slot_of(id)).get("mount", {})
		if not mount.is_empty():
			kg += part_mass(weapon_id, str(mount.get("id", "")))
	return kg


static func mass_of(weapon_id: String, build: String) -> float:
	return maxf(0.1, base_mass(weapon_id) + added_mass(weapon_id, build))


static func mag_of(weapon_id: String, build: String) -> int:
	var base: Dictionary = FPWeapon.STATS.get(weapon_id, {})
	var n =  int(base.get("mag", 0))
	var id =  part_in(build, "mag")
	if id != "":
		n = int(part(id).get("mag", n))
	return n


static func tune(weapon_id: String, build: String) -> Dictionary:
	var t =  {"ads": 1.0, "handling": 1.0, "recoil": 1.0, "sway": 1.0, "hip": 1.0, "reload": 1.0, "kg": 0.0}
	if build == "":
		return t
	var kg =  added_mass(weapon_id, build)
	var r =  kg / base_mass(weapon_id)
	t.kg = kg
	t.ads = maxf(0.8, 1.0 + ADS_PER_KG * r)
	t.handling = clampf(1.0 - HANDLING_PER_KG * r, 0.7, 1.12)
	t.sway = clampf(1.0 + SWAY_PER_KG * r, 0.85, 1.4)
	for id in build.split(SEP, false):
		var p =  part(id)
		t.recoil *= float(p.get("recoil", 1.0))
		t.ads *= float(p.get("ads", 1.0))
		t.hip *= float(p.get("hip", 1.0))
		t.reload *= float(p.get("reload", 1.0))
		t.sway *= float(p.get("sway", 1.0))
		t.handling *= float(p.get("handling", 1.0))
	return t


static func stats_for(weapon_id: String, build: String) -> Dictionary:
	var base: Dictionary = FPWeapon.STATS.get(weapon_id, FPWeapon.STATS["AK47"])
	var s =  base.duplicate(true)
	if build == "":
		return s
	for id in build.split(SEP, false):
		var over: Dictionary = part(id).get("stats", {})
		s.merge(over, true)
	var t =  tune(weapon_id, build)
	s["mag"] = mag_of(weapon_id, build)
	s["ads_time"] = float(s.get("ads_time", FPWeapon.ADS_TIME)) * float(t.ads)
	var irons =  irons_of(weapon_id, build)
	if not irons.is_empty():
		s.erase("scope_sensitivity")
		s["ads_fov"] = float(irons.get("ads_fov", s.ads_fov))
	var optic =  part(part_in(build, "optic"))
	if str(optic.get("kind", "")) == "scope":
		var zoom: Array = optic.zoom
		s["ads_fov"] = float(optic.get("ads_fov", s.ads_fov))
		s["scope_sensitivity"] = zoom_sensitivity(float(zoom[0]))
	var muzzle =  part(part_in(build, "muzzle"))
	if not muzzle.is_empty():
		for key: String in FLASH_KEYS:
			var stat: String = FLASH_KEYS[key]
			if muzzle.has(key) and s.has(stat):
				s[stat] = float(s[stat]) * float(muzzle[key])
		s["report"] = float(muzzle.get("report", 1.0))
		s["sparks"] = float(muzzle.get("sparks", 1.0))
		s["fire_db"] = float(muzzle.get("fire_db", 0.0))
		s["fire_suffix"] = str(muzzle.get("fire_suffix", ""))
		if str(muzzle.get("kind", "")) == "suppressor" and str(s.get("fire_reach", "gunshot")) == "gunshot":
			s["fire_reach"] = "suppressed"
	var mag =  part(part_in(build, "magnifier"))
	if not mag.is_empty():
		var mz: Array = mag.zoom
		s["dot_fov"] = float(s.ads_fov)
		s["mag_fov"] = float(mag.get("ads_fov", s.ads_fov))
		s["mag_sensitivity"] = zoom_sensitivity(float(mz[0]))
	return s


static func feel(build: String, key: String) -> Dictionary:
	var out =  {}
	for id in build.split(SEP, false):
		var over: Dictionary = part(id).get(key, {})
		out.merge(over, true)
	return out


static func posed(weapon_id: String, slot: String) -> bool:
	var ids =  options(weapon_id, slot)
	for id in ids:
		if str(part(id).get("kind", "")) != "pose":
			return false
	return not ids.is_empty()


static func muzzle_kind(build: String) -> String:
	return str(part(part_in(build, "muzzle")).get("kind", ""))


static func fire_point(weapon_id: String, build: String, fire: Transform3D) -> Transform3D:
	var id =  part_in(build, "muzzle")
	if id == "" or socket(weapon_id, "muzzle").is_empty():
		return fire
	var sh =  shape(id)
	if not sh.has("EffectOrigin"):
		return fire
	var tip: Transform3D = sh["EffectOrigin"]
	var at =  socket_xf(weapon_id, "muzzle", id) * tip.origin
	var bore =  fire.basis.orthonormalized()
	var ahead =  (at - fire.origin).dot( - bore.z)
	return Transform3D(fire.basis, fire.origin - bore.z * ahead)


static func irons_of(weapon_id: String, build: String) -> Dictionary:
	if str(part(part_in(build, "optic")).get("kind", "")) != "irons":
		return {}
	var irons: Dictionary = socket(weapon_id, "optic").get("irons", {})
	return irons


static func own_optic(weapon_id: String, build: String) -> bool:
	return WeaponScope.has_optic(weapon_id) and part_in(build, "optic") == ""


static func zoom_sensitivity(mag: float) -> float:
	return clampf(pow(maxf(mag, 1.0), -0.87), 0.05, 1.0)


static func zooms(build: String, weapon_id =  "") -> Array:
	if weapon_id != "" and own_optic(weapon_id, build):
		var own: Array = WeaponScope.OPTICS[weapon_id].get("zoom", [])
		return own
	var optic =  part(part_in(build, "optic"))
	var z: Array = optic.get("zoom", [])
	return z


static func summary(weapon_id: String, build: String) -> Dictionary:
	var base: Dictionary = FPWeapon.STATS.get(weapon_id, {})
	var t =  tune(weapon_id, build)
	var z =  zooms(build, weapon_id)
	var own_scope: Dictionary = WeaponScope.OPTICS.get(weapon_id, {}) if own_optic(weapon_id, build) else {}
	var zoom_lo =  float(own_scope.get("magnification", 1.0))
	var zoom_hi =  zoom_lo
	if not z.is_empty():
		zoom_lo = float(z[0])
		zoom_hi = float(z[z.size() - 1])
	var mz: Array = part(part_in(build, "magnifier")).get("zoom", [])
	if not mz.is_empty():
		zoom_hi = maxf(zoom_hi, float(mz[0]))
	var gadget =  part(part_in(build, "tactical"))
	return {
		"recoil": 1.0 / float(t.recoil), 
		"ads": 1.0 / float(t.ads), 
		"handling": float(t.handling), 
		"reload": float(t.handling) * float(t.reload), 
		"hip": 1.0 / float(t.hip), 
		"steady": 1.0 / float(t.sway), 
		"mag": mag_of(weapon_id, build), 
		"zoom_lo": zoom_lo, 
		"zoom_hi": zoom_hi, 
		"kg": mass_of(weapon_id, build), 
		"ads_time": float(base.get("ads_time", FPWeapon.ADS_TIME)) * float(t.ads), 
		"light": str(gadget.get("kind", "")) in ["light", "combo"], 
		"laser": str(gadget.get("kind", "")) in ["laser", "combo"], 
	}


static func describe(build: String) -> String:
	var names: Array[String] = []
	var parts =  unpack(build)
	var whole =  str(part(str(parts.get(GunSkin.LAYERS[0], ""))).get("coat", ""))
	if whole != "" and whole != str(part(str(parts.get(GunSkin.LAYERS[1], ""))).get("coat", "")):
		whole = ""
	for slot: String in SLOTS:
		var id =  str(parts.get(slot, ""))
		if id == "" or (slot in GunSkin.LAYERS and (parts.has("skin") or (whole != "" and slot != GunSkin.LAYERS[0]))):
			continue
		var label =  part_name(id)
		if slot in GunSkin.LAYERS and whole == "":
			label = "%s %s" % [Lang.t("图层 %d") % (GunSkin.LAYERS.find(slot) + 1), label]
		names.append(label)
	return " · ".join(names)


static func scene_path(id: String) -> String:
	return DIR + str(part(id).get("file", "")) + ".glb"


static func make(id: String) -> Node3D:
	var p =  part(id)
	if p.has("grow"):
		return _grown_alone(id)
	if not p.has("file") and not p.has("model"):
		return null
	var ps =  (ModAssets.scene(str(p.model)) if p.has("model") else load(scene_path(id))) as PackedScene
	if ps == null:
		push_warning("Gunsmith: no model for %s" % id)
		return null
	var scene =  ps.instantiate() as Node3D
	_unown(scene)
	scene.transform = Transform3D.IDENTITY
	var mp =  scene.find_child("MountPoint", true, false) as Node3D
	var m =  _in(scene, mp) if mp != null else Transform3D.IDENTITY
	scene.transform = Transform3D(m.basis.orthonormalized(), m.origin).affine_inverse()
	var holder =  Node3D.new()
	holder.name = "Part_" + id
	holder.add_child(scene)
	var ap =  scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and not p.has("ring") and not p.has("fold") and not p.has("flip"):
		ap.get_parent().remove_child(ap)
		ap.free()
	var reticle =  scene.find_child("Reticle", true, false) as Node3D
	if reticle != null:
		reticle.visible = false
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat =  mi.mesh.surface_get_material(s)
			if mat != null and GLASS_NAMES.has(mat.resource_name):
				mi.set_surface_override_material(s, _glass())
			elif mat != null and CLEAR_NAMES.has(mat.resource_name):
				mi.set_surface_override_material(s, _clear())
	if p.has("front_fix"):
		_front_fix(id, holder, str(p.front_fix))
	if p.has("stretch"):
		var fixes: Array = p.stretch if p.stretch is Array else [p.stretch]
		for i in fixes.size():
			_stretch(id + "/" + str(i), holder, fixes[i])
	var flip: Dictionary = p.get("mirror", {})
	var flipped =  scene.find_child(str(flip.get("node", "")), true, false) as Node3D if not flip.is_empty() else null
	if flipped != null:
		for n in flipped.find_children("*", "MeshInstance3D", true, false):
			var mi =  n as MeshInstance3D
			if mi.mesh != null:
				mi.mesh = _mirrored(id + "/" + str(mi.name), mi.mesh, _in(holder, mi), float(flip.get("x", 0.0)))
	return holder


static func _front_fix(id: String, holder: Node3D, mat_name: String) -> void :
	var front =  INF
	var meshes: Array[MeshInstance3D] = []
	for n in holder.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		meshes.append(mi)
		front = minf(front, (_in(holder, mi) * mi.mesh.get_aabb()).position.z)
	for mi in meshes:
		var key =  "front/" + id + "/" + str(mi.name)
		if not _adapters.has(key):
			var xf =  _in(holder, mi)
			var inv =  xf.affine_inverse()
			var out =  ArrayMesh.new()
			out.resource_name = mi.mesh.resource_name
			for si in mi.mesh.get_surface_count():
				var arrays =  mi.mesh.surface_get_arrays(si)
				var mat =  mi.mesh.surface_get_material(si)
				if mat != null and mat.resource_name == mat_name:
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					for i in verts.size():
						var q =  xf * verts[i]
						if q.z <= front + FRONT_TOL:
							verts[i] = inv * (q - Vector3(0.0, 0.0, FRONT_NUDGE))
					arrays[Mesh.ARRAY_VERTEX] = verts
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				out.surface_set_material(si, mat)
			_adapters[key] = out
		mi.mesh = _adapters[key]


static func _stretch(id: String, holder: Node3D, spec: Dictionary) -> void :
	var mi =  holder.find_child(str(spec.get("node", "")), true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var key =  "stretch/" + id + "/" + str(mi.name)
	if not _adapters.has(key):
		var box: AABB = spec.get("box", AABB())
		var to =  float(spec.get("y", 0.0))
		var by: Vector3 = spec.get("by", Vector3.ZERO)
		var xf =  _in(holder, mi)
		var inv =  xf.affine_inverse()
		var out =  ArrayMesh.new()
		out.resource_name = mi.mesh.resource_name
		for si in mi.mesh.get_surface_count():
			var arrays =  mi.mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var isl =  islands(arrays, xf) if bool(spec.get("whole", false)) and arrays[Mesh.ARRAY_INDEX] != null else {}
			for i in verts.size():
				var q =  xf * verts[i]
				if not box.has_point(q):
					continue
				if not isl.is_empty():
					var root: int = (isl.root as PackedInt32Array)[i]
					if not box.has_point(isl.lo[root]) or not box.has_point(isl.hi[root]):
						continue
				if spec.has("inset"):
					var r =  Vector2(q.x, q.y).length()
					if r >= float(spec.get("r_min", 0.0)):
						var k =  (r - float(spec.inset)) / r
						verts[i] = inv * Vector3(q.x * k, q.y * k, q.z)
				else:
					verts[i] = inv * (q + by if spec.has("by") else Vector3(q.x, to, q.z))
			arrays[Mesh.ARRAY_VERTEX] = verts
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(si, mi.mesh.surface_get_material(si))
		_adapters[key] = out
	mi.mesh = _adapters[key]


static func _mirrored(key: String, mesh: Mesh, xf: Transform3D, plane_x: float) -> Mesh:
	if _adapters.has("mirror/" + key):
		var known: Mesh = _adapters["mirror/" + key]
		return known
	var flip =  Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3(2.0 * plane_x, 0.0, 0.0))
	var m =  xf.affine_inverse() * flip * xf
	var nb =  m.basis.inverse().transposed()
	var out =  ArrayMesh.new()
	out.resource_name = mesh.resource_name + "_mirror"
	for si in mesh.get_surface_count():
		var arrays =  mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i] = m * verts[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in normals.size():
			normals[i] = (nb * normals[i]).normalized()
		arrays[Mesh.ARRAY_NORMAL] = normals
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		for i in range(0, tangents.size(), 4):
			var t =  (m.basis * Vector3(tangents[i], tangents[i + 1], tangents[i + 2])).normalized()
			tangents[i] = t.x
			tangents[i + 1] = t.y
			tangents[i + 2] = t.z
			tangents[i + 3] = - tangents[i + 3]
		if not tangents.is_empty():
			arrays[Mesh.ARRAY_TANGENT] = tangents
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		for t in range(0, idx.size() - 2, 3):
			var k =  idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = k
		arrays[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(si, mesh.surface_get_material(si))
	_adapters["mirror/" + key] = out
	return out


static func _glass() -> StandardMaterial3D:
	if _glass_mat == null:
		_glass_mat = StandardMaterial3D.new()
		_glass_mat.resource_name = "GunsmithGlass"
		_glass_mat.albedo_color = Color(0.1, 0.2, 0.26, 0.5)
		_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_mat.metallic = 0.7
		_glass_mat.roughness = 0.06
		_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass_mat


static func _clear() -> StandardMaterial3D:
	if _clear_mat == null:
		_clear_mat = StandardMaterial3D.new()
		_clear_mat.resource_name = "GunsmithClear"
		_clear_mat.albedo_color = Color(0.9, 0.95, 1.0, 0.14)
		_clear_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_clear_mat.metallic = 0.0
		_clear_mat.roughness = 0.05
		_clear_mat.metallic_specular = 0.7
		_clear_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _clear_mat


static func shape(id: String) -> Dictionary:
	if _shapes.has(id):
		var known: Dictionary = _shapes[id]
		return known
	var out =  {}
	var holder =  make(id)
	if holder == null:
		_shapes[id] = out
		return out
	for key in ["SightLine", "EyePoint", "LightOrigin", "LaserOrigin", "LeftHandGrip", "GripPoint", "OpticMountPoint", "EffectOrigin"]:
		var n =  holder.find_child(key, true, false) as Node3D
		if n != null:
			var t =  _in(holder, n)
			out[key] = Transform3D(t.basis.orthonormalized(), t.origin)
	var box =  AABB()
	var first =  true
	for n in holder.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		var b =  _in(holder, mi) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	out["box"] = box
	var mount =  holder.find_child("Mount", true, false) as Node3D
	if mount != null:
		var mbox =  AABB()
		var mfirst =  true
		for n in mount.find_children("*", "MeshInstance3D", true, false):
			var mi =  n as MeshInstance3D
			if mi.mesh == null:
				continue
			var b =  _in(holder, mi) * mi.mesh.get_aabb()
			mbox = b if mfirst else mbox.merge(b)
			mfirst = false
		if not mfirst:
			out["mount_box"] = mbox
	var lens =  holder.find_child("Lenses_Mesh", true, false) as MeshInstance3D
	if lens != null and lens.mesh != null and out.has("SightLine"):
		var axis: Transform3D = out["SightLine"]
		var to_axis =  axis.affine_inverse() * _in(holder, lens)
		var rear_z =  - INF
		var front_z =  INF
		var pts: Array[Vector3] = []
		for s in lens.mesh.get_surface_count():
			var arrays =  lens.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in verts:
				var q =  to_axis * v
				pts.append(q)
				rear_z = maxf(rear_z, q.z)
				front_z = minf(front_z, q.z)
		var rear_r =  0.0
		var front_r =  0.0
		for q in pts:
			var rad =  Vector2(q.x, q.y).length()
			if q.z > rear_z - LENS_SPLIT:
				rear_r = maxf(rear_r, rad)
			if q.z < front_z + LENS_SPLIT:
				front_r = maxf(front_r, rad)
		out["ocular_z"] = rear_z
		out["ocular_r"] = rear_r
		out["objective_z"] = front_z
		out["objective_r"] = front_r
	holder.free()
	_shapes[id] = out
	return out


static func socket_xf(weapon_id: String, slot: String, id: String, build =  "") -> Transform3D:
	var s =  socket(weapon_id, slot)
	var pos: Vector3 = s.get("pos", Vector3.ZERO)
	var basis =  side_basis(str(s.get("side", "top")))
	var shift: Dictionary = s.get("shift", {})
	var lift: Dictionary = s.get("lift", {})
	var each: Dictionary = s.get("at", {})
	var at: Dictionary = each.get(id, {})
	if at.has("pos"):
		pos = at.pos
	if s.has("yaw"):
		basis = basis * Basis(Vector3.UP, float(s.yaw))
	pos += Vector3(0.0, 0.0, float(shift.get(id, 0.0))) + basis.y * (float(lift.get(id, 0.0)) - float(part(id).get("seat", 0.0)))
	if slot == "under" and str(part(id).get("kind", "")) == "grip":
		basis = Basis.IDENTITY
	if bool(at.get("mirror", false)):
		basis = basis * Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
	var xf =  Transform3D(basis, pos)
	if slot == "optic" and build != "" and part_in(build, "magnifier") != "":
		var fit =  mag_fit(weapon_id, build)
		xf = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, float(fit.dot_lift), float(fit.dot_shift)))
	return xf


static func mag_fit(weapon_id: String, build: String) -> Dictionary:
	var dot =  part_in(build, "optic")
	var mag =  part_in(build, "magnifier")
	var ms =  socket(weapon_id, "magnifier")
	var dsh =  shape(dot)
	var msh =  shape(mag)
	var dl: Transform3D = dsh.get("SightLine", Transform3D.IDENTITY)
	var ml: Transform3D = msh.get("SightLine", Transform3D.IDENTITY)
	var dbox: AABB = dsh.get("box", AABB())
	var mbox: AABB = msh.get("box", AABB())
	var shifts: Dictionary = ms.get("dot", {})
	var shift =  float(shifts.get(dot, 0.0))
	var rise =  dl.origin.y - ml.origin.y
	return {
		"dot_shift": shift, 
		"dot_lift": maxf(0.0, - rise), 
		"mag_z": shift + dbox.end.z + MAG_GAP + float(ms.get("gap", 0.0)) - mbox.position.z, 
		"mag_lift": maxf(0.0, rise), 
	}


static func magnifier_xf(weapon_id: String, build: String) -> Transform3D:
	var fit =  mag_fit(weapon_id, build)
	return socket_xf(weapon_id, "optic", part_in(build, "optic"))\
	* Transform3D(Basis.IDENTITY, Vector3(0.0, float(fit.mag_lift), float(fit.mag_z)))


static func side_basis(side: String) -> Basis:
	match side:
		"right":
			return Basis(Vector3.BACK, - PI * 0.5)
		"left":
			return Basis(Vector3.BACK, PI * 0.5)
		"bottom":
			return Basis(Vector3.BACK, PI)
	return Basis.IDENTITY


static func aim(weapon_id: String, build: String, iron: Transform3D, relief: float) -> Dictionary:
	var out =  {"sight": iron, "relief": relief}
	var id =  part_in(build, "optic")
	if id == "":
		return out
	if id == LEGACY_DOT:
		out.sight = WeaponOptic.sight_for(weapon_id, iron)
		return out
	var irons =  irons_of(weapon_id, build)
	if not irons.is_empty():
		var rear: Vector3 = irons.get("rear", iron.origin)
		var front: Vector3 = irons.get("front", rear + Vector3.FORWARD)
		out.sight = Transform3D(Basis.looking_at(front - rear, Vector3.UP), rear)
		out.relief = float(irons.get("relief", relief))
		return out
	var sh =  shape(id)
	if not sh.has("SightLine"):
		return out
	var s =  socket_xf(weapon_id, "optic", id, build)
	var line: Transform3D = sh["SightLine"]
	var axis =  s * line
	var basis =  axis.basis.orthonormalized()
	if s.basis.determinant() < 0.0:
		basis.x = - basis.x
	var back =  basis.z
	var on_axis =  axis.origin + back * (iron.origin - axis.origin).dot(back)
	out.sight = Transform3D(basis, on_axis)
	var p =  part(id)
	var mag_id =  part_in(build, "magnifier")
	if mag_id != "" and str(p.get("kind", "")) == "dot":
		var msh =  shape(mag_id)
		if msh.has("SightLine") and msh.has("ocular_z"):
			var mline: Transform3D = msh["SightLine"]
			var mp =  part(mag_id).duplicate()
			mp["reticle"] = str(p.get("mag_reticle", "micro_dot"))
			mp["reticle_mrad"] = float(p.get("mag_reticle_mrad", 10.0))
			mp["reticle_color"] = Color(1.0, 0.08, 0.04)
			mp["reticle_energy"] = 2.4
			_scope_aim(out, mp, msh, magnifier_xf(weapon_id, build) * mline, on_axis, back, relief)
			out.scope["flip"] = true
		return out
	if str(p.get("kind", "")) != "scope" or not sh.has("ocular_z"):
		var box: AABB = sh.get("box", AABB())
		var rear =  (s * Vector3(0.0, 0.0, box.end.z) - on_axis).dot(back)
		out.relief = relief + maxf(0.0, DOT_GAP - (relief - rear))
		return out
	_scope_aim(out, p, sh, axis, on_axis, back, relief)
	return out


static func _scope_aim(out: Dictionary, p: Dictionary, sh: Dictionary, axis: Transform3D, on_axis: Vector3, back: Vector3, relief: float) -> void :
	var line: Transform3D = sh["SightLine"]
	var ocular =  axis.origin + back * float(sh.ocular_z)
	var objective =  axis.origin + back * float(sh.objective_z)
	var eye_gap =  relief + (on_axis - ocular).dot(back)
	var design =  EYE_MAX
	if p.has("eye"):
		design = float(p.eye)
	elif sh.has("EyePoint"):
		var ep: Transform3D = sh["EyePoint"]
		design = clampf((ep.origin - line.origin).dot(line.basis.orthonormalized().z) - float(sh.ocular_z), EYE_MIN, EYE_FAR)
	var want =  clampf(eye_gap, design, maxf(design, EYE_FAR))
	out.relief = maxf(RELIEF_MIN, relief + want - eye_gap)
	var zoom: Array = p.zoom
	out["scope"] = {
		"magnification": float(zoom[0]), 
		"ocular": ocular, 
		"ocular_radius": float(sh.ocular_r) * 0.94, 
		"objective": objective, 
		"reticle": str(p.reticle) if str(p.reticle).is_absolute_path() else RETICLE_DIR + str(p.reticle) + ".png", 
		"reticle_mrad": float(p.reticle_mrad), 
		"lens_lift": 0.0015, 
	}
	for key in WeaponScope.SHADER_KEYS:
		if p.has(key):
			out.scope[key] = p[key]


static func dress(weapon: Node3D, weapon_id: String, build: String) -> GunsmithRig:
	var rig =  GunsmithRig.new()
	rig.weapon_id = weapon_id
	rig.build = build
	if build == "" or weapon == null:
		GunBore.fit(weapon, weapon_id, rig)
		return rig
	var parts =  unpack(build)
	var painted =  false
	for look: String in LOOKS:
		painted = painted or parts.has(look)
	var stock =  GunSkin.meshes(weapon) if painted else []
	for slot: String in SLOTS:
		var id =  str(parts.get(slot, ""))
		if id == "":
			continue
		var s =  socket(weapon_id, slot)
		if s.is_empty():
			continue
		rig.parts[slot] = id
		if slot in LOOKS:
			continue
		var hide: Array = s.get("hide", [])
		for h in hide:
			var hidden =  weapon.find_child(str(h), true, false) as Node3D
			if hidden != null:
				hidden.visible = false
		if id != LEGACY_DOT:
			_strip_stock(weapon, weapon_id, slot, s)
		if id == LEGACY_DOT:
			WeaponOptic.mount(weapon, weapon_id)
			continue
		if slot == "mag" and str(part(id).get("kind", "")) == "mag":
			_swap_mags(weapon, weapon_id, id, rig)
			continue
		if str(part(id).get("kind", "")) == "irons":
			_fit_irons(weapon, weapon_id, s, rig)
			continue
		var holder =  make(id)
		if holder == null:
			continue
		var parent: Node3D = weapon
		var parent_name =  str(s.get("parent", ""))
		if parent_name != "":
			var found =  weapon.find_child(parent_name, true, false) as Node3D
			if found != null:
				parent = found
		var to_parent =  _in(weapon, parent).affine_inverse()
		var at =  magnifier_xf(weapon_id, build) if slot == "magnifier" else socket_xf(weapon_id, slot, id, build)
		parent.add_child(holder)
		holder.transform = to_parent * at
		rig.nodes[slot] = holder
		var riser =  _riser_for(weapon_id, build, slot)
		if riser != null:
			var rmi =  MeshInstance3D.new()
			rmi.name = "Riser_" + slot
			rmi.mesh = riser
			parent.add_child(rmi)
			rmi.transform = to_parent * socket_xf(weapon_id, "optic", part_in(build, "optic"))
			rig.adapters.append(rmi)
		var mount: Dictionary = s.get("mount", {})
		var mount_holder =  make(str(mount.get("id", ""))) if not mount.is_empty() else null
		if mount_holder != null:
			parent.add_child(mount_holder)
			mount_holder.transform = to_parent * mount_xf(weapon_id, slot)
			rig.nodes[slot + "_mount"] = mount_holder
		var adapter =  _adapter(weapon_id, slot, _rail_socket(weapon_id, build, slot, s))
		if adapter != null:
			var mi =  MeshInstance3D.new()
			mi.name = "Adapter_" + slot
			mi.mesh = adapter
			parent.add_child(mi)
			mi.transform = to_parent
			rig.adapters.append(mi)
		_finish(rig, weapon, holder, slot, id, at)
	var before =  rig.adapters.size()
	for slot: String in rig.parts:
		var pid =  str(rig.parts[slot])
		if str(part(pid).get("kind", "")) == "pose":
			_pose(weapon, pid, rig)
	if painted:
		stock.append_array(rig.adapters.slice(before))
		GunSkin.paint(weapon, stock, rig.parts, weapon_id)
	GunBore.fit(weapon, weapon_id, rig)
	return rig


static func _pose(weapon: Node3D, id: String, rig: GunsmithRig) -> void :
	var p =  part(id)
	var moves: Array = p.get("pose", [])
	for i in moves.size():
		var m: Dictionary = moves[i]
		if m.has("box"):
			_stretch(id + "/" + str(i), weapon, m)
			continue
		var n =  weapon.find_child(str(m.get("node", "")), true, false) as Node3D
		if n == null:
			continue
		if m.has("xf"):
			var xf: Transform3D = m.xf
			n.transform = xf
		if m.has("by"):
			var by: Vector3 = m.by
			n.position += by
	if p.has("hand"):
		var hand: Transform3D = p.hand
		rig.grip = hand
		rig.has_grip = true
		rig.grip_exact = true
	var boxes: Array = p.get("boxes", [])
	if boxes.is_empty():
		return
	var parent =  weapon.find_child(str(p.get("on", "")), true, false) as Node3D
	if parent == null:
		parent = weapon
	var key =  "pose/" + id
	if not _adapters.has(key):
		var batch =  MeshBatch.new()
		for b in boxes:
			var row: Array = b
			var c: Vector3 = row[0]
			var size: Vector3 = row[1]
			batch.add_box(Transform3D(Basis.IDENTITY, c), size)
		var mesh =  ArrayMesh.new()
		batch.commit(mesh, _first_material(parent))
		_adapters[key] = mesh
	var mi =  MeshInstance3D.new()
	mi.name = "Pose_" + id
	mi.mesh = _adapters[key]
	parent.add_child(mi)
	mi.transform = _in(weapon, parent).affine_inverse()
	rig.adapters.append(mi)


static func _first_material(node: Node3D) -> Material:
	for n in node.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var m =  mi.get_active_material(0)
			if m is ShaderMaterial and (m as ShaderMaterial).shader == GunSkin.SHADER:
				m = mi.mesh.surface_get_material(0)
			if m != null:
				return m
	return _adapter_material()


static func _finish(rig: GunsmithRig, weapon: Node3D, holder: Node3D, slot: String, id: String, at: Transform3D) -> void :
	var p =  part(id)
	var sh =  shape(id)
	match str(p.get("kind", "")):
		"dot":
			_dot_glass(holder, p)
		"quiver":
			_fill_quiver(weapon, holder)
		"scope":
			var ap =  holder.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap != null and p.has("ring") and ap.has_animation(str(p.ring)):
				rig.ring = ap
				rig.ring_clip = str(p.ring)
		"magnifier":
			var flip =  holder.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if flip != null and p.has("flip") and flip.has_animation(str(p.flip)):
				rig.flip = flip
				rig.flip_clip = str(p.flip)
		"grip":
			if sh.has("LeftHandGrip"):
				var g: Transform3D = sh["LeftHandGrip"]
				rig.grip = at * g
				rig.has_grip = true
				rig.grip_slide = str(p.get("hand", "")) == "slide"
			var fold =  holder.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if fold != null and p.has("fold") and fold.has_animation(str(p.fold)):
				rig.fold = fold
				rig.fold_clip = str(p.fold)
		"light", "laser", "combo":
			var gadget =  GunsmithGadget.new()
			gadget.name = "Gadget"
			weapon.add_child(gadget)
			var holder_in =  _in(weapon, holder)
			var light_at: Variant = null
			var laser_at: Variant = null
			if sh.has("LightOrigin") and str(p.kind) != "laser":
				var l: Transform3D = sh["LightOrigin"]
				light_at = holder_in * l
			if sh.has("LaserOrigin") and str(p.kind) != "light":
				var z: Transform3D = sh["LaserOrigin"]
				laser_at = holder_in * z
			gadget.setup(light_at, laser_at, float(p.get("lumen", 1.0)))
			rig.gadget = gadget
			rig.hip = float(p.get("hip", 1.0))


static func _strip_stock(weapon: Node3D, weapon_id: String, slot: String, s: Dictionary) -> void :
	var irons: Dictionary = s.get("irons", {})
	var strip: Dictionary = s.get("strip", irons.get("strip", {}))
	var keep: Dictionary = s.get("keep", irons.get("keep", {}))
	for key: String in strip:
		var mi =  weapon.find_child(key, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.mesh = _strip(weapon_id + "/" + slot + "/" + key, mi.mesh, _in(weapon, mi), strip[key], keep.get(key, []))
	var cut: Dictionary = s.get("cut", {})
	for key: String in cut:
		var mi =  weapon.find_child(key, true, false) as MeshInstance3D
		if mi != null and mi.mesh != null:
			mi.mesh = _cut(weapon_id + "/" + slot + "/" + key, mi.mesh, _in(weapon, mi), float(cut[key]))


static func _cut(key: String, mesh: Mesh, xf: Transform3D, z: float) -> Mesh:
	if _stripped.has("cut/" + key):
		var known: Mesh = _stripped["cut/" + key]
		return known
	var out =  ArrayMesh.new()
	out.resource_name = mesh.resource_name + "_cut"
	for si in mesh.get_surface_count():
		var arrays =  mesh.surface_get_arrays(si)
		if arrays[Mesh.ARRAY_BONES] == null:
			arrays = _cut_surface(arrays, xf, z)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(si, mesh.surface_get_material(si))
	_stripped["cut/" + key] = out
	return out


static func _cut_surface(src: Array, xf: Transform3D, z: float, cap =  true) -> Array:
	var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX] if src[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
	var arrays =  src.duplicate()
	for k in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_MAX):
		arrays[k] = null
	var gz =  PackedFloat32Array()
	gz.resize(verts.size())
	for i in verts.size():
		gz[i] = (xf * verts[i]).z
	var made =  {}
	var segs: Array[Vector3] = []
	var kept =  PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		var tri =  [idx[t], idx[t + 1], idx[t + 2]]
		var inside =  0
		for v in tri:
			if gz[v] <= z:
				inside += 1
		if inside == 3:
			kept.append_array(PackedInt32Array(tri))
			continue
		if inside == 0:
			continue
		var poly: Array[int] = []
		var on_plane: Array[int] = []
		for e in 3:
			var a: int = tri[e]
			var b: int = tri[(e + 1) % 3]
			if gz[a] <= z:
				poly.append(a)
			if (gz[a] <= z) != (gz[b] <= z):
				var lo =  a if gz[a] <= z else b
				var hi =  b if lo == a else a
				var ek =  Vector2i(lo, hi)
				if not made.has(ek):
					made[ek] = _cut_vertex(arrays, lo, hi, (z - gz[lo]) / (gz[hi] - gz[lo]))
				poly.append(int(made[ek]))
				on_plane.append(int(made[ek]))
		for k in range(1, poly.size() - 1):
			kept.append_array(PackedInt32Array([poly[0], poly[k], poly[k + 1]]))
		if on_plane.size() == 2:
			var nv: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			segs.append(xf * nv[on_plane[0]])
			segs.append(xf * nv[on_plane[1]])
	if cap:
		_cap(arrays, kept, segs, xf, z)
	arrays[Mesh.ARRAY_INDEX] = kept if not kept.is_empty() else PackedInt32Array([0, 0, 0])
	return arrays


static func _cut_vertex(arrays: Array, a: int, b: int, t: float) -> int:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n =  v.size()
	v.append(v[a].lerp(v[b], t))
	arrays[Mesh.ARRAY_VERTEX] = v
	if arrays[Mesh.ARRAY_NORMAL] != null:
		var nm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		nm.append(nm[a].lerp(nm[b], t).normalized())
		arrays[Mesh.ARRAY_NORMAL] = nm
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tg: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var ta =  Vector3(tg[a * 4], tg[a * 4 + 1], tg[a * 4 + 2])
		var tb =  Vector3(tg[b * 4], tg[b * 4 + 1], tg[b * 4 + 2])
		var tt =  ta.lerp(tb, t).normalized()
		tg.append_array(PackedFloat32Array([tt.x, tt.y, tt.z, tg[a * 4 + 3]]))
		arrays[Mesh.ARRAY_TANGENT] = tg
	if arrays[Mesh.ARRAY_COLOR] != null:
		var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		c.append(c[a].lerp(c[b], t))
		arrays[Mesh.ARRAY_COLOR] = c
	for k in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arrays[k] != null:
			var uv: PackedVector2Array = arrays[k]
			uv.append(uv[a].lerp(uv[b], t))
			arrays[k] = uv
	return n


static func _cap(arrays: Array, kept: PackedInt32Array, segs: Array[Vector3], xf: Transform3D, z: float) -> void :
	var next =  {}
	var pos =  {}
	for i in range(0, segs.size(), 2):
		var ka =  Vector3i((segs[i] * 100000.0).round())
		var kb =  Vector3i((segs[i + 1] * 100000.0).round())
		if ka == kb:
			continue
		pos[ka] = segs[i]
		pos[kb] = segs[i + 1]
		next[ka] = (next.get(ka, []) as Array) + [kb]
		next[kb] = (next.get(kb, []) as Array) + [ka]
	var inv =  xf.affine_inverse()
	var normal =  (xf.basis.transposed() * Vector3.BACK).normalized()
	var tangent =  (xf.basis.inverse() * Vector3.RIGHT).normalized()
	var seen =  {}
	for start in next:
		if seen.has(start):
			continue
		var loop: Array[Vector3] = []
		var cur: Vector3i = start
		var prev: Vector3i = start
		while not seen.has(cur):
			seen[cur] = true
			loop.append(pos[cur])
			var step: Vector3i = cur
			for k in next[cur]:
				if k != prev and not seen.has(k):
					step = k
					break
			prev = cur
			cur = step
		if loop.size() < 3:
			continue
		var flat =  PackedVector2Array()
		for p in loop:
			flat.append(Vector2(p.x, p.y))
		var tris =  Geometry2D.triangulate_polygon(flat)
		var base: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for p in loop:
			_cap_vertex(arrays, inv * Vector3(p.x, p.y, z), normal, tangent, Vector2(p.x, - p.y) * CAP_UV)
		for t in range(0, tris.size() - 2, 3):
			var a =  loop[tris[t]]
			var b =  loop[tris[t + 1]]
			var c =  loop[tris[t + 2]]
			if (b - a).cross(c - a).z > 0.0:
				kept.append_array(PackedInt32Array([base + tris[t], base + tris[t + 2], base + tris[t + 1]]))
			else:
				kept.append_array(PackedInt32Array([base + tris[t], base + tris[t + 1], base + tris[t + 2]]))


static func _cap_vertex(arrays: Array, p: Vector3, normal: Vector3, tangent: Vector3, uv: Vector2) -> void :
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	v.append(p)
	arrays[Mesh.ARRAY_VERTEX] = v
	if arrays[Mesh.ARRAY_NORMAL] != null:
		var nm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		nm.append(normal)
		arrays[Mesh.ARRAY_NORMAL] = nm
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tg: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		tg.append_array(PackedFloat32Array([tangent.x, tangent.y, tangent.z, 1.0]))
		arrays[Mesh.ARRAY_TANGENT] = tg
	if arrays[Mesh.ARRAY_COLOR] != null:
		var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		c.append(Color.WHITE)
		arrays[Mesh.ARRAY_COLOR] = c
	for k in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arrays[k] != null:
			var uvs: PackedVector2Array = arrays[k]
			uvs.append(uv)
			arrays[k] = uvs


static func _rail_socket(weapon_id: String, build: String, slot: String, s: Dictionary) -> Dictionary:
	if slot != "optic" or part_in(build, "magnifier") == "":
		return s
	var ms =  socket(weapon_id, "magnifier")
	if not ms.has("rail"):
		return s
	var out =  s.duplicate()
	out["rail"] = float(ms.rail)
	out["pos"] = (s.get("pos", Vector3.ZERO) as Vector3) + Vector3(0.0, 0.0, float(ms.get("rail_z", 0.0)))
	out["rail_z"] = 0.0
	out.erase("bed")
	out["key"] = "magnifier"
	return out


static func _riser_for(weapon_id: String, build: String, slot: String) -> ArrayMesh:
	if (slot != "optic" and slot != "magnifier") or part_in(build, "magnifier") == ""\
	or str(part(part_in(build, "optic")).get("kind", "")) != "dot":
		return null
	var fit =  mag_fit(weapon_id, build)
	var h =  float(fit.dot_lift) if slot == "optic" else float(fit.mag_lift)
	if h < 0.002:
		return null
	var sh =  shape(part_in(build, slot))
	var mb: AABB = sh.get("mount_box", sh.get("box", AABB()))
	var z =  (float(fit.dot_shift) if slot == "optic" else float(fit.mag_z)) + mb.get_center().z
	var key =  "riser/%.4f/%.4f/%.4f" % [h, mb.size.z, z]
	if _adapters.has(key):
		return _adapters[key]
	var batch =  MeshBatch.new()
	var length =  mb.size.z + 0.004
	var waist_h =  h - RISER_FOOT.y - RAIL_DROP
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, RISER_FOOT.y * 0.5, z)), Vector3(RISER_FOOT.x, RISER_FOOT.y, length))
	for side in [-1.0, 1.0]:
		batch.add_box(Transform3D(Basis.IDENTITY, Vector3(side * (RISER_FOOT.x * 0.5 - 0.001), -0.0015, z)), Vector3(0.002, 0.003, length))
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, RISER_FOOT.y + waist_h * 0.5, z)), Vector3(RISER_WAIST, waist_h, length - 0.004))
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(RISER_FOOT.x * 0.5 + RISER_LEVER.x * 0.5, RISER_FOOT.y * 0.5, z)), RISER_LEVER)
	var base =  Transform3D(Basis.IDENTITY, Vector3(0.0, h - RAIL_DROP, z))
	batch.add_box(base, Vector3(RAIL_SPINE.x, RAIL_SPINE.y, length))
	var n =  maxi(1, int(round(length / RAIL_PITCH)))
	var pitch =  length / n
	for i in n:
		batch.add_box(base * Transform3D(Basis.IDENTITY, Vector3(0.0, RAIL_TOOTH_Y, - length * 0.5 + pitch * (i + 0.5))), RAIL_TOOTH)
	var mesh =  ArrayMesh.new()
	batch.commit(mesh, _adapter_material())
	_adapters[key] = mesh
	return mesh


static func _fit_irons(weapon: Node3D, weapon_id: String, s: Dictionary, rig: GunsmithRig) -> void :
	var irons: Dictionary = s.get("irons", {})
	var adapter =  _adapter(weapon_id, "optic", s)
	if adapter != null:
		var rail =  MeshInstance3D.new()
		rail.name = "Adapter_optic"
		rail.mesh = adapter
		if irons.has("mat"):
			rail.material_override = _find_material(weapon, str(irons.mat))
		weapon.add_child(rail)
		rig.adapters.append(rail)
	var mesh =  _irons_mesh(weapon, weapon_id, s)
	if mesh != null:
		var mi =  MeshInstance3D.new()
		mi.name = "Irons"
		mi.mesh = mesh
		weapon.add_child(mi)
		rig.nodes["optic"] = mi


static func _strip(key: String, mesh: Mesh, xf: Transform3D, boxes: Array, keep: Array) -> Mesh:
	if _stripped.has(key):
		var known: Mesh = _stripped[key]
		return known
	var out =  ArrayMesh.new()
	out.resource_name = mesh.resource_name + "_irons"
	for si in mesh.get_surface_count():
		var arrays =  mesh.surface_get_arrays(si)
		arrays[Mesh.ARRAY_INDEX] = _kept_tris(arrays, xf, boxes, keep)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(si, mesh.surface_get_material(si))
	_stripped[key] = out
	return out


static func _kept_tris(arrays: Array, xf: Transform3D, boxes: Array, keep: Array) -> PackedInt32Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx = PackedInt32Array(range(verts.size()))
	var inside =  PackedByteArray()
	inside.resize(verts.size())
	var pos =  PackedVector3Array()
	pos.resize(verts.size())
	var any =  false
	for i in verts.size():
		var p =  xf * verts[i]
		pos[i] = p
		for b in boxes:
			if (b as AABB).has_point(p):
				inside[i] = 1
				any = true
				break
	if not any:
		return idx
	var root =  PackedInt32Array(range(verts.size()))
	var weld =  {}
	for i in verts.size():
		if inside[i] == 1:
			var k =  Vector3i((verts[i] * 100000.0).round())
			if weld.has(k):
				root[i] = int(weld[k])
			else:
				weld[k] = i
	var tainted =  PackedByteArray()
	tainted.resize(verts.size())
	for t in range(0, idx.size(), 3):
		var a =  idx[t]
		var b =  idx[t + 1]
		var c =  idx[t + 2]
		if inside[a] == 1 and inside[b] == 1 and inside[c] == 1:
			var ra =  _root(root, a)
			var rb =  _root(root, b)
			if rb != ra:
				root[rb] = ra
			var rc =  _root(root, c)
			if rc != ra:
				root[rc] = ra
		else:
			tainted[a] = 1
			tainted[b] = 1
			tainted[c] = 1
	var bad =  {}
	var lo =  {}
	var hi =  {}
	for i in verts.size():
		if inside[i] == 0:
			continue
		var r =  _root(root, i)
		root[i] = r
		if tainted[i] == 1:
			bad[r] = true
		if not keep.is_empty():
			lo[r] = (lo.get(r, pos[i]) as Vector3).min(pos[i])
			hi[r] = (hi.get(r, pos[i]) as Vector3).max(pos[i])
	for r in lo:
		if _inside(keep, lo[r], hi[r]):
			bad[r] = true
	var kept =  PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var a =  idx[t]
		if inside[a] == 1 and inside[idx[t + 1]] == 1 and inside[idx[t + 2]] == 1 and not bad.has(root[a]):
			continue
		kept.append(a)
		kept.append(idx[t + 1])
		kept.append(idx[t + 2])
	if kept.is_empty():
		kept = PackedInt32Array([0, 0, 0])
	return kept


static func _inside(boxes: Array, lo: Vector3, hi: Vector3) -> bool:
	for b in boxes:
		var box: AABB = b
		if box.has_point(lo) and box.has_point(hi):
			return true
	return false


static func islands(arrays: Array, xf: Transform3D) -> Dictionary:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx = PackedInt32Array(range(verts.size()))
	var root =  PackedInt32Array()
	root.resize(verts.size())
	var weld =  {}
	for i in verts.size():
		var k =  Vector3i((verts[i] * 100000.0).round())
		root[i] = int(weld.get(k, i))
		if not weld.has(k):
			weld[k] = i
	for t in range(0, idx.size(), 3):
		var a =  _root(root, idx[t])
		for c in [idx[t + 1], idx[t + 2]]:
			var b =  _root(root, int(c))
			if a != b:
				root[b] = a
	for i in verts.size():
		root[i] = _root(root, i)
	var lo =  {}
	var hi =  {}
	var tris =  {}
	for i in verts.size():
		var r =  root[i]
		var p =  xf * verts[i]
		if lo.has(r):
			lo[r] = (lo[r] as Vector3).min(p)
			hi[r] = (hi[r] as Vector3).max(p)
		else:
			lo[r] = p
			hi[r] = p
	for t in range(0, idx.size(), 3):
		var r =  root[idx[t]]
		tris[r] = int(tris.get(r, 0)) + 1
	return {"root": root, "index": idx, "lo": lo, "hi": hi, "tris": tris}


static func _root(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		root[i] = root[root[i]]
		i = root[i]
	return i


static func _irons_mesh(weapon: Node3D, weapon_id: String, s: Dictionary) -> ArrayMesh:
	var irons: Dictionary = s.get("irons", {})
	var kind =  str(irons.get("make", ""))
	if kind == "":
		return null
	if _irons.has(weapon_id):
		var known: ArrayMesh = _irons[weapon_id]
		return known
	var rear: Vector3 = irons.get("rear", Vector3.ZERO)
	var front: Vector3 = irons.get("front", Vector3.FORWARD)
	var batch =  MeshBatch.new()
	if kind == "notch":
		for side in [-1.0, 1.0]:
			batch.add_box(Transform3D(Basis.IDENTITY, rear + Vector3(side * IRON_NOTCH_X, IRON_NOTCH_H * 0.5 - IRON_NOTCH_SINK, - IRON_NOTCH_SINK)), 
				Vector3(IRON_NOTCH_W, IRON_NOTCH_H, IRON_NOTCH_T))
	else:
		var base =  float(irons.get("base", rear.y - BUIS_BASE.y - 0.012))
		_buis_rear(batch, rear, base)
		_buis_front(batch, front, base)
	var mesh =  ArrayMesh.new()
	batch.commit(mesh, _find_material(weapon, str(irons.get("mat", ""))))
	_irons[weapon_id] = mesh
	return mesh


static func _buis_rear(batch: MeshBatch, c: Vector3, base: float) -> void :
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(c.x, base + BUIS_BASE.y * 0.5, c.z)), BUIS_BASE)
	var top =  base + BUIS_BASE.y
	var ring =  (BUIS_RING_IN + BUIS_RING_OUT) * 0.5
	var chord =  2.0 * BUIS_RING_OUT * tan(PI / BUIS_SIDES) + 0.0003
	for i in BUIS_SIDES:
		var b =  Basis(Vector3.BACK, TAU * i / BUIS_SIDES)
		batch.add_box(Transform3D(b, c + b * Vector3(0.0, ring, 0.0)), Vector3(chord, BUIS_RING_OUT - BUIS_RING_IN, BUIS_PLATE))
	var web =  c.y - BUIS_RING_IN - top
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(c.x, top + web * 0.5, c.z)), Vector3(BUIS_RING_OUT * 2.0, web, BUIS_PLATE))
	var ear_h =  c.y + BUIS_EAR_UP - top
	for side in [-1.0, 1.0]:
		batch.add_box(Transform3D(Basis.IDENTITY, Vector3(c.x + side * BUIS_EAR_X, top + ear_h * 0.5, c.z + BUIS_PLATE * 0.5)), 
			Vector3(BUIS_EAR_T, ear_h, BUIS_EAR_L))


static func _buis_front(batch: MeshBatch, tip: Vector3, base: float) -> void :
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(tip.x, base + BUIS_BASE.y * 0.5, tip.z)), BUIS_BASE * Vector3(1.0, 1.0, 0.8))
	var top =  base + BUIS_BASE.y
	var tower =  tip.y - BUIS_POST_LEN - top
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(tip.x, top + tower * 0.5, tip.z)), Vector3(BUIS_TOWER.x, tower, BUIS_TOWER.y))
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(tip.x, tip.y - BUIS_POST_LEN * 0.5, tip.z)), Vector3(BUIS_POST, BUIS_POST_LEN, BUIS_POST))
	var ear_h =  tip.y + BUIS_EAR_UP - top
	for side in [-1.0, 1.0]:
		batch.add_box(Transform3D(Basis.IDENTITY, Vector3(tip.x + side * BUIS_WING_X, top + ear_h * 0.5, tip.z)), 
			Vector3(BUIS_EAR_T, ear_h, BUIS_EAR_L))
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(tip.x, top + BUIS_BRIDGE * 0.5, tip.z)), 
		Vector3(BUIS_WING_X * 2.0, BUIS_BRIDGE, BUIS_EAR_L))


static func _find_material(weapon: Node3D, mat_name: String) -> Material:
	if mat_name != "":
		for n in weapon.find_children("*", "MeshInstance3D", true, false):
			var mi =  n as MeshInstance3D
			if mi.mesh == null:
				continue
			for si in mi.mesh.get_surface_count():
				var m =  mi.mesh.surface_get_material(si)
				if m != null and m.resource_name == mat_name:
					return m
	return _adapter_material()


static func mount_xf(weapon_id: String, slot: String) -> Transform3D:
	var s =  socket(weapon_id, slot)
	var mount: Dictionary = s.get("mount", {})
	var omp: Transform3D = shape(str(mount.get("id", ""))).get("OpticMountPoint", Transform3D.IDENTITY)
	var pos: Vector3 = s.get("pos", Vector3.ZERO)
	var at =  Transform3D(Basis(Vector3.UP, float(mount.get("yaw", 0.0))), pos + Vector3(0.0, 0.0, float(mount.get("z", 0.0))))
	return at * Transform3D(Basis.IDENTITY, - omp.origin)


static func _fill_quiver(weapon: Node3D, holder: Node3D) -> void :
	var arrow =  weapon.find_child("Arrow", true, false) as Node3D
	if arrow == null:
		return
	for n in holder.find_children("ArrowSlot_*", "Node3D", true, false):
		var spare =  arrow.duplicate() as Node3D
		spare.name = "Spare" + str(n.name)
		spare.visible = true
		holder.add_child(spare)
		spare.transform = Transform3D(Basis.IDENTITY, _in(holder, n as Node3D).origin)


static func _dot_glass(holder: Node3D, p: Dictionary) -> void :
	var lens =  holder.find_child("Lenses_Mesh", true, false) as MeshInstance3D
	if lens == null or lens.mesh == null:
		return
	var mat =  ShaderMaterial.new()
	mat.shader = RED_DOT
	mat.set_shader_parameter("dot_mrad", float(p.get("dot_mrad", 2.5)))
	mat.set_shader_parameter("ring_mrad", float(p.get("ring_mrad", 0.0)))
	for s in lens.mesh.get_surface_count():
		lens.set_surface_override_material(s, mat)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _swap_mags(weapon: Node3D, weapon_id: String, id: String, rig: GunsmithRig) -> void :
	var s =  socket(weapon_id, "mag")
	var pos: Vector3 = s.get("pos", Vector3.ZERO)
	var each: Dictionary = s.get("at", {})
	var own: Dictionary = each.get(id, {})
	if own.has("pos"):
		pos = own.pos
	for key in ["Magazine", "Magazine_New"]:
		var node =  weapon.find_child(key, true, false) as Node3D
		if node == null:
			continue
		var grown =  part(id).has("grow")
		var holder =  _grown_mag(id, node) if grown else make(id)
		for c in node.get_children():
			var vi =  c as Node3D
			if vi != null:
				vi.visible = false
				vi.set_meta("gs_stock", true)
		if holder == null:
			continue
		node.add_child(holder)
		var undo =  node.transform.basis.inverse()
		holder.transform = Transform3D.IDENTITY if grown else Transform3D(undo, undo * pos)
		if key == "Magazine":
			rig.nodes["mag"] = holder
			rig.mag_swap = true


static func _grown_alone(id: String) -> Node3D:
	var def =  WeaponDef.load_weapon(str(part(id).grow.weapon))
	if def == null or def.fp_scene == null:
		return null
	var gun =  def.fp_scene.instantiate() as Node3D
	var node =  gun.find_child("Magazine", true, false) as Node3D
	var holder =  _grown_mag(id, node) if node != null else null
	gun.free()
	return holder


static func _grown_mag(id: String, node: Node3D) -> Node3D:
	var spec: Dictionary = part(id).grow
	var holder =  Node3D.new()
	holder.name = "Part_" + id
	for c in node.get_children():
		var src =  c as MeshInstance3D
		if src == null or src.mesh == null or src.has_meta("gs_stock") or str(src.name) == "MagFollower":
			continue
		var mi =  MeshInstance3D.new()
		mi.name = src.name
		mi.transform = src.transform
		mi.mesh = _grow(id, src.mesh, spec) if str(src.name) == str(spec.node) else src.mesh
		for i in src.get_surface_override_material_count():
			mi.set_surface_override_material(i, src.get_surface_override_material(i))
		mi.material_override = src.material_override
		mi.layers = src.layers
		mi.cast_shadow = src.cast_shadow
		holder.add_child(mi)
	return holder


static func _grow(id: String, mesh: Mesh, spec: Dictionary) -> Mesh:
	var key =  "grow/" + id
	if _stripped.has(key):
		var known: Mesh = _stripped[key]
		return known
	var cut: Array = spec.cut
	var band: Array = spec.band
	var move: Vector2 = spec.move
	var step =  Transform3D(Basis(Vector3.BACK, float(spec.turn)), Vector3(move.x, move.y, 0.0))
	var above =  _side(cut[0], cut[1], false)
	var below =  _side(cut[0], cut[1], true)
	var under_band =  _side(band[0], band[1], true)
	var out =  ArrayMesh.new()
	out.resource_name = mesh.resource_name + "_grown"
	for si in mesh.get_surface_count():
		var src =  mesh.surface_get_arrays(si)
		var merged =  []
		merged.resize(Mesh.ARRAY_MAX)
		_append_used(merged, _cut_surface(src, above, 0.0, false), Transform3D.IDENTITY)
		var piece =  _cut_surface(_cut_surface(src, under_band, 0.0, false), above, 0.0, false)
		var at =  Transform3D.IDENTITY
		for r in int(spec.rows):
			at = step * at
			_append_used(merged, piece, at)
		_append_used(merged, _cut_surface(src, below, 0.0, false), at)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, merged)
		out.surface_set_material(si, mesh.surface_get_material(si))
	_stripped[key] = out
	return out


static func _side(at: Vector2, along: Vector2, below: bool) -> Transform3D:
	var n =  Vector2(along.y, - along.x).normalized() * (-1.0 if below else 1.0)
	var b =  Basis(Vector3(0.0, 0.0, 1.0), Vector3(n.y, - n.x, 0.0), Vector3(n.x, n.y, 0.0)).transposed()
	return Transform3D(b, Vector3(0.0, 0.0, - n.dot(at)))


static func _append_used(dst: Array, src: Array, xf: Transform3D) -> void :
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	if dst[Mesh.ARRAY_VERTEX] == null:
		dst[Mesh.ARRAY_VERTEX] = PackedVector3Array()
		dst[Mesh.ARRAY_INDEX] = PackedInt32Array()
		if src[Mesh.ARRAY_NORMAL] != null:
			dst[Mesh.ARRAY_NORMAL] = PackedVector3Array()
		if src[Mesh.ARRAY_TANGENT] != null:
			dst[Mesh.ARRAY_TANGENT] = PackedFloat32Array()
		if src[Mesh.ARRAY_COLOR] != null:
			dst[Mesh.ARRAY_COLOR] = PackedColorArray()
		for k in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if src[k] != null:
				dst[k] = PackedVector2Array()
	var dv: PackedVector3Array = dst[Mesh.ARRAY_VERTEX]
	var base =  dv.size()
	var remap =  PackedInt32Array()
	remap.resize(verts.size())
	remap.fill(-1)
	var order =  PackedInt32Array()
	var di: PackedInt32Array = dst[Mesh.ARRAY_INDEX]
	for i in idx:
		if remap[i] < 0:
			remap[i] = base + order.size()
			order.append(i)
		di.append(remap[i])
	dst[Mesh.ARRAY_INDEX] = di
	var turn =  xf.basis
	for i in order:
		dv.append(xf * verts[i])
	dst[Mesh.ARRAY_VERTEX] = dv
	if dst[Mesh.ARRAY_NORMAL] != null:
		var sn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var dn: PackedVector3Array = dst[Mesh.ARRAY_NORMAL]
		for i in order:
			dn.append(turn * sn[i])
		dst[Mesh.ARRAY_NORMAL] = dn
	if dst[Mesh.ARRAY_TANGENT] != null:
		var st: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		var dt: PackedFloat32Array = dst[Mesh.ARRAY_TANGENT]
		for i in order:
			var t =  turn * Vector3(st[i * 4], st[i * 4 + 1], st[i * 4 + 2])
			dt.append_array(PackedFloat32Array([t.x, t.y, t.z, st[i * 4 + 3]]))
		dst[Mesh.ARRAY_TANGENT] = dt
	if dst[Mesh.ARRAY_COLOR] != null:
		var sc: PackedColorArray = src[Mesh.ARRAY_COLOR]
		var dc: PackedColorArray = dst[Mesh.ARRAY_COLOR]
		for i in order:
			dc.append(sc[i])
		dst[Mesh.ARRAY_COLOR] = dc
	for k in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if dst[k] != null:
			var su: PackedVector2Array = src[k]
			var du: PackedVector2Array = dst[k]
			for i in order:
				du.append(su[i])
			dst[k] = du


static func fill_loose(rb: RigidBody3D, mag: Node3D, holder: Node3D) -> void :
	if rb == null or mag == null or holder == null or not is_instance_valid(holder):
		return
	for c in rb.get_children():
		if c is MeshInstance3D or c is CollisionShape3D:
			rb.remove_child(c)
			c.free()
	var box =  AABB()
	var first =  true
	for n in holder.find_children("*", "MeshInstance3D", true, false):
		var src =  n as MeshInstance3D
		if src.mesh == null:
			continue
		var mi =  src.duplicate() as MeshInstance3D
		for cc in mi.get_children():
			cc.free()
		mi.visible = true
		mi.transform = _in(mag, src)
		rb.add_child(mi)
		var b =  mi.transform * src.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var shape =  CollisionShape3D.new()
	var bs =  BoxShape3D.new()
	bs.size = box.size.max(Vector3.ONE * 0.02)
	shape.shape = bs
	shape.position = box.get_center()
	rb.add_child(shape)


static func _adapter(weapon_id: String, slot: String, s: Dictionary) -> ArrayMesh:
	var rail =  float(s.get("rail", 0.0))
	var posts: Array = s.get("posts", [])
	var clamp: Dictionary = s.get("clamp", {})
	if rail <= 0.0 and posts.is_empty() and clamp.is_empty():
		return null
	var cache_key =  weapon_id + "/" + slot + "/" + str(s.get("key", ""))
	if _adapters.has(cache_key):
		return _adapters[cache_key]
	var batch =  MeshBatch.new()
	var at =  Transform3D(side_basis(str(s.get("side", "top"))), (s.get("pos", Vector3.ZERO) as Vector3) + Vector3(0.0, 0.0, float(s.get("rail_z", 0.0))))
	if rail > 0.0:
		var base =  at * Transform3D(Basis.IDENTITY, Vector3(0.0, - RAIL_DROP, 0.0))
		batch.add_box(base, Vector3(RAIL_SPINE.x, RAIL_SPINE.y, rail))
		for side in [-1.0, 1.0]:
			batch.add_box(base * Transform3D(Basis.IDENTITY, Vector3(side * RAIL_WEB_X, RAIL_WEB_Y, 0.0)), 
				Vector3(RAIL_WEB.x, RAIL_WEB.y, rail))
		var n =  maxi(1, int(round(rail / RAIL_PITCH)))
		var pitch =  rail / n
		for i in n:
			var z =  - rail * 0.5 + pitch * (i + 0.5)
			batch.add_box(base * Transform3D(Basis.IDENTITY, Vector3(0.0, RAIL_TOOTH_Y, z)), RAIL_TOOTH)
		var bed: Array = s.get("bed", [])
		var bottom =  RAIL_WEB_Y - RAIL_WEB.y * 0.5
		for i in mini(n, bed.size()):
			var h =  float(bed[i])
			if h > 0.0:
				var z =  - rail * 0.5 + pitch * (i + 0.5)
				batch.add_box(base * Transform3D(Basis.IDENTITY, Vector3(0.0, bottom + (BED_OVERLAP - h) * 0.5, z)), 
					Vector3(float(s.get("bed_w", RAIL_WEB_X * 2.0 + RAIL_WEB.x)), h + BED_OVERLAP, pitch))
	if not clamp.is_empty():
		var center: Vector3 = clamp.get("center", Vector3.ZERO)
		var r =  float(clamp.get("radius", 0.01)) + CLAMP_THICK * 0.5
		var chord =  2.0 * r * tan(PI / CLAMP_SIDES) + 0.0004
		for i in CLAMP_SIDES:
			var b =  Basis(Vector3.BACK, TAU * i / CLAMP_SIDES)
			batch.add_box(Transform3D(b, center + b * Vector3(0.0, r, 0.0)), Vector3(chord, CLAMP_THICK, float(clamp.get("width", 0.012))))
	for post in posts:
		var arr: Array = post
		var c: Vector3 = arr[0]
		var size: Vector3 = arr[1]
		batch.add_box(Transform3D(Basis.IDENTITY, c), size)
	var mesh =  ArrayMesh.new()
	batch.commit(mesh, _adapter_material())
	_adapters[cache_key] = mesh
	return mesh


static func _adapter_material() -> StandardMaterial3D:
	if _adapter_mat == null:
		_adapter_mat = StandardMaterial3D.new()
		_adapter_mat.resource_name = "GunsmithAdapter"
		_adapter_mat.albedo_color = Color(0.05, 0.052, 0.056)
		_adapter_mat.metallic = 0.55
		_adapter_mat.roughness = 0.5
	return _adapter_mat


static func reset_tables() -> void :
	PARTS = BUILTIN_PARTS.merged(GunSkin.all()).duplicate(true)
	SOCKETS = BUILTIN_SOCKETS.duplicate(true)
	GunSkin.layouts = GunSkin.LAYOUT.duplicate(true)
	_shapes.clear()
	_adapters.clear()
	_stripped.clear()
	_irons.clear()


static func _in(top: Node3D, n: Node3D) -> Transform3D:
	var t =  Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != top:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


static func _unown(n: Node) -> void :
	n.owner = null
	for c in n.get_children():
		_unown(c)
