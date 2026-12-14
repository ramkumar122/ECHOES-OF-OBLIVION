extends Resource
## Echo Vision numbers. Instance: resources/abilities/echo_vision.tres

@export var max_energy := 100.0
@export var drain := 12.0 ## per second while active
@export var regen := 10.0 ## per second while inactive and off cooldown
@export var cooldown := 3.0 ## s lockout after energy hits 0
@export var min_energy := 15.0 ## needed to activate
