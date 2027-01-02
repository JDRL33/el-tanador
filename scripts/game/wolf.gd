extends Node3D

## Stylized sculpted wolf that circles, telegraphs a lunge and flees after two
## stones. Faces +Z. Orbits in front of the player's camera for readable fights.

signal lunge(landing_pos: Vector3, radius: float, damage: int)
signal fled
signal hit_taken(hits: int)

enum State { INTRO, ORBIT, TELEGRAPH, LUNGE, RECOVER, FLEE, GONE }

const LUNGE_DAMAGE := 15
const LUNGE_RADIUS := 1.6
const TELEGRAPH_SECONDS := 0.8

var target: Node3D = null
var active := true
var hits := 0
var state: int = State.INTRO

var _state_time := 0.0
var _lunge_delay := 1.6
var _lunge_from := Vector3.ZERO
var _landing := Vector3.ZERO
var _lunge_dir := Vector3.ZERO
var _orbit_dir := 1.0
var _facing_yaw := 0.0
var _moving := false
var _step_phase := 0.0
var _elapsed := 0.0
var _rng := RandomNumberGenerator.new()

var _visual: Node3D
var _torso_node: Node3D
var _head_node: Node3D
var _jaw: Node3D
var _tail_node: Node3D
var _ears: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _crouch := 0.0
var _jaw_open := 0.04


func _ready() -> void:
	_rng.seed = 731
	_orbit_dir = 1.0 if _rng.randf() > 0.5 else -1.0
	_build()
	_ring.visible = false


func get_hit_center() -> Vector3:
	return global_position + Vector3(0.0, 0.62, 0.0)


func take_stone_hit() -> int:
	if state == State.FLEE or state == State.GONE:
		return hits
	hits += 1
	hit_taken.emit(hits)
	if hits >= 2:
		_start_flee()
	else:
		_ring.visible = false
		state = State.RECOVER
		_state_time = 0.0
	return hits


func _physics_process(delta: float) -> void:
	if not active or state == State.GONE:
		return
	_state_time += delta

	match state:
		State.INTRO:
			_moving = false
			if _state_time >= 0.8:
				_enter_orbit()
		State.ORBIT:
			_tick_orbit(delta)
		State.TELEGRAPH:
			_moving = false
			if _state_time >= TELEGRAPH_SECONDS:
				_start_lunge()
		State.LUNGE:
			var p := clampf(_state_time / 0.32, 0.0, 1.0)
			global_position = _lunge_from.lerp(_landing, p)
			global_position.y = 0.0
			_moving = true
			if _state_time >= 0.32:
				lunge.emit(_landing, LUNGE_RADIUS, LUNGE_DAMAGE)
				_ring.visible = false
				state = State.RECOVER
				_state_time = 0.0
				_moving = false
		State.RECOVER:
			_moving = false
			if _state_time >= 0.9:
				_enter_orbit()
		State.FLEE:
			_moving = true
			if target != null:
				var away := global_position - target.global_position
				away.y = 0.0
				if away.length() > 0.01:
					var dir := away.normalized()
					global_position += dir * 7.5 * delta
					_facing_yaw = lerp_angle(_facing_yaw, atan2(dir.x, dir.z), clampf(delta * 8.0, 0.0, 1.0))
			if _state_time >= 1.15:
				state = State.GONE
				active = false
				visible = false


func _tick_orbit(delta: float) -> void:
	if target == null:
		return
	_lunge_delay -= delta
	var to_self := global_position - target.global_position
	to_self.y = 0.0
	var distance := maxf(to_self.length(), 0.5)
	var angle := atan2(to_self.x, to_self.z)
	var delta_angle := _orbit_dir * (2.7 / maxf(distance, 2.2)) * delta
	var radius := move_toward(distance, 4.2, 2.4 * delta)
	var candidate := target.global_position + Vector3(sin(angle + delta_angle) * radius, 0.0, cos(angle + delta_angle) * radius)
	# Keep the wolf circling in front of the player's camera so it never
	# clips through the lens or lunges unseen from behind the camera.
	var camera_forward := _camera_forward()
	if camera_forward != Vector3.ZERO:
		var to_candidate := candidate - target.global_position
		to_candidate.y = 0.0
		if to_candidate.length() > 0.01 and to_candidate.normalized().dot(camera_forward) < -0.12:
			_orbit_dir = -_orbit_dir
			delta_angle = -delta_angle
	angle += delta_angle
	global_position = target.global_position + Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)
	var toward := target.global_position - global_position
	toward.y = 0.0
	if toward.length() > 0.01:
		_facing_yaw = lerp_angle(_facing_yaw, atan2(toward.x, toward.z), clampf(delta * 7.0, 0.0, 1.0))
	_moving = true
	if _lunge_delay <= 0.0:
		_enter_telegraph()


func _camera_forward() -> Vector3:
	if target == null or not target.has_method("get_camera"):
		return Vector3.ZERO
	var cam: Camera3D = target.get_camera()
	if cam == null or not is_instance_valid(cam):
		return Vector3.ZERO
	var forward := -cam.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return Vector3.ZERO
	return forward.normalized()


func _enter_orbit() -> void:
	state = State.ORBIT
	_state_time = 0.0
	_lunge_delay = _rng.randf_range(1.3, 1.8)
	_ring.visible = false


func _enter_telegraph() -> void:
	state = State.TELEGRAPH
	_state_time = 0.0
	_moving = false
	_landing = Vector3(target.global_position.x, 0.0, target.global_position.z) if target != null else global_position
	_ring.global_position = Vector3(_landing.x, 0.055, _landing.z)
	_ring.visible = true
	Audio.play_sfx("wolf_growl", 0.0, _rng.randf_range(0.92, 1.08))


func _start_lunge() -> void:
	state = State.LUNGE
	_state_time = 0.0
	_lunge_from = global_position
	var to_landing := _landing - _lunge_from
	to_landing.y = 0.0
	if to_landing.length() > 0.01:
		_lunge_dir = to_landing.normalized()
		_facing_yaw = atan2(_lunge_dir.x, _lunge_dir.z)
	Audio.play_sfx("wolf_lunge", 0.0, _rng.randf_range(0.95, 1.05))


func _start_flee() -> void:
	state = State.FLEE
	_state_time = 0.0
	_ring.visible = false
	Audio.play_sfx("wolf_yelp", 0.0, 1.0)
	fled.emit()


func _process(delta: float) -> void:
	if _visual == null:
		return
	_elapsed += delta
	_visual.rotation.y = _facing_yaw
	var crouch_target := 1.0 if state == State.TELEGRAPH else (0.45 if state == State.LUNGE else 0.0)
	_crouch = lerpf(_crouch, crouch_target, clampf(delta * 9.0, 0.0, 1.0))
	var jaw_target := 0.42 if state == State.TELEGRAPH else (0.3 if state == State.LUNGE else 0.04)
	_jaw_open = lerpf(_jaw_open, jaw_target, clampf(delta * 11.0, 0.0, 1.0))
	if _jaw != null:
		_jaw.rotation.x = _jaw_open

	# Body lift and pitch.
	var lift := 0.0
	var pitch := 0.0
	if state == State.LUNGE:
		var p := clampf(_state_time / 0.32, 0.0, 1.0)
		lift = sin(p * PI) * 0.46
		pitch = -0.1
	elif state == State.RECOVER:
		lift = sin(clampf(_state_time / 0.35, 0.0, 1.0) * PI) * 0.05
		pitch = 0.05
	elif state == State.TELEGRAPH:
		pitch = 0.14
		# Subtle growl tremble.
		lift = sin(_elapsed * 34.0) * 0.006
	else:
		lift = sin(_elapsed * 2.4) * 0.012
	_torso_node.position.y = lerpf(_torso_node.position.y, 0.655 + lift - _crouch * 0.12 + sin(_elapsed * 2.4) * 0.01, clampf(delta * 16.0, 0.0, 1.0))
	_torso_node.rotation.x = lerpf(_torso_node.rotation.x, pitch - _crouch * 0.06, clampf(delta * 10.0, 0.0, 1.0))
	_torso_node.rotation.z = sin(_elapsed * 1.4) * 0.015

	# Legs: diagonal trot, stretched during the lunge.
	if state == State.LUNGE:
		(_legs[0] as Node3D).rotation.x = lerp_angle((_legs[0] as Node3D).rotation.x, -0.85, clampf(delta * 18.0, 0.0, 1.0))
		(_legs[1] as Node3D).rotation.x = lerp_angle((_legs[1] as Node3D).rotation.x, -0.85, clampf(delta * 18.0, 0.0, 1.0))
		(_legs[2] as Node3D).rotation.x = lerp_angle((_legs[2] as Node3D).rotation.x, 0.75, clampf(delta * 18.0, 0.0, 1.0))
		(_legs[3] as Node3D).rotation.x = lerp_angle((_legs[3] as Node3D).rotation.x, 0.75, clampf(delta * 18.0, 0.0, 1.0))
	elif _moving or state == State.ORBIT or state == State.FLEE:
		_step_phase += delta * (17.0 if state == State.FLEE else 12.0)
		var amp := 0.58 if state != State.TELEGRAPH else 0.0
		for i in _legs.size():
			var leg := _legs[i] as Node3D
			var diag_sign := 1.0 if (i == 0 or i == 3) else -1.0
			var target_rot := sin(_step_phase) * amp * diag_sign + (_crouch * 0.22 if i < 2 else -_crouch * 0.16)
			leg.rotation.x = lerp_angle(leg.rotation.x, target_rot, clampf(delta * 14.0, 0.0, 1.0))
	else:
		var settle := clampf(delta * 8.0, 0.0, 1.0)
		for i in _legs.size():
			var leg := _legs[i] as Node3D
			var idle_rot := (_crouch * 0.2 if i < 2 else -_crouch * 0.14) + sin(_elapsed * 1.8 + float(i)) * 0.015
			leg.rotation.x = lerp_angle(leg.rotation.x, idle_rot, settle)

	# Head bob/aim and ears.
	if _head_node != null:
		var head_pitch := sin(_step_phase * 2.0) * 0.05 if _moving else sin(_elapsed * 1.7) * 0.03
		head_pitch += _crouch * 0.18
		if state == State.TELEGRAPH:
			head_pitch += sin(_elapsed * 9.0) * 0.025
		_head_node.rotation.x = lerpf(_head_node.rotation.x, head_pitch, clampf(delta * 10.0, 0.0, 1.0))
		_head_node.rotation.y = sin(_elapsed * 0.9) * 0.06 * (0.3 if state != State.TELEGRAPH else 0.0)
	for i in _ears.size():
		var ear := _ears[i] as Node3D
		var ear_flat := 0.55 if state == State.TELEGRAPH or state == State.LUNGE else 0.0
		ear.rotation.x = lerpf(ear.rotation.x, 0.12 * sin(_elapsed * 2.0 + float(i)) + ear_flat, clampf(delta * 8.0, 0.0, 1.0))
	# Tail sway.
	if _tail_node != null:
		_tail_node.rotation.y = sin(_elapsed * (7.5 if state == State.FLEE else 3.2)) * 0.3
		_tail_node.rotation.x = lerp_angle(_tail_node.rotation.x, 0.35 + _crouch * 0.25, clampf(delta * 6.0, 0.0, 1.0))

	# Telegraph ring pulse grows toward the lunge timing.
	if _ring.visible:
		var pulse := 0.55 + 0.35 * sin(_elapsed * 12.0)
		_ring_material.albedo_color = Color(1.0, 0.36, 0.14, 0.28 + 0.18 * pulse)
		var grow := 0.92 + 0.08 * clampf(_state_time / TELEGRAPH_SECONDS, 0.0, 1.0)
		_ring.scale = Vector3(LUNGE_RADIUS * grow, 1.0, LUNGE_RADIUS * grow)


func _build() -> void:
	var fur := BlockoutKit.toon(Color("4c505c"), {
		"shadow_tint": Color(0.16, 0.17, 0.3), "rim_color": Color(1.0, 0.86, 0.68),
		"rim_strength": 0.42, "specular_strength": 0.1, "sheen": 0.2, "ambient_boost": 0.08, "outline": 0.0075,
	})
	var fur_dark := BlockoutKit.toon(Color("2b2e39"), {
		"shadow_tint": Color(0.12, 0.12, 0.23), "rim_color": Color(0.95, 0.82, 0.68),
		"rim_strength": 0.38, "specular_strength": 0.08, "sheen": 0.16, "outline": 0.007,
	})
	var fur_light := BlockoutKit.toon(Color("8e9099"), {
		"shadow_tint": Color(0.3, 0.3, 0.44), "rim_color": Color(1.0, 0.9, 0.76),
		"rim_strength": 0.36, "specular_strength": 0.06, "sheen": 0.14, "outline": 0.006,
	})
	var fur_mid := BlockoutKit.toon(Color("5f6470"), {
		"shadow_tint": Color(0.2, 0.21, 0.35), "rim_color": Color(1.0, 0.86, 0.7),
		"rim_strength": 0.38, "specular_strength": 0.08, "outline": 0.006,
	})
	var nose := BlockoutKit.toon(Color("17131a"), {"rim_strength": 0.18, "specular_strength": 0.42, "shininess": 28.0})
	var eye := BlockoutKit.toon(Color("ffb24a"), {
		"shadow_tint": Color(0.8, 0.42, 0.1), "rim_strength": 0.1,
		"emission_color": Color("ffab3d"), "emission_strength": 2.6,
	})
	var pupil := BlockoutKit.toon(Color("1a1010"), {"rim_strength": 0.05, "specular_strength": 0.4})
	var ear_inner := BlockoutKit.toon(Color("5a3f40"), {"shadow_tint": Color(0.3, 0.2, 0.28), "rim_strength": 0.2})
	var tooth := BlockoutKit.toon(Color("f1eadc"), {"shadow_tint": Color(0.55, 0.52, 0.64), "rim_strength": 0.1, "specular_strength": 0.3})
	var mouth_dark := BlockoutKit.toon(Color("3a1a1c"), {"shadow_tint": Color(0.25, 0.1, 0.14), "rim_strength": 0.1})

	_visual = Node3D.new()
	_visual.name = "WolfVisual"
	add_child(_visual)
	_torso_node = Node3D.new()
	_torso_node.name = "Body"
	_torso_node.position = Vector3(0.0, 0.655, 0.0)
	_visual.add_child(_torso_node)

	# Torso: deep chest, tucked waist and powerful hindquarters.
	SculptKit.add(_torso_node, SculptKit.tube([
		Vector3(0.0, 0.02, 0.44), Vector3(0.0, 0.03, 0.24), Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.03, -0.22), Vector3(0.0, 0.0, -0.42), Vector3(0.0, 0.02, -0.56),
	], [Vector2(0.225, 0.215), Vector2(0.25, 0.225), Vector2(0.21, 0.19), Vector2(0.185, 0.17), Vector2(0.22, 0.2), Vector2(0.175, 0.165)], 18, true, Vector3.UP), fur, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Torso")
	# Pale chest and belly fur.
	SculptKit.add(_torso_node, SculptKit.sculpted_sphere(Vector3(0.155, 0.17, 0.155), 10, 18), fur_light, Vector3(0.0, -0.11, 0.32), Vector3.ZERO, Vector3.ONE, "ChestFur")
	SculptKit.add(_torso_node, SculptKit.sculpted_sphere(Vector3(0.135, 0.065, 0.3), 9, 16), fur_light, Vector3(0.0, -0.175, 0.02), Vector3.ZERO, Vector3.ONE, "BellyFur")
	# Back and flank fur tufts.
	var back_tufts := [
		[Vector3(0.0, 0.195, 0.25), Vector3(0.12, 0.065, 0.17), 0, Vector3(14.0, 0.0, 0.0)],
		[Vector3(0.0, 0.175, 0.02), Vector3(0.12, 0.06, 0.19), 1, Vector3(10.0, 0.0, 0.0)],
		[Vector3(0.0, 0.165, -0.26), Vector3(0.11, 0.055, 0.19), 0, Vector3(-8.0, 0.0, 0.0)],
		[Vector3(-0.185, 0.08, 0.2), Vector3(0.07, 0.11, 0.2), 1, Vector3(0.0, 0.0, 12.0)],
		[Vector3(0.185, 0.08, 0.2), Vector3(0.07, 0.11, 0.2), 1, Vector3(0.0, 0.0, -12.0)],
		[Vector3(-0.19, 0.03, -0.3), Vector3(0.07, 0.11, 0.18), 0, Vector3(0.0, 0.0, 14.0)],
		[Vector3(0.19, 0.03, -0.3), Vector3(0.07, 0.11, 0.18), 0, Vector3(0.0, 0.0, -14.0)],
	]
	var fur_palette := [fur_dark, fur_mid, fur]
	for i in back_tufts.size():
		var bt: Array = back_tufts[i]
		SculptKit.add(_torso_node, SculptKit.sculpted_sphere(bt[1], 8, 14), fur_palette[int(bt[2])], bt[0], bt[3], Vector3.ONE, "BackFur%d" % i)

	# Neck and shaggy mane.
	SculptKit.add(_torso_node, SculptKit.tube([
		Vector3(0.0, 0.1, 0.38), Vector3(0.0, 0.22, 0.52), Vector3(0.0, 0.32, 0.68),
	], [Vector2(0.205, 0.19), Vector2(0.185, 0.17), Vector2(0.155, 0.15)], 16, true, Vector3.UP), fur, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Neck")
	var mane_locks := [
		[[Vector3(0.0, 0.38, 0.48), Vector3(0.0, 0.3, 0.36), Vector3(0.0, 0.16, 0.28)], [0.075, 0.085, 0.025], "fur_dark"],
		[[Vector3(-0.13, 0.34, 0.5), Vector3(-0.2, 0.24, 0.38), Vector3(-0.2, 0.1, 0.3)], [0.07, 0.075, 0.02], "fur_mid"],
		[[Vector3(0.13, 0.34, 0.5), Vector3(0.2, 0.24, 0.38), Vector3(0.2, 0.1, 0.3)], [0.09, 0.1, 0.025], "fur_mid"],
		[[Vector3(-0.08, 0.14, 0.46), Vector3(-0.12, 0.02, 0.36), Vector3(-0.1, -0.12, 0.3)], [0.07, 0.075, 0.02], "fur_light"],
		[[Vector3(0.08, 0.14, 0.46), Vector3(0.12, 0.02, 0.36), Vector3(0.1, -0.12, 0.3)], [0.09, 0.09, 0.025], "fur_light"],
		[[Vector3(0.0, 0.18, 0.5), Vector3(0.0, 0.06, 0.42), Vector3(0.0, -0.1, 0.36)], [0.075, 0.08, 0.024], "fur_light"],
	]
	var fur_lookup := {"fur": fur, "fur_dark": fur_dark, "fur_light": fur_light, "fur_mid": fur_mid}
	for i in mane_locks.size():
		var ml: Array = mane_locks[i]
		SculptKit.add(_torso_node, SculptKit.tube(ml[0], ml[1], 8, true, Vector3.UP), fur_lookup[String(ml[2])], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Mane%d" % i)

	# Legs (pivot at shoulder / hip).
	var leg_defs := [
		[Vector3(-0.18, -0.04, 0.3), "FrontLeft"], [Vector3(0.18, -0.04, 0.3), "FrontRight"],
		[Vector3(-0.18, -0.02, -0.4), "RearLeft"], [Vector3(0.18, -0.02, -0.4), "RearRight"],
	]
	for def in leg_defs:
		var pivot := Node3D.new()
		pivot.name = String(def[1])
		pivot.position = def[0]
		_torso_node.add_child(pivot)
		_legs.append(pivot)
		var rear := String(def[1]).begins_with("Rear")
		var leg_path := [Vector3(0.0, 0.02, 0.0), Vector3(0.0, -0.12, 0.03), Vector3(0.0, -0.3, -0.02), Vector3(0.0, -0.46, 0.0), Vector3(0.0, -0.56, 0.035)]
		var leg_radii := [Vector2(0.12, 0.11), Vector2(0.1, 0.09), Vector2(0.066, 0.062), Vector2(0.05, 0.048), Vector2(0.055, 0.052)]
		SculptKit.add(pivot, SculptKit.tube(leg_path, leg_radii, 10, true, Vector3.UP), fur if not rear else fur_mid, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Leg")
		SculptKit.add(pivot, SculptKit.sculpted_sphere(Vector3(0.11, 0.17, 0.14), 8, 14), fur if not rear else fur_dark, Vector3(0.0, 0.0, -0.02 if rear else 0.02), Vector3.ZERO, Vector3.ONE, "Haunch")
		SculptKit.add(pivot, SculptKit.sculpted_sphere(Vector3(0.068, 0.05, 0.095), 8, 12), fur_dark, Vector3(0.0, -0.575, 0.07), Vector3.ZERO, Vector3.ONE, "Paw")
		for c in 3:
			SculptKit.add(pivot, SculptKit.tube([Vector3(-0.032 + float(c) * 0.032, -0.592, 0.14), Vector3(-0.036 + float(c) * 0.036, -0.6, 0.18)], [0.013, 0.002], 6, true, Vector3.UP), tooth, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Claw%d" % c)

	# Tail.
	_tail_node = Node3D.new()
	_tail_node.name = "Tail"
	_tail_node.position = Vector3(0.0, 0.08, -0.56)
	_torso_node.add_child(_tail_node)
	SculptKit.add(_tail_node, SculptKit.tube([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.04, -0.2), Vector3(0.0, -0.16, -0.38), Vector3(0.0, -0.3, -0.48)], [0.075, 0.1, 0.085, 0.03], 10, true, Vector3.UP), fur_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Tail")
	SculptKit.add(_tail_node, SculptKit.sculpted_sphere(Vector3(0.075, 0.1, 0.12), 8, 14), fur_mid, Vector3(0.0, -0.2, -0.4), Vector3(35.0, 0.0, 0.0), Vector3.ONE, "TailFluff")
	SculptKit.add(_tail_node, SculptKit.sculpted_sphere(Vector3(0.05, 0.06, 0.08), 7, 12), fur_light, Vector3(0.0, -0.33, -0.5), Vector3(35.0, 0.0, 0.0), Vector3.ONE, "TailTip")

	# Head.
	_head_node = Node3D.new()
	_head_node.name = "Head"
	_head_node.position = Vector3(0.0, 0.34, 0.7)
	_torso_node.add_child(_head_node)
	SculptKit.add(_head_node, SculptKit.sculpted_sphere(Vector3(0.178, 0.165, 0.2), 14, 24), fur, Vector3(0.0, 0.02, 0.04), Vector3.ZERO, Vector3.ONE, "Skull")
	# Cheek ruffs.
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_head_node, SculptKit.sculpted_sphere(Vector3(0.068, 0.1, 0.115), 9, 16), fur_light, Vector3(sd * 0.132, -0.035, 0.03), Vector3(0.0, sd * -14.0, sd * -18.0), Vector3.ONE, "CheekRuff")
		SculptKit.add(_head_node, SculptKit.tube([Vector3(sd * 0.15, 0.0, 0.06), Vector3(sd * 0.22, -0.08, -0.02), Vector3(sd * 0.2, -0.16, -0.1)], [0.06, 0.055, 0.018], 8, true, Vector3.UP), fur_mid, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "CheekTuft")
	# Muzzle bridge and upper muzzle.
	SculptKit.add(_head_node, SculptKit.sculpted_sphere(Vector3(0.088, 0.065, 0.165), 10, 18), fur, Vector3(0.0, 0.02, 0.22), Vector3(8.0, 0.0, 0.0), Vector3.ONE, "Bridge")
	SculptKit.add(_head_node, SculptKit.tube([Vector3(0.0, -0.025, 0.16), Vector3(0.0, -0.04, 0.3), Vector3(0.0, -0.05, 0.44)], [Vector2(0.08, 0.075), Vector2(0.06, 0.056), Vector2(0.044, 0.044)], 12, true, Vector3.UP), fur_light, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "UpperMuzzle")
	SculptKit.add(_head_node, SculptKit.sculpted_sphere(Vector3(0.046, 0.04, 0.042), 8, 14), nose, Vector3(0.0, -0.018, 0.48), Vector3.ZERO, Vector3.ONE, "Nose")
	# Dark lips and upper fangs.
	SculptKit.add(_head_node, SculptKit.sculpted_sphere(Vector3(0.06, 0.026, 0.16), 8, 14), mouth_dark, Vector3(0.0, -0.078, 0.31), Vector3.ZERO, Vector3.ONE, "MouthCavity")
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_head_node, SculptKit.tube([Vector3(sd * 0.036, -0.068, 0.39), Vector3(sd * 0.039, -0.115, 0.4)], [0.018, 0.004], 7, true, Vector3.UP), tooth, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "UpperFang")
	# Lower jaw (animated).
	_jaw = Node3D.new()
	_jaw.name = "Jaw"
	_jaw.position = Vector3(0.0, -0.085, 0.16)
	_head_node.add_child(_jaw)
	SculptKit.add(_jaw, SculptKit.tube([Vector3(0.0, -0.01, 0.0), Vector3(0.0, -0.035, 0.12), Vector3(0.0, -0.03, 0.22)], [Vector2(0.06, 0.07), Vector2(0.042, 0.052), Vector2(0.03, 0.038)], 10, true, Vector3.UP), fur_light, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LowerJaw")
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_jaw, SculptKit.tube([Vector3(sd * 0.03, 0.0, 0.2), Vector3(sd * 0.033, 0.045, 0.205)], [0.016, 0.004], 7, true, Vector3.UP), tooth, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LowerFang")
		SculptKit.add(_jaw, SculptKit.tube([Vector3(sd * 0.022, -0.005, 0.1), Vector3(sd * 0.024, 0.03, 0.11)], [0.013, 0.003], 6, true, Vector3.UP), tooth, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "LowerTooth")
	# Eyes with glowing iris and slit pupil, plus heavy brows.
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		SculptKit.add(_head_node, SculptKit.sculpted_sphere(Vector3(0.042, 0.034, 0.026), 9, 16), eye, Vector3(sd * 0.112, 0.068, 0.158), Vector3(0.0, sd * 24.0, 0.0), Vector3.ONE, "Eye")
		SculptKit.add(_head_node, SculptKit.sculpted_sphere(Vector3(0.013, 0.03, 0.012), 7, 12), pupil, Vector3(sd * 0.124, 0.068, 0.172), Vector3(0.0, sd * 24.0, 0.0), Vector3.ONE, "Pupil")
		SculptKit.add(_head_node, SculptKit.tube([Vector3(sd * 0.05, 0.12, 0.17), Vector3(sd * 0.12, 0.125, 0.15), Vector3(sd * 0.18, 0.08, 0.09)], [0.03, 0.036, 0.024], 8, true, Vector3.UP), fur_dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "BrowRidge")
	# Ears (pivots so they can flatten).
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		var ear := Node3D.new()
		ear.name = "Ear"
		ear.position = Vector3(sd * 0.125, 0.155, 0.0)
		_head_node.add_child(ear)
		_ears.append(ear)
		SculptKit.add(ear, SculptKit.tube([Vector3(0.0, 0.0, 0.0), Vector3(sd * 0.025, 0.1, -0.015), Vector3(sd * 0.055, 0.21, -0.03)], [Vector2(0.06, 0.09), Vector2(0.042, 0.06), Vector2(0.008, 0.012)], 10, true, Vector3.UP), fur_dark, Vector3.ZERO, Vector3(0.0, 0.0, sd * -14.0), Vector3.ONE, "EarOuter")
		SculptKit.add(ear, SculptKit.tube([Vector3(sd * -0.01, 0.03, 0.035), Vector3(sd * 0.015, 0.11, 0.03), Vector3(sd * 0.04, 0.18, 0.01)], [Vector2(0.03, 0.04), Vector2(0.02, 0.028), Vector2(0.004, 0.008)], 8, true, Vector3.UP), ear_inner, Vector3.ZERO, Vector3(0.0, 0.0, sd * -14.0), Vector3.ONE, "EarInner")

	# Telegraph ring lives in world space.
	_ring = MeshInstance3D.new()
	_ring.name = "WolfLungeRing"
	_ring.top_level = true
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.02
	mesh.radial_segments = 48
	_ring.mesh = mesh
	_ring_material = BlockoutKit.unshaded(Color(1.0, 0.36, 0.14), 0.35)
	_ring.material_override = _ring_material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
