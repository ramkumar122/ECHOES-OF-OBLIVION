extends Area3D
## Story trigger (layer 8, mask 2): sets a flag, plays a sequence, optionally records a checkpoint.
## If GameState.checkpoint_id matches ours on scene load, the player is moved here.

@export var set_flag := ""
@export var dialogue_seq := ""
@export var once := true
@export var checkpoint_id := ""
@export var next_scene := "" ## on enter: save `next_checkpoint` for this scene, then change to it
@export var next_checkpoint := ""
@export_node_path("Node") var cinematic := NodePath()
@export var hint := ""
@export var hint_time := 4.0
var _fired := false

func _ready() -> void:
	if checkpoint_id != "" and GameState.checkpoint_id == checkpoint_id:
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p:
			p.global_position = global_position
			p.set_facing(global_rotation.y) # trigger -Z is the way to face
	if once and set_flag != "" and GameState.get_flag(set_flag):
		queue_free()
		return
	body_entered.connect(_on_body)

func _on_body(body: Node3D) -> void:
	if _fired or not body.is_in_group("player"):
		return
	_fired = once
	if set_flag != "":
		GameState.set_flag(set_flag)
	if checkpoint_id != "":
		GameState.checkpoint(checkpoint_id, owner.scene_file_path)
	if dialogue_seq != "":
		get_tree().call_group("hud", "play_sequence", dialogue_seq)
	if hint != "":
		get_tree().call_group("hud", "show_hint", hint, hint_time)
	var cin: Node = null if cinematic.is_empty() else get_node(cinematic)
	if cin:
		cin.play()
	if next_scene != "":
		if cin and cin.playing:
			await cin.finished # the chapter-end save comes after the ending cinematic
		GameState.checkpoint(next_checkpoint, next_scene)
		get_tree().change_scene_to_file.call_deferred(next_scene) # not inside the physics callback that fired us
