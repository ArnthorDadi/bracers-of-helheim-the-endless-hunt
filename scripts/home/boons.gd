class_name Boons
extends RefCounted
## What souls have bought him for good. Souls buy ranks, and no fall takes them back.

## Name, what one rank gives, stat, kind, value a rank, most ranks, souls for the first rank.
const ALL: Array[Array] = [
	["Vigor", "+3 max health", &"max_health", StatMod.Kind.FLAT, 3.0, 5, 2],
	["Mending", "+0.4 health a second", &"regen", StatMod.Kind.FLAT, 0.4, 5, 3],
	["Iron hide", "4% less damage taken", &"damage_taken", StatMod.Kind.INCREASED, -0.04, 5, 3],
	["Wrath", "6% more damage", &"damage", StatMod.Kind.INCREASED, 0.06, 5, 3],
	["Reach", "8% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.08, 3, 3],
	["Storm", "Adds 5% of damage as lightning", &"added_lightning", StatMod.Kind.FLAT, 0.05, 3, 4],
	["Piercing", "Thrown things pass through 1 more", &"pierces", StatMod.Kind.FLAT, 1.0, 2, 6],
	["Second wind", "+1 dodge", &"dodges", StatMod.Kind.FLAT, 1.0, 1, 12],
	["Keen eye", "+3% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.03, 5, 3],
	# No stat: the player asks for it himself when a blow would kill him (Player._lose).
	["Second chance", "Once a hunt, a blow that would kill you leaves you at 10 health", &"", StatMod.Kind.FLAT, 10.0, 1, 20],
]
const COUNT := 10
## The place of the one that saves him once a hunt, and the health it leaves him at.
const SECOND_CHANCE := 9
## Nothing gives health back for nothing, and ranged attacks lock on: Mending and Piercing are neither sold nor felt. They
## keep their places, for a save holds the ranks in this order.
const LEFT_OUT: Array[int] = [1, 6]

var ranks: Array[int] = []


func _init() -> void:
	ranks.resize(COUNT)
	ranks.fill(0)


## Those the start menu sells.
static func offered() -> Array[int]:
	var all: Array[int] = []
	all.assign(range(COUNT).filter(func(boon: int) -> bool: return not LEFT_OUT.has(boon)))
	return all


## What one rank is worth, and the words for it.
static func worth(boon: int) -> float:
	return float(ALL[boon][4])


static func gives(boon: int) -> String:
	return ALL[boon][1]


static func most(boon: int) -> int:
	return ALL[boon][5]


## Souls for the next rank. Each rank costs as much again as the first. Zero when there is none left.
func cost(boon: int) -> int:
	return 0 if ranks[boon] >= most(boon) else int(ALL[boon][6]) * (ranks[boon] + 1)


## What the cheapest rank still to be had costs. 0 once all are bought.
func cheapest() -> int:
	var least := 0
	for boon: int in COUNT:
		var price := cost(boon)
		if price > 0 and not LEFT_OUT.has(boon) and (least == 0 or price < least):
			least = price
	return least


## Everything he has bought, as one change a stat.
func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for boon: int in COUNT:
		if ranks[boon] > 0 and not LEFT_OUT.has(boon) and ALL[boon][2] != &"":
			all.append(StatMod.make(ALL[boon][2], ALL[boon][3], worth(boon) * ranks[boon]))
	return all


func unpack(data: Array) -> void:
	for boon: int in COUNT:
		ranks[boon] = clampi(int(data[boon]), 0, most(boon))
