extends RefCounted
## Turns raw key and mouse-button events into the few things the game reacts to.

enum Action { NONE, KEY_HIT, CLICK, LEAVE }

const LEAVE_HOLD_SECONDS := 3.0
const CLICK_BUTTONS: Array[int] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_RIGHT,
	MOUSE_BUTTON_MIDDLE,
]

var _held_keys: Dictionary[int, bool] = {}
var _escape_held := false
var _escape_seconds := 0.0


func handle_key(key: int, pressed: bool, is_repeat: bool, is_escape: bool) -> Action:
	if not pressed:
		_held_keys.erase(key)
		if is_escape:
			_reset_escape()
		return Action.NONE
	if is_repeat or _held_keys.has(key):
		return Action.NONE
	_held_keys[key] = true
	if is_escape:
		_escape_held = true
		_escape_seconds = 0.0
	return Action.KEY_HIT


func handle_button(button: int, pressed: bool) -> Action:
	if pressed and button in CLICK_BUTTONS:
		return Action.CLICK
	return Action.NONE


## Moves the Escape count forward. Returns LEAVE once it has been held long enough.
func advance(seconds: float) -> Action:
	if not _escape_held:
		return Action.NONE
	_escape_seconds += seconds
	if _escape_seconds < LEAVE_HOLD_SECONDS:
		return Action.NONE
	_reset_escape()
	return Action.LEAVE


## How far the Escape count has come, from 0 to 1.
func leave_progress() -> float:
	return _escape_seconds / LEAVE_HOLD_SECONDS


func forget_held_keys() -> void:
	_held_keys.clear()
	_reset_escape()


func _reset_escape() -> void:
	_escape_held = false
	_escape_seconds = 0.0
