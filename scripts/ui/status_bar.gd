extends Control

## Compact rounded bar used for David's health and Goliath's vitality.

var value := 100.0
var max_value := 100.0
var fill_color := Color("e6603f")
var back_color := Color(0.075, 0.04, 0.055, 0.82)
var border_color := Color(1.0, 0.86, 0.68, 0.22)
var markers: Array[float] = []

var _flash_left := 0.0
var _flash_duration := 0.3


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(240, 20)
	set_process(false)


func set_values(new_value: float, new_max_value: float) -> void:
	max_value = maxf(new_max_value, 1.0)
	value = clampf(new_value, 0.0, max_value)
	queue_redraw()


func flash_bar() -> void:
	_flash_left = _flash_duration
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left = maxf(0.0, _flash_left - delta)
		queue_redraw()
		if _flash_left <= 0.0:
			set_process(false)


func _draw() -> void:
	if size.x <= 2.0 or size.y <= 2.0:
		return

	var height := size.y
	var radius := int(minf(height * 0.5, 18.0))

	var background := StyleBoxFlat.new()
	background.bg_color = back_color
	background.border_color = border_color
	background.set_border_width_all(1)
	background.set_corner_radius_all(radius)
	background.anti_aliasing = true
	draw_style_box(background, Rect2(Vector2.ZERO, size))

	var ratio := clampf(value / max_value, 0.0, 1.0)
	if ratio > 0.0:
		var inner_height := maxf(height - 4.0, 2.0)
		var inner_width := minf(maxf((size.x - 4.0) * ratio, inner_height), size.x - 4.0)
		var flash_ratio := clampf(_flash_left / _flash_duration, 0.0, 1.0)
		var fill := StyleBoxFlat.new()
		fill.bg_color = fill_color.lerp(Color(1.0, 1.0, 1.0, 1.0), flash_ratio * 0.7)
		fill.set_corner_radius_all(int(inner_height * 0.5))
		fill.anti_aliasing = true
		draw_style_box(fill, Rect2(Vector2(2.0, 2.0), Vector2(inner_width, inner_height)))

	for marker in markers:
		var marker_x := 2.0 + (size.x - 4.0) * marker
		draw_line(Vector2(marker_x, 4.0), Vector2(marker_x, height - 4.0), Color(0.05, 0.03, 0.04, 0.5), 2.0)
