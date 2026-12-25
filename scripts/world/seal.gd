class_name Seal
extends Node2D
## Bars of light across a gate of the boss's arena, from when the hunter steps in until the boss falls.
## They hold only him: the dead walk through.

const TALL := 96.0
const RISE := 0.35
const FADE := 0.6
const COLOR := Color(1.0, 0.42, 0.3)

var ground: Vector2
var _age := 0.0
var _opening := -1.0


static func create(at: Vector2) -> Seal:
	var seal := Seal.new()
	seal.ground = at
	seal.position = Iso.to_screen(at)
	seal.material = Iso.glow()
	return seal


## The boss fell: the bars fade and are gone.
func open() -> void:
	if _opening < 0.0:
		_opening = FADE


func _process(delta: float) -> void:
	_age += delta
	if _opening >= 0.0:
		_opening -= delta
		if _opening <= 0.0:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var up := minf(1.0, _age / RISE)
	var left := 1.0 if _opening < 0.0 else _opening / FADE
	var flicker := 0.85 + 0.15 * sin(_age * 7.0 + position.x * 0.05)
	for x: float in [-26.0, -9.0, 9.0, 26.0]:
		var foot := Vector2(x, absf(x) * 0.12)
		var top := foot - Vector2(0.0, TALL * up)
		draw_line(foot, top, Color(COLOR, 0.22 * left * flicker), 12.0)
		draw_line(foot, top, Color(COLOR.lerp(Color.WHITE, 0.55), 0.8 * left * flicker), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 40.0, Color(COLOR, 0.12 * left * up))
