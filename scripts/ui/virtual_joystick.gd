extends Control

## Lightweight analog stick for touch screens. Emits a normalized vector where
## up is (0, -1), matching the player's local movement axes. Also accepts the
## mouse while the touch HUD is forced on desktop for testing.

signal direction_changed(direction: Vector2)

const BASE_RADIUS := 92.0
const KNOB_RADIUS := 38.0
const MAX_TRAVEL := 56.0
const DEAD_ZONE := 0.12

var direction := Vector2.ZERO
var _knob_offset := Vector2.ZERO
var _touch_index := -1
var _mouse_held := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(220, 220)


func reset() -> void:
	var had_direction := direction != Vector2.ZERO
	_touch_index = -1
	_mouse_held = false
	_knob_offset = Vector2.ZERO
	direction = Vector2.ZERO
	queue_redraw()
	if had_direction:
		direction_changed.emit(direction)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			_update_from_local(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_from_local(drag.position)
			accept_event()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and not _mouse_held:
				_mouse_held = true
				_update_from_local(button.position)
				accept_event()
			elif not button.pressed and _mouse_held:
				reset()
				accept_event()
	elif event is InputEventMouseMotion and _mouse_held:
		_update_from_local((event as InputEventMouseMotion).position)
		accept_event()


func _update_from_local(local_position: Vector2) -> void:
	var center := size * 0.5
	var offset := local_position - center
	if offset.length() > MAX_TRAVEL:
		offset = offset.normalized() * MAX_TRAVEL
	_knob_offset = offset

	var new_direction := offset / MAX_TRAVEL
	if new_direction.length() < DEAD_ZONE:
		new_direction = Vector2.ZERO
	direction = new_direction
	queue_redraw()
	direction_changed.emit(direction)


func _draw() -> void:
	var center := size * 0.5
	var active := direction != Vector2.ZERO

	# Base plate
	draw_circle(center, BASE_RADIUS + 5.0, Color(0.04, 0.02, 0.03, 0.28))
	draw_circle(center, BASE_RADIUS, Color(0.075, 0.043, 0.06, 0.58))
	draw_arc(center, BASE_RADIUS, 0.0, TAU, 64, Color(0.953, 0.714, 0.373, 0.58 if active else 0.42), 2.5, true)
	draw_circle(center, BASE_RADIUS * 0.66, Color(1.0, 1.0, 1.0, 0.035))

	# Subtle cardinal marks
	for cardinal in [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)]:
		var dir: Vector2 = cardinal
		draw_line(center + dir * (BASE_RADIUS - 14.0), center + dir * (BASE_RADIUS - 7.0), Color(1.0, 0.92, 0.8, 0.35), 2.0, true)

	# Thumb knob
	var knob := center + _knob_offset
	draw_circle(knob + Vector2(0.0, 3.0), KNOB_RADIUS, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(knob, KNOB_RADIUS, Color(0.953, 0.714, 0.373, 0.96 if active else 0.7))
	draw_arc(knob, KNOB_RADIUS - 1.5, 0.0, TAU, 40, Color(1.0, 0.95, 0.85, 0.7), 2.0, true)
	draw_circle(knob, 8.0, Color(0.1, 0.055, 0.075, 0.38))
