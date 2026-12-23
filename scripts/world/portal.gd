class_name Portal
extends Node2D
## Way to the next map. Waits a moment so the boss's loot isn't left behind by accident.

const REACH := 34.0
const DELAY := 2.5

var ground: Vector2
var _level: Level
var _age := 0.0
## The player must step out of the portal before it can take them.
var _armed := false


static func create(level: Level, at: Vector2) -> Portal:
	var portal := Portal.new()
	portal._level = level
	portal.ground = at
	portal.position = Iso.to_screen(at)
	portal.material = Iso.glow()
	return portal


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	var inside := ground.distance_to(_level.player.ground) < REACH
	if not inside:
		_armed = true
	elif _armed and _age > DELAY and not _level.player.is_dead():
		set_process(false)
		_level.finished.emit()


func _draw() -> void:
	var grown := minf(1.0, _age / 0.6)
	draw_set_transform(Vector2.ZERO, 0.0, Iso.SQUASH)
	draw_circle(Vector2.ZERO, 46.0 * grown, Color(0.2, 0.6, 1.0, 0.25))
	draw_set_transform(Vector2(0, -52), 0.0, Vector2(0.6, 1.0))
	draw_circle(Vector2.ZERO, 50.0 * grown, Color(0.05, 0.12, 0.3, 0.9))
	for i: int in 4:
		var turn := _age * (1.5 + i * 0.6)
		draw_arc(Vector2.ZERO, (50.0 - i * 11.0) * grown, turn, turn + 4.4, 32, Color(0.45, 0.85, 1.0, 1.0 - i * 0.18), 4.0)
