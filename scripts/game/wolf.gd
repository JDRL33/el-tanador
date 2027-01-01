extends Node3D

## Stylized wolf that circles, telegraphs a lunge and flees after two stones.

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
var _legs: Array[Node3D] = []
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _crouch := 0.0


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
		_visual.position.y = 0.0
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
			_visual.position.y = sin(p * PI) * 0.85
			_moving = true
			if _state_time >= 0.32:
				_visual.position.y = 0.0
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
	_step_phase += delta * 13.0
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
	_visual.position.y = 0.0
	Audio.play_sfx("wolf_yelp", 0.0, 1.0)
	fled.emit()


func _process(delta: float) -> void:
	if _visual == null:
		return
	_elapsed += delta
	_visual.rotation.y = _facing_yaw
	var crouch_target := 1.0 if state == State.TELEGRAPH else 0.0
	_crouch = lerpf(_crouch, crouch_target, clampf(delta * 10.0, 0.0, 1.0))
	_visual.position.y = _visual.position.y if state == State.LUNGE else sin(_elapsed * 2.4) * 0.02
	_visual.position.y -= _crouch * 0.12
	_visual.rotation.x = _crouch * 0.22
	if state == State.ORBIT or state == State.FLEE or state == State.LUNGE:
		_step_phase += delta * 12.0
	for i in _legs.size():
		var direction_sign := 1.0 if i % 2 == 0 else -1.0
		var swing := sin(_step_phase) * 0.65 * (1.0 if _moving else 0.0)
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, swing * direction_sign + _crouch * (0.35 if i >= 2 else -0.25), clampf(delta * 12.0, 0.0, 1.0))
	if _ring.visible:
		var pulse := 0.55 + 0.35 * sin(_elapsed * 12.0)
		_ring_material.albedo_color = Color(1.0, 0.36, 0.14, 0.28 + 0.18 * pulse)
		var grow := 0.92 + 0.08 * clampf(_state_time / TELEGRAPH_SECONDS, 0.0, 1.0)
		_ring.scale = Vector3(LUNGE_RADIUS * grow, 1.0, LUNGE_RADIUS * grow)


func _build() -> void:
	var fur := BlockoutKit.toon(Color("575b66"), {
		"shadow_tint": Color(0.17, 0.17, 0.3), "rim_color": Color(0.86, 0.9, 1.0),
		"rim_strength": 0.42, "specular_strength": 0.12,
	})
	var fur_dark := BlockoutKit.toon(Color("33343e"), {
		"shadow_tint": Color(0.12, 0.12, 0.22), "rim_color": Color(0.8, 0.84, 0.98),
		"rim_strength": 0.4, "specular_strength": 0.1,
	})
	var fur_light := BlockoutKit.toon(Color("8a8b91"), {
		"shadow_tint": Color(0.26, 0.26, 0.4), "rim_color": Color(0.95, 0.92, 1.0),
		"rim_strength": 0.36, "specular_strength": 0.08,
	})
	var nose := BlockoutKit.toon(Color("17131a"), {"rim_strength": 0.15, "specular_strength": 0.45, "shininess": 26.0})
	var eye := BlockoutKit.toon(Color("ffb24a"), {
		"shadow_tint": Color(0.8, 0.42, 0.1), "rim_strength": 0.1, "emission_color": Color("ffab3d"), "emission_strength": 2.4,
	})

	_visual = Node3D.new()
	_visual.name = "WolfVisual"
	add_child(_visual)

	# Body and chest
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.62, 0.0), Vector3(0.31, 0.33, 0.62), fur)
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.62, 0.36), Vector3(0.29, 0.31, 0.31), fur_light)
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.53, 0.4), Vector3(0.19, 0.2, 0.22), fur_light)
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.7, -0.3), Vector3(0.29, 0.3, 0.34), fur_dark)

	# Head, snout, ears, eyes
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.86, 0.54), Vector3(0.22, 0.22, 0.24), fur)
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.79, 0.77), Vector3(0.12, 0.115, 0.21), fur_light)
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.8, 0.955), Vector3(0.065, 0.062, 0.065), nose)
	BlockoutKit.cylinder(_visual, Vector3(-0.12, 1.05, 0.52), 0.0, 0.075, 0.22, fur_dark, Vector3(-0.15, 0.0, 0.22))
	BlockoutKit.cylinder(_visual, Vector3(0.12, 1.05, 0.52), 0.0, 0.075, 0.22, fur_dark, Vector3(-0.15, 0.0, -0.22))
	BlockoutKit.sphere(_visual, Vector3(-0.095, 0.9, 0.72), Vector3(0.032, 0.036, 0.026), eye)
	BlockoutKit.sphere(_visual, Vector3(0.095, 0.9, 0.72), Vector3(0.032, 0.036, 0.026), eye)

	# Tail
	BlockoutKit.cylinder(_visual, Vector3(0.0, 0.72, -0.74), 0.035, 0.115, 0.55, fur_dark, Vector3(-62.0, 0.0, 0.0))
	BlockoutKit.sphere(_visual, Vector3(0.0, 0.93, -0.98), Vector3(0.11, 0.1, 0.16), fur_light)

	# Legs (pivot at the shoulder / hip so they can swing)
	var leg_positions := [Vector3(-0.2, 0.48, 0.34), Vector3(0.2, 0.48, 0.34), Vector3(-0.2, 0.48, -0.36), Vector3(0.2, 0.48, -0.36)]
	for pos in leg_positions:
		var pivot := Node3D.new()
		pivot.position = pos
		_visual.add_child(pivot)
		BlockoutKit.cylinder(pivot, Vector3(0.0, -0.23, 0.02), 0.055, 0.075, 0.44, fur_dark)
		BlockoutKit.sphere(pivot, Vector3(0.0, -0.45, 0.06), Vector3(0.075, 0.055, 0.12), fur_dark)
		_legs.append(pivot)

	# Telegraph ring lives in world space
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
