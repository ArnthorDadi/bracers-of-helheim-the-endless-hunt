class_name Artifacts
extends RefCounted
## Things of power found on a hunt, in the pick of a chest or of a fallen boss. Each one makes his skills
## or himself better in one way, for the whole hunt. He holds each once, they are never replaced, and a fall
## takes them all.

const COLOR := Color("ff7ab8")
## What its changes are marked with (StatMod.source).
const SOURCE := &"artifact"
## Id, name, what it gives, stat, kind, value; and for one with a price a second stat, kind and value.
## A saved hunt keeps them by id, so the order is free.
const ALL: Array[Array] = [
	[&"gungnir", "Gungnir's Splinter", "Throws 1 more of whatever you throw. Each hit is 25% softer.", &"projectiles", StatMod.Kind.FLAT, 1.0, &"damage", StatMod.Kind.MORE, -0.25],
	[&"whetstone", "Hrungnir's Whetstone", "+15% damage", &"damage", StatMod.Kind.INCREASED, 0.15],
	[&"tyr_hand", "Tyr's Hand", "+8% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.08],
	[&"gleipnir", "Gleipnir's Thread", "Hammers and bolts leap to 1 more enemy. Each hit is 15% softer.", &"chains", StatMod.Kind.FLAT, 1.0, &"damage", StatMod.Kind.MORE, -0.15],
	[&"feather", "Muninn's Feather", "Thrown things pass through 2 more enemies. Each hit is 25% softer.", &"pierces", StatMod.Kind.FLAT, 2.0, &"damage", StatMod.Kind.MORE, -0.25],
	[&"knuckle", "Ymir's Knuckle", "15% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.15],
	[&"horseshoe", "Sleipnir's Shoe", "Skills are 10% faster", &"speed", StatMod.Kind.INCREASED, 0.1],
	[&"megingjord", "Megingjord", "+20 max health", &"max_health", StatMod.Kind.FLAT, 20.0],
	[&"brisingamen", "Brisingamen", "8% less damage taken", &"damage_taken", StatMod.Kind.INCREASED, -0.08],
	[&"seed", "Idunn's Seed", "+0.75 health a second", &"regen", StatMod.Kind.FLAT, 0.75],
	[&"fang", "Fenrir's Fang", "+1.5 health for each kill", &"life_on_kill", StatMod.Kind.FLAT, 1.5],
	[&"coal", "Surtr's Coal", "Adds 12% of damage as fire. Fire burns.", &"added_fire", StatMod.Kind.FLAT, 0.12],
	[&"tear", "Skadi's Tear", "Adds 12% of damage as ice. Ice chills and slows.", &"added_ice", StatMod.Kind.FLAT, 0.12],
	[&"spark", "Thrud's Spark", "Adds 12% of damage as lightning. Lightning shocks.", &"added_lightning", StatMod.Kind.FLAT, 0.12],
	[&"draupnir", "Draupnir", "Gathers what lies 60% further off", &"pickup", StatMod.Kind.INCREASED, 0.6],
	[&"eye", "Heimdall's Eye", "The map shows 50% further", &"sight", StatMod.Kind.INCREASED, 0.5],
	[&"cloak", "Freyja's Cloak", "Dodges carry 15% further", &"dodge_length", StatMod.Kind.INCREASED, 0.15],
	[&"tail", "Ratatoskr's Tail", "Dodges come back 15% faster", &"dodge_recharge", StatMod.Kind.INCREASED, 0.15],
	[&"hourglass", "Skuld's Hourglass", "Each stage's clock runs 45 seconds longer", &"stage_time", StatMod.Kind.FLAT, 45.0],
	[&"mead", "Kvasir's Mead", "Experience shards are worth 25% more", &"shard_worth", StatMod.Kind.INCREASED, 0.25],
	[&"bristle", "Gullinbursti's Bristle", "+1 dodge. Dodges come back 15% slower.", &"dodges", StatMod.Kind.FLAT, 1.0, &"dodge_recharge", StatMod.Kind.INCREASED, -0.15],
	[&"spur", "Hofvarpnir's Spur", "6% faster on your feet", &"move_speed", StatMod.Kind.INCREASED, 0.06],
	[&"nail", "Naglfar's Nail", "The slain burst, for 8% of their health", &"explode", StatMod.Kind.FLAT, 0.08],
	[&"ash", "Muspel's Ash", "Your dodge leaves fire: 25% of your hardest hit", &"fire_trail", StatMod.Kind.FLAT, 0.25],
	# Those with a larger boon than the others give, and a price to match. One that gives a whole thing more
	# (one more thrown, one more dodge, a pull) has a price too, above and below: a whole thing cannot be given by halves.
	[&"pelt", "Bjarki's Pelt", "+30% damage. You take 15% more damage.", &"damage", StatMod.Kind.INCREASED, 0.3, &"damage_taken", StatMod.Kind.INCREASED, 0.15],
	[&"mask", "Hel's Half-Mask", "+15% chance of a critical hit. 15 less max health.", &"crit_chance", StatMod.Kind.FLAT, 0.15, &"max_health", StatMod.Kind.FLAT, -15.0],
	[&"anvil", "Eitri's Anvil", "25% wider blasts. Skills are 8% slower.", &"radius", StatMod.Kind.INCREASED, 0.25, &"speed", StatMod.Kind.INCREASED, -0.08],
	[&"quiver", "Ullr's Quiver", "Throws 2 more. Each hit is 45% softer.", &"projectiles", StatMod.Kind.FLAT, 2.0, &"damage", StatMod.Kind.MORE, -0.45],
	# Two for blasts, last as every new one is: what only a gift gave before.
	[&"scale", "Jörmungandr's Scale", "Blasts strike again, for 10% of the hit", &"aftershock", StatMod.Kind.FLAT, 0.1],
	[&"cinder", "Logi's Cinder", "Blasts leave fire on the ground, burning for 12% of the hit", &"burning", StatMod.Kind.FLAT, 0.12],
	# Two that no gift and no other artifact stands in for: health from every hit, and better finds.
	[&"tooth", "Sköll's Tooth", "+1 health for each enemy a skill hits. Each hit is 10% softer.", &"life_on_hit", StatMod.Kind.FLAT, 1.0, &"damage", StatMod.Kind.MORE, -0.1],
	[&"ring", "Andvaranaut", "Rarer loot turns up 30% more often", &"find", StatMod.Kind.INCREASED, 0.3],
	# The only thing that gives it: without one the Stats page's line on ambushes could never change.
	[&"horn", "Gjallarhorn", "The map shows where ambushes wait", &"warn", StatMod.Kind.FLAT, 1.0],
	# Two that only a support rune gave: a throw that comes back, at a price as the rune has one, and a blast that pulls.
	[&"grip", "Járngreipr", "Thrown things come back to you. Each hit is 30% softer.", &"returns", StatMod.Kind.FLAT, 1.0, &"damage", StatMod.Kind.MORE, -0.3],
	[&"net", "Rán's Net", "Blasts pull enemies to their middle. Each hit is 10% softer.", &"pull", StatMod.Kind.FLAT, 1.0, &"damage", StatMod.Kind.MORE, -0.1],
	# Two more with a price: a wide leap that hits softer, and faster growth that leaves him open.
	[&"claw", "Hati's Claw", "Hammers and bolts leap to 2 more enemies. Each hit is 35% softer.", &"chains", StatMod.Kind.FLAT, 2.0, &"damage", StatMod.Kind.MORE, -0.35],
	[&"bargain", "Odin's Bargain", "Experience shards are worth 50% more. You take 15% more damage.", &"shard_worth", StatMod.Kind.INCREASED, 0.5, &"damage_taken", StatMod.Kind.INCREASED, 0.15],
	# Four more with a price, of the hunter himself and not of his skills: a thick hide that slows him, a wing that
	# thins him, health from the many he fells at the cost of every blow he takes, and dodges in number that come back slowly.
	[&"hide", "Nidhogg's Hide", "+40 max health. 5% slower on your feet.", &"max_health", StatMod.Kind.FLAT, 40.0, &"move_speed", StatMod.Kind.INCREASED, -0.05],
	[&"wing", "Valkyrie's Wing", "12% faster on your feet. 10 less max health.", &"move_speed", StatMod.Kind.INCREASED, 0.12, &"max_health", StatMod.Kind.FLAT, -10.0],
	[&"collar", "Garm's Collar", "+3 health for each kill. You take 8% more damage.", &"life_on_kill", StatMod.Kind.FLAT, 3.0, &"damage_taken", StatMod.Kind.INCREASED, 0.08],
	[&"boot", "Vidar's Boot", "+2 dodges. Dodges come back 40% slower.", &"dodges", StatMod.Kind.FLAT, 2.0, &"dodge_recharge", StatMod.Kind.INCREASED, -0.4],
	# Little else gives health back: the cauldron that feeds the slain in Valhalla, and
	# what makes a spring worth more.
	[&"kettle", "Eldhrimnir", "Every 50 kills: +1 max health, and heals 1", &"feast", StatMod.Kind.FLAT, 50.0],
	[&"herbs", "Eir's Herbs", "Springs of Eir heal 50% more", &"spring", StatMod.Kind.INCREASED, 0.5],
]
## Every mistake counts, so nothing is found that gives health for nothing. Ranged attacks lock on, so nothing that shoots
## through enemies is either. And the map shows whole rooms, so seeing further on it is worth nothing.
const LEFT_OUT: Array[StringName] = [&"seed", &"fang", &"tooth", &"collar", &"megingjord", &"hide", &"feather", &"eye"]

## The three that add an element show it in their picture: the frame stays an artifact's own.
const TINTS: Dictionary = {&"coal": Element.COLORS[&"fire"], &"tear": Element.COLORS[&"ice"], &"spark": Element.COLORS[&"lightning"]}

## The things that only some shapes of skill use, and the shapes that use each: more thrown and passing
## through are a throw's, a leap is a throw's or a bolt's, a second strike and fire on the ground are a blast's.
const SHAPED: Dictionary = {
	&"projectiles": [Rune.Shape.PROJECTILE], &"pierces": [Rune.Shape.PROJECTILE], &"chains": [Rune.Shape.PROJECTILE, Rune.Shape.BOLT],
	&"aftershock": [Rune.Shape.SLAM, Rune.Shape.NOVA], &"burning": [Rune.Shape.SLAM, Rune.Shape.NOVA],
	&"returns": [Rune.Shape.PROJECTILE], &"pull": [Rune.Shape.SLAM, Rune.Shape.NOVA]}

## The ids of those he holds, in the order he took them.
var held: Array[StringName] = []
## How the card of each he holds was kept, as Keeping counts it. One not here is plain.
var kept: Dictionary[StringName, int] = {}
## How rare the card of each he holds is (Keeping). One not here is common.
var rare: Dictionary[StringName, int] = {}
## Kills since Eldhrimnir last fed him, and the max health it has given him in this run.
var fed := 0
var grown := 0


static func row(id: StringName) -> Array:
	for one: Array in ALL:
		if one[0] == id:
			return one
	return []


static func title(id: StringName) -> String:
	return row(id)[1]


static func says(id: StringName) -> String:
	return Tuning.says(Tuning.Of.ARTIFACT, id, row(id)[2], gives(id)) + SpearRune.note(gives(id))


## What it changes: its boon, and its price if it has one.
static func gives(id: StringName) -> Array[StatMod]:
	var one := row(id)
	var all: Array[StatMod] = [StatMod.make(one[3], one[4], Tuning.worth(Tuning.Of.ARTIFACT, id, one[3], one[5]))]
	if has_price(id):
		all.append(StatMod.make(one[6], one[7], Tuning.worth(Tuning.Of.ARTIFACT, id, one[6], one[8])))
	return all


## Whether how its card was kept changes it. Not one that gives a whole thing and has no price to weigh: the horn
## shows ambushes or it does not, and the cauldron counts kills.
static func keeps(id: StringName) -> bool:
	return id != &"horn" and id != &"kettle"


## What it changes when its card was kept so. One with a price gives its boon whole, a whole thing often, and its
## price is what gives way: smaller from a card in a case, larger from one kept badly. One without gives more or less.
static func gives_kept(id: StringName, keeping: int, rarity := 0) -> Array[StatMod]:
	var all := gives(id)
	if not keeps(id):
		return all
	if has_price(id):
		all[1].value /= Keeping.card_times(keeping, rarity)
	else:
		all[0].value *= Keeping.card_times(keeping, rarity)
	return all


## Its words with the number that gives way changed to match.
static func says_kept(id: StringName, keeping: int, rarity := 0) -> String:
	var words := says(id)
	if (keeping == Keeping.PLAIN and rarity == 0) or not keeps(id):
		return words
	if not has_price(id):
		return StatMod.scaled(words, Keeping.card_times(keeping, rarity))
	var cut := words.find(". ")
	return words if cut < 0 else words.substr(0, cut + 2) + StatMod.scaled(words.substr(cut + 2), 1.0 / Keeping.card_times(keeping, rarity))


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


## Any one of them that can be found.
static func roll(rng: RandomNumberGenerator) -> StringName:
	var pool := ALL.filter(func(one: Array) -> bool: return can_be_found(one[0]))
	if pool.is_empty():
		pool = here()
	return pool[rng.randi() % pool.size()][0]


## Those that have a place in the game.
static func here() -> Array[Array]:
	return ALL.filter(func(one: Array) -> bool: return not LEFT_OUT.has(one[0]))


## False for one switched off in the dev menu: nothing offers it. One he holds stays his. Time is worth nothing where no
## clock runs.
static func can_be_found(id: StringName) -> bool:
	return not LEFT_OUT.has(id) and not Build.switched_off.has(id) and (StageNumbers.minutes > 0.0 or not touches(id, &"stage_time"))


func has(id: StringName) -> bool:
	return held.has(id)


## One more kill. Returns whether Eldhrimnir gave him health for it.
func feast() -> bool:
	if not has(&"kettle"):
		return false
	fed += 1
	if fed < roundi(gives(&"kettle")[0].value):
		return false
	fed = 0
	grown += 1
	return true


func take(id: StringName, keeping := Keeping.PLAIN, rarity := 0) -> void:
	if not row(id).is_empty() and not has(id):
		held.append(id)
		if keeping != Keeping.PLAIN:
			kept[id] = keeping
		if rarity != 0:
			rare[id] = rarity


func copy() -> Artifacts:
	var other := Artifacts.new()
	other.held = held.duplicate()
	other.kept = kept.duplicate()
	other.rare = rare.duplicate()
	other.fed = fed
	other.grown = grown
	return other


## Those that can be found and he does not hold, and that are none of `taken`.
func open(taken: Array[StringName] = []) -> Array[StringName]:
	var left: Array[StringName] = []
	for one: Array in ALL:
		if can_be_found(one[0]) and not has(one[0]) and not taken.has(one[0]):
			left.append(one[0])
	return left


func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for id: StringName in held:
		all.append_array(gives_kept(id, kept.get(id, Keeping.PLAIN), rare.get(id, 0)))
	if grown > 0:
		all.append(StatMod.make(&"max_health", StatMod.Kind.FLAT, float(grown)))
	# A skill holds back what artifacts add to its hit past HunterNumbers.artifact_gain, so it must know them.
	for mod: StatMod in all:
		mod.source = SOURCE
	return all
