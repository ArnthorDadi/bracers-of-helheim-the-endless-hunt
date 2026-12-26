class_name Hexer
extends Draugr
## Stands back and lays a curse under the player, again and again. The circle goes off a
## moment later, so whoever keeps moving is safe from him, and whoever stands and fights is not.

const COMFORT := 330.0
const TOO_CLOSE := 220.0
const BACK_OFF := 0.8
const RANGE := 470.0
## Arms up before the curse is laid.
const CAST := 0.5
const REST := 3.2
const FRAILER := 0.8
const HARDER := 1.3

var _rest_left := 0.0
var _curse: Curse


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Hexers"
	tip = "They lay a curse under you. Step out of the circle, and kill them to end it."
	kind_name = "Hexer"
	shard_worth = Growth.RARE
	max_health *= FRAILER
	health = max_health
	damage *= HARDER
	_rest_left = randf_range(0.8, 2.0)


func _think(delta: float) -> void:
	var target := level.player
	if target.is_dead():
		_state = State.CHASE
		return
	var gap := target.ground.distance_to(ground)
	if _state == State.WINDUP:
		_timer -= delta
		if _timer <= 0.0:
			_state = State.CHASE
			_rest_left = REST
			_curse = Curse.create(level, target.ground, damage, spoken_name())
			level.add_effect(_curse)
			level.sound(&"hex", target.ground)
		return
	_look(delta)
	_rest_left -= delta
	if _rest_left <= 0.0 and _sees_player and gap <= RANGE:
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


## His curse ends with him.
func _leave_body(fling: Vector2) -> void:
	if is_instance_valid(_curse):
		_curse.queue_free()
	super(fling)
