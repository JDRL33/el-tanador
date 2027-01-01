extends Node

## End-to-end navigation test for the story mode:
## Menú → Nueva historia → Prólogo → victoria → Acto I → anointing → Fin de demo
## → Menú → Continuar (checkpoint del Acto I, etapa 4) → Menú.

const TEST_SAVE_PATH := "user://flow_test_story.cfg"
const STEP_TIMEOUT_MSEC := 12000


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _wait_for_scene(expected_name: String, timeout_msec: int = STEP_TIMEOUT_MSEC) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_msec
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.name == expected_name and not SceneRouter.is_transitioning():
			return true
	return false


func _wait_for_overlay(scene: Node, mode: String, timeout_msec: int = 6000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_msec
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var hud := scene.get_node_or_null("StoryHud")
		if hud != null and hud.is_overlay_visible() and hud.get_overlay_mode() == mode:
			var button := scene.find_child("OverlayPrimaryButton", true, false) as Button
			if button != null and button.is_visible_in_tree():
				return true
	return false


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	StoryState.save_path = StoryState.DEFAULT_SAVE_PATH
	StoryState.persistence_enabled = true
	StoryState.load_game()


func _fail(message: String) -> void:
	printerr("FLUJO [FAIL] %s" % message)
	_cleanup()
	get_tree().quit(1)


func _run() -> void:
	await get_tree().process_frame

	StoryState.persistence_enabled = true
	StoryState.save_path = TEST_SAVE_PATH
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	StoryState.clear_save()

	# 1. Main menu without a save: only New Story is offered.
	if not await _wait_for_scene("MainMenu"):
		_fail("no se cargó el menú principal")
		return
	var menu := get_tree().current_scene
	var continue_button := menu.get_node("%ContinueButton") as Button
	var new_button := menu.get_node("%NewStoryButton") as Button
	if continue_button == null or new_button == null:
		_fail("faltan botones del menú")
		return
	if continue_button.visible:
		_fail("Continuar no debería verse sin partida guardada")
		return
	if new_button.text != "Comenzar historia":
		_fail("el botón principal debería invitar a comenzar la historia")
		return

	# 2. Start a new story → Prologue.
	new_button.pressed.emit()
	if not await _wait_for_scene("Prologue"):
		_fail("no se abrió el Prólogo")
		return
	var prologue := get_tree().current_scene
	if prologue.get_node_or_null("Player") == null or prologue.get_node_or_null("Goliath") == null or prologue.get_node_or_null("StoryHud") == null:
		_fail("el Prólogo no construyó jugador, Goliat y HUD")
		return

	# 3. Force victory (skipping cinematics for the test) → Act I.
	prologue.call("debug_force_victory", true)
	if not await _wait_for_scene("Act1Pasture"):
		_fail("la victoria del Prólogo no llevó al Acto I")
		return
	var act1 := get_tree().current_scene
	if String(act1.call("debug_state_name")) != "playing" or int(act1.get("_stage")) != 0:
		_fail("el Acto I no arrancó en la etapa 0")
		return

	# 4. Complete the story slice through the real anointing flow (skipped).
	act1.call("debug_complete_story")
	if not await _wait_for_overlay(act1, "end"):
		_fail("no apareció el overlay de Fin de demo tras la unción")
		return
	if not StoryState.has_save or StoryState.stage != 4 or StoryState.scene_key != StoryState.SCENE_ACT1:
		_fail("el checkpoint final del Acto I no se guardó")
		return
	var end_primary := act1.find_child("OverlayPrimaryButton", true, false) as Button
	end_primary.pressed.emit()
	if not await _wait_for_scene("MainMenu"):
		_fail("el overlay final no volvió al menú")
		return

	# 5. The menu now offers Continue; it must restore the final checkpoint.
	menu = get_tree().current_scene
	continue_button = menu.get_node("%ContinueButton") as Button
	if not continue_button.visible:
		_fail("Continuar no aparece tras completar el Acto I")
		return
	continue_button.pressed.emit()
	if not await _wait_for_scene("Act1Pasture"):
		_fail("Continuar no restauró el Acto I")
		return
	act1 = get_tree().current_scene
	if not await _wait_for_overlay(act1, "end"):
		_fail("Continuar en etapa 4 no mostró el overlay final")
		return
	var restored_primary := act1.find_child("OverlayPrimaryButton", true, false) as Button
	restored_primary.pressed.emit()
	if not await _wait_for_scene("MainMenu"):
		_fail("no se volvió al menú tras Continuar")
		return

	print("FLUJO [PASS] Menú → Prólogo → Acto I → unción → Fin de demo → Menú → Continuar (checkpoint restaurado)")
	_cleanup()
	get_tree().quit(0)
