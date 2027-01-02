class_name Bare
extends RefCounted
## The run: one skill, the dead, their bosses and the places they stand in. What holds on which stage, and what the run
## leaves out. It keeps nothing: its numbers stand in HunterNumbers, DeadNumbers, GroundNumbers and StageNumbers.
## A room shuts behind him until it is cleared, and what falls there leaves experience for his levels. The
## run itself is not saved: a fall starts it over. What he earns in it, and buys with that in the start menu, is.

## The stages of a round, which he is told is a phase.
const ROUND := 3
const BIOMES: Array[Biome.Kind] = [Biome.Kind.BARROW, Biome.Kind.FORGE, Biome.Kind.ICE]
## Less than this share of his health, and a spring is likelier (StageNumbers.spring_more).
const SPRING_LOW := 0.1
## What heals him for hitting, which would undo every mistake, and what shoots through enemies, for which there is no use
## as ranged attacks lock on: no such rune is found here, and no such weapon.
const NO_RUNES: Array[StringName] = [&"oath", &"mercy", &"fang", &"volley", &"barb", &"lance"]
## The skill runes as they are here: [damage of a hit, seconds between two]. The hunt's
## own are quicker and lighter. Here each blow is heavier and there are fewer of them, and every one is felt.
const RUNES: Dictionary[StringName, Array] = {
	&"mjolnir": [49.0, 1.0], &"jotunn": [59.0, 1.3], &"nifl": [28.0, 1.95], &"storm": [42.0, 1.45],
	&"surtr": [35.0, 1.3], &"hrim": [25.0, 0.4], &"lance": [61.0, 1.45],
}
## The skill he fights with, its name in the letters the menu can cut, and what it does here, where hits leave
## no burn, chill or shock behind.
const SKILLS: Array[Array] = [
	[&"mjolnir", "Mjolnir's Call", "throw a hammer at one enemy."],
	[&"jotunn", "Jotunn Slam", "smash the ground in front of you."],
	[&"nifl", "Breath of Niflheim", "a burst all around you. Slow."],
	[&"storm", "Wrath of Thor", "lightning that jumps to 3 more."],
	[&"surtr", "Surtr's Fall", "bring fire down in front of you."],
	[&"hrim", "Hrimnir's Spear", "thrust, spin, throw and recall."],
]


## The place a stage lies in.
static func realm_of(stage: int) -> Biome.Kind:
	return BIOMES[(stage - 1) % BIOMES.size()]


## Whether a stage has a spring, for him who comes there with this share of his health. Never in the first round.
static func finds_spring(stage: int, share: float, map_seed: int) -> bool:
	if round_of(stage) < 2:
		return false
	# Its own dice: the map is the same with or without it.
	var dice := RandomNumberGenerator.new()
	dice.seed = map_seed * 47 + 811
	return dice.randf() * 100.0 < StageNumbers.spring_chance + (StageNumbers.spring_more if share < SPRING_LOW else 0.0)


## How many rooms of a stage hold the dead.
static func fights_on(stage: int) -> int:
	return StageNumbers.fights + StageNumbers.round_fights * (round_of(stage) - 1)


## Whether a stage has a shrine of Hel. Its own dice too.
static func finds_shrine(map_seed: int) -> bool:
	var dice := RandomNumberGenerator.new()
	dice.seed = map_seed * 59 + 337
	return dice.randf() * 100.0 < StageNumbers.shrine_chance


## Which round a stage belongs to, from 1.
static func round_of(stage: int) -> int:
	return 1 + (stage - 1) / ROUND


## Where all the bosses so far wait, one after the other joining in: the third stage of each round, and the end of a
## run that stops short of one.
static func is_finale(stage: int) -> bool:
	return stage % ROUND == 0 or stage >= StageNumbers.length and round_of(stage) > 1


## Who fights there, in the order they come: each its place in Foes.bosses, and the round it is from. Those of the
## earlier rounds are as they were then.
static func lords_of(stage: int) -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for round_from: int in range(1, round_of(stage) + 1):
		for kind: int in Foes.bosses().size():
			all.append(Vector2i(kind, round_from))
	return all


## Named ones hold the arena in place of a boss: the last round's three wait at its end.
static func has_champions(stage: int) -> bool:
	return round_of(stage) >= 3 and not is_finale(stage)


## Health, damage and speed as they are on a stage.
static func in_round(numbers: Vector3, stage: int) -> Vector3:
	var after := round_of(stage) - 1
	return Vector3(roundf(numbers.x * (1.0 + after * DeadNumbers.round_health / 100.0)), snappedf(numbers.y * (1.0 + after * DeadNumbers.round_damage / 100.0), 0.1), numbers.z)


## What it says under a stage's name as it begins. "" where there is nothing new.
static func omen(stage: int) -> String:
	if is_finale(stage):
		return "%s bosses wait for you" % ["Three", "Six", "Nine"][round_of(stage) - 1]
	if stage == ROUND + 1:
		return "Phase 2: the dead are stronger, and the bosses have learned"
	if stage == ROUND * 2 + 1:
		return "Phase 3: champions hold the arena"
	return ""


static func is_last(stage: int) -> bool:
	return stage >= StageNumbers.length
