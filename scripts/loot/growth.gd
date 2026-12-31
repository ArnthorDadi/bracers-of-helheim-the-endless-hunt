class_name Growth
extends RefCounted
## What he grows into on one run: kills fill a bar, a full bar is a level, and each level lets him choose
## one small rise from three. A fall takes it all.

## Name, what one gives, stat, kind, value, colour. Small on purpose: he takes many.
const RISES: Array[Array] = [
	["Might", "+2% damage", &"damage", StatMod.Kind.INCREASED, 0.02, Color("ff8a5c")],
	["Hide", "+3 max health", &"max_health", StatMod.Kind.FLAT, 3.0, Color("7fe08a")],
	["Eye", "+1% chance of a critical hit", &"crit_chance", StatMod.Kind.FLAT, 0.01, Color("e070d0")],
	["Wind", "Skills are 1.5% faster", &"speed", StatMod.Kind.INCREASED, 0.015, Color("e8e8f0")],
	["Stride", "2% faster on your feet", &"move_speed", StatMod.Kind.INCREASED, 0.02, Color("d9a066")],
	["Blood", "+0.1 health a second", &"regen", StatMod.Kind.FLAT, 0.1, Color("a8e06a")],
	["Grit", "1% less damage taken", &"damage_taken", StatMod.Kind.INCREASED, -0.01, Color("c9d2e0")],
	["Breadth", "2.5% wider blasts", &"radius", StatMod.Kind.INCREASED, 0.025, Color("e6c84f")],
]
## The place of Blood among them. Health that comes by itself is never offered: every mistake counts.
const BLOOD := 5
## Side weapons: skill runes a level can offer beside the rises. One he takes fires on its own at whatever is
## near, at a share of its power, and no support rune feeds it: his main rune stays the one he builds. Choosing
## it again raises its level.
const SIDE: Array[StringName] = [&"mjolnir", &"jotunn", &"nifl", &"storm", &"surtr", &"hrim", &"lance"]
## What a side weapon is called among the rises he took: this and its place in SIDE.
const SIDE_BASE := 100
## How many different ones he can hold, and the highest level of one. One at its highest is never offered.
const SIDE_CAP := 4
const SIDE_MOST := 5
## The share of its power it fires with at level 1, and what each level adds: its full power at the highest.
const SIDE_SHARE := 0.25
const SIDE_STEP := 0.1
## The most that everything he holds can add to a side weapon's hit, above what its share of its rune's own damage is.
const SIDE_GAIN_MOST := 0.5
## How often the last of the three is a side weapon when one can be offered. The first level always offers one.
const SIDE_CHANCE := 0.5
## How rare an offered rise is: its name, how many times a plain rise it is worth, and its colour. Rolled anew for
## each card of each level, so the same rise comes weak or strong. A side weapon has one too, and is worth Keeping.RARE_TIMES by it.
const TIERS: Array[Array] = [["Common", 1.0, Color("c9d2e0")], ["Rare", 1.5, Color("6fb0ff")], ["Epic", 2.0, Color("c080ff")], ["Legendary", 3.0, Color("ffc040")]]
## The chance of each, before luck: what is left is common. Luck (the "find" of artifacts) multiplies the three.
const TIER_CHANCE: Array[float] = [0.0, 0.25, 0.11, 0.04]
## A rise he took is kept as its place in RISES plus this for each step of rarity: a plain one is the number it always was.
const TIER_STEP := 1000
## And plus this for how it was kept (Keeping): a plain one is the number it always was. A side weapon has one too.
const KEPT_STEP := 10000
## What each side weapon evolves into, in the order of SIDE: its new name, the rise he must hold for it, what it
## does that the weapon did not, and the stat that makes it so. A side weapon at its highest level, whose rise he
## holds, evolves when he next opens a chest or a boss's spoils.
const EVOLVED: Array[Array] = [
	["Thunder's Return", 3, "It flies back to you and hits again on the way.", &"returns", 1.0],
	["Ymir's Fist", 0, "The same ground is hit again a moment later, half as hard.", &"aftershock", 0.5],
	["Fimbulwinter", 7, "Enemies that are hit are pulled to you.", &"pull", 1.0],
	["Sky-Father's Wrath", 2, "It jumps to 3 more enemies.", &"chains", 3.0],
	["Ragnarok's Flame", 6, "It leaves fire burning on the ground.", &"burning", 0.6],
	["Rime-Father's Spear", 4, "2 more spears are thrown.", &"projectiles", 2.0],
	["Odin's Oath", 1, "An enemy it leaves under 15% health is slain. Not bosses.", &"cull", 0.15],
]
## An evolved side weapon fires with this share of its rune's power, and waits this share of its time between.
const EVOLVED_POWER := 1.2
const EVOLVED_WAIT := 0.7
## A level he let pass with no rise: kept among what he took, so his level still counts it.
const SKIP := 999
## How far toward the next level a skipped one carries him.
const SKIP_SHARE := 0.25
## How many times in one run he may have a level's cards dealt anew.
const REROLLS := 3
## How many he chooses from.
const OFFERED := 3
## Kills the second level takes, and how many more each level after it.
const FIRST := 14
const STEP := 5
## What a shard is worth: of the many, of the few kinds that stand among them, of a named one, of a boss.
const KILL := 1
const RARE := 2
const ELITE := 3
const BOSS := 10
## How often a kill leaves its shard. A named one and a boss always do. Each of the dead leaves his, and the first room
## or two bring the first level.
const ODDS := {KILL: 1.0, RARE: 1.0}


## Towards the next level.
var xp := 0
## The rises he chose, in order. One can be chosen many times.
var taken: Array[int] = []
## How many times this run he had the cards dealt anew.
var rerolled := 0
## The side weapons that evolved, by their place in SIDE.
var evolved: Array[int] = []
## Levels reached whose rise he has not chosen yet.
var waiting := 0
## The part of a point that shards worth more have left over. It is less than one.
var _part := 0.0
## The skill rune on his bracer: never offered as a side weapon. Whoever asks for an offer says it.
var main: StringName = &""
## How much oftener than plain luck a rarer rise is offered. Whoever asks for an offer says it.
var luck := 1.0
## What this run's offers are rolled from, so no two runs offer the same rises in the same order.
## From the clock and not from any dice of the game: no run rolls differently for it.
var hunt := 0


func _init() -> void:
	hunt = hash([Time.get_unix_time_from_system(), Time.get_ticks_usec()]) & 0x7fffffff


## What a number of the levels ships as, by its name in Tuning.LEVELS.
static func shipped(part: StringName) -> float:
	match part:
		&"first": return FIRST
		&"step": return STEP
		&"rerolls": return REROLLS
		&"skip": return SKIP_SHARE
		&"odds": return ODDS[KILL]
		&"odds_rare": return ODDS[RARE]
		&"pays": return KILL
		&"pays_rare": return RARE
		&"pays_elite": return ELITE
		&"pays_boss": return BOSS
		&"held": return SIDE_CAP
		&"offered": return SIDE_CHANCE
		&"share": return SIDE_SHARE
		&"grows": return SIDE_STEP
		&"most": return SIDE_MOST
		&"gain": return SIDE_GAIN_MOST
	if part.begins_with("chance_"):
		return TIER_CHANCE[part.to_int()]
	return TIERS[part.to_int()][1]


## What it is in this run: the dev menu can have turned it.
static func number(group: StringName, part: StringName) -> float:
	return Tuning.worth(Tuning.Of.UPGRADE, group, part, shipped(part))


func level() -> int:
	return 1 + taken.size() + waiting


static func odds(worth: int) -> float:
	return number(&"shards", &"odds" if worth == KILL else &"odds_rare") if ODDS.has(worth) else 1.0


## Points a shard gives. It is told apart by its worth, so that itself is never turned.
static func pays(worth: int) -> int:
	return roundi(number(&"shards", {KILL: &"pays", RARE: &"pays_rare", ELITE: &"pays_elite", BOSS: &"pays_boss"}[worth]))


## Points it takes to leave this level.
static func need(p_level: int) -> int:
	return roundi(number(&"levels", &"first") + number(&"levels", &"step") * (p_level - 1))


## Returns how many levels that brought.
## What a shard worth `amount` pays when shards are worth `times` as much: whole points, and the part
## left over is kept for the next shard, so nothing is lost and nothing is rolled.
func scaled(amount: int, times: float) -> int:
	_part += amount * times
	var whole := floori(_part + 0.0001)
	_part -= whole
	return whole


func earn(amount: int) -> int:
	xp += amount
	var gained := 0
	while xp >= need(level()):
		xp -= need(level())
		waiting += 1
		gained += 1
	return gained


## How full the bar is, from 0 to 1.
func share() -> float:
	return float(xp) / need(level())


## The rise or side weapon this is, whatever its rarity.
static func kind(rise: int) -> int:
	return rise % TIER_STEP if rise >= 0 else -1


static func tier(rise: int) -> int:
	return clampi(rise % KEPT_STEP / TIER_STEP, 0, TIERS.size() - 1) if rise >= 0 else 0


## How the card of this rise or side weapon was kept, as Keeping counts it.
static func kept(rise: int) -> int:
	return rise / KEPT_STEP if rise >= 0 and rise != SKIP else Keeping.PLAIN


## The same rise or side weapon, kept so.
static func kept_as(rise: int, keeping: int) -> int:
	return rise % KEPT_STEP + keeping * KEPT_STEP


## How many plain rises this one is worth: by how rare it is and by how its card was kept.
static func tier_times(rise: int) -> float:
	return number(&"rarity", StringName("times_%d" % tier(rise))) * Keeping.times(kept(rise))


static func is_rise(rise: int) -> bool:
	return rise >= 0 and kind(rise) < RISES.size() and rise % KEPT_STEP / TIER_STEP < TIERS.size() and kept(rise) < Keeping.TIMES.size()


## How many times he chose this rise or side weapon, of whatever rarity.
func held(rise: int) -> int:
	var count := 0
	for one: int in taken:
		if kind(one) == kind(rise):
			count += 1
	return count


## What he has of this rise, counted in plain ones: a rare one counts for one and a half.
func worth(rise: int) -> float:
	var sum := 0.0
	for one: int in taken:
		if kind(one) == kind(rise):
			sum += tier_times(one)
	return sum


## Three different rises for the level he is choosing for. Its own dice, so no run rolls differently for it,
## and the same three if he looks again.
func offer() -> Array[int]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([hunt, taken] if rerolled == 0 else [hunt, taken, rerolled])
	var left: Array = range(RISES.size()).filter(func(rise: int) -> bool: return rise != BLOOD)
	var picked: Array[int] = []
	while picked.size() < OFFERED:
		picked.append(left.pop_at(dice.randi() % left.size()))
	# The last of them is a side weapon at times: a new one while he has room, or a level for one he holds.
	var sides := side_offers()
	var roll := dice.randf()
	if not sides.is_empty() and (taken.is_empty() or roll < number(&"side", &"offered")):
		picked[OFFERED - 1] = sides[dice.randi() % sides.size()]
	# Each rise comes as rare as its own roll makes it.
	for card: int in picked.size():
		var rarity := dice.randf()
		var found := 0
		var below := 0.0
		for step: int in range(TIERS.size() - 1, 0, -1):
			var chance := number(&"rarity", StringName("chance_%d" % step))
			# One whose worse keepings he has paid to keep out comes legendary more often.
			if step == Keeping.LEGENDARY:
				chance = Keeping.legendary_chance(card_key(picked[card]), chance)
			below += chance * luck
			if rarity < below:
				found = step
				break
		picked[card] += found * TIER_STEP
	# And kept as its own roll has it, a side weapon too. Rolled last, so what is offered is what it was before.
	for card: int in picked.size():
		var rolled := Keeping.roll(dice, luck)
		# Each is a card of his collection: it comes no better than one step above the best he has held.
		picked[card] = kept_as(picked[card], Keeping.within(card_key(picked[card]), rolled))
	return picked


## The name Inventory keeps the best of this rise or side weapon by.
static func card_key(rise: int) -> String:
	return Inventory.SIDE + SIDE[kind(rise) - SIDE_BASE] if is_side(rise) else Inventory.RISE + str(kind(rise))


func rerolls_left() -> int:
	return roundi(number(&"levels", &"rerolls")) - rerolled


## Deals the waiting level's cards anew, while he has rerolls left. Says whether it did.
func reroll() -> bool:
	if waiting == 0 or rerolls_left() <= 0:
		return false
	rerolled += 1
	return true


## What skipping the waiting level would give him toward the next.
func skip_xp() -> int:
	return roundi(need(level()) * number(&"levels", &"skip"))


func take(rise: int) -> void:
	if waiting > 0 and rise == SKIP:
		var gift := skip_xp()
		waiting -= 1
		taken.append(SKIP)
		# Never a whole level: a skip does not chain into the next choice.
		xp = mini(xp + gift, need(level()) - 1)
		return
	if waiting > 0 and (is_rise(rise) or (is_side(rise) and side_offers().has(kind(rise)))):
		waiting -= 1
		taken.append(rise)


static func is_side(rise: int) -> bool:
	return rise >= 0 and kind(rise) >= SIDE_BASE and kind(rise) < SIDE_BASE + SIDE.size() and kept(rise) < Keeping.TIMES.size()


static func side_rune(rise: int) -> Rune:
	return RuneLibrary.find(SIDE[kind(rise) - SIDE_BASE]) if is_side(rise) else null


## The share of its power a side weapon of this level fires with.
static func side_power(p_level: int) -> float:
	return number(&"side", &"share") + number(&"side", &"grows") * (clampi(p_level, 1, side_most()) - 1)


## The share of its power his side weapon fires with: each card he took of it adds its step, less from one kept badly
## and more from one in a case.
func side_share(rise: int) -> float:
	var share := 0.0
	var first := true
	for one: int in taken:
		if is_side(one) and kind(one) == kind(rise):
			share += number(&"side", &"share" if first else &"grows") * Keeping.card_times(kept(one), tier(one))
			first = false
	return share


## What its next card would bring it to.
func side_share_with(rise: int) -> float:
	return side_share(rise) + number(&"side", &"share" if held(rise) == 0 else &"grows") * Keeping.card_times(kept(rise), tier(rise))


## The highest level of a side weapon, and how many he can hold.
static func side_most() -> int:
	return roundi(number(&"side", &"most"))


static func side_cap() -> int:
	return roundi(number(&"side", &"held"))


## What one plain rise of this kind gives, and in words.
static func gives(rise: int) -> StatMod:
	var row := RISES[kind(rise)]
	return StatMod.make(row[2], row[3], Tuning.worth(Tuning.Of.UPGRADE, Tuning.rise_id(row), row[2], row[4]))


static func says(rise: int) -> String:
	return Tuning.says(Tuning.Of.UPGRADE, Tuning.rise_id(RISES[kind(rise)]), RISES[kind(rise)][1], [gives(rise)] as Array[StatMod])


## The side weapons he holds, in the order he took them.
func sides() -> Array[int]:
	var found: Array[int] = []
	for rise: int in taken:
		if is_side(rise) and not found.has(kind(rise)):
			found.append(kind(rise))
	return found


func is_evolved(rise: int) -> bool:
	return is_side(rise) and evolved.has(kind(rise) - SIDE_BASE)


## The rise a side weapon needs to evolve.
static func evolves_with(rise: int) -> int:
	return EVOLVED[kind(rise) - SIDE_BASE][1] if is_side(rise) else -1


## The side weapon a chest would evolve now, or -1: one at its highest level whose rise he holds.
func ripe() -> int:
	for rise: int in sides():
		if not is_evolved(rise) and SIDE[kind(rise) - SIDE_BASE] != main and held(rise) >= side_most() and held(evolves_with(rise)) > 0:
			return rise
	return -1


## Evolves the side weapon that is ripe, and says which it was, or -1.
func evolve() -> int:
	var rise := ripe()
	if rise >= 0:
		evolved.append(kind(rise) - SIDE_BASE)
	return rise


## What an evolved side weapon does that it did not, in words, and as what its skill is built with.
static func evolved_words(rise: int) -> String:
	return EVOLVED[kind(rise) - SIDE_BASE][2] if is_side(rise) else ""


func evolved_mods(rise: int) -> Array[StatMod]:
	var mods: Array[StatMod] = []
	if is_evolved(rise):
		mods.append(StatMod.make(EVOLVED[kind(rise) - SIDE_BASE][3], StatMod.Kind.FLAT, EVOLVED[kind(rise) - SIDE_BASE][4]))
	return mods


## What a side weapon is called now.
func side_title(rise: int) -> String:
	return EVOLVED[kind(rise) - SIDE_BASE][0] if is_evolved(rise) else side_rune(rise).title


## The side weapons a level could offer now: new ones while he has room, and those he holds that can still rise.
func side_offers() -> Array[int]:
	var open: Array[int] = []
	var room := sides().size() < side_cap()
	for place: int in SIDE.size():
		var rise := SIDE_BASE + place
		var has := held(rise)
		if Bare.NO_RUNES.has(SIDE[place]):
			continue
		if SIDE[place] != main and ((has == 0 and room) or (has > 0 and has < side_most())):
			open.append(rise)
	return open


## What a card or a message calls a rise or a side weapon, what it says of it, and its colour.
static func title(rise: int) -> String:
	return side_rune(rise).title if is_side(rise) else RISES[kind(rise)][0]


func words(rise: int) -> String:
	if not is_side(rise):
		return StatMod.scaled(says(rise), tier_times(rise))
	if held(rise) == 0:
		return "Fires alone at %d%% power, no supports. Evolves with %s." % [roundi(side_share_with(rise) * 100.0), RISES[evolves_with(rise)][0]]
	return "Fires alone at %d%% power, up from %d%%. Evolves with %s." % [roundi(side_share_with(rise) * 100.0), roundi(side_share(rise) * 100.0), RISES[evolves_with(rise)][0]]


static func color(rise: int) -> Color:
	return side_rune(rise).color if is_side(rise) else RISES[kind(rise)][5]


## Everything he chose, as one change a stat.
func mods() -> Array[StatMod]:
	var all: Array[StatMod] = []
	for rise: int in RISES.size():
		if held(rise) > 0:
			all.append(StatMod.make(RISES[rise][2], RISES[rise][3], gives(rise).value * worth(rise)))
	return all
