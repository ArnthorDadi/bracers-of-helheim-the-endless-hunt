class_name Seer
extends Boss
## Map boss. Keeps her distance, throws bone spears in a fan, and lays curses where the player
## stands, and the last one where he is going. When he gets close she is suddenly somewhere else, but has to rest after that.
## She first swings her staff all around her. Once she has called the dead she lays a curse under him as she draws
## back for her spears, so he leaves a ring while he minds the lanes. From half her health she is somewhere else after
## everything she does. Her spears stop at the stones of her hall, and stones break under spears and curses.

enum Attack { SPEARS, CURSES, RING, SWEEP }

const PAUSE := 0.8
const REST := 0.5
## She walks up to the player beyond FAR, and away from him within NEAR.
const FAR := 360.0
const NEAR := 220.0
const SIGHT := 560.0
const SPEAR_TIME := 0.95
const SPEAR_RANGE := 520.0
const SPEAR_SPEED := 560.0
const SPEAR_WIDTH := 20.0
const SPEAR_DAMAGE := 0.75
## Between two spears of a fan.
const SPREAD := 0.34
## Between two curses. She stands still while she lays them.
const CURSE_GAP := 0.45
const CURSE_DAMAGE := 1.0
## The last curse lies where the player will be after this long, if he keeps going.
const FORESIGHT := 0.7
## Curses all around him, near enough to each other that he cannot leave, and then one where he stands: he waits in the
## middle until they are gone and steps out of the last. By the second round of a run.
const RING_CURSES := 8
const RING_RADIUS := 155.0
const RING_TIME := 0.5
const RING_CHANCE := 0.35
## Her staff all around her, for whoever comes near, and the seconds until she does it again.
const SWEEP_RADIUS := 130.0
const SWEEP_FROM := 125.0
const SWEEP_TIME := 0.7
const SWEEP_WAIT := 3.0
const BLINK_FROM := 125.0
const BLINK_TO := 310.0
const BLINK_WAIT := 5.0
const BLINK_REST := 0.9
const APPEAR_TIME := 0.18
## Once she has turned: how long she rests where she appears after an attack.
const TURN_REST := 0.35
const COLOR := Color(0.75, 0.5, 1.0)

var _attack := Attack.CURSES
var _spear_ends: Array[Vector2] = []
var _curses_left := 0
var _blink_wait := 0.0
var _sweep_wait := 0.0
## Where the player was, and how fast he goes, in ground units a second.
var _seen_at := Vector2.ZERO
var _his_speed := Vector2.ZERO
## Looks only: she grows out of the ground where she appears.
var _appear := 0.0
var _side := 1.0
## She has moved since her last attack.
var _has_left := false


## A woman's voice.
func cry_pitch() -> float:
	return 1.45


func setup(p_level: Fight, at: Vector2) -> void:
	super(p_level, at)
	short_name = "Gullveig"
	turn_text = "Gullveig will not stand still!"
	subtitle = "She has seen you fall"
	summoned = 5
	radius = 26.0
	bar_height = 224.0
	_timer = PAUSE


func _process(delta: float) -> void:
	_blink_wait = maxf(0.0, _blink_wait - delta)
	_sweep_wait = maxf(0.0, _sweep_wait - delta)
	_appear = maxf(0.0, _appear - delta)
	if delta > 0.0:
		_his_speed = ((level.player.ground - _seen_at) / delta).limit_length(HunterNumbers.run_speed)
	_seen_at = level.player.ground
	super(delta)


## Staff drawn back for the spears and swung at the player, and held up for the curses.
func _pose() -> Pose:
	if _state == State.WINDUP:
		return Pose.COIL if _attack == Attack.SPEARS or _attack == Attack.SWEEP else Pose.LIFT
	if _state == State.RECOVER and (_attack == Attack.SPEARS or _attack == Attack.SWEEP) and _timer > 0.15 and _timer <= REST:
		return Pose.CLAW
	return Pose.STAND


func _stretch() -> float:
	if _appear > 0.0:
		return 0.5 * _appear / APPEAR_TIME
	if _state == State.WINDUP and _attack != Attack.SPEARS:
		return 0.08
	return 0.0


func _think(delta: float) -> void:
	_timer -= delta
	_call_the_dead()
	match _state:
		State.CHASE:
			_keep_distance(delta)
			var gap := level.player.ground.distance_to(ground)
			if level.player.is_dead():
				return
			if gap < SWEEP_FROM and _sweep_wait <= 0.0:
				_begin_attack(Attack.SWEEP)
				return
			if gap < BLINK_FROM and _blink_wait <= 0.0 and _blink():
				return
			if _timer <= 0.0 and gap < SIGHT and level.map.has_line(ground, level.player.ground):
				_begin_attack(_choose())
		State.WINDUP:
			if _attack == Attack.SWEEP:
				if _timer <= 0.0:
					_sweep()
			elif _attack == Attack.RING:
				if _timer <= 0.0:
					_lay_ring()
			elif _attack == Attack.CURSES:
				if _timer <= 0.0:
					_lay_curse()
			elif _timer <= 0.0:
				_throw_spears()
		State.RECOVER:
			if _timer <= 0.0:
				if has_turned and not _has_left and not level.is_show and _leave():
					return
				_has_left = false
				_state = State.CHASE
				_timer = PAUSE


## Circles him at a range where he can still reach her.
func _keep_distance(delta: float) -> void:
	_look(delta)
	var way := ground.direction_to(level.player.ground)
	var gap := ground.distance_to(level.player.ground)
	if not _sees_player or gap > FAR:
		_walk_to_player(delta)
	elif gap < NEAR:
		_walk_along(-way, delta)
	else:
		if level.map.is_blocked(ground + way.orthogonal() * _side * (radius + 12.0)):
			_side = -_side
		_walk_along(way.orthogonal() * _side, delta * 0.6)


## Mostly the other one, so he has to change what he does.
func _choose() -> Attack:
	if has_learned() and _attack != Attack.RING and randf() < RING_CHANCE:
		return Attack.RING
	if randf() < 0.25:
		return _attack
	return Attack.CURSES if _attack == Attack.SPEARS else Attack.SPEARS


func _begin_attack(attack: Attack) -> void:
	_state = State.WINDUP
	_attack = attack
	_side = -1.0 if randf() < 0.5 else 1.0
	if attack == Attack.SWEEP:
		_timer = near_windup(SWEEP_TIME)
		_warn(Telegraph.create(ground, SWEEP_RADIUS, _timer / ailments.speed_factor()))
		return
	if attack == Attack.RING:
		_curses_left = 2
		_timer = far_windup(RING_TIME)
		return
	if attack == Attack.CURSES:
		_curses_left = 3 if _summons_left == 2 else 5
		_timer = far_windup(CURSE_GAP)
		return
	_timer = far_windup(SPEAR_TIME)
	_spear_ends.clear()
	var spears := 3 if _summons_left == 2 else 5
	for i: int in spears:
		var way := ground.direction_to(level.player.ground).rotated((i - (spears - 1) / 2.0) * SPREAD)
		_spear_ends.append(_line_end(way, SPEAR_RANGE))
		_warn(Lane.create(ground, _spear_ends[i], SPEAR_WIDTH, _timer / ailments.speed_factor()))
	_curse_under()


## Under him as she draws back for the spears, once she has called the dead: two things to mind at once.
func _curse_under() -> void:
	if has_called() and not level.is_show and not level.player.is_dead():
		_warn(Curse.create(level, level.player.ground, damage * CURSE_DAMAGE, title, far_windup(Curse.FUSE)))
		level.sound(&"hex", level.player.ground)


## Somewhere else after an attack, and what she does next is what it would have been. False when there is nowhere.
func _leave() -> bool:
	var did := _attack
	var wait := _blink_wait
	if not _blink():
		return false
	_attack = did
	_blink_wait = wait
	_timer = TURN_REST
	_has_left = true
	return true


func _sweep() -> void:
	_state = State.RECOVER
	_timer = REST
	_sweep_wait = SWEEP_WAIT
	level.add_effect(Burst.create(ground, SWEEP_RADIUS, COLOR))
	level.player.camera.shake(6.0)
	level.sound(&"boss_slam", ground)
	if level.player.ground.distance_to(ground) <= SWEEP_RADIUS:
		level.player.take_damage(damage, true, title)
	level.strike_covers(ground, SWEEP_RADIUS * 0.7)


func _throw_spears() -> void:
	_state = State.RECOVER
	_timer = REST
	for end: Vector2 in _spear_ends:
		if end != ground:
			level.add_effect(Arrow.create_spear(level, ground, end, damage * SPEAR_DAMAGE, title, SPEAR_SPEED))
			_strike_at_end(end, ground.distance_to(end) / SPEAR_SPEED)
	level.player.camera.shake(3.0)
	level.sound(&"throw", ground)


## What stands where a spear ends is struck as the spear gets there.
func _strike_at_end(end: Vector2, after: float) -> void:
	var fight := level
	get_tree().create_timer(after, false).timeout.connect(func() -> void:
		if is_instance_valid(fight):
			fight.strike_covers(end, 14.0))


## First the ring, then the one in its middle.
func _lay_ring() -> void:
	_curses_left -= 1
	var at := level.player.ground
	level.sound(&"hex", at)
	if _curses_left > 0:
		for i: int in RING_CURSES:
			var spot := at + Vector2.from_angle(TAU * i / RING_CURSES) * RING_RADIUS
			if not level.map.is_blocked(spot):
				_warn(Curse.create(level, spot, damage * CURSE_DAMAGE, title, far_windup(Curse.FUSE)))
		# Never sooner: it is the time he has to step out of the last once the ring is gone.
		_timer = RING_TIME
		return
	_warn(Curse.create(level, at, damage * CURSE_DAMAGE, title, far_windup(Curse.FUSE)))
	_state = State.RECOVER
	_timer = REST


func _lay_curse() -> void:
	_curses_left -= 1
	var at := level.player.ground
	if _curses_left <= 0:
		at = level.map.constrain(at + _his_speed * far_windup(FORESIGHT), 10.0)
	_warn(Curse.create(level, at, damage * CURSE_DAMAGE, title, far_windup(Curse.FUSE)))
	level.sound(&"hex", at)
	_timer = far_windup(CURSE_GAP)
	if _curses_left <= 0:
		_state = State.RECOVER
		_timer = REST


## False when there is nowhere to go.
func _blink() -> bool:
	var target := level.player.ground
	var first := randf() * TAU
	for i: int in 12:
		var at := target + Vector2.from_angle(first + TAU * i / 12.0) * BLINK_TO
		if level.map.is_blocked(at) or at.distance_to(ground) < BLINK_FROM or not level.map.has_line(at, target):
			continue
		level.add_effect(Burst.create(ground, 60.0, COLOR))
		level.sound(&"blink", ground)
		ground = level.map.constrain(at, radius)
		level.add_effect(Burst.create(ground, 60.0, COLOR))
		_blink_wait = BLINK_WAIT
		_appear = APPEAR_TIME
		_state = State.RECOVER
		_timer = BLINK_REST
		# So she does not swing her staff as she rests, and throws spears next.
		_attack = Attack.CURSES
		return true
	return false
