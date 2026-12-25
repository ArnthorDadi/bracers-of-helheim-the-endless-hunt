class_name Scorch
extends Node2D
## The black mark a body leaves on the floor where it burned away. It lies a while and fades.
## Looks only: nothing in the game reacts to it.

## Short, as a swarm's dead are many: each mark is one more thing to draw while it lasts.
const LIFE := 9.0
const FADE := 4.0
const SOOT := Color(0.03, 0.025, 0.02)
const BLOTS := 3
## The most that lie at once: past it the oldest goes. 150 of them cost a full swarm a quarter of its frames.
const MOST := 30
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()
## Those lying now, oldest first.
static var _lying: Array = []
## One soft round blot, drawn for every part of every mark: a picture is far cheaper than a circle.
static var _blot: GradientTexture2D

var _spots: PackedVector2Array = []
var _sizes: PackedFloat32Array = []
var _age := 0.0


## `at` is on screen, where the body lay. `wide` is half the body's width.
static func create(at: Vector2, wide: float) -> Scorch:
	var scorch := Scorch.new()
	scorch.position = at
	# On the floor, under bodies and attack warnings, as a slam's cracks are.
	scorch.z_index = -2
	_forget_gone()
	while _lying.size() >= MOST:
		(_lying.pop_front() as Node).queue_free()
	_lying.append(scorch)
	scorch._spots.append(Vector2.ZERO)
	scorch._sizes.append(wide)
	for i: int in BLOTS:
		scorch._spots.append(Vector2(_rng.randf_range(-wide, wide), _rng.randf_range(-wide, wide)) * 0.8)
		scorch._sizes.append(wide * _rng.randf_range(0.35, 0.6))
	return scorch


## How dark it is at this age: full until it starts to fade, then down to nothing.
static func strength(age: float) -> float:
	return clampf((LIFE - age) / FADE, 0.0, 1.0)


static func blot() -> GradientTexture2D:
	if _blot == null:
		var fall := Gradient.new()
		fall.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
		fall.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.0)])
		_blot = GradientTexture2D.new()
		_blot.gradient = fall
		_blot.fill = GradientTexture2D.FILL_RADIAL
		_blot.fill_from = Vector2(0.5, 0.5)
		_blot.fill_to = Vector2(1.0, 0.5)
		_blot.width = 32
		_blot.height = 32
	return _blot


## How many lie now.
static func lying() -> int:
	_forget_gone()
	return _lying.size()


## Drops those that have faded or gone with their stage. Untyped, as a freed thing is no longer a Scorch.
static func _forget_gone() -> void:
	var still: Array = []
	for old: Variant in _lying:
		if is_instance_valid(old) and not (old as Node).is_queued_for_deletion():
			still.append(old)
	_lying = still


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
		var half := Vector2.ONE * _sizes[i] * 1.25
		draw_texture_rect(blot(), Rect2(_spots[i] - half, half * 2.0), false, Color(SOOT, (0.55 if i == 0 else 0.4) * dark))
