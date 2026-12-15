extends Node3D
## Lift shaft: boarding starts the lift (flag), a scripted chaser drone follows the cage and is crushed by the
## counterweight at `crush_time` (not an enemy, never counted); arrival saves and moves on to the surface.

const Sfx := preload("res://scripts/gameplay/sfx.gd")

@export var lift: NodePath
@export var chaser: NodePath
@export var counterweight: NodePath
@export var crush_time := 6.0
@export var lag := 5.0 ## chaser stays this far below the cage
@export var cw_top := 30.0
@export var destroyed_sfx: AudioStream
@export var exit_scene := "res://scenes/chapters/ch01_surface/ch01_surface.tscn"
@export var exit_checkpoint := "ch01_lockdown_escaped"
@export var change_scene := true
var t := 0.0
var running := false
var crushed := false
var _cw_hit := 0.0
@onready var _lift: Node3D = get_node(lift)
@onready var _chaser: Node3D = get_node(chaser)
@onready var _cw: Node3D = get_node(counterweight)

static func counterweight_y(time: float, top: float, hit_y: float, crush: float) -> float:
	return top + (hit_y - top) * time / crush

func _ready() -> void:
	_lift.arrived.connect(_arrive)
	set_physics_process(false)
	for m in [_lift.get_node("Model"), _cw]: # prop collision would not follow the animation; the lift body owns collision
		for c in m.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()
	GameState.flag_changed.connect(func(n, v): if n == "ch01_lockdown_escaped" and v: begin())
	_chaser.hide()

func begin() -> void:
	if running:
		return
	running = true
	_chaser.show()
	for g in _lift.get_children(): # cage end gates are solid only while riding
		if g is CollisionObject3D and g.name.begins_with("Gate"):
			g.collision_layer = 1
	var a := _chaser.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if a:
		a.play("hover")
	_cw_hit = _lift.position.y + _lift.travel.y * smoothstep(0.0, 1.0, crush_time / _lift.duration) - lag
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	t += delta
	_cw.position.y = counterweight_y(t, cw_top, _cw_hit, crush_time)
	if not crushed:
		_chaser.position.y = _lift.position.y - lag
		if t >= crush_time:
			crushed = true
			_chaser.hide()
			Sfx.play_at(_chaser, destroyed_sfx)

func _arrive() -> void:
	if exit_scene == "":
		return
	GameState.checkpoint(exit_checkpoint, exit_scene)
	if change_scene:
		get_tree().change_scene_to_file(exit_scene)
