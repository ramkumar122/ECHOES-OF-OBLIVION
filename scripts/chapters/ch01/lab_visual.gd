extends Node3D
## Visual-only prop: drops the prop's own `-col` bodies when the owner node already collides
## (doors that slide, wall-mounted keypad/clock/signs).

func _ready() -> void:
	for c in find_children("*", "CollisionObject3D", true, false):
		c.queue_free()
