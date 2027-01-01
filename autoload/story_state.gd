extends Node

## Linear story progress: scene key + stage checkpoint + narrative flags.
## Acts are internal checkpoints; the game menu only offers Continue / New Story.

signal state_changed

const SAVE_VERSION := 1
const DEFAULT_SAVE_PATH := "user://story_save.cfg"
const SCENE_PROLOGUE: StringName = &"prologue"
const SCENE_ACT1: StringName = &"act1"
const ACT1_FINAL_STAGE := 4

var save_path := DEFAULT_SAVE_PATH
var persistence_enabled := true
var has_save := false
var scene_key: StringName = SCENE_PROLOGUE
var stage := 0
var flags: Dictionary = {}


func _ready() -> void:
	load_game()


func reset_memory() -> void:
	has_save = false
	scene_key = SCENE_PROLOGUE
	stage = 0
	flags = {}


func start_new_game() -> void:
	reset_memory()
	has_save = true
	save_game()
	state_changed.emit()


func save_checkpoint(new_scene_key: StringName, new_stage: int, new_flags: Dictionary = {}) -> void:
	scene_key = new_scene_key
	stage = maxi(0, new_stage)
	for key in new_flags.keys():
		flags[String(key)] = new_flags[key]
	has_save = true
	save_game()
	state_changed.emit()


func mark_complete() -> void:
	save_checkpoint(SCENE_ACT1, ACT1_FINAL_STAGE)


func clear_save() -> void:
	reset_memory()
	if persistence_enabled and not save_path.is_empty() and FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	state_changed.emit()


func save_game() -> bool:
	if not persistence_enabled or save_path.is_empty():
		return false
	var config := ConfigFile.new()
	config.set_value("story", "version", SAVE_VERSION)
	config.set_value("story", "scene", String(scene_key))
	config.set_value("story", "stage", stage)
	config.set_value("story", "flags", flags.duplicate(true))
	var error := config.save(save_path)
	if error != OK:
		push_warning("StoryState: no se pudo guardar '%s' (%d)" % [save_path, error])
		return false
	return true


func load_game() -> bool:
	reset_memory()
	if not persistence_enabled or save_path.is_empty() or not FileAccess.file_exists(save_path):
		return false
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return false
	var scene_text := String(config.get_value("story", "scene", ""))
	if scene_text != String(SCENE_PROLOGUE) and scene_text != String(SCENE_ACT1):
		return false
	scene_key = StringName(scene_text)
	stage = clampi(int(config.get_value("story", "stage", 0)), 0, ACT1_FINAL_STAGE)
	var loaded_flags: Variant = config.get_value("story", "flags", {})
	flags = (loaded_flags as Dictionary).duplicate(true) if loaded_flags is Dictionary else {}
	has_save = true
	return true


func set_flag(key: String, value: Variant, persist: bool = true) -> void:
	flags[key] = value
	if persist and has_save:
		save_game()
	state_changed.emit()


func get_flag(key: String, default_value: Variant = false) -> Variant:
	return flags.get(key, default_value)
