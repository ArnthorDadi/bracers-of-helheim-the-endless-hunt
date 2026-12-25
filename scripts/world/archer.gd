class_name Archer
extends Draugr
## Keeps its distance and shoots. Made to be fair: it takes aim in plain view, shoots at where
## the player is and not where he is going, never from outside the screen, and few shoot at once.

## On the ground. Short enough to be on the screen in every direction.
const SHOOT_RANGE := 370.0
## It walks closer than SHOOT_RANGE, so it is not left behind by one step.
const COMFORT := 310.0
const TOO_CLOSE := 150.0
const BACK_OFF := 0.65
const AIM_TIME := 0.65
## For this long before the shot the aim no longer follows him.
const LOCK_TIME := 0.25
const RELOAD := 1.7
const FOLLOW_THROUGH := 0.3
## Archers that may take aim at once, on the whole map.
const MOST_AIMING := 5
## It shoots at where he will be if he keeps going, this share of the way: a straight run is no longer safe.
const LEAD := 0.75
## From this map on a second arrow follows the first after a short draw.
const VOLLEY_FROM := 6
## With Menace.more_kinds.
const EARLY_VOLLEY_FROM := 3
const SECOND_DRAW := 0.4
const HARDER := 1.6
const FRAILER := 0.7
const AIM_COLOR := Color(1.0, 0.35, 0.25)

var _reload_left := 0.0
var _aim := Vector2.RIGHT
## True between the two arrows of a volley.
var _second := false
var _aim_line := Node2D.new()


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Archers"
	kind_name = "%s Archer" % kind_name
	tip = "Step off the red line before they loose."
	max_health *= FRAILER
	health = max_health
	damage *= HARDER
	_reload_left = randf_range(0.2, RELOAD * 0.6)
	_aim_line.z_index = -1
	_aim_line.material = Iso.glow()
	_aim_line.draw.connect(_draw_aim)
	add_child(_aim_line)


func is_aiming() -> bool:
	return _state == State.WINDUP


func _process(delta: float) -> void:
	super(delta)
	_aim_line.queue_redraw()


func _think(delta: float) -> void:
	var target := level.player
	_reload_left -= delta
	match _state:
		State.CHASE:
			if target.is_dead():
				return
			var gap := target.ground.distance_to(ground)
			_look(delta)
			if not _sees_player or gap > COMFORT:
				_walk_to_player(delta)
			elif gap < TOO_CLOSE:
				_walk_along(target.ground.direction_to(ground), delta * BACK_OFF)
			if _reload_left <= 0.0 and _sees_player and gap <= SHOOT_RANGE and level.archers_aiming() < MOST_AIMING:
				_state = State.WINDUP
				_timer = AIM_TIME
				level.sound(&"bow_draw", ground)
		State.WINDUP:
			_timer -= delta
			if _timer > LOCK_TIME:
				_aim = ground.direction_to(aim_point())
			if target.is_dead():
				_state = State.CHASE
			elif _timer <= 0.0:
				_state = State.RECOVER
				_timer = FOLLOW_THROUGH
				_reload_left = RELOAD * randf_range(0.85, 1.2)
				level.sound(&"bow_shoot", ground)
				level.add_effect(Arrow.create(level, ground + _aim * radius, _aim, damage, spoken_name()))
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0 and level.depth >= (EARLY_VOLLEY_FROM if Menace.kinds(level.depth) else VOLLEY_FROM) and not _second and not target.is_dead():
				_second = true
				_state = State.WINDUP
				_timer = SECOND_DRAW
				level.sound(&"bow_draw", ground)
			elif _timer <= 0.0:
				_second = false
				_state = State.CHASE


## Where the arrow is sent: ahead of him, by the time it needs to get there.
func aim_point() -> Vector2:
	var target := level.player
	return target.ground + target.heading() * LEAD * target.ground.distance_to(ground) / Arrow.SPEED


func _pose() -> Pose:
	match _state:
		State.WINDUP:
			return Pose.COIL
		State.RECOVER:
			return Pose.CLAW
	return Pose.STAND


## Leans back as it draws the bow. It never lunges.
func _thrust() -> float:
	return -0.4 * (1.0 - _timer / AIM_TIME) if _state == State.WINDUP else 0.0


## Where the arrow will go. It turns bright once the aim is set.
func _draw_aim() -> void:
	if _state != State.WINDUP or health <= 0.0:
		return
	var is_set := _timer <= LOCK_TIME
	var drawn := 1.0 - _timer / AIM_TIME
	var way := Iso.to_screen(_aim)
	var color := Color(AIM_COLOR, 0.85 if is_set else 0.15 + 0.35 * drawn)
	_aim_line.draw_line(way * radius, way * SHOOT_RANGE, color, 3.0 if is_set else 2.0)
