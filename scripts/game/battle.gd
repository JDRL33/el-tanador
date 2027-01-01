extends Node3D

## Chapter I: the battle against Goliath in the Valley of Elah.
##
## Responsibilities: build the arena, player, giant and HUD; simulate sling
## stones; show Goliath's telegraphs and resolve his attacks; manage ammo, the
## brook refill, pause and the victory/defeat overlays.

enum BattleState { PLAYING, VICTORY, DEFEAT }

const PlayerScript := preload("res://scripts/game/player_controller.gd")
const GoliathScript := preload("res://scripts/game/goliath.gd")
const ArenaScript := preload("res://scripts/game/battle_arena.gd")
const HudScript := preload("res://scripts/ui/battle_hud.gd")

const MAX_STONES := 5
const STONE_RADIUS := 0.11
const GRAVITY := 9.8
const CHARGE_LOCK_THRESHOLD := 0.58
const AIM_CONE_TOUCH_DEG := 9.0
const AIM_CONE_DESKTOP_DEG := 6.5
const PLAYER_HIT_RADIUS := 0.35
const VICTORY_OVERLAY_DELAY := 1.45
const ARENA_CENTER := Vector3.ZERO
const PLAYER_SPAWN := Vector3(0.0, 0.0, 6.5)
const GOLIATH_SPAWN := Vector3(0.0, 0.0, -4.2)

var _state: int = BattleState.PLAYING
var _paused := false
var _arena
var _player
var _goliath
var _hud

var _stones := MAX_STONES
var _active_stone: Dictionary = {}
var _stone_node: MeshInstance3D
var _stone_material: StandardMaterial3D

var _touch_mode := false
var _force_touch := false
var _no_pointer_capture := false
var _look_touch_index := -1

var _victory_delay_left := -1.0

# Telegraph visuals
var _telegraph_root: Node3D
var _telegraph_visual: Node3D
var _telegraph_active := false
var _telegraph_struck := false
var _telegraph_elapsed := 0.0
var _telegraph_duration := 1.0
var _telegraph_materials: Array[StandardMaterial3D] = []
var _telegraph_base_colors: Array[Color] = []


func _ready() -> void:
	_parse_user_args()
	_touch_mode = _detect_touch_mode()

	_build_world()
	_build_player()
	_build_goliath()
	_build_hud()

	_update_sling_availability()
	_refresh_initial_toast()
	_capture_pointer_on_start()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


# --- Setup ------------------------------------------------------------------

func _parse_user_args() -> void:
	var user_args := OS.get_cmdline_user_args()
	_force_touch = user_args.has("--touch-ui")
	_no_pointer_capture = user_args.has("--no-pointer-capture")


func _detect_touch_mode() -> bool:
	if _force_touch:
		return true
	if OS.has_feature("android") or OS.has_feature("ios"):
		return true
	return DisplayServer.is_touchscreen_available()


func _build_world() -> void:
	_arena = ArenaScript.new()
	_arena.name = "Arena"
	add_child(_arena)

	_telegraph_root = Node3D.new()
	_telegraph_root.name = "Telegraphs"
	add_child(_telegraph_root)


func _build_player() -> void:
	_player = PlayerScript.new()
	_player.name = "Player"
	_player.position = PLAYER_SPAWN
	_player.arena_center = ARENA_CENTER
	_player.arena_radius = float(_arena.arena_radius) - 0.2
	_player.touch_mode = _touch_mode
	_player.yaw = 0.0
	_player.pitch = 0.045
	add_child(_player)

	_player.sling_charge_started.connect(_on_sling_charge_started)
	_player.sling_released.connect(_on_sling_released)
	_player.damaged.connect(_on_player_damaged)
	_player.dash_started.connect(_on_player_dash_started)


func _build_goliath() -> void:
	_goliath = GoliathScript.new()
	_goliath.name = "Goliath"
	_goliath.position = GOLIATH_SPAWN
	_goliath.rotation.y = 0.0  # The giant's model faces +Z, toward the player.
	_goliath.target = _player
	_goliath.arena_center = ARENA_CENTER
	_goliath.arena_radius = float(_arena.arena_radius) - 1.1
	add_child(_goliath)

	_goliath.attack_telegraphed.connect(_on_attack_telegraphed)
	_goliath.attack_struck.connect(_on_attack_struck)
	_goliath.attack_finished.connect(_on_attack_finished)
	_goliath.damaged.connect(_on_goliath_damaged)
	_goliath.phase_changed.connect(_on_goliath_phase_changed)
	_goliath.defeated.connect(_on_goliath_defeated)


func _build_hud() -> void:
	_hud = HudScript.new()
	_hud.name = "BattleHud"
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


func _refresh_initial_toast() -> void:
	if _touch_mode:
		_hud.show_toast("Mantén la HONDA, apunta a la frente de Goliat y suelta.", 4.2)
	else:
		_hud.show_toast("WASD para moverte · Clic para capturar el ratón · Mantén clic o Espacio para cargar la honda.", 4.6)


func _capture_pointer_on_start() -> void:
	if _touch_mode or _no_pointer_capture:
		return
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _capture_pointer_on_resume() -> void:
	if _touch_mode or _no_pointer_capture:
		return
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Input ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_handle_back()
		return

	if _state != BattleState.PLAYING or _paused:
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
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _handle_back() -> void:
	if _state == BattleState.PLAYING:
		if _paused:
			_resume_game()
		else:
			_pause_game()
	elif _state == BattleState.VICTORY or _state == BattleState.DEFEAT:
		_go_to_menu()


func _on_move_changed(direction: Vector2) -> void:
	if _state == BattleState.PLAYING and not _paused and _touch_mode:
		_player.set_touch_move(direction)


func _on_sling_pressed() -> void:
	if _state == BattleState.PLAYING and not _paused and _touch_mode:
		_player.touch_sling_down()


func _on_sling_released_ui() -> void:
	if _touch_mode:
		_player.touch_sling_up()


func _on_dash_pressed() -> void:
	if _state == BattleState.PLAYING and not _paused and _touch_mode:
		_player.touch_dash()


# --- Frame updates ----------------------------------------------------------

func _process(delta: float) -> void:
	if _state == BattleState.VICTORY and _victory_delay_left >= 0.0:
		_victory_delay_left -= delta
		if _victory_delay_left <= 0.0:
			_show_victory_overlay()

	if _state == BattleState.PLAYING and not _paused:
		_update_telegraph_animation(delta)
		_update_reticle_and_dash()
		_hud.set_objective(_default_objective_text())
	else:
		_hud.set_charge(0.0, false, false)


func _physics_process(delta: float) -> void:
	if _state != BattleState.PLAYING or _paused:
		return

	# Refill at the brook once no stone is in flight.
	if _active_stone.is_empty() and _stones < MAX_STONES:
		if Ballistics.planar_distance(_player.position, _arena.brook_center) <= float(_arena.brook_radius):
			_stones = MAX_STONES
			_hud.set_stones(_stones, MAX_STONES)
			_hud.show_toast("Cinco piedras lisas del arroyo", 1.7)
			_update_sling_availability()

	if not _active_stone.is_empty():
		_step_active_stone(delta)


func _update_reticle_and_dash() -> void:
	var charge_value: float = _player.charge_ratio if _player.charging else 0.0
	var near := _is_aiming_near_forehead()
	var locked: bool = near and charge_value >= CHARGE_LOCK_THRESHOLD and bool(_player.sling_available) and _active_stone.is_empty()
	_hud.set_charge(charge_value, near, locked)
	_hud.set_dash_ready(_player.is_dash_ready())


func _is_aiming_near_forehead() -> bool:
	if _goliath == null or not _goliath.is_alive():
		return false
	var cone := AIM_CONE_TOUCH_DEG if _touch_mode else AIM_CONE_DESKTOP_DEG
	var angle := Ballistics.aim_angle_degrees(_player.get_aim_origin(), _player.get_aim_direction(), _goliath.get_weak_point_position())
	return angle <= cone


func _default_objective_text() -> String:
	if _state != BattleState.PLAYING:
		return ""
	if _stones <= 0 and _active_stone.is_empty():
		return "Sin piedras  ·  Vuelve al ARROYO"
	if _goliath != null and _goliath.phase >= 2:
		return "Apunta a la frente de Goliat  ·  El ARROYO recarga tus piedras"
	if _touch_mode:
		return "Mantén la HONDA, apunta a la frente y suelta"
	return "Mantén clic o Espacio, apunta a la frente y suelta"


# --- Player events ----------------------------------------------------------

func _on_sling_charge_started() -> void:
	pass


func _on_sling_released(charge_value: float) -> void:
	if _state != BattleState.PLAYING or _paused:
		return
	if not _active_stone.is_empty() or _stones <= 0:
		_update_sling_availability()
		return

	_stones -= 1
	_hud.set_stones(_stones, MAX_STONES)

	var origin: Vector3 = _player.get_aim_origin()
	var aim_direction: Vector3 = _player.get_aim_direction()
	var camera: Camera3D = _player.get_camera()
	var right := camera.global_transform.basis.x.normalized()
	var up := camera.global_transform.basis.y.normalized()
	var spawn := origin + aim_direction * 0.75 + right * 0.16 - up * 0.12
	var clamped_charge := clampf(charge_value, 0.0, 1.0)
	var speed := lerpf(23.0, 35.0, clamped_charge)

	var velocity := Vector3.ZERO
	var locked := false
	if clamped_charge >= CHARGE_LOCK_THRESHOLD and _goliath.is_alive():
		var weak_point: Vector3 = _goliath.get_weak_point_position()
		var cone := AIM_CONE_TOUCH_DEG if _touch_mode else AIM_CONE_DESKTOP_DEG
		if Ballistics.aim_angle_degrees(origin, aim_direction, weak_point) <= cone:
			locked = true
			velocity = Ballistics.solve_velocity_to_target(spawn, weak_point, speed, GRAVITY)
	if not locked:
		velocity = aim_direction * speed + Vector3.UP * 0.55

	_spawn_stone(spawn, velocity, locked)
	_update_sling_availability()


func _on_player_damaged(_amount: int) -> void:
	_hud.set_player_values(_player.health, _player.max_health, true)


func _on_player_dash_started() -> void:
	_hud.set_dash_ready(false)


# --- Sling stone simulation ------------------------------------------------

func _spawn_stone(spawn: Vector3, velocity: Vector3, locked: bool) -> void:
	if _stone_material == null:
		_stone_material = BlockoutKit.material(Color("fff0d4"), 0.72, 0.0, Color("ffe8b8"), 1.5)
	_stone_node = BlockoutKit.sphere(self, spawn, Vector3(STONE_RADIUS, STONE_RADIUS * 0.92, STONE_RADIUS), _stone_material)
	_stone_node.name = "SlingStone"
	_stone_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_active_stone = {"position": spawn, "velocity": velocity, "age": 0.0, "locked": locked}


func _step_active_stone(delta: float) -> void:
	var previous: Vector3 = _active_stone["position"]
	var velocity: Vector3 = _active_stone["velocity"]
	var age: float = float(_active_stone.get("age", 0.0)) + delta

	# A charged throw with the forehead inside the aim cone follows the target
	# gently, so touch players are not punished by tiny movements of the giant.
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

	for zone in _goliath.get_hit_zones():
		var center: Vector3 = zone["center"]
		var radius: float = float(zone["radius"])
		if Ballistics.distance_point_to_segment(center, previous, current) <= radius + STONE_RADIUS:
			hit_kind = String(zone["kind"])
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
		_update_sling_availability()
		return

	_spawn_impact_spark(hit_position, kind)
	var result: Dictionary = _goliath.apply_stone_hit(kind)

	match kind:
		"forehead":
			_hud.flash_hit_marker(Color("ffd36b"), 0.3)
			if bool(result["defeated"]):
				_hud.show_toast("¡La piedra alcanza su frente! Goliat cae.", 2.4)
			else:
				_hud.show_toast("¡En la frente!  −%d" % int(result["damage"]), 1.4)
		"body":
			_hud.flash_hit_marker(Color("fff2dc"), 0.22)
			_hud.show_toast("¡Armadura!  −%d" % int(result["damage"]), 1.3)
		"shield":
			_hud.flash_hit_marker(Color(0.85, 0.86, 0.92, 0.9), 0.16)
			_hud.show_toast("El escudo lo protege", 1.2)

	_update_sling_availability()


func _free_stone_node() -> void:
	if _stone_node != null and is_instance_valid(_stone_node):
		_stone_node.queue_free()
	_stone_node = null


func _update_sling_availability() -> void:
	if _player == null:
		return
	var playing := _state == BattleState.PLAYING and not _paused
	var can_sling: bool = playing and _active_stone.is_empty() and _stones > 0
	_player.set_sling_available(can_sling)
	_player.set_pouch_has_stone(_stones > 0 and _active_stone.is_empty())
	if _hud != null and _state == BattleState.PLAYING:
		_hud.set_objective(_default_objective_text())


func _spawn_impact_spark(position: Vector3, kind: String) -> void:
	var color := Color("fff2dc")
	match kind:
		"forehead":
			color = Color("ffd36b")
		"shield":
			color = Color("d7dce8")
	var material := BlockoutKit.material(color, 0.5, 0.0, color, 3.2)
	var spark := BlockoutKit.sphere(self, position, Vector3(0.15, 0.15, 0.15), material)
	spark.name = "ImpactSpark"
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween := create_tween()
	tween.tween_property(spark, "scale", Vector3(0.5, 0.5, 0.5), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(spark, "position", position + Vector3.UP * 0.3, 0.24)
	tween.tween_callback(spark.queue_free)


# --- Goliath events ---------------------------------------------------------

func _on_goliath_damaged(amount: int, _kind: String) -> void:
	_hud.set_boss_values(_goliath.hp, _goliath.MAX_HP, _goliath.phase, amount > 0)


func _on_goliath_phase_changed(phase_value: int) -> void:
	_hud.set_boss_values(_goliath.hp, _goliath.MAX_HP, phase_value, true)
	if _state != BattleState.PLAYING:
		return
	if phase_value == 2:
		_hud.show_toast("¡Goliat entra en FURIA!", 1.7)
	elif phase_value == 3:
		_hud.show_toast("¡Goliat está DESESPERADO!", 1.7)


func _on_attack_telegraphed(attack_name: String, data: Dictionary) -> void:
	if _state != BattleState.PLAYING or _paused:
		return
	_build_telegraph(attack_name, data)


func _on_attack_struck(attack_name: String, data: Dictionary) -> void:
	if _state != BattleState.PLAYING or _paused:
		return
	_flash_telegraph()
	_evaluate_enemy_attack(attack_name, data)


func _on_attack_finished(_attack_name: String) -> void:
	_clear_telegraph()


func _on_goliath_defeated() -> void:
	if _state != BattleState.PLAYING:
		return
	_state = BattleState.VICTORY
	_victory_delay_left = VICTORY_OVERLAY_DELAY

	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	_clear_active_stone()
	_clear_telegraph()
	_hud.set_charge(0.0, false, false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Unlock Chapter II immediately; the overlay appears after the fall.
	GameState.complete_chapter(GameProgress.CHAPTER_BATTLE)


func _evaluate_enemy_attack(_attack_name: String, data: Dictionary) -> void:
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

	if hit:
		_damage_player(int(data.get("damage", 20)))
	else:
		# A near miss still makes the ground rumble a little.
		var center_shake := false
		if shape == "circle":
			center_shake = Ballistics.planar_distance(_player.position, data["center"]) <= float(data["radius"]) + 2.5
		else:
			center_shake = Ballistics.planar_distance(_player.position, data["end"]) <= 4.0
		if center_shake:
			_player.add_camera_shake(0.12, 0.2)


func _damage_player(amount: int) -> void:
	if _state != BattleState.PLAYING:
		return
	var applied: bool = _player.apply_damage(amount)
	if applied:
		_hud.set_player_values(_player.health, _player.max_health, true)
		if _player.health <= 0:
			_on_player_defeated()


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
	_hud.set_charge(0.0, false, false)
	_hud.set_player_values(0, _player.max_health, true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.show_defeat_overlay()


# --- Telegraph indicators ---------------------------------------------------

func _glow_material(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	return material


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

		var disc_material := _glow_material(fill_color, 0.3)
		_telegraph_materials.append(disc_material)
		_telegraph_base_colors.append(disc_material.albedo_color)
		var disc := BlockoutKit.cylinder(_telegraph_visual, Vector3.ZERO, 1.0, 1.0, 0.02, disc_material)
		disc.name = "DangerDisc"
		disc.scale = Vector3(radius, 1.0, radius)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var ring_material := _glow_material(Color("ffb057"), 0.9)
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

		var lane_material := _glow_material(fill_color, 0.3)
		_telegraph_materials.append(lane_material)
		_telegraph_base_colors.append(lane_material.albedo_color)
		var lane := BlockoutKit.box(_telegraph_visual, Vector3(0.0, 0.01, 0.0), Vector3(half_width * 2.0, 0.02, length), lane_material)
		lane.name = "DangerLane"
		lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var edge_material := _glow_material(Color("ffb057"), 0.9)
		_telegraph_materials.append(edge_material)
		_telegraph_base_colors.append(edge_material.albedo_color)
		for side in [-1.0, 1.0]:
			var edge := BlockoutKit.box(_telegraph_visual, Vector3(side * half_width, 0.02, 0.0), Vector3(0.075, 0.02, length), edge_material)
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Arrow-like chevron at the far end so the direction is obvious.
		var tip := BlockoutKit.box(_telegraph_visual, Vector3(0.0, 0.021, length * 0.5 - 0.35), Vector3(half_width * 1.1, 0.02, 0.22), edge_material)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
			# Fill: pulse harder and warm up toward red as impact approaches.
			var color := Color("ff7a33").lerp(Color("ff3b2f"), progress * 0.65)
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


# --- Pause and overlays -----------------------------------------------------

func _pause_game() -> void:
	if _state != BattleState.PLAYING or _paused:
		return
	_paused = true
	_player.input_enabled = false
	_player.cancel_charge()
	_player.set_touch_move(Vector2.ZERO)
	_player.set_sling_available(false)
	_goliath.active = false
	_hud.set_charge(0.0, false, false)
	_hud.show_pause_overlay()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resume_game() -> void:
	if _state != BattleState.PLAYING or not _paused:
		return
	_paused = false
	_hud.hide_overlay()
	_player.input_enabled = true
	_goliath.active = true
	_update_sling_availability()
	_capture_pointer_on_resume()


func _show_victory_overlay() -> void:
	_victory_delay_left = -1.0
	_hud.show_victory_overlay()


func _on_overlay_primary_pressed() -> void:
	match _state:
		BattleState.VICTORY:
			_go_to_pasture()
		BattleState.DEFEAT:
			_retry_battle()
		_:
			if _paused:
				_resume_game()


func _on_overlay_secondary_pressed() -> void:
	_go_to_menu()


func _go_to_pasture() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SceneRouter.start_chapter(GameProgress.CHAPTER_PASTURE)


func _retry_battle() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SceneRouter.start_chapter(GameProgress.CHAPTER_BATTLE)


func _go_to_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SceneRouter.go_to_menu()


func _clear_active_stone() -> void:
	_free_stone_node()
	_active_stone = {}


# --- Debug / test hooks -----------------------------------------------------

## Returns "playing", "paused", "victory" or "defeat". Used by tests.
func debug_state_name() -> String:
	if _state == BattleState.PLAYING:
		return "paused" if _paused else "playing"
	if _state == BattleState.VICTORY:
		return "victory"
	return "defeat"


## Deals enough forehead hits to defeat Goliath. Used by the end-to-end test.
## With `immediate` the victory overlay appears without waiting for the fall.
func debug_force_victory(immediate: bool = false) -> void:
	if _state != BattleState.PLAYING:
		return
	var guard := 0
	while _state == BattleState.PLAYING and guard < 6:
		_goliath.apply_stone_hit("forehead")
		guard += 1
	if immediate and _state == BattleState.VICTORY and _victory_delay_left >= 0.0:
		_show_victory_overlay()


func debug_apply_player_damage(amount: int, bypass_invulnerability: bool = false) -> void:
	if bypass_invulnerability:
		_player.invulnerable_left = 0.0
		_player._dash_invulnerability_left = 0.0
	_damage_player(amount)
