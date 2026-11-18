extends Node




const SFX_FILES: = {
	"jump": "res://sounds/jump.wav", 
	"tap": "res://sounds/tap.wav", 
	"coin": "res://sounds/coin.wav", 
	"hurt": "res://sounds/hurt.wav", 
	"explosion": "res://sounds/explosion.wav", 
	"power_up": "res://sounds/power_up.wav", 
}



const MUSIC_FILES: Array[String] = [
	"res://music/adventure_loop.wav", 
]

const POOL_SIZE: = 8

const MUSIC_BASE_DB: = -10.0
const MUSIC_PITCH: = 0.9
const MUSIC_LOWPASS_HZ: = 1700.0

var _duck_tween: Tween

var _players: Array[AudioStreamPlayer] = []
var _next: = 0
var _music: AudioStreamPlayer
var _streams: Dictionary = {}


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")

	for i in POOL_SIZE:
		var p: = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)

	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = MUSIC_BASE_DB
	_music.pitch_scale = MUSIC_PITCH
	add_child(_music)
	var mi: = AudioServer.get_bus_index("Music")
	if mi != -1 and AudioServer.get_bus_effect_count(mi) == 0:
		var lp: = AudioEffectLowPassFilter.new()
		lp.cutoff_hz = MUSIC_LOWPASS_HZ
		AudioServer.add_bus_effect(mi, lp)
	_music.finished.connect(_on_music_finished)

	GameSettings.changed.connect(apply_settings)
	get_tree().node_added.connect(_on_node_added)
	apply_settings()
	play_music()



func duck(on: bool) -> void :
	if _music == null:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(_music, "volume_db", MUSIC_BASE_DB - (9.0 if on else 0.0), 0.4)


func _ensure_bus(bus_name: String) -> void :
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx: = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func apply_settings() -> void :
	_set_bus("Music", GameSettings.music_on, GameSettings.music_volume)
	_set_bus("SFX", GameSettings.sfx_on, GameSettings.sfx_volume)


func _set_bus(bus_name: String, on: bool, volume: float) -> void :
	var idx: = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, ( not on) or volume <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(volume, 0.0001, 1.0)))


func play_music() -> void :
	if _music == null or _music.playing:
		return
	if _music.stream == null:
		for path in MUSIC_FILES:
			if not ResourceLoader.exists(path):
				continue
			var loaded = load(path)
			if loaded is AudioStream:
				_music.stream = _prepare_music(loaded)
				break
	if _music.stream != null:
		_music.play()


func _prepare_music(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var wav: = stream as AudioStreamWAV
		var bytes_per_frame: = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
		if wav.stereo:
			bytes_per_frame *= 2
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		@warning_ignore("integer_division")
		wav.loop_end = wav.data.size() / bytes_per_frame
	return stream


func _on_music_finished() -> void :
	_music.play()


func play_sfx(sfx_name: String, pitch: float = 1.0) -> void :
	var stream: = _get_stream(sfx_name)
	if stream == null:
		return
	var p: = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.play()


func _get_stream(sfx_name: String) -> AudioStream:
	if _streams.has(sfx_name):
		return _streams[sfx_name]
	if not SFX_FILES.has(sfx_name):
		return null
	var path: String = SFX_FILES[sfx_name]
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path)
	_streams[sfx_name] = stream
	return stream



func _on_node_added(node: Node) -> void :
	if node is BaseButton and not (node as BaseButton).pressed.is_connected(_on_any_button):
		(node as BaseButton).pressed.connect(_on_any_button)


func _on_any_button() -> void :
	play_sfx("tap")
