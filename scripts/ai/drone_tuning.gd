extends Resource
## All maintenance-drone numbers. Instance: resources/enemies/maintenance_drone.tres

@export_group("Body")
@export var max_health := 60.0
@export var armor := 0.3 ## 0..0.9, see Damage.compute
@export var hover_height := 1.6
@export var turn_speed := 6.0

@export_group("Movement (m/s)")
@export var patrol_speed := 1.5
@export var investigate_speed := 2.5
@export var chase_speed := 3.5
@export var patrol_wait := 1.0 ## seconds paused at each patrol point
@export var arrive_distance := 0.6
@export var search_turn_rate := 1.2 ## rad/s sweep while searching

@export_group("Sight")
@export var sight_range := 14.0
@export var fov_deg := 100.0 ## full cone
@export var crouch_sight_mult := 0.5 ## range multiplier vs a crouched player
@export var crouch_gain_mult := 0.5
@export var suspicion_rate := 0.8 ## per second at max range; up to 2x when adjacent
@export var suspicious_threshold := 0.25
@export var suspicion_decay := 0.25 ## per second in Patrol/Searching

@export_group("Hearing")
@export var hearing_scale := 1.0 ## multiplies the noise radius

@export_group("State timings (s)")
@export var suspicious_time := 1.5 ## unseen this long -> Investigating
@export var search_time := 8.0
@export var alert_delay := 0.6 ## Alerted -> Engaging when the player is seen
@export var lose_sight_time := 2.5 ## unseen this long while Alerted/Engaging -> Searching

@export_group("Attack")
@export var engage_range := 10.0
@export var telegraph_time := 0.8
@export var beam_damage := 20.0
@export var fire_cooldown := 1.5
@export var alert_radius := 15.0 ## other drones within this are alerted
@export var takedown_range := 2.0
@export var takedown_back_dot := -0.5 ## dot(facing, drone->player) must be <= this
@export var takedown_noise := 5.0 ## radius of the noise a takedown makes

@export_group("Perception update")
@export var perception_interval := 0.15
@export var far_distance := 25.0 ## beyond this to the player, updates are slower
@export var far_interval_mult := 4.0
