extends Node3D
## Visible only while the player's Echo Vision is active (or `force_visible`); loops child AnimationPlayer "loop".

signal first_revealed

@export var force_visible := false
@export var seen_flag := ""
var _shown := false
var _emitted := false

func _ready() -> void:
	add_to_group("echo_reveal")
	_emitted = seen_flag != "" and GameState.get_flag(seen_flag)
	visible = false

func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player")
	var ev = p.get("echo_vision") if p else null
	var on: bool = force_visible or (ev != null and ev.active)
	if on == _shown:
		return
	_shown = on
	visible = on
	var anim := get_node_or_null("AnimationPlayer") as AnimationPlayer
	if anim and anim.has_animation("loop"):
		if on:
			anim.get_animation("loop").loop_mode = Animation.LOOP_LINEAR
			anim.play("loop")
		else:
			anim.stop()
	if on and not _emitted:
		_emitted = true
		if seen_flag != "":
			GameState.set_flag(seen_flag)
		first_revealed.emit()
