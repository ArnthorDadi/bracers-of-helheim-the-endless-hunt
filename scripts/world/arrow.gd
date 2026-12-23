class_name Arrow
extends Node2D
## Shot by an archer. It flies straight at a speed he can sidestep, and stops at walls.

const SPEED := 360.0
const RANGE := 620.0
## How close it must pass to hit him.
const REACH := 20.0
const LODGED_TIME := 0.9
## Drawn above the ground, at chest height.
const LIFT := Vector2(0, -34)
const LENGTH := 30.0
const TIP := Color(1.0, 0.45, 0.3)

var _level: Level
var _ground: Vector2
var _direction: Vector2
var _damage: float
var _shooter: String
var _distance_left := RANGE
var _speed := SPEED
## A bone spear, longer and pale.
var _is_spear := false
## Seconds since it hit a wall, or -1 in flight.
var _lodged := -1.0


static func create(level: Level, at: Vector2, direction: Vector2, damage: float, shooter: String) -> Arrow:
	var arrow := Arrow.new()
	arrow._level = level
	arrow._ground = at
	arrow._direction = direction
	arrow._damage = damage
	arrow._shooter = shooter
	arrow.position = Iso.to_screen(at)
	arrow.material = Iso.glow()
	return arrow


## Flies as far as `target`.
static func create_spear(level: Level, at: Vector2, target: Vector2, damage: float, thrower: String, speed: float) -> Arrow:
	var spear := create(level, at, at.direction_to(target), damage, thrower)
	spear._is_spear = true
	spear._speed = speed
	spear._distance_left = at.distance_to(target)
	return spear


func _process(delta: float) -> void:
	if _lodged >= 0.0:
		_lodged += delta
		modulate.a = 1.0 - _lodged / LODGED_TIME
		if _lodged >= LODGED_TIME:
			queue_free()
		return
	var from := _ground
	_ground += _direction * _speed * delta
	_distance_left -= _speed * delta
	position = Iso.to_screen(_ground)
	var player := _level.player
	# The whole step counts, so a slow frame can't carry it through him.
	var closest := Geometry2D.get_closest_point_to_segment(player.ground, from, _ground)
	# It flies past someone who is dodging.
	if closest.distance_to(player.ground) <= REACH and not player.is_dodging() and not player.is_dead():
		player.take_damage(_damage, false, _shooter)
		queue_free()
	elif _level.map.is_blocked(_ground):
		_lodged = 0.0
		_level.sound(&"arrow_hit", _ground)
		queue_redraw()
	elif _distance_left <= 0.0:
		queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.35))
	draw_set_transform(LIFT, Iso.to_screen(_direction).angle(), Vector2.ONE * (1.7 if _is_spear else 1.0))
	if _lodged < 0.0:
		for i: int in 4:
			draw_line(Vector2(-LENGTH - i * 11.0, 0), Vector2(-LENGTH - (i + 1) * 11.0, 0), Color(TIP, 0.5 - 0.12 * i), 4.0 - i * 0.7)
	draw_line(Vector2(-LENGTH, 0), Vector2.ZERO, Color(0, 0, 0, 0.8), 5.0)
	draw_line(Vector2(-LENGTH, 0), Vector2.ZERO, Color(0.93, 0.9, 0.8) if _is_spear else Color(0.8, 0.66, 0.45), 2.5)
	draw_colored_polygon([Vector2(9, 0), Vector2(-3, -5), Vector2(-3, 5)], TIP)
	if _is_spear:
		return
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(-LENGTH + 7, 0), Vector2(-LENGTH, 5 * side), Color(0.9, 0.9, 0.85), 2.0)
