class_name Warlock
extends Draugr
## A worker of seidr. She stands back and does two things in turn: a bolt at the hunter along a line
## she shows first, and a mending of every wounded enemy near her, seen as a green ring. Left alone
## she undoes his work, so she is the one to reach first. Frail, and she heals neither herself nor a boss.

const COMFORT := 340.0
const TOO_CLOSE := 200.0
const BACK_OFF := 0.8
const RANGE := 460.0
const CAST := 0.7
## For this long before the bolt the aim no longer follows him.
const LOCK_TIME := 0.25
const BOLT_REST := 2.6
const BOLT_SPEED := 330.0
const MEND_REST := 4.5
const MEND_REACH := 230.0
## Of each one's full health, a mending.
const MEND_SHARE := 0.3
const FRAILER := 0.75
const HARDER := 1.4
const GLOW := Color(0.55, 1.25, 0.7)
const AIM_COLOR := Color(0.4, 1.0, 0.5)

var _bolt_left := 0.0
var _mend_left := 0.0
var _aim := Vector2.RIGHT
var _aim_line := Node2D.new()


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Seidkonur"
	tip = "They mend the others and cast at you. Kill them first."
	kind_name = "Seidkona"
	max_health *= FRAILER
	health = max_health
	damage *= HARDER
	_bolt_left = randf_range(0.6, 1.8)
	_mend_left = randf_range(2.0, MEND_REST)
	_aim_line.z_index = -1
	_aim_line.material = Iso.glow()
	_aim_line.draw.connect(_draw_aim)
	add_child(_aim_line)


func _process(delta: float) -> void:
	super(delta)
	_aim_line.queue_redraw()


## The wounded she could mend now: awake, near, not herself, not a boss.
func wounded() -> Array[Draugr]:
	var found: Array[Draugr] = []
	for enemy: Draugr in level.awake:
		if enemy != self and enemy != level.boss and enemy.health > 0.0 and enemy.health < enemy.max_health and enemy.ground.distance_to(ground) <= MEND_REACH:
			found.append(enemy)
	return found


func mend() -> int:
	var mended := wounded()
	for enemy: Draugr in mended:
		enemy.health = minf(enemy.max_health, enemy.health + enemy.max_health * MEND_SHARE)
		level.add_effect(Sparks.create(enemy.position, Vector2(0, -enemy.bar_height * 0.5), Vector2.UP, MendPulse.COLOR, 1.0))
	level.add_effect(MendPulse.create(ground, MEND_REACH))
	level.sound(&"hex", ground)
	return mended.size()


func _think(delta: float) -> void:
	var target := level.player
	if target.is_dead():
		_state = State.CHASE
		return
	var gap := target.ground.distance_to(ground)
	if _state == State.WINDUP:
		_timer -= delta
		if _timer > LOCK_TIME:
			_aim = ground.direction_to(target.ground)
		if _timer <= 0.0:
			_state = State.CHASE
			_bolt_left = BOLT_REST
			var bolt := Arrow.create(level, ground + _aim * radius, _aim, damage, spoken_name())
			bolt._speed = BOLT_SPEED
			bolt.modulate = GLOW
			level.add_effect(bolt)
			level.sound(&"bow_shoot", ground)
		return
	_look(delta)
	_bolt_left -= delta
	_mend_left -= delta
	if _mend_left <= 0.0 and not wounded().is_empty():
		_mend_left = MEND_REST
		mend()
	elif _bolt_left <= 0.0 and _sees_player and gap <= RANGE:
		_state = State.WINDUP
		_timer = CAST
	elif not _sees_player or gap > COMFORT:
		_walk_to_player(delta)
	elif gap < TOO_CLOSE:
		_walk_along(target.ground.direction_to(ground), delta * BACK_OFF)


func _pose() -> Pose:
	return Pose.LIFT if _state == State.WINDUP else Pose.STAND


func _thrust() -> float:
	return 0.0


func _animate() -> void:
	super()
	_body.modulate *= GLOW


func _draw_aim() -> void:
	if _state != State.WINDUP or health <= 0.0:
		return
	var is_set := _timer <= LOCK_TIME
	var way := Iso.to_screen(_aim)
	_aim_line.draw_line(way * radius, way * RANGE, Color(AIM_COLOR, 0.85 if is_set else 0.15 + 0.35 * (1.0 - _timer / CAST)), 3.0 if is_set else 2.0)
