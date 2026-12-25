class_name Ash
extends Node2D
## Scraps of burnt paper that rise from something as it burns away, drift, turn and fade.

const LIFE := 1.5
const COLORS: Array[Color] = [Color(0.1, 0.09, 0.09), Color(0.24, 0.2, 0.18), Color(1.0, 0.55, 0.2), Color(0.93, 0.89, 0.78)]
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _spots: PackedVector2Array = []
var _speeds: PackedVector2Array = []
var _turns: PackedFloat32Array = []
var _sizes: PackedFloat32Array = []
var _kinds: PackedInt32Array = []
var _age := 0.0


## `at` is on screen, the middle of what burns. `wide` is how far to each side the scraps start.
static func create(at: Vector2, wide: float, count: int) -> Ash:
	var ash := Ash.new()
	ash.position = at
	ash.material = Iso.glow()
	for i: int in count:
		ash._spots.append(Vector2(_rng.randf_range(-wide, wide), _rng.randf_range(-wide * 0.4, wide * 0.4)))
		ash._speeds.append(Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-70.0, -28.0)))
		ash._turns.append(_rng.randf() * TAU)
		ash._sizes.append(_rng.randf_range(2.0, 4.5))
		ash._kinds.append(_rng.randi() % COLORS.size())
	return ash


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	for i: int in _spots.size():
		# A slow sway to the side, as paper falls and rises.
		_spots[i] += (_speeds[i] + Vector2(sin(_age * 5.0 + _turns[i]) * 22.0, 0.0)) * delta
	queue_redraw()


func _draw() -> void:
	var left := 1.0 - _age / LIFE
	for i: int in _spots.size():
		draw_set_transform(_spots[i], _turns[i] + _age * 3.0, Vector2(1.0, 0.55))
		var size := _sizes[i] * (0.5 + 0.5 * left)
		draw_rect(Rect2(-size, -size, size * 2.0, size * 2.0), Color(COLORS[_kinds[i]], minf(1.0, left * 2.0)))
