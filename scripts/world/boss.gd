class_name Boss
extends Draugr
## What all bosses share: an entrance, a roar, calling the dead at 2/3 and 1/3 health, and a turn at half: from
## there each fights in a way he did not before (has_turned). Once he has called, two of his blows can be on the
## floor at once (has_called).
## One who ends a hunt calls the dead once more, and rages when she is nearly down (is_end).

const ROAR_TIME := 0.8
const END_CALLS := 3
## The share of his health below which the last boss rages, and how much faster she then does everything.
const RAGE_AT := 0.4
const RAGE_SPEED := 1.3
## Real seconds time stops and then takes to speed up again when the rage begins, and the reach of the ring it sends out.
const RAGE_STOP := 0.14
const RAGE_SLOW := 0.6
const RAGE_RING := 280.0
const RAGE_COLOR := Color(1.5, 0.72, 0.6)
## The share of his health at which the fight turns, the real seconds time stops for it, and the ring it sends out.
const TURN_AT := 0.5
const TURN_STOP := 0.1
const TURN_RING := 220.0
const TURN_COLOR := Color(1.0, 0.45, 0.35)

var title := ""
## As in "Hrodvar has fallen".
var short_name := ""
var subtitle := ""
var is_end := false
var is_raging := false
## He is under half his health, and fights another way for it.
var has_turned := false
## What is said as he turns.
var turn_text := ""
## Draugr called each time.
var summoned := 8
var call_text := ""
var _calls := 2
var _summons_left := 2
## Looks only: the body swells while roaring.
var _roar_left := 0.0
## Height of the feet above the ground.
var _lift := 0.0
## The round he is from, where that is not the round he stands in. 0 when it is.
var of_round := 0
## Shown on the ground for an attack that has not landed. They end when the boss dies.
var _warnings: Array[Node2D] = []


func setup(p_level: Fight, at: Vector2) -> void:
	super(p_level, at)
	# Hel has no record: she stands on no stage yet, and says her name herself.
	if Foes.of(kind) != null:
		title = Foes.of(kind).title
	knockback_taken = 0.0
	hit_flash = 0.25
	cry = &"brute_hurt"
	# He is struck all the time: a grunt now and then, not at every blow.
	cry_rest = 0.9
	fling_taken = 0.35
	recoil_taken = 0.25
	shard_count = 45


func card_title() -> String:
	return title


## The grunt of the bosses is deep as it is.
func cry_pitch() -> float:
	return 1.0


## Beside the others where all of them wait, as strong as he was in his own round: there he calls nobody, but fights as
## one who has.
func stand_together(p_round := 0) -> void:
	of_round = p_round
	take_numbers()
	summoned = 0
	subtitle = "The others are listening"


## How near he walks up to him: until he touches him.
func _walks_to(gap: float) -> float:
	return minf(gap, touch_range() - 6.0)


## How long a blow of his own body shows before it lands, and how long one that reaches far does.
static func near_windup(seconds: float) -> float:
	return seconds * DeadNumbers.boss_near / 100.0


static func far_windup(seconds: float) -> float:
	return seconds * DeadNumbers.boss_far / 100.0


## By the second round every boss has one more attack.
func has_learned() -> bool:
	return Bare.round_of(stage_from()) > 1


func spoken_name() -> String:
	return title


func wake() -> void:
	super()
	_roar()


func _process(delta: float) -> void:
	_roar_left = maxf(0.0, _roar_left - delta)
	if not has_turned and health > 0.0 and health < max_health * TURN_AT:
		_turn()
	if is_end and not is_raging and health > 0.0 and health < max_health * RAGE_AT:
		_rage()
	super(delta * RAGE_SPEED if is_raging else delta)


func _animate() -> void:
	super()
	_body.scale *= 1.0 + 0.22 * sin(_roar_left / ROAR_TIME * PI)
	_body.position.y = -_lift
	_bar.position.y = -bar_height - _lift
	_stretch_body(_stretch())


## Bosses do not lunge.
func _thrust() -> float:
	return 0.0


## Taller above 0, lower below.
func _stretch() -> float:
	return 0.0


func _roar() -> void:
	_roar_left = ROAR_TIME
	level.sound(&"boss_roar", ground)
	level.add_effect(Roar.create(ground))


func _rage() -> void:
	is_raging = true
	elite_color = RAGE_COLOR
	_roar()
	level.player.camera.shake(7.0)
	# The fight holds its breath as it turns.
	level.hit_stop.strike(RAGE_STOP, RAGE_SLOW)
	level.add_effect(Burst.create(ground, RAGE_RING, RAGE_COLOR))
	level.message.emit("%s rages!" % short_name, Color(1.0, 0.45, 0.35))


func _turn() -> void:
	has_turned = true
	_roar()
	level.player.camera.shake(6.0)
	level.hit_stop.strike(TURN_STOP, RAGE_SLOW)
	level.add_effect(Burst.create(ground, TURN_RING, TURN_COLOR))
	if turn_text != "":
		level.message.emit(turn_text, TURN_COLOR)


## Whether he has called the dead yet.
func has_called() -> bool:
	return _summons_left < _calls


func _warn(warning: Node2D) -> void:
	_warnings = _warnings.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	_warnings.append(warning)
	level.add_effect(warning)


func _call_the_dead() -> void:
	if _summons_left <= 0 or health >= max_health * next_call_at():
		return
	_summons_left -= 1
	if summoned == 0:
		return
	_roar()
	level.player.camera.shake(5.0)
	level.message.emit(call_text if call_text != "" else "%s calls the dead!" % short_name, Color(1.0, 0.45, 0.35))
	for i: int in summoned:
		var at := ground + Vector2.from_angle(TAU * i / summoned) * 150.0
		if level.map.has_line(ground, at):
			level.add_effect(Burst.create(at, 40.0, Color(0.4, 1.0, 0.6)))
			_raise(at)


## How many times he has yet to call the dead, and the share of his health under which he calls next.
func calls_left() -> int:
	return _summons_left


func next_call_at() -> float:
	return _summons_left / (_calls + 1.0)


func _raise(at: Vector2) -> void:
	level.raise_draugr(at)


func _leave_body(fling: Vector2) -> void:
	for warning: Variant in _warnings:
		if is_instance_valid(warning):
			warning.queue_free()
	level.quench(title)
	super(fling)


func can_be_culled() -> bool:
	return false


## A lord from an earlier round has that round's strength: its first stage's.
func stage_from() -> int:
	return super() if of_round < 1 else (of_round - 1) * Bare.ROUND + 1


## Touching a lord is as touching one of the crowd, and a little more: it is his blows that count.
func touch_damage() -> float:
	return Bare.in_round(FoeNumbers.numbers_of(&"draugr"), stage_from()).y * DeadNumbers.touch_share / 100.0 * DeadNumbers.boss_touch
