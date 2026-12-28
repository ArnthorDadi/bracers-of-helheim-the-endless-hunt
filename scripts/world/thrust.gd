class_name Thrust
extends Node2D
## The air a spear's point cut through: a long thin blade of light that closes behind the point. Only looks.

const LIFE := 0.18
const HEIGHT := 28.0
const WIDE := 7.0
const COLOR := Color(1.0, 0.93, 0.82)

var _to := Vector2.ZERO
var _color := COLOR
var _wide := WIDE
var _age := 0.0


static func create(from: Vector2, to: Vector2, color := COLOR, wide := WIDE) -> Thrust:
	var thrust := Thrust.new()
	thrust.position = Iso.to_screen(from)
	thrust._color = color
	thrust._wide = wide
	thrust._to = Iso.to_screen(to - from)
	thrust.material = Iso.glow()
	return thrust


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var share := minf(1.0, _age / LIFE)
	var side := _to.normalized().orthogonal() * _wide * (1.0 - share)
	var lift := Vector2(0, -HEIGHT)
	var tail := _to * share * share
	var middle := tail.lerp(_to, 0.75)
	if side.length() > 0.3 and tail.distance_to(_to) > 2.0:
		draw_colored_polygon([tail + lift, middle + side + lift, _to + lift, middle - side + lift], Color(_color, 0.95 * (1.0 - share)))
