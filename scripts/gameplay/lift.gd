extends AnimatableBody3D
## Freight lift: moves by `travel` over `duration` when `start_flag` is set or start() is called. Layer 1.

signal arrived

const Sfx := preload("res://scripts/gameplay/sfx.gd")

@export var travel := Vector3(0, 12, 0)
@export var duration := 8.0
@export var start_flag := ""
@export var arrive_flag := ""
@export var loop_sfx: AudioStream
@export var stop_sfx: AudioStream
var moving := false
var _t := 0.0
var _origin: Vector3
var _loop: AudioStreamPlayer3D

func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true

func _ready() -> void:
	_origin = position
	set_physics_process(false)
	if arrive_flag != "" and GameState.get_flag(arrive_flag):
		position = _origin + travel # already ridden: parked at the top
		return
	GameState.flag_changed.connect(func(n, v): if n == start_flag and v: start())
	if start_flag != "" and GameState.get_flag(start_flag):
		start()

func start() -> void:
	if moving or _t > 0.0:
		return
	moving = true
	set_physics_process(true)
	if loop_sfx:
		_loop = AudioStreamPlayer3D.new()
		_loop.stream = loop_sfx
		_loop.bus = "SFX"
		add_child(_loop)
		_loop.play()

func _physics_process(delta: float) -> void:
	_t = minf(_t + delta, duration)
	position = _origin + travel * smoothstep(0.0, 1.0, _t / duration)
	if _t >= duration:
		moving = false
		set_physics_process(false)
		if _loop:
			_loop.queue_free()
		Sfx.play_at(self, stop_sfx)
		if arrive_flag != "":
			GameState.set_flag(arrive_flag)
		arrived.emit()
