extends Control

## Story-mode title screen: Continue / New Story / Credits. No chapter select.

@onready var _continue_button: Button = %ContinueButton
@onready var _new_story_button: Button = %NewStoryButton
@onready var _credits_button: Button = %CreditsButton

var _overlay: Control
var _overlay_eyebrow: Label
var _overlay_title: Label
var _overlay_body: Label
var _overlay_primary: Button
var _overlay_secondary: Button
var _overlay_mode := ""


func _ready() -> void:
	theme = UiTheme.get_theme()
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_story_button.pressed.connect(_on_new_story_pressed)
	_credits_button.pressed.connect(_on_credits_pressed)
	StoryState.state_changed.connect(_refresh)
	_build_overlay()
	_refresh()
	Audio.play_music("shepherd_dawn")
	Audio.stop_ambient()
	Audio.stop_narration()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _overlay.visible:
			_hide_overlay()
		else:
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _overlay.visible:
		get_viewport().set_input_as_handled()
		_hide_overlay()


func _refresh() -> void:
	var has_save := StoryState.has_save
	_continue_button.visible = has_save
	_continue_button.text = "Continuar"
	_continue_button.theme_type_variation = &"PrimaryButton"
	_new_story_button.theme_type_variation = &"SecondaryButton" if has_save else &"PrimaryButton"
	_new_story_button.text = "Nueva historia" if has_save else "Comenzar historia"
	_focus_default.call_deferred()


func _focus_default() -> void:
	if not is_inside_tree() or _overlay.visible:
		return
	var target: Button = _continue_button if StoryState.has_save else _new_story_button
	if is_instance_valid(target) and target.visible:
		target.grab_focus()


func _on_continue_pressed() -> void:
	if not StoryState.has_save:
		return
	Audio.play_sfx("ui_confirm")
	SceneRouter.continue_story()


func _on_new_story_pressed() -> void:
	if StoryState.has_save:
		_show_overlay(
			"NUEVA HISTORIA",
			"¿Empezar de nuevo?",
			"Se borrará tu progreso guardado y volverás al inicio de la historia.",
			"Empezar de nuevo",
			"Cancelar",
			"confirm"
		)
	else:
		_start_new_story()


func _on_credits_pressed() -> void:
	_show_overlay(
		"EL TAÑADOR",
		"Créditos y controles",
		"Modo historia en tercera persona. Táctil: joystick para moverte, arrastra a la derecha para mirar, HONDA para apuntar y cargar, ESQUIVA para rodar y el botón contextual para interactuar. Escritorio: WASD, ratón, clic izquierdo o Espacio para la honda, Shift para esquivar y E para interactuar.\n\nTextos narrativos adaptados de 1 Samuel. Fuentes Cinzel e Inter bajo SIL OFL. Hecho con Godot 4.8.",
		"Volver",
		"",
		"credits"
	)


func _start_new_story() -> void:
	Audio.play_sfx("ui_confirm")
	_hide_overlay()
	SceneRouter.start_new_story()


func _on_overlay_primary_pressed() -> void:
	if _overlay_mode == "confirm":
		_start_new_story()
	else:
		_hide_overlay()


func _on_overlay_secondary_pressed() -> void:
	_hide_overlay()


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.name = "MenuOverlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.025, 0.015, 0.025, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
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
	gap.custom_minimum_size = Vector2(0, 4)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(actions)

	_overlay_primary = Button.new()
	_overlay_primary.name = "MenuOverlayPrimary"
	_overlay_primary.theme_type_variation = &"PrimaryButton"
	_overlay_primary.custom_minimum_size = Vector2(290, 64)
	_overlay_primary.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_overlay_primary.pressed.connect(_on_overlay_primary_pressed)
	actions.add_child(_overlay_primary)

	_overlay_secondary = Button.new()
	_overlay_secondary.name = "MenuOverlaySecondary"
	_overlay_secondary.theme_type_variation = &"SecondaryButton"
	_overlay_secondary.custom_minimum_size = Vector2(220, 64)
	_overlay_secondary.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_overlay_secondary.pressed.connect(_on_overlay_secondary_pressed)
	actions.add_child(_overlay_secondary)


func _show_overlay(eyebrow: String, title: String, body: String, primary_text: String, secondary_text: String, mode: String) -> void:
	_overlay_eyebrow.text = eyebrow
	_overlay_title.text = title
	_overlay_body.text = body
	_overlay_primary.text = primary_text
	_overlay_secondary.text = secondary_text
	_overlay_secondary.visible = secondary_text != ""
	_overlay_mode = mode
	_overlay.visible = true
	_overlay_primary.grab_focus.call_deferred()


func _hide_overlay() -> void:
	_overlay.visible = false
	_overlay_mode = ""
	_focus_default.call_deferred()


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
