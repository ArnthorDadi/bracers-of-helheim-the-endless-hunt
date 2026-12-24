class_name MendPulse
extends Node2D
## A green ring that runs out over the ground from a warlock: everyone of his kind inside it is mended.

const TIME := 0.5
const COLOR := Color(0.35, 1.0, 0.5)

var _radius: float
var _age := 0.0


static func create(at: Vector2, radius: float) -> MendPulse:
	var pulse := MendPulse.new()
	pulse.position = Iso.to_screen(at)
	pulse._radius = radius
	pulse.material = Iso.glow()
	pulse.z_index = -1
	return pulse


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var share := clampf(_age / TIME, 0.02, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, _radius * share, Color(COLOR, 0.12 * (1.0 - share)))
	draw_arc(Vector2.ZERO, _radius * share, 0.0, TAU, 48, Color(COLOR, 1.0 - share), 5.0)
