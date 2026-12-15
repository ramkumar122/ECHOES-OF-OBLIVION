extends SceneTree
# QA-4 per-scene benchmark at 1080p, vsync off. One scene per run:
#   godot --path . --windowed --resolution 1920x1080 -s res://tools/benchmarks/qa4_bench.gd -- scene=lab_hall|gallery|hangar_fight|hangar_dormant|terrace
# 120 warmup + 600 measured frames (process delta); no screenshots inside the window. Saves: user://qa4_saves.

const WARMUP := 120
const FRAMES := 600
const LATE_FLAGS := ["ch01_awake", "pk_ch01_cine_opening", "ch01_ward_exited", "ch01_first_flicker", "ch01_duct_cleared", "ch01_drone_hall_cleared", "ch01_echo_vision_unlocked", "ch01_code_recovered"]

func _initialize() -> void:
	var which := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scene="):
			which = a.substr(6)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var gs := root.get_node("GameState")
	gs.save_dir = "user://qa4_saves"
	gs.new_game()
	for f in LATE_FLAGS:
		gs.set_flag(f)
	gs.add_item("energy_pistol")
	gs.add_item("energy_pistol_mag", 8)
	gs.add_item("energy_cell", 12)
	gs.unlock_ability("echo_vision")
	var path: String = {"lab_hall": "ch01_lab/ch01_lab", "gallery": "ch01_gallery/ch01_gallery", "hangar_fight": "ch01_surface/ch01_surface", "hangar_dormant": "ch01_surface/ch01_surface", "terrace": "ch01_surface/ch01_surface"}.get(which, "")
	if path == "":
		print("scene=lab_hall|gallery|hangar_fight|hangar_dormant|terrace")
		quit(1)
		return
	if which.begins_with("hangar"):
		gs.set_flag("ch01_power_restored")
		gs.set_flag("ch01_lockdown_escaped")
	root.add_child((load("res://scenes/chapters/%s.tscn" % path) as PackedScene).instantiate())
	_run(which)

func _setup(which: String, lv: Node, pl: Node) -> float: # returns the camera yaw drift per frame
	var pivot := pl.get_node("CameraPivot")
	match which:
		"lab_hall":
			pl.global_position = Vector3(0, 0.1, -42)
			pivot.rotation.y = PI
			return 0.004
		"gallery":
			pl.global_position = Vector3(0, 0.1, -2)
			pivot.rotation.y = 0.0
			return 0.003
		"hangar_fight":
			pl.global_position = Vector3(0, 0.1, -9)
			pivot.rotation.y = 0.0
			lv.start_fight()
			return 0.002
		"hangar_dormant":
			pl.global_position = Vector3(0, 0.1, -9)
			pivot.rotation.y = 0.0
			return 0.002
		"terrace":
			pl.global_position = Vector3(0, 0.1, -46)
			pivot.rotation.y = 0.0
			lv.get_node("Gate").position.y = -6.1
			root.get_node("GameState").set_flag("ch01_guardian_defeated")
			return 0.006
	return 0.0

func _run(which: String) -> void:
	var lv := root.get_child(root.get_child_count() - 1)
	for i in 90:
		await process_frame
	var pl := lv.get_node("Player")
	var drift := _setup(which, lv, pl)
	_experiment(lv)
	var walk := not which.begins_with("hangar")
	if walk:
		Input.action_press("move_forward")
	var times: Array[float] = []
	var peak_draw := 0
	var peak_prims := 0
	for i in WARMUP + FRAMES:
		await process_frame
		pl.health = pl.max_health # keep the walk going under fire; the cost of beams is still measured
		pl.get_node("CameraPivot").rotation.y += drift
		if which == "gallery" and pl.global_position.z < -34.0: # turn back before the passage
			pl.get_node("CameraPivot").rotation.y = PI
		if which == "gallery" and pl.global_position.z > -1.0 and i > WARMUP:
			pl.get_node("CameraPivot").rotation.y = 0.0
		if i >= WARMUP:
			times.append(root.get_process_delta_time())
			peak_draw = maxi(peak_draw, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			peak_prims = maxi(peak_prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	Input.action_release("move_forward")
	var sum := 0.0
	var over := 0
	for t in times:
		sum += t
		over += 1 if t > 1.0 / 30.0 else 0
	var avg := sum / times.size()
	var order := times.duplicate()
	order.sort()
	var enemies := 0
	for e in get_nodes_in_group("enemy"):
		enemies += 0 if e.is_disabled() else 1
	var boss_alert := false
	for b in get_nodes_in_group("boss"):
		boss_alert = boss_alert or b.is_alerted()
	print("BENCH scene=%s enemies=%d boss_active=%s vsync=off viewport=%s window=%s" % [which, enemies, boss_alert, root.get_visible_rect().size, DisplayServer.window_get_size()])
	print("BENCH avg_fps=%.1f avg_ms=%.2f p50_ms=%.2f p99_ms=%.2f worst_ms=%.2f frames_over_33ms=%d" % [1.0 / avg, avg * 1000, order[order.size() / 2] * 1000, order[int(order.size() * 0.99)] * 1000, order[-1] * 1000, over])
	print("BENCH draw_calls=%d peak_draw_calls=%d objects=%d primitives=%d peak_primitives=%d static_mem_mb=%.1f video_mem_mb=%.1f texture_mem_mb=%.1f" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), peak_draw, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), peak_prims, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	print("BENCH adapter=%s renderer=%s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	quit()

## Optional `off=shadows|ssr|glow|fog` (comma list) switches one feature off to attribute frame cost.
func _experiment(lv: Node) -> void:
	var off := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("off="):
			off = a.substr(4)
	if off == "":
		return
	if "shadows" in off:
		for l in lv.find_children("*", "Light3D", true, false):
			l.shadow_enabled = false
	for we in lv.find_children("*", "WorldEnvironment", true, false):
		var e: Environment = we.environment
		if "ssr" in off:
			e.ssr_enabled = false
		if "glow" in off:
			e.glow_enabled = false
		if "fog" in off:
			e.fog_enabled = false
			e.volumetric_fog_enabled = false
