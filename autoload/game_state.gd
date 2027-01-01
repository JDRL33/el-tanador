extends Node

## Global game state. Wraps a GameProgress value object and persists it to
## user://progress.cfg.

signal progress_changed

const DEFAULT_SAVE_PATH := "user://progress.cfg"
const SAVE_SECTION := "progress"
const SAVE_KEY := "data"

var progress: GameProgress = GameProgress.new()
var save_path: String = DEFAULT_SAVE_PATH
var persistence_enabled: bool = true


func _ready() -> void:
	load_progress()


## Marks a chapter as completed, saves and notifies listeners.
## Returns the chapters unlocked by this call.
func complete_chapter(chapter: String) -> Array[String]:
	if not progress.is_valid_chapter(chapter):
		push_warning("GameState: unknown chapter '%s'." % chapter)
		return []

	var newly_unlocked := progress.complete_chapter(chapter)
	save_progress()
	progress_changed.emit()
	return newly_unlocked


func reset_progress() -> void:
	progress.reset()
	save_progress()
	progress_changed.emit()


func load_progress() -> void:
	progress.reset()
	if not persistence_enabled or save_path.is_empty():
		return
	if not FileAccess.file_exists(save_path):
		return

	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		push_warning("GameState: could not read '%s'; starting fresh." % save_path)
		return

	var data: Variant = config.get_value(SAVE_SECTION, SAVE_KEY, {})
	if data is Dictionary:
		progress.from_dict(data)


func save_progress() -> void:
	if not persistence_enabled or save_path.is_empty():
		return

	var config := ConfigFile.new()
	config.set_value(SAVE_SECTION, SAVE_KEY, progress.to_dict())
	var error := config.save(save_path)
	if error != OK:
		push_warning("GameState: could not save '%s' (error %d)." % [save_path, error])
