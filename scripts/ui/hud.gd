extends CanvasLayer
## HUD. Binds to the node in group "player" (health, stamina, echo_vision, died, interact_prompt_changed);
## ammo and abilities come from GameState. Objective and text come from the narrative JSON.

const Quest := preload("res://scripts/quests/quest.gd")
const ChapterText := preload("res://scripts/dialogue/chapter_text.gd")
const Flow := preload("res://scripts/ui/flow.gd")

@export var quest_path := "res://resources/quests/ch01_main.json"
@export var text_path := "res://resources/dialogues/ch01.json"

@onready var health_bar: ProgressBar = %Health
@onready var stamina_bar: ProgressBar = %Stamina
@onready var echo_bar: ProgressBar = %Echo
@onready var ammo: Label = %Ammo
@onready var crosshair: Label = %Crosshair
@onready var objective: Label = %Objective
@onready var prompt: Label = %Prompt
@onready var subtitle: Label = %Subtitle
@onready var readable: Control = %Readable
@onready var death: Control = %Death
@onready var countdown: Label = %Countdown
@onready var boss_bar: Control = %BossBar
@onready var hint: Label = %Hint
@onready var skip_prompt: Control = %SkipPrompt

var dead := false
var _quest := {}
var _text := {"sequences": {}, "readables": {}}
var _lines: Array = []
var _line_t := 0.0
var _player: Node
var cinematic := false
var _hint_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # readable panel and death buttons work while paused
	add_to_group("hud")
	_quest = Quest.load_quest(quest_path)
	_text = ChapterText.load_text(text_path)
	GameState.flag_changed.connect(func(_n, _v): _refresh_objective())
	GameState.inventory_changed.connect(func(_i, _c): _refresh_objective())
	_refresh_objective()
	UiSound.wire(self)
	%Retry.pressed.connect(func(): Flow.retry(get_tree()))
	%QuitMenu.pressed.connect(func(): Flow.to_menu(get_tree()))

func _refresh_objective() -> void:
	var g := Callable(GameState, "get_flag")
	objective.text = Quest.objective_text(Quest.current(_quest, g), g)
	objective.visible = objective.text != ""

func _bind(p: Node) -> void:
	_player = p
	if p.has_signal("died"):
		p.died.connect(_on_died)
	if p.has_signal("interact_prompt_changed"):
		p.interact_prompt_changed.connect(set_prompt)

func set_prompt(text: String) -> void:
	prompt.text = "[E] " + text if text != "" else ""
	prompt.visible = text != ""

func _on_died() -> void:
	dead = true
	death.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Retry.grab_focus()

## Cinematics hide the gameplay widgets and show the skip prompt.
func set_cinematic(on: bool) -> void:
	cinematic = on
	skip_prompt.visible = on
	if on:
		set_skip_progress(0.0)
		for w in [health_bar, stamina_bar, echo_bar, ammo, crosshair, objective, prompt, countdown, boss_bar, hint]:
			w.hide()
	else:
		prompt.visible = prompt.text != ""
		objective.visible = objective.text != ""

func set_skip_progress(f: float) -> void:
	%SkipBar.value = clampf(f, 0.0, 1.0) * 100.0

func show_hint(text: String, seconds: float) -> void:
	hint.text = text
	hint.visible = text != "" and not cinematic
	_hint_t = seconds

func _update_extras(delta: float) -> void:
	if _hint_t > 0.0:
		_hint_t -= delta
		if _hint_t <= 0.0:
			hint.hide()
	countdown.hide()
	for n in get_tree().get_nodes_in_group("countdown"):
		if n.is_active():
			var t := ceili(n.time_left())
			countdown.text = "%d:%02d" % [t / 60, t % 60]
			countdown.show()
			break
	var boss := get_tree().get_first_node_in_group("boss")
	boss_bar.visible = boss != null and boss.health > 0.0 and boss.is_alerted() # not while dormant or after defeat
	if boss_bar.visible:
		%BossName.text = boss.display_name
		%BossHealth.max_value = boss.max_health
		%BossHealth.value = boss.health

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if _line_t > 0.0:
		_line_t -= delta
		if _line_t <= 0.0:
			_next_line()
	if _player == null or not is_instance_valid(_player):
		var p := get_tree().get_first_node_in_group("player")
		if p:
			_bind(p)
		return
	if cinematic:
		return
	_update_extras(delta)
	if "health" in _player and "max_health" in _player:
		health_bar.max_value = _player.max_health
		health_bar.value = _player.health
	if _player.stamina:
		stamina_bar.value = _player.stamina.fraction() * 100.0
		stamina_bar.modulate = Color(1, 0.35, 0.3) if _player.stamina.exhausted else Color.WHITE
	var armed := GameState.has_item("energy_pistol")
	crosshair.visible = armed and not dead
	ammo.visible = armed
	ammo.text = "%d / %d" % [GameState.item_count("energy_pistol_mag"), GameState.item_count("energy_cell")]
	var ev = _player.get("echo_vision")
	echo_bar.visible = GameState.has_ability("echo_vision") and ev != null
	if echo_bar.visible:
		echo_bar.value = ev.fraction() * 100.0

func play_sequence(seq_id: String) -> void:
	var seq = _text.sequences.get(seq_id)
	if seq == null:
		push_warning("hud: unknown sequence " + seq_id)
		return
	_lines = seq.duplicate()
	_next_line()

func _next_line() -> void:
	if _lines.is_empty():
		subtitle.text = ""
		return
	var l: Dictionary = _lines.pop_front()
	subtitle.text = "%s: %s" % [l.speaker, l.text] if l.speaker != "" else l.text
	_line_t = l.duration

func show_readable(readable_id: String) -> void:
	var r = _text.readables.get(readable_id)
	if r == null:
		push_warning("hud: unknown readable " + readable_id)
		return
	%ReadTitle.text = r.title
	%ReadBody.text = r.body
	if r.flag != "":
		GameState.set_flag(r.flag)
	readable.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_readable() -> void:
	readable.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if dead else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if readable.visible and (event.is_action_pressed("interact") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		close_readable()
