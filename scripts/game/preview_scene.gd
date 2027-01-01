extends Node3D

## Shared base for the Hito 0 3D preview dioramas. Provides a subtle camera
## sway, Android/Escape back handling and the glass HUD overlay.

var _camera: Camera3D
var _camera_base_position := Vector3.ZERO
var _camera_look_target := Vector3.ZERO
var _camera_sway := 0.04
var _elapsed := 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	if _camera == null or not is_instance_valid(_camera):
		return
	var sway_offset := Vector3(
		sin(_elapsed * 0.33) * _camera_sway,
		sin(_elapsed * 0.47 + 0.8) * _camera_sway * 0.45,
		0.0
	)
	_camera.position = _camera_base_position + sway_offset
	_camera.look_at(_camera_look_target, Vector3.UP)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_return_to_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_menu()


func _return_to_menu() -> void:
	SceneRouter.go_to_menu()


func _setup_camera(position: Vector3, look_target: Vector3, field_of_view: float = 58.0, sway: float = 0.04) -> Camera3D:
	_camera = Camera3D.new()
	_camera.name = "PreviewCamera"
	_camera.fov = field_of_view
	_camera.near = 0.08
	_camera.far = 160.0
	add_child(_camera)

	_camera_base_position = position
	_camera_look_target = look_target
	_camera_sway = sway
	_camera.position = _camera_base_position
	_camera.look_at(_camera_look_target, Vector3.UP)
	_camera.current = true
	return _camera


func _setup_preview_hud(eyebrow: String, title: String, body: String, primary_text: String, primary_action: Callable, secondary_text: String, secondary_action: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.name = "PreviewHud"
	add_child(layer)

	var root := Control.new()
	root.name = "HudRoot"
	root.theme = UiTheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.name = "HudMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_bottom", 34)
	root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.name = "HudColumn"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	margin.add_child(column)

	var panel := PanelContainer.new()
	panel.name = "InfoPanel"
	panel.theme_type_variation = &"GlassPanel"
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(panel)

	var panel_text := VBoxContainer.new()
	panel_text.name = "TextColumn"
	panel_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_text.add_theme_constant_override("separation", 6)
	panel.add_child(panel_text)

	var eyebrow_label := Label.new()
	eyebrow_label.name = "EyebrowLabel"
	eyebrow_label.theme_type_variation = &"EyebrowLabel"
	eyebrow_label.text = eyebrow
	panel_text.add_child(eyebrow_label)

	var title_label := Label.new()
	title_label.name = "TitleLabel"
	title_label.theme_type_variation = &"HudTitleLabel"
	title_label.text = title
	panel_text.add_child(title_label)

	var body_label := Label.new()
	body_label.name = "BodyLabel"
	body_label.theme_type_variation = &"HudBodyLabel"
	body_label.text = body
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(470, 0)
	panel_text.add_child(body_label)

	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	var actions := HBoxContainer.new()
	actions.name = "Actions"
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 14)
	column.add_child(actions)

	var primary_button := _make_hud_button("PreviewPrimaryButton", &"PrimaryButton", primary_text, Vector2(310, 64))
	primary_button.pressed.connect(primary_action)
	actions.add_child(primary_button)

	var secondary_button := _make_hud_button("PreviewSecondaryButton", &"SecondaryButton", secondary_text, Vector2(240, 64))
	secondary_button.pressed.connect(secondary_action)
	actions.add_child(secondary_button)


func _make_hud_button(node_name: String, variation: StringName, label_text: String, minimum_size: Vector2) -> Button:
	var button := Button.new()
	button.name = node_name
	button.theme_type_variation = variation
	button.text = label_text
	button.custom_minimum_size = minimum_size
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button
