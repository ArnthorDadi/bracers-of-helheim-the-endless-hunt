class_name Fan
extends Node2D
## A red slice of a circle on the ground that fills up from the one who stands at its point. When it is full, a blade
## sweeps through it.

const STEPS := 16

var _reach: float
var _way: float
var _half: float
var _duration: float
var _age := 0.0


## `half` is how far it opens to each side of `way`, in radians.
static func create(at: Vector2, way: Vector2, reach: float, half: float, duration: float) -> Fan:
	var fan := Fan.new()
	fan.position = Iso.to_screen(at)
	fan._way = way.angle()
	fan._reach = reach
	fan._half = half
	fan._duration = duration
	fan.material = Iso.glow()
	fan.z_index = -1
	return fan


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_colored_polygon(_slice(_reach), Color(0.9, 0.1, 0.1, 0.2))
	var filled := _reach * minf(1.0, _age / _duration)
	# With no area yet it cannot be cut into triangles.
	if filled > 2.0:
		draw_colored_polygon(_slice(filled), Color(0.95, 0.2, 0.1, 0.3))
	var edge := _slice(_reach)
	edge.append(edge[0])
	# A pale cut edge under the red line: red alone is lost on a red floor.
	draw_polyline(edge, Color(Paper.EDGE, 0.9), 8.0)
	draw_polyline(edge, Color(1.0, 0.3, 0.2), 4.0)


func _slice(reach: float) -> PackedVector2Array:
	var points: PackedVector2Array = [Vector2.ZERO]
	for i: int in STEPS + 1:
		points.append(Vector2.from_angle(_way + lerpf(-_half, _half, i / float(STEPS))) * reach)
	return points
