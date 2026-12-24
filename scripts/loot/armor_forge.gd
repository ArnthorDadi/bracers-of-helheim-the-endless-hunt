class_name ArmorForge
extends RefCounted
## Makes armor. The helmet strikes true, the chest survives and the boots move.

## For each slot: stat, kind, tag, value at F, value at S, weight
const AFFIXES: Array[Array] = [
	[[&"crit_chance", StatMod.Kind.FLAT, &"", 0.03, 0.2, 1]],
	[[&"max_health", StatMod.Kind.FLAT, &"", 8.0, 50.0, 1]],
	[[&"move_speed", StatMod.Kind.INCREASED, &"", 0.03, 0.17, 1]],
]
## For each slot, what each grade gives, from F to S.
const VALUES: Array[Array] = [
	[0.03, 0.05, 0.08, 0.11, 0.15, 0.2],
	[8.0, 14.0, 20.0, 28.0, 38.0, 50.0],
	[0.03, 0.05, 0.07, 0.1, 0.13, 0.17],
]
const FIRST: Array[String] = ["Cracked", "Worn", "Sturdy", "Runed", "Jarl's"]
const LAST: Array[String] = ["Helm", "Mail", "Boots"]
## The best of each slot has a name of its own.
const BEST: Array[String] = ["Huginn's Eye", "Fafnir's Hide", "Sleipnir's Shoes"]
## The lower of the two grades that a drop of each rarity can be.
const LOWEST: Array[int] = [Armor.Grade.F, Armor.Grade.D, Armor.Grade.B, Armor.Grade.S]


static func make(slot: Armor.Slot, grade: Armor.Grade) -> Armor:
	var armor := Armor.new()
	armor.slot = slot
	armor.grade = grade
	armor.rarity = Armor.RARITIES[grade]
	armor.title = BEST[slot] if grade == Armor.Grade.S else "%s %s" % [FIRST[grade], LAST[slot]]
	var affix: Array = AFFIXES[slot][0]
	armor.mods = [StatMod.make(affix[0], affix[1], VALUES[slot][grade])]
	return armor


## Rarer drops are better grades: normal F or D, magic D or C, rare B or A, mythic S.
static func roll(rarity: Gear.Rarity, _depth: int, rng: RandomNumberGenerator) -> Armor:
	var slot := rng.randi() % Armor.Slot.size() as Armor.Slot
	var grade := LOWEST[rarity] + (rng.randi() % 2 if rarity != Gear.Rarity.MYTHIC else 0)
	return make(slot, grade as Armor.Grade)
