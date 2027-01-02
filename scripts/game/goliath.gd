extends Node3D

## Goliath, the Philistine champion of Gath. One stone to the exposed forehead
## ends the fight; every other hit is turned aside by shield, armour or guard.
## High-difficulty duel: relentless combos, shrinking openings and three phases
## that escalate over time. Faces +Z.

signal attack_telegraphed(attack_name: String, data: Dictionary)
signal attack_struck(attack_name: String, data: Dictionary)
signal attack_finished(attack_name: String)
signal damaged(amount: int, kind: String)
signal phase_changed(phase_value: int)
signal exposed_changed(is_open: bool)
signal defeated

enum State { INTRO, CHASE, TELEGRAPH, STRIKE, RECOVER, STAGGER, DEFEATED }

const MAX_HP := 100
const INTRO_SECONDS := 1.6
const VISUAL_SCALE := 1.15
const WAIST_Y := 1.95
const PHASE_TIMES: Array[float] = [15.0, 32.0]
const COMBO_CHANCE: Array[float] = [0.0, 0.55, 0.82]
const COMBO_RECOVER := 0.3
const GUARD_GRACE := 0.15

var hp := MAX_HP
var phase := 1
var state: int = State.INTRO
var state_time := 0.0
var fight_time := 0.0
var guard_open := false
var target: Node3D = null
var active := true
var arena_center := Vector3.ZERO
var arena_radius := 12.0
var current_attack := ""
var attack_data: Dictionary = {}

var _attack_counter := 0
var _rng := RandomNumberGenerator.new()
var _combo_queue: Array[String] = []
var _guard_grace_left := 0.0
var _chase_duration := 1.0
var _strike_duration := 0.3
var _charge_elapsed := 0.0
var _charge_start := Vector3.ZERO
var _charge_end := Vector3.ZERO
var _charge_direction := Vector3.ZERO
var _charge_struck := false
var _recover_duration := 1.2
var _stagger_duration := 0.5

var _visual: Node3D
var _leg_left: Node3D
var _leg_right: Node3D
var _torso: Node3D
var _head: Node3D
var _shield_arm: Node3D
var _spear_arm: Node3D
var _forehead_marker: Marker3D
var _torso_marker: Marker3D
var _shield_marker: Marker3D
var _legs_marker: Marker3D
var _weak_glow: MeshInstance3D
var _weak_glow_base := Vector3(0.078, 0.066, 0.046)
var _walk_phase := 0.0
var _is_walking := false
var _elapsed := 0.0


func _ready() -> void:
	_rng.seed = 4217
	_build_visuals()


# --- Queries used by the battle orchestrator --------------------------------

func get_weak_point_position() -> Vector3:
	return _forehead_marker.global_position


func get_hit_zones() -> Array[Dictionary]:
	var zones: Array[Dictionary] = []
	if state == State.DEFEATED:
		return zones
	zones.append({"kind": "forehead", "center": _forehead_marker.global_position, "radius": 0.46})
	zones.append({"kind": "shield", "center": _shield_marker.global_position, "radius": 0.86})
	zones.append({"kind": "body", "center": _torso_marker.global_position, "radius": 1.08})
	zones.append({"kind": "body", "center": _legs_marker.global_position, "radius": 0.78})
	return zones


func is_alive() -> bool:
	return state != State.DEFEATED and hp > 0


func is_forehead_exposed() -> bool:
	return guard_open and state != State.DEFEATED and is_alive()


func get_health_ratio() -> float:
	return clampf(float(hp) / float(MAX_HP), 0.0, 1.0)


func get_phase_name() -> String:
	match phase:
		1:
			return "Acecho"
		2:
			return "Furia"
		_:
			return "Desesperación"


## Applies a stone hit. Only a forehead hit while the guard is open is lethal;
## every other impact is deflected for 0 damage. Returns a plain result dict.
func apply_stone_hit(kind: String) -> Dictionary:
	if state == State.DEFEATED:
		return {"damage": 0, "defeated": true, "deflected": false, "guarded": false, "phase_changed": false, "phase": phase, "hp": hp}
	if kind != "forehead" and kind != "body" and kind != "shield":
		return {"damage": 0, "defeated": false, "deflected": false, "guarded": false, "phase_changed": false, "phase": phase, "hp": hp}

	if kind == "forehead" and is_forehead_exposed():
		hp = 0
		var prev_phase := phase
		phase = 3
		damaged.emit(MAX_HP, "forehead")
		if prev_phase != 3:
			phase_changed.emit(3)
		_enter_defeated()
		return {"damage": MAX_HP, "defeated": true, "deflected": false, "guarded": false, "phase_changed": true, "phase": phase, "hp": hp}

	var guarded := kind == "forehead"
	damaged.emit(0, kind)
	return {"damage": 0, "defeated": false, "deflected": true, "guarded": guarded, "phase_changed": false, "phase": phase, "hp": hp}


# --- State machine ----------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		state_time += delta
		return
	if not active:
		return
	state_time += delta

	if state != State.INTRO:
		fight_time += delta
		_tick_phase()

	if _guard_grace_left > 0.0 and state != State.RECOVER:
		_guard_grace_left -= delta
		if _guard_grace_left <= 0.0:
			_guard_grace_left = 0.0
			_set_guard_open(false)

	match state:
		State.INTRO:
			_is_walking = false
			if state_time >= INTRO_SECONDS:
				_enter_chase()
		State.CHASE:
			_tick_chase(delta)
		State.TELEGRAPH:
			_is_walking = false
			if state_time >= float(attack_data.get("telegraph", 1.0)):
				_enter_strike()
		State.STRIKE:
			_tick_strike(delta)
		State.RECOVER:
			_is_walking = false
			if state_time >= _recover_duration:
				_end_recover()
		State.STAGGER:
			_is_walking = false
			if state_time >= _stagger_duration:
				_enter_chase()


func _tick_phase() -> void:
	if state == State.DEFEATED:
		return
	var new_phase := 1
	if fight_time >= PHASE_TIMES[1]:
		new_phase = 3
	elif fight_time >= PHASE_TIMES[0]:
		new_phase = 2
	if new_phase != phase:
		phase = new_phase
		phase_changed.emit(phase)


func _tick_chase(delta: float) -> void:
	if target == null:
		_is_walking = false
		return

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	_is_walking = false

	if distance > 0.001:
		var desired_yaw := atan2(to_target.x, to_target.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * 5.0, 0.0, 1.0))
		if distance > 2.9:
			global_position += to_target.normalized() * _move_speed() * delta
			_clamp_to_arena()
			_is_walking = true

	to_target = target.global_position - global_position
	to_target.y = 0.0
	distance = to_target.length()

	if state_time >= _chase_duration:
		_choose_and_start_attack(distance)


func _choose_and_start_attack(distance: float) -> void:
	var p := phase - 1
	var attack := "slam"
	if distance > 6.4:
		attack = "charge"
	elif phase == 1:
		attack = "sweep" if (_attack_counter % 3 == 1 and distance < 4.4) else "slam"
	elif phase == 2:
		attack = ["slam", "sweep", "slam", "sweep"][_attack_counter % 4]
	else:
		attack = ["sweep", "slam", "sweep", "slam"][_attack_counter % 4]
		if distance > 6.0 and _attack_counter % 3 == 2:
			attack = "charge"
	_attack_counter += 1

	_combo_queue.clear()
	if p > 0 and _rng.randf() < COMBO_CHANCE[p]:
		var combo_len := 1 if phase == 2 else 2
		for i in combo_len:
			_combo_queue.append("sweep" if (i + _attack_counter) % 2 == 0 else "slam")

	_start_telegraph(attack)


func _start_telegraph(attack: String) -> void:
	current_attack = attack
	_is_walking = false
	state = State.TELEGRAPH
	state_time = 0.0
	attack_data = {}

	var p := phase - 1
	match attack:
		"slam":
			var radius: float = [4.3, 4.6, 4.9][p]
			var telegraph: float = [0.95, 0.8, 0.68][p]
			var damage: int = [24, 28, 32][p]
			var center := Vector3(global_position.x, 0.0, global_position.z)
			attack_data = {"shape": "circle", "center": center, "radius": radius, "damage": damage, "telegraph": telegraph}
		"sweep":
			var forward := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			var radius: float = [3.3, 3.5, 3.75][p]
			var center := Vector3(global_position.x + forward.x * 2.7, 0.0, global_position.z + forward.z * 2.7)
			var telegraph: float = [0.85, 0.72, 0.6][p]
			var damage: int = [22, 26, 30][p]
			attack_data = {"shape": "circle", "center": center, "radius": radius, "damage": damage, "telegraph": telegraph}
		"charge":
			var direction := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			var target_distance := 8.0
			if target != null:
				var to_target := target.global_position - global_position
				to_target.y = 0.0
				target_distance = Vector2(to_target.x, to_target.z).length()
				if to_target.length() > 0.001:
					direction = to_target.normalized()
			var start := Vector3(global_position.x, 0.0, global_position.z)
			var wanted_length := clampf(target_distance + 1.6, 4.5, 14.0)
			var length := _clamp_charge_length(start, direction, wanted_length)
			var end := start + direction * length
			var telegraph: float = [1.05, 0.9, 0.76][p]
			var damage: int = [30, 36, 40][p]
			var half_width: float = [1.1, 1.2, 1.3][p]
			_charge_start = start
			_charge_end = end
			_charge_direction = direction
			rotation.y = atan2(direction.x, direction.z)
			attack_data = {
				"shape": "lane",
				"start": start,
				"end": end,
				"direction": direction,
				"length": length,
				"half_width": half_width,
				"damage": damage,
				"telegraph": telegraph,
			}

	attack_telegraphed.emit(attack, attack_data)


func _enter_strike() -> void:
	state = State.STRIKE
	state_time = 0.0
	_charge_elapsed = 0.0
	_charge_struck = false

	match current_attack:
		"slam":
			_strike_duration = [0.28, 0.26, 0.24][phase - 1]
		"sweep":
			_strike_duration = 0.3
		"charge":
			_strike_duration = [0.36, 0.33, 0.3][phase - 1]
		_:
			_strike_duration = 0.28

	if current_attack != "charge":
		attack_struck.emit(current_attack, attack_data)


func _tick_strike(delta: float) -> void:
	if current_attack == "charge":
		_charge_elapsed += delta
		var t := clampf(_charge_elapsed / maxf(_strike_duration, 0.01), 0.0, 1.0)
		var next_position := _charge_start.lerp(_charge_end, t)
		global_position = Vector3(next_position.x, 0.0, next_position.z)
		rotation.y = atan2(_charge_direction.x, _charge_direction.z)
		_is_walking = t < 1.0
		if not _charge_struck and t >= 1.0:
			_charge_struck = true
			attack_struck.emit("charge", attack_data)
		if _charge_elapsed >= _strike_duration:
			_is_walking = false
			_enter_recover()
	else:
		if state_time >= _strike_duration:
			_enter_recover()


func _enter_recover() -> void:
	_is_walking = false
	state = State.RECOVER
	state_time = 0.0
	attack_finished.emit(current_attack)

	var p := phase - 1
	if not _combo_queue.is_empty():
		# Quick recovery between combo hits: guard stays up, no opening.
		_recover_duration = COMBO_RECOVER
		_guard_grace_left = 0.0
		_set_guard_open(false)
		return
	match current_attack:
		"slam":
			_recover_duration = [1.35, 1.02, 0.82][p]
		"sweep":
			_recover_duration = [1.2, 0.9, 0.72][p]
		"charge":
			_recover_duration = [1.65, 1.28, 1.0][p]
		_:
			_recover_duration = 0.9
	_set_guard_open(true)


func _end_recover() -> void:
	if guard_open:
		_guard_grace_left = GUARD_GRACE
	if not _combo_queue.is_empty():
		var next_attack: String = _combo_queue.pop_front()
		_start_telegraph(next_attack)
		return
	_enter_chase()


func _enter_chase() -> void:
	current_attack = ""
	attack_data = {}
	state = State.CHASE
	state_time = 0.0
	_is_walking = true
	_chase_duration = [1.0, 0.72, 0.52][phase - 1]


func _set_guard_open(value: bool) -> void:
	if guard_open == value:
		return
	guard_open = value
	if value:
		_guard_grace_left = 0.0
	exposed_changed.emit(value)


func _enter_defeated() -> void:
	if current_attack != "":
		attack_finished.emit(current_attack)
	current_attack = ""
	attack_data = {}
	_combo_queue.clear()
	_guard_grace_left = 0.0
	_set_guard_open(false)
	state = State.DEFEATED
	state_time = 0.0
	active = false
	_is_walking = false
	defeated.emit()


func _move_speed() -> float:
	return [1.7, 2.15, 2.55][phase - 1]


func _clamp_charge_length(start: Vector3, direction: Vector3, wanted_length: float) -> float:
	# A charge may lunge slightly past the normal movement boundary so it can
	# still reach a player standing near the edge of the arena.
	var lunge_radius := arena_radius + 1.6
	var candidate := start + direction * wanted_length
	var offset := Vector2(candidate.x - arena_center.x, candidate.z - arena_center.z)
	if offset.length() <= lunge_radius:
		return wanted_length

	var s := Vector2(start.x - arena_center.x, start.z - arena_center.z)
	var d := Vector2(direction.x, direction.z)
	var b := s.dot(d)
	var c := s.length_squared() - lunge_radius * lunge_radius
	var discriminant := b * b - c
	if discriminant <= 0.0:
		return 1.0
	var allowed := -b + sqrt(discriminant)
	return clampf(allowed, 1.0, wanted_length)


func _clamp_to_arena() -> void:
	var offset := Vector2(global_position.x - arena_center.x, global_position.z - arena_center.z)
	if offset.length() > arena_radius:
		offset = offset.normalized() * arena_radius
		global_position.x = arena_center.x + offset.x
		global_position.z = arena_center.z + offset.y
	global_position.y = 0.0


# --- Animation --------------------------------------------------------------

func _process(delta: float) -> void:
	_elapsed += delta
	if _visual == null:
		return

	if state == State.DEFEATED:
		var fall_t := clampf(state_time / 1.15, 0.0, 1.0)
		var eased := fall_t * fall_t * (3.0 - 2.0 * fall_t)
		_visual.rotation.x = -eased * 1.36
		var k_fall := 1.0 - exp(-6.0 * delta)
		_torso.rotation.x = lerp_angle(_torso.rotation.x, -0.08, k_fall)
		_torso.rotation.y = lerp_angle(_torso.rotation.y, 0.0, k_fall)
		_torso.rotation.z = lerp_angle(_torso.rotation.z, 0.0, k_fall)
		_head.rotation.x = lerp_angle(_head.rotation.x, -0.25, k_fall)
		_shield_arm.rotation.x = lerp_angle(_shield_arm.rotation.x, -0.5, k_fall)
		_shield_arm.rotation.z = lerp_angle(_shield_arm.rotation.z, 0.5, k_fall)
		_spear_arm.rotation.x = lerp_angle(_spear_arm.rotation.x, -0.7, k_fall)
		_leg_left.rotation.x = lerp_angle(_leg_left.rotation.x, 0.12, k_fall)
		_leg_right.rotation.x = lerp_angle(_leg_right.rotation.x, -0.08, k_fall)
		if _weak_glow != null:
			_weak_glow.visible = false
		return

	var pose := _pose_targets()
	var k := 1.0 - exp(-8.5 * delta)
	_torso.rotation.x = lerp_angle(_torso.rotation.x, float(pose["torso_x"]), k)
	_torso.rotation.y = lerp_angle(_torso.rotation.y, float(pose["torso_y"]), k)
	_torso.rotation.z = lerp_angle(_torso.rotation.z, float(pose["torso_z"]), k)
	_head.rotation.x = lerp_angle(_head.rotation.x, float(pose["head_x"]), k)
	_head.rotation.y = lerp_angle(_head.rotation.y, float(pose["head_y"]), k)
	_shield_arm.rotation.x = lerp_angle(_shield_arm.rotation.x, float(pose["shield_x"]), k)
	_shield_arm.rotation.z = lerp_angle(_shield_arm.rotation.z, float(pose["shield_z"]), k)
	_spear_arm.rotation.x = lerp_angle(_spear_arm.rotation.x, float(pose["spear_x"]), k)
	_spear_arm.rotation.z = lerp_angle(_spear_arm.rotation.z, float(pose["spear_z"]), k)

	if _is_walking:
		var cadence := 15.0 if state == State.STRIKE else 7.5
		_walk_phase += delta * cadence
		var swing := sin(_walk_phase) * (0.46 if state == State.STRIKE else 0.36)
		_leg_left.rotation.x = lerp_angle(_leg_left.rotation.x, swing, clampf(delta * 16.0, 0.0, 1.0))
		_leg_right.rotation.x = lerp_angle(_leg_right.rotation.x, -swing, clampf(delta * 16.0, 0.0, 1.0))
	else:
		var k_leg := 1.0 - exp(-10.0 * delta)
		_leg_left.rotation.x = lerp_angle(_leg_left.rotation.x, 0.0, k_leg)
		_leg_right.rotation.x = lerp_angle(_leg_right.rotation.x, 0.0, k_leg)

	if _weak_glow != null:
		_weak_glow.visible = true
		if guard_open:
			var pulse := 1.22 + 0.2 * sin(_elapsed * 6.0)
			_weak_glow.scale = _weak_glow_base * pulse
		else:
			_weak_glow.scale = _weak_glow_base * 0.56


func _pose_targets() -> Dictionary:
	var bob := absf(sin(_walk_phase)) * 0.06 if _is_walking else sin(_elapsed * 1.4) * 0.012
	_torso.position.y = lerpf(_torso.position.y, WAIST_Y + bob, 0.2)
	var stride_y := sin(_walk_phase) * 0.06 if _is_walking else 0.0
	var pose := {
		"torso_x": 0.08, "torso_y": stride_y, "torso_z": sin(_walk_phase) * 0.035 if _is_walking else 0.0,
		"head_x": 0.04, "head_y": -stride_y * 0.8, "shield_x": -0.24, "shield_z": -0.05,
		"spear_x": 0.06 + stride_y, "spear_z": 0.05,
	}

	match state:
		State.INTRO:
			pose["torso_x"] = -0.08
			pose["head_x"] = -0.06
			pose["shield_x"] = 0.1
			pose["shield_z"] = 0.1
			pose["spear_x"] = -0.75 + sin(_elapsed * 3.0) * 0.18
		State.CHASE:
			pose["torso_x"] = 0.1
			pose["head_x"] = 0.02
			pose["shield_x"] = -0.24 + sin(_elapsed * 2.2) * 0.03
			pose["spear_x"] = 0.06 + stride_y * 0.6
		State.TELEGRAPH:
			match current_attack:
				"slam":
					pose["torso_x"] = -0.24
					pose["torso_z"] = -0.05
					pose["head_x"] = -0.04
					pose["shield_x"] = 0.14
					pose["shield_z"] = 0.22
					pose["spear_x"] = -1.35
					pose["spear_z"] = -0.12
				"sweep":
					pose["torso_y"] = 0.62
					pose["torso_x"] = -0.05
					pose["head_x"] = 0.0
					pose["shield_x"] = -0.95
					pose["shield_z"] = 0.28
					pose["spear_x"] = 0.12
				"charge":
					pose["torso_x"] = 0.36
					pose["head_x"] = 0.22
					pose["shield_x"] = 0.3
					pose["shield_z"] = 0.35
					pose["spear_x"] = -0.12
					pose["spear_z"] = -0.1
		State.STRIKE:
			match current_attack:
				"slam":
					pose["torso_x"] = 0.42
					pose["head_x"] = 0.16
					pose["shield_x"] = 0.26
					pose["shield_z"] = -0.12
					pose["spear_x"] = 0.55
					pose["spear_z"] = 0.1
				"sweep":
					pose["torso_y"] = -0.62
					pose["torso_x"] = 0.06
					pose["head_x"] = 0.05
					pose["shield_x"] = -1.08
					pose["shield_z"] = -0.3
					pose["spear_x"] = 0.16
				"charge":
					pose["torso_x"] = 0.34
					pose["head_x"] = -0.08
					pose["shield_x"] = 0.26
					pose["shield_z"] = 0.3
					pose["spear_x"] = -0.22
		State.RECOVER:
			if guard_open:
				# Reeling and exposed: chest open, arms flung wide, head back.
				var wobble := sin(_elapsed * 5.0) * 0.04
				pose["torso_x"] = -0.2 + wobble
				pose["torso_y"] = sin(_elapsed * 2.6) * 0.12
				pose["torso_z"] = wobble
				pose["head_x"] = -0.46
				pose["head_y"] = sin(_elapsed * 3.1) * 0.15
				pose["shield_x"] = 0.62
				pose["shield_z"] = 0.55
				pose["spear_x"] = 0.34
				pose["spear_z"] = -0.25
			else:
				# Quick reset between combo hits: guard stays up.
				pose["torso_x"] = 0.1
				pose["torso_y"] = -0.25
				pose["head_x"] = 0.05
				pose["shield_x"] = -0.7
				pose["shield_z"] = 0.1
				pose["spear_x"] = -0.1
		State.STAGGER:
			pose["torso_x"] = -0.25
			pose["head_x"] = -0.32
			pose["shield_x"] = -0.15
			pose["spear_x"] = -0.25

	return pose


func _w(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y - WAIST_Y, z)


# --- Debug / test hooks -----------------------------------------------------

func debug_set_fight_time(seconds: float) -> void:
	fight_time = seconds
	_tick_phase()


func debug_force_exposed(value: bool) -> void:
	_guard_grace_left = 0.0
	_set_guard_open(value)


func _build_visuals() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	_visual.scale = Vector3.ONE * VISUAL_SCALE
	add_child(_visual)

	# --- Materials -----------------------------------------------------------
	var bronze := BlockoutKit.toon(Color("8a5a2c"), {
		"shadow_tint": Color(0.24, 0.17, 0.3), "rim_color": Color(1.0, 0.78, 0.48),
		"rim_strength": 0.42, "specular_strength": 0.45, "shininess": 28.0, "metallic_tint": 0.35,
		"cool_rim_strength": 0.16, "outline": 0.01,
	})
	var bronze_light := BlockoutKit.toon(Color("9f6a33"), {
		"shadow_tint": Color(0.3, 0.2, 0.3), "rim_color": Color(1.0, 0.82, 0.52),
		"rim_strength": 0.44, "specular_strength": 0.5, "shininess": 30.0, "metallic_tint": 0.38,
		"cool_rim_strength": 0.15, "outline": 0.007,
	})
	var bronze_dark := BlockoutKit.toon(Color("47301f"), {
		"shadow_tint": Color(0.15, 0.11, 0.22), "rim_color": Color(1.0, 0.7, 0.42),
		"rim_strength": 0.36, "specular_strength": 0.3, "shininess": 22.0, "metallic_tint": 0.25,
		"cool_rim_strength": 0.15, "outline": 0.009,
	})
	var bronze_hi := BlockoutKit.toon(Color("c28c42"), {
		"shadow_tint": Color(0.4, 0.25, 0.24), "rim_color": Color(1.0, 0.88, 0.6),
		"rim_strength": 0.5, "specular_strength": 0.62, "shininess": 34.0, "metallic_tint": 0.45,
	})
	var leather := BlockoutKit.toon(Color("57352a"), {
		"shadow_tint": Color(0.2, 0.14, 0.24), "rim_color": Color(1.0, 0.7, 0.42),
		"rim_strength": 0.32, "specular_strength": 0.18, "shininess": 16.0, "outline": 0.008,
	})
	var leather_dark := BlockoutKit.toon(Color("2f1d1b"), {
		"shadow_tint": Color(0.12, 0.09, 0.17), "rim_color": Color(0.96, 0.64, 0.4),
		"rim_strength": 0.28, "specular_strength": 0.16, "outline": 0.007,
	})
	var crimson := BlockoutKit.toon(Color("761a20"), {
		"cloth": true, "shadow_tint": Color(0.24, 0.1, 0.2), "rim_color": Color(1.0, 0.6, 0.42),
		"rim_strength": 0.36, "specular_strength": 0.06, "sheen": 0.05,
		"pattern_strength": 0.06, "pattern_scale": 22.0, "pattern_color": Color("6c161d"), "outline": 0.01,
	})
	var crimson_dark := BlockoutKit.toon(Color("4a1117"), {
		"cloth": true, "shadow_tint": Color(0.16, 0.07, 0.16), "rim_color": Color(0.95, 0.55, 0.4),
		"rim_strength": 0.32, "specular_strength": 0.05, "outline": 0.009,
	})
	var skin := BlockoutKit.toon(Color("7f4f3a"), {
		"shadow_tint": Color(0.34, 0.2, 0.28), "rim_color": Color(1.0, 0.72, 0.48),
		"rim_strength": 0.28, "specular_strength": 0.12, "outline": 0.006,
	})
	var dark := BlockoutKit.toon(Color("1d1416"), {
		"shadow_tint": Color(0.1, 0.07, 0.12), "rim_color": Color(0.9, 0.6, 0.4),
		"rim_strength": 0.24, "specular_strength": 0.14, "outline": 0.005,
	})
	var wood := BlockoutKit.toon(Color("4a2e1c"), {
		"shadow_tint": Color(0.17, 0.12, 0.2), "rim_color": Color(1.0, 0.7, 0.4),
		"rim_strength": 0.3, "specular_strength": 0.14, "outline": 0.008,
	})
	var iron := BlockoutKit.toon(Color("d3d0c7"), {
		"shadow_tint": Color(0.4, 0.42, 0.56), "rim_color": Color(1.0, 0.94, 0.82),
		"rim_strength": 0.55, "specular_strength": 0.66, "shininess": 38.0, "metallic_tint": 0.5,
		"outline": 0.007,
	})
	var gold := BlockoutKit.toon(Color("cfa04a"), {
		"shadow_tint": Color(0.42, 0.26, 0.2), "rim_color": Color(1.0, 0.9, 0.65),
		"rim_strength": 0.52, "specular_strength": 0.66, "shininess": 34.0, "metallic_tint": 0.42,
	})
	var eye_glow := BlockoutKit.toon(Color("ffb46a"), {
		"rim_strength": 0.0, "emission_color": Color("ff9a45"), "emission_strength": 3.4,
	})
	var weak_glow := BlockoutKit.toon(Color("ffe6a8"), {
		"rim_strength": 0.0, "emission_color": Color("ffd36b"), "emission_strength": 3.8,
	})

	# --- Legs (pivot at hip height, meshes hang downwards) -------------------
	_leg_left = Node3D.new()
	_leg_left.name = "LegLeft"
	_leg_left.position = Vector3(-0.36, 1.4, 0.0)
	_visual.add_child(_leg_left)
	_leg_right = Node3D.new()
	_leg_right.name = "LegRight"
	_leg_right.position = Vector3(0.36, 1.4, 0.0)
	_visual.add_child(_leg_right)
	for leg in [_leg_left, _leg_right]:
		# Armoured cuisse.
		SculptKit.add(leg, SculptKit.vertical_loft([
			{"y": -0.66, "rx": 0.185, "rz": 0.2, "n": 2.15},
			{"y": -0.46, "rx": 0.212, "rz": 0.232, "n": 2.15, "fold": 0.012, "folds": 5},
			{"y": -0.22, "rx": 0.248, "rz": 0.262, "n": 2.15},
			{"y": 0.02, "rx": 0.268, "rz": 0.278, "n": 2.15},
			{"y": 0.14, "rx": 0.242, "rz": 0.25, "n": 2.15},
		], 24, true, true), bronze_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Cuisse")
		SculptKit.add(leg, SculptKit.sculpted_sphere(Vector3(0.165, 0.25, 0.065), 12, 20), bronze, Vector3(0.0, -0.27, 0.215), Vector3(6.0, 0.0, 0.0), Vector3.ONE, "CuissePlate")
		SculptKit.add(leg, SculptKit.band(0.0, -0.6, 0.0, 0.2, 0.215, 0.03, 0.016, 24, 2.15), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CuisseTrim")
		# Knee guard with spike.
		SculptKit.add(leg, SculptKit.sculpted_sphere(Vector3(0.185, 0.17, 0.18), 12, 20), bronze, Vector3(0.0, -0.63, 0.04), Vector3.ZERO, Vector3.ONE, "KneeGuard")
		SculptKit.add(leg, SculptKit.tube([Vector3(0.0, -0.62, 0.18), Vector3(0.0, -0.585, 0.29), Vector3(0.0, -0.565, 0.36)], [0.085, 0.05, 0.0], 10, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "KneeSpike")
		# Greave.
		SculptKit.add(leg, SculptKit.vertical_loft([
			{"y": -1.3, "rx": 0.135, "rz": 0.152, "cz": 0.0, "n": 2.15},
			{"y": -1.12, "rx": 0.152, "rz": 0.172, "cz": -0.012, "n": 2.15},
			{"y": -0.92, "rx": 0.174, "rz": 0.192, "cz": -0.02, "n": 2.15},
			{"y": -0.76, "rx": 0.186, "rz": 0.196, "cz": -0.01, "n": 2.15},
			{"y": -0.68, "rx": 0.19, "rz": 0.196, "cz": 0.0, "n": 2.15},
		], 24, true, true), bronze, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Greave")
		SculptKit.add(leg, SculptKit.tube([Vector3(0.0, -0.73, 0.185), Vector3(0.0, -0.95, 0.178), Vector3(0.0, -1.22, 0.148)], [0.03, 0.044, 0.022], 8, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "GreaveRidge")
		SculptKit.add(leg, SculptKit.band(0.0, -0.725, 0.0, 0.193, 0.202, 0.032, 0.018, 24, 2.15), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "GreaveTrim")
		SculptKit.add(leg, SculptKit.band(0.0, -1.235, 0.0, 0.146, 0.162, 0.03, 0.015, 24, 2.15), leather, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "AnkleWrap")
		# Heavy armoured boot.
		var flat_boot := func(p: Vector3, _d: Vector3) -> Vector3:
			if p.y < -0.04:
				p.y = -0.04 + (p.y + 0.04) * 0.18
			return p
		SculptKit.add(leg, SculptKit.sculpted_sphere(Vector3(0.175, 0.13, 0.36), 12, 22, flat_boot), leather_dark, Vector3(0.0, -1.3, 0.115), Vector3.ZERO, Vector3.ONE, "Boot")
		SculptKit.add(leg, SculptKit.sculpted_sphere(Vector3(0.176, 0.088, 0.155), 10, 18), bronze, Vector3(0.0, -1.312, 0.31), Vector3(-6.0, 0.0, 0.0), Vector3.ONE, "ToePlate")
		SculptKit.add(leg, SculptKit.sculpted_sphere(Vector3(0.178, 0.07, 0.13), 9, 16), bronze_dark, Vector3(0.0, -1.29, 0.2), Vector3(-4.0, 0.0, 0.0), Vector3.ONE, "FootPlate")
		SculptKit.add(leg, SculptKit.tube([Vector3(0.0, -1.374, -0.17), Vector3(0.0, -1.376, 0.02), Vector3(0.0, -1.376, 0.22), Vector3(0.0, -1.372, 0.43)], [Vector2(0.026, 0.155), Vector2(0.026, 0.182), Vector2(0.026, 0.182), Vector2(0.022, 0.148)], 14, true, Vector3.UP), leather_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Sole")
		SculptKit.add(leg, SculptKit.band(0.0, -1.06, 0.012, 0.16, 0.18, 0.04, 0.02, 22, 2.15), leather_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BootStrap")

	_legs_marker = Marker3D.new()
	_legs_marker.name = "LegsMarker"
	_legs_marker.position = Vector3(0.0, 0.75, 0.0)
	_visual.add_child(_legs_marker)

	# --- Torso pivot (waist) -------------------------------------------------
	_torso = Node3D.new()
	_torso.name = "TorsoPivot"
	_torso.position = Vector3(0.0, WAIST_Y, 0.0)
	_visual.add_child(_torso)

	# Leather under-suit at the waist.
	SculptKit.add(_torso, SculptKit.vertical_loft([
		{"y": -0.3, "rx": 0.46, "rz": 0.35, "n": 2.2},
		{"y": 0.05, "rx": 0.48, "rz": 0.36, "n": 2.25},
	], 26, true, true), leather_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "UnderSuit")

	# Layered war skirt (pteruges) with gold studs.
	var strip_count := 14
	for i in strip_count:
		var theta := TAU * float(i) / float(strip_count) + PI / float(strip_count)
		var sx := sin(theta)
		var cz := cos(theta)
		var top := Vector3(sx * 0.475, -0.03, cz * 0.36)
		var mid := Vector3(sx * 0.515, -0.34, cz * 0.39)
		var bot := Vector3(sx * 0.555, -0.62 - 0.025 * absf(sx), cz * 0.42)
		var strip_mat: Material = bronze_dark if i % 2 == 0 else leather
		SculptKit.add(_torso, SculptKit.tube([top, mid, bot], [Vector2(0.024, 0.085), Vector2(0.022, 0.092), Vector2(0.018, 0.076)], 8, true, Vector3(sx, 0.0, cz)), strip_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Pteruge%d" % i)
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.036, 0.036, 0.03), 6, 10), bronze_hi, bot + Vector3(sx * 0.02, 0.05, cz * 0.02), Vector3.ZERO, Vector3.ONE, "PterugeStud%d" % i)

	# Crimson tabard hanging at the front.
	SculptKit.add(_torso, SculptKit.tube([Vector3(0.0, -0.08, 0.385), Vector3(0.0, -0.36, 0.435), Vector3(0.0, -0.66, 0.45), Vector3(0.0, -0.86, 0.44)], [Vector2(0.022, 0.105), Vector2(0.02, 0.132), Vector2(0.018, 0.14), Vector2(0.016, 0.118)], 8, true, Vector3(0.0, 0.0, 1.0)), crimson, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Tabard")
	SculptKit.add(_torso, SculptKit.tube([Vector3(-0.1, -0.846, 0.442), Vector3(0.0, -0.856, 0.454), Vector3(0.1, -0.846, 0.442)], 0.016, 8, true, Vector3.UP), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "TabardTrim")

	# War belt and bronze buckle plate.
	SculptKit.add(_torso, SculptKit.band(0.0, -0.015, 0.0, 0.52, 0.398, 0.075, 0.03, 32, 2.25), leather, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Belt")
	SculptKit.add(_torso, SculptKit.band(0.0, 0.032, 0.0, 0.534, 0.41, 0.036, 0.022, 32, 2.25), bronze_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BeltBand")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.16, 0.15, 0.06), 10, 18), bronze_hi, Vector3(0.0, -0.005, 0.415), Vector3.ZERO, Vector3.ONE, "BucklePlate")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.1, 0.095, 0.055), 10, 16), bronze, Vector3(0.0, -0.005, 0.455), Vector3.ZERO, Vector3.ONE, "BuckleInner")
	SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.045, 0.045, 0.04), 8, 14), crimson, Vector3(0.0, -0.005, 0.495), Vector3.ZERO, Vector3.ONE, "BuckleGem")
	for i in 10:
		var btheta := deg_to_rad(-72.0 + float(i) * 16.0)
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.04, 0.04, 0.034), 6, 10), gold, Vector3(sin(btheta) * 0.532, 0.03, cos(btheta) * 0.41), Vector3.ZERO, Vector3.ONE, "BeltStud%d" % i)

	# Muscled bronze cuirass.
	SculptKit.add(_torso, SculptKit.vertical_loft([
		{"y": -0.14, "rx": 0.44, "rz": 0.335, "n": 2.3},
		{"y": 0.08, "rx": 0.475, "rz": 0.36, "n": 2.35},
		{"y": 0.32, "rx": 0.55, "rz": 0.39, "n": 2.4},
		{"y": 0.55, "rx": 0.64, "rz": 0.41, "n": 2.45},
		{"y": 0.74, "rx": 0.7, "rz": 0.4, "n": 2.45},
		{"y": 0.88, "rx": 0.66, "rz": 0.36, "n": 2.4},
		{"y": 0.98, "rx": 0.44, "rz": 0.29, "n": 2.2},
		{"y": 1.05, "rx": 0.25, "rz": 0.23, "n": 2.0},
	], 32, true, true), bronze, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Cuirass")
	# Pectoral plates.
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.245, 0.195, 0.12), 14, 22), bronze_light, Vector3(sd * 0.255, 0.6, 0.325), Vector3(-8.0, 0.0, sd * -8.0), Vector3.ONE, "Pectoral")
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.032, 0.032, 0.026), 6, 10), gold, Vector3(sd * 0.44, 0.72, 0.31), Vector3.ZERO, Vector3.ONE, "PecRivetA")
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.032, 0.032, 0.026), 6, 10), gold, Vector3(sd * 0.11, 0.73, 0.42), Vector3.ZERO, Vector3.ONE, "PecRivetB")
	# Segmented abdominal plates.
	for k in 3:
		var ay := 0.29 - float(k) * 0.135
		var sw := 0.25 - float(k) * 0.015
		SculptKit.add(_torso, SculptKit.tube([Vector3(-sw, ay, 0.37), Vector3(-sw * 0.5, ay - 0.012, 0.395), Vector3(0.0, ay - 0.018, 0.408), Vector3(sw * 0.5, ay - 0.012, 0.395), Vector3(sw, ay, 0.37)], [Vector2(0.042, 0.035), Vector2(0.052, 0.05), Vector2(0.055, 0.055), Vector2(0.052, 0.05), Vector2(0.042, 0.035)], 8, true, Vector3(0.0, 0.0, 1.0)), bronze_light, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "AbPlate%d" % k)
	SculptKit.add(_torso, SculptKit.tube([Vector3(0.0, 0.86, 0.345), Vector3(0.0, 0.7, 0.41), Vector3(0.0, 0.46, 0.432), Vector3(0.0, 0.32, 0.42)], [0.04, 0.052, 0.048, 0.03], 10, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SternumRidge")
	# Gorget and bronze collar.
	SculptKit.add(_torso, SculptKit.band(0.0, 0.99, 0.0, 0.435, 0.305, 0.042, 0.028, 30, 2.15), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CollarTrim")
	SculptKit.add(_torso, SculptKit.vertical_loft([
		{"y": 0.97, "rx": 0.31, "rz": 0.275},
		{"y": 1.12, "rx": 0.275, "rz": 0.245},
	], 26, false, false), leather_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Gorget")

	# Heavy layered pauldrons with bronze rims and spikes.
	for side in [-1.0, 1.0]:
		var sp: float = float(side)
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.36, 0.3, 0.39), 14, 26), bronze, Vector3(sp * 0.78, 0.86, 0.0), Vector3(0.0, 0.0, sp * -10.0), Vector3.ONE, "Pauldron")
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.33, 0.235, 0.355), 12, 22), bronze_dark, Vector3(sp * 0.9, 0.7, 0.0), Vector3(0.0, 0.0, sp * -24.0), Vector3.ONE, "PauldronLower")
		SculptKit.add(_torso, SculptKit.band(sp * 0.86, 0.655, 0.0, 0.268, 0.29, 0.03, 0.02, 26, 2.1), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "PauldronRim")
		SculptKit.add(_torso, SculptKit.tube([Vector3(sp * 0.78, 0.95, 0.27), Vector3(sp * 0.78, 1.085, 0.04), Vector3(sp * 0.78, 1.0, -0.24), Vector3(sp * 0.78, 0.84, -0.36)], [0.045, 0.06, 0.055, 0.03], 8, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "PauldronRidge")
		SculptKit.add(_torso, SculptKit.sculpted_sphere(Vector3(0.08, 0.08, 0.08), 8, 14), gold, Vector3(sp * 0.92, 1.0, 0.0), Vector3.ZERO, Vector3.ONE, "PauldronBoss")
		SculptKit.add(_torso, SculptKit.tube([Vector3(sp * 0.93, 1.03, 0.0), Vector3(sp * 1.06, 1.18, 0.0), Vector3(sp * 1.17, 1.31, 0.0)], [0.075, 0.046, 0.0], 9, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "PauldronSpike")

	# Billowing crimson cape hanging from the shoulders.
	var cape_rings: Array = []
	var cape_cols := 23
	var cape_rows := 10
	for i in cape_rows:
		var t := 1.0 - float(i) / float(cape_rows - 1)
		var ring: Array = []
		var rx := lerpf(0.6, 0.84, t)
		var rz := lerpf(0.3, 0.42, t)
		var cz := lerpf(-0.14, -0.27, t)
		var y_base := lerpf(0.84, -0.98, t)
		var famp := lerpf(0.012, 0.075, pow(t, 1.2))
		var phase := lerpf(0.15, -0.65, t)
		for j in cape_cols:
			var theta := lerpf(deg_to_rad(106.0), deg_to_rad(254.0), float(j) / float(cape_cols - 1))
			var backness := pow(maxf(sin(theta * 0.5), 0.0), 1.3)
			var fold := 1.0 + famp * sin(6.0 * theta + phase)
			var drop := 0.11 * backness * pow(t, 1.5)
			var pleat := sin(9.0 * theta + phase * 1.4) * 0.04 * t
			ring.append(Vector3(sin(theta) * rx * fold, y_base - drop, cz + cos(theta) * rz * fold - pleat))
		cape_rings.append(ring)
	SculptKit.add(_torso, SculptKit.rings_mesh(cape_rings, null, null, false), crimson, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Cape")
	var cape_hem: Array = []
	for p in cape_rings[0]:
		var pp: Vector3 = p
		var inward := Vector3(pp.x, 0.0, pp.z + 0.2).normalized()
		cape_hem.append(pp + inward * 0.004 - Vector3(0.0, 0.006, 0.0))
	SculptKit.add(_torso, SculptKit.tube(cape_hem, 0.02, 8, true, Vector3.UP), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CapeTrim")

	_torso_marker = Marker3D.new()
	_torso_marker.name = "TorsoMarker"
	_torso_marker.position = _w(0.0, 2.45, 0.25)
	_torso.add_child(_torso_marker)

	# --- Shield arm (screen left) -------------------------------------------
	_shield_arm = Node3D.new()
	_shield_arm.name = "ShieldArmPivot"
	_shield_arm.position = _w(-0.72, 2.8, 0.0)
	_torso.add_child(_shield_arm)
	SculptKit.add(_shield_arm, SculptKit.sculpted_sphere(Vector3(0.225, 0.22, 0.225), 12, 22), bronze_dark, Vector3(-0.08, -0.08, 0.0), Vector3.ZERO, Vector3.ONE, "ShieldShoulder")
	SculptKit.add(_shield_arm, SculptKit.tube([Vector3(-0.08, -0.08, 0.0), Vector3(-0.2, -0.36, 0.04), Vector3(-0.31, -0.63, 0.07)], [0.215, 0.19, 0.17], 14, true, Vector3.UP), bronze_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ShieldUpperArm")
	SculptKit.add(_shield_arm, SculptKit.sculpted_sphere(Vector3(0.2, 0.2, 0.2), 12, 20), bronze, Vector3(-0.33, -0.72, 0.08), Vector3.ZERO, Vector3.ONE, "ShieldElbow")
	SculptKit.add(_shield_arm, SculptKit.tube([Vector3(-0.42, -0.72, 0.02), Vector3(-0.62, -0.78, -0.04)], [0.085, 0.0], 9, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ShieldElbowSpike")
	SculptKit.add(_shield_arm, SculptKit.tube([Vector3(-0.33, -0.73, 0.1), Vector3(-0.3, -0.82, 0.25), Vector3(-0.25, -0.92, 0.44)], [0.175, 0.185, 0.15], 14, true, Vector3.UP), bronze, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ShieldForearm")
	SculptKit.add(_shield_arm, SculptKit.tube([Vector3(-0.42, -0.76, 0.12), Vector3(-0.39, -0.86, 0.26), Vector3(-0.33, -0.94, 0.42)], [0.042, 0.045, 0.028], 8, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ShieldVambraceRidge")
	SculptKit.add(_shield_arm, SculptKit.sculpted_sphere(Vector3(0.17, 0.15, 0.16), 10, 18), skin, Vector3(-0.24, -0.93, 0.5), Vector3.ZERO, Vector3.ONE, "ShieldHand")
	# Round sun-shield.
	var shield_sections := [
		{"y": -0.075, "rx": 0.5, "rz": 0.5},
		{"y": -0.055, "rx": 0.72, "rz": 0.72},
		{"y": -0.02, "rx": 0.835, "rz": 0.835},
		{"y": 0.02, "rx": 0.82, "rz": 0.82},
		{"y": 0.065, "rx": 0.72, "rz": 0.72},
		{"y": 0.105, "rx": 0.52, "rz": 0.52},
		{"y": 0.13, "rx": 0.26, "rz": 0.26},
	]
	SculptKit.add(_shield_arm, SculptKit.vertical_loft(shield_sections, 36, true, true), bronze, Vector3(-0.23, -0.94, 0.6), Vector3(90.0, 0.0, 0.0), Vector3.ONE, "ShieldBody")
	for i in 10:
		var ra := TAU * float(i) / 10.0 + 0.25
		var dir := Vector2(cos(ra), sin(ra))
		var ray_path := [Vector3(-0.23 + dir.x * 0.2, -0.94 + dir.y * 0.2, 0.722), Vector3(-0.23 + dir.x * 0.7, -0.94 + dir.y * 0.7, 0.668)]
		SculptKit.add(_shield_arm, SculptKit.tube(ray_path, [0.04, 0.018], 8, true, Vector3(0.0, 0.0, 1.0)), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "ShieldRay%d" % i)
	BlockoutKit.torus(_shield_arm, Vector3(-0.23, -0.94, 0.648), 0.77, 0.86, bronze_hi, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.torus(_shield_arm, Vector3(-0.23, -0.94, 0.69), 0.43, 0.5, bronze_hi, Vector3(90.0, 0.0, 0.0))
	SculptKit.add(_shield_arm, SculptKit.sculpted_sphere(Vector3(0.22, 0.22, 0.13), 12, 22), bronze_dark, Vector3(-0.23, -0.94, 0.72), Vector3.ZERO, Vector3.ONE, "ShieldBoss")
	SculptKit.add(_shield_arm, SculptKit.sculpted_sphere(Vector3(0.105, 0.105, 0.085), 10, 18), gold, Vector3(-0.23, -0.94, 0.815), Vector3.ZERO, Vector3.ONE, "ShieldBossCap")
	for i in 14:
		var sa := TAU * float(i) / 14.0
		SculptKit.add(_shield_arm, SculptKit.sculpted_sphere(Vector3(0.045, 0.045, 0.038), 6, 10), gold, Vector3(-0.23 + cos(sa) * 0.805, -0.94 + sin(sa) * 0.805, 0.636), Vector3.ZERO, Vector3.ONE, "ShieldRimStud%d" % i)

	_shield_marker = Marker3D.new()
	_shield_marker.name = "ShieldMarker"
	_shield_marker.position = Vector3(-0.23, -0.94, 0.6)
	_shield_arm.add_child(_shield_marker)

	# --- Spear arm (screen right) -------------------------------------------
	_spear_arm = Node3D.new()
	_spear_arm.name = "SpearArmPivot"
	_spear_arm.position = _w(0.72, 2.8, 0.0)
	_torso.add_child(_spear_arm)
	SculptKit.add(_spear_arm, SculptKit.sculpted_sphere(Vector3(0.22, 0.22, 0.22), 12, 22), bronze_dark, Vector3(0.08, -0.08, 0.0), Vector3.ZERO, Vector3.ONE, "SpearShoulder")
	SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.08, -0.08, 0.0), Vector3(0.2, -0.36, 0.04), Vector3(0.31, -0.63, 0.07)], [0.21, 0.19, 0.17], 14, true, Vector3.UP), bronze_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearUpperArm")
	SculptKit.add(_spear_arm, SculptKit.sculpted_sphere(Vector3(0.2, 0.2, 0.2), 12, 20), bronze, Vector3(0.33, -0.72, 0.08), Vector3.ZERO, Vector3.ONE, "SpearElbow")
	SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.42, -0.72, 0.02), Vector3(0.62, -0.8, -0.04)], [0.085, 0.0], 9, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearElbowSpike")
	SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.33, -0.73, 0.1), Vector3(0.35, -0.78, 0.27), Vector3(0.38, -0.82, 0.44)], [0.175, 0.18, 0.15], 14, true, Vector3.UP), bronze, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearForearm")
	SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.42, -0.76, 0.12), Vector3(0.44, -0.81, 0.27), Vector3(0.46, -0.84, 0.42)], [0.042, 0.045, 0.028], 8, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearVambraceRidge")
	SculptKit.add(_spear_arm, SculptKit.sculpted_sphere(Vector3(0.17, 0.17, 0.15), 10, 18), skin, Vector3(0.39, -0.815, 0.5), Vector3.ZERO, Vector3.ONE, "SpearHand")
	for k in 4:
		var fy := -0.9 + float(k) * 0.052
		SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.3, fy, 0.572), Vector3(0.4, fy - 0.008, 0.602), Vector3(0.48, fy, 0.57)], [0.04, 0.044, 0.034], 7, true, Vector3.UP), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearFinger%d" % k)
	SculptKit.add(_spear_arm, SculptKit.sculpted_sphere(Vector3(0.05, 0.06, 0.075), 8, 14), skin, Vector3(0.33, -0.79, 0.585), Vector3.ZERO, Vector3.ONE, "SpearThumb")
	# Tall spear shaft, grip wraps, socket, leaf blade and tassels.
	SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.4, -2.32, 0.54), Vector3(0.4, -0.4, 0.54), Vector3(0.4, 1.55, 0.54)], 0.052, 12, true, Vector3.UP), wood, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearShaft")
	for k in 3:
		SculptKit.add(_spear_arm, SculptKit.band(0.4, -1.06 + float(k) * 0.11, 0.54, 0.074, 0.074, 0.036, 0.014, 16, 2.0), leather_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearWrap%d" % k)
	SculptKit.add(_spear_arm, SculptKit.band(0.4, -2.27, 0.54, 0.082, 0.082, 0.055, 0.025, 18, 2.0), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearButt")
	SculptKit.add(_spear_arm, SculptKit.sculpted_sphere(Vector3(0.068, 0.09, 0.068), 8, 14), bronze_hi, Vector3(0.4, -2.36, 0.54), Vector3.ZERO, Vector3.ONE, "SpearButtTip")
	SculptKit.add(_spear_arm, SculptKit.band(0.4, 1.43, 0.54, 0.092, 0.092, 0.075, 0.024, 18, 2.0), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearSocket")
	SculptKit.add(_spear_arm, SculptKit.band(0.4, 1.33, 0.54, 0.082, 0.082, 0.035, 0.018, 18, 2.0), leather_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearSocketWrap")
	SculptKit.add(_spear_arm, SculptKit.vertical_loft([
		{"y": 1.56, "rx": 0.055, "rz": 0.034},
		{"y": 1.7, "rx": 0.16, "rz": 0.048},
		{"y": 1.86, "rx": 0.138, "rz": 0.042},
		{"y": 2.04, "rx": 0.078, "rz": 0.03},
		{"y": 2.2, "rx": 0.006, "rz": 0.005},
	], 14, true, true), iron, Vector3(0.4, 0.0, 0.54), Vector3.ZERO, Vector3.ONE, "SpearBlade")
	SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.36, 1.4, 0.52), Vector3(0.33, 1.18, 0.5), Vector3(0.31, 0.96, 0.53)], [Vector2(0.02, 0.05), Vector2(0.018, 0.058), Vector2(0.01, 0.03)], 7, true, Vector3(0.0, 0.0, 1.0)), crimson, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearTasselA")
	SculptKit.add(_spear_arm, SculptKit.tube([Vector3(0.44, 1.4, 0.52), Vector3(0.47, 1.17, 0.5), Vector3(0.5, 0.95, 0.53)], [Vector2(0.02, 0.05), Vector2(0.018, 0.058), Vector2(0.01, 0.03)], 7, true, Vector3(0.0, 0.0, 1.0)), crimson_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "SpearTasselB")

	# --- Head pivot (neck) ---------------------------------------------------
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = _w(0.0, 2.95, 0.03)
	_torso.add_child(_head)
	SculptKit.add(_head, SculptKit.vertical_loft([
		{"y": -0.22, "rx": 0.24, "rz": 0.23},
		{"y": 0.0, "rx": 0.21, "rz": 0.2},
		{"y": 0.16, "rx": 0.19, "rz": 0.18},
	], 22, false, false), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Neck")
	SculptKit.add(_head, SculptKit.band(0.0, 0.0, 0.02, 0.24, 0.225, 0.022, 0.02, 24, 2.1), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "GorgetTrim")
	# Heavy jaw and face.
	var jaw_deform := func(pos: Vector3, dir: Vector3) -> Vector3:
		var p := pos
		if dir.y < 0.0:
			var t := clampf(-dir.y, 0.0, 1.0)
			p.x *= 1.0 + 0.06 * sin(t * PI)
			if dir.z > 0.0:
				p.z += 0.03 * t * dir.z
		return p
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.21, 0.25, 0.22), 16, 30, jaw_deform), skin, Vector3(0.0, 0.27, 0.05), Vector3.ZERO, Vector3.ONE, "Face")
	SculptKit.add(_head, SculptKit.tube([Vector3(0.0, 0.39, 0.235), Vector3(0.0, 0.31, 0.28), Vector3(0.0, 0.26, 0.288)], [0.036, 0.045, 0.05], 10, true, Vector3.UP), skin, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "NoseBridge")
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.055, 0.045, 0.05), 9, 16), skin, Vector3(0.0, 0.25, 0.288), Vector3.ZERO, Vector3.ONE, "NoseTip")
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.034, 0.028, 0.034), 7, 12), skin, Vector3(sd * 0.048, 0.236, 0.27), Vector3.ZERO, Vector3.ONE, "Nostril")
		# Dark eye sockets and burning eyes.
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.088, 0.058, 0.04), 9, 16), dark, Vector3(sd * 0.095, 0.36, 0.222), Vector3.ZERO, Vector3.ONE, "Socket")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.042, 0.03, 0.025), 9, 16), eye_glow, Vector3(sd * 0.092, 0.358, 0.243), Vector3.ZERO, Vector3.ONE, "EyeGlow")
		SculptKit.add(_head, SculptKit.tube([Vector3(sd * 0.028, 0.405, 0.252), Vector3(sd * 0.1, 0.432, 0.222), Vector3(sd * 0.18, 0.404, 0.168)], [0.03, 0.042, 0.026], 8, true, Vector3.UP), dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Brow")
		# Cheek guards with gold trim.
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.075, 0.17, 0.15), 11, 20), bronze, Vector3(sd * 0.245, 0.27, 0.115), Vector3(0.0, 0.0, sd * -8.0), Vector3.ONE, "CheekGuard")
		SculptKit.add(_head, SculptKit.tube([Vector3(sd * 0.285, 0.405, 0.15), Vector3(sd * 0.305, 0.28, 0.16), Vector3(sd * 0.28, 0.14, 0.17)], [0.022, 0.026, 0.02], 7, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CheekGuardTrim")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.036, 0.036, 0.028), 6, 10), gold, Vector3(sd * 0.272, 0.4, 0.16), Vector3.ZERO, Vector3.ONE, "CheekStud")
	# Black beard with sculpted hanging locks.
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.225, 0.17, 0.215), 12, 24), dark, Vector3(0.0, 0.14, 0.09), Vector3.ZERO, Vector3.ONE, "BeardMass")
	var beard_locks := [
		[[Vector3(0.0, 0.11, 0.275), Vector3(0.0, 0.03, 0.292), Vector3(0.0, -0.07, 0.275)], [0.065, 0.06, 0.02]],
		[[Vector3(-0.075, 0.12, 0.255), Vector3(-0.085, 0.05, 0.275), Vector3(-0.07, -0.035, 0.265)], [0.055, 0.05, 0.018]],
		[[Vector3(0.075, 0.12, 0.255), Vector3(0.085, 0.05, 0.275), Vector3(0.07, -0.035, 0.265)], [0.055, 0.05, 0.018]],
		[[Vector3(-0.15, 0.15, 0.2), Vector3(-0.165, 0.08, 0.225), Vector3(-0.15, 0.005, 0.22)], [0.052, 0.048, 0.018]],
		[[Vector3(0.15, 0.15, 0.2), Vector3(0.165, 0.08, 0.225), Vector3(0.15, 0.005, 0.22)], [0.052, 0.048, 0.018]],
	]
	for i in beard_locks.size():
		var lock: Array = beard_locks[i]
		SculptKit.add(_head, SculptKit.tube(lock[0], lock[1], 8, true, Vector3.UP), dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BeardLock%d" % i)
	# Snarling mouth line.
	SculptKit.add(_head, SculptKit.tube([Vector3(-0.07, 0.195, 0.265), Vector3(0.0, 0.205, 0.285), Vector3(0.07, 0.195, 0.265)], [0.018, 0.022, 0.018], 7, true, Vector3.UP), dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Mouth")
	# Bronze helm dome, brow bands, nasal guard and forehead medallion.
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.295, 0.29, 0.305), 16, 30), bronze, Vector3(0.0, 0.47, 0.005), Vector3.ZERO, Vector3.ONE, "Helm")
	SculptKit.add(_head, SculptKit.band(0.0, 0.405, 0.01, 0.3, 0.322, 0.05, 0.028, 30, 2.1), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HelmBrowBand")
	SculptKit.add(_head, SculptKit.band(0.0, 0.325, 0.01, 0.292, 0.312, 0.028, 0.022, 30, 2.1), bronze_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "HelmLowerBand")
	SculptKit.add(_head, SculptKit.tube([Vector3(0.0, 0.43, 0.318), Vector3(0.0, 0.34, 0.315), Vector3(0.0, 0.27, 0.3)], [0.05, 0.045, 0.028], 8, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "NasalGuard")
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.12, 0.105, 0.05), 12, 22), bronze_hi, Vector3(0.0, 0.46, 0.305), Vector3.ZERO, Vector3.ONE, "ForeheadPlate")
	# Crest ridge with a crimson horsehair plume.
	SculptKit.add(_head, SculptKit.tube([Vector3(0.0, 0.63, 0.26), Vector3(0.0, 0.73, 0.14), Vector3(0.0, 0.78, 0.0), Vector3(0.0, 0.72, -0.18), Vector3(0.0, 0.56, -0.32)], [0.045, 0.06, 0.065, 0.06, 0.045], 10, true, Vector3.UP), bronze_hi, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CrestRidge")
	var plume_bases := [
		Vector3(0.0, 0.69, 0.25), Vector3(0.0, 0.77, 0.15), Vector3(0.0, 0.815, 0.04),
		Vector3(0.0, 0.805, -0.08), Vector3(0.0, 0.74, -0.18), Vector3(0.0, 0.63, -0.27), Vector3(0.0, 0.53, -0.325),
	]
	for i in plume_bases.size():
		var base: Vector3 = plume_bases[i]
		var f := float(i) / float(plume_bases.size() - 1)
		var lift := 0.2 + 0.1 * sin(f * PI)
		var p_path := [base, base + Vector3(0.0, lift, 0.0), base + Vector3(0.0, lift + 0.01, -0.22 - 0.05 * f), base + Vector3(0.0, lift - 0.14, -0.36 - 0.06 * f)]
		SculptKit.add(_head, SculptKit.tube(p_path, [0.055, 0.078, 0.062, 0.014], 8, true, Vector3.UP), crimson if i % 2 == 0 else crimson_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Plume%d" % i)

	_forehead_marker = Marker3D.new()
	_forehead_marker.name = "ForeheadMarker"
	_forehead_marker.position = Vector3(0.0, 0.46, 0.34)
	_head.add_child(_forehead_marker)

	_weak_glow = BlockoutKit.sphere(_head, Vector3(0.0, 0.46, 0.345), _weak_glow_base, weak_glow)
	_weak_glow.name = "WeakPointGlow"
	_weak_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
