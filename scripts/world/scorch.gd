class_name Scorch
extends Node2D
## The black mark a body leaves on the floor where it burned away. It lies a while and fades.
## Looks only: nothing in the game reacts to it.

## Short, as a swarm's dead are many: each mark is one more thing to draw while it lasts.
const LIFE := 9.0
const FADE := 4.0
const SOOT := Color(0.03, 0.025, 0.02)
const BLOTS := 5
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _spots: PackedVector2Array = []
var _sizes: PackedFloat32Array = []
var _age := 0.0


## `at` is on screen, where the body lay. `wide` is half the body's width.
static func create(at: Vector2, wide: float) -> Scorch:
	var scorch := Scorch.new()
	scorch.position = at
	# On the floor, under bodies and attack warnings, as a slam's cracks are.
	scorch.z_index = -2
	scorch._spots.append(Vector2.ZERO)
	scorch._sizes.append(wide)
	for i: int in BLOTS:
		scorch._spots.append(Vector2(_rng.randf_range(-wide, wide), _rng.randf_range(-wide, wide)) * 0.8)
		scorch._sizes.append(wide * _rng.randf_range(0.35, 0.6))
	return scorch


## How dark it is at this age: full until it starts to fade, then down to nothing.
static func strength(age: float) -> float:
	return clampf((LIFE - age) / FADE, 0.0, 1.0)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	elif _age > LIFE - FADE:
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	var dark := strength(_age)
	for i: int in _spots.size():
		draw_circle(_spots[i], _sizes[i], Color(SOOT, (0.4 if i == 0 else 0.3) * dark))
