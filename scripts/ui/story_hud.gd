extends CanvasLayer

## Story-mode HUD: player/boss bars, stones, objective card, reticle, touch
## controls, overlays, letterboxed subtitles and title/fade cards.

signal move_changed(direction: Vector2)
signal sling_pressed
signal sling_released
signal dash_pressed
signal interact_pressed
signal pause_pressed
signal overlay_primary_pressed
signal overlay_secondary_pressed
signal skip_pressed

const StatusBarScript := preload("res://scripts/ui/status_bar.gd")
const VirtualJoystickScript := preload("res://scripts/ui/virtual_joystick.gd")
const CrosshairScript := preload("res://scripts/ui/crosshair.gd")

const MAX_STONES := 5
const TOAST_FADE_SECONDS := 0.35
const SKIP_HOLD_SECONDS := 0.65

var _root: Control
var _gameplay: Control
var _left_section: Control
var _center_column: VBoxContainer
var _right_section: Control
var _player_bar: Control
var _boss_panel: PanelContainer
var _boss_bar: Control
var _phase_label: Label
var _objective_panel: PanelContainer
var _objective_kicker: Label
var _objective_label: Label
var _stone_pips: Array[Panel] = []
var _pip_filled: StyleBoxFlat
var _pip_empty: StyleBoxFlat
var _stones_label: Label
var _reticle: Control
var _toast: Label
var _toast_left := 0.0
var _prompt_label: Label
var _touch_controls: Control
var _joystick: Control
var _sling_button: Button
var _dash_button: Button
var _interact_button: Button
var _overlay: Control
var _overlay_eyebrow: Label
var _overlay_title: Label
var _overlay_body: Label
var _overlay_primary: Button
var _overlay_secondary: Button
var _overlay_mode := ""
var _touch_mode := false
var _interact_available := false

var _cine_layer: Control
var _cine_top: ColorRect
var _cine_bottom: ColorRect
var _subtitle_label: Label
var _skip_button: Button
var _in_cinematic := false
var _allow_skip := true
var _skip_down := false
var _skip_hold := 0.0
var _skip_fired := false

var _fade_rect: ColorRect
var _title_layer: Control
var _title_kicker: Label
var _title_label: Label
var _title_subtitle: Label
var _title_rule: ColorRect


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

	if _in_cinematic and _allow_skip and not _skip_fired:
		var held := _skip_down or Input.is_physical_key_pressed(KEY_SPACE)
		if held:
			_skip_hold += delta
			if _skip_hold >= SKIP_HOLD_SECONDS:
				_skip_fired = true
				_skip_hold = 0.0
				skip_pressed.emit()
		else:
			_skip_hold = 0.0


# --- Gameplay API -----------------------------------------------------------

func set_touch_mode(enabled: bool) -> void:
	_touch_mode = enabled
	_touch_controls.visible = enabled
	_update_interact_visibility()
	if not enabled:
		_joystick.call("reset")


func is_touch_mode() -> bool:
	return _touch_mode


func set_player_values(value: float, max_value: float, flash: bool = false) -> void:
	_player_bar.call("set_values", value, max_value)
	if flash:
		_player_bar.call("flash_bar")


func set_stones(count: int, max_stones: int = MAX_STONES) -> void:
	for i in _stone_pips.size():
		_stone_pips[i].add_theme_stylebox_override("panel", _pip_filled if i < count else _pip_empty)
	_stones_label.text = "%d / %d" % [count, max_stones]


func set_boss_visible(visible_boss: bool) -> void:
	_boss_panel.visible = visible_boss


func set_boss_values(value: float, max_value: float, phase: int, flash: bool = false) -> void:
	_boss_bar.call("set_values", value, max_value)
	_phase_label.text = "FASE %d / 3" % phase
	if flash:
		_boss_bar.call("flash_bar")


func set_objective(kicker: String, text: String) -> void:
	_objective_kicker.text = kicker
	_objective_label.text = text
	_objective_panel.visible = text != ""


func set_reticle_visible(visible_reticle: bool) -> void:
	_reticle.visible = visible_reticle


func set_reticle(charge_ratio: float, target_near: bool, locked: bool) -> void:
	_reticle.call("set_aim_state", charge_ratio, target_near, locked)


func flash_hit_marker(color: Color = Color("ffd36b"), duration: float = 0.24) -> void:
	_reticle.call("flash_hit", color, duration)


func set_dash_ready(ready: bool) -> void:
	if _dash_button.disabled == ready:
		_dash_button.disabled = not ready


func set_interact_prompt(text: String, button_text: String = "USAR") -> void:
	_interact_available = text != ""
	_prompt_label.text = text
	_post_interact_visibility()
	_interact_button.text = button_text.to_upper()


func _update_interact_visibility() -> void:
	_post_interact_visibility()


func _post_interact_visibility() -> void:
	_prompt_label.visible = _interact_available and not _touch_mode
	_interact_button.visible = _touch_mode and _interact_available


func show_toast(text: String, duration: float = 2.2) -> void:
	_toast.text = text
	_toast_left = duration
	_toast.modulate.a = 1.0


func show_pause_overlay() -> void:
	_show_overlay("BATALLA EN PAUSA", "Pausa", "La historia espera. Puedes continuar o volver al menú principal.", "Continuar", "Volver al menú", "pause")


func show_defeat_overlay() -> void:
	_show_overlay("DAVID HA CAÍDO", "La historia continúa", "Vuelve a intentarlo desde el último checkpoint. Observa el entorno, usa la honda con calma y esquiva a tiempo.", "Reintentar", "Volver al menú", "defeat")


func show_end_overlay() -> void:
	_show_overlay(
		"ACTO I COMPLETADO",
		"Fin de la demo",
		"David ha sido ungido. Su camino continúa en la corte de Saúl. El Acto II: El Músico llegará en la próxima entrega.",
		"Volver al menú",
		"Repetir Acto I",
		"end"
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


# --- Cinematic API ----------------------------------------------------------

func begin_cinematic(allow_skip: bool = true) -> void:
	_in_cinematic = true
	_allow_skip = allow_skip
	_skip_down = false
	_skip_hold = 0.0
	_skip_fired = false
	_joystick.call("reset")
	_gameplay.visible = false
	_cine_layer.visible = true
	_skip_button.visible = allow_skip
	_skip_button.modulate.a = 1.0
	_subtitle_label.text = ""
	_toast_left = 0.0


func end_cinematic() -> void:
	_in_cinematic = false
	_skip_down = false
	_skip_hold = 0.0
	_gameplay.visible = true
	_cine_layer.visible = false
	_subtitle_label.text = ""


func is_in_cinematic() -> bool:
	return _in_cinematic


func set_subtitle(text: String) -> void:
	_subtitle_label.text = text


func fade_out(duration: float = 0.5, color: Color = Color(0.03, 0.02, 0.02)) -> void:
	_fade_rect.color = Color(color.r, color.g, color.b, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_rect.visible = true
	var tween := create_tween()
	tween.tween_property(_fade_rect, "modulate:a", 1.0, maxf(duration, 0.01))
	await tween.finished


func fade_in(duration: float = 0.5) -> void:
	var tween := create_tween()
	tween.tween_property(_fade_rect, "modulate:a", 0.0, maxf(duration, 0.01))
	await tween.finished
	_fade_rect.visible = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_title_card(kicker: String, title: String, subtitle: String, hold_seconds: float = 2.2, fade_seconds: float = 0.25) -> void:
	_title_kicker.text = kicker
	_title_label.text = title
	_title_subtitle.text = subtitle
	_title_layer.visible = true
	_title_layer.modulate.a = 0.0
	var fade_in_tween := create_tween()
	fade_in_tween.tween_property(_title_layer, "modulate:a", 1.0, maxf(fade_seconds, 0.01))
	await fade_in_tween.finished
	await get_tree().create_timer(maxf(hold_seconds, 0.05)).timeout
	var fade_out_tween := create_tween()
	fade_out_tween.tween_property(_title_layer, "modulate:a", 0.0, maxf(fade_seconds, 0.01))
	await fade_out_tween.finished
	_title_layer.visible = false


func reset_fade() -> void:
	_fade_rect.visible = false
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.visible = false


# --- Construction -----------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "StoryHudRoot"
	_root.theme = UiTheme.get_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Soft cinematic vignette drawn behind every HUD widget.
	var vignette := ColorRect.new()
	vignette.name = "Vignette"
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.color = Color.WHITE
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = preload("res://shaders/vignette.gdshader")
	vignette_material.set_shader_parameter("strength", 0.34)
	vignette.material = vignette_material
	_root.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_gameplay = Control.new()
	_gameplay.name = "GameplayHud"
	_gameplay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_gameplay)
	_gameplay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_top_bar()
	_build_reticle()
	_build_prompt_and_toast()
	_build_touch_controls()
	_build_overlay()
	_build_cinematic_layer()
	_build_fade_and_title()


func _build_top_bar() -> void:
	var top_bar := HBoxContainer.new()
	top_bar.name = "TopBar"
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 16)
	_gameplay.add_child(top_bar)
	_anchor(top_bar, 0.0, 0.0, 1.0, 0.0, 28.0, 20.0, -28.0, 240.0)

	_left_section = HBoxContainer.new()
	_left_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_section.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_left_section.size_flags_stretch_ratio = 1.0
	_left_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(_left_section)

	var player_panel := PanelContainer.new()
	player_panel.name = "PlayerPanel"
	player_panel.theme_type_variation = &"GlassPanel"
	player_panel.custom_minimum_size = Vector2(304, 0)
	player_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	player_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_section.add_child(player_panel)

	var player_column := VBoxContainer.new()
	player_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_column.add_theme_constant_override("separation", 7)
	player_panel.add_child(player_column)

	var player_header := HBoxContainer.new()
	player_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_column.add_child(player_header)
	player_header.add_child(_label("DAVID", &"EyebrowLabel"))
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
	_pip_filled = _pip_style(true)
	_pip_empty = _pip_style(false)
	var pips := HBoxContainer.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.add_theme_constant_override("separation", 6)
	stones_row.add_child(pips)
	for i in MAX_STONES:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(15, 15)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override("panel", _pip_filled)
		pips.add_child(pip)
		_stone_pips.append(pip)
	_stones_label = _label("5 / 5", &"HudSmallLabel")
	stones_row.add_child(_stones_label)

	# Center column: boss panel + objective card
	_center_column = VBoxContainer.new()
	_center_column.name = "CenterColumn"
	_center_column.custom_minimum_size = Vector2(500, 0)
	_center_column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_center_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_column.add_theme_constant_override("separation", 10)
	top_bar.add_child(_center_column)

	_boss_panel = PanelContainer.new()
	_boss_panel.name = "BossPanel"
	_boss_panel.theme_type_variation = &"GlassPanel"
	_boss_panel.custom_minimum_size = Vector2(500, 0)
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.visible = false
	_center_column.add_child(_boss_panel)
	var boss_column := VBoxContainer.new()
	boss_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_column.add_theme_constant_override("separation", 7)
	_boss_panel.add_child(boss_column)
	var boss_header := HBoxContainer.new()
	boss_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_column.add_child(boss_header)
	boss_header.add_child(_label("GOLIAT DE GAT", &"BossNameLabel"))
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

	_objective_panel = PanelContainer.new()
	_objective_panel.name = "ObjectivePanel"
	_objective_panel.theme_type_variation = &"GlassPanel"
	_objective_panel.custom_minimum_size = Vector2(500, 0)
	_objective_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_panel.visible = false
	_center_column.add_child(_objective_panel)
	var objective_row := HBoxContainer.new()
	objective_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_row.add_theme_constant_override("separation", 12)
	_objective_panel.add_child(objective_row)
	var accent := ColorRect.new()
	accent.custom_minimum_size = Vector2(4, 34)
	accent.color = Color(0.953, 0.714, 0.373, 0.9)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_row.add_child(accent)
	var objective_column := VBoxContainer.new()
	objective_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objective_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_column.add_theme_constant_override("separation", 2)
	objective_row.add_child(objective_column)
	_objective_kicker = _label("OBJETIVO", &"EyebrowLabel")
	objective_column.add_child(_objective_kicker)
	_objective_label = _label("", &"ObjectiveLabel")
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_column.add_child(_objective_label)

	_right_section = HBoxContainer.new()
	_right_section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_section.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_right_section.size_flags_stretch_ratio = 1.0
	_right_section.alignment = BoxContainer.ALIGNMENT_END
	_right_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(_right_section)

	var pause_button := Button.new()
	pause_button.name = "PauseButton"
	pause_button.theme_type_variation = &"HudPauseButton"
	pause_button.text = "MENÚ"
	pause_button.custom_minimum_size = Vector2(96, 48)
	pause_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_right_section.add_child(pause_button)


func _build_reticle() -> void:
	_reticle = CrosshairScript.new()
	_reticle.name = "Reticle"
	_reticle.visible = false
	_gameplay.add_child(_reticle)
	_anchor(_reticle, 0.5, 0.5, 0.5, 0.5, -80.0, -80.0, 80.0, 80.0)


func _build_prompt_and_toast() -> void:
	_prompt_label = Label.new()
	_prompt_label.name = "InteractPrompt"
	_prompt_label.theme_type_variation = &"PromptLabel"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.visible = false
	_gameplay.add_child(_prompt_label)
	_anchor(_prompt_label, 0.0, 1.0, 1.0, 1.0, 220.0, -258.0, -220.0, -226.0)

	_toast = Label.new()
	_toast.name = "ToastLabel"
	_toast.theme_type_variation = &"ToastLabel"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_gameplay.add_child(_toast)
	_anchor(_toast, 0.0, 1.0, 1.0, 1.0, 240.0, -220.0, -240.0, -156.0)


func _build_touch_controls() -> void:
	_touch_controls = Control.new()
	_touch_controls.name = "TouchControls"
	_touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.visible = false
	_gameplay.add_child(_touch_controls)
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

	var sling_hint := _label("Mantén y suelta", &"HudSmallLabel")
	sling_hint.name = "SlingHint"
	sling_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_touch_controls.add_child(sling_hint)
	_anchor(sling_hint, 1.0, 1.0, 1.0, 1.0, -236.0, -218.0, -10.0, -194.0)

	_dash_button = Button.new()
	_dash_button.name = "DashButton"
	_dash_button.theme_type_variation = &"TouchDashButton"
	_dash_button.text = "ESQUIVA"
	_dash_button.focus_mode = Control.FOCUS_NONE
	_dash_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_touch_controls.add_child(_dash_button)
	_anchor(_dash_button, 1.0, 1.0, 1.0, 1.0, -310.0, -142.0, -206.0, -38.0)
	_dash_button.pressed.connect(func() -> void: dash_pressed.emit())

	_interact_button = Button.new()
	_interact_button.name = "InteractButton"
	_interact_button.theme_type_variation = &"TouchInteractButton"
	_interact_button.text = "USAR"
	_interact_button.focus_mode = Control.FOCUS_NONE
	_interact_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_interact_button.visible = false
	_touch_controls.add_child(_interact_button)
	_anchor(_interact_button, 1.0, 1.0, 1.0, 1.0, -340.0, -254.0, -240.0, -154.0)
	_interact_button.pressed.connect(func() -> void: interact_pressed.emit())


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	_gameplay.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.018, 0.028, 0.72)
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
	panel.custom_minimum_size = Vector2(660, 0)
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
	_overlay_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_overlay_title)

	_overlay_body = _label("", &"OverlayBodyLabel")
	_overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_body.custom_minimum_size = Vector2(580, 0)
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
	_overlay_secondary.custom_minimum_size = Vector2(240, 66)
	_overlay_secondary.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_overlay_secondary.pressed.connect(func() -> void: overlay_secondary_pressed.emit())
	actions.add_child(_overlay_secondary)


func _build_cinematic_layer() -> void:
	_cine_layer = Control.new()
	_cine_layer.name = "CinematicLayer"
	_cine_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cine_layer.visible = false
	_root.add_child(_cine_layer)
	_cine_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_cine_top = ColorRect.new()
	_cine_top.color = Color(0.02, 0.012, 0.018, 1.0)
	_cine_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cine_layer.add_child(_cine_top)
	_anchor(_cine_top, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 64.0)

	_cine_bottom = ColorRect.new()
	_cine_bottom.color = Color(0.02, 0.012, 0.018, 1.0)
	_cine_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cine_layer.add_child(_cine_bottom)
	_anchor(_cine_bottom, 0.0, 1.0, 1.0, 1.0, 0.0, -98.0, 0.0, 0.0)

	_subtitle_label = Label.new()
	_subtitle_label.name = "SubtitleLabel"
	_subtitle_label.theme_type_variation = &"CinematicSubtitleLabel"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cine_layer.add_child(_subtitle_label)
	_anchor(_subtitle_label, 0.0, 1.0, 1.0, 1.0, 110.0, -88.0, -110.0, -12.0)

	_skip_button = Button.new()
	_skip_button.name = "SkipButton"
	_skip_button.theme_type_variation = &"HudPauseButton"
	_skip_button.text = "Mantén para saltar"
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_cine_layer.add_child(_skip_button)
	_anchor(_skip_button, 1.0, 0.0, 1.0, 0.0, -252.0, 80.0, -28.0, 124.0)
	_skip_button.button_down.connect(func() -> void: _skip_down = true)
	_skip_button.button_up.connect(func() -> void: _skip_down = false)


func _build_fade_and_title() -> void:
	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.color = Color(0.03, 0.02, 0.02, 1.0)
	_fade_rect.modulate.a = 0.0
	_fade_rect.visible = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_title_layer = Control.new()
	_title_layer.name = "TitleCard"
	_title_layer.visible = false
	_title_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_title_layer)
	_title_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.022, 0.03, 0.97)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var glow := ColorRect.new()
	glow.color = Color(0.55, 0.25, 0.12, 0.16)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.add_child(glow)
	_anchor(glow, 0.0, 0.0, 1.0, 0.48, 0.0, 0.0, 0.0, 0.0)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	_title_kicker = _label("", &"CinematicKickerLabel")
	_title_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title_kicker)

	_title_label = _label("", &"TitleCardLabel")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title_label)

	_title_rule = ColorRect.new()
	_title_rule.custom_minimum_size = Vector2(96, 3)
	_title_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_rule.color = Color(0.953, 0.714, 0.373, 0.9)
	_title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_title_rule)

	_title_subtitle = _label("", &"TitleCardSubtitleLabel")
	_title_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title_subtitle)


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
