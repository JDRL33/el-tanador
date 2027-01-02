extends Node3D

## Prologue: third-person battle against Goliath, framed by the narrator.
## Victory plays an in-engine cinematic, a title card and transitions to Act I.

enum BattleState { PLAYING, VICTORY, DEFEAT }

const PlayerScript := preload("res://scripts/game/third_person_player.gd")
const GoliathScript := preload("res://scripts/game/goliath.gd")
const ArenaScript := preload("res://scripts/game/battle_arena.gd")
const HudScript := preload("res://scripts/ui/story_hud.gd")

const MAX_STONES := 5
const STONE_RADIUS := 0.12
const GRAVITY := 9.8
const CHARGE_LOCK_THRESHOLD := 0.72
const AIM_CONE_TOUCH_DEG := 9.0
const AIM_CONE_DESKTOP_DEG := 6.0
const PLAYER_HIT_RADIUS := 0.35
const ARENA_CENTER := Vector3.ZERO
const PLAYER_SPAWN := Vector3(0.0, 0.0, 5.6)
const GOLIATH_SPAWN := Vector3(0.0, 0.0, -3.8)

const NARRATION_DIR := "res://audio/narration/"
const OPENING_LINES := [
	{"text": "En el valle de Ela, los ejércitos de Israel y de los filisteos se enfrentaban. Salió entonces un hombre de Gat, llamado Goliat, cuyo nombre llenaba de espanto a todo el campamento.", "duration": 12.45, "audio": NARRATION_DIR + "prologue_open_1.wav"},
	{"text": "Durante cuarenta días desafió al ejército de Israel; pero nadie se atrevía a responderle.", "duration": 6.4, "audio": NARRATION_DIR + "prologue_open_2.wav"},
	{"text": "Entonces David, el pastor de Belén, tomó su honda y cinco piedras lisas del arroyo.", "duration": 6.35, "audio": NARRATION_DIR + "prologue_open_3.wav"},
]

const VICTORY_LINES := [
	{"text": "Y David metió la mano en su saco, tomó una piedra y la lanzó con la honda. La piedra hirió al filisteo en la frente, y el gigante cayó sobre su rostro en tierra.", "duration": 11.75, "audio": NARRATION_DIR + "victory_1.wav"},
	{"text": "Así venció David al gigante aquel día, con una honda y una piedra.", "duration": 5.6, "audio": NARRATION_DIR + "victory_2.wav"},
	{"text": "Pero su historia no comenzó en este valle. Comenzó años antes, en las colinas de Belén, cuando aún cuidaba las ovejas de su padre.", "duration": 9.75, "audio": NARRATION_DIR + "victory_3.wav"},
]

var _state: int = BattleState.PLAYING
var _paused := false
var _in_cinematic := false
var _debug_fast_forward := false
var _transitioning_out := false
var _opening_played := false

var _arena
var _player
var _goliath
var _hud
var _cinematic: CinematicDirector

var _stones := MAX_STONES
var _active_stone: Dictionary = {}
var _stone_node: MeshInstance3D
var _stone_material: ShaderMaterial

var _touch_mode := false
var _look_touch_index := -1

var _telegraph_root: Node3D
var _telegraph_visual: Node3D
var _telegraph_active := false
var _telegraph_struck := false
var _telegraph_elapsed := 0.0
var _telegraph_duration := 1.0
var _telegraph_materials: Array[StandardMaterial3D] = []
var _telegraph_base_colors: Array[Color] = []


func _ready() -> void:
	_touch_mode = _detect_touch_mode()
	_build_world()
	_build_player()
	_build_goliath()
	_build_hud()
	_cinematic = CinematicDirector.new()
	_cinematic.name = "CinematicDirector"
	add_child(_cinematic)

	Audio.play_music("prologue")
	Audio.play_ambient("wind_valley")
	_hud.set_boss_visible(true)
	_hud.set_reticle_visible(false)
	_hud.set_objective("PRÓLOGO · EL VALLE DE ELA", "Apunta a la frente de Goliat y lanza la honda")
	_refresh_sling_availability()
	_play_opening.call_deferred()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _parse_touch_mode() -> bool:
	if OS.get_cmdline_user_args().has("--touch-ui"):
		return true
	if OS.has_feature("android") or OS.has_feature("ios"):
		return true
	return DisplayServer.is_touchscreen_available()


func _detect_touch_mode() -> bool:
	return _parse_touch_mode()


# --- Setup ------------------------------------------------------------------

func _build_world() -> void:
	_arena = ArenaScript.new()
	_arena.name = "Arena"
	add_child(_arena)
	# The brook already has its ring and light pillar; the floating label only
	# gets clipped at the edge of the cinematic and combat framing.
	_set_arena_label_visible(false)
	_telegraph_root = Node3D.new()
	_telegraph_root.name = "Telegraphs"
	add_child(_telegraph_root)


func _build_player() -> void:
	_player = PlayerScript.new()
	_player.name = "Player"
	_player.position = PLAYER_SPAWN
	_player.touch_mode = _touch_mode
	_player.bounds_center = ARENA_CENTER
	_player.bounds_radius = 11.4
	_player.camera_yaw = 0.0
	_player.camera_pitch = 0.11
	add_child(_player)
	_player.sling_released.connect(_on_sling_released)
	_player.damaged.connect(_on_player_damaged)
	_player.died.connect(_on_player_defeated)
	_player.dash_started.connect(func() -> void: _hud.set_dash_ready(false))


func _build_goliath() -> void:
	_goliath = GoliathScript.new()
	_goliath.name = "Goliath"
	_goliath.position = GOLIATH_SPAWN
	_goliath.rotation.y = 0.0
	_goliath.target = _player
	_goliath.arena_center = ARENA_CENTER
	_goliath.arena_radius = float(_arena.arena_radius) - 1.2
	add_child(_goliath)
	_goliath.attack_telegraphed.connect(_on_attack_telegraphed)
	_goliath.attack_struck.connect(_on_attack_struck)
	_goliath.attack_finished.connect(_on_attack_finished)
	_goliath.damaged.connect(_on_goliath_damaged)
	_goliath.phase_changed.connect(_on_goliath_phase_changed)
	_goliath.exposed_changed.connect(_on_goliath_exposed_changed)
	_goliath.defeated.connect(_on_goliath_defeated)


func _build_hud() -> void:
	_hud = HudScript.new()
	_hud.name = "StoryHud"
	add_child(_hud)
	_hud.set_touch_mode(_touch_mode)
	_hud.set_player_values(_player.health, _player.max_health)
	_hud.set_boss_values(_goliath.hp, _goliath.MAX_HP, _goliath.phase)
	_hud.set_stones(_stones, MAX_STONES)
	_hud.set_dash_ready(true)
	_hud.move_changed.connect(_on_move_changed)
	_hud.sling_pressed.connect(_on_sling_pressed)
	_hud.sling_released.connect(_on_sling_released_ui)
	_hud.dash_pressed.connect(_on_dash_pressed)
	_hud.pause_pressed.connect(_pause_game)
	_hud.overlay_primary_pressed.connect(_on_overlay_primary_pressed)
	_hud.overlay_secondary_pressed.connect(_on_overlay_secondary_pressed)


# --- Opening & cinematics ---------------------------------------------------

func _play_opening() -> void:
	if _state != BattleState.PLAYING:
		return
	_goliath.active = false
	var gpos: Vector3 = _goliath.global_position
	var shots := [
		{"from": Vector3(3.4, 5.9, 12.6), "to": Vector3(1.7, 3.25, 10.8), "look_from": Vector3(0.0, 2.45, -3.8), "look_to": Vector3(0.0, 2.6, -3.8), "fov_from": 52.0, "fov_to": 46.0, "duration": 12.45},
		{"from": Vector3(-5.0, 1.0, 1.8), "to": Vector3(-3.0, 1.4, 0.4), "look_from": Vector3(0.0, 3.3, -3.8), "look_to": Vector3(0.0, 3.0, -3.8), "fov_from": 46.0, "fov_to": 41.0, "duration": 6.4},
		{"from": Vector3(1.9, 2.0, 9.8), "to": Vector3(1.0, 1.85, 8.4), "look_from": Vector3(0.0, 1.9, -3.8), "look_to": Vector3(0.0, 2.1, -3.8), "fov_from": 46.0, "fov_to": 49.0, "duration": 6.35},
	]
	await _run_cinematic(shots, OPENING_LINES, true)
	_opening_played = true
	if _debug_fast_forward or _transitioning_out or _state != BattleState.PLAYING:
		return
	_player.set_cinematic_mode(false)
	_goliath.active = true
	_player.capture_pointer()
	_hud.set_reticle_visible(true)
	_hud.show_toast("Un solo tiro a la frente. Carga al máximo y suelta cuando Goliat baje la guardia.", 4.2)


func _set_arena_label_visible(value: bool) -> void:
	if _arena == null:
		return
	var label := _arena.find_child("BrookLabel", true, false) as Label3D
	if label != null:
		label.visible = value


func _run_cinematic(shots: Array, lines: Array, allow_skip: bool = true) -> bool:
	_in_cinematic = true
	_look_touch_index = -1
	_set_arena_label_visible(false)
	_player.set_cinematic_mode(true)
	_goliath.active = false
	_hud.set_reticle_visible(false)
	_hud.set_interact_prompt("")
	_cinematic.play(shots, lines, _hud, allow_skip)
	var skipped: bool = await _cinematic.finished
	_in_cinematic = false
	return skipped


func _play_victory_sequence() -> void:
	if _debug_fast_forward or _transitioning_out:
		return
	var dp: Vector3 = _player.global_position
	var gp: Vector3 = _goliath.global_position
	var shots := [
		{"from": Vector3(4.8, 1.2, gp.z + 7.2), "to": Vector3(3.4, 1.5, gp.z + 6.2), "look_from": Vector3(gp.x, 2.4, gp.z), "look_to": Vector3(gp.x, 0.9, gp.z - 1.0), "fov_from": 46.0, "fov_to": 40.0, "duration": 11.75},
		{"from": Vector3(dp.x + 3.4, 1.55, dp.z + 2.4), "to": Vector3(dp.x + 2.3, 1.45, dp.z + 1.7), "look_from": dp + Vector3(0.0, 1.35, 0.0), "look_to": dp + Vector3(0.0, 1.3, 0.0), "fov_from": 42.0, "fov_to": 38.0, "duration": 5.6},
		{"from": Vector3(-2.8, 2.4, dp.z + 0.6), "to": Vector3(-4.6, 7.5, dp.z + 4.0), "look_from": Vector3(0.0, 1.4, -1.0), "look_to": Vector3(0.0, 5.6, -8.0), "fov_from": 50.0, "fov_to": 56.0, "duration": 9.75},
	]
	await _run_cinematic(shots, VICTORY_LINES, true)
	if _debug_fast_forward or _transitioning_out:
		return
	await _hud.fade_out(0.45, Color("e8c188"))
	if _debug_fast_forward or _transitioning_out:
		return
	await _hud.show_title_card("AÑOS ANTES", "EL TAÑADOR", "LA HISTORIA DE DAVID", 2.1, 0.3)
	if _debug_fast_forward or _transitioning_out:
		return
	_finish_prologue_to_act1()


func _finish_prologue_to_act1() -> void:
	if _transitioning_out:
		return
	_transitioning_out = true
	Audio.stop_narration()
	StoryState.save_checkpoint(StoryState.SCENE_ACT1, 0)
	SceneRouter.go_to_act1()


# --- Input ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_handle_back()
		return
	if _state != BattleState.PLAYING or _paused or _in_cinematic:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not _touch_mode:
			_switch_to_touch_mode()
		if touch.pressed and _look_touch_index == -1:
			_look_touch_index = touch.index
		elif not touch.pressed and touch.index == _look_touch_index:
			_look_touch_index = -1
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _look_touch_index:
			_player.touch_look(drag.relative)
		get_viewport().set_input_as_handled()


func _switch_to_touch_mode() -> void:
	if _touch_mode:
		return
	_touch_mode = true
	_player.touch_mode = true
	_player.set_touch_move(Vector2.ZERO)
	_hud.set_touch_mode(true)
	_player.release_pointer()


func _handle_back() -> void:
	if _in_cinematic:
		_cinematic.skip()
		return
	if _state == BattleState.PLAYING:
		if _paused:
			_resume_game()
		else:
			_pause_game()
	elif _state == BattleState.DEFEAT:
		_go_to_menu()


func _on_move_changed(direction: Vector2) -> void:
	if _state == BattleState.PLAYING and not _paused and not _in_cinematic and _touch_mode:
		_player.set_touch_move(direction)


func _on_sling_pressed() -> void:
	if _state == BattleState.PLAYING and not _paused and not _in_cinematic and _touch_mode:
		_player.touch_sling_down()


func _on_sling_released_ui() -> void:
	if _touch_mode:
		_player.touch_sling_up()


func _on_dash_pressed() -> void:
	if _state == BattleState.PLAYING and not _paused and not _in_cinematic and _touch_mode:
		_player.touch_dash()


func _on_overlay_primary_pressed() -> void:
	if _state == BattleState.DEFEAT:
		Audio.stop_narration()
		SceneRouter.restart_current_scene()
	elif _paused:
		_resume_game()


func _on_overlay_secondary_pressed() -> void:
	_go_to_menu()


func _go_to_menu() -> void:
	_input_off()
	Audio.stop_narration()
	SceneRouter.go_to_menu()


func _input_off() -> void:
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_sling_available(false)
	_player.release_pointer()


# --- Frame updates ----------------------------------------------------------

func _process(delta: float) -> void:
	if _state == BattleState.PLAYING and not _paused and not _in_cinematic:
		_update_telegraph_animation(delta)
		_update_reticle_and_dash()
		_update_objective()
	else:
		_hud.set_reticle(0.0, false, false)


func _physics_process(delta: float) -> void:
	if _state != BattleState.PLAYING or _paused or _in_cinematic:
		return
	if _active_stone.is_empty() and _stones < MAX_STONES:
		if Ballistics.planar_distance(_player.position, _arena.brook_center) <= float(_arena.brook_radius):
			_stones = MAX_STONES
			_hud.set_stones(_stones, MAX_STONES)
			_hud.show_toast("Cinco piedras lisas del arroyo", 1.6)
			Audio.play_sfx("refill", -2.0)
			_refresh_sling_availability()
	if not _active_stone.is_empty():
		_step_active_stone(delta)


func _update_objective() -> void:
	var kicker := "PRÓLOGO · EL VALLE DE ELA"
	var text := ""
	if _stones <= 0 and _active_stone.is_empty():
		text = "Sin piedras · Vuelve al arroyo"
	elif _goliath.is_forehead_exposed():
		if _touch_mode:
			text = "¡Frente descubierta!  Apunta, carga HONDA al máximo y suelta"
		else:
			text = "¡Frente descubierta!  Apunta, carga al máximo y suelta"
	elif _goliath.phase >= 2:
		text = "Goliat arrecia · Esquiva sus combos y espera a que baje la guardia"
	else:
		text = "Goliat protege su frente · Esquiva y espera tu momento"
	_hud.set_objective(kicker, text)


func _is_aiming_near_forehead() -> bool:
	if _goliath == null or not _goliath.is_alive():
		return false
	var cone := AIM_CONE_TOUCH_DEG if _touch_mode else AIM_CONE_DESKTOP_DEG
	var angle := Ballistics.aim_angle_degrees(_player.get_aim_origin(), _player.get_aim_direction(), _goliath.get_weak_point_position())
	return angle <= cone


func _update_reticle_and_dash() -> void:
	var charge_value: float = _player.charge_ratio if _player.charging else 0.0
	var exposed: bool = _goliath != null and _goliath.is_forehead_exposed()
	var near := _is_aiming_near_forehead() and exposed
	var locked: bool = near and charge_value >= CHARGE_LOCK_THRESHOLD and bool(_player.sling_available) and _active_stone.is_empty()
	_hud.set_reticle(charge_value, near, locked)
	_hud.set_dash_ready(_player.is_dash_ready())


# --- Sling stones -----------------------------------------------------------

func _refresh_sling_availability() -> void:
	if _player == null:
		return
	var playing := _state == BattleState.PLAYING and not _paused and not _in_cinematic
	var can_sling: bool = playing and _active_stone.is_empty() and _stones > 0
	_player.set_sling_available(can_sling)
	if _player.model != null:
		_player.model.set_pouch_stone_visible(_stones > 0 and _active_stone.is_empty())


func _on_sling_released(charge_value: float) -> void:
	if _state != BattleState.PLAYING or _paused or _in_cinematic:
		return
	if not _active_stone.is_empty() or _stones <= 0:
		_refresh_sling_availability()
		return

	_stones -= 1
	_hud.set_stones(_stones, MAX_STONES)
	Audio.play_sfx("sling_whoosh", -1.0, lerpf(0.9, 1.15, charge_value))

	var origin: Vector3 = _player.get_aim_origin()
	var aim_dir: Vector3 = _player.get_aim_direction()
	var throw_origin: Vector3 = _player.get_throw_origin()
	var clamped_charge := clampf(charge_value, 0.0, 1.0)
	var speed := lerpf(24.0, 35.0, clamped_charge)

	var spawn := throw_origin + aim_dir * 0.35
	var velocity := Vector3.ZERO
	var locked := false
	if _goliath.is_alive():
		var weak_point: Vector3 = _goliath.get_weak_point_position()
		var cone := AIM_CONE_TOUCH_DEG if _touch_mode else AIM_CONE_DESKTOP_DEG
		var in_cone := Ballistics.aim_angle_degrees(origin, aim_dir, weak_point) <= cone
		if in_cone and clamped_charge < CHARGE_LOCK_THRESHOLD and _goliath.is_forehead_exposed():
			_hud.show_toast("Carga la honda al máximo: la mira debe volverse dorada", 1.5)
		if clamped_charge >= CHARGE_LOCK_THRESHOLD and in_cone and _goliath.is_forehead_exposed():
			locked = true
			velocity = Ballistics.solve_velocity_to_target(spawn, weak_point, speed, GRAVITY)
	if not locked:
		velocity = (aim_dir * speed + Vector3.UP * 0.9).normalized() * speed
	_spawn_stone(spawn, velocity, locked)
	_refresh_sling_availability()


func _spawn_stone(spawn: Vector3, velocity: Vector3, locked: bool) -> void:
	if _stone_material == null:
		_stone_material = BlockoutKit.toon(Color("f2e4ca"), {
			"shadow_tint": Color(0.55, 0.5, 0.62), "rim_color": Color(1.0, 0.92, 0.75),
			"rim_strength": 0.5, "specular_strength": 0.2, "emission_color": Color("ffe7ba"), "emission_strength": 0.7,
		})
	_stone_node = BlockoutKit.sphere(self, spawn, Vector3(STONE_RADIUS, STONE_RADIUS * 0.92, STONE_RADIUS), _stone_material)
	_stone_node.name = "SlingStone"
	_stone_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_active_stone = {"position": spawn, "velocity": velocity, "age": 0.0, "locked": locked}


func _step_active_stone(delta: float) -> void:
	var previous: Vector3 = _active_stone["position"]
	var velocity: Vector3 = _active_stone["velocity"]
	var age: float = float(_active_stone.get("age", 0.0)) + delta

	if bool(_active_stone.get("locked", false)) and _goliath.is_alive():
		var target_point: Vector3 = _goliath.get_weak_point_position()
		var guiding_speed := maxf(velocity.length(), 24.0)
		var desired := Ballistics.solve_velocity_to_target(previous, target_point, guiding_speed, GRAVITY)
		velocity = velocity.lerp(desired, 0.38)

	var next_step := Ballistics.step(previous, velocity, delta, GRAVITY)
	var current: Vector3 = next_step["position"]
	var new_velocity: Vector3 = next_step["velocity"]

	var hit_kind := ""
	var hit_position := Vector3.ZERO
	# A guided stone thrown at the exposed forehead flies true to the mark:
	# armour, shield and shoulder zones cannot intercept it mid-flight.
	var guided_open: bool = bool(_active_stone.get("locked", false)) and _goliath.is_forehead_exposed()
	for zone in _goliath.get_hit_zones():
		var zone_kind := String(zone.get("kind", ""))
		if guided_open and zone_kind != "forehead":
			continue
		var center: Vector3 = zone["center"]
		var radius: float = float(zone["radius"])
		if Ballistics.distance_point_to_segment(center, previous, current) <= radius + STONE_RADIUS:
			hit_kind = zone_kind
			hit_position = Ballistics.closest_point_on_segment(center, previous, current)
			break
	if hit_kind == "" and current.y <= STONE_RADIUS:
		hit_kind = "miss"
		hit_position = Vector3(current.x, 0.0, current.z)
	if hit_kind == "" and (age > 3.0 or Vector2(current.x, current.z).length() > 60.0):
		hit_kind = "miss"
		hit_position = current

	if hit_kind != "":
		_resolve_stone(hit_kind, hit_position)
		return

	_active_stone["position"] = current
	_active_stone["velocity"] = new_velocity
	_active_stone["age"] = age
	if _stone_node != null:
		_stone_node.global_position = current


func _resolve_stone(kind: String, hit_position: Vector3) -> void:
	_free_stone_node()
	_active_stone = {}
	if kind == "miss":
		Audio.play_sfx("stone_miss", -8.0, 1.0)
		_refresh_sling_availability()
		return

	_spawn_impact_spark(hit_position, kind)
	var result: Dictionary = _goliath.apply_stone_hit(kind)
	if bool(result.get("defeated", false)):
		# apply_stone_hit already triggered the victory sequence via `defeated`.
		_hud.flash_hit_marker(Color("ffd36b"), 0.4)
		_player.add_camera_shake(0.26, 0.28)
		Audio.play_sfx("stone_hit_heavy", 0.0, 0.9)
		_refresh_sling_availability()
		return
	match kind:
		"forehead":
			_hud.flash_hit_marker(Color("fff2dc"), 0.2)
			Audio.play_sfx("stone_hit_armor", 0.0, 1.0)
			_hud.show_toast("Goliat cubre su frente: la piedra rebota", 1.3)
		"body":
			_hud.flash_hit_marker(Color("fff2dc"), 0.18)
			Audio.play_sfx("stone_hit_armor", 0.0, 1.0)
			_hud.show_toast("La coraza rechaza la piedra", 1.2)
		"shield":
			_hud.flash_hit_marker(Color(0.85, 0.86, 0.92, 0.9), 0.16)
			Audio.play_sfx("shield_ting", 0.0, 1.0)
			_hud.show_toast("El escudo desvía la piedra", 1.2)
	_refresh_sling_availability()


func _free_stone_node() -> void:
	if _stone_node != null and is_instance_valid(_stone_node):
		_stone_node.queue_free()
	_stone_node = null


func _clear_active_stone() -> void:
	_free_stone_node()
	_active_stone = {}


func _spawn_impact_spark(position: Vector3, kind: String) -> void:
	var color := Color("fff2dc")
	match kind:
		"forehead":
			color = Color("ffd36b")
		"shield":
			color = Color("d7dce8")
	var material := BlockoutKit.unshaded(color, 0.95)
	var spark := BlockoutKit.sphere(self, position, Vector3(0.16, 0.16, 0.16), material)
	spark.name = "ImpactSpark"
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := create_tween()
	tween.tween_property(spark, "scale", Vector3(0.5, 0.5, 0.5), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(spark, "position", position + Vector3.UP * 0.3, 0.24)
	tween.tween_callback(spark.queue_free)


# --- Goliath events ---------------------------------------------------------

func _on_player_damaged(_amount: int) -> void:
	_hud.set_player_values(_player.health, _player.max_health, true)


func _on_goliath_damaged(amount: int, _kind: String) -> void:
	_hud.set_boss_values(_goliath.hp, _goliath.MAX_HP, _goliath.phase, amount > 0)


func _on_goliath_phase_changed(phase_value: int) -> void:
	_hud.set_boss_values(_goliath.hp, _goliath.MAX_HP, phase_value, true)
	if _state != BattleState.PLAYING:
		return
	if phase_value == 2:
		_hud.show_toast("¡Goliat arrecia!  Fase 2: combos más largos", 1.8)
	elif phase_value == 3:
		_hud.show_toast("¡Goliat entra en DESESPERACIÓN!  Fase 3", 1.8)


func _on_goliath_exposed_changed(is_open: bool) -> void:
	if _state != BattleState.PLAYING or _paused or _in_cinematic:
		return
	if is_open:
		Audio.play_sfx("pen_bell", -7.0, 1.18)


func _on_attack_telegraphed(attack_name: String, data: Dictionary) -> void:
	if _state != BattleState.PLAYING or _paused or _in_cinematic:
		return
	_build_telegraph(attack_name, data)


func _on_attack_struck(attack_name: String, data: Dictionary) -> void:
	if _state != BattleState.PLAYING or _paused or _in_cinematic:
		return
	_flash_telegraph()
	_evaluate_enemy_attack(attack_name, data)


func _on_attack_finished(_attack_name: String) -> void:
	_clear_telegraph()


func _on_goliath_defeated() -> void:
	if _state != BattleState.PLAYING:
		return
	_state = BattleState.VICTORY
	_player.set_cinematic_mode(true)
	_player.set_touch_move(Vector2.ZERO)
	_clear_active_stone()
	_clear_telegraph()
	_hud.set_reticle_visible(false)
	_hud.set_reticle(0.0, false, false)
	_hud.set_boss_values(0.0, _goliath.MAX_HP, _goliath.phase, true)
	Audio.stop_narration()
	Audio.play_music("anoint_theme")
	_play_victory_sequence()


func _evaluate_enemy_attack(attack_name: String, data: Dictionary) -> void:
	if _state != BattleState.PLAYING:
		return
	var shape: String = String(data.get("shape", "circle"))
	var hit := false
	if shape == "circle":
		var center: Vector3 = data["center"]
		var radius: float = float(data["radius"])
		hit = Ballistics.planar_distance(_player.position, center) <= radius + PLAYER_HIT_RADIUS
	elif shape == "lane":
		var start: Vector3 = data["start"]
		var end: Vector3 = data["end"]
		var half_width: float = float(data["half_width"])
		var lane_distance := Ballistics.lane_hit_distance(_player.position, start, end)
		hit = lane_distance >= 0.0 and lane_distance <= half_width + PLAYER_HIT_RADIUS
	Audio.play_sfx("ground_slam" if shape != "lane" else "heavy_whoosh", -2.0, 1.0)
	if hit:
		_player.apply_damage(int(data.get("damage", 20)))
	else:
		var near := false
		if shape == "circle":
			near = Ballistics.planar_distance(_player.position, data["center"]) <= float(data["radius"]) + 2.5
		else:
			near = Ballistics.planar_distance(_player.position, data["end"]) <= 4.0
		if near:
			_player.add_camera_shake(0.16, 0.22)
		elif attack_name == "":
			pass


func _on_player_defeated() -> void:
	if _state != BattleState.PLAYING:
		return
	_state = BattleState.DEFEAT
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	_goliath.active = false
	_clear_active_stone()
	_clear_telegraph()
	_look_touch_index = -1
	_hud.set_reticle_visible(false)
	_hud.set_player_values(0, _player.max_health, true)
	_player.release_pointer()
	_hud.show_defeat_overlay()


# --- Telegraphs -------------------------------------------------------------

func _build_telegraph(attack_name: String, data: Dictionary) -> void:
	_clear_telegraph()
	_telegraph_active = true
	_telegraph_struck = false
	_telegraph_elapsed = 0.0
	_telegraph_duration = maxf(float(data.get("telegraph", 1.0)), 0.1)
	var shape: String = String(data.get("shape", "circle"))
	var fill_color := Color("ff7a33")
	if shape == "circle":
		var center: Vector3 = data["center"]
		var radius: float = float(data["radius"])
		_telegraph_visual = Node3D.new()
		_telegraph_visual.name = "CircleTelegraph_%s" % attack_name
		_telegraph_visual.position = Vector3(center.x, 0.05, center.z)
		_telegraph_root.add_child(_telegraph_visual)
		var disc_material := BlockoutKit.unshaded(fill_color, 0.3)
		_telegraph_materials.append(disc_material)
		_telegraph_base_colors.append(disc_material.albedo_color)
		var disc := BlockoutKit.cylinder(_telegraph_visual, Vector3.ZERO, 1.0, 1.0, 0.02, disc_material)
		disc.name = "DangerDisc"
		disc.scale = Vector3(radius, 1.0, radius)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ring_material := BlockoutKit.unshaded(Color("ffb057"), 0.9)
		_telegraph_materials.append(ring_material)
		_telegraph_base_colors.append(ring_material.albedo_color)
		var ring := BlockoutKit.torus(_telegraph_visual, Vector3(0.0, 0.012, 0.0), 0.962, 1.0, ring_material)
		ring.name = "DangerRing"
		ring.scale = Vector3(radius, 1.0, radius)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif shape == "lane":
		var start: Vector3 = data["start"]
		var end: Vector3 = data["end"]
		var direction: Vector3 = data["direction"]
		var length: float = float(data["length"])
		var half_width: float = float(data["half_width"])
		var midpoint := (start + end) * 0.5
		_telegraph_visual = Node3D.new()
		_telegraph_visual.name = "LaneTelegraph_%s" % attack_name
		_telegraph_visual.position = Vector3(midpoint.x, 0.05, midpoint.z)
		_telegraph_visual.rotation.y = atan2(direction.x, direction.z)
		_telegraph_root.add_child(_telegraph_visual)
		var lane_material := BlockoutKit.unshaded(fill_color, 0.3)
		_telegraph_materials.append(lane_material)
		_telegraph_base_colors.append(lane_material.albedo_color)
		var lane := BlockoutKit.box(_telegraph_visual, Vector3(0.0, 0.01, 0.0), Vector3(half_width * 2.0, 0.02, length), lane_material)
		lane.name = "DangerLane"
		lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var edge_material := BlockoutKit.unshaded(Color("ffb057"), 0.9)
		_telegraph_materials.append(edge_material)
		_telegraph_base_colors.append(edge_material.albedo_color)
		for side in [-1.0, 1.0]:
			var edge := BlockoutKit.box(_telegraph_visual, Vector3(side * half_width, 0.02, 0.0), Vector3(0.075, 0.02, length), edge_material)
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _update_telegraph_animation(delta: float) -> void:
	if not _telegraph_active or _telegraph_materials.is_empty():
		return
	_telegraph_elapsed += delta
	if _telegraph_struck:
		return
	var progress := clampf(_telegraph_elapsed / _telegraph_duration, 0.0, 1.0)
	var frequency := lerpf(11.0, 24.0, progress)
	var pulse := 0.5 + 0.5 * sin(_telegraph_elapsed * frequency)
	for i in _telegraph_materials.size():
		var base := _telegraph_base_colors[i]
		var material := _telegraph_materials[i]
		if i == 0:
			var color := Color("ff7a33").lerp(Color("ff2f2f"), progress * 0.65)
			material.albedo_color = Color(color.r, color.g, color.b, base.a + 0.14 * pulse)
		else:
			material.albedo_color = Color(base.r, base.g, base.b, base.a * (0.7 + 0.3 * pulse))


func _flash_telegraph() -> void:
	_telegraph_struck = true
	for material in _telegraph_materials:
		material.albedo_color = Color(1.0, 0.86, 0.55, 0.66)


func _clear_telegraph() -> void:
	_telegraph_active = false
	_telegraph_struck = false
	_telegraph_materials.clear()
	_telegraph_base_colors.clear()
	if _telegraph_visual != null and is_instance_valid(_telegraph_visual):
		_telegraph_visual.queue_free()
	_telegraph_visual = null


# --- Pause / overlays / debug ----------------------------------------------

func _pause_game() -> void:
	if _state != BattleState.PLAYING or _paused or _in_cinematic:
		return
	_paused = true
	_look_touch_index = -1
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	_player.release_pointer()
	_goliath.active = false
	_hud.set_reticle(0.0, false, false)
	_hud.show_pause_overlay()


func _resume_game() -> void:
	if _state != BattleState.PLAYING or not _paused:
		return
	_paused = false
	_hud.hide_overlay()
	_player.input_enabled = true
	_goliath.active = true
	_refresh_sling_availability()
	_player.capture_pointer()


func debug_force_victory(immediate: bool = false) -> void:
	if _state != BattleState.PLAYING:
		return
	_debug_fast_forward = immediate
	if _in_cinematic and _cinematic.is_playing():
		_cinematic.skip()
	_goliath.debug_force_exposed(true)
	var guard := 0
	while _state == BattleState.PLAYING and guard < 3:
		_goliath.apply_stone_hit("forehead")
		guard += 1
	if immediate and _state == BattleState.VICTORY:
		_finish_prologue_to_act1()


func debug_state_name() -> String:
	if _state == BattleState.PLAYING:
		return "paused" if _paused else "playing"
	if _state == BattleState.VICTORY:
		return "victory"
	return "defeat"
