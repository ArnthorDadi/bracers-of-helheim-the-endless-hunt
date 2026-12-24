class_name Blessings
extends RefCounted
## Gifts of the gods on a hunt: one after each cleared stage, chosen from three. A fall takes them all.

## Name, what one gives, stat, kind, value, most he can hold, colour.
const ALL: Array[Array] = [
	["Thor's Fury", "+25% damage", &"damage", StatMod.Kind.INCREASED, 0.25, 5, Color("ff8a5c")],
	["Tyr's Edge", "+10% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.1, 5, Color("e070d0")],
	["Freyja's Grace", "+25 max health, and heals as much", &"max_health", StatMod.Kind.FLAT, 25.0, 5, Color("7fe08a")],
	["Idunn's Apple", "+1.2 health a second", &"regen", StatMod.Kind.FLAT, 1.2, 5, Color("a8e06a")],
	["Heimdall's Watch", "10% less damage taken", &"damage_taken", StatMod.Kind.INCREASED, -0.1, 4, Color("c9d2e0")],
	["Loki's Step", "+1 dodge", &"dodges", StatMod.Kind.FLAT, 1.0, 2, Color("6fd0c0")],
	["Skadi's Breath", "Adds 20% of damage as ice. Ice chills and slows.", &"added_ice", StatMod.Kind.FLAT, 0.2, 5, Color("9fd8ff")],
	["Surtr's Brand", "Adds 20% of damage as fire. Fire burns.", &"added_fire", StatMod.Kind.FLAT, 0.2, 5, Color("ff7a45")],
	["Thor's Spark", "Adds 20% of damage as lightning. Lightning shocks.", &"added_lightning", StatMod.Kind.FLAT, 0.2, 5, Color("7fb8ff")],
	["Ymir's Span", "25% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.25, 4, Color("e6c84f")],
	["Hermod's Haste", "Skills are 15% faster", &"speed", StatMod.Kind.INCREASED, 0.15, 5, Color("e8e8f0")],
	["Sleipnir's Stride", "10% faster on your feet", &"move_speed", StatMod.Kind.INCREASED, 0.1, 4, Color("d9a066")],
	["Fenrir's Hunger", "+1 health for each enemy a skill hits", &"life_on_hit", StatMod.Kind.FLAT, 1.0, 3, Color("ff5a6e")],
	["Hugin's Wing", "Thrown things pass through 1 more enemy", &"pierces", StatMod.Kind.FLAT, 1.0, 3, Color("c3d05a")],
]
## How many he chooses from.
const OFFERED := 3

## Which he holds, in the order he took them. One can be held several times.
var taken: Array[int] = []


static func title(blessing: int) -> String:
	return ALL[blessing][0]


static func text(blessing: int) -> String:
	return ALL[blessing][1]


static func color(blessing: int) -> Color:
	return ALL[blessing][6]


func held(blessing: int) -> int:
	return taken.count(blessing)


## Three different ones that he can still hold more of. Fewer when there are not three left.
func offer(rng: RandomNumberGenerator) -> Array[int]:
	var open: Array[int] = []
	for blessing: int in ALL.size():
		if held(blessing) < int(ALL[blessing][5]):
			open.append(blessing)
	var picked: Array[int] = []
	while picked.size() < OFFERED and not open.is_empty():
		picked.append(open.pop_at(rng.randi() % open.size()))
	return picked


## Everything he holds, as one change a stat.
func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for blessing: int in ALL.size():
		if held(blessing) > 0:
			all.append(StatMod.make(ALL[blessing][2], ALL[blessing][3], float(ALL[blessing][4]) * held(blessing)))
	return all


## Leaves out whatever is not a blessing, or one too many.
func unpack(data: Array) -> void:
	taken.clear()
	for blessing: Variant in data:
		if (blessing is int or blessing is float) and int(blessing) >= 0 and int(blessing) < ALL.size() and held(int(blessing)) < int(ALL[int(blessing)][5]):
			taken.append(int(blessing))
