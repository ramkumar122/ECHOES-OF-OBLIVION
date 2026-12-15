extends Node
## Gallery power puzzle: the breaker counter drives barks; the third breaker restores power, records the checkpoint and
## starts the lockdown fx. Blast doors start open (the timed_sequence closes them).

@export var doors: Array[NodePath] = []
@export var checkpoint_id := "ch01_power_restored"
@export var lockdown_delay := 2.0 ## after the power bark, before the PA sequence
@export var target := 3
@export var panels: Array[NodePath] = [] ## breaker_panel scenes, one per pk_ch01_breaker_N

## Bark for the nth breaker (1-based); the last one is the power-restored line.
static func bark_for(n: int, last: int) -> String:
	return "power_restored" if n >= last else "breaker_%d" % n

func _ready() -> void:
	for p in doors:
		var d := get_node_or_null(p)
		if d:
			d.is_open = true # authored in the open (sunk) position
			d.collision_layer = 0
	for i in panels.size():
		if GameState.get_flag("pk_ch01_breaker_%d" % (i + 1)):
			_panel_on(i, true)
	if GameState.get_flag("ch01_lockdown_escaped"):
		_lockdown_stop() # the env animation loops forever; never leave it running after the escape
	elif GameState.get_flag("ch01_power_restored"):
		_lockdown_fx() # retry at the checkpoint: the timed_sequence restarts itself
	GameState.flag_changed.connect(_on_flag)

func _panel_on(i: int, instant: bool) -> void:
	var a := get_node_or_null(panels[i]).get_node_or_null("AnimationPlayer") as AnimationPlayer if i < panels.size() and get_node_or_null(panels[i]) else null
	if a:
		a.play("on")
		if instant:
			a.seek(a.current_animation_length, true)

func _on_flag(flag_name: String, value) -> void:
	if flag_name == "ch01_lockdown_escaped" and value:
		_lockdown_stop()
	if flag_name.begins_with("pk_ch01_breaker_") and value:
		_panel_on(int(flag_name.right(1)) - 1, false)
	if flag_name != "ch01_breakers_on" or GameState.get_flag("ch01_power_restored"):
		return
	var n := int(value)
	if n < 1:
		return
	if n >= target:
		GameState.set_flag("ch01_power_restored")
		GameState.checkpoint(checkpoint_id, get_parent().scene_file_path)
		get_tree().call_group("hud", "play_sequence", "power_restored")
		await get_tree().create_timer(lockdown_delay).timeout
		_lockdown_fx()
	else:
		get_tree().call_group("hud", "play_sequence", bark_for(n, target))

func _lockdown_fx() -> void:
	if not is_inside_tree() or GameState.get_flag("ch01_lockdown_escaped"):
		return
	get_tree().call_group("hud", "play_sequence", "lockdown")
	var a := get_node_or_null("../Env/Lockdown") as AnimationPlayer
	if a and a.has_animation("lockdown"):
		a.play("lockdown")

func _lockdown_stop() -> void:
	var a := get_node_or_null("../Env/Lockdown") as AnimationPlayer
	if a:
		a.stop()
		if a.has_animation("RESET"):
			a.play("RESET")
			a.advance(0.0)
