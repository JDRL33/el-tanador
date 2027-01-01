class_name CinematicDirector
extends Node3D

## Minimal in-engine cinematic player: a sequence of camera shots plus a
## subtitle/narration track, both skippable with the HUD hold-to-skip button.

signal finished(skipped: bool)

var _camera: Camera3D
var _hud
var _playing := false
var _allow_skip := true
var _shots: Array = []
var _lines: Array = []
var _line_durations: Array[float] = []
var _shots_total := 0.0
var _time := 0.0
var _line_index := -1
var _line_time := 0.0


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.name = "CinematicCamera"
	_camera.top_level = true
	_camera.fov = 50.0
	_camera.near = 0.05
	_camera.far = 260.0
	_camera.current = false
	add_child(_camera)


func is_playing() -> bool:
	return _playing


func play(shots: Array, lines: Array, hud, allow_skip: bool = true) -> void:
	_hud = hud
	_allow_skip = allow_skip
	_shots = shots.duplicate(true)
	_lines = lines.duplicate(true)
	_shots_total = 0.0
	_lines_total_reset()
	for shot in _shots:
		_shots_total += maxf(float(shot.get("duration", 2.0)), 0.05)
	for line in _lines:
		var duration := maxf(float(line.get("duration", 3.0)), 0.3)
		_line_durations.append(duration)
	_time = 0.0
	_line_index = -1
	_line_time = 0.0
	_playing = true

	if _hud != null:
		_hud.begin_cinematic(_allow_skip)
		if not _hud.skip_pressed.is_connected(skip):
			_hud.skip_pressed.connect(skip)
	_camera.current = true
	if not _shots.is_empty():
		_apply_shot(0.0)
	if not _lines.is_empty():
		_start_line(0)


func _lines_total_reset() -> void:
	_line_durations.clear()


func skip() -> void:
	if _playing and _allow_skip:
		_finish(true)


func _process(delta: float) -> void:
	if not _playing:
		return
	_time += delta

	if not _shots.is_empty():
		_apply_shot(_time)

	if _line_index >= 0:
		_line_time -= delta
		if _line_time <= 0.0:
			_line_index += 1
			if _line_index < _lines.size():
				_start_line(_line_index)
			else:
				_line_index = -1
				if _hud != null:
					_hud.set_subtitle("")
				Audio.stop_narration()

	var shots_done := _time >= _shots_total
	var lines_done := _line_index < 0
	if shots_done and lines_done:
		_finish(false)


func _start_line(index: int) -> void:
	_line_index = index
	_line_time = _line_durations[index]
	var line: Dictionary = _lines[index]
	if _hud != null:
		_hud.set_subtitle(String(line.get("text", "")))
	var audio_path := String(line.get("audio", ""))
	if audio_path != "" and ResourceLoader.exists(audio_path):
		Audio.play_narration(audio_path)
	else:
		Audio.stop_narration()


func _finish(skipped: bool) -> void:
	if not _playing:
		return
	_playing = false
	if _hud != null:
		_hud.set_subtitle("")
		if _hud.skip_pressed.is_connected(skip):
			_hud.skip_pressed.disconnect(skip)
		_hud.end_cinematic()
	Audio.stop_narration()
	_camera.current = false
	finished.emit(skipped)


func _apply_shot(t: float) -> void:
	var elapsed := 0.0
	for i in _shots.size():
		var shot: Dictionary = _shots[i]
		var duration := maxf(float(shot.get("duration", 2.0)), 0.05)
		if t <= elapsed + duration or i == _shots.size() - 1:
			var p := clampf((t - elapsed) / duration, 0.0, 1.0)
			var e := p * p * (3.0 - 2.0 * p)
			var from_pos: Vector3 = shot.get("from", Vector3.ZERO)
			var to_pos: Vector3 = shot.get("to", from_pos)
			var look_from: Vector3 = shot.get("look_from", Vector3.ZERO)
			var look_to: Vector3 = shot.get("look_to", look_from)
			var pos := from_pos.lerp(to_pos, e)
			pos.y = maxf(pos.y, 0.25)
			_camera.global_position = pos
			var look_at_point := look_from.lerp(look_to, e)
			if pos.distance_to(look_at_point) > 0.05:
				_camera.look_at(look_at_point, Vector3.UP)
			_camera.fov = lerpf(float(shot.get("fov_from", 50.0)), float(shot.get("fov_to", 50.0)), e)
			return
		elapsed += duration
