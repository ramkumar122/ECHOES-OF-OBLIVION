extends Control

@onready var new_game: Button = %NewGame
@onready var cont: Button = %Continue

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cont.disabled = not GameState.has_save()
	new_game.pressed.connect(func():
		GameState.new_game()
		get_tree().change_scene_to_file("res://scenes/chapters/ch01_lab/ch01_lab.tscn"))
	cont.pressed.connect(func(): cont.disabled = not GameState.load_game())
	%Exit.pressed.connect(get_tree().quit)
	UiSound.wire(self)
	(cont if not cont.disabled else new_game).grab_focus()
