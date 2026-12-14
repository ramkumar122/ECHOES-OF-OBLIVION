extends StaticBody3D
## Back collider: forwards hits to the boss as weak-point hits.

@export var boss: Node

func take_damage(base: float, source: Node = null) -> void:
	if boss:
		boss.take_weak_damage(base, source)
