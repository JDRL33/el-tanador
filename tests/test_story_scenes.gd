extends "res://tests/test_case.gd"

const TEST_SAVE := "user://test_story_scenes.cfg"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const PROLOGUE_SCENE := "res://scenes/story/prologue.tscn"
const ACT1_SCENE := "res://scenes/story/act1_pasture.tscn"

var _original_path := ""
var _original_persistence := true
var _spawned: Array[Node] = []
var _tree: SceneTree


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_original_path = StoryState.save_path
	_original_persistence = StoryState.persistence_enabled
	StoryState.save_path = TEST_SAVE
	StoryState.persistence_enabled = true
	_remove_test_file()
	StoryState.clear_save()
	_spawned.clear()


func after_each() -> void:
	for node in _spawned:
		if is_instance_valid(node):
			node.queue_free()
	_spawned.clear()
	_remove_test_file()
	StoryState.save_path = _original_path
	StoryState.persistence_enabled = _original_persistence
	StoryState.load_game()


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _set_checkpoint(scene_key: StringName, stage: int) -> void:
	StoryState.reset_memory()
	StoryState.has_save = true
	StoryState.scene_key = scene_key
	StoryState.stage = stage
	StoryState.flags = {}


func _spawn(scene_path: String) -> Node:
	var scene := (load(scene_path) as PackedScene).instantiate()
	_tree.root.add_child(scene)
	_spawned.append(scene)
	return scene


func test_menu_offers_new_story_or_continue() -> void:
	StoryState.clear_save()
	var menu := _spawn(MENU_SCENE)
	var continue_button := menu.get_node("%ContinueButton") as Button
	var new_button := menu.get_node("%NewStoryButton") as Button
	assert_false(continue_button.visible, "sin guardado no hay Continuar")
	assert_eq(new_button.text, "Comenzar historia", "invita a comenzar")
	assert_eq(String(new_button.theme_type_variation), "PrimaryButton", "Nueva historia es la acción principal")
	menu.queue_free()

	StoryState.start_new_game()
	var menu2 := _spawn(MENU_SCENE)
	var continue2 := menu2.get_node("%ContinueButton") as Button
	var new2 := menu2.get_node("%NewStoryButton") as Button
	assert_true(continue2.visible, "con guardado aparece Continuar")
	assert_eq(String(continue2.theme_type_variation), "PrimaryButton", "Continuar pasa a ser la acción principal")
	assert_eq(new2.text, "Nueva historia", "el botón cambia de texto")
	assert_eq(String(new2.theme_type_variation), "SecondaryButton", "Nueva historia pasa a secundaria")


func test_prologue_builds_third_person_story_scene() -> void:
	_set_checkpoint(StoryState.SCENE_PROLOGUE, 0)
	var prologue := _spawn(PROLOGUE_SCENE)
	var player := prologue.get_node_or_null("Player")
	var goliath := prologue.get_node_or_null("Goliath")
	var hud := prologue.get_node_or_null("StoryHud")
	assert_true(player != null, "existe el jugador en tercera persona")
	assert_true(goliath != null, "existe Goliat")
	assert_true(hud != null, "existe el HUD de historia")
	assert_true(player.get_camera() != null, "el jugador tiene cámara orbital")
	assert_true(player.model != null, "David tiene modelo visible")
	assert_true(hud.find_child("PauseButton", true, false) != null, "hay botón de menú")
	assert_eq(String(prologue.call("debug_state_name")), "playing", "el Prólogo arranca jugable")
	assert_eq(int(prologue.get("_stones")), 5, "empieza con cinco piedras")

	prologue.call("_pause_game")
	assert_eq(String(prologue.call("debug_state_name")), "paused", "la pausa funciona")
	assert_eq(hud.get_overlay_mode(), "pause", "se muestra el overlay de pausa")
	prologue.call("_resume_game")
	assert_eq(String(prologue.call("debug_state_name")), "playing", "se reanuda la partida")


func test_prologue_charged_aim_assist_hits_forehead() -> void:
	_set_checkpoint(StoryState.SCENE_PROLOGUE, 0)
	var prologue := _spawn(PROLOGUE_SCENE)
	var player := prologue.get_node("Player")
	var goliath := prologue.get_node("Goliath")
	# The opening cinematic is deferred; aiming works directly on the scene.
	_aim_player_at(player, goliath.get_weak_point_position())
	assert_true(bool(prologue.call("_is_aiming_near_forehead")), "la frente entra en el cono de puntería")
	prologue.call("_on_sling_released", 1.0)
	assert_eq(int(prologue.get("_stones")), 4, "lanzar consume una piedra")
	var active: Dictionary = prologue.get("_active_stone")
	assert_false(active.is_empty(), "la piedra está en vuelo")
	var steps := 0
	while not (prologue.get("_active_stone") as Dictionary).is_empty() and steps < 150:
		prologue.call("_step_active_stone", 1.0 / 60.0)
		steps += 1
	assert_true((prologue.get("_active_stone") as Dictionary).is_empty(), "la piedra termina su vuelo")
	assert_eq(goliath.hp, 60, "el impacto guiado en la frente inflige 40 de daño")
	assert_eq(goliath.phase, 2, "Goliat pasa a la fase 2")
	assert_true(bool(player.sling_available), "la honda vuelve a estar disponible")


func test_act1_stage0_flock_tutorial_advances_to_stage1() -> void:
	_set_checkpoint(StoryState.SCENE_ACT1, 0)
	var act1 := _spawn(ACT1_SCENE)
	var player := act1.get_node("Player")
	var sheep: Array = act1.get("_sheep")
	var lamb = act1.get("_lamb")
	assert_eq(int(act1.get("_stage")), 0, "arranca en la etapa 0")
	assert_eq(sheep.size(), 3, "hay tres ovejas en el rebaño")
	assert_true(lamb != null and bool(lamb.is_lamb), "hay un corderito")
	assert_false(bool(act1.get("_seal_active")), "el sello aún no está activo")
	assert_false(lamb.penned, "el corderito está perdido")

	# Calling the flock makes nearby sheep follow David.
	act1.call("_call_sheep")
	var following := 0
	for s in sheep:
		if s._follow_target == player:
			following += 1
	assert_true(following >= 2, "las ovejas cercanas responden a la llamada")

	# Walking the three sheep into the fold triggers stage 1 and the seal.
	for i in sheep.size():
		sheep[i].position = act1.FOLD_CENTER + Vector3(0.1 * i, 0.0, 0.0)
		act1.call("_check_fold_progress")
	assert_eq(int(act1.get("_stage")), 1, "las tres ovejas completan la etapa 0")
	assert_eq(StoryState.stage, 1, "el checkpoint de etapa 1 se guarda")
	assert_true(bool(act1.get("_seal_active")), "el sello del puente se activa")
	assert_true(act1.get_node("BridgeSeal").visible, "el sello se muestra")


func test_act1_stage1_bridge_puzzle_then_wolf() -> void:
	_set_checkpoint(StoryState.SCENE_ACT1, 1)
	var act1 := _spawn(ACT1_SCENE)
	var player := act1.get_node("Player")
	var lamb = act1.get("_lamb")
	var seal_pos: Vector3 = act1.SEAL_POS
	assert_eq(int(act1.get("_stage")), 1, "escena restaurada en etapa 1")
	assert_false(lamb.penned, "el corderito sigue al otro lado")
	assert_true(bool(act1.get("_seal_active")), "el sello está activo")

	# Aim from the bank, charge and throw: the guided stone must break the seal.
	player.position = Vector3(5.0, 0.0, 4.6)
	player.global_position = player.position
	_aim_player_at(player, seal_pos)
	assert_true(bool(act1.call("_is_wolf_targetable")) == false, "sin lobo todavía")
	act1.call("_on_sling_released", 1.0)
	var steps := 0
	while not (act1.get("_active_stone") as Dictionary).is_empty() and steps < 150:
		act1.call("_step_active_stone", 1.0 / 60.0)
		steps += 1
	assert_eq(int(act1.get("_stage")), 2, "romper el sello lleva a la etapa 2")
	assert_eq(StoryState.stage, 2, "se guarda el checkpoint de etapa 2")
	assert_false(bool(act1.get("_seal_active")), "el sello queda roto")
	assert_true(lamb._follow_target == player, "el corderito empieza a seguir a David")

	# The wolf spawns in stage 2 and flees after two stones.
	act1.call("_spawn_wolf")
	var wolf = act1.get("_wolf")
	assert_true(wolf != null, "el lobo aparece en la etapa 2")
	assert_eq(int(act1.get("_stage")), 2, "sigue en etapa 2 con el lobo activo")
	wolf.take_stone_hit()
	assert_eq(int(act1.get("_wolf_hits")), 1, "primer impacto registrado")
	assert_eq(int(act1.get("_stage")), 2, "el lobo aún no huye con un impacto")
	wolf.take_stone_hit()
	assert_eq(int(act1.get("_stage")), 3, "el segundo impacto ahuyenta al lobo")
	assert_eq(StoryState.stage, 3, "se guarda el checkpoint de etapa 3")


func test_act1_stage3_lamb_in_fold_triggers_anointing_and_end() -> void:
	_set_checkpoint(StoryState.SCENE_ACT1, 3)
	var act1 := _spawn(ACT1_SCENE)
	var hud := act1.get_node("StoryHud")
	var lamb = act1.get("_lamb")
	assert_eq(int(act1.get("_stage")), 3, "escena restaurada en etapa 3")
	assert_false(lamb.penned, "el corderito aún no está en el redil")
	assert_false(bool(act1.get("_in_cinematic")), "no hay cinemática al entrar")

	lamb.position = act1.FOLD_CENTER
	act1.call("_check_fold_progress")
	assert_true(bool(act1.get("_in_cinematic")), "la unción comienza al entrar el corderito")
	assert_true(act1.get("_cinematic").is_playing(), "la cinemática está reproduciéndose")
	assert_true(hud.is_in_cinematic(), "el HUD entra en modo cine")
	act1.get("_cinematic").skip()
	assert_eq(String(act1.call("debug_state_name")), "complete", "la escena queda completada")
	assert_eq(int(act1.get("_stage")), 4, "etapa final 4")
	assert_eq(StoryState.stage, 4, "checkpoint final guardado")
	assert_true(hud.is_overlay_visible(), "se muestra el overlay de Fin de demo")
	assert_eq(hud.get_overlay_mode(), "end", "el overlay es el final")


func test_act1_stage4_restores_completed_state() -> void:
	_set_checkpoint(StoryState.SCENE_ACT1, 4)
	var act1 := _spawn(ACT1_SCENE)
	var hud := act1.get_node("StoryHud")
	assert_eq(String(act1.call("debug_state_name")), "complete", "la escena carga completada")
	assert_true(hud.is_overlay_visible(), "se muestra el overlay final")
	assert_eq(hud.get_overlay_mode(), "end", "el overlay es el final")
	assert_true(bool(act1.get("_lamb").penned), "el corderito figura en el redil")
	assert_false(bool(act1.get_node("Player").input_enabled), "el jugador no puede moverse tras el final")


func test_act1_wolf_lunge_and_defeat_overlay() -> void:
	_set_checkpoint(StoryState.SCENE_ACT1, 2)
	var act1 := _spawn(ACT1_SCENE)
	var player := act1.get_node("Player")
	var hud := act1.get_node("StoryHud")
	act1.call("_spawn_wolf")
	# A lunge onto David's position deals damage.
	act1.call("_on_wolf_lunge", player.position, 1.6, 15)
	assert_eq(player.health, 85, "la embestida del lobo resta 15 de vida")
	# Dashing grants brief invulnerability.
	player.set("_invulnerable_left", 0.0)
	player.request_dash()
	var before: int = player.health
	act1.call("_on_wolf_lunge", player.position, 1.6, 15)
	assert_eq(player.health, before, "durante la esquiva no se recibe daño")

	# Defeat overlay without triggering a scene transition.
	player.set("_invulnerable_left", 0.0)
	player.apply_damage(200)
	assert_eq(String(act1.call("debug_state_name")), "defeat", "la vida a cero lleva a derrota")
	assert_true(hud.is_overlay_visible(), "se muestra el overlay de derrota")
	assert_eq(hud.get_overlay_mode(), "defeat", "el overlay es el de derrota")


func test_story_hud_touch_mode_and_end_card() -> void:
	_set_checkpoint(StoryState.SCENE_ACT1, 0)
	var act1 := _spawn(ACT1_SCENE)
	var hud := act1.get_node("StoryHud")
	act1.call("_switch_to_touch_mode")
	assert_true(hud.is_touch_mode(), "el HUD cambia a modo táctil")
	var touch_controls := hud.find_child("TouchControls", true, false) as Control
	assert_true(touch_controls != null and touch_controls.visible, "se muestran los controles táctiles")
	assert_true(hud.find_child("SlingButton", true, false) != null, "existe HONDA")
	assert_true(hud.find_child("DashButton", true, false) != null, "existe ESQUIVA")
	assert_true(hud.find_child("InteractButton", true, false) != null, "existe el botón contextual")
	hud.set_stones(3, 5)
	var count_label := hud.get("_stones_label") as Label
	assert_eq(count_label.text, "3 / 5", "el contador de piedras se actualiza")
	hud.show_pause_overlay()
	assert_eq(hud.get_overlay_mode(), "pause", "el overlay de pausa se muestra")
	hud.hide_overlay()
	assert_false(hud.is_overlay_visible(), "el overlay se oculta")


func test_narrator_lines_have_voice_audio() -> void:
	var sources := {
		"res://scripts/story/prologue.gd": ["OPENING_LINES", "VICTORY_LINES"],
		"res://scripts/story/pasture_act.gd": ["ANOINTING_LINES"],
	}
	var checked := 0
	for script_path in sources.keys():
		var script_res := load(script_path) as GDScript
		assert_true(script_res != null, "se carga %s" % script_path)
		var constants: Dictionary = script_res.get_script_constant_map()
		for constant_name in sources[script_path]:
			var lines: Array = constants.get(constant_name, [])
			assert_true(lines.size() >= 3, "%s tiene líneas de narración" % constant_name)
			for line in lines:
				var audio_path := String(line.get("audio", ""))
				assert_true(audio_path.begins_with("res://audio/narration/"), "%s referencia una narración grabada" % constant_name)
				assert_true(ResourceLoader.exists(audio_path), "existe el audio %s" % audio_path)
				var stream := load(audio_path) as AudioStream
				assert_true(stream != null, "se carga %s" % audio_path)
				if stream != null:
					assert_true(float(line.get("duration", 0.0)) >= stream.get_length() + 0.2, "la línea dura al menos lo que su voz (%s)" % audio_path)
				checked += 1
	assert_eq(checked, 11, "se revisaron las once líneas narradas del slice")


# --- Helpers ----------------------------------------------------------------

func _aim_player_at(player: Node3D, target: Vector3) -> void:
	player.set("_aim_blend", 1.0)
	for i in 10:
		player.call("_update_camera", 0.016)
		var cam: Camera3D = player.get_camera()
		var direction := (target - cam.global_position).normalized()
		player.camera_yaw = atan2(-direction.x, -direction.z)
		player.camera_pitch = asin(clampf(direction.y, -1.0, 1.0))
	player.call("_update_camera", 0.016)
