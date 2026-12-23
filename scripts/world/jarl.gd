class_name Jarl
extends Draugr
## Map boss. Slams around itself, leaps at the player, and raises draugr at 2/3 and 1/3 health.

const TITLE := "Hrodvar, the Barrow Jarl"
const SLAM_RADIUS := 135.0
const SLAM_TIME := 0.85
const LEAP_RADIUS := 110.0
const LEAP_TIME := 1.0
## The last part of the leap, in the air.
const AIR_TIME := 0.4
const REST := 0.5
## How long his axe stays on the ground.
const SMASH_TIME := 0.35
const CROUCH := -0.22
## Time to stretch out when he jumps.
const TAKE_OFF := 0.07
const PAUSE := 1.5
const ROAR_TIME := 0.8
## Draugr he calls each time.
const SUMMONED := 8

var _leaping := false
var _leap_from: Vector2
var _strike_at: Vector2
var _summons_left := 2
## Looks only: he swells while roaring.
var _roar_left := 0.0
## Height of his feet in a leap.
var _lift := 0.0
var _warning: Telegraph


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	max_health = 1000.0 * pow(1.32, level.depth - 1) * level.offer.times(MapOffer.Danger.WRATH, MapOffer.WRATH)
	health = max_health
	damage = 20.0 * pow(1.12, level.depth - 1)
	_speed = 125.0
	radius = 30.0
	knockback_taken = 0.0
	bar_height = 168.0
	hit_flash = 0.25
	fling_taken = 0.35
	recoil_taken = 0.25
	shard_count = 45
	loot_source = Loot.Source.BOSS
	_timer = PAUSE


func spoken_name() -> String:
	return TITLE


func wake() -> void:
	super()
	_roar()


func _process(delta: float) -> void:
	_roar_left = maxf(0.0, _roar_left - delta)
	super(delta)


func _animate() -> void:
	super()
	_body.scale *= 1.0 + 0.22 * sin(_roar_left / ROAR_TIME * PI)
	_body.position.y = -_lift
	_bar.position.y = -bar_height - _lift
	_stretch_body(_stretch())


## He strikes the ground, not the player.
func _thrust() -> float:
	return 0.0


## Axe up before a slam and in a leap, then down on the ground.
func _pose() -> Pose:
	if _state == State.WINDUP and (not _leaping or _timer <= AIR_TIME):
		return Pose.LIFT
	if _state == State.RECOVER and REST - _timer < SMASH_TIME:
		return Pose.SMASH
	return Pose.STAND


## Rears up before a slam, crouches before a leap, and is squashed when either lands.
func _stretch() -> float:
	if _state == State.RECOVER:
		return -0.26 * pow(_timer / REST, 3.0)
	if _state != State.WINDUP:
		return 0.0
	if not _leaping:
		return 0.2 * ease(1.0 - _timer / SLAM_TIME, 0.5)
	if _timer > AIR_TIME:
		return CROUCH * ease(1.0 - (_timer - AIR_TIME) / (LEAP_TIME - AIR_TIME), 0.5)
	return lerpf(CROUCH, 0.16 * _timer / AIR_TIME, minf(1.0, (AIR_TIME - _timer) / TAKE_OFF))


func _roar() -> void:
	_roar_left = ROAR_TIME
	level.sound(&"boss_roar", ground)
	level.add_effect(Roar.create(ground))


func _think(delta: float) -> void:
	_timer -= delta
	if health < max_health * _summons_left / 3.0 and _summons_left > 0:
		_summons_left -= 1
		_summon()
	match _state:
		State.CHASE:
			var gap := level.player.ground.distance_to(ground)
			if gap > 70.0:
				_walk_to_player(delta)
			if _timer <= 0.0 and not level.player.is_dead() and gap < 520.0 and level.map.has_line(ground, level.player.ground):
				_begin_attack(gap > 150.0 or randf() < 0.25)
		State.WINDUP:
			if _leaping:
				var progress := clampf(1.0 - _timer / AIR_TIME, 0.0, 1.0)
				ground = _leap_from.lerp(_strike_at, progress)
				_lift = sin(progress * PI) * 120.0
			if _timer <= 0.0:
				_strike()
		State.RECOVER:
			if _timer <= 0.0:
				_state = State.CHASE
				_timer = PAUSE


func _begin_attack(leap: bool) -> void:
	_state = State.WINDUP
	_leaping = leap
	_leap_from = ground
	_strike_at = level.map.constrain(level.player.ground, radius) if leap else ground
	_timer = LEAP_TIME if leap else SLAM_TIME
	_warning = Telegraph.create(_strike_at, _strike_radius(), _timer / ailments.speed_factor())
	level.add_effect(_warning)


func _strike() -> void:
	_lift = 0.0
	_state = State.RECOVER
	_timer = REST
	level.add_effect(Burst.create(_strike_at, _strike_radius(), Color(1.0, 0.45, 0.25)))
	GroundCrack.smash(level, _strike_at, _strike_radius(), Color(1.0, 0.45, 0.25))
	level.player.camera.shake(9.0)
	level.sound(&"boss_slam", _strike_at)
	if level.player.ground.distance_to(_strike_at) <= _strike_radius():
		level.player.take_damage(damage, true, spoken_name())


## The attack he was winding up dies with him, and so does its warning.
func _leave_body(fling: Vector2) -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	super(fling)


func _strike_radius() -> float:
	return LEAP_RADIUS if _leaping else SLAM_RADIUS


func _summon() -> void:
	_roar()
	level.player.camera.shake(5.0)
	level.message.emit("Hrodvar calls the dead!", Color(1.0, 0.45, 0.35))
	for i: int in SUMMONED:
		var at := ground + Vector2.from_angle(TAU * i / SUMMONED) * 150.0
		if level.map.has_line(ground, at):
			level.add_effect(Burst.create(at, 40.0, Color(0.4, 1.0, 0.6)))
			level.raise_draugr(at)
