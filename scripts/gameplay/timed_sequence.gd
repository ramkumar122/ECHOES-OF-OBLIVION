extends Node
## Lockdown countdown. Runs while `start_flag` is set and `end_flag` is not (also after a load), closes doors on
## schedule, kills the player on timeout. shortcut: a load restarts the countdown at full duration, fine for a 90 s escape.

const Sfx := preload("res://scripts/gameplay/sfx.gd")

@export var start_flag := ""
@export var end_flag := ""
@export var duration := 90.0
@export var doors: Array[NodePath] = []
@export var close_times := PackedFloat32Array()
@export var alarm_sfx: AudioStream
var running := false
var _left := 0.0
var _closed := 0
var _alarm: AudioStreamPlayer

func _ready() -> void:
	add_to_group("countdown")
	GameState.flag_changed.connect(func(_n, _v): _check())
	_check()

func _check() -> void:
	var ended: bool = end_flag != "" and GameState.get_flag(end_flag)
	if running and ended:
		stop()
	elif not running and not ended and start_flag != "" and GameState.get_flag(start_flag):
		start()

func is_active() -> bool:
	return running

func time_left() -> float:
	return maxf(_left, 0.0) if running else 0.0

func start() -> void:
	running = true
	_left = duration
	_closed = 0
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p:
		get_tree().call_group("enemy", "enter_search", p.global_position)
	if alarm_sfx:
		_alarm = AudioStreamPlayer.new()
		_alarm.stream = alarm_sfx
		_alarm.bus = "SFX"
		add_child(_alarm)
		_alarm.play()

func stop() -> void:
	running = false
	if _alarm:
		_alarm.queue_free()
		_alarm = null

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if not running:
		return
	_left -= delta
	while _closed < mini(doors.size(), close_times.size()) and duration - _left >= close_times[_closed]:
		var d := get_node_or_null(doors[_closed])
		if d:
			d.close()
		_closed += 1
	if _left <= 0.0:
		stop()
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.take_damage(1e6, self)
