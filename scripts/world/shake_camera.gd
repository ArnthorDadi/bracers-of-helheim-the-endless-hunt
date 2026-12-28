class_name ShakeCamera
extends Camera2D

## In pixels. More would drag the mouse aim across the player.
const MAX_LEAN := 70.0
const EASE := 7.0
## Looking ahead follows slowly, so quick steps in a fight do not move the view.
const AHEAD_EASE := 2.6
## A dodge leaves the view behind for a moment: this share of the way, no more than so many pixels, and how fast it is back.
const BEHIND := 0.4
const MOST_BEHIND := 52.0
const BEHIND_EASE := 11.0
## Moves back a little in a sprint.
const SPRINT_ZOOM := 0.05

## While he is taken the view moves in real time, slow motion or not, and closes in on him no faster than this.
const TAKEN_EASE := 1.7

var _strength := 0.0
## He is dead and Hel's hands have him.
var taken := false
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
var _behind := Vector2.ZERO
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


## He was quicker than the view by `step`, on the screen plane.
func fall_behind(step: Vector2) -> void:
	_behind = (_behind - step * BEHIND).limit_length(MOST_BEHIND)


## At once, for a new map.
func stop_look() -> void:
	taken = false
	_look_left = 0.0
	_behind = Vector2.ZERO
	_lean = Vector2.ZERO
	_zoomed = 0.0
	_ahead = Vector2.ZERO
	_ahead_wanted = Vector2.ZERO
	_sprint = 0.0
	_sprint_wanted = 0.0


func _process(delta: float) -> void:
	if taken:
		delta /= Engine.time_scale
	_strength *= exp(-12.0 * delta)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength * Settings.screen_effects
	_look_left -= delta
	var looking := _look_left > 0.0
	var eased := 1.0 - exp(-(TAKEN_EASE if taken else EASE) * delta)
	_lean = _lean.lerp((_point - global_position).limit_length(MAX_LEAN) if looking else Vector2.ZERO, eased)
	_zoomed = lerpf(_zoomed, _closer if looking else 0.0, eased)
	var slowly := 1.0 - exp(-AHEAD_EASE * delta)
	_ahead = _ahead.lerp(_ahead_wanted, slowly)
	_sprint = lerpf(_sprint, _sprint_wanted, slowly)
	_behind *= exp(-BEHIND_EASE * delta)
	offset += _behind * Settings.screen_effects
	offset += (_lean + _ahead).limit_length(MAX_LEAN) * Settings.screen_effects
	zoom = Vector2.ONE * (1.0 + (_zoomed - SPRINT_ZOOM * _sprint) * Settings.screen_effects)
