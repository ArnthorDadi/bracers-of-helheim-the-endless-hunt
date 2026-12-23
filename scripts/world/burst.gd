class_name Burst
extends Node2D
## Expanding ring that shows the exact area a skill hits.

const DURATION := 0.32

var _radius: float
var _color: Color
var _age := 0.0


static func create(ground: Vector2, radius: float, color: Color) -> Burst:
	var burst := Burst.new()
	burst.position = Iso.to_screen(ground)
	burst.material = Iso.glow()
	burst._radius = radius
	burst._color = color
	return burst


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress := clampf(_age / DURATION, 0.0, 1.0)
	var size := _radius * minf(1.0, 0.35 + progress * 1.3)
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, size, Color(_color, 0.3 * (1.0 - progress)))
	draw_arc(Vector2.ZERO, size, 0.0, TAU, 48, Color(_color, 1.0 - progress), 5.0)
