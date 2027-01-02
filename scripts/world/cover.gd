class_name Cover
extends Node2D
## Something that stands in a lord's arena, and does not stand there long. A pillar or a rune stone stops what is thrown
## or runs along the ground at it, so there is a side of it to stand on; a brazier stops nothing. Each breaks under the
## blows of the fight: the pillar and the stone at the second, and the brazier at the first, which spills its coals.
## It knows nothing of the fight it stands in: Fight strikes it, and does what follows.

enum Kind { PILLAR, STONE, BRAZIER }

const PROPS: Array[Prop.Kind] = [Prop.Kind.PILLAR, Prop.Kind.RUNE_STONE, Prop.Kind.BRAZIER]
const BLOWS: Array[int] = [2, 2, 1]
## Shown this much larger than one that only stands by a wall.
const GROWN := 1.5
## How near its middle a line must pass to be stopped.
const STOPS := 30.0
## Spilled coals: how far from it they lie, and how long they burn.
const SPILL := 46.0
const SPILL_LIFE := 6.0
const DUST := Color(0.75, 0.72, 0.68)

var kind := Kind.PILLAR
var ground := Vector2.ZERO
var blows_left := 2
var _stone := Color.GRAY
var _prop: Prop
var _dice := RandomNumberGenerator.new()
## Looks only: it shudders when it is struck.
var _shudder := 0.0


static func create(p_kind: Kind, at: Vector2, biome: Biome, dice_seed: int) -> Cover:
	var cover := Cover.new()
	cover.kind = p_kind
	cover.ground = at
	cover.blows_left = BLOWS[p_kind]
	cover._stone = biome.wall_left
	cover._dice.seed = dice_seed
	cover.position = Iso.to_screen(at)
	cover._prop = Prop.create(PROPS[p_kind], Vector2.ZERO, biome, dice_seed)
	cover._prop.position = Vector2.ZERO
	cover._prop.scale *= GROWN
	cover.add_child(cover._prop)
	cover.material = Paper.card()
	cover.set_process(false)
	return cover


func is_standing() -> bool:
	return blows_left > 0


## Whether what flies or runs along the ground ends at it.
func stops_lines() -> bool:
	return is_standing() and kind != Kind.BRAZIER


## A blow of the fight lands on it. False when it took none: it is down already, or this is the blow it just took,
## which is one blow however many frames it passes over it.
func strike() -> bool:
	if not is_standing() or _shudder > 0.0:
		return false
	blows_left -= 1
	_shudder = 1.0
	set_process(true)
	if is_standing():
		_prop.modulate = Color(0.72, 0.68, 0.66)
		_prop.rotation = 0.07 * (1.0 if _dice.randf() < 0.5 else -1.0)
	elif kind == Kind.BRAZIER:
		# On its side.
		_prop.rotation = PI / 2.0 * (1.0 if _dice.randf() < 0.5 else -1.0)
		_prop.position = Vector2(0, -8)
	else:
		_prop.queue_free()
		_prop = null
		z_index = -1
		queue_redraw()
	return true


## Where its coals lie once it is over.
func spill() -> PackedVector2Array:
	var coals: PackedVector2Array = [ground]
	for i: int in 5:
		coals.append(ground + Vector2.from_angle(TAU * i / 5.0 + _dice.randf()) * SPILL)
	return coals


func _process(delta: float) -> void:
	_shudder = maxf(0.0, _shudder - delta * 4.0)
	if is_instance_valid(_prop) and kind != Kind.BRAZIER:
		_prop.position.x = sin(_shudder * 40.0) * 3.0 * _shudder
	if _shudder <= 0.0:
		set_process(false)


## What is left of it: a few stones on the floor.
func _draw() -> void:
	if is_standing() or kind == Kind.BRAZIER:
		return
	_dice.state = 7
	for i: int in 6:
		var at := Vector2(_dice.randf_range(-34.0, 34.0), _dice.randf_range(-12.0, 12.0))
		var big := _dice.randf_range(5.0, 11.0)
		draw_colored_polygon([at + Vector2(-big, 0), at + Vector2(-big * 0.5, -big * 0.9), at + Vector2(big * 0.6, -big * 0.7), at + Vector2(big, 0)], _stone.darkened(_dice.randf_range(0.1, 0.4)))
