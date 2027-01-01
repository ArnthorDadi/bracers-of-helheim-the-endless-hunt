class_name Portal
extends Node2D
## Way home, or from there to a map.

const REACH := 34.0
## On a map it waits, so the boss's loot isn't left behind by accident. His loot is out after LastLight.GATHER
## (0.55 s); at 2.5 s a hunter who stood near waited on the portal for most of the way on.
const DELAY := 1.5
const TAKE_TIME := 0.55
## Its middle above the ground, on the screen.
const HEIGHT := 52.0

var ground: Vector2
var _level: Level
var _age := 0.0
var _delay := DELAY
## The player must step out of the portal before it can take them.
var _armed := false
## Seconds since it took the player, or below 0.
var _taking := -1.0
var _from: Vector2


static func create(level: Level, at: Vector2, delay := DELAY) -> Portal:
	var portal := Portal.new()
	portal._level = level
	portal._delay = delay
	portal.ground = at
	portal.position = Iso.to_screen(at)
	portal.material = Iso.glow()
	return portal


func _process(delta: float) -> void:
	queue_redraw()
	if is_taking():
		_taking += delta
		# Spins up.
		_age += delta * (1.0 + 5.0 * taken_share())
		_level.player.pull_in(_from.lerp(ground, smoothstep(0.0, 0.6, taken_share())), taken_share(), HEIGHT)
		if _taking >= TAKE_TIME:
			set_process(false)
			_level.finished.emit()
		return
	_age += delta
	var inside := ground.distance_to(_level.player.ground) < REACH
	if not inside:
		_armed = true
	# Not while the boss still has something to lay out for him: a new map would forget it.
	elif _armed and _age > _delay and not _level.player.is_dead() and not _level.picks_wait():
		_taking = 0.0
		_from = _level.player.ground
		# Now, not next frame, or an enemy could still strike him down on his way.
		_level.player.pull_in(_from, 0.0, HEIGHT)
		_level.leaving.emit()
		_level.player.camera.look(position - Vector2(0, HEIGHT), 0.3, TAKE_TIME)
		Sound.play(&"portal_enter")


func is_taking() -> bool:
	return _taking >= 0.0


## From 0 to 1 while the player goes in.
func taken_share() -> float:
	return clampf(_taking / TAKE_TIME, 0.0, 1.0)


func _draw() -> void:
	var grown := minf(1.0, _age / 0.6) * (1.0 + 0.3 * sin(taken_share() * PI))
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 46.0 * grown, Color(0.2, 0.6, 1.0, 0.25))
	draw_set_transform(Vector2(0, -HEIGHT), 0.0, Vector2(0.6, 1.0))
	draw_circle(Vector2.ZERO, 50.0 * grown, Color(0.05, 0.12, 0.3, 0.9))
	for i: int in 4:
		var turn := _age * (1.5 + i * 0.6)
		draw_arc(Vector2.ZERO, (50.0 - i * 11.0) * grown, turn, turn + 4.4, 32, Color(0.45, 0.85, 1.0, 1.0 - i * 0.18), 4.0)
