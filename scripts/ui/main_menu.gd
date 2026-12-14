extends Control

@onready var new_game: Button = %NewGame
@onready var cont: Button = %Continue

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cont.disabled = not DirAccess.dir_exists_absolute("user://saves/") or DirAccess.get_files_at("user://saves/").is_empty() # no save system yet
	new_game.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/chapters/ch01_lab/ch01_lab.tscn"))
	%Exit.pressed.connect(get_tree().quit)
	new_game.grab_focus()
