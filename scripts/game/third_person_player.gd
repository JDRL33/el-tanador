extends Node3D

## Third-person controller for David (Zelda-like camera and movement).
## Emits sling_released when a charged throw is released; scenes resolve stones.

signal sling_released(charge_ratio: float)
signal dash_started
signal interact_pressed
signal damaged(amount: int)
signal died

const DavidModelScript := preload("res://scripts/game/david_model.gd")

const WALK_SPEED := 4.5
const AIM_SPEED := 2.5
const DASH_SPEED := 12.5
const DASH_DURATION := 0.24
const DASH_COOLDOWN := 1.15
const DASH_INVULNERABILITY := 0.36
const DAMAGE_INVULNERABILITY := 0.9
const CHARGE_TIME := 0.85
const PITCH_MIN := -0.75
const PITCH_MAX := 0.55
const TOUCH_LOOK_SENSITIVITY := 0.0045
const MOUSE_LOOK_SENSITIVITY := 0.0024

var input_enabled := true
var cinematic := false
var touch_mode := false
var sling_available := true
var bounds_center := Vector3.ZERO
var bounds_radius := 26.0

var health := 100
var max_health := 100
var camera_yaw := 0.0
var camera_pitch := 0.12
var charging := false
var charge_ratio := 0.0

var model: Node3D
var _camera: Camera3D
var _facing_yaw := PI
var _touch_move := Vector2.ZERO
var _charge_elapsed := 0.0
var _dash_time_left := 0.0
var _dash_ready_in := 0.0
var _dash_direction := Vector3.ZERO
var _invulnerable_left := 0.0
var _aim_blend := 0.0
var _prev_space_down := false
var _prev_shift_down := false
var _prev_interact_down := false
var _no_pointer_capture := false
var _elapsed := 0.0
var _shake_left := 0.0
var _shake_total := 0.0
var _shake_strength := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 29
	_no_pointer_capture = OS.get_cmdline_user_args().has("--no-pointer-capture")

	model = DavidModelScript.new()
	model.name = "DavidModel"
	add_child(model)
	model.rotation.y = _facing_yaw

	_camera = Camera3D.new()
	_camera.name = "ThirdPersonCamera"
	_camera.top_level = true
	_camera.fov = 68.0
	_camera.near = 0.05
	_camera.far = 220.0
	_camera.current = true
	add_child(_camera)
	_update_camera(1.0)
	_capture_on_start()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# --- Input API --------------------------------------------------------------

func set_touch_move(direction: Vector2) -> void:
	_touch_move = direction.limit_length(1.0)


func touch_look(relative: Vector2) -> void:
	if input_enabled and not cinematic:
		add_look(relative.x, relative.y, true)


func touch_sling_down() -> void:
	if not input_enabled or cinematic:
		return
	_begin_charge()


func touch_sling_up() -> void:
	_end_charge()


func touch_dash() -> void:
	request_dash()


func touch_interact() -> void:
	if input_enabled and not cinematic:
		interact_pressed.emit()


func add_look(dx: float, dy: float, from_touch: bool = false) -> void:
	if not input_enabled or cinematic:
		return
	var sensitivity := TOUCH_LOOK_SENSITIVITY if from_touch else MOUSE_LOOK_SENSITIVITY
	camera_yaw -= dx * sensitivity
	camera_pitch = clampf(camera_pitch - dy * sensitivity, PITCH_MIN, PITCH_MAX)


func set_sling_available(available: bool) -> void:
	sling_available = available
	if not available:
		cancel_charge()


func cancel_charge() -> void:
	charging = false
	_charge_elapsed = 0.0
	charge_ratio = 0.0
	if model != null:
		model.set_aiming(false, 0.0)


func _begin_charge() -> void:
	if charging or not sling_available or not input_enabled or cinematic:
		return
	charging = true
	_charge_elapsed = 0.0
	charge_ratio = 0.0


func _end_charge() -> void:
	if not charging:
		return
	charging = false
	var released := clampf(charge_ratio, 0.0, 1.0)
	_charge_elapsed = 0.0
	charge_ratio = 0.0
	if model != null:
		model.set_aiming(false, 0.0)
		model.trigger_throw()
	sling_released.emit(released)


# --- Pointer helpers --------------------------------------------------------

func _capture_on_start() -> void:
	if touch_mode or _no_pointer_capture:
		return
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func capture_pointer() -> void:
	if touch_mode or _no_pointer_capture or DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func release_pointer() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_cinematic_mode(enabled: bool) -> void:
	cinematic = enabled
	cancel_charge()
	if enabled:
		input_enabled = false
		release_pointer()
		_camera.current = false
		if model != null:
			model.set_motion(0.0)
	else:
		input_enabled = true
		_camera.current = true
		_update_camera(1.0)


# --- Combat helpers ---------------------------------------------------------

func request_dash() -> bool:
	if not input_enabled or cinematic or _dash_ready_in > 0.0 or _dash_time_left > 0.0:
		return false
	var input_vector := _touch_move if touch_mode else _read_move_keys()
	var world_dir := _input_to_world(input_vector)
	if world_dir.length() < 0.15:
		world_dir = _horizontal_forward() * -1.0
	_dash_direction = world_dir.normalized()
	_dash_time_left = DASH_DURATION
	_dash_ready_in = DASH_COOLDOWN
	_invulnerable_left = maxf(_invulnerable_left, DASH_INVULNERABILITY)
	cancel_charge()
	if model != null:
		model.trigger_dodge()
	dash_started.emit()
	return true


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func is_dash_ready() -> bool:
	return _dash_ready_in <= 0.0


func apply_damage(amount: int) -> bool:
	if amount <= 0 or health <= 0 or is_invulnerable():
		return false
	health = maxi(0, health - amount)
	_invulnerable_left = DAMAGE_INVULNERABILITY
	add_camera_shake(0.4, 0.35)
	damaged.emit(amount)
	if health <= 0:
		died.emit()
	return true


func restore_full_health() -> void:
	health = max_health
	_invulnerable_left = 0.0
	_dash_time_left = 0.0
	_dash_ready_in = 0.0
	cancel_charge()


func add_camera_shake(strength: float, duration: float) -> void:
	if strength >= _shake_strength or _shake_left <= 0.0:
		_shake_strength = strength
		_shake_total = maxf(duration, 0.01)
		_shake_left = _shake_total


func get_camera() -> Camera3D:
	return _camera


func get_aim_origin() -> Vector3:
	return _camera.global_position


func get_aim_direction() -> Vector3:
	return -_camera.global_transform.basis.z.normalized()


func get_throw_origin() -> Vector3:
	var facing := Vector3(sin(_facing_yaw), 0.0, cos(_facing_yaw))
	return global_position + Vector3(0.0, 1.42, 0.0) + facing * 0.45


func get_forward_yaw() -> float:
	return camera_yaw


func _horizontal_forward() -> Vector3:
	return Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))


func _horizontal_right() -> Vector3:
	return _horizontal_forward().cross(Vector3.UP).normalized()


func _input_to_world(input: Vector2) -> Vector3:
	var hf := _horizontal_forward()
	var hr := _horizontal_right()
	var world := hf * (-input.y) + hr * input.x
	if world.length() > 1.0:
		world = world.normalized()
	return world


# --- Frame updates ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or cinematic or touch_mode:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			add_look(motion.relative.x, motion.relative.y, false)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				if button.pressed:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					get_viewport().set_input_as_handled()
			else:
				if button.pressed:
					_begin_charge()
				else:
					_end_charge()
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_elapsed += delta
	if charging and input_enabled and not cinematic:
		if not sling_available:
			cancel_charge()
		else:
			_charge_elapsed = minf(_charge_elapsed + delta, CHARGE_TIME)
			charge_ratio = _charge_elapsed / CHARGE_TIME

	_aim_blend = lerpf(_aim_blend, 1.0 if charging else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	if model != null:
		model.set_aiming(charging, charge_ratio)
	_update_camera(delta)


func _physics_process(delta: float) -> void:
	if not input_enabled or cinematic:
		return

	_dash_ready_in = maxf(0.0, _dash_ready_in - delta)
	_invulnerable_left = maxf(0.0, _invulnerable_left - delta)

	if not touch_mode:
		_poll_keys()

	var input_vector := _touch_move if touch_mode else _read_move_keys()
	var world_dir := _input_to_world(input_vector)
	var moving := world_dir.length() > 0.05

	if _dash_time_left > 0.0:
		_dash_time_left = maxf(0.0, _dash_time_left - delta)
		position += _dash_direction * DASH_SPEED * delta
	elif moving:
		var speed := AIM_SPEED if charging else WALK_SPEED
		position += world_dir * speed * delta

	position.y = 0.0
	var offset := Vector2(position.x - bounds_center.x, position.z - bounds_center.z)
	if offset.length() > bounds_radius:
		offset = offset.normalized() * bounds_radius
		position.x = bounds_center.x + offset.x
		position.z = bounds_center.z + offset.y

	# Character facing: camera direction while aiming, travel direction otherwise.
	var target_yaw := _facing_yaw
	if charging:
		target_yaw = camera_yaw + PI
	elif moving:
		target_yaw = atan2(world_dir.x, world_dir.z)
	_facing_yaw = lerp_angle(_facing_yaw, target_yaw, clampf(delta * 12.0, 0.0, 1.0))

	if model != null:
		model.rotation.y = _facing_yaw
		if _dash_time_left > 0.0 or charging:
			model.set_motion(0.0)
		else:
			model.set_motion(clampf(world_dir.length(), 0.0, 1.0))


func _poll_keys() -> void:
	var space_down := Input.is_physical_key_pressed(KEY_SPACE)
	if space_down and not _prev_space_down:
		_begin_charge()
	elif not space_down and _prev_space_down:
		_end_charge()
	_prev_space_down = space_down

	var shift_down := Input.is_physical_key_pressed(KEY_SHIFT)
	if shift_down and not _prev_shift_down:
		request_dash()
	_prev_shift_down = shift_down

	var interact_down := Input.is_physical_key_pressed(KEY_E)
	if interact_down and not _prev_interact_down:
		interact_pressed.emit()
	_prev_interact_down = interact_down


func _read_move_keys() -> Vector2:
	var move := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		move.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		move.x += 1.0
	return move.limit_length(1.0)


func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	var hf := _horizontal_forward()
	var hr := _horizontal_right()
	var cp := cos(camera_pitch)
	var sp := sin(camera_pitch)
	var forward_3d := Vector3(hf.x * cp, sp, hf.z * cp).normalized()

	var blend := _aim_blend
	var distance := lerpf(4.8, 2.35, blend)
	var shoulder := lerpf(0.22, 0.62, blend)
	var focus := global_position + Vector3(0.0, lerpf(1.42, 1.52, blend), 0.0)
	var cam_pos := focus - forward_3d * distance + hr * shoulder + Vector3(0.0, 0.28 * (1.0 - blend), 0.0)
	cam_pos.y = maxf(cam_pos.y, 0.35)

	if _shake_left > 0.0:
		_shake_left = maxf(0.0, _shake_left - delta)
		var strength := _shake_strength * (_shake_left / _shake_total)
		cam_pos += Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * strength
		if _shake_left <= 0.0:
			_shake_strength = 0.0

	_camera.global_position = cam_pos
	_camera.look_at(cam_pos + forward_3d * 10.0, Vector3.UP)
	_camera.fov = lerpf(68.0, 54.0, blend)
