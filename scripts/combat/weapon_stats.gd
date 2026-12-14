extends Resource
## Ranged weapon numbers. Instance: resources/weapons/energy_pistol.tres

@export var damage := 25.0
@export var fire_interval := 0.35 ## s between shots
@export var mag_size := 6
@export var reload_time := 1.6
@export var weapon_range := 40.0
@export var noise_radius := 25.0 ## gunfire is loud
@export var hit_mask := 5 ## layers 1 (world) + 3 (enemy)
