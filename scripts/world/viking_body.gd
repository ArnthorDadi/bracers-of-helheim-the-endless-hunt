class_name VikingBody
extends Node2D
## Animates the three stacked sprites: legs walk, chest breathes, eyes blink.
## The whole body leans and stretches on springs. Looks only: moving itself has no delay.

const FRONT: Texture2D = preload("res://assets/sprites/viking.png")
## The same frames from behind. Made by tools/make_viking_frames.gd.
const BACK: Texture2D = preload("res://assets/sprites/viking_back.png")
## The chest and arms in an attack: three poses from the front, then three from behind.
const ATTACK: Texture2D = preload("res://assets/sprites/viking_attack.png")
const ATTACK_ROWS := {Rune.Shape.PROJECTILE: 0, Rune.Shape.SLAM: 1, Rune.Shape.NOVA: 2, Rune.Shape.BOLT: 0}
## When each pose ends. The first is short, since the attack itself comes at once.
const POSE_ENDS: Array[float] = [0.04, 0.14, 0.23]
const MUDDY: Shader = preload("res://shaders/muddy_boots.gdshader")
const LEG_FRAMES: Array[int] = [0, 2, 1, 2]
const LEG_TIME := 0.11
const STRIP_FRAMES := 8
const STRIP_TIME := 0.08
## How far he leans into a run.
const RUN_LEAN := 0.13
const STIFFNESS := 260.0
## A dodge: how far he is drawn out along its way, how he leans into it, and his colour as he kicks off.
const SMEAR := 0.42
const DASH_LEAN := 0.5
const DASH_LIGHT := Color(1.5, 2.3, 2.8)
## Low enough to swing past once before it settles.
const DAMPING := 17.0
## Longest step the springs stay steady with.
const SPRING_STEP := 1.0 / 60.0
## Of the sprites, above the feet.
const MIDDLE := Vector2(0, -16)
## On his knees his chest is this much lower, in pixels of the sprite.
const KNEEL_DROP := 6.0

## How far up the screen he must look to show his back, and to keep showing it.
const BACK_AT := 0.35
const BACK_UNTIL := 0.15

var _side := 1.0
var _turn := 1.0
var _time := 0.0
var _walk := 0.0
var _blink := -2.0
var _breath := -4.0
var _swing := 0.0
var _bump := 0.0
var _lean := 0.0
var _lean_speed := 0.0
## Above 0 is taller and thinner, below 0 is lower and wider.
var _stretch := 0.0
var _stretch_speed := 0.0
## Offset towards an attack, in pixels.
var _lunge := Vector2.ZERO
var _was_moving := false
var _from_behind := false
## Seconds into an attack, or -1.
var _attack := -1.0
var _attack_row := 0
var _mud := 0.0
var _dashing := false

@onready var _base_scale := scale
@onready var _base_position := position
@onready var _legs: Sprite2D = $Legs
@onready var _torso: Sprite2D = $Torso
@onready var _head: Sprite2D = $Head
@onready var _torso_at := _torso.position


func _ready() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = MUDDY
	_legs.material = paint


## Mud on his boots, from none at 0 to the most at 1.
func muddy(share: float) -> void:
	if share != _mud:
		_mud = share
		(_legs.material as ShaderMaterial).set_shader_parameter(&"mud", share)


## Throws the body into an attack. `toward` is a direction on the screen.
func swing(shape: Rune.Shape, toward: Vector2) -> void:
	if ATTACK_ROWS.has(shape):
		_attack = 0.0
		_attack_row = ATTACK_ROWS[shape]
	match shape:
		Rune.Shape.PROJECTILE, Rune.Shape.BOLT:
			_swing = 1.0
			_lunge = toward * 9.0
			_stretch_speed += 1.5
		Rune.Shape.SLAM:
			_swing = 1.3
			_lunge = toward * 12.0
			_stretch_speed -= 5.0
		Rune.Shape.NOVA:
			_stretch_speed += 5.0


## Upright and still, for a new map.
func reset() -> void:
	visible = true
	if _torso.position != _torso_at:
		_torso.position = _torso_at
		_head.position = _torso_at
	if has_node(^"Paper"):
		(get_node(^"Paper").material as ShaderMaterial).set_shader_parameter(&"hole", Vector4.ZERO)
	_show_back(false)
	_rest()
	rotation = 0.0
	modulate = Color.WHITE


func fall() -> void:
	_rest()
	rotation = PI / 2.0


## The hands of Hel have him. `knees` goes from 0, on his feet, to 1. He is `down` pixels under the floor and leans by
## `tilt`. `hole` is where he goes through it, see the paper's shader.
func taken_down(knees: float, down: float, tilt: float, arms_up: bool, hole: Vector4) -> void:
	_rest()
	_show_back(false)
	(Paper.hold(self).material as ShaderMaterial).set_shader_parameter(&"hole", hole)
	# His chest comes down on his folded legs.
	var sag := Vector2(0, KNEEL_DROP * knees)
	_torso.position = _torso_at + sag
	_head.position = _torso_at + sag + Vector2(0, 1.0 * knees)
	if arms_up:
		_torso.texture = ATTACK
		_torso.frame_coords = Vector2i(0, ATTACK_ROWS[Rune.Shape.SLAM])
	scale = _base_scale * Vector2(_side * (1.0 + 0.05 * knees), 1.0)
	rotation = tilt + _side * 0.12 * knees * float(not arms_up)
	position = _base_position + Vector2(0, down)


## Pulled thin and spun into `middle`. `share` goes from 0 to 1. Ends with `reset`.
func vanish(share: float, middle: Vector2) -> void:
	var left := 1.0 - share * share
	rotation = _side * share * share * TAU
	scale = _base_scale * Vector2(_side * left * (1.0 - 0.5 * share), left)
	# Turns around the middle of the body, not the feet.
	var at := (_base_position + MIDDLE * _base_scale).lerp(middle, smoothstep(0.0, 0.8, share))
	position = at - (MIDDLE * scale).rotated(rotation)
	modulate = Color.WHITE.lerp(Color(1.6, 2.6, 3.4), share)


## Drawn out along the way of a dodge, pale at first, with one long stride. `left` goes from 1 to 0. Call after `animate`.
func dash(way: Vector2, left: float) -> void:
	if left <= 0.0:
		if _dashing:
			_dashing = false
			modulate = Color.WHITE
		return
	_dashing = true
	var drawn := SMEAR * left
	scale *= Vector2(1.0 + drawn * (absf(way.x) - 0.4 * absf(way.y)), 1.0 + drawn * (0.6 * absf(way.y) - 0.6 * absf(way.x)))
	rotation = way.x * DASH_LEAN * (0.5 + 0.5 * left)
	position = _base_position + Vector2(0, -5.0 * sin(left * PI))
	_legs.frame_coords = Vector2i(LEG_FRAMES[0], 2)
	modulate = Color.WHITE.lerp(DASH_LIGHT, left * left)


## Squashed by hitting the ground.
func land() -> void:
	_stretch_speed -= 9.0


func bump() -> void:
	_bump = 1.0


## `move` is where the feet go, `facing` is where he looks. Both on the ground.
func animate(delta: float, move: Vector2, facing: Vector2) -> void:
	var moving := move != Vector2.ZERO
	if moving != _was_moving:
		_was_moving = moving
		# Springs up into a run and sinks into a stop.
		_stretch_speed += 1.6 if moving else -2.2
	_spring(delta, move.x * RUN_LEAN)
	_lunge *= exp(-11.0 * delta)
	_time += delta
	_swing = maxf(0.0, _swing - delta * 6.0)
	if absf(facing.x) > 0.01:
		_side = signf(facing.x)
	var up := -facing.normalized().y
	_show_back(up > (BACK_UNTIL if _from_behind else BACK_AT))
	_turn = lerpf(_turn, _side, 1.0 - exp(-16.0 * delta))
	# Longer strides when `move` is more than a walk.
	_walk = _walk + delta * maxf(1.0, move.length()) if moving else 0.0
	_bump = maxf(0.0, _bump - delta * 6.0)
	var pulse := 1.0 + sin(_time * 3.0) * 0.025 + _bump * 0.12
	scale = Vector2(_base_scale.x * _turn * (pulse - _stretch * 0.7), _base_scale.y * (pulse + _stretch))
	rotation = sin(_walk * 12.0) * 0.08 + _swing * 0.3 * _side + _lean
	position = _base_position + _lunge + Vector2(0, -absf(sin(_walk * 12.0)) * 3.0)
	_legs.frame_coords = Vector2i(LEG_FRAMES[int(_walk / LEG_TIME) % LEG_FRAMES.size()], 2)
	_blink = _play(_head, 0, _blink, delta, 2.0)
	_breath = _play(_torso, 1, _breath, delta, 3.0)
	_pose(delta)


## The arms of an attack, over the breathing chest.
func _pose(delta: float) -> void:
	var poses := POSE_ENDS.filter(func(end: float) -> bool: return end <= _attack).size()
	if _attack < 0.0 or poses == POSE_ENDS.size():
		_attack = -1.0
		_torso.texture = BACK if _from_behind else FRONT
		return
	_torso.texture = ATTACK
	_torso.frame_coords = Vector2i(poses + (POSE_ENDS.size() if _from_behind else 0), _attack_row)
	_attack += delta


func _show_back(from_behind: bool) -> void:
	if from_behind == _from_behind:
		return
	_from_behind = from_behind
	# Narrow for a moment, as when he turns to the other side.
	_turn *= 0.3
	for part: Sprite2D in [_legs, _torso, _head]:
		part.texture = BACK if from_behind else FRONT


func _spring(delta: float, lean: float) -> void:
	while delta > 0.0:
		var step := minf(delta, SPRING_STEP)
		delta -= step
		_lean_speed += ((lean - _lean) * STIFFNESS - _lean_speed * DAMPING) * step
		_lean += _lean_speed * step
		_stretch_speed += (-_stretch * STIFFNESS - _stretch_speed * DAMPING) * step
		_stretch = clampf(_stretch + _stretch_speed * step, -0.3, 0.3)


func _rest() -> void:
	_attack = -1.0
	_torso.texture = BACK if _from_behind else FRONT
	_torso.frame_coords = Vector2i(0, 1)
	_turn = _side
	_swing = 0.0
	_bump = 0.0
	_lean = 0.0
	_lean_speed = 0.0
	_stretch = 0.0
	_stretch_speed = 0.0
	_lunge = Vector2.ZERO
	_was_moving = false
	scale = Vector2(_base_scale.x * _side, _base_scale.y)
	position = _base_position


## Plays a strip once, then waits. Negative time is the wait.
func _play(sprite: Sprite2D, row: int, time: float, delta: float, pause: float) -> float:
	time += delta
	if time >= STRIP_FRAMES * STRIP_TIME:
		time = -randf_range(pause, pause * 2.0)
	sprite.frame_coords = Vector2i(maxi(0, int(time / STRIP_TIME)), row)
	return time
