class_name LandingRing
extends Node2D
## A red ring on the ground that fills from its middle. When it is full, something comes down in it.

var _radius: float
var _duration: float
var _age := 0.0


static func create(at: Vector2, radius: float, duration: float) -> LandingRing:
	var ring := LandingRing.new()
	ring.position = Iso.to_screen(at)
	ring._radius = radius
	ring._duration = duration
	ring.material = Iso.glow()
	ring.z_index = -1
	return ring


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, _radius, Color(0.9, 0.1, 0.1, 0.2))
	draw_circle(Vector2.ZERO, _radius * clampf(_age / _duration, 0.02, 1.0), Color(0.95, 0.2, 0.1, 0.3))
	# A pale cut edge under the red line: red alone is lost on a red floor.
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 40, Color(Paper.EDGE, 0.9), 8.0)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 40, Color(1.0, 0.3, 0.2), 4.0)
