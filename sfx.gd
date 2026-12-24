class_name Sfx
extends Node
## Every sound here is synthesised at runtime, so the project ships no audio files.

const RATE := 22050

var _engine: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _chime: AudioStreamPlayer
var _thud: AudioStreamPlayer3D

func _ready() -> void:
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = _engine_loop()
	_engine.unit_size = 14.0
	_engine.max_db = 0.0
	_engine.volume_db = -16.0
	add_child(_engine)

	_horn = AudioStreamPlayer3D.new()
	_horn.stream = _tone_loop(330.0, 0.4, 0.55)
	_horn.unit_size = 16.0
	_horn.volume_db = -12.0
	add_child(_horn)

	_thud = AudioStreamPlayer3D.new()
	_thud.stream = _noise_burst(0.12)
	_thud.unit_size = 6.0
	_thud.volume_db = -14.0
	add_child(_thud)

	_chime = AudioStreamPlayer.new()
	_chime.stream = _chime_notes()
	_chime.volume_db = -8.0
	add_child(_chime)

func attach_engine(node: Node3D) -> void:
	if _engine.get_parent() != node:
		_engine.get_parent().remove_child(_engine)
		node.add_child(_engine)

func set_engine(active: bool, rpm_ratio: float) -> void:
	if active:
		if not _engine.playing:
			_engine.play()
		_engine.pitch_scale = clampf(0.62 + rpm_ratio * 1.35, 0.6, 2.1)
		_engine.volume_db = lerpf(-24.0, -11.0, clampf(rpm_ratio * 2.0, 0.0, 1.0))
	else:
		if _engine.playing:
			_engine.stop()

func play_horn(at: Vector3) -> void:
	_horn.global_position = at
	_horn.play()

func play_thud(at: Vector3, strength: float) -> void:
	_thud.global_position = at
	_thud.volume_db = lerpf(-26.0, -8.0, clampf(strength, 0.0, 1.0))
	_thud.play()

func play_pop(at: Vector3) -> void:
	if _thud == null:
		return
	_thud.global_position = at
	_thud.volume_db = -10.0
	_thud.pitch_scale = 1.9
	_thud.play()

func play_chime() -> void:
	_chime.play()

func _engine_loop() -> AudioStreamWAV:
	var n := int(RATE * 0.5)
	var data := PackedByteArray()
	data.resize(n * 2)
	var f0 := 56.0
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * f0 * t) * 0.5
		s += sin(TAU * f0 * 2.0 * t) * 0.26
		s += sin(TAU * f0 * 3.0 * t) * 0.13
		s += sin(TAU * f0 * 4.5 * t) * 0.07
		s *= 0.72 + 0.28 * sin(TAU * 8.0 * t)
		data.encode_s16(i * 2, int(clampf(s * 0.42, -1.0, 1.0) * 32767.0))
	return _wav(data, n, AudioStreamWAV.LOOP_FORWARD)

func _tone_loop(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t * 40.0) * minf(1.0, (dur - t) * 20.0)
		var s := sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 2.0 * t) * 0.25
		data.encode_s16(i * 2, int(clampf(s * amp * env, -1.0, 1.0) * 32767.0))
	return _wav(data, n, AudioStreamWAV.LOOP_DISABLED)

func _noise_burst(dur: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := pow(1.0 - t / dur, 3.0)
		var white := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, white, 0.25)
		data.encode_s16(i * 2, int(clampf(prev * env * 0.9, -1.0, 1.0) * 32767.0))
	return _wav(data, n, AudioStreamWAV.LOOP_DISABLED)

func _chime_notes() -> AudioStreamWAV:
	var dur := 0.55
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		var f1 := 660.0
		var f2 := 990.0
		if t > 0.13:
			s += sin(TAU * f2 * (t - 0.13)) * 0.4 * exp(-(t - 0.13) * 6.0)
		s += sin(TAU * f1 * t) * 0.5 * exp(-t * 5.0)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	return _wav(data, n, AudioStreamWAV.LOOP_DISABLED)

func _wav(data: PackedByteArray, frames: int, loop_mode: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = loop_mode
	if loop_mode == AudioStreamWAV.LOOP_FORWARD:
		w.loop_begin = 0
		w.loop_end = frames
	return w
