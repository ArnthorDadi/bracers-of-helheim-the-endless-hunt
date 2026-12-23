class_name Hammer
extends Node2D
## Thrown projectile. With chains left, it jumps to the next enemy after a hit.

const SPEED := 640.0
const RANGE := 620.0
const CHAIN_RANGE := 260.0
## Drawn above the ground, at chest height.
const LIFT := Vector2(0, -26)

var _level: Level
var _spec: SkillSpec
var _ground: Vector2
var _direction: Vector2
var _distance_left := RANGE
var _chains_left: int
var _hit: Array[Draugr] = []


static func create(level: Level, spec: SkillSpec, at: Vector2, direction: Vector2) -> Hammer:
	var hammer := Hammer.new()
	hammer._level = level
	hammer._spec = spec
	hammer._ground = at
	hammer._direction = direction
	hammer._chains_left = spec.chains
	hammer.material = Iso.glow()
	hammer.position = Iso.to_screen(at) + LIFT
	return hammer


func _process(delta: float) -> void:
	var step := SPEED * delta
	_ground += _direction * step
	_distance_left -= step
	position = Iso.to_screen(_ground) + LIFT
	rotation += delta * 18.0
	if _distance_left <= 0.0 or _level.map.is_blocked(_ground):
		queue_free()
		return
	var target := _level.nearest_enemy(_ground, _spec.radius, _hit)
	if target != null:
		_strike(target)


func _draw() -> void:
	# Drawn around the origin so it spins in place.
	draw_circle(Vector2.ZERO, 15.0, Color(_spec.rune.color, 0.25))
	draw_line(Vector2(0, -3), Vector2(0, 14), Color(0.55, 0.36, 0.2), 4.0)
	draw_rect(Rect2(-10, -11, 20, 10), Color(0.75, 0.85, 1.0))
	if _spec.parts.has(&"fire"):
		draw_circle(Vector2(0, -6), 5.0, Color(1.0, 0.5, 0.15))


func _strike(target: Draugr) -> void:
	_hit.append(target)
	target.take_hit(_spec.parts, _direction * 90.0)
	if _chains_left <= 0:
		queue_free()
		return
	_chains_left -= 1
	var next := _level.nearest_enemy(_ground, CHAIN_RANGE, _hit)
	if next == null:
		queue_free()
		return
	_direction = _ground.direction_to(next.ground)
	_distance_left = CHAIN_RANGE * 1.5
