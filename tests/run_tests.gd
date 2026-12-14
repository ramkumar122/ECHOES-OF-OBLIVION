extends SceneTree
# godot --headless --path <project> -s res://tests/run_tests.gd

func _init() -> void:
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
	print("Tests: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
