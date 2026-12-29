extends Node
## Plays the noises through one bus that never gets louder than a fixed ceiling.

signal noise_started(name: String)

const SoundMaker := preload("res://scripts/sound_maker.gd")
const BUS_NAME := &"Game"
const CEILING_DB := -12.0
const VOICE_COUNT := 48

var _random := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer] = []
var _key_noises: Dictionary[String, AudioStreamWAV] = {}
var _giggles: Dictionary[String, AudioStreamWAV] = {}
var _last_key_noise := ""


func _ready() -> void:
	_create_bus()
	_create_noises()
	for voice_number in VOICE_COUNT:
		var voice := AudioStreamPlayer.new()
		voice.bus = BUS_NAME
		add_child(voice)
		_voices.append(voice)


func set_random(generator: RandomNumberGenerator) -> void:
	_random = generator


func play_key_noise() -> void:
	var choices := _key_noises.keys()
	choices.erase(_last_key_noise)
	var chosen := _pick(choices)
	if _play(chosen, _key_noises[chosen]):
		_last_key_noise = chosen


func play_giggle() -> void:
	var chosen := _pick(_giggles.keys())
	_play(chosen, _giggles[chosen])


func _pick(names: Array) -> String:
	return names[_random.randi_range(0, names.size() - 1)]


func _play(noise_name: String, stream: AudioStreamWAV) -> bool:
	for voice in _voices:
		if voice.playing:
			continue
		voice.stream = stream
		voice.play()
		noise_started.emit(noise_name)
		return true
	return false


func _create_noises() -> void:
	for variant in SoundMaker.POP_PITCHES.size():
		_key_noises["pop %d" % variant] = SoundMaker.make_pop(variant)
	for variant in SoundMaker.BOING_PITCHES.size():
		_key_noises["boing %d" % variant] = SoundMaker.make_boing(variant)
	for variant in SoundMaker.GIGGLE_PITCHES.size():
		_giggles["giggle %d" % variant] = SoundMaker.make_giggle(variant)


func _create_bus() -> void:
	if AudioServer.get_bus_index(BUS_NAME) != -1:
		return
	var bus := AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, BUS_NAME)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = CEILING_DB
	AudioServer.add_bus_effect(bus, limiter)
