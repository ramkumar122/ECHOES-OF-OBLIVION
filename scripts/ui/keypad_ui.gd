extends CanvasLayer
## Keypad panel: digits, clear, enter. Mouse, keyboard digits/Enter/Backspace, and controller (focus + ui_accept).
## Pauses the tree while open. Esc / ui_cancel closes.

signal digit_pressed(d: String)
signal submitted(entered: String)

var length := 4
var entry := ""

@onready var _display: Label = %Display

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	for b in %Grid.get_children():
		var t: String = b.text
		b.pressed.connect(func(): clear() if t == "CLR" else (enter() if t == "OK" else press(t)))
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Grid.get_child(0).grab_focus()
	_show()

func press(d: String) -> void:
	if entry.length() < length:
		entry += d
		digit_pressed.emit(d)
		_show()

func clear() -> void:
	entry = ""
	_show()

func enter() -> void:
	submitted.emit(entry)

func show_result(ok: bool) -> void:
	_display.text = "ACCESS GRANTED" if ok else "ERROR"
	if not ok:
		entry = ""

func close() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()

func _show() -> void:
	_display.text = entry + "_".repeat(length - entry.length())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_BACKSPACE:
			clear()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			enter()
		elif event.unicode >= 48 and event.unicode <= 57:
			press(char(event.unicode))
