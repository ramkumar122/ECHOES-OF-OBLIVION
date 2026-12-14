extends SceneTree
# godot --path . --windowed --resolution 1920x1080 -s res://tools/benchmarks/bench_lab.gd -- [novsync] [out=/abs/dir]
# Walks the player forward/turning for 600 frames after a 120-frame warmup; frame time comes from delta.

const LAB := "res://scenes/chapters/ch01_lab/ch01_lab.tscn"
const WARMUP := 120
const FRAMES := 600

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := "res://tools/benchmarks"
	for a in args:
		if a.begins_with("out="):
			out = a.substr(4)
	if "novsync" in args:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.add_child((load(LAB) as PackedScene).instantiate())
	_run(out, "novsync" in args)

func _run(out: String, novsync: bool) -> void:
	var times: Array[float] = []
	Input.action_press("move_forward")
	for i in WARMUP + FRAMES:
		await process_frame
		var pl := root.get_node("Ch01Lab/Player")
		pl.get_node("CameraPivot").rotation.y += 0.004
		if i == WARMUP + FRAMES / 2:
			root.get_texture().get_image().save_png(out.path_join("lab_screenshot.png"))
		if i >= WARMUP:
			times.append(root.get_process_delta_time())
	Input.action_release("move_forward")
	var sum := 0.0
	for t in times:
		sum += t
	times.sort()
	var avg := sum / times.size()
	var rid := root.get_viewport_rid()
	print("BENCH vsync=%s viewport=%s window=%s" % [not novsync, root.get_visible_rect().size, DisplayServer.window_get_size()])
	print("BENCH avg_fps=%.1f avg_ms=%.2f p50_ms=%.2f p99_ms=%.2f worst_ms=%.2f" % [1.0 / avg, avg * 1000, times[times.size() / 2] * 1000, times[int(times.size() * 0.99)] * 1000, times[-1] * 1000])
	print("BENCH draw_calls=%d objects=%d primitives=%d static_mem_mb=%.1f video_mem_mb=%.1f texture_mem_mb=%.1f" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	print("BENCH adapter=%s renderer=%s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	quit()
