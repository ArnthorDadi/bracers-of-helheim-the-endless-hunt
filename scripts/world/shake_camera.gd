class_name ShakeCamera
extends Camera2D

## In pixels. More would drag the mouse aim across the player.
const MAX_LEAN := 70.0
const EASE := 7.0
## Looking ahead follows slowly, so quick steps in a fight do not move the view.
const AHEAD_EASE := 2.6
## Moves back a little in a sprint.
const SPRINT_ZOOM := 0.05

var _strength := 0.0
## A short look at something else, see `look`.
var _point: Vector2
var _closer := 0.0
var _look_left := 0.0
## Where the look has got to. Always eased, so a new look never makes the camera jump.
var _lean := Vector2.ZERO
var _zoomed := 0.0
var _ahead := Vector2.ZERO
var _ahead_wanted := Vector2.ZERO
var _sprint := 0.0
var _sprint_wanted := 0.0


func shake(strength: float) -> void:
	_strength = maxf(_strength, strength)


## Leans a little towards a point on the screen plane and moves closer, then eases back.
func look(point: Vector2, closer: float, time: float) -> void:
	_point = point
	_closer = closer
	_look_left = time


## Shows more of what the player runs towards. `sprint` goes from 0 to 1.
func look_ahead(way: Vector2, sprint: float) -> void:
	_ahead_wanted = way
	_sprint_wanted = sprint


## At once, for a new map.
func stop_look() -> void:
	_look_left = 0.0
	_lean = Vector2.ZERO
	_zoomed = 0.0
	_ahead = Vector2.ZERO
	_ahead_wanted = Vector2.ZERO
	_sprint = 0.0
	_sprint_wanted = 0.0


func _process(delta: float) -> void:
	_strength *= exp(-12.0 * delta)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength * Settings.screen_effects
	_look_left -= delta
	var looking := _look_left > 0.0
	var eased := 1.0 - exp(-EASE * delta)
	_lean = _lean.lerp((_point - global_position).limit_length(MAX_LEAN) if looking else Vector2.ZERO, eased)
	_zoomed = lerpf(_zoomed, _closer if looking else 0.0, eased)
	var slowly := 1.0 - exp(-AHEAD_EASE * delta)
	_ahead = _ahead.lerp(_ahead_wanted, slowly)
	_sprint = lerpf(_sprint, _sprint_wanted, slowly)
	offset += (_lean + _ahead).limit_length(MAX_LEAN) * Settings.screen_effects
	zoom = Vector2.ONE * (1.0 + (_zoomed - SPRINT_ZOOM * _sprint) * Settings.screen_effects)
