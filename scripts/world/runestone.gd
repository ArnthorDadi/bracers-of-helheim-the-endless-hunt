class_name Runestone
extends Node2D
## Placeholder obstacle.


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 36.0, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon([Vector2(-26, 2), Vector2(-22, -84), Vector2(-4, -104), Vector2(4, 12)], Color(0.32, 0.37, 0.43))
	draw_colored_polygon([Vector2(4, 12), Vector2(-4, -104), Vector2(20, -88), Vector2(27, 0)], Color(0.21, 0.25, 0.31))
	draw_polyline([Vector2(-12, -20), Vector2(-14, -74), Vector2(-6, -62), Vector2(-13, -50)], Color(0.45, 0.75, 1.0, 0.8), 3.0)
