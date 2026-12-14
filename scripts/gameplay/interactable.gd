extends StaticBody3D
## Generic interactable (physics layer 4). The player calls get_prompt() and interact(player).
## Pickups use consume = true; terminals stay but go inert once their flag is set (also after a load).

const Sfx := preload("res://scripts/gameplay/sfx.gd")

@export var prompt := "Interact"
@export var readable_id := ""
@export var set_flag := ""
@export var unlock_ability := ""
@export var item_id := ""
@export var item_count := 1
@export var dialogue_seq := ""
@export var consume := false
@export var add_flag := "" ## counter flag, +1 per use
@export var sfx: AudioStream
@export var hide_if_has_item := "" ## removed while this item is owned (spare weapon locker)
@export_node_path("Node") var cinematic := NodePath()
@export var hint := ""
@export var hint_time := 4.0

func _ready() -> void:
	add_to_group("echo_visible")
	GameState.inventory_changed.connect(func(_i, _c): _hide_if_owned())
	_hide_if_owned()
	if set_flag != "" and GameState.get_flag(set_flag):
		_finish()

func _hide_if_owned() -> void:
	if hide_if_has_item != "" and GameState.has_item(hide_if_has_item):
		hide()
		collision_layer = 0

func get_prompt() -> String:
	return prompt

func interact(_player: Node) -> void:
	if item_id != "":
		GameState.add_item(item_id, item_count)
	if unlock_ability != "":
		GameState.unlock_ability(unlock_ability)
	if set_flag != "":
		GameState.set_flag(set_flag)
	if add_flag != "":
		GameState.add_flag(add_flag)
	Sfx.play_at(self, sfx)
	if hint != "":
		get_tree().call_group("hud", "show_hint", hint, hint_time)
	if not cinematic.is_empty():
		get_node(cinematic).play()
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
