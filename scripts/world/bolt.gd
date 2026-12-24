class_name Bolt
extends Node2D
## Lightning from the hand through every enemy it struck. Seen for a moment, and it changes shape while it lasts.

const DURATION := 0.36
## Seconds between two shapes.
const FLICKER := 0.05
## Length of one crooked piece, and how far it strays from the straight line.
const PIECE := 26.0
const STRAY := 11.0
## How far above the ground it leaves the hand, and meets a body.
const HAND := 44.0
const CHEST := 30.0

var _points: PackedVector2Array = []
var _color: Color
var _age := 0.0
var _rng := RandomNumberGenerator.new()


## `ground_points` starts at the caster.
static func create(ground_points: Array[Vector2], color: Color) -> Bolt:
	var bolt := Bolt.new()
	bolt.material = Iso.glow()
	bolt._color = color
	for i: int in ground_points.size():
		bolt._points.append(Iso.to_screen(ground_points[i]) - Vector2(0, HAND if i == 0 else CHEST))
	return bolt


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var left := 1.0 - clampf(_age / DURATION, 0.0, 1.0)
	# The same shape for a few frames, so it flickers instead of shimmering.
	_rng.seed = int(_age / FLICKER) + 1
	for i: int in range(1, _points.size()):
		var path := _crooked(_points[i - 1], _points[i])
		draw_polyline(path, Color(_color, 0.6 * left), 14.0 * left + 3.0)
		draw_polyline(path, Color(1.0, 1.0, 1.0, left), 4.0)
		draw_circle(_points[i], 10.0 * left + 3.0, Color(_color.lightened(0.5), 0.8 * left))


func _crooked(from: Vector2, to: Vector2) -> PackedVector2Array:
	var path: PackedVector2Array = [from]
	var pieces := maxi(1, roundi(from.distance_to(to) / PIECE))
	var side := (to - from).orthogonal().normalized()
	for i: int in range(1, pieces):
		path.append(from.lerp(to, float(i) / pieces) + side * _rng.randf_range(-STRAY, STRAY))
	path.append(to)
	return path
