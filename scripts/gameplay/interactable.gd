extends StaticBody3D
## Generic interactable (physics layer 4). The player calls get_prompt() and interact(player).
## Pickups use consume = true; terminals stay but go inert once their flag is set (also after a load).

@export var prompt := "Interact"
@export var readable_id := ""
@export var set_flag := ""
@export var unlock_ability := ""
@export var item_id := ""
@export var item_count := 1
@export var dialogue_seq := ""
@export var consume := false

func _ready() -> void:
	add_to_group("echo_visible")
	if set_flag != "" and GameState.get_flag(set_flag):
		_finish()

func get_prompt() -> String:
	return prompt

func interact(_player: Node) -> void:
	if item_id != "":
		GameState.add_item(item_id, item_count)
	if unlock_ability != "":
		GameState.unlock_ability(unlock_ability)
	if set_flag != "":
		GameState.set_flag(set_flag)
	if readable_id != "":
		get_tree().call_group("hud", "show_readable", readable_id)
	if dialogue_seq != "":
		get_tree().call_group("hud", "play_sequence", dialogue_seq)
	if set_flag != "" or consume:
		_finish()

func _finish() -> void:
	if consume:
		queue_free()
	else:
		collision_layer = 0
