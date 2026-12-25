class_name Artifacts
extends RefCounted
## Things of power found on a hunt, in the pick of a chest or of a fallen boss. Each one makes his skills
## or himself better in one way, for the whole hunt. He holds each once, they are never replaced, and a fall
## takes them all.

const COLOR := Color("ff7ab8")
## Id, name, what it gives, stat, kind, value; and for one with a price a second stat, kind and value.
## A saved hunt keeps them by id, so the order is free.
const ALL: Array[Array] = [
	[&"gungnir", "Gungnir's Splinter", "Throws 1 more of whatever you throw", &"projectiles", StatMod.Kind.FLAT, 1.0],
	[&"whetstone", "Hrungnir's Whetstone", "+30% damage", &"damage", StatMod.Kind.INCREASED, 0.3],
	[&"tyr_hand", "Tyr's Hand", "+15% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.15],
	[&"gleipnir", "Gleipnir's Thread", "Hammers and bolts leap to 1 more enemy", &"chains", StatMod.Kind.FLAT, 1.0],
	[&"feather", "Muninn's Feather", "Thrown things pass through 2 more enemies", &"pierces", StatMod.Kind.FLAT, 2.0],
	[&"knuckle", "Ymir's Knuckle", "30% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.3],
	[&"horseshoe", "Sleipnir's Shoe", "Skills are 20% faster", &"speed", StatMod.Kind.INCREASED, 0.2],
	[&"megingjord", "Megingjord", "+40 max health", &"max_health", StatMod.Kind.FLAT, 40.0],
	[&"brisingamen", "Brisingamen", "15% less damage taken", &"damage_taken", StatMod.Kind.INCREASED, -0.15],
	[&"seed", "Idunn's Seed", "+1.5 health a second", &"regen", StatMod.Kind.FLAT, 1.5],
	[&"fang", "Fenrir's Fang", "+3 health for each kill", &"life_on_kill", StatMod.Kind.FLAT, 3.0],
	[&"coal", "Surtr's Coal", "Adds 25% of damage as fire. Fire burns.", &"added_fire", StatMod.Kind.FLAT, 0.25],
	[&"tear", "Skadi's Tear", "Adds 25% of damage as ice. Ice chills and slows.", &"added_ice", StatMod.Kind.FLAT, 0.25],
	[&"spark", "Thrud's Spark", "Adds 25% of damage as lightning. Lightning shocks.", &"added_lightning", StatMod.Kind.FLAT, 0.25],
	[&"draupnir", "Draupnir", "Gathers what lies 60% further off", &"pickup", StatMod.Kind.INCREASED, 0.6],
	[&"eye", "Heimdall's Eye", "The map shows 50% further", &"sight", StatMod.Kind.INCREASED, 0.5],
	[&"cloak", "Freyja's Cloak", "Dodges carry 30% further", &"dodge_length", StatMod.Kind.INCREASED, 0.3],
	[&"tail", "Ratatoskr's Tail", "Dodges come back 30% faster", &"dodge_recharge", StatMod.Kind.INCREASED, 0.3],
	[&"hourglass", "Skuld's Hourglass", "Each stage's clock runs 45 seconds longer", &"stage_time", StatMod.Kind.FLAT, 45.0],
	[&"mead", "Kvasir's Mead", "Experience shards are worth 25% more", &"shard_worth", StatMod.Kind.INCREASED, 0.25],
	[&"bristle", "Gullinbursti's Bristle", "+1 dodge", &"dodges", StatMod.Kind.FLAT, 1.0],
	[&"spur", "Hofvarpnir's Spur", "12% faster on your feet", &"move_speed", StatMod.Kind.INCREASED, 0.12],
	[&"nail", "Naglfar's Nail", "The slain burst, for 15% of their health", &"explode", StatMod.Kind.FLAT, 0.15],
	[&"ash", "Muspel's Ash", "Your dodge leaves fire: 50% of your hardest hit", &"fire_trail", StatMod.Kind.FLAT, 0.5],
	# Those with a price: a larger boon than the others give, and a second change that costs him.
	[&"pelt", "Bjarki's Pelt", "+60% damage. You take 25% more damage.", &"damage", StatMod.Kind.INCREASED, 0.6, &"damage_taken", StatMod.Kind.INCREASED, 0.25],
	[&"mask", "Hel's Half-Mask", "+30% chance of a critical hit. 25 less max health.", &"crit_chance", StatMod.Kind.FLAT, 0.3, &"max_health", StatMod.Kind.FLAT, -25.0],
	[&"anvil", "Eitri's Anvil", "50% wider blasts. Skills are 15% slower.", &"radius", StatMod.Kind.INCREASED, 0.5, &"speed", StatMod.Kind.INCREASED, -0.15],
	[&"quiver", "Ullr's Quiver", "Throws 2 more. Each hit is 25% softer.", &"projectiles", StatMod.Kind.FLAT, 2.0, &"damage", StatMod.Kind.MORE, -0.25],
	# Two for blasts, last as every new one is: what only a gift gave before.
	[&"scale", "Jörmungandr's Scale", "Blasts strike again, for 20% of the hit", &"aftershock", StatMod.Kind.FLAT, 0.2],
	[&"cinder", "Logi's Cinder", "Blasts leave fire on the ground, burning for 25% of the hit", &"burning", StatMod.Kind.FLAT, 0.25],
	# Two that no gift and no other artifact stands in for: health from every hit, and better finds.
	[&"tooth", "Sköll's Tooth", "+1 health for each enemy a skill hits", &"life_on_hit", StatMod.Kind.FLAT, 1.0],
	[&"ring", "Andvaranaut", "Rarer loot turns up 30% more often", &"find", StatMod.Kind.INCREASED, 0.3],
	# The only thing that gives it: without one the Stats page's line on ambushes could never change.
	[&"horn", "Gjallarhorn", "The map shows where ambushes wait", &"warn", StatMod.Kind.FLAT, 1.0],
	# Two that only a support rune gave: a throw that comes back, at a price as the rune has one, and a blast that pulls.
	[&"grip", "Járngreipr", "Thrown things come back to you. Each hit is 15% softer.", &"returns", StatMod.Kind.FLAT, 1.0, &"damage", StatMod.Kind.MORE, -0.15],
	[&"net", "Rán's Net", "Blasts pull enemies to their middle", &"pull", StatMod.Kind.FLAT, 1.0],
	# Two more with a price: a wide leap that hits softer, and faster growth that leaves him open.
	[&"claw", "Hati's Claw", "Hammers and bolts leap to 2 more enemies. Each hit is 20% softer.", &"chains", StatMod.Kind.FLAT, 2.0, &"damage", StatMod.Kind.MORE, -0.2],
	[&"bargain", "Odin's Bargain", "Experience shards are worth 50% more. You take 15% more damage.", &"shard_worth", StatMod.Kind.INCREASED, 0.5, &"damage_taken", StatMod.Kind.INCREASED, 0.15],
	# Four more with a price, of the hunter himself and not of his skills: a thick hide that slows him, a wing that
	# thins him, health from the many he fells at the cost of every blow he takes, and dodges in number that come back slowly.
	[&"hide", "Nidhogg's Hide", "+80 max health. 10% slower on your feet.", &"max_health", StatMod.Kind.FLAT, 80.0, &"move_speed", StatMod.Kind.INCREASED, -0.1],
	[&"wing", "Valkyrie's Wing", "25% faster on your feet. 20 less max health.", &"move_speed", StatMod.Kind.INCREASED, 0.25, &"max_health", StatMod.Kind.FLAT, -20.0],
	[&"collar", "Garm's Collar", "+6 health for each kill. You take 15% more damage.", &"life_on_kill", StatMod.Kind.FLAT, 6.0, &"damage_taken", StatMod.Kind.INCREASED, 0.15],
	[&"boot", "Vidar's Boot", "+2 dodges. Dodges come back 25% slower.", &"dodges", StatMod.Kind.FLAT, 2.0, &"dodge_recharge", StatMod.Kind.INCREASED, -0.25],
]

## The three that add an element show it in their picture: the frame stays an artifact's own.
const TINTS: Dictionary = {&"coal": Color("ff7a45"), &"tear": Color("9fd8ff"), &"spark": Color("ffe066")}

## The things that only some shapes of skill use, and the shapes that use each: more thrown and passing
## through are a throw's, a leap is a throw's or a bolt's, a second strike and fire on the ground are a blast's.
const SHAPED: Dictionary = {
	&"projectiles": [Rune.Shape.PROJECTILE], &"pierces": [Rune.Shape.PROJECTILE], &"chains": [Rune.Shape.PROJECTILE, Rune.Shape.BOLT],
	&"aftershock": [Rune.Shape.SLAM, Rune.Shape.NOVA], &"burning": [Rune.Shape.SLAM, Rune.Shape.NOVA],
	&"returns": [Rune.Shape.PROJECTILE], &"pull": [Rune.Shape.SLAM, Rune.Shape.NOVA]}

## The ids of those he holds, in the order he took them.
var held: Array[StringName] = []


static func row(id: StringName) -> Array:
	for one: Array in ALL:
		if one[0] == id:
			return one
	return []


static func title(id: StringName) -> String:
	return row(id)[1]


static func says(id: StringName) -> String:
	return row(id)[2]


## Whether it changes a second thing, to his cost.
static func has_price(id: StringName) -> bool:
	return row(id).size() >= 9


## Whether it changes this stat, by its boon or by its price.
static func touches(id: StringName, stat: StringName) -> bool:
	var one := row(id)
	return not one.is_empty() and (one[3] == stat or (one.size() >= 9 and one[6] == stat))


## The color its picture is painted in.
static func tint(id: StringName) -> Color:
	return TINTS.get(id, COLOR)


## False for one whose boon does nothing for any skill he carries. True when he carries none: nothing is known then.
static func fits(id: StringName, carried: Array[StringName]) -> bool:
	return stat_fits(row(id)[3], carried)


## Whether a change to this stat does anything for a skill he carries. The gifts ask the same.
static func stat_fits(stat: StringName, carried: Array[StringName]) -> bool:
	if not SHAPED.has(stat):
		return true
	var skills := 0
	for id: StringName in carried:
		var rune := RuneLibrary.find(id)
		if rune == null:
			continue
		skills += 1
		if SHAPED[stat].has(rune.shape):
			return true
	return skills == 0


## Any one of them.
static func roll(rng: RandomNumberGenerator) -> StringName:
	return ALL[rng.randi() % ALL.size()][0]


func has(id: StringName) -> bool:
	return held.has(id)


func take(id: StringName) -> void:
	if not row(id).is_empty() and not has(id):
		held.append(id)


## Those he does not hold, and that are none of `taken`.
func open(taken: Array[StringName] = []) -> Array[StringName]:
	var left: Array[StringName] = []
	for one: Array in ALL:
		if not has(one[0]) and not taken.has(one[0]):
			left.append(one[0])
	return left


func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for id: StringName in held:
		var one := row(id)
		all.append(StatMod.make(one[3], one[4], float(one[5])))
		if has_price(id):
			all.append(StatMod.make(one[6], one[7], float(one[8])))
	return all


func pack() -> Array:
	return held.map(func(id: StringName) -> String: return String(id))


## Ids it does not know are left out: a save from a newer or older game still loads.
func unpack(data: Variant) -> void:
	held.clear()
	if data is Array:
		for id: Variant in data:
			if id is String:
				take(StringName(id))
