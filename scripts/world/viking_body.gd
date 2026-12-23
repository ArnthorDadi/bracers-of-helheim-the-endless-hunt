class_name VikingBody
extends Node2D
## Animates the three stacked sprites: legs walk, chest breathes, eyes blink.

const LEG_FRAMES: Array[int] = [0, 2, 1, 2]
const LEG_TIME := 0.11
const STRIP_FRAMES := 8
const STRIP_TIME := 0.08

var _side := 1.0
var _turn := 1.0
var _time := 0.0
var _walk := 0.0
var _blink := -2.0
var _breath := -4.0
var _swing := 0.0
var _bump := 0.0

@onready var _base_scale := scale
@onready var _legs: Sprite2D = $Legs
@onready var _torso: Sprite2D = $Torso
@onready var _head: Sprite2D = $Head


## Leans into an attack.
func swing() -> void:
	_swing = 1.0


func bump() -> void:
	_bump = 1.0


func animate(delta: float, moving: bool, facing: Vector2) -> void:
	_time += delta
	_swing = maxf(0.0, _swing - delta * 6.0)
	if absf(facing.x) > 0.01:
		_side = signf(facing.x)
	_turn = lerpf(_turn, _side, 1.0 - exp(-16.0 * delta))
	_walk = _walk + delta if moving else 0.0
	_bump = maxf(0.0, _bump - delta * 6.0)
	var pulse := 1.0 + sin(_time * 3.0) * 0.025 + _bump * 0.12
	scale = Vector2(_base_scale.x * _turn * pulse, _base_scale.y * pulse)
	rotation = sin(_walk * 12.0) * 0.08 + _swing * 0.3 * _side
	position.y = -absf(sin(_walk * 12.0)) * 3.0
	_legs.frame_coords = Vector2i(LEG_FRAMES[int(_walk / LEG_TIME) % LEG_FRAMES.size()], 2)
	_blink = _play(_head, 0, _blink, delta, 2.0)
	_breath = _play(_torso, 1, _breath, delta, 3.0)


## Plays a strip once, then waits. Negative time is the wait.
func _play(sprite: Sprite2D, row: int, time: float, delta: float, pause: float) -> float:
	time += delta
	if time >= STRIP_FRAMES * STRIP_TIME:
		time = -randf_range(pause, pause * 2.0)
	sprite.frame_coords = Vector2i(maxi(0, int(time / STRIP_TIME)), row)
	return time
