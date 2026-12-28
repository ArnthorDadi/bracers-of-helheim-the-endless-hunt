class_name Sparks
extends Node2D
## Bits that fly where a hit lands, most of them the way the blow went, each in the shape of its element (Element).

const LIFE := 0.2
const FLASH := 0.07
## Sorted this far in front of the target, which may walk on while they fly.
const AHEAD := Vector2(0, 28)
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

## Where each streak ends, on screen.
var _reach: PackedVector2Array = []
var _offset: Vector2
var _color: Color
var _size: float
var _age := 0.0
var _element: StringName


## `foot` is where the target stands, so the sparks sort in front of it. `offset` leads
## from there to the wound. All on screen. A zero direction sprays all around.
static func create(foot: Vector2, offset: Vector2, direction: Vector2, color: Color, size: float, element: StringName = &"physical") -> Sparks:
	var sparks := Sparks.new()
	sparks._element = element
	sparks.position = foot + AHEAD
	sparks._offset = offset - AHEAD
	sparks.material = Iso.glow()
	sparks._color = color
	sparks._size = size
	var spread := PI if direction == Vector2.ZERO else 0.9
	for i: int in 4 + roundi(4.0 * size):
		sparks._reach.append(Vector2.from_angle(direction.angle() + _rng.randf_range(-spread, spread)) * _rng.randf_range(22.0, 58.0) * size)
	return sparks


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(_offset)
	var progress := clampf(_age / LIFE, 0.0, 1.0)
	if _age < FLASH:
		draw_circle(Vector2.ZERO, 11.0 * _size, Color(_color, 0.35))
		draw_circle(Vector2.ZERO, 6.0 * _size, Color.WHITE)
	# The head runs ahead, then the tail catches up.
	var head := 1.0 - (1.0 - progress) * (1.0 - progress)
	for reach: Vector2 in _reach:
		if _element != &"physical":
			Element.draw_on(self, _element, reach * head, (13.0 * _size + 2.0) * (1.0 - progress) + 1.0, reach, _color.lerp(Color.WHITE, 0.35 * (1.0 - progress)))
			continue
		draw_line(reach * progress * progress, reach * head, _color.lerp(Color.WHITE, 0.5 * (1.0 - progress)), 3.0 * _size * (1.0 - progress) + 0.5)
