class_name Howl
extends Node2D
## A draugr has seen the player and calls the others: a ring on the floor and a mark over his head.

const LIFE := 0.7
const REACH := 230.0
const COLOR := Color(1.0, 0.4, 0.3)

var _height: float
var _age := 0.0


static func create(ground: Vector2, height: float) -> Howl:
	var howl := Howl.new()
	howl.position = Iso.to_screen(ground)
	howl._height = height
	howl.material = Iso.glow()
	howl.z_index = 1
	return howl


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress := minf(1.0, _age / LIFE)
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_arc(Vector2.ZERO, REACH * sqrt(progress), 0.0, TAU, 48, Color(COLOR, 0.7 * (1.0 - progress)), 3.0)
	# Pops up, then fades.
	var pop := minf(1.0, _age / 0.1)
	draw_set_transform(Vector2(0, -_height - 14.0 * pop), 0.0, Vector2.ONE * (1.5 - 0.5 * pop))
	var color := Color(COLOR.lightened(0.3), minf(1.0, 3.0 * (1.0 - progress)))
	draw_rect(Rect2(-3, -18, 6, 12), color)
	draw_rect(Rect2(-3, -3, 6, 5), color)
