extends SceneTree
## Runs every check without a window. Exits with 0 only if all of them pass.
##
## godot --headless --path . --script tests/run_tests.gd

const InputRules := preload("res://scripts/input_rules.gd")
const ShapeField := preload("res://scripts/shape_field.gd")
const Character := preload("res://scripts/character.gd")
const SoundMaker := preload("res://scripts/sound_maker.gd")
const SoundPlayer := preload("res://scripts/sound_player.gd")
const MainScene := preload("res://main.tscn")

const FRAME := 1.0 / 60.0
const SEED := 7

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	await process_frame
	_check_input_rules()
	_check_shape_field()
	_check_character()
	_check_sound_maker()
	await _check_loudness()
	await _check_main_scene()
	await create_timer(1.0).timeout
	print("%d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(description: String, succeeded: bool) -> void:
	if succeeded:
		_passed += 1
	else:
		_failed += 1
	print("%s  %s" % ["ok  " if succeeded else "FAIL", description])


func _seeded() -> RandomNumberGenerator:
	var generator := RandomNumberGenerator.new()
	generator.seed = SEED
	return generator


#region Input rules

func _check_input_rules() -> void:
	var rules := InputRules.new()
	_check("a key press is a hit",
			rules.handle_key(1, true, false, false) == InputRules.Action.KEY_HIT)
	_check("an automatic repeat is not a hit",
			rules.handle_key(2, true, true, false) == InputRules.Action.NONE)
	_check("a key that is already held is not a hit",
			rules.handle_key(1, true, false, false) == InputRules.Action.NONE)
	_check("a release is not a hit",
			rules.handle_key(1, false, false, false) == InputRules.Action.NONE)
	_check("pressing again after a release is a hit",
			rules.handle_key(1, true, false, false) == InputRules.Action.KEY_HIT)

	rules.forget_held_keys()
	_check("a forgotten key can be hit again",
			rules.handle_key(1, true, false, false) == InputRules.Action.KEY_HIT)

	for button: int in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		_check("mouse button %d is a click" % button,
				rules.handle_button(button, true) == InputRules.Action.CLICK)
	_check("releasing a mouse button is not a click",
			rules.handle_button(MOUSE_BUTTON_LEFT, false) == InputRules.Action.NONE)
	for button: int in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_XBUTTON1]:
		_check("mouse button %d does nothing" % button,
				rules.handle_button(button, true) == InputRules.Action.NONE)

	_check_escape_rules()


func _check_escape_rules() -> void:
	var rules := InputRules.new()
	_check("Escape is a hit like any other key",
			rules.handle_key(9, true, false, true) == InputRules.Action.KEY_HIT)
	_check("holding Escape for 2.9 s does not leave",
			rules.advance(2.9) == InputRules.Action.NONE)
	_check("the count can be shown", is_equal_approx(rules.leave_progress(), 2.9 / 3.0))
	rules.handle_key(3, true, false, false)
	rules.handle_key(3, false, false, false)
	_check("holding Escape for 3 s leaves, even while other keys are hit",
			rules.advance(0.1) == InputRules.Action.LEAVE)

	rules = InputRules.new()
	rules.handle_key(9, true, false, true)
	rules.advance(2.9)
	rules.handle_key(9, false, false, true)
	_check("letting go of Escape empties the ring", is_zero_approx(rules.leave_progress()))
	_check("letting go of Escape stops the count",
			rules.advance(1.0) == InputRules.Action.NONE)
	rules.handle_key(9, true, false, true)
	_check("the count starts again from zero",
			rules.advance(2.9) == InputRules.Action.NONE)
	rules.forget_held_keys()
	_check("losing the window stops the count",
			rules.advance(5.0) == InputRules.Action.NONE)

#endregion

#region Shapes

func _new_shape_field() -> ShapeField:
	var field := ShapeField.new()
	field.set_random(_seeded())
	root.add_child(field)
	return field


func _check_shape_field() -> void:
	var field := _new_shape_field()
	field.add_shape()
	_check("a hit adds one shape", field.shapes().size() == 1)
	field.advance(3.9)
	_check("a shape is still there after 3.9 s", field.shapes().size() == 1)
	field.advance(0.2)
	_check("a shape is gone after 4.1 s", field.shapes().is_empty())
	field.free()

	_check_shape_fading()
	_check_shape_limit()
	_check_shape_places()


func _check_shape_fading() -> void:
	var field := _new_shape_field()
	field.add_shape()
	var picture: Sprite2D = field.get_child(0)
	_check("a shape starts invisible", is_zero_approx(picture.modulate.a))
	var largest_step := 0.0
	var rises_after_falling := false
	var has_fallen := false
	var previous := 0.0
	for frame in int(3.9 / FRAME):
		field.advance(FRAME)
		var step := picture.modulate.a - previous
		largest_step = maxf(largest_step, absf(step))
		has_fallen = has_fallen or step < -0.001
		rises_after_falling = rises_after_falling or (has_fallen and step > 0.001)
		previous = picture.modulate.a
	_check("a shape fades in and out without jumps", largest_step < 0.15)
	_check("a shape never blinks", has_fallen and not rises_after_falling)
	field.free()


func _check_shape_limit() -> void:
	var field := _new_shape_field()
	for hit in ShapeField.MAX_STAYING:
		field.add_shape()
	field.advance(0.5)
	field.add_shape()
	var described := field.shapes()
	_check("the 41st shape makes only the oldest one leave",
			described.size() == 41 and described[0]["leaving"]
			and described.filter(func(shape: Dictionary) -> bool: return shape["leaving"]).size() == 1)
	field.advance(0.1)
	_check("a leaving shape fades instead of vanishing", field.shapes().size() == 41)
	field.advance(0.11)
	_check("a leaving shape is gone after 0.2 s", field.shapes().size() == 40)
	field.free()


func _check_shape_places() -> void:
	var field := _new_shape_field()
	var area := field.get_viewport_rect()
	var all_inside := true
	var all_spaced := true
	for hit in 60:
		field.add_shape()
		var described := field.shapes()
		var newest: Dictionary = described[-1]
		var half_size := Vector2.ONE * float(newest["size"]) / 2.0
		var bounds := Rect2(newest["position"] - half_size, half_size * 2.0)
		all_inside = all_inside and area.encloses(bounds)
		if described.size() > 1:
			var distance: float = newest["position"].distance_to(described[-2]["position"])
			all_spaced = all_spaced and distance >= ShapeField.PICTURE_SIZE
		field.advance(0.3)
	_check("shapes are fully on the screen", all_inside)
	_check("a shape keeps its distance from a recent one", all_spaced)
	field.free()

#endregion

#region Character

func _new_character() -> Character:
	var scene := MainScene.instantiate()
	var character: Character = scene.get_node("Character")
	scene.remove_child(character)
	character.owner = null
	scene.free()
	character.set_random(_seeded())
	root.add_child(character)
	return character


func _check_character() -> void:
	var character := _new_character()
	var area := character.get_viewport_rect()
	_check("the character starts in the middle, visible",
			character.position.is_equal_approx(area.get_center())
			and character.is_visible_in_tree())

	var corners: Array[Vector2] = [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y),
	]
	var arrives := true
	for corner in corners:
		character.follow(corner)
		for frame in int(0.3 / FRAME):
			character.advance(FRAME)
		arrives = arrives and character.position.distance_to(corner) <= 5.0
	_check("the character reaches every corner within 0.3 s", arrives)

	character.follow(area.end + Vector2(500, 500))
	for frame in 60:
		character.advance(FRAME)
	_check("the character stays on the screen",
			area.grow(0.5).has_point(character.position))
	character.free()

	_check_reactions()


func _check_reactions() -> void:
	var character := _new_character()
	var picture: Sprite2D = character.get_node("Picture")
	var longest_run := 0
	var run_length := 0
	var previous := -1
	var poses_match := true
	for click in 200:
		var reaction := character.react()
		run_length = run_length + 1 if reaction == previous else 1
		longest_run = maxi(longest_run, run_length)
		previous = reaction
		var expected_pose := (Character.Pose.JUMPING if reaction == Character.Reaction.JUMP
				else Character.Pose.LAUGHING)
		poses_match = poses_match and picture.frame == expected_pose
	_check("both reactions happen within any four clicks", longest_run <= 3)
	_check("each reaction shows its own picture", poses_match)

	while character.react() != Character.Reaction.JUMP:
		pass
	character.advance(0.25)
	_check("a jump goes up", picture.position.y < -50.0)
	character.advance(1.0)
	_check("the character rests again afterwards",
			picture.frame == Character.Pose.RESTING and picture.position == Vector2.ZERO)
	character.free()

#endregion

#region Noises

func _check_sound_maker() -> void:
	var noises: Dictionary[String, AudioStreamWAV] = {}
	for variant in SoundMaker.POP_PITCHES.size():
		noises["pop %d" % variant] = SoundMaker.make_pop(variant)
	for variant in SoundMaker.BOING_PITCHES.size():
		noises["boing %d" % variant] = SoundMaker.make_boing(variant)
	for variant in SoundMaker.GIGGLE_PITCHES.size():
		noises["giggle %d" % variant] = SoundMaker.make_giggle(variant)
	for noise_name in noises:
		var stream := noises[noise_name]
		var peak := 0
		for offset in range(0, stream.data.size(), 2):
			peak = maxi(peak, absi(stream.data.decode_s16(offset)))
		var peak_db := linear_to_db(peak / 32767.0)
		_check("%s peaks at -20 dB (%.1f)" % [noise_name, peak_db], absf(peak_db + 20.0) <= 1.0)
		_check("%s is at most 0.8 s and silent at both ends" % noise_name,
				stream.get_length() <= 0.8
				and stream.data.decode_s16(0) == 0
				and absi(stream.data.decode_s16(stream.data.size() - 2)) < 30)


func _check_loudness() -> void:
	var player := SoundPlayer.new()
	player.set_random(_seeded())
	root.add_child(player)
	var names: Array[String] = []
	player.noise_started.connect(func(noise_name: String) -> void: names.append(noise_name))

	await _loudest(player, 0.2, 0.0)
	player.play_key_noise()
	var one := await _loudest(player, 0.7, 0.0)
	for hit in 10:
		player.play_key_noise()
	var ten := await _loudest(player, 0.7, 0.0)
	var smashing := await _loudest(player, 5.0, 0.04)
	_check("one noise is heard at its own level (%.1f dB)" % one, absf(one + 20.0) <= 1.5)
	_check("ten noises are louder than one (%.1f dB, %.1f dB)" % [ten, one], ten > one + 1.0)
	_check("ten noises stay under the ceiling", ten <= SoundPlayer.CEILING_DB + 0.5)
	_check("smashing stays under the ceiling (%.1f dB)" % smashing,
			smashing <= SoundPlayer.CEILING_DB + 0.5)

	var repeats := 0
	for index in range(1, names.size()):
		if names[index] == names[index - 1]:
			repeats += 1
	_check("no noise is heard twice running", names.size() > 50 and repeats == 0)
	player.free()


## Loudest sample that leaves the game's bus, optionally hitting keys all the while.
func _loudest(player: SoundPlayer, seconds: float, hit_every: float) -> float:
	var bus := AudioServer.get_bus_index(SoundPlayer.BUS_NAME)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, capture)
	var peak := 0.0
	var started := Time.get_ticks_msec()
	var next_hit := 0.0
	var elapsed := 0.0
	while elapsed < seconds:
		if hit_every > 0.0 and elapsed >= next_hit:
			player.play_key_noise()
			next_hit += hit_every
		await process_frame
		for sample in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, absf(sample.x))
		elapsed = (Time.get_ticks_msec() - started) / 1000.0
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	return linear_to_db(peak)

#endregion

#region The whole game

func _key_event(key: Key, pressed: bool, location := KEY_LOCATION_UNSPECIFIED) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.location = location
	event.pressed = pressed
	return event


func _tap(key: Key) -> void:
	root.push_input(_key_event(key, true))
	root.push_input(_key_event(key, false))


func _click(button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		root.push_input(event)


func _check_main_scene() -> void:
	var game := MainScene.instantiate()
	root.add_child(game)
	var field: ShapeField = game.get_node("ShapeField")
	var character: Character = game.get_node("Character")
	var noises: Array[String] = []
	game.get_node("SoundPlayer").noise_started.connect(
			func(noise_name: String) -> void: noises.append(noise_name))

	for key: Key in [KEY_A, KEY_7, KEY_LEFT, KEY_F5, KEY_CTRL, KEY_SPACE]:
		_tap(key)
	_check("letters, numbers, arrows, function and modifier keys each give a shape and a noise",
			field.shapes().size() == 6 and noises.size() == 6)

	root.push_input(_key_event(KEY_SHIFT, true, KEY_LOCATION_LEFT))
	root.push_input(_key_event(KEY_SHIFT, true, KEY_LOCATION_RIGHT))
	_check("left and right Shift are two keys", field.shapes().size() == 8)
	root.push_input(_key_event(KEY_SHIFT, false, KEY_LOCATION_LEFT))
	root.push_input(_key_event(KEY_SHIFT, false, KEY_LOCATION_RIGHT))

	noises.clear()
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await process_frame
	_check("a close request gives one hit and the game stays open",
			field.shapes().size() == 9 and noises.size() == 1 and is_instance_valid(game))
	_check("the engine does not quit on a close request by itself", not auto_accept_quit)

	await _check_mouse(field, character, noises)
	await _check_leaving(game)
	game.free()


func _check_mouse(field: ShapeField, character: Character, noises: Array[String]) -> void:
	noises.clear()
	var shape_count := field.shapes().size()
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(200, 150)
	root.push_input(motion, true)
	for frame in 60:
		await process_frame
		if character.position.distance_to(motion.position) < 5.0:
			break
	_check("the character follows the mouse without a noise",
			character.position.distance_to(motion.position) < 5.0 and noises.is_empty())

	var picture: Sprite2D = character.get_node("Picture")
	var giggles := 0
	var jumps := 0
	for click in 20:
		_click(MOUSE_BUTTON_LEFT)
		if picture.frame == Character.Pose.LAUGHING:
			giggles += 1
		elif picture.frame == Character.Pose.JUMPING:
			jumps += 1
	_check("every click is a silent jump or a heard giggle",
			jumps > 0 and giggles > 0 and jumps + giggles == 20 and noises.size() == giggles)
	_click(MOUSE_BUTTON_WHEEL_UP)
	_check("clicks and the wheel add no shape", field.shapes().size() <= shape_count)


func _check_leaving(game: Node) -> void:
	var leave_count := [0]
	game.leave = func() -> void: leave_count[0] += 1
	root.push_input(_key_event(KEY_ESCAPE, true))
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	game._process(3.1)
	_check("Escape is forgotten when the window loses focus", leave_count[0] == 0)
	root.push_input(_key_event(KEY_ESCAPE, false))
	var ring: Node2D = game.get_node("Character/LeaveRing")
	_check("the ring is empty while Escape is up", is_zero_approx(ring.progress))
	root.push_input(_key_event(KEY_ESCAPE, true))
	game._process(1.5)
	_check("the ring is half full after 1.5 s", is_equal_approx(ring.progress, 0.5))
	root.push_input(_key_event(KEY_ESCAPE, false))
	game._process(0.0)
	_check("the ring empties when Escape is let go", is_zero_approx(ring.progress))
	root.push_input(_key_event(KEY_ESCAPE, true))
	game._process(3.1)
	_check("holding Escape for 3 s leaves the game", leave_count[0] == 1)
	await process_frame

#endregion
