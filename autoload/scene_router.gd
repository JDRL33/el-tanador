extends CanvasLayer

## Central scene router for the linear story mode with a short fade transition.

const SCENE_MENU: StringName = &"menu"
const SCENE_PROLOGUE: StringName = &"prologue"
const SCENE_ACT1: StringName = &"act1"

const SCENE_PATHS: Dictionary = {
	SCENE_MENU: "res://scenes/ui/main_menu.tscn",
	SCENE_PROLOGUE: "res://scenes/story/prologue.tscn",
	SCENE_ACT1: "res://scenes/story/act1_pasture.tscn",
}

const FADE_SECONDS := 0.35
const FADE_COLOR := Color("0b0709")

var _fade: ColorRect
var _is_transitioning := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.name = "FadeOverlay"
	_fade.color = FADE_COLOR
	_fade.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.visible = false
	add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func is_transitioning() -> bool:
	return _is_transitioning


func get_scene_path(scene_key: StringName) -> String:
	return String(SCENE_PATHS.get(scene_key, ""))


func go_to_menu() -> void:
	_transition_to(SCENE_MENU)


func go_to_prologue() -> void:
	_transition_to(SCENE_PROLOGUE)


func go_to_act1() -> void:
	_transition_to(SCENE_ACT1)


func go_to(scene_key: StringName) -> void:
	_transition_to(scene_key)


## Starts a fresh story file and jumps to the cold open against Goliath.
func start_new_story() -> void:
	StoryState.start_new_game()
	_transition_to(SCENE_PROLOGUE)


## Loads the last checkpoint and routes to the scene that owns it.
func continue_story() -> void:
	if not StoryState.load_game() or not StoryState.has_save:
		return
	_transition_to(StoryState.scene_key)


## Reloads the current scene (used by "Reintentar" after defeat).
func restart_current_scene() -> void:
	if _is_transitioning:
		return
	var current_path := ""
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path != "":
		current_path = scene.scene_file_path
	for key in SCENE_PATHS.keys():
		if String(SCENE_PATHS[key]) == current_path:
			_transition_to(key)
			return
	if StoryState.has_save:
		_transition_to(StoryState.scene_key)


func _transition_to(scene_key: StringName) -> void:
	if _is_transitioning:
		return
	var scene_path := get_scene_path(scene_key)
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("SceneRouter: la escena '%s' no existe." % scene_key)
		return

	_is_transitioning = true
	_fade.visible = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP

	var fade_in := create_tween()
	fade_in.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_in.tween_property(_fade, "modulate:a", 1.0, FADE_SECONDS)
	await fade_in.finished

	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("SceneRouter: no se pudo cargar '%s' (%d)." % [scene_path, error])
		_end_early()
		return

	await get_tree().process_frame
	await get_tree().process_frame

	var fade_out := create_tween()
	fade_out.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_out.tween_property(_fade, "modulate:a", 0.0, FADE_SECONDS)
	await fade_out.finished

	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false


func _end_early() -> void:
	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_is_transitioning = false
