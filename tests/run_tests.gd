extends SceneTree
## Headless test runner. From the project folder:
##   godot --headless --path . -s tests/run_tests.gd
## Runs every test_* method of every tests/test_*.gd script (each extends
## TestCase) and exits with status 1 if anything fails. Set TEST_ONLY to
## part of a file name to run only the matching files.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var files: Array[String] = []
	for file in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd":
			files.append(file)
	files.sort()
	var only := OS.get_environment("TEST_ONLY")
	if only != "":
		files = files.filter(func(f: String) -> bool: return f.contains(only))
	var passed := 0
	var failed := 0
	for file in files:
		var script: GDScript = load("res://tests/" + file)
		for method in script.get_script_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			test.tree = self
			await test.call(name)
			test.cleanup()
			await process_frame
			if test.errors.is_empty():
				passed += 1
				print("  ok    %s.%s" % [file.get_basename(), name])
			else:
				failed += 1
				print("  FAIL  %s.%s" % [file.get_basename(), name])
				for e in test.errors:
					print("          " + e)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
