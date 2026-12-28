class_name Spearman
extends Draugr
## A draugr with a spear, who does not need to come close. He plants his feet, a strip on the ground shows where the
## point will go, and he thrusts down it with a step forward. The strip does not follow the hunter: one step to the side
## is enough, and after a thrust he stands open.

## He plants his feet from this far.
const THRUST_FROM := 135.0
## How far the point goes from where he stood, and half as wide as the strip is.
const THRUST_REACH := 172.0
const HALF_WIDTH := 15.0
const AIM_TIME := 0.58
## The last part of it, in which he thrusts and steps forward so far.
const THRUST_TIME := 0.09
const STEP_FORWARD := 48.0
## He stops this far short of him.
const APART := 62.0
const OPEN_TIME := 0.85
## Before he may plant his feet again.
const REST := 0.9
## On the whole map, about to thrust at once.
const MOST_THRUSTING := 3
const WOOD := Color(0.42, 0.29, 0.18)
const IRON := Color(0.78, 0.84, 0.88)
const BINDING := Color(0.62, 0.2, 0.16)

static var _picture: ImageTexture

var _from := Vector2.ZERO
var _way := Vector2.RIGHT
## How far he steps this time: never into the hunter.
var _step_long := 0.0
var _rest := 0.0
var _lane: Lane
var _spear := Sprite2D.new()


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	kind_name = "%s Spearman" % kind_name
	tip_title = "Spearmen"
	tip = "They thrust straight ahead. Step to the side, then strike."
	_rest = randf_range(0.1, 0.8)


func _ready() -> void:
	_spear.texture = _spear_picture()
	_body.add_child(_spear)
	super()


## Drawn once, in a frame as large as those of his body: that is what his paper edge is cut for.
static func _spear_picture() -> ImageTexture:
	if _picture == null:
		var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		image.fill_rect(Rect2i(0, 15, 25, 2), WOOD)
		image.fill_rect(Rect2i(21, 14, 3, 4), BINDING)
		image.fill_rect(Rect2i(24, 13, 3, 6), IRON)
		image.fill_rect(Rect2i(27, 14, 3, 4), IRON)
		image.fill_rect(Rect2i(30, 15, 2, 2), IRON)
		_picture = ImageTexture.create_from_image(image)
	return _picture


func is_thrusting() -> bool:
	return _state == State.WINDUP


func _think(delta: float) -> void:
	var target := level.player
	_rest = maxf(0.0, _rest - delta)
	match _state:
		State.CHASE:
			if target.is_dead():
				return
			var gap := target.ground.distance_to(ground)
			if gap > THRUST_FROM * 0.8 or not level.map.has_line(ground, target.ground):
				_walk_to_player(delta)
			if _rest <= 0.0 and gap <= THRUST_FROM and level.spearmen_thrusting() < MOST_THRUSTING and level.map.has_line(ground, target.ground):
				_plant()
		State.WINDUP:
			_timer -= delta
			if _timer <= THRUST_TIME:
				var share := clampf(1.0 - _timer / THRUST_TIME, 0.0, 1.0)
				ground = level.map.constrain(_from + _way * _step_long * share, radius)
			else:
				# A blow can push him while he aims. He still thrusts down the strip.
				ground = ground.lerp(_from, 1.0 - exp(-14.0 * delta))
			if _timer <= 0.0:
				_strike()
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.CHASE
				_rest = REST


func _plant() -> void:
	_state = State.WINDUP
	_timer = AIM_TIME
	_from = ground
	_way = ground.direction_to(level.player.ground)
	_step_long = clampf(ground.distance_to(level.player.ground) - APART, 0.0, STEP_FORWARD)
	if _way == Vector2.ZERO:
		_way = Vector2.RIGHT
	_lane = Lane.create(_from, _from + _way * THRUST_REACH, HALF_WIDTH, AIM_TIME / maxf(0.01, ailments.speed_factor()))
	level.add_effect(_lane)
	level.sound(&"bow_draw", ground)


func _strike() -> void:
	_state = State.RECOVER
	_timer = OPEN_TIME
	var target := level.player
	var end := _from + _way * THRUST_REACH
	level.sound(&"swipe", ground)
	level.add_effect(Thrust.create(ground, end))
	if is_instance_valid(_lane):
		_lane.queue_free()
	if target.is_dead() or target.is_dodging():
		return
	if Geometry2D.get_closest_point_to_segment(target.ground, _from, end).distance_to(target.ground) <= HALF_WIDTH + 6.0 and level.map.has_line(ground, target.ground):
		target.take_damage(damage, elite_name != "", spoken_name())


func _pose() -> Pose:
	if _state == State.WINDUP:
		return Pose.COIL if _timer > THRUST_TIME else Pose.CLAW
	if _state == State.RECOVER and OPEN_TIME - _timer < 0.4:
		return Pose.CLAW
	return Pose.STAND


## He draws back as he aims, and throws himself after the point.
func _thrust() -> float:
	if _state == State.WINDUP:
		if _timer < THRUST_TIME:
			return lerpf(1.0, -1.0, _timer / THRUST_TIME)
		return -ease((AIM_TIME - _timer) / (AIM_TIME - THRUST_TIME), 0.4)
	if _state == State.RECOVER:
		return 1.0 - smoothstep(0.15, 0.6, OPEN_TIME - _timer)
	return 0.0


func _animate() -> void:
	super()
	var facing := 1.0 if _body.scale.x >= 0.0 else -1.0
	# On the shoulder as he walks, levelled at the strip as he aims, and out at arm's length after the thrust.
	var held := -PI / 2.0 + 0.3
	var way := Iso.to_screen(_way).normalized()
	if _state != State.CHASE:
		facing = 1.0 if _way.x >= 0.0 else -1.0
		_body.scale.x = absf(_body.scale.x) * facing
	# His body leans as he draws back: the spear does not lean with it.
	var in_hand := way.rotated(-_body.rotation)
	var levelled := Vector2(in_hand.x * facing, in_hand.y).angle()
	var share := 0.0
	var out := 0.0
	if _state == State.WINDUP:
		share = clampf((AIM_TIME - _timer) / 0.16, 0.0, 1.0)
		out = -7.0 * share if _timer > THRUST_TIME else lerpf(15.0, -7.0, clampf(_timer / THRUST_TIME, 0.0, 1.0))
	elif _state == State.RECOVER:
		var after := OPEN_TIME - _timer
		share = 1.0 - smoothstep(0.4, 0.75, after)
		out = 15.0 * (1.0 - smoothstep(0.12, 0.5, after))
	_spear.rotation = lerp_angle(held, levelled, share)
	_spear.position = Vector2(5.0, -15.0).lerp(Vector2(2.0, -13.0), share) + Vector2.from_angle(_spear.rotation) * out
	# Behind him when he points it up the screen.
	_spear.show_behind_parent = share > 0.5 and way.y < -0.3


func _leave_body(fling: Vector2) -> void:
	if is_instance_valid(_lane):
		_lane.queue_free()
	super(fling)
