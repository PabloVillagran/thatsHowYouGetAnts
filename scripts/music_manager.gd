extends Node

const TRACK_PATH := "res://assets/audio/jungle_lofi.wav"
const CRUNCH_PATH := "res://assets/audio/food_crunch.wav"
const INVADER_STOMP_PATH := "res://assets/audio/invader_stomp.wav"
const CRUNCH_PITCHES: Array[float] = [0.41, 0.455, 0.5, 0.55, 0.61]
const INVADER_STOMP_PITCHES: Array[float] = [0.45, 0.5, 0.55]

var music_player: AudioStreamPlayer
var effects_player: AudioStreamPlayer
var _crunch_stream: AudioStreamWAV
var _invader_stomp_stream: AudioStreamWAV
var _depletion_count: int = 0
var _crunch_pitch_index: int = 0
var _invader_stomp_pitch_index: int = 0
var music_volume_percent: float = 75.0
var effects_volume_percent: float = 50.0


func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load("user://audio_settings.cfg") == OK:
		music_volume_percent = clampf(float(settings.get_value("audio", "music", music_volume_percent)), 0.0, 100.0)
		effects_volume_percent = clampf(float(settings.get_value("audio", "effects", effects_volume_percent)), 0.0, 100.0)

	_crunch_stream = load(CRUNCH_PATH) as AudioStreamWAV
	if _crunch_stream == null:
		push_error("Could not load the food crunch sound.")
	_invader_stomp_stream = load(INVADER_STOMP_PATH) as AudioStreamWAV
	if _invader_stomp_stream == null:
		push_error("Could not load the invader stomp sound.")
	effects_player = AudioStreamPlayer.new()
	effects_player.name = "SoundEffectsPlayer"
	add_child(effects_player)

	var track := load(TRACK_PATH) as AudioStreamWAV
	if track == null:
		push_error("Could not load the jungle lo-fi soundtrack.")
		return
	track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	track.loop_begin = 0
	track.loop_end = int(track.get_length() * track.mix_rate)

	music_player = AudioStreamPlayer.new()
	music_player.name = "JungleLoFiMusic"
	music_player.stream = track
	_apply_volume(music_player, music_volume_percent)
	add_child(music_player)
	music_player.play()


func set_music_volume(percent: float) -> void:
	music_volume_percent = clampf(percent, 0.0, 100.0)
	if is_instance_valid(music_player):
		_apply_volume(music_player, music_volume_percent)
	_save_audio_settings()


func set_effects_volume(percent: float) -> void:
	effects_volume_percent = clampf(percent, 0.0, 100.0)
	_save_audio_settings()


func _apply_volume(player: AudioStreamPlayer, percent: float) -> void:
	player.volume_db = -80.0 if percent <= 0.0 else lerpf(-48.0, 0.0, percent / 100.0)


func _save_audio_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("audio", "music", music_volume_percent)
	settings.set_value("audio", "effects", effects_volume_percent)
	var error := settings.save("user://audio_settings.cfg")
	if error != OK:
		push_warning("Could not save audio settings: %s" % error_string(error))


func play_food_crunch() -> void:
	_depletion_count += 1
	if _depletion_count % 2 != 0 or _crunch_stream == null:
		return
	_play_crunch()


func play_crunch_preview() -> void:
	if _crunch_stream == null:
		return
	_play_crunch()


func _play_crunch() -> void:
	if _play_effect(_crunch_stream, CRUNCH_PITCHES[_crunch_pitch_index]):
		_crunch_pitch_index = (_crunch_pitch_index + 1) % CRUNCH_PITCHES.size()


func play_invader_stomp() -> void:
	if _invader_stomp_stream == null:
		return
	if _play_effect(_invader_stomp_stream, INVADER_STOMP_PITCHES[_invader_stomp_pitch_index]):
		_invader_stomp_pitch_index = (_invader_stomp_pitch_index + 1) % INVADER_STOMP_PITCHES.size()


func _play_effect(stream: AudioStreamWAV, pitch: float) -> bool:
	if not is_instance_valid(effects_player):
		return false
	if effects_player.playing:
		return false
	effects_player.stream = stream
	_apply_volume(effects_player, effects_volume_percent)
	effects_player.pitch_scale = pitch
	effects_player.play()
	return true
