

class_name RagdollProfile
extends Resource

@export_group("Balance")


@export var poise_max =  100.0
@export var poise_regen =  40.0



@export var poise_regen_delay =  1.0


@export var poise_per_impulse =  2.2

@export var knockdown_impulse =  30.0
@export var melee_poise_k =  0.5

@export var part_poise =  {
	"head": 1.6, "neck": 1.4, 
	"thighL": 1.2, "thighR": 1.2, "shinL": 1.3, "shinR": 1.3, "footL": 1.1, "footR": 1.1, 
	"uarmL": 0.5, "uarmR": 0.5, "farmL": 0.4, "farmR": 0.4, "handL": 0.3, "handR": 0.3, 
}

@export var blast_knockdown_speed =  1.2

@export_group("Stagger")



@export var stagger =  true

@export var stagger_impulse =  20.0


@export var stagger_poise =  35.0


@export var stagger_reeling =  0.5


@export var stagger_push =  1.6



@export var stagger_push_spread =  0.7

@export var stagger_recover_blend =  0.3

@export_group("Being run into")



@export var collide =  true









@export var collide_impulse_k =  0.06


@export var collide_min_impulse =  4.0


@export var collide_mass_max =  140.0


@export var collide_player_mass =  80.0

@export_group("Heavy hits")
@export var heavy_mass =  20.0
@export var heavy_step_dv =  0.3
@export var heavy_fall_dv =  1.1
@export var heavy_leg_weak =  0.25
@export var heavy_react_time =  0.3
@export var heavy_loose_time =  0.2
@export var heavy_loose_strength =  0.25
@export var heavy_slump_steps =  4
@export var heavy_slump_drop =  0.083
@export var heavy_slump_rate =  0.667

@export_group("Stagger balance")


@export var stagger_look_ahead =  0.3


@export var stagger_step_speed =  0.3


@export var stagger_step_time =  0.3
@export var stagger_step_lift =  0.12
@export var stagger_step_max =  1.0
@export var stagger_step_width =  0.14




@export var stagger_swing_friction =  0.25
@export var stagger_stance_friction =  1.2


@export var stagger_step_past =  0.05


@export var stagger_sideways =  1.0


@export var stagger_load_margin =  0.02

@export var stagger_min_double =  0.05

@export var stagger_contact =  0.04

@export var stagger_support_side =  0.06
@export var stagger_support_back =  0.08
@export var stagger_support_front =  0.12


@export var stagger_leg_stretch =  0.99
@export var stagger_ankle_lean =  1.2


@export var stagger_bend_per_speed =  20.0
@export var stagger_bend_fwd =  10.0
@export var stagger_bend_back =  15.0


@export var stagger_bend_forward_always =  true



@export var stagger_arm_speed =  1.5
@export var stagger_arm_out =  50.0
@export var stagger_arm_forward =  35.0
@export var stagger_windmill =  30.0
@export var stagger_windmill_hz =  1.6
@export var stagger_elbow =  40.0


@export var stagger_arm_strength_start =  0.25
@export var stagger_arm_strength =  0.7
@export var stagger_arm_loose_time =  0.25
@export var stagger_head_strength =  0.8


@export var stagger_leg_strength =  1.5



@export var stagger_leg_response =  10.0
@export var stagger_foot_response =  60.0
@export var stagger_spine_response =  6.0
@export var stagger_head_response =  0.8



@export var stagger_upright =  1500.0
@export var stagger_upright_damp =  150.0
@export var stagger_upright_max =  450.0
@export var stagger_upright_chest =  0.3


@export var stagger_steps_full =  5
@export var stagger_per_step =  0.95



@export var stagger_fall_tilt =  70.0
@export var stagger_fall_height =  0.65
@export var stagger_max_steps =  12
@export var stagger_max_time =  6.0



@export var stagger_steady_speed =  0.2
@export var stagger_steady_tilt =  12.0
@export var stagger_steady_height =  0.9
@export var stagger_steady_time =  0.25
@export var stagger_react_time =  0.12
@export var stagger_react_upright =  0.1
@export var stagger_step_min =  0.12
@export var stagger_apart_restep =  0.2
@export var stagger_absorb_stretch =  0.94
@export var stagger_absorb_time =  0.25
@export var stagger_absorb_speed =  1.5
@export var stagger_unload_max =  0.04
@export var stagger_swing_toe =  20.0
@export var stagger_ipm_gain =  0.7
@export var stagger_vt =  250.0
@export var stagger_vt_max =  250.0
@export var stagger_land_grace =  0.6
@export var stagger_low_tilt =  35.0
@export var stagger_low_height =  0.45
@export var stagger_low_time =  0.8
@export var stagger_weak_ratio =  0.7
@export var stagger_step_time_fast =  0.2
@export var stagger_step_fast_speed =  2.5
@export var stagger_step_back_max =  0.7
@export var stagger_step_side_max =  0.65
@export var stagger_carry_gain =  0.75
@export var stagger_brake_gain =  1.15
@export var stagger_carry_max =  4.0
@export var stagger_per_step_hard =  0.7
@export var stagger_steps_full_hard =  2
@export var stagger_severity_ref =  100.0
@export var natural_balance =  false
@export var balance_margin =  0.0
@export var balance_reach =  1.4
@export var stagger_back_k =  2.0
@export var stagger_lean_fwd =  6.0
@export var stagger_lean_back =  17.0
@export var stagger_lean_per_speed =  8.0
@export var stagger_lean_rate =  57.0
@export var stagger_push_off =  0.2
@export var stagger_stance_stretch =  0.99
@export var stagger_weak_stretch =  0.93
@export var stagger_turn_speed =  0.5
@export var stagger_turn_rate =  115.0
@export var stagger_turn_max =  80.0
@export var stagger_yaw_k =  250.0
@export var stagger_yaw_damp =  60.0
@export var stagger_yaw_max =  120.0
@export var stagger_give_tilt =  50.0
@export var stagger_abort_lean =  0.35
@export var stagger_grade_brake =  0.06
@export var stagger_give_up_time =  0.45
@export var stagger_give_up_legs =  0.3
@export var stagger_legs_gone =  0.35
@export var stagger_fail_speed =  0.8
@export var stagger_fail_pitch =  30.0
@export var stagger_fail_ahead =  0.05
@export var stagger_hit_stun =  0.25
@export var stagger_hit_leg_dip =  0.23
@export var stagger_hit_dip_time =  0.3
@export var stagger_weak_from =  0.7
@export var stagger_foot_tilt =  25.0
@export var stagger_land_left =  0.35
@export var stagger_lift_time =  0.3
@export var stagger_drag_time =  0.4
@export var stagger_arm_counter =  20.0
@export var stagger_drift_speed =  0.5
@export var stagger_unload_slow =  0.1
@export var stagger_predict =  0.3
@export var stagger_stance_twist =  1.0
@export var stagger_land_s =  0.75
@export var stagger_hit_push =  0.5

@export_group("Hit reaction")



@export var hit_react =  true


@export var unpin_per_impulse =  0.07



@export var part_unpin =  {
	"pelvis": 1.3, "waist": 1.3, "chestL": 1.3, "chestU": 1.3, 
	"thighL": 3.0, "thighR": 3.0, "shinL": 3.5, "shinR": 3.5, "footL": 2.5, "footR": 2.5, 
}



@export var unpin_parents =  0.5
@export var unpin_children =  0.9



@export var unpin_body =  0.4

@export var regain_speed =  1.5



@export var pin_pow =  3.0

@export var react_strength =  1.0
@export var react_loose_strength =  0.15





@export var react_loose_response =  0.0

@export var react_impulse_scale =  1.0


@export var leg_buckle =  1.5



@export var part_react =  {
	"pelvis": 2.0, "waist": 2.5, "chestL": 2.5, "chestU": 2.5, "uarmL": 2.0, "uarmR": 2.0, 
}

@export var react_max_speed =  8.0
@export var react_max_spin =  30.0


@export var knockout_distance =  0.4

@export var pin_freq =  20.0

@export_group("Stance")
@export var stance =  true
@export var stance_accel =  30.0
@export var stance_spin =  150.0
@export var stance_strength =  1.0
@export var stance_freq =  60.0
@export var stance_yield =  0.05
@export var stance_yield_rate =  60.0
@export var stance_stagger_speed =  1.5

@export_group("Down")

@export var ground_strength =  0.55
@export var air_strength =  0.45

@export var stun_on_knockdown =  0.3
@export var stun_on_blast =  1.0
@export var stun_per_impulse =  0.03
@export var stun_recover =  0.8

@export var clip_hold =  0.6
@export var clip_blend =  0.35

@export_group("Get up")
@export var can_get_up =  true
@export var min_down_time =  2.2

@export var settle_speed =  0.35
@export var settle_hold =  0.5

@export var prep_time =  0.6
@export var prep_strength =  0.9
@export var prep_max_error =  30.0

@export var getup_blend =  0.35

@export_group("Injury reactions (D2)")






@export var clutch_wound =  true

@export var clutch_in_stagger =  true


@export var leg_collapse =  true



@export var gut_bend =  true

@export var spine_paralysis =  true
@export var neck_clutch =  true
@export var neck_stand_time =  Vector2(5.0, 10.0)
@export var neck_leg_weak =  0.35
@export var neck_knee =  18.0
@export var neck_flex =  8.0
@export var neck_chin =  0.0
@export var neck_until =  0.5
@export var neck_whimper_gap =  Vector2(1.6, 3.8)
@export var neck_rolls =  3
@export var neck_roll_after =  0.6


@export var clutch_strength =  0.9




@export var leg_collapse_delay =  Vector2(0.12, 0.3)
@export var leg_collapse_time =  1.1
@export var leg_flesh_weak =  0.45
@export var leg_flesh_heal =  25.0
@export var leg_broken_weak =  0.92


var _drama: RagdollProfile
var _drama_of =  0


func live() -> RagdollProfile:
	if not GameSettings.dramatic_ragdoll:
		return self
	if _drama == null or _drama_of != get_instance_id():
		_drama = dramatic()
		_drama_of = get_instance_id()
	return _drama


func dramatic() -> RagdollProfile:
	var d =  duplicate() as RagdollProfile
	d.stagger_impulse = stagger_impulse * 0.7
	d.stagger_poise = stagger_poise * 1.4
	d.stagger_push = stagger_push * 1.2
	d.stagger_hit_leg_dip = stagger_hit_leg_dip * 0.5
	d.stagger_hit_push = stagger_hit_push * 0.7
	d.stagger_severity_ref = stagger_severity_ref * 1.25
	d.natural_balance = true
	d.balance_margin = balance_margin - 0.04
	d.balance_reach = balance_reach * 1.5
	d.knockdown_impulse = knockdown_impulse * 1.5
	d.blast_knockdown_speed = blast_knockdown_speed * 1.35
	d.stagger_carry_max = stagger_carry_max * 1.8
	d.stagger_steps_full = stagger_steps_full + 2
	d.stagger_steps_full_hard = stagger_steps_full_hard + 1
	d.stagger_per_step = lerpf(stagger_per_step, 1.0, 0.4)
	d.stagger_per_step_hard = lerpf(stagger_per_step_hard, 1.0, 0.35)
	d.stagger_vt = stagger_vt * 0.55
	d.stagger_brake_gain = lerpf(stagger_brake_gain, 1.0, 0.6)
	d.stagger_max_steps = int(round(stagger_max_steps * 1.5))
	d.stagger_max_time = stagger_max_time * 1.5
	d.stagger_give_up_time = stagger_give_up_time * 1.7
	d.stagger_lean_fwd = stagger_lean_fwd * 1.25
	d.stagger_lean_back = stagger_lean_back * 1.15
	d.stagger_bend_fwd = stagger_bend_fwd * 1.25
	d.stagger_arm_out = stagger_arm_out * 1.3
	d.stagger_windmill = stagger_windmill * 1.6
	d.stagger_arm_counter = stagger_arm_counter * 1.5
	d.unpin_per_impulse = unpin_per_impulse * 1.4
	d.react_impulse_scale = react_impulse_scale * 1.4
	d.regain_speed = regain_speed * 0.7
	d.leg_buckle = leg_buckle * 1.3
	return d
