class_name FireSweep
extends Node2D
## What a blade leaves in the air behind it as it is swept round: fire for a burning sword, frost for his spear. Only looks.

const LIFE := 0.34
## The share of its life in which the blade comes all the way round.
const ROUND := 0.45
const HEIGHT := 24.0
const STEPS := 18
const OUTER := Color(1.0, 0.36, 0.08)
const INNER := Color(1.0, 0.85, 0.45)

var _reach: float
var _way: float
var _half: float
var _age := 0.0
var _outer := OUTER
var _inner := INNER


static func create(at: Vector2, way: Vector2, reach: float, half: float, outer := OUTER, inner := INNER) -> FireSweep:
	var sweep := FireSweep.new()
	sweep.position = Iso.to_screen(at)
	sweep._way = way.angle()
	sweep._reach = reach
	sweep._half = half
	sweep._outer = outer
	sweep._inner = inner
	sweep.material = Iso.glow()
	return sweep


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var share := minf(1.0, _age / LIFE)
	var head := minf(1.0, share / ROUND)
	var tail := smoothstep(0.25, 1.0, share)
	draw_set_transform(Vector2(0, -HEIGHT), 0.0, Iso.SQUASH)
	_ribbon(tail, head, 0.5, 1.0, Color(_outer, 0.75 * (1.0 - share)))
	_ribbon(lerpf(tail, head, 0.35), head, 0.74, 0.96, Color(_inner, 0.9 * (1.0 - share)))


## A curved band from one share of the way round to another: thin where it began, widest at the blade.
func _ribbon(from: float, to: float, near: float, far: float, color: Color) -> void:
	if to - from < 0.03:
		return
	var points: PackedVector2Array = []
	for i: int in STEPS + 1:
		points.append(_at(lerpf(from, to, i / float(STEPS))) * _reach * far)
	for i: int in STEPS:
		var back := 1.0 - i / float(STEPS)
		points.append(_at(lerpf(from, to, back)) * _reach * lerpf(far, near, back))
	draw_colored_polygon(points, color)


func _at(share: float) -> Vector2:
	return Vector2.from_angle(_way + lerpf(-_half, _half, share))
