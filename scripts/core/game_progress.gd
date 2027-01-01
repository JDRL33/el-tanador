class_name GameProgress
extends RefCounted

## Pure progress state for the two chapters of the game.
##
## This class has no dependency on autoloads or the scene tree so it can be
## unit-tested headless. The GameState autoload wraps an instance and persists
## it to disk.

const CHAPTER_BATTLE: String = "battle"
const CHAPTER_PASTURE: String = "pasture"
const CHAPTER_ORDER: Array[String] = [CHAPTER_BATTLE, CHAPTER_PASTURE]

var _unlocked: Dictionary = {}
var _completed: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	_unlocked = {
		CHAPTER_BATTLE: true,
		CHAPTER_PASTURE: false,
	}
	_completed = {
		CHAPTER_BATTLE: false,
		CHAPTER_PASTURE: false,
	}


func is_valid_chapter(chapter: String) -> bool:
	return chapter == CHAPTER_BATTLE or chapter == CHAPTER_PASTURE


func is_unlocked(chapter: String) -> bool:
	return bool(_unlocked.get(chapter, false))


func is_completed(chapter: String) -> bool:
	return bool(_completed.get(chapter, false))


func has_any_progress() -> bool:
	for chapter in CHAPTER_ORDER:
		if is_completed(chapter):
			return true
	return false


## Marks a chapter as completed and unlocks the next one when applicable.
## Returns the list of chapters that were unlocked by this call.
func complete_chapter(chapter: String) -> Array[String]:
	var newly_unlocked: Array[String] = []
	if not is_valid_chapter(chapter):
		return newly_unlocked

	_completed[chapter] = true
	if chapter == CHAPTER_BATTLE and not is_unlocked(CHAPTER_PASTURE):
		_unlocked[CHAPTER_PASTURE] = true
		newly_unlocked.append(CHAPTER_PASTURE)

	return newly_unlocked


func to_dict() -> Dictionary:
	return {
		"unlocked": _unlocked.duplicate(),
		"completed": _completed.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	reset()

	var unlocked_data: Variant = data.get("unlocked", {})
	if unlocked_data is Dictionary:
		for unlocked_key in unlocked_data.keys():
			var unlocked_chapter := str(unlocked_key)
			if is_valid_chapter(unlocked_chapter):
				_unlocked[unlocked_chapter] = bool(unlocked_data[unlocked_key])

	var completed_data: Variant = data.get("completed", {})
	if completed_data is Dictionary:
		for completed_key in completed_data.keys():
			var completed_chapter := str(completed_key)
			if is_valid_chapter(completed_chapter):
				_completed[completed_chapter] = bool(completed_data[completed_key])

	# Invariants: the battle is always available and completed chapters never lock.
	_unlocked[CHAPTER_BATTLE] = true
	for chapter in CHAPTER_ORDER:
		if is_completed(chapter):
			_unlocked[chapter] = true
