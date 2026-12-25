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
	volume_db = -17.0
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
		var deep_drone := sin(TAU * 43.65 * _clock) * 0.075
		var second_drone := sin(TAU * 55.0 * _clock + 0.4) * 0.035
		var distant_note := sin(TAU * 164.81 * _clock + sin(_clock * 0.11)) * 0.008
		var pulse := 0.72 + 0.28 * sin(TAU * 0.075 * _slow_pulse)
		_filtered_wind = lerpf(_filtered_wind, randf_range(-1.0, 1.0), 0.012)
		var wind := _filtered_wind * 0.012
		var sample := clampf((deep_drone + second_drone + distant_note + wind) * pulse, -0.5, 0.5)
		_playback.push_frame(Vector2(sample, sample))
		_clock += step
