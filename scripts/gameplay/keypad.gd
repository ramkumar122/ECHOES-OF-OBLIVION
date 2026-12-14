extends StaticBody3D
## Code keypad (layer 4). Interact opens the keypad UI; the right code sets `set_flag` and the keypad goes inert.

signal key_pressed(d: String)

const Sfx := preload("res://scripts/gameplay/sfx.gd")
const UI := preload("res://scenes/ui/keypad.tscn")

@export var prompt := "Enter code"
@export var code := "2716"
@export var set_flag := ""
@export var wrong_sfx: AudioStream
@export var press_sfx: AudioStream
@export var ok_sfx: AudioStream
var ui: Node

func _ready() -> void:
	add_to_group("echo_visible")
	if set_flag != "" and GameState.get_flag(set_flag):
		collision_layer = 0

func get_prompt() -> String:
	return prompt

func interact(_player: Node) -> void:
	if ui != null and is_instance_valid(ui):
		return
	ui = UI.instantiate()
	ui.length = code.length()
	ui.digit_pressed.connect(func(d): key_pressed.emit(d); Sfx.play_at(self, press_sfx))
	ui.submitted.connect(func(entered):
		var ok := try_code(entered)
		ui.show_result(ok)
		if ok:
			ui.close())
	get_tree().root.add_child(ui)

## Pure check + effects; returns whether the code was right.
func try_code(entered: String) -> bool:
	if entered != code:
		Sfx.play_at(self, wrong_sfx)
		return false
	Sfx.play_at(self, ok_sfx)
	if set_flag != "":
		GameState.set_flag(set_flag)
	collision_layer = 0
	return true
