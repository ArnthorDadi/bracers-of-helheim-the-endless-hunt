class_name Shards
extends Node2D
## Bits that fly out of something, bounce, and fade.

const GRAVITY := 800.0
const LIFE := 1.3
const FADE := 0.45
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _spots: PackedVector2Array = []
var _velocities: PackedVector2Array = []
var _heights: PackedFloat32Array = []
var _rises: PackedFloat32Array = []
var _angles: PackedFloat32Array = []
var _spins: PackedFloat32Array = []
var _sizes: PackedVector2Array = []
var _colors: PackedColorArray = []
var _age := 0.0


## `push` is ground speed added to every bit. Each bit gets one of the colors.
static func create(at: Vector2, count: int, colors: Array[Color], push: Vector2, height: float) -> Shards:
	var shards := Shards.new()
	shards.position = Iso.to_screen(at)
	for i: int in count:
		shards._spots.append(Vector2.ZERO)
		shards._velocities.append(push * _rng.randf_range(0.3, 1.0) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30.0, 170.0))
		shards._heights.append(height * _rng.randf_range(0.4, 1.2))
		shards._rises.append(_rng.randf_range(60.0, 300.0))
		shards._angles.append(_rng.randf() * TAU)
		shards._spins.append(_rng.randf_range(-16.0, 16.0))
		shards._sizes.append(Vector2(_rng.randf_range(3.0, 8.0), _rng.randf_range(2.0, 4.0)))
		shards._colors.append(colors[_rng.randi() % colors.size()])
	return shards


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	for i: int in _spots.size():
		_rises[i] -= GRAVITY * delta
		_heights[i] += _rises[i] * delta
		_spots[i] += _velocities[i] * delta
		_angles[i] += _spins[i] * delta
		if _heights[i] <= 0.0:
			_heights[i] = 0.0
			_rises[i] = maxf(0.0, -_rises[i] * 0.35 - 20.0)
			_velocities[i] *= 0.45
			_spins[i] *= 0.4
	queue_redraw()


func _draw() -> void:
	var alpha := clampf((LIFE - _age) / FADE, 0.0, 1.0)
	for i: int in _spots.size():
		draw_set_transform(Iso.to_screen(_spots[i]) - Vector2(0, _heights[i]), _angles[i])
		draw_rect(Rect2(-_sizes[i] / 2.0, _sizes[i]), Color(_colors[i], _colors[i].a * alpha))
