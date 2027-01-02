class_name Jarl
extends Boss
## Map boss. Slams around itself, leaps at the player, and raises draugr at 2/3 and 1/3 health.
## By the second round of a run he also splits the ground in lines all around him.
## Once he has raised the first, he also throws his axe, and stands empty-handed until it is back. Once he has raised
## the second he does not wait for it: he leaps while it is in the air. From half his health the ground he splits
## burns where it split, in the first round too. His slam and his leap break what stands in his hall.

enum Attack { SLAM, LEAP, THROW, QUAKE }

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
## Lines the ground splits in, how far they run, how wide they are, and how long they show first.
const QUAKE_LINES := 8
const QUAKE_REACH := 430.0
const QUAKE_WIDTH := 24.0
const QUAKE_TIME := 1.1
const QUAKE_CHANCE := 0.35
const QUAKE_DAMAGE := 0.9
## Once he has turned the splits burn: for how long, how far apart the flames stand, how far from him the first is,
## and what they take each time, of his own blow.
const CRACK_LIFE := 5.0
const CRACK_GAP := 40.0
const CRACK_FROM := 70.0
const CRACK_DAMAGE := 0.3
const REST := 0.5
## How long his axe stays on the ground.
const SMASH_TIME := 0.35
const CROUCH := -0.22
## Time to stretch out when he jumps.
const TAKE_OFF := 0.07
const PAUSE := 1.5

var _attack := Attack.SLAM
var _leap_from: Vector2
var _strike_at: Vector2
var _splits: Array[Vector2] = []
## In the air. He can do nothing without it.
var _axe: ThrownAxe


func setup(p_level: Fight, at: Vector2) -> void:
	super(p_level, at)
	short_name = "Hrodvar"
	turn_text = "Hrodvar splits the barrow open!"
	subtitle = "Lord of this barrow"
	radius = 30.0
	bar_height = 228.0
	_timer = PAUSE


## Axe up before a slam and in a leap, then down on the ground. He draws it back for a throw,
## and then his hands are empty.
func _pose() -> Pose:
	# His hands are empty while it flies, whatever he does.
	if _attack != Attack.THROW and is_instance_valid(_axe):
		return Pose.CLAW
	if _attack == Attack.THROW:
		if _state == State.WINDUP:
			return Pose.COIL
		return Pose.CLAW if is_instance_valid(_axe) else Pose.STAND
	if _state == State.WINDUP and (_attack == Attack.SLAM or _attack == Attack.QUAKE or _timer <= near_windup(AIR_TIME)):
		return Pose.LIFT
	if _state == State.RECOVER and REST - _timer < SMASH_TIME:
		return Pose.SMASH
	return Pose.STAND


## Rears up before a slam, crouches before a leap, and is squashed when either lands.
func _stretch() -> float:
	if _attack == Attack.THROW:
		return -0.1 * ease(1.0 - _timer / far_windup(THROW_TIME), 0.5) if _state == State.WINDUP else 0.0
	if _state == State.RECOVER:
		return -0.26 * pow(_timer / REST, 3.0)
	if _state != State.WINDUP:
		return 0.0
	if _attack == Attack.SLAM or _attack == Attack.QUAKE:
		return 0.2 * ease(1.0 - _timer / (near_windup(SLAM_TIME) if _attack == Attack.SLAM else far_windup(QUAKE_TIME)), 0.5)
	if _timer > near_windup(AIR_TIME):
		return CROUCH * ease(1.0 - (_timer - near_windup(AIR_TIME)) / (near_windup(LEAP_TIME) - near_windup(AIR_TIME)), 0.5)
	return lerpf(CROUCH, 0.16 * _timer / near_windup(AIR_TIME), minf(1.0, (near_windup(AIR_TIME) - _timer) / TAKE_OFF))


func _think(delta: float) -> void:
	_timer -= delta
	_call_the_dead()
	match _state:
		State.CHASE:
			var gap := level.player.ground.distance_to(ground)
			if gap > _walks_to(70.0):
				_walk_to_player(delta)
			if _timer <= 0.0 and not level.player.is_dead() and gap < 520.0 and level.map.has_line(ground, level.player.ground):
				_begin_attack(_choose(gap))
		State.WINDUP:
			if _attack == Attack.LEAP:
				var progress := clampf(1.0 - _timer / near_windup(AIR_TIME), 0.0, 1.0)
				ground = _leap_from.lerp(_strike_at, progress)
				_lift = sin(progress * PI) * 120.0
			if _timer <= 0.0:
				if _attack == Attack.THROW:
					_throw()
				elif _attack == Attack.QUAKE:
					_split_ground()
				else:
					_strike()
		State.RECOVER:
			if _timer <= 0.0 and not is_instance_valid(_axe):
				_state = State.CHASE
				_timer = PAUSE
			elif _timer <= 0.0 and _attack == Attack.THROW and _leaps_unarmed():
				_begin_attack(Attack.LEAP)


## Whether he leaps at him while his axe is still in the air: once he has raised the second, and never on a card.
func _leaps_unarmed() -> bool:
	var gap := level.player.ground.distance_to(ground)
	return _summons_left == 0 and not level.is_show and not level.player.is_dead() and gap < 520.0 and level.map.has_line(ground, level.player.ground)


func _choose(gap: float) -> Attack:
	if level.is_show:
		return _next_shown()
	if (has_learned() or has_turned) and gap < QUAKE_REACH and _attack != Attack.QUAKE and randf() < QUAKE_CHANCE:
		return Attack.QUAKE
	# Not twice in a row, so there is always something else to watch for.
	if _summons_left < 2 and gap > THROW_FROM and _attack != Attack.THROW and randf() < THROW_CHANCE:
		return Attack.THROW
	return Attack.LEAP if gap > 150.0 or randf() < 0.25 else Attack.SLAM


## On a card he does each thing he can in turn, so none of it is left to the dice.
func _next_shown() -> Attack:
	var can: Array[Attack] = [Attack.SLAM, Attack.LEAP]
	if _summons_left < 2:
		can.append(Attack.THROW)
	if has_learned() or has_turned:
		can.append(Attack.QUAKE)
	return can[(can.find(_attack) + 1) % can.size()]


func _begin_attack(attack: Attack) -> void:
	_state = State.WINDUP
	_attack = attack
	if attack == Attack.THROW:
		_strike_at = _line_end(ground.direction_to(level.player.ground), THROW_RANGE)
		_timer = far_windup(THROW_TIME)
		_warn(Lane.create(ground, _strike_at, ThrownAxe.RADIUS, _timer / ailments.speed_factor()))
		return
	if attack == Attack.QUAKE:
		_timer = far_windup(QUAKE_TIME)
		_splits.clear()
		for i: int in QUAKE_LINES:
			# The first runs right at him.
			_splits.append(_line_end(ground.direction_to(level.player.ground).rotated(TAU * i / QUAKE_LINES), QUAKE_REACH))
			_warn(Lane.create(ground, _splits[i], QUAKE_WIDTH, _timer / ailments.speed_factor()))
		return
	var leap := attack == Attack.LEAP
	_leap_from = ground
	_strike_at = level.map.constrain(level.player.ground, radius) if leap else ground
	_timer = near_windup(LEAP_TIME) if leap else near_windup(SLAM_TIME)
	_warn(Telegraph.create(_strike_at, _strike_radius(), _timer / ailments.speed_factor()))


func _split_ground() -> void:
	_state = State.RECOVER
	_timer = REST
	level.player.camera.shake(9.0)
	level.sound(&"boss_slam", ground)
	GroundCrack.smash(level, ground, SLAM_RADIUS * 0.6, Color(1.0, 0.45, 0.25))
	var struck := false
	for end: Vector2 in _splits:
		for step: int in range(1, 5):
			level.add_effect(Burst.create(ground.lerp(end, step / 4.0), QUAKE_WIDTH * 1.6, Color(1.0, 0.45, 0.25)))
		struck = struck or Geometry2D.get_closest_point_to_segment(level.player.ground, ground, end).distance_to(level.player.ground) <= QUAKE_WIDTH + 6.0
	if struck:
		level.player.take_damage(damage * QUAKE_DAMAGE, true, spoken_name())
	for end: Vector2 in _splits:
		level.strike_covers(end, 14.0)
	if has_turned:
		_burn_splits()


## The splits stay open and burn. Not at his feet, and not for the first moment: the blow itself was that.
func _burn_splits() -> void:
	var fire := FireTrail.create_his(level, damage * CRACK_DAMAGE, spoken_name())
	fire.life = CRACK_LIFE
	fire.wait(0.6)
	for end: Vector2 in _splits:
		var far := ground.distance_to(end)
		var at := CRACK_FROM
		while at <= far:
			fire.light(ground.move_toward(end, at))
			at += CRACK_GAP
	_warn(fire)


func _throw() -> void:
	_state = State.RECOVER
	_timer = REST
	_axe = ThrownAxe.create(level, self, _strike_at, damage * THROW_DAMAGE)
	level.add_effect(_axe)
	level.player.camera.shake(3.0)
	level.sound(&"throw", ground)


func catch_axe() -> void:
	_axe = null
	# Not in the middle of a leap: that lands when it lands.
	if _state == State.RECOVER:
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
	level.strike_covers(_strike_at, _strike_radius() * 0.7)


func _leave_body(fling: Vector2) -> void:
	if is_instance_valid(_axe):
		_axe.vanish()
	super(fling)


func _strike_radius() -> float:
	return LEAP_RADIUS if _attack == Attack.LEAP else SLAM_RADIUS
