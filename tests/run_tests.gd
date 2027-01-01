extends Node

## Lightweight headless test runner, invoked by CI as:
##   godot --headless --path . res://tests/run_tests.tscn

const TEST_SUITES: Array[String] = [
	"res://tests/test_ballistics.gd",
	"res://tests/test_story_state.gd",
	"res://tests/test_story_scenes.gd",
]


func _ready() -> void:
	# Let autoloads and the scene tree settle before running.
	await get_tree().process_frame
	var exit_code := await _run_all()
	get_tree().quit(exit_code)


func _run_all() -> int:
	var tests_total := 0
	var tests_failed := 0
	var assertions_total := 0
	var failed_suites := 0

	print("")
	print("El Tañador — pruebas headless")
	print("================================")

	for suite_path in TEST_SUITES:
		var suite_script := load(suite_path) as GDScript
		if suite_script == null or not suite_script.can_instantiate():
			failed_suites += 1
			tests_failed += 1
			print("  [ERROR] No se pudo cargar %s (revisa errores de parseo arriba)" % suite_path)
			continue

		var suite: Object = suite_script.new()
		var test_names: Array[String] = []
		for method in suite.get_method_list():
			var method_name := String(method.name)
			if method_name.begins_with("test_") and not test_names.has(method_name):
				test_names.append(method_name)
		test_names.sort()

		print("  %s" % suite_path.get_file())
		for test_name in test_names:
			if suite.has_method("reset_result"):
				suite.call("reset_result")
			if suite.has_method("before_each"):
				suite.call("before_each")

			suite.call(test_name)

			if suite.has_method("after_each"):
				suite.call("after_each")

			tests_total += 1
			assertions_total += int(suite.get("assertions"))
			var failures: Array = suite.get("failures") as Array
			if failures.is_empty():
				print("    [PASS] %s" % test_name)
			else:
				tests_failed += 1
				print("    [FAIL] %s" % test_name)
				for failure in failures:
					print("           %s" % str(failure))

			# Flush deferred calls and queued frees before the next test.
			await get_tree().process_frame

	# Give queued frees and tweens a couple of frames to settle before quitting.
	await get_tree().process_frame
	await get_tree().process_frame

	print("--------------------------------")
	print("Pruebas: %d | Fallidas: %d | Afirmaciones: %d" % [tests_total, tests_failed, assertions_total])
	print("")

	if tests_total == 0 or tests_failed > 0 or failed_suites > 0:
		printerr("La suite de pruebas ha fallado.")
		return 1

	print("Todas las pruebas pasaron.")
	return 0
