extends Node3D
## ch01_surface glue: Guardian fight beats (intro, phase 2, down), retry reset, chapter end.
## The gate (Door on the defeated flag), checkpoints (story_trigger) and pickups (interactable) need no code.

const BOSS_MUSIC := preload("res://assets/audio/music/ch01_boss.ogg")
const DEFEATED := "ch01_guardian_defeated"
const NEXT := "res://scenes/ui/chapter_complete.tscn"
const HINT := "Echo Vision [Q] shows weak points."

var scene_change_enabled := true ## tests turn this off
var fight_started := false
var phase2_seen := false

@onready var guardian: Node = $Guardian
@onready var cinematic: Node = $EndingCinematic

func _ready() -> void:
	for b in $Gate.find_children("*", "StaticBody3D", true, false):
		b.queue_free() # the prop's -col covers only half the gate; the Gate node has the full box
	guardian.defeated.connect(_on_defeated)
	$Player.died.connect(_on_player_died)
	$GuardianTrigger.body_entered.connect(func(b): if b.is_in_group("player"): start_fight())
	$EndingTrigger.body_entered.connect(func(b): if b.is_in_group("player"): start_ending())
	cinematic.finished.connect(finish_chapter)
	set_physics_process(false)

func start_fight() -> void:
	if fight_started or GameState.get_flag(DEFEATED):
		return
	fight_started = true
	guardian.activate()
	Music.override(BOSS_MUSIC)
	get_tree().call_group("hud", "play_sequence", "guardian_intro")
	get_tree().create_timer(6.0).timeout.connect(func(): get_tree().call_group("hud", "show_hint", HINT, 5.0))
	set_physics_process(true)

## The Guardian has no phase signal: poll health once.
func _physics_process(_dt: float) -> void:
	if not phase2_seen and guardian.health > 0.0 and guardian.health <= guardian.max_health * 0.5:
		phase2_seen = true
		get_tree().call_group("hud", "play_sequence", "guardian_phase2")

func _on_defeated() -> void:
	Music.clear_override()
	set_physics_process(false)
	get_tree().call_group("hud", "play_sequence", "guardian_down")

func _on_player_died() -> void:
	Music.clear_override()
	guardian.reset()
	fight_started = false
	phase2_seen = false
	set_physics_process(false)

func start_ending() -> void:
	if GameState.get_flag(cinematic.done_flag):
		finish_chapter() # already seen: no replay
	else:
		cinematic.play()

## Safe to run twice: rel_aether only on the first completion.
func finish_chapter() -> void:
	if not GameState.get_flag("ch01_complete") and int(GameState.get_flag("ch01_drones_disabled", 0)) == 0:
		GameState.add_flag("rel_aether")
	GameState.set_flag("ch01_complete")
	GameState.checkpoint("ch01_complete", NEXT)
	Music.clear_override()
	if scene_change_enabled:
		get_tree().change_scene_to_file(NEXT)
