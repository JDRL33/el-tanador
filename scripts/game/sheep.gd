extends Node3D

## Sculpted stylized sheep / lamb with grazing, following and pen behaviour.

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
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _head_base := Vector3(0.0, 0.94, 0.5)
var _bleat_timer := 0.0
var _graze_amount := 0.0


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

	_animate(delta)

	_bleat_timer -= delta
	if _bleat_timer <= 0.0 and active:
		_bleat_timer = _rng.randf_range(7.0, 14.0)
		if not penned or _rng.randf() < 0.4:
			_bleat()


func _animate(delta: float) -> void:
	if _visual == null:
		return
	_visual.rotation.y = _facing_yaw
	var move_ratio := 1.0 if _moving else 0.0
	_step += delta * (10.5 if _moving else 2.2)
	var bob := absf(sin(_step)) * (0.035 + (0.02 if is_lamb and _moving else 0.0)) + sin(_elapsed * 2.4) * 0.006
	_visual.position.y = bob
	_visual.rotation.z = sin(_step * 0.5) * 0.035 * move_ratio
	_visual.rotation.x = sin(_step) * 0.02 * move_ratio
	# Diagonal leg pairs swing while walking.
	for i in _legs.size():
		var leg := _legs[i]
		var diagonal_sign := 1.0 if (i == 0 or i == 3) else -1.0
		var swing := sin(_step) * 0.42 * diagonal_sign * move_ratio
		leg.rotation.x = lerp_angle(leg.rotation.x, swing + sin(_elapsed * 2.0 + float(i)) * 0.015, clampf(delta * 12.0, 0.0, 1.0))
	# Head: grazing when idle, gentle nod when moving.
	var graze_target := 0.0
	if not _moving:
		graze_target = clampf(sin(_elapsed * 0.55 + float(get_instance_id() % 7)) * 1.4 - 0.35, 0.0, 1.0)
	_graze_amount = lerpf(_graze_amount, graze_target * (0.55 if is_lamb else 1.0), clampf(delta * 2.2, 0.0, 1.0))
	if _head != null:
		var nod := sin(_step * 2.0) * 0.05 * move_ratio
		_head.position = _head_base + Vector3(0.0, -0.13 * _graze_amount + sin(_elapsed * 1.6) * 0.008, 0.03 * _graze_amount)
		_head.rotation.x = _graze_amount * 0.85 + nod + sin(_elapsed * 1.1) * 0.02
		_head.rotation.y = sin(_elapsed * 0.7) * 0.08 * (1.0 - _graze_amount)
		_head.rotation.z = sin(_step * 0.5) * 0.04 * move_ratio
	if _tail != null:
		_tail.rotation.z = sin(_elapsed * 5.5) * (0.3 if _moving else 0.14)
		_tail.rotation.x = sin(_elapsed * 3.1) * 0.1
	# Wool body squashes very slightly with each step.
	if _body != null:
		var squash := 1.0 + sin(_step * 2.0) * 0.012 * move_ratio
		_body.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash))


func _build() -> void:
	var wool := BlockoutKit.toon(Color("e3d4bb"), {
		"shadow_tint": Color(0.52, 0.49, 0.66), "rim_color": Color(1.0, 0.9, 0.72),
		"rim_strength": 0.42, "specular_strength": 0.04, "sheen": 0.12, "ambient_boost": 0.12, "outline": 0.007,
	})
	var wool_shade := BlockoutKit.toon(Color("c7b294"), {
		"shadow_tint": Color(0.46, 0.42, 0.6), "rim_color": Color(1.0, 0.86, 0.68),
		"rim_strength": 0.38, "specular_strength": 0.04, "sheen": 0.1, "outline": 0.0065,
	})
	var wool_light := BlockoutKit.toon(Color("f0e5d2"), {
		"shadow_tint": Color(0.56, 0.53, 0.7), "rim_color": Color(1.0, 0.93, 0.78),
		"rim_strength": 0.44, "specular_strength": 0.03, "sheen": 0.12,
	})
	var face := BlockoutKit.toon(Color("4f362b"), {
		"shadow_tint": Color(0.2, 0.15, 0.25), "rim_color": Color(1.0, 0.74, 0.48),
		"rim_strength": 0.36, "specular_strength": 0.14, "shininess": 22.0, "outline": 0.006,
	})
	var face_dark := BlockoutKit.toon(Color("2a1c1c"), {
		"shadow_tint": Color(0.12, 0.09, 0.16), "rim_color": Color(0.95, 0.68, 0.44),
		"rim_strength": 0.3, "specular_strength": 0.2, "shininess": 26.0,
	})
	var ear_inner := BlockoutKit.toon(Color("8d5e54"), {
		"shadow_tint": Color(0.4, 0.24, 0.3), "rim_strength": 0.22, "specular_strength": 0.08,
	})
	var hoof := BlockoutKit.toon(Color("2b1d1c"), {
		"shadow_tint": Color(0.13, 0.1, 0.17), "rim_color": Color(0.95, 0.68, 0.44),
		"rim_strength": 0.3, "specular_strength": 0.18, "outline": 0.005,
	})
	var gold := BlockoutKit.toon(Color("d9a84e"), {
		"shadow_tint": Color(0.42, 0.26, 0.2), "rim_color": Color(1.0, 0.9, 0.65),
		"rim_strength": 0.5, "specular_strength": 0.66, "shininess": 32.0, "metallic_tint": 0.42,
	})
	var collar_mat := BlockoutKit.toon(Color("b0472c"), {
		"cloth": true, "shadow_tint": Color(0.36, 0.16, 0.22), "rim_color": Color(1.0, 0.72, 0.46),
		"rim_strength": 0.34, "specular_strength": 0.06, "pattern_strength": 0.12, "pattern_scale": 26.0,
		"pattern_color": Color("8c3520"),
	}) if is_lamb else BlockoutKit.toon(Color("5c3b26"), {
		"shadow_tint": Color(0.2, 0.14, 0.22), "rim_color": Color(1.0, 0.7, 0.42),
		"rim_strength": 0.32, "specular_strength": 0.18,
	})
	var horn_mat := BlockoutKit.toon(Color("c9b590"), {
		"shadow_tint": Color(0.45, 0.38, 0.48), "rim_color": Color(1.0, 0.9, 0.7),
		"rim_strength": 0.36, "specular_strength": 0.2, "shininess": 24.0, "outline": 0.005,
	})
	var eye_white := BlockoutKit.toon(Color("f1eadf"), {"shadow_tint": Color(0.56, 0.54, 0.68), "rim_strength": 0.05, "specular_strength": 0.35, "shininess": 44.0})
	var pupil := BlockoutKit.toon(Color("120c0c"), {"rim_strength": 0.05, "specular_strength": 0.45, "shininess": 50.0})
	var glint := BlockoutKit.toon(Color("fff8ec"), {"rim_strength": 0.0, "specular_strength": 0.0, "emission_color": Color("fff8ec"), "emission_strength": 1.4})

	_visual = Node3D.new()
	_visual.name = "SheepVisual"
	if is_lamb:
		_visual.scale = Vector3.ONE * (0.62 if is_lamb else 0.84)
	add_child(_visual)

	_body = Node3D.new()
	_body.name = "Body"
	_visual.add_child(_body)

	# Undercoat body.
	SculptKit.add(_body, SculptKit.sculpted_sphere(Vector3(0.4, 0.34, 0.56), 14, 24), wool_shade, Vector3(0.0, 0.68, 0.0), Vector3.ZERO, Vector3.ONE, "Torso")

	# Overlapping sculpted wool tufts.
	var tufts := [
		# [pos, radii, mat index 0 wool / 1 light / 2 shade]
		[Vector3(0.0, 0.93, 0.3), Vector3(0.27, 0.22, 0.27), 0],
		[Vector3(0.0, 0.98, 0.0), Vector3(0.3, 0.24, 0.29), 1],
		[Vector3(0.0, 0.93, -0.32), Vector3(0.26, 0.22, 0.26), 0],
		[Vector3(-0.23, 0.78, 0.28), Vector3(0.25, 0.25, 0.25), 2],
		[Vector3(0.23, 0.78, 0.28), Vector3(0.25, 0.25, 0.25), 0],
		[Vector3(-0.3, 0.8, -0.02), Vector3(0.26, 0.27, 0.28), 0],
		[Vector3(0.3, 0.8, -0.02), Vector3(0.26, 0.27, 0.28), 2],
		[Vector3(-0.23, 0.78, -0.32), Vector3(0.24, 0.24, 0.25), 1],
		[Vector3(0.23, 0.78, -0.32), Vector3(0.24, 0.24, 0.25), 0],
		[Vector3(-0.31, 0.58, 0.14), Vector3(0.19, 0.19, 0.24), 2],
		[Vector3(0.31, 0.58, 0.14), Vector3(0.19, 0.19, 0.24), 0],
		[Vector3(-0.31, 0.58, -0.2), Vector3(0.19, 0.19, 0.22), 0],
		[Vector3(0.31, 0.58, -0.2), Vector3(0.19, 0.19, 0.22), 2],
		[Vector3(0.0, 0.64, 0.47), Vector3(0.21, 0.23, 0.2), 1],
		[Vector3(0.0, 0.7, -0.5), Vector3(0.22, 0.21, 0.2), 2],
		[Vector3(-0.14, 0.9, 0.16), Vector3(0.18, 0.16, 0.19), 1],
		[Vector3(0.14, 0.9, -0.16), Vector3(0.18, 0.16, 0.19), 1],
	]
	var wool_mats := [wool, wool_light, wool_shade]
	for i in tufts.size():
		var t: Array = tufts[i]
		SculptKit.add(_body, SculptKit.sculpted_sphere(t[1], 10, 18), wool_mats[int(t[2])], t[0], Vector3.ZERO, Vector3.ONE, "Wool%d" % i)

	# Tail tuft.
	_tail = Node3D.new()
	_tail.name = "Tail"
	_tail.position = Vector3(0.0, 0.78, -0.56)
	_body.add_child(_tail)
	SculptKit.add(_tail, SculptKit.sculpted_sphere(Vector3(0.11, 0.13, 0.12), 8, 14), wool_light, Vector3(0.0, -0.02, -0.06), Vector3.ZERO, Vector3.ONE, "TailTuft")

	# Legs with wool cuffs, slender shanks and hooves.
	var leg_positions := [Vector3(-0.21, 0.42, 0.3), Vector3(0.21, 0.42, 0.3), Vector3(-0.22, 0.42, -0.32), Vector3(0.22, 0.42, -0.32)]
	for i in leg_positions.size():
		var pivot := Node3D.new()
		pivot.name = "Leg%d" % i
		pivot.position = leg_positions[i]
		_visual.add_child(pivot)
		_legs.append(pivot)
		SculptKit.add(pivot, SculptKit.sculpted_sphere(Vector3(0.085, 0.11, 0.095), 8, 14), wool_shade if i % 2 == 0 else wool, Vector3(0.0, -0.03, 0.0), Vector3.ZERO, Vector3.ONE, "WoolCuff")
		SculptKit.add(pivot, SculptKit.vertical_loft([
			{"y": -0.34, "rx": 0.036, "rz": 0.038, "cz": 0.0},
			{"y": -0.22, "rx": 0.042, "rz": 0.046, "cz": -0.004},
			{"y": -0.08, "rx": 0.05, "rz": 0.055, "cz": 0.0},
		], 12, true, true), face, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Shank")
		SculptKit.add(pivot, SculptKit.sculpted_sphere(Vector3(0.052, 0.05, 0.072), 8, 12), hoof, Vector3(0.0, -0.36, 0.016), Vector3.ZERO, Vector3.ONE, "Hoof")

	# Head group.
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = _head_base
	_visual.add_child(_head)
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.155, 0.175, 0.195), 12, 22), face, Vector3(0.0, 0.0, 0.06), Vector3.ZERO, Vector3.ONE, "Skull")
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.098, 0.105, 0.15), 10, 18), face, Vector3(0.0, -0.075, 0.235), Vector3(8.0, 0.0, 0.0), Vector3.ONE, "Muzzle")
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.058, 0.044, 0.045), 8, 14), face_dark, Vector3(0.0, -0.052, 0.366), Vector3.ZERO, Vector3.ONE, "NosePad")
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.016, 0.011, 0.012), 6, 10), hoof, Vector3(sd * 0.028, -0.062, 0.398), Vector3.ZERO, Vector3.ONE, "Nostril")
		# Ears.
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.045, 0.1, 0.028), 8, 14), face, Vector3(sd * 0.185, 0.085, 0.055), Vector3(0.0, sd * -24.0, sd * -38.0), Vector3.ONE, "Ear")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.025, 0.065, 0.016), 7, 12), ear_inner, Vector3(sd * 0.195, 0.082, 0.068), Vector3(0.0, sd * -24.0, sd * -38.0), Vector3.ONE, "EarInner")
		# Eyes with dark pupils and catchlights.
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.036, 0.04, 0.024), 8, 14), eye_white, Vector3(sd * 0.108, 0.048, 0.152), Vector3(0.0, sd * 28.0, 0.0), Vector3.ONE, "EyeWhite")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.022, 0.028, 0.014), 8, 12), pupil, Vector3(sd * 0.117, 0.05, 0.17), Vector3(0.0, sd * 26.0, 0.0), Vector3.ONE, "Pupil")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.007, 0.008, 0.005), 5, 8), glint, Vector3(sd * 0.119 - 0.007, 0.062, 0.182), Vector3.ZERO, Vector3.ONE, "Glint")
		if not is_lamb:
			# Small curled ewe horns.
			var horn_path := [Vector3(sd * 0.11, 0.135, 0.0), Vector3(sd * 0.16, 0.17, -0.04), Vector3(sd * 0.21, 0.14, -0.09), Vector3(sd * 0.22, 0.08, -0.075)]
			SculptKit.add(_head, SculptKit.tube(horn_path, [0.042, 0.04, 0.03, 0.012], 8, true, Vector3.UP), horn_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Horn")
	# Fluffy forelock.
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.13, 0.105, 0.125), 9, 16), wool, Vector3(0.0, 0.14, 0.04), Vector3.ZERO, Vector3.ONE, "Forelock")
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.085, 0.075, 0.08), 8, 14), wool_light, Vector3(-0.055, 0.16, 0.09), Vector3.ZERO, Vector3.ONE, "ForelockSide")
	SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.075, 0.07, 0.075), 8, 14), wool_light, Vector3(0.06, 0.15, 0.095), Vector3.ZERO, Vector3.ONE, "ForelockCurl")

	# Collar and bell.
	if is_lamb:
		SculptKit.add(_head, SculptKit.band(0.0, -0.145, 0.01, 0.125, 0.155, 0.024, 0.014, 22, 2.1), collar_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RibbonCollar")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.046, 0.052, 0.042), 8, 14), gold, Vector3(0.0, -0.235, 0.13), Vector3.ZERO, Vector3.ONE, "Bell")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.02, 0.02, 0.016), 6, 10), collar_mat, Vector3(0.0, -0.215, 0.15), Vector3.ZERO, Vector3.ONE, "RibbonKnot")
		SculptKit.add(_head, SculptKit.tube([Vector3(-0.012, -0.22, 0.152), Vector3(-0.04, -0.285, 0.165), Vector3(-0.03, -0.33, 0.17)], [Vector2(0.006, 0.018), Vector2(0.006, 0.02), Vector2(0.004, 0.01)], 7, true, Vector3(0.0, 0.0, 1.0)), collar_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RibbonTailA")
		SculptKit.add(_head, SculptKit.tube([Vector3(0.012, -0.22, 0.152), Vector3(0.036, -0.28, 0.168), Vector3(0.028, -0.32, 0.172)], [Vector2(0.006, 0.017), Vector2(0.006, 0.019), Vector2(0.004, 0.01)], 7, true, Vector3(0.0, 0.0, 1.0)), collar_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "RibbonTailB")
	else:
		SculptKit.add(_head, SculptKit.band(0.0, -0.15, 0.01, 0.132, 0.162, 0.028, 0.012, 22, 2.1), collar_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Collar")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.04, 0.047, 0.036), 8, 14), gold, Vector3(0.0, -0.24, 0.145), Vector3.ZERO, Vector3.ONE, "Bell")
		SculptKit.add(_head, SculptKit.sculpted_sphere(Vector3(0.016, 0.016, 0.016), 6, 10), hoof, Vector3(0.0, -0.215, 0.165), Vector3.ZERO, Vector3.ONE, "BellClapper")
