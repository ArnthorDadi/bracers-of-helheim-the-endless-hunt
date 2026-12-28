class_name Wolf
extends Draugr
## Hunts in packs of its own kind. Fast and frail. It runs around the player, then crouches and
## leaps along a strip it shows first. It aims at where the player is going, so he has to turn or
## stop. Few leap at once, and each has to rest after a leap.

## Columns of the sprite sheet, made by tools/make_wolf_frames.gd. The gallop starts at RUN.
enum Frame { STAND, RUN, RUN_2, RUN_3, RUN_4, CROUCH, LEAP }

const FRAILER := 0.6
const FASTER := 1.5
const HARDER := 1.8
## How far from the player it runs in circles.
const CIRCLE := 185.0
const POUNCE_FROM := 250.0
const CROUCH_TIME := 0.55
const LEAP_TIME := 0.3
## Past the player, if he stands still.
const BEYOND := 90.0
## It aims at where he will be after this long, if he keeps going.
const LEAD := 0.8
const LEAP_HEIGHT := 34.0
const LANE_WIDTH := 20.0
## How close it must pass to bite him.
const BITE := 26.0
const TIRED := 0.8
## Wolves that may crouch or leap at once, on the whole map.
const MOST_POUNCING := 3
## Of the way around the circle in one gallop.
const GALLOP := 62.0

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _bitten := false
var _side := 1.0
var _heading := 1.0
var _lane: Lane


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Wolves"
	tip = "They leap at where you are heading. Turn when they crouch."
	kind_name = Lore.WOLF
	cry = &"wolf_hurt"
	max_health *= FRAILER
	health = max_health
	damage *= HARDER
	_speed *= FASTER
	bar_height = 62.0
	shard_count = 6
	# He ends up on his back.
	body_middle = 11.0
	lies_at = PI
	_side = 1.0 if randf() < 0.5 else -1.0
	_timer = _pause()


func is_pouncing() -> bool:
	return _state == State.WINDUP


func _think(delta: float) -> void:
	_timer -= delta
	match _state:
		State.CHASE:
			_hunt(delta)
		State.WINDUP:
			if _timer <= LEAP_TIME:
				_leap()
			else:
				# A blow can push it while it crouches. It still lands where it showed.
				_from = ground
		State.RECOVER:
			if _timer <= 0.0:
				_state = State.CHASE
				_timer = _pause()


func _hunt(delta: float) -> void:
	var target := level.player
	if target.is_dead():
		return
	var before := ground
	var gap := target.ground.distance_to(ground)
	_look(delta)
	if not _sees_player or gap > CIRCLE * 1.4:
		_walk_to_player(delta)
	else:
		var away := target.ground.direction_to(ground)
		var way := (away.orthogonal() * _side + away * clampf((CIRCLE - gap) / 40.0, -1.0, 2.5)).normalized()
		if level.map.is_blocked(ground + way * (radius + 14.0)):
			_side = -_side
		_walk_along(way, delta)
	if absf(ground.x - before.x) > 0.3 * ground.distance_to(before):
		_heading = signf(ground.x - before.x)
	if _timer <= 0.0 and _sees_player and gap < POUNCE_FROM and level.wolves_pouncing() < MOST_POUNCING:
		_crouch()


func _crouch() -> void:
	_state = State.WINDUP
	_timer = CROUCH_TIME + LEAP_TIME
	_bitten = false
	_from = ground
	var target := level.map.constrain(level.player.ground + level.player.heading() * LEAD, 10.0)
	_to = _line_end(ground.direction_to(target), ground.distance_to(target) + BEYOND)
	_lane = Lane.create(_from, _to, LANE_WIDTH, CROUCH_TIME / ailments.speed_factor())
	level.add_effect(_lane)
	level.sound(&"wolf_growl", ground)


func _leap() -> void:
	var before := ground
	ground = _from.lerp(_to, clampf(1.0 - _timer / LEAP_TIME, 0.0, 1.0))
	var player := level.player
	var closest := Geometry2D.get_closest_point_to_segment(player.ground, before, ground)
	if not _bitten and not player.is_dodging() and not player.is_dead() and closest.distance_to(player.ground) <= BITE + radius - RADIUS:
		_bitten = true
		var health_before := player.health
		player.take_damage(damage, elite_name != "", spoken_name())
		level.sound(&"swipe", ground)
		_attack_way = Iso.to_screen(_from.direction_to(_to)).normalized()
		_show_swipe(Claw.BLOOD if player.health < health_before else Claw.MISS)
	if _timer <= 0.0:
		_state = State.RECOVER
		_timer = TIRED
		_side = -_side


func _pause() -> float:
	return randf_range(0.7, 2.2)


func _in_air() -> bool:
	return _state == State.WINDUP and _timer <= LEAP_TIME


## The whole animal is in one picture.
func _show_pose() -> void:
	var frame := Frame.STAND
	if _state == State.WINDUP:
		frame = Frame.LEAP if _in_air() else Frame.CROUCH
	elif _walk != _walk_shown:
		frame = (Frame.RUN + int(fposmod(_walk * STRIDE / GALLOP / TAU, 1.0) * STEPS)) as Frame
	_walk_shown = _walk
	if frame != _column:
		_column = frame
		_legs.frame = frame


func _thrust() -> float:
	return 0.0


func _animate() -> void:
	super()
	var facing := _heading
	if _state == State.WINDUP:
		facing = 1.0 if _to.x >= _from.x else -1.0
		_heading = facing
	_body.scale.x = absf(_body.scale.x) * facing
	_body.rotation = _recoil_side * _recoil * 0.3
	var risen := sin(clampf(1.0 - _timer / LEAP_TIME, 0.0, 1.0) * PI) if _in_air() else 0.0
	_body.position.y = -LEAP_HEIGHT * risen
	_bar.position.y = -bar_height - LEAP_HEIGHT * risen
	if _state == State.WINDUP and not _in_air():
		_body.modulate = _body.modulate.lerp(ANGER, 0.5 * (1.0 - (_timer - LEAP_TIME) / CROUCH_TIME))


func _leave_body(fling: Vector2) -> void:
	if is_instance_valid(_lane):
		_lane.queue_free()
	super(fling)
