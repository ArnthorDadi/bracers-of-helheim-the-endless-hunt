class_name Roar
extends Node2D
## Pale rings that race out from a roaring boss. Harmless, so thinner than an attack's ring.

const RINGS := 3
const GAP := 0.16
const RING_TIME := 0.55
const REACH := 330.0
const COLOR := Color(1.0, 0.85, 0.75)

var _age := 0.0


static func create(ground: Vector2) -> Roar:
	var roar := Roar.new()
	roar.position = Iso.to_screen(ground)
	roar.material = Iso.glow()
	return roar


func _process(delta: float) -> void:
	_age += delta
	if _age >= GAP * (RINGS - 1) + RING_TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	for i: int in RINGS:
		var progress := (_age - i * GAP) / RING_TIME
		if progress > 0.0 and progress < 1.0:
			draw_arc(Vector2.ZERO, REACH * sqrt(progress), 0.0, TAU, 64, Color(COLOR, 0.5 * (1.0 - progress)), 2.5)
