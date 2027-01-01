extends Control

## Reticle with charge ring, forehead lock hint and hit marker.

var charge_ratio := 0.0
var target_near := false
var locked := false

var _hit_left := 0.0
var _hit_duration := 0.24
var _hit_color := Color(1.0, 0.95, 0.86, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func set_aim_state(new_charge: float, new_target_near: bool, new_locked: bool) -> void:
	var clamped_charge := clampf(new_charge, 0.0, 1.0)
	if is_equal_approx(clamped_charge, charge_ratio) and new_target_near == target_near and new_locked == locked:
		return
	charge_ratio = clamped_charge
	target_near = new_target_near
	locked = new_locked
	queue_redraw()


func flash_hit(color: Color = Color(1.0, 0.95, 0.86, 1.0), duration: float = 0.24) -> void:
	_hit_color = color
	_hit_duration = maxf(duration, 0.01)
	_hit_left = _hit_duration
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if _hit_left > 0.0:
		_hit_left = maxf(0.0, _hit_left - delta)
		queue_redraw()
		if _hit_left <= 0.0:
			set_process(false)


func _draw() -> void:
	var center := size * 0.5
	var base_color := Color(1.0, 0.95, 0.87, 0.94)
	var accent := Color("f3b65f")
	var lock_color := Color("ffd36b")
	var shadow := Color(0.05, 0.02, 0.04, 0.55)

	var gap := 7.0 + charge_ratio * 6.0
	var tick_length := 7.0
	for cardinal in [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]:
		var dir: Vector2 = cardinal
		var start := center + dir * gap
		var end := center + dir * (gap + tick_length)
		draw_line(start, end, shadow, 4.5, true)
		draw_line(start, end, base_color, 2.2, true)

	draw_circle(center, 4.2, shadow)
	draw_circle(center, 2.4, lock_color if target_near else base_color)

	if charge_ratio > 0.01:
		var ring_color := lock_color if locked else (accent if target_near else base_color)
		var end_angle := -PI * 0.5 + TAU * clampf(charge_ratio, 0.01, 1.0)
		draw_arc(center, 24.0, -PI * 0.5, end_angle, 48, Color(0.05, 0.02, 0.04, 0.45), 5.0, true)
		draw_arc(center, 24.0, -PI * 0.5, end_angle, 48, ring_color, 3.0, true)

	if locked:
		draw_arc(center, 32.0, 0.0, TAU, 52, Color(0.05, 0.02, 0.04, 0.4), 4.5, true)
		draw_arc(center, 32.0, 0.0, TAU, 52, lock_color, 2.2, true)

	if _hit_left > 0.0:
		var alpha := _hit_left / _hit_duration
		var hit_color := Color(_hit_color.r, _hit_color.g, _hit_color.b, alpha)
		for diagonal in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
			var dir: Vector2 = diagonal.normalized()
			draw_line(center + dir * 11.0, center + dir * 21.0, Color(0.05, 0.02, 0.04, alpha * 0.5), 5.0, true)
			draw_line(center + dir * 11.0, center + dir * 21.0, hit_color, 2.8, true)
