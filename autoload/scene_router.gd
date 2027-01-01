extends CanvasLayer

## Central scene router with a short fade transition. Lives as an autoload so
## the fade overlay survives scene changes.

const SCENE_MENU: StringName = &"menu"
const SCENE_BATTLE: StringName = &"battle"
const SCENE_PASTURE: StringName = &"pasture"

const SCENE_PATHS: Dictionary = {
	SCENE_MENU: "res://scenes/ui/main_menu.tscn",
	SCENE_BATTLE: "res://scenes/game/valley_of_elah.tscn",
	SCENE_PASTURE: "res://scenes/game/pasture.tscn",
}

const CHAPTER_TO_SCENE: Dictionary = {
	GameProgress.CHAPTER_BATTLE: SCENE_BATTLE,
	GameProgress.CHAPTER_PASTURE: SCENE_PASTURE,
}

const FADE_SECONDS := 0.2
const FADE_COLOR := Color("130b10")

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


func get_chapter_scene_key(chapter: String) -> StringName:
	return CHAPTER_TO_SCENE.get(chapter, &"")


func go_to_menu() -> void:
	_transition_to(SCENE_MENU)


## Starts a chapter if it is unlocked. Does nothing for locked chapters.
func start_chapter(chapter: String) -> void:
	if not GameState.progress.is_unlocked(chapter):
		return

	var scene_key := get_chapter_scene_key(chapter)
	if scene_key == &"":
		push_warning("SceneRouter: chapter '%s' has no scene." % chapter)
		return

	_transition_to(scene_key)


func _transition_to(scene_key: StringName) -> void:
	if _is_transitioning:
		return

	var scene_path := get_scene_path(scene_key)
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("SceneRouter: scene '%s' does not exist." % scene_key)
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
		push_error("SceneRouter: failed to load '%s' (error %d)." % [scene_path, error])
		_end_transition_early()
		return

	# Let the new scene enter the tree before fading back in.
	await get_tree().process_frame
	await get_tree().process_frame

	var fade_out := create_tween()
	fade_out.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_out.tween_property(_fade, "modulate:a", 0.0, FADE_SECONDS)
	await fade_out.finished

	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false


func _end_transition_early() -> void:
	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_is_transitioning = false
