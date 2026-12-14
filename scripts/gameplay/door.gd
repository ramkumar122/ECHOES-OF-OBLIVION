extends StaticBody3D
## Door that slides by `slide` when `open_flag` is truthy and back when `close_flag` is; instantly if set on load.
## A closed door blocks (layer 1).

const Sfx := preload("res://scripts/gameplay/sfx.gd")

@export var open_flag := ""
@export var close_flag := ""
@export var slide := Vector3(0, -3.1, 0)
@export var open_time := 0.8
@export var open_sfx: AudioStream
@export var close_sfx: AudioStream
var is_open := false
var _layer := 1
var _tween: Tween

func _ready() -> void:
	_layer = collision_layer
	GameState.flag_changed.connect(_on_flag)
	if GameState.get_flag(open_flag) and not _closing_set():
		_open(false)

func _closing_set() -> bool:
	return close_flag != "" and GameState.get_flag(close_flag)

func _on_flag(flag_name: String, value) -> void:
	if not value:
		return
	if flag_name == close_flag:
		close()
	elif flag_name == open_flag and not is_open and not _closing_set():
		_open(true)

func _open(animate: bool) -> void:
	is_open = true
	collision_layer = 0
	_move(slide, animate)
	if animate:
		Sfx.play_at(self, open_sfx)

func close() -> void:
	if not is_open:
		return
	is_open = false
	collision_layer = _layer
	_move(-slide, true)
	Sfx.play_at(self, close_sfx)

func _move(by: Vector3, animate: bool) -> void:
	if _tween:
		_tween.kill()
	if animate:
		_tween = create_tween()
		_tween.tween_property(self, "position", position + by, open_time)
	else:
		position += by
