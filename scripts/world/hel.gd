class_name Hel
extends Seer
## The queen of the dead. No stage holds her yet. She fights as the seer does
## with more of everything: spears in a full ring, curses that fall around the player as well as on him,
## and a blast for whoever comes close. She calls the dead three times, and rages when she is nearly down.

const TITLE := "Hel, Queen of the Dead"

## Against the seer's numbers (Foe).
const HEL_HEALTH := 2.0
const HEL_DAMAGE := 1.35
const HEL_COLOR := Color(0.62, 0.9, 1.3)
const RING := 12
const CURSES := 7
## How far from him the stray curses fall.
const SCATTER := 170.0
const BLAST_FROM := 180.0
const BLAST_RADIUS := 215.0
const BLAST_TIME := 0.9
const BLAST_WAIT := 4.0
const BLAST_DAMAGE := 1.3

var _blast_left := 0.0
var _blast_wait := 0.0


func setup(p_level: Fight, at: Vector2) -> void:
	super(p_level, at)
	title = TITLE
	short_name = "Hel"
	turn_text = "Hel is everywhere in her hall!"
	subtitle = "Every hunt ends at her table"
	call_text = "Hel empties her hall!"
	summoned = 8
	is_end = true
	_calls = END_CALLS
	_summons_left = END_CALLS
	radius = 32.0
	bar_height = 298.0


## She has no numbers of her own: they are the seer's, and more.
func take_numbers() -> void:
	var hers := Bare.in_round(FoeNumbers.numbers_of(&"seer"), stage_from())
	grade()
	hers.x *= Keeping.DEAD_HEALTH[kept] * Keeping.DEAD_RARE_HEALTH[rare]
	hers.y *= Keeping.DEAD_DAMAGE[kept] * Keeping.DEAD_RARE_DAMAGE[rare]
	health = hers.x * HEL_HEALTH * (health / max_health)
	max_health = hers.x * HEL_HEALTH
	damage = hers.y * HEL_DAMAGE
	_speed = hers.z


func _process(delta: float) -> void:
	_blast_wait = maxf(0.0, _blast_wait - delta)
	super(delta)


func _think(delta: float) -> void:
	if _blast_left > 0.0:
		_blast_left -= delta
		if _blast_left <= 0.0:
			_blast()
		return
	var close := level.player.ground.distance_to(ground) < BLAST_FROM
	if _state == State.CHASE and _blast_wait <= 0.0 and close and not level.player.is_dead():
		_begin_blast()
		return
	super(delta)


## All round her, with one spear straight at him. The gaps are where to stand.
func _begin_attack(attack: Attack) -> void:
	_state = State.WINDUP
	_attack = attack
	_side = -1.0 if randf() < 0.5 else 1.0
	if attack == Attack.CURSES:
		_curses_left = CURSES
		_timer = CURSE_GAP
		return
	_timer = SPEAR_TIME
	_spear_ends.clear()
	var first := ground.direction_to(level.player.ground).angle()
	for i: int in RING:
		_spear_ends.append(_line_end(Vector2.from_angle(first + TAU * i / RING), SPEAR_RANGE))
		_warn(Lane.create(ground, _spear_ends[i], SPEAR_WIDTH, _timer / ailments.speed_factor()))
	_curse_under()


## Every other curse falls beside him, so stepping aside is not always safe. The last is where he is going.
func _lay_curse() -> void:
	_curses_left -= 1
	var at := level.player.ground
	if _curses_left <= 0:
		at += _his_speed * FORESIGHT
	elif _curses_left % 2 == 1:
		at += Vector2.from_angle(randf() * TAU) * SCATTER * randf_range(0.5, 1.0)
	_warn(Curse.create(level, level.map.constrain(at, 10.0), damage * CURSE_DAMAGE, title))
	level.sound(&"hex", at)
	_timer = CURSE_GAP
	if _curses_left <= 0:
		_state = State.RECOVER
		_timer = REST


func _begin_blast() -> void:
	_state = State.WINDUP
	_attack = Attack.CURSES
	_blast_left = BLAST_TIME
	_warn(Telegraph.create(ground, BLAST_RADIUS, BLAST_TIME / ailments.speed_factor()))
	level.sound(&"hex", ground)


func _blast() -> void:
	_state = State.RECOVER
	_timer = REST
	_blast_wait = BLAST_WAIT
	level.add_effect(Burst.create(ground, BLAST_RADIUS, HEL_COLOR))
	GroundCrack.smash(level, ground, BLAST_RADIUS, HEL_COLOR)
	level.player.camera.shake(9.0)
	level.sound(&"boss_slam", ground)
	if level.player.ground.distance_to(ground) <= BLAST_RADIUS:
		level.player.take_damage(damage * BLAST_DAMAGE, true, spoken_name())
	level.strike_covers(ground, BLAST_RADIUS * 0.7)
