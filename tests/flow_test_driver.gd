extends Node

## End-to-end navigation check. Runs as a persistent node while real scene
## transitions happen:
##   Menú → El Valle de Ela → La Pradera → Menú
## and verifies that progress is saved and the pasture unlocks.

const TEST_SAVE_PATH := "user://flow_test_progress.cfg"
const STEP_TIMEOUT_MSEC := 10000


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _wait_for_scene(expected_name: String) -> bool:
	var deadline := Time.get_ticks_msec() + STEP_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.name == expected_name and not SceneRouter.is_transitioning():
			return true
	return false


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	GameState.progress.reset()


func _fail(message: String) -> void:
	printerr("FLUJO [FAIL] %s" % message)
	_cleanup()
	get_tree().quit(1)


func _run() -> void:
	await get_tree().process_frame

	GameState.persistence_enabled = true
	GameState.save_path = TEST_SAVE_PATH
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	GameState.progress.reset()

	# 1. Main menu: pasture starts locked.
	if not await _wait_for_scene("MainMenu"):
		_fail("no se cargó el menú principal")
		return
	var menu := get_tree().current_scene
	var battle_button := menu.get_node("%BattleButton") as Button
	var pasture_button := menu.get_node("%PastureButton") as Button
	if battle_button == null or pasture_button == null:
		_fail("faltan botones de capítulo en el menú")
		return
	if not pasture_button.disabled:
		_fail("la pradera debería empezar bloqueada")
		return

	# 2. Battle chapter placeholder.
	battle_button.pressed.emit()
	if not await _wait_for_scene("ValleyOfElah"):
		_fail("no se abrió El Valle de Ela")
		return
	var valley_primary := get_tree().current_scene.find_child("PreviewPrimaryButton", true, false) as Button
	if valley_primary == null:
		_fail("el valle no tiene botón principal")
		return

	# 3. Simulated victory → unlocks and navigates to the pasture.
	valley_primary.pressed.emit()
	if not await _wait_for_scene("Pasture"):
		_fail("no se abrió La Pradera")
		return
	if not GameState.progress.is_completed(GameProgress.CHAPTER_BATTLE):
		_fail("la batalla no quedó completada")
		return
	if not GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE):
		_fail("la pradera no quedó desbloqueada")
		return
	if not FileAccess.file_exists(TEST_SAVE_PATH):
		_fail("el progreso no se guardó en disco")
		return

	# 4. Back to the menu, now with the pasture unlocked.
	var pasture_primary := get_tree().current_scene.find_child("PreviewPrimaryButton", true, false) as Button
	if pasture_primary == null:
		_fail("la pradera no tiene botón principal")
		return
	pasture_primary.pressed.emit()
	if not await _wait_for_scene("MainMenu"):
		_fail("no se volvió al menú")
		return

	menu = get_tree().current_scene
	pasture_button = menu.get_node("%PastureButton") as Button
	battle_button = menu.get_node("%BattleButton") as Button
	if pasture_button.disabled or not pasture_button.text.contains("Jugar"):
		_fail("la pradera sigue bloqueada al volver al menú")
		return
	if not battle_button.text.contains("Repetir"):
		_fail("la batalla no aparece como completada en el menú")
		return

	print("FLUJO [PASS] Menú → El Valle de Ela → La Pradera → Menú (progreso guardado y capítulo desbloqueado)")
	_cleanup()
	get_tree().quit(0)
