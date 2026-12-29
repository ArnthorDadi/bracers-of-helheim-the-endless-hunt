class_name Boons
extends RefCounted
## What souls have bought him for good. Souls buy ranks, and no fall takes them back.

## Name, what one rank gives, stat, kind, value a rank, most ranks, souls for the first rank.
const ALL: Array[Array] = [
	# At +10 five ranks won a cursed hunt no more often than none (4 of 12 against 6 of 18), while five ranks
	# of Mending, Iron hide or Wrath each won 5 of 6.
	["Vigor", "+15 max health", &"max_health", StatMod.Kind.FLAT, 15.0, 5, 2],
	# Five ranks won a cursed hunt 5 times in 6, as often as five of Iron hide or Wrath: so it costs what they cost.
	["Mending", "+0.4 health a second", &"regen", StatMod.Kind.FLAT, 0.4, 5, 3],
	["Iron hide", "4% less damage taken", &"damage_taken", StatMod.Kind.INCREASED, -0.04, 5, 3],
	["Wrath", "6% more damage", &"damage", StatMod.Kind.INCREASED, 0.06, 5, 3],
	["Reach", "8% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.08, 3, 3],
	["Storm", "Adds 5% of damage as lightning", &"added_lightning", StatMod.Kind.FLAT, 0.05, 3, 4],
	["Piercing", "Thrown things pass through 1 more", &"pierces", StatMod.Kind.FLAT, 1.0, 2, 6],
	["Second wind", "+1 dodge", &"dodges", StatMod.Kind.FLAT, 1.0, 1, 12],
	["Keen eye", "+3% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.03, 5, 3],
]
const COUNT := 9
## A bare run has less health and gives none back for nothing, and ranged attacks lock on there: a rank of Vigor is
## worth less, and Mending and Piercing are neither sold nor felt.
const VIGOR := 0
const BARE_VIGOR := 3.0
const NOT_IN_BARE: Array[int] = [1, 6]

var ranks: Array[int] = []


func _init() -> void:
	ranks.resize(COUNT)
	ranks.fill(0)


## Those the start menu sells.
static func offered() -> Array[int]:
	var all: Array[int] = []
	all.assign(range(COUNT).filter(func(boon: int) -> bool: return not NOT_IN_BARE.has(boon)))
	return all


## What one rank is worth, and the words for it.
static func worth(boon: int) -> float:
	return BARE_VIGOR if Bare.on and boon == VIGOR else float(ALL[boon][4])


static func gives(boon: int) -> String:
	return "+%d max health" % int(BARE_VIGOR) if Bare.on and boon == VIGOR else ALL[boon][1]


static func most(boon: int) -> int:
	return ALL[boon][5]


## Souls for the next rank. Each rank costs as much again as the first. Zero when there is none left.
func cost(boon: int) -> int:
	return 0 if ranks[boon] >= most(boon) else int(ALL[boon][6]) * (ranks[boon] + 1)


## Everything he has bought, as one change a stat.
func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for boon: int in COUNT:
		if ranks[boon] > 0 and not (Bare.on and NOT_IN_BARE.has(boon)):
			all.append(StatMod.make(ALL[boon][2], ALL[boon][3], worth(boon) * ranks[boon]))
	return all


func unpack(data: Array) -> void:
	for boon: int in COUNT:
		ranks[boon] = clampi(int(data[boon]), 0, most(boon))
