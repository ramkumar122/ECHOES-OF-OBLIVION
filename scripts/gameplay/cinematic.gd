extends Node3D
## In-engine cinematic: children `Camera3D` and `AnimationPlayer` (animation "play"). Hold `interact` 1 s to skip.
## Skip and end both apply the animation's end state, restore camera + controls, and set `done_flag`.

signal finished

@export var done_flag := ""
@export var sequence_id := ""
@export var autoplay := false
@export var skip_hold := 1.0

var playing := false
var _held := 0.0
var _player: Node

@onready var _cam: Camera3D = $Camera3D
@onready var _anim: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	_anim.animation_finished.connect(func(_n): _end())
	if autoplay:
		play.call_deferred()

func play() -> void:
	if playing or (done_flag != "" and GameState.get_flag(done_flag)) or not _anim.has_animation("play"):
		return
	playing = true
	_held = 0.0
	_player = get_tree().get_first_node_in_group("player")
	if _player:
		_player.set_controls_enabled(false)
	_cam.make_current()
	get_tree().call_group("hud", "set_cinematic", true)
	if sequence_id != "":
		get_tree().call_group("hud", "play_sequence", sequence_id)
	_anim.play("play")

func _process(delta: float) -> void:
	if playing:
		tick_skip(delta, Input.is_action_pressed("interact"))

## Returns true when the hold completed and the cinematic was skipped.
func tick_skip(delta: float, held: bool) -> bool:
	_held = _held + delta if held else 0.0
	get_tree().call_group("hud", "set_skip_progress", _held / skip_hold)
	if _held >= skip_hold:
		skip()
		return true
	return false

func skip() -> void:
	if playing:
		_end()

func _end() -> void:
	if not playing:
		return
	playing = false # first: advancing below re-emits animation_finished
	var length := _anim.get_animation("play").length
	if _anim.is_playing(): # skipped: run the rest so method tracks fire, then pin the end state
		_anim.advance(length - _anim.current_animation_position)
	_anim.seek(length, true)
	_anim.stop(true)
	if is_instance_valid(_player):
		var cam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if cam:
			cam.make_current()
		if not _player.is_dead():
			_player.set_controls_enabled(true)
	get_tree().call_group("hud", "set_cinematic", false)
	if done_flag != "":
		GameState.set_flag(done_flag)
	finished.emit()
