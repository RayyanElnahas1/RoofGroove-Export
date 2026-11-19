extends Node

const MUSIC_PATH := "res://music/gameplay_calm.mp3"
const MUSIC_BUS := "Music"
const MUSIC_GAIN_LIMIT := 0.22

var _music_player: AudioStreamPlayer
var _ducked := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_music_bus()
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "CalmMusic"
	_music_player.bus = MUSIC_BUS
	_music_player.volume_db = -24.0
	add_child(_music_player)
	if ResourceLoader.exists(MUSIC_PATH):
		var stream := load(MUSIC_PATH) as AudioStreamMP3
		if stream != null:
			stream.loop = true
			_music_player.stream = stream
	if not GameSettings.changed.is_connected(apply_settings):
		GameSettings.changed.connect(apply_settings)
	apply_settings()


func _ensure_music_bus() -> void:
	var index := AudioServer.get_bus_index(MUSIC_BUS)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, MUSIC_BUS)
		AudioServer.set_bus_send(index, "Master")


func apply_settings() -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		return
	var index := AudioServer.get_bus_index(MUSIC_BUS)
	if index < 0:
		return
	var volume := clampf(float(GameSettings.music_volume), 0.0, MUSIC_GAIN_LIMIT)
	if _ducked:
		volume *= 0.28
	AudioServer.set_bus_mute(index, not GameSettings.music_on or volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	if GameSettings.music_on and volume > 0.001:
		play_music()
	else:
		_music_player.stop()


func play_music() -> void:
	if _music_player != null and _music_player.stream != null and not _music_player.playing and GameSettings.music_on:
		_music_player.play()


func duck(on: bool) -> void:
	_ducked = on
	apply_settings()


# Existing gameplay calls remain harmless: RoofGroove intentionally uses no SFX.
func play_sfx(_sfx_name: String, _pitch: float = 1.0) -> void:
	pass
