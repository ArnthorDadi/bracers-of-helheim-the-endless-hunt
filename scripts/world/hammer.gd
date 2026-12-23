class_name Hammer
extends Node2D
## Thrown projectile. With chains left, it jumps to the next enemy after a hit.

const SPEED := 640.0
const RANGE := 620.0
const CHAIN_RANGE := 260.0
## Drawn above the ground, at chest height.
const LIFT := Vector2(0, -26)
## Points in the trail and pixels between them. Counted by distance, so the trail
## keeps its length during a freeze and at any frame rate.
const TRAIL := 10
const TRAIL_STEP := 10.0
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _level: Level
var _spec: SkillSpec
var _ground: Vector2
var _direction: Vector2
var _distance_left := RANGE
var _chains_left: int
var _hit: Array[Draugr] = []
## Where it just was on screen, newest last.
var _trail: PackedVector2Array = []


static func create(level: Level, spec: SkillSpec, at: Vector2, direction: Vector2) -> Hammer:
	var hammer := Hammer.new()
	hammer._level = level
	hammer._spec = spec
	hammer._ground = at
	hammer._direction = direction
	hammer._chains_left = spec.chains
	hammer.material = Iso.glow()
	hammer.position = Iso.to_screen(at) + LIFT
	hammer._trail.append(hammer.position)
	return hammer


func _process(delta: float) -> void:
	var step := SPEED * delta
	_ground += _direction * step
	_distance_left -= step
	position = Iso.to_screen(_ground) + LIFT
	while position.distance_to(_trail[-1]) >= TRAIL_STEP:
		_trail.append(_trail[-1].move_toward(position, TRAIL_STEP))
	while _trail.size() > TRAIL:
		_trail.remove_at(0)
	rotation += delta * 18.0
	queue_redraw()
	if _distance_left <= 0.0 or _level.map.is_blocked(_ground):
		queue_free()
		return
	var target := _level.nearest_enemy(_ground, _spec.radius, _hit)
	if target != null:
		_strike(target)


func _draw() -> void:
	_draw_trail()
	# Drawn around the origin so it spins in place.
	draw_circle(Vector2.ZERO, 15.0, Color(_spec.rune.color, 0.25))
	draw_line(Vector2(0, -3), Vector2(0, 14), Color(0.55, 0.36, 0.2), 4.0)
	draw_rect(Rect2(-10, -11, 20, 10), Color(0.75, 0.85, 1.0))
	if _spec.parts.has(&"fire"):
		draw_circle(Vector2(0, -6), 5.0, Color(1.0, 0.5, 0.15))


## A streak with lightning flickering along it.
func _draw_trail() -> void:
	# The hammer spins, the trail must not.
	draw_set_transform(Vector2.ZERO, -rotation)
	var last := Vector2.ZERO
	var spark := Vector2.ZERO
	for i: int in range(_trail.size() - 1, -1, -1):
		var share := float(i + 1) / TRAIL
		var at := _trail[i] - position
		draw_line(last, at, Color(_spec.rune.color.lightened(0.3), 0.6 * share), 16.0 * share)
		var jump := at + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9))
		draw_line(spark, jump, Color(0.9, 0.97, 1.0, share), 2.5)
		last = at
		spark = jump
	draw_set_transform(Vector2.ZERO)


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
