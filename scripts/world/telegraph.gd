class_name Telegraph
extends Node2D
## Red circle that fills up. When it is full, the attack lands.

var _radius: float
var _duration: float
var _age := 0.0


static func create(ground: Vector2, radius: float, duration: float) -> Telegraph:
	var telegraph := Telegraph.new()
	telegraph.position = Iso.to_screen(ground)
	telegraph._radius = radius
	telegraph._duration = duration
	telegraph.material = Iso.glow()
	telegraph.z_index = -1
	return telegraph


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, _radius, Color(0.9, 0.1, 0.1, 0.2))
	draw_circle(Vector2.ZERO, _radius * minf(1.0, _age / _duration), Color(0.95, 0.2, 0.1, 0.3))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, Color(1.0, 0.3, 0.2), 4.0)
