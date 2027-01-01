extends Node

## Lightweight audio facade: music, ambience, pooled SFX and narration.
## Files are optional; missing audio is simply ignored so tests stay clean.

const SFX_VOICES := 8
const MUSIC_DIR := "res://audio/music/"
const AMBIENT_DIR := "res://audio/ambient/"
const SFX_DIR := "res://audio/sfx/"

var _music_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _narration_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _music_name := ""
var _ambient_name := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = _make_player("Music", -14.0)
	_ambient_player = _make_player("Ambient", -20.0)
	_narration_player = _make_player("Narration", 0.0)
	for i in SFX_VOICES:
		_sfx_players.append(_make_player("Sfx%d" % i, -3.0))


func _make_player(node_name: String, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.volume_db = volume_db
	add_child(player)
	return player


func play_music(track_name: String, loop: bool = true) -> void:
	if _music_name == track_name and _music_player.playing:
		return
	_music_name = track_name
	var stream := _load_loop(MUSIC_DIR + track_name + ".wav", loop)
	if stream == null:
		_music_player.stop()
		return
	_music_player.stream = stream
	_music_player.play()


func stop_music() -> void:
	_music_name = ""
	_music_player.stop()


func play_ambient(track_name: String, loop: bool = true) -> void:
	if _ambient_name == track_name and _ambient_player.playing:
		return
	_ambient_name = track_name
	var stream := _load_loop(AMBIENT_DIR + track_name + ".wav", loop)
	if stream == null:
		_ambient_player.stop()
		return
	_ambient_player.stream = stream
	_ambient_player.play()


func stop_ambient() -> void:
	_ambient_name = ""
	_ambient_player.stop()


func play_sfx(sfx_name: String, volume_offset_db: float = 0.0, pitch: float = 1.0) -> void:
	var path := SFX_DIR + sfx_name + ".wav"
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = -3.0 + volume_offset_db
	player.pitch_scale = pitch
	player.play()


func play_narration(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	_narration_player.stream = stream
	_narration_player.play()


func stop_narration() -> void:
	_narration_player.stop()


func _load_loop(path: String, loop: bool) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var base := load(path) as AudioStream
	if base == null:
		return null
	if base is AudioStreamWAV and loop:
		var wav := (base as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		return wav
	return base
