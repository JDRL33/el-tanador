extends "res://tests/test_case.gd"

const TEST_SAVE_PATH := "user://test_progress.cfg"

var _original_persistence: bool
var _original_save_path: String


func before_each() -> void:
	_original_persistence = GameState.persistence_enabled
	_original_save_path = GameState.save_path
	GameState.persistence_enabled = false
	GameState.progress.reset()


func after_each() -> void:
	GameState.persistence_enabled = _original_persistence
	GameState.save_path = _original_save_path
	GameState.progress.reset()
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))


func test_router_scene_paths_exist() -> void:
	var expected := {
		SceneRouter.SCENE_MENU: "res://scenes/ui/main_menu.tscn",
		SceneRouter.SCENE_BATTLE: "res://scenes/game/valley_of_elah.tscn",
		SceneRouter.SCENE_PASTURE: "res://scenes/game/pasture.tscn",
	}
	for scene_key in expected.keys():
		var path: String = SceneRouter.get_scene_path(scene_key)
		assert_eq(path, expected[scene_key], "ruta de la escena %s" % scene_key)
		assert_true(ResourceLoader.exists(path), "existe %s" % path)
		var packed := load(path) as PackedScene
		assert_true(packed != null, "%s es una escena válida" % path)
	assert_eq(SceneRouter.get_scene_path(&"missing"), "", "una escena desconocida devuelve cadena vacía")


func test_router_chapter_mapping() -> void:
	assert_eq(SceneRouter.get_chapter_scene_key(GameProgress.CHAPTER_BATTLE), SceneRouter.SCENE_BATTLE, "batalla → Valle de Ela")
	assert_eq(SceneRouter.get_chapter_scene_key(GameProgress.CHAPTER_PASTURE), SceneRouter.SCENE_PASTURE, "pradera → La Pradera")
	assert_eq(SceneRouter.get_chapter_scene_key("unknown"), &"", "capítulo desconocido sin escena")


func test_locked_chapter_cannot_start() -> void:
	assert_false(GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la pradera está bloqueada")
	SceneRouter.start_chapter(GameProgress.CHAPTER_PASTURE)
	assert_false(SceneRouter.is_transitioning(), "no se inicia una transición a un capítulo bloqueado")


func test_game_state_persists_progress() -> void:
	GameState.save_path = TEST_SAVE_PATH
	GameState.persistence_enabled = true
	GameState.progress.reset()
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))

	var newly_unlocked := GameState.complete_chapter(GameProgress.CHAPTER_BATTLE)
	assert_eq(newly_unlocked.size(), 1, "completar la batalla desbloquea la pradera")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH), "se crea el archivo de progreso")

	GameState.progress.reset()
	GameState.load_progress()
	assert_true(GameState.progress.is_completed(GameProgress.CHAPTER_BATTLE), "se restaura la batalla completada")
	assert_true(GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "se restaura la pradera desbloqueada")


func test_game_state_reset_clears_saved_progress() -> void:
	GameState.save_path = TEST_SAVE_PATH
	GameState.persistence_enabled = true
	GameState.progress.reset()
	GameState.complete_chapter(GameProgress.CHAPTER_BATTLE)

	GameState.reset_progress()
	GameState.progress.reset()
	GameState.load_progress()

	assert_false(GameState.progress.has_any_progress(), "el guardado queda vacío tras reiniciar")
	assert_false(GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la pradera vuelve a estar bloqueada")


func test_theme_and_fonts_load() -> void:
	var theme := UiTheme.get_theme()
	assert_true(theme != null, "se construye el tema")
	assert_true(theme.has_stylebox("normal", &"PrimaryButton"), "estilo del botón primario")
	assert_true(theme.has_stylebox("normal", &"SecondaryButton"), "estilo del botón secundario")
	assert_true(theme.has_font("font", &"TitleLabel"), "tipografía del título")
	assert_true(UiTheme.get_theme() == theme, "el tema se reutiliza desde caché")


func test_main_menu_reflects_and_reacts_to_progress() -> void:
	var menu := (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(menu)

	var battle_button := menu.get_node("%BattleButton") as Button
	var pasture_button := menu.get_node("%PastureButton") as Button
	var reset_button := menu.get_node("%ResetButton") as Button

	assert_true(battle_button != null, "existe el botón de batalla")
	assert_true(pasture_button != null, "existe el botón de la pradera")
	assert_false(battle_button.disabled, "la batalla se puede jugar")
	assert_true(pasture_button.disabled, "la pradera aparece bloqueada al inicio")
	assert_contains(pasture_button.text, "Bloqueado", "el botón bloqueado lo indica")
	assert_false(reset_button.visible, "no se ofrece reiniciar sin progreso")

	GameState.complete_chapter(GameProgress.CHAPTER_BATTLE)

	assert_false(pasture_button.disabled, "la pradera se desbloquea al completar la batalla")
	assert_contains(pasture_button.text, "Jugar", "la pradera ya se puede jugar")
	assert_contains(battle_button.text, "Repetir", "la batalla se puede repetir")
	assert_true(reset_button.visible, "aparece la opción de reiniciar progreso")

	GameState.reset_progress()
	assert_true(pasture_button.disabled, "reiniciar vuelve a bloquear la pradera")
	assert_false(reset_button.visible, "reiniciar oculta el botón de progreso")

	menu.queue_free()


func test_preview_scenes_build_their_hud() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for scene_path in ["res://scenes/game/valley_of_elah.tscn", "res://scenes/game/pasture.tscn"]:
		var scene := (load(scene_path) as PackedScene).instantiate()
		tree.root.add_child(scene)
		var hud := scene.get_node_or_null("PreviewHud")
		assert_true(hud != null, "%s construye su HUD" % scene_path)
		var primary := scene.find_child("PreviewPrimaryButton", true, false) as Button
		var secondary := scene.find_child("PreviewSecondaryButton", true, false) as Button
		assert_true(primary != null, "%s añade el botón principal" % scene_path)
		assert_true(secondary != null, "%s añade el botón secundario" % scene_path)
		scene.queue_free()
