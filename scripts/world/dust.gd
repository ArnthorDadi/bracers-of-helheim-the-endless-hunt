class_name Dust
extends Node2D
## A puff kicked up from the floor. It drifts, grows and thins out.

const LIFE := 0.5
const COLOR := Color(0.62, 0.66, 0.72)
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _spots: PackedVector2Array = []
var _drifts: PackedVector2Array = []
var _sizes: PackedFloat32Array = []
var _age := 0.0
## What it is a puff of: dust, or what he kicks up from mud or water.
var color := COLOR


## `push` is the ground speed the puff starts with.
static func create(at: Vector2, count: int, push: Vector2) -> Dust:
	var dust := Dust.new()
	dust.position = Iso.to_screen(at)
	for i: int in count:
		dust._spots.append(Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 7.0))
		dust._drifts.append(push * _rng.randf_range(0.4, 1.0) + Vector2.from_angle(_rng.randf() * TAU) * 22.0)
		dust._sizes.append(_rng.randf_range(4.0, 8.0))
	return dust


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress := minf(1.0, _age / LIFE)
	# Fast at first, then it hangs in the air.
	var travelled := (1.0 - (1.0 - progress) * (1.0 - progress)) * LIFE * 0.5
	for i: int in _spots.size():
		var at := Iso.to_screen(_spots[i] + _drifts[i] * travelled) - Vector2(0, 3.0 + progress * 9.0)
		draw_circle(at, _sizes[i] * (0.7 + progress), Color(color, 0.5 * (1.0 - progress)))
