extends Node2D
## A ring that fills up while Escape is held, so a grown-up can see it counting.

const RADIUS := 145.0
const THICKNESS := 14.0
const POINT_COUNT := 64
const EMPTY_COLOR := Color(1.0, 1.0, 1.0, 0.2)
const FILLED_COLOR := Color.WHITE

## From 0, empty and hidden, to 1, full.
var progress := 0.0:
	set(value):
		if is_equal_approx(progress, value):
			return
		progress = value
		queue_redraw()


func _draw() -> void:
	if progress <= 0.0:
		return
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, POINT_COUNT, EMPTY_COLOR, THICKNESS, true)
	var top := -PI / 2.0
	draw_arc(Vector2.ZERO, RADIUS, top, top + TAU * progress,
			POINT_COUNT, FILLED_COLOR, THICKNESS, true)
