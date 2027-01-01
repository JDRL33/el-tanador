extends "res://tests/test_case.gd"


func test_initial_state() -> void:
	var progress := GameProgress.new()
	assert_true(progress.is_unlocked(GameProgress.CHAPTER_BATTLE), "la batalla siempre está disponible")
	assert_false(progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la pradera empieza bloqueada")
	assert_false(progress.is_completed(GameProgress.CHAPTER_BATTLE), "la batalla empieza sin completar")
	assert_false(progress.is_completed(GameProgress.CHAPTER_PASTURE), "la pradera empieza sin completar")
	assert_false(progress.has_any_progress(), "no hay progreso inicial")


func test_completing_battle_unlocks_pasture() -> void:
	var progress := GameProgress.new()
	var newly_unlocked := progress.complete_chapter(GameProgress.CHAPTER_BATTLE)

	assert_eq(newly_unlocked.size(), 1, "se desbloquea un capítulo")
	assert_eq(newly_unlocked[0], GameProgress.CHAPTER_PASTURE, "se desbloquea la pradera")
	assert_true(progress.is_completed(GameProgress.CHAPTER_BATTLE), "la batalla queda completada")
	assert_true(progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la pradera queda disponible")
	assert_true(progress.has_any_progress(), "hay progreso guardable")


func test_completing_battle_twice_does_not_duplicate_unlocks() -> void:
	var progress := GameProgress.new()
	progress.complete_chapter(GameProgress.CHAPTER_BATTLE)
	var second_unlock := progress.complete_chapter(GameProgress.CHAPTER_BATTLE)

	assert_eq(second_unlock.size(), 0, "no se vuelve a desbloquear nada")
	assert_true(progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la pradera sigue disponible")


func test_completing_pasture_marks_both_chapters() -> void:
	var progress := GameProgress.new()
	progress.complete_chapter(GameProgress.CHAPTER_BATTLE)
	var newly_unlocked := progress.complete_chapter(GameProgress.CHAPTER_PASTURE)

	assert_eq(newly_unlocked.size(), 0, "la pradera no desbloquea nada nuevo")
	assert_true(progress.is_completed(GameProgress.CHAPTER_BATTLE), "batalla completada")
	assert_true(progress.is_completed(GameProgress.CHAPTER_PASTURE), "pradera completada")


func test_unknown_chapter_is_ignored() -> void:
	var progress := GameProgress.new()
	var newly_unlocked := progress.complete_chapter("chapter_that_does_not_exist")

	assert_eq(newly_unlocked.size(), 0, "no se desbloquea nada")
	assert_false(progress.has_any_progress(), "el estado no cambia")
	assert_false(progress.is_unlocked("chapter_that_does_not_exist"), "el capítulo inexistente no existe")


func test_dictionary_and_json_roundtrip() -> void:
	var progress := GameProgress.new()
	progress.complete_chapter(GameProgress.CHAPTER_BATTLE)

	var serialized := JSON.stringify(progress.to_dict())
	var parsed: Variant = JSON.parse_string(serialized)
	assert_true(parsed is Dictionary, "el JSON produce un diccionario")

	var restored := GameProgress.new()
	restored.from_dict(parsed as Dictionary)

	assert_true(restored.is_completed(GameProgress.CHAPTER_BATTLE), "sobrevive la batalla completada")
	assert_true(restored.is_unlocked(GameProgress.CHAPTER_PASTURE), "sobrevive la pradera desbloqueada")
	assert_false(restored.is_completed(GameProgress.CHAPTER_PASTURE), "la pradera sigue sin completar")


func test_from_dict_sanitizes_invalid_data() -> void:
	var progress := GameProgress.new()
	progress.from_dict({
		"unlocked": {
			"battle": false,
			"pasture": false,
			"unknown": true,
		},
		"completed": {
			"pasture": true,
			"unknown": true,
		},
	})

	assert_true(progress.is_unlocked(GameProgress.CHAPTER_BATTLE), "la batalla nunca se bloquea")
	assert_true(progress.is_completed(GameProgress.CHAPTER_PASTURE), "se respeta el dato válido de progreso")
	assert_true(progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "un capítulo completado siempre está desbloqueado")
	assert_false(progress.is_unlocked("unknown"), "los capítulos desconocidos se descartan")


func test_reset_clears_state() -> void:
	var progress := GameProgress.new()
	progress.complete_chapter(GameProgress.CHAPTER_BATTLE)
	progress.complete_chapter(GameProgress.CHAPTER_PASTURE)
	progress.reset()

	assert_false(progress.has_any_progress(), "no queda progreso")
	assert_true(progress.is_unlocked(GameProgress.CHAPTER_BATTLE), "la batalla vuelve a estar disponible")
	assert_false(progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la pradera vuelve a estar bloqueada")
