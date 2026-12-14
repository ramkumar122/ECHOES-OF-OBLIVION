extends Resource
## All Guardian numbers. Instance: resources/enemies/guardian.tres

@export var display_name := "GUARDIAN"
@export_group("Body")
@export var max_health := 900.0
@export var armor := 0.8 ## front/body armor, see Damage.compute
@export var stagger_armor := 0.4 ## body armor while staggered
@export var weak_mult := 3.0 ## weak-point hit = base * this, armor 0
@export var phase2_threshold := 0.5 ## fraction of max_health
@export_group("Movement (m/s)")
@export var walk_speed := 1.2
@export var walk_speed_p2 := 2.0
@export var stop_distance := 7.0
@export var turn_speed := 2.0
@export_group("Timings (s)")
@export var activate_time := 2.5
@export var stagger_time := 2.0
@export var cooldown_p1 := 2.5
@export var cooldown_p2 := 1.6
@export_group("Beam sweep")
@export var beam_charge := 1.4 ## telegraph, >= 1 s
@export var beam_sweep := 1.6
@export var beam_arc_deg := 80.0
@export var beam_height := 1.0 ## waist
@export var beam_range := 16.0
@export var beam_damage := 30.0
@export var beam_hit_deg := 6.0
@export_group("Charge (phase 2)")
@export var rush_every := 2 ## every Nth attack is a charge
@export var rush_charge := 1.2
@export var rush_speed := 9.0
@export var rush_max_time := 1.5
@export var rush_damage := 25.0
