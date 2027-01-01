extends "res://tests/test_case.gd"

const BATTLE_SCENE := "res://scenes/game/valley_of_elah.tscn"

var _tree: SceneTree
var _battle: Node3D
var _original_persistence: bool
var _original_save_path: String


func before_each() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_original_persistence = GameState.persistence_enabled
	_original_save_path = GameState.save_path
	GameState.persistence_enabled = false
	GameState.progress.reset()

	_battle = (load(BATTLE_SCENE) as PackedScene).instantiate()
	_tree.root.add_child(_battle)


func after_each() -> void:
	if _battle != null and is_instance_valid(_battle):
		_battle.queue_free()
	GameState.persistence_enabled = _original_persistence
	GameState.save_path = _original_save_path
	GameState.progress.reset()


func test_battle_builds_core_nodes_and_hud() -> void:
	var player := _battle.get_node_or_null("Player")
	var goliath := _battle.get_node_or_null("Goliath")
	var arena := _battle.get_node_or_null("Arena")
	var hud := _battle.get_node_or_null("BattleHud")
	assert_true(player != null, "existe el jugador")
	assert_true(goliath != null, "existe Goliat")
	assert_true(arena != null, "existe la arena")
	assert_true(hud != null, "existe el HUD de batalla")

	assert_true(player.get_camera() != null, "el jugador tiene cámara en primera persona")
	assert_eq(player.health, 100, "David empieza con 100 de vida")
	assert_true(player.sling_available, "la honda está disponible al empezar")
	assert_eq(goliath.hp, 100, "Goliat empieza con 100 de vitalidad")
	assert_eq(goliath.phase, 1, "Goliat empieza en fase 1")
	assert_eq(_battle.debug_state_name(), "playing", "la batalla arranca en juego")

	if hud != null:
		assert_true(hud.find_child("SlingButton", true, false) != null, "existe el botón táctil de la honda")
		assert_true(hud.find_child("DashButton", true, false) != null, "existe el botón táctil de esquiva")
		assert_true(hud.find_child("MoveJoystick", true, false) != null, "existe el joystick virtual")
		var touch_controls := hud.find_child("TouchControls", true, false) as Control
		assert_true(touch_controls != null and not touch_controls.visible, "los controles táctiles empiezan ocultos en escritorio/headless")


func test_forehead_hits_advance_phases_and_defeat_goliath() -> void:
	var goliath := _battle.get_node("Goliath")
	var hud := _battle.get_node("BattleHud")

	var first: Dictionary = goliath.apply_stone_hit("forehead")
	assert_eq(int(first["damage"]), 40, "la frente inflige 40 de daño")
	assert_eq(goliath.hp, 60, "la primera piedra deja a Goliat en 60")
	assert_eq(goliath.phase, 2, "la primera piedra lo lleva a la fase 2")
	assert_true(bool(first["phase_changed"]), "se notifica el cambio de fase")
	assert_false(bool(first["defeated"]), "aún no cae")

	var second: Dictionary = goliath.apply_stone_hit("forehead")
	assert_eq(goliath.hp, 20, "la segunda piedra lo deja en 20")
	assert_eq(goliath.phase, 3, "la segunda piedra lo lleva a la fase 3")
	assert_true(bool(second["phase_changed"]), "se notifica el paso a la fase 3")
	assert_false(bool(second["defeated"]), "sigue en pie")

	var third: Dictionary = goliath.apply_stone_hit("forehead")
	assert_true(bool(third["defeated"]), "la tercera piedra en la frente lo derriba")
	assert_eq(goliath.hp, 0, "la vitalidad llega a cero")
	assert_false(goliath.is_alive(), "Goliat queda fuera de combate")
	assert_true(GameState.progress.is_completed(GameProgress.CHAPTER_BATTLE), "la victoria completa el capítulo I")
	assert_true(GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la victoria desbloquea la pradera")
	assert_eq(_battle.debug_state_name(), "victory", "la batalla pasa a estado de victoria")

	var overlay_primary := hud.find_child("OverlayPrimaryButton", true, false) as Button
	assert_true(overlay_primary != null, "el overlay de victoria tiene botón principal")


func test_body_hits_cannot_finish_goliath() -> void:
	var goliath := _battle.get_node("Goliath")
	var last_result: Dictionary = {}
	for i in 12:
		last_result = goliath.apply_stone_hit("body")

	assert_eq(goliath.hp, 1, "la armadura nunca reduce la vitalidad por debajo de 1")
	assert_false(bool(last_result["defeated"]), "los golpes de cuerpo no derriban a Goliat")
	assert_true(goliath.is_alive(), "Goliat sigue en pie")
	assert_eq(goliath.phase, 3, "los golpes de cuerpo sí lo llevan a la fase 3")

	var final_hit: Dictionary = goliath.apply_stone_hit("forehead")
	assert_true(bool(final_hit["defeated"]), "solo la frente permite rematarlo")
	assert_false(goliath.is_alive(), "cae con el impacto en la frente")


func test_shield_hit_is_deflected() -> void:
	var goliath := _battle.get_node("Goliath")
	var result: Dictionary = goliath.apply_stone_hit("shield")
	assert_eq(int(result["damage"]), 0, "el escudo no recibe daño")
	assert_eq(goliath.hp, 100, "la vitalidad no cambia")
	assert_eq(goliath.phase, 1, "la fase no cambia")
	assert_false(bool(result["defeated"]), "no hay victoria")
	assert_eq(_battle.debug_state_name(), "playing", "la batalla continúa")


func test_charge_aim_assist_hits_the_forehead() -> void:
	var player := _battle.get_node("Player")
	var goliath := _battle.get_node("Goliath")
	_aim_player_at(player, goliath.get_weak_point_position())
	assert_true(bool(_battle.call("_is_aiming_near_forehead")), "la frente está dentro del cono de puntería")

	_battle.call("_on_sling_released", 1.0)
	assert_eq(int(_battle.get("_stones")), 4, "lanzar consume una piedra")
	assert_false(bool(_active_stone_dict().is_empty()), "hay una piedra en vuelo")

	var steps := 0
	while not _active_stone_dict().is_empty() and steps < 120:
		_battle.call("_step_active_stone", 1.0 / 60.0)
		steps += 1

	assert_true(_active_stone_dict().is_empty(), "la piedra termina su vuelo")
	assert_eq(goliath.hp, 60, "la piedra guiada impacta en la frente (40 de daño)")
	assert_eq(goliath.phase, 2, "el impacto en la frente cambia a la fase 2")
	assert_true(bool(player.sling_available), "la honda vuelve a estar disponible tras resolverse el tiro")


func test_ammo_throws_block_in_flight_and_brook_refill() -> void:
	var player := _battle.get_node("Player")
	var arena := _battle.get_node("Arena")

	# A second throw is ignored while the first stone is still flying.
	_battle.call("_on_sling_released", 0.2)
	assert_eq(int(_battle.get("_stones")), 4, "primer lanzamiento consume una piedra")
	_battle.call("_on_sling_released", 0.2)
	assert_eq(int(_battle.get("_stones")), 4, "no se puede lanzar otra piedra mientras vuela la anterior")
	_battle.call("_resolve_stone", "miss", Vector3.ZERO)

	for i in 4:
		_battle.call("_on_sling_released", 0.2)
		_battle.call("_resolve_stone", "miss", Vector3.ZERO)
	assert_eq(int(_battle.get("_stones")), 0, "tras cinco lanzamientos no quedan piedras")
	assert_false(bool(player.sling_available), "sin piedras la honda queda deshabilitada")
	assert_false(bool(player.charging), "no se puede cargar la honda sin piedras")
	_battle.call("_on_sling_released", 0.5)
	assert_eq(int(_battle.get("_stones")), 0, "no se lanza nada con el carcaj vacío")

	# Walking into the brook refills the five smooth stones.
	player.position = arena.brook_center
	_battle.call("_physics_process", 0.016)
	assert_eq(int(_battle.get("_stones")), 5, "el arroyo recarga las cinco piedras")
	assert_true(bool(player.sling_available), "la honda vuelve a estar disponible")


func test_player_damage_invulnerability_and_defeat_overlay() -> void:
	var player := _battle.get_node("Player")
	var goliath := _battle.get_node("Goliath")
	var hud := _battle.get_node("BattleHud")

	_battle.call("_damage_player", 30)
	assert_eq(player.health, 70, "David recibe 30 de daño")
	assert_true(player.is_invulnerable(), "tras el golpe hay una ventana de invulnerabilidad")
	_battle.call("_damage_player", 30)
	assert_eq(player.health, 70, "el segundo golpe inmediato no aplica")

	_battle.call("debug_apply_player_damage", 30, true)
	assert_eq(player.health, 40, "el daño posterior sí se aplica")
	_battle.call("debug_apply_player_damage", 50, true)
	assert_eq(player.health, 0, "la vida llega a cero")
	assert_eq(_battle.debug_state_name(), "defeat", "la batalla pasa a derrota")
	assert_false(player.input_enabled, "el jugador deja de responder")
	assert_false(goliath.active, "Goliat detiene sus ataques")
	assert_true(hud.is_overlay_visible(), "se muestra el overlay de derrota")
	assert_eq(hud.get_overlay_mode(), "defeat", "el overlay es el de derrota")


func test_pause_freezes_and_resume_restores_the_battle() -> void:
	var player := _battle.get_node("Player")
	var goliath := _battle.get_node("Goliath")
	var hud := _battle.get_node("BattleHud")

	_battle.call("_pause_game")
	assert_eq(_battle.debug_state_name(), "paused", "la batalla queda en pausa")
	assert_false(player.input_enabled, "el jugador no responde en pausa")
	assert_false(goliath.active, "Goliat no actúa en pausa")
	assert_true(hud.is_overlay_visible(), "se muestra el overlay de pausa")
	assert_eq(hud.get_overlay_mode(), "pause", "el overlay es el de pausa")

	_battle.call("_resume_game")
	assert_eq(_battle.debug_state_name(), "playing", "la batalla se reanuda")
	assert_true(player.input_enabled, "el jugador vuelve a responder")
	assert_true(goliath.active, "Goliat vuelve a actuar")
	assert_false(hud.is_overlay_visible(), "se oculta el overlay")


func test_debug_force_victory_shows_victory_overlay() -> void:
	var hud := _battle.get_node("BattleHud")
	_battle.debug_force_victory(true)
	assert_eq(_battle.debug_state_name(), "victory", "la batalla termina en victoria")
	assert_true(hud.is_overlay_visible(), "se muestra el overlay de victoria")
	assert_eq(hud.get_overlay_mode(), "victory", "el overlay es el de victoria")
	assert_true(GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE), "la pradera queda desbloqueada")


func test_touch_mode_shows_mobile_controls() -> void:
	var hud := _battle.get_node("BattleHud")
	var player := _battle.get_node("Player")
	_battle.call("_switch_to_touch_mode")
	assert_true(hud.is_touch_mode(), "el HUD entra en modo táctil")
	var touch_controls := hud.find_child("TouchControls", true, false) as Control
	assert_true(touch_controls != null and touch_controls.visible, "se muestran los controles táctiles")

	# Touch controls are wired through the HUD signals.
	_battle.call("_on_move_changed", Vector2(0.0, -1.0))
	var touch_move: Vector2 = player.get("_touch_move")
	assert_true(touch_move.is_equal_approx(Vector2(0.0, -1.0)), "el joystick mueve al jugador")
	hud.emit_signal("sling_pressed")
	assert_true(player.charging, "mantener la honda táctil empieza la carga")
	hud.emit_signal("sling_released")
	assert_false(player.charging, "soltar la honda táctil termina la carga")
	assert_eq(int(_battle.get("_stones")), 4, "soltar la honda táctil lanza una piedra")
	hud.emit_signal("dash_pressed")
	assert_false(player.is_dash_ready(), "el botón de esquiva inicia el enfriamiento")


# --- Helpers ----------------------------------------------------------------

func _active_stone_dict() -> Dictionary:
	var value: Variant = _battle.get("_active_stone")
	if value is Dictionary:
		return value as Dictionary
	return {}


func _aim_player_at(player: Node3D, target: Vector3) -> void:
	var origin: Vector3 = player.get_aim_origin()
	var direction := target - origin
	var horizontal := Vector2(direction.x, direction.z).length()
	player.yaw = atan2(-direction.x, -direction.z)
	player.pitch = atan2(direction.y, maxf(horizontal, 0.001))
	player.call("_apply_view_rotation")
