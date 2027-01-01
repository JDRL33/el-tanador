extends Node3D

## Stylized sheep with light grazing, following and pen behaviour.

var is_lamb := false
var active := true
var penned := false
var pen_target := Vector3.ZERO
var home_center := Vector3.ZERO

var _follow_target: Node3D = null
var _follow_left := 0.0
var _wander_target := Vector3.ZERO
var _wander_timer := 0.0
var _facing_yaw := 0.0
var _moving := false
var _step := 0.0
var _elapsed := 0.0
var _rng := RandomNumberGenerator.new()

var _visual: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _body_rest_y := 0.65
var _bleat_timer := 0.0


func _ready() -> void:
	_rng.seed = hash(name) + (17 if is_lamb else 3)
	_wander_target = global_position
	_bleat_timer = _rng.randf_range(4.0, 9.0)
	_build()


func call_to_follow(target: Node3D, duration: float = 30.0) -> void:
	if penned or not active:
		return
	_follow_target = target
	_follow_left = duration
	_bleat()


func enter_pen(slot_position: Vector3) -> void:
	penned = true
	pen_target = slot_position
	_follow_target = null
	_moving = false


func snap_to_pen(slot_position: Vector3) -> void:
	enter_pen(slot_position)
	global_position = slot_position
	pen_target = slot_position


func set_active(value: bool) -> void:
	active = value


func _bleat() -> void:
	Audio.play_sfx("sheep_bleat", -12.0 if is_lamb else -14.0, _rng.randf_range(1.15, 1.35) if is_lamb else _rng.randf_range(0.85, 1.05))


func _physics_process(delta: float) -> void:
	if not active:
		return
	_elapsed += delta

	var goal := Vector3.INF
	var speed := 0.0
	var stop_distance := 0.1

	if penned:
		goal = pen_target
		speed = 2.2
		stop_distance = 0.18
	elif _follow_target != null and _follow_left > 0.0:
		_follow_left -= delta
		if _follow_left <= 0.0:
			_follow_target = null
		else:
			goal = _follow_target.global_position
			speed = 3.4 if is_lamb else 3.0
			stop_distance = 1.35 if is_lamb else 1.65
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = _rng.randf_range(2.2, 5.0)
			var angle := _rng.randf_range(0.0, TAU)
			var radius := _rng.randf_range(0.4, 2.4)
			_wander_target = home_center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		goal = _wander_target
		speed = 0.55
		stop_distance = 0.25

	_moving = false
	if goal != Vector3.INF:
		var to_goal := goal - global_position
		to_goal.y = 0.0
		var distance := to_goal.length()
		if distance > stop_distance:
			_moving = true
			var direction := to_goal / distance
			position += direction * speed * delta
			position.y = 0.0
			_facing_yaw = lerp_angle(_facing_yaw, atan2(direction.x, direction.z), clampf(delta * 6.0, 0.0, 1.0))

	if _visual != null:
		_visual.rotation.y = _facing_yaw
		_step += delta * (9.0 if _moving else 2.0)
		var bob := absf(sin(_step)) * (0.035 if _moving else 0.008)
		_visual.position.y = bob
		_visual.rotation.z = sin(_step * 0.5) * (0.04 if _moving else 0.0)
		if _head != null:
			var graze := 0.0 if _moving else (0.5 + 0.5 * sin(_elapsed * 0.7)) * 0.2
			_head.position.y = lerpf(_head.position.y, 0.82 - graze, clampf(delta * 5.0, 0.0, 1.0))
			_head.rotation.x = lerpf(_head.rotation.x, graze * 1.8, clampf(delta * 5.0, 0.0, 1.0))
		# Small leg swing while walking.
		for i in _legs.size():
			var leg := _legs[i]
			var phase_sign := 1.0 if i % 2 == 0 else -1.0
			leg.rotation.x = sin(_step) * 0.35 * phase_sign if _moving else lerpf(leg.rotation.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	_bleat_timer -= delta
	if _bleat_timer <= 0.0 and active:
		_bleat_timer = _rng.randf_range(7.0, 14.0)
		if not penned or _rng.randf() < 0.4:
			_bleat()


func _build() -> void:
	var wool := BlockoutKit.toon(Color("f1e5cf"), {
		"shadow_tint": Color(0.56, 0.52, 0.66), "rim_color": Color(1.0, 0.88, 0.68),
		"rim_strength": 0.45, "specular_strength": 0.05,
	})
	var wool_shade := BlockoutKit.toon(Color("d9c7a9"), {
		"shadow_tint": Color(0.48, 0.43, 0.58), "rim_color": Color(1.0, 0.85, 0.64),
		"rim_strength": 0.4, "specular_strength": 0.05,
	})
	var face := BlockoutKit.toon(Color("4e362b"), {
		"shadow_tint": Color(0.2, 0.16, 0.26), "rim_color": Color(1.0, 0.72, 0.46),
		"rim_strength": 0.38, "specular_strength": 0.12,
	})
	var hoof := BlockoutKit.toon(Color("2b1d1c"), {
		"shadow_tint": Color(0.14, 0.1, 0.18), "rim_strength": 0.28, "specular_strength": 0.15,
	})
	var gold := BlockoutKit.toon(Color("e3b45e"), {
		"shadow_tint": Color(0.48, 0.32, 0.28), "rim_strength": 0.5, "specular_strength": 0.5, "shininess": 28.0,
	})
	var ribbon := BlockoutKit.toon(Color("c05a31"), {
		"shadow_tint": Color(0.4, 0.2, 0.25), "rim_strength": 0.35, "specular_strength": 0.15,
	})
	var eye := BlockoutKit.toon(Color("140d0d"), {"rim_strength": 0.1, "specular_strength": 0.45, "shininess": 30.0})

	_visual = Node3D.new()
	_visual.name = "SheepVisual"
	if is_lamb:
		_visual.scale = Vector3.ONE * 0.72
	add_child(_visual)

	# Fluffy body built from overlapping wool lumps.
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.64, 0.0), Vector3(0.47, 0.39, 0.64), wool)
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.86, -0.15), Vector3(0.35, 0.28, 0.38), wool)
	BlockoutKit.sphere(_visual, Vector3(-0.26, 0.7, 0.16), Vector3(0.27, 0.27, 0.3), wool_shade)
	BlockoutKit.sphere(_visual, Vector3(0.25, 0.72, -0.2), Vector3(0.28, 0.27, 0.31), wool_shade)
	BlockoutKit.sphere(_visual, Vector3(0.06, 0.52, -0.42), Vector3(0.26, 0.24, 0.24), wool)
	BlockoutKit.sphere(_visual, Vector3(-0.08, 0.86, 0.24), Vector3(0.25, 0.23, 0.26), wool)
	if is_lamb:
		BlockoutKit.sphere(_visual, Vector3(0.0, 0.93, 0.1), Vector3(0.24, 0.2, 0.24), wool_shade)

	# Legs
	var leg_positions := [Vector3(-0.24, 0.17, 0.34), Vector3(0.24, 0.17, 0.34), Vector3(-0.24, 0.17, -0.34), Vector3(0.24, 0.17, -0.34)]
	for pos in leg_positions:
		var pivot := Node3D.new()
		pivot.position = Vector3(pos.x, 0.34, pos.z)
		_visual.add_child(pivot)
		BlockoutKit.cylinder(pivot, Vector3(0.0, -0.17, 0.0), 0.052, 0.058, 0.34, hoof)
		BlockoutKit.cylinder(pivot, Vector3(0.0, -0.31, 0.02), 0.06, 0.068, 0.08, hoof)
		_legs.append(pivot)

	# Head
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.82, 0.58)
	_visual.add_child(_head)
	BlockoutKit.sphere(_head, Vector3(0.0, 0.0, 0.05), Vector3(0.19, 0.23, 0.24), face)
	BlockoutKit.sphere(_head, Vector3(0.0, -0.09, 0.23), Vector3(0.115, 0.12, 0.13), face)
	BlockoutKit.sphere(_head, Vector3(-0.202, 0.1, -0.02), Vector3(0.1, 0.05, 0.075), face, Vector3(0.0, 0.0, 24.0))
	BlockoutKit.sphere(_head, Vector3(0.202, 0.1, -0.02), Vector3(0.1, 0.05, 0.075), face, Vector3(0.0, 0.0, -24.0))
	BlockoutKit.sphere(_head, Vector3(0.0, 0.18, -0.04), Vector3(0.18, 0.125, 0.18), wool)
	BlockoutKit.sphere(_head, Vector3(-0.085, 0.035, 0.235), Vector3(0.028, 0.032, 0.02), eye)
	BlockoutKit.sphere(_head, Vector3(0.085, 0.035, 0.235), Vector3(0.028, 0.032, 0.02), eye)

	if is_lamb:
		BlockoutKit.torus(_head, Vector3(0.0, -0.16, -0.06), 0.115, 0.16, ribbon, Vector3(8.0, 0.0, 0.0))
	else:
		BlockoutKit.torus(_head, Vector3(0.0, -0.18, -0.07), 0.11, 0.155, ribbon, Vector3(8.0, 0.0, 0.0))
		BlockoutKit.sphere(_head, Vector3(0.0, -0.28, 0.09), Vector3(0.065, 0.08, 0.06), gold)
