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
	["Skadi's Breath", "Adds 20% of damage as ice. Ice chills and slows.", &"added_ice", StatMod.Kind.FLAT, 0.2, 5, Element.COLORS[&"ice"]],
	["Surtr's Brand", "Adds 20% of damage as fire. Fire burns.", &"added_fire", StatMod.Kind.FLAT, 0.2, 5, Element.COLORS[&"fire"]],
	["Thor's Spark", "Adds 20% of damage as lightning. Lightning shocks.", &"added_lightning", StatMod.Kind.FLAT, 0.2, 5, Element.COLORS[&"lightning"]],
	["Ymir's Span", "25% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.25, 4, Color("e6c84f")],
	["Hermod's Haste", "Skills are 15% faster", &"speed", StatMod.Kind.INCREASED, 0.15, 5, Color("e8e8f0")],
	# Held twice at most: it wins no fight, and a hunt built from it alone cannot be won.
	["Sleipnir's Stride", "10% faster on your feet", &"move_speed", StatMod.Kind.INCREASED, 0.1, 2, Color("d9a066")],
	["Fenrir's Hunger", "+1 health for each enemy a skill hits", &"life_on_hit", StatMod.Kind.FLAT, 1.0, 3, Color("ff5a6e")],
	["Hugin's Wing", "Thrown things pass through 1 more enemy", &"pierces", StatMod.Kind.FLAT, 1.0, 3, Color("c3d05a")],
	# Joined gifts, from here on: see JOINED.
	["Mjolnir's Wrath", "Hammers and bolts leap to 2 more enemies", &"chains", StatMod.Kind.FLAT, 2.0, 1, Color("ffd76a")],
	["Fimbulwinter", "50% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.5, 1, Color("ffd76a")],
	["Ragnarok's Ember", "Adds 60% of damage as fire", &"added_fire", StatMod.Kind.FLAT, 0.6, 1, Color("ffd76a")],
	["Valkyrie's Mark", "+25% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.25, 1, Color("ffd76a")],
	["Huginn and Muninn", "Throws 2 more of whatever you throw", &"projectiles", StatMod.Kind.FLAT, 2.0, 1, Color("ffd76a")],
	["Einherjar's Feast", "+6 health for each kill", &"life_on_kill", StatMod.Kind.FLAT, 6.0, 1, Color("ffd76a")],
	# Rune gifts, from here on: see RUNED. The eighth is the tag of the skills it touches.
	["Brokk's Forging", "Mjölnir's Call hits 50% harder", &"damage", StatMod.Kind.MORE, 0.5, 1, Color("b48cff"), &"projectile"],
	["Jörd's Weight", "Jötunn Slam strikes 60% wider", &"radius", StatMod.Kind.INCREASED, 0.6, 1, Color("b48cff"), &"physical"],
	["Hvergelmir's Flow", "Breath of Niflheim is ready twice as fast", &"speed", StatMod.Kind.INCREASED, 1.0, 1, Color("b48cff"), &"ice"],
	["Thrud's Reach", "Wrath of Thor leaps to 3 more enemies", &"chains", StatMod.Kind.FLAT, 3.0, 1, Color("b48cff"), &"bolt"],
	# Plain gifts again, from here on. A saved hunt keeps a gift by its row, so new ones go last.
	# These two change how a fight is fought more than how hard he hits: one pays for killing in the thick of a pack,
	# the other makes the dodge a weapon.
	["Nidhogg's Rot", "The slain burst, for 12% of their health", &"explode", StatMod.Kind.FLAT, 0.12, 3, Color("8be07a")],
	["Logi's Trail", "Your dodge leaves fire: 50% of your hardest hit", &"fire_trail", StatMod.Kind.FLAT, 0.5, 3, Color("ff9a3c")],
	# Joined gifts for those two (see JOINED), last for the same reason.
	["Corpse-Gnawer", "The slain burst for 20% more of their health", &"explode", StatMod.Kind.FLAT, 0.2, 1, Color("ffd76a")],
	["Sleipnir's Embers", "Your dodge's fire burns for 75% more of your hardest hit", &"fire_trail", StatMod.Kind.FLAT, 0.75, 1, Color("ffd76a")],
	# A second rune gift for each skill (see RUNED), each on another side of the skill than its first.
	["Eitri's Twin", "Mjölnir's Call throws 1 more hammer", &"projectiles", StatMod.Kind.FLAT, 1.0, 1, Color("b48cff"), &"projectile"],
	["Hrungnir's Tread", "Jötunn Slam is ready 40% faster", &"speed", StatMod.Kind.INCREASED, 0.4, 1, Color("b48cff"), &"physical"],
	["Ymir's Marrow", "Breath of Niflheim hits 50% harder", &"damage", StatMod.Kind.MORE, 0.5, 1, Color("b48cff"), &"ice"],
	["Magni's Arm", "Wrath of Thor hits 50% harder", &"damage", StatMod.Kind.MORE, 0.5, 1, Color("b48cff"), &"bolt"],
	# Gifts for blasts (see BLAST): worth nothing to a thrower, so they are offered only to one who carries a skill that blasts.
	["Jörmungandr's Thrash", "Blasts strike again, for 25% of the hit", &"aftershock", StatMod.Kind.FLAT, 0.25, 2, Color("7ad0b0"), &"area"],
	["Surtr's Wake", "Blasts leave fire on the ground, burning for 30% of the hit", &"burning", StatMod.Kind.FLAT, 0.3, 2, Color("ff9a3c"), &"area"],
	# Gifts for skills that jump from one enemy to the next (see CHAIN): offered only to one who carries such a skill.
	["Ratatoskr's Errand", "Skills that jump reach 1 more enemy", &"chains", StatMod.Kind.FLAT, 1.0, 2, Color("6fd08c"), &"chain"],
	["Thjalfi's Run", "Skills that jump are ready 15% faster", &"speed", StatMod.Kind.INCREASED, 0.15, 2, Color("ffe066"), &"chain"],
	# The two rune gifts of the fifth skill (see RUNED), last as every new gift is.
	["Sinmara's Bellows", "Surtr's Fall is ready 40% faster", &"speed", StatMod.Kind.INCREASED, 0.4, 1, Color("b48cff"), &"fire"],
	["Eldjötunn's Heart", "Surtr's Fall hits 50% harder", &"damage", StatMod.Kind.MORE, 0.5, 1, Color("b48cff"), &"fire"],
	# Four plain gifts that are not about killing: reach, learning, time and footwork. Last, as every new gift is.
	["Gná's Reach", "Gathers what lies 30% further off", &"pickup", StatMod.Kind.INCREASED, 0.3, 3, Color("f0c878")],
	["Bragi's Verse", "Experience shards are worth 12% more", &"shard_worth", StatMod.Kind.INCREASED, 0.12, 3, Color("c8a0f0")],
	["Verdandi's Thread", "Each stage's clock runs 20 seconds longer", &"stage_time", StatMod.Kind.FLAT, 20.0, 2, Color("d0d8a0")],
	["Hlin's Footing", "Dodges come back 20% faster", &"dodge_recharge", StatMod.Kind.INCREASED, 0.2, 3, Color("80c8e0")],
	# The two rune gifts of the sixth skill (see RUNED). Its own tag: the hammer's gifts say "projectile".
	["Hrimfaxi's Mane", "Hrímnir's Spear passes through 2 more enemies", &"pierces", StatMod.Kind.FLAT, 2.0, 1, Color("b48cff"), &"spear"],
	["Bergelmir's Cast", "Hrímnir's Spear hits 50% harder", &"damage", StatMod.Kind.MORE, 0.5, 1, Color("b48cff"), &"spear"],
	# Three more that kill nothing: how far he sees, how far a dodge carries, what a kill gives back.
	["Hlidskjalf's View", "The map shows 25% further", &"sight", StatMod.Kind.INCREASED, 0.25, 2, Color("a0c0f0")],
	["Hermod's Leap", "Dodges carry 15% further", &"dodge_length", StatMod.Kind.INCREASED, 0.15, 3, Color("f090c0")],
	["Saehrimnir's Share", "+2 health for each kill", &"life_on_kill", StatMod.Kind.FLAT, 2.0, 3, Color("e0a080")],
	# Joined gifts for the quiet ones (see JOINED): a far longer dodge, a far longer reach.
	["Bifröst's Stride", "Dodges carry 40% further", &"dodge_length", StatMod.Kind.INCREASED, 0.4, 1, Color("ffd76a")],
	["All-Father's Gaze", "Gathers what lies 60% further off", &"pickup", StatMod.Kind.INCREASED, 0.6, 1, Color("ffd76a")],
	# The two rune gifts of the seventh skill (see RUNED). Its own tag: "spear" is the ice spear's too.
	["Odin's Arm", "Gungnir's Flight is ready 35% faster", &"speed", StatMod.Kind.INCREASED, 0.35, 1, Color("b48cff"), &"lance"],
	["Dvalin's Craft", "Gungnir's Flight throws 1 more spear", &"projectiles", StatMod.Kind.FLAT, 1.0, 1, Color("b48cff"), &"lance"],
]
## Gifts two gods give together: offered only to one who holds a gift of each, and held once. They are what a hunt is steered towards.
const JOINED := {14: [0, 8], 15: [6, 9], 16: [7, 0], 17: [1, 10], 18: [13, 5], 19: [2, 12], 26: [24, 3], 27: [25, 11], 47: [45, 5], 48: [44, 38]}
## Gifts for one skill rune, two for each: offered only while that rune sits on his bracer, and held once.
const RUNED := {20: &"mjolnir", 21: &"jotunn", 22: &"nifl", 23: &"storm", 28: &"mjolnir", 29: &"jotunn", 30: &"nifl", 31: &"storm",
	36: &"surtr", 37: &"surtr", 42: &"hrim", 43: &"hrim", 49: &"lance", 50: &"lance"}
## Gifts that touch only skills that blast, and the skill runes that do: offered only while one of those sits on his bracer.
const BLAST: Array[int] = [32, 33]
const BLAST_RUNES: Array[StringName] = [&"jotunn", &"nifl", &"surtr"]
## The same for skills that jump.
const CHAIN: Array[int] = [34, 35]
const CHAIN_RUNES: Array[StringName] = [&"mjolnir", &"storm"]
## A rune gift takes the last place of every third offering.
const RUNED_EVERY := 3
## How many he chooses from.
const OFFERED := 3
## Before these stages the last gift offered comes as Hel's bargain: taken twice, for a share of his health.
const BARGAIN_STAGES: Array[int] = [5, 8]
const BARGAIN_PRICE := 0.3
## Now and then the Norns smile on an offering: its middle gift comes twice, for nothing. Rare, so it is a small feast.
const LUCK_ODDS := 0.125
const LUCKY_CARD := 1

## Which he holds, in the order he took them. One can be held several times.
var taken: Array[int] = []


static func title(blessing: int) -> String:
	return ALL[blessing][0]


## What a gift gives when it is given twice at once, in its own words: "+25% damage" becomes "+50% damage".
static func twice_text(blessing: int) -> String:
	var once := text(blessing)
	var number := RegEx.create_from_string("\\d+(\\.\\d+)?")
	var found := number.search(once)
	if found == null:
		return once
	var sum := found.get_string().to_float() * 2.0
	var said := ("%.1f" % sum) if found.get_string().contains(".") else str(roundi(sum))
	var twice := once.substr(0, found.get_start()) + said + once.substr(found.get_end())
	# One of a thing became two of it.
	return twice.replace("+2 dodge", "+2 dodges").replace("2 more enemy", "2 more enemies")


static func text(blessing: int) -> String:
	return ALL[blessing][1]


static func color(blessing: int) -> Color:
	return ALL[blessing][6]


func held(blessing: int) -> int:
	return taken.count(blessing)


## What is said the first time he ever holds a joined gift: "Never held before: Fimbulwinter. 3 of 6 joined gifts found."
static func found_words(blessing: int, found: int) -> String:
	return "Never held before: %s. %s" % [title(blessing), "Every joined gift found." if found >= JOINED.size() else "%d of %d joined gifts found." % [found, JOINED.size()]]


static func is_joined(blessing: int) -> bool:
	return JOINED.has(blessing)


## The two gifts a joined one is born of. Empty for a plain gift.
static func parents(blessing: int) -> Array[int]:
	var both: Array[int] = []
	both.assign(JOINED.get(blessing, []))
	return both


static func is_runed(blessing: int) -> bool:
	return RUNED.has(blessing)


## The skill rune a rune gift is for. Empty for any other gift.
static func rune_of(blessing: int) -> StringName:
	return RUNED.get(blessing, &"")


## The rune gift that this offering holds, or -1: every third offering, one for a skill he carries and has no gift for yet.
func runed_now(carried: Array[StringName]) -> int:
	if taken.size() % RUNED_EVERY != RUNED_EVERY - 1:
		return -1
	var fitting: Array[int] = []
	for blessing: int in RUNED:
		if carried.has(RUNED[blessing]) and held(blessing) == 0:
			fitting.append(blessing)
	return -1 if fitting.is_empty() else fitting[(taken.size() / RUNED_EVERY) % fitting.size()]


## Whether he could take it twice at once: joined and rune gifts are given once.
func can_double(blessing: int) -> bool:
	return not is_joined(blessing) and not is_runed(blessing) and held(blessing) + 2 <= int(ALL[blessing][5])


## Whether he could be offered this one now.
func is_open(blessing: int) -> bool:
	if held(blessing) >= int(ALL[blessing][5]):
		return false
	return parents(blessing).all(func(parent: int) -> bool: return held(parent) > 0)


## What taking this plain gift leads to: [joined gift, the other gift it needs], for each joined gift he does not hold yet.
func leads_to(blessing: int) -> Array[Array]:
	var ways: Array[Array] = []
	for joined: int in JOINED:
		var both := parents(joined)
		if both.has(blessing) and held(joined) == 0:
			ways.append([joined, both[1 - both.find(blessing)]])
	return ways


## Three different ones that he can still hold more of. Fewer when there are not three left.
## No random number is drawn for joined gifts until one is ready, and none for rune gifts, so hunts without them roll as before.
## `carried` are the skill runes on his bracer.
func offer(rng: RandomNumberGenerator, carried: Array[StringName] = []) -> Array[int]:
	var open: Array[int] = []
	var ready: Array[int] = []
	for blessing: int in ALL.size():
		if is_open(blessing) and not is_runed(blessing) and fits(blessing, carried):
			(ready if is_joined(blessing) else open).append(blessing)
	var picked: Array[int] = []
	# A joined gift he has earned is always among them, first.
	if not ready.is_empty():
		picked.append(ready[rng.randi() % ready.size()])
	while picked.size() < OFFERED and not open.is_empty():
		picked.append(open.pop_at(rng.randi() % open.size()))
	var runed := runed_now(carried)
	if runed >= 0 and picked.size() == OFFERED:
		picked[OFFERED - 1] = runed
	return picked


## False for a gift that touches only a kind of skill he does not carry.
static func fits(blessing: int, carried: Array[StringName]) -> bool:
	if BLAST.has(blessing):
		return BLAST_RUNES.any(carried.has)
	if CHAIN.has(blessing):
		return CHAIN_RUNES.any(carried.has)
	return Artifacts.stat_fits(ALL[blessing][2], carried)


## Everything he holds, as one change a stat.
func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for blessing: int in ALL.size():
		if held(blessing) > 0:
			var row: Array = ALL[blessing]
			all.append(StatMod.make(row[2], row[3], float(row[4]) * held(blessing), row[7] if row.size() > 7 else &""))
	return all


## Leaves out whatever is not a blessing, or one too many.
func unpack(data: Array) -> void:
	taken.clear()
	for blessing: Variant in data:
		if (blessing is int or blessing is float) and int(blessing) >= 0 and int(blessing) < ALL.size() and held(int(blessing)) < int(ALL[int(blessing)][5]):
			taken.append(int(blessing))
