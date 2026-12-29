extends RefCounted
## Calculates the game's noises as ready-to-play samples.

const SAMPLE_RATE := 44100
const PEAK_DB := -20.0
const EDGE_SECONDS := 0.004

const POP_PITCHES: Array[float] = [500.0, 620.0, 760.0, 900.0]
const BOING_PITCHES: Array[float] = [180.0, 220.0, 270.0, 330.0]
const GIGGLE_PITCHES: Array[float] = [520.0, 640.0]

const POP_SECONDS := 0.14
const BOING_SECONDS := 0.5
const CHIRP_SECONDS := 0.12
const CHIRP_COUNT := 6


static func make_pop(variant: int) -> AudioStreamWAV:
	var start_pitch := POP_PITCHES[variant]
	var pitch_at := func(time: float) -> float:
		return start_pitch * exp(-9.0 * time)
	var loudness_at := func(time: float) -> float:
		return exp(-22.0 * time)
	return _make_noise(POP_SECONDS, pitch_at, loudness_at)


static func make_boing(variant: int) -> AudioStreamWAV:
	var base_pitch := BOING_PITCHES[variant]
	var pitch_at := func(time: float) -> float:
		var wobble := 0.35 * exp(-3.0 * time) * sin(TAU * 11.0 * time)
		return base_pitch * (1.0 + 0.6 * time + wobble)
	var loudness_at := func(time: float) -> float:
		return exp(-6.0 * time)
	return _make_noise(BOING_SECONDS, pitch_at, loudness_at)


static func make_giggle(variant: int) -> AudioStreamWAV:
	var base_pitch := GIGGLE_PITCHES[variant]
	var pitch_at := func(time: float) -> float:
		var chirp := floorf(time / CHIRP_SECONDS)
		var progress := fmod(time, CHIRP_SECONDS) / CHIRP_SECONDS
		return base_pitch * (1.0 - 0.05 * chirp) * (1.0 + 0.45 * progress)
	var loudness_at := func(time: float) -> float:
		var progress := fmod(time, CHIRP_SECONDS) / CHIRP_SECONDS
		return pow(sin(PI * progress), 1.5)
	return _make_noise(CHIRP_SECONDS * CHIRP_COUNT, pitch_at, loudness_at)


static func _make_noise(
		seconds: float, pitch_at: Callable, loudness_at: Callable) -> AudioStreamWAV:
	var sample_count := int(seconds * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(sample_count)
	var phase := 0.0
	var peak := 0.0
	for index in sample_count:
		var time := float(index) / SAMPLE_RATE
		phase += TAU * float(pitch_at.call(time)) / SAMPLE_RATE
		var tone := sin(phase) + 0.35 * sin(2.0 * phase) + 0.12 * sin(3.0 * phase)
		samples[index] = tone * float(loudness_at.call(time)) * _edge_fade(index, sample_count)
		peak = maxf(peak, absf(samples[index]))
	return _to_stream(samples, db_to_linear(PEAK_DB) / peak)


static func _edge_fade(index: int, sample_count: int) -> float:
	var edge_samples := EDGE_SECONDS * SAMPLE_RATE
	var distance_to_edge := mini(index, sample_count - 1 - index)
	return minf(1.0, distance_to_edge / edge_samples)


static func _to_stream(samples: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for index in samples.size():
		bytes.encode_s16(index * 2, roundi(samples[index] * gain * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = bytes
	return stream
