extends Node

const TRACK_PATH := "res://audio/music/game_theme.ogg"
const TARGET_VOLUME_DB := -10.0
const FADE_IN_SECONDS := 3.0

var _player: AudioStreamPlayer

## Запускає безшовну фонову музику, яка переживає перезавантаження сцен.
func _ready() -> void:
	var track := load(TRACK_PATH) as AudioStream
	if track == null:
		push_warning("Music: не вдалося завантажити трек %s" % TRACK_PATH)
		return

	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.stream = track
	_player.volume_db = -32.0
	add_child(_player)

	var ogg := track as AudioStreamOggVorbis
	if ogg:
		ogg.loop = true

	_player.play()
	var tween := create_tween()
	tween.tween_property(_player, "volume_db", TARGET_VOLUME_DB, FADE_IN_SECONDS)

## Повертає поточний музичний плеєр для тестів або зовнішнього керування.
func get_player() -> AudioStreamPlayer:
	return _player
