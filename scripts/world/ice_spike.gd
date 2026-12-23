class_name IceSpike
extends Node2D
## One spike of a frost burst. Each sorts on its own, so enemies stand between them.

const GROW := 0.07
const STAND := 0.22
const SINK := 0.25
const WAVE := 0.12
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _height: float
var _width: float
var _tip: float
var _age: float


## A wave of spikes that runs from the middle to the edge of the burst.
static func burst(level: Level, at: Vector2, radius: float) -> void:
	var count := clampi(roundi(radius / 8.0), 8, 30)
	var start := _rng.randf() * TAU
	for i: int in count:
		# The golden angle spreads them evenly at any count.
		var share := sqrt((i + 0.5) / count)
		var spot := at + Vector2.from_angle(start + i * 2.4) * radius * lerpf(0.25, 0.97, share)
		if level.map.has_line(at, spot):
			var spike := IceSpike.new()
			spike.position = Iso.to_screen(spot)
			spike.material = Iso.glow()
			spike._height = _rng.randf_range(26.0, 42.0) + 12.0 * share
			spike._width = _rng.randf_range(7.0, 11.0)
			spike._tip = signf(spot.x - at.x) * _rng.randf_range(3.0, 10.0)
			# Below zero while it waits for the wave.
			spike._age = -WAVE * share
			level.add_effect(spike)


func _process(delta: float) -> void:
	_age += delta
	if _age >= GROW + STAND + SINK:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _age <= 0.0:
		return
	var sunk := clampf((_age - GROW - STAND) / SINK, 0.0, 1.0)
	var size := minf(1.0, _age / GROW) * (1.0 - sunk * 0.6)
	var alpha := 0.85 * (1.0 - sunk)
	var tip := Vector2(_tip, -_height) * size
	var front := Vector2(0, _width * 0.5)
	# A lit and a shaded side make it look solid.
	draw_colored_polygon([Vector2(-_width, 0), front, tip], Color(0.85, 1.0, 1.0, alpha))
	draw_colored_polygon([front, Vector2(_width, 0), tip], Color(0.4, 0.72, 0.95, alpha))
