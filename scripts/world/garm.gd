class_name Garm
extends Boss
## Map boss: a hound the size of a horse. He charges the length of his arena along a strip he
## shows first, several times in a row once he is hurt, and snaps at whoever stands close. He
## calls wolves where the others call draugr. After his last charge he is out of breath. Once he has called, that
## last charge ends in his jaws: he bites where it ends, and shows that with the strip. From half his health the
## ground burns where he has charged, in the first round too, and three times as long. A charge knocks over the
## braziers of his hall, and breaks what else stands there.

enum Attack { CHARGE, SNAP }

const PAUSE := 1.0
const CROUCH_TIME := 0.8
## Before the next charge of a chain.
const TURN_TIME := 0.4
const CHARGE_RANGE := 640.0
const CHARGE_SPEED := 1150.0
const CHARGE_WIDTH := 46.0
const WINDED := 1.2
const SNAP_RADIUS := 130.0
const SNAP_TIME := 0.7
const SNAP_FROM := 150.0
const SNAP_REST := 0.5
## By the second round of a run the ground burns where he has charged: what it takes each time, of his own blow.
const FIRE_DAMAGE := 0.35
const FIRE_GAP := 40.0
## Once he has turned it burns this many times as long.
const FIRE_LASTS := 3.0
## The bite his last charge ends in, against the one he snaps with.
const BITE_RADIUS := 105.0
## How near the ring he showed he must get to bite there. Walls and what stands on the floor can hold him off it.
const BITE_REACH := 90.0
const COLOR := Color(1.0, 0.4, 0.25)

var _attack := Attack.SNAP
var _to := Vector2.ZERO
var _charges_left := 0
var _charging := false
var _bitten := false
## Whether the charge he is on ends in his jaws.
var _bites := false
## Where: the end of his strip, as near as he can stand to it.
var _bite_at := Vector2.ZERO
var _fire: FireTrail
var _lit_at := Vector2.INF
## Seconds of the charge still to run. Walls can hold him off the end of his strip, so time ends it.
var _charge_left := 0.0
var _heading := 1.0


func setup(p_level: Fight, at: Vector2) -> void:
	super(p_level, at)
	short_name = "Garm"
	turn_text = "Garm's road burns behind him!"
	# He stands on stages 3, 6 and 9 too, so his words must not claim the end: the last stage has its own.
	subtitle = "He guards the road to Hel"
	call_text = "Garm calls his pack!"
	summoned = 4
	radius = 34.0
	bar_height = 205.0
	body_middle = 11.0
	lies_at = PI
	_timer = PAUSE


func _raise(at: Vector2) -> void:
	level.wake(level.spawn(Foes.of(&"wolf").scene(), at))


func _think(delta: float) -> void:
	_timer -= delta
	_call_the_dead()
	match _state:
		State.CHASE:
			var before := ground
			var gap := level.player.ground.distance_to(ground)
			if gap > _walks_to(90.0):
				_walk_to_player(delta)
			if absf(ground.x - before.x) > 0.3 * ground.distance_to(before):
				_heading = signf(ground.x - before.x)
			if _timer <= 0.0 and not level.player.is_dead() and gap < 560.0 and level.map.has_line(ground, level.player.ground):
				if gap < SNAP_FROM and _attack != Attack.SNAP:
					_begin_attack(Attack.SNAP)
				else:
					_charges_left = 3 - _summons_left
					_begin_attack(Attack.CHARGE)
		State.WINDUP:
			if _charging:
				_charge(delta)
			elif _timer <= 0.0:
				if _attack == Attack.SNAP:
					_snap()
				else:
					_charging = true
					_bitten = false
					_fire = null
					if has_learned() or has_turned:
						_fire = FireTrail.create_his(level, damage * FIRE_DAMAGE, title)
						if has_turned:
							_fire.life = FireTrail.LIFE * FIRE_LASTS
						_fire.light(ground)
						_lit_at = ground
						# It goes out when he falls, as his warnings do.
						_warn(_fire)
					_charge_left = ground.distance_to(_to) / CHARGE_SPEED
					level.sound(&"dodge", ground)
		State.RECOVER:
			if _timer <= 0.0:
				_state = State.CHASE
				_timer = PAUSE


func _begin_attack(attack: Attack, wait := -1.0) -> void:
	_state = State.WINDUP
	_attack = attack
	_charging = false
	if attack == Attack.SNAP:
		_timer = near_windup(SNAP_TIME)
		_warn(Telegraph.create(ground, SNAP_RADIUS, _timer / ailments.speed_factor()))
		return
	_timer = near_windup(CROUCH_TIME if wait < 0.0 else wait)
	_to = _line_end(ground.direction_to(level.player.ground), CHARGE_RANGE)
	# A charge never carries him out of his arena.
	if level.map.in_arena(DungeonMap.to_cell(ground)):
		while _to.distance_to(ground) > 20.0 and not level.map.in_arena(DungeonMap.to_cell(_to)):
			_to = _to.move_toward(ground, 20.0)
	_heading = 1.0 if _to.x >= ground.x else -1.0
	_warn(Lane.create(ground, _to, CHARGE_WIDTH, _timer / ailments.speed_factor()))
	# The last of them ends in his jaws, and the ring is full as he gets there.
	_bites = has_called() and _charges_left <= 1 and not level.is_show
	if _bites:
		_bite_at = _to.move_toward(ground, radius + 30.0)
		_warn(Telegraph.create(_bite_at, BITE_RADIUS, (_timer + ground.distance_to(_to) / CHARGE_SPEED) / ailments.speed_factor()))
	level.sound(&"wolf_growl", ground)


func _charge(delta: float) -> void:
	var before := ground
	ground = ground.move_toward(_to, CHARGE_SPEED * delta)
	if is_instance_valid(_fire) and ground.distance_to(_lit_at) >= FIRE_GAP:
		var steps := int(ground.distance_to(_lit_at) / FIRE_GAP)
		for i: int in steps:
			_lit_at = _lit_at.move_toward(ground, FIRE_GAP)
			_fire.light(_lit_at)
	var player := level.player
	var closest := Geometry2D.get_closest_point_to_segment(player.ground, before, ground)
	if not _bitten and not player.is_dodging() and not player.is_dead() and closest.distance_to(player.ground) <= CHARGE_WIDTH + 6.0:
		_bitten = true
		player.take_damage(damage, true, title)
		level.player.camera.shake(6.0)
	# Whatever stands in his way holds him as a wall does, until he has put it over.
	level.strike_covers(ground, radius + 20.0, damage * FIRE_DAMAGE, title)
	_charge_left -= delta
	if _charge_left > 0.0:
		return
	_charging = false
	# Only where he showed it: held off the end of his strip, he bites nobody.
	if _bites and ground.distance_to(_bite_at) <= BITE_REACH:
		_bite()
	_bites = false
	_charges_left -= 1
	if _charges_left > 0 and not player.is_dead() and level.map.has_line(ground, player.ground):
		_begin_attack(Attack.CHARGE, TURN_TIME)
	else:
		_state = State.RECOVER
		_timer = WINDED


## In the ring he showed, where his charge ended. One blow for the whole charge: who was run down is not bitten too.
func _bite() -> void:
	level.add_effect(Burst.create(_bite_at, BITE_RADIUS, COLOR))
	level.player.camera.shake(7.0)
	level.sound(&"boss_slam", _bite_at)
	var player := level.player
	if not _bitten and not player.is_dead() and not player.is_dodging() and player.ground.distance_to(_bite_at) <= BITE_RADIUS:
		_bitten = true
		player.take_damage(damage, true, title)


func _snap() -> void:
	_state = State.RECOVER
	_timer = SNAP_REST
	level.add_effect(Burst.create(ground, SNAP_RADIUS, COLOR))
	level.player.camera.shake(7.0)
	level.sound(&"boss_slam", ground)
	if level.player.ground.distance_to(ground) <= SNAP_RADIUS:
		level.player.take_damage(damage, true, title)
	level.strike_covers(ground, SNAP_RADIUS * 0.7, damage * FIRE_DAMAGE, title)


## The whole animal is in one picture, as for a wolf.
func _show_pose() -> void:
	var frame := Wolf.Frame.STAND
	if _state == State.WINDUP:
		frame = Wolf.Frame.LEAP if _charging else Wolf.Frame.CROUCH
	elif _walk != _walk_shown:
		frame = (Wolf.Frame.RUN + int(fposmod(_walk * STRIDE / Wolf.GALLOP / TAU, 1.0) * STEPS)) as Wolf.Frame
	_walk_shown = _walk
	if frame != _column:
		_column = frame
		_legs.frame = frame


## Low before he goes, and heaving once he is winded.
func _stretch() -> float:
	if _state == State.RECOVER and _attack == Attack.CHARGE:
		return 0.05 * sin(_timer * 14.0)
	return 0.0


func _animate() -> void:
	super()
	_body.scale.x = absf(_body.scale.x) * _heading
	_body.rotation = _recoil_side * _recoil * 0.15
