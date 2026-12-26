class_name Menace
## How hard the enemies are, all of it in one place. Set high on purpose: past fair, to be turned
## down after playing. 1.0 is the game as it was before; `calm()` sets all of it back to that.
##
## The knobs are what a hunt reaches, not where it starts: the first stage has FIRST of them and
## each stage after it is a step harder, up to the full knobs from stage FULL_FROM. A start that
## cannot be lived through teaches nothing. (As shipped before, the bot died on the first stage six
## hunts of six; with the first stage at plain 1.0 it took one blow there, which is no fight.)

## The stage from which the knobs count in full.
const FULL_FROM := 4
## How much of the knobs the first stage has.
const FIRST := 0.3
## The stage from which `more_kinds` counts.
const KINDS_FROM := 3
## How fast the swarm's groups follow each other on the first stage, as a share of `swarm`.
const SWARM_FIRST := 0.4

## Every enemy but a boss.
static var health := 1.6
static var damage := 1.8
static var speed := 1.15
## How many stand in a pack.
static var pack := 1.3
static var boss_health := 1.5
static var boss_damage := 1.4
## Two leapers a pack from their first map, a warlock with every second pack instead of every third,
## and archers loose twice from the third map instead of the sixth.
static var more_kinds := true
## How fast the swarm's groups follow each other. 0 is no swarm at all.
static var swarm := 1.0
## How full the screen is kept: a share of the swarm's floor, the number awake it fills back up to. 0 is no floor.
static var crowd := 1.0
## The many that the swarm sends are weak, so that there can be many: their share of a draugr's health and blow.
## The danger is in the elites and the kinds that leap, shoot and cast.
static var fodder_health := 0.45
static var fodder_damage := 0.6
## Every pack on the map comes for him, one after another, and not only the ones he walks into. The boss waits.
static var hunted := true
## The swarm does not end with the boss: it comes on in waves, each harder than the last, and the clock runs on.
## He may leave by the portal or stay for the experience. Off, the map falls quiet at the boss's fall as it did.
static var endless := true
## How much lies on a stage's floor: a share of Level.MIRES patches of mud or water, and of Level.PLATES spike plates. 0 is none.
static var mire := 1.0


## How far a stage is on the way to FULL_FROM: 0 on the first, 1 from there.
static func steps(depth: int) -> float:
	return clampf((depth - 1.0) / (FULL_FROM - 1.0), 0.0, 1.0)


## How much of the knobs a stage has: FIRST on the first, 1 from FULL_FROM.
static func share(depth: int) -> float:
	return lerpf(FIRST, 1.0, steps(depth))


## What a knob is worth on a stage: a little over 1.0 on the first, itself from FULL_FROM.
static func eased(knob: float, depth: int) -> float:
	return lerpf(1.0, knob, share(depth))


static func kinds(depth: int) -> bool:
	return more_kinds and depth >= KINDS_FROM


## The swarm's pace on a stage: slower at first, `swarm` itself from FULL_FROM, and 0 while it is off.
static func swarm_at(depth: int) -> float:
	return swarm * lerpf(SWARM_FIRST, 1.0, steps(depth))


static func wild() -> void:
	health = 1.6
	damage = 1.8
	speed = 1.15
	pack = 1.3
	boss_health = 1.5
	boss_damage = 1.4
	more_kinds = true
	swarm = 1.0
	crowd = 1.0
	fodder_health = 0.45
	fodder_damage = 0.6
	hunted = true
	endless = true


## The game as it was. The checks run on this: they are about what enemies do, not how hard they hit.
static func calm() -> void:
	health = 1.0
	damage = 1.0
	speed = 1.0
	pack = 1.0
	boss_health = 1.0
	boss_damage = 1.0
	more_kinds = false
	swarm = 0.0
	crowd = 0.0
	fodder_health = 1.0
	fodder_damage = 1.0
	hunted = false
	endless = false
	mire = 0.0
