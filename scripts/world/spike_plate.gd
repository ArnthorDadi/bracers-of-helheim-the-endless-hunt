class_name SpikePlate
extends Node2D
## A plate in a barrow's floor. A step on it sets it off: it glows for a moment, then spikes come up through it and
## harm whoever stands there, the dead far more than him. Then it rests. A thing to lead the dead over, and to
## leave in time: a dodge carries him off it, or through the spikes unharmed.

enum State { IDLE, ARMED, UP, REST }

## How far its corners lie from its middle, on the ground: it lies as the floor's tiles do, a diamond on screen.
const REACH := 92.0
## Seconds from the step to the spikes, that they stand, and that it rests after.
const WAIT := 0.6
const STAND := 0.45
const REST := 2.2
## What the spikes take: of the dead, this share of their whole health; of him, this share of his.
const SHARE := 0.35
const HIM := 0.08
## Only those this near him set it off: a plate out of sight does not work alone.
const NEAR := 900.0
const STONE := Color(0.2, 0.19, 0.2, 0.95)
const EDGE := Color(0.42, 0.4, 0.38)
const HOLE := Color(0.03, 0.03, 0.04)
const WARN := Color(1.0, 0.45, 0.25)
const IRON := Color(0.72, 0.74, 0.8)

var ground := Vector2.ZERO
var state := State.IDLE
var _left := 0.0
var _level: Level


static func create(at: Vector2, level: Level) -> SpikePlate:
	var plate := SpikePlate.new()
	plate.ground = at
	plate._level = level
	plate.position = Iso.to_screen(at)
	# On the floor, under bodies.
	plate.z_index = -3
	return plate


func holds(at: Vector2) -> bool:
	return absf(at.x - ground.x) + absf(at.y - ground.y) <= REACH


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	match state:
		State.IDLE:
			if _stepped_on():
				state = State.ARMED
				_left = WAIT
				_level.sound(&"hit", ground)
				queue_redraw()
		State.ARMED:
			_left -= delta
			queue_redraw()
			if _left <= 0.0:
				state = State.UP
				_left = STAND
				strike()
		State.UP:
			_left -= delta
			if _left <= 0.0:
				state = State.REST
				_left = REST
				queue_redraw()
		State.REST:
			_left -= delta
			if _left <= 0.0:
				state = State.IDLE
				queue_redraw()


func _stepped_on() -> bool:
	var player := _level.player
	if player.ground.distance_squared_to(ground) > NEAR * NEAR:
		return false
	if holds(player.ground) and not player.is_dead():
		return true
	for enemy: Draugr in _level.awake:
		if enemy.health > 0.0 and holds(enemy.ground):
			return true
	return false


## The spikes come up now. Returns how many of the dead they caught.
func strike() -> int:
	var caught := 0
	for enemy: Draugr in _level.enemies.duplicate():
		if enemy.health > 0.0 and enemy != _level.boss and holds(enemy.ground):
			enemy.take_hit({&"physical": enemy.max_health * SHARE}, Vector2.ZERO)
			caught += 1
	var player := _level.player
	if holds(player.ground) and not player.is_dead():
		player.take_damage(Bare.spikes if Bare.on else player.max_health() * HIM, false, "Spikes")
	_level.sound(&"hit", ground)
	queue_redraw()
	return caught


## A place on the plate, by its own two sides: (-1, -1) and (1, 1) are opposite corners.
func _corner(x: float, y: float) -> Vector2:
	return Iso.to_screen(Vector2(x - y, x + y) * REACH / 2.0)


func _draw() -> void:
	var plate := PackedVector2Array([_corner(-1, -1), _corner(1, -1), _corner(1, 1), _corner(-1, 1)])
	draw_colored_polygon(plate, STONE)
	if state == State.ARMED:
		# It glows brighter as the spikes come nearer.
		draw_colored_polygon(plate, Color(WARN, 0.25 + 0.45 * (1.0 - _left / WAIT)))
	plate.append(plate[0])
	draw_polyline(plate, WARN if state == State.ARMED else EDGE, 2.0)
	for x: int in 3:
		for y: int in 3:
			var at := _corner((x - 1) * 0.6, (y - 1) * 0.6)
			if state == State.UP:
				draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 2), at + Vector2(5, 2), at + Vector2(0, -26)]), IRON)
				draw_line(at + Vector2(0, -26), at + Vector2(-5, 2), Color.WHITE, 1.0)
			else:
				draw_circle(at, 3.5, HOLE)
