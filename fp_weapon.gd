






class_name FPWeapon
extends FPItem



























const BUILTIN_STATS =  {
	"AK47": {
		"auto": true, "rof": 0.105, "impulse": 22.0, "spread": 0.012, "mag": 30, 
		"bullet": Vector3(0.0079, 715.0, 0.00792), 
		"ads_fov": 61.0, "zero_m": 100.0, 
		"tracer_speed": 400.0, "tracer_len": 7.0, 
		"flash_len": 0.24, "flash_width": 0.1, "flash_light": 5.0, "smoke": 1.0, 
		"casing": Vector3(0.0113, 0.0387, 0.79), 
	}, 
	"M16": {
		"auto": true, "rof": 0.075, "impulse": 19.0, "spread": 0.008, "mag": 30, 
		"bullet": Vector3(0.00402, 940.0, 0.0057), 
		"ads_fov": 61.0, "zero_m": 100.0, 
		"tracer_speed": 430.0, "tracer_len": 7.0, 
		"flash_len": 0.2, "flash_width": 0.085, "flash_light": 4.5, "smoke": 0.85, 
		"casing": Vector3(0.0096, 0.0447, 0.66), 
	}, 
	"AUG": {
		"auto": true, "rof": 0.084, "impulse": 19.0, "spread": 0.008, "mag": 30, 
		"bullet": Vector3(0.00402, 940.0, 0.0057), 
		"ads_fov": 52.0, "ads_time": 0.22, "zero_m": 100.0, "scope_sensitivity": 0.8, 
		"tracer_speed": 430.0, "tracer_len": 7.0, 
		"flash_len": 0.2, "flash_width": 0.085, "flash_light": 4.5, "smoke": 0.85, 
		"casing": Vector3(0.0096, 0.0447, 0.66), 
	}, 
	"Glock17": {
		"auto": false, "rof": 0.08, "impulse": 12.0, "spread": 0.0035, "mag": 17, 
		"bullet": Vector3(0.008, 360.0, 0.00901), 
		"ads_fov": 66.0, "zero_m": 25.0, 
		"tracer_speed": 290.0, "tracer_len": 4.5, 
		"flash_len": 0.12, "flash_width": 0.075, "flash_light": 3.0, "smoke": 0.6, 
		"casing": Vector3(0.0099, 0.0192, 0.97), 
	}, 








	"ColtPython": {
		"auto": false, "rof": 0.3, "impulse": 17.0, "spread": 0.003, "mag": 6, 
		"bullet": Vector3(0.0102, 376.0, 0.00907), 
		"ads_fov": 64.0, "zero_m": 35.0, "hand_shift": Vector3(-0.04, -0.02, 0.0), 
		"tracer_speed": 320.0, "tracer_len": 5.5, 
		"flash_len": 0.18, "flash_width": 0.1, "flash_light": 4.5, "smoke": 0.9, 
		"casing": Vector3(0.0112, 0.0326, 0.86), 
	}, 
	"DesertEagle": {
		"auto": false, "rof": 0.22, "impulse": 21.0, "spread": 0.004, "mag": 7, 
		"bullet": Vector3(0.0194, 450.0, 0.0127), 
		"ads_fov": 64.0, "zero_m": 25.0, 
		"tracer_speed": 330.0, "tracer_len": 5.5, 
		"flash_len": 0.22, "flash_width": 0.12, "flash_light": 5.5, "smoke": 1.1, 
		"casing": Vector3(0.0131, 0.0326, 1.0), 
	}, 
	"Beretta92FS": {
		"auto": false, "rof": 0.08, "impulse": 12.0, "spread": 0.0033, "mag": 15, 
		"bullet": Vector3(0.008, 360.0, 0.00901), 
		"ads_fov": 66.0, "zero_m": 25.0, 
		"tracer_speed": 295.0, "tracer_len": 4.5, 
		"flash_len": 0.12, "flash_width": 0.075, "flash_light": 3.0, "smoke": 0.6, 
		"casing": Vector3(0.0099, 0.0192, 0.97), 
	}, 
	"M1911": {
		"auto": false, "rof": 0.11, "impulse": 16.0, "spread": 0.0038, "mag": 7, 
		"bullet": Vector3(0.0149, 255.0, 0.01148), 
		"ads_fov": 66.0, "zero_m": 25.0, 
		"tracer_speed": 260.0, "tracer_len": 4.5, 
		"flash_len": 0.14, "flash_width": 0.09, "flash_light": 3.5, "smoke": 0.75, 
		"casing": Vector3(0.012, 0.0228, 0.97), 
	}, 
	"SVD": {
		"auto": false, "rof": 0.35, "impulse": 36.0, "spread": 0.0015, "mag": 10, 
		"bullet": Vector3(0.0096, 830.0, 0.00792), 
		"ads_fov": 50.0, "ads_time": 0.3, "zero_m": 100.0, "scope_sensitivity": 0.3, 
		"hold_offset": Vector3(0.05, 0.0, 0.0), 
		"tracer_speed": 450.0, "tracer_len": 8.0, 
		"flash_len": 0.2, "flash_width": 0.09, "flash_light": 5.5, "smoke": 1.2, 
		"casing": Vector3(0.0145, 0.0537, 0.59), 
	}, 
	"AWM": {
		"auto": false, "rof": 0.3, "impulse": 52.0, "spread": 0.0008, "mag": 5, 
		"bullet": Vector3(0.0162, 900.0, 0.00861), 
		"ads_fov": 50.0, "ads_time": 0.36, "zero_m": 100.0, "scope_sensitivity": 0.3, 
		"fire_pitch": 0.88, "fire_db": 2.0, "report": 1.4, 
		"tracer_speed": 480.0, "tracer_len": 9.0, 
		"flash_len": 0.2, "flash_width": 0.17, "flash_light": 6.5, "smoke": 1.7, 
		"casing": Vector3(0.0149, 0.0692, 0.6), 
	}, 
	"ASVal": {
		"auto": true, "rof": 0.067, "impulse": 18.0, "spread": 0.009, "mag": 20, 
		"bullet": Vector3(0.0162, 290.0, 0.00925), 
		"ads_fov": 61.0, "zero_m": 100.0, "fire_reach": "suppressed", "report": 0.25, 
		"tracer_speed": 270.0, "tracer_len": 4.5, 
		"flash_len": 0.035, "flash_width": 0.03, "flash_light": 0.25, "smoke": 0.4, "sparks": 0.0, 
		"casing": Vector3(0.0113, 0.0387, 0.93), 
	}, 
	"M870": {
		"auto": false, "rof": 0.5, "impulse": 7.0, "spread": 0.004, "mag": 5, 
		"bullet": Vector3(0.0035, 400.0, 0.00838), 
		"pellets": 9, "pellet_spread": 0.026, 
		"ads_fov": 66.0, "zero_m": 25.0, "ads_relief": 0.0, 
		"tracer_speed": 330.0, "tracer_len": 3.5, 
		"flash_len": 0.32, "flash_width": 0.15, "flash_light": 7.0, "smoke": 1.8, 
		"casing": Vector3(0.0203, 0.07, 0.97), "casing_color": Color(0.55, 0.07, 0.05), 
	}, 
	"CoachGun": {
		"auto": false, "rof": 0.14, "impulse": 7.0, "spread": 0.006, "mag": 2, 
		"bullet": Vector3(0.0035, 400.0, 0.00838), 
		"pellets": 9, "pellet_spread": 0.034, 
		"ads_fov": 66.0, "zero_m": 25.0, "ads_relief": 0.0, "fire_pitch": 0.94, 
		"tracer_speed": 320.0, "tracer_len": 3.5, 
		"flash_len": 0.36, "flash_width": 0.18, "flash_light": 7.5, "smoke": 2.0, 
		"casing": Vector3(0.0203, 0.07, 0.97), "casing_color": Color(0.55, 0.07, 0.05), 
	}, 
	"AA12": {
		"auto": true, "rof": 0.2, "impulse": 7.0, "spread": 0.005, "mag": 8, 
		"bullet": Vector3(0.0035, 400.0, 0.00838), 
		"pellets": 9, "pellet_spread": 0.028, 
		"ads_fov": 66.0, "ads_time": 0.24, "zero_m": 25.0, 
		"tracer_speed": 330.0, "tracer_len": 3.5, 
		"flash_len": 0.3, "flash_width": 0.15, "flash_light": 6.5, "smoke": 1.5, 
		"casing": Vector3(0.0203, 0.07, 0.97), "casing_color": Color(0.55, 0.07, 0.05), 
	}, 
	"MP7": {
		"auto": true, "rof": 0.066, "impulse": 11.0, "spread": 0.006, "mag": 40, 
		"bullet": Vector3(0.002, 720.0, 0.00465), 
		"ads_fov": 62.0, "zero_m": 50.0, 
		"tracer_speed": 410.0, "tracer_len": 6.0, 
		"flash_len": 0.13, "flash_width": 0.065, "flash_light": 3.2, "smoke": 0.55, 
		"casing": Vector3(0.008, 0.0305, 0.66), 
	}, 
	"MAC10": {
		"auto": true, "rof": 0.055, "impulse": 16.0, "spread": 0.013, "mag": 30, 
		"bullet": Vector3(0.0149, 255.0, 0.01148), 
		"ads_fov": 64.0, "zero_m": 25.0, 
		"tracer_speed": 260.0, "tracer_len": 4.5, 
		"flash_len": 0.14, "flash_width": 0.085, "flash_light": 3.4, "smoke": 0.75, 
		"casing": Vector3(0.012, 0.0228, 0.99), 
	}, 
	"RPK": {
		"auto": true, "rof": 0.1, "impulse": 24.0, "spread": 0.009, "mag": 40, 
		"bullet": Vector3(0.0079, 715.0, 0.00792), 
		"ads_fov": 59.0, "ads_time": 0.26, "zero_m": 100.0, 
		"tracer_speed": 410.0, "tracer_len": 7.0, 
		"flash_len": 0.24, "flash_width": 0.1, "flash_light": 5.0, "smoke": 1.0, 
		"casing": Vector3(0.0113, 0.0387, 0.79), 
	}, 
	"M249": {
		"auto": true, "rof": 0.075, "impulse": 20.0, "spread": 0.011, "mag": 100, 
		"bullet": Vector3(0.00402, 915.0, 0.0057), 
		"ads_fov": 60.0, "ads_time": 0.36, "zero_m": 100.0, 
		"tracer_speed": 430.0, "tracer_len": 7.0, 
		"flash_len": 0.22, "flash_width": 0.09, "flash_light": 4.8, "smoke": 1.0, 
		"casing": Vector3(0.0096, 0.0447, 0.66), "eject": {"speed": Vector3(0.9, -1.3, 0.35)}, 
	}, 
	"MP5K": {
		"auto": true, "rof": 0.067, "impulse": 12.0, "spread": 0.01, "mag": 30, 
		"bullet": Vector3(0.008, 375.0, 0.00901), 
		"ads_fov": 65.0, "zero_m": 25.0, 
		"tracer_speed": 300.0, "tracer_len": 4.5, 
		"flash_len": 0.13, "flash_width": 0.08, "flash_light": 3.2, "smoke": 0.6, 
		"casing": Vector3(0.0099, 0.0192, 0.97), 
	}, 
	"M32A1": {
		"auto": false, "rof": 0.45, "impulse": 26.0, "spread": 0.006, "mag": 6, 
		"ads_fov": 64.0, "ads_time": 0.32, "zero_m": 30.0, "zero_optic": true, "fire_pitch": 1.3, 
		"grenade_speed": 76.0, "arm_m": 3.0, "blast": "grenade_40mm", 
		"tracer_speed": 76.0, "tracer_len": 0.0, 
		"flash_len": 0.12, "flash_width": 0.12, "flash_light": 2.5, "smoke": 1.6, 
		"casing": Vector3(0.0406, 0.046, 0.98), 
	}, 
	"Crossbow": {
		"auto": false, "rof": 0.3, "impulse": 14.0, "spread": 0.0012, "mag": 1, 
		"ads_fov": 46.0, "ads_time": 0.27, "zero_m": 20.0, "scope_sensitivity": 0.42, 
		"bolt_speed": 92.0, "auto_reload": 0.55, "zero_optic": true, "fire_pitch": 0.86, "fire_reach": "bow", 
		"tracer_speed": 92.0, "tracer_len": 0.0, 
		"flash_len": 0.0, "flash_width": 0.0, "flash_light": 0.0, "smoke": 0.0, 
		"casing": Vector3(0.008, 0.02, 1.0), 
	}, 
}
static var STATS: Dictionary = BUILTIN_STATS.duplicate(true)







const BUILTIN_SOUNDS =  {
	"AK47": {
		"fire": "wpn_ak47_fire", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_ak47_mag_out", 
		"mag_in": "wpn_ak47_mag_in", 
		"bolt_back": "wpn_ak47_bolt_back", "bolt_forward": "wpn_ak47_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", 
	}, 
	"M16": {
		"fire": "wpn_ak47_fire", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_ak47_mag_out", 
		"mag_in": "wpn_ak47_mag_in", "mag_tap": "wpn_ak47_mag_in", 
		"bolt_catch": "wpn_glock17_mag_release", "bolt_forward": "wpn_ak47_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"AUG": {
		"fire": "wpn_ak47_fire", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_ak47_mag_out", 
		"mag_in": "wpn_ak47_mag_in", "mag_tap": "wpn_ak47_mag_in", 
		"bolt_back": "wpn_ak47_bolt_back", "bolt_forward": "wpn_ak47_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"Glock17": {
		"fire": "wpn_glock17_fire", "dryfire": "wpn_glock17_dryfire", 
		"draw": "wpn_glock17_draw", "holster": "wpn_glock17_holster", 
		"mag_release": "wpn_glock17_mag_release", "mag_out": "wpn_glock17_mag_out", 
		"mag_in": "wpn_glock17_mag_in", 
		"bolt_forward": "wpn_glock17_slide_release", 
		"casing_hit": "shell_pistol_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"ColtPython": {
		"fire": "wpn_python_fire", "dryfire": "wpn_glock17_dryfire", 
		"draw": "wpn_glock17_draw", "holster": "wpn_glock17_holster", 
		"cyl_release": "wpn_glock17_mag_release", "cyl_open": "wpn_ak47_mag_out", 
		"eject_push": "wpn_ak47_bolt_back", "eject_return": "wpn_glock17_slide_release", 
		"round_in": "wpn_glock17_mag_in", "cyl_close": "wpn_python_cyl_close", 
		"casing_hit": "shell_pistol_concrete", "loader_hit": "mag_pistol_drop_hard", 
	}, 
	"DesertEagle": {
		"fire": "wpn_python_fire", "dryfire": "wpn_glock17_dryfire", 
		"draw": "wpn_glock17_draw", "holster": "wpn_glock17_holster", 
		"mag_release": "wpn_glock17_mag_release", "mag_out": "wpn_glock17_mag_out", 
		"mag_in": "wpn_glock17_mag_in", 
		"bolt_forward": "wpn_glock17_slide_release", 
		"casing_hit": "shell_pistol_concrete", "mag_hit": "mag_pistol_drop_hard", 
		"inspect_grip": "wpn_glock17_draw", "inspect_rustle": "wpn_glock17_holster", 
		"inspect_spin": "fist_swing", 
	}, 
	"Beretta92FS": {
		"fire": "wpn_beretta92_fire", "dryfire": "wpn_beretta92_dryfire", 
		"draw": "wpn_glock17_draw", "holster": "wpn_glock17_holster", 
		"mag_release": "wpn_beretta92_mag_release", "mag_out": "wpn_beretta92_mag_out", 
		"mag_in": "wpn_beretta92_mag_in", 
		"bolt_forward": "wpn_beretta92_slide_release", 
		"casing_hit": "shell_pistol_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"M1911": {
		"fire": "wpn_mac10_fire", "dryfire": "wpn_beretta92_dryfire", 
		"draw": "wpn_glock17_draw", "holster": "wpn_glock17_holster", 
		"mag_release": "wpn_beretta92_mag_release", "mag_out": "wpn_beretta92_mag_out", 
		"mag_in": "wpn_beretta92_mag_in", "mag_stow": "wpn_glock17_holster", 
		"bolt_catch": "wpn_glock17_mag_release", "bolt_forward": "wpn_beretta92_slide_release", 
		"casing_hit": "shell_pistol_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 



	"SVD": {
		"fire": "wpn_svd_fire", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_svd_mag_out", 
		"mag_in": "wpn_svd_mag_in", 
		"bolt_back": "wpn_ak47_bolt_back", "bolt_forward": "wpn_ak47_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", 
	}, 
	"AWM": {
		"fire": "wpn_awm_fire", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_svd_mag_out", 
		"mag_in": "wpn_svd_mag_in", "mag_tap": "wpn_svd_mag_in", 
		"bolt_up": "wpn_akm_selector", "bolt_back": "wpn_m870_pump_back", 
		"bolt_forward": "wpn_m870_pump_forward", "bolt_down": "wpn_cz_slide_lock", 
		"casing_hit": "shell_rifle_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"ASVal": {
		"fire": "wpn_ak47_fire_sup", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_akm_mag_out", 
		"mag_in": "wpn_akm_mag_in", "mag_tap": "wpn_akm_mag_in", 
		"bolt_back": "wpn_wasr_bolt_back", "bolt_forward": "wpn_wasr_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"M870": {
		"fire": "wpn_m870_fire", "dryfire": "wpn_m870_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"pump_back": "wpn_m870_pump_back", "pump_forward": "wpn_m870_pump_forward", 
		"shell_in": "wpn_m870_shell_in", "shell_port": "wpn_m870_shell_in", 
		"casing_hit": "shell_rifle_concrete", 
	}, 
	"CoachGun": {
		"fire": "wpn_m870_fire", "dryfire": "wpn_m870_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"lever": "wpn_akm_selector", "break_open": "wpn_m870_pump_back", "break_close": "wpn_m870_pump_forward", 
		"shell_in": "wpn_m870_shell_in", 
		"casing_hit": "shell_rifle_concrete", 
	}, 
	"AA12": {
		"fire": "wpn_aa12_fire", "dryfire": "wpn_m870_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_akm_mag_out", 
		"mag_in": "wpn_akm_mag_in", "mag_tap": "wpn_akm_mag_in", 
		"bolt_back": "wpn_wasr_bolt_back", "bolt_forward": "wpn_wasr_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"MP7": {
		"fire": "wpn_glock17_fire", "dryfire": "wpn_glock17_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_glock17_mag_release", "mag_out": "wpn_glock17_mag_out", 
		"mag_in": "wpn_glock17_mag_in", 
		"bolt_catch": "wpn_glock17_mag_release", "bolt_forward": "wpn_glock17_slide_release", 
		"casing_hit": "shell_pistol_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"MAC10": {
		"fire": "wpn_mac10_fire", "dryfire": "wpn_glock17_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_mac10_mag_release", "mag_out": "wpn_mac10_mag_out", 
		"mag_in": "wpn_mac10_mag_in", 
		"bolt_back": "wpn_mac10_bolt_back", "bolt_catch": "wpn_mac10_bolt_catch", 
		"casing_hit": "shell_pistol_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"RPK": {
		"fire": "wpn_rpk_fire", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_akm_mag_out", 
		"mag_in": "wpn_akm_mag_in", "mag_tap": "wpn_akm_mag_in", 
		"bolt_back": "wpn_wasr_bolt_back", "bolt_forward": "wpn_wasr_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"M249": {
		"fire": "wpn_rpk_fire", "dryfire": "wpn_ak47_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"cover_latch": "wpn_akm_selector", "cover_open": "wpn_wasr_bolt_back", "cover_close": "wpn_wasr_bolt_forward", 
		"belt_out": "wpn_m870_shell_in", "belt_in": "wpn_m870_shell_in", "belt_seat": "wpn_glock17_slide_release", 
		"mag_release": "wpn_ak47_mag_release", "mag_out": "wpn_akm_mag_out", "mag_in": "wpn_akm_mag_in", 
		"bolt_back": "wpn_wasr_bolt_back", "bolt_forward": "wpn_ak47_bolt_forward", 
		"casing_hit": "shell_rifle_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"MP5K": {
		"fire": "wpn_mp5k_fire", "dryfire": "wpn_glock17_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"mag_release": "wpn_akm_selector", "mag_out": "wpn_akm_mag_out", 
		"mag_in": "wpn_akm_mag_in", "mag_tap": "wpn_akm_mag_in", 
		"bolt_back": "wpn_akm_charge", "bolt_catch": "wpn_cz_slide_lock", 
		"bolt_forward": "wpn_wasr_bolt_forward", 
		"casing_hit": "shell_pistol_concrete", "mag_hit": "mag_pistol_drop_hard", 
	}, 
	"M32A1": {
		"fire": "wpn_m32_fire", "dryfire": "wpn_m870_dryfire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"cyl_release": "wpn_glock17_mag_release", "cyl_open": "wpn_ak47_mag_out", 
		"shell_in": "wpn_m870_shell_in", "cyl_turn": "wpn_akm_selector", "cyl_close": "wpn_python_cyl_close", 
		"casing_hit": "mag_pistol_drop_hard", 
	}, 
	"Crossbow": {
		"fire": "wpn_crossbow_fire", 
		"draw": "wpn_ak47_draw", "holster": "wpn_ak47_holster", 
		"string_latch": "wpn_crossbow_latch", 
		"bolt_draw": "wpn_glock17_draw", "bolt_rail": "wpn_crossbow_bolt_rail", "bolt_seat": "wpn_crossbow_bolt_seat", 
	}, 
}
static var SOUNDS: Dictionary = BUILTIN_SOUNDS.duplicate(true)



const RIFLE_IMPULSE =  22.0
const FROM_HAND_EASE =  0.2


const HEAT_MAX =  14.0
const HEAT_COOL =  1.6
const HEAT_WISP =  3.0
const SUPPORT_OFF =  0.5



const REFERENCE_FOV =  75.0
const ADS_TIME =  0.16
const RANGE =  300.0
const ADS_SPREAD_MUL =  0.2



















const PRESENT_IN =  0.3
const PRESENT_OUT =  0.45



const RAISE_CEIL =  deg_to_rad(30.0)

const BOLT_CYCLE_TIME =  0.075
const BELT_FEED_TIME =  0.05









const CYL_INDEX_RATE =  900.0


enum {CHAMBER_EMPTY, CHAMBER_LIVE, CHAMBER_SPENT}
const HAMMER_CYCLE_TIME =  0.13

const HAMMER_RISE =  0.35
const PUMP_ADS_MOTION =  0.35
const BOLT_ADS_MOTION =  0.04

const RED_DOT =  preload("res://resources/fx/shaders/red_dot.gdshader")
const GRIP_BASIS =  Basis(Vector3(0.0, 0.9945, 0.1045), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -0.1045, 0.9945))
const GRIP_SHIFT =  Vector3(-0.022, 0.0, 0.012)
const GRIP_RATE =  5.0
const FOLD_RATE =  2.5
const FLIP_RATE =  3.6
const FLIP_CLEAR =  0.04
const GADGET_SHOW =  0.6
const SPRINT_PUMP =  0.12
const SPRINT_PUMP_MEAN =  2.5
const CLEAR_PARTS =  ["pelvis", "waist", "chestL", "chestU", "neck", "head", "thighL", "thighR", "shinL", "shinR"]
const CLEAR_STEPS =  6
const CLEAR_PART_MIN =  0.04
const CLEAR_POINTS_MAX =  90
const CLEAR_MARGIN =  0.012
const CLEAR_RELEASE =  8.0
const CLEAR_RISE =  22.0
const CLEAR_LIFT_SPEED =  4.0
const CLEAR_PUSH_SPEED =  1.0
const CLEAR_PUSH_MAX =  0.15

var stats: Dictionary
var rig: GunsmithRig
var gadget_on =  false
var mag_on =  true

var ammo: int = 0

var reload_present: bool = true



const RELOAD_RAISE =  20.0
const RELOAD_ROLL =  -45.0


const RELOAD_OFFSET =  Vector3(0.0, 0.0, -0.06)
var reload_raise_deg: float = RELOAD_RAISE
var reload_roll_deg: float = RELOAD_ROLL
var reload_offset: Vector3 = RELOAD_OFFSET

var recoil: WeaponRecoil
var obstruction: WeaponObstruction


var carry: WeaponCarry

var scope: WeaponScope
var _mag: Node3D
var _mag_new: Node3D
var _mag_load: Array[Node3D] = []
var _mag_empty: Node3D
var _mag_loaded =  -1
var _bolt: Node3D
var _pump: Node3D
var _handle: Node3D
var _shroud: Node3D
var _shell: Node3D
var _shell2: Node3D
var _barrels: Node3D
var _lever: Node3D
var _hulls: Array[Node3D] = []
var _bores: Array[int] = []
var _arrow: Node3D
var xbow: CrossbowRig
var _reload_stop =  false
var fire_mode =  ""
var clip_role =  ""
var _clip_speed =  1.0
var _clip_loop =  false
var _clip_next =  ""
var _clip_block: Variant = null
var over_clip =  ""
var over_t =  0.0
var over_role =  ""
var _over_speed =  1.0
var _over_loop =  false
var _over_weight =  1.0
var _over_next =  ""
var _over_event =  0
var _free: Dictionary = {}
var _parts_by_key: Dictionary = {}
var _spent =  0
var _event_cache: Dictionary = {}
var _event_src: Variant = null
var _ev_clip =  ""
var _cycle_after =  false
var _eq_seen =  true


var _cyl: Node3D
var _cases: Node3D
var _loader: Node3D
var _loader_prev =  Transform3D.IDENTITY
var _loader_vel =  Vector3.ZERO
var _hammer: Node3D
var _rev_parts: Dictionary = {}
var _rounds: Array[Node3D] = []
var _rounds_new: Array[Node3D] = []



var _chambers: Array[int] = []


var _chamber_angles: Array[float] = []
var _bore_angle =  0.0


var _round_meshes: Array[MeshInstance3D] = []
var _live_mesh: Mesh
var _spent_mesh: Mesh
var _hammer_rest =  Transform3D.IDENTITY
var _cyl_turn =  0.0
var _cyl_target =  0.0
var _hammer_cycle =  0.0
var _cases_prev =  Transform3D.IDENTITY
var _cases_vel =  Vector3.ZERO
var _fire_point: Node3D
var _eject: Node3D
var _muzzle: MuzzleFlash
var _casing_mesh: Mesh

var kick_off =  Vector2.ZERO
var shot_kick =  Vector2.ZERO
var _aim_at =  Vector3.INF
var _shots =  0
var _ads_k =  0.0
var _present_k =  0.0
var _fire_cd =  0.0
var _burst_left =  0
var _trigger_was =  false
var _bolt_cycle =  0.0
var _belt: Array[Node3D] = []
var _belt_keys: Array[String] = []
var _belt_feed =  0.0
var _bolt_key =  "Bolt"
var _heat =  0.0
var _since_shot =  1.0
var _wisp_acc =  0.0
var _mag_prev =  Transform3D.IDENTITY
var _mag_vel =  Vector3.ZERO
var _body_prev =  Vector3.INF
var _body_seen =  Vector3.ZERO

var _grip_local: Array[Transform3D] = []
var _ads_pose: Transform3D
var _optic_sight =  Transform3D.IDENTITY


var _bore_back =  0.0


var _unkick =  Transform3D.IDENTITY
var _aim_slide =  Vector3.ZERO
var _pump_mean =  Vector3.ZERO
var _pump_live =  false


var _snapped =  false

var _fit_tried =  false
var _clear_seg: Array = []
var _clear_lift =  0.0
var _clear_push =  0.0
var _in_hold =  Transform3D.IDENTITY
var _in_hold_ok =  false
enum Pose{FULL, UNSEEN, RIGID}
var pose_mode =  Pose.FULL
const LITE_REFRESH =  0.1
var lite =  false
var lite_used =  false
var _lite_t =  0.0
var _sock_rel: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _pole_rel: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
var _ik_keep =  PackedFloat32Array([1.0, 1.0, 1.0, 0.0])
var _rigid_ok =  false
var _relief_m =  0.0
var _handling_mul =  1.0
var _reload_mul =  1.0
var _zooms: Array = []
var _zoom_i =  0
var _scope_o: Dictionary = {}
var _grip_k =  0.0
var _grip_offset =  Transform3D.IDENTITY
var _fold_k =  0.0
var _flip_k =  0.0
var _fire_local =  Transform3D.IDENTITY
var _left_shift =  Transform3D.IDENTITY



func setup(weapon_def: WeaponDef, owner_player: Player, arm_ik: SkeletonModifier3D) -> void :
	super.setup(weapon_def, owner_player, arm_ik)
	build = Gunsmith.clean(def.id, build)
	stats = Gunsmith.stats_for(def.id, build)
	_zooms = Gunsmith.zooms(build, def.id)
	recoil = WeaponRecoil.new(def.id, float(stats.rof))
	ammo = stats.mag
	reload_present = def.sidecar.get("presentation", "runtime") != "authored"
	for key in WeaponDef.HAND_KEYS:
		_grip_local.append(def.sockets.get("IK_Grip_" + key, Transform3D.IDENTITY))
	var slot =  WeaponCarry.slot_for(def.id)
	if slot != "":
		carry = WeaponCarry.new(slot, _grip_local[0])
	_feel()

	_build_visual()


func refeel(rebuild_scope =  false) -> void :
	if def == null or recoil == null:
		return
	_feel()
	if weapon != null:
		_aim_red_dots()
		if rebuild_scope:
			_make_scope()


func _feel() -> void :
	var tune =  Gunsmith.tune(def.id, build)
	_handling_mul = float(tune.handling)
	_reload_mul = float(tune.reload)
	recoil.retune(float(tune.recoil), float(stats.rof), Gunsmith.feel(build, "recoil_set"))
	motion.retune(def.id, float(tune.sway), Gunsmith.feel(build, "motion_set"))
	if rig != null:
		rig.hip = float(tune.hip)

	var shift: Vector3 = hold_value("right_hand", stats.get("hand_shift", Vector3.ZERO))
	_hand_offset[0] = Transform3D(Basis.IDENTITY, _grip_local[0].basis.orthonormalized().inverse() * shift)
	var left: Vector3 = hold_value("left_hand", Vector3.ZERO)
	_left_shift = Transform3D(Basis.IDENTITY, _grip_local[1].basis.orthonormalized().inverse() * left)
	if carry != null:
		carry._hand = _hand_offset[0]
	reload_raise_deg = float(hold_value("reload_raise", RELOAD_RAISE))
	reload_roll_deg = float(hold_value("reload_roll", RELOAD_ROLL))
	reload_offset = hold_value("reload_offset", RELOAD_OFFSET)


	var iron: Transform3D = def.sockets.get(def.sidecar.ads.sight_node, Transform3D.IDENTITY)
	var aim =  Gunsmith.aim(def.id, build, iron, float(hold_value("eye_relief", float(def.sidecar.ads.eye_relief_m))))
	var sight: Transform3D = aim.sight
	_relief_m = float(aim.relief)
	_scope_o = aim.get("scope", {})
	_ads_pose = Transform3D(Basis.IDENTITY, Vector3(0, 0, - _relief_m))\
	* Transform3D(sight.basis.orthonormalized(), sight.origin).affine_inverse()
	var fire =  Gunsmith.fire_point(def.id, build, def.sockets.get("FirePoint", Transform3D.IDENTITY))
	_fire_local = fire
	_bore_back = absf(fire.origin.z)
	var irons =  not Gunsmith.irons_of(def.id, build).is_empty()
	var exact =  irons or bool(Gunsmith.part(Gunsmith.part_in(build, "optic")).get("exact", false))
	_ads_pose = _zero_ads(_ads_pose, fire, _relief_m, float(stats.get("zero_m", 100.0)), exact)
	_optic_sight = sight if not _scope_o.is_empty() or irons else iron
	if bool(stats.get("zero_optic", false)) or not _scope_o.is_empty():
		_optic_sight = Transform3D(_ads_pose.basis.inverse().orthonormalized(), _optic_sight.origin)
	obstruction = WeaponObstruction.new(fire, _grip_local[0].origin, float(recoil.p.pivot_back), _relief_m)
	obstruction.pull_max = float(hold_value("wall_pull", WeaponObstruction.PULL_MAX))
	obstruction.angle_max = _hold_deg("wall_angle", WeaponObstruction.ANGLE_MAX)









func _zero_ads(ads_pose: Transform3D, fire: Transform3D, relief: float, zero_m: float, exact =  false) -> Transform3D:
	var pivot =  Vector3(0.0, 0.0, - relief)
	var aim =  Vector3(0.0, 0.0, - relief - zero_m)
	var target =  aim
	var pose =  ads_pose
	for _i in range(4):
		var muzzle =  pose * fire.origin
		if launcher():
			var fall =  muzzle.distance_to(aim) / projectile_speed()
			target = aim + Vector3(0.0, 4.9 * fall * fall, 0.0)
		var bore =  (pose.basis * (fire.basis * Vector3.FORWARD)).normalized()
		var want =  (target - muzzle).normalized()
		if bore.cross(want).length_squared() < 1e-14:
			break
		var turn =  Basis(Quaternion(bore, want))
		if exact and turn.is_equal_approx(Basis.IDENTITY):
			turn = Basis(bore.cross(want).normalized(), bore.angle_to(want))
		pose = Transform3D(turn, pivot - turn * pivot) * pose
	return pose




func _build_visual() -> void :
	_paths_tag = "%s|%s|%s|%s" % [def.id, def.fp_scene.resource_path, def.root_name, build]
	var inst =  def.fp_scene.instantiate()
	weapon = inst.get_node("FP_Root/" + def.root_name) as Node3D
	_clear_owner(weapon)
	weapon.get_parent().remove_child(weapon)
	inst.free()
	add_child(weapon)
	weapon.transform = Transform3D.IDENTITY
	rig = Gunsmith.dress(weapon, def.id, build)
	if rig.gadget != null:
		rig.gadget.exclude = player.self_rids()
		rig.gadget.set_shown(false)
	if rig.has_grip:
		var hand =  Transform3D(GRIP_BASIS, rig.grip.origin + GRIP_SHIFT)
		if rig.grip_exact:
			hand = rig.grip
		elif rig.grip_slide:
			var rest =  _rest_hand(1)
			hand = Transform3D(rest.basis, Vector3(rest.origin.x, rest.origin.y, rig.grip.origin.z))
		_grip_offset = _rest_hand(1).affine_inverse() * hand

	_mag = weapon.get_node_or_null("Magazine")
	_mag_new = weapon.get_node_or_null("Magazine_New")
	if _mag != null:
		for key in ["Round", "Round2"]:
			var r =  _mag.get_node_or_null(key) as Node3D
			if r != null:
				_mag_load.append(r)
		_mag_empty = _mag.get_node_or_null("MagFollower") as Node3D
	_bolt_key = str((def.sidecar.get("mechanics", {}) as Dictionary).get("bolt_node", "Bolt"))
	_bolt = weapon.get_node_or_null(NodePath(_bolt_key)) as Node3D
	_pump = weapon.get_node_or_null("Pump")
	_handle = weapon.get_node_or_null("ChargingHandle")
	_belt.clear()
	_belt_keys.clear()
	var belt_name =  str((def.sidecar.get("mechanics", {}) as Dictionary).get("belt_node", ""))
	var belt_node =  weapon.get_node_or_null(belt_name) as Node3D if belt_name != "" else null
	if belt_node != null:
		for c in belt_node.get_children():
			_belt.append(c as Node3D)
			_belt_keys.append(belt_name + "/" + str(c.name))
	_shroud = weapon.get_node_or_null("Shroud")
	_shell = weapon.get_node_or_null("Shell")
	if _shell != null:
		_shell.visible = false
	_shell2 = weapon.get_node_or_null("Shell_2")
	if _shell2 != null:
		_shell2.visible = false
	if def.is_break():
		_barrels = _find_part("Barrels")
		_lever = _find_part("Lever")
		_hulls.clear()
		_bores.clear()
		for key: String in def.sidecar.mechanics.get("hull_nodes", []):
			var hull =  _find_part(key)
			if hull != null:
				_hulls.append(hull)
				_bores.append(CHAMBER_LIVE)
		_break_fill(ammo)
	if def.is_crossbow():
		_arrow = weapon.get_node_or_null("Arrow")
		xbow = CrossbowRig.new()
		xbow.setup(weapon)
	_fire_point = weapon.get_node_or_null("FirePoint")
	if _fire_point != null and Gunsmith.part_in(build, "muzzle") != "":
		_fire_point.transform = Gunsmith._in(weapon, _fire_point.get_parent() as Node3D).affine_inverse() * _fire_local
	_eject = weapon.get_node_or_null("Socket_Eject")
	if _mag_new != null:
		_mag_new.visible = false
	if def.is_revolver():
		_build_revolver()
	_free.clear()
	for key: String in def.free_parts:
		var fn =  weapon.get_node_or_null(NodePath(key)) as Node3D
		if fn != null:
			_free[key] = fn
	_parts_by_key.clear()
	for key: String in def.part_keys():
		var pn =  _find_part(key)
		if pn != null:
			_parts_by_key[key] = pn
	_parts_by_key.merge(_free)
	_aim_red_dots()
	_make_scope()
	if rig.flip != null:
		_flip_k = 0.0 if mag_on else 1.0
		rig.set_flip(_flip_k)
		if scope != null:
			scope.set_enabled(mag_on)
	if _fire_point != null and float(stats.flash_len) > 0.0:
		_muzzle = MuzzleFlash.new()
		_muzzle.name = "MuzzleFlash"
		_fire_point.add_child(_muzzle)
		_muzzle.light_energy = float(stats.flash_light)
		_muzzle.build(float(stats.flash_len), float(stats.flash_width), 
			MuzzleFlash.style_of(def.id, stats, str(Gunsmith.part(Gunsmith.part_in(build, "muzzle")).get("kind", ""))))


	if player.role == Player.Role.LOCAL:
		WeaponScope.hide_from_optics(weapon)
		if rig.gadget != null:
			rig.gadget.world_layers()
	_paths_tag = ""


func _make_scope() -> void :
	var had =  scope != null
	if had:
		remove_child(scope)
		scope.queue_free()
		scope = null
	if (Gunsmith.own_optic(def.id, build) or not _scope_o.is_empty()) and player.role == Player.Role.LOCAL:
		scope = WeaponScope.new()
		scope.exclude = player.self_rids()
		if _scope_o.is_empty():
			scope.setup(def.id, weapon, _optic_sight, _relief_m)
		else:
			var carrier: Node3D = null
			if rig != null:
				var held: Node3D = rig.nodes.get("magnifier" if bool(_scope_o.get("flip", false)) else "optic")
				if held != null:
					carrier = held.get_parent() as Node3D
			scope.setup_with(_scope_o, weapon, _optic_sight, _relief_m, carrier)
		add_child(scope)
		if had:
			if _zooms.size() > 1:
				scope.set_magnification(zoom())
			if rig != null and rig.flip != null:
				scope.set_enabled(_flip_k <= FLIP_CLEAR)


func _aim_red_dots() -> void :
	var view =  (_ads_pose.basis.inverse() * Vector3.FORWARD).normalized()
	for n in weapon.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat =  mi.get_active_material(s) as ShaderMaterial
			if mat != null and mat.shader == RED_DOT:
				mat.set_shader_parameter("dot_dir", (_rest_in_weapon(mi).basis.inverse() * view).normalized())



func _build_revolver() -> void :
	for key in ["CylinderSwing", "Cylinder", "Ejector", "CylinderRelease", "SpeedloaderKnob"]:
		var n =  _find_part(key)
		if n != null:
			_rev_parts[key] = n
	_cyl = _rev_parts.get("Cylinder")
	_cases = _find_part("Cases")
	_loader = _find_part("Speedloader")
	if _loader != null:
		_loader.visible = false
	_hammer = _find_part(str(def.sidecar.mechanics.get("hammer_node", "Hammer")))
	if _hammer != null:
		_hammer_rest = _hammer.transform
	for i in int(def.sidecar.mechanics.chambers):
		var chambered =  _find_part("Round_%02d" % (i + 1))
		var loose =  _find_part("Round_New_%02d" % (i + 1))
		if chambered != null:
			_rounds.append(chambered)
			_chambers.append(CHAMBER_LIVE)
		if loose != null:
			loose.visible = false
			_rounds_new.append(loose)



	if _cases != null:
		_cases.visible = false
	_measure_chambers()
	_build_round_meshes()






func _measure_chambers() -> void :
	_chamber_angles.clear()
	if _cyl == null:
		return
	var axis =  WeaponDef.vec(def.sidecar.mechanics.cylinder_axis).normalized()


	var off_axis =  Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var u =  axis.cross(off_axis).normalized()
	var v =  axis.cross(u)
	var to_cyl =  _rest_in_weapon(_cyl).affine_inverse()
	for r in _rounds:
		var p =  to_cyl * _rest_in_weapon(r).origin
		_chamber_angles.append(atan2(p.dot(v), p.dot(u)))
	var fire: Transform3D = def.sockets.get("FirePoint", Transform3D.IDENTITY)
	var bore =  to_cyl * fire.origin
	_bore_angle = atan2(bore.dot(v), bore.dot(u))



func _chamber_at(turn_deg: float) -> int:
	var turn =  deg_to_rad(turn_deg)
	var best =  0
	var best_err =  TAU
	for i in _chamber_angles.size():
		var err =  absf(wrapf(_chamber_angles[i] + turn - _bore_angle, - PI, PI))
		if err < best_err:
			best_err = err
			best = i
	return best






func _build_round_meshes() -> void :
	for r in _rounds:
		var mi =  _first_mesh(r)
		if mi != null:
			_round_meshes.append(mi)
	if _round_meshes.is_empty():
		return
	_live_mesh = _round_meshes[0].mesh
	_spent_mesh = _live_mesh
	var src =  _live_mesh as ArrayMesh
	if src == null:
		return
	var known: Variant = _spent_cache.get(src.get_instance_id())
	if known is Array and (known as Array)[0] == src:
		_spent_mesh = (known as Array)[1]
		return
	_spent_mesh = _spent_of(src)
	_spent_cache[src.get_instance_id()] = [src, _spent_mesh]


static var _spent_cache =  {}
static var _part_paths =  {}
var _paths_tag =  ""


static func _spent_of(src: ArrayMesh) -> Mesh:
	var out =  ArrayMesh.new()
	for s in src.get_surface_count():
		var mat =  src.surface_get_material(s)
		if mat != null and str(mat.resource_name).to_lower().contains("bullet"):
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(s))
		out.surface_set_material(out.get_surface_count() - 1, mat)
	if out.get_surface_count() > 0 and out.get_surface_count() < src.get_surface_count():
		return out
	return src


func _first_mesh(n: Node3D) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n as MeshInstance3D
	for c in n.get_children():
		if c is MeshInstance3D:
			return c as MeshInstance3D
	return null


func _find_part(key: String) -> Node3D:
	var direct =  NodePath(key)
	if weapon.has_node(direct):
		return weapon.get_node(direct) as Node3D
	if _paths_tag == "":
		return _find_deep(weapon, key)
	var paths: Dictionary = _part_paths.get(_paths_tag, {})
	if paths.has(key):
		var p: NodePath = paths[key]
		if p.is_empty():
			return null
		var n =  weapon.get_node_or_null(p) as Node3D
		if n != null and n.name == key:
			return n
	var hit =  _find_deep(weapon, key)
	paths[key] = weapon.get_path_to(hit) if hit != null else NodePath()
	_part_paths[_paths_tag] = paths
	return hit


func _find_deep(under: Node, key: String) -> Node3D:
	for c in under.get_children():
		if c.name == key and c is Node3D:
			return c
		var hit =  _find_deep(c, key)
		if hit != null:
			return hit
	return null




func _rest_in_weapon(n: Node3D) -> Transform3D:
	var t =  Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != weapon:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t




func perm_for(button: int) -> String:
	return "guns" if button == 0 else ""


func reload() -> void :
	if is_inspecting():
		_cancel_clip()
	if clip != "" and not _blocks("reload"):
		_cancel_clip()
	if clip != "" or not equipped or _equip_k < 1.0 or held_down or reholding() or ammo >= int(stats.mag):
		return
	if player != null and ( not player.can_reload() or support_taken() or support_off()):
		return
	if player != null and not player.ammo_ctrl.has(self):
		player.ammo_ctrl.dry()
		return
	if _tube():
		_reload_stop = false
		if not (ammo == 0 and _play_slot("reload_port")):
			_play_slot("reload_start")
		if is_reloading():
			_eject_spent()
		return
	if xbow != null:
		if not (xbow.cocked and _play_slot("reload_bolt")):
			_play_slot("reload")
		return


	if not (ammo == 0 and _play_slot("reload_empty")):
		_play_slot("reload")
	if is_reloading():
		_eject_spent()


func action() -> String:
	if fire_mode != "":
		return fire_mode
	var a =  str(stats.get("action", ""))
	return a if a != "" else model_action()


func model_action() -> String:
	if def.is_revolver():
		return "revolver"
	var m =  str(def.sidecar.get("mechanics", {}).get("action", ""))
	if m in GunMech.NATIVE or m in GunMech.MANUAL:
		return m
	if bool(stats.get("auto", false)):
		return "auto"
	return "burst" if int(stats.get("burst", 0)) > 1 else "semi"


func feed() -> String:
	var f =  str(stats.get("feed", ""))
	if f != "" and not def.is_revolver() and not def.is_break() and xbow == null:
		return f
	if def.sidecar.get("mechanics", {}).get("feed", "") == "tube":
		return "tube"
	return "cylinder" if def.is_revolver() else "mag"


func is_auto() -> bool:
	return action() == "auto"


func _burst_count() -> int:
	if action() != "burst":
		return 1
	return maxi(2, int(stats.get("burst", 3)))


func _manual() -> bool:
	return not def.is_revolver() and not def.is_break() and xbow == null and action() in GunMech.MANUAL


func set_fire_mode(mode: String) -> bool:
	if mode != "" and not (mode in GunMech.ACTIONS):
		return false
	if mode in GunMech.MANUAL and _slot_spec("cycle", mode).is_empty():
		return false
	if mode == fire_mode:
		return true
	fire_mode = mode
	_burst_left = 0
	_play_slot("mode")
	_sound("mode")
	return true


func anim_map() -> Dictionary:
	var out =  {}
	for slot: String in GunMech.SLOTS:
		var s =  _slot_spec(slot)
		if not s.is_empty():
			out[slot] = {"clip": s.clip, "layer": str(s.get("layer", _default_layer(slot)))}
	return out


func _default_layer(role: String) -> String:
	return "over" if role in ["fire", "fire_ads", "fire_last", "dry", "idle", "mode"] else "main"


func _default_clip(slot: String, act =  "") -> String:
	match slot:
		"cycle":
			var a =  act if act != "" else action()
			return a if a in GunMech.MANUAL else ""
		"reload", "reload_empty", "reload_start", "reload_port", "reload_shell", "reload_end", "inspect", "reload_bolt":
			return slot
	return ""


func _slot_spec(slot: String, act =  "") -> Dictionary:
	var anims: Variant = stats.get("anims")
	if anims is Dictionary and (anims as Dictionary).has(slot):
		var v: Variant = (anims as Dictionary)[slot]
		if not v is Dictionary:
			return {}
		var ok: Array = []
		for c: Variant in (v as Dictionary).get("clip", []):
			if def.has_clip(str(c)):
				ok.append(str(c))
		if ok.is_empty():
			return {}
		var out: Dictionary = (v as Dictionary).duplicate()
		out.clip = str(ok[randi() % ok.size()])
		return out
	var name =  _default_clip(slot, act)
	return {"clip": name} if name != "" and def.has_clip(name) else {}


func _play_slot(slot: String) -> bool:
	var s =  _slot_spec(slot)
	if s.is_empty():
		return false
	return play_spec(s, slot)


func play_spec(s: Dictionary, role: String) -> bool:
	var c =  str(s.get("clip", ""))
	if not def.has_clip(c):
		return false
	if str(s.get("layer", _default_layer(role))) == "over":
		_play_over(c, role, s)
		return true
	_play(c)
	clip_role = role
	_clip_speed = float(s.get("speed", 1.0))
	_clip_loop = bool(s.get("loop", false))
	_clip_next = str(s.get("next", ""))
	_clip_block = s.get("block")
	if float(s.get("from", 0.0)) > 0.0:
		_seek(float(s.from))
	return true


func _play(clip_name: String) -> void :
	super._play(clip_name)
	if clip != clip_name:
		return
	clip_role = _role_of(clip_name)
	_clip_speed = 1.0
	_clip_loop = false
	_clip_next = ""
	_clip_block = null


func _role_of(name: String) -> String:
	var anims: Variant = stats.get("anims")
	if anims is Dictionary:
		for slot: String in anims:
			var v: Variant = (anims as Dictionary)[slot]
			if v is Dictionary and name in ((v as Dictionary).get("clip", []) as Array) and _default_layer(slot) == "main"\
			or (v is Dictionary and name in ((v as Dictionary).get("clip", []) as Array) and str((v as Dictionary).get("layer", "")) == "main"):
				return slot
	if name in ["pump", "bolt", "lever"]:
		return "cycle"
	if name in ["reload", "reload_empty", "reload_start", "reload_port", "reload_shell", "reload_end", "reload_bolt", "inspect"]:
		return name
	return "custom"


func _blocks(what: String) -> bool:
	if clip == "":
		return false
	if _clip_block is Array:
		return what in (_clip_block as Array)
	match clip_role:
		"cycle":
			return what in ["fire", "grip", "reload"]
		"fire", "fire_ads", "fire_last", "dry", "mode", "idle":
			return what == "fire"
	return true


func _play_over(c: String, role: String, s: Dictionary) -> void :
	if over_clip != "" and (over_clip != c or over_role != role):
		_over_done(c)
	over_clip = c
	over_role = role
	over_t = clampf(float(s.get("from", 0.0)), 0.0, def.clip_duration(c))
	_over_speed = float(s.get("speed", 1.0))
	_over_loop = bool(s.get("loop", role == "idle"))
	_over_weight = float(s.get("weight", 1.0))
	_over_next = str(s.get("next", ""))
	_over_event = 0
	var events =  _events_of(c)
	while _over_event < events.size() and float(events[_over_event].t) < over_t - 1e-06:
		_over_event += 1


func stop_over() -> bool:
	if over_clip == "":
		return false
	_over_done("")
	over_clip = ""
	over_role = ""
	return true


func _over_done(next: String) -> void :
	if over_role != "idle":
		ModArms.anim_note(self, "end", {"clip": over_clip, "next": next, "layer": "over"})


func _tick_over(dt: float) -> void :
	if over_clip == "":
		if equipped and _equip_k >= 1.0 and not held_down:
			var idle =  _slot_spec("idle")
			if not idle.is_empty() and str(idle.get("layer", "over")) == "over":
				_play_over(str(idle.clip), "idle", idle)
		return
	if clip_paused:
		return
	if not equipped and over_role == "idle":
		over_clip = ""
		return
	var c =  over_clip
	var dur =  def.clip_duration(c)
	over_t = minf(dur, over_t + dt * _handling() * _over_speed)
	var events =  _events_of(c)
	while _over_event < events.size() and float(events[_over_event].t) <= over_t + 1e-06:
		var ev: Dictionary = events[_over_event]
		_over_event += 1
		_ev_clip = c
		_on_event(ev)
		if over_clip != c:
			return
	if over_t < dur:
		return
	if _over_loop:
		over_t = 0.0
		_over_event = 0
		return
	var nxt =  _over_next
	_over_done(nxt)
	over_clip = ""
	over_role = ""
	if nxt != "" and def.has_clip(nxt):
		_play_over(nxt, "custom", {})


func _events_of(c: String) -> Array:
	var extra: Variant = stats.get("events")
	if not extra is Dictionary or not (extra as Dictionary).has(c):
		return def.clip_events(c)
	if not is_same(_event_src, extra):
		_event_cache.clear()
		_event_src = extra
	if not _event_cache.has(c):
		var list: Array = def.clip_events(c).duplicate()
		list.append_array((extra as Dictionary)[c])
		list.sort_custom( func(a: Dictionary, b: Dictionary) -> bool: return float(a.t) < float(b.t))
		_event_cache[c] = list
	return _event_cache[c]


func _tick_clip(dt: float) -> void :
	_tick_over(dt)
	if clip == "" or clip_paused:
		return
	var dur =  def.clip_duration(clip)
	clip_t = minf(dur, clip_t + dt * _handling() * _clip_speed)
	var c =  clip
	var serial =  clip_serial
	var events =  _events_of(c)
	while _next_event < events.size() and float(events[_next_event].t) <= clip_t + 1e-06:
		var ev: Dictionary = events[_next_event]
		_next_event += 1
		_ev_clip = c
		_on_event(ev)
		if clip != c or clip_serial != serial:
			return
	if clip_t < dur:
		return
	if _clip_loop:
		clip_t = 0.0
		_next_event = 0
		return
	_on_clip_end()


func _seek(t: float) -> void :
	if clip == "":
		return
	clip_t = clampf(t, 0.0, def.clip_duration(clip))
	var events =  _events_of(clip)
	_next_event = 0
	while _next_event < events.size() and float(events[_next_event].t) <= clip_t + 1e-06:
		_next_event += 1


func can_inspect() -> bool:
	return not _slot_spec("inspect").is_empty()


func _clip_weapon() -> Transform3D:
	var w =  super._clip_weapon()
	if over_clip == "" or not def.has_track(over_clip, "weapon"):
		return w
	var r: Transform3D = def.rest["weapon"]
	var o =  def.sample(over_clip, "weapon", over_t)
	if _over_weight < 1.0:
		o = r.interpolate_with(o, _over_weight)
	return w * (r.affine_inverse() * o)


func _over_hand(i: int) -> Variant:
	if over_clip == "":
		return null
	var key: String = "IK_Hand_" + WeaponDef.HAND_KEYS[i]
	if not def.has_track(over_clip, key):
		return null
	var wo =  def.sample(over_clip, "weapon", over_t)
	return [wo.affine_inverse() * def.sample(over_clip, key, over_t), _over_weight]


func _tick_equip(dt: float) -> void :
	if equipped != _eq_seen:
		_eq_seen = equipped
		if equipped:
			if _play_slot("draw"):
				_equip_k = 1.0
		elif _equip_k >= 0.99 and not _slot_spec("holster").is_empty():
			_play_slot("holster")
	var hold =  clip != "" and clip_role in ["draw", "holster"]
	super._tick_equip(dt)
	if hold:
		_equip_k = 1.0
		visible = true


func reborn() -> void :
	super.reborn()
	_burst_left = 0
	_heat = 0.0
	_fire_cd = 0.0
	_since_shot = 1.0
	_mag_vel = Vector3.ZERO
	_body_prev = Vector3.INF
	_body_seen = Vector3.ZERO
	if recoil != null:
		recoil.reset()
		recoil._since_shot = 1.0
	if carry != null:
		carry._off_k = 0.0
	if obstruction != null:
		obstruction.reset()
		obstruction._lead = Vector3.ZERO
		obstruction._shift = Vector3.ZERO
	if _muzzle != null:
		_muzzle._last_pos = Vector3.INF
		_muzzle._vel = Vector3.ZERO


func restock() -> void :
	if is_reloading():
		clip = ""
	if def.is_revolver():
		for i in _chambers.size():
			_chambers[i] = CHAMBER_LIVE
		_refresh_rounds()
		_sync_ammo()
	else:
		ammo = int(stats.mag)
		_break_fill(ammo)
	if xbow != null:
		xbow.set_state(true, true)


func _take(n: int) -> int:
	if n <= 0:
		return 0
	if player == null or not is_instance_valid(player):
		return n
	return player.ammo_ctrl.take(self, n)


func reserve() -> int:
	if player == null or not is_instance_valid(player):
		return -1
	return player.ammo_ctrl.left(self)


func set_ammo(n: int) -> void :
	if def.is_revolver():
		if _tube():
			_fill_from_bore(n)
		else:
			for i in _chambers.size():
				_chambers[i] = CHAMBER_LIVE if i < n else CHAMBER_SPENT
		_refresh_rounds()
		_sync_ammo()
	else:
		ammo = clampi(n, 0, int(stats.mag))
		_break_fill(ammo)
	if xbow != null:
		xbow.set_state(ammo > 0 or xbow.cocked, ammo > 0)


func is_reloading() -> bool:
	return clip != "" and clip_role.begins_with("reload")


func support_taken() -> bool:
	return player != null and (player.haul.active() or player.pickup.active() or player.reach.active() or player.toss.holding())


func support_off() -> bool:
	return player != null and (player._slide_hand_k > SUPPORT_OFF or motion.free_left > SUPPORT_OFF)


func is_inspecting() -> bool:
	return clip != "" and clip_role == "inspect"


func inspect() -> void :
	if clip != "" and not _blocks("reload"):
		_cancel_clip()
	if clip != "" or _cut_k > 0.0 or not equipped or _equip_k < 1.0 or held_down or reholding() or ads or not can_inspect():
		return
	if player != null and player.is_sprinting():
		return
	_play_slot("inspect")


func toggle_equip() -> void :
	cancel_inspect()
	super.toggle_equip()


func put_away() -> void :
	trigger = false
	ads = false
	if equipped:
		_cancel_clip()
		toggle_equip()


func _handling() -> float:
	return super._handling() * _handling_mul * ((_reload_mul * player.feel("reload")) if is_reloading() and player != null else 1.0)


func has_gadget() -> bool:
	return rig != null and rig.gadget != null


func set_gadget(on: bool, click =  true) -> void :
	if not has_gadget():
		return
	gadget_on = on
	rig.gadget.set_on(on, click)


func can_zoom() -> bool:
	return _zooms.size() > 1 and scope != null


func has_magnifier() -> bool:
	return rig != null and rig.flip != null


func set_magnifier(on: bool, click =  true) -> void :
	if not has_magnifier() or on == mag_on:
		return
	mag_on = on
	if click:
		Sfx.play_at(self, HeadLamp.CLICK, -10.0, "handling", 0.8)


func zoom() -> float:
	return float(_zooms[_zoom_i]) if not _zooms.is_empty() else 1.0


func set_zoom(mag: float) -> bool:
	if _zooms.size() < 2:
		return false
	var best =  0
	for i in _zooms.size():
		if absf(float(_zooms[i]) - mag) < absf(float(_zooms[best]) - mag):
			best = i
	_zoom_i = best
	stats["scope_sensitivity"] = Gunsmith.zoom_sensitivity(zoom())
	if scope != null:
		scope.set_magnification(zoom())
	if rig != null:
		rig.set_zoom_k(float(best) / float(_zooms.size() - 1))
	return true


func zoom_step(dir: int) -> bool:
	if not can_zoom() or not ads or _ads_k < 0.5:
		return false
	var next =  clampi(_zoom_i + dir, 0, _zooms.size() - 1)
	if next == _zoom_i:
		return true
	_zoom_i = next
	var mag =  float(_zooms[_zoom_i])
	scope.set_magnification(mag)
	stats["scope_sensitivity"] = Gunsmith.zoom_sensitivity(mag)
	rig.set_zoom_k(float(_zoom_i) / float(_zooms.size() - 1))
	Sfx.play_at(self, HeadLamp.CLICK, -14.0, "handling")
	return true


func _tube() -> bool:
	return feed() == "tube"


func launcher() -> bool:
	return stats.has("grenade_speed") or stats.has("bolt_speed")


func projectile_speed() -> float:
	return float(stats.get("bolt_speed", stats.get("grenade_speed", 100.0)))


func launch_round(origin: Vector3, muzzle: Vector3, dir: Vector3, authority: bool, view_t =  -1.0, peer =  0) -> void :
	if stats.has("bolt_speed"):
		CrossbowBolt.launch(self, origin, muzzle, dir * projectile_speed(), player, player.self_rids(), stats, 
			authority, view_t, peer)
		return
	LauncherGrenade.launch(self, origin, muzzle, dir * projectile_speed(), player, player.self_rids(), stats, 
		def.id, authority)


func _on_clip_end() -> void :
	if _tube() and clip_role in ["reload_port", "reload_start", "reload_shell"]:
		if player.role == Player.Role.PUPPET:
			return
		if ammo < int(stats.mag) and not _reload_stop and player.ammo_ctrl.has(self) and _play_slot("reload_shell"):
			return
		if _play_slot("reload_end"):
			return
	var nxt =  _clip_next
	var then_cycle =  _cycle_after and clip_role in ["fire", "fire_ads", "fire_last"]
	if clip_role == "holster":
		_equip_k = 0.0
	super._on_clip_end()
	clip_role = ""
	_cycle_after = false
	if then_cycle and player.role != Player.Role.PUPPET and _play_slot("cycle"):
		_cycle_eject()
		return
	if nxt != "" and def.has_clip(nxt):
		_play(nxt)


func play_remote(clip_name: String) -> void :
	if clip_name == clip and clip_t < 0.2:
		return
	super.play_remote(clip_name)
	if clip != clip_name:
		return
	var anims: Variant = stats.get("anims")
	if anims is Dictionary and (anims as Dictionary).get(clip_role) is Dictionary:
		var s: Dictionary = (anims as Dictionary)[clip_role]
		_clip_speed = float(s.get("speed", 1.0))
		_clip_loop = bool(s.get("loop", false))
		_clip_block = s.get("block")


func hud_text() -> String:
	var spare =  reserve()
	return "%s  %d / %s" % [Loadout.display_name(def.id), ammo, "∞" if spare < 0 else str(spare)]



func shows_crosshair() -> bool:
	return aim_ready() and not (ads and obstruction.ads_fits)


func aim_ready() -> bool:
	return aim_valid and not is_reloading() and not is_inspecting() and _cut_k <= 0.0 and _equip_k >= 1.0


func burst_kick() -> Vector2:
	return shot_kick if _since_shot < float(stats.rof) * 1.5 else Vector2.ZERO


func ads_fits_at(eye: Vector3, view_pitch: float, yaw: float, roll: float) -> bool:
	var hold =  Transform3D(Basis.from_euler(Vector3(hold_pitch(view_pitch), yaw, 0.0)) * Basis(Vector3.BACK, roll), eye)
	return obstruction.fits(get_world_3d().direct_space_state, player.self_rids(), hold, _ads_pose)


func wall_slack() -> float:
	return WeaponObstruction.ANGLE_MAX if obstruction.recent() else 0.0



func hold_pitch(view_pitch: float) -> float:
	var base =  super.hold_pitch(view_pitch)
	if _present_k <= 0.0:
		return base
	var raised =  maxf(base, minf(base + deg_to_rad(reload_raise_deg), RAISE_CEIL))
	return lerpf(base, raised, _present_k)




func look_sensitivity() -> float:
	var sens =  float(stats.get("scope_sensitivity", 1.0))
	if stats.has("mag_sensitivity"):
		sens = lerpf(float(stats.mag_sensitivity), 1.0, smoothstep(0.0, 1.0, _flip_k))
	return lerpf(1.0, sens, smoothstep(0.0, 1.0, _ads_k))



func ads_fov(hip_fov: float) -> float:
	var fov =  float(stats.ads_fov)
	if stats.has("mag_fov"):
		fov = lerpf(float(stats.mag_fov), float(stats.get("dot_fov", fov)), smoothstep(0.0, 1.0, _flip_k))
	var zoom =  tan(deg_to_rad(fov) * 0.5) / tan(deg_to_rad(REFERENCE_FOV) * 0.5)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(hip_fov) * 0.5) * zoom))




func update(dt: float, eye: Vector3, view_pitch: float, yaw: float, body: Transform3D) -> void :
	if def == null:
		return
	if not _fit_tried:
		_fit_to_mount()
	dt = minf(dt, 1.0 / 30.0)
	lite_used = false
	if lite and _lite_ready(dt):
		_lite_pose(dt, view_pitch, yaw, eye)
		return
	_tick_equip(dt)
	if rig.gadget != null:
		rig.gadget.set_shown(visible and equipped and _equip_k >= GADGET_SHOW and not held_down)
	if rig.flip != null:
		var flip_was =  _flip_k
		_flip_k = move_toward(_flip_k, 0.0 if mag_on else 1.0, dt * FLIP_RATE)
		if _flip_k != flip_was:
			rig.set_flip(_flip_k)
			if scope != null:
				scope.set_enabled(_flip_k <= FLIP_CLEAR)
	if rig.fold != null:
		var fold_to =  1.0 if player != null and player.is_sprinting() and not _blocks("grip") and _grip_k < 0.5 else 0.0
		var was =  _fold_k
		_fold_k = move_toward(_fold_k, fold_to, dt * FOLD_RATE)
		if _fold_k != was:
			rig.set_fold(_fold_k)
	if rig.has_grip:
		var grip_to =  1.0 if not _blocks("grip") and _cut_k <= 0.0 and _equip_k >= 1.0 and _fold_k <= 0.0 and not (rig.fold != null and player != null and player.is_sprinting()) else 0.0
		_grip_k = move_toward(_grip_k, grip_to, dt * GRIP_RATE)
		_hand_offset[1] = Transform3D.IDENTITY.interpolate_with(_grip_offset, smoothstep(0.0, 1.0, _grip_k)) * _left_shift
	else:
		_hand_offset[1] = _left_shift
	_ads_k = move_toward(_ads_k, 1.0 if (ads and equipped and not _blocks("ads") and obstruction.ads_fits) else 0.0, 
		dt * _handling() * player.feel("ads") / float(stats.get("ads_time", ADS_TIME)))

	if is_reloading() and player != null and ( not player.can_reload() or support_taken()):
		_cancel_clip()
	if is_inspecting() and (trigger or ads or player.is_sprinting()):
		_cancel_clip()
	_tick_clip(dt)
	recoil.update(dt, player)
	if is_reloading() and reload_present:

		var dur =  def.clip_duration(clip)
		_present_k = smoothstep(0.0, PRESENT_IN, clip_t) * smoothstep(0.0, PRESENT_OUT, dur - clip_t)
	else:

		_present_k = move_toward(_present_k, 0.0, dt / PRESENT_OUT)

	var e =  smoothstep(0.0, 1.0, _equip_k)
	var a =  smoothstep(0.0, 1.0, _ads_k)

	ik.arm_weight = 1.0 if carry != null else e
	ik.twist_weight = e if def.sidecar.hold.two_handed else 0.0
	var body_kick =  recoil.torso()
	ik.recoil_lean = body_kick.x * e
	ik.recoil_twist = body_kick.y * e


	var punch =  recoil.view_punch()
	if player.camera != null:
		player.camera.fov = lerpf(GameSettings.view_fov(), ads_fov(GameSettings.view_fov()), a)
		player.camera.global_basis = Basis.from_euler(Vector3(view_pitch, yaw, 0.0)) * punch
	var own =  player.role == Player.Role.LOCAL
	if not visible:
		aim_valid = false
		_rigid_ok = false
		obstruction.reset()
		_aim_slide = Vector3.ZERO
		if scope != null:
			scope.update(0.0, global_transform, player.camera)
		return
	if pose_mode == Pose.RIGID and _rigid_ok and not trigger and _burst_left <= 0 and _equip_k >= 1.0\
	and _rehold_k >= 1.0 and not player.shows_aim():
		_lite_t = 0.0
		_rigid_pose(dt, view_pitch, yaw, eye, punch)
		return

	var hold_p =  _clear_body(dt, hold_pitch(view_pitch), yaw, eye)
	var hold =  Transform3D(Basis.from_euler(Vector3(hold_p, yaw, 0.0)) * punch
		* Basis(Vector3.BACK, player.lean.roll()), eye)

	var hip: Transform3D = def.rest["weapon"]
	var w_clip =  _clip_weapon()
	if clip_role == "cycle" and action() != "bolt" and clip != "" and a > 0.0:
		w_clip = hip.interpolate_with(w_clip, lerpf(1.0, PUMP_ADS_MOTION, a))
	elif clip_role == "cycle" and clip != "" and a > 0.0:
		w_clip = hip.interpolate_with(w_clip, lerpf(1.0, BOLT_ADS_MOTION, a))
	var base =  hip.interpolate_with(_ads_pose, a)

	var w_fp =  base * hip.affine_inverse() * w_clip
	w_fp.origin += (stats.get("hold_offset", Vector3.ZERO) as Vector3) * (1.0 - a)
	var hip_rot: Variant = hold_value("hip_rot", null)
	if hip_rot is Vector3 and a < 1.0:
		var hr =  Basis.from_euler((hip_rot as Vector3) * deg_to_rad(1.0) * (1.0 - a))
		var hp =  w_fp * _grip_local[0].origin
		w_fp = Transform3D(hr, hp - hr * hp) * w_fp
	if carry == null:
		w_fp = _holster_drop(e) * w_fp


	var grip_fp =  w_fp * _grip_local[0].origin
	var pre_kick =  w_fp
	var kick =  recoil.gun_offset(grip_fp + w_fp.basis.orthonormalized().z * float(recoil.p.pivot_back))
	w_fp = kick * w_fp
	if _present_k > 0.0:
		w_fp.origin += reload_offset * _present_k
	if _present_k > 0.0 and reload_roll_deg != 0.0:



		var pivot =  w_fp * _grip_local[0].origin
		var roll =  Basis((w_fp.basis * Vector3.FORWARD).normalized(), deg_to_rad(reload_roll_deg) * _present_k)
		w_fp = Transform3D(roll, pivot - roll * pivot) * w_fp


	w_fp = motion.update(dt, player, view_pitch, yaw, _ads_k, _blocks("move") or _equip_k < 1.0, 
		trigger and equipped, w_fp * _grip_local[0].origin) * w_fp
	if motion.free_left > 0.0:
		ik.arm_weights[1] *= 1.0 - motion.free_left
		ik.twist_weight *= 1.0 - motion.free_left
		w_fp.origin += _sprint_pump(dt, hold, body) * motion.free_left
	else:
		_pump_live = false
	ik.arm_weights[1] *= clampf(float(hold_value("left_weight", 1.0)), 0.0, 1.0)
	ik.twist_weight *= clampf(float(hold_value("twist", 1.0)), 0.0, 2.0)
	w_fp = _avoid_walls(dt, hold, w_fp, view_pitch) * w_fp
	if _clear_push > 0.0:
		w_fp.origin += hold.basis.inverse() * _push_world(yaw)
	_aim_slide = hold.basis * obstruction.aim_slide

	_place_hands(dt, hold, body, w_fp)
	w_fp.origin += _relief

	var g =  hold * w_fp
	if carry != null and _equip_k < 1.0:

		g = carry.pose(_equip_k, carry.frame(player.avatar), g, ik, def.sidecar.hold.two_handed)
	g = _rehold(dt, g)
	_own_grip()
	global_transform = g
	_in_hold = hold.affine_inverse() * g
	_in_hold.origin -= hold.basis.inverse() * _push_world(yaw)
	_in_hold_ok = true
	follow_loose_hand()


	_unkick = g * (pre_kick.affine_inverse() * kick.affine_inverse() * pre_kick) * g.affine_inverse()
	if not own:
		_keep_rigid(hold)
	if scope != null:
		scope.update(_ads_k if own else 0.0, g, player.camera, ads_fov(GameSettings.view_fov()))

	if pose_mode == Pose.FULL:
		_pose_parts(dt, w_clip)
	else:
		_parts_unseen()


	_tick_fire(dt)
	if player.shows_aim():
		_update_aim_point()
	else:
		aim_valid = false
	if _muzzle != null:
		_muzzle.tick(dt)
	_tick_heat(dt)


func _from_hand() -> float:
	if carry == null or not carry.handed():
		return 0.0
	return 1.0 - smoothstep(carry.reach, minf(carry.reach + FROM_HAND_EASE, 1.0), _equip_k)


func _rehand() -> void :
	if carry != null and carry.hand_off.is_valid() and _equip_k <= carry.reach:
		global_transform = carry.hand_off.call()


func _lite_ready(dt: float) -> bool:
	_lite_t += dt
	if not _rigid_ok or _lite_t >= LITE_REFRESH or not visible or not equipped or _eq_seen != equipped or _equip_k < 1.0:
		return false
	if held_down or _rehold_k < 1.0 or clip != "" or over_clip != "" or _present_k > 0.0 or _cut_k > 0.0:
		return false
	if trigger or _burst_left > 0 or player.shows_aim():
		return false
	if _grip_k not in [0.0, 1.0] or _fold_k not in [0.0, 1.0] or _flip_k not in [0.0, 1.0] or motion.free_left > 0.0:
		return false
	var sk =  motion.sprint_k
	return sk == 0.0 and not player.is_sprinting() or sk > 0.99 and player.is_sprinting()


func _lite_pose(dt: float, view_pitch: float, yaw: float, eye: Vector3) -> void :
	lite_used = true
	recoil.update(dt, player)
	_ads_k = move_toward(_ads_k, 1.0 if (ads and equipped and not _blocks("ads") and obstruction.ads_fits) else 0.0, 
		dt * _handling() * player.feel("ads") / float(stats.get("ads_time", ADS_TIME)))
	_tick_over(dt)
	motion._last_yaw = yaw
	motion._last_pitch = view_pitch
	_rigid_pose(dt, view_pitch, yaw, eye, recoil.view_punch())


func _keep_rigid(hold: Transform3D) -> void :
	if ik == null:
		return
	_lite_t = 0.0
	var inv =  hold.affine_inverse()
	for i in range(2):
		_sock_rel[i] = inv * ik.hand_sockets[i]
		_pole_rel[i] = inv.basis * ik.pole_dirs[i]
	_ik_keep[0] = ik.arm_weight
	_ik_keep[1] = ik.arm_weights[0]
	_ik_keep[2] = ik.arm_weights[1]
	_ik_keep[3] = ik.twist_weight
	_rigid_ok = true


func _rigid_pose(dt: float, view_pitch: float, yaw: float, eye: Vector3, punch: Basis) -> void :
	var pitch =  hold_pitch(view_pitch)
	var hold_p =  minf(pitch + _clear_lift, maxf(pitch, 0.0))
	var hold =  Transform3D(Basis.from_euler(Vector3(hold_p, yaw, 0.0)) * punch
		* Basis(Vector3.BACK, player.lean.roll()), eye)
	var g =  hold * _in_hold
	g.origin += _push_world(yaw)
	global_transform = g
	if ik != null:
		for i in range(2):
			ik.hand_sockets[i] = hold * _sock_rel[i]
			ik.pole_dirs[i] = hold.basis * _pole_rel[i]
		ik.arm_weight = _ik_keep[0]
		ik.arm_weights[0] = _ik_keep[1]
		ik.arm_weights[1] = _ik_keep[2]
		ik.twist_weight = _ik_keep[3]
	_parts_unseen()
	aim_valid = false
	_tick_fire(dt)
	if _muzzle != null:
		_muzzle.tick(dt)
	_tick_heat(dt)


func _parts_unseen() -> void :
	_body_prev = Vector3.INF
	if _mag != null:
		_mag_prev = _mag.global_transform
		_mag_vel = Vector3.ZERO
	if _loader != null:
		_loader_prev = _loader.global_transform
		_loader_vel = Vector3.ZERO


func _sprint_pump(dt: float, hold: Transform3D, body: Transform3D) -> Vector3:
	var hand: Vector3 = body.affine_inverse() * ik.animated_socket(0).origin
	if not _pump_live:
		_pump_mean = hand
		_pump_live = true
	_pump_mean = _pump_mean.lerp(hand, 1.0 - exp( - SPRINT_PUMP_MEAN * dt))
	return hold.basis.inverse() * (body.basis * (hand - _pump_mean)) * SPRINT_PUMP


func _avoid_walls(dt: float, hold: Transform3D, w_fp: Transform3D, view_pitch: float) -> Transform3D:
	if not bool(hold_value("wall", true)):
		obstruction.reset()
		obstruction.ads_fits = true
		return Transform3D.IDENTITY
	var ex =  player.self_rids()
	var held =  player.grab.prop if player.grab != null else null
	if held != null and is_instance_valid(held.body):
		ex.append(held.body.get_rid())
	return obstruction.update(dt, get_world_3d().direct_space_state, ex, hold, w_fp, _relief, 
		_ads_pose, _ads_k, ads and equipped, view_pitch, player.velocity)


func _clear_body(dt: float, pitch: float, yaw: float, eye: Vector3) -> float:
	var want =  0.0
	var push =  0.0
	if player.slide_hold() and _in_hold_ok and pitch < 0.0 and player.avatar != null:
		if _hits_body(pitch, yaw, eye, 0.0):
			var lo =  pitch
			var hi =  0.0
			if _hits_body(pitch, yaw, eye, CLEAR_PUSH_MAX):
				for i in CLEAR_STEPS:
					var mid =  (lo + hi) * 0.5
					if _hits_body(mid, yaw, eye, CLEAR_PUSH_MAX):
						lo = mid
					else:
						hi = mid
			else:
				hi = pitch
			want = hi - pitch
			var plo =  0.0
			var phi =  CLEAR_PUSH_MAX
			if _hits_body(hi, yaw, eye, 0.0):
				for i in CLEAR_STEPS:
					var mid =  (plo + phi) * 0.5
					if _hits_body(hi, yaw, eye, mid):
						plo = mid
					else:
						phi = mid
				push = phi
	var k =  1.0 - exp( - CLEAR_RELEASE * dt)
	var up =  1.0 - exp( - CLEAR_RISE * dt)
	_clear_lift = _clear_toward(_clear_lift, want, k, up, CLEAR_LIFT_SPEED * dt)
	_clear_push = _clear_toward(_clear_push, push, k, up, CLEAR_PUSH_SPEED * dt)
	if _clear_lift < 0.0005:
		_clear_lift = 0.0
	if _clear_push < 0.0005:
		_clear_push = 0.0
	return minf(pitch + _clear_lift, maxf(pitch, 0.0))


static func _clear_toward(now: float, want: float, down: float, up: float, cap: float) -> float:
	if want > now:
		return now + minf((want - now) * up, cap)
	return now + (want - now) * down


func _push_world(yaw: float) -> Vector3:
	return Vector3( - sin(yaw), 0.0, - cos(yaw)) * _clear_push


func _hits_body(pitch: float, yaw: float, eye: Vector3, push: float) -> bool:
	if _clear_seg.is_empty():
		_clear_seg = _gun_points()
	var pts: PackedVector3Array = _clear_seg[0]
	if pts.is_empty():
		return false
	var gx =  Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), eye) * _in_hold
	gx.origin += Vector3( - sin(yaw), 0.0, - cos(yaw)) * push
	var ctr: Vector3 = gx * (_clear_seg[1] as Vector3)
	var reach =  float(_clear_seg[2])
	var rd =  player.ragdoll
	var world =  PackedVector3Array()
	for part in CLEAR_PARTS:
		if rd != null and rd.bodies.has(part) and not rd.is_attached(part):
			continue
		var mi =  player.avatar.part(part)
		if mi == null or not mi.visible:
			continue
		var bb =  mi.get_aabb().grow(CLEAR_MARGIN)
		var xf =  mi.global_transform
		if (xf * bb.get_center()).distance_to(ctr) > reach + bb.size.length() * 0.5:
			continue
		if world.is_empty():
			world.resize(pts.size())
			for i in pts.size():
				world[i] = gx * pts[i]
		var inv =  xf.affine_inverse()
		for q in world:
			if bb.has_point(inv * q):
				return true
	return false


func _gun_points() -> Array:
	var pts =  PackedVector3Array()
	var to_local =  global_transform.affine_inverse()
	var box =  AABB()
	var first =  true
	for n in find_children("*", "MeshInstance3D", true, false):
		var m =  n as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var bb =  m.get_aabb()
		if maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) < CLEAR_PART_MIN or pts.size() >= CLEAR_POINTS_MAX:
			continue
		var xf =  to_local * m.global_transform
		for c in 8:
			var p =  xf * bb.get_endpoint(c)
			pts.append(p)
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
		pts.append(xf * bb.get_center())
	if first:
		return [pts, Vector3.ZERO, 0.0]
	return [pts, box.get_center(), box.size.length() * 0.5]


func tick_offscreen(dt: float) -> void :
	if def == null or clip == "":
		return
	if _mag != null:
		_mag_prev = _mag.global_transform
		_mag_vel = Vector3.ZERO
	if _loader != null:
		_loader_prev = _loader.global_transform
		_loader_vel = Vector3.ZERO
	_tick_clip(dt)
	if _muzzle != null:
		_muzzle.tick(dt)



func _rest_hand(i: int) -> Transform3D:
	return _grip_local[i]


func _relief_scale() -> float:
	return lerpf(1.0, float(stats.get("ads_relief", 1.0)), smoothstep(0.0, 1.0, _ads_k))


func _posture_ads() -> float:
	return smoothstep(0.0, 1.0, _ads_k)


func stow_now() -> void :
	super.stow_now()
	_rigid_ok = false
	if rig != null and rig.gadget != null:
		rig.gadget.set_shown(false)
	_ads_k = 0.0
	_present_k = 0.0
	obstruction.reset()
	_aim_slide = Vector3.ZERO
	if _muzzle != null:
		_muzzle.stop()
	if scope != null:
		scope.update(0.0, global_transform, player.camera)


func _held_pose() -> void :
	_rigid_ok = false
	if rig.gadget != null:
		rig.gadget.set_shown(false)
	_ads_k = 0.0
	_present_k = 0.0
	obstruction.reset()
	_aim_slide = Vector3.ZERO
	if _muzzle != null:
		_muzzle.stop()
	_pose_parts(0.0, Transform3D.IDENTITY)
	if scope != null:
		scope.update(0.0, global_transform, player.camera)


func _rehold_time() -> float:
	return carry.draw_time * (1.0 - carry.reach) if carry != null else EQUIP_TIME


func _rehold_support() -> float:
	return (carry.support - carry.reach) / (1.0 - carry.reach) if carry != null else 0.5


func update_stowed() -> void :
	if rig.gadget != null:
		rig.gadget.set_shown(false)
	obstruction.reset()
	_aim_slide = Vector3.ZERO
	if _muzzle != null:
		_muzzle.stop()
	if carry == null:
		super.update_stowed()
		return
	visible = true
	aim_valid = false


	set_carried(true)
	global_transform = carry.mount(carry.frame(player.avatar))




	if not _snapped and not carry.handed():
		_snapped = carry.snap_to_body(self, player.avatar)
		if _snapped:
			global_transform = carry.mount(carry.frame(player.avatar))
	_follow_body(carry)
	_pose_parts(0.0, Transform3D.IDENTITY)
	if scope != null:
		scope.update(0.0, global_transform, player.camera)








func _fit_to_mount() -> void :
	_fit_tried = true
	if carry == null or _snapped:
		return
	var shown =  visible
	visible = true
	set_carried(true)
	global_transform = carry.body_mount(carry.frame(player.avatar))
	_snapped = carry.snap_to_body(self, player.avatar)
	set_carried(false)
	visible = shown




func snapped() -> bool:
	return _snapped


func _draw_time() -> float:
	return float(motion.h.get("draw_time", carry.draw_time if carry != null else EQUIP_TIME))


func _holster_time() -> float:
	return float(motion.h.get("holster_time", carry.holster_time if carry != null else EQUIP_TIME))


func _carried() -> bool:
	return carry != null


func _grab_k() -> float:
	return carry.reach if carry != null else -1.0


func _poses_own_parts() -> bool:
	return true


func _pose_parts(dt: float, w_clip: Transform3D) -> void :
	_pose_model_parts(dt, w_clip)
	for key: String in _free:
		var fn: Node3D = _free[key]
		if clip != "" and def._channel(clip, key + ".state").size() > 0:
			_pose_part(fn, key, "weapon", "weapon", w_clip)
		else:
			fn.visible = true
			fn.transform = _part_now(key)
	_pose_belt(dt)
	if over_clip == "":
		return
	for key: String in _parts_by_key:
		if def.has_track(over_clip, key):
			var pn: Node3D = _parts_by_key[key]
			var o =  def.sample(over_clip, key, over_t)
			pn.transform = pn.transform.interpolate_with(o, _over_weight) if _over_weight < 1.0 else o


func _pose_belt(dt: float) -> void :
	if _belt.is_empty():
		return
	var fresh =  clip != "" and def.channel_state(clip, "Magazine_New.state", clip_t, "hidden") == "hand_L"
	var shown =  _belt.size() if fresh else ammo
	var k =  smoothstep(0.0, 1.0, 1.0 - _belt_feed / BELT_FEED_TIME)
	var slide =  clip == "" and k < 1.0
	_belt_feed = maxf(0.0, _belt_feed - dt)
	for i in _belt.size():
		var link =  _belt[i]
		link.visible = i < shown
		if slide and i + 1 < _belt.size():
			var from: Transform3D = def.rest.get(_belt_keys[i + 1], link.transform)
			var to: Transform3D = def.rest.get(_belt_keys[i], link.transform)
			link.transform = from.interpolate_with(to, k)


func _pose_model_parts(dt: float, w_clip: Transform3D) -> void :
	if dt > 0.0 and player != null:
		var at =  player.global_position
		_body_seen = (at - _body_prev) / dt if _body_prev != Vector3.INF else Vector3.ZERO
		_body_prev = at
	if def.is_revolver():
		_pose_revolver(dt, w_clip)
		return
	_show_mag_load()
	if clip == "":
		if _mag != null:
			_mag.transform = def.rest["Magazine"]
			_mag.visible = true
		if _mag_new != null:
			_mag_new.visible = false
		if _shell != null:
			_shell.visible = false
		if _shell2 != null:
			_shell2.visible = false
	else:
		_pose_part(_mag, "Magazine", "weapon", "weapon", w_clip)
		_pose_part(_mag_new, "Magazine_New", "hidden", "weapon", w_clip)
		_pose_part(_shell, "Shell", "hidden", "weapon", w_clip)
		_pose_part(_shell2, "Shell_2", "hidden", "weapon", w_clip)
	if _cut_k > 0.0 and _cut_clip != "":
		_ease_cut_parts()
	if _barrels != null:
		_barrels.transform = _part_now("Barrels")
	if _lever != null:
		_lever.transform = _part_now("Lever")
	if xbow != null:
		_pose_crossbow(dt, w_clip)
	if _pump != null:
		_pump.transform = _part_now("Pump")
	if _handle != null:
		_handle.transform = _part_now("ChargingHandle")
	if _shroud != null:
		_shroud.transform = _part_now("Shroud")

	if _bolt != null:
		var bolt =  _part_now(_bolt_key)


		var mech: Dictionary = def.sidecar.get("mechanics", {})
		var locked_open =  bool(mech.get("bolt_locks_open_on_empty", false)) and ammo == 0 and (clip == "" or is_inspecting())
		var k =  0.0
		if _bolt_cycle > 0.0:

			var u =  1.0 - _bolt_cycle / BOLT_CYCLE_TIME
			k = u / 0.3 if u < 0.3 else (1.0 if locked_open else 1.0 - (u - 0.3) / 0.7)
		elif locked_open:
			k = 1.0 - _cut_w()
		if k > 0.0:
			bolt.origin += WeaponDef.vec(mech.get("bolt_axis", [0, 0, 1])) * float(mech.get("bolt_travel_m", 0.0)) * k
		_bolt.transform = bolt
		_bolt_cycle = maxf(0.0, _bolt_cycle - dt)

	if _mag != null and dt > 0.0:
		var now =  _mag.global_transform
		_mag_vel = (now.origin - _mag_prev.origin) / dt
		_mag_prev = now


func _part_now(key: String) -> Transform3D:
	var now =  def.sample(clip, key, clip_t)
	if _cut_k <= 0.0 or _cut_clip == "":
		return now
	return now.interpolate_with(def.sample(_cut_clip, key, _cut_t), _cut_w())


func _ease_cut_parts() -> void :
	var parts: Array = [[_mag, "Magazine", "weapon"], [_mag_new, "Magazine_New", "hidden"], [_shell, "Shell", "hidden"], [_shell2, "Shell_2", "hidden"]]
	var now: Array = []
	for e: Array in parts:
		var n: Node3D = e[0]
		now.append([n.global_transform, n.visible] if n != null else [Transform3D.IDENTITY, false])
	var keep_clip =  clip
	var keep_t =  clip_t
	clip = _cut_clip
	clip_t = _cut_t
	var w_cut =  def.sample(clip, "weapon", clip_t)
	var cut: Array = []
	for e: Array in parts:
		var n: Node3D = e[0]
		_pose_part(n, e[1], e[2], "weapon", w_cut)
		cut.append([n.global_transform, n.visible] if n != null else [Transform3D.IDENTITY, false])
	clip = keep_clip
	clip_t = keep_t
	var w =  _cut_w()
	var used =  {}
	for i in parts.size():
		var n: Node3D = parts[i][0]
		if n == null or not bool(now[i][1]) or bool(cut[i][1]):
			continue
		for j in parts.size():
			if j != i and parts[j][0] != null and bool(cut[j][1]) and not bool(now[j][1]) and not used.has(j):
				used[j] = i
				break
	for i in parts.size():
		var n: Node3D = parts[i][0]
		if n == null:
			continue
		var now_g: Transform3D = now[i][0]
		var cut_g: Transform3D = cut[i][0]
		if used.has(i):
			n.visible = true
			n.global_transform = cut_g.interpolate_with(now[int(used[i])][0], 1.0 - w)
		elif used.values().has(i):
			n.visible = false
		elif bool(now[i][1]) and bool(cut[i][1]):
			n.visible = true
			n.global_transform = cut_g.interpolate_with(now_g, 1.0 - w)
		elif bool(cut[i][1]):
			n.visible = true
			n.global_transform = cut_g
		else:
			n.visible = bool(now[i][1])
			n.global_transform = now_g


func _show_mag_load() -> void :
	if _mag_load.is_empty() and _mag_empty == null:
		return
	var loaded =  1 if ammo > 0 else 0
	if loaded == _mag_loaded:
		return
	_mag_loaded = loaded
	if rig != null and rig.mag_swap:
		return
	for r in _mag_load:
		r.visible = loaded == 1
	if _mag_empty != null:
		_mag_empty.visible = loaded == 0


func _pose_crossbow(dt: float, w_clip: Transform3D) -> void :
	if clip == "" or not def.sidecar.clips.get(clip, {}).get("channels", {}).has("Arrow.state"):
		if _arrow != null:
			_arrow.transform = def.rest.get("Arrow", Transform3D.IDENTITY)
			_arrow.visible = xbow.loaded
		xbow.pose(dt, null)
		return
	_pose_part(_arrow, "Arrow", "hidden", "weapon", w_clip)
	xbow.pose(dt, def.sample(clip, "StringNock", clip_t).origin)





func _pose_revolver(dt: float, w_clip: Transform3D) -> void :
	var m: Dictionary = def.sidecar.mechanics
	_cyl_turn = move_toward(_cyl_turn, _cyl_target, CYL_INDEX_RATE * dt)
	for key: String in _rev_parts:
		(_rev_parts[key] as Node3D).transform = _part_now(key)
	if _cyl != null and not is_zero_approx(_cyl_turn):
		var axis =  WeaponDef.vec(m.cylinder_axis).normalized()
		_cyl.transform *= Transform3D(Basis(axis, deg_to_rad(_cyl_turn)), Vector3.ZERO)
	if _hammer != null:
		var k =  0.0
		if _hammer_cycle > 0.0:
			var u =  1.0 - _hammer_cycle / HAMMER_CYCLE_TIME
			k = u / HAMMER_RISE if u < HAMMER_RISE else 1.0 - (u - HAMMER_RISE) / (1.0 - HAMMER_RISE)
			_hammer_cycle = maxf(0.0, _hammer_cycle - dt)


		var turn =  Basis(WeaponDef.vec(m.hammer_axis).normalized(), 
			deg_to_rad(k * float(m.hammer_cock_deg)))
		var pin =  _hammer_rest.origin
		_hammer.transform = Transform3D(turn, pin - turn * pin) * _hammer_rest





	var on_star =  def.channel_state(clip, "Cases.state", clip_t, "hidden") == "weapon"
	var push =  Vector3.ZERO
	if on_star:
		var ej_rest: Transform3D = def.rest.get("Ejector", Transform3D.IDENTITY)
		push = def.sample(clip, "Ejector", clip_t).origin - ej_rest.origin
	for i in _rounds.size():
		var round_key =  "Round_%02d" % (i + 1)
		var seated =  def.channel_state(clip, round_key + ".state", clip_t, "weapon") == "weapon"
		_rounds[i].visible = _chambers[i] != CHAMBER_EMPTY and (seated or on_star)
		if not _rounds[i].visible:
			continue
		var seat: Transform3D = def.rest.get(round_key, Transform3D.IDENTITY)


		_rounds[i].transform = seat if seated else Transform3D(seat.basis, seat.origin + push)
	for i in _rounds_new.size():
		_pose_part(_rounds_new[i], "Round_New_%02d" % (i + 1), "hidden", "weapon", w_clip)
	if _loader != null:
		_pose_part(_loader, "Speedloader", "hidden", "weapon", w_clip)
		if dt > 0.0:
			var at =  _loader.global_transform
			_loader_vel = (at.origin - _loader_prev.origin) / dt
			_loader_prev = at
	if _cases != null and dt > 0.0:
		var now =  _cases.global_transform
		_cases_vel = (now.origin - _cases_prev.origin) / dt
		_cases_prev = now


func _on_event(ev: Dictionary) -> void :
	_sound(ev.type, float(ev.get("db", -6.0 if ev.type in ["round_in", "shell_port"] else (-9.0 if ev.type in ["mag_tap", "bolt_catch"] else 0.0))))
	ModArms.anim_note(self, "event", {"clip": _ev_clip if _ev_clip != "" else clip, "name": str(ev.type), "t": float(ev.get("t", 0.0)), "data": ev})
	_ev_clip = ""
	match ev.type:
		"ammo_commit":



			if not def.is_revolver():
				ammo = mini(ammo + _take(int(stats.mag) - ammo), int(stats.mag))
		"mag_drop":
			_drop_magazine()
		"pump_eject", "bolt_eject":
			if _eject_when() == "cycle":
				_eject_casing()
		"eject":
			for i in maxi(1, int(ev.get("count", 1))):
				_eject_casing()
		"ammo":
			if bool(ev.get("full", false)):
				set_ammo(ammo + _take(int(stats.mag) - ammo))
			elif ev.has("set"):
				var want =  int(ev.set)
				set_ammo(ammo + _take(want - ammo) if want > ammo else want)
			else:
				var n =  int(ev.get("n", 1))
				set_ammo(ammo + (_take(n) if n > 0 else n))
		"fx":
			var at =  _node_at(str(ev.get("at", "FirePoint")))
			if at != null and ModFX.has(str(ev.get("fx", ""))):
				var d: Variant = ev.get("dir")
				var dir: Vector3 = at.global_basis * (d as Vector3) if d is Vector3 else - at.global_basis.z
				ModFX.burst(self, str(ev.fx), at.global_position, dir.normalized(), float(ev.get("scale", 1.0)), 
					Color.from_string(str(ev.get("color", "#ffffff")), Color.WHITE))
		"flash":
			if _muzzle != null:
				_muzzle.fire(lerpf(1.0, 0.6, _ads_k))
		"anim":
			var spec: Variant = GunMech.spec({"clip": str(ev.get("clip", "")), "layer": str(ev.get("layer", "over"))})
			if spec is Dictionary:
				var sd: Dictionary = spec
				sd.clip = str((sd.clip as Array)[0])
				play_spec(sd, "custom")
		"shell_in", "shell_port":
			if def.is_revolver():
				_load_slot()
			elif def.is_break():
				_load_bore()
			elif ammo < int(stats.mag):
				ammo += _take(1)
		"hulls_eject":
			_eject_hulls()
		"spent_drop":
			_dump_spent()
		"string_latch":
			if xbow != null:
				xbow.latched()
		"bolt_seat":
			if xbow != null:
				xbow.seated()
			ammo = mini(ammo + _take(int(stats.mag) - ammo), int(stats.mag))
		"cyl_step":
			var m: Dictionary = def.sidecar.mechanics
			_cyl_target -= float(m.chamber_step_deg) * float(m.cylinder_index_dir)
			_cyl_turn = _cyl_target
		"round_in":
			_load_chamber(float(ev.t))
		"loader_drop":
			_drop_loader()
		"cases_drop":
			_dump_cylinder()





			_cyl_turn = 0.0
			_cyl_target = 0.0


func _load_chamber(t: float) -> void :
	var seats: Array[int] = []
	for i in _rounds.size():
		var key =  "Round_%02d.state" % (i + 1)
		var seated =  def.channel_state(clip, key, t, "weapon") == "weapon"
		var was_out =  def.channel_state(clip, key, t - 0.05, "weapon") != "weapon"
		if seated and was_out:
			seats.append(i)
	if seats.is_empty():
		var m: Dictionary = def.sidecar.mechanics
		seats.append(_chamber_at(ammo * float(m.chamber_step_deg) * float(m.cylinder_index_dir)))
	for at in seats:
		if at < _chambers.size() and _chambers[at] != CHAMBER_LIVE and _take(1) > 0:
			_chambers[at] = CHAMBER_LIVE
	_refresh_rounds()
	_sync_ammo()





func _load_slot() -> void :
	var m: Dictionary = def.sidecar.mechanics
	var at =  _chamber_at(_cyl_target - float(m.chamber_step_deg) * float(m.cylinder_index_dir))
	if at >= _chambers.size() or _chambers[at] == CHAMBER_LIVE:
		at = _chambers.find(CHAMBER_EMPTY)
		if at < 0:
			at = _chambers.find(CHAMBER_SPENT)
	if at < 0 or _take(1) <= 0:
		return
	_chambers[at] = CHAMBER_LIVE
	_refresh_rounds()
	_sync_ammo()



func _fill_from_bore(n: int) -> void :
	var m: Dictionary = def.sidecar.mechanics
	var step =  float(m.chamber_step_deg) * float(m.cylinder_index_dir)
	for i in _chambers.size():
		_chambers[i] = CHAMBER_SPENT
	for k in clampi(n, 0, _chambers.size()):
		var at =  _chamber_at(_cyl_target + step * k)
		if at < _chambers.size():
			_chambers[at] = CHAMBER_LIVE




func _dump_spent() -> void :
	var axis =  WeaponDef.vec(def.sidecar.mechanics.cylinder_axis).normalized()
	var out =  (_cyl.global_basis.orthonormalized() * axis) if _cyl != null else global_basis.z
	var own =  _own_drop()
	for i in _rounds.size():
		if _chambers[i] != CHAMBER_SPENT:
			continue
		if GroundDrops.wanted(GroundDrops.CASING, own):
			var t =  _rounds[i].global_transform
			var vel =  player.velocity + out * randf_range(0.8, 1.4) + Vector3(randf_range(-0.25, 0.25), randf_range(-0.1, 0.15), randf_range(-0.25, 0.25))
			var rb =  _drop_copy(_rounds[i], "DroppedCase", Transform3D(t.basis.orthonormalized(), t.origin), vel, 0.03)
			rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
			_attach_impact_sound(rb, "casing_hit", 0.5, 3.0, 3)
			GroundDrops.add(GroundDrops.CASING, rb, own)
		_chambers[i] = CHAMBER_EMPTY
	_refresh_rounds()
	_sync_ammo()





func _spend_chamber() -> void :
	var at =  _chamber_at(_cyl_target)
	if at >= _chambers.size() or _chambers[at] != CHAMBER_LIVE:
		at = _chambers.find(CHAMBER_LIVE)
	if at < 0:
		return
	_chambers[at] = CHAMBER_SPENT
	_refresh_rounds()





func _refresh_rounds() -> void :
	if _spent_mesh == null:
		return
	for i in _round_meshes.size():
		_round_meshes[i].mesh = _spent_mesh if _chambers[i] == CHAMBER_SPENT else _live_mesh



func _sync_ammo() -> void :
	var live =  0
	for c in _chambers:
		if c == CHAMBER_LIVE:
			live += 1
	ammo = live


func _break_fill(n: int) -> void :
	for i in _bores.size():
		_bores[i] = CHAMBER_LIVE if i >= _bores.size() - n else CHAMBER_SPENT
	_break_show()


func _break_show() -> void :
	for i in _hulls.size():
		_hulls[i].visible = _bores[i] != CHAMBER_EMPTY


func _spend_bore() -> void :
	var at =  _bores.find(CHAMBER_LIVE)
	if at >= 0:
		_bores[at] = CHAMBER_SPENT


func _load_bore() -> void :
	var at =  _bores.find(CHAMBER_EMPTY)
	if at < 0:
		at = _bores.find(CHAMBER_SPENT)
	if at >= 0 and _take(1) > 0:
		_bores[at] = CHAMBER_LIVE
	ammo = mini(_bores.count(CHAMBER_LIVE), int(stats.mag))
	_break_show()


func _eject_hulls() -> void :
	for i in _hulls.size():
		if _bores[i] != CHAMBER_SPENT:
			continue
		var t =  _hulls[i].global_transform
		var b =  t.basis.orthonormalized()
		_spawn_casing(Transform3D(b, t.origin + b.z * 0.02), player.velocity + b.z * randf_range(1.3, 1.8)
			+ b.y * randf_range(0.5, 1.0) + b.x * randf_range(0.9, 1.5))
		_bores[i] = CHAMBER_EMPTY
	_break_show()



func _event_time(type: String) -> float:
	for ev in def.clip_events(clip):
		if ev.type == type:
			return float(ev.t)
	return -1.0


func _tick_fire(dt: float) -> void :
	_fire_cd = maxf(-1.0, _fire_cd - dt)
	var pressed_now =  trigger and not _trigger_was
	_trigger_was = trigger
	if _burst_left > 0 and (_blocks("fire") or not equipped or _equip_k < 1.0 or ammo <= 0):
		_burst_left = 0
	if _burst_left > 0:
		if _fire_cd <= 0.0:
			_fire_round()
		return
	if xbow != null and not trigger:
		_auto_reload()
	if not trigger or not equipped or _equip_k < 1.0 or _cut_k > 0.0:
		return
	if _blocks("fire"):
		if pressed_now and _tube() and is_reloading():
			_reload_stop = true
		return
	if not is_auto() and not pressed_now:
		return
	if _fire_cd > 0.0:
		return
	if xbow != null and ammo <= 0:
		if pressed_now:
			reload()
		return
	if ammo <= 0:
		if pressed_now:
			_sound("dryfire")
			_play_slot("dry")
			reload()
		return
	_burst_left = _burst_count()
	_fire_round()


func _auto_reload() -> void :
	if ammo > 0 or clip != "" or ads or not equipped or _equip_k < 1.0 or player.role != Player.Role.LOCAL or not player.ammo_ctrl.has(self):
		return
	if _since_shot < float(stats.get("auto_reload", 0.6)):
		return
	reload()


func fire_now(target =  Vector3.INF) -> bool:
	if not equipped or _equip_k < 1.0 or _cut_k > 0.0 or _blocks("fire") or ammo <= 0:
		return false
	_aim_at = target
	_burst_left = 1
	_fire_round()
	_burst_left = 0
	_aim_at = Vector3.INF
	return true


func _fire_round() -> void :
	_shoot()
	_burst_left -= 1
	_fire_cd = maxf(_fire_cd, 0.0) + float(stats.rof)
	if _burst_left <= 0 and _burst_count() > 1:
		_fire_cd += float(stats.get("burst_delay", 0.14))




func _tick_heat(dt: float) -> void :
	_since_shot += dt
	_heat = maxf(0.0, _heat - HEAT_COOL * dt)
	if _fire_point == null or _heat < HEAT_WISP or _since_shot < 0.12:
		_wisp_acc = 0.0
		return
	_wisp_acc += dt * (_heat - HEAT_WISP + 1.0) * 2.2
	var fx =  WeaponFX.of(self)
	while _wisp_acc >= 1.0:
		_wisp_acc -= 1.0
		fx.wisp(_fire_point.global_position, player.velocity * 0.6, (_heat - HEAT_WISP) / (HEAT_MAX - HEAT_WISP) + 0.3)






func _bore() -> Array:
	var fp =  _fire_point.global_transform if _fire_point != null else global_transform
	var basis =  fp.basis.orthonormalized()
	var dir =  - basis.z
	return [fp.origin + _aim_slide - dir * _bore_back, basis]


func _cast(origin: Vector3, dir: Vector3) -> Dictionary:
	var q =  PhysicsRayQueryParameters3D.create(origin, origin + dir * RANGE)
	var skip =  player.self_rids()
	q.exclude = skip
	var space =  get_world_3d().direct_space_state
	var hit =  DollArmor.past(space, q, space.intersect_ray(q))
	while not hit.is_empty() and hit.collider is CharacterBody3D and skip.size() < 64:
		skip.append(hit.rid)
		q.exclude = skip
		hit = DollArmor.past(space, q, space.intersect_ray(q))
	return hit














func _update_aim_point() -> void :
	var bore =  _bore()
	var origin: Vector3 = _unkick * (bore[0] as Vector3)
	var dir: Vector3 = (_unkick.basis * - (bore[1] as Basis).z).normalized()
	if launcher():
		var v0 =  dir * projectile_speed()
		var arc =  LauncherGrenade.predict(get_world_3d().direct_space_state, origin, v0, player.self_rids())
		aim_point = arc.position if not arc.is_empty() else LauncherGrenade.at_age(origin, v0, LauncherGrenade.PREDICT_MAX)
	else:
		var hit =  _cast(origin, dir)
		aim_point = hit.position if not hit.is_empty() else origin + dir * RANGE
	aim_valid = true
	var cam =  player.view_camera()
	if cam != null:
		var kicked: Vector3 = - (bore[1] as Basis).z
		var b =  cam.global_basis.orthonormalized()
		kick_off = Vector2(kicked.dot(b.x) - dir.dot(b.x), kicked.dot(b.y) - dir.dot(b.y))
		if _since_shot <= 0.0:
			shot_kick = kick_off




func current_spread() -> float:
	var hip =  rig.hip_mul() if rig != null else 1.0
	return (float(stats.spread) + recoil.bloom) * lerpf(hip, ADS_SPREAD_MUL, _ads_k) * (player.feel("spread") if player != null else 1.0)


func spread_extents() -> Vector4:
	var s =  current_spread()
	return Vector4(s + kick_off.x, s + kick_off.y, s - kick_off.x, s - kick_off.y)


func shot_count() -> int:
	return _shots


func shot_power() -> float:
	return float(stats.impulse) / RIFLE_IMPULSE






func _shoot() -> void :
	if not ModArms.infinite(self):
		ammo -= 1
	_shots += 1
	_sound("fire")
	var bore =  _bore()
	var origin: Vector3 = bore[0]
	var basis: Basis = bore[1]
	var aim =  _cone( - basis.z, basis, current_spread()) if _aim_at == Vector3.INF else (_aim_at - origin).normalized()
	var pellets =  int(stats.get("pellets", 1))



	var fx =  WeaponFX.of(self)
	var muzzle =  _fire_point.global_position + _aim_slide if _fire_point != null else origin
	var power =  float(stats.impulse) / RIFLE_IMPULSE
	var modded =  ModArms.takes(self)
	if launcher() and not modded:
		if Net.is_client():
			launch_round(origin, muzzle, aim, false)
			NetCombat.send_shot(self, origin, muzzle, aim, 0)
		else:
			launch_round(origin, muzzle, aim, true)
			NetCombat.host_fired(self, muzzle, aim, {}, 0)
			NpcEvents.gunshot(player, muzzle, aim, {})
		_after_shot(muzzle, - basis.z, _shot_power(), true)
		return
	var cause_was =  ModScripts.cause_in("pellet" if pellets > 1 else "bullet", def.id)
	var credit_was =  AchCredit.push(player, muzzle, 0, true)
	for i in pellets:
		var dir =  aim if pellets == 1 else _cone(aim, basis, float(stats.pellet_spread))
		if modded:
			if Net.is_client():
				NetCombat.send_shot(self, origin, muzzle, dir, i)
				ModArms.predict(self, muzzle, dir)
			else:
				ModArms.fired(self, origin, muzzle, dir, i)
				NetCombat.host_fired(self, muzzle, dir, {}, i)
			continue
		var hit =  _cast(origin, dir)
		var dist =  RANGE
		if not hit.is_empty():
			dist = maxf(0.0, ((hit.position as Vector3) - muzzle).dot(dir))
		shot_visual(muzzle, dir, dist)
		if Net.is_client():
			var world: Dictionary = hit if not hit.is_empty() and hit.collider is StaticBody3D else {}
			fx.fire_round(muzzle, dir, world, float(stats.tracer_speed), tracer_len(), 
				0.0, power, RANGE, dist, 0, 1, false, PhysMat.sectional(stats))
			NetCombat.log_local(hit)
			NetCombat.send_shot(self, origin, muzzle, dir, i)
		else:
			var reach =  fx.fire_round(muzzle, dir, hit, float(stats.tracer_speed), tracer_len(), 
				float(stats.impulse), power, RANGE, -1.0, 0, Match.shooter(player), pellets > 1, 
				PhysMat.sectional(stats))
			NetCombat.host_fired(self, muzzle, dir, hit, i, reach)
			NpcEvents.gunshot(player, muzzle, dir, hit, i, pellets)
	AchCredit.pop(credit_was)
	ModScripts.cause_out(cause_was)
	_after_shot(muzzle, - basis.z, _shot_power(), true)


func aim_ray() -> Array:
	var bore =  _bore()
	var origin: Vector3 = bore[0]
	var basis: Basis = bore[1]
	var muzzle =  _fire_point.global_position + _aim_slide if _fire_point != null else origin
	return [origin, muzzle, - basis.z]


func _cone(center: Vector3, basis: Basis, spread: float) -> Vector3:
	var ang =  randf() * TAU
	var r =  sqrt(randf()) * spread
	return (center + basis.x * cos(ang) * r + basis.y * sin(ang) * r).normalized()


func _shot_power() -> float:
	return float(stats.impulse) * int(stats.get("pellets", 1)) / RIFLE_IMPULSE


func play_shot_fx(muzzle: Vector3, dir: Vector3) -> void :
	_sound("fire")
	_after_shot(muzzle, dir, _shot_power(), false)


func _after_shot(muzzle: Vector3, bore_dir: Vector3, power: float, own: bool) -> void :
	var fx =  WeaponFX.of(self)
	var cycle =  false
	recoil.fire(_ads_k, player.feel("recoil") if player != null else 1.0)
	Gamepad.shot(player, power)
	if def.is_revolver():


		var m: Dictionary = def.sidecar.mechanics
		if own or _tube():
			_spend_chamber()
			_sync_ammo()
		_cyl_target += float(m.chamber_step_deg) * float(m.cylinder_index_dir)
		_hammer_cycle = HAMMER_CYCLE_TIME
	elif def.is_break():
		_spend_bore()
	elif xbow != null:
		xbow.fired()
	elif _manual():
		cycle = player.role != Player.Role.PUPPET and (action() == "pump" or ammo > 0)
	else:
		_bolt_cycle = BOLT_CYCLE_TIME
		_belt_feed = BELT_FEED_TIME
	var fire_slot =  "fire"
	if ammo <= 0 and not _slot_spec("fire_last").is_empty():
		fire_slot = "fire_last"
	elif _ads_k > 0.5 and not _slot_spec("fire_ads").is_empty():
		fire_slot = "fire_ads"
	var fs =  _slot_spec(fire_slot)
	if not fs.is_empty():
		var main =  str(fs.get("layer", "over")) == "main"
		if not main or player.role != Player.Role.PUPPET:
			play_spec(fs, fire_slot)
			if main and cycle and clip_role == fire_slot:
				_cycle_after = true
				cycle = false
	if cycle and _play_slot("cycle"):
		_cycle_eject()
	var ffx =  str(stats.get("fire_fx", ""))
	if ffx != "" and ModFX.has(ffx):
		ModFX.burst(self, ffx, muzzle, bore_dir)


	if _muzzle != null:
		_muzzle.fire(lerpf(1.0, 0.6, _ads_k))
	if float(stats.smoke) > 0.0:
		fx.muzzle_smoke(muzzle, bore_dir, player.velocity, float(stats.smoke))
		if float(stats.get("sparks", 1.0)) > 0.0:
			fx.muzzle_sparks(muzzle, bore_dir, player.velocity, randi_range(0, 3) if power > 0.7 else randi_range(0, 1))
	_heat = minf(HEAT_MAX, _heat + (0.0 if xbow != null else 1.0))
	_since_shot = 0.0
	match _eject_when():
		"shot":
			_eject_casing()
		"reload":
			_spent = mini(_spent + 1, 64)




func _eject_casing() -> void :
	var e: Variant = stats.get("eject")
	if e is bool and not bool(e):
		return
	var cfg: Dictionary = e if e is Dictionary else {}
	var at =  _eject if not cfg.has("socket") else _node_at(str(cfg.socket))
	if at == null:
		return
	var t =  at.global_transform
	var b =  global_basis.orthonormalized()
	var off: Vector3 = cfg.get("offset", Vector3.ZERO)
	for i in int(cfg.get("count", 1)):
		var v: Vector3 = (cfg.speed as Vector3) * Vector3(randf_range(0.85, 1.15), randf_range(0.85, 1.15), randf_range(0.85, 1.15))\
		if cfg.has("speed") else Vector3(randf_range(1.6, 2.4), randf_range(0.9, 1.5), randf_range(0.1, 0.5))
		_spawn_casing(Transform3D(t.basis.orthonormalized(), t.origin + t.basis.orthonormalized() * off), player.velocity + b * v, cfg)
	if bool(cfg.get("puff", true)) and not cfg.has("model"):
		WeaponFX.of(self).eject_puff(t.origin, b.x, player.velocity)


func _eject_when() -> String:
	var e: Variant = stats.get("eject")
	if e is bool and not bool(e):
		return "none"
	var w =  str((e as Dictionary).get("when", "auto")) if e is Dictionary else "auto"
	if w != "auto":
		return w
	if def.is_revolver() or def.is_break() or xbow != null:
		return "none"
	return "cycle" if _manual() else "shot"


func _cycle_eject() -> void :
	if _eject_when() != "cycle":
		return
	for ev: Dictionary in _events_of(clip):
		if str(ev.type) in ["pump_eject", "bolt_eject", "eject"]:
			return
	_eject_casing()


func _eject_spent() -> void :
	if _eject_when() != "reload":
		return
	for i in _spent:
		_eject_casing()
	_spent = 0


func _node_at(key: String) -> Node3D:
	if weapon == null:
		return null
	match key:
		"FirePoint":
			return _fire_point
		"Socket_Eject":
			return _eject
		"weapon", "":
			return weapon
	if _parts_by_key.has(key):
		return _parts_by_key[key]
	var n =  weapon.get_node_or_null(NodePath(key)) as Node3D
	return n if n != null else _find_part(key)


func tracer_len() -> float:
	return tracer_of(stats)


func shot_visual(muzzle: Vector3, dir: Vector3, dist: float) -> void :
	visual_of(self, stats, muzzle, dir, dist)


static func tracer_of(st: Dictionary) -> float:
	return 0.0 if st.get("beam") is Dictionary else float(st.get("tracer_len", 0.0))


static func visual_of(ctx: Node, st: Dictionary, muzzle: Vector3, dir: Vector3, dist: float) -> void :
	var b: Variant = st.get("beam")
	var to =  muzzle + dir * minf(dist, RANGE)
	if b is Dictionary:
		GunBeam.draw(ctx, muzzle, to, b)
	var ifx =  str(st.get("impact_fx", ""))
	if ifx != "" and dist < RANGE - 0.01 and ModFX.has(ifx):
		ModFX.burst(ctx, ifx, to, - dir)






func _dump_cylinder() -> void :
	var vel =  (_cases_vel - _body_seen).limit_length(3.0) + player.velocity
	player.ammo_ctrl.give_back(self, _chambers.count(CHAMBER_LIVE))
	for i in _rounds.size():
		if _chambers[i] == CHAMBER_EMPTY:
			continue
		var spin =  Vector3(randf_range(-0.25, 0.25), randf_range(-0.1, 0.1), randf_range(-0.25, 0.25))
		var t =  _rounds[i].global_transform
		var world =  Transform3D(t.basis.orthonormalized(), t.origin)
		if _chambers[i] == CHAMBER_LIVE:


			if GroundDrops.wanted(GroundDrops.CASING, _own_drop()):
				var rb =  _drop_copy(_rounds[i], "DroppedRound", world, vel + spin, 0.016)
				_attach_impact_sound(rb, "casing_hit", 0.4, 3.0, 3)
				GroundDrops.add(GroundDrops.CASING, rb, _own_drop())
		else:
			_spawn_casing(world, vel + spin)
		_chambers[i] = CHAMBER_EMPTY
	_refresh_rounds()
	_sync_ammo()


func _spawn_casing(world: Transform3D, velocity: Vector3, cfg: Dictionary = {}) -> void :
	var own =  _own_drop()
	if not GroundDrops.wanted(GroundDrops.CASING, own):
		return
	var dims: Vector3 = cfg.get("size", stats.casing)
	var rb =  RigidBody3D.new()
	rb.mass = float(cfg.get("mass", 0.012))
	rb.set_meta("surface", "metal")
	var shape =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	var model =  _eject_model(str(cfg.get("model", "")))
	var scale =  float(cfg.get("scale", 1.0))
	if model != null:
		var bb =  _eject_bounds(model)
		box.size = (bb.size * scale).max(Vector3.ONE * 0.004)
		shape.position = bb.get_center() * scale
		model.scale = Vector3.ONE * scale
		rb.add_child(model)
	else:
		box.size = Vector3(dims.x * 0.85, dims.x * 0.85, dims.y) * scale
		var col: Variant = cfg.get("color", stats.get("casing_color"))
		var key =  (def.id if def != null else "") + str(dims) + str(col)
		if _casing_mesh == null or str(_casing_mesh.get_meta("key", "")) != key:
			_casing_mesh = CartridgeCase.mesh_for(key, dims, col, CartridgeCase.material_of(_mag_load))
			_casing_mesh.set_meta("key", key)
		var mi =  MeshInstance3D.new()
		mi.mesh = _casing_mesh
		mi.scale = Vector3.ONE * scale
		rb.add_child(mi)
	shape.shape = box
	rb.add_child(shape)
	_world_root().add_child(rb)
	rb.add_collision_exception_with(player)
	LooseBody.as_debris(rb)
	rb.global_transform = world
	rb.linear_velocity = velocity
	var spin =  float(cfg.get("spin", 20.0))
	rb.angular_velocity = Vector3(randf_range( - spin, spin), randf_range( - spin, spin), randf_range( - spin, spin))
	var snd =  str(cfg.get("sound", ""))
	if snd != "" and Sfx.stream(snd) != null:
		ImpactSound.attach(rb, snd, 0.4, 3.0, 3)
	else:
		_attach_impact_sound(rb, "casing_hit", 0.4, 3.0, 3)
	GroundDrops.add(GroundDrops.CASING, rb, own)


static var _eject_scenes =  {}


func _eject_model(path: String) -> Node3D:
	if path == "":
		return null
	var ps: PackedScene = _eject_scenes.get(path)
	if ps == null:
		ps = ModAssets.scene(path) if not path.begins_with("res://") else load(path) as PackedScene
		if ps == null:
			return null
		_eject_scenes[path] = ps
	var n =  ps.instantiate() as Node3D
	if n == null:
		return null
	for c in n.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()
	return n


func _eject_bounds(n: Node3D) -> AABB:
	var box =  AABB()
	var first =  true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi =  m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf =  Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != n:
			xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var bb =  xf * mi.mesh.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	return box if not first else AABB(Vector3.ONE * -0.005, Vector3.ONE * 0.01)




func _drop_loader() -> void :
	var own =  _own_drop()
	if _loader == null or not GroundDrops.wanted(GroundDrops.MAG, own):
		return
	var rb =  _drop_copy(_loader, "DroppedSpeedloader", _loader_prev, (_loader_vel - _body_seen).limit_length(4.0) + player.velocity, 0.05)
	_attach_impact_sound(rb, "loader_hit", 0.6, 3.0, 2)
	GroundDrops.add(GroundDrops.MAG, rb, own)


func _drop_magazine() -> void :
	var own =  _own_drop()
	if _mag == null or not GroundDrops.wanted(GroundDrops.MAG, own):
		return
	var rb =  _drop_copy(_mag, "DroppedMag", _mag_prev, (_mag_vel - _body_seen).limit_length(4.0) + player.velocity, 0.35)
	if rig != null and rig.mag_swap and rig.nodes.has("mag"):
		Gunsmith.fill_loose(rb, _mag, rig.nodes["mag"])
		WeaponScope.show_to_optics(rb)
	_attach_impact_sound(rb, "mag_hit", 0.8, 4.0, 2)
	GroundDrops.add(GroundDrops.MAG, rb, own)



func _sound(key: String, volume_db: float = 0.0) -> void :
	if def == null:
		return
	var id: String = SOUNDS.get(def.id, {}).get(key, "")
	if id == "":
		return
	if key == "fire" and _fire_point != null:
		var own =  id + str(stats.get("fire_suffix", ""))
		if own != id and Sfx.stream(own) != null:
			id = own
		Sfx.play_at(_fire_point, id, volume_db + float(stats.get("fire_db", 0.0)), str(stats.get("fire_reach", "gunshot")), 
			float(stats.get("fire_pitch", 1.0)))
	else:
		Sfx.play_at(self, id, volume_db, "handling")


func _attach_impact_sound(body: RigidBody3D, key: String, silent_below: float, full_at: float, hits: int) -> void :
	var id: String = SOUNDS.get(def.id, {}).get(key, "")
	if id != "":
		ImpactSound.attach(body, id, silent_below, full_at, hits)
