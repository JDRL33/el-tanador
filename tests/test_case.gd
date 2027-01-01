extends RefCounted

## Minimal assertion helpers shared by all headless test suites.

var assertions: int = 0
var failures: Array[String] = []


func reset_result() -> void:
	assertions = 0
	failures.clear()


func assert_true(condition: bool, message: String = "") -> void:
	assertions += 1
	if not condition:
		failures.append("%s (se esperaba true)" % _label(message))


func assert_false(condition: bool, message: String = "") -> void:
	assertions += 1
	if condition:
		failures.append("%s (se esperaba false)" % _label(message))


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	assertions += 1
	if actual != expected:
		failures.append("%s (esperado: %s, recibido: %s)" % [_label(message), var_to_str(expected), var_to_str(actual)])


func assert_contains(text: String, fragment: String, message: String = "") -> void:
	assertions += 1
	if not text.contains(fragment):
		failures.append("%s ('%s' no contiene '%s')" % [_label(message), text, fragment])


func _label(message: String) -> String:
	return message if not message.is_empty() else "afirmación"
