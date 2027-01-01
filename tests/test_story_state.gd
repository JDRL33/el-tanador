extends "res://tests/test_case.gd"

const TEST_SAVE := "user://test_story_state.cfg"

var _original_path := ""
var _original_persistence := true


func before_each() -> void:
	_original_path = StoryState.save_path
	_original_persistence = StoryState.persistence_enabled
	StoryState.save_path = TEST_SAVE
	StoryState.persistence_enabled = true
	_remove_test_file()
	StoryState.clear_save()


func after_each() -> void:
	_remove_test_file()
	StoryState.persistence_enabled = false
	StoryState.save_path = _original_path
	StoryState.persistence_enabled = _original_persistence
	StoryState.load_game()


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func test_new_game_starts_at_prologue() -> void:
	StoryState.start_new_game()
	assert_true(StoryState.has_save, "nueva historia crea una partida")
	assert_eq(StoryState.scene_key, StoryState.SCENE_PROLOGUE, "empieza en el Prólogo")
	assert_eq(StoryState.stage, 0, "empieza en la etapa 0")
	assert_true(FileAccess.file_exists(TEST_SAVE), "se guarda en disco")


func test_checkpoint_roundtrip() -> void:
	StoryState.start_new_game()
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 2, {"bridge_down": true, "count": 2})
	StoryState.reset_memory()
	assert_true(StoryState.load_game(), "la carga tiene éxito")
	assert_eq(StoryState.scene_key, StoryState.SCENE_ACT1, "restaura la escena")
	assert_eq(StoryState.stage, 2, "restaura la etapa")
	assert_true(bool(StoryState.get_flag("bridge_down")), "restaura los flags")
	assert_eq(int(StoryState.get_flag("count")), 2, "restaura valores numéricos")


func test_completion_marks_stage_four() -> void:
	StoryState.start_new_game()
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 3)
	StoryState.mark_complete()
	StoryState.reset_memory()
	assert_true(StoryState.load_game(), "carga el final")
	assert_eq(StoryState.scene_key, StoryState.SCENE_ACT1, "sigue en el Acto I")
	assert_eq(StoryState.stage, 4, "etapa final 4")


func test_clear_save_deletes_file_and_memory() -> void:
	StoryState.start_new_game()
	StoryState.clear_save()
	assert_false(StoryState.has_save, "no hay partida en memoria")
	assert_false(FileAccess.file_exists(TEST_SAVE), "el archivo se elimina")
	assert_false(StoryState.load_game(), "cargar sin archivo devuelve false")


func test_invalid_scene_is_rejected() -> void:
	var config := ConfigFile.new()
	config.set_value("story", "scene", "escena_invalida")
	config.set_value("story", "stage", 9)
	config.save(TEST_SAVE)
	assert_false(StoryState.load_game(), "una escena desconocida no se carga")
	assert_false(StoryState.has_save, "no queda una partida inválida")


func test_flags_merge_between_checkpoints() -> void:
	StoryState.start_new_game()
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 1, {"a": true})
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 2, {"b": "hola"})
	StoryState.reset_memory()
	StoryState.load_game()
	assert_true(bool(StoryState.get_flag("a")), "conserva flags anteriores")
	assert_eq(String(StoryState.get_flag("b")), "hola", "añade flags nuevos")
