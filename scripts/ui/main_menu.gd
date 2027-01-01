extends Control

## Main menu: chapter select and access to the web/APK preview builds.

@onready var _battle_button: Button = %BattleButton
@onready var _pasture_button: Button = %PastureButton
@onready var _reset_button: Button = %ResetButton


func _ready() -> void:
	theme = UiTheme.get_theme()

	_battle_button.pressed.connect(_on_battle_pressed)
	_pasture_button.pressed.connect(_on_pasture_pressed)
	_reset_button.pressed.connect(_on_reset_pressed)
	GameState.progress_changed.connect(_on_progress_changed)

	_refresh()
	_focus_default.call_deferred()


func _notification(what: int) -> void:
	# On Android, pressing Back on the main menu leaves the game.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _on_progress_changed() -> void:
	_refresh()


func _refresh() -> void:
	var pasture_unlocked := GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE)
	var battle_completed := GameState.progress.is_completed(GameProgress.CHAPTER_BATTLE)

	_battle_button.text = "El Valle de Ela  ·  Repetir" if battle_completed else "El Valle de Ela  ·  Jugar"

	_pasture_button.disabled = not pasture_unlocked
	if pasture_unlocked:
		_pasture_button.text = "La Pradera  ·  Jugar"
		_pasture_button.tooltip_text = "Capítulo II: vuelve a cuidar el rebaño."
	else:
		_pasture_button.text = "La Pradera  ·  Bloqueado"
		_pasture_button.tooltip_text = "Vence a Goliat para desbloquear este capítulo."

	_reset_button.visible = GameState.progress.has_any_progress()


func _focus_default() -> void:
	if not is_inside_tree():
		return
	var target: Button = _battle_button
	if GameState.progress.is_unlocked(GameProgress.CHAPTER_PASTURE):
		target = _pasture_button
	if is_instance_valid(target) and not target.disabled:
		target.grab_focus()


func _on_battle_pressed() -> void:
	SceneRouter.start_chapter(GameProgress.CHAPTER_BATTLE)


func _on_pasture_pressed() -> void:
	if _pasture_button.disabled:
		return
	SceneRouter.start_chapter(GameProgress.CHAPTER_PASTURE)


func _on_reset_pressed() -> void:
	GameState.reset_progress()
	_refresh()
	_focus_default.call_deferred()
