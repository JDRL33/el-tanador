extends CanvasLayer

## Complete HUD for the battle: status bars, stone pips, reticle, touch
## controls and the pause/victory/defeat overlays. Pure presentation + input
## forwarding; the battle rules live in battle.gd.

signal move_changed(direction: Vector2)
signal sling_pressed
signal sling_released
signal dash_pressed
signal pause_pressed
signal overlay_primary_pressed
signal overlay_secondary_pressed

const StatusBarScript := preload("res://scripts/ui/status_bar.gd")
const VirtualJoystickScript := preload("res://scripts/ui/virtual_joystick.gd")
const CrosshairScript := preload("res://scripts/ui/crosshair.gd")

const MAX_STONES := 5
const TOAST_FADE_SECONDS := 0.35

var _root: Control
var _player_bar: Control
var _boss_bar: Control
var _phase_label: Label
var _objective_label: Label
var _stone_pips: Array[Panel] = []
var _pip_filled_style: StyleBoxFlat
var _pip_empty_style: StyleBoxFlat
var _stones_count_label: Label
var _touch_controls: Control
var _joystick: Control
var _sling_button: Button
var _dash_button: Button
var _crosshair: Control
var _toast: Label
var _toast_left := 0.0
var _overlay: Control
var _overlay_eyebrow: Label
var _overlay_title: Label
var _overlay_body: Label
var _overlay_primary: Button
var _overlay_secondary: Button
var _overlay_mode := ""
var _touch_mode := false


func _ready() -> void:
	layer = 10
	_build()


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left = maxf(0.0, _toast_left - delta)
		var alpha := 1.0
		if _toast_left < TOAST_FADE_SECONDS:
			alpha = _toast_left / TOAST_FADE_SECONDS
		_toast.modulate.a = clampf(alpha, 0.0, 1.0)


# --- Public API -------------------------------------------------------------

func set_touch_mode(enabled: bool) -> void:
	_touch_mode = enabled
	_touch_controls.visible = enabled
	if not enabled:
		_joystick.call("reset")


func is_touch_mode() -> bool:
	return _touch_mode


func set_player_values(value: float, max_value: float, flash: bool = false) -> void:
	_player_bar.call("set_values", value, max_value)
	if flash:
		_player_bar.call("flash_bar")


func set_boss_values(value: float, max_value: float, phase: int, flash: bool = false) -> void:
	_boss_bar.call("set_values", value, max_value)
	_phase_label.text = "FASE %d / 3" % phase
	if flash:
		_boss_bar.call("flash_bar")


func set_stones(count: int, max_stones: int = MAX_STONES) -> void:
	for i in _stone_pips.size():
		_stone_pips[i].add_theme_stylebox_override("panel", _pip_filled_style if i < count else _pip_empty_style)
	_stones_count_label.text = "%d / %d" % [count, max_stones]


func set_charge(charge_ratio: float, target_near: bool, locked: bool) -> void:
	_crosshair.call("set_aim_state", charge_ratio, target_near, locked)


func flash_hit_marker(color: Color = Color(1.0, 0.95, 0.86, 1.0), duration: float = 0.24) -> void:
	_crosshair.call("flash_hit", color, duration)


func set_dash_ready(ready: bool) -> void:
	if _dash_button.disabled == ready:
		_dash_button.disabled = not ready


func set_objective(text: String) -> void:
	_objective_label.text = text


func show_toast(text: String, duration: float = 2.2) -> void:
	_toast.text = text
	_toast_left = duration
	_toast.modulate.a = 1.0


func show_pause_overlay() -> void:
	_show_overlay(
		"BATALLA EN PAUSA",
		"Pausa",
		"El valle espera. Puedes continuar la batalla o volver al menú principal.",
		"Continuar",
		"Volver al menú",
		"pause"
	)


func show_victory_overlay() -> void:
	_show_overlay(
		"EL GIGANTE HA CAÍDO",
		"¡Victoria!",
		"La piedra alcanzó la frente de Goliat. El camino hacia La Pradera está abierto.",
		"Ir a La Pradera",
		"Volver al menú",
		"victory"
	)


func show_defeat_overlay() -> void:
	_show_overlay(
		"DAVID HA CAÍDO",
		"La batalla continúa",
		"Goliat sigue en pie. Vuelve a intentarlo: apunta a su frente y usa el arroyo si te quedas sin piedras.",
		"Reintentar",
		"Volver al menú",
		"defeat"
	)


func hide_overlay() -> void:
	if not _overlay.visible:
		return
	_overlay.visible = false
	_overlay_mode = ""
	_joystick.call("reset")
	if _overlay_primary.has_focus():
		_overlay_primary.release_focus()
	if _overlay_secondary.has_focus():
		_overlay_secondary.release_focus()


func is_overlay_visible() -> bool:
	return _overlay.visible


func get_overlay_mode() -> String:
	return _overlay_mode


# --- Construction -----------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "BattleHudRoot"
	_root.theme = UiTheme.get_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_top_bar()
	_build_objective()
	_build_toast()
	_build_crosshair()
	_build_touch_controls()
	_build_overlay()


func _build_top_bar() -> void:
	var top_bar := HBoxContainer.new()
	top_bar.name = "TopBar"
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 16)
	_root.add_child(top_bar)
	_anchor(top_bar, 0.0, 0.0, 1.0, 0.0, 28.0, 20.0, -28.0, 176.0)

	# Left: David's panel
	var left_section := HBoxContainer.new()
	left_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_section.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left_section.size_flags_stretch_ratio = 1.0
	left_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(left_section)

	var player_panel := PanelContainer.new()
	player_panel.name = "PlayerPanel"
	player_panel.theme_type_variation = &"GlassPanel"
	player_panel.custom_minimum_size = Vector2(304, 0)
	player_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	player_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_section.add_child(player_panel)

	var player_column := VBoxContainer.new()
	player_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_column.add_theme_constant_override("separation", 7)
	player_panel.add_child(player_column)

	var player_header := HBoxContainer.new()
	player_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_column.add_child(player_header)
	var player_name := _label("DAVID", &"EyebrowLabel")
	player_header.add_child(player_name)
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_header.add_child(header_spacer)
	player_header.add_child(_label("PASTOR DE BELÉN", &"HudSmallLabel"))

	_player_bar = StatusBarScript.new()
	_player_bar.name = "PlayerBar"
	_player_bar.custom_minimum_size = Vector2(0, 20)
	_player_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player_bar.set("fill_color", Color("86d6a4"))
	_player_bar.set("max_value", 100.0)
	_player_bar.call("set_values", 100.0, 100.0)
	player_column.add_child(_player_bar)

	var stones_row := HBoxContainer.new()
	stones_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stones_row.add_theme_constant_override("separation", 8)
	player_column.add_child(stones_row)
	stones_row.add_child(_label("PIEDRAS", &"HudSmallLabel"))

	_pip_filled_style = _pip_style(true)
	_pip_empty_style = _pip_style(false)
	var pips := HBoxContainer.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.add_theme_constant_override("separation", 6)
	stones_row.add_child(pips)
	for i in MAX_STONES:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(15, 15)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override("panel", _pip_filled_style)
		pips.add_child(pip)
		_stone_pips.append(pip)

	_stones_count_label = _label("5 / 5", &"HudSmallLabel")
	stones_row.add_child(_stones_count_label)

	# Center: Goliath's panel
	var boss_panel := PanelContainer.new()
	boss_panel.name = "BossPanel"
	boss_panel.theme_type_variation = &"GlassPanel"
	boss_panel.custom_minimum_size = Vector2(488, 0)
	boss_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(boss_panel)

	var boss_column := VBoxContainer.new()
	boss_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_column.add_theme_constant_override("separation", 7)
	boss_panel.add_child(boss_column)

	var boss_header := HBoxContainer.new()
	boss_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_column.add_child(boss_header)
	var boss_name := _label("GOLIAT DE GAT", &"BossNameLabel")
	boss_header.add_child(boss_name)
	var boss_spacer := Control.new()
	boss_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_header.add_child(boss_spacer)
	_phase_label = _label("FASE 1 / 3", &"EyebrowLabel")
	boss_header.add_child(_phase_label)

	_boss_bar = StatusBarScript.new()
	_boss_bar.name = "BossBar"
	_boss_bar.custom_minimum_size = Vector2(0, 24)
	_boss_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_bar.set("fill_color", Color("e6603f"))
	_boss_bar.set("markers", [0.33, 0.66])
	_boss_bar.set("max_value", 100.0)
	_boss_bar.call("set_values", 100.0, 100.0)
	boss_column.add_child(_boss_bar)

	# Right: pause / menu button
	var right_section := HBoxContainer.new()
	right_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_section.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_section.size_flags_stretch_ratio = 1.0
	right_section.alignment = BoxContainer.ALIGNMENT_END
	right_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(right_section)

	var pause_button := Button.new()
	pause_button.name = "PauseButton"
	pause_button.theme_type_variation = &"HudPauseButton"
	pause_button.text = "MENÚ"
	pause_button.custom_minimum_size = Vector2(96, 48)
	pause_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	right_section.add_child(pause_button)


func _build_objective() -> void:
	_objective_label = Label.new()
	_objective_label.name = "ObjectiveLabel"
	_objective_label.theme_type_variation = &"HudSmallLabel"
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_label.text = ""
	_root.add_child(_objective_label)
	_anchor(_objective_label, 0.0, 0.0, 1.0, 0.0, 320.0, 118.0, -320.0, 144.0)


func _build_toast() -> void:
	_toast = Label.new()
	_toast.name = "ToastLabel"
	_toast.theme_type_variation = &"ToastLabel"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_toast)
	_anchor(_toast, 0.0, 1.0, 1.0, 1.0, 260.0, -206.0, -260.0, -146.0)


func _build_crosshair() -> void:
	_crosshair = CrosshairScript.new()
	_crosshair.name = "Crosshair"
	_root.add_child(_crosshair)
	_anchor(_crosshair, 0.5, 0.5, 0.5, 0.5, -80.0, -80.0, 80.0, 80.0)


func _build_touch_controls() -> void:
	_touch_controls = Control.new()
	_touch_controls.name = "TouchControls"
	_touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.visible = false
	_root.add_child(_touch_controls)
	_touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_joystick = VirtualJoystickScript.new()
	_joystick.name = "MoveJoystick"
	_touch_controls.add_child(_joystick)
	_anchor(_joystick, 0.0, 1.0, 0.0, 1.0, 24.0, -244.0, 244.0, -24.0)
	_joystick.connect("direction_changed", Callable(self, "_on_joystick_direction_changed"))

	_sling_button = Button.new()
	_sling_button.name = "SlingButton"
	_sling_button.theme_type_variation = &"TouchSlingButton"
	_sling_button.text = "HONDA"
	_sling_button.focus_mode = Control.FOCUS_NONE
	_sling_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_touch_controls.add_child(_sling_button)
	_anchor(_sling_button, 1.0, 1.0, 1.0, 1.0, -188.0, -188.0, -28.0, -28.0)
	_sling_button.button_down.connect(func() -> void: sling_pressed.emit())
	_sling_button.button_up.connect(func() -> void: sling_released.emit())

	var hint := Label.new()
	hint.name = "SlingHint"
	hint.theme_type_variation = &"HudSmallLabel"
	hint.text = "Mantén y suelta"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.add_child(hint)
	_anchor(hint, 1.0, 1.0, 1.0, 1.0, -236.0, -218.0, -10.0, -194.0)

	_dash_button = Button.new()
	_dash_button.name = "DashButton"
	_dash_button.theme_type_variation = &"TouchDashButton"
	_dash_button.text = "ESQUIVA"
	_dash_button.focus_mode = Control.FOCUS_NONE
	_dash_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_touch_controls.add_child(_dash_button)
	_anchor(_dash_button, 1.0, 1.0, 1.0, 1.0, -310.0, -142.0, -206.0, -38.0)
	_dash_button.pressed.connect(func() -> void: dash_pressed.emit())


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	_root.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.02, 0.03, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.name = "OverlayPanel"
	panel.theme_type_variation = &"GlassPanel"
	panel.custom_minimum_size = Vector2(640, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	_overlay_eyebrow = _label("", &"EyebrowLabel")
	_overlay_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_overlay_eyebrow)

	_overlay_title = _label("", &"OverlayTitleLabel")
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_overlay_title)

	_overlay_body = _label("", &"OverlayBodyLabel")
	_overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_body.custom_minimum_size = Vector2(570, 0)
	column.add_child(_overlay_body)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(actions)

	_overlay_primary = Button.new()
	_overlay_primary.name = "OverlayPrimaryButton"
	_overlay_primary.theme_type_variation = &"PrimaryButton"
	_overlay_primary.custom_minimum_size = Vector2(280, 66)
	_overlay_primary.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_overlay_primary.pressed.connect(func() -> void: overlay_primary_pressed.emit())
	actions.add_child(_overlay_primary)

	_overlay_secondary = Button.new()
	_overlay_secondary.name = "OverlaySecondaryButton"
	_overlay_secondary.theme_type_variation = &"SecondaryButton"
	_overlay_secondary.custom_minimum_size = Vector2(230, 66)
	_overlay_secondary.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_overlay_secondary.pressed.connect(func() -> void: overlay_secondary_pressed.emit())
	actions.add_child(_overlay_secondary)


# --- Helpers ----------------------------------------------------------------

func _show_overlay(eyebrow: String, title: String, body: String, primary_text: String, secondary_text: String, mode: String) -> void:
	_overlay_eyebrow.text = eyebrow
	_overlay_title.text = title
	_overlay_body.text = body
	_overlay_primary.text = primary_text
	_overlay_secondary.text = secondary_text
	_overlay_mode = mode
	_toast_left = 0.0
	_toast.modulate.a = 0.0
	_joystick.call("reset")
	_overlay.visible = true
	_overlay_primary.grab_focus.call_deferred()


func _on_joystick_direction_changed(direction: Vector2) -> void:
	move_changed.emit(direction)


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _pip_style(filled: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("fff2dc") if filled else Color(1.0, 0.92, 0.8, 0.14)
	box.border_color = Color(0.1, 0.06, 0.08, 0.45) if filled else Color(1.0, 0.92, 0.8, 0.22)
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.anti_aliasing = true
	return box


func _anchor(control: Control, left: float, top: float, right: float, bottom: float, offset_left: float, offset_top: float, offset_right: float, offset_bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = offset_left
	control.offset_top = offset_top
	control.offset_right = offset_right
	control.offset_bottom = offset_bottom
