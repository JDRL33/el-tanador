extends Node3D

## First-person controller for David. Handles walking, looking, dashing, sling
## charging and the simple primitive viewmodel. The battle orchestrator decides
## what happens with each throw and with the damage taken.

signal sling_charge_started
signal sling_released(charge_ratio: float)
signal dash_started
signal damaged(amount: int)

const EYE_HEIGHT := 1.68
const WALK_SPEED := 5.0
const DASH_SPEED := 14.0
const DASH_DURATION := 0.2
const DASH_COOLDOWN := 1.35
const DASH_INVULNERABILITY := 0.32
const DAMAGE_INVULNERABILITY := 0.85
const SLING_CHARGE_TIME := 0.85
const PITCH_LIMIT := 1.12
const TOUCH_LOOK_SENSITIVITY := 0.0042
const MOUSE_LOOK_SENSITIVITY := 0.0022

var arena_center := Vector3.ZERO
var arena_radius := 12.8
var input_enabled := true
var touch_mode := false
var sling_available := false

var yaw := 0.0
var pitch := 0.02
var health := 100
var max_health := 100
var charging := false
var charge_ratio := 0.0

var dash_ready_in := 0.0
var invulnerable_left := 0.0
var _dash_time_left := 0.0
var _dash_direction := Vector3.ZERO
var _dash_invulnerability_left := 0.0
var _charge_elapsed := 0.0
var _touch_move := Vector2.ZERO
var _prev_space_down := false
var _prev_shift_down := false
var _step_phase := 0.0
var _elapsed := 0.0

var _camera: Camera3D
var _head: Node3D
var _viewmodel: Node3D
var _viewmodel_stone: MeshInstance3D
var _viewmodel_base := Vector3(0.4, -0.3, -0.84)
var _throw_anim_left := 0.0
var _throw_anim_total := 0.22
var _shake_left := 0.0
var _shake_total := 0.0
var _shake_strength := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	_build_rig()
	_apply_view_rotation()


func _build_rig() -> void:
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(_head)

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.fov = 76.0
	_camera.near = 0.06
	_camera.far = 180.0
	_camera.current = true
	_head.add_child(_camera)

	# Primitive sling viewmodel: pouch, cords, stone and a steady hand.
	_viewmodel = Node3D.new()
	_viewmodel.name = "SlingViewmodel"
	_viewmodel.position = _viewmodel_base
	_viewmodel.scale = Vector3.ONE * 0.62
	_camera.add_child(_viewmodel)

	var leather := BlockoutKit.material(Color("6b4028"), 0.88)
	var cord := BlockoutKit.material(Color("3a2418"), 0.9)
	var skin := BlockoutKit.material(Color("b9825f"), 0.82)
	var stone_material := BlockoutKit.material(Color("efe2c8"), 0.86, 0.0, Color("fff0d1"), 0.4)

	# Pouch hanging below a hand, with two cords meeting near the grip.
	BlockoutKit.sphere(_viewmodel, Vector3(0.0, 0.0, 0.0), Vector3(0.082, 0.098, 0.06), leather)
	BlockoutKit.cylinder(_viewmodel, Vector3(-0.062, 0.165, 0.0), 0.008, 0.008, 0.235, cord, Vector3(0.0, 0.0, 0.58))
	BlockoutKit.cylinder(_viewmodel, Vector3(-0.034, 0.17, 0.025), 0.007, 0.007, 0.225, cord, Vector3(0.0, 0.0, 0.34))
	BlockoutKit.sphere(_viewmodel, Vector3(-0.125, 0.27, 0.035), Vector3(0.058, 0.068, 0.055), skin)
	_viewmodel_stone = BlockoutKit.sphere(_viewmodel, Vector3(0.006, 0.072, 0.032), Vector3(0.06, 0.064, 0.056), stone_material)


# --- Input forwarding (called by the battle orchestrator) -------------------

func set_touch_move(direction: Vector2) -> void:
	_touch_move = direction.limit_length(1.0)


func touch_look(relative: Vector2) -> void:
	if not input_enabled:
		return
	add_look(relative, true)


func touch_sling_down() -> void:
	if not input_enabled:
		return
	_begin_charge_input()


func touch_sling_up() -> void:
	_end_charge_input()


func touch_dash() -> void:
	request_dash()


func add_look(relative: Vector2, from_touch: bool = false) -> void:
	if not input_enabled:
		return
	var sensitivity := TOUCH_LOOK_SENSITIVITY if from_touch else MOUSE_LOOK_SENSITIVITY
	yaw -= relative.x * sensitivity
	pitch = clampf(pitch - relative.y * sensitivity, -PITCH_LIMIT, PITCH_LIMIT)
	_apply_view_rotation()


func set_sling_available(available: bool) -> void:
	sling_available = available
	if not available:
		cancel_charge()


func set_pouch_has_stone(visible_stone: bool) -> void:
	if _viewmodel_stone != null:
		_viewmodel_stone.visible = visible_stone


func cancel_charge() -> void:
	charging = false
	_charge_elapsed = 0.0
	charge_ratio = 0.0


func request_dash() -> bool:
	if not input_enabled or dash_ready_in > 0.0 or _dash_time_left > 0.0:
		return false

	var input_vector := _touch_move if touch_mode else _read_keyboard_move()
	if input_vector.length() < 0.2:
		input_vector = Vector2(0.0, 1.0)  # default: dash backwards
	var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
	_dash_direction = local_direction.normalized().rotated(Vector3.UP, yaw)

	_dash_time_left = DASH_DURATION
	dash_ready_in = DASH_COOLDOWN
	_dash_invulnerability_left = DASH_INVULNERABILITY
	invulnerable_left = maxf(invulnerable_left, DASH_INVULNERABILITY)
	dash_started.emit()
	return true


# --- Combat helpers ---------------------------------------------------------

func is_invulnerable() -> bool:
	return invulnerable_left > 0.0 or _dash_invulnerability_left > 0.0


func is_dash_ready() -> bool:
	return dash_ready_in <= 0.0


func apply_damage(amount: int) -> bool:
	if amount <= 0 or health <= 0 or is_invulnerable():
		return false
	health = maxi(0, health - amount)
	invulnerable_left = DAMAGE_INVULNERABILITY
	add_camera_shake(0.32, 0.32)
	damaged.emit(amount)
	return true


func add_camera_shake(strength: float, duration: float) -> void:
	if strength >= _shake_strength or _shake_left <= 0.0:
		_shake_strength = strength
		_shake_total = maxf(duration, 0.01)
		_shake_left = _shake_total


func get_aim_origin() -> Vector3:
	return _camera.global_position


func get_aim_direction() -> Vector3:
	return -_camera.global_transform.basis.z.normalized()


func get_camera() -> Camera3D:
	return _camera


func get_head() -> Node3D:
	return _head


# --- Frame updates ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or touch_mode:
		return

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			add_look(motion.relative, false)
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
					_begin_charge_input()
				else:
					_end_charge_input()
				get_viewport().set_input_as_handled()
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			request_dash()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_elapsed += delta

	if not input_enabled:
		_update_camera_feedback(delta)
		return

	# Charge timer: holding the sling fills the ring up to a full spin.
	if charging:
		if not sling_available:
			cancel_charge()
		else:
			_charge_elapsed = minf(_charge_elapsed + delta, SLING_CHARGE_TIME)
			charge_ratio = _charge_elapsed / SLING_CHARGE_TIME

	_update_viewmodel(delta)
	_update_camera_feedback(delta)


func _physics_process(delta: float) -> void:
	if not input_enabled:
		return

	_tick_timers(delta)

	if not touch_mode:
		_poll_keyboard(delta)

	var movement := _touch_move if touch_mode else _read_keyboard_move()
	var world_direction := Vector3(movement.x, 0.0, movement.y).rotated(Vector3.UP, yaw)

	if _dash_time_left > 0.0:
		_dash_time_left = maxf(0.0, _dash_time_left - delta)
		position += _dash_direction * DASH_SPEED * delta
	else:
		position += world_direction * WALK_SPEED * delta

	position.y = 0.0
	var offset := Vector2(position.x - arena_center.x, position.z - arena_center.z)
	if offset.length() > arena_radius:
		offset = offset.normalized() * arena_radius
		position.x = arena_center.x + offset.x
		position.z = arena_center.z + offset.y

	# Camera bob while walking.
	var planar_speed := world_direction.length() if _dash_time_left <= 0.0 else 0.0
	if planar_speed > 0.05:
		_step_phase += delta * 9.5
	else:
		_step_phase = lerpf(_step_phase, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	_apply_view_rotation()


func _tick_timers(delta: float) -> void:
	dash_ready_in = maxf(0.0, dash_ready_in - delta)
	invulnerable_left = maxf(0.0, invulnerable_left - delta)
	_dash_invulnerability_left = maxf(0.0, _dash_invulnerability_left - delta)


func _poll_keyboard(_delta: float) -> void:
	var space_down := Input.is_physical_key_pressed(KEY_SPACE)
	if space_down and not _prev_space_down:
		_begin_charge_input()
	elif not space_down and _prev_space_down:
		_end_charge_input()
	_prev_space_down = space_down

	var shift_down := Input.is_physical_key_pressed(KEY_SHIFT)
	if shift_down and not _prev_shift_down:
		request_dash()
	_prev_shift_down = shift_down


func _read_keyboard_move() -> Vector2:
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


func _begin_charge_input() -> void:
	if not input_enabled or not sling_available or charging:
		return
	charging = true
	_charge_elapsed = 0.0
	charge_ratio = 0.0
	sling_charge_started.emit()


func _end_charge_input() -> void:
	if not charging:
		return
	charging = false
	var released_charge := charge_ratio
	_charge_elapsed = 0.0
	charge_ratio = 0.0
	_throw_anim_left = _throw_anim_total
	sling_released.emit(released_charge)


# --- Visuals ----------------------------------------------------------------

func _apply_view_rotation() -> void:
	rotation.y = yaw
	if _head != null:
		_head.rotation.x = pitch


func _update_camera_feedback(delta: float) -> void:
	if _head == null:
		return

	var bob := 0.0
	if input_enabled and _dash_time_left <= 0.0:
		var moving := (_touch_move if touch_mode else _read_keyboard_move()).length() > 0.05
		if moving:
			bob = sin(_step_phase) * (0.012 if charging else 0.026)
	_head.position = Vector3(0.0, EYE_HEIGHT + bob, 0.0)

	if _shake_left > 0.0:
		_shake_left = maxf(0.0, _shake_left - delta)
		var strength := _shake_strength * (_shake_left / _shake_total)
		_camera.position = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * strength
		if _shake_left <= 0.0:
			_camera.position = Vector3.ZERO
			_shake_strength = 0.0
	else:
		_camera.position = Vector3.ZERO


func _update_viewmodel(delta: float) -> void:
	if _viewmodel == null:
		return

	var offset := Vector3.ZERO
	var roll := 0.0
	if charging:
		var spin := _elapsed * lerpf(9.0, 20.0, charge_ratio)
		offset = Vector3(cos(spin) * 0.035, sin(spin) * 0.024, 0.04) * charge_ratio + Vector3(0.055, 0.025, 0.0)
		roll = -0.18 + 0.38 * charge_ratio + sin(spin) * 0.09 * charge_ratio
	else:
		offset = Vector3(0.0, sin(_elapsed * 1.8) * 0.007, 0.0)
		roll = -0.16

	if _throw_anim_left > 0.0:
		_throw_anim_left = maxf(0.0, _throw_anim_left - delta)
		var progress := 1.0 - (_throw_anim_left / _throw_anim_total)
		var swing := sin(progress * PI)
		offset += Vector3(-0.09 * swing, 0.12 * swing, -0.26 * swing)
		roll += 0.7 * swing

	_viewmodel.position = _viewmodel_base + offset
	_viewmodel.rotation = Vector3(-0.12 + roll * 0.4, roll, roll)
