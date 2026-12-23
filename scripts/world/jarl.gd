class_name Jarl
extends Draugr
## Map boss. Slams around itself, leaps at the player, and raises draugr at 2/3 and 1/3 health.
## Once he has raised the first, he also throws his axe, and stands empty-handed until it is back.

enum Attack { SLAM, LEAP, THROW }

const TITLE := "Hrodvar, the Barrow Jarl"
const SLAM_RADIUS := 135.0
const SLAM_TIME := 0.85
const LEAP_RADIUS := 110.0
const LEAP_TIME := 1.0
## The last part of the leap, in the air.
const AIR_TIME := 0.4
const THROW_TIME := 0.95
const THROW_RANGE := 440.0
## Closer than this a throw is no use to him.
const THROW_FROM := 120.0
const THROW_CHANCE := 0.5
const THROW_DAMAGE := 0.8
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

var _attack := Attack.SLAM
var _leap_from: Vector2
var _strike_at: Vector2
var _summons_left := 2
## Looks only: he swells while roaring.
var _roar_left := 0.0
## Height of his feet in a leap.
var _lift := 0.0
var _warning: Node2D
## In the air. He can do nothing without it.
var _axe: ThrownAxe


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


## Axe up before a slam and in a leap, then down on the ground. He draws it back for a throw,
## and then his hands are empty.
func _pose() -> Pose:
	if _attack == Attack.THROW:
		if _state == State.WINDUP:
			return Pose.COIL
		return Pose.CLAW if is_instance_valid(_axe) else Pose.STAND
	if _state == State.WINDUP and (_attack == Attack.SLAM or _timer <= AIR_TIME):
		return Pose.LIFT
	if _state == State.RECOVER and REST - _timer < SMASH_TIME:
		return Pose.SMASH
	return Pose.STAND


## Rears up before a slam, crouches before a leap, and is squashed when either lands.
func _stretch() -> float:
	if _attack == Attack.THROW:
		return -0.1 * ease(1.0 - _timer / THROW_TIME, 0.5) if _state == State.WINDUP else 0.0
	if _state == State.RECOVER:
		return -0.26 * pow(_timer / REST, 3.0)
	if _state != State.WINDUP:
		return 0.0
	if _attack == Attack.SLAM:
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
				_begin_attack(_choose(gap))
		State.WINDUP:
			if _attack == Attack.LEAP:
				var progress := clampf(1.0 - _timer / AIR_TIME, 0.0, 1.0)
				ground = _leap_from.lerp(_strike_at, progress)
				_lift = sin(progress * PI) * 120.0
			if _timer <= 0.0:
				if _attack == Attack.THROW:
					_throw()
				else:
					_strike()
		State.RECOVER:
			if _timer <= 0.0 and not is_instance_valid(_axe):
				_state = State.CHASE
				_timer = PAUSE


func _choose(gap: float) -> Attack:
	# Not twice in a row, so there is always something else to watch for.
	if _summons_left < 2 and gap > THROW_FROM and _attack != Attack.THROW and randf() < THROW_CHANCE:
		return Attack.THROW
	return Attack.LEAP if gap > 150.0 or randf() < 0.25 else Attack.SLAM


func _begin_attack(attack: Attack) -> void:
	_state = State.WINDUP
	_attack = attack
	if attack == Attack.THROW:
		_strike_at = _throw_end(ground.direction_to(level.player.ground))
		_timer = THROW_TIME
		_warning = Lane.create(ground, _strike_at, ThrownAxe.RADIUS, _timer / ailments.speed_factor())
		level.add_effect(_warning)
		return
	var leap := attack == Attack.LEAP
	_leap_from = ground
	_strike_at = level.map.constrain(level.player.ground, radius) if leap else ground
	_timer = LEAP_TIME if leap else SLAM_TIME
	_warning = Telegraph.create(_strike_at, _strike_radius(), _timer / ailments.speed_factor())
	level.add_effect(_warning)


## As far as he throws, or up to the first wall.
func _throw_end(way: Vector2) -> Vector2:
	var end := ground
	while end.distance_to(ground) < THROW_RANGE and not level.map.is_blocked(end + way * 20.0):
		end += way * 10.0
	return end


func _throw() -> void:
	_state = State.RECOVER
	_timer = REST
	_axe = ThrownAxe.create(level, self, _strike_at, damage * THROW_DAMAGE)
	level.add_effect(_axe)
	level.player.camera.shake(3.0)
	level.sound(&"throw", ground)


func catch_axe() -> void:
	_axe = null
	_timer = REST
	level.sound(&"axe_catch", ground)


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
	if is_instance_valid(_axe):
		_axe.vanish()
	super(fling)


func _strike_radius() -> float:
	return LEAP_RADIUS if _attack == Attack.LEAP else SLAM_RADIUS


func _summon() -> void:
	_roar()
	level.player.camera.shake(5.0)
	level.message.emit("Hrodvar calls the dead!", Color(1.0, 0.45, 0.35))
	for i: int in SUMMONED:
		var at := ground + Vector2.from_angle(TAU * i / SUMMONED) * 150.0
		if level.map.has_line(ground, at):
			level.add_effect(Burst.create(at, 40.0, Color(0.4, 1.0, 0.6)))
			level.raise_draugr(at)
