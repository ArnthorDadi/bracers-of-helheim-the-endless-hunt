class_name Claw
extends Node2D
## Three claw marks in the air where a draugr swipes. Red when they draw blood.

const LIFE := 0.24
## They show up half drawn, so a hit-stop on the first frame freezes something to see.
const START := 0.07
const MISS := Color(0.8, 1.0, 0.85, 0.7)
const BLOOD := Color(1.0, 0.35, 0.25)
## Sorted this far in front of the attacker, or the victim would cover it.
const AHEAD := Vector2(0, 28)
const STEPS := 6

var _offset: Vector2
var _turn: float
var _size: float
var _color: Color
var _age := START


## `foot` is where the attacker stands and `offset` leads from there to the marks. All on screen.
static func create(foot: Vector2, offset: Vector2, direction: Vector2, size: float, color: Color) -> Claw:
	var claw := Claw.new()
	claw.position = foot + AHEAD
	claw._offset = offset - AHEAD
	claw._turn = direction.angle()
	claw._size = size
	claw._color = color
	claw.material = Iso.glow()
	return claw


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(_offset, _turn, Vector2.ONE * _size)
	var progress := clampf(_age / LIFE, 0.0, 1.0)
	# The head runs ahead, then the tail catches up.
	var head := 1.0 - pow(1.0 - progress, 3.0)
	var tail := progress * progress
	for mark: int in 3:
		var points: PackedVector2Array = []
		for step: int in STEPS + 1:
			var along := lerpf(-1.0, 1.0, lerpf(tail, head, float(step) / STEPS))
			# Curved like a swing of the arm.
			points.append(Vector2((mark - 1) * 9.0 + 9.0 * (1.0 - along * along), along * 24.0))
		draw_polyline(points, Color(_color, _color.a * (1.0 - tail)), 3.5 * (1.0 - tail) + 0.5)
