extends Node

const STREAMS: Dictionary = {
	"plant_spawn": preload("res://audio/sfx/plant_spawn.wav"),
	"plant_shoot": preload("res://audio/sfx/plant_shoot.wav"),
	"plant_hit": preload("res://audio/sfx/plant_hit.wav"),
	"plant_death": preload("res://audio/sfx/plant_death.wav"),
	"enemy_spawn": preload("res://audio/sfx/enemy_spawn.wav"),
	"enemy_hit": preload("res://audio/sfx/enemy_hit.wav"),
	"enemy_death": preload("res://audio/sfx/enemy_death.wav"),
	"enemy_attack": preload("res://audio/sfx/enemy_attack.wav"),
	"explosion": preload("res://audio/sfx/explosion.wav"),
	"projectile_impact": preload("res://audio/sfx/projectile_impact.wav"),
	"wave_start": preload("res://audio/sfx/wave_start.wav"),
	"wave_complete": preload("res://audio/sfx/wave_complete.wav"),
}

const WORLD_VOICE_COUNT := 12
const WORLD_UNIT_SIZE := 4.0
const WORLD_MAX_DISTANCE := 40.0

var _ui_player: AudioStreamPlayer
var _world_root: Node3D
var _world_players: Array[AudioStreamPlayer3D] = []
var _world_cursor: int = 0

## Створює глобальний плеєр для UI та пул просторових плеєрів.
func _ready() -> void:
	_ui_player = AudioStreamPlayer.new()
	_ui_player.name = "UiPlayer"
	add_child(_ui_player)

	_world_root = Node3D.new()
	_world_root.name = "WorldPlayers"
	add_child(_world_root)

	for i in WORLD_VOICE_COUNT:
		var player := AudioStreamPlayer3D.new()
		player.name = "WorldPlayer%d" % i
		player.unit_size = WORLD_UNIT_SIZE
		player.max_distance = WORLD_MAX_DISTANCE
		_world_root.add_child(player)
		_world_players.append(player)

## Повертає звук за id або null, якщо його не знайдено.
func get_stream(sound_id: String) -> AudioStream:
	if not STREAMS.has(sound_id):
		printerr("Sfx: звук '", sound_id, "' не знайдено!")
		return null
	return STREAMS[sound_id] as AudioStream

## Відтворює нелокалізований звук (наприклад, старт хвилі).
func play_ui(sound_id: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream := get_stream(sound_id)
	if stream == null or _ui_player == null:
		return

	_ui_player.stream = stream
	_ui_player.pitch_scale = pitch
	_ui_player.volume_db = volume_db
	_ui_player.play()

## Відтворює звук у світовій позиції через вільний просторовий плеєр.
func play_world(sound_id: String, world_position: Vector3, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream := get_stream(sound_id)
	if stream == null or _world_players.is_empty():
		return

	var player := _get_world_player()
	player.stream = stream
	player.global_position = world_position
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()

## Повертає вільний просторовий плеєр або найстаріший за круговим порядком.
func _get_world_player() -> AudioStreamPlayer3D:
	for player in _world_players:
		if not player.playing:
			return player

	var player := _world_players[_world_cursor]
	_world_cursor = (_world_cursor + 1) % _world_players.size()
	return player
