extends RefCounted




const PITCH: = {
	"narrator": 0.85, "hero": 1.1, "classic": 0.95, "wizard": 0.75, "pirate": 0.8, 
	"viking": 0.55, "ninja": 1.05, "bunny": 1.6, "fairy": 1.8, "princess": 1.4, "king": 0.65, 
}
const RATE: = {"narrator": 0.95, "ninja": 1.1, "viking": 0.9, "king": 0.9}

const VOICE_DIR: = "res://audio/voice/"

static var _blip: AudioStreamWAV
static var _player: AudioStreamPlayer

static var last_length: = 0.0



static func gender_of(who: String) -> String:
	var skin: = who
	if who == "hero":
		skin = str(Economy.equipped)
	if Economy.SKINS.has(skin) and str(Economy.SKINS[skin].get("group", "")) == "girl":
		return "f"
	return "m"



static func key_for(text: String, gender: String) -> String:
	return text.md5_text().substr(0, 12) + "_" + gender


static func _find_file(who: String, text: String) -> String:
	var g: = gender_of(who)
	for gg in [g, "f" if g == "m" else "m"]:
		var p: = "%s%s/%s.mp3" % [VOICE_DIR, str(Loc.current), key_for(text, gg)]
		if ResourceLoader.exists(p):
			return p
	return ""


static func _play_file(path: String) -> bool:
	var st: = load(path) as AudioStream
	if st == null:
		return false
	if _player == null or not is_instance_valid(_player):
		_player = AudioStreamPlayer.new()
		_player.bus = "SFX"
		_player.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_player)
	_player.stream = st
	_player.play.call_deferred()
	last_length = st.get_length()
	return true


static func pitch_for(who: String) -> float:
	return float(PITCH.get(who, 1.0))



static func speak(who: String, text: String) -> bool:
	stop()
	last_length = 0.0
	if not GameSettings.voice_on or not GameSettings.sfx_on or text.strip_edges() == "":
		return false

	var f: = _find_file(who, text)
	if f != "" and _play_file(f):
		return true

	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return false
	var voices: = _voices_for(str(Loc.current))
	if voices.is_empty():
		return false
	var voice: = voices[0] if who == "narrator" else voices[absi(who.hash()) % voices.size()]
	var vol: = int(clampf(GameSettings.sfx_volume, 0.0, 1.0) * 100.0)
	DisplayServer.tts_speak(text, voice, vol, clampf(pitch_for(who), 0.0, 2.0), float(RATE.get(who, 1.0)), 0, true)
	return true



static func _voices_for(lang: String) -> PackedStringArray:
	if lang == "ar":
		var egy: = PackedStringArray()
		for v in DisplayServer.tts_get_voices():
			var l: = str(v.get("language", "")).replace("-", "_").to_upper()
			if l.begins_with("ARZ") or (l.begins_with("AR") and l.contains("EG")):
				egy.append(str(v.get("id", "")))
		if not egy.is_empty():
			return egy
	return DisplayServer.tts_get_voices_for_language(lang)


static func stop() -> void :
	if _player != null and is_instance_valid(_player):
		_player.stop()
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()



static func blip_stream() -> AudioStreamWAV:
	if _blip != null:
		return _blip
	var rate: = 22050
	var n: = int(rate * 0.07)
	var data: = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t: = float(i) / float(rate)
		var env: = sin(PI * float(i) / float(n))
		var f: = 190.0
		var s: = sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.3 + sin(TAU * f * 3.0 * t) * 0.2
		var v: = int(clampf(s * env * 0.5, -1.0, 1.0) * 30000.0)
		data.encode_s16(i * 2, v)
	var w: = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	_blip = w
	return _blip
