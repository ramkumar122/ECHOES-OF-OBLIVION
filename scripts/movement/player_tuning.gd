extends Resource
## All player movement/camera numbers. Instance: resources/player/player_tuning.tres

@export_group("Speed (m/s)")
@export var walk_speed := 2.0
@export var run_speed := 4.5
@export var sprint_speed := 7.0
@export var crouch_speed := 1.8
@export var acceleration := 40.0
@export var air_control := 0.4
@export var turn_speed := 12.0
@export var walk_tilt_threshold := 0.6 ## stick tilt below this = walk

@export_group("Jump")
@export var gravity := 24.0
@export var jump_velocity := 7.5
@export var coyote_time := 0.1
@export var jump_buffer := 0.12

@export_group("Stamina")
@export var stamina_max := 100.0
@export var stamina_drain := 25.0 ## per second while sprinting
@export var stamina_regen := 20.0 ## per second
@export var stamina_regen_delay := 1.0 ## seconds after sprint stops
@export var stamina_resume_threshold := 30.0 ## sprint locked after empty until above this

@export_group("Body")
@export var stand_height := 1.8
@export var crouch_height := 1.1
@export var radius := 0.35

@export_group("Camera")
@export var arm_length := 3.2
@export var shoulder_offset := 0.5
@export var eye_height := 1.6
@export var crouch_eye_height := 1.0
@export var mouse_sensitivity := 0.0025 ## rad per pixel
@export var stick_sensitivity := 3.0 ## rad per second at full tilt
@export var pitch_min_deg := -60.0
@export var pitch_max_deg := 70.0

@export_group("Health")
@export var max_health := 100.0
@export var armor := 0.0 ## 0..0.9 damage reduction
@export var kill_y := -20.0 ## falling below this kills

@export_group("Noise")
@export var sprint_step_interval := 0.35 ## s between sprint step noises
@export var sprint_noise_radius := 8.0
@export var land_noise_radius := 6.0
@export var land_noise_speed := 6.0 ## min fall speed (m/s) that makes noise

@export_group("Interaction")
@export var interact_range := 2.0
@export var interact_min_dot := 0.3 ## min facing dot to count as "in front"
@export var interact_poll := 0.1 ## s between prompt scans

@export_group("Presentation")
@export var footstep_stride := 1.7 ## metres per footstep sound
@export var crouch_step_db := -9.0
@export var land_anim_time := 0.3
@export var hit_anim_time := 0.35
@export var muzzle_flash_time := 0.05
@export var implant_glow_color := Color(0.2, 0.9, 1.0)
@export var implant_glow_energy := 3.0 ## kael_implant emission while Echo Vision is on
