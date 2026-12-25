class_name Lane
extends Node2D
## A red strip on the ground that fills up along its length. When it is full, something flies
## down it.

var _to: Vector2
var _radius: float
var _duration: float
var _age := 0.0


static func create(from: Vector2, to: Vector2, radius: float, duration: float) -> Lane:
	var lane := Lane.new()
	lane.position = Iso.to_screen(from)
	lane._to = to - from
	lane._radius = radius
	lane._duration = duration
	lane.material = Iso.glow()
	lane.z_index = -1
	return lane


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	_fill(_outline(1.0), Color(0.9, 0.1, 0.1, 0.2))
	_fill(_outline(minf(1.0, _age / _duration)), Color(0.95, 0.2, 0.1, 0.3))
	var edge := _outline(1.0)
	edge.append(edge[0])
	# A pale cut edge under the red line: red alone is lost on a red floor.
	draw_polyline(edge, Color(Paper.EDGE, 0.9), 8.0)
	draw_polyline(edge, Color(1.0, 0.3, 0.2), 4.0)


## A strip with no area (before any time has passed, or from a thrower standing on its mark) cannot be
## cut into triangles, and the engine says so each frame: it is left undrawn.
func _fill(points: PackedVector2Array, color: Color) -> void:
	if not Geometry2D.triangulate_polygon(points).is_empty():
		draw_colored_polygon(points, color)


## A strip with round ends, on the ground, for this share of the way.
func _outline(share: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var turn := _to.angle()
	for i: int in 13:
		points.append(_to * share + Vector2.from_angle(turn - PI / 2.0 + PI * i / 12.0) * _radius)
	for i: int in 13:
		points.append(Vector2.from_angle(turn + PI / 2.0 + PI * i / 12.0) * _radius)
	return points
