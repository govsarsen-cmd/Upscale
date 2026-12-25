extends AudioStreamPlayer
class_name TeshevleAmbientMusic

var _generator: AudioStreamGenerator
var _playback: AudioStreamGeneratorPlayback
var _clock := 0.0
var _filtered_wind := 0.0
var _slow_pulse := 0.0

func _ready() -> void:
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = 22050.0
	_generator.buffer_length = 1.0
	stream = _generator
	volume_db = -19.0
	autoplay = false
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	var step := 1.0 / _generator.mix_rate
	for _frame in range(frames):
		_slow_pulse += step
		var deep_drone := sin(TAU * 43.65 * _clock) * 0.062
		var second_drone := sin(TAU * 55.0 * _clock + 0.4) * 0.028
		var sub_drone := sin(TAU * 32.7 * _clock + sin(_clock * 0.055) * 0.35) * 0.026
		var hollow_fifth := sin(TAU * 65.41 * _clock + sin(_clock * 0.08) * 0.55) * 0.014
		var distant_note := sin(TAU * 164.81 * _clock + sin(_clock * 0.11)) * 0.006
		var thin_metallic_tone := sin(TAU * 146.83 * _clock + sin(_clock * 0.07) * 0.8) * 0.0035
		var pulse := 0.66 + 0.34 * sin(TAU * 0.062 * _slow_pulse)
		_filtered_wind = lerpf(_filtered_wind, randf_range(-1.0, 1.0), 0.009)
		var wind := _filtered_wind * (0.009 + 0.004 * sin(_clock * 0.17))
		var slow_breath := sin(TAU * 0.035 * _clock) * 0.006
		var music_mix := deep_drone + second_drone + sub_drone + hollow_fifth + distant_note + thin_metallic_tone + slow_breath
		var sample := clampf(music_mix * pulse + wind, -0.42, 0.42)
		_playback.push_frame(Vector2(sample, sample))
		_clock += step
