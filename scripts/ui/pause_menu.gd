extends Control
## Pause menu: `pause` action toggles it. Ignored while dead or while another panel owns the pause.

const Flow := preload("res://scripts/ui/flow.gd")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	UiSound.wire(self)
	%Resume.pressed.connect(toggle)
	%Restart.pressed.connect(func(): Flow.retry(get_tree()))
	%ToMenu.pressed.connect(func(): Flow.to_menu(get_tree()))

func toggle() -> bool:
	if visible:
		UiSound.play(get_tree(), "ui_back")
		hide()
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif get_tree().paused or get_tree().get_nodes_in_group("hud").any(func(h): return h.dead):
		return false
	else:
		show()
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		%Resume.grab_focus()
	return true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and toggle():
		get_viewport().set_input_as_handled()
