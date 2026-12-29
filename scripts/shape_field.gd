extends Node2D
## Shows a picture for every hit and fades it away again.

const SHEET := preload("res://art/shapes.png")
const PICTURE_COUNT := 10
const DRAWN_SIZE := 32.0
const PICTURE_SCALE := 6.0
const PICTURE_SIZE := DRAWN_SIZE * PICTURE_SCALE

const LIFE_SECONDS := 4.0
const FADE_IN_SECONDS := 0.15
const FADE_OUT_SECONDS := 1.0
const LEAVE_SECONDS := 0.2

const MAX_STAYING := 40
const RECENT_SECONDS := 0.5
const PLACE_TRIES := 10


class LiveShape:
	var sprite: Sprite2D
	var age := 0.0
	var leaving := false
	var leaving_seconds := 0.0
	var leaving_strength := 0.0

	func is_gone() -> bool:
		return age >= LIFE_SECONDS or leaving_seconds >= LEAVE_SECONDS

	func strength() -> float:
		if leaving:
			return leaving_strength * maxf(0.0, 1.0 - leaving_seconds / LEAVE_SECONDS)
		var fading_in := age / FADE_IN_SECONDS
		var fading_out := (LIFE_SECONDS - age) / FADE_OUT_SECONDS
		return clampf(minf(fading_in, fading_out), 0.0, 1.0)


var _live_shapes: Array[LiveShape] = []
var _random := RandomNumberGenerator.new()


func set_random(generator: RandomNumberGenerator) -> void:
	_random = generator


func add_shape() -> void:
	_make_room()
	var shape := LiveShape.new()
	shape.sprite = Sprite2D.new()
	shape.sprite.texture = SHEET
	shape.sprite.hframes = PICTURE_COUNT
	shape.sprite.frame = _random.randi_range(0, PICTURE_COUNT - 1)
	shape.sprite.scale = Vector2.ONE * PICTURE_SCALE
	shape.sprite.position = _find_place()
	shape.sprite.modulate.a = 0.0
	add_child(shape.sprite)
	_live_shapes.append(shape)


func advance(seconds: float) -> void:
	var remaining: Array[LiveShape] = []
	for shape in _live_shapes:
		shape.age += seconds
		if shape.leaving:
			shape.leaving_seconds += seconds
		if shape.is_gone():
			shape.sprite.queue_free()
			continue
		shape.sprite.modulate.a = shape.strength()
		remaining.append(shape)
	_live_shapes = remaining


## Every visible shape, oldest first.
func shapes() -> Array[Dictionary]:
	var described: Array[Dictionary] = []
	for shape in _live_shapes:
		described.append({
			"position": shape.sprite.position,
			"size": PICTURE_SIZE,
			"age": shape.age,
			"leaving": shape.leaving,
		})
	return described


func _make_room() -> void:
	var staying := _live_shapes.filter(
			func(shape: LiveShape) -> bool: return not shape.leaving)
	if staying.size() < MAX_STAYING:
		return
	var oldest: LiveShape = staying[0]
	oldest.leaving_strength = oldest.strength()
	oldest.leaving = true


func _find_place() -> Vector2:
	var place := Vector2.ZERO
	for attempt in PLACE_TRIES:
		place = _random_place()
		if _is_clear_of_recent(place):
			break
	return place


func _random_place() -> Vector2:
	var margin := Vector2.ONE * PICTURE_SIZE / 2.0
	var area := get_viewport_rect()
	var first := area.position + margin
	var last := area.end - margin
	return Vector2(
			_random.randf_range(first.x, last.x),
			_random.randf_range(first.y, last.y))


func _is_clear_of_recent(place: Vector2) -> bool:
	for shape in _live_shapes:
		if shape.age > RECENT_SECONDS:
			continue
		if shape.sprite.position.distance_to(place) < PICTURE_SIZE:
			return false
	return true
