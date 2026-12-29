extends Node2D
## Connects the keyboard and mouse to the shapes, the character and the noises.

const InputRules := preload("res://scripts/input_rules.gd")
const Character := preload("res://scripts/character.gd")
const ShapeField := preload("res://scripts/shape_field.gd")
const LeaveRing := preload("res://scripts/leave_ring.gd")
const SoundPlayer := preload("res://scripts/sound_player.gd")

## Called when Escape has been held long enough.
var leave: Callable = _quit

var _rules := InputRules.new()

@onready var _shape_field: ShapeField = $ShapeField
@onready var _character: Character = $Character
@onready var _leave_ring: LeaveRing = $Character/LeaveRing
@onready var _sound_player: SoundPlayer = $SoundPlayer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_perform(_rules.handle_key(
				_key_number(event), event.pressed, event.echo, _is_escape(event)))
	elif event is InputEventMouseButton:
		_perform(_rules.handle_button(event.button_index, event.pressed))
	elif event is InputEventMouseMotion:
		_character.follow(event.position)


func _process(delta: float) -> void:
	_shape_field.advance(delta)
	_character.advance(delta)
	_perform(_rules.advance(delta))
	_leave_ring.progress = _rules.leave_progress()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_perform(InputRules.Action.KEY_HIT)
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_rules.forget_held_keys()


func _perform(action: InputRules.Action) -> void:
	match action:
		InputRules.Action.KEY_HIT:
			_shape_field.add_shape()
			_sound_player.play_key_noise()
		InputRules.Action.CLICK:
			if _character.react() == Character.Reaction.GIGGLE:
				_sound_player.play_giggle()
		InputRules.Action.LEAVE:
			leave.call()


## A number that stays the same for one physical key, with left and right apart.
func _key_number(event: InputEventKey) -> int:
	var code := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	return code * 4 + event.location


func _is_escape(event: InputEventKey) -> bool:
	return event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE


func _quit() -> void:
	get_tree().quit()
