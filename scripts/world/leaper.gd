class_name Leaper
extends Draugr
## A lean draugr that does not walk the last stretch. From well out of reach he crouches, a ring shows
## where he will come down, and he jumps onto that spot: where the player stood when he crouched.
## Standing still or backing away in a line is what he punishes; a step aside is enough. Close up he
## claws like any other, and after a jump he has to gather himself before the next.

const FRAILER := 0.8
const HARDER := 1.5
const FASTER := 1.1
## He jumps from this far, and no nearer: up close he claws.
const LEAP_FROM := 150.0
const LEAP_TO := 400.0
const CROUCH_TIME := 0.6
const AIR_TIME := 0.42
const LEAP_HEIGHT := 70.0
## Around where he lands. The ring shows this.
const LANDING := 52.0
## Before he may crouch again.
const REST := 3.5
## On the whole map, crouching or in the air at once.
const MOST_LEAPING := 2
const DUST := Color(0.75, 0.7, 0.6)

var _leaping := false
var _rest := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _ring: LandingRing


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	tip_title = "Leapers"
	tip = "They jump to where you stand. Step out of the ring."
	kind_name = "%s Leaper" % kind_name
	max_health *= FRAILER
	health = max_health
	damage *= HARDER
	_speed *= FASTER
	# The first comes a little later, so a pack does not open with it.
	_rest = randf_range(0.4, 1.6)


func is_leaping() -> bool:
	return _leaping


func _think(delta: float) -> void:
	if _leaping:
		_jump(delta)
		return
	_rest = maxf(0.0, _rest - delta)
	var target := level.player
	var gap := target.ground.distance_to(ground)
	if _state == State.CHASE and _rest <= 0.0 and not target.is_dead() and gap >= LEAP_FROM and gap <= LEAP_TO \
			and level.leapers_leaping() < MOST_LEAPING and level.map.has_line(ground, target.ground):
		_crouch()
		return
	super(delta)


func _crouch() -> void:
	_leaping = true
	_state = State.WINDUP
	_timer = CROUCH_TIME + AIR_TIME
	_from = ground
	_to = level.map.constrain(level.player.ground, 10.0)
	_ring = LandingRing.create(_to, LANDING, CROUCH_TIME + AIR_TIME)
	level.add_effect(_ring)
	level.sound(&"wolf_growl", ground)


func _jump(delta: float) -> void:
	_timer -= delta
	if _timer > AIR_TIME:
		# A blow can push him while he crouches. He still lands where the ring is.
		_from = ground
		return
	ground = _from.lerp(_to, clampf(1.0 - _timer / AIR_TIME, 0.0, 1.0))
	if _timer > 0.0:
		return
	_leaping = false
	_state = State.RECOVER
	_timer = RECOVER
	_rest = REST
	var target := level.player
	GroundCrack.smash(level, ground, LANDING, DUST)
	level.sound(&"land", ground)
	if not target.is_dead() and not target.is_dodging() and target.ground.distance_to(ground) <= LANDING + 8.0:
		target.take_damage(damage, elite_name != "", spoken_name())
		target.camera.shake(3.0)


func _in_air() -> bool:
	return _leaping and _timer <= AIR_TIME


func _pose() -> Pose:
	if _leaping:
		return Pose.LIFT if _in_air() else Pose.COIL
	return super()


func _thrust() -> float:
	return 0.0 if _leaping else super()


func _animate() -> void:
	super()
	if not _leaping:
		return
	var facing := 1.0 if _to.x >= _from.x else -1.0
	_body.scale.x = absf(_body.scale.x) * facing
	if _in_air():
		var risen := sin(clampf(1.0 - _timer / AIR_TIME, 0.0, 1.0) * PI)
		_body.position.y = -LEAP_HEIGHT * risen
		_bar.position.y = -bar_height - LEAP_HEIGHT * risen
	else:
		# He sinks into the crouch and reddens as the jump comes.
		var sunk := 1.0 - (_timer - AIR_TIME) / CROUCH_TIME
		_body.scale.y *= 1.0 - 0.28 * sunk
		_body.modulate = _body.modulate.lerp(ANGER, 0.6 * sunk)


func _leave_body(fling: Vector2) -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	super(fling)
