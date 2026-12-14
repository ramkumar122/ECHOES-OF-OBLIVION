extends SceneTree
# godot --headless --path <project> -s res://tests/run_tests.gd

func _init() -> void:
	await process_frame # under -s autoloads are added to root only after _init
	var real_before := _real_saves()
	var gs := root.get_node("GameState") # isolate saves from user://saves
	gs.save_dir = "user://test_saves"
	DirAccess.make_dir_recursive_absolute(gs.save_dir)
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)
	var files: Array[String] = []
	for f in DirAccess.get_files_at("res://tests"):
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()
	var passed := 0
	var failed := 0
	for f in files:
		var script := load("res://tests/" + f) as GDScript
		if script == null or not script.can_instantiate():
			print("FAIL ", f, " (cannot load)")
			failed += 1
			continue
		for m in script.get_script_method_list():
			if not String(m.name).begins_with("test_"):
				continue
			var t = script.new()
			t.tree = self
			await t.call(m.name)
			if t.failures == 0:
				passed += 1
				print("PASS ", f, "::", m.name)
			else:
				failed += 1
				print("FAIL ", f, "::", m.name)
	if _real_saves() != real_before:
		print("FAIL real user://saves was touched by the suite")
		failed += 1
	print("Tests: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _real_saves() -> Array: # file names + mtimes; the suite must never change them
	var out := []
	for f in DirAccess.get_files_at("user://saves"):
		out.append([f, FileAccess.get_modified_time("user://saves/" + f)])
	return out
