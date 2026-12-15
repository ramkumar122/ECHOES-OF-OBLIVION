extends SceneTree
# godot --headless --path <project> -s res://tests/run_tests.gd

# Engine and script errors (not warnings) raised while a test runs fail that test: a runtime error in a test or in the
# game code it drives otherwise only prints a log line while the test still shows PASS.
class ErrorCounter extends Logger:
	var count := 0
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array) -> void:
		if error_type == ERROR_TYPE_ERROR or error_type == ERROR_TYPE_SCRIPT:
			count += 1

func _init() -> void:
	await process_frame # under -s autoloads are added to root only after _init
	var real_before := _real_saves()
	var passed := 0
	var failed := 0
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var gs := root.get_node("GameState") # isolate saves from user://saves
	gs.save_dir = "user://test_saves"
	DirAccess.make_dir_recursive_absolute(gs.save_dir)
	for f in DirAccess.get_files_at(gs.save_dir):
		DirAccess.remove_absolute(gs.save_dir + "/" + f)
	for path in _all_scripts("res://"): # a parse error elsewhere only logs; make it a failure
		var sc := load(path) as GDScript
		if sc == null or not sc.can_instantiate():
			print("FAIL ", path, " (parse/load error)")
			failed += 1
	var files: Array[String] = []
	for f in DirAccess.get_files_at("res://tests"):
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()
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
			errors.count = 0
			await t.call(m.name)
			if errors.count > 0:
				print("    ", errors.count, " engine/script error(s) while running")
			if t.failures == 0 and errors.count == 0:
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

func _all_scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and not d in ["builds", "native", "fixtures"]: # fixtures hold deliberately broken data
			out.append_array(_all_scripts(dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
