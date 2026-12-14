extends StaticBody3D
## Door that slides by `slide` when `open_flag` is truthy, instantly if already set on load.

@export var open_flag := ""
@export var slide := Vector3(0, -3.1, 0)
@export var open_time := 0.8
var is_open := false

func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)
	if GameState.get_flag(open_flag):
		_open(false)

func _on_flag(flag_name: String, value) -> void:
	if flag_name == open_flag and value and not is_open:
		_open(true)

func _open(animate: bool) -> void:
	is_open = true
	collision_layer = 0
	if animate:
		create_tween().tween_property(self, "position", position + slide, open_time)
	else:
		position += slide
