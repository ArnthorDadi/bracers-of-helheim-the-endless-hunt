class_name Boss
extends Draugr
## What all map bosses share: an entrance, a roar, and calling the dead at 2/3 and 1/3 health.
## The one that ends a hunt is crowned: larger, stronger, calls the dead once more, and rages when he is nearly down.

const ROAR_TIME := 0.8
## Every boss's health, times this on the first stage and that on the last, evenly between. Without it a boss
## of the first seven stages stood five to ten seconds and fell before he had shown what he does; the late
## ones already stand long, for enemies' health outgrows his gifts there.
const STURDY_FIRST := 2.0
const STURDY_LAST := 1.2
## A crowned boss against the same boss on the way there.
const END_HEALTH := 1.35
const END_DAMAGE := 1.2
const END_SIZE := 1.18
const END_CALLS := 3
## The share of his health below which a crowned boss rages, and how much faster he then does everything.
const RAGE_AT := 0.4
const RAGE_SPEED := 1.3
## Real seconds time stops and then takes to speed up again when the rage begins, and the reach of the ring it sends out.
const RAGE_STOP := 0.14
const RAGE_SLOW := 0.6
const RAGE_RING := 280.0
const RAGE_COLOR := Color(1.5, 0.72, 0.6)

var title := ""
## As in "Hrodvar has fallen".
var short_name := ""
var subtitle := ""
## What he is called when he ends a hunt.
var end_title := ""
var end_subtitle := ""
var is_end := false
var is_raging := false
## Draugr called each time.
var summoned := 8
var call_text := ""
var _calls := 2
var _summons_left := 2
## Looks only: the body swells while roaring.
var _roar_left := 0.0
## Height of the feet above the ground.
var _lift := 0.0
## The round of a bare run he is from, where that is not the round he stands in. 0 when it is.
var of_round := 0
## Shown on the ground for an attack that has not landed. They end when the boss dies.
var _warnings: Array[Node2D] = []


func setup(p_level: Level, at: Vector2) -> void:
	super(p_level, at)
	knockback_taken = 0.0
	hit_flash = 0.25
	cry = &"brute_hurt"
	# He is struck all the time: a grunt now and then, not at every blow.
	cry_rest = 0.9
	fling_taken = 0.35
	recoil_taken = 0.25
	shard_count = 45
	loot_source = Loot.Source.BOSS


## The grunt of the bosses is deep as it is.
func cry_pitch() -> float:
	return 1.0


## Health on the first map. It grows with depth and with the danger of the map.
static func sturdy(depth: int) -> float:
	return lerpf(STURDY_FIRST, STURDY_LAST, clampf((depth - 1.0) / (Run.LENGTH - 1.0), 0.0, 1.0))


func _set_strength(first_health: float, first_damage: float) -> void:
	max_health = first_health * sturdy(level.depth) * pow(1.32, level.depth - 1) * Run.first_ease(level.depth) * Run.late_health(level.depth) * level.offer.times(MapOffer.Danger.WRATH, MapOffer.WRATH) * Menace.eased(Menace.boss_health, level.depth)
	health = max_health
	damage = first_damage * pow(1.12, level.depth - 1) * Run.late_damage(level.depth) * Menace.eased(Menace.boss_damage, level.depth)
	# Under the Oath of Fury he rages from the start, without the turn that marks it at 40%.
	if level.oaths.has(Oaths.FURY):
		is_raging = true
		elite_color = RAGE_COLOR


## Makes him the end of a hunt. Call once, after setup.
func crown() -> void:
	is_end = true
	title = end_title
	subtitle = end_subtitle
	max_health *= END_HEALTH
	health = max_health
	damage *= END_DAMAGE
	if Bare.on:
		take_numbers()
	_calls = END_CALLS
	_summons_left = END_CALLS
	_full_scale *= END_SIZE
	_body.scale = _full_scale
	bar_height *= END_SIZE


## Beside the others where all of them wait, as strong as he was in his own round: there he calls nobody, but fights as
## one who has.
func stand_together(p_round := 0) -> void:
	of_round = p_round
	take_numbers()
	summoned = 0
	subtitle = "The others are listening"


## How near he walks up to him: in a bare run until he touches him.
func _walks_to(gap: float) -> float:
	return minf(gap, touch_range() - 6.0) if Bare.on else gap


## How long a blow of his own body shows before it lands, and how long one that reaches far does: in a bare run a
## share of what it is in a hunt.
static func near_windup(seconds: float) -> float:
	return seconds * Bare.boss_near / 100.0 if Bare.on else seconds


static func far_windup(seconds: float) -> float:
	return seconds * Bare.boss_far / 100.0 if Bare.on else seconds


## By the second round of a bare run every boss has one more attack.
func has_learned() -> bool:
	return Bare.on and Bare.round_of(Bare.stage_from(self)) > 1


func spoken_name() -> String:
	return title


func wake() -> void:
	super()
	_roar()


func _process(delta: float) -> void:
	_roar_left = maxf(0.0, _roar_left - delta)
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


func _warn(warning: Node2D) -> void:
	_warnings = _warnings.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	_warnings.append(warning)
	level.add_effect(warning)


func _call_the_dead() -> void:
	if _summons_left <= 0 or health >= max_health * _summons_left / (_calls + 1.0):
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


func _raise(at: Vector2) -> void:
	level.raise_draugr(at)


func _leave_body(fling: Vector2) -> void:
	for warning: Variant in _warnings:
		if is_instance_valid(warning):
			warning.queue_free()
	super(fling)


func can_be_culled() -> bool:
	return false
