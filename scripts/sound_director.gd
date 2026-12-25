extends Node

const SAMPLE_RATE: int = 22050

var _clips: Dictionary = {}
var _rustle_timer: float = 6.0
var _music_duck_tween: Tween

func _ready() -> void:
	add_to_group("sound_director")
	_clips["stepan_scream"] = _make_clip("stepan_scream", 1.18)
	_clips["fiona_scream"] = _make_clip("fiona_scream", 0.92)
	_clips["rustle"] = _make_clip("rustle", 1.05)
	_clips["heavy_step"] = _make_clip("heavy_step", 0.24)
	_clips["light_step"] = _make_clip("light_step", 0.19)

func tick_ambience(delta: float, focus: Node3D, enabled: bool) -> void:
	if not enabled or focus == null or not is_instance_valid(focus):
		return
	_rustle_timer -= delta
	if _rustle_timer > 0.0:
		return
	_rustle_timer = randf_range(8.0, 15.0) if GameState.chapter == 1 else randf_range(11.0, 19.0)
	var angle := randf_range(0.0, TAU)
	var distance := randf_range(3.8, 8.5)
	var offset := Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
	play_rustle(focus.global_position + offset)

func play_stepan_screamer(position: Vector3) -> void:
	_duck_music_for_scare()
	_play_3d("stepan_scream", position, -1.5, 52.0, randf_range(0.96, 1.04), 12.0)

func play_fiona_screamer(position: Vector3) -> void:
	_duck_music_for_scare()
	_play_3d("fiona_scream", position, -2.0, 48.0, randf_range(0.97, 1.03), 12.0)

func _duck_music_for_scare() -> void:
	var music := get_parent().get_node_or_null("OriginalAmbientDrone") as AudioStreamPlayer
	if music == null:
		return
	if _music_duck_tween != null and _music_duck_tween.is_running():
		_music_duck_tween.kill()
	_music_duck_tween = create_tween()
	_music_duck_tween.tween_property(music, "volume_db", -29.0, 0.08)
	_music_duck_tween.tween_interval(0.55)
	_music_duck_tween.tween_property(music, "volume_db", -19.0, 1.15)

func play_rustle(position: Vector3, intensity: float = 1.0) -> void:
	_play_3d("rustle", position, -15.0 + (1.0 - clampf(intensity, 0.0, 1.0)) * 5.0, 18.0, randf_range(0.88, 1.12))

func play_footstep(position: Vector3, heavy: bool = true) -> void:
	_play_3d("heavy_step" if heavy else "light_step", position, -10.0 if heavy else -13.0, 22.0, randf_range(0.94, 1.06))

func _play_3d(clip_name: String, position: Vector3, volume: float, distance: float, pitch: float, unit_size: float = 5.0) -> void:
	var clip := _clips.get(clip_name) as AudioStreamWAV
	if clip == null:
		return
	var speaker := AudioStreamPlayer3D.new()
	speaker.name = "OneShot_" + clip_name
	speaker.stream = clip
	speaker.volume_db = volume
	speaker.pitch_scale = pitch
	speaker.max_distance = distance
	speaker.unit_size = unit_size
	speaker.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(speaker)
	speaker.global_position = position
	speaker.finished.connect(speaker.queue_free)
	speaker.play()

func _make_clip(kind: String, duration: float) -> AudioStreamWAV:
	var frame_count := int(SAMPLE_RATE * duration)
	var samples := PackedByteArray()
	samples.resize(frame_count * 2)
	var phase := 0.0
	var filtered_noise := 0.0

	for frame_index in range(frame_count):
		var time := float(frame_index) / float(SAMPLE_RATE)
		var progress := time / duration
		var noise := randf_range(-1.0, 1.0)
		filtered_noise = lerpf(filtered_noise, noise, 0.075)
		var sample := 0.0

		match kind:
			"stepan_scream":
				var stepan_attack := clampf(time / 0.045, 0.0, 1.0)
				var stepan_release := clampf((duration - time) / 0.32, 0.0, 1.0)
				var stepan_envelope := stepan_attack * stepan_release * (0.82 + 0.18 * sin(progress * PI))
				var stepan_frequency := 118.0 + 365.0 * sin(progress * PI * 0.82) + 32.0 * sin(time * 17.0)
				phase += TAU * stepan_frequency / float(SAMPLE_RATE)
				var throat := sin(phase) + sin(phase * 2.03) * 0.42 + sin(phase * 3.91) * 0.18
				var rasp := (noise - filtered_noise * 0.45) * 0.58 + filtered_noise * 0.48
				sample = tanh((throat * 0.62 + rasp) * 2.0) * stepan_envelope * 0.78
			"fiona_scream":
				var fiona_attack := clampf(time / 0.025, 0.0, 1.0)
				var fiona_release := clampf((duration - time) / 0.24, 0.0, 1.0)
				var fiona_envelope := fiona_attack * fiona_release
				var sweep := sin(progress * PI * 1.15)
				var fiona_frequency := 470.0 + 520.0 * sweep + 34.0 * sin(time * 48.0)
				phase += TAU * fiona_frequency / float(SAMPLE_RATE)
				var metallic_tone := sin(phase) * 0.64 + sin(phase * 2.71) * 0.22 + sin(phase * 4.07) * 0.1
				var air := (noise - filtered_noise) * 0.42
				sample = tanh((metallic_tone + air) * 1.8) * fiona_envelope * 0.7
			"rustle":
				var tail := exp(-time * 2.6)
				var swish := pow(maxf(0.0, sin(time * TAU * 2.7 + 0.4)), 2.0)
				var crackle := pow(maxf(0.0, sin(time * TAU * 7.3)), 5.0)
				var leaf_noise := (noise - filtered_noise * 0.52) * 0.72 + filtered_noise * 0.28
				sample = leaf_noise * tail * (0.1 + swish * 0.72 + crackle * 0.24) * 0.72
			"heavy_step":
				var heavy_envelope := exp(-time * 17.0) * (1.0 - progress * 0.35)
				phase += TAU * (68.0 - 23.0 * progress) / float(SAMPLE_RATE)
				sample = (sin(phase) * 0.7 + filtered_noise * 0.7 + noise * 0.12) * heavy_envelope * 0.68
			"light_step":
				var light_envelope := exp(-time * 23.0) * (1.0 - progress * 0.25)
				phase += TAU * (112.0 - 34.0 * progress) / float(SAMPLE_RATE)
				sample = (sin(phase) * 0.48 + filtered_noise * 0.55 + noise * 0.16) * light_envelope * 0.52
			_:
				sample = 0.0

		samples.encode_s16(frame_index * 2, int(round(clampf(sample, -1.0, 1.0) * 32767.0)))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream
