class_name Hearth
extends Node2D
## The fire in the middle of the hall.

const STONES := 9


static func create(at: Vector2) -> Hearth:
	var hearth := Hearth.new()
	hearth.position = Iso.to_screen(at)
	Paper.copies(hearth, hearth._paint)
	return hearth


func _draw() -> void:
	_paint(self)


## The hearth, on itself or on one of the copies that are its paper edge.
func _paint(on: CanvasItem) -> void:
	on.draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	on.draw_circle(Vector2.ZERO, 44.0, Color(0.09, 0.07, 0.07))
	on.draw_set_transform(Vector2.ZERO)
	for i: int in STONES:
		var at := Vector2.from_angle(TAU * i / STONES) * Vector2(44, 22)
		on.draw_circle(at, 9.0, Color(0.3, 0.34, 0.4))
		on.draw_circle(at - Vector2(1, 3), 6.5, Color(0.44, 0.49, 0.56))
	for log_: Array in [[Vector2(-22, 6), Vector2(20, -6)], [Vector2(-20, -6), Vector2(22, 7)]]:
		on.draw_line(log_[0], log_[1], Color(0.24, 0.14, 0.08), 9.0)
		on.draw_line(log_[0] - Vector2(0, 2), log_[1] - Vector2(0, 2), Color(0.4, 0.25, 0.14), 4.0)
