class_name FireTrail
extends Node2D
## Fire on the ground where he dodged. It burns whoever of the dead stands in it, or, where Garm has charged, him.

const LIFE := 2.0
const TICK := 0.4
const WIDTH := 34.0
const COLOR := Element.COLORS[&"fire"]

var _level: Fight
var _damage: float
## Whose fire it is when it burns the hunter. Empty for his own.
var _whose := ""
## The weapon that lit it, for the run's tally. Empty when none did.
var hand := &""
## Whether a burn keeps other blows from him for a moment, as a blow does.
var spares := true
## Seconds each flame burns.
var life := LIFE
## Each is [place on the ground, seconds since it was lit].
var _flames: Array[Array] = []
var _tick_left := 0.0
var _age := 0.0


## `damage` is what an enemy takes that stands in the fire until it goes out.
static func create(level: Fight, damage: float) -> FireTrail:
	var trail := FireTrail.new()
	trail._level = level
	trail._damage = damage * TICK / LIFE
	trail.material = Iso.glow()
	# On the floor, under everything that walks.
	trail.z_index = -1
	return trail


## A boss's: each time it burns the hunter it takes `damage`.
static func create_his(level: Fight, damage: float, whose: String) -> FireTrail:
	var trail := create(level, damage)
	trail._damage = damage
	trail._whose = whose
	return trail


## Burns nobody for so many seconds.
func wait(seconds: float) -> void:
	_tick_left = seconds


func light(at: Vector2) -> void:
	_flames.append([at, 0.0])


func _process(delta: float) -> void:
	_age += delta
	for flame: Array in _flames:
		flame[1] += delta
	_flames = _flames.filter(func(flame: Array) -> bool: return flame[1] < life)
	if _flames.is_empty():
		queue_free()
		return
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left = TICK
		_burn()
	queue_redraw()


## Once for each enemy, however many flames touch it.
func _burn() -> void:
	if _whose != "":
		var player := _level.player
		if not player.is_dead() and not player.is_dodging() and _flames.any(func(flame: Array) -> bool: return player.ground.distance_to(flame[0]) < WIDTH):
			if spares:
				player.take_damage(_damage, false, _whose, &"fire")
			else:
				player.burn(_damage, _whose)
		return
	_level.player.hand = hand
	for enemy: Draugr in _level.enemies.duplicate():
		if _flames.any(func(flame: Array) -> bool: return enemy.ground.distance_to(flame[0]) < WIDTH + enemy.radius):
			enemy.take_hit({&"fire": _damage}, Vector2.ZERO)
	_level.player.hand = RunTally.NO_HAND


func _draw() -> void:
	for i: int in _flames.size():
		var at := Iso.to_screen(_flames[i][0])
		var left := minf(1.0, (life - float(_flames[i][1])) / 0.7)
		var sway := sin(_age * 9.0 + i * 2.1)
		draw_set_transform(at, 0.0, Iso.SQUASH)
		draw_circle(Vector2.ZERO, WIDTH * left, Color(COLOR, 0.16 * left))
		draw_set_transform(at)
		for tongue: int in 3:
			var foot := Vector2((tongue - 1) * 13.0, (tongue % 2) * 5.0)
			var tall := (20.0 + 7.0 * sin(_age * 11.0 + i + tongue * 2.0)) * left
			draw_colored_polygon([foot + Vector2(-6, 0) * left, foot + Vector2(6, 0) * left, foot + Vector2(sway * 4.0, -tall - 1.0)], Color(COLOR, 0.75 * left))
			draw_colored_polygon([foot + Vector2(-3, 0) * left, foot + Vector2(3, 0) * left, foot + Vector2(sway * 2.0, -tall * 0.55 - 1.0)], Color(1.0, 0.9, 0.5, 0.9 * left))
	draw_set_transform(Vector2.ZERO)
