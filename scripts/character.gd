extends Node2D
## The friendly character that follows the mouse and reacts to clicks.

enum Reaction { JUMP, GIGGLE }
enum Pose { RESTING, JUMPING, LAUGHING }

const PICTURE_SCALE := 6.0
const GLIDE_SPEED := 20.0
const LONGEST_RUN := 3

const JUMP_SECONDS := 0.5
const JUMP_HEIGHT := 80.0
const GIGGLE_SECONDS := 0.8
const GIGGLE_WIGGLES := 4.0
const GIGGLE_ANGLE := 0.15

var _random := RandomNumberGenerator.new()
var _target := Vector2.ZERO
var _reaction := Reaction.JUMP
var _run_length := 0
var _reaction_seconds := INF

@onready var _picture: Sprite2D = $Picture


func _ready() -> void:
	_picture.scale = Vector2.ONE * PICTURE_SCALE
	_target = get_viewport_rect().get_center()
	position = _target


func set_random(generator: RandomNumberGenerator) -> void:
	_random = generator


func follow(point: Vector2) -> void:
	_target = point


func react() -> Reaction:
	var next_reaction := _pick_reaction()
	_run_length = _run_length + 1 if next_reaction == _reaction else 1
	_reaction = next_reaction
	_reaction_seconds = 0.0
	_show_reaction()
	return _reaction


func advance(seconds: float) -> void:
	var area := get_viewport_rect()
	var reachable := _target.clamp(area.position, area.end)
	position = position.lerp(reachable, 1.0 - exp(-GLIDE_SPEED * seconds))
	_reaction_seconds += seconds
	_show_reaction()


func _pick_reaction() -> Reaction:
	if _run_length >= LONGEST_RUN:
		return Reaction.GIGGLE if _reaction == Reaction.JUMP else Reaction.JUMP
	return Reaction.JUMP if _random.randf() < 0.5 else Reaction.GIGGLE


func _show_reaction() -> void:
	_picture.position = Vector2.ZERO
	_picture.rotation = 0.0
	_picture.frame = Pose.RESTING
	if _reaction == Reaction.JUMP and _reaction_seconds < JUMP_SECONDS:
		var progress := _reaction_seconds / JUMP_SECONDS
		_picture.frame = Pose.JUMPING
		_picture.position.y = -sin(PI * progress) * JUMP_HEIGHT
	elif _reaction == Reaction.GIGGLE and _reaction_seconds < GIGGLE_SECONDS:
		var progress := _reaction_seconds / GIGGLE_SECONDS
		_picture.frame = Pose.LAUGHING
		_picture.rotation = sin(TAU * GIGGLE_WIGGLES * progress) * GIGGLE_ANGLE
