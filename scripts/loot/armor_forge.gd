class_name ArmorForge
extends RefCounted
## Makes random armor. The helmet finds, the chest survives and the boots move.

## For each slot: stat, kind, tag, lowest, highest, weight
const AFFIXES: Array[Array] = [
	[
		[&"find", StatMod.Kind.INCREASED, &"", 0.2, 0.5, 8],
		[&"drop_chance", StatMod.Kind.INCREASED, &"", 0.15, 0.35, 8],
		[&"pickup", StatMod.Kind.INCREASED, &"", 0.4, 1.0, 8],
		[&"sight", StatMod.Kind.INCREASED, &"", 0.25, 0.6, 6],
		[&"warn", StatMod.Kind.FLAT, &"", 1.0, 1.0, 4],
	],
	[
		[&"max_health", StatMod.Kind.FLAT, &"", 15.0, 35.0, 10],
		[&"damage_taken", StatMod.Kind.INCREASED, &"", -0.14, -0.06, 8],
		[&"life_on_kill", StatMod.Kind.FLAT, &"", 1.0, 3.0, 7],
		[&"regen", StatMod.Kind.FLAT, &"", 0.5, 1.5, 7],
		[&"blood", StatMod.Kind.INCREASED, &"", 0.3, 0.8, 5],
	],
	[
		[&"move_speed", StatMod.Kind.INCREASED, &"", 0.06, 0.15, 10],
		[&"dodge_recharge", StatMod.Kind.INCREASED, &"", 0.15, 0.4, 8],
		[&"dodge_length", StatMod.Kind.INCREASED, &"", 0.15, 0.35, 6],
		[&"fire_trail", StatMod.Kind.FLAT, &"", 0.2, 0.4, 5],
		[&"dodges", StatMod.Kind.FLAT, &"", 1.0, 1.0, 3],
	],
]
const LAST: Array[Array] = [["Helm", "Crown", "Gaze"], ["Mail", "Hide", "Plate"], ["Treads", "Stride", "Boots"]]
const PLAIN: Array[String] = ["Runed Helm", "Runed Mail", "Runed Boots"]
## One for each slot: title, mods as [stat, kind, value]
const MYTHICS: Array[Array] = [
	["Huginn's Eye", [[&"warn", StatMod.Kind.FLAT, 1.0], [&"sight", StatMod.Kind.INCREASED, 1.0], [&"drop_chance", StatMod.Kind.INCREASED, 0.5]]],
	["Fafnir's Hide", [[&"damage_taken", StatMod.Kind.INCREASED, -0.25], [&"max_health", StatMod.Kind.FLAT, 60.0], [&"move_speed", StatMod.Kind.INCREASED, -0.1]]],
	["Sleipnir's Shoes", [[&"dodges", StatMod.Kind.FLAT, 2.0], [&"fire_trail", StatMod.Kind.FLAT, 0.6]]],
]


## There is no normal armor. It would do nothing.
static func roll(rarity: Gear.Rarity, depth: int, rng: RandomNumberGenerator) -> Armor:
	var armor := Armor.new()
	armor.slot = rng.randi() % Armor.Slot.size() as Armor.Slot
	armor.rarity = maxi(rarity, Gear.Rarity.MAGIC) as Gear.Rarity
	if armor.rarity == Gear.Rarity.MYTHIC:
		var recipe: Array = MYTHICS[armor.slot]
		armor.title = recipe[0]
		for mod: Array in recipe[1]:
			armor.mods.append(StatMod.make(mod[0], mod[1], mod[2]))
		return armor
	reroll_mods(armor, depth, rng)
	armor.title = PLAIN[armor.slot]
	if armor.rarity == Gear.Rarity.RARE:
		armor.title = "%s %s" % [BracerForge.FIRST[rng.randi() % BracerForge.FIRST.size()], LAST[armor.slot][rng.randi() % LAST[armor.slot].size()]]
	return armor


static func reroll_mods(armor: Armor, depth: int, rng: RandomNumberGenerator) -> void:
	BracerForge.roll_mods(armor, AFFIXES[armor.slot], depth, rng)
