class_name ArmorForge
extends RefCounted
## Makes armor. The helmet strikes true, the chest survives and the boots move.

## For each slot: stat, kind, tag, value at F, value at S, weight
const AFFIXES: Array[Array] = [
	[[&"crit_chance", StatMod.Kind.FLAT, &"", 0.03, 0.2, 1]],
	[[&"max_health", StatMod.Kind.FLAT, &"", 8.0, 50.0, 1]],
	[[&"move_speed", StatMod.Kind.INCREASED, &"", 0.03, 0.17, 1]],
]
## For each slot, the least each grade gives, from F to S. A grade reaches up to one step under the next.
const VALUES: Array[Array] = [
	[0.03, 0.05, 0.08, 0.11, 0.15, 0.2],
	[8.0, 14.0, 20.0, 28.0, 38.0, 50.0],
	[0.03, 0.05, 0.07, 0.1, 0.13, 0.17],
]
## The most the best grade gives, and the smallest difference between two pieces, for each slot.
const TOP: Array[float] = [0.25, 62.0, 0.21]
const STEP: Array[float] = [0.01, 1.0, 0.01]
const FIRST: Array[String] = ["Cracked", "Worn", "Sturdy", "Runed", "Jarl's"]
const LAST: Array[String] = ["Helm", "Mail", "Boots"]
## The best of each slot has a name of its own.
const BEST: Array[String] = ["Huginn's Eye", "Fafnir's Hide", "Sleipnir's Shoes"]
## The lower of the two grades that a drop of each rarity can be.
const LOWEST: Array[int] = [Armor.Grade.F, Armor.Grade.D, Armor.Grade.B, Armor.Grade.S]


## The least and the most a grade gives in a slot: [low, high]. No two grades overlap.
static func band(slot: Armor.Slot, grade: Armor.Grade) -> Array[float]:
	var high: float = TOP[slot] if grade == Armor.Grade.S else VALUES[slot][grade + 1] - STEP[slot]
	return [VALUES[slot][grade], high]


## What a piece gives at `quality` (0 to 1) of its grade's range, in whole steps.
static func value_at(slot: Armor.Slot, grade: Armor.Grade, quality: float) -> float:
	var range := band(slot, grade)
	return snappedf(lerpf(range[0], range[1], clampf(quality, 0.0, 1.0)), STEP[slot])


## `quality` 0 is the least its grade gives.
static func make(slot: Armor.Slot, grade: Armor.Grade, quality := 0.0) -> Armor:
	var armor := Armor.new()
	armor.slot = slot
	armor.grade = grade
	armor.rarity = Armor.RARITIES[grade]
	armor.title = BEST[slot] if grade == Armor.Grade.S else "%s %s" % [FIRST[grade], LAST[slot]]
	_set_quality(armor, quality)
	return armor


static func _set_quality(armor: Armor, quality: float) -> void:
	armor.quality = clampf(quality, 0.0, 1.0)
	var affix: Array = AFFIXES[armor.slot][0]
	armor.mods = [StatMod.make(affix[0], affix[1], value_at(armor.slot, armor.grade, armor.quality))]


## An ember's work: the piece keeps its grade and lands somewhere else in that grade's range.
static func reroll(armor: Armor, rng: RandomNumberGenerator) -> void:
	var before := armor.mods[0].value
	for attempt: int in 20:
		_set_quality(armor, rng.randf())
		if not is_equal_approx(armor.mods[0].value, before):
			return


## Rarer drops are better grades: normal F or D, magic D or C, rare B or A, mythic S.
static func roll(rarity: Gear.Rarity, _depth: int, rng: RandomNumberGenerator) -> Armor:
	var slot := rng.randi() % Armor.Slot.size() as Armor.Slot
	var grade := LOWEST[rarity] + (rng.randi() % 2 if rarity != Gear.Rarity.MYTHIC else 0)
	# Its place in the grade's range comes from dice of its own, so the caller's dice are drawn no more
	# often than before grades had a range.
	var own := RandomNumberGenerator.new()
	own.seed = hash([rng.state, slot, grade])
	return make(slot, grade as Armor.Grade, own.randf())
