extends CanvasLayer
## Dev overlay (autoload "PerfOverlay"). F3 / action `toggle_perf_overlay` toggles it; hidden by default.
## Text refreshes at most REFRESH_HZ times per second.

const REFRESH_HZ := 4.0
const MB := 1048576.0

var _label := Label.new()
var _accum := 0.0

func _ready() -> void:
	layer = 128
	visible = false
	set_process(false)
	_label.position = Vector2(8, 8)
	_label.add_theme_color_override("font_color", Color(0.4, 1.0, 1.0))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_perf_overlay"):
		visible = not visible
		set_process(visible)
		_accum = 1.0 / REFRESH_HZ # refresh immediately on show
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_accum += delta
	if _accum < 1.0 / REFRESH_HZ:
		return
	_accum = 0.0
	_label.text = "FPS %d\nFrame %.2f ms\nDraw calls %d\nStatic mem %.1f MB\nVideo mem %.1f MB\nEnemies %d" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC) / MB,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB,
		_active_enemies()]

func _active_enemies() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.process_mode != Node.PROCESS_MODE_DISABLED:
			n += 1
	return n
