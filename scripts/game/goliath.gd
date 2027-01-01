extends Node3D

## Goliath: hand-built primitive giant with a small state-machine AI.
##
## The model faces +Z. Phases advance as his vitality drops; only a stone to
## the glowing forehead marker can deliver the final blow. Combat rules are
## resolved here with plain data so the headless tests can exercise them.

signal attack_telegraphed(attack_name: String, data: Dictionary)
signal attack_struck(attack_name: String, data: Dictionary)
signal attack_finished(attack_name: String)
signal damaged(amount: int, kind: String)
signal phase_changed(phase_value: int)
signal defeated

enum State { INTRO, CHASE, TELEGRAPH, STRIKE, RECOVER, STAGGER, DEFEATED }

const MAX_HP := 100
const DAMAGE_FOREHEAD := 40
const DAMAGE_BODY := 15
const INTRO_SECONDS := 2.0
const VISUAL_SCALE := 1.15
const WAIST_Y := 1.95

var hp := MAX_HP
var phase := 1
var state: int = State.INTRO
var state_time := 0.0
var target: Node3D = null
var active := true
var arena_center := Vector3.ZERO
var arena_radius := 12.0
var current_attack := ""
var attack_data: Dictionary = {}

var _attack_counter := 0
var _chase_duration := 1.15
var _strike_duration := 0.3
var _charge_elapsed := 0.0
var _charge_start := Vector3.ZERO
var _charge_end := Vector3.ZERO
var _charge_direction := Vector3.ZERO
var _charge_struck := false
var _recover_duration := 1.2
var _stagger_duration := 0.7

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
var _weak_glow_base := Vector3(0.085, 0.07, 0.05)
var _walk_phase := 0.0
var _is_walking := false
var _elapsed := 0.0


func _ready() -> void:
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


## Applies a stone hit. Returns damage, defeat and phase-change information.
func apply_stone_hit(kind: String) -> Dictionary:
	if state == State.DEFEATED:
		return {"damage": 0, "defeated": true, "phase_changed": false, "phase": phase, "hp": hp}

	if kind != "forehead" and kind != "body" and kind != "shield":
		return {"damage": 0, "defeated": false, "phase_changed": false, "phase": phase, "hp": hp}

	var phase_before := phase
	var damage := 0
	match kind:
		"forehead":
			damage = DAMAGE_FOREHEAD
			hp = maxi(0, hp - damage)
		"body":
			damage = DAMAGE_BODY
			# Armor hits hurt and stagger, but only the forehead ends the fight.
			hp = maxi(1, hp - damage)
		"shield":
			damage = 0

	if hp <= 0:
		var phase_changed_on_defeat := phase != 3
		phase = 3
		damaged.emit(damage, kind)
		if phase_changed_on_defeat:
			phase_changed.emit(phase)
		_enter_defeated()
		return {"damage": damage, "defeated": true, "phase_changed": phase_changed_on_defeat, "phase": phase, "hp": hp}

	var new_phase := _phase_for_hp(hp)
	var phase_changed_now := new_phase != phase
	if phase_changed_now:
		phase = new_phase

	if kind == "shield":
		pass  # The shield only clanks.
	elif phase_changed_now:
		_enter_stagger(1.0)
	elif kind == "forehead":
		_enter_stagger(0.72 if phase < 3 else 0.6)

	damaged.emit(damage, kind)
	if phase_changed_now:
		phase_changed.emit(phase)

	return {"damage": damage, "defeated": false, "phase_changed": phase_changed_now, "phase": phase, "hp": hp}


# --- State machine ----------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		state_time += delta
		return
	if not active:
		return
	state_time += delta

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
				_enter_chase()
		State.STAGGER:
			_is_walking = false
			if state_time >= _stagger_duration:
				_enter_chase()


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
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * 4.5, 0.0, 1.0))
		if distance > 3.1:
			global_position += to_target.normalized() * _move_speed() * delta
			_clamp_to_arena()
			_is_walking = true

	to_target = target.global_position - global_position
	to_target.y = 0.0
	distance = to_target.length()

	if state_time >= _chase_duration:
		_choose_and_start_attack(distance)


func _choose_and_start_attack(distance: float) -> void:
	var attack := "slam"
	if distance > 6.2:
		attack = "charge"
	elif phase == 1:
		attack = "slam"
	elif phase == 2:
		attack = "sweep" if _attack_counter % 2 == 1 else "slam"
	else:
		attack = "sweep" if _attack_counter % 2 == 0 else "slam"
	_attack_counter += 1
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
			var radius: float = [4.4, 4.75, 5.1][p]
			var telegraph: float = [1.2, 1.0, 0.85][p]
			var damage: int = [24, 28, 32][p]
			var center := Vector3(global_position.x, 0.0, global_position.z)
			attack_data = {"shape": "circle", "center": center, "radius": radius, "damage": damage, "telegraph": telegraph}
		"sweep":
			var forward := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			var radius: float = [3.3, 3.5, 3.75][p]
			var center := Vector3(global_position.x + forward.x * 2.7, 0.0, global_position.z + forward.z * 2.7)
			var telegraph: float = [1.05, 0.9, 0.78][p]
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
			var telegraph: float = [1.3, 1.1, 0.95][p]
			var damage: int = [30, 36, 40][p]
			var half_width: float = [1.15, 1.25, 1.35][p]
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
			_strike_duration = [0.3, 0.28, 0.26][phase - 1]
		"sweep":
			_strike_duration = 0.32
		"charge":
			_strike_duration = [0.4, 0.36, 0.32][phase - 1]
		_:
			_strike_duration = 0.3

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
	match current_attack:
		"slam":
			_recover_duration = [1.35, 1.15, 0.95][p]
		"sweep":
			_recover_duration = [1.1, 0.95, 0.82][p]
		"charge":
			_recover_duration = [1.55, 1.35, 1.15][p]
		_:
			_recover_duration = 1.0


func _enter_chase() -> void:
	current_attack = ""
	attack_data = {}
	state = State.CHASE
	state_time = 0.0
	_is_walking = true
	_chase_duration = [1.15, 0.85, 0.65][phase - 1]


func _enter_stagger(duration: float) -> void:
	if current_attack != "":
		attack_finished.emit(current_attack)
	current_attack = ""
	attack_data = {}
	state = State.STAGGER
	state_time = 0.0
	_stagger_duration = duration
	_is_walking = false


func _enter_defeated() -> void:
	if current_attack != "":
		attack_finished.emit(current_attack)
	current_attack = ""
	attack_data = {}
	state = State.DEFEATED
	state_time = 0.0
	active = false
	_is_walking = false
	defeated.emit()


func _phase_for_hp(value: int) -> int:
	if value > 66:
		return 1
	if value > 33:
		return 2
	return 3


func _move_speed() -> float:
	return [1.45, 1.85, 2.2][phase - 1]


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


# --- Visual rig -------------------------------------------------------------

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
		_head.rotation.x = lerp_angle(_head.rotation.x, -0.25, k_fall)
		_shield_arm.rotation.x = lerp_angle(_shield_arm.rotation.x, -0.5, k_fall)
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
	_head.rotation.x = lerp_angle(_head.rotation.x, float(pose["head_x"]), k)
	_shield_arm.rotation.x = lerp_angle(_shield_arm.rotation.x, float(pose["shield_x"]), k)
	_spear_arm.rotation.x = lerp_angle(_spear_arm.rotation.x, float(pose["spear_x"]), k)

	if _is_walking:
		var cadence := 15.0 if state == State.STRIKE else 7.5
		_walk_phase += delta * cadence
		var swing := sin(_walk_phase) * 0.42
		_leg_left.rotation.x = lerp_angle(_leg_left.rotation.x, swing, clampf(delta * 16.0, 0.0, 1.0))
		_leg_right.rotation.x = lerp_angle(_leg_right.rotation.x, -swing, clampf(delta * 16.0, 0.0, 1.0))
	else:
		var k_leg := 1.0 - exp(-10.0 * delta)
		_leg_left.rotation.x = lerp_angle(_leg_left.rotation.x, 0.0, k_leg)
		_leg_right.rotation.x = lerp_angle(_leg_right.rotation.x, 0.0, k_leg)

	if _weak_glow != null:
		_weak_glow.visible = true
		var pulse := 1.0 + 0.16 * sin(_elapsed * 4.5) + float(phase - 1) * 0.05
		_weak_glow.scale = _weak_glow_base * pulse


func _pose_targets() -> Dictionary:
	var pose := {"torso_x": 0.06, "torso_y": 0.0, "head_x": 0.02, "shield_x": 0.0, "spear_x": 0.0}

	match state:
		State.INTRO:
			pose["torso_x"] = -0.08
			pose["head_x"] = -0.06
			pose["shield_x"] = 0.1
			pose["spear_x"] = -0.75 + sin(_elapsed * 3.0) * 0.18
		State.TELEGRAPH:
			match current_attack:
				"slam":
					pose["torso_x"] = -0.2
					pose["head_x"] = -0.05
					pose["shield_x"] = 0.15
					pose["spear_x"] = -1.3
				"sweep":
					pose["torso_x"] = -0.04
					pose["torso_y"] = 0.5
					pose["shield_x"] = -0.9
					pose["spear_x"] = 0.1
				"charge":
					pose["torso_x"] = 0.28
					pose["head_x"] = -0.12
					pose["shield_x"] = 0.25
					pose["spear_x"] = -0.2
		State.STRIKE:
			match current_attack:
				"slam":
					pose["torso_x"] = 0.36
					pose["head_x"] = 0.15
					pose["shield_x"] = 0.28
					pose["spear_x"] = 0.5
				"sweep":
					pose["torso_x"] = 0.06
					pose["torso_y"] = -0.6
					pose["head_x"] = 0.05
					pose["shield_x"] = -1.05
					pose["spear_x"] = 0.15
				"charge":
					pose["torso_x"] = 0.32
					pose["head_x"] = -0.1
					pose["shield_x"] = 0.2
					pose["spear_x"] = -0.25
		State.RECOVER:
			match current_attack:
				"slam":
					pose["torso_x"] = 0.22
					pose["head_x"] = 0.28
					pose["shield_x"] = 0.1
					pose["spear_x"] = 0.3
				"sweep":
					pose["torso_x"] = 0.08
					pose["torso_y"] = -0.22
					pose["head_x"] = 0.08
					pose["shield_x"] = -0.35
					pose["spear_x"] = 0.05
				"charge":
					pose["torso_x"] = 0.5
					pose["head_x"] = 0.4
					pose["shield_x"] = 0.35
					pose["spear_x"] = 0.15
		State.STAGGER:
			pose["torso_x"] = -0.25
			pose["head_x"] = -0.32
			pose["shield_x"] = -0.15
			pose["spear_x"] = -0.25

	return pose


func _w(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y - WAIST_Y, z)


func _build_visuals() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	_visual.scale = Vector3.ONE * VISUAL_SCALE
	add_child(_visual)

	var bronze := BlockoutKit.toon(Color("9a652f"), {
		"shadow_tint": Color(0.3, 0.21, 0.36), "rim_color": Color(1.0, 0.77, 0.46),
		"rim_strength": 0.5, "specular_strength": 0.48, "shininess": 26.0, "metallic_tint": 0.3,
	})
	var bronze_dark := BlockoutKit.toon(Color("4a3024"), {
		"shadow_tint": Color(0.17, 0.13, 0.26), "rim_color": Color(1.0, 0.7, 0.42),
		"rim_strength": 0.42, "specular_strength": 0.3, "shininess": 20.0, "metallic_tint": 0.2,
	})
	var bronze_hi := BlockoutKit.toon(Color("c68a3f"), {
		"shadow_tint": Color(0.42, 0.26, 0.28), "rim_color": Color(1.0, 0.86, 0.58),
		"rim_strength": 0.58, "specular_strength": 0.6, "shininess": 30.0, "metallic_tint": 0.4,
	})
	var leather := BlockoutKit.toon(Color("5a3828"), {
		"shadow_tint": Color(0.22, 0.16, 0.28), "rim_color": Color(1.0, 0.7, 0.42),
		"rim_strength": 0.34, "specular_strength": 0.16,
	})
	var crimson := BlockoutKit.toon(Color("8f2428"), {
		"shadow_tint": Color(0.3, 0.13, 0.24), "rim_color": Color(1.0, 0.6, 0.42),
		"rim_strength": 0.42, "specular_strength": 0.12,
	})
	var crimson_dark := BlockoutKit.toon(Color("5a171d"), {
		"shadow_tint": Color(0.2, 0.1, 0.2), "rim_color": Color(0.95, 0.55, 0.4),
		"rim_strength": 0.35, "specular_strength": 0.1,
	})
	var skin := BlockoutKit.toon(Color("8a5a43"), {
		"shadow_tint": Color(0.34, 0.21, 0.32), "rim_color": Color(1.0, 0.72, 0.48),
		"rim_strength": 0.34, "specular_strength": 0.1,
	})
	var wood := BlockoutKit.toon(Color("4a2f1e"), {
		"shadow_tint": Color(0.2, 0.14, 0.24), "rim_color": Color(1.0, 0.7, 0.4),
		"rim_strength": 0.3, "specular_strength": 0.12,
	})
	var iron := BlockoutKit.toon(Color("d2d0c8"), {
		"shadow_tint": Color(0.4, 0.42, 0.56), "rim_color": Color(1.0, 0.94, 0.82),
		"rim_strength": 0.55, "specular_strength": 0.65, "shininess": 36.0, "metallic_tint": 0.5,
	})
	var dark := BlockoutKit.toon(Color("2a1a20"), {
		"shadow_tint": Color(0.13, 0.1, 0.2), "rim_color": Color(0.9, 0.6, 0.42),
		"rim_strength": 0.28, "specular_strength": 0.12,
	})
	var eye_glow := BlockoutKit.toon(Color("ffb46a"), {
		"rim_strength": 0.0, "emission_color": Color("ff9a45"), "emission_strength": 3.2,
	})
	var weak_glow := BlockoutKit.toon(Color("ffe6a8"), {
		"rim_strength": 0.0, "emission_color": Color("ffd36b"), "emission_strength": 3.6,
	})

	# --- Legs (pivot at hip height, meshes hang downwards) -------------------
	_leg_left = Node3D.new()
	_leg_left.name = "LegLeft"
	_leg_left.position = Vector3(-0.33, 1.4, 0.0)
	_visual.add_child(_leg_left)
	BlockoutKit.cylinder(_leg_left, Vector3(0.0, -0.62, 0.0), 0.25, 0.21, 1.25, bronze_dark)
	BlockoutKit.sphere(_leg_left, Vector3(0.0, -0.02, 0.12), Vector3(0.27, 0.24, 0.27), bronze_hi)
	BlockoutKit.box(_leg_left, Vector3(0.0, -1.29, 0.1), Vector3(0.46, 0.22, 0.74), dark)

	_leg_right = Node3D.new()
	_leg_right.name = "LegRight"
	_leg_right.position = Vector3(0.33, 1.4, 0.0)
	_visual.add_child(_leg_right)
	BlockoutKit.cylinder(_leg_right, Vector3(0.0, -0.62, 0.0), 0.25, 0.21, 1.25, bronze_dark)
	BlockoutKit.sphere(_leg_right, Vector3(0.0, -0.02, 0.12), Vector3(0.27, 0.24, 0.27), bronze_hi)
	BlockoutKit.box(_leg_right, Vector3(0.0, -1.29, 0.1), Vector3(0.46, 0.22, 0.74), dark)

	_legs_marker = Marker3D.new()
	_legs_marker.name = "LegsMarker"
	_legs_marker.position = Vector3(0.0, 0.75, 0.0)
	_visual.add_child(_legs_marker)

	# --- Torso pivot (waist) -------------------------------------------------
	_torso = Node3D.new()
	_torso.name = "TorsoPivot"
	_torso.position = Vector3(0.0, WAIST_Y, 0.0)
	_visual.add_child(_torso)

	# Armored skirt and belt
	BlockoutKit.cylinder(_torso, _w(0.0, 1.62, 0.0), 0.48, 0.66, 0.62, leather)
	BlockoutKit.torus(_torso, _w(0.0, 1.34, 0.0), 0.6, 0.69, bronze_hi)
	BlockoutKit.box(_torso, _w(0.0, 1.55, 0.55), Vector3(0.32, 0.7, 0.07), crimson, Vector3(-6.0, 0.0, 0.0))
	BlockoutKit.cylinder(_torso, _w(0.0, 1.95, 0.0), 0.52, 0.52, 0.18, bronze_dark)

	# Layered skirt strips with gold studs
	for i in 5:
		var strip_x := -0.36 + i * 0.18
		BlockoutKit.box(_torso, _w(strip_x, 1.36, 0.555), Vector3(0.155, 0.46, 0.055), bronze_dark if i % 2 == 0 else leather, Vector3(-9.0, 0.0, 0.0))
		BlockoutKit.sphere(_torso, _w(strip_x, 1.56, 0.605), Vector3(0.048, 0.048, 0.035), bronze_hi)

	# Layered cape with gold hem
	BlockoutKit.box(_torso, _w(0.0, 2.12, -0.44), Vector3(1.35, 2.1, 0.06), crimson_dark, Vector3(8.0, 0.0, 0.0))
	BlockoutKit.box(_torso, _w(0.0, 2.2, -0.40), Vector3(0.95, 1.85, 0.05), crimson, Vector3(8.0, 0.0, 0.0))
	BlockoutKit.box(_torso, _w(0.0, 1.08, -0.63), Vector3(1.32, 0.07, 0.07), bronze_hi, Vector3(8.0, 0.0, 0.0))

	# Cuirass, shoulders and trim
	BlockoutKit.cylinder(_torso, _w(0.0, 2.46, 0.0), 0.66, 0.48, 1.0, bronze)
	BlockoutKit.sphere(_torso, _w(0.0, 2.56, 0.30), Vector3(0.56, 0.42, 0.34), bronze_hi)
	BlockoutKit.torus(_torso, _w(0.0, 2.56, 0.635), 0.12, 0.19, bronze, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.sphere(_torso, _w(0.0, 2.56, 0.665), Vector3(0.075, 0.075, 0.045), bronze_hi)
	BlockoutKit.torus(_torso, _w(0.0, 2.12, 0.0), 0.5, 0.58, bronze_dark)
	for side in [-1.0, 1.0]:
		BlockoutKit.sphere(_torso, _w(side * 0.72, 2.82, 0.0), Vector3(0.38, 0.3, 0.36), bronze_dark)
		BlockoutKit.torus(_torso, _w(side * 0.72, 2.62, 0.0), 0.26, 0.33, bronze_hi)
		BlockoutKit.cylinder(_torso, _w(side * 0.86, 3.1, 0.0), 0.0, 0.105, 0.34, bronze_hi, Vector3(0.0, 0.0, -side * 34.0))
		BlockoutKit.sphere(_torso, _w(side * 0.72, 3.04, 0.05), Vector3(0.1, 0.08, 0.1), bronze)

	_torso_marker = Marker3D.new()
	_torso_marker.name = "TorsoMarker"
	_torso_marker.position = _w(0.0, 2.45, 0.25)
	_torso.add_child(_torso_marker)

	# --- Shield arm (screen left) -------------------------------------------
	_shield_arm = Node3D.new()
	_shield_arm.name = "ShieldArmPivot"
	_shield_arm.position = _w(-0.72, 2.8, 0.0)
	_torso.add_child(_shield_arm)
	BlockoutKit.cylinder(_shield_arm, Vector3(-0.14, -0.38, 0.06), 0.2, 0.18, 0.8, bronze_dark, Vector3(0.0, 0.0, -28.0))
	BlockoutKit.sphere(_shield_arm, Vector3(-0.32, -0.76, 0.08), Vector3(0.22, 0.22, 0.22), bronze_hi)
	BlockoutKit.cylinder(_shield_arm, Vector3(-0.28, -0.88, 0.26), 0.17, 0.17, 0.56, bronze_dark, Vector3(-52.0, 0.0, 0.0))
	BlockoutKit.cylinder(_shield_arm, Vector3(-0.23, -0.94, 0.52), 0.74, 0.74, 0.14, bronze_hi, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.torus(_shield_arm, Vector3(-0.23, -0.94, 0.56), 0.66, 0.82, bronze_dark, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.sphere(_shield_arm, Vector3(-0.23, -0.94, 0.62), Vector3(0.22, 0.22, 0.12), bronze_dark)
	BlockoutKit.sphere(_shield_arm, Vector3(-0.23, -0.94, 0.7), Vector3(0.1, 0.1, 0.08), bronze)
	for stud in [Vector2(-0.44, 0.25), Vector2(0.0, 0.5), Vector2(0.44, 0.25), Vector2(-0.44, -0.25), Vector2(0.0, -0.5), Vector2(0.44, -0.25)]:
		BlockoutKit.sphere(_shield_arm, Vector3(-0.23 + stud.x, -0.94 + stud.y, 0.6), Vector3(0.05, 0.05, 0.035), bronze_hi)
	BlockoutKit.torus(_shield_arm, Vector3(-0.27, -0.73, 0.06), 0.064, 0.09, bronze_hi, Vector3(0.0, 0.0, 28.0))

	_shield_marker = Marker3D.new()
	_shield_marker.name = "ShieldMarker"
	_shield_marker.position = Vector3(-0.23, -0.94, 0.6)
	_shield_arm.add_child(_shield_marker)

	# --- Spear arm (screen right) -------------------------------------------
	_spear_arm = Node3D.new()
	_spear_arm.name = "SpearArmPivot"
	_spear_arm.position = _w(0.72, 2.8, 0.0)
	_torso.add_child(_spear_arm)
	BlockoutKit.cylinder(_spear_arm, Vector3(0.14, -0.38, 0.06), 0.2, 0.18, 0.8, bronze_dark, Vector3(0.0, 0.0, 28.0))
	BlockoutKit.sphere(_spear_arm, Vector3(0.33, -0.76, 0.08), Vector3(0.22, 0.22, 0.22), bronze_hi)
	BlockoutKit.cylinder(_spear_arm, Vector3(0.37, -0.8, 0.3), 0.16, 0.16, 0.52, bronze_dark, Vector3(90.0, 0.0, 0.0))
	BlockoutKit.sphere(_spear_arm, Vector3(0.38, -0.8, 0.52), Vector3(0.2, 0.2, 0.18), skin)
	BlockoutKit.cylinder(_spear_arm, Vector3(0.4, -0.65, 0.54), 0.05, 0.05, 4.45, wood)
	BlockoutKit.cylinder(_spear_arm, Vector3(0.4, 1.78, 0.54), 0.0, 0.11, 0.42, iron)
	BlockoutKit.torus(_spear_arm, Vector3(0.4, 1.56, 0.54), 0.045, 0.09, bronze_hi)

	# --- Head pivot (neck) ---------------------------------------------------
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = _w(0.0, 2.95, 0.03)
	_torso.add_child(_head)
	BlockoutKit.cylinder(_head, Vector3(0.0, 0.1, 0.0), 0.16, 0.19, 0.24, skin)
	BlockoutKit.sphere(_head, Vector3(0.0, 0.33, 0.03), Vector3(0.24, 0.28, 0.25), skin)
	BlockoutKit.sphere(_head, Vector3(0.0, 0.2, 0.22), Vector3(0.2, 0.21, 0.16), dark)
	BlockoutKit.sphere(_head, Vector3(0.0, 0.34, 0.28), Vector3(0.055, 0.07, 0.075), skin)
	for side in [-1.0, 1.0]:
		BlockoutKit.sphere(_head, Vector3(side * 0.09, 0.39, 0.255), Vector3(0.026, 0.026, 0.026), eye_glow)
	BlockoutKit.sphere(_head, Vector3(0.0, 0.48, -0.01), Vector3(0.29, 0.25, 0.3), bronze)
	for side in [-1.0, 1.0]:
		BlockoutKit.box(_head, Vector3(side * 0.25, 0.25, 0.07), Vector3(0.07, 0.28, 0.15), bronze_dark, Vector3(0.0, 0.0, side * 8.0))
	# Gold brow band, nose guard and a layered crimson crest
	var brow_band := BlockoutKit.torus(_head, Vector3(0.0, 0.42, 0.0), 0.265, 0.315, bronze_hi)
	brow_band.scale = Vector3(1.0, 1.0, 1.07)
	BlockoutKit.box(_head, Vector3(0.0, 0.38, 0.292), Vector3(0.055, 0.19, 0.045), bronze_hi)
	BlockoutKit.sphere(_head, Vector3(-0.24, 0.26, 0.2), Vector3(0.055, 0.055, 0.04), bronze_hi)
	BlockoutKit.sphere(_head, Vector3(0.24, 0.26, 0.2), Vector3(0.055, 0.055, 0.04), bronze_hi)
	BlockoutKit.box(_head, Vector3(0.0, 0.8, -0.01), Vector3(0.075, 0.26, 0.56), crimson)
	BlockoutKit.box(_head, Vector3(0.0, 0.73, -0.37), Vector3(0.075, 0.22, 0.3), crimson_dark, Vector3(-18.0, 0.0, 0.0))
	for i in 4:
		var feather_z := 0.22 - i * 0.2
		var feather_y := 0.84 + (0.03 if i == 1 or i == 2 else 0.0) - i * 0.05
		BlockoutKit.sphere(_head, Vector3(0.0, feather_y, feather_z), Vector3(0.065, 0.17 - i * 0.015, 0.12), crimson if i % 2 == 0 else crimson_dark, Vector3(18.0 + i * 12.0, 0.0, 0.0))
		BlockoutKit.sphere(_head, Vector3(0.0, feather_y + 0.1 - i * 0.02, feather_z - 0.03), Vector3(0.032, 0.055, 0.04), bronze_hi, Vector3(18.0 + i * 12.0, 0.0, 0.0))

	_forehead_marker = Marker3D.new()
	_forehead_marker.name = "ForeheadMarker"
	_forehead_marker.position = Vector3(0.0, 0.46, 0.34)
	_head.add_child(_forehead_marker)

	_weak_glow = BlockoutKit.sphere(_head, Vector3(0.0, 0.46, 0.355), _weak_glow_base, weak_glow)
	_weak_glow.name = "WeakPointGlow"
	_weak_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
