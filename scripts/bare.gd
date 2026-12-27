class_name Bare
extends RefCounted
## The bare run: is the fight fun on its own? One skill, the dead, their bosses and the places they stand in.
## No upgrade of any kind, no loot, no doors, no hall, and nothing is saved. A fall starts it over.
## The rest of the game is only switched off here, so a system comes back by taking its check of `on` away.

## True while a bare run is played. Main sets it as it starts.
static var on := false

## Three stages: every boss once, every place once.
const LENGTH := 3
const BIOMES: Array[Biome.Kind] = [Biome.Kind.BARROW, Biome.Kind.FORGE, Biome.Kind.ICE]
## What stands in for all the upgrades he does not have: the share of a blow he takes, and the share of their
## health the dead and their bosses have. Turn these to make the whole run harder or easier.
static var harm := 0.5
static var foe_health := 0.65
## And again for each stage after the first. They grow by about 1.3 to 1.4 a stage and he does not, so at 0.7 a stage
## is harder only for who comes in it: archers, leapers, casters.
static var harm_step := 0.7
static var foe_health_step := 0.7
## How full the screen is kept with the dead: a share of what the first stage has.
static var crowd := 0.75
## Seconds added between two blows of any skill. The quick ones slow down most, and each blow lands that much
## harder, so the same time in the fight does the same harm: fewer blows, and every one is felt.
static var wait := 0.55
## Enemies more that a throw passes through: one weak body would waste most of a blow this heavy.
const THROUGH := 1
## The skill he fights with, its name in the letters the menu can cut, and what it does here, where hits leave
## no burn, chill or shock behind.
const SKILLS: Array[Array] = [
	[&"mjolnir", "Mjolnir's Call", "throw a hammer through 2 enemies."],
	[&"jotunn", "Jotunn Slam", "smash the ground in front of you."],
	[&"nifl", "Breath of Niflheim", "a burst all around you. Slow."],
	[&"storm", "Wrath of Thor", "lightning that jumps to 3 more."],
	[&"surtr", "Surtr's Fall", "bring fire down in front of you."],
	[&"hrim", "Hrimnir's Spear", "throw a spear of ice through 2."],
	[&"lance", "Gungnir's Flight", "a spear through 4 enemies. Slow."],
]


## The map of a stage: its place, and nothing that makes it harder or pays for that.
static func offer(stage: int) -> MapOffer:
	var plain := MapOffer.new()
	plain.biome = BIOMES[(stage - 1) % BIOMES.size()]
	return plain


## The share of their full health the dead and their bosses have on a stage.
static func ease_of(stage: int) -> float:
	return foe_health * pow(foe_health_step, stage - 1)


## The share of a blow he takes on a stage.
static func harm_on(stage: int) -> float:
	return harm * pow(harm_step, stage - 1)


## The skill at the pace of a bare run.
static func pace(spec: SkillSpec) -> void:
	var slower := (spec.cooldown + wait) / spec.cooldown
	spec.cooldown *= slower
	for element: StringName in spec.parts:
		spec.parts[element] = float(spec.parts[element]) * slower
	if spec.rune.shape == Rune.Shape.PROJECTILE:
		spec.pierces += THROUGH


static func is_last(stage: int) -> bool:
	return stage >= LENGTH
