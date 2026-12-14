extends SceneTree
# godot --path . --windowed --resolution 1920x1080 -s res://tools/benchmarks/bench_lab.gd -- [novsync] [out=/abs/dir]
# Phase 2: spawn screenshot, then 600 measured frames in the service hall with both drones active
# (player teleported to the hall, walking and turning), a hall screenshot mid-run, then Echo Vision on + screenshot.
# Saves go to user://bench_saves so the real user://saves is never read or written.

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
	root.get_node("GameState").save_dir = "user://bench_saves"
	root.get_node("GameState").new_game()
	root.add_child((load(LAB) as PackedScene).instantiate())
	_run(out, "novsync" in args)

func _shot(out: String, name: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(name))

func _run(out: String, novsync: bool) -> void:
	var lab := root.get_node("Ch01Lab")
	var pl := lab.get_node("Player")
	for i in 90:
		await process_frame
	_shot(out, "phase2_lab_spawn.png")
	pl.global_position = Vector3(0, 0.1, -42)
	pl.get_node("CameraPivot").rotation.y = PI
	for i in 30:
		await process_frame
	_shot(out, "phase2_hall.png") # standing view down the hall, drones ahead
	var times: Array[float] = []
	Input.action_press("move_forward")
	for i in WARMUP + FRAMES:
		await process_frame
		pl.health = pl.max_health # keep the walk going under drone fire; the cost of beams is still measured
		pl.get_node("CameraPivot").rotation.y += 0.004
		if i >= WARMUP:
			times.append(root.get_process_delta_time())
	Input.action_release("move_forward")
	var sum := 0.0
	var hitches := 0
	for t in times:
		sum += t
		hitches += 1 if t > 0.033 else 0
	var avg := sum / times.size()
	var order := times.duplicate()
	order.sort()
	var rid := root.get_viewport_rid()
	var drones := get_nodes_in_group("enemy").size()
	print("BENCH scene=service_hall drones=%d vsync=%s viewport=%s window=%s" % [drones, not novsync, root.get_visible_rect().size, DisplayServer.window_get_size()])
	print("BENCH avg_fps=%.1f avg_ms=%.2f p50_ms=%.2f p99_ms=%.2f worst_ms=%.2f frames_over_33ms=%d" % [1.0 / avg, avg * 1000, order[order.size() / 2] * 1000, order[int(order.size() * 0.99)] * 1000, order[-1] * 1000, hitches])
	print("BENCH draw_calls=%d objects=%d primitives=%d static_mem_mb=%.1f video_mem_mb=%.1f texture_mem_mb=%.1f" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	# Echo Vision on, measured for 120 frames
	root.get_node("GameState").unlock_ability("echo_vision")
	pl.global_position = Vector3(0, 0.1, -42)
	pl.get_node("CameraPivot").rotation.y = PI
	await process_frame
	pl.velocity = Vector3.ZERO
	pl._toggle_echo()
	var et: Array[float] = []
	for i in 150:
		await process_frame
		pl.health = pl.max_health
		if i == 20:
			_shot(out, "phase2_echo_vision.png")
		var dt := root.get_process_delta_time()
		if dt > 0.05:
			print("BENCH echo_hitch frame=%d ms=%.1f" % [i, dt * 1000]) # first-use cost, not steady state
		if i >= 30:
			et.append(dt)
	var es := 0.0
	for t in et:
		es += t
	et.sort()
	print("BENCH echo_on(frames 30-150) avg_fps=%.1f avg_ms=%.2f worst_ms=%.2f draw_calls=%d echo_active=%s" % [et.size() / es, es / et.size() * 1000, et[-1] * 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), pl.echo_vision.active])
	print("BENCH adapter=%s renderer=%s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	quit()
