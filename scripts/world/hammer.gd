class_name Hammer
extends Node2D
## Thrown projectile. After a hit it passes through, then jumps to the next enemy, then flies
## back to the player, as far as its skill allows.

const SPEED := 640.0
const RANGE := 620.0
const CHAIN_RANGE := 260.0
## How far it flies on after its last hit before it turns back.
const OVERSHOOT := 110.0
const CATCH_RANGE := 24.0
## Drawn above the ground, at chest height.
const LIFT := Vector2(0, -26)
## Points in the trail and pixels between them. Counted by distance, so the trail
## keeps its length during a freeze and at any frame rate.
const TRAIL := 10
const TRAIL_STEP := 10.0
## Of the glow around it.
const HALO := 40.0
## How fast one that is locked on turns after its enemy, in radians a second, and how much faster each second: it always
## gets there and never circles.
const TURN := 7.0
const TURN_MORE := 45.0
## How far it looks for another when the one it flew at is gone.
const SEEK := 240.0
## The dark rim around the spear.
const SPEAR_EDGE := Color(0.05, 0.1, 0.2, 0.9)
## Its own dice, so looks never change how a fight plays out.
static var _rng := RandomNumberGenerator.new()

var _level: Level
var _use: SkillUse
var _spec: SkillSpec
var _ground: Vector2
var _direction: Vector2
## Whom it is locked on to: it strikes no one else on the way. Null for one that flies straight at whatever is there.
var _target: Variant = null
var _locks := false
var _age := 0.0
var _distance_left := RANGE
var _chains_left: int
var _pierces_left: int
## Past its last hit. It hits nothing until it turns.
var _spent := false
var _returning := false
var _hit: Array[Draugr] = []
## Where it just was on screen, newest last.
var _trail: PackedVector2Array = []


static func create(level: Level, use: SkillUse, at: Vector2, direction: Vector2, target: Draugr = null) -> Hammer:
	var hammer := Hammer.new()
	hammer._level = level
	hammer._use = use
	hammer._spec = use.spec
	hammer._ground = at
	hammer._direction = direction
	hammer._target = target
	hammer._locks = target != null
	hammer._chains_left = use.spec.chains
	hammer._pierces_left = use.spec.pierces
	hammer.material = Iso.glow()
	hammer.position = Iso.to_screen(at) + LIFT
	hammer._trail.append(hammer.position)
	hammer.add_child(Glow.halo(use.spec.rune.color.lightened(0.2), HALO, 0.45))
	return hammer


func _process(delta: float) -> void:
	var step := SPEED * delta
	if _returning:
		var home := _level.player.ground
		if _ground.distance_to(home) <= step + CATCH_RANGE:
			queue_free()
			return
		_direction = _ground.direction_to(home)
	elif _locks and not _spent:
		_follow(delta)
	_ground += _direction * step
	_distance_left -= step
	position = Iso.to_screen(_ground) + LIFT
	while position.distance_to(_trail[-1]) >= TRAIL_STEP:
		_trail.append(_trail[-1].move_toward(position, TRAIL_STEP))
	while _trail.size() > TRAIL:
		_trail.remove_at(0)
	# A spear flies point first; a hammer spins.
	rotation = (Iso.to_screen(_ground + _direction) - Iso.to_screen(_ground)).angle() if is_spear(_spec.rune) else rotation + delta * 18.0
	queue_redraw()
	if _level.map.is_blocked(_ground):
		_ground -= _direction * step
		_turn_back()
		return
	if _distance_left <= 0.0 and not _returning:
		_turn_back()
		return
	if _spent:
		return
	var target := _touched()
	if target != null:
		_strike(target)


func _draw() -> void:
	_draw_trail()
	# Drawn around the origin so it spins in place.
	draw_circle(Vector2.ZERO, 15.0, Color(_spec.rune.color, 0.25))
	if is_spear(_spec.rune):
		# Dark under it all, so pale ice reads on a pale floor.
		draw_line(Vector2(-23, 0), Vector2(8, 0), SPEAR_EDGE, 7.0)
		draw_colored_polygon(PackedVector2Array([Vector2(3, -10), Vector2(31, 0), Vector2(3, 10)]), SPEAR_EDGE)
		draw_line(Vector2(-22, 0), Vector2(8, 0), Color(0.55, 0.36, 0.2), 4.0)
		# A head of ice for the ice spear, of iron for any other.
		var icy := _spec.rune.element == &"ice"
		draw_colored_polygon(PackedVector2Array([Vector2(5, -7), Vector2(27, 0), Vector2(5, 7)]), Color(0.8, 0.95, 1.0) if icy else Color(0.86, 0.86, 0.9))
		draw_line(Vector2(7, 0), Vector2(24, 0), Color(0.45, 0.75, 1.0) if icy else Color(0.55, 0.56, 0.64), 2.0)
		if _spec.parts.has(&"fire"):
			draw_circle(Vector2(10, 0), 4.0, Element.COLORS[&"fire"])
		return
	draw_line(Vector2(0, -3), Vector2(0, 14), Color(0.55, 0.36, 0.2), 4.0)
	draw_rect(Rect2(-10, -11, 20, 10), Color(0.75, 0.85, 1.0))
	if _spec.parts.has(&"fire"):
		draw_circle(Vector2(0, -6), 5.0, Element.COLORS[&"fire"])
	if _spec.parts.has(&"ice"):
		draw_rect(Rect2(-10, -11, 20, 10), Color(0.6, 1.0, 1.0), false, 3.0)


## How wide the streak behind a thrown thing starts: a spear's is thin, a hammer's broad.
static func trail_width(rune: Rune) -> float:
	return 6.0 if is_spear(rune) else 16.0


## Whether this skill's thrown thing is a spear and not a hammer.
static func is_spear(rune: Rune) -> bool:
	return rune.tags.has(&"spear")


## A streak with lightning flickering along it.
func _draw_trail() -> void:
	# The hammer spins, the trail must not.
	draw_set_transform(Vector2.ZERO, -rotation)
	var last := Vector2.ZERO
	var spark := Vector2.ZERO
	var wide := trail_width(_spec.rune)
	for i: int in range(_trail.size() - 1, -1, -1):
		var share := float(i + 1) / TRAIL
		var at := _trail[i] - position
		draw_line(last, at, Color(_spec.rune.color.lightened(0.3), 0.6 * share), wide * share)
		if is_spear(_spec.rune):
			# A thin wake with flecks of frost falling off it: no lightning runs along a spear.
			var fleck := at + Vector2(0, (4.0 if i % 2 == 0 else -5.0) + (1.0 - share) * 6.0)
			if _spec.rune.element == &"ice":
				draw_rect(Rect2(fleck - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.9, 0.97, 1.0, share * 0.8))
			last = at
			continue
		var jump := at + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9))
		draw_line(spark, jump, Color(0.9, 0.97, 1.0, share), 2.5)
		last = at
		spark = jump
	draw_set_transform(Vector2.ZERO)


## Whom it hits here. Locked on, that is its own enemy alone.
func _touched() -> Draugr:
	if _returning or not _has_target():
		return _level.nearest_enemy(_ground, _spec.radius, _hit)
	var target := _target as Draugr
	# A step is long, so that one it flew over in this frame counts too.
	var passed := Geometry2D.get_closest_point_to_segment(target.ground, _ground - _direction * SPEED * get_process_delta_time(), _ground)
	return target if passed.distance_to(target.ground) <= _spec.radius + target.radius else null


func _has_target() -> bool:
	return is_instance_valid(_target) and (_target as Draugr).health > 0.0 and _level.enemies.has(_target)


func _follow(delta: float) -> void:
	_age += delta
	if not _has_target():
		_target = _level.nearest_enemy(_ground, SEEK, _hit)
		if _target == null:
			return
	var way := _ground.direction_to((_target as Draugr).ground)
	_direction = _direction.rotated(clampf(_direction.angle_to(way), -(TURN + TURN_MORE * _age) * delta, (TURN + TURN_MORE * _age) * delta))


func _strike(target: Draugr) -> void:
	_hit.append(target)
	var crit := _level.player.rolls_crit(_spec.crit_chance)
	_use.strike(target, Player.crit_parts(_spec.parts) if crit else _spec.parts, _direction * 90.0, _direction * 90.0, crit)
	_level.player.heal(_use.healing())
	if _returning:
		return
	if _pierces_left > 0:
		_pierces_left -= 1
		# On to another: locked on this one still, it would strike it again and again.
		_target = null
		return
	var next: Draugr = null
	if _chains_left > 0:
		_chains_left -= 1
		next = _level.nearest_enemy(_ground, CHAIN_RANGE, _hit)
	if next == null:
		_end_flight()
		return
	_target = next
	_direction = _ground.direction_to(next.ground)
	_distance_left = CHAIN_RANGE * 1.5


func _end_flight() -> void:
	if not _spec.returns:
		queue_free()
		return
	_spent = true
	_distance_left = OVERSHOOT


## On the way back it can hit everyone once more. A wall in the way stops it.
func _turn_back() -> void:
	if _returning or not _spec.returns:
		queue_free()
		return
	_returning = true
	_spent = false
	_hit.clear()
