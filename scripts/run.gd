class_name Run
extends RefCounted
## One hunt: a set number of maps, each deeper than the last. A fall ends it, and so does clearing the last.

## Maps in a hunt. The last one holds the end of it.
const LENGTH := 10
## Below the last map, where the one who owns the hunt waits. Only those who have won before find the way down.
const DEPTHS := LENGTH + 1
## The first stages are as they were. From the next on, enemies gain this much health and damage a stage
## on top of their own growth: by then the gifts of the gods have made him far stronger than his runes alone.
const EARLY := 3
const LATE_HEALTH := 1.18
## Damage grows little: his health does not keep up with it, and blows that take a third of him at once are
## no fight. The late stages bite through speed instead: more blows land, each one bearable.
const LATE_DAMAGE := 1.03
## How much faster draugr run, a stage.
const LATE_HASTE := 1.025


## The first stage is fought with a sleeping bracer: one socket, the skill alone, no bonuses. Its dead
## and its boss have this share of their health, so the fight is as long as it was with a support.
const FIRST_EASE := 0.75


static func first_ease(stage: int) -> float:
	if Bare.on:
		return FIRST_EASE * Bare.ease_of(stage)
	return FIRST_EASE if stage <= 1 else 1.0


## How much more health enemies have on this stage for the gifts he holds by now. 1 on the early stages.
static func late_health(stage: int) -> float:
	return pow(LATE_HEALTH, maxi(0, stage - EARLY))


static func late_damage(stage: int) -> float:
	return pow(LATE_DAMAGE, maxi(0, stage - EARLY))


## How much faster draugr run on this stage.
static func late_haste(stage: int) -> float:
	return pow(LATE_HASTE, maxi(0, stage - EARLY))


static func is_last(stage: int) -> bool:
	return stage >= LENGTH


static func is_depths(stage: int) -> bool:
	return stage > LENGTH


static func title(stage: int) -> String:
	if is_depths(stage):
		return "Helheim"
	var length := Bare.length if Bare.on else LENGTH
	return "Stage %d of %d" % [mini(stage, length), length]
