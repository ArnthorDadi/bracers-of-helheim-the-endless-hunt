class_name ShieldBearer
extends Draugr
## Walks behind a shield. Blows from the front glance off it until he swings, and he turns
## slowly, so the way in is past him or through his own attack. Fire on the ground gets under it.

## What is left of a blocked blow.
const LET_THROUGH := 0.12
## Radians a second.
const TURN := 2.4
## How squarely a blow must come from the front: the cosine of half the covered arc.
const FRONT := 0.3
const TOUGHER := 1.3
const SLOWER := 0.85
const WOOD := Color(0.42, 0.27, 0.16)
const IRON := Color(0.72, 0.75, 0.8)

var _facing := Vector2.DOWN
var _shield := Node2D.new()
var _block_flash := 0.0
## From 0, held out in front, to 1, swung aside.
var _lowered := 0.0


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Shield-bearers"
	tip = "They block from the front. Strike as they swing, or get behind."
	kind_name = "Shield-bearer"
	shard_worth = Growth.RARE
	max_health *= TOUGHER
	health = max_health
	_speed *= SLOWER
	knockback_taken = 0.6
	_shield.draw.connect(_draw_shield)
	add_child(_shield)


func wake() -> void:
	super()
	_facing = ground.direction_to(level.player.ground)


func guard_up() -> bool:
	return _state == State.CHASE and not _asleep and _rising <= 0.0 and health > 0.0


## Whether a blow travelling along `way` meets the shield.
func blocks(way: Vector2) -> bool:
	return guard_up() and way != Vector2.ZERO and -way.normalized().dot(_facing) > FRONT


func take_hit(parts: Dictionary, knockback: Vector2, fling := knockback, crit := false) -> void:
	if not blocks(fling):
		super(parts, knockback, fling, crit)
		return
	var glancing := {}
	for kind: StringName in parts:
		glancing[kind] = parts[kind] * LET_THROUGH
	_block_flash = 1.0
	level.sound(&"block", ground)
	super(glancing, knockback * LET_THROUGH, fling, crit)


func _process(delta: float) -> void:
	super(delta)
	if _asleep or health <= 0.0:
		_shield.visible = not _asleep and health > 0.0
		return
	# He only turns while his guard is up: a swing commits him.
	if guard_up():
		var turn := _facing.angle_to(ground.direction_to(level.player.ground))
		var most := TURN * delta * ailments.speed_factor()
		_facing = _facing.rotated(clampf(turn, -most, most))
	_lowered = move_toward(_lowered, 0.0 if guard_up() else 1.0, delta * 7.0)
	_block_flash = maxf(0.0, _block_flash - delta * 5.0)
	var seen := Iso.to_screen(_facing).normalized()
	_shield.visible = true
	_shield.show_behind_parent = seen.y < -0.15
	_shield.position = seen * Vector2(15.0, 7.0) * (1.0 - 0.5 * _lowered) + Vector2(0.0, -34.0 + 16.0 * _lowered)
	# Seen edge-on when he faces across the screen.
	_shield.scale = Vector2(lerpf(0.45, 1.0, absf(seen.y)), 1.0)
	_shield.rotation = 0.9 * _lowered * (1.0 if seen.x >= 0.0 else -1.0)
	_shield.modulate = Color.WHITE.lerp(Color(4, 4, 4), _block_flash)


func _draw_shield() -> void:
	_shield.draw_circle(Vector2.ZERO, 17.0, Color(0.1, 0.08, 0.08))
	_shield.draw_circle(Vector2.ZERO, 15.0, WOOD)
	_shield.draw_line(Vector2(-10, -11), Vector2(-10, 11), WOOD.darkened(0.3), 2.0)
	_shield.draw_line(Vector2(0, -15), Vector2(0, 15), WOOD.darkened(0.3), 2.0)
	_shield.draw_line(Vector2(10, -11), Vector2(10, 11), WOOD.darkened(0.3), 2.0)
	_shield.draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, IRON, 2.5)
	_shield.draw_circle(Vector2.ZERO, 5.0, IRON)
	_shield.draw_circle(Vector2(-1, -1), 2.0, IRON.lightened(0.5))
