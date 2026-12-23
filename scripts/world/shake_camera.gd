class_name ShakeCamera
extends Camera2D

## In pixels. More would drag the mouse aim across the player.
const MAX_LEAN := 70.0
const EASE := 7.0

var _strength := 0.0
## A short look at something else, see `look`.
var _point: Vector2
var _closer := 0.0
var _look_left := 0.0
## Where the look has got to. Always eased, so a new look never makes the camera jump.
var _lean := Vector2.ZERO
var _zoomed := 0.0


func shake(strength: float) -> void:
	_strength = maxf(_strength, strength)


## Leans a little towards a point on the screen plane and moves closer, then eases back.
func look(point: Vector2, closer: float, time: float) -> void:
	_point = point
	_closer = closer
	_look_left = time


## At once, for a new map.
func stop_look() -> void:
	_look_left = 0.0
	_lean = Vector2.ZERO
	_zoomed = 0.0


func _process(delta: float) -> void:
	_strength *= exp(-12.0 * delta)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength * Settings.screen_effects
	_look_left -= delta
	var looking := _look_left > 0.0
	var eased := 1.0 - exp(-EASE * delta)
	_lean = _lean.lerp((_point - global_position).limit_length(MAX_LEAN) if looking else Vector2.ZERO, eased)
	_zoomed = lerpf(_zoomed, _closer if looking else 0.0, eased)
	offset += _lean * Settings.screen_effects
	zoom = Vector2.ONE * (1.0 + _zoomed * Settings.screen_effects)
